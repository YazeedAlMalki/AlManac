import Foundation
import Testing
@testable import AlmanacCore

@Suite("Body figure setup")
struct BodyFigureStoreTests {
    private let db: Database
    private let timeModel = TimeModel(timeZone: TimeZone(identifier: "Asia/Riyadh")!)
    private let now = ISO8601DateFormatter().date(from: "2026-06-10T09:00:00Z")!
    private var store: BodyFigureStore { BodyFigureStore(db: db, timeModel: timeModel) }

    init() throws { db = try TestDatabase() }

    private func logWeight(_ kg: Double) throws {
        try BodyCompositionMeasurementStore(db: db).log(
            BodyCompositionMeasurementDraft(metric: "weight", value: kg, unit: "kg", timestamp: now, source: "manual"),
            logicalDay: timeModel.logicalDay(now).value)
    }

    @Test("Setup asks only for what is missing")
    func asksOnlyForWhatIsMissing() throws {
        #expect(try store.needs() == [.shape, .height, .weight, .bodyType])
        try ProfileStore(db: db).updateHeight(175)
        try ProfileStore(db: db).updateBiologicalSex("male")
        #expect(try store.needs() == [.weight, .bodyType])
        try logWeight(80)
        try BodyTypeStore(db: db, timeModel: timeModel).choose(.average, at: now)
        #expect(try store.needs() == [])
    }

    @Test("Setup is done only once it was finished and nothing is missing")
    func setupIsDoneOnce() throws {
        #expect(try !store.isSetUp())
        try store.finishSetup(at: now)
        #expect(try !store.isSetUp(), "nothing was answered yet")
        try ProfileStore(db: db).updateHeight(175)
        try ProfileStore(db: db).updateBiologicalSex("female")
        try logWeight(65)
        try BodyTypeStore(db: db, timeModel: timeModel).choose(.lean, at: now)
        #expect(try store.isSetUp())
        try ProfileStore(db: db).updateHeight(nil)
        #expect(try !store.isSetUp())
    }

    @Test("Someone whose profile says other picks a shape, and the profile is left alone", arguments: ["other", nil])
    func theShapeIsAskedForAndKeptApart(sex: String?) throws {
        try ProfileStore(db: db).updateBiologicalSex(sex)
        #expect(try store.shape() == nil)
        try store.pickShape(.female)
        #expect(try store.shape() == .female)
        #expect(try ProfileStore(db: db).profile().biologicalSex == sex)
    }

    @Test("The profile's own sex comes before a picked shape")
    func theProfileComesFirst() throws {
        try store.pickShape(.female)
        try ProfileStore(db: db).updateBiologicalSex("male")
        #expect(try store.shape() == .male)
    }

    @Test("Showing real left and right is off until switched on, and is remembered beside the other settings")
    func sidesAreRemembered() throws {
        #expect(try !store.showsSides())
        try store.pickShape(.male)
        try store.setShowsSides(true)
        #expect(try store.showsSides())
        #expect(try store.shape() == .male)
        try store.setShowsSides(false)
        #expect(try !store.showsSides())
    }

    @Test("With everything skipped, all nine parts are estimates; a reading replaces only its own part")
    func skippedPartsAreEstimated() throws {
        try ProfileStore(db: db).updateHeight(175)
        try ProfileStore(db: db).updateBiologicalSex("male")
        try logWeight(80)
        try BodyTypeStore(db: db, timeModel: timeModel).choose(.muscular, at: now)
        let today = timeModel.logicalDay(now)
        let guessed = try store.history().body(on: today, showSides: false)
        #expect(guessed.count == 9 && guessed.values.allSatisfy(\.isEstimated))
        let waist = try #require(FigureEstimator.estimate(.waist, sex: .male, heightCm: 175, weightKg: 80, bodyType: .muscular))
        #expect(guessed[FigurePart(.waist)] == .estimated(waist))

        try BodyMeasurementStore(db: db, timeModel: timeModel).log(BodyMeasurementDraft(measuredAt: now, measurementType: .waist, valueCm: 81))
        let measured = try store.history().body(on: today, showSides: false)
        #expect(measured[FigurePart(.waist)] == .measured(81, today))
        #expect(measured.values.filter(\.isEstimated).count == 8)
    }

    private var answers: BodyFigureStore.SetupAnswers {
        .init(shape: .male, heightCm: 175, weightKg: 80, bodyType: .average,
              readings: [.init(part: FigurePart(.waist), cm: 82)])
    }

    @Test("Finishing setup saves every answer")
    func setupSavesEveryAnswer() throws {
        try store.completeSetup(answers, at: now)
        #expect(try store.isSetUp())
        #expect(try store.shape() == .male)
        #expect(try ProfileStore(db: db).profile().heightCm == 175)
        #expect(try BodyCompositionMeasurementStore(db: db).latestValue(for: "weight")?.value == 80)
        #expect(try BodyMeasurementStore(db: db, timeModel: timeModel).recentEntries(limit: .max).map(\.valueCm) == [82])
    }

    @Test("When one answer cannot be saved, none of them are")
    func setupIsAllOrNothing() throws {
        var broken = answers
        broken.readings.append(.init(part: FigurePart(.neck), cm: -1))
        #expect(throws: (any Error).self) { try store.completeSetup(broken, at: now) }
        #expect(try store.needs() == [.shape, .height, .weight, .bodyType])
        #expect(try BodyMeasurementStore(db: db).recentEntries(limit: .max).isEmpty)
        #expect(try !store.isSetUp())
    }
}
