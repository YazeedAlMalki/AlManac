import Foundation

/// The five numbers a day is judged on.
public enum TargetKind: String, Sendable, Hashable, CaseIterable, Codable, Identifiable {
    case calories, carbs, protein, fat, fiber

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .calories: return localized("Calories")
        case .carbs: return localized("Carbohydrates")
        case .protein: return localized("Protein")
        case .fat: return localized("Fat")
        case .fiber: return localized("Fiber")
        }
    }
}

/// Which side of a target counts against the day.
public enum TargetDirection: String, Sendable, Hashable, Codable {
    /// Only going over counts.
    case cap
    /// Only coming in under counts.
    case floor
    /// Both count.
    case band

    /// "At most", "At least" or "About", before the number.
    public var word: String {
        switch self {
        case .cap: return localized("At most")
        case .floor: return localized("At least")
        case .band: return localized("About")
        }
    }
}

/// Whether fiber counts toward a carbohydrate cap.
public enum CarbCountingMode: String, Sendable, Hashable, CaseIterable, Codable, Identifiable {
    case net, total

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .net: return localized("Net carbs")
        case .total: return localized("Total carbs")
        }
    }
}

/// How a diet states one amount, in its own natural unit.
public enum DietAmount: Sendable, Hashable, Codable {
    case grams(Double)
    /// Grams per kilogram of reference weight.
    case perKilogram(Double)
    /// A fraction of the day's calories.
    case shareOfCalories(Double)
    /// Whatever the other two leave.
    case remainder
    /// Grams per kilogram, set by how hard the day's training is.
    case trainingTier
}

public struct DietMacroRule: Sendable, Hashable, Codable {
    public let amount: DietAmount
    public let direction: TargetDirection

    public init(_ amount: DietAmount, _ direction: TargetDirection) {
        self.amount = amount
        self.direction = direction
    }
}

public enum DietFiberRule: Sendable, Hashable, Codable {
    case per1000Kilocalories(Double)
    case grams(Double)
}

/// What a diet asks of a day. Stored whole in the snapshot, so changing the
/// catalog never changes a day that already happened.
public struct DietRules: Sendable, Hashable, Codable {
    public let carbs: DietMacroRule
    public let protein: DietMacroRule
    public let fat: DietMacroRule
    /// Nil when the diet has no fiber target.
    public let fiber: DietFiberRule?
    /// The carbohydrate cap on a Ramadan fast day, where it differs.
    public let ramadanCarbGrams: Double?
    /// Fat never goes below this many grams per kilogram. Only Carb-Periodized
    /// has one, and it replaces the 10% guard there.
    public let fatFloorPerKilogram: Double?

    public init(carbs: DietMacroRule, protein: DietMacroRule, fat: DietMacroRule,
                fiber: DietFiberRule?, ramadanCarbGrams: Double? = nil, fatFloorPerKilogram: Double? = nil) {
        self.carbs = carbs
        self.protein = protein
        self.fat = fat
        self.fiber = fiber
        self.ramadanCarbGrams = ramadanCarbGrams
        self.fatFloorPerKilogram = fatFloorPerKilogram
    }

    /// True when a target is grams per kilogram, so a weight is needed.
    public var needsWeight: Bool {
        [carbs, protein, fat].contains {
            switch $0.amount {
            case .perKilogram, .trainingTier: return true
            case .grams, .shareOfCalories, .remainder: return false
            }
        }
    }

    /// True for the diet that follows the day's training.
    public var followsTraining: Bool { carbs.amount == .trainingTier }
}

extension GoalKind {
    /// Losing: only going over counts. Gaining: only coming in under counts.
    /// Holding steady: both. (Owner, 2026-12-27; "Performance" holds steady.)
    public var calorieDirection: TargetDirection {
        switch self {
        case .cut: return .cap
        case .bulk: return .floor
        case .maintain, .performance: return .band
        }
    }
}
