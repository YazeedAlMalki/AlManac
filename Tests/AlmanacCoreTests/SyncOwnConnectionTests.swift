import XCTest
@testable import AlmanacCore

/// Runs `during` inside the page's transaction, once the page's rows are written
/// and before anything commits.
private final class PageWriter: HealthSampleWriting, @unchecked Sendable {
    private let inner: any HealthSampleWriting
    private let during: () throws -> Void
    init(_ inner: any HealthSampleWriting, during: @escaping () throws -> Void) {
        self.inner = inner
        self.during = during
    }
    func apply(_ changeSet: HealthChangeSet, in db: Database) throws -> HealthApplyCounts {
        let counts = try inner.apply(changeSet, in: db)
        try during()
        return counts
    }
}

private final class Counter: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0
    var value: Int { lock.lock(); defer { lock.unlock() }; return count }
    func add() { lock.lock(); count += 1; lock.unlock() }
}

/// A Health sync writes page by page, each page one transaction, off the main
/// thread. On the app's own connection every write made on a screen meanwhile
/// joined that transaction, and a page that failed took the entry with it, after
/// the screen had said it was saved. The sync now writes through a connection of
/// its own (owner's choice, 2026-12-29).
///
/// These need a file: an in-memory database lives inside its one connection.
final class SyncOwnConnectionTests: XCTestCase {

    private struct Boom: Error {}
    private var directory: URL!
    private let clock = FixedClock(Date(timeIntervalSince1970: 1_772_000_000))

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("SyncOwnConnection-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try FileManager.default.removeItem(at: directory)
    }

    private func appDatabase(_ name: String = "almanac.sqlite") throws -> Database {
        let db = try Database(path: directory.appendingPathComponent(name).path)
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        return db
    }

    private func page(_ number: Int, hasMore: Bool = false) -> HealthChangeSet {
        let date = Date(timeIntervalSince1970: 1_772_000_000 + Double(number) * 60)
        return HealthChangeSet(
            added: [HealthSample(externalID: "s\(number)", domain: .bodyMass, start: date, end: date,
                                 value: 80, unit: "kg", sourceName: "Scale")],
            deletedExternalIDs: [], nextAnchor: [UInt8(number)], hasMore: hasMore)
    }

    private func provider(_ pages: [HealthChangeSet]) async throws -> FakeHealthProvider {
        let provider = FakeHealthProvider()
        try await provider.requestAuthorisation(for: [.bodyMass])
        for page in pages { provider.enqueue(page, for: .bodyMass) }
        return provider
    }

    /// Saves a mood from another thread, as a screen does, once `pageIsOpen`.
    private func saveMood(in db: Database, when pageIsOpen: DispatchSemaphore,
                          then done: @escaping @Sendable () -> Void) async throws {
        let moods = MoodLogStore(db: db, clock: clock)
        try await withCheckedThrowingContinuation { (caller: CheckedContinuation<Void, Error>) in
            DispatchQueue.global().async {
                pageIsOpen.wait()
                let result = Result {
                    _ = try moods.log(MoodLogDraft(score: 7, timestamp: Date(timeIntervalSince1970: 1_772_000_000)),
                                      logicalDay: "2026-02-25")
                }
                done()
                caller.resume(with: result)
            }
        }
    }

    private func moodCount(_ db: Database) throws -> Int64? {
        try db.query("SELECT COUNT(*) AS n FROM mood_log;").first?.int("n")
    }

    func testAnEntrySavedDuringAPageThatFailsIsKept() async throws {
        let db = try appDatabase()
        let sync = try db.separateConnection()
        let provider = try await provider([page(1)])
        let pageIsOpen = DispatchSemaphore(value: 0), saved = DispatchSemaphore(value: 0)
        let writer = PageWriter(HealthSampleStore(db: sync, clock: clock)) {
            pageIsOpen.signal()
            // Long enough for a save that joins the page to finish first. One that
            // waits its turn cannot, so this times out and the page fails anyway.
            _ = saved.wait(timeout: .now() + 0.5)
            throw Boom()
        }
        async let mood: Void = saveMood(in: db, when: pageIsOpen) { saved.signal() }
        do {
            _ = try await HealthSyncService(db: sync, provider: provider, writer: writer, clock: clock).syncOnce()
            XCTFail("the page was meant to fail")
        } catch is Boom {}
        try await mood

        XCTAssertEqual(try moodCount(db), 1, "the screen said saved, and the failed page undid it")
        XCTAssertEqual(try HealthSampleStore(db: db, clock: clock).liveSampleCount(), 0)
    }

    func testAScreenNeverReadsAPageThatHasNotCommitted() async throws {
        let db = try appDatabase()
        let sync = try db.separateConnection()
        let provider = try await provider([page(1)])
        let screen = HealthSampleStore(db: db, clock: clock)
        var seen: Int?
        let writer = PageWriter(HealthSampleStore(db: sync, clock: clock)) { seen = try screen.liveSampleCount() }

        _ = try await HealthSyncService(db: sync, provider: provider, writer: writer, clock: clock).syncOnce()

        XCTAssertEqual(seen, 0, "half a page was on screen")
        XCTAssertEqual(try screen.liveSampleCount(), 1, "and all of it once committed")
    }

    /// Two connections take turns at the file, and SQLite's turn-taking is not a
    /// queue: a waiting write looks again every 0.1 s. A long import that began
    /// its next page at once would be holding the file at every look, and the
    /// entry would wait for the whole import, or fail after five seconds.
    func testAnEntryWaitsForAPageAndNotForTheWholeImport() async throws {
        let db = try appDatabase()
        let sync = try db.separateConnection()
        let pages = 30
        let provider = try await provider((1...pages).map { page($0, hasMore: $0 < pages) })
        let pageIsOpen = DispatchSemaphore(value: 0), started = Counter(), startedWhenSaved = Counter()
        let writer = PageWriter(HealthSampleStore(db: sync, clock: clock)) {
            started.add()
            if started.value == 2 { pageIsOpen.signal() }
            Thread.sleep(forTimeInterval: 0.05)
        }
        async let mood: Void = saveMood(in: db, when: pageIsOpen) {
            for _ in 0..<started.value { startedWhenSaved.add() }
        }
        let outcomes = try await HealthSyncService(db: sync, provider: provider, writer: writer,
                                                   clock: clock).syncUntilCaughtUp()
        try await mood

        XCTAssertEqual(outcomes.count, pages)
        XCTAssertEqual(try moodCount(db), 1)
        XCTAssertLessThan(startedWhenSaved.value, pages, "the entry waited for the whole import")
    }

    /// The app builds these same writers on the sync's connection. One of them
    /// writing through another connection would wait on the page it is part of.
    func testEveryDomainsWriterWorksOnTheSyncsConnection() async throws {
        let db = try appDatabase()
        let sync = try db.separateConnection()
        let zone = ZoneContext(TimeZone(identifier: "UTC")!), time = TimeModel(timeZone: TimeZone(identifier: "UTC")!)
        let start = Date(timeIntervalSince1970: 1_772_000_000)
        let vitals = VitalsRecordHealthBridge(db: sync, clock: clock, timeModel: time, zone: zone)
        let body = BodyCompositionMeasurementHealthBridge(db: sync, clock: clock, timeModel: time, zone: zone)
        let cases: [(HealthDomain, Double?, String?, any HealthSampleWriting, String)] = [
            (.sleep, nil, SleepStage.asleepCore.rawValue,
             SleepEpisodeHealthBridge(db: sync, clock: clock, timeModel: time, zone: zone), "sleep_episode"),
            (.workouts, 300, nil,
             WorkoutSessionHealthBridge(db: sync, clock: clock, timeModel: time, zone: zone), "workoutSession"),
            (.heartRate, 60, "bpm", vitals, "vitals_record"),
            (.bodyMass, 80, "kg", body, "body_composition_measurement"),
            (.waistCircumference, 85, "cm", BodyMeasurementHealthBridge(timeModel: time), "body_measurement"),
            (.water, 250, "ml", HydrationStore(db: sync), "hydration_log"),
        ]
        for (domain, value, unit, writer, table) in cases {
            let provider = FakeHealthProvider()
            try await provider.requestAuthorisation(for: [domain])
            provider.enqueue(HealthChangeSet(
                added: [HealthSample(externalID: "x-\(domain.rawValue)", domain: domain, start: start,
                                     end: start.addingTimeInterval(3600), value: value, unit: unit,
                                     sourceName: "Watch")],
                deletedExternalIDs: [], nextAnchor: [1]), for: domain)
            _ = try await HealthSyncService(db: sync, provider: provider, writer: writer,
                                            healthDomain: domain, clock: clock).syncUntilCaughtUp()
            XCTAssertEqual(try db.query("SELECT COUNT(*) AS n FROM \(table);").first?.int("n"), 1,
                           "\(domain.rawValue) did not reach the app's connection")
        }
    }

    /// Restoring copies a whole backup over the open file, with the sync's
    /// connection still open beside it.
    func testASyncAfterARestoreWritesIntoTheRestoredRecord() async throws {
        let source = try appDatabase("source.sqlite")
        _ = try MoodLogStore(db: source, clock: clock).log(
            MoodLogDraft(score: 3, timestamp: clock.now), logicalDay: "2026-02-25")
        let backup = directory.appendingPathComponent("b.almanac-backup").path
        try BackupService(db: source, clock: clock).writeBundle(to: backup, documentsRoot: nil)

        let db = try appDatabase()
        let sync = try db.separateConnection()
        let writer = HealthSampleStore(db: sync, clock: clock)
        let provider = try await provider([page(1), page(2)])
        let service = HealthSyncService(db: sync, provider: provider, writer: writer, clock: clock)
        _ = try await service.syncOnce()
        try BackupService(db: db, clock: clock).restoreBundle(at: backup)

        XCTAssertEqual(try moodCount(sync), 1, "the sync's connection still sees the record from before")
        XCTAssertNil(try service.currentAnchor(), "and the cursor from before")
        _ = try await service.syncOnce()
        XCTAssertEqual(try HealthSampleStore(db: db, clock: clock).liveSampleCount(), 1)
        XCTAssertEqual(try moodCount(db), 1)
        XCTAssertEqual(try db.query("PRAGMA integrity_check;").first?.string("integrity_check"), "ok")
    }

    func testOnlyAFileCanHaveASecondConnection() throws {
        let file = try appDatabase()
        XCTAssertFalse(try file.separateConnection() === file)
        let memory = try Database.inMemory()
        XCTAssertTrue(try memory.separateConnection() === memory,
                      "a second in-memory connection would be a different, empty database")
    }
}
