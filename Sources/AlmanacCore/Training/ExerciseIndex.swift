import Foundation

public enum ExerciseSort: String, CaseIterable, Sendable { case name, recentlyDone, mostDone }

/// What to narrow a list to. Values inside one field are alternatives; the
/// fields all have to hold.
public struct ExerciseFilter: Sendable, Equatable {
    public var text = ""
    public var equipment: Set<String> = []
    public var types: Set<String> = []
    public var doneOnly = false

    public init(text: String = "", equipment: Set<String> = [], types: Set<String> = [],
                doneOnly: Bool = false) {
        self.text = text
        self.equipment = equipment
        self.types = types
        self.doneOnly = doneOnly
    }
}

public struct ExerciseResults: Sendable {
    /// Exercises whose main muscle this is.
    public let primary: [ExerciseCatalogEntry]
    /// Exercises that also work it. Never repeats one in `primary`.
    public let secondary: [ExerciseCatalogEntry]
}

/// The catalogue held in memory for browsing. Grouped once, at creation,
/// because screens ask it while they draw.
public struct ExerciseIndex: Sendable {
    private let all: [ExerciseCatalogEntry]
    private let usage: [Int64: ExerciseUsage]
    private var byPrimary: [String: [ExerciseCatalogEntry]] = [:]
    private var bySecondary: [String: [ExerciseCatalogEntry]] = [:]
    private var musclesByRegion: [BodyRegion: [(muscle: String, count: Int)]] = [:]

    public init(exercises: [ExerciseCatalogEntry], secondary: [Int64: Set<String>],
                usage: [Int64: ExerciseUsage]) {
        // Name order once, here; every list is cut from this one, so it
        // starts in name order and the other sorts fall back to it.
        all = exercises.sorted {
            switch $0.name.caseInsensitiveCompare($1.name) {
            case .orderedAscending: return true
            case .orderedDescending: return false
            case .orderedSame: return $0.id < $1.id
            }
        }
        self.usage = usage
        for exercise in all {
            let main = Self.value(exercise.category, or: "Unassigned")
            byPrimary[main, default: []].append(exercise)
            // Tidied first, so names that differ only in spaces are one muscle.
            for muscle in Set((secondary[exercise.id] ?? []).compactMap(tidied)) where muscle != main {
                bySecondary[muscle, default: []].append(exercise)
            }
        }
        let muscles = Set(byPrimary.keys).union(bySecondary.keys)
        for (region, names) in Dictionary(grouping: muscles, by: BodyRegion.of) {
            // The region's own order; names it does not list go last, by name.
            let listed = region.muscles.filter(names.contains)
            let unknown = names.filter { !region.muscles.contains($0) }.sorted()
            musclesByRegion[region] = (listed + unknown).map { ($0, byPrimary[$0]?.count ?? 0) }
        }
    }

    /// Every muscle of the region that any exercise works. `count` is of the
    /// exercises whose main muscle it is.
    public func muscles(in region: BodyRegion) -> [(muscle: String, count: Int)] {
        musclesByRegion[region] ?? []
    }

    public func count(in region: BodyRegion) -> Int {
        muscles(in: region).reduce(0) { $0 + $1.count }
    }

    /// `muscle: nil` is the whole catalogue, with nothing under `secondary`.
    public func results(muscle: String?, filter: ExerciseFilter, sort: ExerciseSort) -> ExerciseResults {
        let words = Self.straightApostrophes(filter.text).split(whereSeparator: \.isWhitespace)
        func matching(_ exercises: [ExerciseCatalogEntry]) -> [ExerciseCatalogEntry] {
            sorted(exercises.filter { exercise in
                (filter.equipment.isEmpty || filter.equipment.contains(Self.equipment(of: exercise)))
                    && (filter.types.isEmpty || filter.types.contains(exercise.prescriptionType))
                    && (!filter.doneOnly || usage[exercise.id] != nil)
                    && words.allSatisfy {
                        Self.straightApostrophes(exercise.name)
                            .range(of: $0, options: [.caseInsensitive, .diacriticInsensitive]) != nil
                    }
            }, by: sort)
        }
        guard let muscle else { return ExerciseResults(primary: matching(all), secondary: []) }
        return ExerciseResults(primary: matching(byPrimary[muscle] ?? []),
                               secondary: matching(bySecondary[muscle] ?? []))
    }

    /// `exercises` arrives in name order, which breaks every tie.
    private func sorted(_ exercises: [ExerciseCatalogEntry], by sort: ExerciseSort) -> [ExerciseCatalogEntry] {
        switch sort {
        case .name: return exercises
        // Never done compares as zero, below any place or count, so it goes last.
        case .recentlyDone: return descending(exercises) { usage[$0.id]?.lastOrder ?? 0 }
        case .mostDone: return descending(exercises) { usage[$0.id]?.sessionCount ?? 0 }
        }
    }

    private func descending<Key: Comparable>(
        _ exercises: [ExerciseCatalogEntry], _ key: (ExerciseCatalogEntry) -> Key
    ) -> [ExerciseCatalogEntry] {
        exercises.enumerated()
            .map { (position: $0.offset, key: key($0.element), exercise: $0.element) }
            .sorted { $0.key != $1.key ? $0.key > $1.key : $0.position < $1.position }
            .map(\.exercise)
    }

    /// The last exercises done, the latest first.
    public func recent(limit: Int) -> [ExerciseCatalogEntry] {
        Array(sorted(all.filter { usage[$0.id] != nil }, by: .recentlyDone).prefix(limit))
    }

    /// The equipment to offer for a muscle (`nil`: the whole catalogue), by
    /// name with "Unspecified" last. `selected` stays listed even when nothing
    /// here matches it, so it can be cleared.
    public func equipmentOptions(muscle: String?, keeping selected: Set<String>) -> [String] {
        let present = Set(everything(for: muscle).map(Self.equipment(of:)))
        return present.union(selected).sorted { a, b in
            if a == "Unspecified" || b == "Unspecified" { return b == "Unspecified" && a != b }
            switch a.caseInsensitiveCompare(b) {
            case .orderedAscending: return true
            case .orderedDescending: return false
            case .orderedSame: return a < b
            }
        }
    }

    /// As `equipmentOptions`, for prescription types, in `PrescriptionKind` order.
    public func typeOptions(muscle: String?, keeping selected: Set<String>) -> [String] {
        let offered = Set(everything(for: muscle).map(\.prescriptionType)).union(selected)
        let known = PrescriptionKind.allCases.map(\.rawValue)
        return known.filter(offered.contains) + offered.subtracting(known).sorted()
    }

    /// Primary and secondary together.
    private func everything(for muscle: String?) -> [ExerciseCatalogEntry] {
        guard let muscle else { return all }
        return (byPrimary[muscle] ?? []) + (bySecondary[muscle] ?? [])
    }

    /// The keyboard types a curly apostrophe where the catalogue has a straight
    /// one, so a search compares both as straight.
    private static func straightApostrophes(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{2019}", with: "'")
    }

    private static func equipment(of exercise: ExerciseCatalogEntry) -> String {
        value(exercise.equipment, or: "Unspecified")
    }

    private static func value(_ stored: String?, or missing: String) -> String {
        tidied(stored) ?? missing
    }
}

/// A stored name without the spaces and newlines around it; nil when nothing is
/// left.
public func tidied(_ stored: String?) -> String? {
    let trimmed = stored?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    return trimmed.isEmpty ? nil : trimmed
}

/// A stored equipment name as shown. The stored value stays English; a name not
/// listed here is returned as it is.
public func equipmentDisplayName(_ equipment: String) -> String {
    switch equipment {
    case "Barbell": return localized("Barbell")
    case "Dumbbell": return localized("Dumbbell")
    case "Machine": return localized("Machine")
    case "Cable": return localized("Cable")
    case "Bodyweight": return localized("Bodyweight")
    case "Cardio": return localized("Cardio")
    case "Plate": return localized("Plate")
    case "Kettlebell": return localized("Kettlebell")
    case "Pull-up Bar": return localized("Pull-up Bar")
    case "Bench": return localized("Bench")
    case "Wall": return localized("Wall")
    case "Chair": return localized("Chair")
    case "Doorway": return localized("Doorway")
    case "Towel": return localized("Towel")
    case "Box": return localized("Box")
    case "Stability Ball": return localized("Stability Ball")
    case "Resistance Band": return localized("Resistance Band")
    case "Other": return localized("Other")
    case "Foam Roller": return localized("Foam Roller")
    case "Medicine Ball": return localized("Medicine Ball")
    case "EZ Bar": return localized("EZ Bar")
    case "Unspecified": return localized("Unspecified")
    default: return equipment
    }
}
