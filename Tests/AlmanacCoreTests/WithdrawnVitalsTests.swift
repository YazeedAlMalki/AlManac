import Testing
import Foundation
@testable import AlmanacCore

/// A reading Apple Health took back must not count anywhere.
///
/// `VitalsRecordHealthBridge` keeps the row and sets `deletedAt`, so every read
/// has to leave it out. These readings arrive and are withdrawn through the
/// bridge, as a sync does it, rather than by setting the column here.
@Suite("Vitals withdrawn by Apple Health")
struct WithdrawnVitalsTests {
    let db = try! TestDatabase()
    let timeModel = TimeModel.riyadh()
    let today = LogicalDay("2025-09-30")

    // MARK: - Helpers

    /// `hour` o'clock in Riyadh on `day`.
    private func at(_ hour: Int, _ day: String) -> Date {
        ISO8601DateFormatter().date(from: "\(day)T\(String(format: "%02d", hour)):00:00+03:00")!
    }

    private func sync(added: [HealthSample] = [], withdrawn: [String] = []) throws {
        let bridge = VitalsRecordHealthBridge(
            db: db, timeModel: timeModel, zone: ZoneContext(timeModel.timeZone))
        try bridge.apply(
            HealthChangeSet(added: added, deletedExternalIDs: withdrawn, nextAnchor: nil), in: db)
    }

    private func reading(_ id: String, _ domain: HealthDomain, _ value: Double,
                         on day: String, at hour: Int = 8) -> HealthSample {
        HealthSample(externalID: id, domain: domain, start: at(hour, day), end: at(hour, day),
                     value: value, unit: nil)
    }

    private func resolve() throws -> ReadinessBaselineResolution {
        try ReadinessBaselineService(db: db, timeModel: timeModel, clock: FixedClock(at(12, today.value)))
            .resolve(for: today)
    }

    // MARK: - Readiness

    @Test("A withdrawn reading does not move the readiness average",
          arguments: [HealthDomain.heartRate, .hrv])
    func averageLeavesOutWithdrawn(domain: HealthDomain) throws {
        let days = ["2025-09-27", "2025-09-28", "2025-09-29"]
        try sync(added: days.flatMap {
            [reading("rhr-\($0)", .heartRate, 60, on: $0), reading("hrv-\($0)", .hrv, 60, on: $0)]
        })
        try sync(added: [reading("wrong", domain, 120, on: "2025-09-28", at: 9)])
        try sync(withdrawn: ["wrong"])

        let baseline = try resolve().baseline
        #expect(baseline.restingHeartRate == 60)
        #expect(baseline.hrv == 60)
    }

    @Test("A day is not valid on the strength of a withdrawn reading",
          arguments: ["rhr", "hrv"])
    func withdrawnReadingMakesNoValidDay(withdrawn: String) throws {
        for day in ["2025-09-28", "2025-09-29"] {
            try sync(added: [reading("rhr-\(day)", .heartRate, 60, on: day),
                             reading("hrv-\(day)", .hrv, 60, on: day)])
        }
        #expect(try resolve().validDayCount == 2)

        // §9.7 wants both, so losing either one is enough.
        try sync(withdrawn: ["\(withdrawn)-2025-09-29"])
        #expect(try resolve().validDayCount == 1)
    }

    @Test("A day whose withdrawn reading was replaced is still valid")
    func replacedReadingKeepsTheDay() throws {
        try sync(added: [reading("old", .heartRate, 90, on: "2025-09-29"),
                         reading("hrv", .hrv, 60, on: "2025-09-29")])
        try sync(added: [reading("new", .heartRate, 60, on: "2025-09-29")], withdrawn: ["old"])

        let resolution = try resolve()
        #expect(resolution.validDayCount == 1)
        #expect(resolution.baseline.restingHeartRate == 60)
    }

    // MARK: - Insights

    @Test("A withdrawn reading is not in an insight series, and a day left with none is absent")
    func seriesLeavesOutWithdrawn() throws {
        try sync(added: [reading("kept", .heartRate, 60, on: "2025-09-28"),
                         reading("wrong", .heartRate, 120, on: "2025-09-28", at: 9),
                         reading("only", .heartRate, 70, on: "2025-09-29")])
        try sync(withdrawn: ["wrong", "only"])

        let series = try InsightSeriesBuilder(db: db, timeModel: timeModel)
            .series(for: .restingHeartRate, fromDay: "2025-09-28", toDay: "2025-09-30")
        #expect(series.values == ["2025-09-28": 60])
    }

    @Test("Withdrawn steps are not added to a day's steps for its badges")
    func badgeStepsLeaveOutWithdrawn() throws {
        try sync(added: [reading("kept", .steps, 4_000, on: "2025-09-29"),
                         reading("wrong", .steps, 9_000, on: "2025-09-29", at: 9)])
        try sync(withdrawn: ["wrong"])

        let query = InsightsQuery(db: db, timeModel: timeModel, clock: FixedClock(at(12, today.value)))
        #expect(try query.achievementInputs(for: "2025-09-29").steps == 4_000)
    }
}
