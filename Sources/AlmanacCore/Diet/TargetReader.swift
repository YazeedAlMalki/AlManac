import Foundation

/// The targets of any day: the snapshot in force, plus what that day brought —
/// the weight, the training, whether it was a Ramadan fast.
///
/// Nothing is stored. A corrected workout or weigh-in corrects the day it
/// belongs to; a new goal or diet never reaches a day before it began.
public struct TargetReader: Sendable {
    let db: Database
    let timeModel: TimeModel
    private let clock: any Clock

    public init(db: Database, timeModel: TimeModel, clock: any Clock = SystemClock()) {
        self.db = db
        self.timeModel = timeModel
        self.clock = clock
    }

    /// The nutrition day now: the logical day, or the fast day whose night it is.
    public func today() throws -> LogicalDay {
        try DayIntakeReader(db: db, timeModel: timeModel).day(of: clock.now)
    }

    public func snapshot(on day: LogicalDay) throws -> GoalTargetSnapshot? {
        try GoalTargetSnapshotStore(db: db).active(on: day.value)
    }

    /// Nil when no goal is set, or its calories could not be worked out.
    public func targets(on day: LogicalDay) throws -> DayTargets? {
        try snapshot(on: day).flatMap { try targets(of: $0, on: day) }
    }

    func targets(of snapshot: GoalTargetSnapshot, on day: LogicalDay) throws -> DayTargets? {
        guard let calories = snapshot.effectiveCalorieTarget else { return nil }
        let rules = snapshot.diet?.rules
        var own: [TargetKind: Double] = [:]
        if rules != nil {
            own[.carbs] = snapshot.manualCarbTargetG
            own[.protein] = snapshot.manualProteinTargetG
            own[.fat] = snapshot.manualFatTargetG
        }
        return DietCalculator.targets(
            rules: rules, calories: Double(calories), goal: snapshot.goal,
            weightKg: rules?.needsWeight == true ? try referenceWeight(of: snapshot, on: day)?.kilograms : nil,
            tier: rules?.followsTraining == true ? try trainingTier(on: day) : .light,
            isRamadan: rules?.ramadanCarbGrams != nil ? try isRamadanFast(day) : false,
            own: own, caloriesAreOwn: snapshot.manualCalorieTarget != nil,
            carbCountingMode: snapshot.carbCountingMode)
    }

    /// The goal weight when there is one, otherwise the last weigh-in before the
    /// day: a new reading changes the days after it, not the one it lands on.
    /// The first reading ever serves its own day too, having nothing before it.
    func referenceWeight(of snapshot: GoalTargetSnapshot, on day: LogicalDay) throws -> ReferenceWeight? {
        if let goal = snapshot.bodyCompositionTargets[.weight], goal > 0 {
            return ReferenceWeight(basis: .goal, kilograms: goal)
        }
        return try currentWeight(on: day).map { ReferenceWeight(basis: .current, kilograms: $0) }
    }

    func currentWeight(on day: LogicalDay) throws -> Double? {
        let read = "SELECT value FROM body_composition_measurement WHERE metric = 'weight' AND deletedAt IS NULL AND value > 0"
        return try db.query("\(read) AND logicalDay < ? ORDER BY timestamp DESC, id DESC LIMIT 1;", [.text(day.value)])
            .first?.double("value")
            ?? db.query("\(read) ORDER BY timestamp, id LIMIT 1;").first?.double("value")
    }

    /// Planned training until some is logged, then only what was logged. Once
    /// the day is over the plan no longer counts, so a workout that never
    /// happened leaves a rest day.
    func trainingTier(on day: LogicalDay) throws -> TrainingTier {
        let logged = try load(of: DayIntakeReader(db: db, timeModel: timeModel).sessions(on: day))
        if logged.isEmpty, day >= (try today()), let plan = try PlannedTrainingStore(db: db).plan(on: day) {
            return .of([(minutes: plan.minutes, effort: plan.effort)])
        }
        return .of(logged)
    }

    /// Minutes and effort, each workout once. One logged by hand after Health
    /// had already imported it is there twice: the imported one counts, with the
    /// effort typed for the other if it has none. Only times that overlap say it
    /// is the same workout, so one with no times is counted.
    private func load(of sessions: [WorkoutSessionEntry]) throws -> [(minutes: Int, effort: Int?)] {
        let bouts = WorkoutBoutStore(db: db)
        let imported = sessions.filter { $0.healthKitUUID != nil }.compactMap(WorkoutCalorieEstimator.window)
        var typedEffort: [String: Int] = [:]
        let once = try sessions.filter { session in
            guard session.healthKitUUID == nil, let own = WorkoutCalorieEstimator.window(session),
                  let same = WorkoutHealthKitMatcher.match(sessionStart: own.start, sessionEnd: own.end, candidates: imported)
            else { return true }
            typedEffort[same.externalID] = try bouts.timeAndEffort(of: session)?.effort
            return false
        }
        return try once.compactMap { session in
            try bouts.timeAndEffort(of: session).map { ($0.minutes, $0.effort ?? typedEffort[String(session.id)]) }
        }
    }

    private func isRamadanFast(_ day: LogicalDay) throws -> Bool {
        let status = try ReligiousFastScheduleStore(db: db).status(day.value)
        return status.isFastDay && status.kinds.contains(.ramadan)
    }
}
