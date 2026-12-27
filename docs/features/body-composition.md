# Body Composition & Wellness — Slice 7 design, v1

**Status:** built 2026-09-16 (migration 018, TDD; timezone context added by
migrations 037–038). All five stores/bridges in §5/§6 exist and are green:
`BodyCompositionMeasurementStore` + `BodyCompositionMeasurementHealthBridge`,
`CustomMeasurementStore`, `SupplementPlanStore` + `SupplementLogStore`,
`ContextEventStore` — 23 tests across 6 suites. Schema is transcribed from
`../../../almanac-tech-spec-v1.0.md` (the recovered, authoritative Technical
Spec — see `docs/architecture/spec-reconciliation.md`), narrowed to what Slice
2 didn't already build and what the owner didn't defer, plus a `deletedAt`
column beyond the spec's literal text (§3). A first SwiftUI Measurements page
now exists under More; full CRUD, supplement/context screens and notification
wiring remain future work. Progress photos are **removed**, not future work
(owner, 2026-12-27): the body figure is the alternative (`body-figure.md`).

The native app now has a first Measurements surface under More: it lists recent
body-composition and custom measurements and accepts manual values.

### Slice 7 toward done (2026-10-15)

| Item | State |
|---|---|
| Body measurements: manual entry, correct and delete a row, a year's history and chart per metric | **Built.** `BodyCompositionMeasurementStore.correct` / `.delete` (manual rows only), `BodyMetricHistoryView` from Body composition → History |
| Weight lives only in `body_composition_measurement` (§3) | **Confirmed.** `VitalsRecordHealthBridge.metricMap` has no `bodyMass`; pinned by `VitalsRecordHealthBridgeTests.bodyMassIsNotAVital` |
| Owner-definable circumference points, charted | **Built.** `CircumferencePointCatalog`, Migration 056. Body circumferences → Points and charts: hide any of the seven built-ins, add your own (cm), each point opens a year's chart, a line per side |
| Supplements: plan, daily adherence, reminders | **Built.** The plan editor now sets a reminder time; it reaches `NotificationPlanner` (pinned by four new planner tests); saving or discontinuing a plan re-plans notifications. Delivery on a device is **UNRUN** |
| Context tags: history and editing | **Confirmed built** (2026-09-27, `BodyCompositionWellnessUITests`). **Their use as correlation confounders (BRD §6.8) belongs to Slice 10, Insights**, and is not part of this slice |
| Labs: remaining analytes | **Seeded**, each cited — `laboratory-catalog-coverage.md` 0.4 |
| Lab unit conversion and re-test suggestion | **Built in core**, not on a screen — `laboratory.md` §8a–8b |
| Progress photos (gate G3) | **Removed 2026-12-27** (owner): never to be added. The body figure is the alternative (`body-figure.md`). It was "still later" on 2026-10-16 and deferred on 2026-09-16; nothing was ever built |
| Lab import-job failure row (gate G4) | **Closed 2026-10-16: yes, keep a record** (owner). Built in `d21d9a9`; not changed |
| Verified LOINC codes (gate G5) | **Closed 2026-10-16: yes** (owner). 163 verified codes seeded; see `docs/features/laboratory-catalog-coverage.md` |
| The two failing UI tests | **Pass** on a wiped simulator (2026-10-15). The discontinue test had found a real bug — the only plan, once discontinued, was hidden behind the empty state — fixed in `SupplementView` |

Decisions taken without the owner are in `CONTEXT.md`, "Body and wellness
(2026-10-15)".

**Correcting and deleting.** Only a reading the person typed. A correction keeps
the metric, the instant and the source, and changes the value and conditions; a
copy already sent to Health is not changed. A deletion sets `deletedAt` (every
read already filters on it) and clears `pendingHealthKitWrite`, so a reading
deleted before it was sent is never sent.

**Circumference points.** The seven built-ins stay because they carry what a
free-text point does not: sides for arm and thigh, the waist's Health sync, and
a typo guard. "Replacing the fixed seven" was read as "the list is no longer
fixed": any built-in can be hidden, and owner points are added beside them.
Hiding keeps the readings. Moving the seven into
`custom_measurement_definition` would be a data migration with a decision about
existing sided rows, and is logged as the way to overrule this.

### Supplements and context tags, built (2026-09-27)

The two surfaces Slice 7 called "not built" and that had complete, tested stores
with **zero** app call sites are now reachable from Modules → Track.

- **`SupplementView`** — today's adherence is the one prominent card (doctrine
  rule 2: the screen is about one question, and it is answered first), the plan
  list is ruled beneath it, and 14 days of history below that. Tapping a plan's
  row in the card logs it; tapping it again removes the entry, so a mis-tap
  undoes itself without a confirm dialog.
- **A discontinued plan stays on the screen.** `deactivate` is this store's
  substitute for deletion because `supplement_log` keeps pointing at a real
  plan — so a list of active plans only would show a discontinued supplement as
  though it had never existed while its history sat in the database
  unreferenced. Hence `allPlans()`, active first.
- **The adherence headline does not average a fact into a guess.** "1 of 2
  taken" needs a frequency that states a count; a `custom` frequency's schedule
  lives in the plan's own notes, which a screen cannot parse. A list containing
  both reports no number and says "1 logged today" instead of dividing by a
  denominator it invented.
- **`ContextTagsView`** — day navigation, the ten known tags as a two-column
  grid, notes, and 30 days of history. **No prominent card**: nothing on this
  screen is a measurement, so the accent is not available and a filled panel
  would spend the emphasis on decoration.
- **A day is edited, not appended to.** `context_event.date` has no unique
  index, so `log` can put a second row on a day and `event(for:)` returns only
  the first. Saving therefore updates the day's row when there is one and
  inserts when there is not. **The store's tolerance of two rows for one day
  remains an open question** — the range query returns both, the single-day
  read returns one, and a unique index would be a migration plus a decision
  about what to do with a day that already has two.
- **The save control is keyed to "differs from what is stored", not to "has
  something to write".** Those are different conditions, and conflating them
  costs the user the ability to *clear* a day: a day that had `illness` on it
  has something to write the moment the tag is removed, and an emptiness-style
  guard would disable the only control that could record that.

**Store gaps closed to get here** (all were behind §5's own "plan CRUD"
description): `SupplementPlanStore.allPlans` and `.update` — the latter
deliberately does *not* touch `isActive` or the reminder, which have their own
single-purpose methods, so an edit form can never silently clear a reminder by
omitting it; `SupplementLogStore.setTaken`, `.delete` and an all-plans
`entries(from:to:)`; `ContextEventStore.events(from:to:)` and `.updateNotes`.

**Still not done (as of 2026-09-27; see the 2026-10-15 table above for what
changed since):** editing or deleting a body-composition measurement row
anywhere, progress photos (then deferred; removed 2026-12-27), historical exploration
and charting for any body metric, and supplement reminders.

### Tests

`SupplementStoreTests` and `ContextEventStoreTests` grew to 24 tests covering
the new methods, including that `update` leaves the reminder and the active flag
alone. `BodyCompositionWellnessUITests` adds 6 UI tests: the two screens open
from Modules, the empty states and the adherence headline cannot both be true
or both be false, a plan can be created and logged as taken, a discontinued plan
stays visible and marked, all ten tags are reachable, and setting *and clearing*
a day's tag both persist.

**That UI suite is written against an accumulating database.** The tests share
one installed app, so a row written by one is still there for the next, and a
test written against "nothing logged yet" fails on the second run — three of
these were rewritten after exactly that. Each test drives the app to the state
it needs first, and assertions that would depend on scroll position are phrased
against the prominent card, which is always rendered. **Wiping the app's data
container between runs is a prerequisite, not a nicety**: `xcrun simctl
uninstall <udid> com.almanac.personal`.

## 1. What Slice 7 actually still needs (most of it is already done)

The original BRD-derived brief for this slice assumed wellness logging was
0% built. It is not — Migration014 (Slice 2, 2026-09-15) already shipped
`mood_log`, `soreness_log`, and `injury_note` with working stores
(`MoodLogStore`, `SorenessLogStore`, `InjuryNoteStore`) and readiness-cycle
linking. Laboratory (`lab_result` in the spec) is separately superseded by
the repo's own ~14-table module, already ~85% built with an iOS UI
(`docs/architecture/spec-reconciliation.md` §4.4) — no schema work needed
there either.

What's genuinely at 0% and in scope for this design:

| Concern | Spec table(s) | Status |
|---|---|---|
| Weight / body-fat % / lean mass / skeletal muscle / visceral rating | `body_composition_measurement` (§5.18) | Not built — **see §3, a real collision** |
| Owner-definable circumference measurements | `custom_measurement_definition`, `custom_measurement_log` (§5.18) | Not built |
| Progress photos | `progress_photo` (§5.18) | **Removed** — owner, 2026-12-27: never to be added; the body figure is the alternative. No schema or store exists. (Deferred on 2026-09-16.) |
| Supplement plan + adherence | `supplement_plan`, `supplement_log` (§5.20) | Not built |
| Context tags (illness, travel, stress, etc.) | `context_event` (§5.20) | Not built |

Out of scope for this doc (already done or already decided elsewhere):
mood, soreness, injuries, lab results.

## 2. Schema — Migration 018 base, migrations 037–038 timezone context

The base column shapes come from spec §5.18 and §5.20, minus `progress_photo`
(deferred then, removed 2026-12-27) and `lab_result` (superseded). Migrations 037–038 add nullable zone
identifiers so later reconciliation can resolve daylight-saving history safely.
CamelCase matches the convention Migration014 onward established
(`spec-reconciliation.md` §5).

```sql
CREATE TABLE body_composition_measurement (
    id              INTEGER PRIMARY KEY,
    timestamp       TEXT NOT NULL,
    timezoneOffset  TEXT NOT NULL,
    timezoneIdentifier TEXT,
    logicalDay      TEXT NOT NULL,
    metric          TEXT NOT NULL,  -- weight | body_fat_pct | lean_mass_kg |
                                    -- skeletal_muscle_kg | visceral_rating
                                    -- ('weight' lives here, not in
                                    -- vitals_record — see §3)
    value           REAL NOT NULL,
    unit            TEXT NOT NULL,  -- kg | pct | rating
    source          TEXT NOT NULL,  -- apple_health | inbody | smart_scale | manual
    conditions      TEXT NOT NULL DEFAULT 'unknown',  -- fasted | non_fasted | unknown
    healthKitUUID   TEXT UNIQUE,
    pendingHealthKitWrite INTEGER NOT NULL DEFAULT 0,
    createdAt       TEXT NOT NULL
);
CREATE INDEX idx_body_comp_metric ON body_composition_measurement(metric, timestamp);

CREATE TABLE custom_measurement_definition (
    id      INTEGER PRIMARY KEY,
    name    TEXT NOT NULL UNIQUE,
    unit    TEXT NOT NULL,
    createdAt TEXT NOT NULL
);

CREATE TABLE custom_measurement_log (
    id              INTEGER PRIMARY KEY,
    definitionId    INTEGER NOT NULL REFERENCES custom_measurement_definition(id),
    timestamp       TEXT NOT NULL,
    logicalDay      TEXT NOT NULL,
    value           REAL NOT NULL,
    notes           TEXT,
    timezoneOffset  TEXT,
    timezoneIdentifier TEXT,
    createdAt       TEXT NOT NULL
);

CREATE TABLE supplement_plan (
    id          INTEGER PRIMARY KEY,
    name        TEXT NOT NULL,
    doseAmount  REAL NOT NULL,
    doseUnit    TEXT NOT NULL,   -- g | mg | ml | tablet | capsule | scoop
    frequency   TEXT NOT NULL,   -- daily | twice_daily | pre_workout | custom
    timingNotes TEXT,
    isActive    INTEGER NOT NULL DEFAULT 1,
    createdAt   TEXT NOT NULL,
    updatedAt   TEXT NOT NULL
);

CREATE TABLE supplement_log (
    id              INTEGER PRIMARY KEY,
    planId          INTEGER NOT NULL REFERENCES supplement_plan(id),
    timestamp       TEXT NOT NULL,
    logicalDay      TEXT NOT NULL,
    taken           INTEGER NOT NULL DEFAULT 1,
    notes           TEXT,
    createdAt       TEXT NOT NULL
);

CREATE TABLE context_event (
    id          INTEGER PRIMARY KEY,
    date        TEXT NOT NULL,  -- YYYY-MM-DD
    tags        TEXT NOT NULL DEFAULT '[]',
    -- illness | medication_change | travel_jet_lag | unusual_stress |
    -- heat_exposure | sauna | poor_watch_wear | late_night_event |
    -- sleep_interruption | competition_day
    notes       TEXT,
    createdAt   TEXT NOT NULL,
    updatedAt   TEXT NOT NULL
);
```

`progress_photo` is not in this schema and never will be: the owner removed
progress photos on 2026-12-27. What it was for, seeing the body change between
two dates, is what the body figure does from measurements alone
(`body-figure.md`).

## 3. A fifth schema collision, found while designing this slice

`docs/architecture/spec-reconciliation.md` resolved four spec/repo collisions
on 2026-09-16 and flagged a fifth (Training) rather than silently building
around it. This is a sixth, in the same spirit — found while checking what
Slice 7 still needs, not decided anywhere before now:

**`VitalsRecordHealthBridge` (built during the Slice 2 HealthKit-bridge work)
already writes HealthKit `bodyMass` samples into `vitals_record` as
`metric = 'weight'`.** Spec §5.19's own `vitals_record` comment lists only
`rhr | hrv_sdnn | steps | active_energy_kcal` — no weight, and no
`restingEnergy` either, which the same bridge also writes. There's no `CHECK`
constraint enforcing the enum (it's a Swift-level convention, not a schema
one), so nothing is broken, but two competing homes for weight is a real
design problem: `vitals_record` has no `conditions` (fasted/non-fasted) or
`source` values wide enough for InBody/smart-scale, so it cannot express what
§5.18 needs body composition to express.

This isn't "implementation ahead of spec" like the four resolved
collisions (nutrition, lab) — there's no richer body-composition model
sitting in `vitals_record`, just a domain slotted into the nearest existing
table during Slice 2's sprint, before Slice 7 had a design. Since no durable
database exists yet (`docs/architecture/health-data-foundation.md` §11), this
is free to correct.

**Decision (this doc, 2026-09-16):** `body_composition_measurement` is the
sole home for `weight`. As part of building migration 018:
- Remove the `.bodyMass: ("weight", "kg")` entry from
  `VitalsRecordHealthBridge.metricMap` (`Sources/AlmanacCore/Vitals/VitalsRecordHealthBridge.swift:21`).
- Add a new `BodyCompositionMeasurementHealthBridge` (see §4) that owns
  `.bodyMass`, `.bodyFatPercentage`, `.leanBodyMass` and writes into
  `body_composition_measurement` with `source = 'apple_health'`,
  `conditions = 'unknown'` (HealthKit doesn't carry fasted state).
- Leave `restingEnergy` in `vitals_record` as-is — it doesn't collide with
  anything §5.18/§5.20 claims, and pulling on that thread is out of scope
  here. Flagged, not silently left broader than the spec's comment without a
  reason on record.
- No data migration needed: nothing has run against a durable database yet.

## 4. HealthKit bridge — bi-directional, following the existing pattern

Per Appendix C, `bodyMass`, `bodyFatPercentage`, and `leanBodyMass` are the
only body-composition metrics with a HealthKit type at all (skeletal muscle
and visceral rating have none — manual/InBody-import only, matching the BRD's
"user picks which to track"). All three are bi-directional (read ✅ write ✅),
same as `dietaryWater` already is.

`Sources/AlmanacCore/Health/HealthProvider.swift:25` needs two new
`HealthDomain` cases: `bodyFatPercentage`, `leanBodyMass` (`bodyMass` already
exists — it's the *bridge* that needs to change, not the domain enum).

`BodyCompositionMeasurementHealthBridge` follows `VitalsRecordHealthBridge`'s
shape (`HealthSampleWriting`, idempotent upsert on `(source, healthKitUUID)`)
for the read side, and `HydrationHealthBridge`'s pattern for the write side —
`pendingHealthKitWrite` on `body_composition_measurement` exists for exactly
this: a manual entry queued for push, cleared once `HealthWriter.write(_:)`
confirms it.

### The write side, built (2026-09-27)

`BodyCompositionWriteback` is the outbound half, and it is what the column was
added for. Four things about it are not the obvious choice:

- **The queue is `pendingHealthKitWrite = 1`, not `healthKitUUID IS NULL`** as
  the waist writeback uses. Only a metric HealthKit can hold is ever flagged,
  because `skeletal_muscle_kg` and `visceral_rating` have no type: inferring the
  queue from a null UUID would leave those rows retrying a write that can never
  succeed. `BodyCompositionMeasurementStore.log` is the only writer of the flag.
- **The two directions do not agree on the unit string.** The store spells body
  fat `pct` (the BRD's own word); HealthKit's label is `%`, and
  `HealthKitProvider.write` refuses anything else. A single shared table would
  have had to carry both spellings, so `outbound` carries all three columns and
  a test asserts its key set equals the inbound bridge's.
- **A row whose unit is not the one its metric is stored in is left queued, not
  relabelled.** A `weight` in pounds pushed under HealthKit's `kg` is a wrong
  number wearing a right label, which is worse than not being sent. It stays
  flagged so the mismatch is visible in the row rather than silently dropped.
- **The echo is guarded.** `healthKitUUID` is a column-level `UNIQUE`, while the
  upsert's conflict target is the *partial* index on `(source, healthKitUUID)`.
  So an inbound sample carrying a UUID a manual row already holds would not be
  caught by the upsert — it would fail outright. The bridge skips it, the same
  guard the waist bridge has. `HealthKitProvider` already drops its own exports
  by bundle identifier, so this is the belt to that braces.

`HealthModel.syncNow()` drains it alongside the waist writeback, and
`NSHealthUpdateUsageDescription` now says "body measurements" rather than
naming only water and waist.

## 5. Store plan

New files under `Sources/AlmanacCore/BodyComposition/`, matching
`InjuryNoteStore`'s shape (draft/read structs, `Database`-backed, `Clock`
injected, ISO8601 helpers):

- `BodyCompositionMeasurementStore` — log, read-latest-per-metric, history
  for charting, read-by-source (to distinguish manual overrides from
  imported rows per the "user can override or duplicate" requirement).
- `CustomMeasurementStore` — definition CRUD (owner-defined circumference
  list) + log/history per definition.
- `SupplementPlanStore` — plan CRUD (`isActive` toggle rather than delete,
  matching `injury_note`'s soft-state convention).
- `SupplementLogStore` — adherence logging per plan per day; a "taken"
  read for a date range is what a reminder/adherence-insight screen needs.
- `ContextEventStore` — tag CRUD per date; `tags` is a JSON array like
  `soreness_log.bodyAreas` already is, same encode/decode helper reusable.

Reminders reuse the existing local-notification architecture rather than a
new one — `supplement` is already a row in the spec's notification
suppression matrix (Appendix B), so `NotificationScheduler` (when built) picks
plans up the same way it will pick up meal/water rules.

## 6. Seams — built, in this order

Per `mattpocock-skills:tdd`: no test written at an unconfirmed seam. All five
built as separate red/green cycles, weight first (highest-value,
most-requested path):

1. `BodyCompositionMeasurementStore.log` / `.latest(metric:)` — plain
   CRUD + "most recent value per metric" read. ✅ `BodyCompositionMeasurementStoreTests`, 4 tests.
2. `BodyCompositionMeasurementHealthBridge.apply` — HealthKit import,
   mirroring `VitalsRecordHealthBridgeTests`' existing test shape. ✅
   `BodyCompositionMeasurementHealthBridgeTests`, 5 tests. Surfaced and fixed
   two pre-existing bugs in the process — §7 below.
3. `CustomMeasurementStore` — definition create + logging against it. ✅
   `CustomMeasurementStoreTests`, 5 tests.
4. `SupplementPlanStore` / `SupplementLogStore` — plan CRUD, then adherence
   logging against an existing plan. ✅ `SupplementPlanStoreTests` (5) +
   `SupplementLogStoreTests` (3).
5. `ContextEventStore` — tag logging + read-by-date. ✅
   `ContextEventStoreTests`, 3 tests.

Not built: the full body-composition UI, and supplement reminders (needs Slice
11's notification scheduler — the `supplement` row in the spec's Appendix B
suppression matrix is ready for it, but nothing schedules notifications yet in
this codebase).

## 7. Bugs found and fixed while building §6.2

Building the HealthKit bridge test (`ON CONFLICT`/soft-delete, mirroring
`VitalsRecordHealthBridge`'s existing shape) surfaced two bugs already
present in that existing code, both fixed as part of this pass — full detail
in `docs/implementation-status.md`'s 2026-09-16 entry:

1. `vitals_record`'s `ON CONFLICT(source, healthKitUUID)` had no matching
   index — every HealthKit update threw. Fixed: Migration019.
2. `vitals_record`'s soft-delete set `createdAt = NULL` against a `NOT NULL`
   column — every delete threw. Fixed: Migration020 (new `deletedAt`
   column); the identical bug existed in `sleep_episode` too (Migration021).
   `body_composition_measurement` was designed with `deletedAt` from the
   start for the same reason (§2's schema already reflects this fix, not
   the original spec text).

`SleepEpisodeHealthBridge`'s deeper, separate schema mismatch (documented in
`docs/implementation-status.md`) was flagged, not fixed — out of scope here.
