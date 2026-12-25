import Foundation

/// How often and how recently one exercise has been done.
public struct ExerciseUsage: Sendable, Hashable {
    public let sessionCount: Int
    public let lastDate: String
    /// Its place among all exercises by when each was last done; a higher one is
    /// later. The date alone leaves a day's exercises tied. Comparable only
    /// within one `usage()` answer.
    public let lastOrder: Int

    public init(sessionCount: Int, lastDate: String, lastOrder: Int) {
        self.sessionCount = sessionCount
        self.lastDate = lastDate
        self.lastOrder = lastOrder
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
    ///
    /// Within a day, last means saved last: a template's rows exist before they
    /// are done, so the order they were created in says nothing. `updatedAt`
    /// holds whole seconds, and the row's id settles two saves in one second.
    public func usage() throws -> [Int64: ExerciseUsage] {
        let rows = try db.query("""
        SELECT exerciseCatalogId, COUNT(DISTINCT sessionId) as sessionCount,
               MAX(date) as lastDate, MAX(doneOrder) as lastOrder
        FROM (
            SELECT b.exerciseCatalogId, b.sessionId, s.date,
                   ROW_NUMBER() OVER (ORDER BY s.date, b.updatedAt, b.id) as doneOrder
            FROM workoutBout b
            JOIN workoutSession s ON s.id = b.sessionId
            WHERE b.deletedAt IS NULL AND s.deletedAt IS NULL
              AND COALESCE(b.actualSets, b.actualReps, b.actualLoadKg,
                           b.actualDurationSeconds, b.actualDistanceMeters, b.actualRounds,
                           b.elapsedSeconds, b.rpe) IS NOT NULL
        )
        GROUP BY exerciseCatalogId;
        """)

        var usage: [Int64: ExerciseUsage] = [:]
        for row in rows {
            guard let exerciseCatalogId = row.int("exerciseCatalogId"),
                  let sessionCount = row.int("sessionCount"),
                  let lastDate = row.string("lastDate"),
                  let lastOrder = row.int("lastOrder") else { continue }
            usage[exerciseCatalogId] = ExerciseUsage(sessionCount: Int(sessionCount), lastDate: lastDate,
                                                     lastOrder: Int(lastOrder))
        }
        return usage
    }
}
