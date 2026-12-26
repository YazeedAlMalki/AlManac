import Foundation

/// What the app does to its database at every launch, after the migrations and
/// before the first screen: put in the bundled lab and exercise content, then
/// check that every exercise names a picture this build ships.
///
/// One function, because two callers must agree on it. The app runs it on the
/// live database and does not open if it throws. `restoreBundle` runs it on the
/// private copy of a backup first, so a backup this app could not open is
/// refused while the live data is still there. A launch step that can throw on
/// what the database holds belongs here, not beside the call. (Audit finding S-20.)
public enum LaunchContent {
    public static func load(into db: Database) throws {
        try LabCatalogSeed.seed(into: LabCatalogStore(db: db))
        let exercises = ExerciseCatalogStore(db: db)
        try WorkoutGuideSeed.seed(into: exercises)
        try ExerciseLibrarySeed.seed(into: exercises)
        // Checked here as well as in the test suite: an exercise with no
        // demonstration graphic must not reach a user's device.
        try ExerciseGraphicAudit.assertEveryExerciseHasGraphic(try exercises.all())
    }
}
