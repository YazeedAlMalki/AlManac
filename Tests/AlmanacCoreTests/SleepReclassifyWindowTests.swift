import XCTest
@testable import AlmanacCore

/// SplitMix64, so a failing case can be run again from its seed.
private struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// A sleep page reads only the samples around the nights it touches. That must
/// give exactly what reading the whole record gives, so generated records are
/// synced in shuffled pages, with withdrawals, and after every page the stored
/// episodes are compared with a classification of everything at once.
final class SleepReclassifyWindowTests: XCTestCase {

    private let utc = TimeZone(identifier: "UTC")!
    private let clock = FixedClock(Date(timeIntervalSince1970: 1_790_000_000))
    private let firstMidnight = Date(timeIntervalSince1970: 1_735_689_600) // 2025-01-01 00:00 UTC

    /// Nights, naps, days with nothing, and gaps on both sides of the 30 minutes
    /// that split an episode.
    private func record(days: Int, using g: inout SeededGenerator) -> [HealthSample] {
        var samples: [HealthSample] = []
        func add(from start: Date, minutes: Int) -> Date {
            let end = start.addingTimeInterval(Double(minutes) * 60)
            samples.append(HealthSample(
                externalID: "s\(samples.count)", domain: .sleep, start: start, end: end, value: nil,
                unit: [SleepStage.asleepCore, .asleepREM, .awake].randomElement(using: &g)!.rawValue,
                sourceName: ["Apple Watch", "Other"].randomElement(using: &g)!))
            return end
        }
        for day in 0..<days where Int.random(in: 0..<10, using: &g) > 0 {
            for _ in 0..<Int.random(in: 1...2, using: &g) {
                // Seconds keep two starts from being equal, whose order nothing defines.
                var at = firstMidnight.addingTimeInterval(
                    Double(day) * 86_400 + Double(Int.random(in: 0..<86_400, using: &g)))
                for _ in 0..<Int.random(in: 1...8, using: &g) {
                    at = add(from: at, minutes: Int.random(in: 5...110, using: &g))
                        .addingTimeInterval([0, 60, 1_740, 1_800, 1_801, 1_860, 5_400].randomElement(using: &g)!)
                }
            }
        }
        var starts: Set<Date> = []
        return samples.filter { starts.insert($0.start).inserted }
    }

    /// Every episode a record should hold, worked out from all of it at once.
    private func expected(_ live: [HealthSample], _ timeModel: TimeModel) -> Set<String> {
        let grouped = SleepClassifier.groupIntoEpisodes(live.map {
            SleepStageSample(start: $0.start, end: $0.end, stage: SleepStage(rawValue: $0.unit!)!,
                             sourceApp: $0.sourceName, healthKitUUID: $0.externalID)
        })
        let days = grouped.map { timeModel.logicalDay($0.end) }
        var rows: Set<String> = []
        for day in Set(days) {
            let typed = SleepClassifier.assignTypes(episodes: grouped, primary: SleepClassifier.determinePrimary(
                episodes: grouped, anchor: day, timeModel: timeModel))
            for (episode, wakeDay) in zip(typed, days) where wakeDay == day {
                rows.insert([episode.healthKitUUIDs[0], StoredInstant.text(episode.start),
                             StoredInstant.text(episode.end), episode.type.rawValue, day.value].joined(separator: " "))
            }
        }
        return rows
    }

    private func stored(_ db: Database) throws -> Set<String> {
        Set(try db.query("""
        SELECT healthKitUUID, startTimestamp, endTimestamp, episodeType, logicalDay FROM sleep_episode;
        """).map { row in
            ["healthKitUUID", "startTimestamp", "endTimestamp", "episodeType", "logicalDay"]
                .map { row.string($0) ?? "nil" }.joined(separator: " ")
        })
    }

    func testReadingOnlyTheNightsTouchedGivesWhatReadingEverythingGives() throws {
        let timeModel = TimeModel(timeZone: utc)
        for seed in UInt64(1)...8 {
            var g = SeededGenerator(state: seed)
            let db = try TestDatabase()
            let bridge = SleepEpisodeHealthBridge(db: db, clock: clock, timeModel: timeModel, zone: ZoneContext(utc))
            var waiting = record(days: 30, using: &g)
            if seed % 4 > 1 { waiting.shuffle(using: &g) }
            var live: [HealthSample] = []
            var page = 0
            while !waiting.isEmpty || !live.isEmpty {
                page += 1
                let added = Array(waiting.prefix(Int.random(in: 0...60, using: &g)))
                waiting.removeFirst(added.count)
                // Withdrawals too, and at the end everything goes.
                live.shuffle(using: &g)
                let gone = Array(live.prefix(waiting.isEmpty ? max(live.count / 2, 1) : Int.random(in: 0...3, using: &g)))
                live.removeFirst(min(gone.count, live.count))
                live += added
                try db.transaction {
                    _ = try bridge.apply(HealthChangeSet(added: added, deletedExternalIDs: gone.map(\.externalID),
                                                         nextAnchor: nil), in: db)
                }
                let want = expected(live, timeModel), have = try stored(db)
                XCTAssertEqual(have.subtracting(want).sorted(), [], "seed \(seed), page \(page): stored, not expected")
                XCTAssertEqual(want.subtracting(have).sorted(), [], "seed \(seed), page \(page): expected, not stored")
                if have != want { return }
            }
        }
    }

    /// An episode is stored under its first sample. A page that adds to the end of
    /// a very long one has to read back to that sample, or it would store the
    /// tail as a second night. Generated records do not reach this.
    func testAddingToTheEndOfAVeryLongEpisodeKeepsItOneEpisode() throws {
        let timeModel = TimeModel(timeZone: utc)
        let db = try TestDatabase()
        let bridge = SleepEpisodeHealthBridge(db: db, clock: clock, timeModel: timeModel, zone: ZoneContext(utc))
        // Five days of six-hour stages with no break, the last one arriving alone.
        let stages = (0..<20).map { n in
            HealthSample(externalID: "s\(n)", domain: .sleep,
                         start: firstMidnight.addingTimeInterval(Double(n) * 21_600),
                         end: firstMidnight.addingTimeInterval(Double(n + 1) * 21_600),
                         value: nil, unit: SleepStage.asleepCore.rawValue, sourceName: "Apple Watch")
        }
        for page in [Array(stages.dropLast()), [stages[19]]] {
            _ = try bridge.apply(HealthChangeSet(added: page, deletedExternalIDs: [], nextAnchor: nil), in: db)
        }
        XCTAssertEqual(try stored(db), expected(stages, timeModel))
        XCTAssertEqual(try stored(db).count, 1)
    }
}
