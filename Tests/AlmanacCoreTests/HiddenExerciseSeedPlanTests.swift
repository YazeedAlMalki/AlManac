import Foundation
import Testing
@testable import AlmanacCore

/// `HiddenExerciseSeedPlan`: the launch argument a UI test uses to meet an
/// exercise that has left the library.
@Suite("HiddenExerciseSeedPlan Tests")
struct HiddenExerciseSeedPlanTests {
    let db = try! TestDatabase()
    let timeModel = TimeModel(timeZone: TimeZone(identifier: "Asia/Riyadh")!)
    let now = Date(timeIntervalSince1970: 1_788_598_800)

    @Test("Only the explicit argument, fully readable, asks for a plan")
    func ordinaryLaunchGetsNothing() {
        #expect(HiddenExerciseSeedPlan.fromLaunchArguments(["Almanac"]) == nil)
        #expect(HiddenExerciseSeedPlan.fromLaunchArguments(["-AlmanacSeedHiddenExercise"]) == nil)
        #expect(HiddenExerciseSeedPlan.fromLaunchArguments(["-AlmanacSeedHiddenExercise", "x"]) == nil)
        #expect(HiddenExerciseSeedPlan.fromLaunchArguments(["-AlmanacSeedHiddenExercise", "plant"]) == .plant)
    }

    @Test("It plants one of each, twice lands the same, and clearing leaves other records alone")
    func plantsAndClears() throws {
        let sessions = WorkoutSessionStore(db: db), bouts = WorkoutBoutStore(db: db)
        let templates = PrescribedWorkoutStore(db: db), catalog = ExerciseCatalogStore(db: db)
        let mine = try catalog.insert(ExerciseCatalogDraft(sourceId: "test", exerciseId: "mine", name: "Mine",
                                                           prescriptionType: "reps_load", licenseGroup: "public-domain"))
        let today = timeModel.logicalDay(now).value
        let session = try sessions.log(WorkoutSessionDraft(date: today))
        try bouts.log(WorkoutBoutDraft(sessionId: session, exerciseCatalogId: mine, prescriptionType: "reps_load"))
        try templates.create(name: "Mine", containerType: "straight_sets")

        for _ in 1...2 { try HiddenExerciseSeedPlan.plant.apply(into: db, now: now, timeModel: timeModel) }

        let hidden = try #require(try catalog.hidden().first)
        #expect(try catalog.hidden().count == 1)
        #expect(hidden.name == HiddenExerciseSeedPlan.exercise)
        func todaysExercises() throws -> [Int64] {
            try sessions.sessions(date: today).flatMap { try bouts.bouts(sessionId: $0.id) }.map(\.exerciseCatalogId).sorted()
        }
        #expect(try todaysExercises() == [mine, hidden.id])
        let planted = try templates.templates().filter { $0.name == HiddenExerciseSeedPlan.template }
        #expect(planted.count == 1)
        #expect(try templates.items(of: #require(planted.first).id).map(\.exerciseCatalogId) == [hidden.id])
        #expect(try db.query("SELECT exerciseCatalogId AS e FROM programDayExercisePool;").map { $0.int("e") } == [hidden.id])

        try HiddenExerciseSeedPlan.clear.apply(into: db, now: now, timeModel: timeModel)

        #expect(try catalog.hidden().isEmpty)
        #expect(try todaysExercises() == [mine])
        #expect(try templates.templates().map(\.name) == ["Mine"])
        #expect(try db.query("SELECT id FROM trainingProgram;").isEmpty)
        #expect(try db.query("PRAGMA foreign_key_check;").isEmpty)
    }
}
