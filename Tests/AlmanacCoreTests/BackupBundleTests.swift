import XCTest
@testable import AlmanacCore

/// Whole-app bundle tests: the `.almanac-backup` container carries the live
/// database *and* every document file. These mirror the raw-database
/// `BackupService` tests in SyncAndBackupTests and pin the bundle-specific
/// guarantees — schema gating, integrity checks, and that nothing about the
/// live database changes until every validation has passed.
final class BackupBundleTests: XCTestCase {

    private func makeDB(_ path: String, anchors: [(domain: String, token: [UInt8])] = []) throws -> Database {
        let db = try Database(path: path)
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        for (domain, token) in anchors {
            try SyncAnchorStore(db: db).save(domain: domain, token: token)
        }
        return db
    }

    private func writeDoc(_ root: URL, _ relative: String, _ contents: String) throws {
        let url = root.appendingPathComponent(relative)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try contents.write(to: url, atomically: true, encoding: .utf8)
    }

    /// Creates a throwaway directory (SQLite does not create parent folders).
    private func tempDir() throws -> String {
        let dir = NSTemporaryDirectory() + "almanac-bundle-\(UUID().uuidString)"
        try FileManager.default.createDirectory(at: URL(fileURLWithPath: dir), withIntermediateDirectories: true)
        return dir
    }

    private func fileSize(_ path: String) -> Int64 {
        let attrs = try? FileManager.default.attributesOfItem(atPath: path)
        return (attrs?[.size] as? NSNumber)?.int64Value ?? 0
    }

    func testBundleRoundTripsDatabaseAndDocuments() throws {
        let dir = try tempDir()
        let sourcePath = dir + "/src.sqlite"
        let bundlePath = dir + "/snapshot.almanac-backup"
        let targetPath = dir + "/tgt.sqlite"
        let sourceDocs = URL(fileURLWithPath: dir + "/src-docs", isDirectory: true)
        let targetDocs = URL(fileURLWithPath: dir + "/tgt-docs", isDirectory: true)
        defer { try? FileManager.default.removeItem(atPath: dir) }

        try FileManager.default.createDirectory(at: sourceDocs, withIntermediateDirectories: true)
        try writeDoc(sourceDocs, "d2a3f9/d1.txt", "lab result bytes")
        try writeDoc(sourceDocs, "abc.txt", "plain doc")

        let source = try makeDB(sourcePath, anchors: [("hrv", [4, 2])])
        let info = try BackupService(db: source).writeBundle(to: bundlePath, documentsRoot: sourceDocs, note: "round trip")
        XCTAssertEqual(info.documentCount, 2, "both documents must be captured")
        XCTAssertEqual(info.note, "round trip")

        // The bundle's own metadata is readable without any live database.
        let readBack = try BackupService(db: source).readBundleInfo(at: bundlePath)
        XCTAssertEqual(readBack.documentCount, 2)
        XCTAssertEqual(readBack.schemaVersion, info.schemaVersion,
                       "the bundle must record whatever schema it was taken at")
        XCTAssertEqual(readBack.byteCount, info.byteCount)
        XCTAssertEqual(info.byteCount, fileSize(bundlePath), "reported size must be the finished file's")

        // Restore into a separate, freshly migrated database + empty doc root.
        let target = try makeDB(targetPath)
        try BackupService(db: target).restoreBundle(at: bundlePath, documentsRoot: targetDocs)

        XCTAssertEqual(try SyncAnchorStore(db: target).load("hrv")?.token, [4, 2])
        XCTAssertEqual(
            try String(contentsOf: targetDocs.appendingPathComponent("d2a3f9/d1.txt"), encoding: .utf8),
            "lab result bytes")
        XCTAssertEqual(
            try String(contentsOf: targetDocs.appendingPathComponent("abc.txt"), encoding: .utf8),
            "plain doc")
    }

    func testDocumentWriteFailureLeavesTheTargetDocumentsUntouched() throws {
        let dir = try tempDir()
        let sourcePath = dir + "/src.sqlite"
        let bundlePath = dir + "/snapshot.almanac-backup"
        let targetPath = dir + "/tgt.sqlite"
        let sourceDocs = URL(fileURLWithPath: dir + "/src-docs", isDirectory: true)
        let targetDocs = URL(fileURLWithPath: dir + "/tgt-docs", isDirectory: true)
        defer { try? FileManager.default.removeItem(atPath: dir) }

        try writeDoc(sourceDocs, "a.txt", "first document")
        try writeDoc(sourceDocs, "nested/b.txt", "second document")
        let source = try makeDB(sourcePath)
        try BackupService(db: source).writeBundle(to: bundlePath, documentsRoot: sourceDocs, note: nil)

        try FileManager.default.createDirectory(at: targetDocs, withIntermediateDirectories: true)
        try writeDoc(targetDocs, "a.txt", "old document")
        try Data("not a directory".utf8).write(to: targetDocs.appendingPathComponent("nested"), options: .atomic)
        let target = try makeDB(targetPath, anchors: [("steps", [9])])

        do {
            try BackupService(db: target).restoreBundle(at: bundlePath, documentsRoot: targetDocs)
            XCTFail("restore must reject an unwritable document path")
        } catch BackupService.BackupError.cannotWriteDocument(let relativePath, _) {
            XCTAssertEqual(relativePath, "nested/b.txt")
        } catch {
            XCTFail("unexpected error: \(error)")
        }

        XCTAssertEqual(try String(contentsOf: targetDocs.appendingPathComponent("a.txt"), encoding: .utf8),
                       "old document", "rollback must restore an overwritten document")
        XCTAssertEqual(try SyncAnchorStore(db: target).load("steps")?.token, [9],
                       "a failed document restore must not replace the database")
    }

    func testRollbackRemovesNewDocumentDirectories() throws {
        let dir = try tempDir()
        let sourcePath = dir + "/src.sqlite"
        let bundlePath = dir + "/snapshot.almanac-backup"
        let targetPath = dir + "/tgt.sqlite"
        let sourceDocs = URL(fileURLWithPath: dir + "/src-docs", isDirectory: true)
        let targetDocs = URL(fileURLWithPath: dir + "/tgt-docs", isDirectory: true)
        defer { try? FileManager.default.removeItem(atPath: dir) }

        try writeDoc(sourceDocs, "first/file.txt", "first")
        try writeDoc(sourceDocs, "z/bad.txt", "second")
        let source = try makeDB(sourcePath)
        try BackupService(db: source).writeBundle(to: bundlePath, documentsRoot: sourceDocs, note: nil)

        try FileManager.default.createDirectory(at: targetDocs, withIntermediateDirectories: true)
        try Data("not a directory".utf8).write(to: targetDocs.appendingPathComponent("z"), options: .atomic)
        let target = try makeDB(targetPath)

        do {
            try BackupService(db: target).restoreBundle(at: bundlePath, documentsRoot: targetDocs)
            XCTFail("restore must fail on the second document")
        } catch BackupService.BackupError.cannotWriteDocument(let relativePath, _) {
            XCTAssertEqual(relativePath, "z/bad.txt")
        } catch {
            XCTFail("unexpected error: \(error)")
        }

        XCTAssertFalse(FileManager.default.fileExists(atPath: targetDocs.appendingPathComponent("first").path),
                       "rollback must remove directories it created")
    }

    func testSymlinkedDocumentParentCannotEscapeTheDocumentRoot() throws {
        let dir = try tempDir()
        let sourcePath = dir + "/src.sqlite"
        let bundlePath = dir + "/snapshot.almanac-backup"
        let targetPath = dir + "/tgt.sqlite"
        let sourceDocs = URL(fileURLWithPath: dir + "/src-docs", isDirectory: true)
        let targetDocs = URL(fileURLWithPath: dir + "/tgt-docs", isDirectory: true)
        let outside = URL(fileURLWithPath: dir + "/outside", isDirectory: true)
        defer { try? FileManager.default.removeItem(atPath: dir) }

        try writeDoc(sourceDocs, "link/escaped.txt", "must not escape")
        let source = try makeDB(sourcePath)
        try BackupService(db: source).writeBundle(to: bundlePath, documentsRoot: sourceDocs, note: nil)
        try FileManager.default.createDirectory(at: targetDocs, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: outside, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(
            at: targetDocs.appendingPathComponent("link"),
            withDestinationURL: outside
        )
        let target = try makeDB(targetPath, anchors: [("steps", [9])])

        do {
            try BackupService(db: target).restoreBundle(at: bundlePath, documentsRoot: targetDocs)
            XCTFail("a symlinked parent must not escape the document root")
        } catch BackupService.BackupError.corruptBundle(let reason) {
            XCTAssertTrue(reason.contains("escapes"), "unexpected reason: \(reason)")
        } catch {
            XCTFail("unexpected error: \(error)")
        }

        XCTAssertFalse(FileManager.default.fileExists(atPath: outside.appendingPathComponent("escaped.txt").path))
        XCTAssertEqual(try SyncAnchorStore(db: target).load("steps")?.token, [9])
    }

    func testRestoreReplacesDatabaseWholesaleAndLeavesExtraFiles() throws {
        let dir = try tempDir()
        let sourcePath = dir + "/src.sqlite"
        let bundlePath = dir + "/snapshot.almanac-backup"
        let targetPath = dir + "/tgt.sqlite"
        let sourceDocs = URL(fileURLWithPath: dir + "/src-docs", isDirectory: true)
        let targetDocs = URL(fileURLWithPath: dir + "/tgt-docs", isDirectory: true)
        defer { try? FileManager.default.removeItem(atPath: dir) }

        try FileManager.default.createDirectory(at: sourceDocs, withIntermediateDirectories: true)
        try writeDoc(sourceDocs, "d1.txt", "from backup")
        let source = try makeDB(sourcePath, anchors: [("hrv", [4, 2])])
        try BackupService(db: source).writeBundle(to: bundlePath, documentsRoot: sourceDocs, note: nil)

        let target = try makeDB(targetPath, anchors: [("steps", [9])])
        try FileManager.default.createDirectory(at: targetDocs, withIntermediateDirectories: true)
        try writeDoc(targetDocs, "stray.bin", "not in backup")

        try BackupService(db: target).restoreBundle(at: bundlePath, documentsRoot: targetDocs)

        // Wholesale: newer target anchors are gone, snapshot anchors are back.
        XCTAssertEqual(try SyncAnchorStore(db: target).load("hrv")?.token, [4, 2])
        XCTAssertNil(try SyncAnchorStore(db: target).load("steps"),
                     "restore must replace the database wholesale, not merge into it")
        // Documents in the bundle are restored…
        XCTAssertEqual(try String(contentsOf: targetDocs.appendingPathComponent("d1.txt"), encoding: .utf8),
                       "from backup")
        // …and files outside it are left alone, unreferenced rather than deleted.
        XCTAssertTrue(FileManager.default.fileExists(atPath: targetDocs.appendingPathComponent("stray.bin").path))
    }

    func testSchemaVersionGateRejectsMismatchedBundleBeforeMutating() throws {
        let dir = try tempDir()
        let sourcePath = dir + "/src.sqlite"
        let bundlePath = dir + "/snapshot.almanac-backup"
        let targetPath = dir + "/tgt.sqlite"
        defer { try? FileManager.default.removeItem(atPath: dir) }

        let source = try makeDB(sourcePath, anchors: [("hrv", [4, 2])])
        try BackupService(db: source).writeBundle(to: bundlePath, documentsRoot: nil, note: nil)

        // Falsify the bundle's declared schema version.
        do {
            let tampered = try Database(path: bundlePath)
            try tampered.run("UPDATE bundle_meta SET schema_version = 999;")
        }

        let target = try makeDB(targetPath, anchors: [("steps", [9])])
        let service = BackupService(db: target)

        // Listing still works: an incompatible bundle is reported, not hidden.
        XCTAssertEqual(try service.readBundleInfo(at: bundlePath).schemaVersion, 999)

        do {
            try service.restoreBundle(at: bundlePath)
            XCTFail("restore must refuse a foreign schema")
        } catch BackupService.BackupError.incompatibleSchemaVersion(let found, let expected) {
            XCTAssertEqual(found, 999)
            XCTAssertEqual(expected, try migrationHead(targetPath))
        } catch {
            XCTFail("unexpected error: \(error)")
        }

        XCTAssertEqual(try SyncAnchorStore(db: target).load("steps")?.token, [9],
                       "the schema gate must fail before any mutation")
    }

    func testTamperedDatabasePayloadIsRejectedBeforeMutating() throws {
        let dir = try tempDir()
        let sourcePath = dir + "/src.sqlite"
        let bundlePath = dir + "/snapshot.almanac-backup"
        let targetPath = dir + "/tgt.sqlite"
        defer { try? FileManager.default.removeItem(atPath: dir) }

        let source = try makeDB(sourcePath, anchors: [("hrv", [4, 2])])
        try BackupService(db: source).writeBundle(to: bundlePath, documentsRoot: nil, note: nil)

        // Corrupt the database payload; the digest recorded in bundle_meta no
        // longer matches, and every check must run before anything mutates.
        do {
            let tampered = try Database(path: bundlePath)
            try tampered.run("UPDATE bundle_db SET bytes = x'deadbeef';")
        }

        let target = try makeDB(targetPath, anchors: [("steps", [9])])
        do {
            try BackupService(db: target).restoreBundle(at: bundlePath)
            XCTFail("restore must reject a checksum mismatch")
        } catch BackupService.BackupError.corruptBundle(let reason) {
            XCTAssertTrue(reason.contains("checksum"), "unexpected reason: \(reason)")
        } catch {
            XCTFail("unexpected error: \(error)")
        }

        XCTAssertEqual(try SyncAnchorStore(db: target).load("steps")?.token, [9],
                       "a corrupt bundle must not touch the live database")
    }

    /// BRD §6.18 / A4: "corrupt … detected & refused". A document — a lab PDF,
    /// a photo — damaged inside the bundle must fail validation before the
    /// live database or any live document is touched, not be restored as is.
    func testTamperedDocumentIsRejectedBeforeAnythingIsWritten() throws {
        let dir = try tempDir()
        let sourcePath = dir + "/src.sqlite"
        let bundlePath = dir + "/snapshot.almanac-backup"
        let targetPath = dir + "/tgt.sqlite"
        let sourceDocs = URL(fileURLWithPath: dir + "/src-docs", isDirectory: true)
        let targetDocs = URL(fileURLWithPath: dir + "/tgt-docs", isDirectory: true)
        defer { try? FileManager.default.removeItem(atPath: dir) }

        try writeDoc(sourceDocs, "a.txt", "new a")
        try writeDoc(sourceDocs, "labs/b.pdf", "new b")
        let source = try makeDB(sourcePath, anchors: [("hrv", [4, 2])])
        try BackupService(db: source).writeBundle(to: bundlePath, documentsRoot: sourceDocs, note: nil)
        do {
            let tampered = try Database(path: bundlePath)
            try tampered.run("UPDATE bundle_files SET bytes = x'deadbeef' WHERE relative_path = 'labs/b.pdf';")
        }

        try FileManager.default.createDirectory(at: targetDocs, withIntermediateDirectories: true)
        try writeDoc(targetDocs, "a.txt", "old a")
        let target = try makeDB(targetPath, anchors: [("steps", [9])])
        let service = BackupService(db: target)

        do {
            _ = try service.readBundleInfo(at: bundlePath)
            XCTFail("listing must report a damaged document, not offer the bundle for restore")
        } catch BackupService.BackupError.corruptBundle(let reason) {
            XCTAssertTrue(reason.contains("labs/b.pdf"), "the damaged document is not named: \(reason)")
        }
        do {
            try service.restoreBundle(at: bundlePath, documentsRoot: targetDocs)
            XCTFail("restore must reject a document that fails its checksum")
        } catch BackupService.BackupError.corruptBundle(let reason) {
            XCTAssertTrue(reason.contains("checksum"), "unexpected reason: \(reason)")
        }

        XCTAssertEqual(try String(contentsOf: targetDocs.appendingPathComponent("a.txt"), encoding: .utf8),
                       "old a", "a live document was overwritten by a bundle that failed validation")
        XCTAssertFalse(FileManager.default.fileExists(atPath: targetDocs.appendingPathComponent("labs").path),
                       "a document directory was created by a bundle that failed validation")
        XCTAssertEqual(try SyncAnchorStore(db: target).load("steps")?.token, [9],
                       "a corrupt bundle must not touch the live database")
    }

    /// A bundle written before documents carried a checksum still restores:
    /// its database is checked as before, and its documents cannot be.
    func testBundleWithoutDocumentChecksumsStillRestores() throws {
        let dir = try tempDir()
        let sourcePath = dir + "/src.sqlite"
        let bundlePath = dir + "/old.almanac-backup"
        let sourceDocs = URL(fileURLWithPath: dir + "/src-docs", isDirectory: true)
        let targetDocs = URL(fileURLWithPath: dir + "/tgt-docs", isDirectory: true)
        defer { try? FileManager.default.removeItem(atPath: dir) }

        try writeDoc(sourceDocs, "a.txt", "from an older bundle")
        let source = try makeDB(sourcePath, anchors: [("hrv", [4, 2])])
        try BackupService(db: source).writeBundle(to: bundlePath, documentsRoot: sourceDocs, note: nil)
        do {
            // The shape every bundle had before 2026-10-16.
            let old = try Database(path: bundlePath)
            try old.execute("""
            CREATE TABLE files_v1 (relative_path TEXT PRIMARY KEY, bytes BLOB NOT NULL);
            INSERT INTO files_v1 SELECT relative_path, bytes FROM bundle_files;
            DROP TABLE bundle_files;
            ALTER TABLE files_v1 RENAME TO bundle_files;
            """)
        }

        let target = try makeDB(dir + "/tgt.sqlite")
        try BackupService(db: target).restoreBundle(at: bundlePath, documentsRoot: targetDocs)
        XCTAssertEqual(try String(contentsOf: targetDocs.appendingPathComponent("a.txt"), encoding: .utf8),
                       "from an older bundle")
    }

    func testValidButNonAlmanacDatabaseIsRejectedBeforeDocumentsCommit() throws {
        let dir = try tempDir()
        let sourcePath = dir + "/src.sqlite"
        let bundlePath = dir + "/snapshot.almanac-backup"
        let targetPath = dir + "/tgt.sqlite"
        let sourceDocs = URL(fileURLWithPath: dir + "/src-docs", isDirectory: true)
        let targetDocs = URL(fileURLWithPath: dir + "/tgt-docs", isDirectory: true)
        defer { try? FileManager.default.removeItem(atPath: dir) }

        try writeDoc(sourceDocs, "a.txt", "new document")
        let source = try makeDB(sourcePath)
        try BackupService(db: source).writeBundle(to: bundlePath, documentsRoot: sourceDocs, note: nil)

        let foreignPath = dir + "/foreign.sqlite"
        let foreign = try Database(path: foreignPath)
        try foreign.run("CREATE TABLE unrelated (id INTEGER PRIMARY KEY);")
        let foreignBytes = try Data(contentsOf: URL(fileURLWithPath: foreignPath))
        do {
            let bundle = try Database(path: bundlePath)
            try bundle.run("UPDATE bundle_db SET bytes = ?;", [.blob(Array(foreignBytes))])
            try bundle.run("UPDATE bundle_meta SET db_sha256 = ?;", [
                .text(SHA256File.hex(of: Array(foreignBytes)))
            ])
        }

        try FileManager.default.createDirectory(at: targetDocs, withIntermediateDirectories: true)
        try writeDoc(targetDocs, "a.txt", "old document")
        let target = try makeDB(targetPath, anchors: [("steps", [9])])

        do {
            try BackupService(db: target).restoreBundle(at: bundlePath, documentsRoot: targetDocs)
            XCTFail("restore must reject a non-Almanac database payload")
        } catch BackupService.BackupError.corruptBundle(let reason) {
            XCTAssertTrue(reason.contains("Almanac database"), "unexpected reason: \(reason)")
        } catch {
            XCTFail("unexpected error: \(error)")
        }

        XCTAssertEqual(try String(contentsOf: targetDocs.appendingPathComponent("a.txt"), encoding: .utf8),
                       "old document")
        XCTAssertEqual(try SyncAnchorStore(db: target).load("steps")?.token, [9])
    }

    func testCorruptAndMissingFilesAreRejected() throws {
        let dir = try tempDir()
        let bundlePath = dir + "/broken.almanac-backup"
        defer { try? FileManager.default.removeItem(atPath: dir) }

        try Data("this is not a sqlite database at all".utf8)
            .write(to: URL(fileURLWithPath: bundlePath), options: .atomic)

        let service = BackupService(db: try makeDB(dir + "/live.sqlite"))
        do {
            _ = try service.readBundleInfo(at: bundlePath)
            XCTFail("garbage must not pass as a backup")
        } catch BackupService.BackupError.notABackupFile {
            // expected
        } catch {
            XCTFail("unexpected error: \(error)")
        }
        do {
            let missing = dir + "/never-created.almanac-backup"
            _ = try service.readBundleInfo(at: missing)
            XCTFail("a missing file must not pass as a backup")
        } catch BackupService.BackupError.notABackupFile {
            // expected
        } catch {
            XCTFail("unexpected error: \(error)")
        }
    }

    func testBundleIsRecordedInManifest() throws {
        let dir = try tempDir()
        let sourcePath = dir + "/src.sqlite"
        let bundlePath = dir + "/snapshot.almanac-backup"
        defer { try? FileManager.default.removeItem(atPath: dir) }

        let source = try makeDB(sourcePath)
        let info = try BackupService(db: source).writeBundle(to: bundlePath, documentsRoot: nil, note: "unit note")

        let row = try XCTUnwrap(try source.query(
            "SELECT sha256, schema_version, byte_count, note FROM backup_manifest ORDER BY id DESC LIMIT 1;"
        ).first)
        XCTAssertEqual(row.string("sha256")?.count, 64)
        XCTAssertEqual(row.int("byte_count"), info.byteCount, "manifest size must match the finished file")
        XCTAssertEqual(row.int("schema_version"), info.schemaVersion)
        XCTAssertEqual(row.string("note"), "unit note")
    }

    func testListBundlesReturnsNewestFirstAndSkipsBroken() throws {
        let dir = try tempDir()
        let sourcePath = dir + "/src.sqlite"
        defer { try? FileManager.default.removeItem(atPath: dir) }

        let source = try makeDB(sourcePath)
        let early = FixedClock(Date(timeIntervalSince1970: 1_780_000_000))
        let late = FixedClock(Date(timeIntervalSince1970: 1_780_000_002))
        try BackupService(db: source, clock: early).writeBundle(to: dir + "/a.almanac-backup", documentsRoot: nil, note: nil)
        try BackupService(db: source, clock: late).writeBundle(to: dir + "/b.almanac-backup", documentsRoot: nil, note: nil)
        try Data("junk".utf8).write(to: URL(fileURLWithPath: dir + "/broken.almanac-backup"), options: .atomic)

        let listed = try BackupService(db: source).listBundles(in: dir)
        XCTAssertEqual(listed.map(\.fileName), ["b.almanac-backup", "a.almanac-backup"],
                       "valid bundles only, newest first")
    }

    func testRestoreRefusesPayloadWhoseOwnSchemaDisagreesWithItsMetadata() throws {
        let dir = try tempDir()
        let sourcePath = dir + "/src.sqlite"
        let bundlePath = dir + "/lying.almanac-backup"
        let targetPath = dir + "/tgt.sqlite"
        defer { try? FileManager.default.removeItem(atPath: dir) }

        // The payload's migration head is one below the app's, and the
        // metadata is edited to claim the app's head.
        let source = try makeDB(sourcePath, anchors: [("hrv", [4, 2])])
        let head = try migrationHead(sourcePath)
        try source.run("DELETE FROM schema_migrations WHERE version = ?;", [.integer(head)])
        try BackupService(db: source).writeBundle(to: bundlePath, documentsRoot: nil, note: nil)
        do {
            let tampered = try Database(path: bundlePath)
            try tampered.run("UPDATE bundle_meta SET schema_version = ?;", [.integer(head)])
        }

        let target = try makeDB(targetPath, anchors: [("steps", [9])])
        do {
            try BackupService(db: target).restoreBundle(at: bundlePath)
            XCTFail("restore must check the payload's own schema, not only the metadata's claim")
        } catch BackupService.BackupError.incompatibleSchemaVersion(let found, let expected) {
            XCTAssertEqual(found, head - 1)
            XCTAssertEqual(expected, head)
        } catch {
            XCTFail("unexpected error: \(error)")
        }
        XCTAssertEqual(try SyncAnchorStore(db: target).load("steps")?.token, [9])
    }

    func testRestoreRefusesPayloadCarryingForeignTriggers() throws {
        let dir = try tempDir()
        let sourcePath = dir + "/src.sqlite"
        let bundlePath = dir + "/trigger.almanac-backup"
        let targetPath = dir + "/tgt.sqlite"
        defer { try? FileManager.default.removeItem(atPath: dir) }

        let source = try makeDB(sourcePath, anchors: [("hrv", [4, 2])])
        try source.execute("""
            CREATE TRIGGER planted AFTER INSERT ON sync_anchor
            BEGIN DELETE FROM sync_anchor; END;
            """)
        try BackupService(db: source).writeBundle(to: bundlePath, documentsRoot: nil, note: nil)

        let target = try makeDB(targetPath, anchors: [("steps", [9])])
        do {
            try BackupService(db: target).restoreBundle(at: bundlePath)
            XCTFail("restore must refuse a payload with a trigger the app does not define")
        } catch BackupService.BackupError.corruptBundle(let reason) {
            XCTAssertTrue(reason.contains("triggers"), "unexpected reason: \(reason)")
        } catch {
            XCTFail("unexpected error: \(error)")
        }
        XCTAssertEqual(try SyncAnchorStore(db: target).load("steps")?.token, [9])
    }

    // MARK: - The whole schema is compared, not only triggers and views (audit A-01, 2026-11-23)

    /// Plants `ddl` in an otherwise ordinary payload, restores it over a live
    /// database, and returns the refusal — after checking the live database
    /// was not touched.
    private func restoreRefusal(planting ddl: String, file: StaticString = #filePath,
                                line: UInt = #line) throws -> String? {
        let dir = try tempDir()
        defer { try? FileManager.default.removeItem(atPath: dir) }
        let source = try makeDB(dir + "/src.sqlite", anchors: [("hrv", [4, 2])])
        try source.execute(ddl)
        try BackupService(db: source).writeBundle(to: dir + "/planted.almanac-backup", documentsRoot: nil, note: nil)

        let target = try makeDB(dir + "/tgt.sqlite", anchors: [("steps", [9])])
        do {
            try BackupService(db: target).restoreBundle(at: dir + "/planted.almanac-backup")
            return nil
        } catch BackupService.BackupError.corruptBundle(let reason) {
            XCTAssertEqual(try SyncAnchorStore(db: target).load("steps")?.token, [9],
                           "the live database must be untouched by a refused restore", file: file, line: line)
            return reason
        }
    }

    func testRestoreRefusesPayloadCarryingAForeignIndex() throws {
        let reason = try restoreRefusal(planting: "CREATE INDEX planted ON sync_anchor (lower(sampleType));")
        XCTAssertNotNil(reason, "an expression index the app does not define must be refused")
        XCTAssertTrue(reason?.contains("indexes") == true, "unexpected reason: \(reason ?? "nil")")
    }

    func testRestoreRefusesPayloadWhoseTableDefinitionDiffers() throws {
        // A changed column list stands for any edited table: a dropped CHECK,
        // a new DEFAULT expression, a generated column.
        let reason = try restoreRefusal(planting: "ALTER TABLE sync_anchor ADD COLUMN planted TEXT DEFAULT 'x';")
        XCTAssertNotNil(reason, "a table whose definition differs from the app's must be refused")
    }

    func testRestoreRefusesPayloadCarryingAnExtraTable() throws {
        let reason = try restoreRefusal(planting: "CREATE TABLE planted (x TEXT);")
        XCTAssertNotNil(reason, "a table the app does not define must be refused")
    }

    func testRestoreRefusesPayloadCarryingAVirtualTable() throws {
        // The vendored SQLite has no FTS5, but whoever made the file may have.
        // Writing the schema row directly gives the file theirs would.
        let reason = try restoreRefusal(planting: """
            PRAGMA writable_schema = ON;
            INSERT INTO sqlite_master (type, name, tbl_name, rootpage, sql)
            VALUES ('table', 'planted', 'planted', 0, 'CREATE VIRTUAL TABLE planted USING fts5(body)');
            PRAGMA writable_schema = OFF;
            """)
        XCTAssertNotNil(reason, "a virtual table the app does not define must be refused")
    }

    func testThePayloadsSchemaIsComparedBeforeItsTablesAreRead() throws {
        // `schema_migrations` can itself be a view, and reading it would then
        // run whatever its SELECT says — an endless one would hang the restore.
        // This view answers with a version, so the error tells which came
        // first: the schema comparison, or the read of the migration head.
        let dir = try tempDir()
        defer { try? FileManager.default.removeItem(atPath: dir) }
        let bundlePath = dir + "/view.almanac-backup"
        let source = try makeDB(dir + "/src.sqlite", anchors: [("hrv", [4, 2])])
        let head = try migrationHead(dir + "/src.sqlite")
        try source.execute("""
            DROP TABLE schema_migrations;
            CREATE VIEW schema_migrations AS SELECT 1 AS version;
            """)
        try BackupService(db: source).writeBundle(to: bundlePath, documentsRoot: nil, note: nil)
        do {
            let tampered = try Database(path: bundlePath)
            try tampered.run("UPDATE bundle_meta SET schema_version = ?;", [.integer(head)])
        }

        let target = try makeDB(dir + "/tgt.sqlite", anchors: [("steps", [9])])
        XCTAssertThrowsError(try BackupService(db: target).restoreBundle(at: bundlePath)) { error in
            guard case BackupService.BackupError.corruptBundle = error else {
                return XCTFail("the payload's view was read before its schema was compared: \(error)")
            }
        }
        XCTAssertEqual(try SyncAnchorStore(db: target).load("steps")?.token, [9])
    }

    func testRestoreRefusesATriggerHiddenUnderAReservedName() throws {
        // SQLite will not CREATE an object named sqlite_*, but editing the
        // schema table directly can rename one, so the payload is tampered
        // with byte for byte inside the bundle. The skip list for SQLite's own
        // tables must not become a hiding place for a trigger: whether SQLite
        // rejects the schema as malformed or the comparison sees the trigger,
        // the restore is refused and the live database is untouched.
        let dir = try tempDir()
        defer { try? FileManager.default.removeItem(atPath: dir) }
        let bundlePath = dir + "/reserved.almanac-backup"
        let source = try makeDB(dir + "/src.sqlite", anchors: [("hrv", [4, 2])])
        try BackupService(db: source).writeBundle(to: bundlePath, documentsRoot: nil, note: nil)

        let payloadPath = dir + "/payload.sqlite"
        do {
            let bundle = try Database(path: bundlePath)
            guard case .blob(let bytes)? = try bundle.query("SELECT bytes FROM bundle_db;").first?["bytes"] else {
                return XCTFail("the bundle has no payload")
            }
            try Data(bytes).write(to: URL(fileURLWithPath: payloadPath))
        }
        do {
            let payload = try Database(path: payloadPath)
            try payload.execute("PRAGMA journal_mode = DELETE;")
            try payload.execute("""
                CREATE TRIGGER planted AFTER INSERT ON sync_anchor BEGIN DELETE FROM sync_anchor; END;
                PRAGMA writable_schema = ON;
                UPDATE sqlite_master SET name = 'sqlite_stat9' WHERE name = 'planted';
                """)
        }
        let tampered = [UInt8](try Data(contentsOf: URL(fileURLWithPath: payloadPath)))
        do {
            let bundle = try Database(path: bundlePath)
            try bundle.run("UPDATE bundle_db SET bytes = ?;", [.blob(tampered)])
            try bundle.run("UPDATE bundle_meta SET db_sha256 = ?;", [.text(SHA256File.hex(of: tampered))])
        }

        let target = try makeDB(dir + "/tgt.sqlite", anchors: [("steps", [9])])
        XCTAssertThrowsError(try BackupService(db: target).restoreBundle(at: bundlePath)) { error in
            guard case BackupService.BackupError.corruptBundle = error else {
                return XCTFail("unexpected error: \(error)")
            }
        }
        XCTAssertEqual(try SyncAnchorStore(db: target).load("steps")?.token, [9])
    }

    func testRestoreStillAcceptsPayloadWithPlannerStatistics() throws {
        // `ANALYZE` adds sqlite_stat1 — SQLite's own statistics, not a
        // definition — so a database that has been analysed still restores.
        let reason = try restoreRefusal(planting: "ANALYZE;")
        XCTAssertNil(reason, "planner statistics must not make a genuine backup unrestorable")
    }

    func testContainerWhoseMetadataIsAViewIsNotABackup() throws {
        let dir = try tempDir()
        defer { try? FileManager.default.removeItem(atPath: dir) }
        let bundlePath = dir + "/view.almanac-backup"
        let source = try makeDB(dir + "/src.sqlite")
        try BackupService(db: source).writeBundle(to: bundlePath, documentsRoot: nil, note: nil)
        do {
            let tampered = try Database(path: bundlePath)
            try tampered.execute("""
                ALTER TABLE bundle_meta RENAME TO real_meta;
                CREATE VIEW bundle_meta AS SELECT * FROM real_meta;
                """)
        }
        XCTAssertThrowsError(try BackupService(db: source).readBundleInfo(at: bundlePath)) { error in
            guard case BackupService.BackupError.notABackupFile = error else {
                return XCTFail("unexpected error: \(error)")
            }
        }
    }

    func testForeignFilesAreOpenedWithAnUntrustedSchema() throws {
        let db = try Database.inMemory()
        try BackupService.distrustSchema(of: db)
        XCTAssertEqual(try db.query("PRAGMA trusted_schema;").first?.int("trusted_schema"), 0)
        XCTAssertEqual(try db.query("PRAGMA cell_size_check;").first?.int("cell_size_check"), 1)
    }

    private func migrationHead(_ dbPath: String) throws -> Int64 {
        let db = try Database(path: dbPath)
        return try db.query("SELECT COALESCE(MAX(version), 0) AS v FROM schema_migrations;")
            .first?.int("v") ?? 0
    }
}