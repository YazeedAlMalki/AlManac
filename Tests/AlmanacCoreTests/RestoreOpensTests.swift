import Foundation
import Testing
@testable import AlmanacCore

/// Restore replaces the live database, so it must refuse any backup the app
/// could not open afterwards (audit finding S-20). `restoreBundle` rehearses
/// the launch steps on its private copy; these pin that.
@Suite("Restore refuses what the app cannot open")
struct RestoreOpensTests {

    /// Each of these passes the checksums, the schema comparison and the version gate,
    /// and each stops the app at its next launch: three in the migration ledger, one in
    /// the exercise pictures.
    @Test("A backup the app could not open is refused, and the live data is kept (S-20)", arguments: [
        "DELETE FROM schema_migrations WHERE version = 5;",
        "UPDATE schema_migrations SET name = 'not_this_app' WHERE version = 5;",
        "UPDATE schema_migrations SET applied_at = 'not a date' WHERE version = 5;",
        "UPDATE exerciseCatalog SET graphicPath = 'not-shipped.jpg' WHERE id = (SELECT MIN(id) FROM exerciseCatalog);",
    ])
    func refusesBackupTheAppCouldNotOpen(tamper: String) throws {
        try withTempDir { dir in
            let source = try makeDB(dir + "/src.sqlite")
            try LaunchContent.load(into: source)
            try source.execute(tamper)
            let bundle = dir + "/unopenable.almanac-backup"
            try BackupService(db: source).writeBundle(to: bundle, documentsRoot: nil, note: nil)

            let target = try makeDB(dir + "/tgt.sqlite")
            try plantMarker("live data", in: target)
            #expect(throws: BackupService.BackupError.self) {
                try BackupService(db: target).restoreBundle(at: bundle)
            }
            #expect(try markers(in: target) == ["live data"])
            #expect(throws: Never.self) { try launch(target) }
        }
    }

    /// The other side of S-20: what an ordinary phone holds, a deleted exercise
    /// included, still restores, and the app still opens on it.
    @Test("An ordinary backup still restores and opens (S-20)")
    func ordinaryBackupStillRestoresAndOpens() throws {
        try withTempDir { dir in
            let source = try makeDB(dir + "/src.sqlite")
            try LaunchContent.load(into: source)
            let exercises = ExerciseCatalogStore(db: source)
            let deleted = try #require(try exercises.all().first)
            try exercises.delete(id: deleted.id)
            try plantMarker("from the backup", in: source)
            let bundle = dir + "/ordinary.almanac-backup"
            try BackupService(db: source).writeBundle(to: bundle, documentsRoot: nil, note: nil)

            let target = try makeDB(dir + "/tgt.sqlite")
            try plantMarker("live data", in: target)
            try BackupService(db: target).restoreBundle(at: bundle)
            #expect(try markers(in: target) == ["from the backup"])
            #expect(throws: Never.self) { try launch(target) }
        }
    }

    /// What the app does to its database before the first screen (`LaboratoryModel.open()`).
    private func launch(_ db: Database) throws {
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        try LaunchContent.load(into: db)
    }

    private func plantMarker(_ text: String, in db: Database) throws {
        try db.run("""
            INSERT INTO backup_manifest (created_at, schema_version, byte_count, sha256, note)
            VALUES ('2026-01-01T00:00:00Z', 1, 1, 'marker', ?);
            """, [.text(text)])
    }

    private func markers(in db: Database) throws -> [String] {
        try db.query("SELECT note FROM backup_manifest WHERE sha256 = 'marker';").compactMap { $0.string("note") }
    }

    private func makeDB(_ path: String) throws -> Database {
        let db = try Database(path: path)
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        return db
    }

    private func withTempDir<T>(_ body: (String) throws -> T) throws -> T {
        let dir = NSTemporaryDirectory() + "almanac-restore-opens-\(UUID().uuidString)"
        try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(atPath: dir) }
        return try body(dir)
    }
}
