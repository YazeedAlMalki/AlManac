import Foundation

/// What an exercise's page shows besides the catalogue row it opened with, read
/// once. The graphs, the figures and the entries are all worked out from
/// `points`, so changing the range or the equipment reads nothing.
public struct ExercisePage: Sendable, Equatable {
    /// Stored English names, by name. Empty when no source names any.
    public let alsoWorks: [String]
    /// The logged bouts, oldest first.
    public let points: [ExerciseProgressPoint]

    public init(db: Database, exerciseCatalogId: Int64) throws {
        alsoWorks = try ExerciseCatalogStore(db: db).alsoWorks(exerciseCatalogId: exerciseCatalogId)
        points = try ExerciseProgressStore(db: db).history(exerciseCatalogId: exerciseCatalogId)
    }
}

extension ExerciseCatalogStore {
    /// The muscles an exercise works besides its main one: those stored for it,
    /// or, where it has none, those of the first matched source that names any
    /// (free-exercise-db before wger, the library's own order). One source's
    /// list, not all of them added together, and nothing when none has one.
    public func alsoWorks(exerciseCatalogId: Int64) throws -> [String] {
        let main = tidied(try exercise(id: exerciseCatalogId)?.category)
        func others(_ muscles: [String]) -> [String] {
            Set(muscles.compactMap(tidied)).subtracting([main].compactMap { $0 }).sorted()
        }
        let stored = others(try db.query("""
        SELECT muscle FROM exerciseMuscle WHERE exerciseCatalogId = ? AND isPrimary = 0;
        """, [.integer(exerciseCatalogId)]).compactMap { $0.string("muscle") })
        guard stored.isEmpty else { return stored }

        struct Fields: Decodable { let secondaryMuscles: [String]? }
        for source in try sources(exerciseCatalogId: exerciseCatalogId) {
            let fields = try? JSONDecoder().decode(Fields.self, from: Data(source.fields.utf8))
            let named = others(fields?.secondaryMuscles ?? [])
            if !named.isEmpty { return named }
        }
        return []
    }
}

/// How far back an exercise's graphs go.
public enum ExerciseHistoryRange: String, Sendable, Hashable, CaseIterable {
    case threeMonths, year, all

    public var displayName: String {
        switch self {
        case .threeMonths: return localized("3 months")
        case .year: return localized("1 year")
        case .all: return localized("All")
        }
    }

    /// The first day shown, or nil for all of it.
    func firstDay(today: LogicalDay) -> LogicalDay? {
        let months: Int
        switch self {
        case .threeMonths: months = -3
        case .year: months = -12
        case .all: return nil
        }
        // Days are labels here, so any one zone gives the same answer.
        let utc = TimeZone(secondsFromGMT: 0)!
        let time = TimeModel(timeZone: utc, boundary: .midnight)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = utc
        return time.start(of: today)
            .flatMap { calendar.date(byAdding: .month, value: months, to: $0) }
            .map(time.logicalDay)
    }

    /// The range a page opens on: the shortest with two different days in it,
    /// which is what a line needs. An exercise last done a year ago would
    /// otherwise open on an empty graph.
    public static func opening(for points: [ExerciseProgressPoint], today: LogicalDay) -> ExerciseHistoryRange {
        allCases.first { range in
            let first = range.firstDay(today: today)?.value ?? ""
            return Set(points.lazy.map(\.date).filter { $0 >= first }).count > 1
        } ?? .all
    }
}

/// One of an exercise's two graphs, ready to draw.
public struct ExerciseGraph: Sendable, Equatable {
    /// The most points one line draws.
    static let pointLimit = 120

    public let series: [ProgressGraphSeries]
    /// How many entries of this range have this graph's measure, drawn or not.
    public let loggedCount: Int
    /// Some of them are not drawn.
    public var isThinned: Bool { series.reduce(0) { $0 + $1.points.count } < loggedCount }

    public init(of points: [ExerciseProgressPoint], graph: ProgressGraph, mode: EquipmentVariantDisplay,
                range: ExerciseHistoryRange, today: LogicalDay) {
        let first = range.firstDay(today: today)?.value ?? ""
        let full = EquipmentVariantGraph.series(from: points.filter { $0.date >= first }, mode: mode, graph: graph)
        loggedCount = full.reduce(0) { $0 + $1.points.count }
        series = full.map { ProgressGraphSeries(variant: $0.variant, points: Self.thinned($0.points)) }
    }

    /// The newest half of the limit as they are, then evenly spaced older ones,
    /// always with the first and the heaviest. Never an average: every dot is an
    /// entry that was logged.
    private static func thinned(_ points: [ProgressGraphPoint]) -> [ProgressGraphPoint] {
        guard points.count > pointLimit else { return points }
        let newest = pointLimit / 2
        let older = points.dropLast(newest)
        // One place is kept for the heaviest.
        let places = pointLimit - newest - 1
        var kept = Set((0..<places).map { $0 * (older.count - 1) / (places - 1) })
        if let heaviest = older.indices.max(by: { older[$0].value < older[$1].value }) { kept.insert(heaviest) }
        return kept.sorted().map { older[$0] } + points.suffix(newest)
    }
}
