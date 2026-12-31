import Foundation

/// The sports a person can choose from in Profile (owner, 2026-12-30).
///
/// Named as synced workouts are, so "Table Tennis" is one sport in both places
/// and has the same Arabic. Stored in English, shown in the app's language.
public enum SportList {
    /// Apple's activities that a person would name as their sport. Left out:
    /// parts of a workout (cooldown, transition), and vague ones (play, other).
    private static let fromHealth = [
        "americanFootball", "archery", "australianFootball", "badminton", "barre", "baseball", "basketball",
        "bowling", "boxing", "climbing", "coreTraining", "cricket", "crossCountrySkiing", "crossTraining",
        "curling", "cycling", "dance", "discSports", "downhillSkiing", "equestrianSports", "fencing", "fishing",
        "flexibility", "functionalStrengthTraining", "golf", "gymnastics", "handCycling", "handball",
        "highIntensityIntervalTraining", "hiking", "hockey", "hunting", "jumpRope", "kickboxing", "lacrosse",
        "martialArts", "paddleSports", "pickleball", "pilates", "racquetball", "rowing", "rugby", "running",
        "sailing", "skatingSports", "snowboarding", "soccer", "softball", "squash", "stairClimbing",
        "surfingSports", "swimBikeRun", "swimming", "tableTennis", "taiChi", "tennis", "trackAndField",
        "traditionalStrengthTraining", "underwaterDiving", "volleyball", "walking", "waterFitness", "waterPolo",
        "wheelchairRunPace", "wheelchairWalkPace", "wrestling", "yoga",
    ]

    public static let all = fromHealth.map(WorkoutActivity.spaced) + ["CrossFit", "Judo", "Karate", "Padel", "Taekwondo"]

    /// Each sport's title, looked up once: Profile asks for all of them every time
    /// it draws. Changing the language restarts the app.
    private static let titles = Dictionary(uniqueKeysWithValues: all.map { ($0, lookUpTitle(of: $0)) })

    /// `all` in the app's alphabetical order.
    private static let sorted = all.sorted {
        title(of: $0).localizedCaseInsensitiveCompare(title(of: $1)) == .orderedAscending
    }

    /// What `tidied` recognizes a sport by, in small letters: its English name
    /// and its title. The first sport of two that share one has it.
    private static let known = Dictionary(all.flatMap { [($0.lowercased(), $0), (title(of: $0).lowercased(), $0)] },
                                          uniquingKeysWith: { first, _ in first })

    /// A stored sport in the app's language. One typed before there was a list
    /// is shown as it was typed.
    public static func title(of sport: String) -> String { titles[sport] ?? lookUpTitle(of: sport) }

    private static func lookUpTitle(of sport: String) -> String {
        switch sport {
        case "CrossFit": return localized("CrossFit")
        case "Judo": return localized("Judo")
        case "Karate": return localized("Karate")
        case "Padel": return localized("Padel")
        case "Taekwondo": return localized("Taekwondo")
        default: return WorkoutActivity.displayName(forStored: sport)
        }
    }

    /// `sports` with each one the list knows under the list's own name. The
    /// rest are kept as typed; blanks and repeats go.
    public static func tidied(_ sports: [String]) -> [String] {
        var seen = Set<String>()
        return sports.compactMap { typed in
            let text = typed.trimmingCharacters(in: .whitespacesAndNewlines)
            let sport = known[text.lowercased()] ?? text
            return !sport.isEmpty && seen.insert(sport.lowercased()).inserted ? sport : nil
        }
    }

    /// What the list still offers, in the app's alphabetical order.
    public static func choices(besides chosen: [String]) -> [String] {
        let taken = Set(tidied(chosen))
        return sorted.filter { !taken.contains($0) }
    }
}
