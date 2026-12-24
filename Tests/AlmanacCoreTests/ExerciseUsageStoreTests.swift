import Testing
import Foundation
@testable import AlmanacCore

@Suite("ExerciseUsage Tests")
struct ExerciseUsageStoreTests {
    let db = try! TestDatabase()
    var usageStore: ExerciseUsageStore { ExerciseUsageStore(db: db) }
    var sessionStore: WorkoutSessionStore { WorkoutSessionStore(db: db) }
    var boutStore: WorkoutBoutStore { WorkoutBoutStore(db: db) }

    private func makeSession(date: String) throws -> Int64 {
        try sessionStore.log(WorkoutSessionDraft(date: date))
    }

    private func makeExercise(exerciseId: String = "1", name: String = "Barbell Squat") throws -> Int64 {
        try ExerciseCatalogStore(db: db).insert(
            ExerciseCatalogDraft(sourceId: "wger", exerciseId: exerciseId, name: name,
                                  prescriptionType: "reps_load", licenseGroup: "cc0"))
    }

    @Test("Two bouts in one session count once, and the last date is the latest")
    func countsDistinctSessions() throws {
        let squat = try makeExercise()
        let later = try makeSession(date: "2026-09-17")
        let earlier = try makeSession(date: "2026-09-10")

        // The later day is logged first, so "last" cannot mean "last inserted".
        for session in [later, earlier, earlier] {
            try boutStore.log(WorkoutBoutDraft(sessionId: session, exerciseCatalogId: squat,
                                                prescriptionType: "reps_load", actualReps: 5))
        }

        #expect(try usageStore.usage() == [squat: ExerciseUsage(sessionCount: 2, lastDate: "2026-09-17", lastOrder: 3)])
    }

    @Test("A bout with a plan and nothing done is not counted")
    func plannedOnlyBoutIsNotDone() throws {
        let squat = try makeExercise()
        let session = try makeSession(date: "2026-09-17")
        try boutStore.log(WorkoutBoutDraft(sessionId: session, exerciseCatalogId: squat,
                                            prescriptionType: "reps_load",
                                            prescribedSets: 5, prescribedReps: 5, prescribedLoadKg: 100,
                                            prescribedDurationSeconds: 60, prescribedDistanceMeters: 400,
                                            prescribedRounds: 3))

        #expect(try usageStore.usage().isEmpty)
    }

    @Test("Any one actual figure is enough", arguments: ["sets", "reps", "load", "duration", "distance", "rounds", "elapsed"])
    func oneActualIsDone(figure: String) throws {
        let squat = try makeExercise()
        var draft = WorkoutBoutDraft(sessionId: try makeSession(date: "2026-09-17"),
                                      exerciseCatalogId: squat, prescriptionType: "reps_load")
        switch figure {
        case "sets": draft.actualSets = 3
        case "reps": draft.actualReps = 8
        case "load": draft.actualLoadKg = 100
        case "duration": draft.actualDurationSeconds = 60
        case "distance": draft.actualDistanceMeters = 400
        case "rounds": draft.actualRounds = 4
        default: draft.elapsedSeconds = 90
        }
        try boutStore.log(draft)

        #expect(try usageStore.usage()[squat]?.sessionCount == 1)
    }

    // Release work (foam rolling) can be logged as only an effort rating and notes.
    @Test("A bout with only an effort rating is counted")
    func effortOnlyBoutIsDone() throws {
        let roll = try makeExercise(name: "Foam Roll Quads")
        let session = try makeSession(date: "2026-09-17")
        try boutStore.log(WorkoutBoutDraft(sessionId: session, exerciseCatalogId: roll,
                                            prescriptionType: "release", rpe: 4))

        #expect(try usageStore.usage()[roll]?.sessionCount == 1)
    }

    @Test("A deleted bout is not counted")
    func deletedBoutIsNotCounted() throws {
        let squat = try makeExercise()
        let session = try makeSession(date: "2026-09-17")
        let bout = try boutStore.log(WorkoutBoutDraft(sessionId: session, exerciseCatalogId: squat,
                                                       prescriptionType: "reps_load", actualReps: 5))
        try boutStore.delete(id: bout)

        #expect(try usageStore.usage().isEmpty)
    }

    @Test("Bouts in a deleted session are not counted")
    func deletedSessionIsNotCounted() throws {
        let squat = try makeExercise()
        let kept = try makeSession(date: "2026-09-10")
        let deleted = try makeSession(date: "2026-09-17")
        for session in [kept, deleted] {
            try boutStore.log(WorkoutBoutDraft(sessionId: session, exerciseCatalogId: squat,
                                                prescriptionType: "reps_load", actualReps: 5))
        }
        try sessionStore.delete(id: deleted)

        #expect(try usageStore.usage() == [squat: ExerciseUsage(sessionCount: 1, lastDate: "2026-09-10", lastOrder: 1)])
    }
}
