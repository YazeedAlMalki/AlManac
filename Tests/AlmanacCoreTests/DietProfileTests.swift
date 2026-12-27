import Foundation
import Testing
@testable import AlmanacCore

/// The acceptance list of `docs/features/diet-profile.md` §10, against a real
/// database, with the owner's changes of 2026-12-27. The ring's own lines are
/// in `NutritionRingTests`.
@Suite("Diet Profile")
struct DietProfileTests {
    private let db: Database
    private let timeModel = TimeModel(timeZone: TimeZone(identifier: "Asia/Riyadh")!)
    /// Noon on Thursday 10 September 2026, outside Ramadan.
    private let noon = "2026-09-10T12:00:00+03:00"

    init() throws { db = try TestDatabase() }

    private func at(_ text: String) -> Date { ISO8601DateFormatter().date(from: text)! }
    private func planner(_ now: String? = nil) -> TargetPlanner {
        TargetPlanner(db: db, timeModel: timeModel, clock: FixedClock(at(now ?? noon)))
    }
    private func targets(_ day: String, now: String? = nil) throws -> DayTargets? {
        try TargetReader(db: db, timeModel: timeModel, clock: FixedClock(at(now ?? noon))).targets(on: LogicalDay(day))
    }
    private func weigh(_ kg: Double, _ when: String) throws {
        try BodyCompositionMeasurementStore(db: db).log(
            BodyCompositionMeasurementDraft(metric: "weight", value: kg, unit: "kg", timestamp: at(when), source: "manual"),
            logicalDay: timeModel.logicalDay(at(when)).value)
    }
    /// A person whose goal works out to 2,763 kcal at 80 kg.
    private func setUp(goal: GoalKind = .maintain, goalWeight: Double? = nil, ownCalories: Int? = nil) throws {
        let profile = ProfileStore(db: db)
        try profile.updateHeight(180)
        try profile.updateDateOfBirth("1990-01-01")
        try profile.updateBiologicalSex("male")
        try weigh(80, "2026-09-01T08:00:00+03:00")
        try planner().setGoal(goal, activity: .moderate, goalWeightKg: goalWeight, ownCalories: ownCalories)
    }
    private func logExercise(in session: Int64, seconds: Double, sets: Int? = nil, effort: Int? = nil) throws {
        let catalog = ExerciseCatalogStore(db: db)
        if try catalog.all().isEmpty {
            try catalog.insert(ExerciseCatalogDraft(sourceId: "wger", exerciseId: "1", name: "Rowing",
                                                    prescriptionType: "duration", licenseGroup: "cc0"))
        }
        let exercise = try #require(try catalog.all().first)
        try WorkoutBoutStore(db: db).log(WorkoutBoutDraft(
            sessionId: session, exerciseCatalogId: exercise.id, prescriptionType: exercise.prescriptionType,
            actualSets: sets, actualDurationSeconds: seconds, rpe: effort))
    }
    private func train(_ minutes: Int, effort: Int? = nil, on day: String = "2026-09-10") throws {
        try WorkoutSessionStore(db: db).log(WorkoutSessionDraft(date: day, durationMinutes: minutes, rpe: effort))
    }

    @Test("Committing any diet gives its targets, and the calories are the goal's before and after",
          arguments: DietID.allCases)
    func caloriesBelongToTheGoal(_ diet: DietID) throws {
        try setUp()
        let before = try #require(try targets("2026-09-10")?[.calories])
        try planner().commit(diet, start: .today)
        let after = try #require(try targets("2026-09-10"))
        #expect(after[.calories] == before)
        #expect(Set(after.targets.keys) == Set(TargetKind.allCases).subtracting(diet == .carnivore ? [.fiber] : []))
        let row = try #require(try planner().current())
        #expect(row.diet?.id == diet && row.diet?.rules == diet.rules && row.startChoice == .today)
        #expect(row.proteinTargetG != nil && row.carbTargetG != nil && row.fatTargetG != nil)
    }

    @Test("Per-kilogram targets use the goal weight when set, and changing it adds a snapshot")
    func goalWeight() throws {
        try setUp()
        try planner().commit(.balanced, start: .today)
        #expect(try targets("2026-09-10")?[.protein]?.value == 96)
        let rows = try GoalTargetSnapshotStore(db: db).history().count
        try planner().setGoal(.maintain, activity: .moderate, goalWeightKg: 70, ownCalories: nil)
        #expect(try targets("2026-09-10")?[.protein]?.value == 84)
        #expect(try GoalTargetSnapshotStore(db: db).history().count == rows + 1)
        #expect(try planner().current()?.diet?.referenceWeight == ReferenceWeight(basis: .goal, kilograms: 70))
        #expect(try planner().current()?.diet?.id == .balanced, "a new goal keeps the diet")
    }

    @Test("A per-kilogram diet asks for a weight first; every diet asks for a goal first")
    func needs() throws {
        #expect(try planner().needs(for: .zone) == [.goal])
        try planner().setGoal(.maintain, activity: nil, goalWeightKg: nil, ownCalories: 2_000)
        #expect(try planner().needs(for: .balanced) == [.weight])
        #expect(try planner().needs(for: .zone) == [], "percentages need no weight")
        #expect(throws: TargetPlannerError.missing([.weight])) { try planner().commit(.balanced, start: .today) }
        #expect(try planner().current()?.diet == nil)
        try weigh(80, noon)
        try planner().commit(.balanced, start: .today)
        #expect(try targets("2026-09-10")?[.protein]?.value == 96)
    }

    @Test("The calorie estimate names what is missing, and is the number the goal then gets")
    func estimate() throws {
        #expect(try planner().estimate(.cut, activity: nil) == .missing(CalorieInput.allCases))
        try planner().logWeight(80)
        #expect(try planner().estimate(.cut, activity: .light) == .missing([.height, .dateOfBirth, .sex]))
        try setUp(goal: .cut)
        let expected = try #require(try targets("2026-09-10")?[.calories]).value
        #expect(try planner().estimate(.cut, activity: .moderate) == .calories(Int(expected)))
    }

    @Test("Start tomorrow leaves today alone; start today changes today")
    func whenItStarts() throws {
        try setUp()
        try planner().commit(.balanced, start: .today)
        let today = try targets("2026-09-10")
        try planner().commit(.keto, start: .tomorrow)
        #expect(try targets("2026-09-10") == today)
        #expect(try targets("2026-09-11")?[.carbs]?.value == 30)
        #expect(try planner().upcoming()?.diet?.id == .keto)
        try planner().commit(.zone, start: .today)
        #expect(try targets("2026-09-10")?[.carbs]?.direction == .band)
        #expect(try planner().upcoming()?.diet?.id == .zone, "the newest choice wins from the day it starts")
    }

    @Test("No change reaches a day before it")
    func thePastStands() throws {
        try setUp()
        try planner().commit(.balanced, start: .today)
        let past = try targets("2026-09-10")
        let later = planner("2026-09-20T12:00:00+03:00")
        try later.commit(.keto, start: .today)
        try later.setGoal(.cut, activity: .high, goalWeightKg: 60, ownCalories: nil)
        try later.setOwnTargets([.protein: 200])
        try later.setCarbCountingMode(.total)
        try later.commit(nil, start: .today)
        #expect(try targets("2026-09-10") == past && targets("2026-09-19") == past)
        #expect(try targets("2026-09-09") == nil, "before the first goal there is nothing to aim for")
    }

    @Test("A goal changed today reaches the diet waiting for tomorrow without undoing it")
    func aChangeReachesTheWaitingDiet() throws {
        try setUp()
        try planner().commit(.keto, start: .tomorrow)
        try planner().setGoal(.cut, activity: .moderate, goalWeightKg: nil, ownCalories: nil)
        let tomorrow = try #require(try targets("2026-09-11"))
        #expect(tomorrow[.carbs]?.value == 30 && tomorrow[.calories]?.direction == .cap)
        let today = try targets("2026-09-10")
        #expect(tomorrow[.calories] == today?[.calories])
    }

    @Test("The person's own numbers need a Keep or a Drop, and the snapshot remembers which")
    func ownNumbers() throws {
        try setUp()
        try planner().commit(.balanced, start: .today)
        try planner().setOwnTargets([.protein: 150, .fat: 60])
        let asked = try planner().ownTargets(against: .keto)
        #expect(asked.map(\.kind) == [.protein, .fat] && asked.map(\.value) == [150, 60])
        #expect(asked.first?.calculated == 120, "what keto works out, beside theirs")
        #expect(throws: TargetPlannerError.undecided([.fat])) {
            try planner().commit(.keto, start: .today, choices: [.protein: .keep])
        }
        try planner().commit(.keto, start: .today, choices: [.protein: .keep, .fat: .drop])
        let t = try #require(try targets("2026-09-10"))
        #expect(t[.protein] == DayTarget(value: 150, direction: .band, isOwn: true), "keto's direction, their number")
        #expect(t[.fat]?.isOwn == false)
        let decisions = try #require(try GoalTargetSnapshotStore(db: db).history().first).overrideDecisions
        #expect(decisions.map(\.target) == [.protein, .fat] && decisions.map(\.choice) == [.keep, .drop])
        #expect(decisions.map(\.value) == [150, 60] && decisions.first?.decidedAt == at(noon))
    }

    @Test("Leaving a diet goes back to calories only and lets the person's own numbers go")
    func noDiet() throws {
        try setUp()
        try planner().commit(.balanced, start: .today)
        try planner().setOwnTargets([.protein: 150])
        try planner().commit(nil, start: .today)
        #expect(try targets("2026-09-10").map { Set($0.targets.keys) } == [.calories])
        let row = try #require(try planner().current())
        #expect(row.diet == nil && row.overrideDecisions.map(\.choice) == [.drop] && row.proteinTargetG == nil)
    }

    @Test("Net or total carbs changes from that day on only")
    func carbCounting() throws {
        try setUp()
        try planner().commit(.keto, start: .today)
        try planner("2026-09-12T12:00:00+03:00").setCarbCountingMode(.total)
        #expect(try targets("2026-09-11")?.countsNetCarbs == true)
        #expect(try targets("2026-09-12")?.countsNetCarbs == false)
        try planner("2026-09-13T12:00:00+03:00").commit(.balanced, start: .today)
        try planner("2026-09-13T12:00:00+03:00").setCarbCountingMode(.net)
        #expect(try targets("2026-09-13")?.countsNetCarbs == false, "a band always counts total")
    }

    @Test("Carb-Periodized: a planned two hours is a hard day, and logging only 30 minutes makes it a light one")
    func plannedThenLogged() throws {
        try setUp()
        try planner().commit(.carbPeriodized, start: .today)
        #expect(try targets("2026-09-10")?[.carbs]?.value == 320, "no plan, nothing logged: 4 g/kg")
        try PlannedTrainingStore(db: db).save(PlannedTraining(minutes: 120), on: LogicalDay("2026-09-10"))
        let morning = try #require(try targets("2026-09-10"))
        #expect(morning[.carbs]?.value == 640 && morning.trainingTier == .high)
        #expect(try #require(morning[.fat]).value >= 48 - 0.001)
        try train(30)
        #expect(try targets("2026-09-10")?[.carbs]?.value == 320)
        #expect(try GoalTargetSnapshotStore(db: db).history().count == 2, "training adds no snapshot")
    }

    @Test("An exercise logged on its own counts by its own time and effort, every repeat of it")
    func exerciseWithoutASessionTime() throws {
        try setUp()
        try planner().commit(.carbPeriodized, start: .today)
        try PlannedTrainingStore(db: db).save(PlannedTraining(minutes: 30), on: LogicalDay("2026-09-10"))
        // "Log an exercise" makes a session with no time or effort of its own.
        let session = try WorkoutSessionStore(db: db).log(WorkoutSessionDraft(date: "2026-09-10"))
        try logExercise(in: session, seconds: 2_700, sets: 2, effort: 6)
        #expect(try targets("2026-09-10")?.trainingTier == .high, "2 × 45 min at effort 6 is a load of 540")
        #expect(try targets("2026-09-10")?[.carbs]?.value == 640)
    }

    @Test("A session's own time is used as it is: its exercises are not added on top")
    func exercisesAreNotCountedTwice() throws {
        try setUp()
        try planner().commit(.carbPeriodized, start: .today)
        let session = try WorkoutSessionStore(db: db).log(WorkoutSessionDraft(date: "2026-09-10", durationMinutes: 30))
        try logExercise(in: session, seconds: 5_400)
        #expect(try targets("2026-09-10")?.trainingTier == .light)
    }

    @Test("A plan nobody followed leaves a rest day once the day is over")
    func thePlanEndsWithTheDay() throws {
        try setUp()
        try planner().commit(.carbPeriodized, start: .today)
        try PlannedTrainingStore(db: db).save(PlannedTraining(minutes: 120, effort: 8), on: LogicalDay("2026-09-10"))
        #expect(try targets("2026-09-10", now: "2026-09-11T03:59:00+03:00")?.trainingTier == .high)
        #expect(try targets("2026-09-10", now: "2026-09-11T04:00:00+03:00")?.trainingTier == .light)
    }

    @Test("With no goal weight, targets follow every weigh-in from the next day; with one, they do not")
    func weighIns() throws {
        try setUp()
        try planner().commit(.balanced, start: .today)
        try weigh(90, "2026-09-12T08:00:00+03:00")
        #expect(try targets("2026-09-12")?[.protein]?.value == 96, "the day it lands on stays")
        #expect(try targets("2026-09-13")?[.protein]?.value == 108)
        #expect(try targets("2026-09-10")?[.protein]?.value == 96)
        let rows = try GoalTargetSnapshotStore(db: db).history().count
        #expect(rows == 2, "a weigh-in adds no snapshot")
        try planner("2026-09-13T12:00:00+03:00").setGoal(.maintain, activity: .moderate, goalWeightKg: 75, ownCalories: nil)
        try weigh(85, "2026-09-14T08:00:00+03:00")
        #expect(try targets("2026-09-15")?[.protein]?.value == 90)
    }

    @Test("A diet's figures stay as they were when it was chosen")
    func rulesAreStored() throws {
        try setUp()
        try planner().commit(.keto, start: .today)
        let changed = DietRules(carbs: .init(.grams(25), .cap), protein: .init(.perKilogram(1.5), .band),
                                fat: .init(.remainder, .band), fiber: .grams(15))
        let json = String(decoding: try JSONEncoder().encode(changed), as: UTF8.self)
        try db.run("UPDATE goal_target_snapshot SET target_rules = ?;", [.text(json)])
        #expect(try targets("2026-09-10")?[.carbs]?.value == 25, "read from the row, not from the catalog")
    }

    // MARK: - Fasts

    @Test("In Ramadan keto's cap is 50 g; on a Monday fast outside it, 30 g")
    func ramadanOnly() throws {
        try setUp()
        let schedules = ReligiousFastScheduleStore(db: db)
        try planner().commit(.keto, start: .today)
        try schedules.setRecurringEnabled("mon_thu", enabled: true)
        #expect(try schedules.isFastDay("2026-09-14"), "a Monday")
        #expect(try targets("2026-09-14")?[.carbs]?.value == 30)
        // 1 Ramadan 1448 is 8 February 2027.
        try schedules.setRamadanEnabled(true, asOf: "2027-02-10")
        #expect(try schedules.isFastDay("2027-02-15"))
        #expect(try targets("2027-02-15")?[.carbs]?.value == 50)
        try schedules.setManualFastDay("2027-02-16", isFast: false, reason: "ill")
        #expect(try targets("2027-02-16")?[.carbs]?.value == 30, "a day not fasted is an ordinary day")
    }

    @Test("A fast day is counted from Maghrib to Fajr, and suhoor counts once, for the day of the fast")
    func theNightWindow() throws {
        try NutritionWindowStore(db: db).createWindow(
            date: "2026-09-14", windowType: .nightNutritionWindow,
            startTimestamp: at("2026-09-14T18:00:00+03:00"), endTimestamp: at("2026-09-15T04:40:00+03:00"),
            fajrTimestamp: at("2026-09-15T04:40:00+03:00"), maghribTimestamp: at("2026-09-14T18:00:00+03:00"))
        for (when, kcal) in [("2026-09-14T18:30:00+03:00", 300.0), ("2026-09-15T04:20:00+03:00", 200),
                             ("2026-09-15T09:00:00+03:00", 100)] {
            try HydrationStore(db: db, zone: ZoneContext(timeModel.timeZone)).log(HydrationLogDraft(
                amount: Milliliters(300), loggedAt: at(when),
                drink: DrinkAttachment(drinkID: "x", drinkName: "Juice", caloriesKcal: kcal, sodiumMg: 0,
                                       sugarG: kcal / 4, qualifier: .catalogUnsourcedEstimate)))
        }
        let reader = DayIntakeReader(db: db, timeModel: timeModel)
        #expect(try reader.intake(on: LogicalDay("2026-09-14")).calories.amount == 500)
        #expect(try reader.intake(on: LogicalDay("2026-09-15")).calories.amount == 100)
        #expect(try reader.day(of: at("2026-09-15T04:20:00+03:00")) == LogicalDay("2026-09-14"))
        // Choosing "today" at suhoor means the fast it closes, not the logical day that began at 04:00.
        try setUp()
        try planner("2026-09-15T04:20:00+03:00").commit(.keto, start: .today)
        #expect(try planner("2026-09-15T04:20:00+03:00").current()?.effectiveDate == "2026-09-14")
    }

    @Test("Training in a fast's night counts for the day of the fast, like the food eaten in it")
    func trainingAtNight() throws {
        try setUp()
        try planner().commit(.carbPeriodized, start: .today)
        try NutritionWindowStore(db: db).createWindow(
            date: "2026-09-14", windowType: .nightNutritionWindow,
            startTimestamp: at("2026-09-14T18:00:00+03:00"), endTimestamp: at("2026-09-15T05:30:00+03:00"),
            fajrTimestamp: at("2026-09-15T05:30:00+03:00"), maghribTimestamp: at("2026-09-14T18:00:00+03:00"))
        let reader = TargetReader(db: db, timeModel: timeModel, clock: FixedClock(at("2026-09-16T12:00:00+03:00")))
        func train(_ start: String, _ end: String) throws {
            try WorkoutSessionStore(db: db).log(WorkoutSessionDraft(
                date: timeModel.logicalDay(at(start)).value, startTimestamp: at(start), endTimestamp: at(end), durationMinutes: 60))
        }
        try train("2026-09-15T04:10:00+03:00", "2026-09-15T05:10:00+03:00")
        #expect(try reader.trainingTier(on: LogicalDay("2026-09-14")) == .of([(minutes: 60, effort: nil)]))
        #expect(try reader.trainingTier(on: LogicalDay("2026-09-15")) == .light)
        // After Fajr it is the next day's.
        try train("2026-09-15T17:00:00+03:00", "2026-09-15T18:00:00+03:00")
        #expect(try reader.trainingTier(on: LogicalDay("2026-09-15")) == .of([(minutes: 60, effort: nil)]))
        #expect(try reader.trainingTier(on: LogicalDay("2026-09-14")) == .of([(minutes: 60, effort: nil)]))
    }

    // MARK: - Intake

    private func addFood(_ id: String, _ values: [String: Double]) throws -> SourceIdentifier {
        let food = SourceIdentifier(namespace: .usda, localID: id)
        try NutritionTestFood.insert(food, values, into: db)
        return food
    }

    private func eat(_ food: SourceIdentifier, _ grams: Double?, _ when: String) throws {
        let zone = ZoneContext(timeModel.timeZone)
        try NutritionLogStore(db: db, zone: zone).record(NutritionLogDraft(
            foodRef: food, grams: grams, eatenAt: PartialDateTime(text: when, precision: .instant, zone: zone),
            foodNameText: "Food"))
    }

    @Test("Carbs are totalled across sources that count fiber differently, and net takes the fiber off once")
    func carbBasis() throws {
        let usda = try addFood("a", ["carbohydrate_by_difference": 50, "fibre_total_dietary": 10, "protein": 5, "fat_total": 1])
        let ciqual = try addFood("b", ["carbohydrate_available": 40, "fibre_total_dietary": 10, "protein": 5, "fat_total": 1])
        try eat(usda, 100, noon)
        try eat(ciqual, 100, noon)
        let day = try DayIntakeReader(db: db, timeModel: timeModel).intake(on: LogicalDay("2026-09-10"))
        #expect(day.totalCarbs == IntakeAmount(amount: 100, least: 100))
        #expect(day.netCarbs == IntakeAmount(amount: 80, least: 80))
        #expect(day.fiber.amount == 20 && day.protein.amount == 10 && day.hasEntries)
    }

    @Test("With fiber unknown a food adds its total carbs to net, marked; with no amount it marks everything")
    func missingNumbers() throws {
        let noFiber = try addFood("c", ["carbohydrate_by_difference": 50, "protein": 5, "fat_total": 1])
        try eat(noFiber, 100, noon)
        let reader = DayIntakeReader(db: db, timeModel: timeModel)
        var day = try reader.intake(on: LogicalDay("2026-09-10"))
        #expect(day.netCarbs == IntakeAmount(amount: 50, least: 0), "it could all be fiber, and never more than 50")
        #expect(day.netCarbs.canBeLess && !day.netCarbs.canBeMore && !day.netCarbs.isComplete)
        #expect(day.totalCarbs.isComplete && day.protein.isComplete && !day.fiber.isComplete)
        try eat(noFiber, nil, noon)
        day = try reader.intake(on: LogicalDay("2026-09-10"))
        #expect(!day.calories.isComplete && !day.protein.isComplete && day.protein.amount == 5)
        #expect(day.netCarbs == IntakeAmount(amount: 50, least: 0, canBeMore: true))
    }

    @Test("Net carbs a source states are known without a fiber figure, and are the least the total can be")
    func statedNetCarbs() throws {
        // CIQUAL gives them as a weight, CoFID as monosaccharides: 3.75 / 4 of that.
        try eat(addFood("e", ["carbohydrate_available": 80, "protein": 5, "fat_total": 1]), 50, noon)
        try eat(addFood("f", ["carbohydrate_available_monosaccharide": 40, "protein": 5, "fat_total": 1]), 100, noon)
        let day = try DayIntakeReader(db: db, timeModel: timeModel).intake(on: LogicalDay("2026-09-10"))
        #expect(day.netCarbs == IntakeAmount(amount: 77.5, least: 77.5))
        #expect(day.totalCarbs == IntakeAmount(amount: 77.5, least: 77.5, canBeMore: true))
    }

    @Test("A food with no carbs has no net carbs either, fiber figure or not")
    func noCarbsNoDoubt() throws {
        try eat(addFood("d", ["carbohydrate_by_difference": 0, "protein": 30, "fat_total": 3]), 100, noon)
        #expect(try DayIntakeReader(db: db, timeModel: timeModel).intake(on: LogicalDay("2026-09-10")).netCarbs.isComplete)
    }
}
