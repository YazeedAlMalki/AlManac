import Foundation
import Testing
@testable import AlmanacCore

/// Regression tests for weaknesses confirmed by the 2026-12-23 security audit.
///
/// Each test states the secure behaviour and failed before its fix. The other
/// findings' tests are in `RestoreOpensTests` (S-20), `SaturatingIntTests` (S-22),
/// `BackupFolderTests` (S-23) and `HealthSampleSkippingTests` (S-24).
@Suite("Security audit regressions (2026-12-23)")
struct SecurityAuditRegressionTests {

    private func makeDB(_ path: String) throws -> Database {
        let db = try Database(path: path)
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        return db
    }

    private func withTempDir<T>(_ body: (String) throws -> T) throws -> T {
        let dir = NSTemporaryDirectory() + "almanac-security-\(UUID().uuidString)"
        try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(atPath: dir) }
        return try body(dir)
    }

    // MARK: S-21 (CWE-501): the outer container's schema is not checked

    /// The inner database is compared with the app's own schema before anything reads
    /// it. The container around it is just as foreign, and is read with no such check.
    @Test("A container whose metadata table is really a view is refused (S-21)")
    func refusesContainerWithForeignSchema() throws {
        try withTempDir { dir in
            let source = try makeDB(dir + "/src.sqlite")
            let bundle = dir + "/container.almanac-backup"
            try BackupService(db: source).writeBundle(to: bundle, documentsRoot: nil, note: nil)
            do {
                let container = try Database(path: bundle)
                try container.execute("""
                    ALTER TABLE bundle_meta RENAME TO planted_meta;
                    CREATE VIEW bundle_meta AS SELECT * FROM planted_meta;
                    """)
            }
            #expect(throws: BackupService.BackupError.self) {
                try BackupService(db: source).readBundleInfo(at: bundle)
            }
        }
    }

    // MARK: S-17 (CWE-209): error text shown on screen carries SQL

    @Test("A database error's description does not include the SQL (S-17)")
    func errorDescriptionHasNoSQL() throws {
        let db = try Database.inMemory()
        var shown = ""
        do { _ = try db.query("SELECT secret_column FROM no_such_table;") } catch { shown = String(describing: error) }
        try #require(!shown.isEmpty)
        #expect(!shown.contains("secret_column"))
    }

    // MARK: S-18 (CWE-601): a stored recipe link is opened whatever it is

    @Test("A recipe link outside Wikibooks is not offered (S-18)", arguments: [
        "tel:+10000000000", "https://example.com/wiki/Cookbook:Bread", "http://en.wikibooks.org/wiki/Cookbook:Bread",
        "https://en.wikibooks.org.example.com/wiki/Cookbook:Bread", "https://notwikibooks.org/wiki/Cookbook:Bread",
        "https://en.wikibooks.org@example.com/wiki/Cookbook:Bread",
    ])
    func recipeLinkIsLimitedToWikibooks(url: String) {
        #expect(recipe(url).pageURL == nil)
    }

    @Test("Every recipe the app ships keeps its link")
    func shippedRecipesKeepTheirLink() throws {
        struct File: Decodable { let recipes: [Page] }
        struct Page: Decodable { let url: String }
        let pages = try JSONDecoder().decode(File.self, from: Data(contentsOf: WikibooksRecipeBundle.resourceURL)).recipes
        #expect(pages.count > 100)
        #expect(pages.filter { recipe($0.url).pageURL?.absoluteString != $0.url }.map(\.url) == [])
    }

    private func recipe(_ url: String) -> ImportedRecipeSource {
        ImportedRecipeSource(source: "wikibooks", title: "Bread", url: url, revision: 1,
                             licence: "CC BY-SA 4.0", statedServings: nil)
    }

    // MARK: S-19 (CWE-22): a stored graphic path

    @Test("A graphic path cannot climb out of its folder (S-19)", arguments: [
        "free-exercise-db/../exercise-library.json", "../exercise-library.json", "..", "free-exercise-db/..",
    ])
    func graphicPathCannotTraverse(path: String) {
        #expect(ExerciseGraphics.url(named: path) == nil)
    }

    // MARK: S-12: other people's addresses in the credits

    @Test("No exercise credit is an email address (S-12)")
    func creditsHoldNoAddresses() throws {
        let store = ExerciseCatalogStore(db: try exerciseLibrary())
        let credits = try ExerciseAuthorCredits.distinct(from: store.sources())
        #expect(credits.count > 50)
        #expect(credits.filter { $0.author.contains("@") }.count == 0)
    }

    @Test("Credits an earlier version stored lose the address and keep the name (S-12)")
    func storedCreditsAreCorrected() throws {
        let db = try exerciseLibrary()
        let store = ExerciseCatalogStore(db: db)
        let ids = try db.query("SELECT id FROM exerciseSource ORDER BY id LIMIT 3;").compactMap { $0.int("id") }
        try #require(ids.count == 3)
        for (id, author) in zip(ids, ["someone@example.com", "@handle", "Plain Name"]) {
            try db.run("UPDATE exerciseSource SET licenseAuthor = ? WHERE id = ?;", [.text(author), .integer(id)])
        }
        try ExerciseLibrarySeed.seed(into: store)
        let authors = try db.query("SELECT licenseAuthor FROM exerciseSource ORDER BY id LIMIT 3;")
            .compactMap { $0.string("licenseAuthor") }
        #expect(authors == ["someone", "@handle", "Plain Name"])
    }

    private func exerciseLibrary() throws -> Database {
        let db = try Database.inMemory()
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        let store = ExerciseCatalogStore(db: db)
        try WorkoutGuideSeed.seed(into: store)
        try ExerciseLibrarySeed.seed(into: store)
        return db
    }

    // MARK: S-06 (CWE-400): a file read whole into memory, whatever its size

    @Test("A file too large to be read whole is refused before it is read (S-06)")
    func refusesAnOversizedFile() throws {
        try withTempDir { dir in
            // Sparse: a gigabyte long, no disk used.
            let file = dir + "/huge.zip"
            #expect(FileManager.default.createFile(atPath: file, contents: nil))
            let handle = try #require(FileHandle(forWritingAtPath: file))
            try handle.truncate(atOffset: UInt64(BackupService.maximumFileBytes) + 1)
            try handle.close()

            #expect(throws: BackupService.BackupError.fileTooLarge) { try BackupService.refuseIfTooLarge(fileAt: file) }
            #expect(throws: BackupService.BackupError.fileTooLarge) {
                _ = try BackupZipper.unzip(archivePath: file, into: dir + "/out")
            }
            #expect(throws: BackupService.BackupError.fileTooLarge) {
                try BackupEncryption.decrypt(fileAt: file, to: dir + "/opened", passphrase: "long enough")
            }
            // Nor is one made that this app would then refuse to open.
            #expect(throws: BackupService.BackupError.fileTooLarge) {
                try BackupEncryption.encrypt(fileAt: file, to: dir + "/sealed", passphrase: "long enough", iterations: 1)
            }
        }
    }
}
