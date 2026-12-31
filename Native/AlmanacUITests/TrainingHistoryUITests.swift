import XCTest

/// The two training screens that had no entry point: history and templates.
///
/// `OwnerRequestedFeaturesUITests` already covers the exercise library and its
/// identifiers, so the identifiers those tests pin (`exercise-library-link` and
/// friends) are deliberately untouched by this file. What is new here is that
/// the two links exist, that the screens state their period, that the
/// template editor only offers the ten containers the model defines, and
/// (2026-10-06) that a template applied to today fills it and stays editable.
final class TrainingHistoryUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launch()
        let failure = app.staticTexts["Almanac could not open"]
        XCTAssertFalse(failure.waitForExistence(timeout: 5),
                       "the app refused to open: \(app.staticTexts.allElementsBoundByIndex.map(\.label))")
    }

    // MARK: - History

    func testTrainingHistoryOpensFromTheTrainingScreen() {
        openTraining()
        let link = app.buttons["training-history-link"]
        XCTAssertTrue(app.reveal(link), "Training history is missing from the Training screen")
        app.waitUntilSettled(link)
        link.tap()
        XCTAssertTrue(app.navigationBars["Training history"].waitForExistence(timeout: 5))
    }

    /// The period has to be on screen and has to be stated, because a history
    /// with no stated range is indistinguishable from one covering everything.
    func testHistoryStatesItsPeriodAndNeverBlanksSilently() {
        openTraining()
        let link = app.buttons["training-history-link"]
        XCTAssertTrue(app.reveal(link))
        app.waitUntilSettled(link)
        link.tap()
        XCTAssertTrue(app.navigationBars["Training history"].waitForExistence(timeout: 5))

        let period = app.element("training-review-period")
        XCTAssertTrue(app.reveal(period), "the history offers no period")
        XCTAssertTrue(app.staticTexts["No sessions in this period."].exists
                      || app.cells.count > 1,
                      "neither an empty state nor any rows; visible: "
                      + "\(app.staticTexts.allElementsBoundByIndex.map(\.label))")
    }

    func testWideningTheHistoryPeriodTakes() {
        openTraining()
        let link = app.buttons["training-history-link"]
        XCTAssertTrue(app.reveal(link))
        app.waitUntilSettled(link)
        link.tap()

        let period = app.element("training-review-period")
        XCTAssertTrue(app.reveal(period))
        period.tap()
        app.buttons["Last 90 days"].tap()
        XCTAssertTrue(app.staticTexts["Last 90 days"].waitForExistence(timeout: 5),
                      "the period did not take")
    }

    // MARK: - Templates

    func testTemplatesOpenAndSayWhatATemplateIsWhenThereAreNone() {
        openTraining()
        let link = app.buttons["training-templates-link"]
        XCTAssertTrue(app.reveal(link), "Templates is missing from the Training screen")
        link.tap()

        XCTAssertTrue(app.navigationBars["Templates"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Add template"].exists, "there is no way to create the first template")
        // A virgin database has none; the copy has to explain rather than show
        // a blank section.
        let empty = app.staticTexts.containing(
            NSPredicate(format: "label BEGINSWITH %@", "No templates yet")).firstMatch
        XCTAssertTrue(empty.exists || app.cells.count > 1,
                      "neither an empty state nor any templates; visible: "
                      + "\(app.staticTexts.allElementsBoundByIndex.map(\.label))")
    }

    func testCreatingATemplateOffersTheTenModelContainers() {
        openTraining()
        let link = app.buttons["training-templates-link"]
        XCTAssertTrue(app.reveal(link))
        link.tap()
        app.buttons["Add template"].tap()

        XCTAssertTrue(app.navigationBars["New template"].waitForExistence(timeout: 5))
        let container = app.element("template-container")
        XCTAssertTrue(container.waitForExistence(timeout: 5), "the container is not offered")
        container.tap()

        // Every one of the model's ten, by the same words the enum uses. A
        // free-text field here would let a value reach the column that the
        // CHECK constraint then rejects.
        for name in ["Straight sets", "Superset", "Circuit",
                     "Every minute on the minute", "As many rounds as possible",
                     "For time", "Interval block", "Ladder", "Skill block", "Flow"] {
            XCTAssertTrue(app.buttons[name].exists, "the container \"\(name)\" is not offered")
        }
    }

    /// The template editor's picker has the library's pages. A choice made three
    /// pages deep closes all of them and opens the numbers for that exercise,
    /// which then joins the template's list. The template is not saved.
    func testATemplateExerciseIsPickedByBodyArea() {
        openTraining()
        let link = app.buttons["training-templates-link"]
        XCTAssertTrue(app.reveal(link), "Templates is missing from the Training screen")
        app.waitUntilSettled(link)
        link.tap()
        app.buttons["Add template"].tap()
        let editor = app.navigationBars["New template"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5), "the template editor did not open")

        let add = app.element("template-add-exercise")
        XCTAssertTrue(app.reveal(add), "the template editor offers no way to add an exercise")
        add.tap()
        XCTAssertTrue(app.navigationBars["Choose Exercise"].waitForExistence(timeout: 5),
                      "the exercise catalog did not open")
        app.openMuscle("Biceps", in: "Arms", region: "region-arms")
        let exercise = app.pickerExercise(0)
        let id = exercise.row.identifier.dropFirst("exercise-row-".count)
        XCTAssertTrue(app.reveal(exercise.row), "\(exercise.name) cannot be reached in the picker")
        exercise.row.tap()

        let save = app.element("template-item-save")
        XCTAssertTrue(save.waitForExistence(timeout: 5), "the exercise's numbers did not open")
        XCTAssertTrue(app.staticTexts[exercise.name].waitForExistence(timeout: 5),
                      "the numbers that opened are not for \(exercise.name)")
        save.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 5), "adding the exercise did not close its editor")
        let item = app.buttons["template-item-\(id)"]
        XCTAssertTrue(item.waitForExistence(timeout: 5), "\(exercise.name) is not in the template's list")
        XCTAssertTrue(item.label.contains(exercise.name), "the template lists another exercise: \(item.label)")

        editor.buttons["Cancel"].tap()
        XCTAssertTrue(editor.waitForNonExistence(timeout: 5), "the template editor did not close")
    }

    // MARK: - Applying a template (owner, 2026-10-06)

    /// A template's exercises become today's starting point, and the session
    /// stays editable: one exercise is completed with what was actually done,
    /// another is deleted, and both changes hold.
    ///
    /// Written 2026-10-06 without Xcode; the first run is CI's `test-ios`.
    func testApplyingATemplateFillsTodayAndStaysEditable() {
        let name = "UI template \(Int(Date().timeIntervalSince1970))"

        // Build the template through the screens: Bench Press 3 × 8, and Ab
        // Wheel Rollout with no numbers.
        openTraining()
        let link = app.buttons["training-templates-link"]
        XCTAssertTrue(app.reveal(link), "Templates is missing from the Training screen")
        link.tap()
        app.buttons["Add template"].tap()
        XCTAssertTrue(app.navigationBars["New template"].waitForExistence(timeout: 5))
        let nameField = app.textFields["Name"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5), "the template has no name field")
        nameField.tap()
        nameField.typeText(name)

        addTemplateExercise(1, sets: "3", reps: "8")
        addTemplateExercise(69, sets: nil, reps: nil)
        XCTAssertTrue(app.element("template-item-1").exists, "Bench Press is not in the template's list")

        app.navigationBars["New template"].buttons["Save"].tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { !app.navigationBars["New template"].exists },
                      "saving the template did not close the editor")
        let back = app.navigationBars["Templates"].buttons.firstMatch
        if back.exists { back.tap() }
        XCTAssertTrue(app.navigationBars["Training"].waitForExistence(timeout: 5))

        // Apply it to today.
        let start = app.element("training-apply-template")
        XCTAssertTrue(app.reveal(start), "the Training screen offers no way to start from a template")
        start.tap()
        let choice = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
        XCTAssertTrue(choice.waitForExistence(timeout: 5),
                      "the new template is not offered: \(app.buttons.allElementsBoundByIndex.map(\.label))")
        choice.tap()
        // A shared simulator may already hold bouts logged today; the screen
        // then asks before adding after them. A fresh one does not ask.
        let addAfter = app.buttons["Add after them"]
        if addAfter.waitForExistence(timeout: 3) { addAfter.tap() }

        let planned = NSPredicate(format: "identifier BEGINSWITH 'today-bout-' AND label CONTAINS %@ AND label CONTAINS 'Planned'",
                                  "Bench Press")
        let bench = app.buttons.matching(planned).firstMatch
        // Today lists the oldest session first, so with records from other tests
        // above them the new rows can be outside the part of the list on screen.
        XCTAssertTrue(app.waitUntil(timeout: 10) { bench.exists } || app.reveal(bench, direction: .down),
                      "today does not show the template's Bench Press as planned: "
                      + "\(app.buttons.allElementsBoundByIndex.map(\.label))")
        XCTAssertTrue(bench.label.contains("3 x 8"), "the planned sets and reps were not copied: \(bench.label)")
        let benchID = bench.identifier

        // Record what was actually done.
        // This row by its own id: `bench` is whichever planned one is first on
        // screen, and scrolling can bring up one another run left.
        XCTAssertTrue(app.reveal(app.buttons[benchID]))
        app.buttons[benchID].tap()
        XCTAssertTrue(app.navigationBars["Bout"].waitForExistence(timeout: 5), "the bout did not open for editing")
        type("3", into: app.textFields["Sets"])
        type("6", into: app.textFields["Reps"])
        app.navigationBars["Bout"].buttons["Save"].tap()
        let edited = app.element(benchID)
        XCTAssertTrue(app.waitUntil(timeout: 5) {
            edited.exists && edited.label.contains("3 x 6") && !edited.label.contains("Planned")
        }, "what was done did not replace the plan on today's row: \(edited.label)")

        // Drop the exercise that was not done.
        let wheel = app.buttons.matching(NSPredicate(
            format: "identifier BEGINSWITH 'today-bout-' AND label CONTAINS 'Ab Wheel Rollout' AND label CONTAINS 'Planned'"))
            .firstMatch
        XCTAssertTrue(app.reveal(wheel), "the template's second exercise is not on today")
        let wheelID = wheel.identifier
        wheel.swipeLeft()
        let delete = app.buttons["Delete"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5), "today's bout offers no delete")
        delete.tap()
        XCTAssertTrue(app.alerts["Delete Ab Wheel Rollout from today?"].waitForExistence(timeout: 5),
                      "the question does not name the one exercise it deletes: \(app.alerts.firstMatch.label)")
        XCTAssertTrue(app.confirmDeletion(), "the delete was not confirmed")
        XCTAssertTrue(app.waitUntil(timeout: 5) { !app.element(wheelID).exists },
                      "the deleted exercise is still on today")
        XCTAssertTrue(app.element(benchID).label.contains("3 x 6"), "deleting one exercise changed another")
    }

    // MARK: - An exercise no longer in the library

    /// Its name stays on today, its page opens from there with no way to log it,
    /// and what was typed before opening that page is still there after.
    func testAHiddenExerciseKeepsItsNameAndItsPageOpensFromTheLog() {
        XCTAssertTrue(app.seedHiddenExercise("plant"), "the app refused to open with a hidden exercise")
        defer { app.seedHiddenExercise("clear") }
        openTraining()

        let row = app.buttons.matching(NSPredicate(
            format: "identifier BEGINSWITH 'today-bout-' AND label CONTAINS 'Hidden test exercise'")).firstMatch
        XCTAssertTrue(app.reveal(row), "today does not name the exercise: "
                      + "\(app.buttons.allElementsBoundByIndex.map(\.label))")
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label CONTAINS 'Unknown exercise'")).firstMatch.exists)
        app.waitUntilSettled(row)
        row.tap()
        XCTAssertTrue(app.navigationBars["Bout"].waitForExistence(timeout: 5), "the bout did not open")
        let notes = app.textFields["Notes"]
        XCTAssertTrue(app.reveal(notes), "the bout has no notes field")
        type("kept", into: notes)

        let page = app.buttons["bout-exercise-page"]
        XCTAssertTrue(app.reveal(page, direction: .down), "the bout does not lead to its exercise's page")
        page.tap()
        XCTAssertTrue(app.navigationBars["Hidden test exercise"].waitForExistence(timeout: 5),
                      "the exercise's page did not open")
        XCTAssertTrue(app.staticTexts["No longer in the library"].waitForExistence(timeout: 5),
                      "the page does not say the exercise has left the library")
        XCTAssertFalse(app.buttons["log-this-exercise"].exists, "an exercise no longer in the library can be logged")
        app.navigationBars["Hidden test exercise"].buttons.firstMatch.tap()

        XCTAssertTrue(app.navigationBars["Bout"].waitForExistence(timeout: 5), "Back did not return to the bout")
        // By its text: a filled field no longer answers to its placeholder.
        let typed = app.textFields.matching(NSPredicate(format: "value == 'kept'")).firstMatch
        XCTAssertTrue(app.reveal(typed, maxSwipes: 6), "opening the page lost what had been typed; fields hold: "
                      + "\(app.textFields.allElementsBoundByIndex.map { $0.value as? String ?? "" })")
        app.navigationBars["Bout"].buttons["Cancel"].tap()
    }

    /// A template still names it, says it has left the library, and can take
    /// another exercise in its place, which is there after saving.
    func testAHiddenExerciseInATemplateCanBeSwapped() {
        XCTAssertTrue(app.seedHiddenExercise("plant"), "the app refused to open with a hidden exercise")
        defer { app.seedHiddenExercise("clear") }
        openTraining()
        let link = app.buttons["training-templates-link"]
        XCTAssertTrue(app.reveal(link), "Templates is missing from the Training screen")
        app.waitUntilSettled(link)
        link.tap()
        openHiddenTemplate()

        let hidden = app.buttons.matching(NSPredicate(
            format: "identifier BEGINSWITH 'template-item-' AND label CONTAINS 'Hidden test exercise'")).firstMatch
        XCTAssertTrue(app.reveal(hidden), "the template does not name the exercise")
        XCTAssertTrue(hidden.label.contains("No longer in the library"), "the template does not say why: \(hidden.label)")
        hidden.tap()
        let choose = app.buttons["choose-another-exercise"]
        XCTAssertTrue(choose.waitForExistence(timeout: 5), "there is no way to swap the exercise")
        choose.tap()
        chooseBenchPress()
        XCTAssertTrue(app.waitUntil(timeout: 5) { !choose.exists }, "the swap was not taken")
        app.element("template-item-save").tap()

        let swapped = app.buttons.matching(NSPredicate(
            format: "identifier BEGINSWITH 'template-item-' AND label CONTAINS 'Bench Press'")).firstMatch
        XCTAssertTrue(swapped.waitForExistence(timeout: 5), "the template does not show the new exercise")
        XCTAssertFalse(swapped.label.contains("No longer in the library"))
        XCTAssertTrue(swapped.label.contains("3 × 8"), "the planned numbers were lost: \(swapped.label)")
        app.navigationBars["Edit template"].buttons["Save"].tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { !app.navigationBars["Edit template"].exists })
        openHiddenTemplate()
        XCTAssertTrue(app.reveal(swapped), "the swap was not saved")
        XCTAssertFalse(hidden.exists, "the old exercise is still in the template")
    }

    /// A number typed for the old exercise does not block the save once the new
    /// one has no such field: it could no longer be seen, let alone corrected.
    func testASwapDropsAMistypedNumberTheNewExerciseDoesNotRecord() {
        XCTAssertTrue(app.seedHiddenExercise("plant"), "the app refused to open with a hidden exercise")
        defer { app.seedHiddenExercise("clear") }
        openTraining()
        let link = app.buttons["training-templates-link"]
        XCTAssertTrue(app.reveal(link), "Templates is missing from the Training screen")
        app.waitUntilSettled(link)
        link.tap()
        openHiddenTemplate()

        let hidden = app.buttons.matching(NSPredicate(
            format: "identifier BEGINSWITH 'template-item-' AND label CONTAINS 'Hidden test exercise'")).firstMatch
        XCTAssertTrue(app.reveal(hidden), "the template does not name the exercise")
        hidden.tap()
        let load = app.textFields["template-item-load"]
        type("9999999", into: load)
        app.buttons["keyboard-done"].firstMatch.tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { self.app.keyboards.count == 0 }, "the keyboard stayed open")
        let choose = app.buttons["choose-another-exercise"]
        XCTAssertTrue(app.reveal(choose), "there is no way to swap the exercise")
        choose.tap()
        self.choose(exercise: 69)
        XCTAssertTrue(app.waitUntil(timeout: 5) { !choose.exists }, "the swap was not taken")
        XCTAssertFalse(load.exists, "a bodyweight exercise still asks for a load")

        let save = app.element("template-item-save")
        save.tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { !save.exists }, "a number no longer on screen blocked the save: "
                      + "\(app.alerts.firstMatch.staticTexts.allElementsBoundByIndex.map(\.label))")
        app.navigationBars["Edit template"].buttons["Cancel"].tap()
    }

    private func openHiddenTemplate() {
        let template = app.staticTexts["Hidden test template"]
        XCTAssertTrue(app.reveal(template), "the planted template is not listed")
        app.waitUntilSettled(template)
        template.tap()
        XCTAssertTrue(app.navigationBars["Edit template"].waitForExistence(timeout: 5), "the template did not open")
    }

    private func chooseBenchPress() { choose(exercise: 1) }

    /// Taps `id` in the open picker.
    private func choose(exercise id: Int64) {
        XCTAssertTrue(app.navigationBars["Choose Exercise"].waitForExistence(timeout: 5), "the exercise picker did not open")
        app.narrowCatalog(to: id)
        let row = app.buttons["exercise-row-\(id)"]
        XCTAssertTrue(app.reveal(row), "exercise \(id) is missing from the picker")
        row.tap()
    }

    /// Template editor → Add exercise → pick `id` → optional numbers → Add.
    private func addTemplateExercise(_ id: Int64, sets: String?, reps: String?) {
        let add = app.element("template-add-exercise")
        XCTAssertTrue(app.reveal(add), "the template editor offers no way to add an exercise")
        add.tap()
        XCTAssertTrue(app.navigationBars["Choose Exercise"].waitForExistence(timeout: 5),
                      "the exercise catalog did not open")
        app.narrowCatalog(to: id)
        let row = app.buttons["exercise-row-\(id)"]
        XCTAssertTrue(app.reveal(row), "exercise \(id) is missing from the catalog")
        row.tap()
        let save = app.element("template-item-save")
        XCTAssertTrue(save.waitForExistence(timeout: 5), "the exercise's numbers did not open")
        // `textFields`, not `app.element(_:)`: that helper never looks at text
        // fields, so it reported a field that was there as missing (CI,
        // 2026-10-06).
        if let sets { type(sets, into: app.textFields["template-item-sets"]) }
        if let reps { type(reps, into: app.textFields["template-item-reps"]) }
        save.tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { !save.exists }, "adding the exercise did not close its editor")
    }

    private func type(_ text: String, into field: XCUIElement) {
        XCTAssertTrue(field.waitForExistence(timeout: 5), "missing field")
        field.tap()
        field.typeText(text)
    }

    // MARK: - Helpers

    private func openTraining() {
        let modules = app.buttons["tab-journal"]
        XCTAssertTrue(modules.waitForExistence(timeout: 10))
        modules.tap()
        XCTAssertTrue(app.navigationBars["Journal"].waitForExistence(timeout: 5))

        let training = app.buttons["Training"]
        XCTAssertTrue(app.reveal(training), "Training is missing from Journal")
        training.tap()
        XCTAssertTrue(app.navigationBars["Training"].waitForExistence(timeout: 5))
    }
}
