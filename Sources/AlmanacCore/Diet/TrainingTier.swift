import Foundation

/// How demanding a day's training is, for a diet whose carbohydrate follows it.
public enum TrainingTier: Int, Sendable, Hashable, CaseIterable, Comparable {
    case light, moderate, high, veryHigh

    public static func < (a: TrainingTier, b: TrainingTier) -> Bool { a.rawValue < b.rawValue }

    /// The middle of the range Thomas, Erdman & Burke (2016) give for each
    /// level: 3–5, 5–7, 6–10 and 8–12 g/kg a day.
    public var carbsPerKilogram: Double {
        switch self {
        case .light: return 4
        case .moderate: return 6
        case .high: return 8
        case .veryHigh: return 10
        }
    }

    public var title: String {
        switch self {
        case .light: return localized("Rest or light day")
        case .moderate: return localized("Moderate day")
        case .high: return localized("Hard day")
        case .veryHigh: return localized("Very hard day")
        }
    }

    /// The day's level from every session's minutes and effort.
    ///
    /// Load is minutes × effort, added up over the day. At effort 5 the limits
    /// are the diet's own time limits (45 min, 90 min, 4 h). Effort moves a day
    /// at most one level from what its minutes alone give, so ten easy hours are
    /// not a rest day and a hard half hour is not an ultramarathon. A session
    /// with no effort counts as 5.
    ///
    /// Claude's proposal, not confirmed by the owner (`CONTEXT.md`, 2026-12-27).
    public static func of(_ sessions: [(minutes: Int, effort: Int?)]) -> TrainingTier {
        let minutes = sessions.reduce(0) { $0 + max(0, $1.minutes) }
        let load = sessions.reduce(0) { $0 + max(0, $1.minutes) * min(max($1.effort ?? 5, 1), 10) }
        let byMinutes = level(minutes * 5), byLoad = level(load)
        let allowed = max(byMinutes.rawValue - 1, 0)...min(byMinutes.rawValue + 1, 3)
        return TrainingTier(rawValue: min(max(byLoad.rawValue, allowed.lowerBound), allowed.upperBound)) ?? byMinutes
    }

    private static func level(_ load: Int) -> TrainingTier {
        switch load {
        case ..<225: return .light
        case ..<450: return .moderate
        case ..<1_200: return .high
        default: return .veryHigh
        }
    }
}

/// What someone means to do on a day, before they have done it.
public struct PlannedTraining: Sendable, Hashable {
    public let minutes: Int
    public let effort: Int?

    public init(minutes: Int, effort: Int? = nil) {
        self.minutes = minutes
        self.effort = effort
    }
}

public struct PlannedTrainingStore: Sendable {
    private let db: Database

    public init(db: Database) { self.db = db }

    public func plan(on day: LogicalDay) throws -> PlannedTraining? {
        try db.query("SELECT minutes, effort FROM planned_training WHERE logical_day = ?;", [.text(day.value)])
            .first.flatMap { row in
                row.int("minutes").map { PlannedTraining(minutes: Int($0), effort: row.int("effort").map(Int.init)) }
            }
    }

    /// Nil takes the plan away.
    public func save(_ plan: PlannedTraining?, on day: LogicalDay) throws {
        guard let plan else {
            try db.run("DELETE FROM planned_training WHERE logical_day = ?;", [.text(day.value)])
            return
        }
        try db.run("""
        INSERT INTO planned_training (logical_day, minutes, effort, updated_at) VALUES (?, ?, ?, ?)
        ON CONFLICT(logical_day) DO UPDATE SET
            minutes = excluded.minutes, effort = excluded.effort, updated_at = excluded.updated_at;
        """, [.text(day.value), .integer(Int64(plan.minutes)), plan.effort.map { .integer(Int64($0)) } ?? .null,
              .text(ISO8601DateFormatter().string(from: Date()))])
    }
}
