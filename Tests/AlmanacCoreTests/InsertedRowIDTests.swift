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
}
