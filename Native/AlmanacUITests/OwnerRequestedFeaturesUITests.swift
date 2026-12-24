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
        let first = "Barbell Seated Calf Raise", second = "Calf Raise On A Dumbbell"
        let firstRow = libraryRow(where: "label CONTAINS '\(first)'")
        let secondRow = libraryRow(where: "label CONTAINS '\(second)'")
        deleteTodaysBouts(of: [first, second], mustExist: false)

        openLibrary()
        // The only exercises on the first page are those under "Recently done".
        XCTAssertFalse(firstRow.exists, "\(first) is under \"Recently done\" before it was logged")
        logThroughQuickLog(first)
        XCTAssertTrue(firstRow.waitForExistence(timeout: 5),
                      "\(first) was logged over the library and is not under \"Recently done\"")

        openMuscle("Calves", in: "Legs", region: "region-legs")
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
        openMuscle("Biceps", in: "Arms", region: "region-arms")
        let exercise = pickerExercise(0)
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

    /// Looking back at an exercise is a detour from choosing one. The history
    /// opens over the muscle's page, choosing nothing, and the way back leads to
    /// that page, where an exercise can still be chosen.
    ///
    /// On a muscle's page because only a picker has the button there: the
    /// library's rows have none, so no library test can cover it.
    func testAHistoryInThePickerLeadsBackToTheChoice() {
        openPickerFromTheLogForm()
        openMuscle("Biceps", in: "Arms", region: "region-arms")
        let lookedAt = pickerExercise(0), chosen = pickerExercise(1)
        XCTAssertTrue(app.reveal(lookedAt.history), "\(lookedAt.name)'s history button cannot be reached")
        lookedAt.history.tap()

        let history = app.navigationBars[lookedAt.name]
        XCTAssertTrue(history.waitForExistence(timeout: 5),
                      "the history button did not open \(lookedAt.name)'s own page")
        XCTAssertTrue(app.staticText(beginningWith: "Every set recorded against this exercise")
                          .waitForExistence(timeout: 5),
                      "\(lookedAt.name)'s page is not its history")

        history.buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Biceps"].waitForExistence(timeout: 5),
                      "going back from a history did not return to the muscle's page")
        XCTAssertTrue(app.reveal(chosen.row), "\(chosen.name) cannot be reached after a look at a history")
        chosen.row.tap()
        assertTheLogFormShows(chosen.name)
    }

    // MARK: - TEMPORARY: remove before the branch is finished

    /// Photographs the library and the picker in Arabic, and in English at the
    /// largest text size, for a person to look at. It asserts only that each
    /// page was reached.
    func testTemporaryBrowseScreenshots() {
        let arabic = ["-AppleLanguages", "(ar)", "-AppleLocale", "ar_SA"]
        let largest = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US",
                       "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        photographSearch("ar", journal: "المفكرة", training: "التدريب", arguments: arabic)
        photographBrowse("ar", journal: "المفكرة", training: "التدريب", arguments: arabic)
        photographPicker("ar", journal: "المفكرة", training: "التدريب",
                         log: "تسجيل التدريب", choose: "اختر تمرينًا")
        photographSearch("ax5", journal: "Journal", training: "Training", arguments: largest)
        photographBrowse("ax5", journal: "Journal", training: "Training", arguments: largest)
        photographPicker("ax5", journal: "Journal", training: "Training",
                         log: "Log training", choose: "Choose an exercise")
    }

    /// The library's results for "face pull": the muscle beside the equipment,
    /// and drawings with a photo. In a launch of its own, so that nothing
    /// after it depends on leaving a search.
    private func photographSearch(_ name: String, journal: String, training: String, arguments: [String]) {
        launchOnTraining(name, journal: journal, training: training, arguments: arguments)
        _ = app.waitUntil(timeout: 1.5) { false }
        let library = app.element("exercise-library-link")
        XCTAssertTrue(app.reveal(library), "\(name): no exercise-library-link to search from")
        app.waitUntilSettled(library)
        library.tap()

        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10), "\(name): the library has no search field")
        field.tap()
        // The return key puts the keyboard away, which would hide most results.
        field.typeText("face pull\n")
        XCTAssertTrue(libraryRow(where: "label CONTAINS 'Face Pull'").waitForExistence(timeout: 5),
                      "\(name): the search found no Face Pull")
        keepScreenshot("browse-\(name)-0-search")
    }

    /// Root > Arms > Biceps > "Done before", one screenshot of each.
    private func photographBrowse(_ name: String, journal: String, training: String, arguments: [String]) {
        launchOnTraining(name, journal: journal, training: training, arguments: arguments)

        for (page, id) in [("1-root", "exercise-library-link"), ("2-region", "region-arms"),
                           ("3-muscle", "muscle-Biceps")] {
            // The page before is still sliding away when its link is tapped.
            _ = app.waitUntil(timeout: 1.5) { false }
            let link = app.element(id)
            XCTAssertTrue(id == "region-arms" ? dragIntoView(id) : app.reveal(link), "\(name): no \(id)")
            app.waitUntilSettled(link)
            link.tap()
            keepScreenshot("browse-\(name)-\(page)")
        }

        // The chips scroll sideways, and at the largest size the last one starts
        // off the screen's trailing edge.
        let done = app.element("filter-done")
        XCTAssertTrue(done.waitForExistence(timeout: 5), "\(name): no filter-done")
        for _ in 0..<4 where !app.frame.contains(CGPoint(x: done.frame.midX, y: done.frame.midY)) {
            let right = CGVector(dx: 0.85, dy: 0), left = CGVector(dx: 0.15, dy: 0)
            let towardsLeading = done.frame.midX > app.frame.maxX
            let row = CGVector(dx: 0, dy: done.frame.midY)
            app.coordinate(withNormalizedOffset: towardsLeading ? right : left).withOffset(row)
                .press(forDuration: 0.05, thenDragTo:
                    app.coordinate(withNormalizedOffset: towardsLeading ? left : right).withOffset(row))
        }
        keepScreenshot("browse-\(name)-4-chips")
        done.tap()
        XCTAssertTrue(app.buttons["clear-filters"].waitForExistence(timeout: 5),
                      "\(name): filter-done did not empty the list")
        keepScreenshot("browse-\(name)-5-no-match")
    }

    /// A fresh launch, left on the Training screen.
    private func launchOnTraining(_ name: String, journal: String, training: String, arguments: [String]) {
        app.terminate()
        app.launchArguments = arguments
        app.launch()
        let tab = app.buttons["tab-journal"]
        XCTAssertTrue(tab.waitForExistence(timeout: 15), "\(name): no bottom bar")
        tab.tap()
        XCTAssertTrue(app.navigationBars[journal].waitForExistence(timeout: 10), "\(name): Journal did not open")
        let module = app.buttons[training]
        XCTAssertTrue(app.reveal(module), "\(name): no Training row")
        module.tap()
    }

    /// Brings a row of the browser's first page between the search field and the
    /// bottom bar with short, slow drags. Not `reveal`: at the largest size its
    /// flick goes past Arms, and its way back starts on the search field, which
    /// moves nothing. The page has just opened at its top, so the row can only
    /// be further down, and a drag is shorter than the space between the two, so
    /// it cannot carry the row past.
    private func dragIntoView(_ id: String) -> Bool {
        let row = app.buttons[id], field = app.searchFields.firstMatch
        // Above the bar, which takes the last 116 points of the screen.
        let floor = app.frame.height * 0.8
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.52))
        for _ in 0..<20 {
            if row.exists, row.frame.midY > field.frame.maxY + 8, row.frame.midY < floor { return true }
            // Held at the end, so that letting go does not throw the list.
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.2)
        }
        return false
    }

    /// Training > Log training > Choose an exercise, in the launch before it:
    /// the picker's first page, then its Biceps page.
    private func photographPicker(_ name: String, journal: String, training: String,
                                  log: String, choose: String) {
        // The tab already showing goes back to its first page.
        app.buttons["tab-journal"].tap()
        XCTAssertTrue(app.navigationBars[journal].waitForExistence(timeout: 10), "\(name): no way back to Journal")
        for label in [training, log, choose] {
            // As above: the screen before is still moving.
            _ = app.waitUntil(timeout: 1.5) { false }
            let button = app.buttons[label].firstMatch
            XCTAssertTrue(app.reveal(button), "\(name): no \(label) on the way to the picker")
            button.tap()
        }
        // Any area: at the largest size Arms may start below the screen, unbuilt.
        let areas = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "region-"))
        XCTAssertTrue(areas.firstMatch.waitForExistence(timeout: 10), "\(name): the picker did not open")
        keepScreenshot("picker-\(name)-1-root")
        for id in ["region-arms", "muscle-Biceps"] {
            _ = app.waitUntil(timeout: 1.5) { false }
            let link = app.element(id)
            XCTAssertTrue(id == "region-arms" ? dragIntoView(id) : app.reveal(link),
                          "\(name): no \(id) in the picker")
            link.tap()
        }
        XCTAssertTrue(app.element("filter-done").waitForExistence(timeout: 5),
                      "\(name): the picker's Biceps page did not open")
        keepScreenshot("picker-\(name)-2-biceps")
    }

    private func keepScreenshot(_ name: String) {
        _ = app.waitUntil(timeout: 1.5) { false }
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    // MARK: - END TEMPORARY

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
        let field = app.alerts.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "the caffeine box did not open")
        field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 6) + "140")
        app.alerts.buttons["Save"].tap()

        XCTAssertTrue(app.reveal(app.staticTexts["Caffeine (your figure)"]),
                      "the changed figure is not marked as the person's")
        XCTAssertTrue(app.staticTexts["140 mg"].exists)

        XCTAssertTrue(app.reveal(change))
        change.tap()
        XCTAssertTrue(app.alerts.buttons["Use the typical value"].waitForExistence(timeout: 5))
        app.alerts.buttons["Use the typical value"].tap()
        XCTAssertTrue(app.reveal(app.staticTexts["Caffeine"]))
        XCTAssertTrue(app.staticTexts["95 mg"].exists, "putting the typical value back did not restore 95 mg")

        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.navigationBars["Log a drink"].waitForNonExistence(timeout: 10))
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

        // The sheet dismisses itself *only* when the service returned no
        // warnings (`HydrationLoggingView`, line 212) — and on a re-run it will
        // warn "Similar drink logged Ns ago", so it deliberately stays open to
        // be read. Asserting a dismissal that may not happen was a test that
        // passed on a fresh simulator and failed on the second run.
        let cancel = app.buttons["Cancel"]
        if cancel.waitForExistence(timeout: 3) { cancel.tap() }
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
        openMuscle("Biceps", in: "Arms", region: "region-arms")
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

    /// The `index`th exercise on the picker's page: its row, its history button,
    /// and its name, which only the history button's label gives without the
    /// equipment after it.
    private func pickerExercise(_ index: Int) -> (row: XCUIElement, history: XCUIElement, name: String) {
        let prefix = "exercise-history-", spoken = "History for "
        let button = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix))
            .element(boundBy: index)
        XCTAssertTrue(button.waitForExistence(timeout: 5),
                      "the picker's page has no history button number \(index + 1)")
        let identifier = button.identifier, label = button.label
        XCTAssertTrue(label.hasPrefix(spoken), "a history button does not say whose it is: \(label)")
        return (app.buttons["exercise-row-\(identifier.dropFirst(prefix.count))"], app.buttons[identifier],
                String(label.dropFirst(spoken.count)))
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

    /// From the browser's first page, in the library or in a picker, checking
    /// that each tap pushes a page titled with what was tapped.
    private func openMuscle(_ muscle: String, in area: String, region: String) {
        let areaRow = app.element(region)
        XCTAssertTrue(app.reveal(areaRow), "the exercise browser does not list \(area)")
        areaRow.tap()
        XCTAssertTrue(app.navigationBars[area].waitForExistence(timeout: 10),
                      "tapping \(area) did not push a page of its muscles")

        let muscleRow = app.element("muscle-\(muscle)")
        XCTAssertTrue(app.reveal(muscleRow), "\(area) does not list \(muscle)")
        muscleRow.tap()
        XCTAssertTrue(app.navigationBars[muscle].waitForExistence(timeout: 10),
                      "tapping \(muscle) did not push a page of its exercises")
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
                XCTAssertTrue(app.buttons[id].waitForNonExistence(timeout: 5), "today's \(name) was not deleted")
            }
        }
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
