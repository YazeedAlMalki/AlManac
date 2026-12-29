import XCTest
import CSQLite
@testable import AlmanacCore

/// Another thread's insert, landing the moment a store's own `INSERT` finishes.
///
/// Every thread shares one connection, and SQLite lets threads take turns
/// between statements, so an Apple Health sync can write a row right after a
/// store writes its own. SQLite's profile hook runs at exactly that point, which
/// puts the other row there every time instead of once in a few hundred tries.
private final class InsertFromElsewhere {
    private let db: Database
    private var table: String?
    private var nextID = 900_000
    private(set) var landed = 0

    init(_ db: Database) throws {
        self.db = db
        try db.execute("CREATE TABLE written_elsewhere (id INTEGER PRIMARY KEY);")
        sqlite3_trace_v2(db.rawHandle, UInt32(SQLITE_TRACE_PROFILE), { _, context, statement, _ in
            guard let context, let statement,
                  let sql = sqlite3_sql(OpaquePointer(statement)) else { return 0 }
            Unmanaged<InsertFromElsewhere>.fromOpaque(context).takeUnretainedValue()
                .statementFinished(String(cString: sql))
            return 0
        }, Unmanaged.passUnretained(self).toOpaque())
    }

    deinit { sqlite3_trace_v2(db.rawHandle, 0, nil, nil) }

    /// Runs `body`, landing the other row straight after its insert into `table`.
    func follow<T>(insertInto table: String, _ body: () throws -> T) rethrows -> T {
        self.table = table
        defer { self.table = nil }
        return try body()
    }

    private func statementFinished(_ sql: String) {
        guard let table, sql.hasPrefix("INSERT INTO \(table)"),
              sql.dropFirst("INSERT INTO \(table)".count).first.map({ " \n(".contains($0) }) == true
        else { return }
        self.table = nil
        nextID += 1
        if (try? db.execute("INSERT INTO written_elsewhere (id) VALUES (\(nextID));")) != nil { landed += 1 }
    }
}

/// A store hands back the id of the row it wrote, whatever else is writing.
///
/// Stores used to insert and then ask `SELECT last_insert_rowid()`, which is one
/// value for the whole connection: a row written in between gave the store that
/// row's id. All data is generated.
final class InsertedRowIDTests: XCTestCase {

    private let now = Date(timeIntervalSince1970: 1_790_000_000)
    private let day = "2026-09-21"

    func testEveryStoreReturnsItsOwnRowsIDWhenAnotherInsertLandsStraightAfter() throws {
        let db = try TestDatabase()
        let now = now, day = day

        // Rows the inserts below point at.
        let schedule = try ShiftScheduleStore(db: db).createSchedule(ShiftScheduleDraft())
        let exercise = try ExerciseCatalogStore(db: db).insert(ExerciseCatalogDraft(
            sourceId: "generated", exerciseId: "parent", name: "Parent",
            prescriptionType: "reps_load", licenseGroup: "none"))
        let session = try WorkoutSessionStore(db: db).log(WorkoutSessionDraft(date: day))
        let program = try ProgramStore(db: db).create(name: "Parent")
        let programDay = try ProgramDayStore(db: db).create(programId: program, label: "Parent")
        let plan = try SupplementPlanStore(db: db).create(SupplementPlanDraft(
            name: "Parent", doseAmount: 1, doseUnit: "g", frequency: "daily"))
        let definition = try CustomMeasurementStore(db: db).createDefinition(name: "Parent", unit: "cm")

        func night(_ hoursAgo: Double, uuid: [String]) -> SleepEpisode {
            let end = now.addingTimeInterval(-hoursAgo * 3600)
            return SleepEpisode(start: end.addingTimeInterval(-8 * 3600), end: end, type: .primary,
                                source: .healthkit, asleepMinutes: 480, healthKitUUIDs: uuid)
        }

        let inserts: [(table: String, insert: () throws -> Int64)] = [
            ("bowel_movement", { try DigestionStore(db: db).log(
                BowelMovementDraft(timestamp: now, bristolType: .type4), logicalDay: day) }),
            ("urination_record", { try UrinationStore(db: db).log(
                UrinationDraft(timestamp: now, colorGrade: .grade3), logicalDay: day) }),
            ("vitals_record", { try VitalsRecordStore(db: db).record(VitalsRecordDraft(
                metric: "rhr", value: 58, unit: "bpm", timestamp: now, source: "healthkit"), logicalDay: day) }),
            ("vitals_record", { try VitalsRecordStore(db: db).recordManual(
                metric: .restingHeartRate, value: 58, measuredAt: now) }),
            ("drink_entry", { try DrinkEntryStore(db: db).log(
                DrinkEntryDraft(timestamp: now, drinkType: "water", fluidVolumeMl: 250), logicalDay: day) }),
            ("goal_target_snapshot", { try GoalTargetSnapshotStore(db: db).insert(
                GoalTargetSnapshot(effectiveDate: day, goal: .maintain, createdAt: now)).id }),
            ("injury_note", { try InjuryNoteStore(db: db).log(
                InjuryNoteDraft(startDate: day, bodyArea: "knee", description: "generated")) }),
            ("shift_schedule", { try ShiftScheduleStore(db: db).createSchedule(ShiftScheduleDraft()) }),
            ("shift_occurrence", { try ShiftScheduleStore(db: db).logOccurrence(
                ShiftOccurrenceDraft(scheduleId: schedule, date: day, shiftType: .night)) }),
            ("shift_recurrence_pattern", { try ShiftScheduleStore(db: db).createRecurrencePattern(
                ShiftRecurrencePatternDraft(scheduleId: schedule, patternType: "custom",
                                            shiftSequence: "[]", startDate: day)) }),
            ("sleep_episode", { try SleepEpisodeStore(db: db).upsert(
                night(24, uuid: []), timezoneOffset: 0, logicalDay: "2026-09-20") }),
            ("sleep_episode", { try SleepEpisodeStore(db: db).upsert(
                night(0, uuid: ["generated-night"]), timezoneOffset: 0, logicalDay: day) }),
            ("sleep_episode", { try SleepEpisodeStore(db: db).upsertManualWake(
                wakeTime: now, logicalDay: "2026-09-19") }),
            ("import_job", { try LabImportJobStore(db: db).record(draft: LabImportJobDraft(
                sourceReportIDs: ["generated"], outcome: LabCSVImportResult(observationsCreated: 1))) }),
            ("exerciseCatalog", { try ExerciseCatalogStore(db: db).insert(ExerciseCatalogDraft(
                sourceId: "generated", exerciseId: "press", name: "Press", category: "Chest",
                prescriptionType: "reps_load", licenseGroup: "none")) }),
            ("workoutSession", { try WorkoutSessionStore(db: db).log(WorkoutSessionDraft(date: day)) }),
            ("workoutBout", { try WorkoutBoutStore(db: db).log(WorkoutBoutDraft(
                sessionId: session, exerciseCatalogId: exercise, prescriptionType: "reps_load")) }),
            ("prescribedWorkout", { try PrescribedWorkoutStore(db: db).create(
                name: "Generated", containerType: TrainingContainer.allCases[0].rawValue) }),
            ("trainingProgram", { try ProgramStore(db: db).create(name: "Generated") }),
            ("programDay", { try ProgramDayStore(db: db).create(programId: program, label: "Generated") }),
            ("programDayExercisePool", { try ProgramDayExercisePoolStore(db: db).add(PoolItemDraft(
                programDayId: programDay, exerciseCatalogId: exercise, rotationPosition: 0,
                prescriptionType: "reps_load")) }),
            ("religious_fast_schedule", { try ReligiousFastScheduleStore(db: db).createSchedule(
                scheduleType: ReligiousFastScheduleStore.monThu) }),
            ("fasting_session", { try FastingSessionStore(db: db).start(
                FastingSessionDraft(startTimestamp: now, sessionType: .ifPlanned), logicalDay: day) }),
            ("body_measurement", { try BodyMeasurementStore(db: db).log(
                BodyMeasurementDraft(measuredAt: now, measurementType: .waist, valueCm: 80)) }),
            ("body_measurement_added", { try BodyMeasurementStore(db: db).log(
                BodyMeasurementDraft(measuredAt: now, measurementType: .shoulders, valueCm: 110)) }),
            ("soreness_log", { try SorenessLogStore(db: db).log(
                SorenessLogDraft(overallScore: 2, timestamp: now), logicalDay: day) }),
            ("caffeine_log", { try CaffeineLogStore(db: db).log(
                CaffeineLogDraft(timestamp: now, drinkType: "coffee", caffeineMg: 80), logicalDay: day) }),
            ("readiness_cycle", { try ReadinessCycleStore(db: db).createCycle(anchorDate: day) }),
            ("mood_log", { try MoodLogStore(db: db).log(
                MoodLogDraft(score: 3, timestamp: now), logicalDay: day) }),
            ("supplement_plan", { try SupplementPlanStore(db: db).create(SupplementPlanDraft(
                name: "Generated", doseAmount: 1, doseUnit: "g", frequency: "daily")) }),
            ("supplement_log", { try SupplementLogStore(db: db).log(
                SupplementLogDraft(planId: plan, timestamp: now), logicalDay: day) }),
            ("custom_measurement_definition", { try CustomMeasurementStore(db: db).createDefinition(
                name: "Generated", unit: "cm") }),
            ("custom_measurement_log", { try CustomMeasurementStore(db: db).log(
                CustomMeasurementLogDraft(definitionId: definition, value: 10, timestamp: now), logicalDay: day) }),
            ("context_event", { try ContextEventStore(db: db).log(ContextEventDraft(date: day)) }),
            ("body_composition_measurement", { try BodyCompositionMeasurementStore(db: db).log(
                BodyCompositionMeasurementDraft(metric: "weight", value: 80, unit: "kg",
                                                timestamp: now, source: "manual"), logicalDay: day) }),
            ("planned_workout", { try PlannedWorkoutStore(db: db).create(PlannedWorkoutDraft(scheduledAt: now)) }),
            ("saved_shift_pattern", { try SavedShiftPatternStore(
                db: db, timeModel: TimeModel(timeZone: TimeZone(identifier: "UTC")!)).save(SavedShiftPatternDraft(
                    name: "Generated", blocks: [ShiftBlock(.night, days: 3)],
                    startDate: LogicalDay(day), cadence: .weekly)) })
        ]

        let elsewhere = try InsertFromElsewhere(db)
        for (index, (table, insert)) in inserts.enumerated() {
            do {
                let id = try elsewhere.follow(insertInto: table, insert)
                // Ids only go up here, so the newest row is the one just written.
                XCTAssertEqual(id, try db.query("SELECT MAX(id) AS id FROM \(table);").first?.int("id"), table)
            } catch {
                XCTFail("\(table): \(error)")
            }
            XCTAssertEqual(elsewhere.landed, index + 1, "nothing landed after the insert into \(table)")
        }
    }

    /// An `INSERT … RETURNING` hands its row over before it has finished, and
    /// SQLite refuses to commit while any insert on the connection is unfinished.
    /// Were the insert interruptible there, a sync's page would fail and be
    /// undone because somebody logged a drink: about a third of commits did.
    ///
    /// Two threads and no hook, because the gap is between two calls into SQLite.
    /// It cannot fail by bad luck, only miss a fault, and each run without the
    /// lock on the build machine lost at least nine commits.
    func testAnInsertNeverMakesAnotherThreadsCommitFail() throws {
        let db = try Database.inMemory()
        try db.execute("CREATE TABLE page (id INTEGER PRIMARY KEY); CREATE TABLE logged (id INTEGER PRIMARY KEY);")

        let sync = Sync(db)
        let ids = try (0..<2_000).map { _ in try db.insert("INSERT INTO logged DEFAULT VALUES RETURNING id;") }
        let (committed, failures) = sync.stop()

        XCTAssertEqual(failures, [])
        XCTAssertGreaterThan(committed, 0)
        XCTAssertEqual(ids, try db.query("SELECT id FROM logged ORDER BY id;").compactMap { $0.int("id") })
    }

    /// Another thread committing one short transaction after another.
    private final class Sync: @unchecked Sendable {
        private let lock = NSLock()
        private let ended = DispatchSemaphore(value: 0)
        private var stopping = false
        private var committed = 0
        private var failures: [String] = []

        init(_ db: Database) {
            let started = DispatchSemaphore(value: 0)
            Thread.detachNewThread { [self] in
                repeat {
                    do {
                        try db.transaction { _ = try db.run("INSERT INTO page DEFAULT VALUES;") }
                        lock.withLock { committed += 1 }
                    } catch {
                        lock.withLock { failures.append("\(error)") }
                    }
                    started.signal()
                    Thread.sleep(forTimeInterval: 0.0001)
                } while !lock.withLock { stopping }
                ended.signal()
            }
            started.wait()
        }

        func stop() -> (committed: Int, failures: [String]) {
            lock.withLock { stopping = true }
            ended.wait()
            return lock.withLock { (committed, failures) }
        }
    }

    /// The freeze of 2026-12-28 was the main thread waiting for a sync's whole
    /// transaction. Reading the id safely must not bring that wait back.
    func testAnInsertDoesNotWaitForAnotherThreadsTransaction() throws {
        let db = try Database.inMemory()
        try db.execute("CREATE TABLE logged (id INTEGER PRIMARY KEY);")
        let opened = DispatchSemaphore(value: 0), release = DispatchSemaphore(value: 0)
        let ended = DispatchSemaphore(value: 0)
        Thread.detachNewThread {
            try? db.transaction {
                opened.signal()
                _ = release.wait(timeout: .now() + 30)
            }
            ended.signal()
        }
        opened.wait()

        XCTAssertEqual(try db.insert("INSERT INTO logged DEFAULT VALUES RETURNING id;"), 1)
        XCTAssertEqual(ended.wait(timeout: .now()), .timedOut, "the insert came back only after the transaction ended")
        release.signal()
        ended.wait()
    }

    /// The updating half of an upsert writes no new row, so the connection's last
    /// inserted id is some other row's. The row that was updated is the answer.
    func testAnUpsertThatUpdatesReportsTheRowItUpdated() throws {
        let db = try Database.inMemory()
        try db.execute("CREATE TABLE t (id INTEGER PRIMARY KEY, name TEXT UNIQUE, n INTEGER);")
        let upsert = """
        INSERT INTO t (name, n) VALUES (?, ?)
        ON CONFLICT(name) DO UPDATE SET n = excluded.n
        RETURNING id;
        """
        XCTAssertEqual(try db.insert(upsert, [.text("a"), .integer(1)]), 1)
        XCTAssertEqual(try db.insert(upsert, [.text("b"), .integer(1)]), 2)
        XCTAssertEqual(try db.insert(upsert, [.text("a"), .integer(2)]), 1)
        XCTAssertEqual(try db.query("SELECT n FROM t ORDER BY id;").map { $0.int("n") }, [2, 1])
    }

    /// Nothing written means no id to give. Throwing says so; the last inserted
    /// id would be a different row's.
    func testAnInsertThatWritesNothingThrowsInsteadOfNamingAnotherRow() throws {
        let db = try Database.inMemory()
        try db.execute("CREATE TABLE t (id INTEGER PRIMARY KEY, name TEXT UNIQUE);")
        let sql = "INSERT OR IGNORE INTO t (name) VALUES (?) RETURNING id;"
        XCTAssertEqual(try db.insert(sql, [.text("a")]), 1)
        XCTAssertThrowsError(try db.insert(sql, [.text("a")]))
        XCTAssertEqual(try db.query("SELECT id FROM t;").count, 1)
    }

    /// The id belongs to the statement that wrote the row. Asking the connection
    /// afterwards is the fault above, so no store may go back to it.
    func testNoStoreAsksTheConnectionForItsLastInsertedID() throws {
        let sources = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/AlmanacCore")
        let files = try XCTUnwrap(FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil))
            .compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
        XCTAssertGreaterThan(files.count, 100, "looked in the wrong place: \(sources.path)")
        for file in files {
            for line in try String(contentsOf: file, encoding: .utf8).split(separator: "\n")
            where line.contains("last_insert_rowid") && !line.drop(while: \.isWhitespace).hasPrefix("//") {
                XCTFail("\(file.lastPathComponent): use Database.insert with RETURNING id, not \(line)")
            }
        }
    }
}
