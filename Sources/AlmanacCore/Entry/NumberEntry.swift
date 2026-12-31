import Foundation

/// What one number field takes: its limits, how far − and + move it, and where
/// they start when the field is empty.
///
/// A number typed freely can be mistyped by a factor of ten and saved, so every
/// number field in the app states its limits here and shows a problem while the
/// person is still looking at it (owner, 2026-12-30).
public struct NumberEntry: Sendable, Hashable {
    public enum Problem: Sendable, Hashable { case notANumber, notWhole, outside }

    public let range: ClosedRange<Double>
    public let step: Double
    public let start: Double
    /// Only whole numbers: sets, reps, minutes.
    public let whole: Bool

    public init(_ range: ClosedRange<Double>, step: Double, start: Double, whole: Bool = false) {
        self.range = range
        self.step = step
        self.start = min(max(start, range.lowerBound), range.upperBound)
        self.whole = whole
    }

    /// The same field, starting at a value already known, such as the last
    /// reading, to one decimal.
    public func starting(at value: Double?) -> NumberEntry {
        NumberEntry(range, step: step, start: value.map { ($0 * 10).rounded() / 10 } ?? start, whole: whole)
    }

    /// The same field with zero allowed: what was done can be none of what was
    /// planned.
    public var allowingZero: NumberEntry {
        NumberEntry(0...range.upperBound, step: step, start: start, whole: whole)
    }

    /// What was typed, in either language's digits. One comma with one or two
    /// digits after it is a decimal comma; "1,000" could be either, so it is
    /// refused rather than guessed.
    public static func parse(_ text: String) -> Double? {
        if let value = Double(userInput: text) { return value }
        let parts = NumberInput.ascii(text).split(separator: ",", omittingEmptySubsequences: false)
        guard parts.count == 2, (1...2).contains(parts[1].count), !parts.contains(where: { $0.contains(".") })
        else { return nil }
        return Double(userInput: parts.joined(separator: "."))
    }

    /// Nil for a blank field, and for one with a problem: check that first.
    public func value(of text: String) -> Double? {
        problem(with: text) == nil ? Self.parse(text) : nil
    }

    /// Nil when the field is blank or its number can be saved.
    public func problem(with text: String) -> Problem? {
        guard !text.allSatisfy(\.isWhitespace) else { return nil }
        guard let value = Self.parse(text) else { return .notANumber }
        if whole, value != value.rounded() { return .notWhole }
        return range.contains(value) ? nil : .outside
    }

    /// The field after a press of + (1) or − (-1). An empty field goes to the
    /// start first, and text that is not a number is left for the person to fix.
    public func stepped(_ text: String, by steps: Int) -> String {
        guard !text.allSatisfy(\.isWhitespace) else { return Self.text(start) }
        guard let value = Self.parse(text) else { return text }
        // Up from a floor of 1 mL goes to 50, not 51.
        let from = value == range.lowerBound && value < step && steps > 0 ? 0 : value
        return Self.text(min(max(from + Double(steps) * step, range.lowerBound), range.upperBound))
    }

    /// `value` as a field shows it: up to three decimals, no trailing zeros, in
    /// the app's digits.
    public static func text(_ value: Double) -> String {
        var ascii = String(format: "%.3f", value)
        while ascii.hasSuffix("0") { ascii.removeLast() }
        if ascii.hasSuffix(".") { ascii.removeLast() }
        return NumberDisplay.localized(ascii == "-0" ? "0" : ascii)
    }
}

// MARK: - The fields more than one screen has

extension NumberEntry {
    /// Centimeters. Wide enough for any adult and most children.
    public static let height = NumberEntry(50...250, step: 1, start: 170)
    /// Kilograms.
    public static let weight = NumberEntry(25...350, step: 0.5, start: 70)
    /// A person's own calories for a day.
    public static let calories = NumberEntry(500...10_000, step: 50, start: 2_000)
    /// Grams of one food.
    public static let grams = NumberEntry(0.1...10_000, step: 10, start: 100)
    /// Milliliters of one drink.
    public static let milliliters = NumberEntry(1...10_000, step: 50, start: 250)
    /// Milligrams in one serving of a drink.
    public static let caffeine = NumberEntry(0...2_000, step: 5, start: 0)
    public static let sets = NumberEntry(1...99, step: 1, start: 3, whole: true)
    public static let reps = NumberEntry(1...999, step: 1, start: 6, whole: true)
    public static let rounds = NumberEntry(1...999, step: 1, start: 1, whole: true)
    /// Kilograms on the bar.
    public static let load = NumberEntry(0.1...1_000, step: 1, start: 20)
    public static let seconds = NumberEntry(1...86_400, step: 5, start: 30)
    public static let heartRate = NumberEntry(25...250, step: 1, start: 120, whole: true)
    public static let meters = NumberEntry(1...1_000_000, step: 100, start: 1_000)

    /// One dose of a supplement, in the unit its plan is stored with.
    public static func dose(unit: String) -> NumberEntry {
        switch unit {
        case "g": return NumberEntry(0.001...1_000, step: 1, start: 5)
        case "ml": return NumberEntry(0.001...1_000, step: 5, start: 10)
        case "tablet", "capsule", "scoop": return NumberEntry(0.1...50, step: 1, start: 1)
        default: return NumberEntry(0.001...100_000, step: 50, start: 500)
        }
    }
}

extension BodyMetric {
    public var entry: NumberEntry {
        switch self {
        case .weight: return .weight
        case .bodyFatPercent: return NumberEntry(1...80, step: 0.5, start: 20)
        case .leanMassKg: return NumberEntry(10...250, step: 0.5, start: 50)
        case .skeletalMuscleKg: return NumberEntry(3...150, step: 0.5, start: 30)
        case .visceralRating: return NumberEntry(1...60, step: 1, start: 5)
        }
    }
}

extension VitalsMetric {
    /// The store's own limits, which ask "save anyway?" and never refuse.
    public var entry: NumberEntry {
        NumberEntry(plausibleRange, step: 1, start: self == .restingHeartRate ? 60 : 50)
    }
}

extension BodyMeasurementType {
    /// The store's own limits, which ask "save anyway?" and never refuse.
    public var entry: NumberEntry {
        let start: Double
        switch self {
        case .waist: start = 85
        case .chest: start = 95
        case .hips: start = 100
        case .neck: start = 38
        case .arm: start = 32
        case .thigh: start = 55
        case .calf: start = 37
        case .shoulders: start = 115
        case .forearm: start = 27
        }
        return NumberEntry(plausibleRange, step: 0.5, start: start)
    }
}
