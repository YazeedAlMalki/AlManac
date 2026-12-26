import XCTest
@testable import AlmanacCore

/// Fails on the call numbered `failOn` (1-based) and delegates otherwise, so a
/// catch-up can be stopped part-way through.
private final class FailingOnCallWriter: HealthSampleWriting, @unchecked Sendable {
    struct Boom: Error {}
    private let inner: any HealthSampleWriting
    private let failOn: Int
    private var calls = 0
    init(_ inner: any HealthSampleWriting, failOn: Int) {
        self.inner = inner
        self.failOn = failOn
    }
    func apply(_ changeSet: HealthChangeSet, in db: Database) throws -> HealthApplyCounts {
        calls += 1
        if calls == failOn { throw Boom() }
        return try inner.apply(changeSet, in: db)
    }
}

/// The first Apple Health import on a real phone is years of samples. Read in
/// one go, it was held in memory whole and written in one transaction that
/// every screen's read waited behind — the app froze (owner, iPhone 16,
/// 2026-11-30). These pin the replacement: bounded pages, each committed with
/// its own anchor, until the provider says it is caught up.
final class HealthImportPagingTests: XCTestCase {

    private func fixture() throws -> (Database, HealthSampleStore, FakeHealthProvider, FixedClock) {
        let db = try Database.inMemory()
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        let clock = FixedClock(Date(timeIntervalSince1970: 1_772_000_000))
        let store = HealthSampleStore(db: db, healthDomain: .bodyMass, clock: clock)
        return (db, store, FakeHealthProvider(), clock)
    }

    private func sample(_ id: String, _ epoch: TimeInterval) -> HealthSample {
        HealthSample(externalID: id, domain: .bodyMass,
                     start: Date(timeIntervalSince1970: epoch),
                     end: Date(timeIntervalSince1970: epoch),
                     value: 80, unit: "kg", sourceName: "Withings")
    }

    private func page(_ ids: [String], anchor: UInt8, hasMore: Bool) -> HealthChangeSet {
        HealthChangeSet(added: ids.enumerated().map { sample($1, 1_772_000_000 + Double($0) * 60) },
                        deletedExternalIDs: [], nextAnchor: [anchor], hasMore: hasMore)
    }

    func testCatchUpDrainsEveryPageAndCommitsEach() async throws {
        let (db, store, provider, clock) = try fixture()
        try await provider.requestAuthorisation(for: [.bodyMass])
        provider.enqueue(page(["a", "b"], anchor: 1, hasMore: true), for: .bodyMass)
        provider.enqueue(page(["c", "d"], anchor: 2, hasMore: true), for: .bodyMass)
        provider.enqueue(page(["e"], anchor: 3, hasMore: false), for: .bodyMass)

        let service = HealthSyncService(db: db, provider: provider, writer: store,
                                        healthDomain: .bodyMass, clock: clock)
        let outcomes = try await service.syncUntilCaughtUp()

        XCTAssertEqual(outcomes.count, 3, "one outcome per page")
        XCTAssertEqual(outcomes.map(\.counts.inserted), [2, 2, 1])
        XCTAssertEqual(try store.liveSampleCount(), 5)
        XCTAssertEqual(try service.currentAnchor(), [3])
    }

    func testCatchUpStopsAtTheFirstPageThatIsNotFull() async throws {
        let (db, store, provider, clock) = try fixture()
        try await provider.requestAuthorisation(for: [.bodyMass])
        provider.enqueue(page(["a"], anchor: 1, hasMore: false), for: .bodyMass)
        // Arrives on the *next* foreground, not this one.
        provider.enqueue(page(["b"], anchor: 2, hasMore: false), for: .bodyMass)

        let service = HealthSyncService(db: db, provider: provider, writer: store,
                                        healthDomain: .bodyMass, clock: clock)
        let outcomes = try await service.syncUntilCaughtUp()

        XCTAssertEqual(outcomes.count, 1)
        XCTAssertEqual(try store.liveSampleCount(), 1)
        XCTAssertEqual(try service.currentAnchor(), [1])
    }

    /// A provider that claims more but hands back the same anchor would loop
    /// forever on the main screen's behalf. One page, then stop.
    func testCatchUpStopsWhenTheAnchorDoesNotMove() async throws {
        let (db, store, provider, clock) = try fixture()
        try await provider.requestAuthorisation(for: [.bodyMass])
        provider.enqueue(page(["a"], anchor: 1, hasMore: true), for: .bodyMass)
        provider.enqueue(page([], anchor: 1, hasMore: true), for: .bodyMass)
        provider.enqueue(page(["z"], anchor: 9, hasMore: false), for: .bodyMass)

        let service = HealthSyncService(db: db, provider: provider, writer: store,
                                        healthDomain: .bodyMass, clock: clock)
        let outcomes = try await service.syncUntilCaughtUp()

        XCTAssertEqual(outcomes.count, 2, "the stuck page is read once and the loop ends")
        XCTAssertEqual(try store.liveSampleCount(), 1)
        XCTAssertEqual(try service.currentAnchor(), [1])
    }

    func testCatchUpIsBoundedByMaxPages() async throws {
        let (db, store, provider, clock) = try fixture()
        try await provider.requestAuthorisation(for: [.bodyMass])
        for n in 1...5 {
            provider.enqueue(page(["p\(n)"], anchor: UInt8(n), hasMore: true), for: .bodyMass)
        }

        let service = HealthSyncService(db: db, provider: provider, writer: store,
                                        healthDomain: .bodyMass, clock: clock)
        let outcomes = try await service.syncUntilCaughtUp(maxPages: 2)

        XCTAssertEqual(outcomes.count, 2)
        XCTAssertEqual(try service.currentAnchor(), [2], "the rest waits for the next foreground")
    }

    /// The point of committing per page: a failure late in a long import keeps
    /// everything before it, and the next run resumes from the last good page
    /// instead of starting the whole history again.
    func testAFailedPageKeepsTheEarlierPages() async throws {
        let (db, store, provider, clock) = try fixture()
        try await provider.requestAuthorisation(for: [.bodyMass])
        provider.enqueue(page(["a", "b"], anchor: 1, hasMore: true), for: .bodyMass)
        provider.enqueue(page(["c"], anchor: 2, hasMore: false), for: .bodyMass)

        let service = HealthSyncService(db: db, provider: provider,
                                        writer: FailingOnCallWriter(store, failOn: 2),
                                        healthDomain: .bodyMass, clock: clock)
        do {
            _ = try await service.syncUntilCaughtUp()
            XCTFail("the second page's failure should surface")
        } catch is FailingOnCallWriter.Boom {}

        XCTAssertEqual(try store.liveSampleCount(), 2, "page one stays committed")
        XCTAssertEqual(try service.currentAnchor(), [1], "and the cursor stays at page one")
    }

    /// Existing change sets — and every existing caller — mean "this is all".
    func testAChangeSetIsCompleteUnlessItSaysOtherwise() {
        XCTAssertFalse(HealthChangeSet(added: [], deletedExternalIDs: [], nextAnchor: nil).hasMore)
    }
}
