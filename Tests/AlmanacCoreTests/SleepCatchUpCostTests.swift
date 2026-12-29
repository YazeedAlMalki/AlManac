import XCTest
import CSQLite
@testable import AlmanacCore

/// Counts the rows of one table SQLite hands back on one connection, using
/// SQLite's own trace hook, so nothing in the app has to count for the test.
private final class RowCounter {
    private(set) var rows = 0
    private let db: Database
    private let clause: String

    init(_ db: Database, table: String) {
        self.db = db
        self.clause = "FROM \(table)"
        sqlite3_trace_v2(db.rawHandle, UInt32(SQLITE_TRACE_ROW), { _, context, statement, _ in
            guard let context, let statement,
                  let sql = sqlite3_sql(OpaquePointer(statement)) else { return 0 }
            let counter = Unmanaged<RowCounter>.fromOpaque(context).takeUnretainedValue()
            if String(cString: sql).contains(counter.clause) { counter.rows += 1 }
            return 0
        }, Unmanaged.passUnretained(self).toOpaque())
    }

    deinit { sqlite3_trace_v2(db.rawHandle, 0, nil, nil) }
}

/// Opening the app after weeks away brings in weeks of sleep in one page, and
/// one page is one transaction. Every night used to read and parse every cycle
/// in the record, at least twice, with that transaction open; the main thread
/// waited on it and iOS closed the app (0x8BADF00D, owner's iPhone, 2026-12-28).
///
/// These count rows rather than time anything, so a busy machine cannot fail
/// them. All data is generated.
final class SleepCatchUpCostTests: XCTestCase {

    private let utc = TimeZone(identifier: "UTC")!
    private let clock = FixedClock(Date(timeIntervalSince1970: 1_790_000_000))
    /// 07:00 UTC on 2025-01-01, the first generated wake.
    private let firstWake = Date(timeIntervalSince1970: 1_735_714_800)

    private func wake(_ night: Int) -> Date { firstWake.addingTimeInterval(Double(night) * 86_400) }

    /// One eight-hour night in two stages, waking at 07:00 UTC.
    private func samples(forNight night: Int) -> [HealthSample] {
        let end = wake(night), start = end.addingTimeInterval(-8 * 3600)
        let middle = start.addingTimeInterval(4 * 3600)
        return [(start, middle, SleepStage.asleepCore), (middle, end, .asleepREM)].enumerated().map {
            HealthSample(externalID: "n\(night)-\($0.offset)", domain: .sleep,
                         start: $0.element.0, end: $0.element.1,
                         value: nil, unit: $0.element.2.rawValue, sourceName: "Apple Watch")
        }
    }

    /// A record that already holds `nights` nights, each with its samples, its
    /// primary episode and its cycle, closed by the next one. Written straight
    /// through the stores: going through the sync would pay the very cost under
    /// test.
    private func database(withNights nights: Int) throws -> Database {
        let db = try TestDatabase()
        let zone = ZoneContext(utc)
        let sampleStore = HealthSampleStore(db: db, healthDomain: .sleep, clock: clock, zone: zone)
        let episodes = SleepEpisodeStore(db: db, clock: clock)
        let cycles = ReadinessCycleStore(db: db, clock: clock)
        let timeModel = TimeModel(timeZone: utc)
        try db.transaction {
            for night in 0..<nights {
                let stages = samples(forNight: night)
                try sampleStore.apply(HealthChangeSet(added: stages, deletedExternalIDs: [],
                                                      nextAnchor: nil), in: db)
                let day = timeModel.logicalDay(wake(night)).value
                let episode = try episodes.upsert(
                    SleepEpisode(start: stages[0].start, end: wake(night), type: .primary,
                                 source: .healthkit, asleepMinutes: 480, sourceApp: "Apple Watch",
                                 healthKitUUIDs: stages.map(\.externalID)),
                    timezoneOffset: 0, logicalDay: day)
                let cycle = try cycles.createCycle(anchorDate: day, primaryWakeTimestamp: wake(night),
                                                   cycleStartTimestamp: wake(night),
                                                   primarySleepEpisodeId: episode)
                if night + 1 < nights {
                    try cycles.closeCycle(id: cycle, cycleEndTimestamp: wake(night + 1))
                }
            }
        }
        return db
    }

    /// Syncs `nights` nights that follow the `history` already stored, the way
    /// the app does.
    private func catchUp(_ db: Database, after history: Int, nights: Int) async throws {
        let provider = FakeHealthProvider()
        try await provider.requestAuthorisation(for: [.sleep])
        provider.enqueue(HealthChangeSet(added: (history..<(history + nights)).flatMap(samples(forNight:)),
                                         deletedExternalIDs: [], nextAnchor: [1]), for: .sleep)
        let bridge = SleepEpisodeHealthBridge(db: db, clock: clock, timeModel: TimeModel(timeZone: utc),
                                              zone: ZoneContext(utc))
        _ = try await HealthSyncService(db: db, provider: provider, writer: bridge,
                                        healthDomain: .sleep, clock: clock).syncUntilCaughtUp()
    }

    private func rowsRead(of table: String, catchingUp nights: Int, after history: Int) async throws -> Int {
        let db = try database(withNights: history)
        let counter = RowCounter(db, table: table)
        try await catchUp(db, after: history, nights: nights)
        return counter.rows
    }

    /// Five weeks of sleep must cost the same to link whether the record behind
    /// it is three weeks long or most of a year.
    func testCatchingUpDoesNotReadMoreCyclesBecauseTheRecordIsLonger() async throws {
        let short = try await rowsRead(of: "readiness_cycle", catchingUp: 35, after: 20)
        let long = try await rowsRead(of: "readiness_cycle", catchingUp: 35, after: 300)
        XCTAssertGreaterThan(short, 0, "the counter saw nothing, so the comparison would prove nothing")
        XCTAssertEqual(long, short, "each night read cycles it has nothing to do with")
    }

    /// The same for the stage samples, and for an ordinary morning too: every
    /// page used to read every sample ever synced, with the file locked. A record
    /// of 1,000 nights cost one new night 4.5 s of work on the owner's iMac, and
    /// whatever is saved on a screen meanwhile waits for it.
    func testOneNewNightDoesNotReadMoreSamplesBecauseTheRecordIsLonger() async throws {
        let short = try await rowsRead(of: "health_sample", catchingUp: 1, after: 20)
        let long = try await rowsRead(of: "health_sample", catchingUp: 1, after: 300)
        XCTAssertGreaterThan(short, 0, "the counter saw nothing, so the comparison would prove nothing")
        XCTAssertEqual(long, short, "one night read samples it has nothing to do with")
    }

    /// The same catch-up, checked for what it leaves behind: one cycle per
    /// night, each holding its own episode and ending where the next begins.
    func testCatchingUpStillLinksEveryNightToItsNeighbours() async throws {
        let db = try database(withNights: 20)
        try await catchUp(db, after: 20, nights: 35)

        let cycles = try ReadinessCycleStore(db: db).allCycles().sorted { $0.anchorDate < $1.anchorDate }
        XCTAssertEqual(cycles.map(\.cycleStartTimestamp), (0..<55).map { wake($0) })
        XCTAssertEqual(cycles.map(\.cycleEndTimestamp), (1..<55).map { wake($0) } + [nil])
        let episodes = try SleepEpisodeStore(db: db)
        for cycle in cycles {
            XCTAssertEqual(try episodes.episodes(for: cycle.anchorDate).map(\.id),
                           [try XCTUnwrap(cycle.primarySleepEpisodeId)])
        }
    }
}
