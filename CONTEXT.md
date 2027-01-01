# Almanac

A local-first health and fitness record for one person: what they eat, drink,
train, sleep and measure, kept in a database on their own device and turned
into scores, trends and suggestions.

## Language

### Laboratory import

**Import job**:
One attempt to bring an external laboratory file into the record. It has a
start, an outcome and a count of rows.
_Avoid_: import, sync, run

**Sync cursor**:
A position marking how far a repeating sync has got. It has no outcome and no
row count — knowing "how far" is not knowing "how well".
_Avoid_: job, import, checkpoint

**Import status**:
The single-word outcome of a job. One of *matched*, *partial*, *unmatched*,
*invalid*, *conflicted*, *failed*. A job always has exactly one.
_Avoid_: result, error, state

**Unmatched row**:
A row whose reported test name the catalog could not resolve to exactly one
analyte. A normal, expected outcome — the catalog refuses to guess — and not an
error.
_Avoid_: bad row, failed row, orphan

**Ambiguity**:
The catalog found more than one candidate analyte for a name and declined to
choose. Distinct from an unmatched row: here candidates exist and only the
choice is missing.
_Avoid_: duplicate, conflict

**Report conflict**:
An import found report-level metadata that disagrees with what is already
stored. Held for a person, because arrival order is not authority.

### Goals and body composition

**Goal**:
The direction of travel — bulk, cut, maintain or performance. A goal carries no
numbers of its own.
_Avoid_: plan, target, programme

**Target**:
A number for one metric, inside one goal. A cut goal implies a body-fat target;
it does not imply a weight or lean-mass target. Targets are per metric.
_Avoid_: goal, limit

**Goal snapshot**:
The immutable record of the targets in force from a given date. A goal change
inserts a new snapshot; snapshots are never rewritten.
_Avoid_: goal record, current targets

**Derived measure**:
A number the app computes from other measurements — fat mass in kilograms is
weight × body-fat percent. It is legitimate to show and never legitimate to
store as a measurement or trend as one.
_Avoid_: measurement, reading

**Unit basis**:
The choice between showing body composition in percent and in kilograms. One
choice for the app, not one per card.
_Avoid_: units, display mode

**Meter**:
A control showing how far a metric has travelled toward its target. It always
has a target: with none set it shows the absence rather than a bar.
_Avoid_: progress bar, gauge

### Profile

**Registration**:
The first-run flow that collects the required profile fields. Until it
completes, features are locked; saving is not.
_Avoid_: onboarding, sign-up

**First name / Last name**:
The two halves of a person's name, stored separately. The name shown in the
interface is the **display name**, which is derived from them.
_Avoid_: full name, given name (for Last name)

**Biological sex**:
A closed set — male, female, other, not set. The interface offers a subset; the
schema holds the whole set.
_Avoid_: gender, sex assigned at birth

**Training experience**:
How long a person has trained seriously: novice, beginner, moderate or expert,
with the years behind that label.
_Avoid_: skill level, fitness level

**Blood type**:
One of the eight ABO/Rh combinations. Recorded, not yet used to advise.
_Avoid_: blood group (acceptable variant)

**Allergen**:
One of the fourteen allergens named by regulation. A closed set with a fixed
vocabulary — not free text, because a free-text allergen can be misspelled into
being ignored.
_Avoid_: allergy, intolerance, sensitivity

**Allergen-safe**:
A food whose declared allergens do not intersect the person's allergens. Being
allergen-safe requires the food's allergens to be *known*.

**Unverified**:
A food with no allergen data. Not the same as safe, and never presented as it.
_Avoid_: unknown, probably fine

**Feature gate**:
What registration locks, and what it does not. Features are gated; writing data
is not, so a person mid-setup can still log.
_Avoid_: lockout, restriction

### Navigation

**The bar**:
Four tabs — Today, Trends, Journal, Settings — and one action, the quick-log
`+`, third of five equal columns. Owner's decision of 2026-10-22
(`docs/features/owner-decisions-2026-10-22.md`). Tapping the tab already
showing pops it to its root.
_Avoid_: tab bar (it is not a `TabView`), Modules tab

**Journal**:
The tab holding the index of modules (Training, Hydration, Laboratory, …). Was
"Modules" until 2026-10-22. A **module** is still one of the things inside it.
Profile and Settings are not in it: Settings is a tab, Profile is inside it.
_Avoid_: Modules (as the tab's name), More

**Destination**:
A screen a person can be sent to from anywhere, naming both the tab that owns
it and the route inside that tab.
_Avoid_: screen, page, view

**Tab coordinator**:
The single owner of which tab is selected and how deep each tab's navigation
stack is. Above the bar, injected downward.
_Avoid_: router, navigator, coordinator (alone)

### Fasting and prayer

**Fast day**:
A civil date on which a religious fast is kept — by the calendar (Ramadan,
Mondays and Thursdays, the White Days) or by the user's own correction, which
always wins. Eid and the days of Tashreeq are never one by the calendar.
_Avoid_: fasting day, day type

**Correction**:
The user's word on one date — a fast, not a fast, or back to the calendar.
Logged, never overwritten; the newest one wins.
_Avoid_: override, exception

**Religious session**:
A fast day's Fajr→Maghrib fast as recorded. *Derived*, not entered: from the
fast day, its prayer times and the first intake after Fajr. It does not exist
before Fajr; everything before Fajr is suhoor.
_Avoid_: dry fast (that is a property of it), Ramadan session

**Intake**:
Anything logged as eaten or drunk with a precise time. Any intake breaks a
religious fast; only a calorie-bearing one breaks an intermittent fast.
_Avoid_: entry, meal (a drink is an intake too)

**Night window**:
Maghrib of a fast day to the next Fajr — iftar to suhoor, one night even past
midnight. Its date is the fast day's, not the date suhoor falls on.
_Avoid_: eating window, evening

**Chosen city**:
A location the user picked from the bundled list. It stays until they ask for
their current location; detected travel does not replace it.
_Avoid_: manual location, fallback

## Decisions taken without an answer

Four product questions were put to the owner on 2026-09-30 and not answered
before the work continued. Each was resolved by taking the narrowest option that
honours the request, and each is recorded here so it can be overruled without
having to reverse-engineer the reasoning. **None of these has been confirmed.**

Two more were put on 2026-10-01 with the Training Program handoff and resolved
the same way. Both are recorded here for the same reason, and the first one
reconstructed a table rather than choosing among options.

Four more were settled while making a readiness score reachable on a device with
no watch (2026-10-04), where the BRD's "manual fallback" left the scope, the
bounds and the read-for-which-day open. None is confirmed either.

Seven more were settled while making fasting and prayer times work end to end
(2026-10-06), where the spec gave the rule but not the default or the edge. None
is confirmed.

More were settled on 2026-10-15 while taking Slices 7 and 9 toward done; they
are under "Digestion and urination" and "Body and wellness" below.

More were settled on 2026-10-16 while putting regional dishes through the
nutrition pipeline (Slice 8, B2 to B4); they are under "Regional dishes in the
nutrition pipeline" below. **Confirmed by the owner on 2026-10-16** ("Approve all").

Four more were settled on 2026-10-16 while building the recovery day a person
declares (§9.6); they are under "Readiness: the declared recovery day" below.

More were settled on 2026-10-16 while carrying out that day's AI handoff (fasting,
dish servings, reminder times, backup checksums); they are under "The
2026-10-16 handoff" below. None is confirmed.

More were settled on 2026-10-06 while carrying out that day's handoff (readiness,
vitals, Kitchen, workout templates). Each sits in the subsection for its area and
is marked with that date. **None of these has been confirmed.** Where the owner
*did* answer, the entry says "confirmed by the owner" and names the date.

**Macro targets — set by the diet (2026-12-27).** They used to stay null
because nobody had named a rule. The owner approved the Diet Profile, which is
that rule: `docs/features/diet-profile.md`. With no diet chosen they are still
null, and only calories (Mifflin-St Jeor, which needs a sex and a height) and
hydration (35 mL/kg) are generated. *Overrule by:* the diet catalog,
`Sources/AlmanacCore/Diet/DietCatalog.swift`.

**Greeting name — first name, falling back to `displayName`.** Already
implemented as `UserProfile.preferredName`. "First Last" and `displayName` only
were the alternatives. *Overrule by:* changing `preferredName`.

**Registration gate — Insights and the calorie target only.** Narrowest thing
that honours "lock features until registration" without blocking data entry. All
four modules stay open for logging. *Overrule by:* widening to all four modules
or narrowing to the calorie card alone.

**Allergen filter scope — food search only.** What was built. Saved meals are
**not** covered, and this is the one gap here with a safety argument behind it: a
saved meal is a suggestion the app itself made, and somebody with a peanut
allergy logging one deserves the same warning the search gives. It was not built
because the owner's decision was "food allergies gate food suggestions", and
saved meals are not suggestions. *Overrule by:* adding a warning at
`NutritionSavedMealsView`.

**Answered and closed, 2026-10-06 (confirmed by the owner): "same rule
everywhere."** Saved meals and Kitchen recipes are the same rows and now share
one check, `DishAllergenCheck`. On both screens a dish naming a recorded allergen
is hidden by default, listed under a collapsed "Hidden because of your
allergens" entry, and opens on its own page under a warning naming the allergen.
The fail-closed error on an unreadable allergen list stays on both. Food search
is unchanged (it still lists withheld foods by name and reason, not openable);
aligning it was not trivial, because a food has no page of its own to open.

### Training program (2026-10-01)

**Readiness→prescription coupling — reconstructed, and overrulable in one place.**
The handoff asks for "readiness adjustment computation" and points at
`prescription-model-v0.1.md` for the table. That file was never committed to
this repository (`docs/features/training.md` §1 records why), so the coupling is
gone. Two rules survive, quoted in the technical spec §5.17: `release` is the
only prescription type that should ever *increase* on a low-readiness day, and
`quality_reps` holds volume and drops complexity rather than reducing work.
Everything else — every multiplier, every band boundary — was reconstructed from
the two rules plus `ReadinessFormula`'s own six bands and its real 40/70
thresholds. No threshold was invented; no new band was invented.
`ReadinessAdjustment.BandRule` is the entire table, in one array, one row per
band: load / duration / rest / release multipliers. *Overrule by:* editing that
one array. Do not scatter the numbers into callers.
`_Avoid_`: scaling the prescription in place, mutating a pool item on a low day

**Volume graph — reps performed, not kilogram-reps.** The handoff says Graph B
is "volume (sets × reps × load)". Built as sets × reps instead, because
weighting volume by load makes the axis a statement about the barbell rather
than about the session: a heavy triple outweighs a light set of twenty, and a
heavy day's volume would spike for a reason the graph cannot explain. `ProgressGraph.volume`
documents this; `EquipmentVariantGraphTests.theTwoGraphsMeasureDifferentThings`
pins it. *Overrule by:* changing `EquipmentVariantGraph.value(row:graph:)`.

### Readiness and vitals (2026-10-04)

**Manual entry covers RHR and HRV, not all four vitals §6.7 names.** The BRD
lists resting HR, HRV, steps and active energy with "manual fallback", and only
the first two have a readiness term to land on; a step field with nothing behind
it is a control waiting to become a lie. *Overrule by:* naming where steps or
active energy are consumed — which is a §9.x change, not a screen change.
`VitalsMetric` is the whole hand-enterable vocabulary and `recordManual` is the
only way in.

**The plausibility bounds are a typo guard, and "Save anyway" is always
offered.** 25–250 bpm and 1–500 ms catch the failures a keyboard makes and
claim nothing clinical; nothing in the BRD or spec states a normal range, and
this repository does not invent one. `BodyMeasurementType.plausibleRange` set the
precedent and the wording. *Overrule by:* replacing the ranges with sourced
ones — and then saying so in the error copy.

**A score reads the vitals of the day it is scoring, or nothing at all.**
`latestValue(for:since:)` is bounded to the last primary episode's start, else
the start of the logical day, and returns nil when neither resolves. The
earlier "newest row wins" read was correct while the HealthKit bridge was the
only writer and stopped being correct the moment a person types "this morning,
about last night". *Overrule by:* removing the `since` argument — which restores
the bug, in the specific shape of a score borrowing another night's reading.
`nil` means missing; it never means zero and never falls back to history.

**§9.8's baseline can be today's own reading, and the score is inflated when it
is.** `meanPerDay` averages within a day and `recent(_:through:)` keeps
`$0 <= date`, so today is inside the 28-valid-day window — but a window day
contributes to a metric's mean only if it *carries* that metric. When today is
the only day in the window with an RHR, the "28-day baseline" is one day long and
*is* the reading being scored, so `delta ≡ 0` and §9.2's `delta ≤ 0 → 95` and
`pct ≥ -5% → 75` rows pay out **+95 and +75 of unearned credit** instead of
reporting that no baseline exists.

**Corrected 2026-10-04.** This was first recorded as "a single-reading day always
scores 66", which was an artefact of measuring it with no sleep data. The real
shape is an 8-hour night plus that first reading, which scores **74 — green,
"Recovery is good — ready for a strong session"** — while `confidence` reads
`medium`, because the two vacuous inputs are counted as present. It is also not
a calibration-phase artefact: with 27 prior sleep-only valid days,
`validDayCount = 28` and `calibrationDay = nil`, and the degenerate score is
still produced. It recurs on every first entry after a gap, forever, for the
sporadic manual-entry user §6.7's fallback exists to serve.

**Fixed 2026-10-05, by the narrowest reading that removes it.** A baseline
assembled *only* from the day being scored is now reported as **no baseline**
(§9.1's own redistribution rule then treats both vitals inputs as missing). The
realistic case moves 74 → 72 and `confidence` `medium → veryLow`; the number
barely moves because an 8-hour night legitimately scores high, so what was wrong
was the *confidence claim*. `validDayCount` is deliberately unchanged — §9.8
counts valid days. This is the degenerate case rather than a calibration choice:
a baseline made only of the day it scores is vacuous by identity, not by being
short, so it invents no threshold the spec does not already state.

**Confirmed by the owner, 2026-10-06: a missing personal baseline withholds the
recommendation**, rather than merely marking it preliminary. He also confirmed
the same day that the score's colour and the Training Program's score-based
scaling stay exactly as they are. Built in `ReadinessEngine`; see
`docs/features/readiness.md` ("No personal baseline withholds the
recommendation"). The two overrules recorded earlier for the baseline itself
still stand: excluding today from the window — which is a different reading of
§9.8 than the one the spec states, and would need every band re-read — or making
`ReadinessBaseline` carry the number of days behind each metric and having
`ReadinessEngine` refuse to score against a depth it can name. Measured figures
are in `docs/features/readiness.md`; what it cost the two checklist rows that
were asserting on the defect, and the launch-argument seeding hook that repaired
them, are in `docs/implementation-status.md`.

**When the withhold applies — unconfirmed (2026-10-06).** The owner confirmed
*that* a missing baseline withholds; *what counts as missing* was read here as:
the scored day carries at least one resting-HR or HRV reading, and **none** of
the readings it carries has a baseline. A sleep-only day is "inputs missing" and
unchanged; a day where one reading was compared against a real baseline keeps
its sentence. What is withheld is the band sentence, in `textDescription` and
`recommendation`; the score, colour, confidence and context text stay.
*Overrule by:* the stricter reading — withhold when **any** reading present lacks
a baseline — by making `ReadinessEngine.lacksPersonalBaseline` return
`(rhrPresent && baseline.restingHeartRate == nil) || (hrvPresent && baseline.hrv == nil)`,
and inverting `testOneComparedReadingKeepsTheBandSentence`.

### Readiness: the declared recovery day (2026-10-16)

Settled while building §9.6's "manually selected recovery day (user set via
UI)". The spec gives the rule, its rank and its wording, and says nothing about
where it is set or for which days. **None of these has been confirmed.**

**It is a switch on Today, under the "For this cycle" card, and it writes the
moment it moves.** Not a field in the mood & soreness check-in: that sheet
saves on Save, so Cancel would drop a declaration, and a recovery day needs no
mood score to be true. Writing immediately is what keeps it changeable for as
long as the screen is open, as the readiness switch on a training session is.
*Overrule by:* moving `ReadinessDashboardView.recoveryDay` into
`MoodSorenessCheckInView` and calling `ReadinessModel.setRecoveryDay` from its
`save()`.

**The screen declares today only.** `RecoveryDayStore` takes any logical day and
a back-dated declaration is attributed to the day it names, but no screen offers
another day, and declaring one does not rewrite that day's stored score (§9.9).
*Overrule by:* a day picker that calls `RecoveryDayStore.set` with the chosen
day — and, if the past record should change too, an explicit rescore of that
day, which is a §9.9 question rather than a screen one.

**Clearing deletes the row.** A declaration is a switch, not a reading, so its
own history is not kept; whether the rule held on a scored day is already in
that day's `readiness_record.precedenceApplied`. *Overrule by:* a `clearedAt`
column on `recovery_day_declaration` (a migration) and a `clear` that sets it.

**It changes the recommendation and nothing else on screen.** The headline
gets no suffix (§9.4 lists none for a recovery day, where it does for a planned
rest day and a deload), and the switch is labelled "Recovery day", described as
"Your own call for today. It changes the advice, not the score." It never says
"rest day". *Overrule by:* adding a suffix in `ReadinessEngine.describe`, or
rewording the two strings in `ReadinessDashboardView.recoveryDay` (and their
Arabic in `Localizable.xcstrings`).

### The freeze after weeks away (2026-12-28)

Opening the app after five weeks away, iOS closed it (0x8BADF00D): the sleep
catch-up held the database's transaction lock while every night read and parsed
every readiness cycle, twice, and today's refresh waited for that lock on the
main thread. **None of the choices below has been confirmed.**

- **A night's neighbours are looked up, not found by reading every cycle.** Three
  small queries, no new index: SQLite scanning a few hundred short rows is not the
  cost, turning them into dates was. *Overrule by:* an index on
  `readiness_cycle.cycleStartTimestamp` in migration 076.
- **One date formatter for the process, behind a lock** (`StoredInstant`), rather
  than one per pass handed through five stores, which would leave those stores
  unsafe to share between threads. Only the stores in the sleep pass use it;
  the others still build one per date. *Overrule by:* `StoredInstant`.
- **The baseline row is still saved on the main thread, but replacing it no longer
  waits.** It updates in place without a transaction, so a sync cannot hold it
  up. The first save of each baseline type inserts, and that one still waits for
  the sync page in progress. Every store shares one connection, and an insert
  from another thread between a store's insert and its `last_insert_rowid()`
  gives that store the wrong row's id (found in review of PR #53, where the first
  version inserted without waiting). Moving the save to another thread was
  refused for the same reason. Measured on this
  iMac with a sync writing beside it, `createCycle` got a wrong id 5 times in
  1,475. That fault is older than this change and was fixed on 2026-12-29
  ("A new row's own id", below), so the first save no longer needs to wait; it
  still does. *Overrule by:* `ReadinessBaselineStore.save`.
- **Every sleep page still reads every stored sleep sample**, inside the lock.
  That is now most of what is left: about 2.5 s for 532 nights in a debug build
  on this iMac. Other main-thread writes that use a transaction (logging a
  drink, today's fast) can still wait that long. *Overruled 2026-12-29:* a page
  reads the nights it touches; see "The sync's own connection" below.

### Fasting and prayer (2026-10-06)

**Ramadan is observed by default; Mondays/Thursdays and the White Days are not.**
§6.13's flow starts from a day "pre-typed Religious Fast by Ramadan schedule", and
the 2026-09-17 decision was "auto-create, always correctable". The two voluntary
rules are off until switched on, because a voluntary fast the app assumed is a
claim about the user's worship. Turning Ramadan off carries forward to next
year's row. *Overrule by:* `ReligiousFastScheduleStore.isRamadanEnabled`'s
default.

**An intermittent fast still running at Fajr on a fast day ends at Fajr.** Only
one session can be active, and the religious fast cannot be the one that waits.
The IF session keeps the hours it really ran. *Overrule by:*
`ReligiousFastingService.yieldActiveIntermittentSession`.

**Un-marking a day deletes the session the calendar made for it**, and its night
window. It was derived state; every input (schedule, correction, prayer times,
intake) is kept, so re-marking the day rebuilds it exactly. *Overrule by:*
invalidating instead of deleting in `ReligiousFastingService.ensureDay`.

**A chosen city stops automatic location until the user asks for it again.**
§12.4 says a detected move clears the override, which would undo a chosen city
on the next foreground for anyone whose phone is somewhere else. The engine still
follows §12.4; the app simply does not feed it fixes while a city is chosen.
*Overrule by:* calling `refreshLocationIfAutomatic` regardless of
`manualCityOverride` in `PrayerModel`.

**Seven calculation methods beyond §12.1's five, plus custom angles and the Hanafi
Asr.** All already in the vendored library; without them a user in Kuwait,
Qatar, the Emirates, Turkey, Iran, Singapore or following the Moonsighting
Committee had no correct Fajr. Asr needed a column (Migration050). *Overrule by:*
trimming `PrayerCalculationMethod.storedVocabulary`.

**Prayer-time alerts exist, are off by default, and nothing suppresses them.** The
owner asked for the adhan to work; the BRD's notification list predates it. On a
fast day Maghrib's alert is the iftar reminder rather than a second notification
at the same second. *Overrule by:* the `prayer` row in
`NotificationSuppressionMatrix`.

**The Fasting screen opens on Religious every time.** The UI acceptance test pins
that default, and the religious state is maintained whichever tab is showing.
*Overrule by:* persisting `FastingModel.mode`.

### Kitchen (2026-10-06)

The owner's six Kitchen calls are logged in `docs/features/kitchen.md` §3. The
details below were left to the build. **None of these has been confirmed.**

**Logging a hidden dish asks first.** A dish hidden by the allergen check can be
opened and logged, and "Log anyway…" on its page raises a confirmation naming the
warning before the dish reaches the logging form. The owner said a hidden recipe
is reachable and carries a warning; he did not say whether logging it should ask
again. *Overrule by:* calling `onLogAnyway()` directly in `HiddenDishPage`
(`Native/Almanac/HiddenDishViews.swift`) instead of setting `confirming`.

**The warning's wording and place.** On the dish's own page, first, as a problem
note: "Allergen warning: this names Peanuts, which you have recorded as an
allergen. Found in: Peanut sauce." — the allergen by the title he chose it under,
and the names it was found in. It says "names", not "contains", because the check
reads names. The disclaimer follows lower on the page. *Overrule by:* editing
`DishAllergenJudgement.warning` (one string, shared by both screens).

**Imported recipes get a serving count by asking, not by estimate.** The owner
chose "one serving" as the default amount; a dish nobody has counted is the
whole dish. For an imported recipe that default is the whole pot, and an
estimate ("TheMealDB recipes serve 4") would be a number nobody chose. So when an
import is built, imported recipes are stored with no count and Kitchen asks "How
many servings does this make?" the first time one is chosen, storing the answer
in `serving_count`. Not built: there is no import (the terms gate is shut).
*Overrule by:* having the importer write an estimate into `serving_count`.

**Pantry suggestions: 3 distinct days in the last 14, recipes excluded.** The
owner chose "declared, with suggestions" and left the threshold open. A food is
offered when it was logged on at least 3 distinct logical days among the last 14
(today included) — days rather than entries, so three eggs at one breakfast are
one day of eggs — and is not already in the pantry, not dismissed, and not a
recipe (a recipe is made from a pantry, not kept in one). Only foods logged
directly count; a logged recipe's ingredients do not. A dismissal is permanent
for that food. *Overrule by:* changing `PantrySuggestions.minimumDays` /
`windowDays`, or the filters in `PantrySuggestions.suggestions`.

**The ingredient-merge rule.** The owner chose to build the ingredient table;
the rule is a build decision. Two catalog foods are one ingredient when their
names agree once preparation (raw, roasted, grilled, frozen, organic…) and
cut-and-skin qualifiers (meat only, without skin, lean flesh…) are set aside.
Form words (dried, canned, smoked, salted, juice, powder) are kept. A name that
says something was *added* — coated, breaded, battered, sauce, stuffed,
marinated, glazed, filled, nuggets, ready meal — is never merged with anything,
because the addition is where an allergen hides. Skin-on and skin-off breast are
the same ingredient; dried and fresh apricots are not. The allergen check reads
each food's own names plus the canonical name, never fewer. *Overrule by:*
editing the word lists in `IngredientNormaliser`, adding aliases to
`IngredientTable.curatedAliases`, or pinning a food with `IngredientTable.curate`.

### Training templates (2026-10-06)

**Confirmed by the owner, 2026-10-06: a template is exercises, but editable.**
Applying one fills the session with its exercises, with sets and reps where the
template has them, as a starting point. The session then stays his to change.
Built: `TemplateApplier`, Migration 055; see `docs/features/training.md`. The
calls below were left to the build. **None of these has been confirmed.**

**A session that already has logged bouts asks first.** The template's exercises
are added after them only on "Add after them". Replacing is never offered,
because it would delete logged work. *Overrule by:* passing
`appendingAfterExisting: true` from the start in `TrainingDashboardView.apply`,
or refusing outright.

**Applying records nothing as done.** The plan goes in the `prescribed*`
columns, `actual*` stays empty, and the row reads "Planned · …" until something
is recorded. *Overrule by:* copying the plan into `actual*` in
`TemplateApplier.apply`, which would make an untrained session read as done.

**One entry point: "Start from a template" on the Training screen, applied to
today.** It fills his own ad-hoc session for the day, never a watch workout or a
program day's session. The first template applied names the session. *Overrule
by:* adding a "Use today" action to `TrainingTemplateView`'s rows, which the
proposal had suggested.

**A plan is not load (2026-10-07).** Applying a template writes only planned
numbers, and `WorkloadComputer` used to count a bout's planned numbers when it
had no actual ones, so starting a template added its full tonnage to Today's
load, readiness and Insights before anything was done. Now a bout with nothing
recorded as done (no actual value, no elapsed time, no RPE) adds nothing. A bout
with some actuals still fills the rest from its plan. The same rule stops a
program exercise skipped for the session from counting as done work. Raised by
the Codex review on PR #6. *Overrule by:* removing the `wasPerformed` filter in
`WorkloadComputer.summary(for:)`.

### Digestion and urination (2026-10-15)

Settled while taking Slice 9 toward done. **None of these has been confirmed.**
The two owner gates for this slice (the medical advisory and the digestion ring's
fill rule) were left blank and are **not** decided here; see
`docs/features/digestion.md` §3–§4.

**History lives at Journal → Records → Digestion, over 7, 30 or 90 days.** It
lists counts by Bristol type (all seven, zeros included), by urine grade (all
eight), by colour name (only colours that occur), a bar per day, and each day's
entries. It interprets nothing. *Overrule by:* `AppRoute.digestion`'s section,
or `DigestionHistoryView.Span`.

**A colour the user did not record is counted as "Colour not recorded", and a
spelling outside the six is kept as written**, never folded into the nearest
named colour. *Overrule by:* `DigestionColourTally.init(stored:)`.

**Urine colour feedback: "dark" is grade 6, 7 or 8; "despite the target" means
the day's intake has reached the day's goal; only the latest reading of the day
counts; the raise is 250 mL; it is offered as a button, never applied
silently; and it is suspended for the whole of a religious fast day.** BRD §6.3
gives the rule's shape and no numbers. The wording is a draft and says "not
clinician-reviewed". *Overrule by:* `UrineColourHydrationFeedback.darkGrades`,
`.raiseStepMilliliters`, or `.evaluate`; to apply the raise automatically, call
`HydrationModel.saveDailyGoal` from `refresh()` instead of showing the button.

**The Bristol scale is credited with "No licence identified".** The seven type
names are the published wording of Lewis & Heaton (1997). No licence or
permission for reproducing them was found, so the Attributions entry says so
rather than naming one. *Overrule by:* recording the licence or permission in
the `bristol-stool-form-scale` entry of `AttributionCatalog`, or rewording the
type names in Almanac's own words.

### Body and wellness (2026-10-15)

Settled while taking Slice 7 toward done. **None of these has been confirmed.**
The three owner gates for this slice (progress photos, the lab import-job
failure row, verified LOINC codes) were left blank and are **not** decided here. (Progress
photos have since been decided: removed for good on 2026-12-27, with the body
figure as the alternative.)

**Only a reading the person typed can be corrected or deleted.** An imported
reading belongs to Health or the device (BRD §5.6). A correction does not change
a copy already sent to Health; a deletion takes a not-yet-sent reading off the
Health queue. Same rule as the waist store. *Overrule by:*
`BodyCompositionMeasurementStore.correct` / `.delete`.

**The seven built-in circumference points stay, and the owner can hide any of
them and add their own.** The built-ins carry left/right sides, the waist's
Health sync and a typo guard, which a free-text point does not. Owner points are
`custom_measurement_definition` rows in centimetres, with no sides and no typo
guard beyond "positive". Hiding a point keeps its readings (Migration 056).
*Overrule by:* migrating the seven into `custom_measurement_definition` and
retiring `BodyMeasurementType`, which is a data migration with a decision
about existing sided rows.

**Turning a supplement plan's reminder on also turns on supplement reminders as
a type.** §5.25 seeds the type off, so without this a reminder set on a plan
would never fire. Turning one plan's reminder off leaves the type alone.
*Overrule by:* `SupplementReminderSetting.set`.

**Lab unit conversion: a series is shown in its latest result's unit;
everything else is converted only by decimal scaling within one dimension;
mass ↔ substance and two different activity units are not converted; nothing is
stored.** `docs/features/laboratory.md` §8a. *Overrule by:*
`LabUnitConversion.series` (target unit) or `.convert`.

**Lab re-test suggestion: the last result's day plus the person's own median
interval, from at least three results on distinct days; month- or year-dated
results are left out.** No clinical interval is used. *Overrule by:*
`LabRetestSuggestion.minimumResults` / `.suggest`.

**Where the new analytes sit.** Homocysteine and vitamin D binding protein are
chemistry, not vitamins (one is a marker shared by B9 and B12, the other a
carrier protein). Free 25-OH D is the fifth vitamin D form, so the vitamin
counts are now 25 entries, 21 direct. A bare "Bilirubin" is the total, a bare
"Reticulocytes" the absolute count. Urine analytes carry "urine" in their names
unless the test exists only in urine. New panels: liver (7) and urinalysis (10);
the thyroid panel is unchanged. *Overrule by:* `LabCatalogSeed`.

**Lab citations name where a test is described, not where a range comes from.**
MedlinePlus pages, and Bikle & Schwartz (2019) for the two vitamin D entries.
Entries seeded before 2026-10-15 are not yet cited. *Overrule by:*
`LabCatalogSeed.sources`.

### The 2026-10-16 handoff

Settled while carrying out the AI tasks of the 2026-10-16 handoff. **None of
these has been confirmed.**

**A fast left open from before yesterday is closed at its own Maghrib.** The
fix for a religious fast nobody re-derived because the app was not opened for
two or more days. Only the one active religious session is closed this way; an
intermittent fast left running is not, because it has no scheduled end and
§11.1 ends it at the next meal. *Overrule by:* the `if let open = …` block at
the top of `FastingCoordinator.refresh`.

**Dish servings are set from Saved meals, by a swipe.** No screen edits a dish,
and Saved meals is the only screen that lists them, so the count is a
"Servings" swipe action there, opening a small sheet. *Overrule by:* moving
`DishServingCountSheet` (`Native/Almanac/NutritionSavedMealsView.swift`) to
wherever a dish editor is built.

**A serving count, when first turned on, starts at 2; it runs 1 to 50.** Two is
the smallest count that changes what one serving is. A dish with no count stays
one serving whole, which is the owner's rule (2026-10-06), and turning the count
off goes back to that. *Overrule by:* `DishServingCountSheet.firstCount` and the
`Stepper` range in the same file.

**The Kitchen test seed takes back serving counts.** It is "authoritative", and
a count left by one UI test would change the 200 g pre-fill another test
expects. *Overrule by:* the `.servings(nil)` loop in `KitchenSeedPlan.apply`.

**Suhoor and iftar times are a distance from the prayer, not a clock time.** Both
are derived from prayer times that move every day, so a clock time would drift
off them. Suhoor: 5 to 90 minutes before Fajr, default §14.2's 20. Iftar: 0 to
60 minutes after Maghrib, default §14.2's 0. Steps of 5. Stored in a new column
(Migration 058, `notification_rule.offsetMinutes`) rather than in
`scheduledTimeHHMM`, which holds a time of day. *Overrule by:*
`NotificationRule.offsetRange(for:)`, or by reading `scheduledTimeHHMM` as an
override in `NotificationPlanner.appendSuhoor` / `appendIftar`.

**An iftar reminder set after Maghrib says when Maghrib was.** §14.2's "Maghrib
has arrived" would be late news 15 minutes on, so the body becomes "Maghrib was
at [time]. Your fast has ended." At 0 minutes the spec's own words are kept.
Suhoor's title says the minutes chosen. *Overrule by:*
`NotificationText.iftarBody(maghribText:)` / `suhoorTitle(fajrText:minutesRemaining:)`.

**A readiness or bedtime time is a fallback, never an override.** §14.2 says
bedtime "falls back to user-set time"; readiness is treated the same way. The
set time is used only on a day with no sleep episode, shift time or (for
readiness) 7-day wake average to go by. A time before 04:00 belongs to the end
of the logical day. When first turned on, the picker starts at 07:00 for
readiness and 22:30 for bedtime. *Overrule by:* the `?? fallbackTime(…)` in
`NotificationPlanner.appendReadiness` / `appendBedtime`, and
`NotificationSettingsView.firstMinute(for:)`.

**"Which fasts do you keep?" is a card on Today, not a screen before the app.**
The owner chose "ask me first" (T02). There is no first-run screen in the app,
and a sheet over the first launch would stand in front of every UI test on a
fresh simulator. Today is the first screen, so the card is the first thing seen;
it stays until answered, and until then Ramadan stays on. *Overrule by:* moving
`FastsQuestionCard` (`Native/Almanac/FastingViews.swift`) into a sheet presented
from `AlmanacApp` while `FastingModel.needsFastsQuestion` is true.

**A backup from before document checksums still restores.** Bundles written
before 2026-10-16 have no `sha256` column in `bundle_files`; their database is
checked and their documents cannot be. A bundle that has the column and a
missing digest is refused as corrupt. *Overrule by:* returning an error instead
of `return` in `BackupService.verifyDocumentChecksums` when the column is absent.

### Kitchen recipes from Wikibooks (2026-10-16)

The owner picked the Wikibooks Cookbook (T04). How it was built was left to
the build; **none of these has been confirmed.**

**Recipes with pork or alcohol are left out.** Eight recipes were dropped
for an ingredient marked `pork` (bacon, ham, pork, pork sausage, lard,
gelatine) or `alcohol` (wine, rum, beer). Almanac keeps Islamic fasts and
prayer times, so a recipe list that offered them by default seemed wrong; it
is a guess about the owner's wishes, not something he said. Vinegar and
vanilla extract are kept. *Overrule by:* `python3 -m almanac_recipes build
--allow-excluded`, or clearing the `exclude` column in
`tools/recipes/ingredients.csv`.

**An imported recipe is an `almanac:` dish, marked by its own source row.**
So logging, serving counts, the ingredient table and the allergen check need
no second path. Its `nutrition_food.licence_group` is `N`, because that column
describes nutrition values, these are reduced on the device from licensed
components, and the column admits only A, B and N. The recipe's own licence
(CC BY-SA 4.0), title, link and revision are in `kitchen_recipe_source`
(Migration 062). This does stretch `N`'s comment ("rows Almanac authors and
owns outright"). *Overrule by:* a new `SourceIdentifier.Namespace` for
imported recipes, which also means widening `requireNative` in
`NutritionDishEditor`, the importer's `namespace <> 'almanac'` rule, and the
`licence_group` CHECK.

**Methods are not shipped; each recipe links to its page.** Only the name and
the ingredient list, converted to grams, are in the bundle. Kitchen picks a
recipe to log, not to cook from, and leaving the text out keeps the CC BY-SA
material small. *Overrule by:* adding the procedure section to `build.py`'s
output and a recipe page in `KitchenRecipesView.swift`.

**A stated serving count is used; otherwise Kitchen asks.** A page's
"Servings = 4" is the author's figure, not an estimate, so it sets the count
on first install (70 of 298). For the rest, the 2026-10-06 rule stands: the
first time one is chosen, "How many servings does this make?", starting at 2
like the Saved meals control (1–50). "Not now" logs the whole recipe as one
serving and asks again next time. A later install never overwrites a count
the person set. *Overrule by:* `WikibooksRecipeBundle.install` (the
`isNew, let servings` line) and `RecipeServingsQuestion` in
`KitchenRecipesView.swift`.

**How a line becomes grams.** Volumes and counts go through one USDA SR
Legacy household measure per ingredient, chosen in `ingredients.csv` (onion:
"1 cup, chopped", 160 g; egg: "large", 50 g). A range is its midpoint. A
seasoning with no amount, a pinch or a dash is set aside, which leaves a
negligible amount of energy out. Any other unreadable line drops the recipe.
The conversions are typical weights, not the author's. *Overrule by:* the
rows of `tools/recipes/ingredients.csv` and the rules in
`tools/recipes/almanac_recipes/build.py`.

**Imported recipes are Kitchen's, not Saved meals'.** Saved meals lists only
the person's own dishes, and "All" in Kitchen lists the person's own recipes
first, then the imported ones, all of them (no limit of 50). *Overrule by:*
the `imported` filter in `SavedMeals.list(excluding:)`, `RecipeFinder.ownFirst`,
and the `limit:` in `NutritionModel.browseRecipes`.

**The credit is one line on every imported recipe, plus a link.** "From the
Wikibooks Cookbook, CC BY-SA 4.0. Amounts converted to grams." under the
recipe's name, a book button that opens its page, and the full statement of
changes on the Attributions page. *Overrule by:* `ImportedRecipeSource.credit`
and `RecipeRow` in `KitchenRecipesView.swift`.

### Regional dishes in the nutrition pipeline (2026-10-16)

Settled while building B2 to B4 of the 2026-10-16 "handoff to 90%".
**Confirmed by the owner on 2026-10-16**: asked to approve the Slice 8 rubric
and these choices, he answered "Approve all". That settles D2 (the rubric as
written), D4 (group N), D5 (4/4/9/7) and D8 (SFDA not used, even as a
benchmark), and keeps D6 and D7 as built. D3 (how many dishes count as full
coverage) is still open. The *Overrule by:* lines stay, to show where each one lives.

**A regional dish is a recipe of reference foods, never typed-in values.** Each
dish lists USDA, CIQUAL or CoFID foods by weight (never AFCD: it is share-alike, `docs/adr/0002`), and its values are that
recipe reduced per 100 g (`calculated_recipe`). A figure copied from a cookbook
or a label has nowhere to go. *Overrule by:* adding a values file to
`tools/nutrition/native/` and reading it in `sources/almanac.py`.

**Native rows use the existing group N (D4).** `licence_groups.csv` already had
"N, Almanac-native, shippable"; no new group was made and Group A was not
stretched. *Overrule by:* the `almanac` row of `dictionary/sources.csv`.

**The cross-check uses general Atwater, 4/4/9/7 (D5).** It is the factor set
AlmanacCore already uses for every calorie figure (`GeneralAtwater`); per-food
specific factors stay a v2 item. *Overrule by:* `qa.general_atwater` and
`GeneralAtwater.swift` together.

**The report flags 15 % and 20 %.** General Atwater more than 15 % from the
components' own summed energy, or more than 20 % from the benchmark, is
reported; neither stops the build. *Overrule by:* `ENERGY_TOLERANCE` and
`BENCHMARK_TOLERANCE` in `sources/almanac.py`.

**SFDA is refused even as a benchmark (D8).** A component or benchmark from a
group that may not ship stops the stage. *Overrule by:* the `elif
dictionary.group_of(namespace) not in shippable` branch in `_reference_values`.

**Household measures are `borrowed`.** "1 plate of kabsa = 350 g" is a typical
weight taken from reference material, not weighed for this dish. *Overrule
by:* the `Portion(...)` line in `canonicalise`.

**The transliteration rides in the English name, in brackets.** "Chicken kabsa
(kabsat dajaj)". The name table admits one name per ISO 639 language and has no
code for Arabic in Latin letters; this way search finds it with no app change.
*Overrule by:* a script-tagged name row, which widens `model._LANGUAGE`.

**Ids and the regional tag.** A dish is `almanac:regional-{dish_id}`, food group
`regional`, so it cannot collide with Kitchen's `wikibooks-` recipes or a
person's own dishes. *Overrule by:* `LOCAL_PREFIX` and `FOOD_GROUP`.

**CSV only.** The owner saves a sheet as CSV; no spreadsheet reader was added.
*Overrule by:* reading the sheets with `xlsx.py`, which the pipeline already has.

**Carbohydrate is not harmonised across sources.** A dish mixing a USDA food
(carbohydrate by difference) with a CIQUAL food (available carbohydrate) gets no
general-Atwater figure, and the report says to draw the components from one
source. *Overrule by:* a total-carbohydrate term in `reduce`.

**Unchanged and recorded here, not decided:** the canonical nutrient set stays
the nine calorie nutrients (D6), and branded foods stay out (D7: USDA Branded
is extracted, not canonicalised).

### Caffeine from logged drinks (2026-10-16)

Built after the Hydration & Caffeine audit (`docs/features/hydration-audit-2026-10-16.md`),
on the owner's go-ahead. How it was built was left to the build; **none of these
has been confirmed.**

**Caffeine figures are typical values, like the rest of the drink catalog.**
Brewed coffee 95 mg and black tea 47 mg per 240 mL, green tea 28, sweetened iced
tea 20; latte and cappuccino 63 (one espresso shot); the makers' stated amounts
for colas (34 to 46 mg a can), Red Bull (80 mg) and Monster (scaled to 355 mL,
120 mg); kombucha 15 and chocolate milk 5. Not read from a cited table, and
labelled the same way as the catalog's other figures. *Overrule by:* the
`caffeineMilligrams:` values in `CatalogDrinks.all`.

**A drink's caffeine goes with the drink.** Resizing the drink scales it,
moving it re-judges it against that day's intended sleep, and deleting the
drink deletes the caffeine row outright (the drink itself is soft-deleted):
the caffeine is derived from the drink, not a record of its own. *Overrule by:*
`HydrationStore.editAmount`, `editLoggedAt` and `delete`.

**With no shift schedule for the day, caffeine is recorded unclassified.** No
fixed bedtime is assumed in its place, as `ShiftScheduleStore.intendedSleepTimestamp`
already chose. *Overrule by:* a fallback sleep time in `HydrationLoggingService.logDrink`.

**A custom drink's caffeine is optional and starts at 0.** "Caffeine (mg,
optional)" on the new-drink form (Migration 064); left blank it is 0, and every
custom drink saved before reads 0, which is what was recorded for it. *Overrule by:* `caffeine_mg`'s default in Migration 064.

**A catalog drink's caffeine is editable; its other figures are not.** "Change
caffeine" on the logging screen sets the person's own figure per serving
(Migration 065, `drink_caffeine_preset`), shown as "Caffeine (your figure)",
and "Use the typical value" removes it. Calories, sodium and sugar stay the
catalog's: §6.2 asks only for editable caffeine presets. Drinks already logged
keep the caffeine they were logged with. *Overrule by:* `HydrationLoggingService.setCaffeinePreset`.

### Apple Health status on water entries (2026-10-16)

Asked for by the owner ("show the not yet in Apple Health status"); the detail
was left to the build. **None of these has been confirmed.**

**"Not yet in Apple Health" shows only once Almanac may write water there.** On
an entry the person logged in Almanac that HealthKit has not received yet. For
someone who never connected Health, nothing is shown: every entry would carry
it, and it would be noise. *Overrule by:* the `model.writesWaterToHealth`
condition in `HydrationDashboardView`.

**A person who connected before is reconnected at launch, with no sheet.** Found
while building the status: HealthKit was hooked up only by tapping "Connect to
Health", so after any relaunch no water synced and a failed write was never
retried. Now, if HealthKit says Almanac may write water, the app reconnects on
becoming active. Water's write permission is the test, because HealthKit hides
read permission; someone who allowed reads but refused water writes still
reconnects by tapping Connect. *Overrule by:* the `canWrite(.water)` block in
`AlmanacApp`'s scene-phase handler.

### Ramadan night hydration (2026-10-16)

Asked for by the owner ("build the Ramadan night hydration"); BRD §6.13 gives
the rule ("hydration target compressed to night with shift-aware cadence") but
not the cadence. **None of these has been confirmed.**

**The day's reminders, same count, spread over the night.** On a fast day the
water reminders an ordinary day would get (wake to two hours before sleep, at
the set interval) are spread evenly between Maghrib and the earlier of two
hours before intended sleep and the next Fajr. The daily target itself is not
changed: it is drunk in fewer hours, so the reminders come closer together.
*Overrule by:* `NotificationTriggerTimeComputer.nightWaterReminderTimes`.

**Every religious fast day, not only Ramadan.** Mondays and Thursdays and the
White Days are the same dry fast, so they get the same night schedule.
*Overrule by:* a Ramadan check beside `religiousFasts.isFastDay` in
`NotificationTriggerAssembler.waterReminderTimes`.

**Shift-aware through the sleep window.** A night-shift worker whose sleep starts
after Fajr keeps reminders until Fajr; someone sleeping at 23:00 stops at 21:00.
Without prayer times for the day and the next, the ordinary schedule stands and
the dry-fast suppression removes the daytime reminders, as before.

### Food provenance on the search screen (2026-10-17)

Slice 8, B5's "provenance" part. **Not confirmed.**

**The source is named on each food search row, after its food group.** In the
words of the source's Attributions entry ("ANSES-CIQUAL French food composition
table 2025"), so the screen and the credits page agree; a regional dish
(`almanac:` row) reads "Almanac". Not on a separate detail screen: there is
none, and the row is where a person chooses the food. The publisher's own
record key (`source_record`) is not shown, for the reason the withheld row
gives for not showing a ref. *Overrule by:* `NutritionFood.sourceName` and the
caption in `NutritionFoodSearchView.row(for:)`.

### The widget's water intent, driven by a test (2026-10-17)

Hydration audit row 14, BRD §6.21. **Not confirmed.**

**`WidgetIntents.swift` is compiled into the app as well as the widget.** A UI
test cannot tap a widget, so a debug-only launch argument
(`-AlmanacRunLogWaterIntent`) has the app run `LogWaterIntent().perform()` once,
the same code the widget button runs, and the test reads the total go up 250 mL.
Side effect: the app now carries the three intents, so iOS can offer "Log 250 ml
of water", "Start fasting" and "End fast" in the Shortcuts app; §6.21 asks for
an architecture Shortcuts can use, so this was kept. *Overrule by:* removing
`WI0000000000000000000001` from the app's sources in `project.pbxproj` (and the
`#if DEBUG` hook in `AlmanacApp.appShell`, and the test with it).

### Health access per feature (2026-10-17)

The owner chose per feature, plus approve all. The grouping and where it is
asked are build calls. **Not confirmed.**

**Five features, asked from Settings.** Water; sleep; workouts and activity
(workouts, steps, active and resting energy); heart rate and HRV; body
measurements (weight, body fat, lean mass, waist). Asked from Settings rows
rather than by a sheet popping up the first time a screen opens: a sheet nobody
asked for interrupts, and the simulator cannot answer one, so it could not be
tested. A feature never connected reads nothing instead of reporting a failed
sync; once any feature is connected, the read domains reconnect on the next
launch. *Overrule by:* `HealthPermissionGroup` in `HealthProvider.swift` and the
HealthKit section of `SettingsView`.

**Sync anchors survive a restore** (spec step 7a says clear them). "Just shoot",
2026-10-17: kept as built. Clearing them re-reads all of Health's history, which
§5.5 says never to do; de-duplication on sample ids already stops a re-read
from duplicating rows. *Overrule by:* `restoreBundle` and
`testRestoreReplacesTargetContentsWithSnapshot`.

### The first regional dishes (D3, 2026-10-17)

The owner: only free, commercially usable data; SFDA and TheMealDB out; "just
shoot" on the rest. So these are build calls. **Not confirmed.**

**Full coverage is 30 dishes (D_full).** Enough for the Gulf staples, the common
Levantine mezze, two breakfasts and two sweets; Slice 8's content line is
25 × dishes ÷ 30. *Overrule by:* the D_full figure in `docs/implementation-status.md`.

**The first 15** (`tools/nutrition/native/`): hummus, mutabbal, tabbouleh,
fattoush, foul medames, falafel, red lentil soup, chicken kabsa, mujaddara,
shakshuka, jareesh, saleeg, harees, shish tawook, luqaimat. Typical home
recipes written for Almanac (a list of ingredients and weights is not anyone's
copyright); every value is calculated from the ingredients, never typed in.

**Every ingredient is a CIQUAL food.** The four sources state carbohydrate on
different bases, and a dish gets a nutrient only when every ingredient has it,
so one source per dish keeps all six. CIQUAL covers every ingredient but three:
no sumac (left out of fattoush), no date syrup (honey in luqaimat, and the name
says so), no short-grain or crushed wheat (basmati and durum wholewheat stand
in). Cooked ingredients are weighed cooked where CIQUAL has them; otherwise the
finished weight (`yield_g`) carries the water taken up or lost, stated per dish
in `notes`. *Overrule by:* `native/*.csv`, then `rebuild_from_bundle.py` (or
`all` on the lake).

**Checked:** every dish is within 15 % of its own ingredients' energy; falafel is
263 kcal per 100 g against CIQUAL's take-away 268; tabbouleh 126 against
CoFID's 119. Hummus (253) and mutabbal (113) are over 20 % below their
benchmarks, which are oil-heavy shop versions; kept.

**Built without the lake.** The cloud session has no `~/ALManac-food-data`, so
the four sources' canonical rows were recovered from the shipped bundle and the
real stages run on them. With no dishes that reproduced the shipped bundle row
for row; with them, the only change is the 15 dishes and the `almanac` source
row. `tool_revision` in `bundle_meta` reads `45d4e81…+dirty` for that reason.

**The person's own dishes are those with a `nutrition_dish` row**, not every
`almanac:` food, or the 15 would have appeared in "my dishes" as editable.
*Overrule by:* `NutritionDishEditor.dishes()`.

### The second 15 regional dishes (2026-12-27)

The owner confirmed 30 dishes as full coverage. **Which 15 has not been
confirmed**, nor have the recipes.

- **The 15:** chicken mandi, lamb machboos, maqluba, thareed, margoog, fried
  kibbeh, musakhan, mutabbaq, molokhia with chicken, okra stew with lamb,
  grilled kofta, koshari, basbousa, chickpea fatteh, sayadieh. Typical home
  versions written for Almanac; every ingredient is a CIQUAL food.
- **Kunafa and stuffed vine leaves were dropped**: CIQUAL has no shredded pastry
  and no plain vine leaf, so both needed a poor stand-in. Chickpea fatteh and
  sayadieh took their places.
- **Left out, not replaced:** dried lime (machboos) and sumac (musakhan). Pita
  stands for regag in thareed and for taboon in musakhan. Each is in `notes`.
- **Molokhia has no benchmark.** CIQUAL's molokhia dish is an oil-rich beef
  version (189 kcal per 100 g against 85 here), not the same dish.
*Overrule by:* `tools/nutrition/native/*.csv`, then `rebuild_from_bundle.py`.

**Checked:** each dish is within 15 % of its ingredients' energy; kofta is 250
kcal per 100 g against CIQUAL's 234. With `--no-dishes` the rebuild matched the
shipped bundle row for row; with them, the only change is the 15 dishes. It was
built from a clean commit, so `tool_revision` no longer ends in `+dirty` (audit
item S-13).

### Scoring the 2026-10-17 merge

Three calls made in scoring `da1da96` (`docs/implementation-status.md`, "the
other session's work scored"). **None of these has been confirmed.**

- **D_full = 30 is used for Slice 8's content line**, as set in "The first
  regional dishes" above. 15 dishes → 12.5 of 25. *Overrule by:* naming D_full;
  at 50, Slice 8 is 82, not 87.
- **The search row's source line counts as the provenance line.** The handoff
  named "the dish screen's provenance line" (10 in-app points). The gap was
  that no view showed a food's source; the search row now does, and the dish
  screen still does not. *Overrule by:* "provenance means the dish screen",
  and Slice 8 drops 10, to 77.
- **App Intents score 1 of 3.** Only `LogWaterIntent` is run by a test, so
  +5 × 1 ÷ 3, rounded down to +1, not +5. *Overrule by:* "one intent driven
  is enough", and Slice 12 rises to 85.

### Failed UI tests run once more (2026-10-17)

The UI suite runs with `-retry-tests-on-failure -test-iterations 2`. Over
2026-10-17, each run failed one or two of 108 tests on XCTest's own timeouts:
"Timed out while acquiring background assertion", "Timed out while evaluating
UI query", a launch timeout. It was a different test each time, and each test
passed on the other run of the same commit. The owner accepted one retry for
a dropped tap ("Yes I accept") and asked for the pull-request failure to be
fixed. This extends that one retry to the whole suite. A real failure fails
both tries and the job stays red. "Summarise failures" now runs on every run,
so a test that passed only on its retry is still listed.
**None of these has been confirmed** as a suite-wide rule.
*Overrule by:* removing the flag from the "Test" step in `.github/workflows/ci.yml`.

### Exercise library: free-exercise-db and wger (2026-10-19)

**Confirmed by the owner, 2026-10-19:** free-exercise-db is the primary
exercise source and wger the secondary; "use Free Exercise DB (I accept the
risk)" — the risk being that its publisher does not say where its photos and
text come from (`docs/exercise-sources.md`, "Licence check, 2026-10-19").
*Corrected 2026-12-31:* the photos' first publisher does say it, in wrkout's
`CONTRIBUTING.md` since 22 August 2020: they were taken from the internet. The owner
withdrew the acceptance for the photos, and they are gone; the exercise data stays
(see "Exercise pictures", 2026-12-31).
**Confirmed:** one record per real exercise across sources, every source's
attribution kept, conflicts kept with both values and logged.

How the build applies that (`tools/exercises`); **none of these has been
confirmed:**

- **workout-guide's rows are never rewritten.** People's logged sets point at
  them, so when another source matches one, that row stays the record and the
  other source is recorded against it (`exerciseSource`, Migration 066). No
  two workout-guide rows were found to match, so none had to be kept apart.
- **A record shows its base row's values**: workout-guide's, else
  free-exercise-db's. The other sources' values are kept beside it, not
  shown. That is a fixed rule, not a choice per conflict; the 34 conflicts are
  listed in `docs/features/exercise-merge-log.md` for review.
- **"Unsure" is merged only when the names differ by no variation word.**
  "Bench Press - NB" merges with "Bench Press"; "Incline Bench Press",
  "Weighted Push-up" and "Seated Calf Stretch" against "Seated Hamstring and
  Calf Stretch" do not. A row that states no equipment takes the one its name
  says ("Biceps Curl With Cable" is a cable curl).
- **wger-only exercises are held.** Their images are on wger.de, which the
  build session could not reach; 679 groups with no shippable graphic are
  listed in the merge log, not shipped.
- **free-exercise-db's first photo only**, scaled to 512 px wide (19 MB for
  783 exercises).

*Overrule by:* the merge log's rule in `tools/exercises/almanac_exercises/build.py`
(`VARIATION`, `NEUTRAL`, `UNSURE`), then `python3 -m almanac_exercises build`.

### Open Food Facts products (2026-10-19)

**Confirmed by the owner, 2026-10-19:** "Use Open Food Facts" for packaged
products and barcodes, with its ODbL attribution and share-alike obligations
checked first (`docs/features/open-food-facts.md`). This overrides the
technical spec's "group C never ships".

How it was built (`tools/openfoodfacts`); **none of these has been confirmed:**

- **Gulf products only.** Countries include Saudi Arabia, the UAE, Kuwait,
  Qatar, Bahrain or Oman, and the product has a name and energy, protein, fat
  and carbohydrate: 3,514 records from 33,938 Gulf products (most of the rest
  have no nutrition at all). The whole export with nutrition is about 2.2
  million products, too large to ship in an app.
- **Its own file, read in place, never the reference.** `open-food-facts.sqlite`,
  released under the ODbL, is opened read-only; nothing is copied into the
  person's database, so backups stay the size they were. Group C stays
  unshippable inside `almanac.sqlite`.
- **Not merged with reference foods.** A branded product and a generic food
  are different items, and merging would carry ODbL data into the reference.
  Duplicates are merged within Open Food Facts only (barcode, or brand + name
  + nutrition); the record shows its most recently edited member.
- **No Arabic names and no allergen data yet.** The CSV export carries one
  name per product; Arabic names and allergen tags are in the 13 GB JSONL
  export. The allergen filter works on product names, as for every food.
- **No barcode scanner.** Search finds a product by its barcode number; a
  camera scanner is a separate feature nobody has asked for yet.

*Overrule by:* `GULF` and `check` in `tools/openfoodfacts/almanac_off/build.py`,
then `python3 -m almanac_off build`.
### Food data: USDA SR Legacy and FNDDS, one record per real food (2026-10-19)

**Confirmed by the owner, 2026-10-19:** USDA FoodData Central Foundation and
SR Legacy for core nutrient values, FNDDS for food codes and portion weights;
one record per real food across all sources, every source's attribution kept,
conflicts kept with both values and logged, reviewed once at the end
(`docs/food-sources.md`, `docs/features/food-merge-log.md`).

How the build applies that; **none of these has been confirmed:**

- **One namespace for the three USDA data types**, `usda:<fdc_id>`, each
  food's own code (NDB number, FNDDS food code) in `source_record`. They are
  one publisher's one download under one licence.
- **FNDDS values without a derivation code are `calculated_recipe`**; SR
  Legacy values without one are `measured`, as Foundation's are.
- **FNDDS and SR Legacy portions are named in the publisher's words** ("1 cup",
  "cup, chopped"); an FNDDS portion with no amount is one of the portion its
  description names.
- **A merge is a search-time map, not a rewrite.** Every member keeps its rows,
  values and licence; the search lists the record (USDA first, then CoFID,
  CIQUAL) and finds it by any member's name (Migration 067). A logged
  food keeps pointing at the row that was logged.
- **An FNDDS food is its only ingredient only when the numbers agree**
  (2026-12-27, found in review). USDA makes "Shrimp, dried" (250 kcal) from canned
  shrimp (100 kcal), and the search showed only the canned one. 19 of 1,402 such
  links were wrong this way and are gone. Fifteen more join a cooked food to the
  raw one with values that agree ("Spinach, cooked, as ingredient", 33 kcal, and
  "Spinach, raw", 23): kept, by the rule "same, or unsure: merge". *Overrule by:*
  `code_links` in `merge.py`.
- **"Unsure" is narrow.** Names may differ only by neutral words ("fresh",
  "average", "standard"…) with agreeing nutrient profiles. A name-overlap
  threshold was measured first on the shipped bundle and merged sirloin with
  fillet, black beans with cannellini and prunes with and without sugar, so it
  was dropped. Same names are merged unless their energy differs by more than
  half (owner, 2026-10-22): "Coconut milk" at 22 kcal (the drink) and 199 kcal
  (the canned cream) stay two records, as do instant coffee, fresh sage and
  raw shallots. Each food is compared with the group's median and never for
  under 25 kcal, so one outlying analysis (CoFID raspberries at 25 kcal) or
  two near-zero waters do not split a group. The 59 records whose members
  still disagree (honey at 278, 288 and 331 kcal) are in the log.
- **Almanac's own dishes are never merged.**

*Overrule by:* `NEUTRAL`, `TOLERANCE`, `APART`, `BASE_ORDER` in
`tools/nutrition/almanac_nutrition/merge.py`, then `python3 -m almanac_nutrition merge`.

### Backup encryption (2026-10-22)

**The owner overruled the 2026-10-20 entry below: "add encryption to the
backups" (in chat, 2026-10-22).** Built as that entry's *overrule by* named it:
passphrase encryption, in `BackupEncryption` (AlmanacCore) and `BackupView`.

- **What is encrypted:** every backup that is *shared*. "Share latest backup"
  asks for a passphrase twice (8 characters at least), encrypts the container,
  zips it, and only then opens the share sheet. No unencrypted copy is offered
  any more, and the unencrypted `.zip` twins earlier versions left in the
  backups folder are deleted.
- **What is not:** the containers in the app's own backups folder. They sit in
  the app sandbox under iOS file protection, beside the live database, which
  is not encrypted either; a key for them would live on the same phone.
- **The passphrase is never stored** — not in the database, the Keychain or the
  file. A forgotten passphrase loses that shared file; the sheet says so.
- **Import** recognises an encrypted file (raw or inside a `.zip`) and asks for
  its passphrase before anything is validated or adopted. Unencrypted backups
  made before this still import.
- **Format:** ChaCha20-Poly1305 with the header authenticated, key from
  PBKDF2-HMAC-SHA256 (600,000 iterations, 16-byte salt). CryptoKit and
  CommonCrypto on the phone, as the technical spec's stack table names; a
  plain-Swift copy (`PortableCrypto`) exists only so Linux CI tests the format,
  and both are pinned to the RFC test vectors. Layout in `BackupEncryption.swift`.

**Confirmed by the owner, 2026-11-01:** encrypting shared copies only rather
than the local ones too; the 8-character minimum; no "share without
encryption" option. This closes BRD §8's "export encryption" item: every copy
that leaves the phone is encrypted. *Overrule by:* asking for local backups to
be encrypted too, or for an unencrypted share.

### Backups (2026-10-20)

*Superseded on 2026-10-22 by the entry above; kept for the record.*

**Decided by the owner (in chat, relayed by the 2026-10-20 handoff): backups
will not be encrypted.** This closes the audit's open question "Backups are not
encrypted" (`docs/audit-2026-10-19.md`, "Found and left for a decision"). A
shared backup `.zip` keeps holding lab results, vitals and the rest in plain
form, so where a person puts it decides who can read it.

One reading of it is mine, not the owner's. **None of these has been
confirmed.** The decision is for now. BRD §6.18, §6.19 and §8 still list export encryption as a
before-public-release item, and this entry does not remove it from that list.
*Overrule by:* asking for passphrase-encrypted backups (a change to
`BackupService` and `BackupView`), or by striking export encryption from BRD §8.

**Backups need a valid email: owner's answer, 2026-10-20.** Asked which
sign-in counts (the phone's Apple ID, or an account inside Almanac), the owner
answered "Both", then "As long as the user is registered with a valid email".
Asked whether an Almanac account means one on this phone only or an online
one, the owner answered "I don't know what to answer".

How it was built (Migration 068, `ProfileEmail`, `ProfileView`, `BackupView`).
**None of these has been confirmed.**

- **The email lives on this phone only.** No account, no server, no message
  sent: BRD §1 principle 5 ("no accounts, servers") stands. *Overrule by:*
  asking for an online account, which is a new architecture decision (a server,
  its cost, and a change to principle 5).
- **"Valid" means well formed**: one `@`, something before it, a domain with a
  dot, no spaces. A phone cannot prove an address exists without sending it
  mail. *Overrule by:* asking for a confirmed address (needs a server).
- **"Registered" means the email is saved, not `registeredAt`.** The app has
  no first-run registration screen: `ProfileStore.markRegistered` exists and
  nothing in the app calls it, although "Registration" above describes a
  flow. Requiring `registeredAt` would lock backups for everyone. *Overrule
  by:* building the registration flow and adding `isRegistered` to
  `UserProfile.mayCreateBackup`.
- **Only creating a backup is gated.** Importing and restoring are not, so a
  new phone can restore before it has a profile of its own, and the restored
  profile brings its email back. *Overrule by:* gating restore in `BackupView`.
- **The Apple ID is not checked.** Reading whether the phone is signed in to
  iCloud needs an iCloud entitlement the app does not have, and the owner's
  second answer named only the email. *Overrule by:* asking for it.
- **The four new Arabic strings are drafts**, not reviewed by a native speaker.

### Scoring the 2026-10-20 re-score

**None of these has been confirmed.**

- **Training held at 98** although `testEquipmentVariantPickerOffersTheFiveAnswers`
  failed once in run 39443200247 and passed on its retry ("exercise 1 is missing
  from the catalog"). Readiness was lowered on 2026-10-17 for a test that failed
  twice; this is one failure since `02ebecb`, in the test reaching a row of a
  1,085-row list rather than in the feature. *Overrule by:* treating it as the
  Readiness case was treated, which takes Training's last increment off until
  the picker test is diagnosed.
- **App Intents are scored 3 of 3, +5 in all** (Slice 12 at 85), by the formula
  of "Scoring the 2026-10-17 merge", not the handoff's estimate of +2.
  *Overrule by:* naming a different split.

### Shifts on Profile, saved patterns and night runs (2026-11-01)

**Decided by the owner, 2026-11-01:** each night of a run takes 3% of the
readiness score, capped at 15% until the person sets their own cap; a run
length is 3 nights unless the pattern sets one; a night-shift session is one
band easier and 20% shorter. Where these are built: `docs/features/readiness.md`
("Runs of night shifts") and `docs/features/notifications.md` ("Added
2026-11-01").

Choices made in building it (PR #24). **None of these has been confirmed.**

- **A one-day entry wins over a saved pattern**, and keeps the pattern's shift
  as a note. This follows the shifts-profile spec and contradicts wayfinder
  decision 19. *Overrule by:* changing the manual-override branch of
  `SavedShiftPatternStore.write`.
- **A saved pattern never rewrites a day before today**: not its shift, and not
  the note on a past one-day entry, which keeps naming the pattern that ran
  then. A rotation entered over a pattern keeps its days. *Overrule by:* moving
  the past-day guard in `SavedShiftPatternStore.write`.
- **Only `.night` days count** toward a run and get the training change.
  Evening shifts do not. *Overrule by:* widening `NightRunStore.night(on:)` and
  the training check.
- **One cap for every pattern**, not one per pattern. *Overrule by:* moving
  `nightRunCapPercent` from `shift_schedule` to `saved_shift_pattern`.
- **Both shift reminders default to 18:00** and neither is suppressed by any
  Appendix B axis. *Overrule by:* `NotificationPlanner.defaultShiftEveningMinute`
  and `NotificationSuppressionMatrix`.
- **The usual mood compares whole numbers**, with no margin of its own. 6.4
  rounds to 6, so a logged 7 is "higher". *Overrule by:* giving
  `ShiftMoodExpectation.compare` a margin.
- **Switching "Shift pattern ends" refreshes the running pattern at once**,
  from every screen that can switch it. It was a fix for a pattern starting a
  period late, not a choice between behaviours, and is recorded here because
  it changes what the Reminders screen writes.
- **The new Arabic strings are machine drafts**, not reviewed by a native
  speaker.

Follow-up review, 2026-11-09: activating a backdated pattern also leaves
previously unrecorded historical days empty; its original anchor still controls
its weekly/monthly phase. The readiness cap is reachable for one-day shifts and
rotations without creating a saved pattern. Saving in the shift editor now
reconciles reminders immediately rather than waiting for foreground.

### Finding an exercise: body area, muscle, exercise (2026-12-24)

**Asked by the owner, 2026-12-24:** "Add filters and sort by. Let users drill
down into muscle groups, e.g. arms > biceps > preacher curl." The plan is
`docs/superpowers/plans/2026-12-24-training-organisation.md`.

Choices named in the owner's handoff. **None of these has been confirmed in
the running app.**

- **Equipment is a filter, not a level.** This changes the 2026-09-26 layout
  "muscle, then method" (`docs/features/owner-decisions-2026-09-26.md`, item
  10). It is now a filter and the line under each name. *Overrule by:* adding
  an equipment page between the muscle page and its list.
- **Preacher curl variants stay separate rows**, one for each record in the
  catalogue. *Overrule by:* merging them, which needs a rule for whose history
  a merged row shows.
- **The broad labels "Back" and "Legs" stay under their own names**, beside
  the exact muscles in the same body area. *Overrule by:* re-tagging those
  exercises in the catalogue's source data.
- **An exercise that works a muscle second is listed apart**, under "Also
  works ...", below the ones that work it first, and is not in the count.
  *Overrule by:* joining `ExerciseResults.primary` and `.secondary`.

Choices made in building it. **None of these has been confirmed.**

- **"Done before" means what the training load already calls performed**:
  any recorded result, a run timer, or an effort rating
  (`WorkloadComputer.wasPerformed`). A planned row nobody filled in does not
  count, and is not in the exercise's own history either. *Overrule by:*
  changing `WorkloadComputer.wasPerformed` and `performedSQL` together: today's
  load and "Planned" use the first, the two queries the second.
- **Within a day, "Recently done" goes by when each exercise was last saved**,
  the latest first: the date alone would tie them. Correcting an exercise
  logged earlier that day therefore moves it to the top. *Overrule by:*
  changing the order in `ExerciseUsageStore`'s query.
- **Search results and "Recently done" name the main muscle after the
  equipment** ("Cable · Upper Back"), because the catalogue has two "Face Pull"
  with Cable and two "Inchworm" with Bodyweight. A muscle's own page does not.
  *Overrule by:* dropping `showsMuscle: true` in `ExerciseLibraryView.swift`.
- **An area with one muscle opens its list at once** (Chest, Core, and Other,
  which holds only Mobility in the shipped catalogue), with no page holding a
  single row. *Overrule by:* removing the one-muscle case in
  `ExerciseLibraryView.swift`.
- **The sort is remembered; the filters are not.** Leaving a muscle's page
  clears them. *Overrule by:* storing `ExerciseFilter` as the sort is stored.
- **A muscle name the app does not know goes under Other**, so an exercise
  never disappears. *Overrule by:* adding the name to `BodyRegion`.
- **The Training screen is ordered by purpose.** After today's load and today's
  rows come "Workouts" (Start workout, Start from a template, Templates) and
  then "Library" (Browse exercises, Training history). The footer about muscle
  and method is gone. *Overrule by:* reordering the two sections in
  `TrainingDashboardView.swift`.
- **The log form saves only the fields the chosen exercise shows**
  (2026-12-25). What was typed for an earlier choice stays in the form, so
  changing back shows it again. *Overrule by:* `BoutActuals.shown(for:)`.
- **The new Arabic strings are drafts**, not reviewed by a native speaker.

### Body figure (2026-12-26)

**Body figure**:
The grey, headless body on the Body circumferences screen, drawn from the
person's own readings on a chosen date. An estimate, never a picture of them.
_Avoid_: avatar, model, scan, mannequin

**Body type**:
One of six starting shapes (lean, average, muscular, skinny fat, higher body
fat, much higher body fat) the person picks. It shapes only the parts they have
not measured, and changes only when they choose.
_Avoid_: somatotype, build

**Estimated part**:
A part never measured by the chosen date, guessed from sex, height, weight and
body type. Drawn lighter grey and called "Estimated". Not a **Last measured**
part, which is an earlier reading still in use.
_Avoid_: predicted, calculated, default

**What if**:
A preview of a body the person does not have yet. **Not in version 1.**
_Avoid_: goal body, simulation

Choices made while building it (details in `docs/features/body-figure.md`):

- **The three-month reminder is planned at once**, not held to the planner's 48
  hours, or it would never reach someone who stopped opening the app.
  *Overrule by:* `NotificationPlanner.circumferenceReminder`.
- **The older body is a line drawn over the picture**, so it still shows where
  it was smaller than today's.
- **Tapping one side of the figure with side tracking off logs one reading for
  both sides**, and the sheet says so.

### Weighing

**Meter fraction**:
How far a reading has travelled from the oldest reading in the window towards a
target, as a fraction of travelled-plus-remaining. `nil` when there is no target,
no reading, fewer than two readings, no span, or the target is met — five
distinct reasons, none of which is "0%".
_Avoid_: progress, completion

### Finishing the merge of PR #30 (2026-12-27)

The owner approved merging #30 once every check passes. **None of these build
calls has been confirmed.**

- **The Today prototypes' 13 untranslated strings got draft Arabic**, and the
  three unlabelled switches now carry "Recovery day" for VoiceOver. This is what
  failed "xcodebuild (app + widget)" on 2026-11-21: the app compiled; the
  "Untranslated strings" step did not pass. The Arabic is a machine draft, not
  reviewed by a native speaker. *Overrule by:* editing the keys in
  `Localizable.xcstrings`, or deleting `Native/Almanac/Prototypes/`.
- **Pull requests that were waiting on each other are tested stacked**: each
  branch merges the one before it, so its checks run on the exact tree `master`
  will hold after the merge. Nothing merges until its own checks are green.
  *Overrule by:* asking for one pull request at a time.
- **Deleting an exercise from today names that exercise.** The question said the
  whole session and every exercise in it would go, but only the one row does.
  The Arabic is an unreviewed draft. *Overrule by:* the confirmation in
  `TrainingDashboardView`.

### Finishing the body figure (2026-12-27)

The owner approved merging it once every check passes. **None of these build
calls has been confirmed.**

- **Setup answers are saved together or not at all** (`BodyFigureStore.completeSetup`).
  Before, a failure on a later answer kept the earlier ones, so setup reopened
  asking for less than it had failed to save. *Overrule by:* taking the
  transaction out of `completeSetup`.
- **Every screen that lists circumference readings asks before deleting one.**
  PR #30 added the question to Body circumferences; the new "See all" screen
  deleted at once. Both now share `confirmsCircumferenceDelete`. *Overrule by:*
  `AllCircumferencesView`.
- **The figure corrects the day's latest reading only if it was typed.** When
  Apple Health measured last, a new value is a new reading: correcting an older
  one would leave the figure showing Health's. *Overrule by:* `logFromFigure`.

### Building the Diet Profile (2026-12-27)

The owner approved the spec with the changes marked in
`docs/features/diet-profile.md`. **None of the build calls below has been
confirmed.**

- **A training day's level is minutes × effort** (`TrainingTier.of`): under 225
  light, under 450 moderate, under 1,200 high, then very high; no effort counts
  as 5; at most one level away from what the minutes alone give. *Overrule by:*
  the limits in `TrainingTier`.
- **Planned training is typed in for the day** (minutes and an effort), because
  the app has no planned session with a length. It counts until something with a
  duration is logged, and not at all once the day is over. *Overrule by:*
  reading `PlannedTrainingStore` from the program instead.
- **An exercise logged on its own counts by its own time and effort**, a
  repeated one each time, because "Log an exercise" makes a session with
  neither. A session with its own minutes is not added to. *Overrule by:*
  `WorkoutBoutStore.timeAndEffort(of:)`.
- **Carbs from a food with no fiber figure are shown in full, with "or less"**,
  since some of them may be fiber. The least they can be is kept beside the
  number, for whatever judges the day. *Overrule by:* `IntakeAmount`.
- **The goal weight is the snapshot's existing `target_body_weight_kg`**, the
  same number Body composition shows as the weight target. *Overrule by:* a
  separate column, if the two should ever differ.
- **Calories stay as worked out when the goal was saved.** Only the
  per-kilogram targets follow weigh-ins, from the day after each one. *Overrule
  by:* `TargetReader.targets`.
- **A performance goal counts both sides**, like maintaining. The owner named
  only the other three. *Overrule by:* `GoalKind.calorieDirection`.
- **A raise goes on top of the person's own calorie number too**, because the
  training needs the same carbs either way; their own smaller carb number stops
  it. *Overrule by:* `DietCalculator.targets`.
- **Changing a goal also changes a diet waiting for tomorrow**, and leaves it
  waiting. Choosing a diet today replaces the one waiting. *Overrule by:*
  `TargetPlanner.change`.
- **The commit step asks about own carbs, protein and fat, not own calories.** A
  diet never sets calories, so there is nothing of its own to put in their
  place. Stopping a diet drops the three and records it. *Overrule by:*
  `TargetPlanner.ownTargets(against:)`.
- **A fast day's food is counted from Maghrib to Fajr**, so suhoor belongs to
  the fast it closes and no meal counts twice. *Overrule by:* `DayIntakeReader`.
- **Own calories must be 500 to 10,000**, own grams up to 2,000, a weight 25 to
  350 kg: limits against typing mistakes, not advice. A minimum age is still
  open with the lawyer. *Overrule by:* `GoalEditorView`, `OwnTargetsView`.
- **Goal and diet sits in Settings, under Profile, and is linked from
  Nutrition.** *Overrule by:* `SettingsView`, `NutritionQuickEntryView`.
- **The registration gate named above is not built anywhere**, so the calorie
  target is not locked behind it either. *Overrule by:* building the gate.
- **The DASH answer about sodium was changed.** The draft said Almanac tracks
  it; the food data has no sodium. *Overrule by:* adding sodium to the food
  bundle.

### The Nutrition ring's limits (2026-12-27)

The owner decided that each person sets the limits, with no ring until they do.
**None of the build calls below has been confirmed.**

- **Too much is judged at any hour; everything else waits for the end of the
  day.** Before 04:00, or the end of a fast day's night, the ring shows "Day
  still open" unless something is already over its limit or a minimum is already
  reached. So a day with calories to stay under can only turn golden once it is
  over. *Overrule by:* `NutritionRingReader.verdict`.
- **A food without a number for a value stops that value being judged**, unless
  what is known is already over the limit. The value says "Not enough data" and
  is left out; the other values still decide the ring. Many foods have no fiber
  figure, so counting fiber as zero would fail most days. *Overrule by:*
  `NutritionRingReader.verdict` and `worst(of:)`.
- **A missing fiber figure is never held against net carbs.** Too much is judged
  on the least they can be, and a limit is kept if even the most they can be
  keeps it. Between the two the value says "Not enough data". *Overrule by:*
  `NutritionRingReader.verdict`.
- **Limits are one pair for all five values**, between 0 and 100 percent, off
  larger than hit. *Overrule by:* columns per value in `nutrition_ring_limits`.
- **New limits count from today**, for all of today. Days before the first
  setting have no ring. *Overrule by:* `NutritionRingLimitsView.save`.
- **Nutrition is left out of a golden day only while there are no limits.** With
  limits but no goal, or nothing logged, the day is not golden, as before.
  *Overrule by:* `ActivityRingDay.isGolden`.
- **A fast day's ring counts food from Maghrib to Fajr**, like the targets, so
  suhoor shows on the day of the fast. Hydration still uses the 04:00 day.
  *Overrule by:* `DayIntakeReader`.

### The "Calorie target met" badge (2026-12-27)

- **Insights shows yesterday's badges under today's.** A target to stay under is
  met only when the day is over, so a card showing today alone would never show
  this badge to someone losing weight. **Not confirmed by the owner.** *Overrule
  by:* removing the "Yesterday" section in `InsightsView`.
- **"Nutrition targets met" keeps its old rule**: calories, every other target
  and hydration, all on the same day. It can appear for the first time now that
  the first two are real. *Overrule by:* `AchievementEngine.badges(for:)`.

### Workout calories (2026-12-27)

The owner asked for one estimate built from Apple Health, a heart rate formula,
and weight and time. The design, with every number's source, is in
`docs/features/training.md`. **None of these calls has been confirmed.**

- **"All combined" means the best source available, not a sum**, in the order
  the owner listed them. *Overrule by:* `WorkoutCalorieEstimator.calories(for:)`.
- **All three give active calories**, above rest, because Apple's figure does.
  *Overrule by:* the two places that take rest off in `WorkoutCalories.swift`.
- **An exercise logged on its own uses its own time and effort**, and shows
  nothing if any exercise in that session has no time. *Overrule by:*
  `WorkoutBoutStore.timeAndEffort(of:)`.
- **Effort below 5 shows no calories.** WHO and the CDC give no figure for light
  activity. *Overrule by:* `WorkoutCalorieEstimator.mets(effort:)`, with a source.
- **The heart rate formula is not used below 110 bpm**, under 19 or over 53, or
  outside 47 to 116 kg: it was never tested there, and at a resting pulse it
  reads three times too high. The workout then goes by effort. *Overrule by:*
  the limits in `Keytel2005`.
- **Heart rate is the average typed in for an exercise.** Almanac does not ask
  Apple Health for heart rate during workouts, which would be a new permission
  for a case that is rare: a workout with heart rate but no calories. *Overrule
  by:* adding `.heartRate` to `HealthKitProvider`.
- **Effort can be set on any workout in Training history, imported ones too.**
  It is how the workout felt, which no watch records. It also moves a
  Carb-Periodized day's level. *Overrule by:* `sessionSection`.
- **A hand-logged workout that is probably the imported one shows no calories**,
  so nothing is counted twice. *Overrule by:* `isLikelyImported`.
- **Workouts already imported are read from Health again, once**, to pick up
  their calories. Nothing is deleted. *Overrule by:* not possible once shipped.

### The privacy notice (2026-12-27)

Checked line by line against the code. Two statements were wrong: the in-app
screen said location is used once, when asked (automatic mode also takes one fix
each time the app opens), and both named a page that is now called Data Sources
& Licenses. The body figure, goal and diet, workout calories and widgets were
missing. The privacy manifest needed no change: nothing is collected.

- **How people hear about changes:** a note at the top of Settings until they
  open the notice. **Proposed wording and behaviour, for the owner and a lawyer.**
  Raise `PrivacyNotice.version` to show it. *Overrule by:* the "Changes" section
  of `docs/PRIVACY.md` and `SettingsView`.
- **The web page is generated** from `docs/PRIVACY.md` by `tools/privacy_page.py`
  into `docs/web/privacy.html`, marked as a draft and "noindex". Nothing is
  online, and the repository has no Pages site. *Overrule by:* deleting both.
- **Still in brackets, for the owner:** publisher name, address and contact, and
  the minimum age. The web address is not chosen either.

### Faults found in review, #45 and #47 (2026-12-27)

Five review comments on the pull requests were real, and are fixed with tests
that failed first. **None of the choices below has been confirmed.**

- **Net carbs a source states are used when it gives no fiber figure**, about
  1,340 foods, nearly all from CoFID. They are also shown as the least the total
  can be, "or more". *Overrule by:* `DayIntake.add(_:grams:)`.
- **A workout in a fast's night counts for the day of the fast**, like the food
  eaten then. Only one with a start time can be placed; any other keeps its
  date. Training history still shows the logged date. *Overrule by:*
  `DayIntakeReader.sessions(on:)`.
- **A workout logged by hand after Health had imported it counts once in the
  training level**, with the imported minutes and the effort typed for either.
  Only overlapping times say it is the same one, so a workout with no times
  still counts, though its calories stay hidden (`isLikelyImported`): dropping a
  real second workout would lower that day's carbs. *Overrule by:*
  `TargetReader.load(of:)`.
- **After side tracking is switched, a value typed on the figure is a new
  reading** if the last one that day was taken the other way. *Overrule by:*
  `logFromFigure`.

Two comments were left as they are. A strength workout logged with no time does
not replace the day's plan, because the plan is then the only number there is
(see "Planned training" above). Meals dated only to a month or a year are placed
at its start, but nothing in the app writes one.

### Scoring the last 70 points (2026-12-27)

**Confirmed by the owner:** the points per phase for the ten new rules (46 in
all), and 30 dishes as full coverage. **Not confirmed:**

- **What has to happen for each point is worded from the completion board.**
  *Overrule by:* "Counts when" in `docs/implementation-status.md`, 2026-12-27.
- **Nothing counts before it is on `master` with its test passing**, as in every
  re-score before this one, so the score stays 1,130. *Overrule by:* the same
  section.
- **The Diet Profile and the ring are 2 points each.** Nutrition had 4 left and
  the board already split them this way. *Overrule by:* the same table.

### Merging #45 to #49 together (2026-12-28)

**Confirmed by the owner:** #49 was merged on its own, which brought #45 to #48
in with it, because it contains all four. It had passed both of its full runs at
the commit that was merged (45688ad), and `master` then held exactly that tree.
Each of the other four had passed one of its two full runs; the second was
cancelled with the owner's agreement.

- **The cancelled runs were force-stopped.** After an ordinary cancel each went
  on to its Arabic pass and kept a Mac that `master`'s screen tests need next.
  *Overrule by:* rerunning 52159381847, 52159385720, 52159400325 and 52159405140.
- **The re-score waits for the full run on `master` itself** (52211193091), even
  though the same tree had already passed twice in #49, because the rule says "on
  `master`". *Overrule by:* "The rules" in `docs/implementation-status.md`,
  2026-12-27.

### The recovery-day retry, the iPhone checks and the clinical review (2026-12-28)

**Confirmed by the owner:** the recovery-day screen test loses its own retry. The
owner was given the choice with the evidence of 2026-12-27 (152 taps in 38 full
runs, none retried, the October cause not shown) and said to do it. If the tap
drops again, the test now fails on that try and shows in the run's summary; CI's
one retry for any screen test still applies.

- **"Passes without its own retry" is met by a full run on `master` with the
  retry gone**, not by the earlier runs that never used it. *Overrule by:* "The
  rules" in `docs/implementation-status.md`, 2026-12-27.
- **The iPhone checks now say what counts as a pass**: a reminder within a minute
  of its time, Fajr and Maghrib within 2 minutes of the usual timetable, two
  quarter hours without a water reminder in a dry fast, and the last 7 days of
  workouts and sleep each once on a new phone. The rules name the checks but not
  these limits. *Overrule by:* `docs/device-checklist.md`.
- **The clinician gets one document, outside the repository**, with each rule
  beside its English and Arabic sentence, eight open questions and the approval
  record. `docs/features/digestion-advisory-review.md` stays the reference, and
  nothing in the app changes until a signed record exists. *Overrule by:* that
  file's "Approval record".

### The re-score and the build on the owner's iPhone (2026-12-28)

**Confirmed by the owner:** copy the phone's data to the iMac as the backup, test
the upgrade on a copy, install if it passes; and delete the test copies after.

- **1,159 counts from the run on `master` itself** (52211193091, green on its
  first try). The Body & Wellness points rest on a written record, as the rule
  says. *Overrule by:* the 2026-12-28 table in `docs/implementation-status.md`.
- **A build that cannot reach the shared folder is never installed.** Profiles
  made by `xcodebuild -allowProvisioningUpdates` listed no App Group, and
  `REGISTER_APP_GROUPS=YES` did not change that; ticking the group under Signing
  & Capabilities in Xcode did, for the app and the widget. Without it the app
  falls back to an empty database and the records look lost. *Overrule by:*
  `Native/Almanac/AppGroupDatabase.swift`.
- **Xcode writes the team ID into `project.pbxproj` when that is done**, so it is
  done in a worktree nothing is committed from. *Overrule by:* setting the team
  in an untracked `.xcconfig`.
- **The first-opening freeze does not take points away.** No rule in the table
  names it, and the data arrived whole. *Overrule by:* "The rules" in
  `docs/implementation-status.md`, 2026-12-27.

### The switch press in the screen tests (2026-12-29)

- **A test holds a switch for 0.2 s instead of tapping it.** XCTest's `tap()`
  lasts 50 ms and can reach a busy app shorter still; iOS's own switch ignored 8
  of 142 such taps on an iPhone Air simulator and none of 90 held for 0.1 s or
  longer. Neither where the switch sat nor scrolling just before made a
  difference. *Overrule by:* `tapSwitchControl` in
  `Native/AlmanacUITests/UIScrollSupport.swift`.
- **The change is in the shared helper, not only the body figure's tests.** It is
  the same system switch everywhere, and the side-tracking switch lost 2 of 62
  taps on GitHub too. That test's own second tap stays for now. *Overrule by:*
  the same helper.
- **The app is left alone.** The switch is iOS's own and has no code of ours in
  the way of a touch. *Overrule by:* a missed tap seen on a real iPhone.

### The shipped food file is only ever read (2026-12-29)

- **The importer attaches the shipped file read-only and as unchanging**
  (`file:…?mode=ro&immutable=1`), so it takes no lock on it and cannot write to
  it. An ordinary attach is open for writing, and `BEGIN IMMEDIATE` locks every
  attached file that is, so two imports at once waited for each other and the
  second gave up after five seconds. `mode=ro` alone is not enough: it still
  waits for a lock someone else holds. *Overrule by:*
  `NutritionReferenceImporter.readOnlyURI(ofFileAt:)`.
- **The file alone is the bundle.** A `-wal` or `-journal` left beside it is not
  read, as it never counted in the SHA-256 that names the bundle either. The
  shipped file has neither. *Overrule by:* the same function.
- **Every writable connection accepts `file:` names** (`SQLITE_OPEN_URI`), because
  an attach only understands them if its connection does. Every path the app opens
  is absolute, so none starts with `file:`. *Overrule by:* `Database.init(path:)`.
- **The five second wait stays**, and no test is run on its own to avoid the
  clash. *Overrule by:* `PRAGMA busy_timeout` in `Database.init(path:)`.
- **GitHub's screen tests wait up to five minutes for the simulator to appear**,
  not `xcodebuild`'s usual one. One slow Mac gave up before any test started, on a
  simulator the next step found 27 seconds later. No test waits longer or is
  skipped. *Overrule by:* `-destination-timeout` in `.github/workflows/ci.yml`.

### A new row's own id (2026-12-29)

Every thread shares one SQLite connection. Stores inserted a row and then asked
the connection for its last inserted id, so an Apple Health sync writing in
between gave them the sync's id. 35 inserts in 30 files did this. **None of the
choices below has been confirmed.**

- **One helper, `Database.insert`, and every store uses it.** It runs
  `INSERT … RETURNING id`, so the id is the statement's own answer. A test fails
  if a store asks for `last_insert_rowid()` again. *Overrule by:*
  `Database.insert` and `InsertedRowIDTests`.
- **The helper holds SQLite's own mutex for the one statement.** `RETURNING`
  alone was tried first and was worse: it hands the row over before the insert
  has finished, SQLite refuses another thread's `COMMIT` in that gap, and about a
  third of the other thread's transactions were undone. It does not take the
  transaction lock, so an insert on the main thread still never waits for a
  sync's page. *Overrule by:* `Database.insert`.
- **An insert that writes nothing throws.** No store does this today
  (`INSERT OR IGNORE`, `DO NOTHING`); the old way would have named some other
  row. *Overrule by:* returning an optional from `Database.insert`.
- **The stores' `insertFailed` errors are gone** where nothing could throw them
  any more. Nothing caught them. Fifteen stores used to return 0 instead; they throw
  too. *Overrule by:* restoring the case in the store that needs it.
- **Ids already stored are not checked.** A wrong id could have been saved as a
  link between rows before this fix, and nothing here looks for one. *Overrule
  by:* a read-only check of the record, as its own task.

**A write could be lost with a sync that fails.** *Decided 2026-12-29:* the owner
chose the second way out below; see "The sync's own connection". A write
that opens no transaction of its own (mood, soreness, digestion, a workout and
its sets, a supplement, a context tag, a typed weight) joins whatever transaction
is open on the connection. If that is a sync's page and the page fails, the write
is undone with it, after the screen said it was saved. It needs a page to fail
(a full disk, a refused row) in the same moment, so it is rare, and it is not new.
It was left as it was in that change, because each way out costs something:

- *wait for the page*: safe, and brings back the main-thread wait that froze the
  app;
- *give the sync its own connection*: safe and no shared wait, but the two then
  take turns at the file, and it is the largest change;
- *make pages shorter*: does not remove it, only makes it rarer.

*Overrule by:* `Database.run`, `Database.insert` and `HealthSyncService.syncOnce`.

**Found, not changed:** `Database.run` reads its count of changed rows from the
connection after the statement, the same fault in a smaller place. A wrong count
turns "was that row found?" into a wrong yes or no; no id is involved. *Overrule
by:* holding the same mutex in `Database.run`.

### The recovery-day points (2026-12-29)

- **They count from the first fully green run of `master`** (52389166028), not
  from the red run before it that also passed the test. *Overrule by:* the
  2026-12-29 section in `docs/implementation-status.md`.

### The sync's own connection (2026-12-29)

**Confirmed by the owner:** the sync gets a database connection of its own, chosen
over making saves wait for a page and over shorter pages. What it was for: a write
that opens no transaction (a mood, soreness, digestion, a workout and its sets, a
supplement, a context tag, a typed weight) joined the page a sync was writing on
the connection they shared, and was undone with it if the page failed, after the
screen had said it was saved. **The choices below have not been confirmed.**

- **One connection per import, opened when it starts**, rather than one kept open
  beside the app's. Two imports never share a transaction either, nothing changes
  at start-up, and one that cannot be opened is reported like any other failed
  sync. *Overrule by:* `Database.separateConnection` and its two callers,
  `HealthModel.syncNow` and `HydrationModel.syncInbound`.
- **What Almanac sends to Apple Health stays on the app's connection.** It stamps
  single rows, and a stamp undone with a page would send the same drink twice.
  *Overrule by:* `HealthModel.syncNow`.
- **0.12 s between two pages.** A save now waits for the page in progress, and
  SQLite does not queue it but looks again every 0.1 s at most; without the pause
  a save waited for a whole 30-page import in the test. A first import of 100
  pages takes 12 s longer. *Overrule by:* `HealthSyncService.pauseBetweenPages`.
- **A sleep page reads the nights it touches, not every sample on record.** This
  was not asked for, but without it the choice brings the freeze back: on a record
  of 1,000 nights each page, even one new night, held the file for 4.5 s of work on
  this iMac, and a save gives up after 5. Generated records synced in shuffled
  pages give the same episodes as classifying everything at once. *Overrule by:*
  `SleepEpisodeHealthBridge.episodes(around:)`.
- **A page of workouts reads the logged sessions once**, for the same reason: 300
  workouts beside 200 logged by hand held the file for 40 s, now 0.06 s. *Overrule
  by:* `WorkoutSessionHealthBridge.apply`.
- **Pages stay at 2,000 samples.** The longest left hold the file for about 1.1 s
  on this iMac (weight, water; full pages, so a first import only), most of it
  building date formatters. *Overrule by:* `HealthKitProvider.pageSize`, or
  `StoredInstant` in those stores.
- **Withdrawing the last night on record now removes it.** It used to stay, since
  a record with no samples left ended the pass early. *Overrule by:*
  `SleepEpisodeHealthBridge.reclassify`.

**Found, not changed:** a page read from Apple Health just before a backup is
restored, and written just after, puts its newer cursor on the restored record, so
what lies between the two cursors is not read again. It was so before this change.
*Overrule by:* checking in `HealthSyncService.syncOnce`, inside the transaction,
that the cursor is still the one the page was read from.

### Three screen tests that failed now and then (2026-12-30)

**Owner's request:** fix the three flaky screen tests. **The choices below have not
been confirmed.**

- **One press as long as a finger's (0.2 s) for a goal's menu and a Profile row, not a
  second tap.** In both failures the touch landed on the right control and iOS ignored
  it. A squeezed touch explains the figure's switch (2026-12-29) and fits both
  recordings, but it was never reproduced here, so this is a likely cause, not a shown
  one. A second tap would hide a control that really needs two, and the owner removed
  the recovery-day test's own on 2026-12-28. *Overrule by:* `tapLikeAFinger` in
  `UIScrollSupport.swift`.
- **A choice from a menu is checked where it is made**, so the next failure names the
  menu instead of a screen further on. *Overrule by:* `pick` in `DietProfileUITests`
  and `BodyFigureUITests`.
- **A fourth, found on 2026-12-30, has a cause:** `testTheFigureInArabic` read the
  neck's row after scrolling only as far as the waist's, three rows above it, so a
  short swipe left nothing to read. It now scrolls to the row it reads, and so does
  the comparing test for the chest's (branch `claude/guided-entry`). *Overrule by:*
  those two `reveal` lines in `BodyFigureUITests`.

### After a drink with a note is saved (2026-12-30)

A drink over 35 g of sugar or 300 mg of sodium, or the same drink twice in five
minutes, is saved and the sheet stays open to say so. The note was drawn under the
whole drink list, about four screens down, so nothing seemed to happen: Log could be
pressed again, which saved the drink again, and the way out in view said "Cancel"
for a drink already saved. Seen in the recording of a failed screen test
(run 52438982179). The owner asked for the note at the top and one Done button; the
rest was read into that and **has not been confirmed.**

- **The note takes the place of the form**, with the drink and the amount saved,
  rather than going above it. Nothing left in the form could change a saved drink,
  and a note put above a list that is scrolled down is still out of sight.
  *Overrule by:* `HydrationLoggingView.body`.
- **Done sits where Cancel was, not where Log was**, as in the digestion sheet. A
  quick second press on Log would otherwise land on Done and close the note unread.
  *Overrule by:* the toolbar in `HydrationLoggingView`.
- **The sheet cannot be swiped away while the note shows.** Done is also what tells
  the screen behind to read the day again. *Overrule by:* removing
  `interactiveDismissDisabled` there.
- **"Log it anyway" is gone.** The drink was already saved, so it did what Done does.
  *Overrule by:* `HydrationLoggingView.savedSection`.

A drink with nothing to note is as before: the sheet closes by itself, and a second
press while it closed saved nothing on the old screen either (one try, water).

**The same drink twice can be deleted from its note.** The note asks "Did you mean
to log this drink?" and had no way to say no. A Delete button now stands under that
question, and only that one: a sugary drink was still drunk. It asks first, in the
words Hydration already uses, and does what deleting there does (the same call): the
caffeine goes with the drink, and a copy already in Apple Health stays. The owner
said to keep going when told of the gap; the button is this reading of that and
**has not been confirmed.** *Overrule by:* the button in
`HydrationLoggingView.savedSection`.

### Values that are chosen, not typed freely (2026-12-30)

**Owner's request:** the birthday from drop-down lists for year, month and day,
height with − and +, sports from a drop-down list, and the same principle
wherever else in the app a value can be mistyped. **The choices below have not
been confirmed.**

- **Every number field is one control** (`NumberField`): its name stays in view,
  − and + move it, and a number outside its limits is questioned while it is
  typed. It can still be typed, because 82.4 is quicker typed than stepped to.
  The limits and steps are `NumberEntry`'s, in one file. *Overrule by:*
  `Sources/AlmanacCore/Entry/NumberEntry.swift`.
- **Done above the number keyboard, on every number field.** Confirmed by the owner
  (2026-12-30): a number pad has no key that puts it away, so it stayed over the lists
  below. *Overrule by:* `NumberField.field(alignment:)`.
- **The bottom bar goes away while a keyboard is open.** It used to ride up on top of
  the keyboard; with Done there too, the height being typed was hidden behind it.
  Only for a keyboard on the bar's own screen: under a sheet it stays, or a scrolled
  list comes back lower and hides the training day just added (GitHub, 2026-12-30).
  *Overrule by:* `isKeyboardUp` and `isUnderSheet` in `AlmanacApp`.
- **An empty field starts at the last reading** where there is one (weight, body
  fat, a circumference, resting heart rate, what was planned for a set), else at
  an ordinary value (height 170 cm, a glass of 250 mL). Nothing is filled in until
  − or + is pressed. The Nutrition ring starts at 0, since any other start would be
  a proposal. *Overrule by:* `NumberEntry.start`, and `percent` in
  `NutritionRingLimitsView`.
- **A number outside the limits is refused**, except vitals and body
  circumferences, which keep "Save anyway". Height 50–250 cm, weight 25–350 kg,
  body fat 1–80 %. *Overrule by:* `NumberEntry`, `BodyMetric.entry`.
- **"1,000" is refused, "72,5" is 72.5.** A comma means thousands to one reader and
  a decimal to another, so only the unmistakable form is read. *Overrule by:*
  `NumberEntry.parse`.
- **A day the new month does not have must be chosen again**, not moved to the 28th
  or 30th. *Overrule by:* `DateParts.dropImpossibleDay`.
- **A birthday or height saved earlier is kept until it is changed**, even one the new
  form would refuse ("1990", "12/03/1990", 260 cm), so it does not stop the rest of
  Profile being saved. A birthday that cannot be read is shown. *Overrule by:*
  `DateParts.isUnchanged(from:)`, `ProfileView.save`.
- **The sports are Apple Health's names for activities that are sports, plus padel,
  CrossFit, judo, karate and taekwondo.** A sport typed before the list is kept as
  it was typed and can be removed. There is no "other". *Overrule by:* `SportList`.
- **Laboratory dates are lists too**, one for each part the chosen precision needs,
  with the time zone "Not stated" unless the person picks one. What the report prints,
  its numbers included, is still typed: a result can be anything, and − and + from a
  made-up start would invite a wrong one. A number that cannot be read is refused by
  name. *Overrule by:* `PartialDateFields`, `ResultEditor.decimal`.
- **Names, notes and searches are still typed.** They have no wrong value.

**Found on the way and fixed:** a mistyped calorie, sodium or caffeine figure for a
drink of the person's own was saved as 0; a mistyped distance, duration or number of
rounds was dropped; a mistyped run length went back to the default; a template and
the laboratory's number boxes refused Arabic digits; an editor opened on 22.25 kg or
0.25 g and saved 22.3 or 0.3.

### Unsaved changes in Profile, and opening the app faster (2026-12-31)

**Owner's request:** "Fix both". A birthday and a height entered on the iPhone and
left without Save were gone without a word, and the app and Profile were slow to
open. **The choices below have not been confirmed.**

- **Back and the bottom bar ask** when something in Profile is not saved: Save,
  Discard changes, or Keep editing. From a screen Profile opened too, such as
  Shifts & rhythm, since a tab tap there drops the same form. Saving each change as
  it is made was the other way; the owner agreed to a warning. *Overrule by:*
  `UnsavedChangesQuestion` in `AlmanacApp`, `TabCoordinator.leave`.
- **While something is unsaved, the swipe from the left edge does nothing.** iOS lets
  no app ask in the middle of it. *Overrule by:* `navigationBarBackButtonHidden` in
  `ProfileView`.
- **What was typed is still there after looking at one of Profile's rows**, and what
  that screen saved itself (the body figure asks for the height) is taken in. If both
  changed one value, the one typed in Profile stays, unsaved. *Overrule by:*
  `ProfileDraft.keepingEdits(since:over:)`.
- **Save is grey until something is changed, and reads "Saved" afterwards.** The row
  "Profile saved" was at the very end of the form, out of sight. *Overrule by:* the
  toolbar in `ProfileView`.
- **Closing the app is not asked about**, because iOS gives no app the chance. What
  was typed and not saved is lost then. *Overrule by:* keep the draft on disk.
- **The food file is still checked in full at every opening**, with the system's
  SHA-256 instead of the app's own. Skipping it when the file's date had not changed
  would be quicker still and would trust the date. *Overrule by:* `SHA256File`,
  `NutritionReferenceBundle.installIfNeeded`.
- **The four new Arabic strings are drafts**, not reviewed by a native speaker.

### Exercise pictures: free drawings replace the photos (2026-12-31)

The owner's rule: a picture ships only under CC0 / public domain, CC BY, CC BY-SA or
CC BY-ND. This replaces the October acceptance of free-exercise-db's photos (above):
their first publisher has said since August 2020 that they were taken from the
internet. The owner approved the sources (Everkinetic, then Open Exercise Art), the
compression and hiding every exercise left without a picture. The rest below are
choices made while building it, **not confirmed.**

- **138 of the 164 proposed drawings are used**, 136 passed by eye and 2 the owner
  accepted (2026-12-31): T-Bar Row with Handle, shown on a machine, and Flutter Kicks,
  shown on the floor. 22 failed, and the owner kept 4 doubtful ones hidden: Spider Curl,
  Inchworm, Lying Cable Curl and Muscle Up. A drawing fails when it shows other
  equipment, another position or another movement than the exercise says, even if the name
  matches: a dumbbell in a kettlebell goblet squat, no band in a banded curl. *Overrule
  by:* the verdict in `tools/exercises/picture-matches.json`, then a build; once Migration
  076 has shipped, also a new migration for phones that already have it.
- **Everkinetic's "tension" frame is used**, as the match list says, though a few are cut
  off at the knee. *Overrule by:* the `file` in `picture-matches.json`.
- **A picture's licence is recorded apart from the exercise's**, one record per file in
  `exercise-pictures.json`. A test and the build tool refuse any other licence; the app
  does not check it at launch, because a wrong licence is ours to fix, not a reason to
  lock someone out. *Overrule by:* `ExercisePictureAudit`.
- **A hidden exercise's photo path is cleared**, so nothing in the database names a file
  the app no longer has. *Overrule by:* `Migration076_ExercisePictures`.
- **Every picture takes the text colour now.** There are no photos left to keep in their
  own colours. *Overrule by:* `ExerciseGraphicThumbnail`.
- **Foam rolling is gone from the library, and most stretches:** all 11 foam-rolling
  exercises and 104 of 120 stretches had only a photo. Nothing was added in their place.
- **A trap for later:** the seed stops early once a phone holds as many source rows as
  the library lists, and an upgraded phone holds more. Bringing an exercise back needs a
  migration, not only a library change.
- **A deleted exercise is not added again by the seeds**, workout-guide's or the
  library's. Both looked only for live rows, so a deleted one was inserted a second time,
  the database refused the duplicate and the app could not open. No screen deletes a
  library exercise today; hiding them made it worth closing. *Overrule by:*
  `ExerciseCatalogStore.holds`.
- **A backup made before this version cannot be restored into it**, as with every
  migration: a restore needs the same database version (`BackupBundle`). Unchanged here,
  and pinned by a test. *Overrule by:* migrating a backup while restoring it.
- **An exercise that has left the library keeps its name** in logs, templates and
  programs. Templates and programs say "No longer in the library" and offer "Choose
  another exercise"; a log only shows the name, because what was done does not change.
  Only a hidden exercise can be swapped. A swap keeps the numbers the new exercise also
  records and drops the rest, and in a program keeps the place and the progression rule.
  *Overrule by:* `PrescribedWorkoutItemDraft.swapped`, `setExercise`.
- **Its page opens from the bout.** Nothing led from a log to an exercise's page, and a
  hidden one is in no list, so the bout's form now has a row for the exercise, for every
  exercise. *Overrule by:* the first section of `BoutActualsEditor`.
- **A planted hidden exercise for screen tests** (`-AlmanacSeedHiddenExercise`), debug
  builds only, like the other seeds: a new simulator has none. *Overrule by:*
  `HiddenExerciseSeedPlan`.

### Readings Apple Health withdrew (2026-12-31)

**Found while making the app open faster; not asked for by the owner. The choices
below have not been confirmed.** When Apple Health replaces or deletes a reading, the
app keeps the row and marks it withdrawn (`deletedAt`). Most reads left those rows
out. The readiness average, the count of valid days and the insight charts did not.
That was an oversight, not a decision: `c89ea00` (2026-09-17) added the filter to the
reads around `records(metric:logicalDays:)`, written the day before, and missed it.

- **A withdrawn heart reading no longer counts in the readiness average, and no longer
  makes a day valid.** So today's readiness score can change slightly, and "Day X of 21"
  can go down by a day where the reading was all that made the day valid. *Overrule by:*
  `deletedAt IS NULL` in `VitalsRecordStore.dayValues(metric:logicalDays:)` and in
  `ValidDayFacts.validDays()`.
- **Scores already saved for past days stay as they were.** The app only scores today.
  *Overrule by:* score the past days again.
- **Withdrawn readings leave the insight charts and a day's steps for its badges too.**
  A day left with no reading is absent, not zero. *Overrule by:* `deletedAt IS NULL` in
  `VitalsRecordStore.records(metric:logicalDays:)`.

### The exercise page (2027-01-01)

Part B of the exercise plan. One page shows the picture, the main muscle, what else the
exercise works, the history, and a button to log or choose it. The library, the picker,
the log form and a logged bout all open the same page. It reads the history once, in the
background; changing the range or the equipment reads nothing again.

- **The figures cover all time, whatever range the graphs show**, under a heading that
  says so. A heaviest load that changed with the range would read as a loss.
  *Overrule by:* `ExerciseProgressView`'s figures.
- **The page opens on the shortest range holding two different days**, else on All: a
  line needs two days, and someone back after a year would otherwise open on an empty
  graph. *Overrule by:* `ExerciseHistoryRange.opening(for:today:)`.
- **"Most work in a session" adds up all of that session's entries for the exercise.**
  Before, it was the biggest single entry, so the same exercise logged twice in a session
  counted only once. The figure can go up. *Overrule by:* `ExerciseHistory.mostWork`.
- **At most 120 points a line: the newest 60 stay, older ones are spaced out evenly, and
  the first and the heaviest always stay.** Nothing is averaged, a line under the graph
  says entries are left off, and "logged" still counts all of them. *Overrule by:*
  `ExerciseGraph`'s limit.
- **More than 40 points on a graph are drawn small, with a thinner line.** At full size
  they ran together into a band. *Overrule by:* `isDense` in `ExerciseProgressGraphsView`.
- **Text inside the graphs stops growing one step below the largest ordinary size**
  (`xxLarge`). At the largest sizes the dates covered each other and the lines were
  squeezed flat. Everything else on the page grows, and "See all" has the same numbers.
  *Overrule by:* `dynamicTypeSize` on the chart.
- **"Also works" takes one source's list, never a mix:** the stored muscles, else
  free-exercise-db's, else wger's, without the main muscle. 171 of the 440 exercises shown
  have one; the others show no line. The library's own "Also works" lists still use only
  the stored muscles, so an exercise can name a muscle whose list does not hold it.
  *Overrule by:* `ExerciseCatalogStore.alsoWorks(exerciseCatalogId:)`.
- **An exercise skipped for a session is not part of its history.** It was counted as an
  entry with nothing done. *Overrule by:* `wasSkippedForSession` in the history read.
- **The plan drew one graph; both stay**, with Separate or Combined and the switches that
  hide each. Load and reps answer different questions, and the owner chose that earlier.
  *Overrule by:* the controls of `ExerciseProgressGraphsView`.
- **Entries run newest first**, here and in "See all", which is where the sentence "Every
  set recorded…" now is. *Overrule by:* `ExerciseEntriesPage`.
- **No button where there is nothing to do:** the page has none when opened from the log
  form or a logged bout, which already hold the exercise, and none for a hidden exercise,
  which also has no picture. *Overrule by:* the `action` given to `ExerciseProgressView`.
- **The picker's chart button is now an information button, "Details for" and the name.**
  Tapping the row still chooses. *Overrule by:* `ExerciseInfoButton`.
- **Small copies of the pictures are kept in memory, up to 32 MB**, and iOS can drop them
  at any time. *Overrule by:* `ExercisePictureCache`.
