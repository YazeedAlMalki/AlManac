import Foundation
import Testing
@testable import AlmanacCore

/// An exercise that has left the library (Migration 076) still names itself in
/// old logs, templates and programs, and can be swapped for another.
@Suite("Hidden exercises")
struct HiddenExerciseTests {
    let db = try! TestDatabase()
    private var catalog: ExerciseCatalogStore { ExerciseCatalogStore(db: db) }

    private func add(_ name: String, type: String = "reps_load") throws -> Int64 {
        try catalog.insert(ExerciseCatalogDraft(sourceId: "test", exerciseId: name, name: name,
                                                prescriptionType: type, licenseGroup: "public-domain"))
    }

    @Test("Only the exercises no longer in the library are listed as hidden")
    func hiddenListsOnlyDeleted() throws {
        let kept = try add("Kept"), gone = try add("Gone")
        try catalog.delete(id: gone)
        #expect(try catalog.hidden().map(\.id) == [gone])
        #expect(try catalog.hidden().first?.name == "Gone")
        #expect(try catalog.all().map(\.id) == [kept])
    }

    @Test("Swapping a template exercise keeps the numbers the new one records, and only those")
    func swapDropsNumbersTheNewTypeDoesNotRecord() throws {
        let old = PrescribedWorkoutItemDraft(
            exerciseCatalogId: 1, prescriptionType: "reps_load", prescribedSets: 3, prescribedReps: 8,
            prescribedLoadKg: 60, prescribedDurationSeconds: 30, prescribedDistanceMeters: 100,
            prescribedWorkSeconds: 20, prescribedRestSeconds: 90, prescribedRounds: 4)
        func swapped(to type: String) throws -> PrescribedWorkoutItemDraft {
            let id = try add(type, type: type)
            let result = old.swapped(to: try #require(try catalog.exercise(id: id)))
            #expect(result.exerciseCatalogId == id)
            #expect(result.prescriptionType == type)
            #expect(result.prescribedRestSeconds == 90)
            return result
        }
        let bodyweight = try swapped(to: "reps_bodyweight")
        #expect(bodyweight.prescribedSets == 3 && bodyweight.prescribedReps == 8)
        #expect(bodyweight.prescribedLoadKg == nil && bodyweight.prescribedDurationSeconds == nil)
        #expect(bodyweight.prescribedDistanceMeters == nil && bodyweight.prescribedRounds == nil)

        let hold = try swapped(to: "hold_stretch")
        #expect(hold.prescribedDurationSeconds == 30)
        #expect(hold.prescribedSets == nil && hold.prescribedReps == nil && hold.prescribedLoadKg == nil)
    }

    @Test("Swapping a program exercise keeps its place, its rule and its prescription")
    func swapInAPool() throws {
        let old = try add("Old"), new = try add("New")
        let program = try ProgramStore(db: db).create(name: "P")
        let day = try ProgramDayStore(db: db).create(programId: program, label: "Push")
        let pool = ProgramDayExercisePoolStore(db: db)
        let id = try pool.add(PoolItemDraft(
            programDayId: day, exerciseCatalogId: old, rotationPosition: 2, positionWithinSession: 1,
            prescriptionType: "reps_load", prescribedSets: 3, prescribedReps: 8, prescribedLoadKg: 60,
            progressionEnabled: true, progressionIncrementKg: 2.5,
            progressionCondition: ProgressionCondition.allRepsCompleted.rawValue))

        #expect(try pool.setExercise(id: id, exerciseCatalogId: new))

        let item = try #require(try pool.items(programDayId: day).first)
        #expect(item.id == id && item.exerciseCatalogId == new)
        #expect(item.rotationPosition == 2 && item.positionWithinSession == 1)
        #expect(item.prescribedSets == 3 && item.prescribedReps == 8 && item.prescribedLoadKg == 60)
        #expect(item.progressionEnabled && item.progressionIncrementKg == 2.5)

        try pool.delete(id: id)
        #expect(try pool.setExercise(id: id, exerciseCatalogId: old) == false)
    }
}
