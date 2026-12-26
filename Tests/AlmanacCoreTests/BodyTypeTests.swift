import Foundation
import Testing
@testable import AlmanacCore

@Suite("Body type")
struct BodyTypeTests {
    let db = try! TestDatabase()
    let time = TimeModel.riyadh()
    let start = ISO8601DateFormatter().date(from: "2026-10-01T08:00:00Z")!
    var types: BodyTypeStore { BodyTypeStore(db: db, timeModel: time) }
    private func day(_ n: Double) -> Date { start.addingTimeInterval(n * 86_400) }

    /// Body fat readings, one a day from `first`.
    private func bodyFat(_ values: [Double], from first: Double) throws {
        let store = BodyCompositionMeasurementStore(db: db)
        for (index, value) in values.enumerated() {
            let when = day(first + Double(index))
            _ = try store.log(BodyCompositionMeasurementDraft(
                metric: "body_fat_pct", value: value, unit: "%", timestamp: when, source: "manual",
                timezoneOffset: 180, timezoneIdentifier: "Asia/Riyadh"), logicalDay: time.logicalDay(when).value)
        }
    }

    private func check(_ n: Double) throws -> BodyTypeCheck.Result {
        try BodyTypeCheck(db: db, timeModel: time).evaluate(now: day(n))
    }

    @Test("Three readings averaging five points away ask", arguments: [[25.0, 25, 25], [24, 25, 26], [15, 15, 15]])
    func threeReadingsFivePointsAwayAsk(values: [Double]) throws {
        try bodyFat([20], from: 0)
        try types.choose(.average, at: day(0.5))
        try bodyFat(values, from: 1)
        #expect(try check(4) == .askForNewType)
    }

    @Test("An average of 4.9 points away does not")
    func fourPointNineDoesNot() throws {
        try bodyFat([20], from: 0)
        try types.choose(.average, at: day(0.5))
        try bodyFat([24.9, 24.9, 24.9], from: 1)
        #expect(try check(4) == .nothing)
    }

    @Test("Readings more than 28 days old do not count")
    func oldReadingsDoNotCount() throws {
        try bodyFat([20], from: 0)
        try types.choose(.average, at: day(0.5))
        try bodyFat([25, 25, 25], from: 1)
        #expect(try check(40) == .nothing)
    }

    @Test("One dramatic reading asks for another")
    func oneDramaticReadingAsksForAnother() throws {
        try bodyFat([20], from: 0)
        try types.choose(.average, at: day(0.5))
        try bodyFat([27], from: 1)
        #expect(try check(2) == .askForAnotherReading)
    }

    @Test("A dramatic reading confirmed by the next one asks for a new type")
    func aConfirmedDramaticReadingAsks() throws {
        try bodyFat([20], from: 0)
        try types.choose(.average, at: day(0.5))
        try bodyFat([27, 26], from: 1)
        #expect(try check(3) == .askForNewType)
    }

    @Test("Five points up, then five points down, confirms nothing")
    func oppositeReadingsDoNotConfirm() throws {
        try bodyFat([20], from: 0)
        try types.choose(.average, at: day(0.5))
        try bodyFat([27, 13], from: 1)
        #expect(try check(3) == .askForAnotherReading)
    }

    @Test("One mistyped reading in three asks for another reading, not a new type")
    func oneTypoInThreeDoesNotAskForANewType() throws {
        try bodyFat([20], from: 0)
        try types.choose(.average, at: day(0.5))
        try bodyFat([20, 20, 40], from: 1)
        #expect(try check(4) == .askForAnotherReading)
    }

    @Test("Once the next reading is normal again, the mistyped one is forgotten")
    func aTypoAlreadyCheckedAsksNothing() throws {
        try bodyFat([20], from: 0)
        try types.choose(.average, at: day(0.5))
        try bodyFat([20, 40, 20], from: 1)
        #expect(try check(4) == .nothing)
    }

    @Test("After keeping the type, later readings are compared with the new value")
    func keepMyTypeComparesFromTheNewValue() throws {
        try bodyFat([20], from: 0)
        try types.choose(.muscular, at: day(0.5))
        try bodyFat([26, 26, 26], from: 1)
        #expect(try check(4) == .askForNewType)
        try types.keepCurrent(at: day(4))
        #expect(try types.type(on: time.logicalDay(day(4))) == .muscular)
        #expect(try check(5) == .nothing)
        try bodyFat([28, 28, 28], from: 5)
        #expect(try check(8) == .nothing)
        try bodyFat([32, 32], from: 8)
        #expect(try check(10) == .askForNewType)
    }

    @Test("With no reading yet when the type was chosen, the first later one is the baseline")
    func theFirstLaterReadingIsTheBaseline() throws {
        try types.choose(.average, at: day(0))
        #expect(try check(1) == .nothing)
        try bodyFat([30], from: 1)
        #expect(try check(2) == .nothing)
        try bodyFat([36, 36], from: 2)
        #expect(try check(4) == .askForNewType)
    }

    @Test("The baseline is the average of the last 28 days when there are three readings")
    func theBaselineIsAnAverage() throws {
        try bodyFat([19, 20, 24], from: 0)
        try types.choose(.average, at: day(3))
        try bodyFat([26, 26], from: 4)
        #expect(try check(6) == .askForNewType) // 5 from the average, 21; only 2 from the latest, 24.
    }

    @Test("Body fat alone never changes the type, and nobody is asked before choosing one")
    func bodyFatAloneNeverChangesTheType() throws {
        try bodyFat([20, 40, 40, 40], from: 0)
        #expect(try check(5) == .nothing)
        try types.choose(.lean, at: day(5))
        try bodyFat([10, 10, 10], from: 6)
        #expect(try check(9) == .askForNewType)
        #expect(try types.type(on: time.logicalDay(day(9))) == .lean)
    }

    @Test("A date uses the type in force that day; before the first choice, the first one")
    func theTypeOnADate() throws {
        #expect(try types.type(on: LogicalDay("2026-10-01")) == nil)
        try types.choose(.higherBodyFat, at: day(1))
        try types.choose(.average, at: day(10))
        #expect(try types.type(on: LogicalDay("2026-09-01")) == .higherBodyFat)
        #expect(try types.type(on: LogicalDay("2026-10-10")) == .higherBodyFat)
        #expect(try types.type(on: LogicalDay("2026-10-11")) == .average)
    }
}
