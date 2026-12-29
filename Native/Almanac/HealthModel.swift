import SwiftUI
import AlmanacCore

/// Owns the inbound HealthKit sync for every read domain, and the Health
/// screen's view of what came back.
///
/// Shares the app's `Database` connection like the other models, configured from
/// `AlmanacApp`, for everything but the import itself: see `syncNow`. Left
/// without a provider, every method here is a no-op — the app must run normally
/// on a device with no Health permission, and on a simulator with no Health app
/// at all.
@MainActor
final class HealthModel: ObservableObject {
    @Published private(set) var summaries: [HealthSummary] = []
    @Published private(set) var lastSynced: Date?
    @Published private(set) var isSyncing = false
    /// Set when a domain could not be read. Shown rather than swallowed: a
    /// silently dead domain is indistinguishable from one with no data.
    @Published private(set) var problem: String?

    /// The read domains. Water is absent on purpose — `HydrationModel` owns that
    /// domain's sync *and* its write-back, and syncing it from two places would
    /// race on the same anchor.
    static let domains: [HealthDomain] =
        [.sleep, .workouts, .heartRate, .hrv, .steps, .activeEnergy, .restingEnergy,
         .bodyMass, .bodyFatPercentage, .leanBodyMass, .waistCircumference]

    private var db: Database?
    private var provider: (any HealthProvider)?
    private let zone = ZoneContext(TimeZone.current)
    private let timeModel = TimeModel(timeZone: .current)

    func configure(db: Database?) {
        guard let db, self.db == nil else { return } // already configured
        self.db = db
        refresh()
        repairLogicalDaysOnce()
    }

    /// Set once the pre-04:00 re-bucketing pass has run to completion.
    static let logicalDayRepairKey = "almanac.health.logicalDayRepair.v1"

    /// The one-time repair of rows written before the 04:00 day boundary.
    ///
    /// It used to run on every launch, synchronously on the main thread, and it
    /// reads *every* synced vitals row. Harmless with a few manual readings;
    /// with Apple Health connected that is hundreds of thousands of steps and
    /// energy rows, and the app hung at launch (owner, iPhone 16, 2026-11-30).
    /// Rows written since the boundary landed already carry the right day, so
    /// one successful pass is enough. It runs off the main actor, and a pass
    /// that throws is retried at the next launch.
    private func repairLogicalDaysOnce() {
        guard !UserDefaults.standard.bool(forKey: Self.logicalDayRepairKey),
              let db else { return }
        let vitalsBridge = VitalsRecordHealthBridge(db: db, timeModel: timeModel, zone: zone)
        let bodyBridge = BodyCompositionMeasurementHealthBridge(db: db, timeModel: timeModel, zone: zone)
        Task {
            let failure: String? = await Task.detached(priority: .utility) {
                do {
                    try vitalsBridge.reconcileLogicalDays()
                    try bodyBridge.reconcileLogicalDays()
                    return nil
                } catch {
                    return error.localizedDescription
                }
            }.value
            if let failure {
                problem = String(localized: "Existing health data could not be re-bucketed: \(failure)")
            } else {
                UserDefaults.standard.set(true, forKey: Self.logicalDayRepairKey)
                refresh()
            }
        }
    }

    /// Wires the concrete iOS provider in. Separate from `configure(db:)` so the
    /// Health screen still renders whatever was synced before.
    func configure(provider: any HealthProvider) {
        self.provider = provider
    }

    /// Pulls every read domain in. Each domain commits its rows and its own
    /// anchor together, and a domain that fails is skipped rather than allowed
    /// to stop the rest — it keeps its last good anchor and retries next time.
    ///
    /// Each import writes through a connection of its own, never the screens'.
    /// On the shared one, an entry saved while a page was being written joined
    /// that page's transaction, and was undone with it if the page failed. The
    /// write-backs stay on the shared connection for the same reason: they save
    /// single rows, which must not join a page either.
    func syncNow() async {
        guard let db, let provider, !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }
        problem = nil

        if let writer = provider as? any HealthWriter {
            // Access is asked per feature: body measurements not connected yet
            // wait in their queue rather than reporting a failed write.
            let canWrite = { (domain: HealthDomain) in (writer as? HealthKitProvider)?.canWrite(domain) ?? true }
            if canWrite(.waistCircumference) {
                do { try await BodyMeasurementWriteback(db: db, writer: writer).drainOnce() }
                catch {
                    problem = String(localized: "Waist could not be written to Health: \(error.localizedDescription)")
                }
            }
            if canWrite(.bodyMass) {
                do { try await BodyCompositionWriteback(db: db, writer: writer).drainOnce() }
                catch {
                    problem = String(localized: "Body measurements could not be written to Health: \(error.localizedDescription)")
                }
            }
        }

        for domain in Self.domains {
            do {
                // Page by page, each its own short transaction, so the
                // screens' reads are never stuck behind a long import (see
                // `HealthKitProvider.pageSize`).
                let own = try db.separateConnection()
                _ = try await HealthSyncService(db: own, provider: provider,
                                                writer: writer(for: domain, on: own),
                                                healthDomain: domain).syncUntilCaughtUp()
            } catch {
                problem = String(localized: "\(readable(domain.rawValue)) could not be synced: \(error.localizedDescription)")
            }
        }
        lastSynced = Date()
        refresh()
    }

    private func writer(for domain: HealthDomain, on db: Database) -> any HealthSampleWriting {
        switch domain {
        case .sleep: return SleepEpisodeHealthBridge(db: db, timeModel: timeModel, zone: zone)
        case .workouts: return WorkoutSessionHealthBridge(db: db, timeModel: timeModel, zone: zone)
        case .bodyMass, .bodyFatPercentage, .leanBodyMass:
            return BodyCompositionMeasurementHealthBridge(db: db, timeModel: timeModel, zone: zone)
        case .waistCircumference: return BodyMeasurementHealthBridge()
        default: return VitalsRecordHealthBridge(db: db, timeModel: timeModel, zone: zone)
        }
    }

    func refresh() {
        guard let db, let range = Self.last30Days else { return }
        summaries = (try? HealthSummaryStore(db: db).summaries(in: range)) ?? []
    }

    /// The window the screen reports on. Thirty days is long enough that a
    /// weight or resting-heart-rate trend is visible at a glance and short
    /// enough that "latest" means something recent.
    private static var last30Days: DateRange? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        let end = Date()
        let start = Calendar.current.date(byAdding: .day, value: -30, to: end) ?? end
        return DateRange(from: formatter.string(from: start), to: formatter.string(from: end))
    }
}
