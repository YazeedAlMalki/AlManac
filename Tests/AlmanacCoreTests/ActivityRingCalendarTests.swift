import XCTest
import AlmanacCore

final class ActivityRingCalendarTests: XCTestCase {
    func testHydrationRingUsesTheFourAMLogicalDayBoundary() throws {
        let db = try Database.inMemory()
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        let timeModel = TimeModel.riyadh()
        let hydration = HydrationStore(db: db, zone: ZoneContext(timeModel.timeZone))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeModel.timeZone

        let beforeBoundary = calendar.date(from: DateComponents(
            year: 2026, month: 9, day: 24, hour: 3, minute: 30
        ))!
        let afterBoundary = calendar.date(from: DateComponents(
            year: 2026, month: 9, day: 24, hour: 4
        ))!
        try hydration.log(HydrationLogDraft(amount: Milliliters(500), loggedAt: beforeBoundary))
        try hydration.log(HydrationLogDraft(amount: Milliliters(700), loggedAt: afterBoundary))
        try HydrationSettingsStore(db: db).save(HydrationSettings(dailyGoalMilliliters: 1_000))

        let month = try ActivityRingCalendar(db: db, timeModel: timeModel)
            .month(containing: beforeBoundary)

        let previousDay = try XCTUnwrap(month.day(on: "2026-09-23"))
        XCTAssertEqual(previousDay.hydrationTotalMilliliters, Milliliters(500))
        XCTAssertEqual(previousDay.hydrationTargetMilliliters, Milliliters(1_000))
        XCTAssertEqual(previousDay.hydration, .incomplete)

        let currentDay = try XCTUnwrap(month.day(on: "2026-09-24"))
        XCTAssertEqual(currentDay.hydrationTotalMilliliters, Milliliters(700))
        XCTAssertEqual(currentDay.hydration, .incomplete)
    }

    func testTrainingRingIsCompleteOnlyWhenTheDayHasALiveSession() throws {
        let db = try Database.inMemory()
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        let timeModel = TimeModel.riyadh()
        let store = WorkoutSessionStore(db: db, clock: FixedClock(Date(timeIntervalSince1970: 1_800_000_000)))
        let sessionID = try store.log(WorkoutSessionDraft(date: "2026-09-24", durationMinutes: 45))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeModel.timeZone
        let containing = calendar.date(from: DateComponents(year: 2026, month: 9, day: 24))!

        let month = try ActivityRingCalendar(db: db, timeModel: timeModel)
            .month(containing: containing)

        XCTAssertEqual(try XCTUnwrap(month.day(on: "2026-09-24")).training, .complete)
        XCTAssertEqual(try XCTUnwrap(month.day(on: "2026-09-25")).training, .incomplete)

        try store.delete(id: sessionID)
        let afterDelete = try ActivityRingCalendar(db: db, timeModel: timeModel)
            .month(containing: containing)
        XCTAssertEqual(try XCTUnwrap(afterDelete.day(on: "2026-09-24")).training, .incomplete)
    }

    func testDayWithoutNutritionLogsHasNoNutritionRing() throws {
        let db = try Database.inMemory()
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        let timeModel = TimeModel.riyadh()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeModel.timeZone
        let date = calendar.date(from: DateComponents(year: 2026, month: 9, day: 24))!

        let day = try XCTUnwrap(ActivityRingCalendar(db: db, timeModel: timeModel)
            .month(containing: date).day(on: "2026-09-24"))

        XCTAssertEqual(day.nutrition, .notLogged)
    }

    func testLoggedNutritionWaitsForDietProfileTargets() throws {
        let db = try Database.inMemory()
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        let timeModel = TimeModel.riyadh()
        let zone = ZoneContext(timeModel.timeZone)
        let log = NutritionLogStore(db: db, clock: FixedClock(Date(timeIntervalSince1970: 1_800_000_000)), zone: zone)
        try log.record(NutritionLogDraft(
            foodRef: SourceIdentifier(namespace: .usda, localID: "1105904"),
            grams: 150,
            eatenAt: PartialDateTime(text: "2026-09-24T12:30:00+03:00", precision: .instant, zone: zone),
            foodNameText: "Rice"
        ))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeModel.timeZone
        let date = calendar.date(from: DateComponents(year: 2026, month: 9, day: 24))!

        let day = try XCTUnwrap(ActivityRingCalendar(db: db, timeModel: timeModel)
            .month(containing: date).day(on: "2026-09-24"))

        XCTAssertEqual(day.nutrition, .dietProfileRequired)
    }

    /// A drink that carries calories is nutrition.
    ///
    /// Until 2026-09-27 the ring asked only whether *food* was logged, so a day
    /// whose energy came entirely from drinks showed "450 kcal" in the metric
    /// row and "No nutrition logged" in the ring legend a few lines below it.
    /// Each was faithful to the code that produced it and neither described the
    /// day: two views asking one question of two different tables. Folding
    /// drinks into the day's total did not create the split — it made it
    /// visible, which is the only reason it is worth closing here.
    func testADrinkThatCarriesCaloriesCountsAsNutritionForThatDay() throws {
        let db = try Database.inMemory()
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        let timeModel = TimeModel.riyadh()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeModel.timeZone
        let noon = calendar.date(from: DateComponents(year: 2026, month: 9, day: 24, hour: 12))!

        try HydrationStore(db: db, zone: ZoneContext(timeModel.timeZone)).log(HydrationLogDraft(
            amount: Milliliters(355),
            loggedAt: noon,
            drink: DrinkAttachment(drinkID: "catalog_pepsi", drinkName: "Pepsi",
                                   caloriesKcal: 150, sodiumMg: 30, sugarG: 41,
                                   qualifier: .catalogUnsourcedEstimate)))

        let day = try XCTUnwrap(ActivityRingCalendar(db: db, timeModel: timeModel)
            .month(containing: noon).day(on: "2026-09-24"))

        XCTAssertEqual(day.nutrition, .dietProfileRequired)
    }

    /// The counter-case, and the reason the test above says "carries calories"
    /// rather than "is a drink". Water is hydration, and the hydration ring
    /// already reports it — so letting a glass of water claim the nutrition
    /// ring would report nutrition on a day that has none, which trades one
    /// wrong screen for another.
    func testWaterDoesNotCountAsNutritionForThatDay() throws {
        let db = try Database.inMemory()
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        let timeModel = TimeModel.riyadh()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeModel.timeZone
        let noon = calendar.date(from: DateComponents(year: 2026, month: 9, day: 24, hour: 12))!

        try HydrationStore(db: db, zone: ZoneContext(timeModel.timeZone)).log(HydrationLogDraft(
            amount: Milliliters(250),
            loggedAt: noon,
            drink: DrinkAttachment(drinkID: "catalog_water", drinkName: "Water",
                                   caloriesKcal: 0, sodiumMg: 0, sugarG: 0,
                                   qualifier: .catalogUnsourcedEstimate)))

        let day = try XCTUnwrap(ActivityRingCalendar(db: db, timeModel: timeModel)
            .month(containing: noon).day(on: "2026-09-24"))

        XCTAssertEqual(day.nutrition, .notLogged)
    }

    func testDigestionRingSettingPersistsWithoutInventingAFillRule() throws {
        let db = try Database.inMemory()
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        let timeModel = TimeModel.riyadh()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeModel.timeZone
        let date = calendar.date(from: DateComponents(year: 2026, month: 9, day: 24))!
        let settings = ActivityRingSettingsStore(db: db)
        let rings = ActivityRingCalendar(db: db, timeModel: timeModel)

        XCTAssertEqual(try XCTUnwrap(rings.month(containing: date).day(on: "2026-09-24")).digestion, .disabled)
        XCTAssertFalse(try settings.isDigestionEnabled())

        try settings.setDigestionEnabled(true)
        XCTAssertTrue(try settings.isDigestionEnabled())
        // Owner, G2, 2026-10-16: no digestion ring in v1, whatever is stored.
        XCTAssertFalse(ActivityRingCalendar.digestionRingInV1)
        XCTAssertEqual(try XCTUnwrap(rings.month(containing: date).day(on: "2026-09-24")).digestion, .disabled)
    }

    func testGoldenDayIsNotAwardedWithoutNutritionTargets() throws {
        let db = try Database.inMemory()
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        let timeModel = TimeModel.riyadh()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeModel.timeZone
        let date = calendar.date(from: DateComponents(year: 2026, month: 9, day: 24, hour: 12))!
        try HydrationSettingsStore(db: db).save(HydrationSettings(dailyGoalMilliliters: 1_000))
        try HydrationStore(db: db, zone: ZoneContext(timeModel.timeZone))
            .log(HydrationLogDraft(amount: Milliliters(1_000), loggedAt: date))
        try WorkoutSessionStore(db: db).log(WorkoutSessionDraft(date: "2026-09-24"))
        // With limits set, so the ring exists and only the targets are missing.
        // Without limits nutrition is left out: `NutritionRingTests`.
        try RingLimitsStore(db: db).save(try XCTUnwrap(RingLimits(hitPercent: 10, offPercent: 25)), from: LogicalDay("2026-09-01"))
        let rings = ActivityRingCalendar(db: db, timeModel: timeModel)

        let complete = try XCTUnwrap(rings.month(containing: date).day(on: "2026-09-24"))
        XCTAssertFalse(complete.isGolden)

        let zone = ZoneContext(timeModel.timeZone)
        try NutritionLogStore(db: db, zone: zone).record(NutritionLogDraft(
            foodRef: SourceIdentifier(namespace: .usda, localID: "1105904"),
            grams: 150,
            eatenAt: PartialDateTime(text: "2026-09-24T12:30:00+03:00", precision: .instant, zone: zone)
        ))
        let unresolved = try XCTUnwrap(rings.month(containing: date).day(on: "2026-09-24"))
        XCTAssertFalse(unresolved.isGolden)
    }

    func testHydrationRingUsesTheGoalSnapshotForEachDay() throws {
        let db = try Database.inMemory()
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        let timeModel = TimeModel.riyadh()
        let goals = HydrationGoalSnapshotStore(db: db)
        try goals.save(Milliliters(1_000), effectiveOn: LogicalDay("2026-09-23"))
        try goals.save(Milliliters(2_000), effectiveOn: LogicalDay("2026-09-24"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeModel.timeZone
        let date = calendar.date(from: DateComponents(year: 2026, month: 9, day: 24))!

        let month = try ActivityRingCalendar(db: db, timeModel: timeModel).month(containing: date)

        XCTAssertEqual(try XCTUnwrap(month.day(on: "2026-09-22")).hydrationTargetMilliliters, Milliliters(2_000))
        XCTAssertEqual(try XCTUnwrap(month.day(on: "2026-09-23")).hydrationTargetMilliliters, Milliliters(1_000))
        XCTAssertEqual(try XCTUnwrap(month.day(on: "2026-09-24")).hydrationTargetMilliliters, Milliliters(2_000))
    }

    func testMonthContainsTheCivilDatesOfThatMonth() throws {
        let db = try Database.inMemory()
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        let timeModel = TimeModel.riyadh()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeModel.timeZone
        let date = calendar.date(from: DateComponents(year: 2026, month: 9, day: 15))!

        let month = try ActivityRingCalendar(db: db, timeModel: timeModel).month(containing: date)

        XCTAssertEqual(month.days.count, 30)
        XCTAssertEqual(month.days.first?.day.value, "2026-09-01")
        XCTAssertEqual(month.days.last?.day.value, "2026-09-30")
    }
}
