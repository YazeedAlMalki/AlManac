import SwiftUI
import AlmanacCore

/// Owns training/exercise logging state, the same pattern as
/// `HydrationModel`/`ReadinessModel` — one shared `Database`, configured
/// once from `AlmanacApp`.
///
/// `logBout` deliberately does not expose containers or multi-bout structure:
/// a quick-add flow needs one ad-hoc "today's session" to log bouts against;
/// each bout's `prescriptionType`/fields come straight from the exercise
/// picked, per `docs/features/training.md` §2. A template reaches the same
/// session through `applyTemplate` (2026-10-06), which fills it with the
/// template's exercises as planned bouts for the person to complete.
@MainActor
final class TrainingModel: ObservableObject {
    @Published private(set) var exercises: [ExerciseCatalogEntry] = []
    /// Exercises no longer in the library, by id. Never offered; a log, template
    /// or program can still hold one.
    @Published private var hiddenExercises: [Int64: ExerciseCatalogEntry] = [:]
    @Published private(set) var todaysBouts: [WorkoutBoutEntry] = []
    @Published private(set) var todaysSummary: WorkoutLoadSummary?
    /// Set when a read from the database failed, cleared the moment one
    /// succeeds. Distinct from an empty result: "nothing logged yet" and "could
    /// not read the log" are different claims, and a screen that shows the
    /// first when the second is true is as wrong as one that renders a missing
    /// reading as zero.
    @Published private(set) var readProblem: String?

    private var db: Database?
    private var catalogStore: ExerciseCatalogStore?
    private var sessionStore: WorkoutSessionStore?
    private var boutStore: WorkoutBoutStore?
    private let timeModel = TimeModel(timeZone: .current)

    /// The connection, for the screens that read their own tables.
    ///
    /// Exposed rather than each of those screens taking a second `Database` and
    /// a second `AppGroupDatabase` connection: this app opens its database once
    /// in `AlmanacApp` and shares it, and a review screen that opened its own
    /// would be a second writer against the same file.
    ///
    /// Nil before `configure(db:)` has run, which is why every screen that takes
    /// it also disables its own entry point rather than opening empty.
    var database: Database? { db }

    func configure(db: Database?) {
        guard let db, self.db == nil else { return }
        self.db = db
        catalogStore = ExerciseCatalogStore(db: db)
        sessionStore = WorkoutSessionStore(db: db)
        boutStore = WorkoutBoutStore(db: db)
        refresh()
    }

    func refresh() {
        guard let catalogStore, let sessionStore, let boutStore else { return }
        do {
            exercises = try catalogStore.all()
            hiddenExercises = Dictionary(uniqueKeysWithValues: try catalogStore.hidden().map { ($0.id, $0) })
            let today = timeModel.logicalDay(Date()).value
            let sessions = try sessionStore.sessions(date: today)
            var bouts: [WorkoutBoutEntry] = []
            for session in sessions {
                bouts.append(contentsOf: try boutStore.bouts(sessionId: session.id))
            }
            todaysBouts = bouts
            // Sessions as well as bouts: a workout synced from a watch has no
            // bouts, and without its duration the day's load would not change
            // when one is auto-logged.
            let summary = WorkloadComputer.summary(for: sessions, bouts: bouts)
            todaysSummary = (bouts.isEmpty && summary == WorkoutLoadSummary.empty) ? nil : summary
            readProblem = nil
        } catch {
            // Do not crash the dashboard — but do not pretend either. The old
            // comment here promised the figures would be "stale until the next
            // refresh() succeeds", which is not a self-heal: the next refresh
            // fails identically, and the user is left reading a normal-looking
            // zero-load day that is really an unreadable one. That is the
            // training equivalent of rendering a missing reading as zero.
            readProblem = String(localized: "Could not read today's training log.")
        }
    }

    /// The exercise a stored row points at, whether or not it is still in the library.
    func exercise(for exerciseCatalogId: Int64) -> ExerciseCatalogEntry? {
        hiddenExercises[exerciseCatalogId] ?? exercises.first { $0.id == exerciseCatalogId }
    }

    func exerciseName(for exerciseCatalogId: Int64) -> String {
        exercise(for: exerciseCatalogId)?.name ?? String(localized: "Unknown exercise")
    }

    func isHidden(_ exerciseCatalogId: Int64) -> Bool { hiddenExercises[exerciseCatalogId] != nil }

    /// Logs one bout against today's ad-hoc session, creating that session
    /// first if this is the first bout logged today. `exercise.prescriptionType`
    /// decides which fields the caller should have filled in — this method
    /// just writes whatever it's given, straight onto the `actual*` columns;
    /// nothing here is prescribed in advance.
    func logBout(exercise: ExerciseCatalogEntry, sets: Int?, reps: Int?, loadKg: Double?,
                 durationSeconds: Double?, distanceMeters: Double?, rounds: Int?,
                 rpe: Int?, notes: String?) throws {
        guard let sessionStore, let boutStore else {
            throw EditorFailure(message: String(localized: "The database is unavailable."))
        }
        let today = timeModel.logicalDay(Date()).value
        let sessionId: Int64
        // A session synced from a watch is not the one to attach a manually
        // logged bout to: it carries no bouts of its own, so a bout filed under
        // it would report as that workout's own detail. The user's own session
        // is preferred, and one is created only if they have none.
        let own = try sessionStore.sessions(date: today).first { $0.isOwnLog }
        if let existing = own {
            sessionId = existing.id
        } else {
            sessionId = try sessionStore.log(WorkoutSessionDraft(date: today))
        }

        let sequenceIndex = try boutStore.bouts(sessionId: sessionId).count
        try boutStore.log(WorkoutBoutDraft(
            sessionId: sessionId, exerciseCatalogId: exercise.id, sequenceIndex: sequenceIndex,
            prescriptionType: exercise.prescriptionType,
            actualSets: sets, actualReps: reps, actualLoadKg: loadKg,
            actualDurationSeconds: durationSeconds, actualDistanceMeters: distanceMeters,
            actualRounds: rounds, rpe: rpe, notes: notes))
        refresh()
    }

    // MARK: - Templates

    /// Live templates, for "Start from a template".
    func templates() throws -> [PrescribedWorkoutEntry] {
        guard let db else { return [] }
        return try PrescribedWorkoutStore(db: db).templates()
    }

    /// How many exercises each template prescribes, by template id.
    func exerciseCounts(of templates: [PrescribedWorkoutEntry]) -> [Int64: Int] {
        guard let db else { return [:] }
        let store = PrescribedWorkoutStore(db: db)
        var counts: [Int64: Int] = [:]
        for template in templates {
            counts[template.id] = (try? store.items(of: template.id).count) ?? 0
        }
        return counts
    }

    /// Fills today's own session with `template`'s exercises (`TemplateApplier`),
    /// creating the session if there is none. Throws
    /// `TemplateApplyError.sessionHasBouts` when today already holds logged bouts
    /// and `appendingAfterExisting` is false, so the screen can ask first.
    func applyTemplate(_ template: PrescribedWorkoutEntry, appendingAfterExisting: Bool) throws {
        guard let db else { throw EditorFailure(message: "The database is unavailable.") }
        try TemplateApplier(db: db).applyToDay(template: template.id,
                                               date: timeModel.logicalDay(Date()).value,
                                               appendingAfterExisting: appendingAfterExisting)
        refresh()
    }

    func deleteBout(id: Int64) throws {
        guard let boutStore else { throw EditorFailure(message: String(localized: "The database is unavailable.")) }
        try boutStore.delete(id: id)
        refresh()
    }

    /// The catalogue ready to browse: every exercise, the muscles it also works,
    /// and when it was last done. Throws, so the browser can tell a catalogue it
    /// could not read from an empty one.
    func exerciseIndex() throws -> ExerciseIndex {
        guard let db, let catalogStore else {
            throw EditorFailure(message: String(localized: "The database is unavailable."))
        }
        return try ExerciseIndex(exercises: catalogStore.all(),
                                 secondary: catalogStore.secondaryMuscles(),
                                 usage: ExerciseUsageStore(db: db).usage())
    }

    /// One exercise's page, read once and off the main thread. A failure comes
    /// back as one, so the page can tell a history it could not read from an
    /// empty one.
    func page(for exerciseCatalogId: Int64) async -> Result<ExercisePage, any Error> {
        guard let db else {
            return .failure(EditorFailure(message: String(localized: "The database is unavailable.")))
        }
        return await Task.detached(priority: .userInitiated) {
            Result { try ExercisePage(db: db, exerciseCatalogId: exerciseCatalogId) }
        }.value
    }

    /// The day being logged now.
    var today: LogicalDay { timeModel.logicalDay(Date()) }
}
