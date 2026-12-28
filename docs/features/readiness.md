# Almanac — Readiness (Slice 2)

**Status:** the pipeline is closed as of 2026-09-29. Baseline pipeline, §9.7
calibration counting and §9.8's three baselines are built and tested, and as of
2026-10-04 a person without a watch can produce a score at all. As of
2026-10-16 a person can declare a recovery day, so §9.6's second rule fires.
Three things remain unbuilt, and each is a missing data model rather than a
missing call.

## What is built

| §9 rule | Where | Tested by |
|---|---|---|
| §9.1–9.2 formula, pure, baselines passed in | `ReadinessFormula` | existing |
| §9.3–9.6 bands, text, confidence, precedence | `ReadinessEngine` | existing |
| §9.7 valid day — sleep, **or** both RHR and HRV | `ValidDayFacts` | `ReadinessBaselineServiceTests` |
| §9.7 calibration — "first 21 valid days from first use" | `ReadinessBaselineService.resolve` | `calibrationStopsAtTwentyOne`, `calibrationIsNotAWindow` |
| §9.8 general baseline — last 28 valid days | same | `generalBaselineIsWindowed` |
| §9.8 shift-specific — activates at 14 valid days on that shift | same | `shiftBaselineActivatesAtFourteen`, `thirteenShiftDaysIsNotEnough` |
| §9.8 Ramadan — ≥14 usable prior Ramadan days, else general + notice | same | `ramadanBaselineActivates`, `ramadanCalibrating`, `ramadanBaselineIsNotCircular` |
| §9.8 "shift schedule change never resets the 21-day calibration" | same | `shiftChangeDoesNotResetCalibration` |
| §5.23 `readiness_baseline` rows | `ReadinessBaselineStore` | `ReadinessBaselineStoreTests` |
| §9.4 religious-fast suffix, §9.6 fasted-session precedence | `ReadinessModel` | UI |
| §9.4 shift-transition suffix | `ReadinessModel.isCircadianTransition` | UI |
| §9.8 notices on screen | `ReadinessDashboardView` | UI |
| §6.7 "manual fallback" for RHR and HRV | `VitalsRecordStore.recordManual`/`update`/`delete`, `VitalsView` | `VitalsManualEntryTests`, `ManualVitalsReadinessTests`, `TrainingProgramUITests` |
| §9.1 missing-input redistribution, end to end | `ReadinessModel.refresh` | `ManualVitalsReadinessTests` |
| §9.6 manually selected recovery day | `RecoveryDayStore`, `ReadinessModel.setRecoveryDay`, `ReadinessDashboardView` | `ReadinessEngineTests`, `RecoveryDayStoreTests`, `ReadinessRecoveryDayUITests` |

## Manual entry, and what it took to make a score reachable (2026-10-04)

**The gap.** BRD §6.7 promises RHR, HRV, steps and active energy "imported
(HealthKit-authoritative, §5.2) with **manual fallback**". `vitals_record` had
exactly one writer — the HealthKit bridge — so a person without a watch, or one
who declined the HRV permission §5.2's own scenario names, could never produce a
readiness score. `ReadinessEngine` returns `score: nil` when duration, stages,
RHR+baseline and HRV+baseline are all missing, so the two weighed inputs being
unreachable took the whole feature with it.

**Only RHR and HRV, and only because those are the two the formula weighs.**
`ReadinessFormula` has no term for steps or active energy, so a field for them
would be a control with nothing on the other side of it. The screen's footer
says so rather than leaving the absence to be discovered.

**Two defects found while driving it, both in the app:**

1. **`latestValue(for:)` was the wrong read for today's score.** `ReadinessModel`
   took the newest row in `vitals_record`, which was correct while the only
   writer was the bridge — a HealthKit sample is always today's or last night's.
   It stops being correct the moment a person types "this morning, about last
   night": that reading is timestamped yesterday, and "newest row wins" hands
   today's score a number from a different night while looking entirely
   reasonable. `latestValue(for:since:)` bounds the read to the day being scored
   (the last primary episode's start, else the start of the logical day); with no
   resolvable start it reads nil rather than falling back to whole history,
   because the fallback is the bug.
2. **A manual wake marker scored as a zero-minute night.** §9.2's sleep-duration
   bands put `0` minutes in the worst band, so a zero-duration episode was
   scored as the worst possible night rather than as the absence of a
   measurement. `StoredSleepEpisode.measuredDurationMinutes` returns nil for a
   zero-duration row and `ReadinessModel` reads that instead.

> **Fixed 2026-10-05.** The section below is the record of the defect as
> measured, kept because the numbers are what justify the fix and because the
> coverage hole is what let it ship. `ReadinessBaselineService.meanPerDay` now
> reports a baseline assembled only from the day being scored as **no baseline**;
> see "What the fix cost, measured" further down.

**The baseline could be today's own reading, and the score that followed was not
66 — it was usually 74, and it was wrong in the dangerous direction.** Re-measured
2026-10-04, after the "always 66" note below was found to be an artefact of
measuring it without sleep data.

`meanPerDay` averages within a day, and `recent(_:through:)` keeps `$0 <= date`,
so today is inside §9.8's 28-valid-day window. But a window day contributes to a
metric's mean *only if it carries that metric*. **When today is the only day in
the window carrying an RHR — which is the normal state for anyone who types
vitals occasionally — the "28-day baseline" is one day long and consists of the
reading being scored.** Then `delta ≡ 0` by construction, so `rhrScore` returns
its `delta ≤ 0` row (**95**) and `hrvScore` its `pct ≥ -5%` row (**75**),
whatever the numbers were.

Those two rows are the defect, and they are worse than they look. §9.2's tables
assume a baseline assembled over many stable days, where "exactly at baseline"
deserves near-perfect marks. A self-comparison is vacuously at baseline, so a
baseline that does not exist yet pays out **+95 and +75 of unearned credit**
rather than reporting nothing. Measured against the real engine:

| Today | Current score | What it says |
|---|---|---|
| one RHR + one HRV, no sleep | **66** | "Moderate recovery — train at reduced intensity" |
| the same, plus an 8h sleep episode | **74** | "Recovery is good — ready for a strong session" (green) |

The second row is the one that matters, because an 8h night is the ordinary
shape of a scored day. A morning whose resting rate is 13 bpm above baseline and
whose HRV is 70% below it reads **74, green, "ready for a strong session"**.
`confidence` says `medium`, because the two inputs are counted as *present* — the
app reports high confidence in a number derived from a comparison with itself.

**It is not a calibration-phase artefact, and the earlier note saying to revisit
it "when §9.7's calibration completes" was wrong.** Measured with 27 prior
sleep-only valid days: `validDayCount = 28`, `calibrationDay = nil` — calibration
finished 7 valid days earlier — and the score is still the degenerate one. The
trigger is *data shape*, not phase: it recurs for the life of the record, on
every first entry after any gap, for exactly the population the manual fallback
was built for. Ten consecutive single-reading days score
`66, 63, 63, 63, 63, 57, 49, 49, 49, 42` — the first is always degenerate
because today is alone in the window, and only then does a baseline begin to
accumulate.

**Why it shipped.** `ReadinessBaselineServiceTests.logDays` seeds days *before*
the day under test, with the comment "so today's own data is never part of what
today's score is measured against." That is true of the helper and false of the
production window, which includes today. No test in the suite has ever logged a
vital on the day being scored, so the degenerate case was never executed.

**What the fix cost, measured.** `ReadinessBaselineService.meanPerDay` now
reports a baseline assembled *only* from the day being scored as **no baseline**.
The metric's input becomes missing and its weight redistributes, which is §9.1's
own rule and invents no threshold — a baseline made only of the day it scores is
vacuous by identity, not by being short, so this is the degenerate case rather
than a calibration choice. It moves the realistic case 74 → 72 and leaves the
recommendation unchanged, but moves `confidence` from `medium` to `veryLow`. That
is the honest gain: it does not rescue the number, it stops the app over-claiming
how much it knows. The sleep-only score behind it (72) is defensible on its own
terms. `ReadinessBaseline.validDayCount` is deliberately *unchanged* — §9.8
counts valid days, and §9.7's calibration legitimately counts a day that carried
its first reading, so only the baseline itself is unavailable.

Open question, and a product decision rather than an arithmetic one: whether a
missing personal baseline should also *withhold* a recommendation, or merely mark
it preliminary.

**What the fix cost the tests, measured.** Two checklist rows failed on it, and
both were asserting on nothing. `TrainingProgramUITests` planted every reading
on today — three ordinary ones per metric plus the pair under test — and that
arrangement produced a score *only* because a day could serve as its own
baseline: "Scaled from N" and "Today is a rest day" were both reading numbers
obtained by comparing a value against itself. With the fix they produce no score
at all, which is the correct answer for the state they were arranging.

Repairing them needed the one thing the harness could not do. A UI test could not
place a reading on a day other than today: `VitalsEntryEditor`'s "Measured at"
control is a compact `DatePicker`, so tapping it expands a *graphical* calendar
whose day cells are locale-formatted buttons (`Sunday 4 October` under en_GB,
`Sunday, October 4` under en_US), and `test-ios` resolves the newest installed
runtime rather than pinning one — so a value string that works on a desk is not
guaranteed on a runner. `VitalsSeedPlan` plants readings from a launch argument
instead, so the mechanism is locale- and version-independent; it exists only when
that argument is present, and `VitalsSeedPlanTests` pins that an ordinary launch
asks for nothing. Both rows now run against three prior days of history and
exactly two readings typed through the editor.

A second, quieter defect surfaced while doing it. `VitalsView.reload` reads its
log with `records(metric:from:to:)`, whose `to:` is exclusive, so a reading taken
today is never in the list and the today card offers no delete —
`TrainingProgramUITests.clearHandEnteredReadings` therefore *cannot* remove one,
while reporting success. Sixteen of them had accumulated across runs, invisible
the whole time; both readiness rows still passed, because `meanPerDay` averages
within a day before averaging across days, so sixteen same-day readings moved the
baseline only slightly. Today is therefore cleared through the seeding spec
(`rhr@0,hrv@0`) rather than through the screen.

**The training screen asked the question and then ignored the answer.**
`ProgramDayView`'s "Factor in your readiness score?" dialog had both buttons
calling the same `onStart()`, and `ProgramSessionView` opened with
`readinessAdjusted` false either way. A person who said "Yes — today's score is
22" got a session identical to the one they got by saying no. That is the other
half of why checklist rows 7.10/7.11 were recorded as unreachable "because the
simulator has no score", and the half nobody would have found by adding a score.
`ProgramDayView.onStart` now carries the answer, `ProgramListView` holds it as one
`StartingSession` value rather than a flag that could disagree with the day it
belongs to, and `ProgramSessionView` opens scaled when the answer was yes *and*
there is a score. The toggle stays, because the answer is changeable for as long
as the sheet is up.

## No personal baseline withholds the recommendation (2026-10-06)

**Owner's decision, confirmed 2026-10-06:** a missing personal baseline
*withholds* the recommendation; it is not merely marked preliminary. Same day,
he added that the score's colour and the Training Program's score-based scaling
stay exactly as they are.

**The condition** (`ReadinessEngine.lacksPersonalBaseline`): the scored day
carries at least one resting-HR or HRV reading, and none of the readings it
carries has a baseline to compare against. Since `efb1c0b`
`ReadinessBaselineService.meanPerDay` returns nil when the scored day is the only
contributor, so a first reading after a gap lands here. A day with no vitals at
all (sleep only) is "inputs missing", a different case, and is unchanged. A day
where one reading has a baseline and the other does not keeps its sentence. That
reading of the decision is **unconfirmed**; see `CONTEXT.md`.

**What is withheld:** the §9.3 band sentence ("Recovery is good — ready for a
strong session" and its siblings), from both fields that carried it:

- `textDescription` leads with `ReadinessEngine.noPersonalBaselineText` ("No
  personal baseline yet to compare today's readings against") in place of the
  band, followed by the usual §9.4 suffixes.
- `recommendation` is nil when no §9.6 rule applies. Where a rule quotes the
  band (active injury, fasted session), it quotes the no-baseline line instead.
  Recovery day, rest day and deload are not baseline-derived and read as before.

**What stays:** the score, its colour, the confidence ("very low" in the
realistic case), every context suffix, and what the Training Program scales by.

**Where it shows:** `ReadinessDashboardView`'s headline is `textDescription` and
its "For this cycle" card is `recommendation`, so the card is simply absent when
nothing is recommended; `TrendsView` shows both fields of a stored record.
`ProgramDayView.readinessMessage` never showed the band sentence (it states the
score and that the prescription will be scaled), so it is unchanged. No view
needed a code change: each renders the outcome's fields.

**History is not rewritten.** Records stored before this keep their sentence;
new records in this case store a nil `recommendation`.

**Tests:** `ReadinessEngineTests` — withheld (score, colour and confidence equal
the same day without vitals), sleep-only unchanged, one compared reading keeps
the sentence, context text survives (rest day, injury, fasted session);
`ReadinessBaselineServiceTests.missingBaselineRedistributesRatherThanScoringIt`
pins it end to end on real stores. With the withhold switched off, the withhold,
context and end-to-end tests fail (6 XCTest and 3 Swift Testing assertions); the
two "unchanged" tests pass either way, as they should.

## A recovery day the person declares (2026-10-16)

§9.6 ranks "Manually selected recovery day (user set via UI)" second: below an
active injury, above a planned rest day and a planned deload. The engine had the
rule and its wording from the start; `ReadinessContext.manualRecoveryDay` was
never set, so it was the only §9.6 rule that had never fired, and no test
exercised it.

**What records it.** `RecoveryDayStore` over `recovery_day_declaration`
(Migration 057): one row per declared logical day, keyed on the day as the mood
and soreness check-ins are. The caller names the day and the store never works
one out from a timestamp, so a declaration made this morning about yesterday is
yesterday's. Clearing deletes the row; the scored day's
`readiness_record.precedenceApplied` already records whether the rule held.

**What it changes.** Only the recommendation, which becomes "Recovery day: rest
as planned." The score, its colour, its confidence, the headline and the §9.9
snapshot are the same with and without it. It needs no score and no baseline,
so it still speaks on a day with neither. An active injury still decides the
wording when both hold; both are still listed in `precedenceApplied`.

**Where it is set.** A switch on Today, under the "For this cycle" card,
written the moment it moves (`ReadinessModel.setRecoveryDay`), so it can be
moved back for as long as the screen is open — as the readiness switch on a
training session can. It is labelled "Recovery day" and described as the
person's own call; it never says "rest day", because §9.6 keeps the two apart by
who planned them. It sets today only. A back-dated declaration is supported by
the store, not by a screen, and does not rewrite that day's stored record (§9.9).

**Tests:** `ReadinessEngineTests` — replaces the recommendation and clearing
restores the band; nothing but the recommendation changes; injury outranks it;
it outranks planned rest and deload; it needs no score or baseline.
`RecoveryDayStoreTests` — one-day scope, back-dated attribution, the switch
moved back and forth, and store to recommendation.
`ReadinessRecoveryDayUITests` drives the switch on Today. Choices made without
the owner are in `CONTEXT.md`.

## Runs of night shifts, and the usual mood on a shift (2026-11-01)

From the shifts-profile spec, sections 3 and 4 (PR #24). Owner's numbers,
2026-11-01: 3% a night, a 15% cap, a 3-night run length.

**What a run is.** `NightRunStore`: consecutive days whose shift is `.night`.
Any other day, or a day with no shift, ends the run. Only `.night` counts:
evening and day shifts never start or extend one. A run is followed back at
most 60 days. Its run length is that of the saved pattern that wrote a night
of the run, else the running pattern's (for nights entered by hand), else 3.

**What it changes.** `ReadinessEngine` takes `night × 3%` off the rounded
score, from the first night, up to the cap: 90 on night 2 is 85. It is a share
of the score the person would otherwise see, applied after the formula, so the
formula, its bands and the baselines are untouched. The score's description
gains "Night N of a run of night shifts (−X%)", and the §9.9 snapshot payload
records `nightRunNight` and `nightRunEffectPercent`. There is one cap for every
pattern, set on Shifts & rhythm (`setCapPercent`, 0 < cap ≤ 100; nil returns to
15).

**Calibration is not reset.** Using or switching a saved pattern, or changing
a shift, does not restart the 21-day calibration
(`NightRunTests.patternChangesDoNotResetCalibration`).

**Usual mood on a shift.** `ShiftMoodExpectation`: on a shift day other than
rest, Today's readiness card shows the person's own average mood over the
latest 28 past days of the same shift type, once there are 14 — the same
window and threshold as a shift type's readiness baseline. Today's logged mood
is compared as whole numbers: higher, as usual, or lower. No threshold of its
own, and a logged mood is never changed (`readiness-expected-mood`).

**Training.** With "Factor in today's readiness" on, a session on a night
shift is one band easier (`ReadinessBand.oneStepEasier`, never down to
`.veryLow`) and its sets and timed work 20% shorter
(`ReadinessAdjustment.nightShiftLengthFactor`). With no score, the shift alone
still applies the change.

**Tests:** `NightRunTests`, `ShiftMoodExpectationTests`,
`ReadinessAdjustmentTests`. **No UI test yet** for the expected-mood line, the
night-shift training note, the cap control, or setting a run length on an
existing pattern.

## The two design decisions worth arguing about

**Calibration counts from the first valid day, not from a rolling window.**
§9.7 says "first 21 valid days **from first use**". A windowed count would
re-count a user who has been logging for a year, and would report "Day 1 of 21"
to someone with 400 days of history the first time they opened the app after an
update. So the count is over whole history: three `SELECT DISTINCT
logicalDay` queries and a set union. Cheap, exact, and it is the only reading
under which the number means what the spec says.

**The 21st valid day is still calibrating.** The phase is "first 21 valid
days", and "after calibration: full personalised scoring active" — so the
boundary is `<=`, not `<`. Day 21 reads "Day 21 of 21"; day 22 reads as
personalised. Getting this off by one in the other direction would start
pretending a personal baseline one day before it has one.

## The Ramadan substitution — and why `dayType` is not needed

§9.8 writes the Ramadan baseline as "Uses Ramadan days only (dayType =
'religious', scheduleType = 'ramadan')". **Nothing in this repo ever writes
`day_record.dayType`.** Migration014 creates the column; no code sets it. A
previous session's note treated this as a blocker on the whole of Slice 2; it
is not.

What does exist and does carry the fact is `ReligiousFastScheduleStore`: a
`ramadan` schedule is a dated span (`startGregorianDate`…`endGregorianDate`),
so "is this day inside a Ramadan" is answerable directly. It is answerable
*better* than through `dayType`, for two reasons:

1. A manual correction (§11.2's "calendar honesty") can move a fast day, and it
   moves it by editing the schedule or its corrections. A `dayType` column would
   have to be kept in step with that separately, and would be a second thing to
   forget.
2. "Prior years' Ramadan data" needs a *range* of Ramadans, which is what a
   list of schedule rows is. A per-day flag cannot answer "which days belonged
   to a Ramadan that has already finished" without scanning.

So the service asks the schedule. The substitution is recorded here rather than
made silently, and `dayType` remains unwritten — which is now visibly a
no-op column rather than a hidden dependency.

**"Prior" is enforced.** The usable-day count is of Ramadan days strictly
*before* this Ramadan's own start, and the averaged window is likewise. A
baseline built from the days currently being scored would be the score compared
against itself — the same non-circularity
`NotificationTriggerAssembler.averageWakeTime` keeps when it excludes the day it
is predicting. `ramadanBaselineIsNotCircular` pins it with nineteen valid days
at a wildly different RHR inside the current Ramadan.

## Baseline persistence, and why nothing reads it back

`ReadinessBaselineStore` writes the `readiness_baseline` rows Migration014
created and nothing had ever written to. **The scoring path does not read them.**
The service computes from the same stores the row summarises, so reading the row
back would let a day's score be measured against a snapshot a later pass has not
refreshed. §9.8 says "updated daily after readiness calculation" — that is a
record, not a cache. A stale baseline is worse than a recomputed one.

The table has no unique constraint on `(baselineType, shiftType)`, so `save`
updates the row and inserts one only when there is none, rather than an
`ON CONFLICT` upsert. The update deliberately opens no transaction: the dashboard
saves on the main thread, and a transaction there waits for any sync page in
progress. The insert does open one, so that it cannot come between a sync's
insert and the id it reads back (see `CONTEXT.md`, "The freeze after weeks
away").

## Not built, and why

| §9 flag | Status | Why |
|---|---|---|
| `plannedRestDay` | always `false` | `PrescribedWorkoutStore` holds templates, not a dated plan. There is no "is this day a rest day" to read. |
| `plannedDeloadDay` | always `false` | No deload-week data model exists anywhere in the repo. |
| `avgSleepDurationMin`, `avgSoreness`, `avgMood` baseline columns | written as NULL | The service computes RHR and HRV, which are the two the formula actually scores against (`ReadinessFormula.rhrScore`/`hrvScore` take a baseline; sleep is scored by absolute band, mood/soreness by their own scales). Writing numbers nobody reads would be a second kind of claim. |

The first two are the same gap: a training *plan* with dated sessions and
load, which is a larger piece of work than wiring two booleans. Inventing a
plan model to turn them on would be building a feature nobody asked for in order
to light up two flags. (`manualRecoveryDay` was listed here with them until
2026-10-16. It needed no plan, only a record of the person's own declaration,
and is now built; see above.)

## Where it runs

`ReadinessModel.refresh()` is still the single assembly point, called from the
app's foreground handler. It is idempotent and pull-based, and the baseline
pass reads stores rather than being handed values, so a missed call site costs
one stale refresh rather than a wrong day.
