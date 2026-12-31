import Foundation

/// A date or time chosen part by part from lists, as far as it is known.
///
/// Written only once every part its precision needs is chosen, in the same text
/// `PartialDateTime` and `profile.dateOfBirth` store, so a date cannot be
/// mistyped into one the app cannot read (owner, 2026-12-30). A birthday typed
/// "12/03/1990" used to be saved, and quietly switched the calorie target off.
///
/// Gregorian, like every date Almanac stores and shows.
public struct DateParts: Sendable, Hashable {
    public enum BirthdayProblem: Sendable, Hashable { case incomplete, afterToday }

    public var year: Int? { didSet { dropImpossibleDay() } }
    public var month: Int? { didSet { dropImpossibleDay() } }
    public var day: Int?
    public var hour: Int?
    public var minute: Int?
    public var second: Int?
    /// "Z", "+03:00", or empty when none is stated.
    public var offset = ""

    public init() {}

    /// Nil for anything that is not a date as Almanac stores one.
    public init?(text: String) {
        guard let precision = TimePrecision.allCases.first(where: {
            $0 != .unknown && PartialDateTime.shapeMatches(text, $0)
        }) else { return nil }
        let local = PartialDateTime.localText(text)
        let numbers = local.split(whereSeparator: { "-T:.".contains($0) }).compactMap { Int($0) }
        func part(_ index: Int) -> Int? {
            index < precision.rank && index < numbers.count ? numbers[index] : nil
        }
        year = part(0); month = part(1); day = part(2)
        hour = part(3); minute = part(4); second = part(5)
        offset = String(text.dropFirst(local.count))
    }

    /// Nothing chosen at all, which is an answer: the date is not known.
    public var isEmpty: Bool {
        [year, month, day, hour, minute, second].allSatisfy { $0 == nil }
    }

    /// The days the chosen month has. With no year chosen, 29 February stays
    /// open.
    public var days: ClosedRange<Int> {
        switch month {
        case 4, 6, 9, 11: return 1...30
        case 2:
            guard let year else { return 1...29 }
            return 1...(year % 4 == 0 && (year % 100 != 0 || year % 400 == 0) ? 29 : 28)
        default: return 1...31
        }
    }

    /// Cleared rather than moved to the 28th or 30th: the person chooses it.
    private mutating func dropImpossibleDay() {
        if let day, !days.contains(day) { self.day = nil }
    }

    /// Nil until everything `precision` needs is chosen.
    public func text(_ precision: TimePrecision) -> String? {
        let parts = [year, month, day, hour, minute, second].prefix(precision.rank)
        guard precision != .unknown, parts.allSatisfy({ $0 != nil }) else { return nil }
        let separators = ["", "-", "-", "T", ":", ":"]
        let text = zip(parts, separators).enumerated().map { index, part in
            part.1 + String(format: index == 0 ? "%04d" : "%02d", part.0 ?? 0)
        }.joined()
        return precision.rank >= TimePrecision.hour.rank ? text + offset : text
    }

    /// Whether the lists still say what they opened with for `stored`. Then it
    /// is kept as it is: a birthday typed as "1990" before there were lists, or
    /// one that cannot be read, must not stop the rest of a form being saved.
    public func isUnchanged(from stored: String?) -> Bool {
        self == (stored.flatMap { DateParts(text: $0) } ?? DateParts())
    }

    // MARK: - Birthdays

    /// `today` as "2026-12-30".
    public func birthdayProblem(today: String) -> BirthdayProblem? {
        if isEmpty { return nil }
        guard let text = text(.day) else { return .incomplete }
        return text > today ? .afterToday : nil
    }

    // MARK: - What the lists offer

    /// This year and the ones before it, newest first.
    public static func years(today: String, back: Int = 120) -> [Int] {
        guard let year = Int(today.prefix(4)) else { return [] }
        return (0...back).map { year - $0 }
    }

    /// The same, with the year already stored, so a list never opens without
    /// the value it holds.
    public func years(today: String, back: Int = 120) -> [Int] {
        let years = Self.years(today: today, back: back)
        guard let year, !years.contains(year) else { return years }
        return (years + [year]).sorted(by: >)
    }

    /// Every offset from UTC in use, west to east.
    public static let offsets = [
        "-12:00", "-11:00", "-10:00", "-09:30", "-09:00", "-08:00", "-07:00", "-06:00", "-05:00", "-04:00",
        "-03:30", "-03:00", "-02:30", "-02:00", "-01:00", "Z", "+01:00", "+02:00", "+03:00", "+03:30", "+04:00",
        "+04:30", "+05:00", "+05:30", "+05:45", "+06:00", "+06:30", "+07:00", "+08:00", "+08:45", "+09:00",
        "+09:30", "+10:00", "+10:30", "+11:00", "+12:00", "+12:45", "+13:00", "+13:45", "+14:00",
    ]
}
