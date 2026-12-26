import XCTest

/// Settings → Nutrition ring: nothing is filled in or suggested, and what is
/// saved is still there on the next visit.
final class NutritionRingUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() { continueAfterFailure = false }

    func testLimitsAreTypedInAndKept() {
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        openLimits()
        let hit = app.textFields["ring-hit"], off = app.textFields["ring-off"]
        XCTAssertTrue(hit.waitForExistence(timeout: 10))

        // Off must be larger than hit.
        replace(hit, with: "20")
        replace(off, with: "10")
        XCTAssertFalse(app.buttons["ring-save"].isEnabled, "a limit that is off before it is a hit was accepted")
        replace(off, with: "40")
        app.buttons["ring-save"].tap()
        XCTAssertTrue(app.staticTexts["ring-saved"].waitForExistence(timeout: 5))

        app.navigationBars.buttons.element(boundBy: 0).tap()
        openLimits()
        XCTAssertTrue(app.waitUntil(timeout: 10) { hit.exists && hit.value as? String == "20" }, "\(hit.value ?? "")")
        XCTAssertEqual(off.value as? String, "40")
    }

    private func openLimits() {
        XCTAssertTrue(app.buttons["tab-settings"].waitForExistence(timeout: 30))
        app.buttons["tab-settings"].tap()
        let row = app.buttons["settings-nutrition-ring"]
        XCTAssertTrue(app.reveal(row))
        row.tap()
    }

    private func replace(_ field: XCUIElement, with text: String) {
        field.tap()
        if let old = field.value as? String, old != field.placeholderValue {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count))
        }
        field.typeText(text)
    }
}
