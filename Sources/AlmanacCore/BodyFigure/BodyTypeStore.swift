import Foundation

/// The body types a person has chosen, and when. Only `choose` changes the type.
public struct BodyTypeStore: Sendable {
    struct Choice {
        let bodyType: BodyType
        let chosenAt: Date
        /// Body fat when it was chosen; nil when there was no reading yet.
        let baseline: Double?
    }

    let db: Database
    private let timeModel: TimeModel

    public init(db: Database, timeModel: TimeModel = TimeModel(timeZone: .current)) {
        self.db = db
        self.timeModel = timeModel
    }

    public func choose(_ type: BodyType, at date: Date) throws {
        let recent = try BodyFatReading.all(in: db, after: date.addingTimeInterval(-BodyTypeCheck.window), upTo: date)
        // An average needs as many readings here as it does when it is compared.
        let baseline = recent.count >= BodyTypeCheck.readingsForAnAverage
            ? recent.map(\.value).reduce(0, +) / Double(recent.count)
            : try BodyFatReading.all(in: db, after: .distantPast, upTo: date).last?.value
        try db.run("""
        INSERT INTO body_type_choice (chosen_at, logical_day, body_type, baseline_body_fat_pct) VALUES (?, ?, ?, ?);
        """, [.text(ISO8601DateFormatter().string(from: date)), .text(timeModel.logicalDay(date).value),
              .text(type.rawValue), baseline.map(SQLValue.real) ?? .null])
    }

    /// "Keep my type": the same type, compared from today's body fat on.
    /// Does nothing when no type was ever chosen.
    public func keepCurrent(at date: Date) throws {
        guard let current = try latest() else { return }
        try choose(current.bodyType, at: date)
    }

    /// The type in force on a day. Before the first choice it is the first one,
    /// so an earlier date can still be drawn. Nil when none was chosen.
    public func type(on day: LogicalDay) throws -> BodyType? {
        try db.query("""
        SELECT body_type FROM body_type_choice
        ORDER BY logical_day <= ? DESC,
                 CASE WHEN logical_day <= ? THEN chosen_at END DESC, CASE WHEN logical_day <= ? THEN id END DESC,
                 chosen_at, id LIMIT 1;
        """, [.text(day.value), .text(day.value), .text(day.value)])
            .first?.string("body_type").flatMap(BodyType.init(rawValue:))
    }

    func latest() throws -> Choice? {
        try db.query("SELECT * FROM body_type_choice ORDER BY chosen_at DESC, id DESC LIMIT 1;").first.flatMap { row in
            guard let type = row.string("body_type").flatMap(BodyType.init(rawValue:)),
                  let date = row.string("chosen_at").flatMap({ ISO8601DateFormatter().date(from: $0) }) else { return nil }
            return Choice(bodyType: type, chosenAt: date, baseline: row.double("baseline_body_fat_pct"))
        }
    }
}

struct BodyFatReading {
    let date: Date
    let value: Double

    /// Oldest first.
    static func all(in db: Database, after start: Date, upTo end: Date) throws -> [BodyFatReading] {
        try BodyCompositionMeasurementStore(db: db)
            .records(forMetrics: ["body_fat_pct"], from: "0000-01-01", to: "9999-12-31")
            .filter { $0.timestamp > start && $0.timestamp <= end }
            .sorted { ($0.timestamp, $0.id) < ($1.timestamp, $1.id) }
            .map { BodyFatReading(date: $0.timestamp, value: $0.value) }
    }
}
