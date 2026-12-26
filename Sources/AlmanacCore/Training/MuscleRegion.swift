/// The body area a stored muscle name belongs to, for browsing exercises.
public enum BodyRegion: String, CaseIterable, Sendable {
    case chest, back, shoulders, arms, legs, core, other

    /// The stored muscle names placed here, in the order they are listed.
    var muscles: [String] {
        switch self {
        case .chest: return ["Chest"]
        case .back: return ["Lats", "Upper Back", "Traps", "Lower Back", "Back"]
        case .shoulders: return ["Shoulders", "Rear Delts", "Neck"]
        case .arms: return ["Biceps", "Triceps", "Forearms"]
        case .legs: return ["Quads", "Hamstrings", "Glutes", "Calves", "Adductors", "Abductors",
                            "Hips", "Legs", "Posterior Chain"]
        case .core: return ["Core"]
        case .other: return ["Mobility", "Unassigned"]
        }
    }

    public static func of(_ muscle: String?) -> BodyRegion {
        // Missing and unknown fall to Other, so no exercise drops out of the
        // browser.
        guard let muscle else { return .other }
        return allCases.first { $0.muscles.contains(muscle) } ?? .other
    }

    public var displayName: String {
        switch self {
        case .chest: return localized("Chest")
        case .back: return localized("Back")
        case .shoulders: return localized("Shoulders & neck")
        case .arms: return localized("Arms")
        case .legs: return localized("Legs")
        case .core: return localized("Core")
        case .other: return localized("Other")
        }
    }
}

/// A stored muscle name as shown. The stored value stays English; a name not
/// listed here is returned as it is.
public func muscleDisplayName(_ muscle: String) -> String {
    switch muscle {
    case "Chest": return localized("Chest")
    case "Lats": return localized("Lats")
    case "Upper Back": return localized("Upper Back")
    case "Traps": return localized("Traps")
    case "Lower Back": return localized("Lower Back")
    case "Back": return localized("Back")
    case "Shoulders": return localized("Shoulders")
    case "Rear Delts": return localized("Rear Delts")
    case "Neck": return localized("Neck")
    case "Biceps": return localized("Biceps")
    case "Triceps": return localized("Triceps")
    case "Forearms": return localized("Forearms")
    case "Quads": return localized("Quads")
    case "Hamstrings": return localized("Hamstrings")
    case "Glutes": return localized("Glutes")
    case "Calves": return localized("Calves")
    case "Adductors": return localized("Adductors")
    case "Abductors": return localized("Abductors")
    case "Hips": return localized("Hips")
    case "Legs": return localized("Legs")
    case "Posterior Chain": return localized("Posterior Chain")
    case "Core": return localized("Core")
    case "Mobility": return localized("Mobility")
    case "Unassigned": return localized("Unassigned")
    default: return muscle
    }
}
