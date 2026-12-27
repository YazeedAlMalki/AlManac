import Foundation

/// An amount eaten, and which way it could be wrong.
public struct IntakeAmount: Sendable, Hashable {
    public internal(set) var amount = 0.0
    /// The least it can be. Under `amount` when a food's fiber is not known, so
    /// some of the carbs counted as net may not be.
    public internal(set) var least = 0.0
    /// A food had no number, so it can be more than `amount`.
    public internal(set) var canBeMore = false

    public var canBeLess: Bool { least < amount }
    public var isComplete: Bool { !canBeMore && !canBeLess }

    mutating func add(_ value: Double?, atLeast least: Double? = nil) {
        guard let value else { return canBeMore = true }
        amount += value
        self.least += least ?? value
    }

    /// Part of a food's number is known, and the rest is not.
    mutating func add(knownPart: Double) {
        add(knownPart)
        canBeMore = true
    }
}

/// What one nutrition day holds, food and drinks together.
public struct DayIntake: Sendable, Hashable {
    /// Something with calories, or some food, was logged.
    public internal(set) var hasEntries = false
    public internal(set) var calories = IntakeAmount()
    public internal(set) var protein = IntakeAmount()
    public internal(set) var fat = IntakeAmount()
    public internal(set) var fiber = IntakeAmount()
    /// Fiber included.
    public internal(set) var totalCarbs = IntakeAmount()
    /// Total less fiber. When a food's fiber is unknown, the net carbs its source
    /// states; failing that its total carbs, all of which might be fiber, so
    /// nothing to `least`.
    public internal(set) var netCarbs = IntakeAmount()

    /// A day with nothing logged.
    public init() {}

    public func amount(of kind: TargetKind, netCarbs countsNet: Bool = false) -> IntakeAmount {
        switch kind {
        case .calories: return calories
        case .carbs: return countsNet ? netCarbs : totalCarbs
        case .protein: return protein
        case .fat: return fat
        case .fiber: return fiber
        }
    }
}

/// Adds up nutrition days.
///
/// A nutrition day is the logical day, except that anything eaten in a
/// religious fast's night (Maghrib to the next Fajr) belongs to the day of the
/// fast. So suhoor at 04:30 counts for the day before, once, and not for the
/// logical day that began at 04:00.
public struct DayIntakeReader: Sendable {
    private let db: Database
    private let timeModel: TimeModel

    public init(db: Database, timeModel: TimeModel) {
        self.db = db
        self.timeModel = timeModel
    }

    /// The nutrition day an instant belongs to.
    public func day(of instant: Date) throws -> LogicalDay {
        Self.day(of: instant, nights: try nights(), timeModel: timeModel)
    }

    /// The sessions of a nutrition day. One done in a fast's night belongs to the
    /// day of the fast; any other keeps the date it was logged for.
    func sessions(on day: LogicalDay) throws -> [WorkoutSessionEntry] {
        let nights = try nights(), format = ISO8601DateFormatter(), store = WorkoutSessionStore(db: db)
        // A night runs into the next logical day.
        return try [day, timeModel.day(after: day)].compactMap { $0 }.flatMap { try store.sessions(date: $0.value) }.filter { session in
            let start = session.startTimestamp.flatMap(format.date(from:))
            return (start.flatMap { Self.night(of: $0, nights: nights) } ?? LogicalDay(session.date)) == day
        }
    }

    public func intake(on day: LogicalDay) throws -> DayIntake {
        try intakes(from: day, through: day)[day] ?? DayIntake()
    }

    /// Every day in the range that has something logged.
    public func intakes(from first: LogicalDay, through last: LogicalDay) throws -> [LogicalDay: DayIntake] {
        guard let start = timeModel.start(of: first), let end = timeModel.bounds(of: last)?.end else { return [:] }
        let nights = try nights()
        // The last day's night can run past its logical day.
        let until = nights.filter { $0.date == last.value }.map(\.endTimestamp).reduce(end, max)
        let range = DateRange(start: start, end: until).utcTextBounds
        var days: [LogicalDay: DayIntake] = [:]
        func add(to day: LogicalDay, _ change: (inout DayIntake) -> Void) {
            guard day >= first, day <= last else { return }
            change(&days[day, default: DayIntake()])
        }

        let catalog = NutritionCatalog(db: db)
        var known: [SourceIdentifier: [NutrientValue]] = [:]
        for placed in try NutritionLogStore(db: db).logged(from: range.start, to: range.end) {
            // A meal known only to the day belongs to that date, not to the
            // logical day its midnight falls in.
            let day: LogicalDay
            if placed.occurrence.precision == .day {
                day = LogicalDay(String(placed.occurrence.text.prefix(10)))
            } else if let eaten = placed.occurrence.span?.start {
                day = Self.day(of: eaten, nights: nights, timeModel: timeModel)
            } else { continue }
            let ref = placed.entry.foodRef
            let values = try known[ref] ?? catalog.values(for: ref, basis: .per100g)
            known[ref] = values
            add(to: day) { $0.add(values, grams: placed.entry.grams) }
        }
        for entry in try HydrationStore(db: db).logs(from: range.start, to: range.end) {
            guard let drunk = entry.loggedAt.span?.start, let drink = entry.drink, drink.caloriesKcal > 0 else { continue }
            add(to: Self.day(of: drunk, nights: nights, timeModel: timeModel)) { $0.add(drink) }
        }
        return days
    }

    private func nights() throws -> [NutritionWindow] {
        try NutritionWindowStore(db: db).windows(ofType: .nightNutritionWindow)
    }

    private static func day(of instant: Date, nights: [NutritionWindow], timeModel: TimeModel) -> LogicalDay {
        night(of: instant, nights: nights) ?? timeModel.logicalDay(instant)
    }

    /// The day of the fast whose night an instant falls in.
    private static func night(of instant: Date, nights: [NutritionWindow]) -> LogicalDay? {
        nights.first { instant >= $0.startTimestamp && instant < $0.endTimestamp }.map { LogicalDay($0.date) }
    }
}

extension DayIntake {
    mutating func add(_ values: [NutrientValue], grams: Double?) {
        hasEntries = true
        func amount(_ id: String) -> Double? {
            grams.flatMap { grams in values.first { $0.nutrientID == id }?.scaled(toGrams: grams) }
        }
        let carbs = grams.flatMap { grams in
            GeneralAtwater.totalCarbohydrateGrams(from: values, basis: .per100g).map { $0 * grams / 100 }
        }
        let fibre = amount("fibre_total_dietary")
        calories.add(grams.flatMap { grams in
            EnergyEstimate.preferred(from: values, basis: .per100g)?.scaled(toGrams: grams).kilocalories
        })
        protein.add(amount("protein"))
        fat.add(amount("fat_total"))
        fiber.add(fibre)
        let stated = grams.flatMap { grams in
            GeneralAtwater.availableCarbohydrateGrams(from: values, basis: .per100g).map { $0 * grams / 100 }
        }
        if carbs == nil, let stated { totalCarbs.add(knownPart: stated) } else { totalCarbs.add(carbs) }
        if fibre == nil, let stated {
            netCarbs.add(stated)
        } else {
            netCarbs.add(carbs.map { max(0, $0 - (fibre ?? 0)) }, atLeast: fibre == nil ? 0 : nil)
        }
    }

    /// A drink states calories and perhaps sugar. Sugar is carbohydrate; when it
    /// leaves more than 20 kcal unexplained (a latte's milk), the rest could be
    /// any of the three.
    mutating func add(_ drink: DrinkAttachment) {
        hasEntries = true
        calories.add(drink.caloriesKcal)
        let sugar = drink.sugarG ?? 0
        totalCarbs.add(sugar)
        netCarbs.add(sugar)
        if drink.caloriesKcal - sugar * GeneralAtwater.carbohydrateKilocaloriesPerGram > 20 {
            for part in [\DayIntake.protein, \.fat, \.totalCarbs, \.netCarbs] { self[keyPath: part].canBeMore = true }
        }
    }
}
