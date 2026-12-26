# Training Follow-ups Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development. One implementer at a time, then a reviewer per task, then a whole-branch review. Steps use `- [ ]`.

**Goal:** Fix the six follow-ups and five older faults on `claude/training-organisation`.

**Architecture:** Rules go in `AlmanacCore`, where `swift test` covers them. `Native/Almanac` only wires them in. No migration, no change to stored data.

**Tech Stack:** Swift, SwiftUI, SQLite, Swift Testing, XCUITest.

**Spec:** the owner's list in chat, 2026-12-25 (6 follow-ups, 5 older faults). Background: `docs/superpowers/plans/2026-12-24-training-organisation.md`.

## Context

The training organisation work is finished and green (131/131 on GitHub and on the iMac, commit `35d339d`) but not merged. These are the gaps left over. They go on the same branch before it merges.

## Workspace

- The main folder holds unrelated work (`rescue/delete-confirmations-2026-11-21`), so don't switch it. Make a worktree:
  `git fetch origin && git worktree add /Users/imacseq/Documents/AlManac-training-organisation claude/training-organisation`
- Copy this plan to `docs/superpowers/plans/2026-12-25-training-follow-ups.md` there.
- `~/almanac-test` stays untouched.

## Global Constraints

- No schema migration. Stored English values stay; translate only at display.
- No new files under `Native/` (the Xcode project lists them one by one). New `Sources/AlmanacCore` and `Tests` files are fine.
- Every `localized("…")` key in Core has an Arabic entry; app strings go in `Localizable.xcstrings`.
- Keep existing accessibility identifiers.
- Don't push until the final step. A push starts a ~2 hour GitHub run, and a second push cancels it.
- UI tests: `xcodebuild test -project Native/Almanac.xcodeproj -scheme Almanac -destination "platform=iOS Simulator,name=almanac-test" -only-testing:AlmanacUITests/<Class>/<test> ONLY_ACTIVE_ARCH=YES CODE_SIGNING_ALLOWED=NO`. One simulator, one run at a time.

## Review Focus

1. A session with planned and done bouts of the same exercise: history shows only the done ones.
2. Type a duration, switch to a reps exercise, switch back, save: the duration is saved only for the duration exercise.
3. Log twice in a row from an exercise's page: both appear, and the graphs follow.
4. Cancel the form opened by "Log this exercise": nothing is logged, and `+` on Training later opens an empty form.
5. A muscle name that differs only by spaces between primary and secondary: it is one muscle, and the exercise is not listed twice.

---

### Task 1: Tidy names and order in the exercise index

**Files:** Modify `Sources/AlmanacCore/Training/ExerciseIndex.swift`, `Native/Almanac/ExercisePickerView.swift` (`ExerciseRowLabel.name(of:_:)`). Test `Tests/AlmanacCoreTests/ExerciseBrowseTests.swift`.

**Produces:** `public func tidied(_ stored: String?) -> String?` in `ExerciseIndex.swift`: trimmed of whitespace and newlines, nil when empty. It is the only trim rule; `ExerciseIndex.value(_:or:)` and the row label both call it.

- [ ] Write failing tests:
  - `secondaryMuscleNamesAreTrimmed`: secondary `[id: [" Biceps "]]` → the exercise is in `results(muscle: "Biceps").secondary`, and `muscles(in: .arms)` lists "Biceps" once.
  - `aSecondaryThatIsThePrimaryWithSpacesIsNotRepeated`: category "Biceps", secondary " Biceps" → `secondary` is empty.
  - `equipmentDifferingOnlyInCaseHasOneOrder`: equipment "cable" and "Cable", over 20 separately built indexes → `equipmentOptions` is always `["Cable", "cable"]`.
- [ ] `swift test --filter ExerciseBrowse` → FAIL.
- [ ] Implement. In `init`, tidy each secondary muscle before comparing and de-duplicate. In `equipmentOptions`, break a case-insensitive tie with `a < b`.
- [ ] `swift test --filter ExerciseBrowse` → PASS.
- [ ] Commit `training: one rule for tidying names, and a fixed equipment order`.

### Task 2: A planned exercise never done stays out of history (older fault 4)

**Files:** Modify `ExerciseProgressStore.swift`, `ExerciseUsageStore.swift`, `WorkloadComputer.swift`. Test `ExerciseProgressStoreTests.swift`.

**Produces:** `static let performedSQL: String` in `WorkloadComputer`, beside `wasPerformed`: the `COALESCE(b.actualSets, …, b.rpe) IS NOT NULL` condition now written inside `ExerciseUsageStore`. Both stores use it.

- [ ] Write failing tests: `historyExcludesAPlannedBoutNeverDone` (prescribed values only → empty); `historyKeepsABoutWithOnlyAnRPE` (→ one point).
- [ ] `swift test --filter ExerciseProgressStore` → first FAILS.
- [ ] Add the condition to `history(exerciseCatalogIds:)`.
- [ ] `swift test --filter "ExerciseProgress|ExerciseUsage"` → PASS (progression tests included).
- [ ] Commit `training: a plan never done is not history`.

### Task 3: Hidden fields are not saved (older fault 3)

**Files:** Create `Sources/AlmanacCore/Training/BoutActuals.swift`, `Tests/AlmanacCoreTests/BoutActualsTests.swift`. Modify `Native/Almanac/LogBoutView.swift` (`save()`).

**Produces:** `public struct BoutActuals: Equatable, Sendable` with `var sets, reps: Int?`, `loadKg, durationSeconds, distanceMeters: Double?`, `rounds: Int?`, and `func shown(for prescriptionType: String) -> BoutActuals`.

The fields to keep are those `detailFields(for:)` shows:

| Type | Kept |
|---|---|
| `reps_load` | sets, reps, loadKg |
| `reps_bodyweight` | sets, reps |
| `distance` | distanceMeters, sets |
| `duration`, `time_under_load`, `hold_stretch` | durationSeconds, sets |
| `work_in_time`, `rounds_for_time` | rounds |
| all others | none |

- [ ] Write a failing test, parameterized over every `PrescriptionKind`: fill all six fields, call `shown(for:)`, expect exactly the row above.
- [ ] `swift test --filter BoutActuals` → FAIL (does not compile).
- [ ] Implement. In `save()`, pass `sets` as the set picker's value for the two reps types and `repeatSets` otherwise, run through `shown(for:)`, and keep the `load > 0` rule.
- [ ] `swift test --filter BoutActuals` → PASS; the app builds.
- [ ] Commit `training: save only the fields the chosen exercise shows`.

### Task 4: "Log this exercise" works and the page follows (older faults 1 and 2)

**Cause:** the button only sets `pendingExercise` in `TrainingDashboardView`, and nothing opens the form. `ExerciseProgressView` reads history once, in `.task`.

**Files:** Modify `ExerciseLibraryView.swift`, `ExercisePickerView.swift`, `ExerciseProgressView.swift`, `ExerciseProgressGraphsView.swift`, `TrainingDashboardView.swift`. Test `Native/AlmanacUITests/OwnerRequestedFeaturesUITests.swift`.

**Produces:** `ExerciseRowAction.open` with no value; `ExerciseLibraryView(model:)`.

- [ ] Write failing test `testLogThisExerciseLogsAndThePageFollows`: delete today's "Barbell Seated Calf Raise" bouts, open Legs > Calves > that row, expect "No history yet", tap `log-this-exercise`, expect the "Log Training" bar naming that exercise, Save, expect "No history yet" to go. Then delete the bout. Reuse `openLibrary`, `openMuscle`, `deleteTodaysBouts`.
- [ ] Run it → FAIL at "Log Training".
- [ ] `ExerciseDetailPage` presents `LogBoutView(model:preselected:)` as its own sheet. Remove `onPick`, `onLog` and `pendingExercise`.
- [ ] `ExerciseProgressView`: make `model` `@ObservedObject`; reload on appear and on `model.todaysBouts` change. Pass `history` to `ExerciseProgressGraphsView` and reload there when it changes, keeping its mode and toggles.
- [ ] Run the new test, `testExerciseLibraryIsPagesInsidePages` and `testAHistoryInThePickerLeadsBackToTheChoice` → PASS.
- [ ] Commit `training: log an exercise from its own page`.

### Task 5: Arabic type names on the Training screen (older fault 5)

**Cause:** `boutDetailLabel` falls back to `readable(...)`, which is English only.

**Files:** Modify `AlmanacApp.swift`, `TrainingDashboardView.swift`, `LogBoutView.swift`. Test `ArabicUITests.swift`.

**Produces:** `func prescriptionTypeName(_ raw: String) -> String` beside `readable`: `PrescriptionKind(rawValue:)?.displayName ?? readable(raw)`. It replaces `LogBoutView.typeName` and the four fallbacks in `boutDetailLabel`.

- [ ] Write failing test `testAFoamRollingRowIsInArabic`: launch in Arabic, log "Calves-SMR" (type `release`) through Quick Log, expect its `today-bout-` row to contain "إرخاء" and not "Release"; delete the bout at start and end. Button labels come from `Localizable.xcstrings`.
- [ ] Run → FAIL.
- [ ] Implement.
- [ ] Run → PASS.
- [ ] Commit `training: exercise type names follow the app's language`.

### Task 6: VoiceOver line, and body-area picking in templates and programs

**Files:** Modify `ExerciseLibraryView.swift` (`LibraryRow`), `UIScrollSupport.swift`, `OwnerRequestedFeaturesUITests.swift`, `TrainingHistoryUITests.swift`, `TrainingProgramUITests.swift`.

**Produces:** `openMuscle(_:in:region:)` moved from a private helper into the `XCUIApplication` extension in `UIScrollSupport.swift`.

- [ ] **VoiceOver:** `LibraryRow`'s `accessibilityLabel` replaces the combined text, dropping `detail`. Add `.accessibilityValue(detail ?? "")`.
- [ ] No shipped muscle shows the line, so verify once by hand: temporarily show it on every muscle, inspect `muscle-Biceps` in the simulator, confirm the line is read, then revert. Don't commit the temporary change.
- [ ] Add `testATemplateExerciseIsPickedByBodyArea`: Templates > new > `template-add-exercise` > Arms > Biceps > first row → the item editor opens with that name; after saving, `template-item-<id>` exists. Cancel the template.
- [ ] Add `testAProgramDayExerciseIsPickedByBodyArea`: a new day > `add-pool-exercise` > Arms > Biceps > first row → `save-pool-item` → the day lists that name.
- [ ] Run both new tests and `testPickingFromDrillDownReturnsToTheForm` → PASS. These two cover existing behaviour, so they pass at once; a failure is a real fault to report.
- [ ] Commit `training: VoiceOver reads the muscle note; body-area picking is tested`.

### Task 7: Measure the re-read on the iPhone (not committed)

- [ ] After Tasks 1-6, temporarily time `TrainingModel.exerciseIndex()` and `print` the milliseconds.
- [ ] Owner runs the app on the iPhone from this Mac, opens the browser, goes into a muscle and back a few times, and reads the numbers in Xcode's console.
- [ ] Remove the timing. Under 100 ms: record the figure and leave it. 100 ms or more: propose caching as a separate change.

This step needs the owner and the phone. It does not block the push.

### Task 8: Verify and push

- [ ] Add a short follow-ups entry to `docs/implementation-status.md`; note in `CONTEXT.md` that history excludes plans never done.
- [ ] `swift test` → all pass.
- [ ] Whole-branch review of `35d339d..HEAD`.
- [ ] Check `origin/master` merges cleanly (`git merge-tree`). No merge.
- [ ] `git push origin claude/training-organisation`, once.
- [ ] Watch the GitHub run to the end: app build, Arabic text check, Core tests, all screen tests.

No pull request and no merge without the owner asking.
