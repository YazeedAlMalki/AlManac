import Foundation
import Testing
@testable import AlmanacCore

/// One sample a table cannot hold must not stop the ones around it. The page used to
/// roll back whole, so the sync position never moved past it and nothing newer came in
/// (audit finding S-24).
@Suite("Health samples with no usable amount")
struct HealthSampleSkippingTests {
    private static let when = Date(timeIntervalSince1970: 1_772_000_100)
    private static let unusable: [Double?] = [0, -5, .nan, .infinity, nil]

    private func database() throws -> Database {
        let db = try Database.inMemory()
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        return db
    }

    private func sample(_ id: String, _ domain: HealthDomain, _ value: Double?, _ unit: String) -> HealthSample {
        HealthSample(externalID: id, domain: domain, start: Self.when, end: Self.when,
                     value: value, unit: unit, sourceName: "Other app")
    }

    @Test("Water: the unusable sample is skipped, the rest arrive and sync moves on", arguments: unusable)
    func water(value: Double?) async throws {
        let db = try database()
        let provider = FakeHealthProvider()
        try await provider.requestAuthorisation(for: [.water])
        provider.enqueue(HealthChangeSet(added: [sample("odd", .water, value, "ml"), sample("glass", .water, 250, "ml")],
                                         deletedExternalIDs: [], nextAnchor: [1]), for: .water)
        let sync = HealthSyncService(db: db, provider: provider, writer: HydrationStore(db: db), healthDomain: .water)
        _ = try? await sync.syncOnce()

        #expect(try db.query("SELECT amount_ml FROM hydration_log;").compactMap { $0.double("amount_ml") } == [250])
        #expect(try sync.currentAnchor() == [1])
    }

    @Test("Waist: the unusable sample is skipped, the rest arrive and sync moves on", arguments: unusable)
    func waist(value: Double?) async throws {
        let db = try database()
        let provider = FakeHealthProvider()
        try await provider.requestAuthorisation(for: [.waistCircumference])
        provider.enqueue(HealthChangeSet(added: [sample("odd", .waistCircumference, value, "cm"),
                                                 sample("tape", .waistCircumference, 85, "cm")],
                                         deletedExternalIDs: [], nextAnchor: [1]), for: .waistCircumference)
        let sync = HealthSyncService(db: db, provider: provider, writer: BodyMeasurementHealthBridge(),
                                     healthDomain: .waistCircumference)
        _ = try? await sync.syncOnce()

        #expect(try db.query("SELECT value_cm FROM body_measurement;").compactMap { $0.double("value_cm") } == [85])
        #expect(try sync.currentAnchor() == [1])
    }

    /// Zero is a real reading here (no steps yet), so only what is not a number is skipped.
    @Test("Vitals and weight: a reading that is not a number is skipped and sync moves on",
          arguments: [HealthDomain.heartRate, .bodyMass], [Double.nan, .infinity])
    func vitalsAndWeight(domain: HealthDomain, value: Double) async throws {
        let db = try database()
        let isWeight = domain == .bodyMass
        let unit = isWeight ? "kg" : "bpm"
        let provider = FakeHealthProvider()
        try await provider.requestAuthorisation(for: [domain])
        provider.enqueue(HealthChangeSet(added: [sample("odd", domain, value, unit), sample("fine", domain, 72, unit)],
                                         deletedExternalIDs: [], nextAnchor: [1]), for: domain)
        let writer: any HealthSampleWriting = isWeight
            ? BodyCompositionMeasurementHealthBridge(db: db) : VitalsRecordHealthBridge(db: db)
        let sync = HealthSyncService(db: db, provider: provider, writer: writer, healthDomain: domain)
        _ = try? await sync.syncOnce()

        let table = isWeight ? "body_composition_measurement" : "vitals_record"
        #expect(try db.query("SELECT value FROM \(table);").compactMap { $0.double("value") } == [72])
        #expect(try sync.currentAnchor() == [1])
    }

    @Test("Sleep and workouts: one that lasts no time does not stop sync", arguments: [HealthDomain.sleep, .workouts])
    func lastsNoTime(domain: HealthDomain) async throws {
        let db = try database()
        let provider = FakeHealthProvider()
        try await provider.requestAuthorisation(for: [domain])
        let unit = domain == .sleep ? "asleepCore" : nil
        let real = HealthSample(externalID: "real", domain: domain, start: Self.when.addingTimeInterval(7_200),
                                end: Self.when.addingTimeInterval(10_800), value: nil, unit: unit, sourceName: "Other app")
        provider.enqueue(HealthChangeSet(added: [sample("odd", domain, nil, unit ?? ""), real],
                                         deletedExternalIDs: [], nextAnchor: [1]), for: domain)
        let writer: any HealthSampleWriting = domain == .sleep
            ? SleepEpisodeHealthBridge(db: db) : WorkoutSessionHealthBridge(db: db)
        let sync = HealthSyncService(db: db, provider: provider, writer: writer, healthDomain: domain)
        try await sync.syncOnce()

        #expect(try sync.currentAnchor() == [1])
    }
}
