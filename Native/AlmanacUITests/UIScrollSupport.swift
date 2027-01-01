import XCTest

/// Which way to scroll while looking for an element.
enum RevealDirection {
    case up
    case down
}

/// Plants hand-entered vitals on named logical days by relaunching the app with
/// `-AlmanacSeedVitals`, and the record of why that is the mechanism.
///
/// ## What it is for
///
/// `VitalsEntryEditor`'s "Measured at" picker is a compact `DatePicker`, so a
/// test cannot name a day by typing one: every hand-entered reading a UI test
/// creates lands on the current logical day. That was survivable while a day
/// could serve as its own baseline. It is not survivable now — a baseline
/// assembled only from the day being scored is reported as no baseline, which is
/// the point of the fix — so a test that wants a real multi-day baseline has to
/// be able to put a reading on a day that is not today.
///
/// ## Why a launch argument, and not the picker
///
/// The picker *was* measured, on the simulator this suite runs against. Tapping
/// `vitals-measured-at` expands a **graphical calendar**, not a set of wheels:
/// the day cells are buttons labelled `Thursday 1 October`, `Sunday 4 October`,
/// with `DatePicker.PreviousMonth` / `DatePicker.NextMonth` / `DatePicker.Show`
/// beside them. Tapping one does work — the field goes from `5 Oct 2026` to
/// `4 Oct 2026` — so the naive route is available and it was rejected on two
/// counts.
///
/// **It is locale-dependent, and the locale is not ours.** Those labels are
/// formatted dates: `Sunday 4 October` under en_GB, `Sunday, October 4` under
/// en_US. A helper would have to rebuild the label with its own formatter and
/// hope it matched.
///
/// **And it is version-dependent, which is the part that decided it.** `test-ios`
/// resolves the *newest* installed iOS runtime rather than pinning one — the
/// same discovery that makes a green run legible also means there is no fixed
/// UIKit to assert against. So a value string that works on a desk is not
/// guaranteed on a runner, and a green local run is evidence of nothing. The
/// seeding argument is locale-independent and runtime-independent: `rhr=52@-1`
/// means the same thing on every OS the suite has ever run on.
///
/// The cost is two lines of app code — an `if let` in `LaboratoryModel.open` —
/// and the logic itself lives in `VitalsSeedPlan` in `AlmanacCore`, so `swift
/// test` covers the guard, the grammar and the day arithmetic on every push and
/// on Linux. `VitalsSeedPlanTests` pins that a launch without the argument asks
/// for nothing.
///
/// **What protects a shipped build is reachability, not absence.** Checked
/// against a Release binary: `VitalsSeedPlan` and the string
/// `-AlmanacSeedVitals` are both present there, because AlmanacCore is compiled
/// whole into the app. The `#if DEBUG` around the one call site is what makes it
/// unreachable — a Release build has no path to `apply` — and the argument is the
/// gate that matters, since it is the one no ordinary launch can satisfy.
///
/// ## What it deliberately does not do
///
/// It does not *plant* what the test is meant to be driving. Today's readings are
/// still typed through the editor, because §6.7's manual fallback *is* what
/// checklist rows 7.10 and 7.11 claim to cover. Only the history the baseline
/// needs is planted.
///
/// It can also *clear* a day: a spec entry with no value — `rhr@0` — removes
/// that metric's manual readings on that day. That existed because until
/// 2026-10-06 `VitalsView` kept today's readings off its log (an exclusive upper
/// bound), so nothing in the UI could remove one, and four runs of the two
/// readiness tests had left 16 readings on today. The log now ends with today,
/// so `clearHandEnteredReadings` reaches them and no test here needs the clear
/// form any more. It is kept, and still covered by `VitalsSeedPlanTests`.
extension XCUIApplication {
    /// Relaunches with `spec` planted, e.g.
    /// `seedVitals("rhr=52@-1,hrv=55@-1")` — which plants yesterday's readings,
    /// replacing any manual ones already on that day.
    ///
    /// Terminates rather than launching over the top: XCTest does not reliably
    /// deliver changed launch arguments to an already-running process, and a
    /// silently-unplanted launch would fail three screens later with a message
    /// about a score.
    ///
    /// Authoritative per `(metric, day)` rather than additive
    /// (`VitalsSeedPlan.apply`), so calling it twice with the same spec leaves
    /// the same state — which matters here because the simulator's database is
    /// shared across runs and never reset.
    @discardableResult
    func seedVitals(_ spec: String) -> Bool {
        terminate()
        launchArguments = launchArguments.filter { $0 != "-AlmanacSeedVitals" }
        launchArguments += ["-AlmanacSeedVitals", spec]
        launch()
        let failure = staticTexts["Almanac could not open"]
        return !failure.waitForExistence(timeout: 5)
    }

    /// Relaunches with Kitchen's fixture recipes planted (`KitchenSeedPlan`):
    /// `"recipes"`, `"recipes,peanuts"` or `"recipes,noallergens"`. Same shape
    /// and same reasons as `seedVitals`.
    @discardableResult
    func seedKitchen(_ spec: String) -> Bool {
        terminate()
        // The flag and the spec after it, so a second call does not leave the
        // first call's spec behind as a stray argument.
        while let index = launchArguments.firstIndex(of: "-AlmanacSeedKitchen") {
            launchArguments.removeSubrange(index..<min(index + 2, launchArguments.count))
        }
        launchArguments += ["-AlmanacSeedKitchen", spec]
        launch()
        let failure = staticTexts["Almanac could not open"]
        return !failure.waitForExistence(timeout: 5)
    }

    /// Relaunches with an exercise no longer in the library held by one bout
    /// logged today, one template and one program day (`"plant"`), or with what
    /// that left behind removed (`"clear"`). See `HiddenExerciseSeedPlan`.
    @discardableResult
    func seedHiddenExercise(_ spec: String) -> Bool {
        terminate()
        while let index = launchArguments.firstIndex(of: "-AlmanacSeedHiddenExercise") {
            launchArguments.removeSubrange(index..<min(index + 2, launchArguments.count))
        }
        launchArguments += ["-AlmanacSeedHiddenExercise", spec]
        launch()
        let failure = staticTexts["Almanac could not open"]
        return !failure.waitForExistence(timeout: 5)
    }

    /// Relaunches with the last `days` days of readiness history planted — a
    /// night, the morning's vitals and the score they earn, per day
    /// (`ReadinessHistorySeedPlan`). Same shape and reasons as `seedVitals`;
    /// re-applying it leaves the same rows.
    @discardableResult
    func seedReadinessHistory(days: Int) -> Bool {
        terminate()
        while let index = launchArguments.firstIndex(of: "-AlmanacSeedReadinessHistory") {
            launchArguments.removeSubrange(index..<min(index + 2, launchArguments.count))
        }
        launchArguments += ["-AlmanacSeedReadinessHistory", String(days)]
        launch()
        let failure = staticTexts["Almanac could not open"]
        return !failure.waitForExistence(timeout: 5)
    }
}

extension XCUIApplication {
    /// Scrolls until `element` is genuinely on screen, clear of the navigation
    /// bar above and the custom bottom bar below. Returns whether it got there.
    ///
    /// ## Why this exists rather than a swipe budget
    ///
    /// Two things make "swipe N times, then assert" the wrong shape here.
    ///
    /// **A swipe is not always a scroll.** The loop also watches whether the
    /// content actually moved, and falls back to a press-then-drag after two
    /// consecutive swipes that changed nothing. This is not hypothetical: on
    /// the Timeline screen, which is a plain `List` with a short first section
    /// and a picker below the fold, `swipeDown()` left the hierarchy
    /// byte-identical across a dozen attempts while a single drag scrolled it
    /// in one gesture. A budget-only loop reports that as "not there", which is
    /// indistinguishable from the element genuinely being absent — and the fix
    /// for a real absence (a control that was never offered) would have been to
    /// add an identifier to something that already had one.
    ///
    /// **How far down a row sits depends on the data, not on the layout.** Both
    /// `Form`s in this app are lazily built, so their length varies with what is
    /// logged. `testSettingsCanToggleTheDigestionActivityRing` passed on a
    /// populated simulator and failed on a virgin one purely because the switch
    /// sat further down with no rows above it. Any budget tuned against one
    /// state is wrong for the other, and a bounded loop is the only thing that
    /// survives both.
    ///
    /// **`isHittable` raises instead of returning `false`.** On a `Form` row
    /// that has been found in the accessibility tree but never rendered, XCTest
    /// does not answer "not hittable" — it throws
    /// *"Failed to determine hittability … Activation point invalid and no
    /// suggested hit points based on element frame"*, failing the test rather
    /// than continuing the loop. So `isHittable` cannot be a loop condition
    /// here, and `for _ in 0..<8 where !element.isHittable` is a crash waiting
    /// for an empty database.
    ///
    /// Asking about the frame is also simply the more honest question: "can I
    /// tap this" depends on having a rendered frame inside the window, and that
    /// is exactly what is checked.
    @discardableResult
    func reveal(_ element: XCUIElement,
                maxSwipes: Int = 24,
                direction: RevealDirection = .up) -> Bool {
        let list = scrollTarget()
        /// Where the list's own content currently starts, so "did that move?" is
        /// answerable rather than guessed at.
        ///
        /// Scoped to the collection view's own descendants, and that scoping is
        /// load-bearing in both directions. A version that read
        /// `staticTexts` at the application level reported "the list never
        /// moved" for a list that scrolled perfectly well, because the largest
        /// `maxY` in that set belongs to the custom tab bar — chrome, pinned to
        /// the window, identical before and after any scroll. The stuck-signal
        /// that this exists to detect is therefore one the chrome manufactures,
        /// and the fallback never fires. `cells` is no better: this app's
        /// `List`s expose no cells at all, so that query is always empty and the
        /// check is silently off.
        ///
        /// Read from one snapshot, not element by element. The list is still
        /// settling after a swipe, and `allElementsBoundByIndex` resolves each
        /// index again when its frame is read: when the set has shrunk in
        /// between, XCTest fails the test ("No matches found for Element at
        /// index 12", CI 2026-10-07, in BodyCircumference and ProblemChannel)
        /// rather than answering. A snapshot is immutable, so it cannot lose an
        /// element halfway through being read.
        func anchor() -> CGFloat? {
            guard let root = try? list.snapshot() else { return nil }
            var top: CGFloat?
            func walk(_ node: XCUIElementSnapshot) {
                if node.elementType == .staticText, node.frame.height > 1 {
                    top = min(top ?? node.frame.minY, node.frame.minY)
                }
                node.children.forEach(walk)
            }
            walk(root)
            return top
        }

        var lastSeen = anchor()
        var stuckCount = 0
        for _ in 0..<maxSwipes {
            if isRevealed(element) { return true }
            direction == .up ? swipeUp() : swipeDown()
            let now = anchor()
            if let now, let lastSeen, abs(now - lastSeen) < 0.5 {
                stuckCount += 1
            } else {
                stuckCount = 0
            }
            lastSeen = now
            // A plain swipe is a fast flick, and a flick is not always a scroll:
            // on some lists it is absorbed as a selection or lands on a row that
            // does not consume it, leaving the hierarchy byte-identical while
            // the loop happily burns its whole budget. A press-then-drag moves
            // the content under a held touch, which is what actually scrolls.
            // Two consecutive no-move swipes is the trigger, not the first, so a
            // list that is genuinely at its end does not pay for a drag.
            if stuckCount >= 2, list.exists {
                drag(list, direction: direction)
                stuckCount = 0
            }
        }
        if isRevealed(element) { return true }

        // ponytail: a flick can carry a row from just under the bottom bar to
        // above the navigation bar in one go, and a one-way sweep never comes
        // back for it: it spends its budget at the list's end and reports the
        // row missing (CI 2026-10-17, health-connect-heart in Settings, 148 s).
        // So sweep back with drags. A drag moves about half the list, less than
        // the visible window, so the way back cannot skip a row. Only reached
        // once the sweep has failed, so callers that pass are unchanged.
        let back: RevealDirection = direction == .up ? .down : .up
        for _ in 0..<maxSwipes where list.exists {
            if isRevealed(element) { return true }
            drag(list, direction: back)
        }
        return isRevealed(element)
    }

    /// The list a reveal should scroll: the frontmost one, not the first.
    ///
    /// A sheet leaves the screen beneath it in the accessibility tree, so with
    /// the exercise picker open over a program day `collectionViews.firstMatch`
    /// is the *day's* list. Dragging it moves nothing the test can see, and
    /// `testVariantModeToggleAppliesToBothGraphsAndShowsTheNote` reported
    /// exercise 1 "missing from the catalog" after a whole budget of drags on
    /// `program-day-screen` (CI 2026-10-19). The presented list comes later in
    /// the tree, in a frame of its own, so the last full-size list whose
    /// frame differs from the first one's is taken. Read from one snapshot,
    /// for the reason `anchor()` gives; a screen with a single list is
    /// unchanged.
    private func scrollTarget() -> XCUIElement {
        guard let root = try? snapshot() else { return collectionViews.firstMatch }
        var frames: [CGRect] = []
        func walk(_ node: XCUIElementSnapshot) {
            if node.elementType == .collectionView { frames.append(node.frame) }
            node.children.forEach(walk)
        }
        walk(root)
        // Only a list in a different frame from the first is a presented
        // one. Screens kept in the tree at the same place (a pushed screen's
        // parent, another tab) keep the old `firstMatch` behaviour.
        guard frames.count > 1, let first = frames.first,
              let index = frames.lastIndex(where: { $0.height > 200 && $0 != first }) else {
            return collectionViews.firstMatch
        }
        return collectionViews.element(boundBy: index)
    }

    /// A press-then-drag across the middle of `list`, which scrolls it a long
    /// way in one gesture. Falls back to a swipe if the drag does not land.
    func drag(_ list: XCUIElement, direction: RevealDirection) {
        let start = direction == .up ? CGVector(dx: 0.5, dy: 0.75) : CGVector(dx: 0.5, dy: 0.25)
        let end = direction == .up ? CGVector(dx: 0.5, dy: 0.2) : CGVector(dx: 0.5, dy: 0.75)
        list.coordinate(withNormalizedOffset: start)
            .press(forDuration: 0.1, thenDragTo: list.coordinate(withNormalizedOffset: end))
    }

    /// Polls `condition` until it holds or `timeout` elapses.
    ///
    /// `wait(for:timeout:)` on an `expectation` reports only "Exceeded timeout
    /// … with unfulfilled expectations", which throws away the one thing worth
    /// knowing when a UI assertion fails: what the state actually was. A caller
    /// using this can put that state in its own assertion message, and the
    /// message becomes the diagnosis instead of a restatement of the failure.
    ///
    /// Returns whether the condition holds at the end, so it is a predicate and
    /// not just a sleep — `waitUntil(timeout: 5) { a != b }` reads as what it
    /// is.
    @discardableResult
    func waitUntil(timeout: TimeInterval,
                   pollInterval: TimeInterval = 0.1,
                   _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(pollInterval))
        }
        return condition()
    }

    /// True when `element` is genuinely tappable: it has a rendered frame, it is
    /// not buried under the custom bottom bar, and it is not scrolled up under
    /// the navigation bar.
    ///
    /// The navigation-bar case needs care, because two situations are
    /// *geometrically identical* — a toolbar item in the bar, and a list row
    /// that has scrolled up behind it — and they need opposite answers. A
    /// toolbar item is always tappable, a hidden row is not, and their frames
    /// are indistinguishable. So this is decided by asking whether the
    /// navigation bar *owns* the element, not by where the frame happens to sit.
    ///
    /// Ownership is matched on identifier, then on label: SwiftUI gives
    /// `Button("Log a drink", systemImage: "plus")` a label but no identifier,
    /// so an identifier-only check would report the one button most likely to be
    /// needed — the `+` in the toolbar — as unreachable.
    func isRevealed(_ element: XCUIElement) -> Bool {
        guard element.exists else { return false }
        let frame = element.frame
        guard frame.width > 1, frame.height > 1 else { return false }

        // The bottom bar is the app's own chrome, laid out in flow, so its top
        // edge is read from the bar rather than a hard-coded height. The bar
        // itself, not its "Today" tab: the bar's padding and the raised
        // quick-log action put its top edge about 19 pt above the tab. A row
        // whose middle sat in that band passed as revealed, and the tap landed
        // on the bar — the body-circumference switch failing to turn, 2 of 6
        // runs, exactly when its middle was 728 pt or lower (2026-11-03).
        // The "Today" tab is kept as the fallback for a screen without the bar.
        // `firstMatch` because a screen can legitimately show more than one
        // element labelled "Today" — the readiness card names the day — and an
        // ambiguous query raises instead of answering, which would fail the test
        // for a reason that has nothing to do with what it is testing.
        // Only a hittable bar counts: a full-screen cover leaves the bar in the
        // tree, unhittable, and its 728 pt edge called the session's Finish
        // button (middle 720.7 pt) hidden behind it (CI 2026-11-03, six
        // Training tests). Without a visible bar the floor is the screen's edge.
        let bar = descendants(matching: .any)["almanac-tab-bar"].firstMatch
        let todayTab = buttons["Today"].firstMatch
        let floor = bar.exists && bar.isHittable ? bar.frame.minY
            : todayTab.exists && todayTab.isHittable ? todayTab.frame.minY : self.frame.maxY
        guard frame.midY < floor - 8 else { return false }

        // Below the frontmost navigation bar, the element is plain content and
        // is tappable. The last bar, not the lowest: a sheet's list sits
        // over the large-title bar of the screen beneath it, and measuring
        // against that bar called the only search result in the exercise
        // catalog (y 123, under a bar ending at 153 behind the sheet) hidden
        // ("exercise 69 is missing from the catalog", 2026-11-03).
        let ceiling = navigationBars.allElementsBoundByIndex.last?.frame.maxY ?? frame.minY
        if frame.midY > ceiling + 8 { return true }

        return isOwnedByNavigationBar(element)
    }

    /// True once `element` is revealed *and* its frame has stopped settling.
    ///
    /// `reveal` proves an element is on screen with a real frame, but on a lazy
    /// `List` that frame can go stale in the moment between the check and the
    /// tap: a row parked just above the custom bottom bar is re-laid-out as the
    /// list winds down, and a tap synthesized from the stale frame lands on the
    /// row next door. On the Training screen "Start workout" and "Start from a
    /// template" are adjacent rows, so that stale tap opens the template chooser
    /// instead of the program picker — which the test then reports as a missing
    /// feature. Waiting for the position to stop changing closes the window:
    /// every poll re-reads the frame, and the tap that follows targets the
    /// *actual* rendered row.
    ///
    /// Returns true when the element stays put for the whole wait, i.e. the
    /// frame read on the final poll is still the one read at the start.
    @discardableResult
    func waitUntilSettled(_ element: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        guard isRevealed(element) else { return false }
        let first = element.frame
        return waitUntil(timeout: timeout) {
            guard isRevealed(element) else { return false }
            let now = element.frame
            return now.midY == first.midY
                && now.minX == first.minX
                && now.width == first.width
        }
    }

    /// Whether any navigation bar owns `element` — i.e. it is a toolbar item
    /// rather than list content that has scrolled up behind a bar.
    ///
    /// "Any", not "the first", and not "the one that contains it", because the
    /// two cases cannot be told apart by geometry: when the drink logger is
    /// presented as a sheet there are two bars on screen and they *overlap*
    /// vertically (the underlying screen's spans y 47–153, the sheet's spans
    /// y 63–117), so a single containment test happily matches the wrong one
    /// and then fails to find the "Log" button that bar does not own. Asking
    /// every bar that contains the element, and accepting if any of them owns
    /// it, is the rule that actually holds.
    ///
    /// Matched on identifier first, then on label. Both are needed:
    /// `Button("Log a drink", systemImage: "plus")` has a label and no
    /// identifier, so an identifier-only check would report the single button
    /// most likely to be wanted — the `+` in the toolbar — as unreachable.
    ///
    /// Only `buttons` and `menus` are searched rather than the whole subtree: a
    /// toolbar item in this app is a `Button` or a `Menu`, and a full
    /// `descendants` query per candidate is a hierarchy snapshot per call.
    private func isOwnedByNavigationBar(_ element: XCUIElement) -> Bool {
        let frame = element.frame
        for bar in navigationBars.allElementsBoundByIndex {
            guard bar.frame.contains(frame) else { continue }
            for query in [bar.buttons, bar.menus] {
                if !element.identifier.isEmpty, query[element.identifier].exists { return true }
                if !element.label.isEmpty, query[element.label].exists { return true }
            }
        }
        return false
    }
}

extension XCUIElement {
    /// Taps the control at the trailing edge of a SwiftUI `Toggle` row.
    ///
    /// SwiftUI exposes the whole labeled row as a single switch element whose
    /// activation point is the label, not the switch — so tapping the element
    /// centre does nothing useful. Both call sites that toggle a setting hit
    /// near `dx: 0.93` for this reason.
    ///
    /// Held for 0.2 s, about as long as a finger. `tap()` sends 50 ms, which
    /// can reach a busy app squeezed to 13–31 ms, and iOS's switch ignores a
    /// press that short though the touch lands on it: 8 of 142 on iPhone Air,
    /// against 0 of 90 held for 0.1 s or longer (2026-12-29).
    func tapSwitchControl() {
        coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).press(forDuration: 0.2)
    }

    /// One tap, held as long as a finger holds it.
    ///
    /// Twice on GitHub a `tap()` landed on the right control and iOS ignored
    /// it: "Cut" in Diet Profile's goal menu, and a row on Profile. `tap()`
    /// sends 50 ms, which can reach a busy app squeezed to 13–31 ms, short
    /// enough for iOS's switch to ignore (`tapSwitchControl`). That the same
    /// happened here is likely, not shown: it was never reproduced
    /// (2026-12-30). Still one tap: a control that needs two fails the test.
    func tapLikeAFinger() { press(forDuration: 0.2) }
}

extension XCUIApplication {
    /// Taps the destructive button in the confirmation an app-initiated delete
    /// raises.
    ///
    /// Deletions of stored records now ask first (`almanacDestructiveConfirmation`
    /// in `DesignSystem.swift`), so a swipe-to-delete is two taps: the row's
    /// own Delete, then the alert's. The alert's confirm button is labelled the
    /// same as the row's, so this looks for it in the alert rather than at
    /// screen level — where both would match and the tap could land on the row
    /// of the *next* swipe.
    @discardableResult
    func confirmDeletion(buttonLabel: String = "Delete", timeout: TimeInterval = 5) -> Bool {
        let alert = alerts.firstMatch
        guard alert.waitForExistence(timeout: timeout) else { return false }
        let confirm = alert.buttons[buttonLabel].firstMatch
        guard confirm.waitForExistence(timeout: timeout) else { return false }
        confirm.tap()
        return true
    }
}

extension XCUIApplication {
    /// The element with `identifier`, whichever control type SwiftUI happened
    /// to expose it as.
    ///
    /// A `Picker` in a `Form` row is a menu button, a segmented `Picker` is a
    /// segmented control, and a `DatePicker` stays a date picker — but a test
    /// should not have to know which of those a given screen chose, and pinning
    /// it to one type makes the test fail on a presentation change that did not
    /// change the behaviour. `datePickers` has to be in this list: a
    /// `DatePicker` keeps its own element type and does *not* answer as a button
    /// with the same identifier, so omitting it silently loses the control.
    ///
    /// Order matters only in that `switches` is checked before `buttons`, since
    /// a SwiftUI `Toggle` row can also answer as a button.
    func element(_ identifier: String) -> XCUIElement {
        for query in [segmentedControls, switches, datePickers, pickers, buttons,
                      staticTexts, otherElements] {
            let match = query[identifier]
            if match.exists { return match }
        }
        // Nothing matched, but returning the button query means a failing
        // assertion reports the identifier rather than a nil crash.
        return buttons[identifier]
    }

    /// The first element whose identifier starts with `prefix`.
    ///
    /// `menus` and `pickers` come before `buttons` because a SwiftUI `.menu`
    /// `Picker` — the session's equipment-variant selector — answers as a menu
    /// or picker rather than as a button, and a test that means "find the
    /// picker" must not be told the identifier matches nothing.
    func firstElement(identifierPrefix prefix: String) -> XCUIElement {
        let predicate = NSPredicate(format: "identifier BEGINSWITH %@", prefix)
        for query in [menus, pickers, buttons, cells, staticTexts, otherElements] {
            let match = query.matching(predicate).firstMatch
            if match.exists { return match }
        }
        return buttons.matching(predicate).firstMatch
    }

    /// The first static text whose *label* starts with `prefix`.
    ///
    /// Prefix rather than equality, because `AlmanacProblemNote` deliberately
    /// publishes one accessibility label made of its message and its action
    /// ("Could not read today's hydration log. Figures below may be out of
    /// date."). Matching the message exactly would make every assertion on a
    /// note depend on the wording of the advice beside it, so changing "try
    /// again" to something better would break a test about something else.
    func staticText(beginningWith prefix: String) -> XCUIElement {
        staticTexts
            .matching(NSPredicate(format: "label BEGINSWITH %@", prefix))
            .firstMatch
    }
}


extension XCUIApplication {
    /// Taps the Journal tab and waits for the Journal index.
    ///
    /// Three tests failed on 2026-10-16 and 17 (AllergenFilter, NotificationSettings,
    /// TrainingProgram), each a few seconds after a fresh launch and each passing
    /// on the same commit in the other run. All three tapped the tab and went on
    /// without checking it opened, so they failed later, on a row that was not
    /// there, with messages that blamed the row ("Settings is not offered", after
    /// three minutes of swiping). Checking here names the step that failed: the
    /// tab tap, or the row.
    ///
    /// Tapping the tab already showing pops it to its root, so this also brings
    /// a test back to the index from inside a module.
    func openJournalTab(file: StaticString = #filePath, line: UInt = #line) {
        openTab("tab-journal", showing: "Journal", file: file, line: line)
    }

    /// Taps the Settings tab and waits for Settings' root.
    func openSettingsTab(file: StaticString = #filePath, line: UInt = #line) {
        openTab("tab-settings", showing: "Settings", file: file, line: line)
    }

    /// Settings → Profile, the only way into Profile since it left the
    /// Journal index.
    func openProfile(file: StaticString = #filePath, line: UInt = #line) {
        openSettingsTab(file: file, line: line)
        let row = buttons["settings-profile"]
        XCTAssertTrue(row.waitForExistence(timeout: 5), "no Profile row in Settings", file: file, line: line)
        row.tap()
        XCTAssertTrue(navigationBars["Profile"].waitForExistence(timeout: 10),
                      "Profile never opened: \(navigationBars.allElementsBoundByIndex.map(\.identifier))",
                      file: file, line: line)
    }

    private func openTab(_ identifier: String, showing title: String,
                         file: StaticString, line: UInt) {
        let tab = buttons[identifier]
        XCTAssertTrue(tab.waitForExistence(timeout: 10), "no \(identifier) in the bar", file: file, line: line)
        tab.tap()
        XCTAssertTrue(navigationBars[title].waitForExistence(timeout: 5),
                      "the \(title) tab did not open; navigation bars: \(navigationBars.allElementsBoundByIndex.map(\.identifier))",
                      file: file, line: line)
    }

    /// Settings → Profile → `row`, checked at each step. Shifts & rhythm, Body
    /// composition, Body circumferences and the body logger are Profile rows,
    /// not Journal rows, and Profile is reached from Settings (owner,
    /// 2026-10-22).
    ///
    /// The Settings bar is waited on by `firstMatch`, not by its title, and the
    /// Profile row by its identifier, and the Profile title is a parameter, so
    /// the Arabic run can use it too.
    func openProfileRow(_ row: String, title: String? = nil, profile: String = "Profile",
                        file: StaticString = #filePath, line: UInt = #line) {
        let settings = buttons["tab-settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: 10), "no Settings tab", file: file, line: line)
        settings.tap()
        XCTAssertTrue(navigationBars.firstMatch.waitForExistence(timeout: 10),
                      "the Settings tab did not open", file: file, line: line)
        let profileRow = buttons["settings-profile"]
        XCTAssertTrue(reveal(profileRow), "no \(profile) row in Settings", file: file, line: line)
        profileRow.tap()
        XCTAssertTrue(navigationBars[profile].waitForExistence(timeout: 10),
                      "\(profile) did not open", file: file, line: line)
        let link = buttons[row]
        XCTAssertTrue(reveal(link), "\(row) has no row on \(profile)", file: file, line: line)
        link.tapLikeAFinger()
        XCTAssertTrue(navigationBars[title ?? row].firstMatch.waitForExistence(timeout: 10),
                      "tapping \(row) on \(profile) did not open it; navigation bars: "
                      + "\(navigationBars.allElementsBoundByIndex.map(\.identifier))",
                      file: file, line: line)
    }
}

extension XCUIApplication {
    /// The catalog's names for the exercises the Training UI tests add.
    private static let catalogExerciseNames: [Int64: String] = [1: "Bench Press", 69: "Ab Wheel Rollout"]

    /// Types `id`'s name into the open catalog's search field, so its row is
    /// one of a handful rather than one of 1,085.
    ///
    /// Scrolling for it was the failure "exercise 1 is missing from the
    /// catalog" (CI 2026-10-19, and again 2026-10-21/22 after `02ebecb`): the
    /// list is lazy, so when the first check ran before the rows loaded, the
    /// sweep scrolled away from a row that was at the top, and the way back
    /// is shorter than 1,085 rows. Searching is also how a person finds one.
    /// Shared, because `TrainingHistoryUITests` hit the same failure after
    /// `f776263` fixed it only in `TrainingProgramUITests` (fresh run, 2026-11-03).
    func narrowCatalog(to id: Int64) {
        guard let name = Self.catalogExerciseNames[id] else {
            return XCTFail("no catalog name recorded for exercise \(id)")
        }
        let field = searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "the exercise catalog has no search field")
        field.tap()
        field.typeText(name)
    }
}

extension XCUIApplication {
    /// From the browser's first page, in the library or in a picker, checking
    /// that each tap pushes a page titled with what was tapped.
    func openMuscle(_ muscle: String, in area: String, region: String,
                    file: StaticString = #filePath, line: UInt = #line) {
        let areaRow = element(region)
        XCTAssertTrue(reveal(areaRow), "the exercise browser does not list \(area)", file: file, line: line)
        areaRow.tap()
        XCTAssertTrue(navigationBars[area].waitForExistence(timeout: 10),
                      "tapping \(area) did not push a page of its muscles", file: file, line: line)

        let muscleRow = element("muscle-\(muscle)")
        XCTAssertTrue(reveal(muscleRow), "\(area) does not list \(muscle)", file: file, line: line)
        muscleRow.tap()
        XCTAssertTrue(navigationBars[muscle].waitForExistence(timeout: 10),
                      "tapping \(muscle) did not push a page of its exercises", file: file, line: line)
    }

    /// The `index`th exercise on the picker's page: its row, the button that opens
    /// its page, and its name, which only that button's label gives without the
    /// equipment after it.
    func pickerExercise(_ index: Int, file: StaticString = #filePath,
                        line: UInt = #line) -> (row: XCUIElement, history: XCUIElement, name: String) {
        let prefix = "exercise-history-", spoken = "Details for "
        let button = buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix))
            .element(boundBy: index)
        XCTAssertTrue(button.waitForExistence(timeout: 5),
                      "the picker's page has no info button number \(index + 1)", file: file, line: line)
        let identifier = button.identifier, label = button.label
        XCTAssertTrue(label.hasPrefix(spoken), "an info button does not say whose it is: \(label)",
                      file: file, line: line)
        return (buttons["exercise-row-\(identifier.dropFirst(prefix.count))"], buttons[identifier],
                String(label.dropFirst(spoken.count)))
    }
}
