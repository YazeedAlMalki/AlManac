import Testing
@testable import AlmanacCore

/// The muscle → body region mapping behind browsing by body area. Expected
/// values are the plan's table, written out rather than derived from the code.
@Suite("Muscle regions")
struct MuscleRegionTests {
    @Test func armsHoldsBicepsTricepsForearms() {
        for m in ["Biceps", "Triceps", "Forearms"] { #expect(BodyRegion.of(m) == .arms) }
    }

    @Test(arguments: [
        (BodyRegion.chest, ["Chest"]),
        (.back, ["Lats", "Upper Back", "Traps", "Lower Back", "Back"]),
        (.shoulders, ["Shoulders", "Rear Delts", "Neck"]),
        (.legs, ["Quads", "Hamstrings", "Glutes", "Calves", "Adductors", "Abductors",
                 "Hips", "Legs", "Posterior Chain"]),
        (.core, ["Core"]),
        (.other, ["Mobility", "Unassigned"]),
    ])
    func storedMusclesLandInTheirRegion(region: BodyRegion, muscles: [String]) {
        for m in muscles { #expect(BodyRegion.of(m) == region, "\(m)") }
    }

    @Test func unknownAndMissingGoToOther() {
        #expect(BodyRegion.of(nil) == .other)
        #expect(BodyRegion.of("Something New") == .other)
    }

    /// The mapping against the shipped data: a muscle name nobody placed would
    /// quietly drop its exercises into Other.
    @Test func everySeededMuscleHasADeliberateRegion() throws {
        let db = try TestDatabase()
        let store = ExerciseCatalogStore(db: db)
        try WorkoutGuideSeed.seed(into: store)
        try ExerciseLibrarySeed.seed(into: store)
        let entries = try store.all().filter { $0.category != "Mobility" }
        #expect(!entries.isEmpty)
        for e in entries {
            #expect(BodyRegion.of(e.category) != .other, "\(e.name): \(e.category ?? "nil")")
        }
    }

    // The tests run in the development language, so the English key comes back.
    @Test func regionsHaveEnglishNames() {
        #expect(BodyRegion.allCases.map(\.displayName)
                == ["Chest", "Back", "Shoulders & neck", "Arms", "Legs", "Core", "Other"])
    }

    @Test func muscleNamesReadAsStoredAndUnknownOnesPassThrough() {
        #expect(muscleDisplayName("Upper Back") == "Upper Back")
        #expect(muscleDisplayName("Posterior Chain") == "Posterior Chain")
        #expect(muscleDisplayName("Something New") == "Something New")
    }

    @Test func everyRegionAndMuscleHasArabic() throws {
        let arabic = try LocalizationTableTests().table("ar")
        let muscles = ["Chest", "Lats", "Upper Back", "Traps", "Lower Back", "Back",
                       "Shoulders", "Rear Delts", "Neck", "Biceps", "Triceps", "Forearms",
                       "Quads", "Hamstrings", "Glutes", "Calves", "Adductors", "Abductors",
                       "Hips", "Legs", "Posterior Chain", "Core", "Mobility", "Unassigned"]
        for key in BodyRegion.allCases.map(\.displayName) + muscles {
            #expect(arabic[key]?.isEmpty == false, "no Arabic for \(key)")
        }
    }
}
