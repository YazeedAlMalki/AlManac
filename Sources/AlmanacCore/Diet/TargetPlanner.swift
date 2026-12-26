import Foundation

public enum TargetPlannerError: Error, Sendable, Equatable {
    /// Something has to be answered first.
    case missing([TargetPlanner.Need])
    /// These numbers of the person's own still need a Keep or a Drop.
    case undecided([TargetKind])
}

/// What the calorie formula needs, in the order a screen asks for it.
public enum CalorieInput: Sendable, Hashable, CaseIterable, Identifiable {
    case weight, height, dateOfBirth, sex, activity

    public var id: Self { self }

    public var title: String {
        switch self {
        case .weight: return localized("Weight")
        case .height: return localized("Height")
        case .dateOfBirth: return localized("Date of birth")
        case .sex: return localized("Sex (male or female)")
        case .activity: return localized("Activity level")
        }
    }
}

public enum CalorieEstimate: Sendable, Hashable {
    case calories(Int)
    case missing([CalorieInput])
}

/// Every change to a goal or a diet.
///
/// Nothing is ever edited: each change adds a snapshot from a day on, so no day
/// before it moves. A change also reaches a snapshot already waiting to start,
/// so changing the goal today does not undo the diet chosen for tomorrow.
public struct TargetPlanner: Sendable {
    /// What a diet cannot start without, in asking order.
    public enum Need: Sendable, Hashable, CaseIterable { case goal, weight }

    /// One of the person's own numbers, beside what a new diet works out.
    public struct OwnTarget: Sendable, Hashable, Identifiable {
        public let kind: TargetKind
        public let value: Double
        public let calculated: Double?

        public var id: TargetKind { kind }
    }

    private let db: Database
    private let clock: any Clock
    private let reader: TargetReader
    private let store: GoalTargetSnapshotStore

    public init(db: Database, timeModel: TimeModel, clock: any Clock = SystemClock()) {
        self.db = db
        self.clock = clock
        self.reader = TargetReader(db: db, timeModel: timeModel, clock: clock)
        self.store = GoalTargetSnapshotStore(db: db, clock: clock)
    }

    // MARK: - Read

    public func current() throws -> GoalTargetSnapshot? { try store.active(on: reader.today().value) }

    /// What starts next, when something does.
    public func upcoming() throws -> GoalTargetSnapshot? { try store.next(after: reader.today().value) }

    /// What is missing before `diet` could start.
    public func needs(for diet: DietID) throws -> [Need] {
        let today = try reader.today(), snapshot = try store.active(on: today.value)
        guard let snapshot, snapshot.effectiveCalorieTarget != nil else { return [.goal] }
        if diet.rules.needsWeight, try reader.referenceWeight(of: snapshot, on: today) == nil { return [.weight] }
        return []
    }

    /// A diet's numbers for this person today, before they choose it. Their own
    /// numbers are left out: this is what the diet itself works out.
    public func preview(_ diet: DietID) throws -> DayTargets? {
        guard try needs(for: diet).isEmpty else { return nil }
        let today = try reader.today()
        guard var snapshot = try store.active(on: today.value) else { return nil }
        try apply(diet, to: &snapshot, on: today)
        Self.clearOwnTargets(&snapshot)
        return try reader.targets(of: snapshot, on: today)
    }

    /// The person's own numbers a change to `diet` has to settle. Calories are
    /// not among them: a diet never sets calories, so it cannot replace theirs.
    public func ownTargets(against diet: DietID) throws -> [OwnTarget] {
        guard let snapshot = try current(), snapshot.diet != nil else { return [] }
        let calculated = try preview(diet)
        return Self.ownTargets(snapshot).map { kind, value in
            OwnTarget(kind: kind, value: value, calculated: calculated?[kind]?.value)
        }
    }

    /// What the profile, the latest weight and `activity` make of a goal, or
    /// what is still missing for it.
    public func estimate(_ goal: GoalKind, activity: ActivityLevel?) throws -> CalorieEstimate {
        let builder = try builder(goal, activity: activity)
        if let calories = builder.calorieTarget() { return .calories(calories) }
        var missing: [CalorieInput] = []
        if builder.weightKg == nil { missing.append(.weight) }
        if builder.heightCm == nil { missing.append(.height) }
        if builder.dateOfBirth == nil { missing.append(.dateOfBirth) }
        if ![.male, .female].contains(builder.sex) { missing.append(.sex) }
        if activity == nil { missing.append(.activity) }
        return .missing(missing)
    }

    // MARK: - Write

    /// The weight a goal or a diet asked for, saved like any other weigh-in.
    public func logWeight(_ kilograms: Double) throws {
        let now = clock.now
        try BodyCompositionMeasurementStore(db: db).log(
            BodyCompositionMeasurementDraft(metric: "weight", value: kilograms, unit: "kg", timestamp: now, source: "manual"),
            logicalDay: reader.timeModel.logicalDay(now).value)
    }

    /// Sets the goal. The calories are worked out from the profile and the
    /// latest weight; `ownCalories` replaces them.
    public func setGoal(_ goal: GoalKind, activity: ActivityLevel?, goalWeightKg: Double?,
                        ownCalories: Int?) throws {
        let built = try builder(goal, activity: activity).build(now: clock.now)
        try change(orStartWith: built) { snapshot, _ in
            snapshot.goal = goal
            snapshot.formulaVersion = built.formulaVersion
            snapshot.bodyWeightKg = built.bodyWeightKg
            snapshot.activityMultiplier = built.activityMultiplier
            snapshot.goalCalorieAdjustment = built.goalCalorieAdjustment
            snapshot.calorieTarget = built.calorieTarget
            snapshot.hydrationTargetMl = built.hydrationTargetMl
            snapshot.manualCalorieTarget = ownCalories
            snapshot.bodyCompositionTargets[.weight] = goalWeightKg
        }
    }

    /// Starts a diet, or with nil goes back to no diet. `choices` needs an entry
    /// for each of `ownTargets(against:)`; with no diet they all go, because
    /// there is nothing left for them to replace.
    public func commit(_ diet: DietID?, start: DietStart,
                       choices: [TargetKind: OverrideDecision.Choice] = [:]) throws {
        if let diet {
            let needs = try needs(for: diet)
            guard needs.isEmpty else { throw TargetPlannerError.missing(needs) }
            let undecided = try ownTargets(against: diet).map(\.kind).filter { choices[$0] == nil }
            guard undecided.isEmpty else { throw TargetPlannerError.undecided(undecided) }
        }
        let today = try reader.today()
        guard let first = start == .today ? today : reader.timeModel.day(after: today) else { return }
        try change(from: first) { snapshot, day in
            snapshot.startChoice = start
            snapshot.overrideDecisions = Self.ownTargets(snapshot).map { kind, value in
                OverrideDecision(target: kind, value: value, choice: diet == nil ? .drop : choices[kind] ?? .keep,
                                 decidedAt: clock.now)
            }
            for decision in snapshot.overrideDecisions where decision.choice == .drop {
                Self.setOwn(decision.target, nil, &snapshot)
            }
            if let diet { try apply(diet, to: &snapshot, on: day) } else { snapshot.diet = nil }
        }
    }

    /// The person's own grams in place of the diet's. One left out goes back to
    /// the diet's number.
    public func setOwnTargets(_ grams: [TargetKind: Double]) throws {
        try change { snapshot, _ in
            guard snapshot.diet != nil else { return }
            for kind in TargetKind.allCases { Self.setOwn(kind, grams[kind], &snapshot) }
        }
    }

    public func setCarbCountingMode(_ mode: CarbCountingMode) throws {
        try change { snapshot, _ in snapshot.carbCountingMode = mode }
    }

    // MARK: - Private

    private func builder(_ goal: GoalKind, activity: ActivityLevel?) throws -> GoalTargetBuilder {
        let today = try reader.today().value, profile = try ProfileStore(db: db).profile()
        return GoalTargetBuilder(
            effectiveDate: today, goal: goal,
            weightKg: try BodyCompositionMeasurementStore(db: db).latestValue(for: "weight")?.value,
            heightCm: profile.heightCm, dateOfBirth: profile.dateOfBirth, referenceDate: today,
            sex: BiologicalSex.parse(profile.biologicalSex), activity: activity)
    }

    /// Adds a changed copy of the snapshot in force on `first` (today unless
    /// said), and of every one waiting after it. All of them, or none.
    private func change(from first: LogicalDay? = nil, orStartWith fresh: GoalTargetSnapshot? = nil,
                        _ edit: (inout GoalTargetSnapshot, LogicalDay) throws -> Void) throws {
        let first = try first ?? reader.today()
        try db.transaction {
            for day in try [first.value] + store.effectiveDates(after: first.value) {
                guard var next = try store.active(on: day) ?? fresh else {
                    throw TargetPlannerError.missing([.goal])
                }
                next.id = 0
                next.effectiveDate = day
                next.createdAt = clock.now
                next.startChoice = nil
                next.overrideDecisions = []
                try edit(&next, LogicalDay(day))
                try fillGenerated(&next, on: LogicalDay(day))
                try store.insert(next)
            }
        }
    }

    private func apply(_ diet: DietID, to snapshot: inout GoalTargetSnapshot, on day: LogicalDay) throws {
        snapshot.diet = DietTerms(id: diet, rules: diet.rules,
                                  referenceWeight: try reader.referenceWeight(of: snapshot, on: day))
    }

    /// What the diet works out with the row's own weight, on a rest day outside
    /// Ramadan and before the person's own numbers: §5.2's "generated targets".
    private func fillGenerated(_ snapshot: inout GoalTargetSnapshot, on day: LogicalDay) throws {
        let weight = try reader.referenceWeight(of: snapshot, on: day)
        snapshot.diet?.referenceWeight = weight
        let generated = snapshot.effectiveCalorieTarget.map {
            DietCalculator.targets(rules: snapshot.diet?.rules, calories: Double($0), goal: snapshot.goal,
                                   weightKg: weight?.kilograms)
        }
        snapshot.carbTargetG = generated?[.carbs]?.value
        snapshot.proteinTargetG = generated?[.protein]?.value
        snapshot.fatTargetG = generated?[.fat]?.value
        snapshot.fiberTargetG = generated?[.fiber]?.value
    }

    private static func ownTargets(_ snapshot: GoalTargetSnapshot) -> [(TargetKind, Double)] {
        [(.carbs, snapshot.manualCarbTargetG), (.protein, snapshot.manualProteinTargetG), (.fat, snapshot.manualFatTargetG)]
            .compactMap { kind, value in value.map { (kind, $0) } }
    }

    private static func setOwn(_ kind: TargetKind, _ grams: Double?, _ snapshot: inout GoalTargetSnapshot) {
        switch kind {
        case .carbs: snapshot.manualCarbTargetG = grams
        case .protein: snapshot.manualProteinTargetG = grams
        case .fat: snapshot.manualFatTargetG = grams
        case .calories, .fiber: break
        }
    }

    private static func clearOwnTargets(_ snapshot: inout GoalTargetSnapshot) {
        for kind in TargetKind.allCases { setOwn(kind, nil, &snapshot) }
    }
}
