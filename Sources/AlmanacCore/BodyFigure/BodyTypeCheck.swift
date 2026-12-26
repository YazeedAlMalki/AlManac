import Foundation

/// Whether body fat has moved enough since the type was chosen to ask about it.
/// It only asks: nothing here changes the type.
public struct BodyTypeCheck: Sendable {
    public enum Result: Sendable, Equatable {
        case nothing, askForAnotherReading, askForNewType
    }

    static let window: TimeInterval = 28 * 86_400
    static let readingsForAnAverage = 3
    /// Percentage points. The small allowance is for sums of decimals.
    static let change = 5.0 - 1e-9

    let db: Database
    private let timeModel: TimeModel

    public init(db: Database, timeModel: TimeModel = TimeModel(timeZone: .current)) {
        self.db = db
        self.timeModel = timeModel
    }

    public func evaluate(now: Date) throws -> Result {
        guard let choice = try BodyTypeStore(db: db, timeModel: timeModel).latest() else { return .nothing }
        var later = try BodyFatReading.all(in: db, after: choice.chosenAt, upTo: now)
        let baseline: Double
        if let known = choice.baseline {
            baseline = known
        } else {
            guard !later.isEmpty else { return .nothing }
            baseline = later.removeFirst().value
        }
        let changes = later.filter { $0.date > now.addingTimeInterval(-Self.window) }.map { $0.value - baseline }
        guard let latest = changes.last else { return .nothing }

        if abs(latest) >= Self.change, let previous = changes.dropLast().last,
           abs(previous) >= Self.change, (previous > 0) == (latest > 0) {
            return .askForNewType
        }
        if changes.count >= Self.readingsForAnAverage, abs(mean(changes)) >= Self.change,
           !oneReadingDecides(changes) {
            return .askForNewType
        }
        // A dramatic reading followed by an ordinary one was a slip, and is over.
        return abs(latest) >= Self.change ? .askForAnotherReading : .nothing
    }

    /// True when one reading, itself far from the others, is what makes the
    /// average large: one typing slip, not a lasting change.
    private func oneReadingDecides(_ changes: [Double]) -> Bool {
        changes.indices.contains { index in
            var others = changes
            let one = others.remove(at: index)
            return abs(mean(others)) < Self.change && abs(one - mean(others)) >= Self.change
        }
    }

    private func mean(_ values: [Double]) -> Double { values.reduce(0, +) / Double(values.count) }
}
