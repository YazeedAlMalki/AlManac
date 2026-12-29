import Testing
import Foundation
@testable import AlmanacCore

/// `readiness_baseline` persistence. The table has no unique constraint, so
/// "saving twice leaves one row" is a property of the store rather than of the
/// schema, and it is the property worth pinning.
@Suite("ReadinessBaselineStore Tests")
struct ReadinessBaselineStoreTests {
    let db: Database

    init() throws {
        db = try TestDatabase()
    }

    private var store: ReadinessBaselineStore { ReadinessBaselineStore(db: db) }

    private func baseline(_ type: ReadinessBaselineContext, rhr: Double, hrv: Double, days: Int) -> ReadinessBaseline {
        ReadinessBaseline(context: type, restingHeartRate: rhr, hrv: hrv, validDayCount: days)
    }

    @Test("A saved baseline round-trips")
    func roundTrip() throws {
        try store.save(baseline(.general, rhr: 58, hrv: 64, days: 28), type: .general,
                       windowStartDate: "2025-09-01", windowEndDate: "2025-09-28", rollingWindowDays: 28)

        let read = try #require(try store.baseline(type: .general))
        #expect(read.type == .general)
        #expect(read.shiftType == nil)
        #expect(read.validDayCount == 28)
        #expect(read.rollingWindowDays == 28)
        #expect(read.averageRestingHeartRate == 58)
        #expect(read.averageHRV == 64)
        #expect(read.windowStartDate == "2025-09-01")
        #expect(read.windowEndDate == "2025-09-28")
        #expect(read.formulaVersion == ReadinessFormula.version)
    }

    @Test("Saving twice replaces rather than accumulating")
    func saveIsIdempotent() throws {
        for rhr in [58.0, 61.0, 55.0] {
            try store.save(baseline(.general, rhr: rhr, hrv: 64, days: 28), type: .general,
                           windowStartDate: "2025-09-01", windowEndDate: "2025-09-28", rollingWindowDays: 28)
        }
        let rows = try db.query("SELECT COUNT(*) AS n FROM readiness_baseline WHERE baselineType = 'general';")
        #expect(rows.first?.int("n") == 1)
        #expect(try store.baseline(type: .general)?.averageRestingHeartRate == 55)
    }

    @Test("Shift-specific baselines are kept apart by their shift type")
    func shiftBaselinesArePerShiftType() throws {
        try store.save(baseline(.shiftSpecific, rhr: 70, hrv: 80, days: 20), type: .shiftSpecific,
                       shiftType: .night, windowStartDate: "2025-09-01", windowEndDate: "2025-09-20",
                       rollingWindowDays: 28)
        try store.save(baseline(.shiftSpecific, rhr: 50, hrv: 60, days: 18), type: .shiftSpecific,
                       shiftType: .day, windowStartDate: "2025-09-01", windowEndDate: "2025-09-18",
                       rollingWindowDays: 28)

        #expect(try store.allBaselines().count == 2)
        #expect(try store.baseline(type: .shiftSpecific, shiftType: .night)?.averageRestingHeartRate == 70)
        #expect(try store.baseline(type: .shiftSpecific, shiftType: .day)?.averageRestingHeartRate == 50)
    }

    @Test("Replacing one shift's baseline leaves the other shift's alone")
    func replacingOneShiftDoesNotTouchAnother() throws {
        try store.save(baseline(.shiftSpecific, rhr: 70, hrv: 80, days: 20), type: .shiftSpecific,
                       shiftType: .night, windowStartDate: "2025-09-01", windowEndDate: "2025-09-20",
                       rollingWindowDays: 28)
        try store.save(baseline(.shiftSpecific, rhr: 50, hrv: 60, days: 18), type: .shiftSpecific,
                       shiftType: .day, windowStartDate: "2025-09-01", windowEndDate: "2025-09-18",
                       rollingWindowDays: 28)
        try store.save(baseline(.shiftSpecific, rhr: 72, hrv: 82, days: 22), type: .shiftSpecific,
                       shiftType: .night, windowStartDate: "2025-09-02", windowEndDate: "2025-09-23",
                       rollingWindowDays: 28)

        #expect(try store.allBaselines().count == 2)
        #expect(try store.baseline(type: .shiftSpecific, shiftType: .night)?.averageRestingHeartRate == 72)
        #expect(try store.baseline(type: .shiftSpecific, shiftType: .day)?.averageRestingHeartRate == 50)
    }

    @Test("A shift-specific baseline with no shift type is refused")
    func shiftSpecificNeedsAShiftType() throws {
        #expect(throws: ReadinessBaselineStoreError.shiftSpecificBaselineNeedsAShiftType) {
            try store.save(baseline(.shiftSpecific, rhr: 70, hrv: 80, days: 20), type: .shiftSpecific,
                           shiftType: nil, windowStartDate: "2025-09-01", windowEndDate: "2025-09-20",
                           rollingWindowDays: 28)
        }
    }

    @Test("A baseline with no numbers stores nulls rather than zeroes")
    func emptyBaselineStoresNulls() throws {
        try store.save(ReadinessBaseline(context: .general, validDayCount: 0), type: .general,
                       windowStartDate: "2025-09-01", windowEndDate: "2025-09-01", rollingWindowDays: 28)
        let read = try #require(try store.baseline(type: .general))
        #expect(read.averageRestingHeartRate == nil)
        #expect(read.averageHRV == nil)
        #expect(read.validDayCount == 0)
    }

    @Test("An absent type reads back as absent, not as a synthesised row")
    func absentTypeIsNil() throws {
        #expect(try store.baseline(type: .ramadan) == nil)
    }

    /// `ReadinessModel.refresh()` saves this row on the main thread. A sync page
    /// holds `Database.transaction` while it writes, and a save that queues
    /// behind it freezes the screen for as long as the page takes. Every save
    /// after a type's first is one of these.
    ///
    /// The other thread lets go only after this one is done or after half a
    /// minute, so a save that waits fails here rather than hanging the suite.
    @Test("Replacing a baseline does not wait for another thread's transaction")
    func replacingDoesNotWaitForASync() throws {
        try store.save(baseline(.general, rhr: 61, hrv: 60, days: 27), type: .general,
                       windowStartDate: "2025-08-31", windowEndDate: "2025-09-27", rollingWindowDays: 28)

        let sync = HeldTransaction(db)
        try store.save(baseline(.general, rhr: 58, hrv: 64, days: 28), type: .general,
                       windowStartDate: "2025-09-01", windowEndDate: "2025-09-28", rollingWindowDays: 28)
        #expect(sync.isStillHeld, "the save came back only after the other transaction ended")
        sync.release()

        #expect(try store.baseline(type: .general)?.averageRestingHeartRate == 58)
    }

    /// Until `Database.insert`, stores read a new row's id with a second statement,
    /// and the connection has one `last_insert_rowid()` for every thread. A type's
    /// first save inserts, so it has to wait its turn: landing between a sync's two
    /// statements would hand the sync this row's id for its own.
    ///
    /// The other thread gives the save a second to get in the way. A save that
    /// waits never can, however slow the machine.
    @Test("A baseline's first save does not change the id another thread's insert reads back")
    func firstSaveDoesNotDisturbASyncsRowID() throws {
        let cycles = ReadinessCycleStore(db: db)
        for day in 1...3 { _ = try cycles.createCycle(anchorDate: "2025-09-0\(day)") }

        let sync = InterruptedInsert(db)
        try store.save(baseline(.general, rhr: 58, hrv: 64, days: 28), type: .general,
                       windowStartDate: "2025-09-01", windowEndDate: "2025-09-28", rollingWindowDays: 28)
        let idReadBack = sync.finish()

        #expect(idReadBack != nil)
        #expect(try idReadBack == cycles.cycle(anchorDate: "2025-09-04")?.id)
        #expect(try store.baseline(type: .general)?.averageRestingHeartRate == 58)
    }

    /// Another thread's transaction, stopped between inserting a cycle and asking
    /// for its id, which is how `ReadinessCycleStore.createCycle` used to do it.
    private final class InterruptedInsert: @unchecked Sendable {
        private let saved = DispatchSemaphore(value: 0)
        private let ended = DispatchSemaphore(value: 0)
        private var id: Int64?

        init(_ db: Database) {
            let inserted = DispatchSemaphore(value: 0)
            Thread.detachNewThread { [self] in
                try? db.transaction {
                    try db.run("""
                    INSERT INTO readiness_cycle (anchorDate, createdAt, updatedAt)
                    VALUES ('2025-09-04', '2025-09-04T06:00:00Z', '2025-09-04T06:00:00Z');
                    """)
                    inserted.signal()
                    _ = saved.wait(timeout: .now() + 1)
                    id = try db.query("SELECT last_insert_rowid() AS id;").first?.int("id")
                }
                inserted.signal()
                ended.signal()
            }
            inserted.wait()
        }

        /// The id the other thread read, once its transaction is over.
        func finish() -> Int64? { saved.signal(); ended.wait(); return id }
    }

    /// A transaction another thread opened and is sitting in.
    private final class HeldTransaction: @unchecked Sendable {
        private let lock = NSLock()
        private var held = true
        private let letGo = DispatchSemaphore(value: 0)
        private let ended = DispatchSemaphore(value: 0)

        init(_ db: Database) {
            let opened = DispatchSemaphore(value: 0)
            Thread.detachNewThread { [self] in
                try? db.transaction {
                    opened.signal()
                    _ = letGo.wait(timeout: .now() + 30)
                    lock.lock(); held = false; lock.unlock()
                }
                ended.signal()
            }
            opened.wait()
        }

        var isStillHeld: Bool { lock.lock(); defer { lock.unlock() }; return held }
        func release() { letGo.signal(); ended.wait() }
    }
}
