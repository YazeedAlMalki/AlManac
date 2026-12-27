import Foundation

/// Migration 074 — how far from a target the Nutrition ring still counts.
///
/// One row per change, never updated: a past day is judged by the limits that
/// were in force then. An empty table means the person has not said, and then
/// there is no Nutrition ring at all.
public enum Migration074_NutritionRingLimits: Migration {
    public static let version = 74
    public static let name = "nutrition_ring_limits"

    public static func up(_ db: Database) throws {
        try db.execute("""
        CREATE TABLE nutrition_ring_limits (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            effective_date TEXT NOT NULL,
            hit_percent REAL NOT NULL CHECK (hit_percent >= 0 AND hit_percent <= 100),
            off_percent REAL NOT NULL CHECK (off_percent > hit_percent AND off_percent <= 100),
            created_at TEXT NOT NULL
        );
        CREATE INDEX idx_nutrition_ring_limits_date ON nutrition_ring_limits(effective_date);
        """)
    }
}
