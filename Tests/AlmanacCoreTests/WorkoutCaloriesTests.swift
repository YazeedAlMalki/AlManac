import Foundation
import Testing
@testable import AlmanacCore

/// One number per workout, from the best source there is. The sources and their
/// limits are in `docs/features/training.md`.
@Suite("Workout calories")
struct WorkoutCaloriesTests {
    private let db: Database
    private let timeModel = TimeModel(timeZone: TimeZone(identifier: "Asia/Riyadh")!)
    private let day = "2026-09-10"

    init() throws { db = try TestDatabase() }

    private func at(_ text: String) -> Date { ISO8601DateFormatter().date(from: text)! }
    private func weigh(_ kg: Double) throws {
        try TargetPlanner(db: db, timeModel: timeModel, clock: FixedClock(at("2026-09-01T08:00:00+03:00"))).logWeight(kg)
    }
    private func profile(sex: String?, born: String?) throws {
        let store = ProfileStore(db: db)
        try store.updateBiologicalSex(sex)
        try store.updateDateOfBirth(born)
    }
    @discardableResult
    private func log(minutes: Int? = nil, effort: Int? = nil, start: String? = nil, end: String? = nil) throws -> Int64 {
        try WorkoutSessionStore(db: db).log(WorkoutSessionDraft(
            date: day, startTimestamp: start.map(at), endTimestamp: end.map(at), durationMinutes: minutes, rpe: effort))
    }
    private func bout(_ session: Int64, bpm: Int? = nil, seconds: Double?, effort: Int? = nil, skipped: Bool = false) throws {
        let catalog = ExerciseCatalogStore(db: db)
        if try catalog.all().isEmpty {
            try catalog.insert(ExerciseCatalogDraft(sourceId: "wger", exerciseId: "1", name: "Treadmill",
                                                    prescriptionType: "duration", licenseGroup: "cc0"))
        }
        let exercise = try #require(try catalog.all().first)
        try WorkoutBoutStore(db: db).log(WorkoutBoutDraft(
            sessionId: session, exerciseCatalogId: exercise.id, prescriptionType: exercise.prescriptionType,
            elapsedSeconds: seconds, avgHeartRate: bpm, rpe: effort, wasSkippedForSession: skipped))
    }
    private func importWorkout(_ id: String, _ start: String, _ end: String, kcal: Double?) throws {
        try WorkoutSessionHealthBridge(db: db, clock: FixedClock(at("2026-09-10T20:00:00+03:00")), timeModel: timeModel,
                                       zone: ZoneContext(timeModel.timeZone))
            .apply(HealthChangeSet(added: [HealthSample(externalID: id, domain: .workouts, start: at(start), end: at(end),
                                                        value: kcal, unit: kcal == nil ? nil : "kcal", activity: "running")],
                                   deletedExternalIDs: [], nextAnchor: [1]), in: db)
    }
    private func calories(_ id: Int64) throws -> WorkoutCalories? {
        try WorkoutCalorieEstimator(db: db, timeModel: timeModel)
            .calories(for: try #require(try WorkoutSessionStore(db: db).session(id: id)))
    }

    // MARK: - Weight, time and effort

    @Test("Weight × hours × (METs − 1), and nothing for light effort or none", arguments: [
        (5, 240.0), (6, 240), (7, 560), (10, 560), (4, nil), (1, nil), (nil, nil),
    ] as [(Int?, Double?)])
    func effort(_ effort: Int?, _ expected: Double?) throws {
        try weigh(80)
        let result = try calories(log(minutes: 60, effort: effort))
        #expect(result?.kilocalories == expected && (result == nil || result?.source == .effort))
    }

    @Test("No weight, or no minutes, gives nothing")
    func missing() throws {
        #expect(try calories(log(minutes: 60, effort: 8)) == nil)
        try weigh(80)
        #expect(try calories(log(effort: 8)) == nil)
    }

    @Test("An exercise logged on its own brings its own time and effort")
    func exerciseOnItsOwn() throws {
        try weigh(80)
        let session = try log()
        try bout(session, seconds: 3_600, effort: 5)
        #expect(try calories(session) == WorkoutCalories(kilocalories: 240, source: .effort))
        try bout(session, seconds: nil, effort: 5)
        #expect(try calories(session) == nil, "part of the time would pass for all of it")
    }

    // MARK: - Heart rate

    @Test("The published equation, for a man and a woman of 30 at 150 bpm")
    func keytel() throws {
        // (−55.0969 + 0.6309×150 + 0.1988×80 + 0.2017×30) ÷ 4.184
        let man = try #require(Keytel2005.kilocaloriesPerMinute(heartRate: 150, weightKg: 80, age: 30, sex: .male))
        #expect(abs(man - 14.697) < 0.001)
        // (−20.4022 + 0.4472×150 − 0.1263×60 + 0.074×30) ÷ 4.184
        let woman = try #require(Keytel2005.kilocaloriesPerMinute(heartRate: 150, weightKg: 60, age: 30, sex: .female))
        #expect(abs(woman - 9.876) < 0.001)
    }

    @Test("There is no answer outside the people and heart rates it was made from")
    func keytelLimits() {
        func value(_ bpm: Double = 150, _ kg: Double = 80, _ age: Double = 30, _ sex: BiologicalSex = .male) -> Double? {
            Keytel2005.kilocaloriesPerMinute(heartRate: bpm, weightKg: kg, age: age, sex: sex)
        }
        #expect(value() != nil)
        #expect(value(109) == nil && value(150, 46) == nil && value(150, 117) == nil)
        #expect(value(150, 80, 18) == nil && value(150, 80, 54) == nil)
        #expect(value(150, 80, 30, .other) == nil && value(150, 80, 30, .notSet) == nil)
    }

    @Test("Heart rate comes before effort, less rest, over each exercise's own time")
    func heartRateFirst() throws {
        try weigh(80)
        try profile(sex: "male", born: "1996-01-01")
        let session = try log(minutes: 60, effort: 8)
        try bout(session, bpm: 150, seconds: 1_800)
        try bout(session, bpm: 150, seconds: 1_800)
        // 60 × (14.697 − 80/60) = 801.8
        #expect(try calories(session) == WorkoutCalories(kilocalories: 800, source: .heartRate))
    }

    @Test("One exercise with no time of its own takes the workout's")
    func singleBout() throws {
        try weigh(80)
        try profile(sex: "male", born: "1996-01-01")
        let session = try log(minutes: 30)
        try bout(session, bpm: 150, seconds: nil)
        #expect(try calories(session) == WorkoutCalories(kilocalories: 400, source: .heartRate))
    }

    @Test("Missing age, sex or one exercise's heart rate: effort decides", arguments: [0, 1, 2])
    func fallsBack(_ missing: Int) throws {
        try weigh(80)
        try profile(sex: missing == 0 ? nil : "male", born: missing == 1 ? nil : "1996-01-01")
        let session = try log(minutes: 60, effort: 5)
        try bout(session, bpm: 150, seconds: 1_800)
        try bout(session, bpm: missing == 2 ? nil : 150, seconds: 1_800)
        #expect(try calories(session) == WorkoutCalories(kilocalories: 240, source: .effort))
    }

    @Test("An exercise skipped in the session has no heart rate to wait for")
    func skippedExercise() throws {
        try weigh(80)
        try profile(sex: "male", born: "1996-01-01")
        let session = try log(minutes: 60, effort: 8)
        try bout(session, bpm: 150, seconds: 3_600)
        try bout(session, seconds: nil, skipped: true)
        #expect(try calories(session) == WorkoutCalories(kilocalories: 800, source: .heartRate))
    }

    // MARK: - Apple Health, and counting once

    @Test("Apple's figure wins over everything, exactly, and needs nothing else")
    func appleFirst() throws {
        try importWorkout("hk", "2026-09-10T07:00:00+03:00", "2026-09-10T08:00:00+03:00", kcal: 433)
        let session = try #require(try WorkoutSessionStore(db: db).sessions(date: day).first)
        try WorkoutSessionStore(db: db).setEffort(id: session.id, to: 9)
        #expect(try calories(session.id) == WorkoutCalories(kilocalories: 433, source: .appleHealth))
    }

    @Test("Imported with no calories, or zero, it goes by effort like any other", arguments: [nil, 0.0])
    func importedWithout(_ kcal: Double?) throws {
        try weigh(80)
        try importWorkout("hk", "2026-09-10T07:00:00+03:00", "2026-09-10T08:00:00+03:00", kcal: kcal)
        let session = try #require(try WorkoutSessionStore(db: db).sessions(date: day).first)
        #expect(try calories(session.id) == nil)
        try WorkoutSessionStore(db: db).setEffort(id: session.id, to: 5)
        #expect(try calories(session.id) == WorkoutCalories(kilocalories: 240, source: .effort))
    }

    @Test("Logged by hand, then imported: one workout with Apple's calories, and its own again if Health takes it back")
    func claimed() throws {
        try weigh(80)
        let session = try log(minutes: 60, effort: 5, start: "2026-09-10T07:00:00+03:00", end: "2026-09-10T08:00:00+03:00")
        try importWorkout("hk", "2026-09-10T07:02:00+03:00", "2026-09-10T08:01:00+03:00", kcal: 433)
        #expect(try WorkoutSessionStore(db: db).sessions(date: day).count == 1)
        #expect(try calories(session)?.source == .appleHealth)
        // Read again without its calories: what was known stays.
        try importWorkout("hk", "2026-09-10T07:02:00+03:00", "2026-09-10T08:01:00+03:00", kcal: nil)
        #expect(try calories(session)?.kilocalories == 433)
        try WorkoutSessionHealthBridge(db: db, timeModel: timeModel)
            .apply(HealthChangeSet(added: [], deletedExternalIDs: ["hk"], nextAnchor: [2]), in: db)
        #expect(try calories(session)?.source == .effort)
    }

    @Test("Imported first, then logged by hand: only the imported one has a number")
    func importedFirst() throws {
        try weigh(80)
        try importWorkout("hk", "2026-09-10T07:00:00+03:00", "2026-09-10T08:00:00+03:00", kcal: 433)
        let same = try log(minutes: 60, effort: 5, start: "2026-09-10T07:02:00+03:00", end: "2026-09-10T08:02:00+03:00")
        let untimed = try log(minutes: 60, effort: 5)
        let zeroLength = try log(minutes: 60, effort: 5, start: "2026-09-10T08:05:00+03:00", end: "2026-09-10T08:05:00+03:00")
        let evening = try log(minutes: 60, effort: 5, start: "2026-09-10T19:00:00+03:00", end: "2026-09-10T20:00:00+03:00")
        #expect(try calories(same) == nil && calories(untimed) == nil && calories(zeroLength) == nil)
        #expect(try calories(evening)?.kilocalories == 240, "a different workout")
    }

    @Test("Imported first, then logged by hand: the day's training level counts it once, with the effort typed")
    func trainingLevelCountsOnce() throws {
        let reader = TargetReader(db: db, timeModel: timeModel, clock: FixedClock(at("2026-09-11T12:00:00+03:00")))
        func tier() throws -> TrainingTier { try reader.trainingTier(on: LogicalDay(day)) }
        try importWorkout("hk", "2026-09-10T07:00:00+03:00", "2026-09-10T08:00:00+03:00", kcal: 433)
        #expect(try tier() == .moderate)
        let same = try log(minutes: 60, effort: 5, start: "2026-09-10T07:02:00+03:00", end: "2026-09-10T08:02:00+03:00")
        #expect(try tier() == .moderate, "one hour, not two")
        try WorkoutSessionStore(db: db).setEffort(id: same, to: 9)
        #expect(try tier() == .of([(minutes: 60, effort: 9)]))
        #expect(try tier() != .moderate)
        try log(minutes: 60, effort: 5, start: "2026-09-10T19:00:00+03:00", end: "2026-09-10T20:00:00+03:00")
        #expect(try tier() == .of([(minutes: 60, effort: 9), (minutes: 60, effort: 5)]), "a different workout")
    }

    @Test("A workout never changes the day's calorie target")
    func targetUntouched() throws {
        try weigh(80)
        let planner = TargetPlanner(db: db, timeModel: timeModel, clock: FixedClock(at("2026-09-10T08:00:00+03:00")))
        try planner.setGoal(.maintain, activity: nil, goalWeightKg: nil, ownCalories: 2_000)
        try importWorkout("hk", "2026-09-10T07:00:00+03:00", "2026-09-10T08:00:00+03:00", kcal: 433)
        #expect(try TargetReader(db: db, timeModel: timeModel).targets(on: LogicalDay(day))?[.calories]?.value == 2_000)
    }

    // MARK: - The migration

    @Test("075 reads workouts from Health again, keeps every session, and touches no other source")
    func migration() throws {
        let old = try Database.inMemory()
        try MigrationRunner(migrations: AlmanacMigrations.all.filter { $0.version < 75 }).migrate(old)
        try SyncAnchorStore(db: old).save(domain: "workouts", token: [1])
        try SyncAnchorStore(db: old).save(domain: "sleep", token: [2])
        try old.run("INSERT INTO workoutSession (date, durationMinutes, createdAt, updatedAt) VALUES ('2026-09-10', 45, 'x', 'x');", [])
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(old)
        #expect(try SyncAnchorStore(db: old).load("workouts")?.token == nil)
        #expect(try SyncAnchorStore(db: old).load("sleep")?.token == [2])
        let kept = try #require(try WorkoutSessionStore(db: old).sessions(date: day).first)
        #expect(kept.durationMinutes == 45 && kept.healthActiveKcal == nil)
    }

    @Test("Every method a calculation follows has a reference with a link")
    func references() {
        #expect(AttributionCatalog.methods.count == 3)
        #expect(AttributionCatalog.methods.allSatisfy { !$0.use.isEmpty && !$0.citation.isEmpty && URL(string: $0.url) != nil })
    }
}
