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
        // Command-A selects the old text wherever the cursor is. A tap does not
        // settle that: in a field being edited it can put the cursor in front of
        // a short number, where deletes remove nothing (GitHub, iOS 26.5).
        let old = field.value as? String ?? ""
        if field.value(forKey: "hasKeyboardFocus") as? Bool != true {
            field.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        }
        field.typeKey("a", modifierFlags: .command)
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count + 4) + text)
        XCTAssertTrue(app.waitUntil(timeout: 5) { field.value as? String == text },
                      "the field holds \(field.value ?? "nothing"), not \(text)")
    }
}
