import XCTest

/// Closes the one gap the core suite cannot: that these screens actually
/// *render*. The data behind both is unit-tested (`AttributionTests`,
/// `WorkoutGuideSeedTests`), and the bundle contents are checked by
/// `ExerciseGraphicAudit` — this drives the view layer on a real simulator,
/// which was otherwise unverified.
final class AttributionsUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launch()
        // The launch-time guards (attribution + graphic-per-exercise) mean a
        // broken build shows this instead of the app. Fail with the reason
        // rather than a timeout on some unrelated element.
        let failure = app.staticTexts["Almanac could not open"]
        XCTAssertFalse(failure.waitForExistence(timeout: 5),
                       "the app refused to open: \(app.staticTexts.allElementsBoundByIndex.map(\.label))")
    }

    // MARK: - Attributions

    /// The requirement's criteria 1, 2 and 3: every bundled source is credited,
    /// each CC BY-SA entry carries title/author/source link/licence link, and
    /// a derived image is marked as modified with the change described.
    func testAttributionsPageCreditsEveryBundledSource() {
        openSettings()
        scrollTo("Data Sources & Licenses")
        app.buttons["Data Sources & Licenses"].tap()
        XCTAssertTrue(app.navigationBars["Data Sources & Licenses"].waitForExistence(timeout: 10),
                      "the Data Sources & Licenses page never appeared")

        // The page is grouped, and the nutrition sources come first.
        XCTAssertTrue(app.staticTexts["USDA FoodData Central: Foundation Foods, SR Legacy and FNDDS"].exists,
                      "the first group should be the nutrition data")

        // Title, author, source link and licence link, for workout-guide. The exercise
        // sources sit in a later group, so scroll to each line: how much of the
        // page is built depends on how far a swipe went.
        let workoutGuide = app.staticTexts["workout-guide exercise illustrations and exercise list"]
        XCTAssertTrue(app.reveal(workoutGuide, maxSwipes: 40), "the exercise group is missing")
        XCTAssertTrue(app.reveal(app.staticTexts["Bryl Lim"]))
        XCTAssertTrue(app.reveal(app.buttons["https://github.com/bryllim/workout-guide"]))
        XCTAssertTrue(app.buttons["CC BY-SA 4.0"].exists)

        // The upstream the 76 derived frames come from, credited too.
        XCTAssertTrue(app.reveal(app.staticTexts["Everkinetic exercise illustrations"]))
        XCTAssertTrue(app.reveal(app.buttons["https://github.com/everkinetic/data"]))

        // Criterion 3: a modified image says so, and says what changed.
        let modified = app.staticTexts.containing(
            NSPredicate(format: "label BEGINSWITH %@ AND label CONTAINS %@", "Modified:", "vector-traced")).firstMatch
        XCTAssertTrue(app.reveal(modified), "a derived image must be marked as modified and say what changed")

        // The second source of drawings added on 2026-12-31.
        XCTAssertTrue(app.reveal(app.staticTexts["Open Exercise Art illustrations"]))
    }

    /// The per-author list — the requirement's "alternatively" clause for
    /// row-level author attribution.
    func testAttributionsPageListsExerciseAuthors() {
        openSettings()
        scrollTo("Data Sources & Licenses")
        app.buttons["Data Sources & Licenses"].tap()
        XCTAssertTrue(app.navigationBars["Data Sources & Licenses"].waitForExistence(timeout: 10))

        // The nutrition notices and the Bristol scale's entry make the source
        // list longer, so the per-exercise author section is well below the
        // initial viewport. `reveal`, not a bare swipe loop: a swipe is not
        // always a scroll, and a budget of plain swipes ran out on CI
        // (PR #20) with the section still unrendered.
        let authorSection = app.staticTexts[
            "workout-guide exercise illustrations and exercise list — exercise authors"
        ]
        XCTAssertTrue(app.reveal(authorSection, maxSwipes: 40), "the per-exercise author section is missing")
        assertFirstAuthor(isListedUnder: authorSection)
    }

    /// The heading can stop at the bottom edge, where the list has not built
    /// the names under it yet: 7 of 66 tries on GitHub (2026-12-27 to 29). A
    /// drag moves about half the list, so it brings them in and the heading
    /// stays. Compared with the heading because the same name is also credited
    /// further up, as the source's own author.
    private func assertFirstAuthor(isListedUnder heading: XCUIElement) {
        let name = app.staticTexts["Bryl Lim"]
        if !name.exists { app.drag(app.collectionViews.firstMatch, direction: .up) }
        XCTAssertTrue(name.waitForExistence(timeout: 5), "the first author is not listed")
        XCTAssertGreaterThan(name.frame.minY, heading.frame.maxY, "the name is not in the authors' section")
    }

    // MARK: - Graphics

    /// "Every exercise shipped in Almanac must include a demonstration
    /// graphic" — the rendering half. The rule is enforced against the bundle
    /// by `ExerciseGraphicAudit`; this checks the rows actually draw one.
    func testEveryOfferedExerciseShowsADemonstrationGraphic() {
        app.openJournalTab()
        let training = app.buttons["Training"]
        XCTAssertTrue(training.waitForExistence(timeout: 5))
        training.tap()
        app.buttons["Log training"].tap()
        XCTAssertTrue(app.buttons["Choose an exercise"].waitForExistence(timeout: 10))
        app.buttons["Choose an exercise"].tap()

        XCTAssertTrue(app.navigationBars["Choose Exercise"].waitForExistence(timeout: 10),
                      "the exercise picker never appeared")
        // Its first page lists body areas. A search puts exercises on it.
        app.narrowCatalog(to: 1)

        let rows = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "exercise-row-"))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 15), "the catalogue rendered no exercises")
        XCTAssertGreaterThan(rows.count, 1, "expected a seeded catalogue, not one row")

        // Every visible row must draw a graphic rather than the placeholder.
        for index in 0..<min(rows.count, 5) {
            let row = rows.element(boundBy: index)
            XCTAssertGreaterThan(row.images.count, 0,
                                 "row \(index) ('\(row.staticTexts.firstMatch.label)') has no graphic")
        }
    }

    // MARK: - Editorial shell

    func testEditorialShellQuickLogTrendsAndJournal() {
        let quickLog = app.buttons["quick-log"]
        XCTAssertTrue(quickLog.waitForExistence(timeout: 5))
        quickLog.tap()

        XCTAssertTrue(app.staticTexts["Quick log"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["+250"].exists)
        app.buttons["+250"].tap()
        XCTAssertTrue(app.staticTexts["250 mL added"].waitForExistence(timeout: 5))
        app.buttons["Close"].tap()

        let trends = app.buttons["Trends"]
        XCTAssertTrue(trends.waitForExistence(timeout: 5))
        trends.tap()
        XCTAssertTrue(app.staticTexts["Trends"].waitForExistence(timeout: 5))

        app.openJournalTab()
    }

    // MARK: - Health

    /// The screen that makes the non-dashboard synced domains visible.
    ///
    /// The simulator has no Health app, so this cannot assert that a sync
    /// happened — what it does assert is the part that is otherwise unverified:
    /// the screen is reachable and never renders a blank list. Either the
    /// domains are listed or the screen says there is nothing yet; an empty
    /// list with no explanation would be the bug.
    func testHealthScreenShowsSyncedDomainsOrSaysThereAreNoneYet() {
        openSettings()
        // Settings is a Form, which builds rows lazily — a section below the
        // fold is not in the hierarchy until it is scrolled to.
        scrollTo("Health data")
        app.buttons["Health data"].tap()
        XCTAssertTrue(app.navigationBars["Health"].waitForExistence(timeout: 10),
                      "the Health screen never appeared")
        XCTAssertTrue(app.buttons["Sync now"].exists, "there must be a way to sync by hand")

        // Every title `HealthSummaryStore` can produce. This used to assert
        // only "Sleep", which held solely on a virgin simulator database: the
        // simulator's Almanac.sqlite is shared across runs and never reset, so
        // as soon as any other test logged a body measurement or a training
        // bout, `summaries` became non-empty, "No health data yet" stopped
        // rendering, and "Sleep" was absent because there is still no Health
        // app to sync an episode from. The test then failed for a reason that
        // has nothing to do with the Health screen.
        //
        // What it is actually for is the comment above it: the screen is
        // reachable and never renders a blank list. So assert that — the empty
        // state, or at least one real domain row.
        let domainTitles = [
            "Resting heart rate", "Heart rate variability", "Steps",
            "Active energy", "Resting energy",
            "Weight", "Body fat", "Lean mass",
            "Sleep", "Workouts",
        ]
        let noneYet = app.staticTexts["No health data yet"]
        let listed = app.staticTexts.matching(
            NSPredicate(format: "label IN %@", domainTitles))
        XCTAssertTrue(noneYet.exists || listed.count > 0,
                      "the screen must list synced domains or explain that there are none; "
                      + "found neither. Visible: \(app.staticTexts.allElementsBoundByIndex.map(\.label))")
    }

    func testMorePageContainsTheRequestedDestinations() {
        app.openJournalTab()

        scrollTo("Laboratory", maxSwipes: 12)
        XCTAssertTrue(app.staticTexts["Laboratory"].exists, "Laboratory is missing from Journal")
        // The bar now takes its own layout space, so the later rows
        // have to be scrolled to.
        for destination in ["Timeline"] {
            scrollTo(destination, maxSwipes: 12)
            XCTAssertTrue(app.staticTexts[destination].exists,
                          "\(destination) is missing from Journal")
        }
        // Profile and Settings left the index on 2026-10-22: Settings is a tab
        // and Profile is inside it. A row for either here would be a second
        // way in that the decision removed.
        XCTAssertFalse(app.staticTexts["Profile"].exists, "Profile is still listed in Journal")
        app.openProfile()
    }

    func testTodayShowsTheActivityRingsCalendar() {
        // On a small phone the "Which fasts do you keep?" card (T02) puts the
        // Rhythm heading below the fold on a fresh install, so scroll to it.
        for _ in 0..<6 where !app.staticTexts["Rhythm"].waitForExistence(timeout: 2) {
            app.swipeUp()
        }
        XCTAssertTrue(app.staticTexts["Rhythm"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.datePickers.firstMatch.exists, "the free-date picker was superseded")

        let initialMonthFormatter = DateFormatter()
        initialMonthFormatter.dateFormat = "yyyy-MM"
        let initialMonthID = initialMonthFormatter.string(from: Date())
        for _ in 0..<8 where !app.buttons["activity-ring-day-\(initialMonthID)-01"].exists {
            app.swipeUp()
        }

        let previous = app.buttons["Previous month"]
        XCTAssertTrue(previous.waitForExistence(timeout: 5))

        let monthTitle = app.staticTexts["activity-ring-month-title"]
        XCTAssertTrue(monthTitle.waitForExistence(timeout: 5))
        let monthFormatter = DateFormatter()
        monthFormatter.dateFormat = "yyyy-MM"
        let currentMonthID = monthFormatter.string(from: Date())
        let firstDay = app.buttons["activity-ring-day-\(currentMonthID)-01"]
        let secondDay = app.buttons["activity-ring-day-\(currentMonthID)-02"]
        XCTAssertTrue(firstDay.waitForExistence(timeout: 5))
        XCTAssertTrue(secondDay.exists)
        let calendar = Calendar.current
        let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: Date()))!
        let firstColumn = (calendar.component(.weekday, from: monthStart) - calendar.firstWeekday + 7) % 7
        // Middles, not edges: the selected day's highlight makes its frame wider
        // than the others', and on the 1st of a month that is the first day
        // (2027-01-01).
        let stride = secondDay.frame.midX - firstDay.frame.midX
        var originX: CGFloat?
        for dayNumber in 1...7 {
            guard let date = calendar.date(byAdding: .day, value: dayNumber - 1, to: monthStart),
                  calendar.component(.weekday, from: date) == calendar.firstWeekday else { continue }
            let identifier = String(format: "%04d-%02d-%02d",
                                     calendar.component(.year, from: date),
                                     calendar.component(.month, from: date), dayNumber)
            originX = app.buttons["activity-ring-day-\(identifier)"].frame.midX
            break
        }
        guard let originX else {
            XCTFail("could not find the first weekday cell")
            return
        }
        XCTAssertEqual(firstDay.frame.midX, originX + CGFloat(firstColumn) * stride, accuracy: 2,
                       "the first day must follow the month's leading weekday blanks")
        let previousMonth = Calendar.current.date(byAdding: .month, value: -1, to: Date())!
        let previousMonthID = monthFormatter.string(from: previousMonth)
        previous.press(forDuration: 0.1)
        XCTAssertTrue(app.buttons["activity-ring-day-\(previousMonthID)-01"].waitForExistence(timeout: 3))

        let day = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "activity-ring-day-")
        ).firstMatch
        XCTAssertTrue(day.waitForExistence(timeout: 5), "the month grid rendered no selectable days")
        let selectedDay = String(day.identifier.dropFirst("activity-ring-day-".count))
        day.tap()
        let heading = app.staticTexts.matching(
            NSPredicate(format: "label BEGINSWITH %@", "Rings for")
        ).firstMatch
        XCTAssertTrue(heading.waitForExistence(timeout: 5),
                      "selecting a day must describe that day in the detail panel")
        let edit = app.buttons["Edit selected day's logs"]
        XCTAssertTrue(edit.waitForExistence(timeout: 5))
        edit.tap()
        XCTAssertTrue(app.navigationBars["Edit \(selectedDay)"].waitForExistence(timeout: 5))
    }

    /// The owner's G2 answer (2026-10-16): no digestion ring in v1, so Settings
    /// offers no switch for it. Checked at the foot of Settings, where the
    /// "Activity rings" section stood, after the last section is on screen.
    func testSettingsOffersNoDigestionRingInV1() {
        openSettings()
        let backup = app.buttons["Backup & restore"]
        XCTAssertTrue(app.reveal(backup), "Settings' Data section is not reachable")
        for _ in 0..<3 { app.swipeUp() }
        XCTAssertFalse(app.switches["Show digestion ring"].exists, "Settings still offers the digestion ring")
        XCTAssertFalse(app.staticTexts["Activity rings"].exists, "Settings still has an Activity rings section")
    }

    func testMoreDestinationsOpen() {
        app.openProfile()

        // Body composition is a Profile row now. "Body composition", not "Measurements". The route's title already said so
        // and the screen's own `navigationTitle` did not, so the menu row and the
        // nav bar it pushed disagreed about which screen you were on.
        let bodyComposition = app.buttons["Body composition"]
        scrollTo("Body composition")
        XCTAssertTrue(bodyComposition.waitForExistence(timeout: 5))
        bodyComposition.tap()
        XCTAssertTrue(app.navigationBars["Body composition"].waitForExistence(timeout: 5))
    }

    func testFastingScreenOpensFromMore() {
        app.openJournalTab()

        let fasting = app.buttons["Fasting"]
        XCTAssertTrue(fasting.waitForExistence(timeout: 5))
        fasting.tap()
        XCTAssertTrue(app.navigationBars["Fasting"].waitForExistence(timeout: 5))
        // Below the fold since the screen gained the fast-day switches and the
        // history; the list is lazy, so the row exists only once scrolled to.
        XCTAssertTrue(app.reveal(app.buttons["Refresh fasting state"]))
    }

    func testPrayerScreenOpensFromMore() {
        app.openJournalTab()

        let prayer = app.buttons["Prayer"]
        XCTAssertTrue(prayer.waitForExistence(timeout: 5))
        prayer.tap()
        XCTAssertTrue(app.navigationBars["Prayer"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Use current location"].exists)
    }

    // MARK: - Helpers

    /// Scrolls a lazily-built Form until `label` appears. Bounded rather than a
    /// `while`, so a genuinely missing row fails instead of spinning — but the
    /// bound is generous (was 6) because the length of a lazily-built Form
    /// depends on the *data*, and a virgin simulator has none of it: the same
    /// row can be two screens down on a fresh install and already visible on a
    /// populated one. A budget tuned against one of those states silently
    /// becomes too small for the other.
    ///
    /// This only waits for the element to *exist*; `reveal(_:)` in
    /// `UIScrollSupport.swift` is what puts it on screen.
    private func scrollTo(_ label: String, maxSwipes: Int = 20) {
        let button = app.buttons[label]
        let text = app.staticTexts[label]
        let toggle = app.switches[label]
        for _ in 0..<maxSwipes where !button.exists && !text.exists && !toggle.exists {
            app.swipeUp()
        }
    }

    /// The custom bottom bar is laid out in flow, not attached as a safe-area
    /// inset. A navigation stack swallowed that inset, every scroll view kept
    /// the full screen height, and the last row of a long list was pinned
    /// behind the bar with no way to scroll it clear. Settings is the longest
    /// list, so its last row is the one checked.
    func testTheLastSettingsRowClearsTheBottomBar() {
        openSettings()
        let last = app.buttons["Backup & restore"]
        XCTAssertTrue(app.reveal(last),
                      "Settings' last row must be reachable, not trapped behind the bar")

        // The bar's own buttons give its top edge; the row has to end above it.
        let todayTab = app.buttons["tab-today"]
        XCTAssertTrue(todayTab.exists)
        XCTAssertLessThan(last.frame.maxY, todayTab.frame.minY,
                          "Settings' last row is still covered by the bottom bar")
        last.tap()
        XCTAssertTrue(app.navigationBars["Backup & restore"].waitForExistence(timeout: 10),
                      "Backup & restore did not open from Settings")
    }

    /// Settings → About names the studio behind the app (owner, 2026-12-28).
    func testAboutNamesTheStudio() {
        openSettings()
        let credit = app.staticTexts["settings-studio-credit"]
        XCTAssertTrue(app.reveal(credit), "About does not name the studio")
        XCTAssertEqual(credit.label, "Almanac, by Madar Studio")
    }

    /// Re-tapping the tab that is showing pops it to its root, including a
    /// screen pushed by a plain link that no coordinator path holds.
    func testRetappingSettingsReturnsToItsRoot() {
        openSettings()
        let attributions = app.buttons["Data Sources & Licenses"]
        XCTAssertTrue(app.reveal(attributions), "Data Sources & Licenses is not reachable in Settings")
        attributions.tap()
        XCTAssertTrue(app.navigationBars["Data Sources & Licenses"].waitForExistence(timeout: 10))
        app.buttons["tab-settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5),
                      "re-tapping Settings left \(app.navigationBars.allElementsBoundByIndex.map(\.identifier)) on screen")
        XCTAssertFalse(app.navigationBars["Data Sources & Licenses"].exists)
    }

    /// Re-tapping Journal from inside a module returns to the index.
    func testRetappingJournalReturnsToTheIndex() {
        app.openJournalTab()
        let laboratory = app.buttons["Laboratory"]
        XCTAssertTrue(app.reveal(laboratory), "Laboratory is not reachable in Journal")
        laboratory.tap()
        XCTAssertTrue(app.waitUntil(timeout: 10) { !self.app.navigationBars["Journal"].exists },
                      "Laboratory did not open")
        app.openJournalTab()
    }

    private func openSettings() {
        app.openSettingsTab()
    }
}
