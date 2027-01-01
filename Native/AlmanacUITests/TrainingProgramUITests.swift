import XCTest

/// The Training Program screens: authoring, the day's exercise pool, and the
/// session the rotation generates.
///
/// `docs/acceptance-checklist.md` §7 is "UI driven by automation"; these are the
/// tests that drive it. They follow the handoff's flow — Start Workout →
/// program → day → start — and assert the things the checklist marks about it:
/// the picker offers the program list (7.1), authoring persists into it (7.2),
/// days keep their authoring order (7.3), starting a day generates a session
/// from the pool (7.4) and shows a prescription per exercise (7.5), the skip
/// prompt offers both mechanisms on one dialog (7.6), and the readiness question
/// is the door into the session (7.9, No leg). Then the rest of the rotation's
/// mechanics, all driven rather than core-read: answering that question **Yes**
/// scales the session for today's band and names what moved (7.10), and a
/// very-low band presents as a rest day rather than a smaller session (7.11) —
/// both of which need a score first, so both type today's vitals through
/// Journal → Vitals and plant a multi-day baseline behind them by launch
/// argument (`seedReadinessBaseline`, and `XCUIApplication.seedVitals` for why
/// the editor's own date picker cannot be driven). `testAReadingCanBePlantedOnADayOtherThanToday`
/// is that mechanism's own test. Then skip-for-today re-offers the
/// exercise next session (7.7), permanent removal drops it and re-adding
/// restores it (7.8), the variant selector offers the five answers (7.12),
/// entering actuals updates both graphs (7.13), the separate/combined toggle
/// applies to both graphs with its comparability note (7.14/7.15), nil-variant
/// history still draws a series in separate mode (7.16), and abandoning or
/// deleting a session consumes no rotation step (7.17). The full file passes
/// these over the shared never-reset simulator database.
///
/// **No test here asserts that the database is empty.** The simulator's
/// Almanac.sqlite is shared across runs and never reset, so a test written
/// against "no programs yet" fails on the second run. Each test drives the app
/// to the state it needs first and then asserts about what it just did — the
/// same discipline as the rest of this suite.
final class TrainingProgramUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launch()
        let failure = app.staticTexts["Almanac could not open"]
        XCTAssertFalse(failure.waitForExistence(timeout: 5),
                       "the app refused to open: \(app.staticTexts.allElementsBoundByIndex.map(\.label))")
    }

    // MARK: - 7.1: the entry point

    /// "Start workout" on the Training dashboard is the door into the program
    /// picker, and the picker is either honestly empty or shows programs.
    func testStartWorkoutOpensTheProgramPicker() {
        openPrograms()

        // Whatever the shared database contains, the empty state and the way
        // out of it belong together.
        let emptyState = app.staticText(beginningWith: "No programs yet.")
        if emptyState.exists {
            XCTAssertTrue(app.reveal(app.buttons["add-program"]),
                          "an empty picker must offer adding the first program")
        } else {
            // Non-empty: each program on the picker offers adding a day to it.
            let addDay = app.firstElement(identifierPrefix: "add-day-")
            XCTAssertTrue(app.reveal(addDay),
                          "a picker with programs must still offer adding a day")
        }
    }

    // MARK: - 7.2 / 7.3: authoring persists; days keep their order

    /// Creating a program puts it on the picker, and the days added to it read
    /// in authoring order — never sorted.
    func testAuthoredProgramsAndDaysAppearOnThePicker() {
        openPrograms()

        let programName = unique("UI Split")
        createProgramIfNeeded(named: programName)

        // A program now exists, either freshly created or left over, and it
        // offers adding days to it.
        let addDayButton = app.firstElement(identifierPrefix: "add-day-")
        XCTAssertTrue(app.reveal(addDayButton), "no program on the picker offers adding a day")

        // Two days, typed second after first, must list first before second.
        let firstDay = unique("Push")
        let secondDay = unique("Pull")
        addDay(named: firstDay)
        addDay(named: secondDay)

        let firstRow = app.staticTexts[firstDay]
        let secondRow = app.staticTexts[secondDay]
        XCTAssertTrue(app.reveal(secondRow), "day \"\(secondDay)\" is missing from the picker")
        XCTAssertTrue(firstRow.exists, "day \"\(firstDay)\" is missing from the picker")
        XCTAssertTrue(firstRow.frame.minY < secondRow.frame.minY,
                      "days are not in authoring order: \"\(firstDay)\" at \(firstRow.frame.minY), "
                      + "\"\(secondDay)\" at \(secondRow.frame.minY)")

        // Once programs exist the empty-state Add button must be gone.
        XCTAssertFalse(app.buttons["add-program"].exists,
                       "the empty-state Add program button is hiding while programs exist")
    }

    /// A day added to a list long enough to scroll is there when its editor
    /// closes. The bottom bar once went away under the editor while its keyboard
    /// was open, so the list came back a bar's height lower, with the new day
    /// below the fold (CI 2026-12-30).
    func testADayAddedToALongListIsInSight() {
        openPrograms()
        createProgramIfNeeded(named: unique("Long split"))
        for number in 1...6 { addDay(named: unique("Long day \(number)")) }
    }

    /// Deleting a program or a day asks first, Cancel keeps it, and confirming
    /// is what removes it.
    ///
    /// Both menus used to delete on the first tap. A program takes its days
    /// with it, so that was the largest single loss a stray tap could cause in
    /// the app. Cancel is driven on a program; the confirmed delete is driven
    /// on a day this run adds, because the shared database is never reset, the
    /// other tests here build on its first program, and the list offers no way
    /// to add a second program once one exists.
    func testDeletingAProgramAsksFirstAndCancelKeepsIt() {
        openPrograms()
        createProgramIfNeeded(named: unique("Confirm Split"))

        let options = app.firstElement(identifierPrefix: "program-options-")
        XCTAssertTrue(app.reveal(options), "no program offers its options menu")
        let programName = String(options.label.dropFirst("Options for ".count))
        options.tap()

        let deleteProgram = app.buttons["Delete program"]
        XCTAssertTrue(deleteProgram.waitForExistence(timeout: 3),
                      "the options menu offers no Delete program")
        deleteProgram.tap()

        // The alert must be up before anything is written.
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 5),
                      "deleting a program did not ask for confirmation")
        XCTAssertTrue(alert.buttons["Cancel"].exists,
                      "the delete confirmation has no way to back out")
        alert.buttons["Cancel"].tap()

        // Cancel must leave the program exactly where it was.
        XCTAssertTrue(app.waitUntil(timeout: 3) { !alert.exists && app.staticTexts[programName].exists },
                      "Cancel removed \"\(programName)\" anyway")

        // Confirming is what removes: on a day of this run's own.
        let dayName = unique("Confirm Day")
        addDay(named: dayName)
        let dayOptions = app.buttons["Options for \(dayName)"]
        XCTAssertTrue(app.reveal(dayOptions), "the new day offers no options menu")
        dayOptions.tap()
        let deleteDay = app.buttons["Delete day"]
        XCTAssertTrue(deleteDay.waitForExistence(timeout: 3), "the day's menu offers no Delete day")
        deleteDay.tap()
        XCTAssertTrue(app.confirmDeletion(), "deleting a day did not ask for confirmation")
        XCTAssertTrue(app.waitUntil(timeout: 5) { !app.staticTexts[dayName].exists },
                      "\"\(dayName)\" survived a confirmed delete")
        // The new day sits under every other day of the program, so its
        // header may have scrolled out of the lazy list: scroll back to it.
        XCTAssertTrue(app.reveal(app.staticTexts[programName], direction: .down),
                      "deleting a day took its program with it")
    }

    // MARK: - 7.4 / 7.5 / 7.6 / 7.9: starting a day builds the session

    /// The whole loop: author a day, add an exercise to its pool, start it,
    /// answer the readiness prompt, and check the generated session carries a
    /// prescription and the one skip prompt with both mechanisms on it.
    func testStartingADayBuildsASessionWithTheSkipPrompt() {
        openPrograms()

        let dayLabel = unique("Session day")
        ensureDay(named: dayLabel)

        // Open the day through its row.
        openDay(named: dayLabel)

        // Give the day an exercise from the catalog.
        let addExercise = app.element("add-pool-exercise")
        XCTAssertTrue(app.reveal(addExercise), "there is no way to add an exercise")
        addExercise.tap()
        XCTAssertTrue(app.navigationBars["Choose Exercise"].waitForExistence(timeout: 5),
                      "the exercise catalog did not open after tapping Add exercise")
        // Its first page lists body areas. A search puts exercises on it.
        app.narrowCatalog(to: 1)
        let row = app.firstElement(identifierPrefix: "exercise-row-")
        XCTAssertTrue(app.reveal(row), "the catalog lists no exercises to choose")
        row.tap()

        // The pool editor saves the catalog default so the day can start.
        let savePool = app.buttons["save-pool-item"]
        XCTAssertTrue(savePool.waitForExistence(timeout: 5), "the pool editor did not open")
        savePool.tap()

        let startDay = app.element("start-program-day")
        XCTAssertTrue(app.waitUntil(timeout: 5) { startDay.isEnabled },
                      "start must enable once the pool has an exercise")
        startDay.tap()

        // The readiness question is the door into the session (7.9).
        let trainAsWritten = app.buttons["No, train as written"]
        XCTAssertTrue(trainAsWritten.waitForExistence(timeout: 5),
                      "starting a day must ask the readiness question first")
        trainAsWritten.tap()

        // A session was generated from the pool with a skip door on a slot.
        XCTAssertTrue(app.waitUntil(timeout: 5) {
            app.firstElement(identifierPrefix: "session-slot-").exists
        }, "no session sheet appeared after starting the day")
        let skip = app.firstElement(identifierPrefix: "skip-slot-")
        XCTAssertTrue(app.reveal(skip), "a generated slot must offer skipping")
        skip.tap()

        // One prompt, both mechanisms on it (7.6, Decision 3).
        let perSession = app.buttons["Skip just for today"]
        let permanent = app.buttons["Remove from rotation"]
        XCTAssertTrue(perSession.waitForExistence(timeout: 5),
                      "the skip prompt lacks 'Skip just for today'")
        XCTAssertTrue(permanent.exists,
                      "the skip prompt lacks 'Remove from rotation'")
        app.buttons["Cancel"].tap()

        // Finishing is the end of the loop. The cover goes down and the day
        // beneath it shows the session was recorded: the rotation advanced.
        let finish = app.buttons["finish-program-session"]
        XCTAssertTrue(app.reveal(finish), "a non-empty session must offer finishing")
        finish.tap()
        XCTAssertTrue(app.navigationBars[dayLabel].waitForExistence(timeout: 5),
                      "finishing the session did not return to the day")
        XCTAssertTrue(app.waitUntil(timeout: 5) {
            app.staticTexts["This is pass 2 through 1 exercise."].exists
        }, "finishing the session did not advance the rotation")
    }

    /// The day's picker has the library's pages. A choice made three pages deep
    /// closes all of them and opens the pool editor for that exercise, which
    /// then joins the day. The day is never started, so nothing is logged.
    func testAProgramDayExerciseIsPickedByBodyArea() {
        openPrograms()
        let dayLabel = unique("Body area day")
        ensureDay(named: dayLabel)
        openDay(named: dayLabel)

        let addExercise = app.element("add-pool-exercise")
        XCTAssertTrue(app.reveal(addExercise), "the day offers no way to add an exercise")
        addExercise.tap()
        XCTAssertTrue(app.navigationBars["Choose Exercise"].waitForExistence(timeout: 5),
                      "the exercise catalog did not open")
        app.openMuscle("Biceps", in: "Arms", region: "region-arms")
        let exercise = app.pickerExercise(0)
        XCTAssertTrue(app.reveal(exercise.row), "\(exercise.name) cannot be reached in the picker")
        exercise.row.tap()

        let save = app.buttons["save-pool-item"]
        XCTAssertTrue(save.waitForExistence(timeout: 5), "the pool editor did not open")
        save.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 5), "saving the pool item did not close the editor")
        XCTAssertTrue(app.navigationBars[dayLabel].exists, "saving the pool item did not return to the day")
        XCTAssertTrue(app.reveal(app.staticTexts[exercise.name]), "the day does not list \(exercise.name)")
    }

    // MARK: - 7.10 / 7.11: the readiness question, with a score to answer it

    /// Choosing **Yes** scales the session for today's band, and every field
    /// that moved is named (7.10).
    ///
    /// The score is hand-entered first, through Journal → Vitals, because that
    /// is the whole of §6.7's "manual fallback" and it is what gives a person
    /// without a watch — and the simulator — a score to scale by. Until that
    /// screen existed the Yes leg had no band behind it and this row could not
    /// be driven at all.
    func testAnsweringYesScalesThePrescriptionAndNamesWhatMoved() {
        // Moderate: "train at reduced intensity" rather than rest, which is the
        // distinction 7.10 is about — 7.11 has the rest-day leg.
        openVitals()
        clearHandEnteredReadings()
        seedReadinessBaseline()
        enterTodaysReadiness(rhr: "51", hrv: "53")
        XCTAssertTrue(app.element("vitals-today-rhr").label.contains("51 bpm"),
                      "the hand-entered resting rate did not reach today's card")
        XCTAssertTrue(app.element("vitals-today-hrv").label.contains("53 ms"),
                      "the hand-entered HRV did not reach today's card")

        settleJournalHome()
        openPrograms()
        let dayLabel = unique("Scaled day")
        ensureDay(named: dayLabel)
        openDay(named: dayLabel)
        // A loaded movement, so there is more than a set count to move.
        addExercise(1, withLoad: 4)

        startCurrentDayFactoringInReadiness()

        // The answer took effect: the toggle is on, and the sheet says which
        // band it scaled for rather than leaving the number unattributed.
        let toggle = app.element("readiness-toggle")
        XCTAssertTrue(app.reveal(toggle), "the session has no readiness toggle to show the answer")
        XCTAssertEqual(toggle.value as? String, "1",
                       "answering yes did not open the session already scaled")
        XCTAssertTrue(app.staticTexts["Moderate"].exists,
                      "the seeded readings did not land in the moderate band")
        XCTAssertTrue(app.staticText(beginningWith: "scaled from ").exists,
                      "the session does not say what it scaled from")

        // ...and the change is shown rather than silently applied. Which fields
        // move depends on the prescription's type, so the assertion is that the
        // panel names a movement, not which one it picked.
        let changes = app.element("prescription-changes-0")
        XCTAssertTrue(app.reveal(changes), "scaling the session named no field that moved")
        XCTAssertTrue(changes.label.contains("→"),
                      "the change panel does not say what became what (now: \(changes.label))")
        abandonCurrentSession(dayLabel: dayLabel)
    }

    /// A very-low day presents as a rest day — no prescription rather than a
    /// small one — and it is still a choice rather than a dead end (7.11).
    func testAVeryLowDayPresentsAsARestDayAndCanBeTrainedAnyway() {
        openVitals()
        clearHandEnteredReadings()
        seedReadinessBaseline()
        enterTodaysReadiness(rhr: "64", hrv: "34")

        settleJournalHome()
        openPrograms()
        let dayLabel = unique("Rest day")
        ensureDay(named: dayLabel)
        openDay(named: dayLabel)
        addExercise(1, withLoad: 4)

        startCurrentDayFactoringInReadiness()

        // The rest day replaces the session rather than sitting above a scaled
        // one: there is no toggle to turn off because there is nothing to scale.
        XCTAssertTrue(app.staticTexts["Today is a rest day"].exists,
                      "a very low reading did not present as a rest day")
        XCTAssertFalse(app.element("readiness-toggle").exists,
                       "the rest day is showing a readiness toggle, so it is a scaled session, not a rest day")
        let anyway = app.element("train-as-written-anyway")
        XCTAssertTrue(app.reveal(anyway), "the rest day offers no way back into the session")
        XCTAssertFalse(app.buttons["finish-program-session"].isEnabled,
                       "a rest day must not be finishable as if it were a session")

        // Taking the session anyway is the real exit, and it produces the plan as
        // written: the toggle comes back, switched off, and the movements return.
        anyway.tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) {
            app.element("readiness-toggle").exists && app.staticText(beginningWith: "not scaled").exists
        }, "training the rest day anyway did not restore the plan as written")
        XCTAssertTrue(app.element("readiness-toggle").value as? String == "0",
                      "the plan as written must not be scaled by the very low reading")
        XCTAssertTrue(app.reveal(app.firstElement(identifierPrefix: "session-slot-")),
                      "training anyway did not bring the day's movements back")
        abandonCurrentSession(dayLabel: dayLabel)
    }

    // MARK: - 7.7 / 7.8: the two skip mechanisms, beyond one dialog

    /// "Skip just for today" holds a slot for this session only. The next pass
    /// of the day offers the exercise again (7.7, Decision 3's per-session leg).
    func testSkippingForTodayReoffersTheExerciseNextSession() {
        openPrograms()

        let dayLabel = unique("Skip day")
        ensureDay(named: dayLabel)
        openDay(named: dayLabel)
        addExercise(1)
        addExercise(69)

        startCurrentDay()
        XCTAssertTrue(app.waitUntil(timeout: 5) { app.staticTexts["Bench Press"].exists },
                      "Bench Press is missing from the first session")
        XCTAssertTrue(app.waitUntil(timeout: 5) { app.staticTexts["Ab Wheel Rollout"].exists },
                      "Ab Wheel Rollout is missing from the first session")

        // Skip just today: the slot is held, with a way back out.
        let skip = app.firstElement(identifierPrefix: "skip-slot-")
        XCTAssertTrue(app.reveal(skip), "a generated slot must offer skipping")
        skip.tap()
        let perSession = app.buttons["Skip just for today"]
        XCTAssertTrue(perSession.waitForExistence(timeout: 5), "the skip prompt has no per-session answer")
        perSession.tap()

        XCTAssertTrue(app.waitUntil(timeout: 5) { app.staticTexts["Held this session"].exists },
                      "a per-session skip must show the held slot")
        let undo = app.buttons["undo-skip-slot-0"]
        // The held row sits below the fold of the sheet's lazy list, so it has
        // to be scrolled into existence before it can be checked or tapped.
        XCTAssertTrue(app.reveal(undo), "a held slot must be undoable")
        XCTAssertTrue(undo.label.contains("Undo"),
                      "the held row must offer undoing the skip")

        finishCurrentSession(returningToDay: dayLabel)
        XCTAssertTrue(app.waitUntil(timeout: 5) {
            app.staticText(beginningWith: "This is pass 2").exists
        }, "finishing the skipped session did not advance the rotation")

        // Next pass: the held exercise is offered again.
        startCurrentDay()
        XCTAssertTrue(app.waitUntil(timeout: 5) { app.staticTexts["Pass 2"].exists },
                      "the second pass of the day is not labelled pass 2")
        XCTAssertTrue(app.waitUntil(timeout: 5) { app.staticTexts["Bench Press"].exists },
                      "skip-for-today did not re-offer the exercise next session")
        abandonCurrentSession(dayLabel: dayLabel)
    }

    /// "Remove from rotation" drops the exercise until it is put back, and
    /// re-adding restores its position (7.8, Decision 3's permanent leg).
    func testRemovingFromRotationThenRestoringItsPosition() {
        openPrograms()

        let dayLabel = unique("Drop day")
        ensureDay(named: dayLabel)
        openDay(named: dayLabel)
        addExercise(1)
        addExercise(69)

        startCurrentDay()
        XCTAssertTrue(app.waitUntil(timeout: 5) { app.staticTexts["Bench Press"].exists },
                      "Bench Press is missing from the first session")

        // Remove permanently. The sheet that is already open keeps the plan it
        // was built with, so the removal is judged on the day and on a *fresh*
        // session, never on that sheet.
        let skip = app.firstElement(identifierPrefix: "skip-slot-")
        XCTAssertTrue(app.reveal(skip), "a generated slot must offer skipping")
        skip.tap()
        let permanent = app.buttons["Remove from rotation"]
        XCTAssertTrue(permanent.waitForExistence(timeout: 5), "the skip prompt has no permanent answer")
        permanent.tap()
        abandonCurrentSession(dayLabel: dayLabel)

        // The day says so: the item is greyed as removed and back-able.
        XCTAssertTrue(app.waitUntil(timeout: 5) {
            app.staticText(beginningWith: "Removed from rotation").exists
        }, "the day does not show the removed exercise as out of rotation")
        XCTAssertTrue(app.staticTexts["1 of 2 in rotation"].exists,
                      "the rotation summary does not count the removed exercise as out")
        let putBack = app.firstElement(identifierPrefix: "restore-pool-item-")
        XCTAssertTrue(app.reveal(putBack), "a removed exercise must offer putting it back")

        // A fresh start never offers the removed exercise. The assertion is scoped
        // to the session's slot; the day's pool text still shows the removed
        // row under the presented sheet, so a whole-app absence check cannot hold.
        startCurrentDay()
        let removedSlot = app.firstElement(identifierPrefix: "session-slot-")
        XCTAssertTrue(app.waitUntil(timeout: 5) {
            removedSlot.exists && !removedSlot.label.contains("Bench Press")
        }, "a removed exercise must not be offered again until re-added")
        XCTAssertTrue(app.waitUntil(timeout: 5) {
            app.firstElement(identifierPrefix: "session-slot-").label.contains("Ab Wheel Rollout")
        }, "the fresh session must offer the remaining exercise in its place")
        abandonCurrentSession(dayLabel: dayLabel)

        // ...and putting it back restores it: it appears again next session.
        putBack.tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) {
            !app.staticText(beginningWith: "Removed from rotation").exists
        }, "putting an exercise back did not re-activate it")
        XCTAssertTrue(app.staticTexts["2 in rotation"].exists,
                      "putting the exercise back did not restore the rotation count")

        startCurrentDay()
        XCTAssertTrue(app.waitUntil(timeout: 5) { app.staticTexts["Bench Press"].exists },
                      "re-adding an exercise did not restore it to the rotation")
        XCTAssertTrue(app.waitUntil(timeout: 5) { app.staticTexts["Ab Wheel Rollout"].exists },
                      "the day lost its other exercise after re-adding")
        abandonCurrentSession(dayLabel: dayLabel)
    }

    // MARK: - 7.12: the equipment variant selector

    /// The selector on a generated slot offers exactly the five answers
    /// Decision 1 allows — "Not recorded" plus the four equipment variants —
    /// and records which one was chosen.
    func testEquipmentVariantPickerOffersTheFiveAnswers() {
        openPrograms()

        let dayLabel = unique("Variant day")
        ensureDay(named: dayLabel)
        openDay(named: dayLabel)
        addExercise(1)

        startCurrentDay()
        let picker = app.firstElement(identifierPrefix: "variant-picker-")
        XCTAssertTrue(app.reveal(picker), "a generated slot must carry an equipment selector")
        picker.tap()

        // One prompt, five answers.
        for answer in ["Not recorded", "Barbell", "Dumbbell", "Cable", "Machine"] {
            let option = app.buttons[answer]
            XCTAssertTrue(option.waitForExistence(timeout: 5),
                          "the variant selector does not offer \"\(answer)\"")
        }

        // Choosing one records it on the control.
        app.buttons["Barbell"].tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) {
            let valueText = (picker.value as? String) ?? ""
            return picker.label.contains("Barbell") || valueText.contains("Barbell")
        }, "selecting a variant did not record it on the selector (now: \(picker.label))")
        abandonCurrentSession(dayLabel: dayLabel)
    }

    // MARK: - 7.13 / 7.16: actuals reach the graphs

    /// Entering actuals updates the two graphs: the finished bout appears on
    /// the Load graph (its recorded load) and on the Reps-performed graph
    /// (its sets × reps) (7.13).
    func testEnteringActualsUpdatesBothGraphs() {
        openPrograms()

        let dayLabel = unique("Graph day")
        ensureDay(named: dayLabel)
        openDay(named: dayLabel)
        // A load-bearing exercise with a prescription load, so both graphs have
        // a measure to plot: weight takes the load, volume takes sets × reps.
        addExercise(1, withLoad: 4)

        startCurrentDay()
        let markDone = app.firstElement(identifierPrefix: "mark-done-")
        XCTAssertTrue(app.reveal(markDone), "a generated slot must offer marking its bout done")
        // What VoiceOver says: the control is named once, not "—, Load".
        let load = app.steppers.matching(NSPredicate(format: "label CONTAINS 'Load'")).firstMatch
        XCTAssertTrue(app.reveal(load), "a slot with a prescribed load offers no load")
        XCTAssertEqual(load.label, "Load")
        XCTAssertFalse(app.staticTexts["Load"].exists, "the load's name is read out a second time")
        markDone.tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { !markDone.isEnabled },
                      "marking the bout done did not register its actuals")
        finishCurrentSession(returningToDay: dayLabel)

        openExerciseHistory(1, named: "Bench Press")

        XCTAssertNotNil(loggedDetail(ofGraph: "weight-graph"),
                        "the Load graph gained no point from the recorded load")
        XCTAssertNotNil(loggedDetail(ofGraph: "volume-graph"),
                        "the Reps-performed graph gained no point from the recorded actuals")
    }

    /// An exercise whose history is all pre-migration — nil variant, and a
    /// bodyweight movement at that — still draws a series in the default
    /// separate mode (7.16). The volume graph counts its reps; the weight
    /// graph honestly says there is no load rather than plotting zero.
    func testPreMigrationHistoryStillDrawsASeriesInSeparateMode() {
        openPrograms()

        let dayLabel = unique("Bodyweight day")
        ensureDay(named: dayLabel)
        openDay(named: dayLabel)
        addExercise(69)

        startCurrentDay()
        // Finished without touching the variant selector: the bout records no
        // equipment variant, exactly like pre-Migration049 history.
        let markDone = app.firstElement(identifierPrefix: "mark-done-")
        XCTAssertTrue(app.reveal(markDone), "a generated slot must offer marking its bout done")
        markDone.tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { !markDone.isEnabled },
                      "marking the bout done did not register its actuals")
        finishCurrentSession(returningToDay: dayLabel)

        openExerciseHistory(69, named: "Ab Wheel Rollout")

        // Separate mode is the default, and the nil-variant series has points.
        XCTAssertNotNil(loggedDetail(ofGraph: "volume-graph"),
                        "the volume graph drew no series for the nil-variant history")
        XCTAssertTrue(app.staticTexts["No logged load for this exercise. A bodyweight movement has none to plot."].exists,
                      "the weight graph must say there is no load, not plot one")

        // The mode toggle reads the same nil-variant history in both directions.
        XCTAssertTrue(app.reveal(app.buttons["Combined"]), "the separate/combined toggle is missing")
        app.buttons["Combined"].tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { loggedDetail(ofGraph: "volume-graph") != nil },
                      "combined mode lost the nil-variant series")
        app.buttons["Separate"].tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { loggedDetail(ofGraph: "volume-graph") != nil },
                      "separate mode lost the nil-variant series")
    }

    // MARK: - 7.14 / 7.15: the separate/combined radio

    /// The separate/combined toggle governs both graphs at once (7.14), and
    /// combined mode is the only one that carries the comparability note
    /// (7.15). The toggle is a read — it never rewrites the log — so the same
    /// bout list is what both modes draw.
    func testVariantModeToggleAppliesToBothGraphsAndShowsTheNote() {
        openPrograms()

        let dayLabel = unique("Toggle day")
        ensureDay(named: dayLabel)
        openDay(named: dayLabel)
        addExercise(1)

        // The graphs only render once the exercise has logged history.
        startCurrentDay()
        let markDone = app.firstElement(identifierPrefix: "mark-done-")
        XCTAssertTrue(app.reveal(markDone), "a generated slot must offer marking its bout done")
        markDone.tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { !markDone.isEnabled },
                      "marking the bout done did not register its actuals")
        finishCurrentSession(returningToDay: dayLabel)
        openExerciseHistory(1, named: "Bench Press")

        let combined = app.buttons["Combined"]
        let separate = app.buttons["Separate"]
        XCTAssertTrue(app.reveal(combined), "the separate/combined toggle is missing")
        let footnote = app.staticTexts["Equipment variants may not be directly comparable."]

        // Default is separate: no note.
        XCTAssertFalse(footnote.exists, "separate mode must not show the comparability note")

        // Combined applies to both graphs and shows the note.
        combined.tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { footnote.exists },
                      "combined mode must carry the comparability note")
        XCTAssertNotNil(loggedDetail(ofGraph: "weight-graph"),
                        "the Load graph disappeared in combined mode")
        XCTAssertNotNil(loggedDetail(ofGraph: "volume-graph"),
                        "the Reps-performed graph disappeared in combined mode")

        // Back to separate: the note is gone again.
        separate.tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { !footnote.exists },
                      "leaving combined mode must drop the comparability note")
    }

    // MARK: - 7.17: a dropped session consumes no rotation step

    /// The rotation counts *live* session rows: nothing is written when the
    /// sheet is put down, so the pass is untouched; and deleting a recorded
    /// session (from the day's log in the Rhythm editor) frees its step, so
    /// the next session is pass 1 again.
    func testDeletingOrAbandoningASessionDoesNotConsumeARotationStep() {
        openPrograms()

        let dayLabel = unique("Rotate day")
        ensureDay(named: dayLabel)
        openDay(named: dayLabel)
        addExercise(1)

        // Putting the sheet down records nothing, so it cannot consume a pass.
        startCurrentDay()
        XCTAssertTrue(app.waitUntil(timeout: 5) { app.staticTexts["Pass 1"].exists },
                      "the first session through a fresh day is not pass 1")
        abandonCurrentSession(dayLabel: dayLabel)
        XCTAssertTrue(app.waitUntil(timeout: 5) {
            app.staticText(beginningWith: "This is pass 1").exists
        }, "putting a session down advanced the rotation it never recorded")

        // Deleting a recorded session frees its step. Record one first...
        startCurrentDay()
        finishCurrentSession(returningToDay: dayLabel)
        XCTAssertTrue(app.waitUntil(timeout: 5) {
            app.staticText(beginningWith: "This is pass 2").exists
        }, "finishing the session did not advance the rotation")

        // ...then remove it from today's log in the Rhythm editor. The shared
        // database holds many days' sessions for today, so every training row
        // is deleted — ours is among them, and the rest belong to days no test
        // here asserts about.
        app.buttons["Today"].firstMatch.tap()
        let dayCell = app.buttons[todayIdentifier]
        XCTAssertTrue(app.reveal(dayCell), "today's rhythm day is not reachable from the Today tab")
        dayCell.tap()
        let editLogs = app.buttons["Edit selected day's logs"]
        XCTAssertTrue(app.reveal(editLogs), "the selected day's log editor is not reachable")
        editLogs.tap()
        XCTAssertTrue(app.navigationBars["Edit \(todayDateString)"].waitForExistence(timeout: 5),
                      "the day log editor did not open")

        // A training row is one merged link button ("Training, 1 min"); the
        // duration sub-text is the fallback when it is not. Today's log holds
        // the whole shared database for this date and ours is among them, so
        // drain the list until no training row remains.
        //
        // Each pass first waits for the row count to hold still. Deleting a row
        // re-renders the list, and a query issued while that re-render is in
        // flight still matches the row being animated away — so the row found is
        // gone by the time `swipeLeft` re-resolves it, and the failure reads as
        // "no matches found" rather than as the harness losing a race. It only
        // appears once the earlier tests in this file have left more sessions
        // behind, because a longer list re-renders more of itself per delete.
        //
        // The editor loads its rows in a task, and Hydration and Nutrition come
        // before Training. A List only builds the rows on screen, so on a day
        // the suite has filled with entries the Training rows do not exist
        // until the section is scrolled to; a count of zero then holds still at
        // once and the drain ends before it starts. Wait for the section to
        // answer one way or the other, and bring it on screen if it has not.
        let noTraining = app.staticTexts["No training sessions on this day."]
        if !app.waitUntil(timeout: 5, { firstTrainingRow() != nil || noTraining.exists }) {
            let footer = app.staticText(beginningWith: "Corrections are versioned")
            XCTAssertTrue(app.reveal(footer), "the editor's Training section is not reachable")
        }
        var deleted = 0
        for _ in 0..<40 {
            var previous = -1
            let settled = app.waitUntil(timeout: 5) {
                let count = trainingRowCount()
                defer { previous = count }
                return count == previous
            }
            guard settled, let row = firstTrainingRow() else { break }
            row.swipeLeft()
            let delete = app.buttons["Delete"]
            guard delete.waitForExistence(timeout: 2) else { break }
            delete.tap()
            guard app.confirmDeletion() else { break }
            deleted += 1
            let rowLeft = app.waitUntil(timeout: 3) { !delete.exists }
            guard rowLeft else { break }
        }
        XCTAssertGreaterThan(deleted, 0, "no training session was deletable")
        XCTAssertNil(firstTrainingRow(),
                     "today's training sessions did not all delete")

        // Back to the day: the deleted session's pass is free again. The Programs→Day
        // stack is pushed inside the Journal tab, and switching tabs resets that
        // inner stack — returning resumes on the pushed Training screen, never
        // on the day — so the route is re-driven from the tab's home.
        app.navigationBars.buttons.element(boundBy: 0).tap()
        let modules = app.buttons["tab-journal"]
        XCTAssertTrue(modules.waitForExistence(timeout: 5), "the Journal tab is missing")
        modules.tap()
        settleJournalHome()
        openPrograms()
        openDay(named: dayLabel)
        startCurrentDay()
        XCTAssertTrue(app.waitUntil(timeout: 5) { app.staticTexts["Pass 1"].exists },
                      "deleting the recorded session did not free its rotation step")
        abandonCurrentSession(dayLabel: dayLabel)
    }

    // MARK: - Helpers

    /// Journal → Training → Start workout → Programs.
    ///
    /// The tab is only tapped when the Journal home is not already on screen, and
    /// the direction of the search depends on which of the two that is. Popping
    /// back out of a pushed Journal screen restores the list to wherever it was
    /// when that screen was opened — which is *below* "Training", the row being
    /// looked for — and `reveal` only ever scrolls one way, so from there it has
    /// to be scrolled towards the top instead of away from it. Tapping the
    /// destination you are already on would pop the stack to root and get to the
    /// same place by accident; asking for the row directly is the honest version.
    private func openPrograms() {
        let training = app.buttons["Training"]
        if app.navigationBars["Journal"].firstMatch.exists {
            // Three swipes each way before committing to a full pass, because
            // one of the two directions is a wasted 24 and the other finds the
            // row in the first or second.
            XCTAssertTrue(app.reveal(training, maxSwipes: 3)
                                || app.reveal(training, maxSwipes: 3, direction: .down)
                                || app.reveal(training),
                          "Training is missing from Journal")
        } else {
            app.openJournalTab()
            XCTAssertTrue(app.reveal(training), "Training is missing from Journal")
        }
        training.tap()
        XCTAssertTrue(app.navigationBars["Training"].waitForExistence(timeout: 5),
                      "Training did not open: \(app.navigationBars.allElementsBoundByIndex.map(\.identifier))")

        let startWorkout = app.buttons["training-programs-link"]
        XCTAssertTrue(app.reveal(startWorkout), "Start workout is missing from the Training screen")
        // The row sits directly above "Start from a template" in the same List
        // section, so a tap synthesised from a stale frame would open that and
        // the assert below would report a missing picker. Wait for the frame to
        // stop moving so the tap hits the row that is actually there.
        XCTAssertTrue(app.waitUntilSettled(startWorkout),
                      "Start workout's frame kept moving; the Training list had not settled")
        startWorkout.tap()
        XCTAssertTrue(app.navigationBars["Programs"].waitForExistence(timeout: 5),
                      "the program picker did not open")
    }

    /// Puts the Journal stack back at its home screen.
    ///
    /// The Programs→Day stack is pushed *inside* the Journal tab, and switching
    /// tabs resets that inner stack, so returning to Journal can resume on a
    /// pushed screen (usually Training) rather than the home. Popping until the
    /// home's "Training" card is visible makes the normal route re-drivable.
    private func settleJournalHome() {
        for _ in 0..<4 {
            if app.buttons["Training"].firstMatch.exists { return }
            let back = app.navigationBars.buttons.element(boundBy: 0)
            guard back.exists else { break }
            back.tap()
            XCTAssertTrue(app.waitUntil(timeout: 5) { !back.exists },
                          "a back tap out of the Journal stack did not settle")
        }
        XCTAssertTrue(app.buttons["Training"].firstMatch.waitForExistence(timeout: 5),
                      "the Journal home is unreachable after returning to the tab")
    }

    /// Journal → Vitals, the screen §6.7's "manual fallback" lives on.
    private func openVitals() {
        let modules = app.buttons["tab-journal"]
        XCTAssertTrue(modules.waitForExistence(timeout: 10), "the Journal tab is missing")
        modules.tap()
        let vitals = app.buttons["Vitals"].firstMatch
        XCTAssertTrue(app.reveal(vitals), "Vitals is missing from Journal")
        vitals.tap()
        XCTAssertTrue(app.navigationBars["Vitals"].waitForExistence(timeout: 5),
                      "the Vitals screen did not open")
    }

    /// Types one reading into the hand-entry sheet: opens it, picks the
    /// measurement, types the number, saves.
    ///
    /// The editor is a `Form` in a `NavigationStack`, so the measurement picker
    /// is a menu button and Save lives in the navigation bar above the keyboard
    /// — the decimal pad has no return key of its own. The numbers are strings
    /// because that is what a keyboard types.
    private func logReading(_ metric: String, value: String) {
        let log = app.element("vitals-log")
        XCTAssertTrue(app.reveal(log), "the Vitals screen offers no way to log a reading")
        log.tap()
        XCTAssertTrue(app.navigationBars["Log a reading"].waitForExistence(timeout: 5),
                      "the reading editor did not open")

        let picker = app.element("vitals-metric")
        XCTAssertTrue(picker.waitForExistence(timeout: 5),
                      "the editor offers no way to choose the measurement")
        picker.tap()
        let option = app.buttons[metric]
        XCTAssertTrue(option.waitForExistence(timeout: 5),
                      "the measurement picker does not offer \"\(metric)\"")
        option.tap()

        let field = app.textFields["vitals-value"]
        XCTAssertTrue(field.waitForExistence(timeout: 5), "the editor has no field for the number")
        field.tap()
        field.typeText(value)
        let save = app.buttons["Save"]
        XCTAssertTrue(save.waitForExistence(timeout: 5), "the editor has no Save button")
        save.tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { !save.exists },
                      "saving \(metric) \(value) did not close the editor")
    }

    /// Removes every hand-entered reading from the Vitals log, today's included.
    ///
    /// The simulator's database is shared across runs and never reset, so a
    /// previous run's readings would still be inside §9.8's 28-day baseline
    /// window and would move the score out from under the assertions below. A
    /// test that means to assert about *today's* readings has to arrange that
    /// today's readings are its own, and deleting is the affordance the screen
    /// already offers for that. Nothing else in this suite asserts on a
    /// hand-entered reading.
    ///
    /// **Until 2026-10-06 this could not reach today**, and looked as if it
    /// could. `VitalsView` read its log with today as an exclusive upper bound,
    /// so today's readings were on the today card (no delete) and nowhere else;
    /// this helper deleted yesterday and older, reported nothing left, and four
    /// runs of the two readiness tests left 16 readings on today. The tests
    /// cleared today through `seedVitals("rhr@0,hrv@0,…")` instead. The log now
    /// ends with today (`VitalsRecordStore.log`), so this one helper is enough
    /// and the seeding specs no longer carry the clear.
    ///
    /// Readings synced from Apple Health are not deletable here and are not
    /// counted: they carry no `vitals-delete`, and none exist on a simulator.
    private func clearHandEnteredReadings() {
        var deleted = 0
        // A cap rather than `while`, so a delete that silently fails cannot spin
        // forever. 48 covers a fortnight of two readings a day plus slack.
        for _ in 0..<48 {
            let row = app.firstElement(identifierPrefix: "vitals-reading-")
            guard row.exists, app.reveal(row) else { break }
            row.swipeLeft()
            let remove = app.element("vitals-delete")
            guard remove.waitForExistence(timeout: 2) else { break }
            remove.tap()
            guard app.confirmDeletion() else { break }
            XCTAssertTrue(app.waitUntil(timeout: 5) { !app.element("vitals-delete").exists },
                          "deleting a reading did not close its actions")
            deleted += 1
        }
        // "Nothing left on the log", which since 2026-10-06 includes today.
        XCTAssertFalse(app.firstElement(identifierPrefix: "vitals-reading-").exists,
                       "\(deleted) hand-entered readings were left on the Vitals log")
    }

    // MARK: - The seeding hook this file's readiness rows stand on

    /// Plants three prior days of ordinary readings, so §9.8's baseline window
    /// has something in it besides today.
    ///
    /// **Without this there is no baseline at all, and that is the point.** A
    /// baseline assembled only from the day being scored measures nothing — the
    /// deltas are identically zero, so `rhrScore` answers with its "at baseline"
    /// row (95) and `hrvScore` with its own (75) whatever the numbers were — so
    /// it is now reported as *no baseline* (`ReadinessBaselineService`). With
    /// duration, stages and both heart-rate terms missing, §9.1 returns no score
    /// at all, and there is nothing for the readiness question to scale by.
    ///
    /// Three days rather than one because three is what lets the two rows mean
    /// different things: 7.10's reading sits a little *inside* this history and
    /// lands mid-scale, 7.11's sits far outside it and lands in the rest band.
    /// One seeded day would make the baseline a function of a single number.
    ///
    /// Seeded rather than typed because the editor cannot be told which day to
    /// write on — `XCUIApplication.seedVitals` records the measurement behind
    /// that, and why driving the picker instead was rejected.
    ///
    /// Today is not named: `clearHandEnteredReadings`, which every caller runs
    /// first, now reaches today's readings itself.
    private func seedReadinessBaseline() {
        let history = [1, 2, 3]
            .map { "rhr=52@-\($0),hrv=55@-\($0)" }
            .joined(separator: ",")
        XCTAssertTrue(app.seedVitals(history),
                      "the app refused to launch with a vitals baseline seeded")
        openVitals()
    }

    /// Types today's two readings through the editor, and nothing else.
    ///
    /// Exactly two, and the count is load-bearing rather than incidental:
    /// `ReadinessBaselineService.meanPerDay` averages within a day before
    /// averaging across days, so how many readings today carries moves today's
    /// own contribution to the baseline. This used to plant three filler readings
    /// per metric first, to drag that within-day average away from the pair being
    /// scored — which only ever worked because a day could serve as its own
    /// baseline, and which made the score a function of how many rows the test
    /// happened to leave behind.
    private func enterTodaysReadiness(rhr: String, hrv: String) {
        logReading(Metric.restingHeartRate, value: rhr)
        logReading(Metric.heartRateVariability, value: hrv)
    }

    /// A reading can be planted on a day other than today, and the log says so.
    ///
    /// This is what makes `seedReadinessBaseline` a checked mechanism rather than
    /// an assumption. Without it, the first sign that seeding had stopped working
    /// would be a readiness score quietly landing in a different band three
    /// screens later, reported as a failure to scale a prescription. Asserting
    /// the *day* is what tests the hook: the day is the only thing the launch
    /// argument controls.
    func testAReadingCanBePlantedOnADayOtherThanToday() {
        openVitals()
        clearHandEnteredReadings()
        XCTAssertTrue(app.seedVitals("rhr=61@-1,hrv=44@-2"),
                      "the app refused to launch with readings seeded")

        openVitals()
        let yesterday = logicalDayLabel(1)
        let twoDaysAgo = logicalDayLabel(2)

        // Both readings are on the log, each attributed to the day it named. The
        // row shows the day formatted for the reader, so the day is read from
        // its identifier (`vitals-reading-<yyyy-MM-dd>-<id>`), which carries
        // `record.logicalDay` as stored and is the same string in every locale.
        let yesterdayRow = app.firstElement(identifierPrefix: "vitals-reading-\(yesterday)-")
        let twoDaysAgoRow = app.firstElement(identifierPrefix: "vitals-reading-\(twoDaysAgo)-")
        XCTAssertTrue(app.waitUntil(timeout: 5) {
            yesterdayRow.exists && yesterdayRow.label.hasPrefix("61 bpm, Resting heart rate")
                && twoDaysAgoRow.exists && twoDaysAgoRow.label.hasPrefix("44 ms, Heart-rate variability")
        }, """
            the seeded readings are not on the log under the days they named: \
            \(yesterday) → \(yesterdayRow.exists ? yesterdayRow.label : "no row"), \
            \(twoDaysAgo) → \(twoDaysAgoRow.exists ? twoDaysAgoRow.label : "no row")
            """)

        // And neither counted as today's, which is the whole mechanism: today's
        // card reads them as absent, so they can only ever be baseline.
        XCTAssertTrue(app.element("vitals-today-rhr").label.contains("—"),
                      "a reading planted on yesterday was presented as today's resting rate")
        XCTAssertTrue(app.element("vitals-today-hrv").label.contains("—"),
                      "a reading planted on two days ago was presented as today's HRV")
    }

    /// `days` logical days before today, as the `yyyy-MM-dd` a Vitals row's
    /// identifier carries.
    ///
    /// The four hours are §7.1's boundary, which `TimeModel` owns and this target
    /// cannot import: a logical day starts at 04:00 local, so between midnight and
    /// 04:00 "today" is still yesterday and a plain calendar date would name the
    /// wrong one. Which is also what makes this survive a run crossing midnight.
    private func logicalDayLabel(_ days: Int) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        // `en_US_POSIX` because this formats for a machine rather than for a
        // reader: a locale with its own default order would put the year last.
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(
            from: Date().addingTimeInterval(-Double(days) * 24 * 3600 - 4 * 3600))
    }

    /// Creates a program with `name` when the picker is empty, and does nothing
    /// when programs already exist (there is then already a program to use).
    /// A program day still names an exercise no longer in the library, and can
    /// take another in its place.
    func testAHiddenExerciseInAProgramCanBeSwapped() {
        XCTAssertTrue(app.seedHiddenExercise("plant"), "the app refused to open with a hidden exercise")
        defer { app.seedHiddenExercise("clear") }
        openPrograms()
        openDay(named: "Hidden test day")
        let name = app.staticTexts["Hidden test exercise"]
        XCTAssertTrue(app.reveal(name), "the day does not name the exercise")
        XCTAssertTrue(app.staticTexts["No longer in the library"].exists, "the day does not say the exercise has gone")
        app.waitUntilSettled(name)
        name.tap()
        let choose = app.buttons["choose-another-exercise"]
        XCTAssertTrue(choose.waitForExistence(timeout: 5), "there is no way to swap the exercise")
        choose.tap()
        XCTAssertTrue(app.navigationBars["Choose Exercise"].waitForExistence(timeout: 5), "the picker did not open")
        app.narrowCatalog(to: 1)
        let row = app.buttons["exercise-row-1"]
        XCTAssertTrue(app.reveal(row), "exercise 1 is missing from the picker")
        row.tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { !choose.exists }, "the swap was not taken")
        app.buttons["save-pool-item"].tap()
        XCTAssertTrue(app.staticTexts["Bench Press"].waitForExistence(timeout: 5), "the day does not show the new exercise")
        XCTAssertFalse(name.exists, "the old exercise is still in the day")
        XCTAssertFalse(app.staticTexts["No longer in the library"].exists)
    }

    private func createProgramIfNeeded(named name: String) {
        guard app.buttons["add-program"].exists else { return }
        app.buttons["add-program"].tap()
        let field = app.textFields["program-name-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5), "the program editor did not open")
        field.tap()
        field.typeText(name)
        app.buttons["save-program"].tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { app.staticTexts[name].exists },
                      "saving the program did not put \"\(name)\" on the picker")
    }

    /// Adds a day named `name` to the first program that offers one.
    private func addDay(named name: String) {
        let addDay = app.firstElement(identifierPrefix: "add-day-")
        XCTAssertTrue(app.reveal(addDay), "no program offers adding a day")
        addDay.tap()
        let field = app.textFields["day-label-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5), "the day editor did not open")
        field.tap()
        field.typeText(name)
        app.buttons["save-day"].tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { app.staticTexts[name].exists },
                      "saving the day did not put \"\(name)\" on the picker")
    }

    /// Makes sure a day named `name` exists on the picker: creates it when the
    /// picker has programs (there is then always an "Add day" button), and does
    /// nothing when a day of that name is already there.
    private func ensureDay(named name: String) {
        if app.staticTexts[name].exists { return }
        if app.firstElement(identifierPrefix: "add-day-").exists {
            addDay(named: name)
            return
        }
        // No programs at all: author one first so a day has somewhere to live.
        createProgramIfNeeded(named: unique("UI Session"))
        addDay(named: name)
    }

    /// Taps the row that opens the day named `name`.
    ///
    /// The day's row carries three controls whose labels all contain the day
    /// name — "Options for \(name)", "Exercises in \(name)", "Start \(name)" —
    /// so this matches the *link* label prefix ("Exercises in ") rather than a
    /// bare `CONTAINS`, or it would grab the wrong control.
    private func openDay(named name: String) {
        let link = app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH %@", "Exercises in \(name)")
        ).firstMatch
        XCTAssertTrue(app.reveal(link), "the day \"\(name)\" is not reachable from the picker")
        link.tap()
        XCTAssertTrue(app.navigationBars[name].waitForExistence(timeout: 5),
                      "the day screen did not open")
    }

    /// A name unique to this run, so a shared never-reset database cannot
    /// collide with whatever a previous run left behind.
    private func unique(_ base: String) -> String {
        "\(base) \(Int(Date().timeIntervalSince1970))"
    }

    /// Adds exercise `id` to the open day's pool through the picker and pool
    /// editor, optionally stepping the Load stepper up to `loadKg` first. The
    /// pool editor is where a prescription load is entered — the session sheet
    /// only offers a load stepper where the prescription already has one.
    private func addExercise(_ id: Int64, withLoad loadKg: Int? = nil) {
        let addExercise = app.element("add-pool-exercise")
        XCTAssertTrue(app.reveal(addExercise), "the day offers no way to add an exercise")
        addExercise.tap()
        XCTAssertTrue(app.navigationBars["Choose Exercise"].waitForExistence(timeout: 5),
                      "the exercise catalog did not open")
        app.narrowCatalog(to: id)
        let row = app.buttons["exercise-row-\(id)"]
        XCTAssertTrue(app.reveal(row), "exercise \(id) is missing from the catalog")
        row.tap()
        let save = app.buttons["save-pool-item"]
        XCTAssertTrue(save.waitForExistence(timeout: 5), "the pool editor did not open")
        if let loadKg { setLoadInEditor(to: loadKg) }
        save.tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) { !save.exists },
                      "saving the pool item did not close the editor")
    }

    /// Steps the pool editor's Load stepper up to `kg`. In the editor for a
    /// load-bearing exercise the Load row is the only stepper whose value
    /// starts blank ("—" — the kg value is hidden until it is above zero), so it
    /// is found by that marker rather than by position. There is no
    /// `increment()` action on `XCUIElement`, so the row's own "+" (its
    /// "Increment" child button, or the right edge as a fallback) is tapped.
    private func setLoadInEditor(to kg: Int) {
        let steppers = app.steppers.allElementsBoundByIndex
        let load = steppers.first { stepper in
            let text = (stepper.value as? String) ?? stepper.label
            return text.contains("—")
        } ?? (steppers.count > 2 ? steppers[2] : nil)
        guard let load else {
            XCTFail("no Load stepper in the pool editor; found \(steppers.count) steppers: "
                    + steppers.map { "\($0.label) [\($0.value as? String ?? "")]" }.joined(separator: ", "))
            return
        }
        let tapPlus: () -> Void
        if load.buttons["Increment"].exists {
            let button = load.buttons["Increment"]
            tapPlus = { button.tap() }
        } else {
            let rightEdge = load.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5))
            tapPlus = { rightEdge.tap() }
        }
        for _ in 0..<kg { tapPlus() }
        XCTAssertTrue(app.waitUntil(timeout: 5) {
            let valueText = (load.value as? String) ?? ""
            return load.label.contains("\(kg) kg") || valueText.contains("\(kg) kg")
        }, "incrementing the Load stepper did not reach \(kg) kg (now: \(load.label))")
    }

    /// Starts the open day. The readiness question is always asked first, and
    /// this answers it **No** — the leg every other test in this file wants,
    /// because a session that scales itself for a reading is the thing 7.10 and
    /// 7.11 are about and nothing else here is.
    private func startCurrentDay() {
        let startDay = app.element("start-program-day")
        XCTAssertTrue(app.waitUntil(timeout: 5) { startDay.isEnabled },
                      "start must enable once the pool has an exercise")
        XCTAssertTrue(app.waitUntilSettled(startDay), "Start's frame kept moving")
        startDay.tap()
        let trainAsWritten = app.buttons["No, train as written"]
        XCTAssertTrue(trainAsWritten.waitForExistence(timeout: 5),
                      "starting a day must ask the readiness question first")
        trainAsWritten.tap()
        XCTAssertTrue(app.waitUntil(timeout: 5) {
            app.firstElement(identifierPrefix: "session-slot-").exists
        }, "no session sheet appeared after starting the day")
    }

    /// Starts the open day, answering its readiness question **Yes**.
    ///
    /// Matched on the label's prefix rather than on the number in it: the score
    /// is the formula's arithmetic over readings this test typed, and pinning it
    /// here would make a button label a second place to keep in step with the
    /// weights. What matters is that the question carries a score to choose.
    private func startCurrentDayFactoringInReadiness() {
        let startDay = app.element("start-program-day")
        XCTAssertTrue(app.waitUntil(timeout: 5) { startDay.isEnabled },
                      "start must enable once the pool has an exercise")
        XCTAssertTrue(app.waitUntilSettled(startDay), "Start's frame kept moving")
        startDay.tap()
        let yes = app.buttons
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Yes — today's score is "))
            .firstMatch
        XCTAssertTrue(yes.waitForExistence(timeout: 5),
                      "starting a day with a readiness score must offer to scale the session by it")
        yes.tap()
        // Either consequence is the sheet: the toggle when there is a session to
        // scale, the rest-day card when there is not. Neither exists on the
        // screen underneath, so either one means the answer was taken.
        XCTAssertTrue(app.waitUntil(timeout: 8) {
            app.element("readiness-toggle").exists || app.staticTexts["Today is a rest day"].exists
        }, "answering the readiness question did not open the session sheet")
    }

    /// Finishes the session and follows it back to the day screen.
    private func finishCurrentSession(returningToDay dayLabel: String) {
        let finish = app.buttons["finish-program-session"]
        XCTAssertTrue(app.reveal(finish), "a non-empty session must offer finishing")
        finish.tap()
        XCTAssertTrue(app.navigationBars[dayLabel].waitForExistence(timeout: 5),
                      "finishing the session did not return to the day")
    }

    /// Puts the session down without recording anything, and follows it back to
    /// the day screen.
    private func abandonCurrentSession(dayLabel: String) {
        let putDown = app.buttons["abandon-program-session"]
        XCTAssertTrue(app.reveal(putDown), "the session sheet must offer putting the session down")
        putDown.tap()
        XCTAssertTrue(app.navigationBars[dayLabel].waitForExistence(timeout: 5),
                      "putting the session down did not return to the day")
    }

    /// Opens the progress screen for exercise `id` through the Add exercise
    /// sheet's history chevron — the one place the graphs live.
    private func openExerciseHistory(_ id: Int64, named name: String) {
        let addExercise = app.element("add-pool-exercise")
        XCTAssertTrue(app.reveal(addExercise), "the day offers no way to add an exercise")
        addExercise.tap()
        XCTAssertTrue(app.navigationBars["Choose Exercise"].waitForExistence(timeout: 5),
                      "the exercise catalog did not open")
        app.narrowCatalog(to: id)
        let history = app.buttons["exercise-history-\(id)"]
        XCTAssertTrue(app.reveal(history), "the catalog offers no history chevron for \"\(name)\"")
        history.tap()
        XCTAssertTrue(app.navigationBars[name].waitForExistence(timeout: 5),
                      "the progress screen for \"\(name)\" did not open")
        // The history is read after the page opens.
        XCTAssertTrue(app.element("history-range").waitForExistence(timeout: 5),
                      "the page for \"\(name)\" shows no graphs")
    }

    /// The "N logged" detail under one graph's heading, or nil when the graph or
    /// its counter is not on screen.
    private func loggedDetail(ofGraph identifier: String) -> String? {
        for query in [app.otherElements, app.staticTexts, app.buttons] {
            let group = query[identifier]
            guard group.exists else { continue }
            let detail = group.descendants(matching: .staticText)
                .matching(NSPredicate(format: "label LIKE %@", "* logged"))
                .firstMatch
            if detail.exists { return detail.label }
            // A container may fold its children's text into its own label.
            let text = (group.value as? String) ?? group.label
            if text.hasSuffix(" logged") { return text }
        }
        return nil
    }

    /// The first training row in the day-log editor, or nil when the section is
    /// empty. A NavigationLink row is exposed as one merged button ("Training,
    /// 1 min") in most layouts; the duration sub-text is the fallback.
    private func firstTrainingRow() -> XCUIElement? {
        let merged = app.buttons
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Training"))
            .matching(NSPredicate(format: "label CONTAINS %@", "min"))
            .firstMatch
        if merged.exists { return merged }
        let duration = app.staticTexts["1 min"].firstMatch
        return duration.exists ? duration : nil
    }

    /// How many training rows the day-log editor is showing right now.
    ///
    /// The same two shapes `firstTrainingRow` looks for, counted the same way,
    /// so the drain loop's idea of "is it over" and its idea of "which row to
    /// swipe" cannot disagree. `max`, not a sum: on a merged row both queries
    /// match the same session, and adding them would count each row twice and
    /// never reach zero.
    private func trainingRowCount() -> Int {
        let merged = app.buttons
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Training"))
            .matching(NSPredicate(format: "label CONTAINS %@", "min"))
        return max(merged.count,
                   app.staticTexts
                       .matching(NSPredicate(format: "label == %@", "1 min"))
                       .count)
    }

    /// The Rhythm calendar's day cell for today, e.g. "activity-ring-day-2026-10-02".
    private var todayIdentifier: String { "activity-ring-day-\(todayDateString)" }

    /// Today's logical day, in the app's calendar format. The app's day boundary
    /// is 04:00 local, so the early hours still belong to the previous day.
    private var todayDateString: String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let now = Date()
        let parts = calendar.dateComponents([.hour, .minute, .second], from: now)
        let seconds = (parts.hour ?? 0) * 3600 + (parts.minute ?? 0) * 60 + (parts.second ?? 0)
        let startOfDay = calendar.startOfDay(for: now)
        let day = seconds < 4 * 3600
            ? calendar.date(byAdding: .day, value: -1, to: startOfDay) ?? startOfDay
            : startOfDay
        let ymd = calendar.dateComponents([.year, .month, .day], from: day)
        return String(format: "%04d-%02d-%02d", ymd.year ?? 0, ymd.month ?? 0, ymd.day ?? 0)
    }
}

/// `VitalsMetric.displayName` as the editor's picker spells it.
///
/// Written out rather than imported because this target links the app and not
/// `AlmanacCore`, and reading the expected label out of the code that produces
/// it would make the test pass when the picker said something else entirely.
private enum Metric {
    static let restingHeartRate = "Resting heart rate"
    static let heartRateVariability = "Heart-rate variability"
}