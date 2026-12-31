import Foundation
import Testing
@testable import AlmanacCore

/// Migration 076: free-exercise-db's photos leave the app. An exercise with a
/// replacement drawing takes it; the rest are hidden, never erased.
@Suite("Migration 076: exercise pictures replaced, exercises without one hidden")
struct Migration076Tests {

    /// A database as version 75 of the app left it: every migration to 75, and
    /// all 1,085 exercises, 783 of them with a photo.
    private func version75(_ db: Database) throws {
        try MigrationRunner(migrations: AlmanacMigrations.all.filter { $0.version <= 75 }).migrate(db)
        let store = ExerciseCatalogStore(db: db)
        try WorkoutGuideSeed.seed(into: store)
        try ExerciseLibrarySeed.seed(into: store)
        for old in legacyFreeExerciseDbRows {
            let photo = "free-exercise-db/\(old.id).jpg"
            if let row = try store.exercise(sourceId: "free-exercise-db", exerciseId: old.id) {
                try db.run("UPDATE exerciseCatalog SET graphicPath = ? WHERE id = ?;", [.text(photo), .integer(row.id)])
                continue
            }
            let id = try store.insert(ExerciseCatalogDraft(
                sourceId: "free-exercise-db", exerciseId: old.id, name: old.name, category: "Chest",
                prescriptionType: "reps_load", licenseGroup: "unlicense", graphicPath: photo, confidence: "high"))
            try db.run("""
            INSERT INTO exerciseSource
                (exerciseCatalogId, sourceId, sourceExerciseId, licenseGroup, fields, createdAt)
            VALUES (?, 'free-exercise-db', ?, 'unlicense', '{}', '2026-12-31T00:00:00Z');
            """, [.integer(id), .text(old.id)])
        }
        #expect(try store.all().count == 1085)
    }

    private func upgraded() throws -> Database {
        let db = try Database.inMemory()
        try version75(db)
        try open(db)
        return db
    }

    /// What the app does before its first screen.
    private func open(_ db: Database) throws {
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        try LaunchContent.load(into: db)
    }

    @Test("A phone holding all 1,085 exercises still opens, and shows 438")
    func upgradeOpens() throws {
        let db = try upgraded()
        #expect(try ExerciseCatalogStore(db: db).all().count == 438)
        #expect(throws: Never.self) { try open(db) }
        #expect(try ExerciseCatalogStore(db: db).all().count == 438)
    }

    @Test("An upgraded phone shows the same exercises and pictures as a new one")
    func upgradeMatchesAFreshInstall() throws {
        let fresh = try Database.inMemory()
        try open(fresh)
        func shown(_ db: Database) throws -> [String: String] {
            Dictionary(uniqueKeysWithValues: try ExerciseCatalogStore(db: db).all()
                .map { ("\($0.sourceId):\($0.exerciseId)", $0.graphicPath ?? "none") })
        }
        let new = try shown(fresh)
        #expect(new.count == 438)
        #expect(try shown(upgraded()) == new)
    }

    @Test("A hidden exercise keeps its row, its id and its name, and loses its photo")
    func hiddenIsNotErased() throws {
        let db = try Database.inMemory()
        try version75(db)
        let store = ExerciseCatalogStore(db: db)
        let before = try db.query("SELECT id, exerciseId, name FROM exerciseCatalog ORDER BY id;")
            .map { "\($0.int("id") ?? 0) \($0.string("exerciseId") ?? "") \($0.string("name") ?? "")" }
        let hidden = try #require(try store.exercise(sourceId: "free-exercise-db", exerciseId: "Band_Good_Morning"))

        try open(db)

        let after = try db.query("SELECT id, exerciseId, name FROM exerciseCatalog ORDER BY id;")
            .map { "\($0.int("id") ?? 0) \($0.string("exerciseId") ?? "") \($0.string("name") ?? "")" }
        #expect(after == before)
        let row = try #require(try store.exercise(id: hidden.id))
        #expect(row.isDeleted)
        #expect(row.name == hidden.name)
        #expect(row.graphicPath == nil)
        #expect(try db.query("SELECT 1 FROM exerciseCatalog WHERE graphicPath LIKE 'free-exercise-db/%';").isEmpty)
    }

    @Test("A set logged before the upgrade still points at its exercise")
    func loggedSetsKeepTheirExercise() throws {
        let db = try Database.inMemory()
        try version75(db)
        let store = ExerciseCatalogStore(db: db)
        let kept = try #require(try store.exercise(sourceId: "free-exercise-db", exerciseId: "Preacher_Curl"))
        let hidden = try #require(try store.exercise(sourceId: "free-exercise-db", exerciseId: "Band_Good_Morning"))
        let now = "2026-12-01T10:00:00Z"
        try db.run("INSERT INTO workoutSession (id, date, createdAt, updatedAt) VALUES (1, '2026-12-01', ?, ?);",
                   [.text(now), .text(now)])
        for exercise in [kept, hidden] {
            try db.run("""
            INSERT INTO workoutBout (sessionId, exerciseCatalogId, prescriptionType, actualReps, createdAt, updatedAt)
            VALUES (1, ?, 'reps_load', 8, ?, ?);
            """, [.integer(exercise.id), .text(now), .text(now)])
        }
        try open(db)
        #expect(try WorkoutBoutStore(db: db).bouts(sessionId: 1).map(\.exerciseCatalogId) == [kept.id, hidden.id])
        #expect(try store.exercise(id: kept.id)?.graphicPath == "everkinetic/0239-tension.png")
        #expect(try store.exercise(id: kept.id)?.isDeleted == false)
        #expect(try store.exercise(id: hidden.id)?.name == hidden.name)
        #expect(try db.query("PRAGMA foreign_key_check;").isEmpty)
    }

    @Test("An exercise the person deleted stays deleted, with its own date")
    func ownDeletionIsKept() throws {
        let db = try Database.inMemory()
        try version75(db)
        for id in ["Preacher_Curl", "Band_Good_Morning"] {
            try db.run("UPDATE exerciseCatalog SET deletedAt = '2026-11-01T00:00:00Z' WHERE exerciseId = ?;", [.text(id)])
        }
        try open(db)
        let dates = try db.query("""
        SELECT deletedAt FROM exerciseCatalog WHERE exerciseId IN ('Preacher_Curl', 'Band_Good_Morning');
        """).compactMap { $0.string("deletedAt") }
        #expect(dates == ["2026-11-01T00:00:00Z", "2026-11-01T00:00:00Z"])
        #expect(try ExerciseCatalogStore(db: db).all().count == 437)
    }

    /// The app restores only a backup of its own version. This migration is a new
    /// version, so a backup from before it is refused, and nothing is lost by trying.
    @Test("A backup from before the change is refused, and the live data still opens")
    func olderBackupIsRefused() throws {
        let dir = NSTemporaryDirectory() + "almanac-076-\(UUID().uuidString)"
        try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(atPath: dir) }
        let source = try Database(path: dir + "/old.sqlite")
        try version75(source)
        let bundle = dir + "/old.almanac-backup"
        try BackupService(db: source).writeBundle(to: bundle, documentsRoot: nil, note: nil)

        let target = try Database(path: dir + "/new.sqlite")
        try open(target)
        let session = "SELECT notes FROM workoutSession;"
        try target.run("""
        INSERT INTO workoutSession (date, notes, createdAt, updatedAt) VALUES ('2026-12-31', 'live', '', '');
        """)
        #expect(throws: BackupService.BackupError.self) {
            try BackupService(db: target).restoreBundle(at: bundle)
        }
        #expect(try target.query(session).compactMap { $0.string("notes") } == ["live"])
        try open(target)
        #expect(try ExerciseCatalogStore(db: target).all().count == 438)
    }
}
