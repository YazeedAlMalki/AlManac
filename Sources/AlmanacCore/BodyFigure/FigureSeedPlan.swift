import Foundation

/// A launch argument that puts the body figure in a known state, for UI tests:
/// the circumference editor's date picker cannot be driven (see
/// `VitalsSeedPlan`), and the simulator's database is shared across runs.
///
/// The spec replaces, never adds, the same rule `ShiftSeedPlan` follows: every
/// circumference reading, manual weight and body figure answer goes first.
/// `-AlmanacSeedFigure new` leaves it there, with "Other" as the sex, so setup
/// asks for everything. `-AlmanacSeedFigure waist:-90:100,waist:0:90` plants
/// readings by day and size on a finished setup (male, 175 cm, 80 kg, average).
///
/// An ordinary launch carries no such argument and gets nil; that and the
/// `#if DEBUG` around the one call site keep this away from real readings.
public struct FigureSeedPlan: Sendable, Equatable {
    public static let launchArgument = "-AlmanacSeedFigure"

    struct Reading: Sendable, Equatable {
        let type: BodyMeasurementType
        let dayOffset: Int
        let cm: Double
    }

    /// Empty for `new`.
    let readings: [Reading]

    /// Anything not fully readable is no plan, rather than half of one.
    public init?(spec: String) {
        if spec == "new" {
            readings = []
            return
        }
        var parsed: [Reading] = []
        for entry in spec.split(separator: ",", omittingEmptySubsequences: false) {
            let parts = entry.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
            guard parts.count == 3, let type = BodyMeasurementType(rawValue: parts[0]), let offset = Int(parts[1]),
                  let cm = Double(parts[2]), cm.isFinite, cm > 0 else { return nil }
            parsed.append(Reading(type: type, dayOffset: offset, cm: cm))
        }
        readings = parsed
    }

    public static func fromLaunchArguments(_ arguments: [String]) -> FigureSeedPlan? {
        guard let index = arguments.firstIndex(of: launchArgument), arguments.indices.contains(index + 1) else { return nil }
        return FigureSeedPlan(spec: arguments[index + 1])
    }

    public func apply(into db: Database, now: Date, timeModel: TimeModel) throws {
        for table in ["body_measurement", "body_measurement_added", "body_type_choice", "body_figure_settings"] {
            try db.run("DELETE FROM \(table);")
        }
        try db.run("DELETE FROM body_composition_measurement WHERE metric = 'weight' AND source = 'manual';")
        let profile = ProfileStore(db: db)
        try profile.updateBodyMeasurementTrackSides(false)
        try profile.updateBiologicalSex(readings.isEmpty ? "other" : "male")
        try profile.updateHeight(readings.isEmpty ? nil : 175)
        guard let first = readings.map(\.dayOffset).min() else { return }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeModel.timeZone
        func date(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: now) ?? now }
        try BodyCompositionMeasurementStore(db: db).log(
            BodyCompositionMeasurementDraft(metric: "weight", value: 80, unit: "kg", timestamp: date(first), source: "manual"),
            logicalDay: timeModel.logicalDay(date(first)).value)
        try BodyTypeStore(db: db, timeModel: timeModel).choose(.average, at: date(first))
        let store = BodyMeasurementStore(db: db, timeModel: timeModel)
        for reading in readings {
            try store.log(BodyMeasurementDraft(measuredAt: date(reading.dayOffset), measurementType: reading.type,
                                               valueCm: reading.cm), allowUnusualValue: true)
        }
        try BodyFigureStore(db: db, timeModel: timeModel).finishSetup(at: now)
    }
}
