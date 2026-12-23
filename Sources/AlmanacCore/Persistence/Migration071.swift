import Foundation

/// Migration 071 — day indexes on `vitals_record`.
///
/// Additive only: two indexes, no table or row changes.
///
/// `vitals_record` was indexed on `(metric, timestamp)` and on the HealthKit
/// UUID, but almost every read the app makes is by **logical day**: Today's
/// timeline (`records(for:)`, `logicalDay = ?`), the insight series and
/// achievements (`metric = ? AND logicalDay IN (…)` and ranges). With a few
/// manual readings that never mattered. With Apple Health connected it is
/// hundreds of thousands of steps and energy rows, and each of those reads
/// scanned the whole table or every row of a metric — on the main thread, on
/// every refresh (owner, iPhone 16, 2026-11-30).
public enum Migration071_VitalsDayIndexes: Migration {
    public static let version = 71
    public static let name = "vitals_day_indexes"

    public static func up(_ db: Database) throws {
        try db.execute("""
        CREATE INDEX IF NOT EXISTS idx_vitals_record_logical_day
            ON vitals_record(logicalDay);
        CREATE INDEX IF NOT EXISTS idx_vitals_record_metric_logical_day
            ON vitals_record(metric, logicalDay);
        """)
    }
}
