import Foundation

/// A workout's active calories: what it cost above rest. Always an estimate.
public struct WorkoutCalories: Sendable, Hashable {
    public enum Source: Sendable, Hashable { case appleHealth, heartRate, effort }

    public let kilocalories: Double
    public let source: Source
}

/// One number per workout from the best source there is, never a sum of them.
/// The order, the formulas and their limits: `docs/features/training.md`.
public struct WorkoutCalorieEstimator: Sendable {
    private let db: Database
    private let targets: TargetReader

    public init(db: Database, timeModel: TimeModel) {
        self.db = db
        self.targets = TargetReader(db: db, timeModel: timeModel)
    }

    /// Nil when something it needs is missing, or when this is likely the same
    /// workout as one imported that day, which already has its own number.
    public func calories(for session: WorkoutSessionEntry) throws -> WorkoutCalories? {
        if let recorded = session.healthActiveKcal { return WorkoutCalories(kilocalories: recorded, source: .appleHealth) }
        guard let weight = try targets.currentWeight(on: LogicalDay(session.date)), try !isLikelyImported(session) else { return nil }
        if let kcal = try fromHeartRate(session, weight: weight) {
            return WorkoutCalories(kilocalories: Self.rounded(kcal), source: .heartRate)
        }
        // Part of a workout's time would be part of its calories, shown as all of them.
        guard let took = try WorkoutBoutStore(db: db).timeAndEffort(of: session), took.isWhole, took.minutes > 0,
              let mets = took.effort.flatMap(Self.mets(effort:)) else { return nil }
        return WorkoutCalories(kilocalories: Self.rounded((mets - 1) * weight * Double(took.minutes) / 60), source: .effort)
    }

    /// An estimate from a formula is not good to the calorie.
    private static func rounded(_ kcal: Double) -> Double { (kcal / 10).rounded() * 10 }

    // MARK: - Effort

    /// WHO, "GPAQ Analysis Guide", p. 3: 4 METs for moderate activity, 8 for
    /// vigorous, and 1 MET is 1 kcal per kg per hour. CDC, "How to Measure
    /// Physical Activity Intensity": 5 or 6 out of 10 is moderate, 7 and up
    /// vigorous. Neither gives a figure for light activity, so there is none.
    static func mets(effort: Int) -> Double? {
        switch effort {
        case 5...6: return 4
        case 7...10: return 8
        default: return nil
        }
    }

    // MARK: - Heart rate

    /// Every exercise must say its heart rate and its time: an average over part
    /// of a workout says nothing about the rest of it. One skipped that day has
    /// neither, and was not part of it.
    private func fromHeartRate(_ session: WorkoutSessionEntry, weight: Double) throws -> Double? {
        let bouts = try WorkoutBoutStore(db: db).bouts(sessionId: session.id).filter { !$0.wasSkippedForSession }
        let profile = try ProfileStore(db: db).profile()
        guard !bouts.isEmpty, let age = GoalTargetBuilder(effectiveDate: session.date, goal: .maintain, referenceDate: session.date)
            .ageYears(from: profile.dateOfBirth, to: session.date) else { return nil }
        let sex = BiologicalSex.parse(profile.biologicalSex)
        var total = 0.0
        for bout in bouts {
            let wholeSession = bouts.count == 1 ? session.durationMinutes.map(Double.init) : nil
            guard let bpm = bout.avgHeartRate, let minutes = bout.elapsedSeconds.map({ $0 / 60 }) ?? wholeSession, minutes > 0,
                  let perMinute = Keytel2005.kilocaloriesPerMinute(heartRate: Double(bpm), weightKg: weight, age: age, sex: sex)
            else { return nil }
            total += (perMinute - weight / 60) * minutes
        }
        return total
    }

    // MARK: - Counting once

    /// The Health import joins a workout to the one logged by hand when it can.
    /// When the import came first, or the log has no times, there are two rows
    /// for what may be one workout, and the imported one has the number.
    private func isLikelyImported(_ session: WorkoutSessionEntry) throws -> Bool {
        guard session.healthKitUUID == nil else { return false }
        let imported = try WorkoutSessionStore(db: db).sessions(date: session.date).filter { $0.healthKitUUID != nil }
        guard !imported.isEmpty else { return false }
        guard let window = Self.window(session), window.end > window.start else { return true }
        return WorkoutHealthKitMatcher.match(sessionStart: window.start, sessionEnd: window.end,
                                             candidates: imported.compactMap(Self.window)) != nil
    }

    static func window(_ session: WorkoutSessionEntry) -> HealthKitWorkoutSample? {
        let format = ISO8601DateFormatter()
        guard let start = session.startTimestamp.flatMap(format.date(from:)),
              let end = session.endTimestamp.flatMap(format.date(from:)) else { return nil }
        return HealthKitWorkoutSample(externalID: String(session.id), start: start, end: end)
    }
}

/// Keytel LR, Goedecke JH, Noakes TD, et al. "Prediction of energy expenditure
/// from heart rate monitoring during submaximal exercise". J Sports Sci
/// 2005;23(3):289–97. The equation without VO2max.
///
/// It gives everything the body uses, rest included. The study was 115 people
/// who exercise regularly, on treadmills and bikes; outside its ages, weights and
/// heart rates there is no answer.
enum Keytel2005 {
    static let ages = 19.0...53.0
    static let weights = 47.0...116.0
    /// The lightest stage was 41 % of VO2max, about 60 % of the group's mean
    /// maximum heart rate of 187. Below it the straight line reads far too high.
    static let lowestHeartRate = 110.0

    static func kilocaloriesPerMinute(heartRate: Double, weightKg: Double, age: Double, sex: BiologicalSex) -> Double? {
        guard ages.contains(age), weights.contains(weightKg), heartRate >= lowestHeartRate else { return nil }
        let kilojoules: Double
        switch sex {
        case .male: kilojoules = -55.0969 + 0.6309 * heartRate + 0.1988 * weightKg + 0.2017 * age
        case .female: kilojoules = -20.4022 + 0.4472 * heartRate - 0.1263 * weightKg + 0.074 * age
        case .other, .notSet: return nil
        }
        return kilojoules / 4.184
    }
}
