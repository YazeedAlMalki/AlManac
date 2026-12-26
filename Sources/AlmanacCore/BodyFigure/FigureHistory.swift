import Foundation

/// One size on the figure: a point, and a side when sides are shown.
public struct FigurePart: Hashable, Sendable {
    public let type: BodyMeasurementType
    public let side: BodyMeasurementSide?

    public init(_ type: BodyMeasurementType, _ side: BodyMeasurementSide? = nil) {
        self.type = type
        self.side = side
    }

    /// Every part, in the order the list shows them.
    public static func all(showSides: Bool) -> [FigurePart] {
        BodyMeasurementType.allCases.flatMap { type in
            showSides && type.supportsSides ? [FigurePart(type, .left), FigurePart(type, .right)] : [FigurePart(type)]
        }
    }
}

/// A size on a date, and where it comes from. An estimate is its own case, so
/// it cannot be shown as a measurement by accident.
public enum FigureValue: Hashable, Sendable {
    /// Measured on the date itself.
    case measured(Double, LogicalDay)
    /// The newest reading before the date, with its own day.
    case lastKnown(Double, LogicalDay)
    case estimated(Double)

    public var cm: Double {
        switch self {
        case .measured(let cm, _), .lastKnown(let cm, _), .estimated(let cm): return cm
        }
    }

    public var isEstimated: Bool {
        if case .estimated = self { return true }
        return false
    }
}

public enum FigureChange: Hashable, Sendable {
    case cm(Double)
    case notMeasuredOnBothDates
}

/// The sizes the figure has on a date, and what changed between two dates.
public struct FigureHistory {
    /// A part's size from the weight on a day; nil when it cannot be estimated.
    public typealias Estimate = (_ part: BodyMeasurementType, _ weightKg: Double, _ day: LogicalDay) throws -> Double?

    private let db: Database
    private let timeModel: TimeModel
    private let estimate: Estimate

    public init(db: Database, timeModel: TimeModel = TimeModel(timeZone: .current), estimate: @escaping Estimate) {
        self.db = db
        self.timeModel = timeModel
        self.estimate = estimate
    }

    /// The days worth stopping at: each day with a reading, then today.
    public func days(now: Date = Date()) throws -> [LogicalDay] {
        let today = timeModel.logicalDay(now)
        let measured = try store.entries(through: today).map { LogicalDay($0.logicalDay) }
        return Set(measured + [today]).sorted()
    }

    /// A part is missing only when it was not measured by then and cannot be
    /// estimated either.
    public func body(on day: LogicalDay, showSides: Bool) throws -> [FigurePart: FigureValue] {
        let readings = try store.entries(through: day)
        let weight = try weightKg(on: day)
        var body: [FigurePart: FigureValue] = [:]
        for part in FigurePart.all(showSides: showSides) {
            if let reading = reading(of: part, in: readings) {
                body[part] = reading.day == day ? .measured(reading.cm, day) : .lastKnown(reading.cm, reading.day)
            } else if let weight, let cm = try estimate(part.type, weight, day) {
                body[part] = .estimated(cm)
            }
        }
        return body
    }

    public func differences(from: LogicalDay, to: LogicalDay, showSides: Bool) throws -> [FigurePart: FigureChange] {
        let before = try body(on: from, showSides: showSides), after = try body(on: to, showSides: showSides)
        return Dictionary(uniqueKeysWithValues: FigurePart.all(showSides: showSides).map { part in
            guard let old = before[part], let new = after[part], !old.isEstimated, !new.isEstimated else {
                return (part, .notMeasuredOnBothDates)
            }
            return (part, .cm(new.cm - old.cm))
        })
    }

    private var store: BodyMeasurementStore { BodyMeasurementStore(db: db, timeModel: timeModel) }

    /// The newest reading for a part, from readings sorted oldest first.
    ///
    /// A side takes the newest of its own and the unsided readings; with only
    /// the other side measured, it takes that. Without sides, a part is the
    /// average of its two sides, dated by the older one so that it never looks
    /// more recent than it is.
    private func reading(of part: FigurePart, in readings: [BodyMeasurement]) -> (cm: Double, day: LogicalDay)? {
        let own = readings.filter { $0.measurementType == part.type }
        func newest(_ side: BodyMeasurementSide) -> BodyMeasurement? {
            own.last { $0.side == nil || $0.side == side } ?? own.last
        }
        if let side = part.side { return newest(side).map { ($0.valueCm, LogicalDay($0.logicalDay)) } }
        guard let left = newest(.left), let right = newest(.right) else { return nil }
        return ((left.valueCm + right.valueCm) / 2, LogicalDay(min(left.logicalDay, right.logicalDay)))
    }

    /// The newest weight by that day, or the earliest there is.
    private func weightKg(on day: LogicalDay) throws -> Double? {
        let weights = try BodyCompositionMeasurementStore(db: db)
            .records(forMetrics: ["weight"], from: "0000-01-01", to: "9999-12-31")
            .sorted { ($0.timestamp, $0.id) < ($1.timestamp, $1.id) }
        return (weights.last { $0.logicalDay <= day.value } ?? weights.first)?.value
    }
}
