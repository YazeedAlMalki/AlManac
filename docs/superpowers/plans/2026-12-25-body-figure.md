# Body Figure Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. **Stop at the gate after Task 4.** Part 2 needs the owner's separate go-ahead.

**Goal:** A grey, headless shop-dummy figure in Almanac that mirrors the user's measurements and shows change between dates.

**Architecture:** The body is drawn in code: rings stacked along the torso and limbs, each scaled so a tape around it reads the wanted centimetres. That code is plain Swift in `AlmanacCore`, where `swift test` covers it. RealityKit only displays it. Part 1 shows it in a small separate app, so Almanac and its data on the phone are not touched.

**Tech Stack:** Swift, SwiftUI, RealityKit (`ARView`, `.nonAR`), Swift Testing, XCUITest, SQLite.

**Spec:** `docs/superpowers/specs/2026-12-25-body-figure-design.md` (approved; do not reopen).

## In plain words

| Stage | What happens | Who |
|---|---|---|
| Part 1, Tasks 1–3 | Build the test body and tune it on the iMac | Claude |
| Part 1, Task 4 | Put it on the iPhone | Claude, with the phone plugged in and unlocked by the owner |
| **Gate** | Judge it: yes, almost, or no | **Owner** |
| Part 2, Tasks 5–13 | The real feature, only after a yes and a second go-ahead | Claude |

## Global Constraints

- Swift / SwiftUI, iOS 17.0, on-device only, additive migrations. Next free migration: **072** (checked on every branch, 2026-12-25).
- Branch `worktree-body-figure`, from `origin/master` `eec8b68`, in `.claude/worktrees/body-figure`. Do not touch the main folder or the other worktrees.
- Label, exact: "This figure is an estimate, not an accurate picture of your body."
- An estimate is never shown as a measurement, and no change is shown that the user did not have.
- Files in `Sources/AlmanacCore` also compile on Linux: no `simd`, UIKit or RealityKit imports there.
- `Native/Almanac.xcodeproj` lists files one by one (confirmed): a new app file needs a `PBXFileReference`, a `PBXBuildFile`, a group entry and a Sources entry.
- Every user-facing string has an Arabic entry (`Localizable.xcstrings`, or Core's `ar.lproj` for `localized(…)`). The throwaway app is exempt.
- Never commit the Apple team ID or anyone's measurements. Do not push or open a PR unless the owner asks.

## Review Focus

1. Only the waist changes: the chest and hips must not move at all. (Task 1)
2. A part is estimated on one date and measured on the other: say it was not measured on both dates, and show no cm difference. (Task 7)
3. One mistyped body fat reading pulls a 3-reading average past 5 points: ask for another reading, not a new body type. (Task 9)
4. Profile sex is unset, "Other" or "Prefer not to say": ask which figure shape to use, and leave the profile alone. (Task 12)
5. No weight on or before the chosen date: use the earliest weight there is, and keep the part marked as estimated. (Task 7)

---

# Part 1: the waist and chest test

The test answers one question: **does a body drawn in code look believable when the waist and chest change?** Everything else stays fixed at made-up, average-looking male values chosen by Claude, not taken from any source: height 175, neck 38, shoulders 116, hips 99, arm 33, forearm 28, thigh 57, calf 38 (cm).

Not in the test: female shape, body types, your real data, dates, Arabic, saving.

### Task 1: The body shape, with exact centimetres

**Files:** Create `Sources/AlmanacCore/BodyFigure/FigureShape.swift`, `FigureMesh.swift`, `FigureMeshBuilder.swift`. Test `Tests/AlmanacCoreTests/FigureMeshTests.swift`.

**Interfaces, produces:**

```swift
public enum FigurePart: String, CaseIterable, Sendable {
    case neck, shoulders, chest, waist, hips, arm, forearm, thigh, calf
}
public struct FigureShape: Sendable, Equatable {
    public var heightCm: Double
    public var circumferencesCm: [FigurePart: Double]
    public static func testBody(waistCm: Double, chestCm: Double) -> FigureShape
}
public struct FigureMesh: Sendable, Equatable {      // metres, y up, floor at 0, front is +z
    public var positions: [SIMD3<Float>]
    public var normals: [SIMD3<Float>]
    public var triangles: [UInt32]
    public func tapeCm(at part: FigurePart) -> Double?   // around the drawn points, bridging hollows as a tape does
    public func ringTapesCm(from: FigurePart, to: FigurePart) -> [Double]
}
public enum FigureMeshBuilder {
    public static func torso(_ shape: FigureShape) -> FigureMesh     // neck to crotch, one surface
    public static func limbs(_ shape: FigureShape) -> [FigureMesh]   // 2 arms, 2 legs
}
```

Decisions:
- 64 points per ring. Each ring is a rounded oval that never curves inwards, scaled by `wanted ÷ measured`, so its size is exact.
- Between measured rings, sizes follow a **monotone** cubic curve. An ordinary smooth curve can overshoot and draw a bulge nobody measured.
- Limbs are separate pieces that tuck into the torso with a visible joint, as on a real shop dummy. This keeps every ring exact, and later lets each part be tapped and shaded on its own.
- The shoulder ring already includes the tops of the arms, because the tape goes around them. The arms start inside it.
- Starting ring heights, as a share of body height: neck .85, shoulders .81, chest .72, waist .61, hips .52, crotch .47. Starting depth ÷ width: neck 1.0, shoulders .45, chest .70, waist .76, hips .72. Task 3 may tune these.

- [ ] **Step 1: Write the failing tests**

```swift
@Test(arguments: [(65.0, 130.0), (90, 100), (125, 80)])
func theDrawnWaistAndChestMeasureWhatWasAsked(waist: Double, chest: Double) throws {
    let torso = FigureMeshBuilder.torso(.testBody(waistCm: waist, chestCm: chest))
    #expect(abs(try #require(torso.tapeCm(at: .waist)) - waist) < 0.1)
    #expect(abs(try #require(torso.tapeCm(at: .chest)) - chest) < 0.1)
}
```

  - `changingTheWaistLeavesTheChestAndHipsAlone`: waist 90 → 80; `tapeCm` for neck, shoulders, chest and hips is `==` before and after.
  - `noBulgeBetweenMeasuredRings`: for shoulders–chest, chest–waist and waist–hips, every value in `ringTapesCm` lies between the two ends, ±0.1.
  - `theSurfaceIsClosed`: in the torso and each limb, every edge belongs to exactly two triangles.
  - `everyNormalIsUsable`: all finite, length 1 ± 0.001, pointing outwards at the four sides of the waist ring.

- [ ] **Step 2:** `swift test --filter FigureMesh` → FAIL (does not compile).
- [ ] **Step 3:** Implement the interfaces above.
- [ ] **Step 4:** `swift test --filter FigureMesh` → PASS.
- [ ] **Step 5:** Commit `body figure: a drawn body whose rings measure exactly`.

### Task 2: The throwaway test app

**Files:** Create `Native/BodyFigureTest/BodyFigureTest.xcodeproj`, `BodyFigureTestApp.swift`, `FigureTestView.swift`, `FigureSceneView.swift`. The project also compiles `Sources/AlmanacCore/BodyFigure` by reference, not the rest of `AlmanacCore`.

**Consumes:** Task 1's types. **Produces:** app "Figure Test", bundle ID `com.almanac.personal.figuretest`, iOS 17.0, no permissions, no network, nothing saved.

RealityKit is the choice because Apple has put SceneKit in maintenance and points new work to RealityKit. `RealityView` needs iOS 18, so iOS 17 uses `ARView(frame:cameraMode:automaticallyConfigureSession:)` with `.nonAR`, which does not use the camera.

- [ ] **Step 1:** Show a plain grey box. Build and run on the "iPhone 17 Pro" simulator, take a screenshot. Expected: the box is visible. If this Intel iMac's simulator cannot draw RealityKit, say so and use the iPhone for all visual checks from here on.
- [ ] **Step 2:** Replace the box with the body: matte grey, one soft key light and one fill, on the app's canvas colours (`FCFCFA` light, `0B0B0C` dark). Drag sideways turns it; the view fits the whole figure.
- [ ] **Step 3:** Add the controls:
  - Waist slider 65–125 and Chest slider 80–130, 0.5 cm steps, value shown.
  - **Before | Now** switch, each side keeping its own waist and chest. Start: Before 96 / 102, Now 90 / 100. A line shows the difference, e.g. "Waist −6.0 cm · Chest −2.0 cm".
  - **Front · Side · Back** buttons.
  - The label from Global Constraints.
  - Small print: median time of the last 30 redraws, in ms.
- [ ] **Step 4:** Redraw only the torso while a slider moves, since only the torso changes.
- [ ] **Step 5:** Read `-waist`, `-chest` and `-angle` launch arguments, so screenshots are repeatable.
- [ ] **Step 6:** Check: both sliders, the switch and the three buttons work in light and dark, with no crash at either end of the sliders. Commit `body figure: throwaway test app`.

### Task 3: Tune the look on the iMac

**Files:** Modify `FigureMeshBuilder.swift` (ring heights, ovals, joints) and `FigureSceneView.swift` (light only).

- [ ] **Step 1:** Capture nine screenshots with the launch arguments: front, side and back, each at waist/chest 90/100, 75/100 and 115/105.
- [ ] **Step 2:** Check each one: reads as a person-shaped dummy; no dents, ridges or gaps; joints look deliberate; side view has a natural back and front, not a tube; the three waists are clearly different.
- [ ] **Step 3:** Fix what fails and repeat, **three rounds at most**. Then stop and report what still looks wrong.
- [ ] **Step 4:** `swift test --filter FigureMesh` → PASS (the centimetres are still exact). Commit `body figure: tuned test shape`.
- [ ] **Step 5:** Send the owner the screenshots. If they are clearly wrong already, he can say so without plugging in the phone.

### Task 4: On the iPhone

- [ ] **Step 1 (owner):** Plug the iPhone into the iMac, unlock it, and keep it unlocked. Tap Trust if asked.
- [ ] **Step 2 (Claude):** Build Release for the phone with `-allowProvisioningUpdates` and the team passed on the command line, then install and open it with `xcrun devicectl`. This registers one more free app ID with the Apple account already in Xcode.
- [ ] **Step 3 (owner, only if iOS refuses to open it):** Settings → General → VPN & Device Management → trust the developer.
- [ ] **Step 4 (Claude):** Confirm that it opens. Almanac itself is not installed, updated or changed.

The iMac uses a free Apple account, so the test app stops opening after 7 days. Reinstalling fixes that.

## Gate: the owner judges

Try your own waist and chest numbers, and turn the figure around. The rest of the body stays average, so judge the shape and the change, not whether it looks like you.

1. Does it look like a proper shop dummy from the front, side and back?
2. When the waist or chest changes, does the change look natural?
3. Set Before and Now 3 cm apart at the waist. Can you see the difference?
4. Is turning it smooth? Is the small-print time under 8 ms?

| Answer | Next |
|---|---|
| Yes | Claude updates Part 2 with what the test taught, and asks for the go-ahead |
| Almost | The owner says what looks off; one more tuning round, then judge again |
| No | Stop and discuss approach A, the MakeHuman backup |

If only question 3 fails, that is not a no: the outline of the older body (Task 11) exists for small changes, and would be tried first.

---

# Gate result, 2026-12-26

First look, drawn in code: **almost**. Turning was smooth, but the changes looked unnatural and the figure did not look athletic. The owner chose approach A, the MakeHuman backup, and asked for minus and plus buttons instead of sliders. Second look, MakeHuman: **yes, build it into Almanac**.

What this changes, and overrides below and in Part 1:
- The body is MakeHuman's (CC0 shape files only, none of its AGPL code). `bake_body.py` turns them into one small file; `FigureBody` moves the skin until every tape reads the wanted size.
- A size the body cannot take is refused, never drawn wrong. The athletic body looks pinched with a chest under 94 cm and fails under about 86, so smaller bodies need their own starting shape.
- Numbers are changed with minus and plus buttons, not sliders. The date slider in the design stays.

# Part 2: the real feature (go-ahead given 2026-12-26)

Tasks 5–9 do not depend on how the figure is drawn. Tasks 10–13 do, and are re-read after the gate. Every task is test-first: write the named tests, see them fail, implement, see them pass, commit.

### Task 5: Shoulders and forearm become built-in points

**Files:** Create `Persistence/Migration072.swift`. Modify `Migrations.swift`, `BodyMeasurementStore.swift`, `BodyCircumferenceView.swift`, `SettingsView.swift`, and delete `FigurePart` in favour of `BodyMeasurementType`. Test `Migration072Tests.swift`, `BodyMeasurementTests.swift`; add 72 to the version lists in `BodyMeasurementTests.swift:24` and `SavedShiftPatternStoreTests.swift:86`.

The existing table refuses new point names, and SQLite cannot widen that rule without rebuilding the table. To stay additive, 072 adds:
- `body_measurement_added`: the same columns for `shoulders` and `forearm` only, manual only, sides on forearm only. Its ids start above 2^40, so an id says which table it is in. `BodyMeasurementStore` reads both and keeps its public interface.
- `body_type_choice` (`chosen_at`, `logical_day`, `body_type`, `baseline_body_fat_pct` nullable).
- `body_figure_settings` (one row: `figure_sex` male/female or null, `show_sides` default 0, `setup_completed_at`).

It also moves readings from custom points named "forearm" or "shoulders" (cm, any letter case) into the built-in point, keeping date, day, value and note, then removes the empty custom point.

**Produces:** `BodyMeasurementType.shoulders`, `.forearm` (`supportsSides` true for forearm; typo guards 70–200 and 15–50 cm), and `BodyMeasurementType.title`, localized. Today these names appear in English even in Arabic.

- [ ] Tests: `customForearmReadingsMove` (3 readings → 3 built-in, custom point gone); `aForearmInInchesIsLeftAlone`; `otherCustomPointsAreUntouched`; `existingRowsAreUnchanged` (71 → 72); `editAndDeleteReachTheRightTable`; `forearmFollowsTheSidesSwitch`.
- [ ] The Settings switch becomes "Track left/right arms, forearms and thighs"; update its three uses in `BodyCircumferenceUITests`.

### Task 6: Logging from the figure

**Produces:** `BodyMeasurementStore.logFromFigure(_ draft: BodyMeasurementDraft, allowUnusualValue: Bool = false) throws -> Int64`. The existing Log form keeps adding rows as it does now.

- [ ] Tests: `sameLogicalDayCorrects` (23:00, then 03:30 next morning → one row, marked edited); `afterFourInTheMorningIsANewReading` (04:30 → two rows); `leftDoesNotCorrectRight`; `anAppleHealthWaistIsNeverOverwritten` (manual row added, Health row unchanged).

### Task 7: The body on a date

**Files:** Create `BodyFigure/FigureHistory.swift`. Test `FigureHistoryTests.swift`.

**Consumes:** `FigureEstimator` (Task 8) through a closure, so this task does not wait for it.
**Produces:** `FigureHistory(db:timeModel:estimate:)` with `days() -> [LogicalDay]` (days with a built-in reading, plus today), `body(on: LogicalDay, showSides: Bool) -> FigureReadings`, and `differences(from:to:showSides:) -> [FigureDifference]`. Each `FigureReadings` value is `.measured(cm, day)`, `.lastKnown(cm, day)` or `.estimated(cm)`. A difference is `.cm(Double)` or `.notMeasuredOnBothDates`.

Rules: newest reading on or before the day wins. Per side, that is the newest among that side's and unsided readings; with one side only, both use it. Symmetrical is the average of the two.

- [ ] Tests: `lastKnownKeepsItsDate`; `beforeTheFirstReadingItIsEstimatedWithThatDaysWeight`; `noEarlierWeightUsesTheEarliest` (still `.estimated`); `oneSideFillsBoth`; `symmetricalIsTheAverage` (left 34, right 36 → 35); `anEstimateNeverGivesACmDifference`.

### Task 8: Estimates for skipped parts

- [ ] **First, the terms.** Read the ANSUR II download page and record what it allows in `docs/features/body-figure.md`. The survey report is marked for unlimited public release, but no licence for the data files was found on 2026-12-25. If the terms stay unclear, stop and ask the owner before shipping numbers derived from it.
- [ ] Create `tools/body-figure/fit_ansur.py`: per sex and part, fit `cm = a + b·height + c·weight` and the leftover spread. Commit the coefficients, not the survey data.

**Produces:** `FigureEstimator.estimate(_ part:, sex: BiologicalSex, heightCm:, weightKg:, bodyType: BodyType) -> Double?`, limited to the part's typo-guard range. Body type shifts the estimate by this many spreads (Claude's starting values, for the owner to see on the figure):

| | Waist | Hips, thigh | Chest, shoulders | Arm, forearm, calf | Neck |
|---|---|---|---|---|---|
| Lean | −0.7 | −0.3 | 0 | 0 | −0.2 |
| Average | 0 | 0 | 0 | 0 | 0 |
| Muscular | −0.7 | 0 | +0.8 | +1.0 | +0.6 |
| Skinny fat | +0.7 | 0 | −0.6 | −0.8 | −0.3 |
| Higher body fat | +0.8 | +0.4 | 0 | −0.2 | +0.2 |
| Much higher body fat | +1.5 | +0.8 | +0.3 | 0 | +0.5 |

- [ ] Tests: `averageMatchesTheFit` (one worked example per sex); `heavierIsNeverThinner`; `muscularHasASmallerWaistAndLargerArmsThanAverage`; `extremeInputsStayInRange`; `missingInputsGiveNil`.

### Task 9: Body type, and when to ask about it

**Files:** Create `BodyFigure/BodyType.swift`, `BodyTypeStore.swift`, `BodyTypeCheck.swift`, with tests.

**Produces:** `BodyType` (`lean, average, muscular, skinnyFat, higherBodyFat, muchHigherBodyFat`); `BodyTypeStore.choose(_:at:)`, `.keepCurrent(at:)`, `.type(on:)`; `BodyTypeCheck.evaluate(now:) -> .nothing | .askForAnotherReading | .askForNewType`.

Rules: the baseline is body fat when the type was last chosen or kept (28-day average if there is one, else the latest reading, else the first later reading). `.askForNewType` needs either 3+ readings within 28 days averaging 5.0+ points from the baseline, or a dramatic reading (5.0+ points) confirmed by the next one. If a single reading is what pushes the average over, it is `.askForAnotherReading`. Nothing here changes the type; only `choose` does.

- [ ] Tests: `threeReadingsFivePointsAwayAsk`; `fourPointNineDoesNot`; `oneDramaticReadingAsksForAnother`; `aConfirmedDramaticReadingAsks`; `oneTypoInThreeDoesNotAskForANewType` (baseline 20; 20, 20, 40); `keepMyTypeComparesFromTheNewValue`; `bodyFatAloneNeverChangesTheType`.

### Task 10: The full figure

**Files:** Modify `Native/BodyFigureTest/Tools/bake_body.py` (move it to `tools/body-figure/`), `FigureBody.swift` (all nine parts, a value per side). Test `FigureMeshTests.swift`.

- [ ] Bake one starting shape per sex and body type from MakeHuman's muscle and weight shapes, each with its own moves and tapes for all nine parts. A smaller frame covers chests under 94 cm.
- [ ] Limb tapes are level cuts across the limb, not the floor, so an arm or leg reads as a tape held square to it.
- [ ] Tests: exactness for all nine parts, both sexes, left and right different; `shouldersMeasureAroundTheArms`; `limbsDoNotPassThroughEachOther` at the largest sizes; `everyBodyTypeCoversTheSizesItIsEstimatedAt`; a size that cannot be drawn is refused and the screen says so.
- [ ] Send the owner pictures of both sexes and all six body types before Task 11 uses them.

### Task 11: The figure on the Body circumferences screen

**Files:** Create `Native/Almanac/BodyFigureView.swift`, `BodyFigureSceneView.swift`, `BodyFigurePartSheet.swift`, `AllCircumferencesView.swift` (all added to the Xcode project). Modify `BodyCircumferenceView.swift`. Test `Native/AlmanacUITests/BodyFigureUITests.swift`.

- [ ] Recent entries: last 3, then "See all" with today's edit and delete.
- [ ] Below them: the label, the figure, the date slider, "Compare two dates", "Show outline of the older body" (off), "Show real left and right" (off). The outline is always the earlier date, whichever was picked first.
- [ ] Estimated parts are lighter grey, and say "Estimated" in words too.
- [ ] Under the figure, a list of every part with value, date and difference. Tapping a row or the part on the figure opens the same sheet, which logs through `logFromFigure`. This list is how VoiceOver and anyone who cannot tap the figure reaches every part.
- [ ] UI tests: log from the list, see the value and date change; compare two dates; reach all nine parts without touching the figure; the existing circumference tests still pass.

### Task 12: Setup and reminders

- [ ] Setup, shown before the first figure: ask for height and weight only if missing (saved to the profile and body records); then body type; then each measurement, all skippable. If the profile's sex is not male or female (unset, "Other" or "Prefer not to say"), also ask "Which figure shape should we use?", male or female, and save it in `body_figure_settings` only.
- [ ] Show Task 9's questions on this screen. Copy for the second reading: "That's quite a change. Want to check it with another reading in a day or two?"
- [ ] `NotificationType.circumference`: on by default, can be switched off with the other reminders, three calendar months after the last built-in circumference reading, repeating only after a new reading. No reading yet, no reminder. Update the suppression matrix, planner, rule defaults and `NotificationSettingsView`.
- [ ] Tests: `theReminderIsThreeMonthsAfterTheLastReading`; `aNewReadingMovesIt`; `noReadingNoReminder`; UI tests for setup with everything skipped and with sex "Other".

### Task 13: Finish

- [ ] Arabic for every new string; the screen in Arabic, right to left, and at the largest text size.
- [ ] `CONTEXT.md`: Body figure, Body type, Estimated part, What if (definitions from the design; What if is marked as not in version 1). `docs/features/body-figure.md` and the status entry. Credit MakeHuman (CC0) and, if used, ANSUR II on the attributions page.
- [ ] Delete `Native/BodyFigureTest/`.
- [ ] Full `swift test`, app build with the untranslated-strings check, full UI tests. Then on the iPhone: smooth turning, and one real logged change seen on the figure.
