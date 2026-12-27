import XCTest

/// "Day X of 21" beside the readiness score, for as long as the baseline is
/// still being learned (§9.7).
///
/// The count itself is pinned in core (`ReadinessBaselineServiceTests`: 20, 21,
/// then none). What only a screen can show is that the label is there, that the
/// larger text sizes say "Preliminary" as well, and that both name the same day.
///
/// The simulator's database is shared, so other suites' days count too: the test
/// asks for at least the four days it plants, never for an exact number.
final class ReadinessCalibrationLabelUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
    }

    func testBothSizesNameTheSameCalibrationDay() throws {
        openTodayWithFourDays()
        let day = try calibrationDay("Day ([0-9]+) of 21")
        XCTAssertTrue((4...21).contains(day), "four days are planted and calibration ends at 21, but it says day \(day)")
        XCTAssertFalse(app.staticTexts.allElementsBoundByIndex.contains { $0.label.hasPrefix("Preliminary") })

        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        openTodayWithFourDays()
        XCTAssertEqual(try calibrationDay("Preliminary · day ([0-9]+) of 21"), day)
    }

    private func openTodayWithFourDays() {
        XCTAssertTrue(app.seedVitals("rhr=52@-3,hrv=55@-3,rhr=52@-2,hrv=55@-2,rhr=52@-1,hrv=55@-1,rhr=51@0,hrv=53@0"),
                      "the app refused to open")
        let today = app.buttons["tab-today"]
        XCTAssertTrue(today.waitForExistence(timeout: 10), "the Today destination is missing")
        if !today.isSelected { today.tap() }
        XCTAssertTrue(app.staticTexts["readiness-score"].waitForExistence(timeout: 10), "the planted readings gave no score")
    }

    /// The day the label names. Skips on a simulator that already holds more
    /// than 21 valid days, where there is rightly no label.
    private func calibrationDay(_ pattern: String) throws -> Int {
        let label = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", pattern)).firstMatch
        guard label.waitForExistence(timeout: 10) else {
            let shown = app.staticTexts.allElementsBoundByIndex.map(\.label)
            if ProcessInfo.processInfo.environment["CI"] == nil, !shown.contains(where: { $0.contains("of 21") }) {
                throw XCTSkip("this simulator may hold more than 21 valid days; erase it to run this test. Visible: \(shown)")
            }
            XCTFail("no calibration label; visible: \(shown)")
            return 0
        }
        let text = label.label, range = NSRange(text.startIndex..., in: text)
        let match = try XCTUnwrap(NSRegularExpression(pattern: pattern).firstMatch(in: text, range: range))
        return try XCTUnwrap(Int(text[XCTUnwrap(Range(match.range(at: 1), in: text))]))
    }
}
