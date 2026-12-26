import Foundation

/// Migration 072 — the tables behind the body figure.
///
/// Additive only. `body_measurement` checks its point names, and SQLite cannot
/// widen a CHECK without rebuilding the table, so shoulders and forearm get a
/// table of their own with the same columns. Its ids start above 2^40, so an
/// id alone says which table a reading is in; `BodyMeasurementStore` reads both.
///
/// Readings already kept under a point of the person's own called "shoulders"
/// or "forearm", in cm, move into the built-in point. Unlike the new table, the
/// old one never checked its values or dates, so a reading the new table could
/// not hold or show stays where it was, with its point, rather than stopping
/// the app from opening or being lost.
public enum Migration072_BodyFigure: Migration {
    public static let version = 72
    public static let name = "body_figure"

    static let firstAddedID: Int64 = 1 << 40

    /// The reminder to measure again, on: the design has the app send it.
    static let defaults: [(type: String, isEnabled: Bool, suppressDuringDryFast: Bool,
                           suppressDuringConfirmedFast: Bool)] = [
        ("circumference", true, false, false)
    ]

    public static func up(_ db: Database) throws {
        try db.execute("""
        CREATE TABLE body_measurement_added (
            id INTEGER PRIMARY KEY AUTOINCREMENT CHECK (id > \(firstAddedID)),
            measured_at TEXT NOT NULL,
            logical_day TEXT NOT NULL,
            measurement_type TEXT NOT NULL CHECK (measurement_type IN ('shoulders', 'forearm')),
            side TEXT CHECK (side IN ('left', 'right')),
            value_cm REAL NOT NULL CHECK (value_cm > 0),
            source TEXT NOT NULL DEFAULT 'manual' CHECK (source = 'manual'),
            source_identifier TEXT CHECK (source_identifier IS NULL),
            note TEXT,
            is_edited INTEGER NOT NULL DEFAULT 0 CHECK (is_edited IN (0, 1)),
            CHECK (side IS NULL OR measurement_type = 'forearm')
        );
        INSERT INTO sqlite_sequence (name, seq) VALUES ('body_measurement_added', \(firstAddedID));
        CREATE INDEX idx_body_measurement_added_day ON body_measurement_added(logical_day, measured_at);

        CREATE TABLE body_type_choice (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            chosen_at TEXT NOT NULL,
            logical_day TEXT NOT NULL,
            body_type TEXT NOT NULL CHECK (body_type IN
                ('lean', 'average', 'muscular', 'skinnyFat', 'higherBodyFat', 'muchHigherBodyFat')),
            baseline_body_fat_pct REAL
        );

        CREATE TABLE body_figure_settings (
            id INTEGER PRIMARY KEY CHECK (id = 1),
            figure_sex TEXT CHECK (figure_sex IN ('male', 'female')),
            show_sides INTEGER NOT NULL DEFAULT 0 CHECK (show_sides IN (0, 1)),
            setup_completed_at TEXT
        );

        CREATE TEMP TABLE moving_measurement AS
            SELECT l.id, l.definitionId, l.timestamp, l.logicalDay, l.value, l.notes,
                   lower(trim(d.name)) AS point
            FROM custom_measurement_log l
            JOIN custom_measurement_definition d ON d.id = l.definitionId
            WHERE d.unit = 'cm' AND lower(trim(d.name)) IN ('shoulders', 'forearm')
              AND typeof(l.value) IN ('real', 'integer') AND l.value > 0
              AND l.timestamp GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z';
        INSERT INTO body_measurement_added (measured_at, logical_day, measurement_type, value_cm, note)
            SELECT timestamp, logicalDay, point, value, notes FROM moving_measurement ORDER BY timestamp, id;
        DELETE FROM custom_measurement_log WHERE id IN (SELECT id FROM moving_measurement);
        DROP TABLE moving_measurement;
        DELETE FROM custom_measurement_definition
            WHERE unit = 'cm' AND lower(trim(name)) IN ('shoulders', 'forearm')
              AND NOT EXISTS (SELECT 1 FROM custom_measurement_log l
                              WHERE l.definitionId = custom_measurement_definition.id);
        """)

        let now = ISO8601DateFormatter().string(from: Date())
        for rule in defaults {
            try db.run("""
            INSERT OR IGNORE INTO notification_rule
                (type, isEnabled, suppressDuringDryFast, suppressDuringConfirmedFast, createdAt, updatedAt)
            VALUES (?, ?, ?, ?, ?, ?);
            """, [.text(rule.type), .integer(rule.isEnabled ? 1 : 0), .integer(rule.suppressDuringDryFast ? 1 : 0),
                  .integer(rule.suppressDuringConfirmedFast ? 1 : 0), .text(now), .text(now)])
        }
    }
}
