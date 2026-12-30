import XCTest

/// The body figure on the Body circumferences screen. The picture itself is
/// not driven: everything it offers is in the list below it, which is the way
/// in for VoiceOver too, so the tests go that way.
final class BodyFigureUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() { continueAfterFailure = false }

    func testEveryPartIsReachableAndLoggingChangesTheSize() {
        open(seed: "waist:-90:104,waist:0:88,chest:0:102")
        XCTAssertTrue(app.reveal(app.staticTexts["This figure is an estimate, not an accurate picture of your body."]))
        XCTAssertTrue(app.reveal(app.descendants(matching: .any)["figure-picture"].firstMatch))
        for part in ["neck", "shoulders", "chest", "waist", "hips", "arm", "forearm", "thigh", "calf"] {
            XCTAssertTrue(app.reveal(row(part)), "\(part) is not in the list")
            XCTAssertEqual(row(part).label.contains("Estimated"), !["chest", "waist"].contains(part), row(part).label)
        }

        XCTAssertTrue(app.reveal(row("neck"), direction: .down))
        row("neck").tap()
        let field = app.textFields["figure-part-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("38.5")
        app.buttons["Save"].tap()

        XCTAssertTrue(app.waitUntil(timeout: 15) { self.row("neck").exists && self.row("neck").label.contains("38.5 cm") }, row("neck").label)
        XCTAssertTrue(row("neck").label.contains("Measured "), row("neck").label)
    }

    func testComparingTwoDatesShowsTheDifference() {
        open(seed: "waist:-90:104,waist:0:88,chest:0:102")
        turnOnCompare()
        XCTAssertTrue(app.reveal(app.sliders["figure-second-date"]))
        let outline = app.switches["figure-outline"]
        // Not scrolled to: it is right under the slider, and a full swipe goes past it.
        XCTAssertTrue(outline.waitForExistence(timeout: 5))
        XCTAssertEqual(outline.value as? String, "0", "the outline must start off")
        XCTAssertTrue(app.reveal(row("waist")))
        XCTAssertTrue(row("waist").label.contains("-16 cm"), row("waist").label)
        XCTAssertTrue(app.reveal(row("chest")))
        XCTAssertTrue(row("chest").label.contains("Not measured on both dates"), row("chest").label)
    }

    /// Sex "Other" is asked for a figure shape, and every measurement can be
    /// skipped: the figure is then all estimates.
    func testSetupWithOtherAndEverythingSkipped() {
        open(seed: "new")
        let begin = app.buttons["figure-set-up"]
        XCTAssertTrue(app.reveal(begin))
        begin.tap()
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 10))
        app.buttons["Done"].tap()
        let refusal = app.staticTexts["Choose which figure shape to use."]
        XCTAssertTrue(refusal.waitForExistence(timeout: 5), "setup finished without a figure shape")
        app.alerts.buttons.firstMatch.tap()

        pick("figure-setup-shape", "Female")
        type("figure-setup-height", "168")
        type("figure-setup-weight", "64")
        pick("figure-setup-type", "Average")
        // The form's own, not the one above the keyboard.
        app.navigationBars.buttons["Done"].tap()

        XCTAssertTrue(app.reveal(row("waist")), "no figure after setup")
        XCTAssertTrue(row("waist").label.contains("Estimated"), row("waist").label)
    }

    func testOnlyThreeRecentEntriesThenSeeAll() {
        open(seed: "waist:-3:91,waist:-2:90,waist:-1:89,waist:0:88")
        XCTAssertTrue(app.staticTexts["Waist: 89 cm"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["Waist: 91 cm"].exists)
        app.buttons["circumference-see-all"].tap()
        let oldest = app.staticTexts["Waist: 91 cm"]
        XCTAssertTrue(oldest.waitForExistence(timeout: 10))
        oldest.swipeLeft()
        app.buttons["Delete"].tap()
        XCTAssertTrue(app.confirmDeletion(), "the delete was not confirmed")
        XCTAssertTrue(app.waitUntil(timeout: 5) { !oldest.exists }, "the deleted reading is still listed")
    }

    /// With one date left there is nothing to compare, and no switch to turn it off.
    func testComparingEndsWhenOneDateIsLeft() {
        open(seed: "waist:-3:91,waist:0:88")
        turnOnCompare()
        XCTAssertTrue(app.sliders["figure-second-date"].waitForExistence(timeout: 10))
        let older = app.staticTexts["Waist: 91 cm"]
        XCTAssertTrue(app.reveal(older, direction: .down))
        older.swipeLeft()
        app.buttons["Delete"].tap()
        XCTAssertTrue(app.confirmDeletion(), "the delete was not confirmed")
        XCTAssertTrue(app.waitUntil(timeout: 5) { !older.exists })
        for _ in 0..<6 where !row("waist").exists { app.swipeUp() }
        XCTAssertTrue(row("waist").exists)
        XCTAssertFalse(row("waist").label.contains("0 cm"), row("waist").label)
    }

    /// In Arabic the words are Arabic and a row runs right to left: the name on
    /// the right, the size on the left.
    func testTheFigureInArabic() {
        open(seed: "waist:0:88", language: "ar", locale: "ar_SA")
        XCTAssertTrue(app.reveal(app.staticTexts["هذا المجسّم تقديري، وليس صورة دقيقة لجسمك."]))
        XCTAssertTrue(app.reveal(row("waist")))
        XCTAssertTrue(row("waist").label.contains("الخصر"), row("waist").label)
        // Three rows below the waist: a short swipe leaves it off the screen.
        XCTAssertTrue(app.reveal(row("neck")))
        XCTAssertTrue(row("neck").label.contains("تقديري"), row("neck").label)
    }

    // MARK: Helpers

    private func row(_ part: String) -> XCUIElement { app.buttons["figure-part-\(part)"] }

    private func turnOnCompare() {
        let compare = app.switches["figure-compare"]
        XCTAssertTrue(app.reveal(compare))
        XCTAssertEqual(compare.value as? String, "0", "comparing must start off")
        compare.tapSwitchControl()
        XCTAssertTrue(app.waitUntil(timeout: 5) { compare.value as? String == "1" }, "the switch did not turn on")
    }

    private func open(seed: String, language: String = "en", locale: String = "en_US") {
        app.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", locale, "-AlmanacSeedFigure", seed]
        app.launch()
        XCTAssertTrue(app.buttons["tab-settings"].waitForExistence(timeout: 30))
        if language == "ar" {
            app.openProfileRow("محيطات الجسم", profile: "الملف الشخصي")
        } else {
            app.openProfileRow("Body circumferences")
        }
        XCTAssertTrue(app.buttons["circumference-points"].waitForExistence(timeout: 10))
    }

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

    private func type(_ field: String, _ text: String) {
        XCTAssertTrue(app.reveal(app.textFields[field]))
        app.textFields[field].tap()
        app.textFields[field].typeText(text)
    }
}
