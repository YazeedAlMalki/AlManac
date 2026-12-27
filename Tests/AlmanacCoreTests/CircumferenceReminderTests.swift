import Foundation
import Testing
@testable import AlmanacCore

@Suite("Circumference reminder")
struct CircumferenceReminderTests {
    private let db: Database
    private let timeModel = TimeModel(timeZone: TimeZone(identifier: "Asia/Riyadh")!)

    init() throws { db = try TestDatabase() }

    private func date(_ text: String) -> Date { ISO8601DateFormatter().date(from: text + "+03:00")! }

    private func log(_ type: BodyMeasurementType, _ cm: Double, _ text: String) throws {
        try BodyMeasurementStore(db: db, timeModel: timeModel).log(BodyMeasurementDraft(measuredAt: date(text), measurementType: type, valueCm: cm))
    }

    private func reminders(_ now: String) throws -> [PlannedNotification] {
        try NotificationPlanner(db: db, timeModel: timeModel, clock: FixedClock(date(now))).plan()
            .notifications.filter { $0.type == .circumference }
    }

    @Test("It is planned as soon as there is a reading, three calendar months ahead at 18:00")
    func theReminderIsThreeMonthsAfterTheLastReading() throws {
        try log(.waist, 88, "2026-01-15T09:00:00")
        // Weeks ahead of the usual 48 hours: someone who stops opening the app
        // is who this is for.
        let planned = try reminders("2026-01-15T10:00:00")
        #expect(planned.map(\.fireAt) == [date("2026-04-15T18:00:00")])
        #expect(NotificationPlan.isOwned(try #require(planned.first).identifier))
    }

    @Test("At the end of a longer month it falls on the last day there is")
    func shortMonths() throws {
        try log(.waist, 88, "2026-11-30T09:00:00")
        #expect(try reminders("2026-12-01T10:00:00").map(\.fireAt) == [date("2027-02-28T18:00:00")])
    }

    @Test("A new reading of any built-in point moves it")
    func aNewReadingMovesIt() throws {
        try log(.waist, 88, "2026-01-15T09:00:00")
        try log(.shoulders, 118, "2026-03-01T09:00:00")
        #expect(try reminders("2026-03-02T10:00:00").map(\.fireAt) == [date("2026-06-01T18:00:00")])
    }

    @Test("Once its time has passed it does not come again until there is a new reading")
    func itComesOnce() throws {
        try log(.waist, 88, "2026-01-15T09:00:00")
        #expect(try reminders("2026-04-15T18:30:00").isEmpty)
        #expect(try reminders("2026-08-01T10:00:00").isEmpty)
    }

    @Test("No reading, no reminder")
    func noReadingNoReminder() throws {
        #expect(try reminders("2026-01-15T10:00:00").isEmpty)
    }

    @Test("Switched off, it is not planned")
    func itCanBeSwitchedOff() throws {
        try log(.waist, 88, "2026-01-15T09:00:00")
        try NotificationRuleStore(db: db).setEnabled(false, for: .circumference)
        #expect(try reminders("2026-01-16T10:00:00").isEmpty)
    }
}
