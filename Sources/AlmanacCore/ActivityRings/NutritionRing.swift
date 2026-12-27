import Foundation

/// How far from a target a value may be, as a percentage of the target.
///
/// The person sets both. Almanac suggests nothing: there is no width that is
/// right for everyone, and a filled-in number would read as advice.
public struct RingLimits: Sendable, Hashable {
    /// Up to here the value is a hit.
    public let hitPercent: Double
    /// Up to here it is off. Beyond it, mess.
    public let offPercent: Double

    /// Nil unless 0 ≤ hit < off ≤ 100.
    public init?(hitPercent: Double, offPercent: Double) {
        guard hitPercent >= 0, offPercent > hitPercent, offPercent <= 100 else { return nil }
        self.hitPercent = hitPercent
        self.offPercent = offPercent
    }
}

public struct RingLimitsStore: Sendable {
    private let db: Database

    public init(db: Database) { self.db = db }

    /// The limits in force on a day. Nil before the first were set.
    public func limits(on day: LogicalDay) throws -> RingLimits? {
        try db.query("""
        SELECT hit_percent, off_percent FROM nutrition_ring_limits
        WHERE effective_date <= ? ORDER BY effective_date DESC, id DESC LIMIT 1;
        """, [.text(day.value)]).first.flatMap { row in
            guard let hit = row.double("hit_percent"), let off = row.double("off_percent") else { return nil }
            return RingLimits(hitPercent: hit, offPercent: off)
        }
    }

    /// In force from `day` on. Adds a row; days before it keep theirs.
    public func save(_ limits: RingLimits, from day: LogicalDay, now: Date = Date()) throws {
        try db.run("""
        INSERT INTO nutrition_ring_limits (effective_date, hit_percent, off_percent, created_at) VALUES (?, ?, ?, ?);
        """, [.text(day.value), .real(limits.hitPercent), .real(limits.offPercent),
              .text(ISO8601DateFormatter().string(from: now))])
    }
}

/// One tracked value on one day.
public struct NutritionRingValue: Sendable, Hashable, Identifiable {
    public enum Verdict: Sendable, Hashable {
        case hit, off, mess
        /// The day is not over, and nothing is past its limit yet.
        case stillOpen
        /// A food that day has no number for this value, so being under says nothing.
        case notEnoughData
    }

    public let kind: TargetKind
    public let target: DayTarget
    public let eaten: IntakeAmount
    public let verdict: Verdict

    public var id: TargetKind { kind }
}

public struct NutritionRingDay: Sendable, Hashable {
    public let state: ActivityRingNutritionState
    /// Only the values that have a target.
    public let values: [NutritionRingValue]
    public let hasLimits: Bool

    public subscript(_ kind: TargetKind) -> NutritionRingValue? { values.first { $0.kind == kind } }
}

/// Judges a day's food against its targets (BRD §6.16, `diet-profile.md` §9).
///
/// The one place that decides what "met" means. The ring and the badges both
/// ask it, so they cannot disagree.
public struct NutritionRingReader: Sendable {
    private let targets: TargetReader
    private let intake: DayIntakeReader
    private let limits: RingLimitsStore

    public init(db: Database, timeModel: TimeModel, clock: any Clock = SystemClock()) {
        self.targets = TargetReader(db: db, timeModel: timeModel, clock: clock)
        self.intake = DayIntakeReader(db: db, timeModel: timeModel)
        self.limits = RingLimitsStore(db: db)
    }

    public func day(_ day: LogicalDay) throws -> NutritionRingDay {
        try self.day(day, eaten: intake.intake(on: day), today: targets.today())
    }

    /// Every one of `days`, which must be in order.
    public func days(_ days: [LogicalDay]) throws -> [LogicalDay: NutritionRingDay] {
        guard let first = days.first, let last = days.last else { return [:] }
        let eaten = try intake.intakes(from: first, through: last), today = try targets.today()
        return try Dictionary(uniqueKeysWithValues: days.map { day in
            (day, try self.day(day, eaten: eaten[day] ?? DayIntake(), today: today))
        })
    }

    private func day(_ day: LogicalDay, eaten: DayIntake, today: LogicalDay) throws -> NutritionRingDay {
        let limits = try limits.limits(on: day)
        func none(_ state: ActivityRingNutritionState) -> NutritionRingDay {
            NutritionRingDay(state: state, values: [], hasLimits: limits != nil)
        }
        guard eaten.hasEntries else { return none(.notLogged) }
        guard let aims = try targets.targets(on: day) else { return none(.dietProfileRequired) }
        guard let limits else { return none(.limitsRequired) }
        let isOver = day < today
        let values = TargetKind.allCases.compactMap { kind in
            aims[kind].map { target in
                let amount = eaten.amount(of: kind, netCarbs: aims.countsNetCarbs)
                return NutritionRingValue(kind: kind, target: target, eaten: amount,
                                          verdict: Self.verdict(amount, target, limits, dayIsOver: isOver))
            }
        }
        return NutritionRingDay(state: Self.worst(of: values.map(\.verdict)), values: values, hasLimits: true)
    }

    static func verdict(_ eaten: IntakeAmount, _ target: DayTarget, _ limits: RingLimits,
                        dayIsOver: Bool) -> NutritionRingValue.Verdict {
        let gap = eaten.least - target.value
        func classify(_ distance: Double) -> NutritionRingValue.Verdict {
            // Compared as amounts, not percentages: a target of 0 has no percentage.
            // The hair of slack keeps 110 of 100 inside a 10 percent limit.
            func within(_ percent: Double) -> Bool { distance <= target.value * percent / 100 + 1e-9 }
            return within(limits.hitPercent) ? .hit : within(limits.offPercent) ? .off : .mess
        }
        // At least this much was eaten, so too much is certain at any hour and
        // with any food missing its number, and so is a floor reached.
        if gap > 0, target.direction != .floor {
            let over = classify(gap)
            if over != .hit { return over }
        }
        if gap >= 0, target.direction == .floor { return .hit }
        // Anything else could still change: with the rest of the day, or with the number that is missing.
        guard dayIsOver else { return .stillOpen }
        // Fiber that is not known only lowers net carbs, so a limit they keep without it is kept.
        if target.direction == .cap, !eaten.canBeMore, classify(eaten.amount - target.value) == .hit { return .hit }
        guard eaten.isComplete else { return .notEnoughData }
        return target.direction == .cap || gap > 0 ? .hit : classify(-gap)
    }

    /// The worst value decides. One that cannot be judged is left out, unless
    /// that leaves nothing.
    static func worst(of verdicts: [NutritionRingValue.Verdict]) -> ActivityRingNutritionState {
        if verdicts.contains(.mess) { return .mess }
        if verdicts.contains(.off) { return .off }
        if verdicts.contains(.stillOpen) { return .stillOpen }
        return verdicts.contains(.hit) ? .hit : .notEnoughData
    }
}
