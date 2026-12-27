import Foundation

public enum ActivityRingBinaryState: String, Sendable, Hashable {
    case complete
    case incomplete
}

/// Hit, off and mess are the BRD's words. `NutritionRingReader` decides which.
public enum ActivityRingNutritionState: String, Sendable, Hashable {
    case hit
    case off
    case mess
    case notLogged
    /// The day is not over and nothing is past its limit yet.
    case stillOpen
    /// Logged and past, but no value has every number it needs.
    case notEnoughData
    /// No goal, so nothing to judge against.
    case dietProfileRequired
    /// There are targets, but the person has not set the ring's limits.
    case limitsRequired
}

public enum ActivityRingDigestionState: String, Sendable, Hashable {
    case disabled
    case fillRuleUnavailable
}

public struct ActivityRingDay: Sendable, Hashable, Identifiable {
    public let day: LogicalDay
    public let hydrationTotalMilliliters: Milliliters
    public let hydrationTargetMilliliters: Milliliters
    public let hydration: ActivityRingBinaryState
    public let training: ActivityRingBinaryState
    public let nutrition: ActivityRingNutritionState
    /// Each value behind `nutrition`. Empty when the day was not judged.
    public let nutritionValues: [NutritionRingValue]
    /// False until the person sets the ring's limits. There is no Nutrition ring
    /// then, and a golden day does not wait for one (owner, 2026-12-27).
    public let hasNutritionLimits: Bool
    public let digestion: ActivityRingDigestionState

    public var id: String { day.value }
    public var dayNumber: Int { Int(day.value.suffix(2)) ?? 0 }
    public var isGolden: Bool {
        hydration == .complete
            && training == .complete
            && (nutrition == .hit || !hasNutritionLimits)
            && digestion != .fillRuleUnavailable
    }

    public init(day: LogicalDay, hydrationTotalMilliliters: Milliliters,
                hydrationTargetMilliliters: Milliliters, hydration: ActivityRingBinaryState,
                training: ActivityRingBinaryState, nutrition: ActivityRingNutritionState,
                nutritionValues: [NutritionRingValue] = [], hasNutritionLimits: Bool = true,
                digestion: ActivityRingDigestionState) {
        self.day = day
        self.hydrationTotalMilliliters = hydrationTotalMilliliters
        self.hydrationTargetMilliliters = hydrationTargetMilliliters
        self.hydration = hydration
        self.training = training
        self.nutrition = nutrition
        self.nutritionValues = nutritionValues
        self.hasNutritionLimits = hasNutritionLimits
        self.digestion = digestion
    }
}

public struct ActivityRingMonth: Sendable, Hashable {
    public let id: String
    public let days: [ActivityRingDay]

    public init(id: String, days: [ActivityRingDay]) {
        self.id = id
        self.days = days
    }

    public func day(on logicalDay: String) -> ActivityRingDay? {
        day(on: LogicalDay(logicalDay))
    }

    public func day(on logicalDay: LogicalDay) -> ActivityRingDay? {
        days.first { $0.day == logicalDay }
    }
}

/// Computes one local calendar month of Activity Rings from the existing
/// module stores. The Digestion fill rule remains an explicit unavailable state
/// until its product rule exists.
public struct ActivityRingCalendar: Sendable {
    private let db: Database
    private let timeModel: TimeModel
    private let nutrition: NutritionRingReader

    public init(db: Database, timeModel: TimeModel, clock: any Clock = SystemClock()) {
        self.db = db
        self.timeModel = timeModel
        self.nutrition = NutritionRingReader(db: db, timeModel: timeModel, clock: clock)
    }

    public func month(containing date: Date) throws -> ActivityRingMonth {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeModel.timeZone
        guard let interval = calendar.dateInterval(of: .month, for: date),
              let dayRange = calendar.range(of: .day, in: .month, for: date)
        else { return ActivityRingMonth(id: "", days: []) }

        let dates = dayRange.compactMap { day in
            calendar.date(byAdding: .day, value: day - 1, to: interval.start)
        }
        let logicalDays = dates.map { date in
            let parts = calendar.dateComponents([.year, .month, .day], from: date)
            return LogicalDay(String(format: "%04d-%02d-%02d",
                                     parts.year ?? 0, parts.month ?? 0, parts.day ?? 0))
        }
        guard let first = logicalDays.first, let last = logicalDays.last,
              let firstBounds = timeModel.bounds(of: first),
              let afterLast = timeModel.day(after: last),
              let lastBounds = timeModel.bounds(of: afterLast)
        else { return ActivityRingMonth(id: "", days: []) }

        // Days before the first snapshot use the current explicit fallback;
        // later days carry the most recent goal forward.
        let fallbackTarget = Milliliters(try HydrationSettingsStore(db: db).fetch()?.dailyGoalMilliliters ?? 2_000)
        let snapshots = try HydrationGoalSnapshotStore(db: db).snapshots(from: first, to: afterLast)
        let snapshotByDay = Dictionary(uniqueKeysWithValues: snapshots.map { ($0.effectiveDay.value, $0.dailyGoal) })
        var carriedTarget = fallbackTarget
        var targets: [String: Milliliters] = [:]
        for day in logicalDays {
            if let snapshot = snapshotByDay[day.value] { carriedTarget = snapshot }
            targets[day.value] = carriedTarget
        }
        let queryBounds = DateRange(start: firstBounds.start, end: lastBounds.end).utcTextBounds
        var totals = Dictionary(uniqueKeysWithValues: logicalDays.map { ($0.value, 0.0) })
        for entry in try HydrationStore(db: db).logs(from: queryBounds.start, to: queryBounds.end) {
            guard let instant = entry.loggedAt.span?.start else { continue }
            let day = timeModel.logicalDay(instant).value
            guard totals[day] != nil else { continue }
            totals[day, default: 0] += entry.amount.value
        }

        let digestionEnabled = try Self.digestionRingInV1
            && ActivityRingSettingsStore(db: db).isDigestionEnabled()
        let parts = calendar.dateComponents([.year, .month], from: interval.start)
        let monthID = String(format: "%04d-%02d", parts.year ?? 0, parts.month ?? 0)
        // A drink with calories is food here too, so the ring never says "No
        // nutrition logged" beneath a row that reads "450 kcal".
        let judged = try nutrition.days(logicalDays)
        let days = try logicalDays.map { day in
            let total = Milliliters(totals[day.value, default: 0])
            let target = targets[day.value, default: fallbackTarget]
            return ActivityRingDay(
                day: day,
                hydrationTotalMilliliters: total,
                hydrationTargetMilliliters: target,
                hydration: total >= target ? .complete : .incomplete,
                training: try WorkoutSessionStore(db: db).sessions(date: day.value).isEmpty
                    ? .incomplete : .complete,
                nutrition: judged[day]?.state ?? .notLogged,
                nutritionValues: judged[day]?.values ?? [],
                hasNutritionLimits: judged[day]?.hasLimits ?? false,
                digestion: digestionEnabled ? .fillRuleUnavailable : .disabled
            )
        }
        return ActivityRingMonth(id: monthID, days: days)
    }
}

extension ActivityRingCalendar {
    /// The owner's G2 answer (2026-10-16): the digestion ring is not in v1.
    /// BRD §6.16 leaves its fill rule undecided and there is no universal daily
    /// target, so the ring is off whatever the stored setting says. The setting
    /// and its column are kept, so turning the ring back on later is this flag
    /// and the Settings switch, not a migration.
    public static let digestionRingInV1 = false
}

/// The singleton display preference for optional rings. It is persisted so
/// backup/restore and the Settings screen share the same source of truth.
public struct ActivityRingSettingsStore: Sendable {
    private let db: Database

    public init(db: Database) {
        self.db = db
    }

    public func isDigestionEnabled() throws -> Bool {
        guard let value = try db.query(
            "SELECT digestion_enabled FROM activity_ring_settings WHERE id = 'local';"
        ).first?.int("digestion_enabled") else { return false }
        return value != 0
    }

    public func setDigestionEnabled(_ enabled: Bool) throws {
        try db.run("""
        INSERT INTO activity_ring_settings (id, digestion_enabled, updated_at)
        VALUES ('local', ?, ?)
        ON CONFLICT(id) DO UPDATE SET
            digestion_enabled = excluded.digestion_enabled,
            updated_at = excluded.updated_at;
        """, [
            .integer(enabled ? 1 : 0),
            .text(ISO8601DateFormatter().string(from: Date()))
        ])
    }
}
