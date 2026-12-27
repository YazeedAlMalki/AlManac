import Foundation

/// One number to aim for, and which side of it counts.
public struct DayTarget: Sendable, Hashable {
    public let value: Double
    public let direction: TargetDirection
    /// Set by the person instead of worked out from the diet.
    public let isOwn: Bool

    public init(value: Double, direction: TargetDirection, isOwn: Bool = false) {
        self.value = value
        self.direction = direction
        self.isOwn = isOwn
    }
}

/// A training day whose carbohydrate does not fit the usual calories, so the
/// calories went up to hold it. Both numbers are shown (owner, 2026-12-27).
public struct CalorieRaise: Sendable, Hashable {
    public let usualCalories: Double
    public let raisedCalories: Double
    /// What the training calls for, in grams.
    public let fullCarbs: Double
    /// What the usual calories would have had room for, in grams.
    public let carbsThatFit: Double
}

/// What one day asks for. A kind missing from `targets` is not targeted: its
/// intake is shown and never judged.
public struct DayTargets: Sendable, Hashable {
    public let targets: [TargetKind: DayTarget]
    /// Which carbohydrate a cap counts. Bands always count total.
    public let carbCountingMode: CarbCountingMode
    /// The calories were too low for the diet's full split, so part of it gave way.
    public let wasAdjusted: Bool
    public let raise: CalorieRaise?
    /// Only for a diet that follows training.
    public let trainingTier: TrainingTier?

    public subscript(_ kind: TargetKind) -> DayTarget? { targets[kind] }

    /// The carbohydrate to compare with the target: net only against a cap.
    public var countsNetCarbs: Bool { targets[.carbs]?.direction == .cap && carbCountingMode == .net }
}

/// Turns a diet's rules into a day's numbers. No storage and no clock, so every
/// line of the spec's §4.5 can be tested with plain values.
public enum DietCalculator {
    static let proteinKcal = 4.0, carbKcal = 4.0, fatKcal = 9.0
    /// The least the remainder macro is allowed to be, as a share of calories.
    static let leastRemainder = 0.10

    /// `rules` is nil with no diet, and then only calories are targeted.
    /// `own` holds the person's own numbers, which replace the worked-out value
    /// and keep the diet's direction.
    public static func targets(rules: DietRules?, calories: Double, goal: GoalKind,
                               weightKg: Double?, tier: TrainingTier = .light, isRamadan: Bool = false,
                               own: [TargetKind: Double] = [:], caloriesAreOwn: Bool = false,
                               carbCountingMode: CarbCountingMode = .net) -> DayTargets {
        func only(_ calories: Double) -> DayTarget {
            DayTarget(value: calories, direction: goal.calorieDirection, isOwn: caloriesAreOwn)
        }
        guard let rules, calories > 0, !rules.needsWeight || (weightKg ?? 0) > 0 else {
            return DayTargets(targets: [.calories: only(calories)], carbCountingMode: carbCountingMode,
                              wasAdjusted: false, raise: nil, trainingTier: nil)
        }
        let weight = weightKg ?? 0

        /// Nil for the remainder, which is worked out last.
        func grams(_ rule: DietMacroRule, kcalPerGram: Double) -> Double? {
            switch rule.amount {
            case .grams(let value): return value
            case .perKilogram(let value): return value * weight
            case .shareOfCalories(let share): return share * calories / kcalPerGram
            case .trainingTier: return tier.carbsPerKilogram * weight
            case .remainder: return nil
            }
        }

        var energy = calories
        var raise: CalorieRaise?
        var wasAdjusted = false
        var carbs = grams(rules.carbs, kcalPerGram: carbKcal)
        if isRamadan, let ramadan = rules.ramadanCarbGrams { carbs = ramadan }
        var protein = grams(rules.protein, kcalPerGram: proteinKcal)
        var fat = grams(rules.fat, kcalPerGram: fatKcal)

        if let floor = rules.fatFloorPerKilogram, let fullCarbs = carbs, let plannedProtein = protein {
            // Room for the carbohydrate comes from fat first, down to its floor,
            // and then from raising the day's calories, never from the carbs.
            let dayCarbs = own[.carbs] ?? fullCarbs, dayProtein = own[.protein] ?? plannedProtein
            let fixed = dayProtein * proteinKcal + floor * weight * fatKcal
            let needed = dayCarbs * carbKcal + fixed
            if needed > calories {
                energy = needed
                raise = CalorieRaise(usualCalories: calories, raisedCalories: needed, fullCarbs: dayCarbs,
                                     carbsThatFit: max(0, (calories - fixed) / carbKcal))
            }
            fat = (energy - dayCarbs * carbKcal - dayProtein * proteinKcal) / fatKcal
        } else {
            let fixed = (carbs ?? 0) * carbKcal + (protein ?? 0) * proteinKcal + (fat ?? 0) * fatKcal
            var left = calories - fixed
            let least = leastRemainder * calories
            if [carbs, protein, fat].contains(where: { $0 == nil }), left < least {
                // The remainder keeps its tenth. The other fixed macro gives way,
                // and protein only where it is not a floor, after everything else.
                var short = least - left
                left = least
                wasAdjusted = true
                func give(_ amount: inout Double?, _ kcalPerGram: Double) {
                    guard let held = amount else { return }
                    let taken = min(held, short / kcalPerGram)
                    amount = held - taken
                    short -= taken * kcalPerGram
                }
                give(&carbs, carbKcal)
                give(&fat, fatKcal)
                if rules.protein.direction != .floor { give(&protein, proteinKcal) }
            }
            if carbs == nil { carbs = left / carbKcal }
            if protein == nil { protein = left / proteinKcal }
            if fat == nil { fat = left / fatKcal }
        }

        var targets: [TargetKind: DayTarget] = [.calories: only(energy)]
        for (kind, amount, rule) in [(TargetKind.carbs, carbs, rules.carbs), (.protein, protein, rules.protein),
                                     (.fat, fat, rules.fat)] {
            guard let value = own[kind] ?? amount else { continue }
            targets[kind] = DayTarget(value: value, direction: rule.direction, isOwn: own[kind] != nil)
        }
        switch rules.fiber {
        case .per1000Kilocalories(let grams): targets[.fiber] = DayTarget(value: grams * energy / 1_000, direction: .floor)
        case .grams(let grams): targets[.fiber] = DayTarget(value: grams, direction: .floor)
        case nil: break
        }
        return DayTargets(targets: targets, carbCountingMode: carbCountingMode, wasAdjusted: wasAdjusted,
                          raise: raise, trainingTier: rules.followsTraining ? tier : nil)
    }
}
