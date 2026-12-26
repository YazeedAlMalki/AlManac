import Foundation

/// The names behind `HKWorkoutActivityType`'s numbers, and what a stored label
/// is called on screen.
///
/// Swift prints an imported Objective-C case as `HKWorkoutActivityType(rawValue: 37)`,
/// not as `running`, so workouts synced before 2026-12-26 are stored under that
/// text. It is read back here rather than rewritten: stored values stay.
extension WorkoutActivity {
    private static let identifiers: [Int: String] = [
        1: "americanFootball", 2: "archery", 3: "australianFootball", 4: "badminton",
        5: "baseball", 6: "basketball", 7: "bowling", 8: "boxing",
        9: "climbing", 10: "cricket", 11: "crossTraining", 12: "curling",
        13: "cycling", 14: "dance", 15: "danceInspiredTraining", 16: "elliptical",
        17: "equestrianSports", 18: "fencing", 19: "fishing", 20: "functionalStrengthTraining",
        21: "golf", 22: "gymnastics", 23: "handball", 24: "hiking",
        25: "hockey", 26: "hunting", 27: "lacrosse", 28: "martialArts",
        29: "mindAndBody", 30: "mixedMetabolicCardioTraining", 31: "paddleSports", 32: "play",
        33: "preparationAndRecovery", 34: "racquetball", 35: "rowing", 36: "rugby",
        37: "running", 38: "sailing", 39: "skatingSports", 40: "snowSports",
        41: "soccer", 42: "softball", 43: "squash", 44: "stairClimbing",
        45: "surfingSports", 46: "swimming", 47: "tableTennis", 48: "tennis",
        49: "trackAndField", 50: "traditionalStrengthTraining", 51: "volleyball", 52: "walking",
        53: "waterFitness", 54: "waterPolo", 55: "waterSports", 56: "wrestling",
        57: "yoga", 58: "barre", 59: "coreTraining", 60: "crossCountrySkiing",
        61: "downhillSkiing", 62: "flexibility", 63: "highIntensityIntervalTraining", 64: "jumpRope",
        65: "kickboxing", 66: "pilates", 67: "snowboarding", 68: "stairs",
        69: "stepTraining", 70: "wheelchairWalkPace", 71: "wheelchairRunPace", 72: "taiChi",
        73: "mixedCardio", 74: "handCycling", 75: "discSports", 76: "fitnessGaming",
        77: "cardioDance", 78: "socialDance", 79: "pickleball", 80: "cooldown",
        82: "swimBikeRun", 83: "transition", 84: "underwaterDiving", 3000: "other",
    ]

    /// `37` → `"running"`, or nil for a number this list does not have.
    public static func identifier(rawValue: Int) -> String? { identifiers[rawValue] }

    /// The stored session type in the app's language. A label that is not one of
    /// Apple's activities is returned as it is.
    public static func displayName(forStored stored: String) -> String {
        if let match = stored.range(of: #"(?i)raw ?value: ?[0-9]+\)$"#, options: .regularExpression),
           let number = Int(stored[match].filter(\.isNumber)),
           let identifier = identifiers[number] {
            return localized(spaced(identifier))
        }
        return identifiers.values.contains { spaced($0) == stored } ? localized(stored) : stored
    }
}
