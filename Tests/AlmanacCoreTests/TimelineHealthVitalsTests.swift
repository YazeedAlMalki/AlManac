import XCTest
@testable import AlmanacCore

/// An Apple Watch writes steps and active energy every few minutes, so a day of
/// synced vitals is hundreds of rows. The Today timeline listed each one, which
/// on the owner's phone was a list too long to scroll and slow to build
/// (2026-11-30). Cumulative Apple Health metrics are now one row per day.
final class TimelineHealthVitalsTests: XCTestCase {

    private let utc = TimeZone(identifier: "UTC")!

    private func at(_ text: String) -> Date {
        ISO8601DateFormatter().date(from: text)!
    }

    private func sample(_ id: String, _ domain: HealthDomain, _ value: Double,
                        _ unit: String, _ when: String) -> HealthSample {
        HealthSample(externalID: id, domain: domain, start: at(when), end: at(when),
                     value: value, unit: unit, sourceName: "Apple Watch")
    }

    private func fixture() throws -> (Database, TimeModel) {
        let db = try Database.inMemory()
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        let timeModel = TimeModel(timeZone: utc)
        let bridge = VitalsRecordHealthBridge(db: db, timeModel: timeModel, zone: ZoneContext(utc))
        _ = try bridge.apply(HealthChangeSet(added: [
            sample("s1", .steps, 100, "count", "2026-02-25T08:00:00Z"),
            sample("s2", .steps, 250, "count", "2026-02-25T12:00:00Z"),
            sample("s3", .steps, 50, "count", "2026-02-25T18:00:00Z"),
            sample("e1", .activeEnergy, 30.5, "kcal", "2026-02-25T09:00:00Z"),
            sample("e2", .activeEnergy, 20, "kcal", "2026-02-25T17:00:00Z"),
            sample("r1", .heartRate, 58, "bpm", "2026-02-25T06:00:00Z"),
            sample("h1", .hrv, 41, "ms", "2026-02-25T06:05:00Z"),
            sample("h2", .hrv, 44, "ms", "2026-02-25T22:00:00Z"),
        ], deletedExternalIDs: [], nextAnchor: [1]), in: db)
        return (db, timeModel)
    }

    func testCumulativeHealthMetricsAreOneRowPerDay() throws {
        let (db, timeModel) = try fixture()
        let items = try TrackingTimeline(db: db).items(for: "2026-02-25", timeModel: timeModel)

        let steps = items.filter { $0.title == "Steps" }
        XCTAssertEqual(steps.count, 1, "three samples, one row")
        XCTAssertTrue(steps.first?.value?.contains("400") ?? false,
                      "the row carries the day's total, got \(String(describing: steps.first?.value))")

        let energy = items.filter { $0.title == "Active energy" }
        XCTAssertEqual(energy.count, 1)
        XCTAssertTrue(energy.first?.value?.contains("50.5") ?? false,
                      "got \(String(describing: energy.first?.value))")
    }

    /// The total sits at the last sample's time, so it reads as "as of then"
    /// and orders with the rest of the day.
    func testTheTotalIsPlacedAtTheLastSample() throws {
        let (db, timeModel) = try fixture()
        let items = try TrackingTimeline(db: db).items(for: "2026-02-25", timeModel: timeModel)
        XCTAssertEqual(items.first { $0.title == "Steps" }?.occurredAt, at("2026-02-25T18:00:00Z"))
    }

    /// A reading is a reading: resting heart rate and HRV are not summed.
    func testPointReadingsStayIndividual() throws {
        let (db, timeModel) = try fixture()
        let items = try TrackingTimeline(db: db).items(for: "2026-02-25", timeModel: timeModel)
        XCTAssertEqual(items.filter { $0.title == "Resting heart rate" }.count, 1)
        XCTAssertEqual(items.filter { $0.title == "Heart-rate variability" }.count, 2)
        XCTAssertEqual(Set(items.map(\.id)).count, items.count, "ids must stay unique")
    }
}
