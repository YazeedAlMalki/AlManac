import XCTest

/// Values a person could get wrong by typing are chosen, or typed with − / +
/// and limits (owner, 2026-12-30): the birthday, height and sports in Profile,
/// a report's date, and the numbers of a drink of their own.
final class GuidedEntryUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    /// The simulator's profile is shared with the other suites, so what was
    /// there is put back at the end.
    func testBirthdayHeightAndSportsAreChosenAndKept() {
        launch()
        app.openProfile()
        let height = number("profile-height")
        let before = ["year", "month", "day"].map { chosen("birthday-\($0)") }
        let heightBefore = height.value as? String ?? ""
        if app.reveal(app.staticTexts["sport-Padel"], maxSwipes: 4) { app.buttons["sport-remove-Padel"].tap() }

        pick("birthday-year", "2024")
        pick("birthday-month", "January")
        pick("birthday-day", "31")
        // February has no 31st: the day is asked for again, never moved.
        pick("birthday-month", "February")
        XCTAssertEqual(chosen("birthday-day"), "Choose", "31 February was kept, or moved to another day")
        app.buttons["Save"].tap()
        dismissAlert(containing: "Choose the year, month and day of birth")
        pick("birthday-day", "29")

        replace("profile-height", with: "1750")
        XCTAssertTrue(app.staticTexts["Enter a number from 50 to 250."].waitForExistence(timeout: 5),
                      "a height of 1750 cm is not questioned while it is typed")
        app.buttons["Save"].tap()
        dismissAlert(containing: "Height (cm)")
        replace("profile-height", with: "175")
        press("profile-height", "Increment")
        XCTAssertEqual(number("profile-height").value as? String, "176", "+ did not add a centimeter")
        press("profile-height", "Decrement")
        press("profile-height", "Decrement")
        XCTAssertEqual(number("profile-height").value as? String, "174", "− did not take a centimeter off")

        pick("sport-add", "Padel")
        XCTAssertTrue(app.reveal(app.staticTexts["sport-Padel"]), "the chosen sport is not listed")

        app.buttons["Save"].tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.openProfile()
        XCTAssertEqual(["year", "month", "day"].map { chosen("birthday-\($0)") }, ["2024", "February", "29"])
        XCTAssertEqual(number("profile-height").value as? String, "174")
        XCTAssertTrue(app.reveal(app.staticTexts["sport-Padel"]), "the sport was not saved")

        app.buttons["sport-remove-Padel"].tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { !self.app.staticTexts["sport-Padel"].exists }, "the sport was not removed")
        for (part, value) in zip(["year", "month", "day"], before) { pick("birthday-\(part)", value) }
        replace("profile-height", with: heightBefore == "—" ? "" : heightBefore)
        app.buttons["Save"].tap()
        XCTAssertFalse(app.alerts.firstMatch.waitForExistence(timeout: 2), "the profile could not be put back")
    }

    /// A birthday and a height entered and left without Save were gone without a
    /// word (owner, 2026-12-31). Now Back and the tabs ask, and looking at one
    /// of Profile's own rows keeps what was typed.
    func testProfileAsksBeforeDroppingWhatWasTyped() {
        launch()
        app.openProfile()
        let before = number("profile-height").value as? String ?? ""
        let typed = before == "181" ? "182" : "181"
        let back = app.navigationBars["Profile"].buttons.element(boundBy: 0)
        replace("profile-height", with: typed)
        putKeyboardAway()

        back.tap()
        answerUnsaved("Keep editing")
        XCTAssertEqual(number("profile-height").value as? String, typed, "Keep editing lost the height")

        // Save from the question refuses what Save refuses, and stays.
        replace("profile-height", with: "1750")
        putKeyboardAway()
        back.tap()
        answerUnsaved("Save")
        dismissAlert(containing: "Height (cm)")
        XCTAssertTrue(app.navigationBars["Profile"].exists, "left Profile with a height that was not saved")
        replace("profile-height", with: typed)
        putKeyboardAway()

        let row = app.buttons["Shifts & rhythm"]
        XCTAssertTrue(app.reveal(row, direction: .down))
        row.tapLikeAFinger()
        XCTAssertTrue(app.navigationBars["Shifts & rhythm"].waitForExistence(timeout: 10))
        // Leaving from there would drop it too.
        app.buttons["tab-today"].tap()
        answerUnsaved("Keep editing")
        app.navigationBars["Shifts & rhythm"].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["Profile"].waitForExistence(timeout: 10))
        XCTAssertEqual(number("profile-height").value as? String, typed, "looking at the shifts lost the height")

        app.buttons["tab-today"].tap()
        answerUnsaved("Discard changes")
        XCTAssertTrue(app.navigationBars["Profile"].waitForNonExistence(timeout: 10), "the tab did not open")
        // Settings is as it was left, with Profile open.
        app.buttons["tab-settings"].tap()
        XCTAssertTrue(app.navigationBars["Profile"].waitForExistence(timeout: 10))
        XCTAssertEqual(number("profile-height").value as? String, before, "Discard changes saved the height")

        replace("profile-height", with: typed)
        putKeyboardAway()
        back.tap()
        answerUnsaved("Save")
        XCTAssertTrue(app.navigationBars["Profile"].waitForNonExistence(timeout: 10), "Save did not go back")
        app.openProfile()
        XCTAssertEqual(number("profile-height").value as? String, typed, "Save did not keep the height")

        replace("profile-height", with: before == "—" ? "" : before)
        app.buttons["Save"].tap()
        XCTAssertTrue(app.buttons["Saved"].waitForExistence(timeout: 10), "nothing says it was saved")
        back.tap()
        XCTAssertTrue(app.navigationBars["Profile"].waitForNonExistence(timeout: 10), "asked with nothing to save")
    }

    private func answerUnsaved(_ answer: String) {
        let alert = app.alerts["Save your changes?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 10), "Profile was left without asking about the unsaved height")
        alert.buttons[answer].tap()
        XCTAssertTrue(alert.waitForNonExistence(timeout: 5), "the question stayed open")
    }

    func testTheProfileControlsInArabic() {
        launch(language: "ar", locale: "ar_SA")
        openProfileInArabic()
        XCTAssertTrue(app.reveal(app.buttons["birthday-year"]))
        pick("birthday-year", "٢٠٢٤")
        pick("birthday-month", "فبراير")
        pick("birthday-day", "٢٩")
        replace("profile-height", with: "175")
        press("profile-height", "Increment")
        XCTAssertEqual(number("profile-height").value as? String, "١٧٦")
        XCTAssertTrue(app.reveal(app.buttons["sport-add"]))
        app.buttons["sport-add"].tap()
        XCTAssertTrue(app.buttons["البادل"].waitForExistence(timeout: 5), "the list of sports is not in Arabic")
        app.buttons["اختر"].firstMatch.tap()
        // Nothing is saved.
    }

    /// Only the parts the precision needs are asked for, and a half-chosen
    /// date is refused.
    func testAReportDateIsChosenPartByPart() {
        launch()
        open("Laboratory")
        app.buttons["New report"].tap()
        pick("lab-date-precision", "Month")
        XCTAssertTrue(app.buttons["lab-date-month"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["lab-date-day"].exists, "a day is asked for when only the month is known")
        pick("lab-date-year", "2026")
        app.buttons["Save"].tap()
        dismissAlert(containing: "Choose every part of the date")
        app.buttons["Cancel"].tap()
    }

    /// The boxes a report's numbers go in are still typed, and refused Arabic
    /// digits. The value is good and the bound is not, so only the bound is
    /// questioned. No result is saved, only a report without a name.
    func testALaboratoryNumberIsReadInArabicDigits() {
        launch()
        open("Laboratory")
        app.buttons["New report"].tap()
        let editor = app.navigationBars["New report"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        editor.buttons["Save"].tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { !editor.exists }, "the report was not saved")
        let report = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "0 results")).firstMatch
        XCTAssertTrue(app.reveal(report), "the new report is not listed")
        report.tap()
        let add = app.buttons["Add result"]
        XCTAssertTrue(app.reveal(add))
        add.tap()
        for (field, text) in [("Test name on report", "Glucose"), ("Value (e.g. 16.27)", "١٦٫٢٧"),
                              ("Lower bound, if stated", "x")] {
            let box = app.textFields[field]
            XCTAssertTrue(app.reveal(box), "no \(field)")
            box.tap()
            box.typeText(text)
        }
        app.navigationBars["Add result"].buttons["Save"].tap()
        dismissAlert(containing: "lower reference bound")
        app.navigationBars["Add result"].buttons["Cancel"].tap()
    }

    /// A number pad has no key that puts it away, so it stayed over the rest of
    /// the form. One button, though a form can hold five number fields.
    func testTheNumberKeyboardIsPutAwayWithDone() {
        launch()
        app.openProfile()
        // Not the height already saved, or there is nothing to ask about.
        let typed = number("profile-height").value as? String == "175" ? "176" : "175"
        replace("profile-height", with: typed)
        putKeyboardAway()
        XCTAssertEqual(number("profile-height").value as? String, typed, "Done changed the number")
        // Nothing is saved. The same in a sheet, with five number fields.
        app.navigationBars.buttons.element(boundBy: 0).tap()
        answerUnsaved("Discard changes")
        open("Hydration")
        let log = app.buttons["Log a drink"]
        XCTAssertTrue(app.reveal(log))
        log.tap()
        let add = app.buttons["Add your own drink"]
        XCTAssertTrue(app.reveal(add))
        add.tap()
        replace("custom-drink-calories", with: "100")
        replace("custom-drink-sodium", with: "20")
        putKeyboardAway()
        XCTAssertEqual(number("custom-drink-sodium").value as? String, "20")
        app.navigationBars["New drink"].buttons["Cancel"].tap()
    }

    private func putKeyboardAway() {
        XCTAssertTrue(app.waitUntil(timeout: 5) { self.app.keyboards.count == 1 }, "no keyboard to put away")
        let done = app.buttons.matching(identifier: "keyboard-done")
        XCTAssertTrue(done.firstMatch.waitForExistence(timeout: 5), "the number keyboard has no Done")
        XCTAssertEqual(done.count, 1, "more than one Done above the keyboard")
        done.firstMatch.tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { self.app.keyboards.count == 0 }, "the keyboard stayed open")
    }

    /// It used to be saved as a drink with no calories.
    func testAMistypedNumberIsRefusedNotSavedAsZero() {
        launch()
        open("Hydration")
        let log = app.buttons["Log a drink"]
        XCTAssertTrue(app.reveal(log))
        log.tap()
        let add = app.buttons["Add your own drink"]
        XCTAssertTrue(app.reveal(add))
        add.tap()
        press("custom-drink-serving", "Increment")
        XCTAssertEqual(number("custom-drink-serving").value as? String, "250", "an empty field does not start at a glass")
        replace("custom-drink-calories", with: "1o0")
        app.navigationBars["New drink"].buttons["Save"].tap()
        dismissAlert(containing: "Calories (kcal)")
        XCTAssertTrue(app.navigationBars["New drink"].exists, "the drink was saved")
        app.navigationBars["New drink"].buttons["Cancel"].tap()
    }

    /// The note on a saved drink reads the amount as the field does. It once
    /// stated the drink's usual 355 mL for an amount with a decimal comma.
    func testTheNoteOnASavedDrinkStatesTheAmountTyped() {
        launch()
        open("Hydration")
        app.buttons["Log a drink"].tap()
        let drink = app.descendants(matching: .any)["drink-row-catalog_pepsi"].firstMatch
        XCTAssertTrue(app.reveal(drink), "the drink catalogue did not offer Pepsi")
        drink.tap()
        replace("Custom amount, in mL", with: "400,4")
        let bar = app.navigationBars["Log a drink"]
        bar.buttons["Log"].tap()
        XCTAssertTrue(bar.buttons["Done"].waitForExistence(timeout: 10), "46 g of sugar is not noted")
        XCTAssertEqual(app.staticTexts.matching(identifier: "drink-saved-amount").allElementsBoundByIndex.map(\.label),
                       ["Pepsi", "400 mL"], "the note does not state the amount that was saved")
        bar.buttons["Done"].tap()
    }

    // MARK: - Helpers

    private func launch(language: String = "en", locale: String = "en_US") {
        app.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", locale]
        app.launch()
    }

    private func open(_ journalRow: String) {
        app.openJournalTab()
        let row = app.buttons[journalRow]
        XCTAssertTrue(app.reveal(row), "\(journalRow) is not in the Journal")
        row.tap()
    }

    private func openProfileInArabic() {
        app.buttons["tab-settings"].tap()
        let row = app.buttons["settings-profile"]
        XCTAssertTrue(app.reveal(row), "no Profile row in Settings")
        row.tap()
        XCTAssertTrue(app.navigationBars["الملف الشخصي"].waitForExistence(timeout: 10), "Profile did not open in Arabic")
    }

    private func number(_ id: String) -> XCUIElement {
        let field = app.textFields[id]
        XCTAssertTrue(app.reveal(field), "no \(id)")
        return field
    }

    /// What a drop-down shows.
    private func chosen(_ picker: String) -> String {
        let button = app.buttons[picker]
        XCTAssertTrue(app.reveal(button), "no \(picker)")
        // Labelled "Year, 2024".
        return (button.label.components(separatedBy: CharacterSet(charactersIn: ",،")).last ?? "")
            .trimmingCharacters(in: .whitespaces)
    }

    private func pick(_ picker: String, _ choice: String) {
        if chosen(picker) == choice { return }
        app.buttons[picker].tap()
        let option = app.buttons[choice].firstMatch
        // A long list holds only the rows in view: look down it, then back up.
        // The drags stay in the middle, since an open keyboard covers the rest
        // of the screen and the list ends above it.
        _ = option.waitForExistence(timeout: 2)
        for drag in 0..<30 {
            if option.exists && option.isHittable { break }
            let low = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            let high = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
            let (from, to) = drag < 15 ? (low, high) : (high, low)
            from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .default, thenHoldForDuration: 0.2)
        }
        XCTAssertTrue(option.exists, "no \(choice) in \(picker)")
        option.tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { !option.exists }, "\(picker) stayed open")
    }

    private func replace(_ id: String, with text: String) {
        let field = number(id)
        let old = field.value as? String ?? ""
        // After a message the field is still being typed in, its cursor at the
        // end. A tap would move that to the front, where Delete removes nothing.
        if field.value(forKey: "hasKeyboardFocus") as? Bool != true { field.tap() }
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count + 1) + text)
        if !text.isEmpty { XCTAssertEqual(field.value as? String, text, "\(id) was not replaced") }
    }

    private func press(_ id: String, _ button: String) {
        let stepper = app.steppers[id + "-stepper"]
        XCTAssertTrue(app.reveal(stepper), "no − / + for \(id)")
        // Held as a finger holds it: one instant tap in 16 was ignored here,
        // the button never lighting up (2026-12-30). Too short to repeat.
        stepper.buttons["\(id)-stepper-\(button)"].press(forDuration: 0.2)
    }

    private func dismissAlert(containing text: String) {
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 5), "nothing said what is wrong")
        XCTAssertTrue(alert.staticTexts.allElementsBoundByIndex.contains { $0.label.contains(text) },
                      "the message does not name it: \(alert.staticTexts.allElementsBoundByIndex.map(\.label))")
        alert.buttons.firstMatch.tap()
    }
}
