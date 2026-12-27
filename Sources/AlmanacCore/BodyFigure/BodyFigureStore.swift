import Foundation

/// What the body figure needs to know about a person beyond their readings:
/// whether it can be drawn yet, which shape to use, and how to show it.
public struct BodyFigureStore: Sendable {
    /// What is still missing before a figure can be drawn, in asking order.
    public enum Need: CaseIterable, Sendable { case shape, height, weight, bodyType }

    private let db: Database
    private let timeModel: TimeModel

    public init(db: Database, timeModel: TimeModel = TimeModel(timeZone: .current)) {
        self.db = db
        self.timeModel = timeModel
    }

    public func needs() throws -> [Need] {
        let profile = try ProfileStore(db: db).profile()
        return try Need.allCases.filter { need in
            switch need {
            case .shape: return try shape() == nil
            case .height: return (profile.heightCm ?? 0) <= 0
            case .weight: return try BodyCompositionMeasurementStore(db: db).latestValue(for: "weight") == nil
            case .bodyType: return try BodyTypeStore(db: db, timeModel: timeModel).latest() == nil
            }
        }
    }

    /// Setup was finished and nothing it asked for has gone missing since.
    public func isSetUp() throws -> Bool {
        try setting("setup_completed_at") != .null && needs().isEmpty
    }

    public func finishSetup(at date: Date) throws {
        try save("setup_completed_at", .text(ISO8601DateFormatter().string(from: date)))
    }

    /// The answers setup collected. An answer it did not ask for stays nil.
    public struct SetupAnswers: Sendable {
        public struct Reading: Sendable {
            public let part: FigurePart
            public let cm: Double

            public init(part: FigurePart, cm: Double) {
                self.part = part
                self.cm = cm
            }
        }

        public var shape: BiologicalSex?
        public var heightCm: Double?
        public var weightKg: Double?
        public var bodyType: BodyType?
        public var readings: [Reading]

        public init(shape: BiologicalSex? = nil, heightCm: Double? = nil, weightKg: Double? = nil,
                    bodyType: BodyType? = nil, readings: [Reading] = []) {
            self.shape = shape
            self.heightCm = heightCm
            self.weightKg = weightKg
            self.bodyType = bodyType
            self.readings = readings
        }
    }

    /// Saves every answer and marks setup finished, or saves nothing at all.
    public func completeSetup(_ answers: SetupAnswers, at date: Date) throws {
        try db.transaction {
            if let shape = answers.shape { try pickShape(shape) }
            if let heightCm = answers.heightCm { try ProfileStore(db: db).updateHeight(heightCm) }
            if let weightKg = answers.weightKg {
                try BodyCompositionMeasurementStore(db: db).log(
                    BodyCompositionMeasurementDraft(metric: "weight", value: weightKg, unit: "kg", timestamp: date, source: "manual"),
                    logicalDay: timeModel.logicalDay(date).value)
            }
            if let bodyType = answers.bodyType { try BodyTypeStore(db: db, timeModel: timeModel).choose(bodyType, at: date) }
            let measurements = BodyMeasurementStore(db: db, timeModel: timeModel)
            for reading in answers.readings {
                try measurements.logFromFigure(
                    BodyMeasurementDraft(measuredAt: date, measurementType: reading.part.type, side: reading.part.side, valueCm: reading.cm),
                    allowUnusualValue: true)
            }
            try finishSetup(at: date)
        }
    }

    /// Male or female: the profile's sex, or for anyone else the shape they
    /// picked for the figure. Nil until one of the two is known.
    public func shape() throws -> BiologicalSex? {
        let sex = BiologicalSex.parse(try ProfileStore(db: db).profile().biologicalSex)
        if sex == .male || sex == .female { return sex }
        guard case .text(let picked) = try setting("figure_sex") else { return nil }
        return BiologicalSex(rawValue: picked)
    }

    /// Only for the figure; the profile keeps what the person put there.
    public func pickShape(_ shape: BiologicalSex) throws {
        try save("figure_sex", .text(shape.rawValue))
    }

    public func showsSides() throws -> Bool { try setting("show_sides") == .integer(1) }

    public func setShowsSides(_ shows: Bool) throws { try save("show_sides", .integer(shows ? 1 : 0)) }

    /// The person's sizes on any date, with the parts they never measured
    /// estimated from their shape, height, body type and weight on that date.
    public func history() throws -> FigureHistory {
        let shape = try shape(), height = try ProfileStore(db: db).profile().heightCm
        let types = BodyTypeStore(db: db, timeModel: timeModel)
        return FigureHistory(db: db, timeModel: timeModel) { part, weightKg, day in
            guard let shape, let type = try types.type(on: day) else { return nil }
            return FigureEstimator.estimate(part, sex: shape, heightCm: height, weightKg: weightKg, bodyType: type)
        }
    }

    private func setting(_ column: String) throws -> SQLValue {
        try db.query("SELECT \(column) AS value FROM body_figure_settings WHERE id = 1;").first?["value"] ?? .null
    }

    private func save(_ column: String, _ value: SQLValue) throws {
        try db.run("""
        INSERT INTO body_figure_settings (id, \(column)) VALUES (1, ?)
        ON CONFLICT(id) DO UPDATE SET \(column) = excluded.\(column);
        """, [value])
    }
}
