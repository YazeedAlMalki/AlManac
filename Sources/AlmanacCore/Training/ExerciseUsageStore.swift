import Foundation

/// How often and how recently one exercise has been done.
public struct ExerciseUsage: Sendable, Hashable {
    public let sessionCount: Int
    public let lastDate: String

    public init(sessionCount: Int, lastDate: String) {
        self.sessionCount = sessionCount
        self.lastDate = lastDate
    }
}

/// Usage across the whole catalogue, for "Done before", "Recently done" and
/// "Most done".
public struct ExerciseUsageStore: @unchecked Sendable {
    let db: Database

    public init(db: Database) {
        self.db = db
    }

    /// Keyed by catalogue id, in **one** query: a list of a thousand exercises
    /// cannot ask once per row. Exercises never done are absent.
    ///
    /// Done means a live bout in a live session that was performed, as
    /// `WorkloadComputer.wasPerformed` defines it: the query mirrors that list,
    /// so change the two together. A plan alone is not enough.
    public func usage() throws -> [Int64: ExerciseUsage] {
        let rows = try db.query("""
        SELECT b.exerciseCatalogId as exerciseCatalogId,
               COUNT(DISTINCT b.sessionId) as sessionCount, MAX(s.date) as lastDate
        FROM workoutBout b
        JOIN workoutSession s ON s.id = b.sessionId
        WHERE b.deletedAt IS NULL AND s.deletedAt IS NULL
          AND COALESCE(b.actualSets, b.actualReps, b.actualLoadKg,
                       b.actualDurationSeconds, b.actualDistanceMeters, b.actualRounds,
                       b.elapsedSeconds, b.rpe) IS NOT NULL
        GROUP BY b.exerciseCatalogId;
        """)

        var usage: [Int64: ExerciseUsage] = [:]
        for row in rows {
            guard let exerciseCatalogId = row.int("exerciseCatalogId"),
                  let sessionCount = row.int("sessionCount"),
                  let lastDate = row.string("lastDate") else { continue }
            usage[exerciseCatalogId] = ExerciseUsage(sessionCount: Int(sessionCount), lastDate: lastDate)
        }
        return usage
    }
}
