/// One exercise's history as its page holds it, across re-reads.
public struct ExerciseHistory: Sendable, Equatable {
    /// The logged bouts, oldest first. Nil until a read has succeeded.
    public private(set) var points: [ExerciseProgressPoint]?
    /// The last read failed. `points` is then what was read before it, if any.
    public private(set) var readFailed = false

    public init() {}

    public mutating func read(_ load: () throws -> [ExerciseProgressPoint]) {
        do {
            points = try load()
            readFailed = false
        } catch {
            readFailed = true
        }
    }

    /// Sessions, not bouts: an exercise logged twice into one session was done
    /// once, as `ExerciseUsageStore` counts it.
    public var sessionCount: Int { Set((points ?? []).map(\.sessionId)).count }

    /// Nil when no entry has a load.
    public var heaviestLoadKg: Double? { points?.compactMap(\.actualLoadKg).max() }

    /// The session with the most work, its entries' sets × reps × load added up,
    /// and its day. Nil when no entry has all three: never zero.
    public var mostWork: (kilograms: Double, date: String)? {
        var sessions: [Int64: (kilograms: Double, date: String)] = [:]
        for point in points ?? [] {
            guard let load = point.actualLoadKg, let sets = point.actualSets,
                  let reps = point.actualReps else { continue }
            sessions[point.sessionId, default: (0, point.date)].kilograms += Double(sets) * Double(reps) * load
        }
        // The earlier of two that tie, so the day shown does not change by itself.
        return sessions.values.max { ($0.kilograms, $1.date) < ($1.kilograms, $0.date) }
    }
}
