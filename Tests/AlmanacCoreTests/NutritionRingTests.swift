import Foundation
import Testing
@testable import AlmanacCore

/// The Nutrition ring against real targets: BRD §6.16, `diet-profile.md` §9 and
/// the ring lines of its §10.
@Suite("Nutrition ring")
struct NutritionRingTests {
    private let db: Database
    private let timeModel = TimeModel(timeZone: TimeZone(identifier: "Asia/Riyadh")!)
    private let day = LogicalDay("2026-09-10")
    private let limits = RingLimits(hitPercent: 10, offPercent: 25)!

    init() throws { db = try TestDatabase() }

    private func at(_ text: String) -> Date { ISO8601DateFormatter().date(from: text)! }
    private func planner(_ now: String = "2026-09-10T12:00:00+03:00") -> TargetPlanner {
        TargetPlanner(db: db, timeModel: timeModel, clock: FixedClock(at(now)))
    }
    /// The ring as read from `now`, by default the day after.
    private func ring(_ day: String = "2026-09-10", now: String = "2026-09-11T12:00:00+03:00") throws -> NutritionRingDay {
        try NutritionRingReader(db: db, timeModel: timeModel, clock: FixedClock(at(now))).day(LogicalDay(day))
    }
    private func setUp(_ goal: GoalKind = .maintain, _ diet: DietID? = nil, limits: Bool = true) throws {
        try planner().logWeight(80)
        try planner().setGoal(goal, activity: nil, goalWeightKg: nil, ownCalories: 2_000)
        if let diet { try planner().commit(diet, start: .today) }
        if limits { try RingLimitsStore(db: db).save(self.limits, from: day) }
    }
    /// 100 g of a food holding exactly these grams.
    private func eat(carbs: Double, protein: Double, fat: Double, fiber: Double? = 0,
                     _ when: String = "2026-09-10T13:00:00+03:00") throws {
        let food = SourceIdentifier(namespace: .usda, localID: UUID().uuidString)
        var values = ["carbohydrate_by_difference": carbs, "protein": protein, "fat_total": fat]
        values["fibre_total_dietary"] = fiber
        try NutritionTestFood.insert(food, values, into: db)
        let zone = ZoneContext(timeModel.timeZone)
        try NutritionLogStore(db: db, zone: zone).record(NutritionLogDraft(
            foodRef: food, grams: 100, eatenAt: PartialDateTime(text: when, precision: .instant, zone: zone), foodNameText: "Food"))
    }
    /// `kcal` of fat, for tests that only care about calories.
    private func eat(kcal: Double, _ when: String = "2026-09-10T13:00:00+03:00") throws {
        try eat(carbs: 0, protein: 0, fat: kcal / 9, when)
    }

    // MARK: - One value

    private func judge(_ eaten: Double, _ direction: TargetDirection, complete: Bool = true, over: Bool = true) -> NutritionRingValue.Verdict {
        NutritionRingReader.verdict(IntakeAmount(amount: eaten, least: eaten, canBeMore: !complete), DayTarget(value: 100, direction: direction),
                                    limits, dayIsOver: over)
    }

    @Test("Only the side the direction names counts against the day", arguments: [
        (20.0, TargetDirection.cap, NutritionRingValue.Verdict.hit), (110, .cap, .hit), (111, .cap, .off), (125, .cap, .off), (126, .cap, .mess),
        (400, .floor, .hit), (90, .floor, .hit), (89, .floor, .off), (75, .floor, .off), (74, .floor, .mess),
        (110, .band, .hit), (90, .band, .hit), (111, .band, .off), (89, .band, .off), (126, .band, .mess), (74, .band, .mess),
    ])
    func directions(_ eaten: Double, _ direction: TargetDirection, _ verdict: NutritionRingValue.Verdict) {
        #expect(judge(eaten, direction) == verdict)
    }

    @Test("Before the day is over only what cannot be undone is judged", arguments: [
        (20.0, TargetDirection.cap, NutritionRingValue.Verdict.stillOpen), (105, .cap, .stillOpen), (115, .cap, .off), (130, .cap, .mess),
        (20, .floor, .stillOpen), (100, .floor, .hit), (20, .band, .stillOpen), (100, .band, .stillOpen), (130, .band, .mess),
    ])
    func duringTheDay(_ eaten: Double, _ direction: TargetDirection, _ verdict: NutritionRingValue.Verdict) {
        #expect(judge(eaten, direction, over: false) == verdict)
    }

    @Test("A food with no number can only add: too much stays too much, and everything else is not known", arguments: [
        (130.0, TargetDirection.cap, NutritionRingValue.Verdict.mess), (50, .cap, .notEnoughData), (100, .floor, .hit),
        (50, .floor, .notEnoughData), (100, .band, .notEnoughData),
    ])
    func missingNumbers(_ eaten: Double, _ direction: TargetDirection, _ verdict: NutritionRingValue.Verdict) {
        #expect(judge(eaten, direction, complete: false) == verdict)
    }

    @Test("Net carbs with a fiber figure missing count against the day only for what is certain", arguments: [
        // least, shown, direction, day over
        (20.0, 130.0, TargetDirection.cap, true, NutritionRingValue.Verdict.notEnoughData),
        (20, 130, .cap, false, .stillOpen), (130, 150, .cap, false, .mess), (20, 105, .cap, true, .hit),
        (20, 105, .band, true, .notEnoughData), (20, 105, .floor, true, .notEnoughData), (100, 130, .floor, true, .hit),
    ])
    func fiberNotKnown(_ least: Double, _ shown: Double, _ direction: TargetDirection, _ over: Bool, _ verdict: NutritionRingValue.Verdict) {
        #expect(NutritionRingReader.verdict(IntakeAmount(amount: shown, least: least), DayTarget(value: 100, direction: direction),
                                            limits, dayIsOver: over) == verdict)
    }

    @Test("Keto: 45 g of carbs with no fiber figure is not called a mess")
    func ketoWithoutFiber() throws {
        try setUp(.maintain, .keto)
        try eat(carbs: 45, protein: 120, fat: 150, fiber: nil)
        #expect(try ring()[.carbs]?.verdict == .notEnoughData)
        #expect(try ring()[.carbs]?.eaten.amount == 45)
    }

    @Test("The worst value decides, and one that cannot be judged is left out")
    func worst() {
        #expect(NutritionRingReader.worst(of: [.hit, .hit, .mess, .off]) == .mess)
        #expect(NutritionRingReader.worst(of: [.hit, .off, .notEnoughData]) == .off)
        #expect(NutritionRingReader.worst(of: [.hit, .notEnoughData]) == .hit)
        #expect(NutritionRingReader.worst(of: [.notEnoughData]) == .notEnoughData)
        #expect(NutritionRingReader.worst(of: [.stillOpen, .hit]) == .stillOpen)
        #expect(NutritionRingReader.worst(of: [.stillOpen, .off]) == .off)
    }

    // MARK: - The limits

    @Test("Hit must be under off, and both between 0 and 100")
    func limitRange() {
        #expect(RingLimits(hitPercent: 0, offPercent: 1) != nil && RingLimits(hitPercent: 10, offPercent: 100) != nil)
        for (hit, off) in [(10.0, 10.0), (20, 10), (-1, 10), (10, 101), (.nan, 10)] {
            #expect(RingLimits(hitPercent: hit, offPercent: off) == nil)
        }
    }

    @Test("Without limits there is no ring, and a golden day does not wait for one")
    func noLimits() throws {
        try setUp(limits: false)
        try eat(kcal: 9_000)
        #expect(try ring().state == .limitsRequired)
        try HydrationSettingsStore(db: db).save(HydrationSettings(dailyGoalMilliliters: 1_000))
        try HydrationStore(db: db, zone: ZoneContext(timeModel.timeZone))
            .log(HydrationLogDraft(amount: Milliliters(1_000), loggedAt: at("2026-09-10T13:00:00+03:00")))
        try WorkoutSessionStore(db: db).log(WorkoutSessionDraft(date: day.value))
        func month() throws -> ActivityRingDay {
            try #require(try ActivityRingCalendar(db: db, timeModel: timeModel, clock: FixedClock(at("2026-09-11T12:00:00+03:00")))
                .month(containing: at("2026-09-10T12:00:00+03:00")).day(on: day))
        }
        #expect(try month().isGolden && !month().hasNutritionLimits)
        try RingLimitsStore(db: db).save(limits, from: day)
        #expect(try !month().isGolden && month().nutrition == .mess)
        #expect(try month().nutritionValues.map(\.kind) == [.calories])
    }

    @Test("A past day keeps the limits it had, and the days before the first have none")
    func pastLimits() throws {
        try setUp()
        try eat(kcal: 2_300)
        try eat(kcal: 2_300, "2026-09-20T13:00:00+03:00")
        #expect(try ring().state == .off)
        try RingLimitsStore(db: db).save(try #require(RingLimits(hitPercent: 20, offPercent: 40)), from: LogicalDay("2026-09-20"))
        #expect(try ring().state == .off)
        #expect(try ring("2026-09-20", now: "2026-09-21T12:00:00+03:00").state == .hit)
        #expect(try RingLimitsStore(db: db).limits(on: LogicalDay("2026-09-09")) == nil)
    }

    // MARK: - A whole day

    @Test("Nothing logged is no ring; food with no goal has nothing to be judged by")
    func noRing() throws {
        #expect(try ring().state == .notLogged)
        try eat(kcal: 500)
        #expect(try ring().state == .dietProfileRequired)
    }

    @Test("With no diet only calories are judged, in the goal's direction", arguments: [
        (GoalKind.cut, 1_000.0, ActivityRingNutritionState.hit), (.cut, 2_600, .mess), (.bulk, 1_000, .mess), (.bulk, 3_000, .hit),
        (.maintain, 1_700, .off), (.maintain, 2_100, .hit),
    ])
    func caloriesOnly(_ goal: GoalKind, _ kcal: Double, _ state: ActivityRingNutritionState) throws {
        try setUp(goal)
        try eat(kcal: kcal)
        #expect(try ring().state == state)
        #expect(try ring().values.map(\.kind) == [.calories])
    }

    @Test("20 g of carbs is fine against keto's 30 g cap, and a miss against balanced's band")
    func capAgainstBand() throws {
        try setUp(.maintain, .keto)
        try eat(carbs: 20, protein: 120, fat: 160, fiber: 15)
        let keto = try ring()
        #expect(keto[.carbs]?.verdict == .hit && keto[.carbs]?.eaten.amount == 5, "net: the fiber is off")
        try planner().commit(.balanced, start: .today)
        let balanced = try ring()
        #expect(balanced[.carbs]?.verdict == .mess && balanced.state == .mess && balanced[.carbs]?.eaten.amount == 20)
    }

    @Test("Carnivore's fiber is never judged")
    func carnivore() throws {
        try setUp(.maintain, .carnivore)
        try eat(carbs: 5, protein: 160, fat: 142, fiber: 0)
        #expect(try ring()[.fiber] == nil)
        #expect(try ring().values.count == 4)
    }

    @Test("Starting today judges today's food by the new diet; starting tomorrow leaves today alone")
    func startToday() throws {
        try setUp(.maintain, .balanced)
        try eat(carbs: 230, protein: 120, fat: 67, fiber: 30)
        let before = try ring()
        try planner().commit(.keto, start: .tomorrow)
        #expect(try ring() == before && before.state != .mess)
        try planner().commit(.keto, start: .today)
        #expect(try ring()[.carbs]?.verdict == .mess)
    }

    @Test("A raised day is judged by the raised numbers")
    func raisedDay() throws {
        try setUp(.maintain, .carbPeriodized)
        try WorkoutSessionStore(db: db).log(WorkoutSessionDraft(date: day.value, durationMinutes: 120))
        try eat(carbs: 640, protein: 128, fat: 48, fiber: 60)
        let raised = try ring()
        #expect(raised[.calories].map { $0.target.value > 3_400 } == true)
        #expect(raised.state == .hit, "\(raised.values)")
    }

    @Test("Today says still open until something is over its limit")
    func today() throws {
        try setUp()
        try eat(kcal: 1_900)
        #expect(try ring(now: "2026-09-10T20:00:00+03:00").state == .stillOpen)
        #expect(try ring(now: "2026-09-11T03:59:00+03:00").state == .stillOpen, "the day ends at 04:00")
        #expect(try ring(now: "2026-09-11T04:00:00+03:00").state == .hit)
        try eat(kcal: 900)
        #expect(try ring(now: "2026-09-10T20:00:00+03:00").state == .mess)
    }

    @Test("Counting total carbs instead of net changes the cap from that day on")
    func countingMode() throws {
        try setUp(.maintain, .keto)
        for day in ["2026-09-10", "2026-09-12"] {
            try eat(carbs: 45, protein: 120, fat: 150, fiber: 17, "\(day)T13:00:00+03:00")
        }
        try planner("2026-09-12T12:00:00+03:00").setCarbCountingMode(.total)
        #expect(try ring()[.carbs]?.verdict == .hit)
        #expect(try ring("2026-09-12", now: "2026-09-13T12:00:00+03:00")[.carbs]?.verdict == .mess)
    }
}
