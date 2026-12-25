import Testing
@testable import AlmanacCore

/// The vendored SQLite reads database files other people made (a backup chosen
/// for restore), so which release it is and what is compiled in are pinned.
@Suite("SQLite build")
struct SQLiteBuildTests {

    /// The source id names the exact upstream check-in, and SQLite's own build
    /// changes its last four characters when the amalgamation was edited.
    @Test("The vendored SQLite is the release README names")
    func release() throws {
        let row = try #require(try Database.inMemory().query(
            "SELECT sqlite_version() AS version, sqlite_source_id() AS source;").first)
        #expect(row.string("version") == "3.55.0")
        #expect(row.string("source")
            == "2026-12-07 14:18:39 c63252be05c68d554991a6c822b67595ea358916c16f2c27d1c611000e56a985")
    }

    @Test("FTS5 is not compiled in")
    func noFTS5() throws {
        let db = try Database.inMemory()
        do {
            try db.execute("CREATE VIRTUAL TABLE t USING fts5(body);")
            Issue.record("an FTS5 table was created")
        } catch let error as SQLiteError {
            #expect(error.message.contains("no such module"))
        }
    }

    @Test("Extension loading is not compiled in")
    func noExtensionLoading() throws {
        let options = try Database.inMemory().query("PRAGMA compile_options;").compactMap { $0.string("compile_options") }
        #expect(options.contains("OMIT_LOAD_EXTENSION"))
        // The safety settings that must survive a re-vendor.
        #expect(options.contains("DQS=0"))
        #expect(options.contains("DEFAULT_FOREIGN_KEYS"))
        #expect(options.contains("THREADSAFE=1"))
    }
}
