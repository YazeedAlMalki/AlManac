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
}
