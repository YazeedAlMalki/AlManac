import Foundation
import Testing
@testable import AlmanacCore

/// Logging from the body figure: the second reading of a point on one logical
/// day corrects the first, instead of adding a row as the Log form does.
@Suite("Logging from the body figure")
struct FigureLoggingTests {
    let db = try! TestDatabase()
    var store: BodyMeasurementStore { BodyMeasurementStore(db: db, timeModel: .riyadh()) }
    private func at(_ text: String) -> Date { ISO8601DateFormatter().date(from: text)! }
    private let evening = "2026-10-14T23:00:00+03:00"

    @Test("The same logical day corrects, even after midnight")
    func sameLogicalDayCorrects() throws {
        let first = try store.logFromFigure(.init(measuredAt: at(evening), measurementType: .chest, valueCm: 100, note: "kept"))
        let second = try store.logFromFigure(.init(measuredAt: at("2026-10-15T03:30:00+03:00"), measurementType: .chest, valueCm: 101))
        #expect(first == second)
        let rows = try store.recentEntries()
        #expect(rows.map(\.valueCm) == [101])
        #expect(rows.first?.isEdited == true)
        #expect(rows.first?.note == "kept")
    }

    @Test("After four in the morning it is a new reading")
    func afterFourInTheMorningIsANewReading() throws {
        try store.logFromFigure(.init(measuredAt: at(evening), measurementType: .forearm, valueCm: 28))
        try store.logFromFigure(.init(measuredAt: at("2026-10-15T04:30:00+03:00"), measurementType: .forearm, valueCm: 29))
        #expect(try store.recentEntries().map(\.valueCm) == [29, 28])
    }

    @Test("The left side does not correct the right")
    func leftDoesNotCorrectRight() throws {
        try ProfileStore(db: db).updateBodyMeasurementTrackSides(true)
        try store.logFromFigure(.init(measuredAt: at(evening), measurementType: .arm, side: .right, valueCm: 35))
        try store.logFromFigure(.init(measuredAt: at(evening), measurementType: .arm, side: .left, valueCm: 34))
        #expect(try Set(store.recentEntries().map(\.valueCm)) == [34, 35])
    }

    @Test("An Apple Health waist is never overwritten")
    func anAppleHealthWaistIsNeverOverwritten() throws {
        try db.run("""
        INSERT INTO body_measurement (measured_at, logical_day, measurement_type, value_cm, source, source_identifier)
        VALUES ('2026-10-14T10:00:00Z', '2026-10-14', 'waist', 85, 'healthkit', 'abc');
        """)
        try store.logFromFigure(.init(measuredAt: at(evening), measurementType: .waist, valueCm: 84))
        let rows = try store.recentEntries()
        #expect(rows.map(\.valueCm) == [84, 85])
        #expect(rows.map(\.source) == [.manual, .healthkit])
        #expect(rows.allSatisfy { !$0.isEdited })
    }

    @Test("When Apple Health measured last, a new value is a new reading, so the figure shows it")
    func healthInBetweenIsNotSkippedOver() throws {
        let morning = try store.logFromFigure(.init(measuredAt: at("2026-10-14T09:00:00+03:00"), measurementType: .waist, valueCm: 85))
        try db.run("""
        INSERT INTO body_measurement (measured_at, logical_day, measurement_type, value_cm, source, source_identifier)
        VALUES ('2026-10-14T09:00:00Z', '2026-10-14', 'waist', 86, 'healthkit', 'abc');
        """)
        let later = try store.logFromFigure(.init(measuredAt: at("2026-10-14T18:00:00+03:00"), measurementType: .waist, valueCm: 84))
        #expect(later != morning)
        #expect(try store.recentEntries().map(\.valueCm) == [84, 86, 85], "newest first, and nothing is changed")
        try store.logFromFigure(.init(measuredAt: at("2026-10-14T19:00:00+03:00"), measurementType: .waist, valueCm: 83))
        #expect(try store.recentEntries().map(\.valueCm) == [83, 86, 85], "the last reading is typed again, so it is corrected")
    }

    @Test("When side tracking was switched in between, a new value is a new reading, so the figure shows it",
          arguments: [BodyMeasurementSide.left, nil])
    func aSwitchOfSidesInBetweenIsNotSkippedOver(_ side: BodyMeasurementSide?) throws {
        let other: BodyMeasurementSide? = side == nil ? .left : nil
        func log(_ side: BodyMeasurementSide?, _ cm: Double, _ hour: String) throws {
            try ProfileStore(db: db).updateBodyMeasurementTrackSides(side != nil)
            try store.logFromFigure(.init(measuredAt: at("2026-10-14T\(hour):00:00+03:00"), measurementType: .arm, side: side, valueCm: cm))
        }
        try log(side, 34, "09")
        try log(other, 35, "12")
        try log(side, 36, "18")
        #expect(try store.recentEntries().map(\.valueCm) == [36, 35, 34], "newest first, and nothing is changed")
        try log(side, 37, "19")
        #expect(try store.recentEntries().map(\.valueCm) == [37, 35, 34], "now the last one is its own, so it is corrected")
    }

    @Test("A correction still asks about an unlikely size, and changes nothing until told to")
    func unusualCorrectionsAreAskedAbout() throws {
        try store.logFromFigure(.init(measuredAt: at(evening), measurementType: .neck, valueCm: 38))
        #expect(throws: BodyMeasurementError.unusuallySized) {
            try store.logFromFigure(.init(measuredAt: at(evening), measurementType: .neck, valueCm: 380))
        }
        #expect(try store.recentEntries().map(\.valueCm) == [38])
    }
}
