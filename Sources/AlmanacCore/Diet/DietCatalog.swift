import Foundation

/// The twelve diets, in the order the list shows them. No order of merit.
public enum DietID: String, Sendable, Hashable, CaseIterable, Codable, Identifiable {
    case balanced
    case highProtein = "high_protein"
    case mediterranean
    case dash
    case lowCarb = "low_carb"
    case keto
    case carnivore
    case zone
    case paleo
    case plantBased = "plant_based"
    case lowFat = "low_fat"
    case carbPeriodized = "carb_periodized"

    public var id: String { rawValue }

    /// The version of the figures below. Raise it when a figure changes, for
    /// instance after the clinician's review.
    public static let definitionVersion = 1

    /// The figures of `docs/features/diet-profile.md` §5, each with its source
    /// there. **Not yet reviewed by a clinician.**
    public var rules: DietRules {
        let fiber = DietFiberRule.per1000Kilocalories(14)
        switch self {
        case .balanced:
            return DietRules(carbs: .init(.remainder, .band), protein: .init(.perKilogram(1.2), .floor),
                             fat: .init(.shareOfCalories(0.30), .band), fiber: fiber)
        case .highProtein:
            return DietRules(carbs: .init(.remainder, .band), protein: .init(.perKilogram(2.0), .floor),
                             fat: .init(.shareOfCalories(0.25), .band), fiber: fiber)
        case .mediterranean:
            return DietRules(carbs: .init(.remainder, .band), protein: .init(.perKilogram(1.2), .floor),
                             fat: .init(.shareOfCalories(0.37), .band), fiber: fiber)
        case .dash:
            return DietRules(carbs: .init(.remainder, .band), protein: .init(.shareOfCalories(0.18), .band),
                             fat: .init(.shareOfCalories(0.27), .band), fiber: fiber)
        case .lowCarb:
            return DietRules(carbs: .init(.grams(100), .cap), protein: .init(.perKilogram(1.5), .floor),
                             fat: .init(.remainder, .band), fiber: .grams(20))
        case .keto:
            return DietRules(carbs: .init(.grams(30), .cap), protein: .init(.perKilogram(1.5), .band),
                             fat: .init(.remainder, .band), fiber: .grams(15), ramadanCarbGrams: 50)
        case .carnivore:
            return DietRules(carbs: .init(.grams(20), .cap), protein: .init(.perKilogram(2.0), .band),
                             fat: .init(.remainder, .band), fiber: nil)
        case .zone:
            return DietRules(carbs: .init(.shareOfCalories(0.40), .band), protein: .init(.shareOfCalories(0.30), .band),
                             fat: .init(.shareOfCalories(0.30), .band), fiber: fiber)
        case .paleo:
            return DietRules(carbs: .init(.shareOfCalories(0.31), .band), protein: .init(.shareOfCalories(0.27), .band),
                             fat: .init(.remainder, .band), fiber: fiber)
        case .plantBased:
            return DietRules(carbs: .init(.remainder, .band), protein: .init(.perKilogram(1.4), .floor),
                             fat: .init(.shareOfCalories(0.25), .band), fiber: fiber)
        case .lowFat:
            return DietRules(carbs: .init(.remainder, .band), protein: .init(.perKilogram(1.2), .floor),
                             fat: .init(.shareOfCalories(0.20), .cap), fiber: fiber)
        case .carbPeriodized:
            return DietRules(carbs: .init(.trainingTier, .band), protein: .init(.perKilogram(1.6), .floor),
                             fat: .init(.remainder, .band), fiber: fiber, fatFloorPerKilogram: 0.6)
        }
    }
}
