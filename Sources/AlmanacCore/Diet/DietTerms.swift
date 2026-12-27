import Foundation

/// The weight that per-kilogram targets use.
public struct ReferenceWeight: Sendable, Hashable {
    public enum Basis: String, Sendable, Hashable, Codable { case goal, current }

    public let basis: Basis
    public let kilograms: Double

    public init(basis: Basis, kilograms: Double) {
        self.basis = basis
        self.kilograms = kilograms
    }
}

/// The diet a snapshot was written under.
public struct DietTerms: Sendable, Hashable {
    public let id: DietID
    public let definitionVersion: Int
    /// The rules as they stood then. Later changes to the catalog do not reach them.
    public let rules: DietRules
    /// The weight in use when the row was written. With no goal weight, a day's
    /// own weight comes from the weigh-ins (`TargetReader`), not from here.
    public internal(set) var referenceWeight: ReferenceWeight?

    public init(id: DietID, definitionVersion: Int = DietID.definitionVersion, rules: DietRules,
                referenceWeight: ReferenceWeight?) {
        self.id = id
        self.definitionVersion = definitionVersion
        self.rules = rules
        self.referenceWeight = referenceWeight
    }
}

/// When a newly chosen diet begins.
public enum DietStart: String, Sendable, Hashable, CaseIterable, Codable, Identifiable {
    case today, tomorrow

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .today: return localized("Start today")
        case .tomorrow: return localized("Start tomorrow")
        }
    }
}

/// What happened to one of the person's own numbers when the diet changed.
public struct OverrideDecision: Sendable, Hashable, Codable {
    public enum Choice: String, Sendable, Hashable, CaseIterable, Codable, Identifiable {
        case keep, drop

        public var id: String { rawValue }

        public var title: String {
            switch self {
            case .keep: return localized("Keep")
            case .drop: return localized("Drop")
            }
        }
    }

    public let target: TargetKind
    public let value: Double
    public let choice: Choice
    public let decidedAt: Date
}
