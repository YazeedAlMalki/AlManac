import Foundation
import Testing
@testable import AlmanacCore

@Suite("A date chosen from lists")
struct DatePartsTests {
    private func parts(_ year: Int?, _ month: Int?, _ day: Int?) -> DateParts {
        var parts = DateParts()
        parts.year = year; parts.month = month; parts.day = day
        return parts
    }

    @Test("A stored date fills the lists and comes back the same")
    func roundTrip() {
        for (text, precision) in [("1990", TimePrecision.year), ("1990-03", .month), ("1990-03-07", .day),
                                  ("2026-09-08T10", .hour), ("2026-09-08T10:05", .minute),
                                  ("2026-09-08T10:05+03:00", .minute), ("2026-09-08T10:05:09Z", .instant),
                                  ("2026-09-08T10:05:09-04:30", .instant)] {
            #expect(DateParts(text: text)?.text(precision) == text, "\(text)")
        }
    }

    @Test("Text that is not a date is refused, not half read")
    func unreadable() {
        for text in ["", "12/03/1990", "1990-3-7", "1990-13-01", "1990-02-30", "March 1990"] {
            #expect(DateParts(text: text) == nil, "\(text)")
        }
    }

    @Test("Nothing is written until every part it needs is chosen")
    func incomplete() {
        #expect(parts(1990, 3, nil).text(.day) == nil)
        #expect(parts(1990, 3, nil).text(.month) == "1990-03")
        #expect(parts(nil, 3, 7).text(.day) == nil)
        #expect(parts(1990, 3, 7).text(.unknown) == nil)
        #expect(parts(nil, nil, nil).isEmpty)
        #expect(!parts(nil, 3, nil).isEmpty)
    }

    @Test("Only days the month has are offered")
    func days() {
        #expect(parts(2023, 2, nil).days == 1...28)
        #expect(parts(2024, 2, nil).days == 1...29)
        #expect(parts(nil, 2, nil).days == 1...29)
        #expect(parts(2024, 4, nil).days == 1...30)
        #expect(parts(nil, nil, nil).days == 1...31)
        #expect(parts(1900, 2, nil).days == 1...28)
        #expect(parts(2000, 2, nil).days == 1...29)
    }

    @Test("A day the new month does not have has to be chosen again, never moved")
    func dayIsNotMoved() {
        var date = parts(2024, 1, 31)
        date.month = 2
        #expect(date.day == nil)
        var leap = parts(2024, 2, 29)
        leap.year = 2023
        #expect(leap.day == nil)
        var kept = parts(2024, 1, 29)
        kept.month = 2
        #expect(kept.day == 29)
    }

    @Test("A birthday is complete, or empty, and never after today")
    func birthday() {
        #expect(parts(1990, 3, 7).birthdayProblem(today: "2026-12-30") == nil)
        #expect(parts(nil, nil, nil).birthdayProblem(today: "2026-12-30") == nil)
        #expect(parts(1990, nil, 7).birthdayProblem(today: "2026-12-30") == .incomplete)
        #expect(parts(2026, 12, 31).birthdayProblem(today: "2026-12-30") == .afterToday)
        #expect(parts(2026, 12, 30).birthdayProblem(today: "2026-12-30") == nil)
    }

    @Test("Lists left as they opened keep what was stored, however it was typed")
    func unchanged() throws {
        for stored in ["1990-03-07", "1990-03", "1990"] {
            #expect(try #require(DateParts(text: stored)).isUnchanged(from: stored), "\(stored)")
        }
        #expect(parts(nil, nil, nil).isUnchanged(from: "12/03/1990"), "it cannot be read, so the lists open empty")
        #expect(parts(nil, nil, nil).isUnchanged(from: nil))
        #expect(!parts(nil, nil, nil).isUnchanged(from: "1990"), "clearing the year is a change")
        #expect(!parts(1990, 3, nil).isUnchanged(from: "1990"))
        #expect(!parts(1990, 3, 7).isUnchanged(from: nil))
    }

    @Test("The years run from this one back, and always hold the one stored")
    func years() {
        #expect(DateParts.years(today: "2026-12-30", back: 3) == [2026, 2025, 2024, 2023])
        #expect(parts(1890, 1, 1).years(today: "2026-12-30", back: 1) == [2026, 2025, 1890])
        #expect(parts(2030, 1, 1).years(today: "2026-12-30", back: 1) == [2030, 2026, 2025])
    }

    @Test("Offsets include the half-hour ones, each as a stored date spells it")
    func offsets() {
        #expect(DateParts.offsets.first == "-12:00" && DateParts.offsets.last == "+14:00")
        for offset in ["Z", "+03:00", "+05:30", "+05:45", "-03:30"] {
            #expect(DateParts.offsets.contains(offset), "\(offset)")
        }
        for offset in DateParts.offsets {
            #expect(DateParts(text: "2026-09-08T10:05:09" + offset)?.offset == offset)
        }
    }
}
