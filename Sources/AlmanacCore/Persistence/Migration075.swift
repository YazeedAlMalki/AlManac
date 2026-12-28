import Foundation

/// Migration 075 — the active calories Apple Health recorded for a workout.
///
/// Workouts already imported came without them, so their sync starts over once:
/// the same workouts are read again and matched to the same sessions by their
/// Health id. No session is added, changed by hand-entered value, or removed.
public enum Migration075_WorkoutCalories: Migration {
    public static let version = 75
    public static let name = "workout_calories"

    public static func up(_ db: Database) throws {
        try db.execute("ALTER TABLE workoutSession ADD COLUMN healthActiveKcal REAL CHECK (healthActiveKcal > 0);")
        try db.execute("UPDATE sync_anchor SET anchorData = NULL WHERE sampleType = 'workouts';")
    }
}
