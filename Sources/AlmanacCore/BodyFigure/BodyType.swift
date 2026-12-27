import Foundation

/// The build a person picks for the body figure. It only shapes estimates.
/// Raw values are stored, and checked by migration 072.
public enum BodyType: String, CaseIterable, Sendable, Codable {
    case lean, average, muscular, skinnyFat, higherBodyFat, muchHigherBodyFat

    public var title: String {
        switch self {
        case .lean: return localized("Lean")
        case .average: return localized("Average")
        case .muscular: return localized("Muscular")
        case .skinnyFat: return localized("Skinny fat")
        case .higherBodyFat: return localized("Higher body fat")
        case .muchHigherBodyFat: return localized("Much higher body fat")
        }
    }
}
