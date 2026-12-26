import Testing
@testable import AlmanacCore

@Suite struct WorkoutActivityNamesTests {
    @Test func theNumberFromHealthNamesTheActivity() {
        #expect(WorkoutActivity.identifier(rawValue: 37) == "running")
        #expect(WorkoutActivity.label(for: WorkoutActivity.identifier(rawValue: 50)) == "Traditional Strength Training")
        #expect(WorkoutActivity.identifier(rawValue: 81) == nil)
    }

    /// What `String(describing:)` produced, as `spaced` then stored it.
    @Test func aWorkoutStoredAsItsNumberIsNamed() {
        let stored = WorkoutActivity.spaced("HKWorkoutActivityType(rawValue: 37)")
        #expect(WorkoutActivity.displayName(forStored: stored) == localized("Running"))
    }

    @Test func aStoredLabelIsTranslatedAndOtherTextIsKept() {
        #expect(WorkoutActivity.displayName(forStored: "Track and Field") == localized("Track and Field"))
        #expect(WorkoutActivity.displayName(forStored: "Evening push day") == "Evening push day")
        #expect(WorkoutActivity.displayName(forStored: "Something(rawValue: 9999)") == "Something(rawValue: 9999)")
    }
}
