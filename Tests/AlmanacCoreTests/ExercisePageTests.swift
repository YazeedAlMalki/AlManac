import CSQLite
import Foundation
import Testing
@testable import AlmanacCore
#if canImport(ImageIO)
import ImageIO
#endif

/// The exercise page (Part B of the 2026-12-31 plan): one read, and everything
/// on the page worked out from it.
@Suite("Exercise page")
struct ExercisePageTests {
    let db = try! TestDatabase()
    private var catalog: ExerciseCatalogStore { ExerciseCatalogStore(db: db) }

    // MARK: - Fixtures

    private func makeExercise(_ id: String = "curl", category: String? = "Biceps") throws -> Int64 {
        try catalog.insert(ExerciseCatalogDraft(
            sourceId: "workout-guide", exerciseId: id, name: "Preacher Curl", category: category,
            equipment: "Barbell", prescriptionType: "reps_load", licenseGroup: "cc_by_sa_4"))
    }

    private func session(on date: String) throws -> Int64 {
        try WorkoutSessionStore(db: db).log(WorkoutSessionDraft(date: date))
    }

    @discardableResult
    private func log(_ exercise: Int64, in session: Int64, loadKg: Double? = 20, sets: Int? = 3,
                     reps: Int? = 10, variant: String? = nil, skipped: Bool = false) throws -> Int64 {
        try WorkoutBoutStore(db: db).log(WorkoutBoutDraft(
            sessionId: session, exerciseCatalogId: exercise, prescriptionType: "reps_load",
            actualSets: sets, actualReps: reps, actualLoadKg: loadKg, equipmentVariant: variant,
            wasSkippedForSession: skipped))
    }

    private func addSource(_ sourceId: String, to exercise: Int64, secondary: [String]?) throws {
        let muscles = secondary.map { #","secondaryMuscles":["# + $0.map { "\"\($0)\"" }.joined(separator: ",") + "]" } ?? ""
        try db.run("""
        INSERT INTO exerciseSource (exerciseCatalogId, sourceId, sourceExerciseId, licenseGroup, fields, createdAt)
        VALUES (?, ?, 'x', 'unlicense', ?, '2026-12-31T00:00:00Z');
        """, [.integer(exercise), .text(sourceId), .text(#"{"name":"Curl","primaryMuscle":"Biceps"\#(muscles)}"#)])
    }

    /// `count` days from 1 January 2024, one bout each.
    private func points(_ count: Int, loadKg: (Int) -> Double) -> [ExerciseProgressPoint] {
        let time = TimeModel(timeZone: TimeZone(identifier: "UTC")!, boundary: .midnight)
        let first = time.start(of: LogicalDay("2024-01-01"))!
        return (0..<count).map { day in
            point(bout: Int64(day), date: time.logicalDay(first.addingTimeInterval(Double(day) * 86_400)).value,
                  loadKg: loadKg(day))
        }
    }

    private func point(bout: Int64, session: Int64? = nil, date: String, loadKg: Double? = 20,
                       sets: Int? = 3, reps: Int? = 10) -> ExerciseProgressPoint {
        ExerciseProgressPoint(sessionId: session ?? bout, date: date, boutId: bout,
                              prescriptionType: "reps_load", actualSets: sets, actualReps: reps,
                              actualLoadKg: loadKg, actualDurationSeconds: nil, actualDistanceMeters: nil,
                              actualRounds: nil, prescribedReps: nil)
    }

    private func history(_ points: [ExerciseProgressPoint]) -> ExerciseHistory {
        var history = ExerciseHistory()
        history.read { points }
        return history
    }

    // MARK: - One read

    @Test("The page reads the logged bouts once")
    func onePageOneRead() throws {
        let exercise = try makeExercise()
        try log(exercise, in: session(on: "2026-12-01"), variant: "cable")

        final class Statements { var all: [String] = [] }
        let seen = Statements()
        sqlite3_trace_v2(db.rawHandle, UInt32(SQLITE_TRACE_STMT), { _, context, _, text in
            guard let context, let text else { return 0 }
            Unmanaged<Statements>.fromOpaque(context).takeUnretainedValue()
                .all.append(String(cString: text.assumingMemoryBound(to: CChar.self)))
            return 0
        }, Unmanaged.passUnretained(seen).toOpaque())
        let page = try ExercisePage(db: db, exerciseCatalogId: exercise)
        sqlite3_trace_v2(db.rawHandle, 0, nil, nil)

        #expect(seen.all.filter { $0.contains("workoutBout") }.count == 1)
        #expect(page.points.map(\.equipmentVariant) == [.cable])
        // What the page draws comes from those points, for either equipment
        // choice and either graph: none of these is given a database.
        for mode in EquipmentVariantDisplay.allCases {
            for graph in ProgressGraph.allCases {
                let read = try EquipmentVariantGraph(db: db).points(for: exercise, mode: mode, graph: graph)
                #expect(EquipmentVariantGraph.series(from: page.points, mode: mode, graph: graph) == read)
            }
        }
    }

    @Test("An exercise never logged has a page with no history")
    func emptyHistory() throws {
        let page = try ExercisePage(db: db, exerciseCatalogId: makeExercise())
        #expect(page.points.isEmpty)
        #expect(history(page.points).heaviestLoadKg == nil)
        #expect(history(page.points).mostWork == nil)
        #expect(ExerciseHistoryRange.opening(for: [], today: LogicalDay("2026-12-31")) == .all)
        #expect(ExerciseGraph(of: page.points, graph: .weight, mode: .separate, range: .all,
                              today: LogicalDay("2026-12-31")).series.isEmpty)
    }

    @Test("An exercise no longer in the library keeps its history and its muscles")
    func hiddenExercise() throws {
        let exercise = try makeExercise()
        try catalog.addMuscle(to: exercise, muscle: "Forearms")
        try log(exercise, in: session(on: "2026-12-01"))
        try catalog.delete(id: exercise)

        let page = try ExercisePage(db: db, exerciseCatalogId: exercise)
        #expect(page.points.count == 1)
        #expect(page.alsoWorks == ["Forearms"])
    }

    @Test("A slot skipped for the session is not history, whatever numbers it holds")
    func skippedIsNotHistory() throws {
        let exercise = try makeExercise()
        try log(exercise, in: session(on: "2026-12-01"), loadKg: 90, skipped: true)
        #expect(try ExercisePage(db: db, exerciseCatalogId: exercise).points.isEmpty)
    }

    // MARK: - Also works

    @Test("Also works is the stored muscles, without the main one")
    func alsoWorksStored() throws {
        let exercise = try makeExercise()
        for muscle in ["Shoulders", "Forearms"] { try catalog.addMuscle(to: exercise, muscle: muscle) }
        try addSource("free-exercise-db", to: exercise, secondary: ["Lats"])
        #expect(try catalog.alsoWorks(exerciseCatalogId: exercise) == ["Forearms", "Shoulders"])
    }

    @Test("With none stored, the first matched source that names any is used, and only that one")
    func alsoWorksFromASource() throws {
        let exercise = try makeExercise()
        try addSource("free-exercise-db", to: exercise, secondary: nil)
        try addSource("wger", to: exercise, secondary: ["Biceps", "Forearms", " Forearms "])
        #expect(try catalog.alsoWorks(exerciseCatalogId: exercise) == ["Forearms"])
        let other = try makeExercise("other")
        try db.run("UPDATE exerciseSource SET sourceExerciseId = 'y';")
        try addSource("free-exercise-db", to: other, secondary: ["Traps"])
        try addSource("wger", to: other, secondary: ["Lats"])
        #expect(try catalog.alsoWorks(exerciseCatalogId: other) == ["Traps"])
    }

    @Test("With none anywhere, there is nothing to say")
    func alsoWorksNothing() throws {
        let exercise = try makeExercise()
        try addSource("free-exercise-db", to: exercise, secondary: ["Biceps"])
        #expect(try catalog.alsoWorks(exerciseCatalogId: exercise).isEmpty)
    }

    // MARK: - Figures

    @Test("500 entries give the right totals")
    func totals() {
        // Two entries a session, 250 sessions. The heaviest load is not in the
        // session with the most work.
        let points = (0..<500).map { (n: Int) -> ExerciseProgressPoint in
            let session = n / 2
            if n == 40 { return point(bout: 40, session: 20, date: "2026-01-01", loadKg: 140, sets: 1, reps: 1) }
            return point(bout: Int64(n), session: Int64(session), date: "2026-01-01", loadKg: 50,
                         reps: session == 200 ? 12 : 10)
        }
        let history = history(points)
        #expect(history.points?.count == 500)
        #expect(history.sessionCount == 250)
        #expect(history.heaviestLoadKg == 140)
        #expect(history.mostWork?.kilograms == 3600)
    }

    @Test("The most work in a session adds up its entries, and says when")
    func mostWorkIsASessions() {
        let history = history([
            point(bout: 1, session: 1, date: "2026-12-01", loadKg: 100, sets: 1, reps: 10),
            point(bout: 2, session: 2, date: "2026-12-08", loadKg: 60, sets: 1, reps: 10),
            point(bout: 3, session: 2, date: "2026-12-08", loadKg: 60, sets: 1, reps: 10),
            // No load to multiply: left out, not counted as zero.
            point(bout: 4, session: 3, date: "2026-12-15", loadKg: nil),
        ])
        #expect(history.mostWork?.kilograms == 1200)
        #expect(history.mostWork?.date == "2026-12-08")
    }

    // MARK: - Range

    @Test("A range starts on the same day of an earlier month")
    func rangeStarts() {
        let today = LogicalDay("2026-05-31")
        #expect(ExerciseHistoryRange.threeMonths.firstDay(today: today) == LogicalDay("2026-02-28"))
        #expect(ExerciseHistoryRange.year.firstDay(today: today) == LogicalDay("2025-05-31"))
        #expect(ExerciseHistoryRange.all.firstDay(today: today) == nil)
    }

    @Test("A range keeps its first day and drops the one before")
    func rangeEdges() {
        let points = [point(bout: 1, date: "2025-12-30"), point(bout: 2, date: "2025-12-31"),
                      point(bout: 3, date: "2026-09-30"), point(bout: 4, date: "2026-12-31")]
        func shown(_ range: ExerciseHistoryRange) -> [Int64] {
            ExerciseGraph(of: points, graph: .weight, mode: .combined, range: range,
                          today: LogicalDay("2026-12-31")).series.flatMap(\.points).map(\.boutId)
        }
        #expect(shown(.threeMonths) == [3, 4])
        #expect(shown(.year) == [2, 3, 4])
        #expect(shown(.all) == [1, 2, 3, 4])
    }

    @Test("A page opens on the shortest range with a line to draw")
    func openingRange() {
        let today = LogicalDay("2026-12-31")
        let old = point(bout: 1, date: "2024-06-01"), spring = point(bout: 2, date: "2026-04-01")
        let recent = point(bout: 3, date: "2026-12-01"), latest = point(bout: 4, date: "2026-12-20")
        #expect(ExerciseHistoryRange.opening(for: [old, spring, recent, latest], today: today) == .threeMonths)
        #expect(ExerciseHistoryRange.opening(for: [old, spring, recent], today: today) == .year)
        #expect(ExerciseHistoryRange.opening(for: [old, spring], today: today) == .all)
        // One day is one dot, however often it was done that day.
        #expect(ExerciseHistoryRange.opening(for: [spring, latest, point(bout: 5, date: "2026-12-20")],
                                             today: today) == .year)
    }

    // MARK: - 120 points a line

    @Test("A line has at most 120 points, and keeps the heaviest, the first and the newest")
    func thinning() throws {
        let all = points(500) { $0 == 137 ? 200 : Double(50 + $0 % 7) }
        let graph = ExerciseGraph(of: all, graph: .weight, mode: .combined, range: .all,
                                  today: LogicalDay("2025-06-01"))
        let line = try #require(graph.series.first).points
        #expect(line.count <= 120)
        #expect(line.count > 100)
        #expect(line.map(\.boutId) == line.map(\.boutId).sorted())
        #expect(line.contains { $0.value == 200 })
        #expect(line.first?.boutId == 0)
        // The newest are all there; only older ones are thinned.
        #expect(line.suffix(60).map(\.boutId) == Array(440..<500))
        // It still says how many were logged, and that some are not drawn.
        #expect(graph.loggedCount == 500)
        #expect(graph.isThinned)
    }

    @Test("120 points or fewer are all drawn")
    func notThinned() {
        let graph = ExerciseGraph(of: points(120) { Double($0) }, graph: .weight, mode: .combined, range: .all,
                                  today: LogicalDay("2025-06-01"))
        #expect(graph.series.first?.points.count == 120)
        #expect(!graph.isThinned)
    }

    @Test("The limit is each line's, so one kind of equipment does not crowd out another")
    func limitIsPerLine() {
        var all = points(400) { Double($0) }
        for index in all.indices { all[index].equipmentVariant = index % 2 == 0 ? .barbell : .cable }
        let graph = ExerciseGraph(of: all, graph: .weight, mode: .separate, range: .all,
                                  today: LogicalDay("2025-06-01"))
        #expect(graph.series.count == 2)
        #expect(graph.series.allSatisfy { (100...120).contains($0.points.count) })
    }

    // MARK: - Small pictures

    #if canImport(ImageIO)
    @Test("A picture is shrunk to the size asked for, keeping its clear background")
    func smallPicture() throws {
        let small = try #require(ExerciseGraphics.image(named: "everkinetic/0284-tension.png", maxPixels: 132))
        #expect(max(small.width, small.height) == 132)
        #expect(![.none, .noneSkipFirst, .noneSkipLast].contains(small.alphaInfo))
        #expect(ExerciseGraphics.image(named: "everkinetic/none.png", maxPixels: 132) == nil)
        #expect(ExerciseGraphics.image(named: "../secret.png", maxPixels: 132) == nil)
    }

    @Test("A small picture is never enlarged")
    func notEnlarged() throws {
        let small = try #require(ExerciseGraphics.image(named: "everkinetic/0284-tension.png", maxPixels: 4000))
        #expect(max(small.width, small.height) <= 512)
    }
    #endif
}
