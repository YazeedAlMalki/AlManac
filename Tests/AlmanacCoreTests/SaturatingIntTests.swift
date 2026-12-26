import Foundation
import Testing
@testable import AlmanacCore

/// A stored or typed number too large for `Int` is shown, not a crash (audit finding S-22).
@Suite("Numbers too large for Int")
struct SaturatingIntTests {

    @Test("An ordinary value converts as Int(_:) does", arguments: [0, 0.4, 0.9, 249.6, 250, 5_000, -0.9, -12.7])
    func ordinaryValuesAreUnchanged(value: Double) {
        #expect(Int(saturating: value) == Int(value))
    }

    @Test("A value Int cannot hold becomes the nearest it can")
    func absurdValuesSaturate() {
        // The largest double an Int holds is still exact.
        #expect(Int(saturating: 9_223_372_036_854_774_784) == 9_223_372_036_854_774_784)
        #expect(Int(saturating: 1e19) == .max)
        #expect(Int(saturating: -1e19) == .min)
        #expect(Int(saturating: .infinity) == .max)
        #expect(Int(saturating: -.infinity) == .min)
        #expect(Int(saturating: .nan) == 0)
    }

    // Exit tests need Swift 6.2; CI's Linux image is 6.0.3 and skips this one.
    #if compiler(>=6.2) && (os(macOS) || os(Linux))
    @Test("An absurd stored or typed value does not stop the process")
    func absurdValuesDoNotStopTheProcess() async {
        await #expect(processExitsWith: .success) { try Self.showOnTimeline(1e19) }
        await #expect(processExitsWith: .success) { try Self.summariseSteps(1e19) }
        await #expect(processExitsWith: .success) { try Self.logDrink(millilitres: 1e21) }
        await #expect(processExitsWith: .success) { try #require(Self.calorieTarget(weightKg: 1e19) == nil) }
    }
    #endif

    /// The same steps with ordinary values, so a failure above is about the size.
    @Test("The same steps work with ordinary values")
    func ordinaryValuesShow() throws {
        try Self.showOnTimeline(60)
        try Self.summariseSteps(8_000)
        try Self.logDrink(millilitres: 330)
        #expect(Self.calorieTarget(weightKg: 80) != nil)
    }

    // MARK: - Steps

    private static let when = Date(timeIntervalSince1970: 1_790_000_000)
    private static let model = TimeModel(timeZone: TimeZone(identifier: "UTC")!)

    private static func database(_ domain: HealthDomain, _ value: Double, unit: String) throws -> Database {
        let db = try Database.inMemory()
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        let sample = HealthSample(externalID: "x", domain: domain, start: when, end: when,
                                  value: value, unit: unit, sourceName: "Other app")
        _ = try VitalsRecordHealthBridge(db: db, timeModel: model).apply(
            HealthChangeSet(added: [sample], deletedExternalIDs: [], nextAnchor: nil), in: db)
        return db
    }

    private static func showOnTimeline(_ value: Double) throws {
        let db = try database(.heartRate, value, unit: "bpm")
        let items = try TrackingTimeline(db: db).items(for: model.logicalDay(when).value, timeModel: model)
        try #require(items.count == 1)
    }

    private static func summariseSteps(_ value: Double) throws {
        let db = try database(.steps, value, unit: "count")
        let inputs = try InsightsQuery(db: db, timeModel: model).achievementInputs(for: model.logicalDay(when).value)
        try #require(inputs.steps > 0)
    }

    private static func logDrink(millilitres: Double) throws {
        let db = try Database.inMemory()
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        let juice = Drink(id: "juice", name: "Juice", liquidType: .juice, volumeMilliliters: 330,
                          caloriesKcal: 150, sodiumMilligrams: 10, sugarGrams: 36)
        let result = try HydrationLoggingService(store: HydrationStore(db: db), settingsStore: HydrationSettingsStore(db: db),
                                                 timeModel: model)
            .logDrink(juice, volume: Milliliters(millilitres), at: when)
        try #require(result.warnings.contains { $0.type == .highSugar })
    }

    private static func calorieTarget(weightKg: Double) -> Int? {
        GoalTargetBuilder(effectiveDate: "2026-09-24", goal: GoalKind.allCases[0], weightKg: weightKg, heightCm: 180,
                          dateOfBirth: "1990-01-01", referenceDate: "2026-09-24", sex: .male,
                          activity: ActivityLevel.allCases[0]).calorieTarget()
    }
}
