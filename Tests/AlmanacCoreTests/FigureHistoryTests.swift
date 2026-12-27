import Foundation
import Testing
@testable import AlmanacCore

@Suite("Body figure on a date")
struct FigureHistoryTests {
    let db = try! TestDatabase()
    let time = TimeModel.riyadh()
    /// Stands in for the estimator: the weight itself, so a test can see which was used.
    var history: FigureHistory { FigureHistory(db: db, timeModel: time) { _, weight, _ in weight } }
    private func at(_ day: String) -> Date { ISO8601DateFormatter().date(from: "\(day)T09:00:00Z")! }

    private func log(_ type: BodyMeasurementType, _ cm: Double, _ day: String, _ side: BodyMeasurementSide? = nil) throws {
        try ProfileStore(db: db).updateBodyMeasurementTrackSides(side != nil)
        try BodyMeasurementStore(db: db, timeModel: time)
            .log(.init(measuredAt: at(day), measurementType: type, side: side, valueCm: cm))
    }

    private func weigh(_ kg: Double, _ day: String) throws {
        _ = try BodyCompositionMeasurementStore(db: db).log(BodyCompositionMeasurementDraft(
            metric: "weight", value: kg, unit: "kg", timestamp: at(day), source: "manual",
            timezoneOffset: 180, timezoneIdentifier: "Asia/Riyadh"), logicalDay: day)
    }

    private func value(_ type: BodyMeasurementType, _ day: String, _ side: BodyMeasurementSide? = nil) throws -> FigureValue? {
        try history.body(on: LogicalDay(day), showSides: side != nil)[FigurePart(type, side)]
    }

    @Test("A part keeps its last known size, with the day it was measured")
    func lastKnownKeepsItsDate() throws {
        try log(.waist, 90, "2026-10-01")
        try log(.waist, 88, "2026-10-10")
        #expect(try value(.waist, "2026-10-10") == .measured(88, LogicalDay("2026-10-10")))
        #expect(try value(.waist, "2026-10-20") == .lastKnown(88, LogicalDay("2026-10-10")))
        #expect(try value(.waist, "2026-10-09") == .lastKnown(90, LogicalDay("2026-10-01")))
    }

    @Test("Before its first reading a part is estimated from that day's weight")
    func beforeTheFirstReadingItIsEstimatedWithThatDaysWeight() throws {
        try weigh(80, "2026-09-01")
        try weigh(85, "2026-10-01")
        try log(.waist, 90, "2026-10-10")
        #expect(try value(.waist, "2026-09-20") == .estimated(80))
        #expect(try value(.waist, "2026-10-05") == .estimated(85))
    }

    @Test("With no weight by then, the earliest one is used, still as an estimate")
    func noEarlierWeightUsesTheEarliest() throws {
        #expect(try value(.neck, "2026-09-01") == nil)
        try weigh(85, "2026-10-01")
        try weigh(80, "2026-10-08")
        #expect(try value(.neck, "2026-09-01") == .estimated(85))
    }

    @Test("With one side measured, both use it")
    func oneSideFillsBoth() throws {
        try log(.arm, 34, "2026-10-01", .left)
        #expect(try value(.arm, "2026-10-01", .right) == .measured(34, LogicalDay("2026-10-01")))
        #expect(try value(.arm, "2026-10-01") == .measured(34, LogicalDay("2026-10-01")))
    }

    @Test("A newer reading without a side counts for both sides, and an older one does not hide a side")
    func unsidedReadingsCountForBothSides() throws {
        try log(.arm, 33, "2026-10-01")
        try log(.arm, 34, "2026-10-02", .left)
        #expect(try value(.arm, "2026-10-02", .left)?.cm == 34)
        #expect(try value(.arm, "2026-10-02", .right) == .lastKnown(33, LogicalDay("2026-10-01")))
        try log(.arm, 35, "2026-10-03")
        #expect(try value(.arm, "2026-10-03", .left)?.cm == 35)
        #expect(try value(.arm, "2026-10-03", .right)?.cm == 35)
    }

    @Test("Without sides a part is the average of the two, as old as the older one")
    func symmetricalIsTheAverage() throws {
        try log(.arm, 34, "2026-10-01", .left)
        try log(.arm, 36, "2026-10-05", .right)
        #expect(try value(.arm, "2026-10-05") == .lastKnown(35, LogicalDay("2026-10-01")))
    }

    @Test("A part estimated on either date has no difference in cm")
    func anEstimateNeverGivesACmDifference() throws {
        try weigh(85, "2026-09-01")
        try log(.waist, 90, "2026-10-01")
        try log(.chest, 100, "2026-09-01")
        try log(.waist, 88, "2026-10-10")
        let early = try history.differences(from: LogicalDay("2026-09-10"), to: LogicalDay("2026-10-10"), showSides: false)
        #expect(early[FigurePart(.waist)] == .notMeasuredOnBothDates)
        #expect(early[FigurePart(.neck)] == .notMeasuredOnBothDates)
        #expect(early[FigurePart(.chest)] == .cm(0))
        #expect(early.count == 9)
        let later = try history.differences(from: LogicalDay("2026-10-01"), to: LogicalDay("2026-10-10"), showSides: false)
        #expect(later[FigurePart(.waist)] == .cm(-2))
    }

    @Test("The days are those with a reading, oldest first, and today")
    func daysWithReadings() throws {
        #expect(try history.days(now: at("2026-10-20")) == [LogicalDay("2026-10-20")])
        try log(.forearm, 28, "2026-10-12")
        try log(.waist, 90, "2026-10-01")
        try log(.chest, 100, "2026-10-01")
        try log(.waist, 90, "2026-11-01")
        #expect(try history.days(now: at("2026-10-20")).map(\.value) == ["2026-10-01", "2026-10-12", "2026-10-20"])
    }
}
