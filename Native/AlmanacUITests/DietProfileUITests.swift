import XCTest

/// Goal → diet → own numbers → another diet, the way a person goes through it.
/// One flow rather than several tests: the store outlives a launch, and each
/// step starts from what the last one saved.
final class DietProfileUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() { continueAfterFailure = false }

    func testAGoalThenADietThenAnotherThatAsksAboutOwnNumbers() {
        openGoalAndDiet()

        // The goal, with the person's own calories.
        let first = app.buttons["goal-set"]
        (first.exists ? first : app.buttons["goal-change"]).tap()
        pick("goal-kind", "Cut")
        type("goal-calories", "2000")
        app.buttons["Save"].tap()
        let calories = app.element("target-calories")
        XCTAssertTrue(app.waitUntil(timeout: 10) { calories.exists && calories.label.contains("At most 2,000 kcal") }, label(calories))

        stopAnyDiet()

        // Zone: the numbers are there before it is chosen, and it says no clinician has read it.
        openDiet("zone")
        let carbs = app.anything("target-carbs")
        XCTAssertTrue(app.reveal(carbs))
        XCTAssertTrue(carbs.label.contains("About 200 g"), carbs.label)
        let question = app.staticTexts["What does 40/30/30 mean?"]
        XCTAssertTrue(app.reveal(question))
        question.tap()
        XCTAssertTrue(app.staticTexts["40 percent of your calories from carbs, 30 percent from protein and 30 percent from fat."]
            .waitForExistence(timeout: 5))
        XCTAssertTrue(app.reveal(app.anything("diet-review-note")))
        start("Start today")
        back(); back()
        XCTAssertTrue(app.waitUntil(timeout: 10) { self.app.element("diet-current").label.contains("Zone") })
        // The page comes back where it was left, with the numbers above the fold.
        XCTAssertTrue(app.reveal(carbs, direction: .down))
        XCTAssertTrue(carbs.label.contains("About 200 g"), carbs.label)
        let usual = app.anything("target-calories")
        XCTAssertTrue(app.reveal(usual, direction: .down))
        XCTAssertTrue(usual.label.contains("At most 2,000 kcal"), "the diet changed the calories: \(usual.label)")

        // Their own protein, which the next diet has to ask about.
        XCTAssertTrue(app.reveal(app.buttons["diet-own"]))
        app.buttons["diet-own"].tap()
        type("own-protein", "170")
        app.buttons["Save"].tap()
        openDiet("low_fat")
        XCTAssertTrue(app.reveal(app.buttons["diet-start"]))
        app.buttons["diet-start"].tap()
        let weight = app.textFields["commit-weight"]
        if weight.waitForExistence(timeout: 3) {
            weight.tap()
            weight.typeText("80")
        }
        choose("Start tomorrow")
        XCTAssertFalse(app.buttons["commit-start"].isEnabled, "it started without asking about the person's own number")
        let keep = app.buttons["Keep"]
        XCTAssertTrue(app.reveal(keep))
        keep.tap()
        app.buttons["commit-start"].tap()
        // Not `diet-start`: with a weight the page has its numbers, and the button is further down.
        XCTAssertTrue(app.waitUntil(timeout: 10) { !self.app.buttons["commit-start"].exists }, "Start did not close the question")
        back(); back()

        // Today is still Zone, and the choice is in the history.
        XCTAssertTrue(app.waitUntil(timeout: 10) { self.app.element("diet-current").label.contains("Zone") })
        XCTAssertTrue(app.reveal(app.staticTexts["Low-Fat starts tomorrow."]))
        XCTAssertTrue(app.reveal(app.buttons["target-history"]))
        app.buttons["target-history"].tap()
        XCTAssertTrue(app.staticText(containing: "Your own Protein number, 170 g, was kept.").waitForExistence(timeout: 10))
    }

    func testTheDietsInArabic() {
        openGoalAndDiet(language: "ar", locale: "ar_SA")
        XCTAssertTrue(app.staticTexts["الهدف"].firstMatch.waitForExistence(timeout: 10))
    }

    // MARK: Helpers

    private func label(_ element: XCUIElement) -> String { element.exists ? element.label : "missing" }

    private func openGoalAndDiet(language: String = "en", locale: String = "en_US") {
        app.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", locale]
        app.launch()
        XCTAssertTrue(app.buttons["tab-settings"].waitForExistence(timeout: 30))
        app.buttons["tab-settings"].tap()
        let row = app.buttons["settings-goal-diet"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        XCTAssertTrue(app.waitUntil(timeout: 10) { self.app.buttons["goal-set"].exists || self.app.buttons["goal-change"].exists })
    }

    /// An earlier run may have left a diet, with their own number or another
    /// diet due tomorrow. Stopping today clears all three.
    private func stopAnyDiet() {
        XCTAssertTrue(app.reveal(app.buttons["diet-choose"]))
        let current = app.anything("diet-current")
        if current.label.contains("No diet") { return }
        XCTAssertTrue(app.reveal(app.buttons["diet-stop"]))
        app.buttons["diet-stop"].tap()
        let today = app.buttons["Stop today"].firstMatch
        XCTAssertTrue(today.waitForExistence(timeout: 5), "stopping a diet did not ask when")
        today.tap()
        XCTAssertTrue(app.waitUntil(timeout: 10) { current.exists && current.label.contains("No diet") }, "the diet did not stop")
    }

    private func openDiet(_ id: String) {
        XCTAssertTrue(app.reveal(app.buttons["diet-choose"]))
        app.buttons["diet-choose"].tap()
        let row = app.buttons["diet-\(id)"]
        XCTAssertTrue(app.reveal(row), "no \(id) in the list")
        row.tap()
    }

    private func start(_ when: String) {
        XCTAssertTrue(app.reveal(app.buttons["diet-start"]))
        app.buttons["diet-start"].tap()
        XCTAssertTrue(app.buttons["commit-start"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["commit-start"].isEnabled, "it can start before anyone said when")
        choose(when)
        app.buttons["commit-start"].tap()
        XCTAssertTrue(app.waitUntil(timeout: 10) { !self.app.buttons["commit-start"].exists })
    }

    private func choose(_ when: String) {
        let option = app.element(labelled: when)
        XCTAssertTrue(option.waitForExistence(timeout: 5), "no \(when)")
        option.tap()
    }

    private func back() { app.navigationBars.buttons.element(boundBy: 0).tap() }

    private func pick(_ picker: String, _ choice: String) {
        XCTAssertTrue(app.reveal(app.buttons[picker]))
        app.buttons[picker].tap()
        let option = app.buttons[choice]
        XCTAssertTrue(option.waitForExistence(timeout: 5), "no \(choice) in \(picker)")
        option.tapLikeAFinger()
        // Checked here, where the tap was, and not a screen later.
        XCTAssertTrue(app.waitUntil(timeout: 5) { self.app.buttons[picker].label.contains(choice) },
                      "\(choice) was tapped and \(picker) reads \(app.buttons[picker].label)")
    }

    /// Replaces what the field holds: an earlier run may have filled it.
    private func type(_ field: String, _ text: String) {
        let box = app.textFields[field]
        XCTAssertTrue(app.reveal(box))
        // The far end of the field puts the cursor after the text, so every
        // delete removes a character; spare deletes at the start do nothing.
        let old = box.value as? String ?? ""
        box.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        box.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count + 4) + text)
        XCTAssertTrue(app.waitUntil(timeout: 5) { box.value as? String == text },
                      "\(field) holds \(box.value ?? "nothing"), not \(text)")
    }
}

private extension XCUIApplication {
    /// `element(_:)` settles on a kind of element when it is called, and falls
    /// back to a button for a row that is not built yet, so a row further down
    /// is never found by scrolling. This asks again on every look.
    func anything(_ identifier: String) -> XCUIElement {
        descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    func staticText(containing text: String) -> XCUIElement {
        descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    func element(labelled text: String) -> XCUIElement {
        descendants(matching: .any).matching(NSPredicate(format: "label == %@", text)).firstMatch
    }
}
