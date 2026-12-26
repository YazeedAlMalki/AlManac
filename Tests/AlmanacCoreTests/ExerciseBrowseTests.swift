import Foundation
import Testing
@testable import AlmanacCore

/// The index behind browsing, filtering and sorting the exercise catalogue.
/// Rows go through the real store, so the index is fed what the app feeds it.
@Suite("ExerciseBrowse")
struct ExerciseBrowseTests {
    let db = try! TestDatabase()
    var store: ExerciseCatalogStore { ExerciseCatalogStore(db: db) }

    @discardableResult
    private func add(_ name: String, _ muscle: String? = "Biceps", equipment: String? = "Barbell",
                     type: String = "reps_load", also: [String] = []) throws -> Int64 {
        // Names repeat in the real catalogue, so the source's id cannot be the name.
        let id = try store.insert(ExerciseCatalogDraft(
            sourceId: "test", exerciseId: "\(name)#\(try store.all().count)", name: name,
            category: muscle, equipment: equipment, prescriptionType: type, licenseGroup: "cc0"))
        for other in also { try store.addMuscle(to: id, muscle: other) }
        return id
    }

    private func index(usage: [Int64: ExerciseUsage] = [:]) throws -> ExerciseIndex {
        ExerciseIndex(exercises: try store.all(), secondary: try store.secondaryMuscles(), usage: usage)
    }

    @Test func primaryAndSecondaryAreSeparate() throws {
        try add("Close-Grip Bench", "Triceps", also: ["Chest"])
        let index = try index()

        let chest = index.results(muscle: "Chest", filter: ExerciseFilter(), sort: .name)
        #expect(chest.primary.map(\.name) == [])
        #expect(chest.secondary.map(\.name) == ["Close-Grip Bench"])
        let triceps = index.results(muscle: "Triceps", filter: ExerciseFilter(), sort: .name)
        #expect(triceps.primary.map(\.name) == ["Close-Grip Bench"])
        #expect(triceps.secondary.map(\.name) == [])
    }

    /// The caller may hand in a "secondary" muscle that repeats the primary one.
    @Test func neverInBothLists() throws {
        let id = try add("Curl")
        let index = ExerciseIndex(exercises: try store.all(), secondary: [id: ["Biceps"]], usage: [:])

        let biceps = index.results(muscle: "Biceps", filter: ExerciseFilter(), sort: .name)
        #expect(biceps.primary.map(\.name) == ["Curl"])
        #expect(biceps.secondary.map(\.name) == [])
    }

    @Test func secondaryMuscleNamesAreTrimmed() throws {
        let row = try add("Row", "Back")
        // Two spellings of one muscle are one, and a blank name is none.
        let pull = try add("Pull", "Back")
        let index = ExerciseIndex(exercises: try store.all(),
                                  secondary: [row: [" Biceps "], pull: ["Biceps", "Biceps\n", "  "]], usage: [:])

        #expect(index.results(muscle: "Biceps", filter: ExerciseFilter(), sort: .name)
            .secondary.map(\.name) == ["Pull", "Row"])
        #expect(index.muscles(in: .arms).map(\.muscle) == ["Biceps"])
        #expect(index.muscles(in: .other).map(\.muscle) == [])
    }

    @Test func aSecondaryThatIsThePrimaryWithSpacesIsNotRepeated() throws {
        let id = try add("Curl")
        let index = ExerciseIndex(exercises: try store.all(), secondary: [id: [" Biceps"]], usage: [:])

        let biceps = index.results(muscle: "Biceps", filter: ExerciseFilter(), sort: .name)
        #expect(biceps.primary.map(\.name) == ["Curl"])
        #expect(biceps.secondary.map(\.name) == [])
        #expect(index.muscles(in: .arms).map(\.muscle) == ["Biceps"])
        // Untrimmed, it would be a muscle of its own, and unknown ones go here.
        #expect(index.muscles(in: .other).map(\.muscle) == [])
    }

    @Test func noMuscleMeansEveryExerciseAndNoSecondary() throws {
        try add("Bench", "Chest", also: ["Triceps"])
        try add("Mystery", nil)

        let all = try index().results(muscle: nil, filter: ExerciseFilter(), sort: .name)
        #expect(all.primary.map(\.name) == ["Bench", "Mystery"])
        #expect(all.secondary.map(\.name) == [])
    }

    private func names(_ filter: ExerciseFilter, muscle: String? = "Biceps",
                       usage: [Int64: ExerciseUsage] = [:]) throws -> [String] {
        try index(usage: usage).results(muscle: muscle, filter: filter, sort: .name).primary.map(\.name)
    }

    @Test func wordsMatchInAnyOrder() throws {
        try add("Preacher Curl")
        try add("Hammer Curl")

        #expect(try names(ExerciseFilter(text: "curl preacher")) == ["Preacher Curl"])
        #expect(try names(ExerciseFilter(text: "  CURL \n")) == ["Hammer Curl", "Preacher Curl"])
        #expect(try names(ExerciseFilter(text: "   ")) == ["Hammer Curl", "Preacher Curl"])
        #expect(try names(ExerciseFilter(text: "preacher squat")) == [])
    }

    @Test func textIgnoresDiacriticsAndKeepsHyphens() throws {
        try add("D\u{E9}velopp\u{E9} Pull-up")
        try add("Pull Up")

        #expect(try names(ExerciseFilter(text: "developpe")) == ["D\u{E9}velopp\u{E9} Pull-up"])
        #expect(try names(ExerciseFilter(text: "pull-up")) == ["D\u{E9}velopp\u{E9} Pull-up"])
    }

    /// The iOS keyboard types a curly apostrophe; the catalogue has straight ones.
    @Test func eitherApostropheFindsTheOther() throws {
        try add("Farmer's Walk")
        try add("Child\u{2019}s Pose")

        #expect(try names(ExerciseFilter(text: "farmer\u{2019}s")) == ["Farmer's Walk"])
        #expect(try names(ExerciseFilter(text: "farmer's")) == ["Farmer's Walk"])
        #expect(try names(ExerciseFilter(text: "child's")) == ["Child\u{2019}s Pose"])
        #expect(try names(ExerciseFilter(text: "childs")) == [])
    }

    @Test func equipmentOrTypeAnd() throws {
        try add("A", equipment: "Cable")
        try add("B", equipment: "Barbell")
        try add("C", equipment: "Cable", type: "duration")
        try add("D", equipment: "Dumbbell")

        let filter = ExerciseFilter(equipment: ["Cable", "Barbell"], types: ["reps_load"])
        #expect(try names(filter) == ["A", "B"])
    }

    @Test func missingEquipmentIsSelectable() throws {
        try add("None", equipment: nil)
        try add("Blank", equipment: "")
        try add("Bar")

        #expect(try names(ExerciseFilter(equipment: ["Unspecified"])) == ["Blank", "None"])
    }

    @Test func doneOnlyNarrowsBothLists() throws {
        let done = try add("Done")
        try add("Never")
        let doneDip = try add("Dip", "Triceps", also: ["Biceps"])
        try add("Skullcrusher", "Triceps", also: ["Biceps"])
        let usage = [done: ExerciseUsage(sessionCount: 1, lastDate: "2026-12-01", lastOrder: 1),
                     doneDip: ExerciseUsage(sessionCount: 1, lastDate: "2026-12-01", lastOrder: 2)]

        let results = try index(usage: usage).results(
            muscle: "Biceps", filter: ExerciseFilter(doneOnly: true), sort: .name)
        #expect(results.primary.map(\.name) == ["Done"])
        #expect(results.secondary.map(\.name) == ["Dip"])
    }

    private func done(_ count: Int, _ date: String, order: Int = 1) -> ExerciseUsage {
        ExerciseUsage(sessionCount: count, lastDate: date, lastOrder: order)
    }

    @Test func namesIgnoreCaseAndTiesGoByID() throws {
        let zed = try add("zottman")
        let first = try add("Preacher Curl")
        let second = try add("Preacher Curl")
        let bar = try add("Bar Curl")
        // Handed over backwards, so the order cannot be the input's.
        let index = ExerciseIndex(exercises: try store.all().reversed(), secondary: [:], usage: [:])

        let results = index.results(muscle: "Biceps", filter: ExerciseFilter(), sort: .name)
        #expect(results.primary.map(\.id) == [bar, first, second, zed])
    }

    @Test func recentSortsNeverDoneLastByName() throws {
        try add("Zulu Never")
        let older = try add("Alpha Older")
        try add("Mike Never")
        let newest = try add("Yankee Newest")

        let results = try index(usage: [older: done(9, "2026-11-01", order: 1),
                                         newest: done(1, "2026-12-01", order: 2)])
            .results(muscle: "Biceps", filter: ExerciseFilter(), sort: .recentlyDone)
        #expect(results.primary.map(\.name) == ["Yankee Newest", "Alpha Older", "Mike Never", "Zulu Never"])
    }

    @Test func mostDoneBreaksTiesByName() throws {
        try add("Alpha Never")
        let charlie = try add("Charlie", "Triceps", also: ["Biceps"])
        let bravo = try add("Bravo", "Triceps", also: ["Biceps"])
        let delta = try add("Delta", "Triceps", also: ["Biceps"])

        // Secondary exercises are sorted the same way as primary ones.
        let results = try index(usage: [charlie: done(2, "2026-12-01"), bravo: done(2, "2026-01-01"),
                                        delta: done(5, "2026-01-01")])
            .results(muscle: "Biceps", filter: ExerciseFilter(), sort: .mostDone)
        #expect(results.secondary.map(\.name) == ["Delta", "Bravo", "Charlie"])
        #expect(results.primary.map(\.name) == ["Alpha Never"])
    }

    @Test func musclesAreListedInTableOrderThenUnknownByName() throws {
        try add("A", "Forearms")
        try add("B", "Biceps")
        try add("C", "Biceps")
        // Triceps has no primary exercise, only a secondary one: listed, at 0.
        try add("D", "Chest", also: ["Triceps"])
        try add("E", "Zeta")
        try add("F", nil)
        try add("G", "Mobility")
        try add("H", "Alpha")
        let index = try index()

        let arms = index.muscles(in: .arms)
        #expect(arms.map(\.muscle) == ["Biceps", "Triceps", "Forearms"])
        #expect(arms.map(\.count) == [2, 0, 1])
        #expect(index.count(in: .arms) == 3)
        // Missing and unknown muscles stay reachable under Other.
        #expect(index.muscles(in: .other).map(\.muscle) == ["Mobility", "Unassigned", "Alpha", "Zeta"])
        #expect(index.count(in: .other) == 4)
        #expect(index.results(muscle: "Unassigned", filter: ExerciseFilter(), sort: .name)
            .primary.map(\.name) == ["F"])
        #expect(index.muscles(in: .legs).isEmpty)
        #expect(index.count(in: .legs) == 0)
    }

    @Test func secondaryMusclesComeBackPerExercise() throws {
        let row = try add("Row", "Back", also: ["Biceps", "Lats"])
        try add("Curl")

        #expect(try store.secondaryMuscles() == [row: ["Biceps", "Lats"]])
    }

    /// Counted from the shipped catalogue independently of this code.
    @Test func regionCountsSumToCatalogue() throws {
        try WorkoutGuideSeed.seed(into: store)
        try ExerciseLibrarySeed.seed(into: store)
        let index = try index()

        #expect(try store.all().count == 1085)
        #expect(BodyRegion.allCases.map { index.count(in: $0) } == [95, 145, 151, 169, 392, 129, 4])
        #expect(BodyRegion.allCases.reduce(0) { $0 + index.count(in: $1) } == 1085)
        let arms = index.muscles(in: .arms)
        #expect(arms.map(\.muscle) == ["Biceps", "Triceps", "Forearms"])
        #expect(arms.map(\.count) == [57, 82, 30])
    }

    @Test func equipmentOptionsCoverBothListsByNameWithUnspecifiedLast() throws {
        try add("A", equipment: nil)
        try add("B", equipment: "cable")
        try add("C", equipment: "Wall")
        try add("D", "Back", equipment: "Barbell", also: ["Biceps"])
        try add("E", "Chest", equipment: "Machine")
        let index = try index()

        #expect(index.equipmentOptions(muscle: "Biceps", keeping: []) == ["Barbell", "cable", "Wall", "Unspecified"])
        #expect(index.equipmentOptions(muscle: nil, keeping: [])
                == ["Barbell", "cable", "Machine", "Wall", "Unspecified"])
    }

    /// A set's order changes from one to the next, so one index would not show it.
    @Test func equipmentDifferingOnlyInCaseHasOneOrder() throws {
        try add("A", equipment: "cable")
        try add("B", equipment: "Cable")

        for _ in 0..<20 {
            #expect(try index().equipmentOptions(muscle: "Biceps", keeping: []) == ["Cable", "cable"])
        }
    }

    @Test func selectedOptionWithNoMatchIsKept() throws {
        try add("Curl")
        let index = try index()

        #expect(index.equipmentOptions(muscle: "Biceps", keeping: ["Sled"]) == ["Barbell", "Sled"])
        #expect(index.equipmentOptions(muscle: "Neck", keeping: ["Sled"]) == ["Sled"])
        #expect(index.typeOptions(muscle: "Biceps", keeping: ["distance"]) == ["reps_load", "distance"])
    }

    @Test func typeOptionsFollowTheKindsOrder() throws {
        try add("A", type: "hold_stretch")
        try add("B", type: "distance")
        try add("C", "Back", type: "reps_bodyweight", also: ["Biceps"])
        try add("D", "Chest", type: "duration")

        #expect(try index().typeOptions(muscle: "Biceps", keeping: [])
                == ["reps_bodyweight", "distance", "hold_stretch"])
    }

    /// The order decides, not the name, even on one date; the name only where
    /// the order says nothing.
    @Test func recentIsLastDoneFirstThenByName() throws {
        let zulu = try add("Zulu")
        let alpha = try add("Alpha")
        let old = try add("Old", "Chest")
        let ancient = try add("Ancient")
        try add("Never")
        let index = try index(usage: [zulu: done(1, "2026-12-01", order: 3),
                                      alpha: done(1, "2026-12-01", order: 2),
                                      old: done(7, "2026-01-01", order: 1),
                                      ancient: done(1, "2026-01-01", order: 1)])

        #expect(index.recent(limit: 5).map(\.name) == ["Zulu", "Alpha", "Ancient", "Old"])
        #expect(index.recent(limit: 1).map(\.name) == ["Zulu"])
    }

    /// One day's exercises share a date, and only the last few are shown, so
    /// the day alone would leave the one just logged off the list.
    @Test func recentFollowsTheOrderWithinADay() throws {
        let clock = FixedClock(Date(timeIntervalSince1970: 1_800_000_000))
        let sessions = WorkoutSessionStore(db: db, clock: clock)
        let bouts = WorkoutBoutStore(db: db, clock: clock)
        func log(_ exercise: Int64, in session: Int64) throws {
            clock.advance(by: 60)
            try bouts.log(WorkoutBoutDraft(sessionId: session, exerciseCatalogId: exercise,
                                            prescriptionType: "reps_load", actualReps: 5))
        }

        // The template's row is there before anything is done, and filled in last.
        let facePull = try add("Face Pull")
        let templates = PrescribedWorkoutStore(db: db, clock: clock)
        let template = try templates.create(name: "Finisher", containerType: "straight_sets")
        try templates.setItems([PrescribedWorkoutItemDraft(
            exerciseCatalogId: facePull, prescriptionType: "reps_load", prescribedReps: 12)], for: template)
        let applied = try TemplateApplier(db: db, clock: clock).applyToDay(template: template, date: "2026-12-24")
        let planned = try #require(applied.boutIds.first)

        let squat = try add("Squat"), bench = try add("Bench"), row = try add("Row")
        for exercise in [squat, bench, row, try add("Dip"), try add("Lunge"), try add("Curl"), bench] {
            try log(exercise, in: applied.sessionId)
        }
        // Written up late: saved after the others, done days before them.
        try log(try add("Arnold Press"), in: try sessions.log(WorkoutSessionDraft(date: "2026-12-20")))
        clock.advance(by: 60)
        try bouts.updateActuals(WorkoutBoutDraft(sessionId: applied.sessionId, exerciseCatalogId: facePull,
                                                  prescriptionType: "reps_load", actualReps: 12), id: planned)
        try add("Alpha Never")

        let index = try index(usage: ExerciseUsageStore(db: db).usage())
        #expect(index.recent(limit: 5).map(\.name) == ["Face Pull", "Bench", "Curl", "Lunge", "Dip"])
        #expect(index.results(muscle: "Biceps", filter: ExerciseFilter(), sort: .recentlyDone).primary.map(\.name)
                == ["Face Pull", "Bench", "Curl", "Lunge", "Dip", "Row", "Squat", "Arnold Press", "Alpha Never"])
    }

    /// Saves are stamped to the second, so two can share a stamp. The row added
    /// last then counts as done last.
    @Test func savesInOneSecondGoByRow() throws {
        let clock = FixedClock(Date(timeIntervalSince1970: 1_800_000_000))
        let sessions = WorkoutSessionStore(db: db, clock: clock)
        let bouts = WorkoutBoutStore(db: db, clock: clock)
        let first = try sessions.log(WorkoutSessionDraft(date: "2026-12-24"))
        let second = try sessions.log(WorkoutSessionDraft(date: "2026-12-24"))
        // Not in session order either, so nothing but the row's id gives this order.
        for (name, session) in [("Mike", second), ("Zulu", first), ("Alpha", second)] {
            try bouts.log(WorkoutBoutDraft(sessionId: session, exerciseCatalogId: try add(name),
                                            prescriptionType: "reps_load", actualReps: 5))
        }

        let index = try index(usage: ExerciseUsageStore(db: db).usage())
        #expect(index.recent(limit: 5).map(\.name) == ["Alpha", "Zulu", "Mike"])
    }

    /// Usage outlives a deleted exercise; the index only shows what it was given.
    @Test func deletedExercisesNeverComeBack() throws {
        let gone = try add("Gone")
        let kept = try add("Kept")
        try store.delete(id: gone)
        let index = try index(usage: [gone: done(3, "2026-12-20", order: 2), kept: done(1, "2026-12-01")])

        #expect(index.recent(limit: 1).map(\.name) == ["Kept"])
        #expect(index.results(muscle: nil, filter: ExerciseFilter(doneOnly: true), sort: .mostDone)
            .primary.map(\.name) == ["Kept"])
        #expect(index.count(in: .arms) == 1)
    }

    // The tests run in the development language, so the English key comes back.
    @Test func equipmentNamesReadAsStoredAndUnknownOnesPassThrough() {
        #expect(equipmentDisplayName("Pull-up Bar") == "Pull-up Bar")
        #expect(equipmentDisplayName("Unspecified") == "Unspecified")
        #expect(equipmentDisplayName("Sled") == "Sled")
    }

    /// The source keys show that `equipmentDisplayName` has a case for a value.
    /// They cannot for "Other", nor for the four `EquipmentVariant` names, which
    /// other code translates too.
    @Test func everySeededEquipmentHasArabic() throws {
        try WorkoutGuideSeed.seed(into: store)
        try ExerciseLibrarySeed.seed(into: store)
        let arabic = try LocalizationTableTests().table("ar")
        let translated = try LocalizationTableTests().sourceKeys()
        let offered = try index().equipmentOptions(muscle: nil, keeping: ["Unspecified"])

        #expect(offered.count > 10)
        for equipment in offered {
            #expect(arabic[equipment]?.isEmpty == false, "no Arabic for \(equipment)")
            // Worked out first: a failure would print the whole set.
            let hasCase = translated.contains(equipment)
            #expect(hasCase, "equipmentDisplayName has no case for \(equipment)")
        }
    }
}
