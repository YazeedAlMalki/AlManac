import XCTest

/// The screens added on 2026-09-26 from the owner's requests, which until now
/// were verified by nothing.
///
/// These four features — the muscle-grouped exercise library, the religious/
/// intermittent fasting toggle, the per-domain "which source wins" preference,
/// and drink logging — were each written without a single automated check. They
/// were built against a compiler and a database, and visually confirmed by
/// hand, but a refactor could have removed any of them silently. This suite is
/// the net.
///
/// Two things these tests are shaped around:
///
/// - **They run on a virgin database.** The two lazy `Form`s in this app are
///   built from what is in the database, so a populated simulator and an empty
///   one present different screens. CI gets a fresh simulator every run; these
///   tests are written to pass there first.
/// - **They assert intent, not layout.** Row order, section order and swipe
///   counts are not part of what was asked for, so nothing here depends on
///   them. What is asserted is the thing the request was about — that the
///   library is pages inside pages, that the fasting toggle actually changes
///   what is asked for, that a preference is per domain and starts undecided.
final class OwnerRequestedFeaturesUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        let failure = app.staticTexts["Almanac could not open"]
        XCTAssertFalse(failure.waitForExistence(timeout: 10),
                       "the app refused to open: \(app.staticTexts.allElementsBoundByIndex.map(\.label))")
    }

    // MARK: - The Training screen, grouped by purpose

    /// Training is two named groups (owner's plan, 2026-12-24): the ways to
    /// work out, then the places to look things up. Proved by position, since
    /// two headers can both exist around the wrong rows.
    func testTrainingHasWorkoutsAndLibrarySections() {
        openModule("Training")
        XCTAssertTrue(app.navigationBars["Training"].waitForExistence(timeout: 10))
        // The last row of the screen: with it on screen, the two groups are too.
        XCTAssertTrue(app.reveal(app.element("training-history-link")),
                      "Training history is missing from the Training screen")

        // Case-insensitive: a list may show its headers in capitals.
        func header(_ title: String) -> XCUIElement {
            app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", title)).firstMatch
        }
        let inOrder: [(String, XCUIElement)] = [
            ("Workouts header", header("Workouts")),
            ("Start workout", app.element("training-programs-link")),
            ("Start from a template", app.element("training-apply-template")),
            ("Templates", app.element("training-templates-link")),
            ("Library header", header("Library")),
            ("Browse exercises", app.element("exercise-library-link")),
            ("Training history", app.element("training-history-link")),
        ]
        for (name, element) in inOrder {
            XCTAssertTrue(element.exists, "the Training screen has no \(name)")
        }
        for (above, below) in zip(inOrder, inOrder.dropFirst()) {
            XCTAssertLessThan(above.1.frame.midY, below.1.frame.midY,
                              "\(above.0) should be above \(below.0)")
        }
    }

    // MARK: - Exercise library: body area → muscle → exercise

    /// "Let users drill down into muscle groups, e.g. arms > biceps > preacher
    /// curl" (owner, 2026-12-24).
    ///
    /// The first version was one long list of collapsible sections and the owner
    /// rejected it: it read as a wall. The point of this test is the *nesting*,
    /// so each level is checked by what pushing it reveals (`openBiceps`) — a
    /// navigation bar titled with the thing you tapped, not more rows on the
    /// same screen.
    func testExerciseLibraryIsPagesInsidePages() {
        openBiceps()
        let exercise = app.firstElement(identifierPrefix: "exercise-row-")
        XCTAssertTrue(app.reveal(exercise), "Biceps listed no exercises")

        // The last page — the exercise, where it can be logged and looked back on.
        exercise.tap()
        XCTAssertTrue(app.buttons["log-this-exercise"].waitForExistence(timeout: 10),
                      "an exercise must offer to log itself from its own page")
        XCTAssertTrue(app.images["exercise-picture"].exists, "an exercise's page has no picture")
        XCTAssertTrue(app.staticText(beginningWith: "Main muscle").exists, "the page does not say its main muscle")
    }

    /// Filters can hide every exercise, and that has to read as an answer with
    /// a way back, never as a blank list.
    ///
    /// Biceps, because no UI test logs a biceps exercise: "Done before" matches
    /// nothing here on a used simulator as well as on a fresh one.
    func testLibraryFiltersCanEmptyAndClear() {
        openBiceps()
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "exercise-row-"))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 5), "Biceps listed no exercises to filter")

        let done = app.element("filter-done")
        XCTAssertTrue(app.reveal(done), "a muscle's list offers no \"Done before\" filter")
        done.tap()
        XCTAssertTrue(app.staticTexts["No exercises match"].waitForExistence(timeout: 5),
                      "a filter that matches nothing must say so")
        XCTAssertTrue(rows.firstMatch.waitForNonExistence(timeout: 5),
                      "exercises never done are still listed under \"Done before\"")
        XCTAssertTrue(app.element("filter-done").exists,
                      "the filter that emptied the list must stay on screen, so it can be turned off")

        let clear = app.buttons["clear-filters"]
        XCTAssertTrue(app.reveal(clear), "an emptied list offers no way to clear its filters")
        clear.tap()
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 5),
                      "clearing the filters did not bring the exercises back")
        XCTAssertFalse(app.staticTexts["No exercises match"].exists)
    }

    /// The chips share one row of the list, so a tap on one can reach the chip
    /// beside it. Equipment has to open Equipment, and it and Sort have to say
    /// what was chosen.
    func testLibraryMenusSayWhatIsChosen() {
        openBiceps()
        let cable = libraryRow(where: "label CONTAINS 'Cable'")
        let notCable = libraryRow(where: "NOT label CONTAINS 'Cable'")
        XCTAssertTrue(notCable.waitForExistence(timeout: 5), "Biceps lists nothing for a filter to hide")

        let equipment = app.firstElement(identifierPrefix: "filter-equipment")
        XCTAssertTrue(app.reveal(equipment), "a muscle's list offers no Equipment filter")
        let title = app.navigationBars["Biceps"].frame
        equipment.tap()
        let option = app.buttons["Cable"]
        XCTAssertTrue(option.waitForExistence(timeout: 5), "tapping Equipment did not offer Cable")
        option.tap()
        // The menu stays open for a second choice. A tap on the page's title,
        // where there is nothing to press, closes it.
        app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: title.midX, dy: title.midY)).tap()
        XCTAssertTrue(option.waitForNonExistence(timeout: 5), "the Equipment menu did not close")

        XCTAssertTrue(app.waitUntil(timeout: 5) { equipment.value as? String == "Cable" },
                      "Equipment does not say Cable was chosen: \(String(describing: equipment.value))")
        XCTAssertTrue(notCable.waitForNonExistence(timeout: 5),
                      "choosing Cable left other exercises listed")
        XCTAssertTrue(cable.exists, "choosing Cable hid the cable exercises too")
        XCTAssertFalse(app.element("filter-done").isSelected,
                       "choosing equipment also turned \"Done before\" on")

        // Both ways: the order is remembered, so an earlier run may have left
        // either, and "Name" is the one to leave behind.
        let sort = app.firstElement(identifierPrefix: "sort-menu")
        XCTAssertTrue(sort.exists, "a muscle's list offers no Sort menu")
        for order in ["Most done", "Name"] {
            sort.tap()
            let choice = app.buttons[order]
            XCTAssertTrue(choice.waitForExistence(timeout: 5), "Sort does not offer \(order)")
            choice.tap()
            XCTAssertTrue(choice.waitForNonExistence(timeout: 5), "the Sort menu did not close")
            XCTAssertTrue(app.waitUntil(timeout: 5) { sort.value as? String == order },
                          "Sort does not say \(order) was chosen: \(String(describing: sort.value))")
        }
    }

    /// The Quick Log button is under every page of the library, and closing its
    /// sheet makes no page appear again, so the library has to follow the log
    /// by itself. On the first page, then on a muscle's page, which has to keep
    /// its place and its filter while its list changes.
    ///
    /// Calves, because `testLibraryFiltersCanEmptyAndClear` needs a Biceps with
    /// nothing done. Both bouts are deleted at the end, so that today is left
    /// as it was found. They are deleted at the start too: an earlier try that
    /// stopped halfway leaves one behind, the library would list it on opening,
    /// and this test would pass without the library following anything.
    func testTheLibraryFollowsWhatIsLoggedOverIt() {
        let first = "Barbell Seated Calf Raise", second = "Standing Barbell Calf Raise"
        let firstRow = libraryRow(where: "label CONTAINS '\(first)'")
        let secondRow = libraryRow(where: "label CONTAINS '\(second)'")
        deleteTodaysBouts(of: [first, second], mustExist: false)

        openLibrary()
        // The only exercises on the first page are those under "Recently done".
        XCTAssertFalse(firstRow.exists, "\(first) is under \"Recently done\" before it was logged")
        logThroughQuickLog(first)
        XCTAssertTrue(firstRow.waitForExistence(timeout: 5),
                      "\(first) was logged over the library and is not under \"Recently done\"")

        app.openMuscle("Calves", in: "Legs", region: "region-legs")
        let done = app.element("filter-done")
        XCTAssertTrue(app.reveal(done), "a muscle's list offers no \"Done before\" filter")
        done.tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { done.isSelected }, "\"Done before\" did not turn on")
        XCTAssertTrue(firstRow.waitForExistence(timeout: 5),
                      "\(first) was just logged and Calves does not list it under \"Done before\"")
        XCTAssertTrue(secondRow.waitForNonExistence(timeout: 5),
                      "\(second) is listed under \"Done before\" before it was logged")

        logThroughQuickLog(second)
        XCTAssertTrue(secondRow.waitForExistence(timeout: 5),
                      "\(second) was logged over Calves and is not listed under \"Done before\"")
        XCTAssertTrue(app.navigationBars["Calves"].exists, "logging over Calves left its page")
        XCTAssertTrue(done.isSelected, "logging over Calves turned its filter off")
        XCTAssertTrue(firstRow.exists, "logging \(second) dropped \(first) from \"Done before\"")

        deleteTodaysBouts(of: [first, second], mustExist: true)
    }

    /// "Log this exercise" opens the form on that exercise, and the page under
    /// it follows what is saved: from its own form, and from Quick Log over it.
    ///
    /// A cancelled form logs nothing, and what the page chose does not reach
    /// the empty form behind Training's "+".
    ///
    /// The bouts are deleted at both ends, for the reasons
    /// `testTheLibraryFollowsWhatIsLoggedOverIt` gives.
    func testAnExercisesPageShowsATimedLog() {
        let name = "Elliptical"
        deleteTodaysBouts(of: [name], mustExist: false)

        openPickerFromTheLogForm()
        chooseBySearch(name)
        let duration = app.textFields["Duration (seconds)"]
        XCTAssertTrue(app.reveal(duration), "\(name)'s form asks for no duration")
        duration.tap()
        duration.typeText("90")
        app.navigationBars["Log Training"].buttons["Save"].tap()

        openLibrary()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "the exercise browser has no search field")
        field.tap()
        field.typeText(name)
        let row = libraryRow(where: "label BEGINSWITH '\(name)'")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "\(name) is missing from the browser")
        row.tap()
        let logged = app.staticTexts.matching(NSPredicate(format: "label CONTAINS '1m 30s'")).firstMatch
        XCTAssertTrue(app.reveal(logged), "\(name)'s page does not show the time logged")

        deleteTodaysBouts(of: [name], mustExist: true)
    }

    func testLogThisExerciseLogsAndThePageFollows() {
        let name = "Barbell Seated Calf Raise"
        deleteTodaysBouts(of: [name], mustExist: false)

        openLibrary()
        app.openMuscle("Calves", in: "Legs", region: "region-legs")
        let row = libraryRow(where: "label CONTAINS '\(name)'")
        XCTAssertTrue(app.reveal(row), "Calves does not list \(name)")
        app.waitUntilSettled(row)
        row.tap()
        let nothingLogged = app.staticTexts["No history yet"]
        XCTAssertTrue(nothingLogged.waitForExistence(timeout: 10), "\(name) has a history before it was logged")

        logFromItsOwnPage(name, closingWith: "Cancel")
        XCTAssertTrue(nothingLogged.exists, "cancelling the form logged \(name)")

        logFromItsOwnPage(name, closingWith: "Save")
        XCTAssertTrue(nothingLogged.waitForNonExistence(timeout: 5),
                      "\(name) was logged over its page, which still says there is no history")
        assertTheExercisePageCounts(1)

        // Hidden before the next log: following it must not put the graph back.
        let loadGraph = app.switches["show-weight-graph"]
        XCTAssertTrue(app.reveal(loadGraph, direction: .down), "the page cannot hide its load graph")
        loadGraph.tapSwitchControl()
        XCTAssertTrue(app.waitUntil(timeout: 5) { loadGraph.value as? String == "0" }, "Load did not turn off")

        logFromItsOwnPage(name, closingWith: "Save")
        assertTheExercisePageCounts(2)
        XCTAssertEqual(loadGraph.value as? String, "0", "logging again turned the load graph back on")

        logThroughQuickLog(name)
        assertTheExercisePageCounts(3)

        deleteTodaysBouts(of: [name], mustExist: true)

        app.buttons["Log training"].tap()
        let form = app.navigationBars["Log Training"]
        XCTAssertTrue(form.waitForExistence(timeout: 5), "\"+\" on Training did not open the log form")
        XCTAssertTrue(app.buttons["Choose an exercise"].waitForExistence(timeout: 5),
                      "\"+\" on Training opened a form that is already filled in")
        form.buttons["Cancel"].tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: 5), "the log form did not close")
    }

    /// Two exercises in the catalogue are "Face Pull" with Cable. In a list of
    /// every muscle's exercises only the muscle tells them apart.
    func testASearchTellsLookalikesApartInTheLibrary() {
        openLibrary()
        assertASearchTellsTheFacePullsApart()
    }

    // MARK: - Choosing an exercise

    /// As in the library: choosing the wrong one logs the wrong exercise.
    func testASearchTellsLookalikesApartInThePicker() {
        openPickerFromTheLogForm()
        assertASearchTellsTheFacePullsApart()
    }

    /// The log form's picker has the library's pages, so a choice is made three
    /// pages deep. It has to close the whole picker, not go back one page.
    ///
    /// Then the picker is opened again and cancelled, which has to leave the
    /// form as it was.
    func testPickingFromDrillDownReturnsToTheForm() {
        openPickerFromTheLogForm()
        app.openMuscle("Biceps", in: "Arms", region: "region-arms")
        let exercise = app.pickerExercise(0)
        XCTAssertTrue(app.reveal(exercise.row), "\(exercise.name) cannot be reached in the picker")
        exercise.row.tap()
        assertTheLogFormShows(exercise.name)

        formRow(for: exercise.name).tap()
        let picker = app.navigationBars["Choose Exercise"]
        XCTAssertTrue(picker.waitForExistence(timeout: 5),
                      "the chosen exercise cannot be changed: its row did not open the picker")
        picker.buttons["Cancel"].tap()
        assertTheLogFormShows(exercise.name)
    }

    /// The form keeps a load when the exercise changes but does not save it for
    /// a bodyweight one, so it must not count it as volume there either. Going
    /// back to the first exercise shows the load again.
    ///
    /// Both names are the catalogue's own: "Machine Bench Press" is
    /// `reps_load`, "Cross-Body Crunch" is `reps_bodyweight`.
    func testALoadHiddenByAChangeOfExerciseIsNotShownAsVolume() {
        let loaded = "Machine Bench Press", bodyweight = "Cross-Body Crunch"
        openPickerFromTheLogForm()
        chooseBySearch(loaded)
        let volume = app.staticTexts["Volume"]
        let load = app.steppers.matching(NSPredicate(format: "label BEGINSWITH 'Load'")).firstMatch
        XCTAssertTrue(app.reveal(load), "\(loaded) offers no load")
        // What VoiceOver says: the name once, and the amount only as the value.
        XCTAssertEqual(load.label, "Load")
        XCTAssertFalse(app.staticTexts["—"].exists, "an unset load is read out a second time, as a dash")
        XCTAssertFalse(app.staticTexts["Load"].exists, "the load's name is read out a second time")
        // The control is one element to VoiceOver, so its "+" has no element of
        // its own: tap where it is drawn, at the end of the row.
        load.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        XCTAssertTrue(volume.waitForExistence(timeout: 5), "a load does not show a volume")
        XCTAssertEqual(load.value as? String, "1 kilograms")

        changeExercise(from: loaded, to: bodyweight)
        XCTAssertTrue(load.waitForNonExistence(timeout: 5), "\(bodyweight) still asks for a load")
        XCTAssertTrue(volume.waitForNonExistence(timeout: 5),
                      "\(bodyweight) shows a volume from a load that is hidden and not saved")

        changeExercise(from: bodyweight, to: loaded)
        XCTAssertTrue(app.reveal(load), "\(loaded) offers no load after changing back to it")
        XCTAssertEqual(load.value as? String, "1 kilograms", "changing the exercise and back lost the load")

        let form = app.navigationBars["Log Training"]
        form.buttons["Cancel"].tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: 5), "the log form did not close")
    }

    /// Looking at an exercise is a detour from choosing one. Its page
    /// opens over the muscle's page, choosing nothing, and the way back leads to
    /// that page, where an exercise can still be chosen.
    ///
    /// On a muscle's page because only a picker has the button there: the
    /// library's rows have none, so no library test can cover it.
    func testAHistoryInThePickerLeadsBackToTheChoice() {
        openPickerFromTheLogForm()
        app.openMuscle("Biceps", in: "Arms", region: "region-arms")
        let lookedAt = app.pickerExercise(0), chosen = app.pickerExercise(1)
        XCTAssertTrue(app.reveal(lookedAt.history), "\(lookedAt.name)'s info button cannot be reached")
        lookedAt.history.tap()

        let history = app.navigationBars[lookedAt.name]
        XCTAssertTrue(history.waitForExistence(timeout: 5),
                      "the info button did not open \(lookedAt.name)'s own page")
        assertThePageShows(lookedAt.name, muscle: "Biceps")
        XCTAssertTrue(app.staticTexts["No history yet"].exists || app.element("history-range").exists,
                      "\(lookedAt.name)'s page says nothing of its history")
        XCTAssertFalse(app.buttons["log-this-exercise"].exists, "a picker's page offers to log instead of choose")

        history.buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Biceps"].waitForExistence(timeout: 5),
                      "going back from a history did not return to the muscle's page")
        XCTAssertTrue(app.reveal(chosen.row), "\(chosen.name) cannot be reached after a look at a history")
        chosen.row.tap()
        assertTheLogFormShows(chosen.name)
    }

    /// Choosing on the page closes the whole picker, as a tap on the row does.
    func testAnExerciseCanBeChosenFromItsOwnPage() {
        openPickerFromTheLogForm()
        app.openMuscle("Biceps", in: "Arms", region: "region-arms")
        let exercise = app.pickerExercise(1)
        XCTAssertTrue(app.reveal(exercise.history), "\(exercise.name)'s info button cannot be reached")
        exercise.history.tap()
        let choose = app.buttons["choose-this-exercise"]
        XCTAssertTrue(choose.waitForExistence(timeout: 5), "\(exercise.name)'s page offers no way to choose it")
        choose.tap()
        assertTheLogFormShows(exercise.name)
    }

    /// The log form leads to the same page, and back to the form as it was. The
    /// page has no button there: its exercise is already the one being logged.
    func testTheLogFormOpensItsExercisesPage() {
        let name = "Machine Bench Press"
        openPickerFromTheLogForm()
        chooseBySearch(name)
        let load = app.steppers.matching(NSPredicate(format: "label BEGINSWITH 'Load'")).firstMatch
        XCTAssertTrue(app.reveal(load), "\(name) offers no load")
        load.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { load.value as? String == "1 kilograms" }, "the load was not set")

        let info = app.buttons["log-exercise-info"]
        XCTAssertTrue(app.reveal(info, direction: .down), "the log form does not lead to its exercise's page")
        XCTAssertEqual(info.label, "Details for \(name)")
        info.tap()
        assertThePageShows(name, muscle: "Chest")
        XCTAssertFalse(app.buttons["log-this-exercise"].exists, "a page opened from the log form opens the form again")
        XCTAssertFalse(app.buttons["choose-this-exercise"].exists, "the exercise being logged is offered as a choice")

        app.navigationBars[name].buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Log Training"].waitForExistence(timeout: 5), "Back did not return to the form")
        assertTheLogFormShows(name)
        XCTAssertTrue(app.reveal(load), "the form lost its load field")
        XCTAssertEqual(load.value as? String, "1 kilograms", "looking at the page lost what was set in the form")
        app.navigationBars["Log Training"].buttons["Cancel"].tap()
    }

    /// At the largest text size nothing on the page is lost: the facts can be
    /// read, and the button can be tapped without scrolling to it.
    func testAnExercisesPageAtTheLargestTextSize() {
        app.terminate()
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        openLibrary()
        // By search: at this size a body area's row is taller than a swipe.
        let name = "Hammer Curl"
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "the exercise browser has no search field")
        field.tap()
        field.typeText(name + "\n")
        let row = libraryRow(where: "label BEGINSWITH '\(name)'")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "the library does not list \(name)")
        app.waitUntilSettled(row)
        row.tap()
        let log = app.buttons["log-this-exercise"]
        XCTAssertTrue(log.waitForExistence(timeout: 10), "the page offers no way to log")
        XCTAssertTrue(log.isHittable, "the page's button is off the screen")
        let main = app.staticText(beginningWith: "Main muscle")
        // Dragged from above the button, which fills the bottom of the page at this
        // size and does not scroll it. Not `reveal`: its flicks carry the line past
        // the window, and it comes back only on a list.
        func bringClearOfTheButton(_ element: XCUIElement) -> Bool {
            for _ in 0..<12 {
                if app.isRevealed(element), element.frame.maxY <= log.frame.minY { return true }
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
                    .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)))
            }
            return false
        }
        XCTAssertTrue(bringClearOfTheButton(main), "the page does not say its main muscle")
        XCTAssertLessThanOrEqual(main.frame.maxX, app.frame.maxX, "the main muscle runs off the screen")
        XCTAssertTrue(bringClearOfTheButton(app.staticTexts["No history yet"]), "the page's history cannot be reached")
    }

    /// "When an exercise is entered it should be later tracked so user can know
    /// his past performance in the exercise."
    ///
    /// `ExerciseProgressStore` has existed since 2026-09-18 but had no UI at
    /// all until `ExerciseProgressView`, so nothing checked that reaching it
    /// from a browsed exercise works, or that the page says something when
    /// there is nothing to show. A blank page would satisfy "the button works".
    ///
    /// The three honest states are: nothing logged, one session (too few for a
    /// line), or a chart with dated sessions. This accepts all three and fails
    /// on a blank page, because which one applies depends on what is in the
    /// database and that is not what is under test.
    func testAnExerciseOpensOnAHistoryThatSaysSomethingHonest() {
        openBiceps()
        let exercise = app.firstElement(identifierPrefix: "exercise-row-")
        XCTAssertTrue(app.reveal(exercise), "Biceps listed no exercises")
        exercise.tap()

        let nothingLogged = app.staticTexts["No history yet"]
        let oneSession = app.staticTexts.containing(
            NSPredicate(format: "label CONTAINS %@", "One session logged")
        ).firstMatch
        let datedSessions = app.staticTexts.containing(
            NSPredicate(format: "label BEGINSWITH %@", "on ")
        ).firstMatch

        XCTAssertTrue(nothingLogged.waitForExistence(timeout: 5)
                      || oneSession.exists
                      || datedSessions.exists,
                      "an exercise page must say something about the exercise's history — "
                      + "either that there is none, or which sessions there are. "
                      + "A blank page is the failure this is here to catch.")
    }

    // MARK: - Fasting toggle

    /// "Toggle (religious fasting/intermittent fasting)", where religious counts
    /// Fajr→Maghrib and intermittent takes when the user last ate.
    ///
    /// What matters is that the toggle *changes what is asked for* — that is the
    /// whole request, since before it every screen assumed religious.
    func testFastingTogglesBetweenReligiousAndIntermittent() {
        openModule("Fasting")
        XCTAssertTrue(app.navigationBars["Fasting"].waitForExistence(timeout: 10))

        let toggle = app.element("fasting-mode")
        XCTAssertTrue(app.reveal(toggle), "the fasting mode toggle is missing")

        // Religious is the default, and it reports a Fajr→Maghrib window — or,
        // with no location configured, says the window cannot be computed rather
        // than inventing one.
        XCTAssertTrue(
            app.staticTexts.containing(
                NSPredicate(format: "label CONTAINS[c] %@", "prayer")
            ).firstMatch.exists,
            "religious mode must talk about prayer times, and must say so when they are not cached")

        // Switching to intermittent asks for a time the user supplies, not for
        // a prayer.
        let intermittent = app.buttons["Intermittent"]
        XCTAssertTrue(app.reveal(intermittent), "the toggle must offer intermittent fasting")
        intermittent.tap()

        let lastAte = app.element("last-ate-at")
        XCTAssertTrue(app.reveal(lastAte),
                      "intermittent mode must ask when the user last ate")
        let start = app.buttons["start-intermittent"]
        XCTAssertTrue(app.reveal(start),
                      "intermittent mode must offer to start the fast from that time")
    }

    // MARK: - Which source wins

    /// "User gets to pick when setting up their profile and can change it later
    /// from settings."
    ///
    /// Per domain, and undecided until asked — those are the two decisions that
    /// were actually made, and both are per-domain rather than global because
    /// there is no defensible global answer.
    func testSyncSourcePreferenceIsPerDomainAndStartsUndecided() {
        openSettings()

        let link = app.element("sync-source-preference-link")
        XCTAssertTrue(app.reveal(link), "the source preference must be reachable from Settings")
        link.tap()
        XCTAssertTrue(app.navigationBars["Which source wins"].waitForExistence(timeout: 10))

        // Every domain is offered, not a subset.
        for domain in ["sleep", "heartRate", "hrv", "steps", "energy",
                       "bodyComposition", "workouts"] {
            XCTAssertTrue(app.reveal(app.element("sync-source-\(domain)")),
                          "the \(domain) domain is not offered a source preference")
        }

        // Nothing is pre-decided. `allPreferences()` is empty on a fresh
        // install, and every row must read as undecided rather than defaulting
        // to a side the user was never asked about.
        XCTAssertTrue(
            app.staticTexts.matching(
                NSPredicate(format: "label == %@", "Undecided")
            ).firstMatch.exists,
            "an unasked domain must read as undecided, not carry a default")

        // Choosing one domain must not decide another — that is the whole
        // reason the preference is per domain.
        let sleep = app.element("sync-source-sleep")
        XCTAssertTrue(app.reveal(sleep))
        sleep.tap()
        let appleHealth = app.buttons["Apple Health"]
        XCTAssertTrue(appleHealth.waitForExistence(timeout: 5),
                      "choosing a source must offer the built-in sources")
        appleHealth.tap()

        XCTAssertTrue(app.staticTexts.matching(
            NSPredicate(format: "label == %@", "Undecided")
        ).firstMatch.exists,
        "deciding sleep must leave the other domains undecided")
    }

    // MARK: - Drink logging

    /// "Water logging: add other drinks, counted with his calories."
    ///
    /// A drink has to be pickable, loggable, and then counted — a screen that
    /// accepts a drink and never reports its calories anywhere would pass a
    /// test that only checked the first half.
    ///
    /// Pepsi specifically, not "the first drink": the catalogue is ordered with
    /// `catalog_water` first, and water is 0 kcal, so water is legitimately
    /// absent from a calorie total. Picking the first row and then asserting one
    /// would have been a test that could only ever fail.
    /// BRD §6.2: a drink's caffeine is part of the one entry. The logger states
    /// it for the amount chosen, before anything is logged, and scales it with
    /// the amount. Cancelled at the end, so nothing is written.
    func testTheDrinkLoggerStatesCaffeineForTheAmountChosen() {
        openModule("Hydration")
        XCTAssertTrue(app.navigationBars["Hydration"].waitForExistence(timeout: 10))
        let log = app.buttons["Log a drink"]
        XCTAssertTrue(app.reveal(log), "logging a drink must be reachable from Hydration")
        log.tap()
        XCTAssertTrue(app.navigationBars["Log a drink"].waitForExistence(timeout: 10))

        // 240 mL, 95 mg in `CatalogDrinks`.
        let coffee = app.element("drink-row-catalog_coffee_black")
        XCTAssertTrue(app.reveal(coffee), "the drink catalogue did not offer Black Coffee")
        coffee.tap()

        let label = app.staticTexts["Caffeine"]
        XCTAssertTrue(app.reveal(label), "the logger does not state the drink's caffeine")
        XCTAssertTrue(app.staticTexts["95 mg"].exists, "a full serving of black coffee should read 95 mg")

        // Half the serving, half the caffeine.
        let amount = app.textFields["Custom amount, in mL"]
        XCTAssertTrue(app.reveal(amount))
        amount.tap()
        amount.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 6) + "120")
        XCTAssertTrue(app.reveal(label))
        XCTAssertTrue(app.staticTexts["47.5 mg"].waitForExistence(timeout: 5),
                      "120 mL should state half the caffeine; shown: "
                      + "\(app.staticTexts.allElementsBoundByIndex.map(\.label).filter { $0.hasSuffix("mg") })")

        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.navigationBars["Log a drink"].waitForNonExistence(timeout: 10))
    }

    /// BRD §6.2 "editable": a catalog drink's caffeine can be set to the
    /// person's own figure and put back. Restores the typical value at the end
    /// and cancels, so the simulator is left as it was.
    func testACatalogDrinksCaffeineCanBeChangedAndPutBack() {
        openModule("Hydration")
        XCTAssertTrue(app.navigationBars["Hydration"].waitForExistence(timeout: 10))
        let log = app.buttons["Log a drink"]
        XCTAssertTrue(app.reveal(log))
        log.tap()
        let coffee = app.element("drink-row-catalog_coffee_black")
        XCTAssertTrue(app.reveal(coffee))
        coffee.tap()

        let change = app.buttons["drink-change-caffeine"]
        XCTAssertTrue(app.reveal(change), "a catalog coffee offers no way to change its caffeine")
        change.tap()
        let field = app.textFields["number-sheet-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5), "the caffeine sheet did not open")
        field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 6) + "140")
        app.buttons["number-sheet-save"].tap()

        XCTAssertTrue(app.reveal(app.staticTexts["Caffeine (your figure)"]),
                      "the changed figure is not marked as the person's")
        XCTAssertTrue(app.staticTexts["140 mg"].exists)

        XCTAssertTrue(app.reveal(change))
        change.tap()
        XCTAssertTrue(app.buttons["number-sheet-reset"].waitForExistence(timeout: 5))
        app.buttons["number-sheet-reset"].tap()
        XCTAssertTrue(app.reveal(app.staticTexts["Caffeine"]))
        XCTAssertTrue(app.staticTexts["95 mg"].exists, "putting the typical value back did not restore 95 mg")

        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.navigationBars["Log a drink"].waitForNonExistence(timeout: 10))
    }

    /// Two quick presses of Log are one drink. The sheet stays open for a drink
    /// with a note, so a second press used to save the drink again.
    func testPressingLogTwiceSavesTheDrinkOnce() {
        openModule("Hydration")
        XCTAssertTrue(app.navigationBars["Hydration"].waitForExistence(timeout: 10))
        let before = hydrationTotal()

        app.buttons["Log a drink"].tap()
        let drink = app.element("drink-row-catalog_pepsi")
        XCTAssertTrue(app.reveal(drink), "the drink catalogue did not offer Pepsi")
        drink.tap()
        app.navigationBars["Log a drink"].buttons["Log"].doubleTap()

        // The second press must not close the note unread either.
        assertTheSavedNoteIsInSight()
        app.navigationBars["Log a drink"].buttons["Done"].tap()
        XCTAssertTrue(app.navigationBars["Log a drink"].waitForNonExistence(timeout: 10))
        XCTAssertEqual(hydrationTotal(), before + 355, "two presses of Log did not save one 355 mL drink")
    }

    /// The same drink again within five minutes is saved with the question "Did
    /// you mean to log this drink?". No is an answer: the note can delete it.
    func testADrinkLoggedAgainCanBeDeletedFromItsNote() {
        openModule("Hydration")
        XCTAssertTrue(app.navigationBars["Hydration"].waitForExistence(timeout: 10))
        let bar = app.navigationBars["Log a drink"]
        func logPepsi() {
            app.buttons["Log a drink"].tap()
            let drink = app.element("drink-row-catalog_pepsi")
            XCTAssertTrue(app.reveal(drink), "the drink catalogue did not offer Pepsi")
            drink.tap()
            bar.buttons["Log"].tap()
            assertTheSavedNoteIsInSight()
        }

        logPepsi()
        bar.buttons["Done"].tap()
        XCTAssertTrue(bar.waitForNonExistence(timeout: 10))
        let once = hydrationTotal()

        logPepsi()
        XCTAssertTrue(app.staticText(beginningWith: "Similar drink logged").exists,
                      "the second Pepsi in a minute is not questioned")
        let delete = app.buttons["drink-delete-duplicate"]
        XCTAssertTrue(delete.exists && delete.isHittable, "the question has no way to say no")
        delete.tap()
        XCTAssertTrue(app.confirmDeletion(), "deleting the drink did not ask first")
        XCTAssertTrue(bar.waitForNonExistence(timeout: 10), "the sheet stayed open on a deleted drink")
        XCTAssertEqual(hydrationTotal(), once, "the second Pepsi is still counted")
    }

    func testLoggingADrinkShowsItOnTheDashboardWithCalories() {
        openModule("Hydration")
        XCTAssertTrue(app.navigationBars["Hydration"].waitForExistence(timeout: 10))

        let log = app.buttons["Log a drink"]
        XCTAssertTrue(app.reveal(log), "logging a drink must be reachable from Hydration")
        log.tap()
        XCTAssertTrue(app.navigationBars["Log a drink"].waitForExistence(timeout: 10),
                      "the drink logger did not open")

        // 355 mL, 150 kcal in `DrinkCatalog` — a drink that carries calories, so
        // the request's "counted with his calories" is actually exercised.
        let drink = app.element("drink-row-catalog_pepsi")
        XCTAssertTrue(app.reveal(drink), "the drink catalogue did not offer Pepsi")
        drink.tap()

        // The amount section only exists once a drink is chosen, and the
        // nutrition summary with it.
        let logButton = app.buttons["Log"]
        XCTAssertTrue(app.reveal(logButton), "the Log button must appear once a drink is chosen")
        logButton.tap()

        // Pepsi has 41 g of sugar, so the service always returns a note and the
        // sheet stays open to show it. It must show it *there*: the note used to
        // be drawn under the whole drink list, so nothing seemed to happen, Log
        // could be pressed again, and the only way out in view said Cancel.
        assertTheSavedNoteIsInSight()
        app.navigationBars["Log a drink"].buttons["Done"].tap()
        XCTAssertTrue(app.navigationBars["Log a drink"].waitForNonExistence(timeout: 10),
                      "the drink logger did not close, so the dashboard cannot be read")

        // And the drink itself is listed by name, not just rolled into a number.
        XCTAssertTrue(
            app.staticTexts.containing(
                NSPredicate(format: "label CONTAINS[c] %@", "Pepsi")
            ).firstMatch.exists,
            "the logged drink must be listed on the dashboard by name")

        // The separate line is gone from *this* screen. Checked here, while
        // Hydration is still on screen: after navigating to Today the query
        // would answer trivially, and an assertion that cannot fail is not one.
        // This is the only check in the test that can only pass after the
        // 2026-09-27 change, so it is what catches the section being restored.
        XCTAssertFalse(app.staticTexts["From drinks"].exists,
                       "the separate drink-calorie line was superseded and must not come back")
        // The simulator has not allowed Almanac to write to Health, so no entry
        // may claim to be waiting for it (§5.5's status shows only once it can).
        XCTAssertFalse(app.descendants(matching: .any)["hydration.pending-health"].exists,
                       "an entry is marked as waiting for Apple Health although Almanac cannot write there")

        // The drink's calories are part of the day's *one* energy total, on
        // Today, rather than a second figure here. So the assertion has to go
        // there: a drink this screen accepts but that never reaches the day's
        // total would pass a check that only looked at Hydration.
        //
        // This is the reverse of what the test asserted until 2026-09-27, when
        // a "From drinks" line kept the two apart on purpose.
        // `owner-decisions` §6 argued for that on the grounds that a catalog
        // drink is an uncited estimate and food is a cited figure, so summing
        // them would launder one into the other. The owner chose the other
        // branch. The reasoning still describes the data — the qualifier is
        // still written per row to `hydration_log.value_qualifier` and the
        // per-drink labels in the logger are untouched — so what the total
        // gives up is only the visible separation, and says so in words instead.
        //
        // Getting there by tapping the "Today" tab works, and not for the
        // reason a `TabView` usually does: Hydration is a `NavigationLink`
        // pushed inside the Today destination's own `NavigationStack`, so
        // tapping the already-selected tab is normally a no-op that leaves the
        // stack pushed. Here it is not — the tap comes back to the Today root
        // with the stack unwound. Recorded because it reads as a bug, and the
        // obvious "fix" (relaunching, or unwinding by hand) swaps working
        // navigation for something slower and just as easy to get wrong.
        let todayTab = app.buttons["Today"].firstMatch
        XCTAssertTrue(todayTab.waitForExistence(timeout: 10),
                      "the Today tab must be reachable from a logged module")
        todayTab.tap()

        // The metric rows sit at the top of Today, so come back up before
        // reading them.
        for _ in 0..<8 { app.swipeDown() }

        // So ask the question of the screen's own words rather than of a query
        // for one of them. XCTest keeps off-screen rows in the tree either way,
        // which is the point: an assertion phrased as "scroll to this text"
        // cannot report the case where the text is absent, because walking to
        // the end of the page still ends in a failure that reads like "not on
        // this screen" rather than "not on any screen" — and takes twenty-four
        // swipes to say it.
        //
        // Matched on the whole shape, not the exact string, because two things
        // vary and neither is what is being tested: whether food is also logged
        // turns "1 drink counted" into "3 foods and 1 drink counted", and a
        // re-run logs a second Pepsi, so the count is not always one. This suite
        // has to pass on a virgin and a populated database alike.
        //
        // Both words are required. Bare "drink" would also match a stray mention
        // elsewhere on the screen and pass on a day where the drink had not been
        // counted at all — the failure this test exists to catch. "counted" is
        // `DayEnergy.summary`'s word and nothing else's.
        let labels = app.staticTexts.allElementsBoundByIndex.map(\.label)
        XCTAssertTrue(
            labels.contains {
                $0.localizedCaseInsensitiveContains("drink")
                    && $0.localizedCaseInsensitiveContains("counted")
            },
            """
            a logged drink's calories must reach the day's energy total and be \
            named in it on Today
            on screen: \(labels)
            """)
    }

    // MARK: - Helpers

    // MARK: - Health access per feature (BRD §5.5, owner 2026-10-17)

    /// Settings offers Health access one feature at a time, and all at once.
    /// Not tapped: the simulator cannot answer HealthKit's sheet.
    func testHealthAccessIsOfferedPerFeatureAndAllAtOnce() {
        openSettings()
        for id in ["all", "water", "sleep", "activity", "heart", "body"] {
            XCTAssertTrue(app.reveal(app.buttons["health-connect-\(id)"]), "no health-connect-\(id) in Settings")
        }
    }

    // MARK: - App Intents (BRD §6.21)

    /// The water widget's button runs `LogWaterIntent.perform()`. The app is
    /// relaunched to run that same intent once against its database, and
    /// Hydration's total must go up by exactly one glass. A total, not a row:
    /// the simulator's database carries earlier runs' water.
    func testTheWaterWidgetsIntentLogsOneGlass() {
        let total = app.staticTexts["hydration-today-total"]
        openModule("Hydration")
        XCTAssertTrue(total.waitForExistence(timeout: 10), "Hydration shows no total")
        let before = Self.milliliters(total.label)

        app.terminate()
        app.launchArguments.append("-AlmanacRunLogWaterIntent")
        app.launch()
        openModule("Hydration")
        XCTAssertTrue(total.waitForExistence(timeout: 10), "Hydration shows no total after the intent")
        // The intent is async and finishes after launch; the screen follows it.
        let added = NSPredicate { _, _ in Self.milliliters(total.label) == before + 250 }
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: added, object: nil)], timeout: 10),
                       .completed, "\(before) mL became '\(total.label)', not \(before + 250) mL")
    }

    /// The fasting widget's two buttons run `StartFastIntent` and
    /// `EndFastIntent`. Each is run once in a relaunch, and the Fasting screen's
    /// intermittent half must follow: a running fast after the start, a broken
    /// one after the end.
    ///
    /// The end runs first as well, so a fast left running by an earlier run
    /// cannot stand in for the start. A start that does nothing fails at "no
    /// fast is running"; an end that does nothing fails at either end. Each
    /// state is asserted by a control that only it shows, never by absence:
    /// the list is lazy, so an absent row can just be off-screen.
    func testTheFastingWidgetsIntentsStartAndEndAFast() {
        let start = app.buttons["start-intermittent"]
        let breakNow = app.buttons["break-fast-now"]

        runFastIntent("end")
        XCTAssertTrue(app.reveal(start),
                      "a fast is still running after the end intent: \(fastingScreenText())")

        runFastIntent("start")
        XCTAssertTrue(app.reveal(breakNow),
                      "no fast is running after the start intent: \(fastingScreenText())")
        XCTAssertTrue(app.reveal(app.element("fasting-if-elapsed")),
                      "the running fast shows no elapsed time: \(fastingScreenText())")

        runFastIntent("end")
        XCTAssertTrue(app.reveal(start),
                      "the fast the start intent began is still running after the end intent: \(fastingScreenText())")
        XCTAssertTrue(app.reveal(app.staticTexts["Broken"]),
                      "the ended fast is not shown as broken: \(fastingScreenText())")
    }

    /// Relaunches with the intent to run, then opens Fasting's intermittent half.
    private func runFastIntent(_ which: String) {
        app.terminate()
        while let index = app.launchArguments.firstIndex(of: "-AlmanacRunFastIntent") {
            app.launchArguments.removeSubrange(index...index + 1)
        }
        app.launchArguments += ["-AlmanacRunFastIntent", which]
        app.launch()
        openModule("Fasting")
        XCTAssertTrue(app.navigationBars["Fasting"].waitForExistence(timeout: 10), "Fasting did not open")
        let intermittent = app.buttons["Intermittent"]
        XCTAssertTrue(app.reveal(intermittent), "the toggle offers no intermittent half")
        intermittent.tap()
        // A religious fast running today is left alone by both intents, by
        // design, so this test has nothing to drive.
        if app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "religious fast is running"))
            .firstMatch.exists {
            XCTFail("today's religious fast is running, so the intents defer to it: \(fastingScreenText())")
        }
    }

    private func fastingScreenText() -> [String] { app.staticTexts.allElementsBoundByIndex.map(\.label) }

    /// "1,250 mL" → 1250.
    private static func milliliters(_ label: String) -> Int { Int(label.filter(\.isNumber)) ?? -1 }

    /// Training > Browse exercises > Arms > Biceps.
    private func openBiceps() {
        openLibrary()
        app.openMuscle("Biceps", in: "Arms", region: "region-arms")
    }

    private func openLibrary() {
        openModule("Training")
        XCTAssertTrue(app.navigationBars["Training"].waitForExistence(timeout: 10))
        let browse = app.element("exercise-library-link")
        XCTAssertTrue(app.reveal(browse), "the exercise library must be reachable from Training")
        app.waitUntilSettled(browse)
        browse.tap()
        XCTAssertTrue(app.navigationBars["Exercises"].waitForExistence(timeout: 10),
                      "the exercise library did not open")
    }

    /// Training > Log training > Choose an exercise.
    private func openPickerFromTheLogForm() {
        openModule("Training")
        let log = app.buttons["Log training"]
        XCTAssertTrue(log.waitForExistence(timeout: 10), "Training offers no way to log")
        log.tap()
        let choose = app.buttons["Choose an exercise"]
        XCTAssertTrue(choose.waitForExistence(timeout: 10), "the training form offers no exercise to choose")
        choose.tap()
        XCTAssertTrue(app.navigationBars["Choose Exercise"].waitForExistence(timeout: 10),
                      "the exercise picker did not open")
    }

    /// The log form's exercise row once `name` is chosen: the name, then the
    /// type. Only for a form with no picker over it, whose rows start the same.
    private func formRow(for name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    /// The picker has gone, whichever of its pages it was on, and the form it
    /// was over names `name`.
    private func assertTheLogFormShows(_ name: String) {
        for page in ["Biceps", "Arms", "Choose Exercise"] {
            XCTAssertTrue(app.navigationBars[page].waitForNonExistence(timeout: 5),
                          "the picker is still open, on \(page)")
        }
        XCTAssertTrue(formRow(for: name).waitForExistence(timeout: 5), "the log form does not show \(name)")
        XCTAssertFalse(app.buttons["Choose an exercise"].exists, "the log form still asks for an exercise")
        XCTAssertTrue(app.navigationBars["Log Training"].buttons["Save"].isEnabled,
                      "\(name) was chosen and the log form cannot be saved")
    }

    /// `name`'s page: its picture, and its main muscle.
    private func assertThePageShows(_ name: String, muscle: String) {
        XCTAssertTrue(app.navigationBars[name].waitForExistence(timeout: 5), "\(name)'s page did not open")
        XCTAssertTrue(app.images["exercise-picture"].waitForExistence(timeout: 5), "\(name)'s page has no picture")
        let main = app.staticText(beginningWith: "Main muscle")
        XCTAssertTrue(main.exists, "\(name)'s page does not say its main muscle")
        XCTAssertTrue(main.label.contains(muscle), "\(name)'s main muscle is not \(muscle): \(main.label)")
    }

    /// Opens the picker again from the log form's exercise row.
    private func changeExercise(from old: String, to new: String) {
        let row = formRow(for: old)
        XCTAssertTrue(app.reveal(row, direction: .down), "the log form's row for \(old) cannot be reached")
        row.tap()
        XCTAssertTrue(app.navigationBars["Choose Exercise"].waitForExistence(timeout: 10),
                      "the exercise picker did not open again")
        chooseBySearch(new)
    }

    /// Finds `name` with the open picker's search and chooses it.
    private func chooseBySearch(_ name: String) {
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "the exercise picker has no search field")
        field.tap()
        field.typeText(name)
        let row = libraryRow(where: "label BEGINSWITH '\(name)'")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "\(name) is missing from the exercise picker")
        row.tap()
        assertTheLogFormShows(name)
    }

    /// Searches the open browser. The comma is what VoiceOver reads between the
    /// equipment and the muscle, where the screen shows a dot.
    private func assertASearchTellsTheFacePullsApart() {
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "the exercise browser has no search field")
        field.tap()
        field.typeText("Face Pull")
        for muscle in ["Shoulders", "Upper Back"] {
            XCTAssertTrue(libraryRow(where: "label CONTAINS 'Cable, \(muscle)'").waitForExistence(timeout: 5),
                          "no Face Pull row says it is for \(muscle)")
        }
    }

    /// The first exercise row whose label meets `condition`. A picker's rows
    /// answer to this too.
    private func libraryRow(where condition: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'exercise-row-' AND \(condition)"))
            .firstMatch
    }

    /// Quick Log > Training > `name` > Save, with the numbers the form opens
    /// on, then closes Quick Log, which stays open for another entry.
    private func logThroughQuickLog(_ name: String) {
        let quickLog = app.buttons["quick-log"]
        XCTAssertTrue(quickLog.waitForExistence(timeout: 10), "no Quick log button in the bar")
        quickLog.tap()
        XCTAssertTrue(app.staticTexts["Quick log"].waitForExistence(timeout: 5), "Quick Log did not open")
        let card = app.buttons["quicklog-destination-training"]
        XCTAssertTrue(app.reveal(card), "Quick Log does not offer training")
        // Near its top: a card low in the sheet can sit partly under the bar.
        card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)).tap()
        let form = app.navigationBars["Log Training"]
        XCTAssertTrue(form.waitForExistence(timeout: 5), "the training form did not open")

        // The library's own search field stays in the tree beneath the sheets.
        // The picker's is the one it adds, after it.
        let fieldsBeneath = app.searchFields.count
        let choose = app.buttons["Choose an exercise"]
        XCTAssertTrue(choose.waitForExistence(timeout: 5), "the training form offers no exercise to choose")
        choose.tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { app.searchFields.count > fieldsBeneath },
                      "the exercise picker has no search field")
        let field = app.searchFields.element(boundBy: app.searchFields.count - 1)
        field.tap()
        field.typeText(name)
        let row = libraryRow(where: "label CONTAINS '\(name)'")
        XCTAssertTrue(app.reveal(row), "\(name) is missing from the exercise picker")
        row.tap()

        // The form alone would not show it: it stays in the tree under a picker.
        XCTAssertTrue(app.navigationBars["Choose Exercise"].waitForNonExistence(timeout: 5),
                      "choosing \(name) did not close the picker")
        XCTAssertTrue(form.waitForExistence(timeout: 5), "choosing \(name) did not go back to the form")
        form.buttons["Save"].tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: 5), "the training form did not close after saving")
        let close = app.buttons["Close"]
        if close.waitForExistence(timeout: 3) { close.tap() }
        XCTAssertTrue(app.staticTexts["Quick log"].waitForNonExistence(timeout: 5), "Quick Log did not close")
    }

    /// Taps "Log this exercise" on `name`'s own page, checks that the form is
    /// on `name`, and closes it with `button`.
    private func logFromItsOwnPage(_ name: String, closingWith button: String) {
        let log = app.buttons["log-this-exercise"]
        XCTAssertTrue(log.waitForExistence(timeout: 5), "\(name)'s page offers no way to log it")
        log.tap()
        let form = app.navigationBars["Log Training"]
        XCTAssertTrue(form.waitForExistence(timeout: 5), "\"Log this exercise\" did not open the log form")
        assertTheLogFormShows(name)
        form.buttons[button].tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: 5), "the log form did not close with \(button)")
    }

    /// The open exercise's page has `count` bouts in its graph of reps, which
    /// reads them for itself. All were logged today, into one session, which is
    /// what the heading over the list counts.
    private func assertTheExercisePageCounts(_ count: Int) {
        XCTAssertTrue(app.staticTexts["\(count) logged"].waitForExistence(timeout: 5),
                      "the page's graph does not show \(count) logged")
        XCTAssertTrue(app.staticTexts["1 session"].waitForExistence(timeout: 5),
                      "\(count) logged on one day are not headed as one session: "
                      + "\(app.staticTexts.allElementsBoundByIndex.map(\.label))")
    }

    /// Deletes today's bouts of `names` on the Training screen. Without
    /// `mustExist` it does not scroll to look for them.
    private func deleteTodaysBouts(of names: [String], mustExist: Bool) {
        openModule("Training")
        XCTAssertTrue(app.navigationBars["Training"].waitForExistence(timeout: 10))
        for name in names {
            let bout = app.buttons.matching(
                NSPredicate(format: "identifier BEGINSWITH 'today-bout-' AND label CONTAINS %@", name)).firstMatch
            if mustExist { XCTAssertTrue(app.reveal(bout), "\(name) is not on today to be deleted") }
            while bout.waitForExistence(timeout: 2) {
                XCTAssertTrue(app.reveal(bout), "today's \(name) cannot be reached")
                let id = bout.identifier
                bout.swipeLeft()
                let delete = app.buttons["Delete"]
                XCTAssertTrue(delete.waitForExistence(timeout: 5), "today's \(name) offers no delete")
                delete.tap()
                XCTAssertTrue(app.confirmDeletion(), "the delete was not confirmed")
                XCTAssertTrue(app.buttons[id].waitForNonExistence(timeout: 5), "today's \(name) was not deleted")
            }
        }
    }

    /// What the drink sheet shows once a drink with a note is saved: that it is
    /// saved, without scrolling, and Done as the only way on.
    private func assertTheSavedNoteIsInSight(file: StaticString = #filePath, line: UInt = #line) {
        let bar = app.navigationBars["Log a drink"]
        XCTAssertTrue(bar.buttons["Done"].waitForExistence(timeout: 10),
                      "the drink is saved, but the sheet offers no Done", file: file, line: line)
        let saved = app.staticText(beginningWith: "The drink is saved.")
        XCTAssertTrue(saved.exists && saved.isHittable,
                      "nothing in sight says the drink is saved", file: file, line: line)
        XCTAssertFalse(bar.buttons["Log"].exists, "a saved drink can be logged again", file: file, line: line)
        XCTAssertFalse(bar.buttons["Cancel"].exists, "Cancel is offered for a drink already saved", file: file, line: line)
    }

    /// The day's total in mL, as the Hydration screen states it.
    private func hydrationTotal(file: StaticString = #filePath, line: UInt = #line) -> Int {
        let total = app.staticTexts["hydration-today-total"]
        XCTAssertTrue(total.waitForExistence(timeout: 10), "Hydration states no total", file: file, line: line)
        return Int(total.label.filter(\.isNumber)) ?? -1
    }

    private func openModule(_ name: String) {
        XCTAssertTrue(app.buttons["tab-journal"].waitForExistence(timeout: 15), "the Journal tab is missing")
        app.openJournalTab()
        let link = app.buttons[name]
        XCTAssertTrue(app.reveal(link), "\(name) is not reachable from Journal")
        link.tap()
    }

    private func openSettings() {
        XCTAssertTrue(app.buttons["tab-settings"].waitForExistence(timeout: 15), "the Settings tab is missing")
        app.openSettingsTab()
    }
}
