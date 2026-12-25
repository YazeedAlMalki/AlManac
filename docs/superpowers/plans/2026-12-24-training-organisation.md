# Training Organisation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Find any exercise by body area > muscle > exercise, with filters and sorting, in one browser shared by the library and every "choose exercise" screen; group the Training screen by purpose.

**Architecture:** A platform-free mapping and in-memory query index in `AlmanacCore` (1,085 rows needs no new SQL indexes), consumed by one SwiftUI browser. No migration, no change to stored data or exercise IDs.

**Tech Stack:** Swift, SwiftUI, SQLite (existing), Swift Testing, XCUITest.

**Spec:** Owner request (24 Dec 2026): "Add filters and sort by. Let users drill down into muscle groups, e.g. arms > biceps > preacher curl." Builds on `docs/brd-v1_6.md` §6.5 and `docs/features/training.md`. Read at master `479e64d`.

## Design

```
Training > Exercises
  [search]
  Recently done (up to 5)
  Chest 95 · Back 145 · Shoulders & neck 151 · Arms 169 · Legs 392 · Core 129 · Other 4
      Arms  >  Biceps 57 · Triceps 82 · Forearms 30
          Biceps  >  [Equipment] [Type] [Done before]      Sort: Name ▾
                     Preacher Curl            Machine
                     Cable Preacher Curl      Cable
                     ...
                     ── Also works biceps ──
                     (secondary-muscle exercises)
```

- Each level is its own pushed screen. No collapsible sections.
- Equipment changes from a forced screen level to a filter and a row subtitle.
- Secondary-muscle exercises stay listed (owner request, 2026-09-26), in their own section below primary ones.
- Visuals: existing `AlmanacPalette`, `AlmanacTypography`, `.almanacModuleSurface()`. Filters are a single horizontal row of menu chips; an active chip uses the accent and shows its value. Sort is a toolbar menu. The one distinctive element is the right-aligned monospaced count already used by the library rows.

## Global Constraints

- No schema migration; stored muscle and equipment values stay English. Translate only at display.
- No raw colour outside `DesignSystem.swift`.
- Every `localized("…")` key in AlmanacCore has an Arabic entry in `Localization/Resources/ar.lproj/Localizable.strings` (`LocalizationTableTests`). App strings go in `Native/Almanac/Localizable.xcstrings`. Arabic drafts need native review.
- Keep identifiers `exercise-library-link`, `exercise-catalog`, `exercise-row-<id>`, `exercise-history-<id>`, `muscle-<name>`, `log-this-exercise`.
- Keep a search field on the picker's first screen (`narrowCatalog(to:)` depends on it).
- Add no new files under `Native/` (the Xcode project lists files one by one). Put views in `ExerciseLibraryView.swift` and `ExercisePickerView.swift`.
- Out of scope: merging variants into one movement row, re-tagging coarse muscles, push/pull filter (329 of 1,085 have no value), favourites, Arabic exercise names, history filters, program day order.

## Review Focus

1. Filters that match nothing: show "No exercises match" and "Clear filters", never a blank list.
2. A missing or unknown muscle string: the exercise appears under Other, never disappears.
3. A template-planned bout with no actuals: does not count as "done".
4. Deleted bouts, sessions and exercises: not counted and not shown.
5. A selected filter with zero matches in the current muscle: its chip stays visible so it can be cleared.

## File Structure

| File | Responsibility |
|---|---|
| Create `Sources/AlmanacCore/Training/MuscleRegion.swift` | Muscle → body region |
| Create `Sources/AlmanacCore/Training/ExerciseUsageStore.swift` | Times and last date done |
| Create `Sources/AlmanacCore/Training/ExerciseIndex.swift` | Filter, sort, counts |
| Modify `Native/Almanac/ExerciseLibraryView.swift` | Region and muscle pages |
| Modify `Native/Almanac/ExercisePickerView.swift` | Shared exercise list, filter bar, picker root |
| Modify `TrainingModel.swift`, `LogBoutView.swift`, `TrainingTemplateView.swift`, `ProgramDayView.swift`, `TrainingDashboardView.swift` | Wiring |

---

### Task 1: Muscle regions

**Files:** Create `MuscleRegion.swift`; Test `Tests/AlmanacCoreTests/MuscleRegionTests.swift`; Modify `ar.lproj/Localizable.strings`.

**Interfaces — Produces:**
`public enum BodyRegion: String, CaseIterable, Sendable { case chest, back, shoulders, arms, legs, core, other }` with `static func of(_ muscle: String?) -> BodyRegion`, `var displayName: String`, and `public func muscleDisplayName(_ muscle: String) -> String`.

| Region | Stored muscles |
|---|---|
| chest | Chest |
| back | Lats, Upper Back, Traps, Lower Back, Back |
| shoulders ("Shoulders & neck") | Shoulders, Rear Delts, Neck |
| arms | Biceps, Triceps, Forearms |
| legs | Quads, Hamstrings, Glutes, Calves, Adductors, Abductors, Hips, Legs, Posterior Chain |
| core | Core |
| other | Mobility, Unassigned, nil, anything unknown |

- [ ] **Step 1: Write the failing tests**

```swift
@Test func armsHoldsBicepsTricepsForearms() {
    for m in ["Biceps", "Triceps", "Forearms"] { #expect(BodyRegion.of(m) == .arms) }
}
@Test func unknownAndMissingGoToOther() {
    #expect(BodyRegion.of(nil) == .other)
    #expect(BodyRegion.of("Something New") == .other)
}
@Test func everySeededMuscleHasADeliberateRegion() throws {
    // seed workout-guide, then the library, into TestDatabase
    for e in try store.all() where e.category != "Mobility" {
        #expect(BodyRegion.of(e.category) != .other, "\(e.name): \(e.category ?? "nil")")
    }
}
```

- [ ] **Step 2:** `swift test --filter MuscleRegion` — expect a compile failure.
- [ ] **Step 3:** Implement the enum from the table; add Arabic entries for region and muscle names.
- [ ] **Step 4:** `swift test --filter "MuscleRegion|LocalizationTable"` — PASS. An exercise flagged by test 3 has nil category: fix the test's exception list only after naming it to the owner.
- [ ] **Step 5:** `git commit -m "training: group muscles into body regions"`

### Task 2: Usage history

**Files:** Create `ExerciseUsageStore.swift`; Test `ExerciseUsageStoreTests.swift`.

**Interfaces — Produces:** `public struct ExerciseUsage: Sendable, Hashable { let sessionCount: Int; let lastDate: String }`; `ExerciseUsageStore(db:).usage() throws -> [Int64: ExerciseUsage]`.

- [ ] **Step 1: Failing tests** (log with `WorkoutSessionStore` and `WorkoutBoutStore`)
  - `countsDistinctSessions`: two bouts in one session plus one on a later date → `sessionCount == 2`, `lastDate` is the later date.
  - `plannedOnlyBoutIsNotDone`: a bout with prescribed values and every actual nil → no entry.
  - `deletedBoutIsNotCounted`: log then `delete(id:)` → no entry.
- [ ] **Step 2:** `swift test --filter ExerciseUsage` — FAIL.
- [ ] **Step 3:** One grouped query joining `workoutBout` to `workoutSession`; both `deletedAt IS NULL`; at least one of `actualSets/Reps/LoadKg/DurationSeconds/DistanceMeters/Rounds` not null.
- [ ] **Step 4:** Run again — PASS.
- [ ] **Step 5:** `git commit -m "training: per-exercise usage"`

### Task 3: Filter and sort index

**Files:** Create `ExerciseIndex.swift`; Modify `ExerciseCatalogStore.swift` (add `secondaryMuscles() throws -> [Int64: Set<String>]`); Test `ExerciseBrowseTests.swift`.

**Interfaces — Consumes:** `BodyRegion`, `ExerciseUsage`.
**Produces:**

```swift
public enum ExerciseSort: String, CaseIterable, Sendable { case name, recentlyDone, mostDone }
public struct ExerciseFilter: Sendable, Equatable {
    public var text = ""; public var equipment: Set<String> = []
    public var types: Set<String> = []; public var doneOnly = false
}
public struct ExerciseResults: Sendable { public let primary, secondary: [ExerciseCatalogEntry] }
public struct ExerciseIndex: Sendable {
    public init(exercises: [ExerciseCatalogEntry], secondary: [Int64: Set<String>], usage: [Int64: ExerciseUsage])
    public func results(muscle: String?, filter: ExerciseFilter, sort: ExerciseSort) -> ExerciseResults
    public func muscles(in region: BodyRegion) -> [(muscle: String, count: Int)]
    public func count(in region: BodyRegion) -> Int
    public func equipmentOptions(muscle: String?, keeping selected: Set<String>) -> [String]
    public func recent(limit: Int) -> [ExerciseCatalogEntry]
}
```

Counts are primary muscle only. Nil equipment is `"Unspecified"`. `muscle: nil` means all, with an empty `secondary`. Values inside one filter are OR; different filters are AND. Text is a case- and diacritic-insensitive match on the name, every word required, in any order.

- [ ] **Step 1: Failing tests**
  - `primaryAndSecondaryAreSeparate`: Close-Grip Bench (Triceps, secondary Chest) → in `secondary` for Chest, in `primary` for Triceps.
  - `wordsMatchInAnyOrder`: "curl preacher" finds "Preacher Curl".
  - `equipmentOrTypeAnd`: equipment {Cable, Barbell} with types {reps_load} returns only rows matching both filters.
  - `missingEquipmentIsSelectable`: filter {"Unspecified"} returns the nil row.
  - `recentSortsNeverDoneLastByName`: order is newest done, older done, then never done A–Z.
  - `mostDoneBreaksTiesByName`.
  - `selectedOptionWithNoMatchIsKept`: `equipmentOptions(muscle: "Biceps", keeping: ["Sled"])` contains "Sled".
  - `regionCountsSumToCatalogue`: sum of `count(in:)` over all regions equals the exercise count.
- [ ] **Step 2:** `swift test --filter ExerciseBrowse` — FAIL.
- [ ] **Step 3:** Implement in memory; no SQL per row.
- [ ] **Step 4:** `swift test` — all PASS, including `ExerciseMuscleGroupingTests`.
- [ ] **Step 5:** `git commit -m "training: exercise filter and sort index"`

### Task 4: Library drill-down

**Files:** Modify `ExerciseLibraryView.swift`, `ExercisePickerView.swift`, `TrainingModel.swift`, `Native/AlmanacUITests/OwnerRequestedFeaturesUITests.swift`, `Localizable.xcstrings`.

**Interfaces — Consumes:** `ExerciseIndex`.
**Produces:** `TrainingModel.exerciseIndex() throws -> ExerciseIndex`; `ExerciseListPage(index:muscle:onTap:onHistory:)` (filter chips, sort menu, two sections, empty state); `ExerciseBrowseRoot(index:onTap:onHistory:)` (search, recent, regions; typing shows a flat result list).

- [ ] **Step 1:** Change both library UI tests to the path `region-arms` → `muscle-Biceps` → first `exercise-row-` → `log-this-exercise`. Add `testLibraryFiltersCanEmptyAndClear`: turn on `filter-done` on a fresh database, expect "No exercises match", tap `clear-filters`, expect rows.
- [ ] **Step 2:** Run the three tests in Xcode or CI — FAIL.
- [ ] **Step 3:** Build the pages. Identifiers: `region-<rawValue>`, `filter-equipment`, `filter-type`, `filter-done`, `sort-menu`, `clear-filters`. Persist sort with `@AppStorage("exerciseSort")`; filters reset when the screen is left. A read failure shows `AlmanacProblemNote`, not an empty library.
- [ ] **Step 4:** Run the three tests — PASS. Check once in Arabic (RTL) and at the largest Dynamic Type size.
- [ ] **Step 5:** `git commit -m "training: region > muscle > exercise with filters and sort"`

### Task 5: Same browser in every picker

**Files:** Modify `ExercisePickerView.swift`, `LogBoutView.swift`, `TrainingTemplateView.swift`, `ProgramDayView.swift`.

**Interfaces — Produces:** `ExercisePickerView(model:onSelect:onClose:)`.

The picker is always a sheet with its own `NavigationStack`. A selection three levels deep calls `onSelect` then `onClose`, and the presenter closes the sheet. `dismiss()` alone would only go back one level. `LogBoutView`'s `NavigationLink` becomes a button that opens the sheet.

- [ ] **Step 1:** Add UI test `testPickingFromDrillDownReturnsToTheForm`: Log training → Choose an exercise → `region-arms` → `muscle-Biceps` → first row → the log form shows that exercise's name.
- [ ] **Step 2:** Run — FAIL.
- [ ] **Step 3:** Implement and update the three call sites.
- [ ] **Step 4:** Run the whole UI suite — PASS (search-based flows must still work).
- [ ] **Step 5:** `git commit -m "training: one exercise browser everywhere"`

### Task 6: Training screen grouped by purpose

**Files:** Modify `TrainingDashboardView.swift`, `Localizable.xcstrings`.

Order: **Today's Load**, **Today**, **Workouts** (Start workout, Start from a template, Templates), **Library** (Browse exercises, Training history). Remove the old "Grouped by muscle, then by how you train it" footer. Identifiers unchanged.

- [ ] **Step 1:** Add UI test `testTrainingHasWorkoutsAndLibrarySections`.
- [ ] **Step 2:** Run — FAIL.
- [ ] **Step 3:** Regroup the sections.
- [ ] **Step 4:** Run the whole UI suite — PASS.
- [ ] **Step 5:** `git commit -m "training: group the training screen"`
