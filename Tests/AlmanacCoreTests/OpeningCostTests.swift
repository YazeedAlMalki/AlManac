import Foundation
import Testing
@testable import AlmanacCore

/// What the app does each time it opens, on a phone with years of records.
///
/// Compared with other work on the same thread, never with a clock: a slow or
/// busy machine slows both sides alike.
@Suite("What opening the app costs", .serialized)
struct OpeningCostTests {
    /// Processor seconds this thread spends on `work`, the least of three goes.
    private func cost(_ work: () throws -> Void) rethrows -> Double {
        func now() -> Double {
            var t = timespec()
            clock_gettime(CLOCK_THREAD_CPUTIME_ID, &t)
            return Double(t.tv_sec) + Double(t.tv_nsec) / 1e9
        }
        return try (0..<3).map { _ in
            let start = now()
            try work()
            return now() - start
        }.min() ?? 0
    }

    /// The readiness average reads four weeks of heart records: 5,155 for the
    /// owner, whose watch notes HRV 180 times a day. A date formatter built for
    /// each date was three quarters of what the app did while it opened, three
    /// times over, and froze Save in Profile (2026-12-31).
    @Test("Heart records are read without building a formatter for each date")
    func heartRecords() throws {
        let db = try TestDatabase()
        let store = VitalsRecordStore(db: db)
        let rows = 1_500
        try db.transaction {
            for i in 0..<rows {
                try store.record(VitalsRecordDraft(metric: "hrv", value: 50, unit: "ms",
                                                   timestamp: Date(timeIntervalSince1970: 1_790_000_000 + Double(i)),
                                                   source: "healthkit"), logicalDay: "2026-09-21")
            }
        }
        var read = 0
        let reading = try cost { read = try store.records(metric: "hrv", logicalDays: ["2026-09-21"]).count }
        #expect(read == rows)
        let formatters = cost {
            for _ in 0..<rows * 2 {
                let f = ISO8601DateFormatter()
                f.formatOptions = [.withInternetDateTime]
                _ = f.date(from: "2026-09-21T13:46:40Z")
            }
        }
        #expect(reading < formatters / 2, "reading \(reading) s, a formatter for each date \(formatters) s")
    }

    /// It needs each reading's day and value, not the two dates of each.
    @Test("The readiness average does not turn the dates of its readings into dates")
    func readinessAverage() throws {
        let db = try TestDatabase()
        let store = VitalsRecordStore(db: db)
        let days = ["2026-09-20", "2026-09-21"]
        try db.transaction {
            for i in 0..<1_500 {
                for metric in ["hrv", "rhr"] {
                    try store.record(VitalsRecordDraft(metric: metric, value: Double(50 + i % 7), unit: "ms",
                                                       timestamp: Date(timeIntervalSince1970: 1_790_000_000 + Double(i)),
                                                       source: "healthkit"), logicalDay: days[i % 2])
                }
            }
        }
        var baseline = ReadinessBaseline()
        let averaging = try cost {
            baseline = try ReadinessBaselineService(db: db, timeModel: TimeModel(timeZone: .gmt))
                .resolve(for: LogicalDay(days[1])).baseline
        }
        let reading = try cost {
            for metric in ["hrv", "rhr"] { _ = try store.records(metric: metric, logicalDays: days) }
        }
        #expect(baseline.hrv != nil && baseline.hrv == baseline.restingHeartRate)
        #expect(averaging < reading / 2, "averaging \(averaging) s, reading the whole records \(reading) s")
    }

    /// Profile draws the list each time anything in it changes.
    @Test("The list of sports names each sport once, not at every comparison")
    func sports() {
        let naming = cost { for sport in SportList.all { _ = WorkoutActivity.displayName(forStored: sport) } }
        let listing = cost { _ = SportList.choices(besides: ["Padel"]) }
        #expect(listing < naming * 2, "listing \(listing) s, naming each once \(naming) s")
    }

    #if canImport(CryptoKit)
    /// The bundled food file, 27 MB, is checked against its digest each time the
    /// app opens.
    @Test("The food file is checked with the system's hashing, not the portable one")
    func digest() throws {
        // Past one read, so the pieces have to join up.
        let bytes = (0..<(1 << 20) + 1_234).map { UInt8(truncatingIfNeeded: $0 &* 31) }
        let path = NSTemporaryDirectory() + "digest-\(UUID().uuidString)"
        try Data(bytes).write(to: URL(fileURLWithPath: path))
        defer { try? FileManager.default.removeItem(atPath: path) }
        var (checked, expected) = ("", "")
        let checking = try cost { checked = try SHA256File.hex(ofFileAt: path) }
        let portable = cost {
            var hasher = SHA256()
            hasher.update(bytes)
            expected = hasher.finalize().map { String(format: "%02x", $0) }.joined()
        }
        #expect(checked == expected)
        #expect(checking < portable / 4, "checking \(checking) s, the portable hashing \(portable) s")
    }
    #endif
}
