import Foundation
import Testing
@testable import AlmanacCore

/// The "Calorie target met" badge asks the Nutrition ring's own judge, so the
/// two can never disagree (owner, 2026-12-27).
@Suite("Calorie target badge")
struct CalorieBadgeTests {
    private let db: Database
    private let timeModel = TimeModel(timeZone: TimeZone(identifier: "Asia/Riyadh")!)
    private let day = "2026-09-10"

    init() throws { db = try TestDatabase() }

    private func at(_ text: String) -> Date { ISO8601DateFormatter().date(from: text)! }
    private func query(_ now: String = "2026-09-11T12:00:00+03:00") -> InsightsQuery {
        InsightsQuery(db: db, timeModel: timeModel, clock: FixedClock(at(now)))
    }
    private func setUp(_ goal: GoalKind, _ diet: DietID? = nil, limits: Bool = true) throws {
        let planner = TargetPlanner(db: db, timeModel: timeModel, clock: FixedClock(at("2026-09-10T08:00:00+03:00")))
        try planner.logWeight(80)
        try planner.setGoal(goal, activity: nil, goalWeightKg: nil, ownCalories: 2_000)
        if let diet { try planner.commit(diet, start: .today) }
        if limits { try RingLimitsStore(db: db).save(try #require(RingLimits(hitPercent: 10, offPercent: 25)), from: LogicalDay(day)) }
    }
    private func eat(carbs: Double = 0, protein: Double = 0, fat: Double, fiber: Double = 0) throws {
        let food = SourceIdentifier(namespace: .usda, localID: UUID().uuidString)
        try NutritionTestFood.insert(food, ["carbohydrate_by_difference": carbs, "protein": protein, "fat_total": fat,
                                            "fibre_total_dietary": fiber], into: db)
        let zone = ZoneContext(timeModel.timeZone)
        try NutritionLogStore(db: db, zone: zone).record(NutritionLogDraft(
            foodRef: food, grams: 100, eatenAt: PartialDateTime(text: "2026-09-10T13:00:00+03:00", precision: .instant, zone: zone),
            foodNameText: "Food"))
    }

    @Test("Calories within the limit earn it, in the goal's direction; too far out does not", arguments: [
        (GoalKind.cut, 1_500.0, true), (.cut, 2_150, true), (.cut, 2_300, false), (.bulk, 2_900, true), (.bulk, 1_700, false),
        (.maintain, 1_850, true), (.maintain, 1_700, false),
    ])
    func direction(_ goal: GoalKind, _ kcal: Double, _ earned: Bool) throws {
        try setUp(goal)
        try eat(fat: kcal / 9)
        #expect(try query().achievementInputs(for: day).calorieTargetMet == earned)
        #expect(try query().recomputeAchievements(for: day).contains(.calorieTargetMet) == earned)
    }

    @Test("No food, no goal or no limits: never earned")
    func neverWithout() throws {
        try setUp(.cut, limits: false)
        #expect(try !query().achievementInputs(for: day).calorieTargetMet)
        try eat(fat: 200)
        #expect(try !query().achievementInputs(for: day).calorieTargetMet, "no limits")
        try RingLimitsStore(db: db).save(try #require(RingLimits(hitPercent: 10, offPercent: 25)), from: LogicalDay(day))
        #expect(try query().achievementInputs(for: day).calorieTargetMet)
        #expect(try !query().achievementInputs(for: "2026-09-09").calorieTargetMet, "nothing eaten")
    }

    @Test("A day still open has not stayed under anything yet")
    func openDay() throws {
        try setUp(.cut)
        try eat(fat: 100)
        #expect(try !query("2026-09-10T20:00:00+03:00").achievementInputs(for: day).calorieTargetMet)
        #expect(try query("2026-09-11T04:00:00+03:00").achievementInputs(for: day).calorieTargetMet)
    }

    @Test("The other targets need a diet, and every one of them within its limit")
    func macros() throws {
        try setUp(.maintain)
        try eat(carbs: 230, protein: 120, fat: 67, fiber: 30)
        #expect(try !query().achievementInputs(for: day).macroTargetMet, "no diet, so nothing but calories to meet")
        try TargetPlanner(db: db, timeModel: timeModel, clock: FixedClock(at("2026-09-10T09:00:00+03:00"))).commit(.balanced, start: .today)
        #expect(try query().achievementInputs(for: day).macroTargetMet)
        try eat(carbs: 200, fat: 0)
        #expect(try !query().achievementInputs(for: day).macroTargetMet)
    }
}
