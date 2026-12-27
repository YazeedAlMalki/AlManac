import Foundation

public enum BodyMeasurementType: String, CaseIterable, Sendable, Codable {
    case waist, chest, hips, neck, arm, thigh, calf, shoulders, forearm

    public var supportsSides: Bool { self == .arm || self == .thigh || self == .forearm }

    /// The point's name as shown. Never stored: rows keep `rawValue`.
    public var title: String {
        switch self {
        case .waist: return localized("Waist")
        case .chest: return localized("Chest")
        case .hips: return localized("Hips")
        case .neck: return localized("Neck")
        case .arm: return localized("Arm")
        case .thigh: return localized("Thigh")
        case .calf: return localized("Calf")
        case .shoulders: return localized("Shoulders")
        case .forearm: return localized("Forearm")
        }
    }

    /// Migration 072 added two points, in a table of their own.
    var table: String {
        self == .shoulders || self == .forearm ? "body_measurement_added" : "body_measurement"
    }

    /// Draft M8 defaults, awaiting owner confirmation (OI-5). Warning only.
    public var plausibleRange: ClosedRange<Double> {
        switch self {
        case .waist: return 40...200
        case .chest, .hips: return 50...200
        case .neck, .calf: return 20...60
        case .arm: return 15...70
        case .thigh: return 25...100
        case .shoulders: return 70...200
        case .forearm: return 15...50
        }
    }
}

public enum BodyMeasurementSide: String, CaseIterable, Sendable, Codable {
    case left, right
}

public enum BodyMeasurementSource: String, Sendable, Codable {
    case manual, healthkit
}

public struct BodyMeasurementDraft: Sendable {
    public var measuredAt: Date
    public var measurementType: BodyMeasurementType
    public var side: BodyMeasurementSide?
    public var valueCm: Double
    public var note: String?

    public init(measuredAt: Date, measurementType: BodyMeasurementType,
                side: BodyMeasurementSide? = nil, valueCm: Double, note: String? = nil) {
        self.measuredAt = measuredAt
        self.measurementType = measurementType
        self.side = side
        self.valueCm = valueCm
        self.note = note
    }
}

public struct BodyMeasurement: Sendable, Identifiable, Hashable {
    public let id: Int64
    public let measuredAt: Date
    public let logicalDay: String
    public let measurementType: BodyMeasurementType
    public let side: BodyMeasurementSide?
    public let valueCm: Double
    public let source: BodyMeasurementSource
    public let sourceIdentifier: String?
    public let note: String?
    public let isEdited: Bool
}

public enum BodyMeasurementError: Error, LocalizedError {
    case invalidValue, invalidSide, unusuallySized, notManual

    public var errorDescription: String? {
        switch self {
        case .invalidValue: return localized("Enter a finite, positive circumference in cm.")
        case .invalidSide: return localized("Choose a side for arm, forearm or thigh when side tracking is on; otherwise leave it unset.")
        case .unusuallySized: return localized("That looks unusually low or high. Save anyway?")
        case .notManual: return localized("Only manual measurements can be corrected here.")
        }
    }
}

/// DrinkEntryStore's draft/log/entry/day-query shape, with day assignment owned by TimeModel.
public struct BodyMeasurementStore: Sendable {
    let db: Database
    private let timeModel: TimeModel

    public init(db: Database, timeModel: TimeModel = TimeModel(timeZone: .current)) {
        self.db = db
        self.timeModel = timeModel
    }

    @discardableResult
    public func log(_ draft: BodyMeasurementDraft, allowUnusualValue: Bool = false) throws -> Int64 {
        try validateValue(draft.valueCm, type: draft.measurementType, allowUnusualValue: allowUnusualValue)
        let trackSides = try ProfileStore(db: db).profile().bodyMeasurementTrackSides
        let needsSide = draft.measurementType.supportsSides && trackSides
        guard needsSide == (draft.side != nil) else { throw BodyMeasurementError.invalidSide }
        return try db.transaction {
            try db.run("""
            INSERT INTO \(draft.measurementType.table)
                (measured_at, logical_day, measurement_type, side, value_cm, source, note)
            VALUES (?, ?, ?, ?, ?, 'manual', ?);
            """, [.text(ISO8601DateFormatter().string(from: draft.measuredAt)),
                  .text(timeModel.logicalDay(draft.measuredAt).value), .text(draft.measurementType.rawValue),
                  draft.side.map { .text($0.rawValue) } ?? .null, .real(draft.valueCm),
                  draft.note.map(SQLValue.text) ?? .null])
            return try db.query("SELECT last_insert_rowid() AS id;").first!.int("id")!
        }
    }

    /// Logging from the body figure. A second manual reading of the same point
    /// and side on one logical day corrects the first; anything else is a new
    /// row. The correction keeps the first reading's instant, and its note
    /// unless a new one is given. An Apple Health row is never touched, and when
    /// it is the day's latest there is nothing to correct: an older reading,
    /// corrected, would stay behind it and the figure would not change. The same
    /// goes for a later reading of the same point taken with side tracking
    /// switched the other way: the figure uses that one for this side too.
    @discardableResult
    public func logFromFigure(_ draft: BodyMeasurementDraft, allowUnusualValue: Bool = false) throws -> Int64 {
        let latest = try entries(for: timeModel.logicalDay(draft.measuredAt).value).last {
            $0.measurementType == draft.measurementType
                && (draft.side == nil || $0.side == nil || $0.side == draft.side)
        }
        guard let sameReading = latest, sameReading.side == draft.side, sameReading.source == .manual else { return try log(draft, allowUnusualValue: allowUnusualValue) }
        try edit(id: sameReading.id, valueCm: draft.valueCm, note: draft.note ?? sameReading.note,
                 allowUnusualValue: allowUnusualValue)
        return sameReading.id
    }

    /// Corrections retain the original point, side and instant, including sides saved before toggle-off.
    public func edit(id: Int64, valueCm: Double, note: String?, allowUnusualValue: Bool = false) throws {
        guard let entry = try entry(id: id), entry.source == .manual else { throw BodyMeasurementError.notManual }
        try validateValue(valueCm, type: entry.measurementType, allowUnusualValue: allowUnusualValue)
        try db.run("UPDATE \(entry.measurementType.table) SET value_cm = ?, note = ?, is_edited = 1 WHERE id = ?;",
                   [.real(valueCm), note.map(SQLValue.text) ?? .null, .integer(id)])
    }

    public func delete(id: Int64) throws {
        guard let entry = try entry(id: id), entry.source == .manual else { throw BodyMeasurementError.notManual }
        try db.run("DELETE FROM \(entry.measurementType.table) WHERE id = ?;", [.integer(id)])
    }

    public func entry(id: Int64) throws -> BodyMeasurement? {
        try db.query("SELECT * FROM \(Self.all) WHERE id = ?;", [.integer(id)]).first.flatMap(rowToEntry)
    }

    public func entries(for logicalDay: String) throws -> [BodyMeasurement] {
        try db.query("SELECT * FROM \(Self.all) WHERE logical_day = ? ORDER BY measured_at, id;",
                     [.text(logicalDay)]).compactMap(rowToEntry)
    }

    /// The day of the newest reading.
    func lastDay() throws -> LogicalDay? {
        try db.query("SELECT max(logical_day) AS day FROM \(Self.all);").first?.string("day").map(LogicalDay.init)
    }

    /// Every reading up to and including a day, oldest first.
    func entries(through day: LogicalDay) throws -> [BodyMeasurement] {
        try db.query("SELECT * FROM \(Self.all) WHERE logical_day <= ? ORDER BY logical_day, measured_at, id;",
                     [.text(day.value)]).compactMap(rowToEntry)
    }

    public func entries(from: Date, to: Date) throws -> [BodyMeasurement] {
        let iso = ISO8601DateFormatter()
        return try db.query("""
            SELECT * FROM \(Self.all) WHERE measured_at >= ? AND measured_at < ? ORDER BY measured_at, id;
            """, [.text(iso.string(from: from)), .text(iso.string(from: to))]).compactMap(rowToEntry)
    }

    public func recentEntries(limit: Int = 100) throws -> [BodyMeasurement] {
        try db.query("SELECT * FROM \(Self.all) ORDER BY measured_at DESC, id DESC LIMIT ?;",
                     [.integer(Int64(max(0, limit)))]).compactMap(rowToEntry)
    }

    /// Both tables as one. Ids never overlap, so they still name one reading.
    private static let all = """
        (SELECT id, measured_at, logical_day, measurement_type, side, value_cm, source,
                source_identifier, note, is_edited FROM body_measurement
         UNION ALL
         SELECT id, measured_at, logical_day, measurement_type, side, value_cm, source,
                source_identifier, note, is_edited FROM body_measurement_added)
        """

    private func validateValue(_ value: Double, type: BodyMeasurementType, allowUnusualValue: Bool) throws {
        guard value.isFinite, value > 0 else { throw BodyMeasurementError.invalidValue }
        guard allowUnusualValue || type.plausibleRange.contains(value) else { throw BodyMeasurementError.unusuallySized }
    }

    private func rowToEntry(_ row: Row) -> BodyMeasurement? {
        guard let id = row.int("id"),
              let measuredAt = row.string("measured_at").flatMap({ ISO8601DateFormatter().date(from: $0) }),
              let day = row.string("logical_day"),
              let type = row.string("measurement_type").flatMap(BodyMeasurementType.init(rawValue:)),
              let source = row.string("source").flatMap(BodyMeasurementSource.init(rawValue:)),
              let value = row.double("value_cm") else { return nil }
        return BodyMeasurement(id: id, measuredAt: measuredAt, logicalDay: day, measurementType: type,
                               side: row.string("side").flatMap(BodyMeasurementSide.init(rawValue:)),
                               valueCm: value, source: source, sourceIdentifier: row.string("source_identifier"),
                               note: row.string("note"), isEdited: row.int("is_edited") == 1)
    }
}
