import Testing
import Foundation
@testable import AlmanacCore

/// `FigureSeedPlan`: the launch argument a UI test uses to put the body figure
/// in a known state, with readings on days it could not type in.
@Suite("FigureSeedPlan Tests")
struct FigureSeedPlanTests {
    let db: Database
    let timeModel = TimeModel(timeZone: TimeZone(identifier: "Asia/Riyadh")!)
    /// 2026-09-05 12:00 Riyadh.
    let now = Date(timeIntervalSince1970: 1_788_598_800)

    init() throws { db = try TestDatabase() }

    private var figure: BodyFigureStore { BodyFigureStore(db: db, timeModel: timeModel) }

    @Test("Only the explicit argument, fully readable, asks for a plan")
    func ordinaryLaunchGetsNothing() {
        #expect(FigureSeedPlan.fromLaunchArguments(["Almanac"]) == nil)
        #expect(FigureSeedPlan.fromLaunchArguments(["-AlmanacSeedFigure"]) == nil)
        #expect(FigureSeedPlan.fromLaunchArguments(["-AlmanacSeedFigure", "new"]) != nil)
        for bad in ["", "waist", "waist:0", "waist:0:x", "waist:0:-3", "nose:0:80", "waist:0:80,"] {
            #expect(FigureSeedPlan(spec: bad) == nil, "\(bad)")
        }
    }

    @Test("Readings replace what was there and leave a figure ready to draw; twice lands the same")
    func plantsReadings() throws {
        let store = BodyMeasurementStore(db: db, timeModel: timeModel)
        try store.log(BodyMeasurementDraft(measuredAt: now, measurementType: .shoulders, valueCm: 120))
        let plan = try #require(FigureSeedPlan(spec: "waist:-90:100,waist:0:90.5"))

        try plan.apply(into: db, now: now, timeModel: timeModel)
        try plan.apply(into: db, now: now, timeModel: timeModel)

        #expect(try store.recentEntries().map(\.valueCm) == [90.5, 100])
        #expect(try store.recentEntries().map(\.logicalDay) == ["2026-09-05", "2026-06-07"])
        #expect(try figure.isSetUp())
        let days = try figure.history().days(now: now)
        // The first day already has a type and a weight, so every part shows.
        #expect(try figure.history().body(on: #require(days.first), showSides: false).count == 9)
    }

    @Test("new asks for everything again, with a sex that names no figure shape")
    func newStartsOver() throws {
        try #require(FigureSeedPlan(spec: "waist:0:90")).apply(into: db, now: now, timeModel: timeModel)
        try #require(FigureSeedPlan(spec: "new")).apply(into: db, now: now, timeModel: timeModel)

        #expect(try !figure.isSetUp())
        #expect(try figure.needs() == [.shape, .height, .weight, .bodyType])
        #expect(try ProfileStore(db: db).profile().biologicalSex == "other")
        #expect(try BodyMeasurementStore(db: db, timeModel: timeModel).recentEntries().isEmpty)
    }
}
