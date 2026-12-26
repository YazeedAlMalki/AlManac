import Foundation
import Testing
@testable import AlmanacCore

/// Migration 072: shoulders and forearm become built-in points, and readings a
/// person already kept under a point of their own with that name move across.
@Suite("Migration 072, shoulders and forearm")
struct Migration072Tests {
    /// A database as it was just before 072.
    private func before() throws -> Database {
        let db = try Database.inMemory()
        try MigrationRunner(migrations: AlmanacMigrations.all.filter { $0.version < 72 }).migrate(db)
        return db
    }

    private func migrate(_ db: Database) throws {
        #expect(try MigrationRunner(migrations: AlmanacMigrations.all.filter { $0.version <= 72 }).migrate(db) == [72])
    }

    private func at(_ text: String) -> Date { ISO8601DateFormatter().date(from: text)! }

    private func keep(_ db: Database, point: String, unit: String = "cm", _ values: [Double]) throws {
        let custom = CustomMeasurementStore(db: db)
        let id = try custom.createDefinition(name: point, unit: unit)
        for (index, value) in values.enumerated() {
            try custom.log(.init(definitionId: id, value: value, timestamp: at("2026-10-1\(index)T00:30:00Z"),
                                 notes: "note \(index)"), logicalDay: "2026-10-0\(index)")
        }
    }

    @Test("Readings kept under an own forearm point move, with date, day, value and note", arguments: ["Forearm", "forearm", " FOREARM "])
    func customForearmReadingsMove(name: String) throws {
        let db = try before()
        try keep(db, point: name, [28, 28.5, 29])
        try migrate(db)
        let moved = try BodyMeasurementStore(db: db).recentEntries().reversed()
        #expect(moved.map(\.valueCm) == [28, 28.5, 29])
        #expect(moved.allSatisfy { $0.measurementType == .forearm && $0.source == .manual && $0.side == nil && !$0.isEdited })
        #expect(moved.map(\.measuredAt) == (0..<3).map { at("2026-10-1\($0)T00:30:00Z") })
        #expect(moved.map(\.logicalDay) == ["2026-10-00", "2026-10-01", "2026-10-02"])
        #expect(moved.map(\.note) == ["note 0", "note 1", "note 2"])
        #expect(try CustomMeasurementStore(db: db).definitions().isEmpty)
        #expect(try db.query("SELECT id FROM custom_measurement_log;").isEmpty)
    }

    @Test("Two own points that differ only in letter case both move")
    func bothSpellingsMove() throws {
        let db = try before()
        try keep(db, point: "Shoulders", [115])
        try keep(db, point: "shoulders", [116])
        try migrate(db)
        #expect(try Set(BodyMeasurementStore(db: db).recentEntries().map(\.valueCm)) == [115, 116])
        #expect(try CustomMeasurementStore(db: db).definitions().isEmpty)
    }

    @Test("A forearm kept in inches is left alone")
    func aForearmInInchesIsLeftAlone() throws {
        let db = try before()
        try keep(db, point: "Forearm", unit: "in", [11])
        try migrate(db)
        #expect(try BodyMeasurementStore(db: db).recentEntries().isEmpty)
        #expect(try CustomMeasurementStore(db: db).definitions().map(\.unit) == ["in"])
        #expect(try db.query("SELECT id FROM custom_measurement_log;").count == 1)
    }

    @Test("Other own points are untouched")
    func otherCustomPointsAreUntouched() throws {
        let db = try before()
        try keep(db, point: "Wrist", [17, 17.5])
        try migrate(db)
        #expect(try CustomMeasurementStore(db: db).definitions().map(\.name) == ["Wrist"])
        #expect(try db.query("SELECT id FROM custom_measurement_log;").count == 2)
    }

    /// The old table never checked its values. One that the new table refuses
    /// must not stop the app from opening, and must not be thrown away.
    @Test("A reading that cannot move stays where it was, and the rest still move")
    func anUnusableReadingStays() throws {
        let db = try before()
        try keep(db, point: "Forearm", [28, 0])
        try migrate(db)
        #expect(try BodyMeasurementStore(db: db).recentEntries().map(\.valueCm) == [28])
        #expect(try CustomMeasurementStore(db: db).definitions().map(\.name) == ["Forearm"])
        #expect(try db.query("SELECT value FROM custom_measurement_log;").compactMap { $0.double("value") } == [0])
    }

    @Test("Existing measurements are unchanged")
    func existingRowsAreUnchanged() throws {
        let db = try before()
        try db.execute("""
        INSERT INTO body_measurement (measured_at, logical_day, measurement_type, side, value_cm, source, source_identifier, note, is_edited)
        VALUES ('2026-10-01T08:00:00Z', '2026-10-01', 'arm', 'left', 34, 'manual', NULL, 'n', 1),
               ('2026-10-02T08:00:00Z', '2026-10-02', 'waist', NULL, 85, 'healthkit', 'abc', NULL, 0);
        """)
        // One text per row, columns in a fixed order; `quote` also shows a null and a value's type.
        let rows = {
            try db.query("""
            SELECT id || '|' || quote(measured_at) || quote(logical_day) || quote(measurement_type) || quote(side)
                || quote(value_cm) || quote(source) || quote(source_identifier) || quote(note) || quote(is_edited) AS line
            FROM body_measurement ORDER BY id;
            """).compactMap { $0.string("line") }
        }
        let old = try rows()
        #expect(old.count == 2)
        try migrate(db)
        #expect(try rows() == old)
        #expect(try BodyMeasurementStore(db: db).recentEntries().map(\.id) == [2, 1])
    }

    @Test("Edit and delete reach the reading they were given, whichever table holds it")
    func editAndDeleteReachTheRightTable() throws {
        let db = try TestDatabase()
        let store = BodyMeasurementStore(db: db)
        let when = at("2026-10-14T08:00:00Z")
        let waist = try store.log(.init(measuredAt: when, measurementType: .waist, valueCm: 85))
        let forearm = try store.log(.init(measuredAt: when, measurementType: .forearm, valueCm: 28))
        #expect(waist != forearm)
        try store.edit(id: forearm, valueCm: 29, note: "again")
        #expect(try store.entry(id: forearm)?.valueCm == 29)
        #expect(try store.entry(id: forearm)?.isEdited == true)
        #expect(try store.entry(id: waist)?.valueCm == 85)
        #expect(try store.entries(for: "2026-10-14").count == 2)
        try store.delete(id: forearm)
        #expect(try store.recentEntries().map(\.id) == [waist])
        // A deleted reading's id is never given to another one.
        #expect(try store.log(.init(measuredAt: when, measurementType: .shoulders, valueCm: 116)) != forearm)
    }

    @Test("Forearm follows the sides switch; shoulders never have sides")
    func forearmFollowsTheSidesSwitch() throws {
        let db = try TestDatabase()
        let store = BodyMeasurementStore(db: db)
        try ProfileStore(db: db).updateBodyMeasurementTrackSides(true)
        let when = at("2026-10-14T08:00:00Z")
        let left = try store.log(.init(measuredAt: when, measurementType: .forearm, side: .left, valueCm: 28))
        #expect(try store.entry(id: left)?.side == .left)
        #expect(throws: BodyMeasurementError.invalidSide) {
            try store.log(.init(measuredAt: when, measurementType: .forearm, valueCm: 28))
        }
        #expect(throws: BodyMeasurementError.invalidSide) {
            try store.log(.init(measuredAt: when, measurementType: .shoulders, side: .left, valueCm: 116))
        }
    }

    @Test("Moved readings stay on the day's timeline, where the own point showed them")
    func movedReadingsStayOnTheTimeline() throws {
        let db = try before()
        let custom = CustomMeasurementStore(db: db)
        let id = try custom.createDefinition(name: "Forearm", unit: "cm")
        try custom.log(.init(definitionId: id, value: 28, timestamp: at("2026-10-14T08:00:00Z")), logicalDay: "2026-10-14")
        try migrate(db)
        let items = try TrackingTimeline(db: db).items(for: "2026-10-14", timeModel: .riyadh())
        #expect(items.filter { $0.title == "Forearm" }.count == 1)
    }

    @Test("Every point has an Arabic name")
    func pointNamesAreTranslated() throws {
        let arabic = try LocalizationTableTests().table("ar")
        for type in BodyMeasurementType.allCases {
            #expect(arabic[type.title] != nil, "no Arabic for \(type.title)")
        }
        #expect(BodyMeasurementType.shoulders.title == "Shoulders")
    }
}
