import Foundation

/// A launch argument that plants an exercise no longer in the library, for UI
/// tests: one bout logged today, one template and one program day hold it, as on
/// a phone Migration 076 upgraded. No screen can hide an exercise, and a new
/// simulator never had one.
///
/// `-AlmanacSeedHiddenExercise plant` replaces what an earlier run left;
/// `clear` only removes it. Everything it touches is found by its own names, so
/// nothing else in the simulator's shared database changes.
///
/// An ordinary launch carries no such argument and gets nil; that and the
/// `#if DEBUG` around the one call site keep this away from real records.
public enum HiddenExerciseSeedPlan: String, Sendable {
    case plant, clear

    public static let launchArgument = "-AlmanacSeedHiddenExercise"
    static let sourceId = "ui-test"
    static let exercise = "Hidden test exercise", template = "Hidden test template"
    static let program = "Hidden test program", day = "Hidden test day"

    public static func fromLaunchArguments(_ arguments: [String]) -> HiddenExerciseSeedPlan? {
        guard let index = arguments.firstIndex(of: launchArgument), arguments.indices.contains(index + 1) else { return nil }
        return HiddenExerciseSeedPlan(rawValue: arguments[index + 1])
    }

    public func apply(into db: Database, now: Date, timeModel: TimeModel) throws {
        try clear(db)
        guard self == .plant else { return }

        let catalog = ExerciseCatalogStore(db: db)
        let id = try catalog.insert(ExerciseCatalogDraft(
            sourceId: Self.sourceId, exerciseId: "hidden", name: Self.exercise, category: "Chest",
            prescriptionType: "reps_load", licenseGroup: "public-domain"))

        let session = try WorkoutSessionStore(db: db).log(
            WorkoutSessionDraft(date: timeModel.logicalDay(now).value, notes: Self.exercise))
        try WorkoutBoutStore(db: db).log(WorkoutBoutDraft(
            sessionId: session, exerciseCatalogId: id, prescriptionType: "reps_load",
            actualSets: 3, actualReps: 8, actualLoadKg: 20))

        let templates = PrescribedWorkoutStore(db: db)
        try templates.setItems([PrescribedWorkoutItemDraft(
            exerciseCatalogId: id, prescriptionType: "reps_load", prescribedSets: 3, prescribedReps: 8)],
            for: templates.create(name: Self.template, containerType: TrainingContainer.straightSets.rawValue))

        let program = try ProgramStore(db: db).create(name: Self.program)
        let day = try ProgramDayStore(db: db).create(programId: program, label: Self.day)
        try ProgramDayExercisePoolStore(db: db).add(PoolItemDraft(
            programDayId: day, exerciseCatalogId: id, rotationPosition: 0,
            prescriptionType: "reps_load", prescribedSets: 3, prescribedReps: 8))

        try catalog.delete(id: id)
    }

    /// Erased, not soft-deleted: these are a test's own rows. Children first.
    private func clear(_ db: Database) throws {
        let exercise = "(SELECT id FROM exerciseCatalog WHERE sourceId = '\(Self.sourceId)')"
        let template = "(SELECT id FROM prescribedWorkout WHERE name = '\(Self.template)')"
        let program = "(SELECT id FROM trainingProgram WHERE name = '\(Self.program)')"
        try db.transaction {
            for sql in [
                "DELETE FROM workoutBout WHERE exerciseCatalogId IN \(exercise);",
                """
                DELETE FROM workoutSession WHERE notes = '\(Self.exercise)'
                    AND id NOT IN (SELECT sessionId FROM workoutBout);
                """,
                "DELETE FROM prescribedWorkoutItem WHERE prescribedWorkoutId IN \(template);",
                "DELETE FROM prescribedWorkout WHERE id IN \(template);",
                "DELETE FROM programDayExercisePool WHERE programDayId IN (SELECT id FROM programDay WHERE programId IN \(program));",
                "DELETE FROM programDay WHERE programId IN \(program);",
                "DELETE FROM trainingProgram WHERE id IN \(program);",
                "DELETE FROM exerciseMuscle WHERE exerciseCatalogId IN \(exercise);",
                "DELETE FROM exerciseCatalog WHERE sourceId = '\(Self.sourceId)';"
            ] { try db.run(sql) }
        }
    }
}
