import Foundation
import CSQLite

/// Skeleton backup/restore.
///
/// Uses SQLite's online backup API rather than copying the file, because a WAL
/// database on disk is not a consistent snapshot — copying it while the app is
/// running produces a backup that restores to a moment that never existed.
public struct BackupService: Sendable {
    let db: Database
    let clock: any Clock

    public init(db: Database, clock: any Clock = SystemClock()) {
        self.db = db
        self.clock = clock
    }

    public enum BackupError: Error, Equatable, CustomStringConvertible, Sendable {
        case cannotOpenDestination(String)
        case backupFailed(Int32)
        case notABackupFile(String)
        case incompatibleSchemaVersion(found: Int64, expected: Int64)
        case corruptBundle(reason: String)
        case missingPayload(String)
        case cannotWriteDocument(relativePath: String, underlying: String)
        case rollbackFailed(String)
        case cannotReadDirectory(String)
        case fileTooLarge

        public var description: String {
            switch self {
            case .cannotOpenDestination(let p): return localized("Could not open backup destination at %@", p)
            case .backupFailed(let c): return localized("SQLite backup failed with code %@", String(c))
            case .notABackupFile(let p): return localized("%@ is not an Almanac backup", p)
            case .incompatibleSchemaVersion(let found, let expected):
                return localized("This backup was made by a different app version (its schema is %@, this app is %@). Restore was not attempted.",
                                 String(found), String(expected))
            case .corruptBundle(let reason): return localized("Backup is damaged: %@", reason)
            case .missingPayload(let kind): return localized("Backup is missing its %@ payload", kind)
            case .cannotWriteDocument(let path, let underlying): return localized("Could not restore document %@: %@", path, underlying)
            case .rollbackFailed(let detail): return localized("Restore rollback was incomplete: %@", detail)
            case .cannotReadDirectory(let d): return localized("Could not read the folder at %@", d)
            case .fileTooLarge: return localized("This file is too large for Almanac to open as a backup.")
            }
        }
    }

    /// Writes a consistent snapshot to `path` and records it in `backup_manifest`.
    @discardableResult
    public func snapshot(to path: String, note: String? = nil) throws -> Int64 {
        let destination = try Database(path: path)
        try db.backup(into: destination)

        let attrs = try FileManager.default.attributesOfItem(atPath: path)
        let bytes = (attrs[.size] as? NSNumber)?.int64Value ?? 0
        let digest = try SHA256File.hex(ofFileAt: path)
        let version = try currentSchemaVersion()

        try db.run("""
        INSERT INTO backup_manifest (created_at, schema_version, byte_count, sha256, note)
        VALUES (?, ?, ?, ?, ?);
        """, [
            .text(ISO8601DateFormatter().string(from: clock.now)),
            .integer(Int64(version)),
            .integer(bytes),
            .text(digest),
            note.map { SQLValue.text($0) } ?? .null
        ])
        return bytes
    }

    func currentSchemaVersion() throws -> Int {
        let rows = try db.query("SELECT COALESCE(MAX(version), 0) AS v FROM schema_migrations;")
        return Int(rows.first?.int("v") ?? 0)
    }

    /// Replaces this database's contents with a snapshot's, wholesale.
    ///
    /// No schema-version gate, no checksum, no integrity check and no
    /// HealthKit de-duplication — so it is internal, kept for the tests that
    /// exercise the raw online-backup primitive. Everything user-facing
    /// restores through `restoreBundle(at:documentsRoot:)`, which has all of
    /// those.
    func restore(from path: String) throws {
        let snapshot = try Database(path: path)
        try snapshot.backup(into: db)
    }
}

extension Database {
    /// SQLite online backup API — a consistent copy even under WAL.
    func backup(into destination: Database) throws {
        try withHandles(destination) { src, dst in
            guard let b = sqlite3_backup_init(dst, "main", src, "main") else {
                throw BackupService.BackupError.backupFailed(sqlite3_errcode(dst))
            }
            let step = sqlite3_backup_step(b, -1)
            let finish = sqlite3_backup_finish(b)
            guard step == SQLITE_DONE else {
                throw BackupService.BackupError.backupFailed(step)
            }
            guard finish == SQLITE_OK else {
                throw BackupService.BackupError.backupFailed(finish)
            }
        }
    }
}
