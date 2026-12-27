import Foundation
import Testing
@testable import AlmanacCore

/// The arithmetic of `docs/features/diet-profile.md` §4.5 and §5.
@Suite("Diet calculator")
struct DietCalculatorTests {
    private func resolve(_ diet: DietID?, _ calories: Double = 2_000, kg: Double? = 70, goal: GoalKind = .maintain,
                         tier: TrainingTier = .light, ramadan: Bool = false,
                         own: [TargetKind: Double] = [:]) -> DayTargets {
        DietCalculator.targets(rules: diet?.rules, calories: calories, goal: goal, weightKg: kg, tier: tier,
                               isRamadan: ramadan, own: own)
    }

    private func kcal(_ t: DayTargets) -> Double {
        (t[.carbs]?.value ?? 0) * 4 + (t[.protein]?.value ?? 0) * 4 + (t[.fat]?.value ?? 0) * 9
    }

    private func near(_ a: Double?, _ b: Double) -> Bool { a.map { abs($0 - b) < 0.01 } ?? false }

    @Test("Every diet splits the same calories: grams add up to them, and the diet never changes them",
          arguments: DietID.allCases)
    func dietNeverChangesCalories(_ diet: DietID) {
        let t = resolve(diet, 2_400, kg: 70)
        #expect(t[.calories]?.value == 2_400)
        #expect(near(kcal(t), 2_400), "\(kcal(t))")
        #expect(!t.wasAdjusted && t.raise == nil)
    }

    @Test("The figures at 2,000 kcal and 70 kg", arguments: [
        (DietID.balanced, 266.0, 84.0, 66.667, 28.0 as Double?),
        (.highProtein, 235, 140, 55.556, 28), (.mediterranean, 231, 84, 82.222, 28),
        (.dash, 275, 90, 60, 28), (.lowCarb, 100, 105, 131.111, 20), (.keto, 30, 105, 162.222, 15),
        (.carnivore, 20, 140, 151.111, nil), (.zone, 200, 150, 66.667, 28), (.paleo, 155, 135, 93.333, 28),
        (.plantBased, 277, 98, 55.556, 28), (.lowFat, 316, 84, 44.444, 28), (.carbPeriodized, 280, 112, 48, 28),
    ])
    func figures(_ diet: DietID, _ carbs: Double, _ protein: Double, _ fat: Double, _ fiber: Double?) {
        let t = resolve(diet)
        #expect(near(t[.carbs]?.value, carbs), "carbs \(String(describing: t[.carbs]?.value))")
        #expect(near(t[.protein]?.value, protein))
        #expect(near(t[.fat]?.value, fat), "fat \(String(describing: t[.fat]?.value))")
        #expect(t[.fiber]?.value == fiber)
    }

    @Test("Directions: keto carbs are a cap, balanced carbs a band, balanced protein a floor, low-fat fat a cap")
    func directions() {
        #expect(resolve(.keto)[.carbs]?.direction == .cap)
        #expect(resolve(.keto)[.protein]?.direction == .band)
        #expect(resolve(.balanced)[.carbs]?.direction == .band)
        #expect(resolve(.balanced)[.protein]?.direction == .floor)
        #expect(resolve(.lowFat)[.fat]?.direction == .cap)
        #expect(resolve(.balanced)[.fiber]?.direction == .floor)
    }

    @Test("Calories: losing is a cap, gaining a floor, holding steady a band", arguments: [
        (GoalKind.cut, TargetDirection.cap), (.bulk, .floor), (.maintain, .band), (.performance, .band),
    ])
    func calorieDirection(_ goal: GoalKind, _ direction: TargetDirection) {
        #expect(resolve(nil, goal: goal)[.calories]?.direction == direction)
        #expect(resolve(.keto, goal: goal)[.calories]?.direction == direction)
    }

    @Test("No diet targets calories only, and carnivore has no fiber target")
    func notTargeted() {
        #expect(Set(resolve(nil).targets.keys) == [.calories])
        #expect(resolve(.carnivore)[.fiber] == nil)
        #expect(Set(resolve(.balanced, kg: nil).targets.keys) == [.calories], "no weight, nothing per kilogram")
        #expect(resolve(.zone, kg: nil)[.protein]?.value == 150, "a diet in percentages needs no weight")
    }

    @Test("Calories too low for the split: the remainder keeps 10%, the protein floor stays, and it says so")
    func tooFewCalories() {
        // 140 kg at 1,000 kcal: protein alone is 672, fat's 30% is 300, and 28 is left for carbs.
        let t = resolve(.balanced, 1_000, kg: 140)
        #expect(t.wasAdjusted)
        #expect(near(t[.carbs]?.value, 25))
        #expect(t[.protein]?.value == 168)
        #expect(near(t[.fat]?.value, 228.0 / 9))
        #expect(near(kcal(t), 1_000))
    }

    @Test("The protein floor holds even when it alone is over the calories")
    func proteinFloorIsNeverReduced() {
        let t = resolve(.highProtein, 1_000, kg: 150)
        #expect(t.wasAdjusted && t[.protein]?.value == 300 && t[.fat]?.value == 0)
        #expect(near(t[.carbs]?.value, 25))
    }

    @Test("Where protein is not a floor it gives way last")
    func bandProteinGivesWayLast() {
        let t = resolve(.keto, 700, kg: 110)
        #expect(t.wasAdjusted && t[.carbs]?.value == 0)
        #expect(near(t[.protein]?.value, 157.5) && near(t[.fat]?.value, 70.0 / 9))
    }

    @Test("Keto's carbohydrate cap is 50 g on a Ramadan fast and 30 g otherwise; no other diet changes")
    func ramadan() {
        #expect(resolve(.keto, ramadan: true)[.carbs]?.value == 50)
        #expect(resolve(.keto)[.carbs]?.value == 30)
        #expect(near(kcal(resolve(.keto, ramadan: true)), 2_000))
        for diet in DietID.allCases where diet != .keto { #expect(resolve(diet, ramadan: true) == resolve(diet)) }
    }

    @Test("A very hard day raises the calories just far enough, and gives both carbohydrate numbers")
    func raisedDay() throws {
        // The spec's own example: 80 kg on 2,200 kcal.
        let t = resolve(.carbPeriodized, 2_200, kg: 80, goal: .cut, tier: .veryHigh)
        let raise = try #require(t.raise)
        #expect(raise.fullCarbs == 800 && near(raise.carbsThatFit, 314))
        #expect(raise.usualCalories == 2_200 && near(raise.raisedCalories, 800 * 4 + 128 * 4 + 48 * 9))
        #expect(t[.carbs]?.value == 800 && t[.protein]?.value == 128)
        #expect(near(t[.fat]?.value, 48), "fat stops at 0.6 g/kg")
        #expect(near(t[.calories]?.value, raise.raisedCalories) && t[.calories]?.direction == .cap)
        #expect(near(kcal(t), raise.raisedCalories))
    }

    @Test("A day that fits is never raised and never lowered", arguments: TrainingTier.allCases)
    func fittingDay(_ tier: TrainingTier) throws {
        let t = resolve(.carbPeriodized, 4_500, kg: 70, tier: tier)
        #expect(t.raise == nil && t[.calories]?.value == 4_500)
        #expect(t[.carbs]?.value == tier.carbsPerKilogram * 70)
        #expect(try #require(t[.fat]).value >= 0.6 * 70)
        #expect(t.trainingTier == tier)
    }

    @Test("The person's own number replaces the diet's and keeps its direction")
    func ownNumber() {
        let t = resolve(.balanced, own: [.protein: 150])
        #expect(t[.protein] == DayTarget(value: 150, direction: .floor, isOwn: true))
        #expect(t[.carbs] == resolve(.balanced)[.carbs], "the others stay as the diet works them out")
        let training = resolve(.carbPeriodized, 2_200, kg: 80, tier: .veryHigh, own: [.carbs: 300])
        #expect(training.raise == nil && training[.carbs]?.value == 300, "nothing to raise for the smaller number")
    }

    // MARK: - Training level

    @Test("At effort 5, or none given, the level follows the diet's own time limits", arguments: [
        (0, TrainingTier.light), (44, .light), (45, .moderate), (89, .moderate), (90, .high), (239, .high), (240, .veryHigh),
    ])
    func tierByMinutes(_ minutes: Int, _ tier: TrainingTier) {
        #expect(TrainingTier.of([(minutes, nil)]) == tier)
        #expect(TrainingTier.of([(minutes, 5)]) == tier)
    }

    @Test("Effort moves a day one level at most", arguments: [
        (60, 10, TrainingTier.high), (60, 1, .light), (30, 10, .moderate), (40, 10, .moderate),
        (240, 1, .high), (300, 1, .high), (120, 10, .veryHigh), (95, 2, .moderate), (100, 1, .moderate),
    ])
    func tierByEffort(_ minutes: Int, _ effort: Int, _ tier: TrainingTier) {
        #expect(TrainingTier.of([(minutes, effort)]) == tier)
    }

    @Test("Sessions in a day add up")
    func tierAddsUp() {
        #expect(TrainingTier.of([(30, 5), (30, 5)]) == .moderate)
        #expect(TrainingTier.of([(60, 8), (45, nil)]) == .high)
        #expect(TrainingTier.of([]) == .light)
    }
}
