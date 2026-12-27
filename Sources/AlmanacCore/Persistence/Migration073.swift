import Foundation

/// Migration 073 — the diet layer on top of `goal_target_snapshot`.
///
/// Additive only. A snapshot written before this one reads as "no diet, net
/// carbs", which is what it was: nothing could choose a diet then.
///
/// `target_rules` holds the diet's rules as they were when the person committed
/// to it, not a pointer to the catalog. The catalog's figures can change after
/// the clinician's review, and a day already lived under the old ones must keep
/// them. The person's goal weight is not a new column: it is
/// `target_body_weight_kg`, which 047 already has.
///
/// `planned_training` is one row a day: how long the person means to train, so
/// Carb-Periodized has a carbohydrate target before anything is logged.
public enum Migration073_DietProfile: Migration {
    public static let version = 73
    public static let name = "diet_profile"

    public static func up(_ db: Database) throws {
        try db.execute("""
        ALTER TABLE goal_target_snapshot ADD COLUMN diet_id TEXT NOT NULL DEFAULT 'none';
        ALTER TABLE goal_target_snapshot ADD COLUMN diet_definition_version INTEGER;
        ALTER TABLE goal_target_snapshot ADD COLUMN target_rules TEXT;
        ALTER TABLE goal_target_snapshot ADD COLUMN ref_weight_basis TEXT
            CHECK (ref_weight_basis IN ('goal', 'current'));
        ALTER TABLE goal_target_snapshot ADD COLUMN ref_weight_kg REAL;
        ALTER TABLE goal_target_snapshot ADD COLUMN fiber_target_g REAL;
        ALTER TABLE goal_target_snapshot ADD COLUMN carb_counting_mode TEXT NOT NULL DEFAULT 'net'
            CHECK (carb_counting_mode IN ('net', 'total'));
        ALTER TABLE goal_target_snapshot ADD COLUMN start_choice TEXT
            CHECK (start_choice IN ('today', 'tomorrow'));
        ALTER TABLE goal_target_snapshot ADD COLUMN override_decisions TEXT;

        CREATE TABLE planned_training (
            logical_day TEXT PRIMARY KEY NOT NULL,
            minutes INTEGER NOT NULL CHECK (minutes > 0 AND minutes <= 1440),
            effort INTEGER CHECK (effort BETWEEN 1 AND 10),
            updated_at TEXT NOT NULL
        );
        """)
    }
}
