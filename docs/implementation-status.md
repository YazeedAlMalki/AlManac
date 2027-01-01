# Almanac implementation status
Updated 2027-01-01 (latest): one page for each exercise (branch `claude/exercise-page`, owner's request; Part B of the exercise plan). The library, the picker, the log form and a logged bout open the same page: the picture, the main muscle, what else the exercise works, the graphs with a range (3 months, 6 months, a year or All) and the equipment, all-time figures, the last five entries with "See all", and a fixed button to log or choose the exercise. The history is read once, in the background, and a long one is thinned to at most 120 points a line, never averaged. Small pictures are kept in memory, up to 32 MB. No migration. **Two figures can change:** "Most work in a session" now adds up a session's entries for the exercise, and an exercise skipped for a session no longer counts as an entry. The choices are in CONTEXT.md, "The exercise page"; the owner has not confirmed them. Ran on this iMac: 485 XCTests (1 skipped) and 1,605 Swift Testing tests, 0 failures; the app and its screen tests build; 1,514 strings, none without Arabic (the new ones are an unreviewed draft). 69 screen tests (requested features, Training history, programs, Attributions and the page in Arabic): 67 passed, and two failed on faults of the tests, then passed once corrected: the new largest-text one scrolled from on top of the page's button, and `testTodayShowsTheActivityRingsCalendar` measured from the edge of day 1, which is wider when it is today, so it fails on the 1st of any month. Looked at in a simulator with 500 made-up entries, at ordinary and largest text size, and in Arabic in dark mode. **UNRUN:** the full screen tests (GitHub runs them), a real iPhone (scroll the whole list, open five exercises, no stutter), a native Arabic reader's review; not re-scored.

Updated 2026-12-31: free drawings replace the exercise photos (branch `claude/exercise-pictures`, owner's request; Part A of the exercise plan). All 783 photos are out: their first publisher says they were taken from the internet. 138 exercises take a drawing from Everkinetic or Open Exercise Art, checked by eye against the old photo; the other 645 are hidden, never erased (Migration 076), so 440 are shown. Pictures go from 27.8 MB to 4.8 MB (440 files, the largest 21 KB), each with its own licence record that a test and the build tool check. An exercise that has left the library keeps its name in logs, templates and programs, can be swapped there, and its page opens from the bout. The credits, SBOM and `docs/exercise-sources.md` are corrected. An older fault is fixed too: a deleted exercise was added again at the next opening, and the app could not open. A backup made before this version cannot be restored into it, as with every migration. A number mistyped for the old exercise no longer blocks saving a swap in a template once its field is gone. Ran on this iMac, after merging `master` at `3890d0b`: 485 XCTests (1 skipped) and 1,588 Swift Testing tests, 0 failures; 15 tool tests; four databases the real app wrote in simulators upgraded, opened twice and kept every logged exercise's name; the app and widget build, and no string is without Arabic (two new ones are an unreviewed draft). Screen tests ran in parts: the three new ones and all of Training history, programs and Attributions pass, with seven of the library ones and one Arabic one. GitHub's full screen tests passed at `bcc5145`, before that merge. **Open:** `testBirthdayHeightAndSportsAreChosenAndKept` (Profile, untouched here) failed on this iMac in most runs of this branch, each time at a missed scroll or tap in the birthday's day list, and passed on GitHub. **UNRUN:** the full screen tests since that merge (GitHub runs them), a real iPhone, a native Arabic reader's review; not re-scored.

Updated 2026-12-31: a reading Apple Health withdrew no longer counts in readiness or insights (branch `claude/withdrawn-vitals`, found while making the app open faster). Apple Health can replace or delete a reading; the app keeps the row and marks it withdrawn (`deletedAt`), and most reads left it out. Four did not: `VitalsRecordStore.records(metric:logicalDays:)` (the insight charts and a day's steps for its badges), `dayValues(metric:logicalDays:)` (the readiness average), and the two queries for valid days in `ValidDayFacts`. An oversight: `c89ea00` (2026-09-17) added the filter to the reads around the first one and missed it, and the others came later. **Today's readiness score can change slightly**, and the count of valid days can go down; scores already saved for past days stay as they were. The choices are in CONTEXT.md, "Readings Apple Health withdrew"; the owner has not confirmed them. Ran on this iMac: five new tests in `WithdrawnVitalsTests`, which add and withdraw readings through the sync's own bridge, all failing before the change (an average of 70 instead of 60, a day still counted as valid) and passing after; with them the suites around readiness, vitals, insights, the timeline and opening cost, 212 Swift Testing tests and 72 XCTests, 0 failures. After merging `master` at `80a6812`, all core tests: 1,570 Swift Testing tests and 485 XCTests, 0 failures and 1 skipped (the real food bundle, as before). That run's command still ended with an error, a disk I/O error on this iMac's build database; the tests ran from a binary newer than every source file. The valid-days query now opens each row instead of reading the index alone: 0.035 s instead of 0.010 s in `sqlite3` on two years of made-up HRV, 131,400 rows. **UNRUN:** the screen tests, any simulator or iPhone, and how far the owner's own score moves. **Not fixed:** the Health screen's own counts and latest values (`HealthSummaryStore`) still include withdrawn vitals; its comment says the table has no such column, which stopped being true with migration 020.

Updated 2026-12-31: Profile asks before dropping what was typed, and the app opens faster (branch `claude/profile-unsaved-changes`, owner's request). A birthday and a height entered on the owner's iPhone and left without Save were gone without a word: every field was the screen's own, read again from the database each time it came back into view, so looking at Shifts & rhythm lost them too. Back and the tab bar now ask (Save, Discard changes, Keep editing), the fields survive a look at Profile's own rows, and Save is grey until something changed and then reads Saved. Opening was slow because the readiness average reads four weeks of heart records, 5,155 for the owner, and built a date formatter for both dates of each, three times over while the app opened and again at every Save; it now reads only the day and the value it needs. The bundled food file's SHA-256, 27 MB at each opening, is the system's instead of the app's own, and the list of sports is named and sorted once instead of each time Profile draws. The choices are in CONTEXT.md, "Unsaved changes in Profile, and opening the app faster"; the owner has not confirmed them. Ran, each new test after failing first: 1,564 Swift Testing tests and 485 XCTests on this iMac, 0 failures and 1 skipped, before the last step (the average's own query), and after it the 201 and 114 around readiness, vitals, backup and nutrition; on an iOS 26.3 iPhone Air simulator, six screen tests that use Profile, all passed (two were corrected on the way: one typed the height already saved, the other did not expect Profile still open on returning to Settings). Measured on a copy of the owner's data in the simulator, debug build, the iMac busy: processor time 36 s and still climbing 55 s after opening before, 3.5 s and finished within 10 s after; the main thread busy for 23 s before, 2.3 s after. Also 2026-12-31: a Release build of `master` at `996b4cd` was installed over the owner's app at 05:34, with its data kept; it opens until 7 January 2027 (free Apple account). **UNRUN:** the speed of a Release build on a real iPhone; the full screen tests, which run on GitHub.

Updated 2026-12-31: values are chosen, not typed freely (branch `claude/guided-entry`, owner's request). The birthday is three drop-down lists, height has − and +, and sports are picked from a list. Every other number field is now the same control, with its name in view, − and +, limits questioned while typing, and a Done button above the number keyboard (owner's yes, 2026-12-30), which had no key to put it away; the bottom bar goes away while a keyboard is open on its own screen, since with Done it hid the height being typed; laboratory dates are lists too. Fixed on the way: a mistyped figure for a person's own drink was saved as 0, a mistyped distance, duration or number of rounds was dropped, a mistyped run length went back to the default, and a template and the laboratory's number boxes refused Arabic digits. A birthday or height saved earlier that the new form would refuse stays until it is changed, and does not stop the rest of Profile being saved (found by the automated review of #60). The choices are in CONTEXT.md, "Values that are chosen, not typed freely"; the owner has confirmed only Done. Ran: the rules for numbers, dates and sports, 28 tests in 3 suites in a package holding only them, each new rule after failing first; on GitHub at `3cc4923`, the core tests and the app build; on an iOS 26.3 iPhone Air simulator, the six new screen tests (birthday, height and sports; the same in Arabic; a report date; a mistyped drink figure; a laboratory number in Arabic digits; Done above the keyboard), `BodyCircumferenceUITests` and four of the six `BodyFigureUITests`; the laboratory and Done tests failed before the change and passed after, and the birthday test failed while the bar still rode on the keyboard. It failed twice more for reasons of its own: iOS ignored one tap on + (15 of 15 in a repeat worked, so the tests hold − and + for 0.2 s), and a tap on a field already being typed in moved its cursor to the front, so the old number stayed. No string is without Arabic. GitHub's full screen tests at `e4183ba` (run 52808209859) then failed ten `TrainingProgramUITests` on both tries: the bar went away for a keyboard inside a sheet too, so the list under it came back scrolled lower and a training day just added to a long program was saved but out of sight. The bar now stays for a sheet's keyboard. `testADayAddedToALongListIsInSight` fails without that and passes with it, and the mistyped-figure, birthday and Done tests pass after it. The same run failed `testTheFigureInArabic` on one of two tries; that was the test, which read a row it had not scrolled to. With #59 and #61 brought in, the note on a saved drink reads its amount as the field does (a decimal comma would have shown the drink's usual size): `testTheNoteOnASavedDrinkStatesTheAmountTyped` fails without that and passes with it, and three of #59's drink tests pass. **UNRUN:** the full screen tests, `TrainingProgramUITests` included, on this version (GitHub runs them on the pull request); an old birthday such as "1990" on the Profile screen itself (its rule is tested); a real iPhone; VoiceOver; the 23 new Arabic strings and five sport names are drafts, not reviewed.

Updated 2026-12-30: a saved drink with a note says so in plain sight (branch `claude/drink-saved-note`, owner's request). A drink over 35 g of sugar (Pepsi, Coca-Cola, Sprite, Fanta) is saved and the sheet stays open to say so, but the note was under the whole drink list: nothing seemed to happen, Log still worked, and the way out in view said "Cancel". Two quick presses of Log on the old screen saved two Pepsis, one second apart. The note now takes the form's place, with the drink and the amount, and Done instead of Log and Cancel. The same drink twice in five minutes, where the note asks "Did you mean to log this drink?", can now be deleted there, after a confirmation; choices in "After a drink with a note is saved" in `CONTEXT.md`. No core code, no migration, no new text; "Log it anyway" is gone, and the Arabic shown is the existing unreviewed draft. Three screen tests failed before their part of the change and pass now: the drink test, which used to press Cancel if it was there and now requires the note in sight and Done, and two new ones, for the double press and for the delete. Ran on an iOS 26.3 simulator: those three and the three others that open the drink sheet, 0 failures (the other two of `ProblemChannelUITests` passed before the delete was added); the sheet looked at in English and Arabic, from the quick log, and in English at the largest accessibility text size, where nothing is cut off: a swipe down leaves the note up, Done closes it, and deleting asks first; the app and widget build, and no string is without Arabic. **Not explained:** why Cancel, seen pressed in the recording of the drink test's failed first try (run 52438982179), did not close the sheet; it has not happened again, and that test no longer uses Cancel. On GitHub, before the delete was added: the core suite on Linux and the app and widget build passed (no core code differs from `master`). With it (`55f0aa0`, run 52795564690) the core suite and the build passed again, and 152 of 153 screen tests plus the separate Arabic pass; `testAttributionsPageListsExerciseAuthors` failed both tries, a test this change does not touch. Its fix is taken from #61 (that commit only, `20c96cf`): the list had stopped with the authors' heading at the bottom edge, where the name under it is not built yet. Put in that position on the simulator, the old check failed and the new one passed; both credits tests pass here. **UNRUN** when written: the full screen tests with that fix (GitHub runs them), the core suite on this iMac, VoiceOver itself (only the labels and their order were read), a real iPhone; not re-scored.
Updated 2026-12-30: three screen tests that failed now and then (branch `claude/flaky-screen-tests`, owner's request). The authors test's cause was found and fixed; it had failed 7 of 66 tries on GitHub. `testAGoalThenADietThenAnotherThatAsksAboutOwnNumbers` and `testEveryProfileRowOpensItsScreen` each lost one tap: the recordings show it on the right control, and iOS ignored it. That was never reproduced here (72 of 72 taps worked), so the 0.2 s press they now use is a likely fix, not a shown one. A choice from a menu is now checked where it is made. No retry was added and no timeout raised. The choices are in CONTEXT.md, "Three screen tests that failed now and then", not confirmed yet. Ran on an iOS 26.3 iPhone Air simulator: the authors test 4 of 4, the other 14 tests of its class once with no failure; the two others 5 of 5 each, and all six `BodyFigureUITests`, whose menu step changed too. **UNRUN:** the rest of the suite with these changes (GitHub runs it on the pull request); whether the two still fail now and then, which only many runs on GitHub can tell.
Updated 2026-12-29: an import from Apple Health writes through a database connection of its own (branch `claude/sync-own-connection`, owner's choice). On the shared one, a mood, soreness, digestion entry, workout, supplement, context tag or typed weight saved while a sync page was being written joined that page, and was undone with it if the page failed, after the screen had said it was saved. A test shows it: 0 entries left of 1 before, 1 of 1 now. Two connections take turns at the file, so a save waits for the page in progress, and three things keep that short, each with a test that failed first: 0.12 s between pages (without it a save waited for a whole 30-page import); a sleep page reads the nights it touches, not every sample on record; a page of workouts reads the logged sessions once. Time one page holds the file, generated data, release build, this iMac: one new night on a record of 1,000, 4.5 s of work before and 0.03 s now; five weeks away, 4.9 s and 0.3 s; 300 workouts beside 200 logged by hand, 35 s and 0.06 s; a full page of 2,000 samples, 0.12 s (heart rate) to 1.1 s (weight). Eight generated sleep records synced in shuffled pages, with withdrawals, give the same episodes as classifying everything at once. On this iMac, merged with `master` at `586b510`: 474 XCTests, 0 failures, 1 skipped; 1,529 Swift Testing tests, 1 failure, "database is locked" in the shipped recipes test. That test passes alone, and all 1,529 passed in a full run before the workout change; it is the clash over the shipped food file that #56 is meant to fix, in code this change does not touch. The app and the widget build, and no string is without Arabic. **UNRUN:** the screen tests (GitHub runs them; none of them syncs with Apple Health), an import on a real iPhone, and how long a page takes there; not re-scored.
Updated 2026-12-29: **re-scored, 1,159 → 1,161 of 1,200 (96.8 %)**, on the full run of `master` at `1e310c7` (52389166028): the recovery-day test passed on its first try with its own retry gone; see the section of 2026-12-29 below. **UNRUN:** the seven iPhone checks, the clinician's, a lawyer's and a native Arabic reader's review.
Updated 2026-12-29: a store's insert reports its own row's id (branch `claude/insert-reads-own-id`). Stores inserted a row and then asked the connection every thread shares for its last inserted id, so an Apple Health sync writing in between gave them the sync's id; a mood or soreness check-in is linked to its readiness cycle by that id, and a workout's sets to their workout. All 35 such inserts, in 30 files, now go through `Database.insert` (`INSERT … RETURNING id`, holding SQLite's own mutex for the one statement). `InsertedRowIDTests` lands another row straight after each store's insert with SQLite's own hook, so nothing depends on timing: 36 of its 37 inserts failed before the fix, and all pass after. `RETURNING` without the mutex fixed the ids but made another thread's commits fail (173, 192 and 112 of them in three runs of the test written for it); with it, none in three. No migration, no new text. Ids already stored are not checked. Ran on GitHub at afceccc: the Linux core suite (1,527 Swift Testing tests and 468 XCTests, 0 failures, 1 skipped) and the app and widget build. Ran on this iMac: the whole core suite (1,529 Swift Testing tests and 469 XCTests, 0 failures; `NutritionRealBundleTests` skipped without its bundle), one half after the other. **UNRUN: the full UI suite, which had not finished on this branch when this was written; a real iPhone; the random version of the race, whose place the hook takes.** Found and left for the owner: a write made while a sync's page is open is undone if that page fails ("A new row's own id" in `CONTEXT.md`). Not re-scored.
Updated 2026-12-29: "database is locked" while two tests import the shipped food file is fixed (branch `claude/shipped-food-file-read-only`). It failed one Swift Testing test of 1,527 on GitHub (run 52409674782, first try, #54 at `f7a6757`) and had been seen twice on this iMac. The importer attached the shipped file for writing, and `BEGIN IMMEDIATE` locks every attached file that can be written, so the second import waited for the whole of the first and gave up after five seconds. The file is now attached read-only and as unchanging (`mode=ro&immutable=1`): no lock, no write, no file created at a missing path, and a file in WAL mode opens in a folder that cannot be written to, which it did not before. The wait is still five seconds, and no test was changed or put in a queue. Ran on this iMac: five new tests, four of which failed before the fix (the fifth, on names with spaces and characters such as `?`, `#` and `%`, guards the new form of the path); the whole core suite, 1,529 Swift Testing tests and 468 XCTests, 0 failures, 1 skipped; the skipped one (`NutritionRealBundleTests`) then passed on the shipped file while a second process imported the same file at the same time. On GitHub at `a9c43ff`: the Linux core tests passed in both runs (1,527 Swift Testing tests and 467 XCTests, 0 failures, 1 skipped) and the app and widget built in the push run. The other two jobs ran no test: GitHub found no Mac for one (run 52424130023), and in the other `xcodebuild` gave up on a simulator that was slow to appear (run 52424097974), so the screen tests now wait up to five minutes for it (`-destination-timeout`; on this iMac the setting was seen to control that wait and that error). At `68d10dd` every job then passed in both runs (52431112236 and 52431116677): the same core counts, and 151 of 151 screen tests plus the separate Arabic pass. One screen test, `testAttributionsPageListsExerciseAuthors`, failed on its first try in both runs and passed on the one retry CI allows: it had scrolled to the authors' heading and looked for the first name without scrolling on to it. It failed the same way once on #52, before this change existed, and is left as it is here. `master` at `586b510` (#54) was then merged in; only this file and `CONTEXT.md` conflicted, both notes are kept in each, and no core code or core test changed. **UNRUN** when written: the full tests on the merged version (GitHub runs them), whether the longer wait helps on a slow GitHub Mac, a real iPhone; not re-scored.
Updated 2026-12-29: the screen tests hold a switch for 0.2 s (branch `claude/figure-switch-tap`). `BodyFigureUITests.testComparingEndsWhenOneDateIsLeft` failed on both tries in `master`'s run at `988b5fc` (52315581916): the "Compare two dates" switch never turned on. In 36 full runs on GitHub, 6 of that switch's 65 taps did nothing. The same happens on an iPhone Air simulator here, the model GitHub uses: 8 of 142 taps of 50 ms were ignored. In the 45 taps recorded first, the touch reached the switch and the list was still each time; three of the four ignored ones arrived squeezed to 13 to 25 ms, and one at 88 ms is not explained. By length sent: 20 ms, 6 of 45 ignored; 50 ms, 2 of 45; 100 ms and 200 ms, 0 of 90. It is still one press, and both figure tests now also check that the switch turned on. The app's code is unchanged. Ran on an iOS 26.3 iPhone Air simulator: the two figure tests 20 times each and the 20 other tests in the classes that use the helper, 0 failures. **UNRUN:** the full suites on this branch (GitHub runs them); whether a very quick tap is ignored on a real iPhone; not re-scored.
Updated 2026-12-28: the freeze after weeks away (branch `claude/sleep-catch-up-freeze`). Catching up on sleep read every readiness cycle for every night while holding the database's transaction, today's refresh waited for it on the main thread, and iOS closed the app (0x8BADF00D, owner's iPhone, 2026-12-28). A night now looks up only its own neighbours, the sleep pass shares one date formatter, and replacing a baseline row no longer waits for a sync (the first save of each baseline type still waits for the page in progress, so that it cannot give the sync a wrong row id: found in review, with a test that failed first). Time spent holding the transaction, same generated data, debug build on this iMac: 35 nights behind 532, 63.8 s before and 2.6 s after; 10 nights, 21.3 s and 2.4 s; a first import of 200 nights, 67.7 s and 2.5 s. Six random histories run through the old and new code leave identical tables. `SleepCatchUpCostTests` failed before the fix (22,826 cycle rows read behind 300 nights, 2,666 behind 20) and passes after. No migration, no new text. Ran on this iMac, with `master` at eee8811 merged in: the whole core suite (1,529 Swift Testing tests and 463 XCTests; `NutritionRealBundleTests` skipped without its bundle; one food import test failed with "database is locked" while the two halves ran side by side on the same shipped file, and its class then passed alone), the app, widget and UI-test build, and the string check. The 15 UI tests touching readiness, sleep and shifts passed (iOS 26.3 simulator) before the review fix, and the five on readiness and saving again after it; with `master` at 988b5fc merged in, which changed no app or core code, the recovery-day one passed once more. On GitHub, with the review fix: the Linux core tests and the app and widget build passed. **UNRUN: a real iPhone, so the freeze itself has not been tried again there; a Release build's timing; and the full UI suite, which had not finished on this branch when this was written: each push cancels the run before it.** Not re-scored.
Updated 2026-12-28: the full tests of #52, which carries the recovery-day change of #50, passed twice on GitHub at `3b1d58a` (runs 52235249827 and 52235257564): 1,523 Swift Testing tests and 457 XCTests, 0 failures, 1 skipped; 149 of 149 screen tests and the separate Arabic pass. The recovery-day test passed on its first try both times. Three other screen tests failed once and passed on the one retry CI allows: `testAToggledAllergenIsStillThereAfterReopening` (the simulator did not answer) and `testComparingEndsWhenOneDateIsLeft` in one run, `testAttributionsPageListsExerciseAuthors` in the other; the last two are **not explained**. `master` moved on with #51 meanwhile, so the two were merged here; only this file conflicted, and every line of both is kept. **UNRUN** when written: the full tests on the merged version, and on `master` with the recovery-day change.
Updated 2026-12-28: **re-scored, 1,130 → 1,159 of 1,200 (96.6 %)**, on the full run of `master` at `e0ec68a` (52211193091, green), and the latest build is on the owner's iPhone with the old data in it (branch `claude/rescore-2026-12-28`, on top of the recovery-day change); see the two sections of 2026-12-28 below. The first opening was force-closed once by iOS while it caught up on sleep; the fix is a task of its own. **UNRUN:** the seven iPhone checks, the clinician's, a lawyer's and a native Arabic reader's reviews.
Updated 2026-12-28: the recovery-day screen test has no retry of its own any more, by the owner's choice (branch `claude/recovery-day-no-retry`). `docs/device-checklist.md` now has steps for all seven iPhone checks: four had none, and the older three named a button that has changed and left out the email and the passphrase a backup needs. The clinician's review document is written and with the owner. Ran on an iOS 26.3 simulator: the test, five times in a row, 0 failures, each switch move made with one tap. **UNRUN:** the full screen tests on this change (GitHub runs them), every iPhone check, the clinician's review; not re-scored.
Updated 2026-12-28: Settings → About names the studio, "Almanac, by Madar Studio" and "تطبيق Almanac من استوديو مدار" (owner's name and request, 2026-12-28; the Arabic wording is a draft, not reviewed). The Arabic starts with an Arabic word because a line starting with "Almanac" was laid out left to right and read in the wrong order. Ran on an iOS 26.3 simulator: the two new screen tests, which failed before the line existed, and six existing Settings and Privacy tests, all passing (the six ran before the Arabic wording was corrected); both languages looked at on screen; no string is without Arabic. **UNRUN:** the full suites (GitHub runs them), a real iPhone; not re-scored.
Updated 2026-12-27: five faults found in review are fixed (#45 and #47), each with a test that failed first: net carbs stated without a fiber figure were unknown (about 1,340 foods); a workout before Fajr on a fast's night counted for the next day; a value typed on the figure after side tracking was switched stayed behind an older reading; a workout imported and then logged by hand counted twice in the training level; a skipped exercise stopped the heart rate estimate. On this iMac, on #39 to #49 together: 1,525 Swift Testing tests and 458 XCTests, 0 failures, 0 skipped (the food test ran on the shipped database). The 40 screen tests nearest the fixes passed here too (iOS 26.3: body figure, circumference, diet, nutrition ring, insights, training history, privacy, attributions). **UNRUN** when written: the full screen tests on #45 to #49, which GitHub runs. Not re-scored.
Updated 2026-12-27: the ring limits' screen test failed on GitHub on both tries (run 52101977426, PR #42 at `dd190e7`, 149 tests run, the other 148 passed): "the field holds 4010, not 40". The test tapped a field it was still editing, the cursor ended in front of the old "10", and the deletes removed nothing. It is the test's typing; nothing wrong is saved. With the cursor put in front on purpose on this iMac, the old steps gave "4010" and the new ones "40", twice each. The helper now selects the old text first and does not tap a field that is being edited (PR #43, test file only; its checks are unchanged). **Not shown:** why the old steps passed here (iOS 26.3) and failed there (iOS 26.5). **UNRUN** when written: the new version on GitHub.
Updated 2026-12-27: PRs #30, #37, #26 and #38 are on `master` (a2f45d7, the same tree as the tested #38 head; 144 of 144 screen tests in each of its two full runs). #39 to #49 are in one line, each containing the one before. On this iMac, on all eleven together: 1,520 Swift Testing tests and 458 XCTests, 0 failures, 1 skipped; the app and widget compile; no string is without Arabic. On #39 to #44 together: the four screen tests of the Diet Profile, the ring limits and the baseline labels pass. The skipped test (`NutritionRealBundleTests`, which needs `ALMANAC_NUTRITION_BUNDLE`) was then run on the database the app ships and failed on two counts, 20,006 foods and 114,708 values. A row-by-row comparison with `master` showed exactly the 15 new dishes with six values each and nothing removed, so the counts are now 20,021 and 114,798 and it passes. **UNRUN**: the full screen-test suite on #45 to #49 together; the same test on a database freshly rebuilt from the full source datasets. Not re-scored.
Updated 2026-12-27: a UI test for the 21-day baseline labels (branch `claude/readiness-calibration-label-tests`): "Day X of 21" at ordinary text sizes and "Preliminary · day X of 21" at accessibility sizes name the same day (`ReadinessCalibrationLabelUITests`). The count itself was already pinned in core. Ran: the UI test target type-checks against the simulator SDK. **UNRUN:** the test itself, until GitHub runs the UI suite; not re-scored.
Updated 2026-12-26: Settings no longer says "Connected." when Apple Health access was refused (branch `fix/health-connected-status`); not re-scored, and not yet run on a device.
Updated 2026-12-26: body figure (branch `worktree-body-figure`): a figure drawn from circumference readings on any date, two dates compared, estimates for parts not measured, setup, body type questions and a three-month reminder (migration 072); not re-scored, and not yet run on a device.
Updated 2026-12-25: training follow-ups (branch `claude/training-organisation`): "Log this exercise" works, an exercise's page follows a new log, plans never done stay out of history; not re-scored, and not yet run on a device.
Updated 2026-12-24: training organisation (branch `claude/training-organisation`): one exercise browser by body area, muscle and exercise, with filters and sort, in the library and every exercise picker, and a grouped Training screen; not re-scored, and not yet run on a device.

Updated 2026-12-27: the recovery-day tap (task 4). In 38 full UI runs on GitHub since the bottom-bar fix (`6ca04a8`, 3 November), the test's 152 taps all worked first time and its own retry was never used. **Shown:** with the reveal helper from before that fix, the switch comes to rest under the bottom bar (middle at 804 pt, bar from 796) and 24 of 24 taps opened Settings (scratch run 52026537837, both finished runs). **Not shown:** that this caused the two October failures; there the app stayed on Today with the switch at 0. The same silent loss still happens elsewhere: `FastsQuestionUITests` lost its first switch tap in 2 of the 38 runs (51917731436, 52045755182) with the fix in place, and passed on CI's one retry; about 2 in 600 switch taps overall, cause unknown. **UNRUN:** the repeated-tap test with today's helper stopped after one tap, because its log line asked for a navigation bar Today does not have; the third scratch run got no machine. Whether to remove the test's own retry (worth 2 points) is the owner's choice.
Updated 2026-12-27: the test of the credits page failed once on this iMac. It scrolled to one source and expected the next in view, which depends on how far a swipe goes; it now scrolls to each. The page was right. Ran on an iOS 26.3 simulator, from the top branch (#48): passes. **UNRUN:** this branch's full suite on GitHub, a real iPhone; not re-scored.
Updated 2026-12-27: the nutrition ring limits' screen test had never run; it typed "40" in front of the old "10", and the app rightly kept Save off for 4010 percent. It now deletes from the end of the field and waits for the value. Ran on an iOS 26.3 simulator, from the top branch (#48): passes on a wiped simulator and on a used one. **UNRUN:** this branch's full suite on GitHub, a real iPhone; not re-scored.
Updated 2026-12-27: Diet Profile's screen test had never run and stopped in five places; each was the test, and the recordings show the app right each time. It now looks for a row again after scrolling, scrolls back up to the numbers, waits for typed text, and stops any diet an earlier run left, so a retry can pass. Ran on an iOS 26.3 simulator, from the top branch (#48): passes on a wiped simulator and on a used one. **UNRUN:** this branch's full suite on GitHub, a real iPhone; not re-scored.
Updated 2026-12-27: PR #30's screen tests: five failed on GitHub, on both tries, in all five full runs of #30, #37, #26 and #38 (143 or 149 tests each), and nothing else did. #30 asks before a delete and calls Attributions "Data Sources & Licenses"; four training tests and one Settings test written on `master` knew neither. They now answer the question and look for the new name. The question itself was wrong for an exercise on today: it said the whole session would go. It now names the one exercise. Ran on an iOS 26.3 simulator: the five, and the test that now checks the question, all pass. **UNRUN:** the full suites with the fix (GitHub runs them), a real iPhone; not re-scored.
Updated 2026-12-27: the privacy notice checked against the code and corrected (branch `claude/privacy-notice`, on top of workout calories), a note in Settings when it changes, and a web page built but not online (`docs/web/privacy.html`). Publisher, contact, minimum age and web address wait on the owner. Ran: 278 core tests on everything the stack touches, 0 failures; the app, widget and UI tests compile with every string in Arabic. **UNRUN:** the full suites (GitHub runs them), a real iPhone, a lawyer's review; not re-scored.
Updated 2026-12-27: the scoring rules for the last 70 points are written down (owner approved the points) and the tracker re-scored: still 1,130 / 1,200, because nothing built today is on `master` yet; 1,159 once the open pull requests merge.
Updated 2026-12-27: workout calories (branch `claude/workout-calories`, on top of the badge): one estimate per workout from Apple Health, else heart rate, else weight, time and effort, with its source named (migration 075, `docs/features/training.md`). Effort below 5 shows none, because no usable source gives a figure. Ran: on the branch that puts the privacy notice on this one: 278 core tests on everything the stack touches, 0 failures; the app, widget and UI tests compile with every string in Arabic. **UNRUN:** the full suites (GitHub runs them), a real iPhone with real Health workouts; not re-scored.
Updated 2026-12-27: the "Calorie target met" badge (branch `claude/calorie-target-badge`, on top of the ring): Insights reads the ring's own verdict, and lists yesterday's badges too, since a target to stay under is only met once the day is over. Ran: on the branch that stacks workout calories and the privacy notice on this one: every badge, ring, diet and insight test passes, and the app, widget and UI tests compile with every string in Arabic. **UNRUN:** the full suites (GitHub runs them), a real iPhone; not re-scored.
Updated 2026-12-27: the Nutrition ring (branch `claude/nutrition-ring-limits`, on top of the Diet Profile): hit, off or mess from the day's targets, within two percentages the person sets, no ring until then (migration 074). Ran: 93 Swift Testing and 10 XCTest filtered core tests, 0 failures. **UNRUN:** `NutritionRingUITests`, the full suites (GitHub runs them), a real iPhone; not re-scored.
Updated 2026-12-27: the Diet Profile (branch `claude/diet-profile`, on top of the dishes): a goal, twelve diets or none, the day's targets from them, planned training, net or total carbs, own numbers, history (migration 073, `docs/features/diet-profile.md`). Ran: 61 Swift Testing and 1 XCTest filtered core tests, 0 failures; the app, widget and UI tests compile; 1,476 strings, none without Arabic (new ones are an unreviewed machine draft). **UNRUN:** `DietProfileUITests`, the full suites (GitHub runs them), a real iPhone, a clinician's review of the diet texts; not re-scored.
Updated 2026-12-27: the food merge map no longer joins an FNDDS food to its only ingredient when their nutrition disagrees (branch `claude/food-merge-state`, on top of the dishes): 19 links removed, so dried shrimp, steamed clams, mussels and 16 others show their own figures. The food database itself is unchanged. Ran: 128 pipeline tests, 0 failures, 6 skipped; the map was rebuilt from the shipped database and every changed row read. **UNRUN:** the core and app tests on this branch (GitHub runs them), a real iPhone; not re-scored.
Updated 2026-12-27: 30 regional dishes ship (15 new), and the food database is built from a clean commit; pipeline tests 127 run, 6 skipped (they need the full source data); 38 XCTest and 34 Swift Testing food tests pass, one of them only on a second run ("database is locked" while two tests imported the shipped file at once on a loaded Mac: `BEGIN IMMEDIATE` also locks the attached file); the full suites are left to GitHub; not re-scored.
Updated 2026-12-27: progress photos marked removed, not deferred, in the BRD, the tech spec, body-composition.md and CONTEXT.md, with the body figure named as the alternative; documents only, no code existed and no test ran; not re-scored.
Updated 2026-12-27: two faults found in review (branch `claude/figure-correction-after-health`, on top of the body figure). A value typed on the figure after an Apple Health reading the same day is now a new reading, where before it corrected an earlier one the figure no longer showed. And `-AlmanacSeedDemoHistory` works again in debug builds: the merge of `master` into the rescued branch had dropped the line that starts it. Every merge from the rescued branch up was then compared line by line with both sides, Swift only; nothing else was lost. Ran: the figure, circumference and demo history tests, 32 run, all passing in the end; each new test failed before its fix. **UNRUN:** the full suites (GitHub runs them), the demo history in a running app, a real iPhone; not re-scored.
Updated 2026-12-27: the body figure (PR #38) stacked on PRs #30, #37 and #26; setup answers save in one transaction; "See all" asks before deleting a reading; a circumference logged, edited or deleted moves the three-month measuring reminder at once, not at the next open (found in review on PR #38; no automated test reaches the app's notification pass, so on a phone this is **UNRUN**); the iPhone check stays with the owner; not re-scored.
Updated 2026-12-27: PR #30 brought up to date with `c9a7071`; the string catalog was merged key by key by script (no key changed on both sides); not re-scored.
Updated 2026-12-23 (later): PR #30 (AFCD leaves the bundle; USDA SR Legacy and FNDDS join; Open Food Facts text-only; the Attributions page; deleting a record asks first; Today prototypes behind a launch argument) merged with master. The food merge map was regenerated, not hand-merged; not re-scored.
Updated 2026-12-23: TestFlight blockers fixed (app and widget privacy manifests, Health read text, export compliance), SQLite 3.55.0, and the two restore hardenings merged into one; not re-scored, and not yet run on a device.
Updated 2026-11-21: the security audit's non-duplicate work merged onto master (restore refuses a foreign schema, SQLite built without FTS5 and extension loading, Almanac's own Bristol wording, a privacy notice, export and erase in Settings); not re-scored, and not yet run on a device.
Updated 2026-11-20: the 2026-10-22 bottom bar (Journal, Settings tab) merged onto master; Profile and its rows now live on the Settings tab; not re-scored.
Updated 2026-11-03: fresh re-score of `ede0763`; nothing moves (1,130 / 1,200); both UI failures root-caused.
Updated 2026-10-22: shared backups are passphrase-encrypted (`BackupEncryption`, CONTEXT.md "Backup encryption"); not re-scored.
Updated 2026-10-22: the bottom bar — Today, Trends, [+], Journal, Settings; not re-scored.
Updated 2026-11-01: months of demo history on request; not re-scored.
Updated 2026-10-23: deleting a record asks first; not re-scored.
Updated 2026-10-20: re-scored after the Oct 19 work; App Intents driven; audit merged; backups need an email (1,130 / 1,200).
Updated 2026-10-19: the exercise library (free-exercise-db, wger) and Open Food Facts; not re-scored.
Updated 2026-10-17: the owner accepts the retried tap; Readiness 98 (1,126 / 1,200).
Updated 2026-10-17 (earlier, scoring): the other session's work scored, Readiness back to 94 (1,122 / 1,200).
Updated 2026-10-17 (earlier yet): `5893597` green on both runs; Hydration 92 (1,088 / 1,200).
Updated 2026-10-17 (earlier still): the merged head's CI; Hydration held at 90 (1,086 / 1,200).
Updated 2026-10-17 (earlier): A4 driven, caffeine and night hydration merged (1,086 / 1,200).
Updated 2026-10-16 (later): the re-score of all 12 phases (1,077 / 1,200).
Updated 2026-10-16 (later): the owner's approval of the Slice 8 rubric.
Updated 2026-10-16 (later still): regional dishes through the nutrition pipeline (Slice 8).
Updated 2026-10-16 (later yet): Kitchen's Wikibooks recipes (T04 built).
Updated 2026-10-16 (later still): the owner's answers to T02, T04, T25 and G1–G5.
Updated 2026-10-16 (later): the newest entry is the AI handoff of 2026-10-16 (A1–A11).
Updated 2026-10-16: the newest entry is the recovery day a person declares
(§9.6), readiness ticket 03. Updated 2026-10-15: the newest entry is Slices 7 and 9 toward done; the
simulator runtime was re-downloaded and the three UI suites pass. Updated 2026-10-07: the newest entry is the cloud session's 2026-10-06 handoff
work (workout templates, the readiness withhold, the Vitals log), merging
through PR #6; the fasting entry is second. Updated 2026-10-06. **Fasting and prayer times work end to end in the running
app** — religious fasting had never run on a phone (no fast day was ever
detected), and logging food or water never reached a fasting rule; its entry is
second. Updated 2026-10-05: the degenerate-baseline defect recorded below is **fixed**
and the two checklist rows that were asserting on it are repaired; the entry is
at the top. The 2026-10-04 second-pass correction still stands: the "a single-
reading day always scores 66" note lower down was measured without sleep data,
and with an 8-hour episode the same state scored 74 and read "ready for a strong
session". Manual vitals entry —
BRD §6.7's "manual fallback" — is built in `AlmanacCore` and in `Native/Almanac`,
and it makes the two engine-dependent readiness rows in the acceptance checklist
drivable; the entry for that is below. The Training Program layer above a single
session is built in `AlmanacCore` — migration 049, three stores, three engines —
and its screens are built in `Native/Almanac`; see
`docs/features/training-program.md`. The Technical Spec is now
committed under `docs/`, so the references to it resolve from a fresh clone. The production nutrition reference
bundle ships as an AlmanacCore resource and installs into the app database on
first launch. The editorial shell, Today tracking calendar, Trends surface and
Quick Log are also live.

The canonical product requirements are now `docs/brd-v1_6.md`. The v1.5
Monthly Achievement Calendar is superseded by the v1.6 Activity Rings Calendar
and is not a current implementation target.

## 2026-12-29 — The recovery-day points; re-score

**Outcome.** The tracker moves from 1,159 to **1,161 of 1,200 (96.8 %)**.
Readiness goes from 98 to 100; nothing else moves.

The rule was a full run on `master` with the recovery-day test's own retry gone
(#50). Run 52389166028 at `1e310c7` is that run: 151 of 151 screen tests passed
on their first try, `ReadinessRecoveryDayUITests` among them, with 1,527 Swift
Testing tests and 462 XCTests, 0 failures and 1 skipped. GitHub had no Mac free
for the screen tests three times, so they ran on the fourth attempt; no test
failed in the first three, because none started.

The run before it, 52315581916 at `988b5fc`, also passed the recovery-day test but
was red for another reason (the body figure's switch), so it was not counted.

The 39 points left: 34 on the owner's iPhone and 5 for the clinician's review.

**UNRUN:** every iPhone check, the freeze fix of #53 on a real iPhone, and a
clinician's, a lawyer's and a native Arabic reader's review.

## 2026-12-28 — #39 to #49 on `master`; re-score

**Outcome.** The tracker moves from 1,130 to **1,159 of 1,200 (96.6 %)**. All 29
points come from work now on `master` whose tests passed there, in run
52211193091 at `e0ec68a`: 1,523 Swift Testing tests and 457 XCTests with 0
failures and 1 skipped (`NutritionRealBundleTests`, which needs a database the
runner does not have), and 149 of 149 screen tests with 0 failures and no
retries, plus the Arabic pass.

| # | Phase | Was | Now | The tests that passed on `master` |
|---|---|---:|---:|---|
| 1 | Foundation | 100 | 100 | |
| 2 | Readiness | 98 | 98 | The retry is removed in #50, which is not on `master` yet |
| 3 | Hydration & Caffeine | 92 | 92 | |
| 4 | Training | 98 | 100 | `WorkoutCaloriesTests` |
| 5 | Nutrition | 96 | 100 | `DietProfileTests`, `DietProfileUITests`; `NutritionRingTests`, `NutritionRingUITests` |
| 6 | Fasting & Prayer | 96 | 96 | |
| 7 | Body & Wellness | 95 | 100 | A record, not code: the BRD and the tech spec say photos are removed. The alternative they name is tested by `BodyFigureUITests` |
| 8 | Regional Food Data | 87 | 100 | `NutritionBundleImportTests.testThirtyRegionalDishesShipAndTheSecondFifteenAreSearchable` |
| 9 | Digestion & Urination | 95 | 95 | |
| 10 | Insights | 95 | 100 | `CalorieBadgeTests` |
| 11 | Notifications | 93 | 93 | |
| 12 | Migration & Completion | 85 | 85 | |
| | **Total** | **1,130** | **1,159** | 1,159 ÷ 1,200 = 96.6 % |

The 41 points left: 34 on the owner's iPhone, 5 for the clinician's review, 2 for
the recovery-day tap.

**UNRUN:** every iPhone check; a clinician's, a lawyer's and a native Arabic
reader's review; the second full run of each of #45 to #48, cancelled when #49
was merged.

## 2026-12-28 — The latest build on the owner's iPhone

A Release build of `master` at `e0ec68a` was installed over the build of 20
November. That build had expired on 27 November, so Almanac could not make its
own backup first. With the owner's agreement:

- **Backup:** the shared database was copied off the phone to a private folder
  outside the repository, with its checksums.
- **Upgrade rehearsed on a second copy** with the app's own migrations and food
  installers: 70 → 75, integrity check ok, no foreign key faults, and every
  personal table identical row for row. What differed was the food reference, the
  migration list, one new notification rule, and the workouts sync marker that
  Migration 075 clears on purpose. The test copies are deleted.
- **On the phone:** the install went through, the owner opened the app and
  confirmed that past sleep, water and workouts are all there.
- **Found:** iOS force-closed the first opening after 19 seconds (0x8BADF00D, it
  did not stop within 5 s of being told to). The main screen was waiting for the
  database while several weeks of sleep were imported in one transaction, and
  each night re-reads every readiness cycle: 10 nights took 22.9 s in a debug
  build on the iMac. It reopened and kept running. Being fixed as its own task.
- **Not explained for certain:** the database grew more on the phone (to 152 MB)
  than in the rehearsal (109 MB). Most likely it is the first import of energy
  and body readings, which the November build had never synced.

This build stops opening on 4 January 2027 (free Apple account, 7 days).

## 2026-12-27 — Scoring rules for the last 70 points; re-score

**Outcome.** The tracker stays at **1,130 of 1,200 (94.2 %)**. 29 points are
built, each in an open pull request whose full suites GitHub has not finished.
None is on `master` yet, so none counts.

### The rules

The owner approved 46 points of new rules on 2026-12-27 and confirmed 30 dishes
as full coverage. The other 24 points follow from lines already in the table of
2026-11-03. A point needs its test to pass on `master`, and an iPhone point needs
the iPhone.

| # | Phase | Points | Counts when | New rule |
|---|---|---:|---|---|
| 2 | Readiness | 2 | The recovery-day test passes without its own retry, and the "Day X of 21" labels have a test | yes |
| 3 | Hydration & Caffeine | 3 | iPhone: water logged in Almanac reaches Apple Health, once | |
| 3 | Hydration & Caffeine | 5 | iPhone: water reminders pause during a dry fast | yes |
| 4 | Training | 2 | Workouts show a calorie estimate, one source each | yes |
| 5 | Nutrition | 2 | The Diet Profile sets the day's targets | |
| 5 | Nutrition | 2 | The Nutrition ring follows those targets | yes |
| 6 | Fasting & Prayer | 4 | iPhone: suhoor and iftar alerts, the widget, the real location | yes |
| 7 | Body & Wellness | 5 | Progress photos are recorded as removed, with the body figure as the alternative | yes |
| 8 | Regional Food Data | 13 | 30 of 30 dishes ship | |
| 9 | Digestion & Urination | 5 | The advice carries a clinician's signed review | yes |
| 10 | Insights | 5 | The "Calorie target met" badge is earned from the ring's own verdict | yes |
| 11 | Notifications | 2 | iPhone: a reminder arrives within a minute | |
| 11 | Notifications | 5 | iPhone: reminders over a full day, and with permission refused | yes |
| 12 | Migration & Completion | 4 | iPhone: a backup restores | |
| 12 | Migration & Completion | 11 | A backup restores onto a new phone with no duplicate workouts or sleep | yes |
| | **Total** | **70** | | 46 new |

*Overrule by:* the "Counts when" wording. The owner approved the points by phase;
the wording is taken from the completion board's tasks.

### The table

| # | Phase | Was | Now | Once the open pull requests merge |
|---|---|---:|---:|---|
| 1 | Foundation | 100 | 100 | 100 |
| 2 | Readiness | 98 | 98 | 98. The label test is in #42; the retry is still there |
| 3 | Hydration & Caffeine | 92 | 92 | 92 |
| 4 | Training | 98 | 98 | 100 (#47) |
| 5 | Nutrition | 96 | 96 | 100 (#40, #43) |
| 6 | Fasting & Prayer | 96 | 96 | 96 |
| 7 | Body & Wellness | 95 | 95 | 100 (#41) |
| 8 | Regional Food Data | 87 | 87 | 100 (#39) |
| 9 | Digestion & Urination | 95 | 95 | 95 |
| 10 | Insights | 95 | 95 | 100 (#46) |
| 11 | Notifications | 93 | 93 | 93 |
| 12 | Migration & Completion | 85 | 85 | 85 |
| | **Total** | **1,130** | **1,130** | **1,159** (96.6 %) |

Then 2 for the recovery-day tap, 5 for the clinician and 34 on the owner's iPhone
make 1,200.

## 2026-12-26 — Settings tells the truth about Health access

**Outcome.** Settings → HealthKit said "Connected." whenever Apple Health's
permission sheet closed, "Don't Allow" included. It now says one of three
things. The tracker is **not re-scored**.

| What was answered | What Settings says |
|---|---|
| Everything asked to be written is allowed | "Connected." |
| Some or all of it is refused | "Some Health access is off", and where in iOS Settings to turn it on |
| Only reading was asked for (sleep, activity, heart) | That Almanac asked, and where to look if nothing appears |

The third exists because HealthKit never tells an app that reading was refused.
For the same reason, "Connected." cannot promise that reading is allowed.
`HealthConnectionStatus` in `AlmanacCore` decides, and `SettingsView` words it.
The Arabic directions say «صحتي», the name iOS Settings gives that row, though
the rest of the app says «الصحة».

### What ran

| Check | On | Result |
|---|---|---|
| The four new `HealthSyncTests` | macOS | Three failed before the fix, all pass after |
| XCTest part of `swift test` | macOS | 457 passed (1 skipped) |
| App build, and the strict translation check | iPhone 16 Pro simulator, iOS 26.3 | Succeeded; no string without Arabic |
| By hand: "Don't Allow" on a fresh install, access allowed, and Connect sleep | The same simulator, in English; the refusal and Connect sleep in Arabic too | Each showed its line |

The Swift Testing suites and the UI suite are left to GitHub's run on the pull
request.

**Not run:** a real iPhone.

## 2026-12-25 — Training follow-ups

**Outcome.** The gaps left by the training organisation work, and five older
faults, are closed. No migration, and no change to stored values. The tracker is
**not re-scored**. Plan:
`docs/superpowers/plans/2026-12-25-training-follow-ups.md`.

Older faults:

- "Log this exercise" opens the log form on that exercise. It did nothing.
- An exercise's page follows a workout logged over it, graphs included.
- The log form saves only the fields the chosen exercise shows, and a load
  hidden by a change of exercise no longer shows as volume.
- A planned exercise that was never done is not in that exercise's history.
- In Arabic, a row with no numbers on the Training screen names its type in
  Arabic. Foam rolling said "Release".

Left by the training organisation work:

- VoiceOver reads "Nothing here is primarily this muscle". No shipped muscle
  shows the line, so it was checked with the line forced on, through the
  accessibility value a UI test reads, and no kept test covers it.
- Extra spaces in secondary muscle names are removed, equipment names that
  differ only in capitals have a fixed order, and one rule tidies both.
- UI tests pick an exercise by body area in the template and program screens.

**Left as it is.** The exercise lists are re-read on each return to the
browser's first page. Measured on an iPhone 16 Pro on 2026-12-26, with the
1,085 shipped exercises, ten reads each in a temporary copy of the app:

| Build | No history | 2,000 logged bouts |
|---|---|---|
| Debug | about 11 ms | about 15 ms |
| Release | about 5 ms | about 6 ms |

That is far under the 100 ms at which caching was to be proposed.

### What ran

| Check | On | Result |
|---|---|---|
| `swift test` (macOS) | `bc7f0b1`, with `master` merged | 453 XCTest (1 skipped) and 1,339 Swift Testing passed |
| App build for the simulator | `bc7f0b1` | Succeeded |
| The new UI tests and the ones around them | iPhone 16e simulator, before the merge of `master` | Passed |

The template test `testApplyingATemplateFillsTodayAndStaysEditable` failed on a
simulator holding entries from earlier runs, with and without this work, and
passed on a clean one.

GitHub then ran the app build, the core tests and the whole UI suite on
`6ffd33c` (run 51749838216), and all three passed.

**Not run:** the new screens by hand on a real iPhone (only the read above was
timed there), and VoiceOver by ear.

## 2026-12-24 — Training organisation: body area, muscle, exercise

**Outcome.** An exercise is found by body area, then muscle, then name, with
filters (equipment, type, done before) and a remembered sort. The library and
every "choose exercise" screen use the same browser. The Training screen is
grouped into Workouts and Library. No migration, and no change to exercise ids
or stored values. The tracker is **not re-scored**. Plan:
`docs/superpowers/plans/2026-12-24-training-organisation.md`; decisions:
`CONTEXT.md`, "Finding an exercise: body area, muscle, exercise".

Two faults found on the way are fixed here: the open library did not follow a
workout logged over it, and the 302 line drawings were white on white in light
mode.

### What ran

| Check | On | Result |
|---|---|---|
| `swift test` (Linux container) | `5fa92ce` | 443 XCTest and 1,322 Swift Testing passed |
| CI: core tests, app and widget build | `ee9c9e6` | passed |
| CI: whole UI suite, split over four machines | `ee9c9e6` | 132 of 132 passed (131, and one temporary screenshot test since removed) |
| Merge with `master` at `54aa32c` (Linux container, core only) | `0740f8c` | merged cleanly; 452 XCTest (1 skipped) and 1,327 Swift Testing passed |
| Screenshots looked at: Arabic, and English at the largest text size | `ee9c9e6` | every page readable, every row in reach |

Only the temporary test, its workflow file and this page changed after
`ee9c9e6`.

### What did not run

- **UNRUN: a real iPhone.** Everything above is a simulator or a container.
- **UNRUN: VoiceOver.** Labels were read in the code, not listened to.
- **UNRUN: dark mode** for the line drawings. They use the palette's text
  colour, which has a dark value.
- **UNRUN: a native Arabic reader.** 55 new strings are drafts.
- **UNRUN: speed on a phone.** Loading the index took 34 ms in a debug
  container.

## 2026-11-03 — Fresh re-score of `ede0763`; both UI failures root-caused

**Outcome.** The tracker stays at **1,130 of 1,200 (94.2 %)**. No phase
moves. Work since 2026-10-20 (shared-backup encryption, PR #22; pantry
persistence test, PR #23) has no rubric line, so it adds nothing. Two UI
tests failed in a clean run and again on their retry. Both are root-caused in
the test helpers and fixed on this branch.

### The table

Formula: the total is the plain sum of the 12 phase scores; percent = total ÷ 1,200.

| # | Phase | Was | Now | Evidence |
|---|---|---:|---:|---|
| 1 | Foundation | 100 | 100 | Core green (below) |
| 2 | Readiness | 98 | 98 | |
| 3 | Hydration & Caffeine | 92 | 92 | Device check outstanding |
| 4 | Training | 98 | 98 (held) | `testApplyingATemplateFillsTodayAndStaysEditable` failed in the run and its retry ("exercise 1 is missing from the catalog"). Cause is the test helper, not the feature (Tasks 1). Fixed here: both Training suites 18 of 19 with the search fix alone, then the failing test 3 of 3 with the `isRevealed` fix |
| 5 | Nutrition | 96 | 96 | Pantry persistence test (PR #23) has no rubric line; 98 still needs T07/T08 |
| 6 | Fasting & Prayer | 96 | 96 | Cap until a device run |
| 7 | Body & Wellness | 95 | 95 (held) | `testSidedLoggingWarningAndPersistence` failed in the run and its retry ("the side switch did not turn off"). Cause is the test helper: the tap landed on the bottom bar (Tasks 2). Fixed here: 6 of 6 for the switch, then the suite 5 of 5 |
| 8 | Regional Food Data | 87 | 87 | Assumes D_full = 30 (not confirmed; 82 at 50) |
| 9 | Digestion & Urination | 95 | 95 | Advisory still a draft |
| 10 | Insights | 95 | 95 | |
| 11 | Notifications | 93 | 93 | Device check outstanding |
| 12 | Migration & Completion | 85 | 85 | Backup encryption closes BRD §8's export item (owner, 2026-11-01) but has no rubric line. Device restore outstanding |
| | **Total** | **1,130** | **1,130** | 1,130 ÷ 1,200 = 94.2 % |

### What was run

All on a clean export of `ede0763`, iPhone 16e simulator, no retries, local
(not CI), unless named otherwise.

| Check | Result |
|---|---|
| `swift test` (Swift Testing) | 1,209 tests in 133 suites passed |
| `swift test` (XCTest) | 431 executed, 1 skipped (`NutritionRealBundleTests`, needs the real bundle), 0 failures |
| UI suite, `ede0763` | 110 executed, 108 passed, 2 failed (the two above) |
| Retry of the two, `ede0763` | Both failed again, same messages |
| Training fix, both Training suites | `TrainingProgramUITests` 13 of 13; `TrainingHistoryUITests` 5 of 6 with the search only (exercise 69 then missing), 3 of 3 after the `isRevealed` change |
| Body circumference ×3, `ede0763` | 2 passed, 1 failed (line 17) |
| Body circumference, this branch | 1 of 1 with a debug probe, then 3 of 3 without |
| Body circumference ×6, `ede0763` with a probe | 4 passed, 2 failed; both failures had the switch's middle at 728.8 and 738.5 pt, every pass at 727.8 or less |
| Body circumference ×6, bar fix | Switch toggled every time; 1 failure at line 77 (a deleted row read too soon), fixed |
| Body circumference suite ×5, both fixes | 5 of 5 |

**Not run:** the Arabic-pass UI run (`.github/workflows/ci.yml`), CI on this
branch, the whole UI suite on this branch, anything on a device.

### Tasks

**1. Training picker: root-caused.** Two causes, both in the test helpers.

- `f776263` made the Training tests type the exercise's name into the
  catalog's search instead of scrolling 1,085 lazy rows, but only in
  `TrainingProgramUITests`. `TrainingHistoryUITests.addTemplateExercise` kept
  scrolling. `narrowCatalog(to:)` now lives in `UIScrollSupport.swift` and both
  suites call it.
- With the search in place, exercise 69 (Ab Wheel Rollout, the only result)
  was still "missing". A probe showed the row at y 123 and the navigation bars
  `Templates` (ends at 153, beneath the sheet) and `New template` (ends at
  111). `isRevealed` used the lowest bar as its ceiling, so a visible row
  under the sheet's own bar counted as hidden. It now uses the last
  (frontmost) bar. This touches every `reveal()` call; only the Training and
  circumference tests were re-run, so the full suite on CI should confirm it.

**2. Body circumference switch: root-caused.** `isRevealed` took the bottom
bar's top edge from its "Today" tab (747 pt). The bar's own top is 728 pt: its
top padding and the raised quick-log action sit above the tab. A row whose
middle fell between 728 and 739 counted as revealed, and the tap at its middle
hit the bar, so the switch never moved, on the first tap or the retry. The
failure screenshot shows the switch half under the bar. The probe runs above
split exactly at that line. The bar now has the accessibility identifier
`almanac-tab-bar` and `isRevealed` reads its floor from it (728 in every run),
keeping the tab as a fallback. Like task 1, this touches every `reveal()` call.

The fixed run then failed once at line 77: the test read the deleted row the
instant after tapping Delete, while it animated out. It now waits up to 5 s.

The Readiness recovery-day "dropped tap" (2026-10-20, task 4) is also a switch
tapped after `reveal()`. The same band may explain it; not shown.

### Owner-side, unchanged

Three iPhone checks (`docs/device-checklist.md`); confirm D_full; review and
merge PR #24 (shifts on Profile); native review of the Arabic drafts. The
licence emails are dropped (owner, 2026-11-03: a better route was found).

## 2026-10-22 — The bottom bar: Today, Trends, [+], Journal, Settings

**Outcome.** The owner's 2026-10-22 roster is built
(`docs/features/owner-decisions-2026-10-22.md`). Five equal columns, the action
third; Modules is renamed Journal; Settings is a tab and Profile is inside it;
tapping the tab already showing pops it to its root; on iPad the bar's row is
capped at the content column's 760pt and centred. The capture path is
unchanged. **Not re-scored**: no rubric line covers the bar. Supersedes the
2026-09-27 entry's roster below.

- **Core.** `AppTab` is `today, trends, journal, settings`; `AppBar.slots` is
  generated from it with the action inserted in the middle. `AppTab.BarGroup`
  is gone. `AppRoute.settings` is now `.settingsRoot` (hidden), `.profile`
  belongs to `.settings` and has no index row, and `AppRouteSection.app` is
  removed. `TabRouting.plan(…reselecting:)` clears the tapped tab's stack only
  when it is the one showing. `AlmanacIcon.journal = "book.closed"`.
- **App.** The bar renders `AppBar.slots`; the action keeps its accent and its
  sheet, its label is "Add a record" and its hint names all five quick-log
  destinations. The xLarge clamp on the captions keeps, with its reason
  written. Re-tap clears the coordinator path *and* gives the tab root a new
  identity, because a plain `NavigationLink { … }` push is in no path.
  `ModulesView` is `JournalView`; Settings has its own `NavigationStack` on
  the coordinator's path, with Profile as its first row.
  `AlmanacMetrics.contentWidth` (760) replaces four literals.
- **Strings.** Journal is **المفكرة**, the action إضافة سجل — both proposals
  for the owner's read. "Modules" and "App" leave the core table; "Modules",
  "Modules unavailable" and the old hint leave the app catalog.

### What was run

| Check | Result |
|---|---|
| `swift test` | **PASS** — 1,215 tests in 133 suites, 0 failures (23 routing tests, 7 new) |
| App + UI-test build | **PASS** — `build-for-testing`, generic iOS Simulator |
| Full UI suite, a fresh iPhone 16e simulator (iOS 26.3) | **113 run, 106 passed, 7 failed.** Every test touching the bar, Journal, Settings or Profile passed, including the new `testRetappingSettingsReturnsToItsRoot`, `testRetappingJournalReturnsToTheIndex`, `testTheLastSettingsRowClearsTheBottomBar`, `testProfileOpensFromSettings`, and both `ArabicUITests` |
| The 7 failures | 2 × `AllergenFilterUITests` ("the food search never opened", the quick-log Food sheet): **both passed on rerun alone.** 5 × `TrainingProgramUITests` ("exercise 1 is missing from the catalog", line 969): one passed on rerun; four failed again. **Master `8b3cfb0` fails the same way on the same simulator** (`testEnteringActualsUpdatesBothGraphs`, `testVariantModeToggleAppliesToBothGraphsAndShowsTheNote`, both line 969): `reveal` drags the day screen's list beneath the catalog sheet. Pre-existing, not this change |
| VoiceOver order | **PASS** — `testTheBarReadsInOrder`: Today, Trends, Add a record, Journal, Settings |
| `capture.sh` + `measure.sh` (light, dark, largest type) | Largest type: **no findings**. Light 0.9 % and dark 1.6 % off-token: the status bar and Today's system switches — a pixel count puts **none** of those colours inside the bar. Rules one weight, 1.00pt |
| Arabic, by eye | The bar mirrors (اليوم, الاتجاهات, +, المفكرة, الإعدادات from the right); nothing truncates |
| iPad Pro 11-inch, by eye | Capped and centred: slots 152pt apart (760 ÷ 5), the action on the screen's midline |
| Device | **UNRUN** — simulator only |
| XcodeBuildMCP walk (Today → Journal → Settings → Quick Log) | **UNRUN** as a hand-driven walk; the same path is covered by the UI tests above |
## 2026-11-01 — Months of demo history on request

**Outcome.** Not re-scored; no rubric line covers it. A launch with
`-AlmanacSeedDemoHistory <days>` (1–180) plants that many days of history
in every module, so the app can be looked at as it is after long use:
water, meals, training (push, pull, legs, run), sleep, resting heart rate
and HRV, the morning readiness score, mood, weigh-ins and Sunday scans,
circumferences, digestion and two supplements. The values come from a
seeded generator, so the same window gets the same numbers; there are rest
days and missed days, and weight drifts down, lifts creep up and resting
heart rate eases. Today stops at the current hour.

`DemoHistorySeedPlan` (`Sources/AlmanacCore/Demo/`) writes through the same
stores a person's entries do. It is gated as `VitalsSeedPlan` is: a launch
argument no ordinary launch carries, and `#if DEBUG` around its one call
site in `LaboratoryModel`. It adds rows rather than replacing them, so it
does nothing when a training session already exists in its window.

### What ran

- **Pass:** `swift test --filter DemoHistorySeedPlan` — no plan without the
  argument, or with 0; a 28-day plan leaves none of the twelve tables empty;
  a second apply plants nothing.
- **Pass:** app build (iPhone 16e simulator, iOS 26).
- **Run in the app, 2026-10-23:** 90 days on the simulator's database.
  Before and after, from the two copies kept for it: training sessions 0 →
  44, bouts 0 → 153, water 9 → 666, food 3 → 812, sleep 0 → 90, readiness
  5 → 90, mood 0 → 83, body composition 1 → 85, circumferences 0 → 30, bowel
  6 → 76, urination 0 → 151, supplements 2 → 147.

## 2026-10-23 — Deleting a record asks first

**Outcome.** Not re-scored. Every swipe or menu delete of a stored record now
raises an alert naming what goes, with Cancel, before anything is written.
Until now no delete asked (a backup restore was the only confirmed action of
its kind); a stray swipe on a meal, a water entry or a training session
deleted it on the first tap. The design-system doctrine already required a confirmation where the
result cannot be undone (`.opencode/skills/almanac-design-system/SKILL.md`,
"Native iOS conventions").

| Where | What asks |
|---|---|
| Hydration, Training (today's lists) | `onDelete` now queues the rows; the alert deletes them |
| Nutrition, Digestion, Supplements (log entries), Vitals, Body composition, Body circumferences | the row's swipe and context-menu Delete |
| Activity-ring day editor | water, nutrition and training rows |
| Programs, program days, pool items, workout templates | the menu or swipe Delete |

Left as they were, on purpose: removing a pantry item (it is re-added from
search, and is not a health record), the in-editor exercise list of a template
not yet saved, and a supplement plan, which is discontinued rather than deleted.

The shared pieces are `almanacDestructiveConfirmation` and
`almanacConfirmation` in `DesignSystem.swift`: an alert, not a
`confirmationDialog`, because a swipe has no anchor and an unanchored dialog
on iOS 26 is the Cancel-less popover `KitchenUITests` already hit. UI tests
that delete go through `XCUIApplication.confirmDeletion()`, and
`TrainingProgramUITests.testDeletingAProgramAsksFirstAndCancelKeepsIt` drives
Cancel keeping the program and a confirm removing it.

Every new string has Arabic in `Localizable.xcstrings`, and so do the two the
Data Sources & Licenses page (`59a4e24`) added without it. The program's day
count is three sentences (none, one, many) rather than an English "s" appended
to "day", so Arabic can form its own plural.

### What ran (iPhone 16e simulator, iOS 26.3)

- App build with `SWIFT_EMIT_LOC_STRINGS=YES`, then
  `check_catalog.py --strict`: no key outside `Native/Almanac/Prototypes/` is
  without Arabic. The 14 that remain are the uncommitted Today prototypes'.
- **Pass:** `testDeletingAProgramAsksFirstAndCancelKeepsIt` (Cancel on a
  program, a confirmed delete on a day of the run's own),
  `BodyCircumferenceUITests`, and the `TrainingProgramUITests` cases that
  delete vitals readings through the alert.
- **Fail, and not from this change:** every test that adds an exercise
  through the picker, at "exercise 1 is missing from the catalog" (8 in
  `TrainingProgramUITests`, 1 in `TrainingHistoryUITests`). Two of them were
  run on a clean checkout of `59a4e24` and fail there at the same line. The
  failure the 2026-10-20 entry calls rarer is now every run on this simulator.
- **`UNRUN`:** the delete steps inside those picker tests (a bout from
  Training's today list, the session clean-up helper), because each test
  fails before reaching them.

## 2026-10-20 — Re-score after the Oct 19 work; App Intents driven; audit merged; backups need an email

**Outcome.** The tracker stands at **1,130 of 1,200 (94.2 %)**, up from 1,126.
Migration & Completion rises from 81 to **85**: all three §6.21 App Intents
are now run by a test. The Oct 19 work (exercise library, Open Food Facts,
USDA pipeline, food merge map) adds no points: no rubric line covers it, and
its three merge logs are not reviewed by the owner yet. No phase is lowered,
but Training's 98 is a call, not a certainty: its exercise-picker test failure
("exercise 1 is missing from the catalog") is **not** fully fixed. `02ebecb`
(merged with the audit) made it rarer; it came back once in four full runs
since, and passed on the retry (below).

### The table

Formula: the total is the plain sum of the 12 phase scores; percent = total ÷ 1,200.

| # | Phase | Was | Now | Evidence |
|---|---|---:|---:|---|
| 1 | Foundation | 100 | 100 | |
| 2 | Readiness | 98 | 98 | The owner-accepted retry stays. The dropped tap is **not** root-caused (below), so nothing is added |
| 3 | Hydration & Caffeine | 92 | 92 | Device check outstanding (water in Apple Health) |
| 4 | Training | 98 | 98 (held; a call) | Exercise picker: `reveal()` scrolled the list beneath the sheet; `02ebecb` fixed that case. 13 of 13 Training UI tests green with nothing retried in 39402931837, 39402967540 and 39404296542, but `testEquipmentVariantPickerOffersTheFiveAnswers` failed once in 39443200247 at the same step ("exercise 1 is missing from the catalog", line 969) and passed on its retry. Not lowered, because the failure is the test reaching a row in a 1,085-row list, not the feature; see CONTEXT.md. The exercise library itself has no rubric line; its merge log awaits the owner |
| 5 | Nutrition | 96 | 96 | Open Food Facts and the USDA/merge-map work have no rubric line; 98 still needs T07/T08 |
| 6 | Fasting & Prayer | 96 | 96 | Cap until a device run |
| 7 | Body & Wellness | 95 | 95 | |
| 8 | Regional Food Data | 87 | 87 | Assumes D_full = 30 (not confirmed; 82 at 50). The food merge map never merges Almanac's own dishes |
| 9 | Digestion & Urination | 95 | 95 | Advisory stays a draft, not clinician-reviewed |
| 10 | Insights | 95 | 95 | |
| 11 | Notifications | 93 | 93 | Device check outstanding (reminder on time). See "Contradictions" for the audit's reconcile bug |
| 12 | Migration & Completion | 81 | **85** | `OwnerRequestedFeaturesUITests.testTheFastingWidgetsIntentsStartAndEndAFast` runs `StartFastIntent` and `EndFastIntent`. With `LogWaterIntent` that is 3 of 3: +5 × 3 ÷ 3 = 5 over 80, so 85 (it was +1 for 1 of 3). Device restore outstanding |
| | **Total** | **1,126** | **1,130** | 1,130 ÷ 1,200 = 94.2 % |

### What was run

| Check | Run | Result |
|---|---|---|
| Master at `12fd3a1` | 39274604596 | All three jobs green on attempt 1. One UI test failed once and passed on its retry: `TrainingProgramUITests.testDeletingOrAbandoningASessionDoesNotConsumeARotationStep` ("exercise 1 is missing from the catalog", line 969) |
| Audit branch at `bccc044` | 39278476929 | Attempt 1 red: `testVariantModeToggleAppliesToBothGraphsAndShowsTheNote` failed on both tries and `testEnteringActualsUpdatesBothGraphs` once, all at the exercise picker. Attempt 2 green |
| PR #21 head `02ebecb` | 39402931837 (push), 39402967540 (pull request) | All green: 108 UI tests, "Summarise failures" empty (nothing failed even once), Arabic pass green |
| This branch at `d908ab1` (tasks 3 and 6) | 39404296542 | All green: 109 UI tests including the new fasting-intent test, nothing failed even once, Arabic pass green; `swift test` green with the new lab test |
| This branch at `4a3b486` (email gate) | 39421125872 | Green, but the new `testCreatingABackupNeedsAValidEmail` failed once ("Profile never opened") and passed on its retry. Not merged on that |
| `PhoneMigrationUITests` ×10, no retry, after `d0e98ff` (scratch) | 39443214069 | 20 of 20 passed (each test 10 times) |
| This branch at `d0e98ff` | 39443200247 | Green. The backup tests passed first time. One unrelated retry: `TrainingProgramUITests.testEquipmentVariantPickerOffersTheFiveAnswers` ("exercise 1 is missing from the catalog") |
| Fasting intents test, 12 times in a row | 39403814495 | 12 of 12 passed |
| Start intent disabled (scratch) | 39404164035 | Test failed at "no fast is running after the start intent" (line 465) |
| End intent disabled (scratch) | 39404168678 | Test passed the start and failed at "the fast the start intent began is still running after the end intent" (line 471) |
| Lab import without the transaction (scratch) | 39404048319 | Only the new test failed: 2 reports and 1 row outlived the failed import; the other 413 XCTest and 1,204 Swift Testing tests passed |

### Tasks

**1. Audit branch merged.** PR #21 (`48e16f7`, `bccc044`, and `02ebecb` from the
session that wrote it). Its first CI run was the first compile; it compiled,
and `swift test` passed. The UI failure was the test helper's: with a sheet
open, `reveal()` scrolled the list beneath it, which the 1,085-exercise
catalog of Oct 19 exposed. `02ebecb` fixed that case; the same message came
back once since (Training row above), so it is not fully fixed. The Codex review found nothing.
Merged into master as `0cc4e39` (merge commit, no conflicts with this
branch's lab-import change: the two touch different parts of the file).

**2. Master at `12fd3a1`:** green, with the one retried Training test above. It
is the same exercise-picker failure, so the merge of `02ebecb` covers it.
Not re-run.

**3. StartFast and EndFast App Intents driven.** A DEBUG launch argument,
`-AlmanacRunFastIntent start|end`, runs the widget's own intent against the
app's database, the way `-AlmanacRunLogWaterIntent` does. The test runs the end
intent first (so a fast left by an earlier run cannot pass for the start),
then start, then end, and checks the Fasting screen's intermittent half each
time by a control only that state shows. Both mutation runs above show it fails
without each intent.

**4. Recovery-day dropped tap: not root-caused.** A scratch run (39403814495)
ran the test as it stood at `12fd3a1` with the retry removed, 12 times (48
taps), and a variant that scrolls without momentum, 12 times (48 taps).
It also ran an experiment that taps the switch 36 times after a flick, after
a flick and 4 s, and after a held drag. **No tap was dropped, in any mode.**

- Ruled out: a coasting scroll eating the tap. That was my first hypothesis. XCTest waits
  for the app to go idle before it taps, so even the "tap right after a flick"
  trials landed 3.6 to 4.9 s after the release.
- No alert was on screen in any of the 48 taps (not ruled out inside the full suite).
- Measured: each change of the switch moves it by 22 pt. The recommendation
  card above it changes by one line of text. The switch's own hit area is
  about ±15 pt around the row's middle. So a change to that card *between*
  XCTest reading the frame and the tap would put the tap off the switch. That
  matches the earlier log ("XCTest had to re-find Today's list three times"),
  but it is not shown: it did not happen once in 132 taps outside the full suite.

Not done: no retry added, no fix committed, no points. The next step that
would settle it is a run of the *full* suite with the retry off and the
switch's frame logged just before and just after the tap.

**5. Re-score:** the table above.

**6. Lab CSV import is one transaction.** `LabReportCSVImport.importReports`
runs its whole loop in one `Database.transaction`. `LabStore.upsertReport` and
`LabStore.record` nest inside it as savepoints. `testAnImportThatFailsPartwayLeavesNothingAndReimportsCleanly`
fails the file's last row with a temp trigger. Nothing is left behind, and the
retried import creates each report once and is then unchanged on a third import.

### Contradictions found

- **"`LabStore.record` cannot be nested inside another transaction"** (handoff,
  audit, and the `LabStore` doc comment of 2026-09-08). The code disagrees:
  `Database.transaction` has nested as a SAVEPOINT since `be9dd3b`
  (2026-09-15), pinned by `DatabaseTests.testTransactionsNest`. The comment is
  corrected; the code and its tests win.
- **App Intents worth "about +2"** (handoff). The recorded formula
  (`CONTEXT.md`, "Scoring the 2026-10-17 merge": "Slice 12 rises to 85") gives
  +4 over 81. The formula is used.
- **Notifications 93 vs the audit's reconcile bug.** The audit found that
  every reconcile re-added every reminder (`NotificationScheduler.matches`).
  No test or run counted for 93 was about that comparison, so nothing is
  lowered, but no test pins the fix either.
- **Backups "limited to signed-in users" vs BRD §1 principle 5** ("no
  accounts"). Settled by the owner's answer: a valid email on the profile,
  kept on the phone; no account and no server (below).
- **"Registration" (CONTEXT.md, Language) describes a first-run flow that the
  app does not have.** `registeredAt` and `markRegistered` exist in the core;
  nothing in the app calls them. The email gate does not depend on them.

### Backups need a valid email (owner, 2026-10-20)

Asked which sign-in counts, the owner answered "As long as the user is
registered with a valid email". Built (not scored; no rubric line):

- Migration 068 adds `profile.email`. `ProfileEmail` accepts a well-formed
  address only, and `ProfileStore.updateEmail` refuses anything else.
- Profile has an Email field. Backup & restore disables **Create backup**
  until a valid email is saved, and says why. Import and restore are not gated.
- Tests: `ProfileEmailTests` (the rule, a round-trip, a refused address
  keeping the saved one, `mayCreateBackup`), the upgrade list in
  `BodyMeasurementTests` (now through 068), and
  `PhoneMigrationUITests.testCreatingABackupNeedsAValidEmail`. The A4 test
  now sets an email before it backs up.
- Four new Arabic strings are drafts, not reviewed by a native speaker.

### Unconfirmed decisions logged (CONTEXT.md, "Backups (2026-10-20)")

**None of these has been confirmed.**

- *Superseded:* "Backups will not be encrypted" was overruled on 2026-10-22, and
  the owner confirmed on 2026-11-01 that encrypting shared copies closes BRD §8's
  export-encryption item (CONTEXT.md, "Backup encryption").
- The email stays on this phone; no account, no server. *Overrule by:* asking
  for an online account (a server, its cost, and a change to BRD principle 5).
- "Valid" means well formed, not confirmed by mail. *Overrule by:* asking for a
  confirmed address (needs a server).
- "Registered" means the email is saved, not `registeredAt` (no registration
  screen exists). *Overrule by:* building that flow and adding `isRegistered`
  to `UserProfile.mayCreateBackup`.
- Only creating a backup is gated, not import or restore. *Overrule by:* gating
  restore in `BackupView`.
- The phone's Apple ID is not checked (it needs an iCloud entitlement the app
  does not have). *Overrule by:* asking for it.

### Owner-side, unchanged

Three iPhone checks (`docs/device-checklist.md`; about +9); clinician review of the
digestion advisory; D_full; 15 more dishes (about +13 at 30); the Diet Profile
Addendum (T07/T08, about +2; not in the repo); native-speaker review of the
Arabic; the Oct 19 merge logs; the USDA SR Legacy and FNDDS build on the lake;
D9 (does restore re-derive fasting windows?).

Scratch branches to delete (this session cannot delete branches):
`claude/scratch-mutation-start-intent-2026-10-20`,
`claude/scratch-mutation-end-intent-2026-10-20`,
`claude/scratch-mutation-lab-csv-2026-10-20`,
`claude/scratch-tap-diagnosis-2026-10-20`.

## 2026-10-19 — Exercise library and Open Food Facts (steps 8 and 9)

**Outcome.** Not re-scored: the owner's merge-log review is still to come.

| Piece | State | Where |
|---|---|---|
| Exercise library | 783 free-exercise-db exercises shipped with a photo; 132 workout-guide rows extended with the sources that matched them; 1,085 exercises. wger contributes to merged records only: its images are on wger.de, which this session could not reach, so 679 wger-only groups are held. | `tools/exercises`, `ExerciseLibrarySeed`, Migration 066, `docs/features/exercise-merge-log.md` |
| Open Food Facts | 3,514 Gulf packaged products in their own ODbL file, read in place (never copied into the person's database or backups), searchable by name, brand or barcode, loggable like any food | `tools/openfoodfacts`, `OpenFoodFacts`, `docs/features/open-food-facts.md` |
| USDA SR Legacy and FNDDS | Pipeline code and tests on synthetic data; the real build runs where the food-data lake is (fdc.nal.usda.gov is not reachable from the cloud session) | `tools/nutrition` |
| One record per real item | Exercises and Open Food Facts merged and logged; foods across the reference sources: see the food merge log | the three merge logs |

## 2026-10-17 — Readiness back to 98: the owner accepts the retried tap

**Outcome.** The tracker stands at **1,126 of 1,200 (93.8 %)**. Readiness goes
from 94 back to **98**.

`ReadinessRecoveryDayUITests` failed twice with one dropped tap on the switch.
9448b1f (another agent) made the test settle the switch, wait 2 s, and tap once
more if the value has not moved. The owner accepted that as the fix on
2026-10-17 ("Yes I accept"). The test still fails if the app snaps the switch
back, because the second tap fails the same way. Since then it has passed on
every run: 24fb12c push, 7445aee push, and 7445aee pull request (attempt 2).

| # | Phase | Was | Now | Formula |
|---|---|---:|---:|---|
| 2 | Readiness | 94 | **98** | Recovery-day UI test green with the retry the owner accepted |
| | **Total** | **1,122** | **1,126** | 1,126 ÷ 1,200 = 93.8 % |

**Not explained:** why a settled switch sometimes drops a tap. The same thing
was seen once on a local simulator.

**The pull-request failure on 7445aee** (attempt 1, 39041062575) was not a
dropped tap. `AllergenFilterUITests`, which runs first, timed out *launching
the app* in `setUp`. The "Print the failing tests' attachments" step showed
it. CI now boots the simulator and waits for the boot before the suite starts
(`.github/workflows/ci.yml`, "Boot the simulator").

## 2026-10-17 — the other session's work scored; Readiness back to 94

**Outcome.** The tracker stands at **1,122 of 1,200 (93.5 %)**. Slice 8 rises
with the first 15 regional dishes and the food source line. Slice 12 rises by
the one App Intent a test now runs. Readiness drops back to 94: its recovery-day
UI test failed again.

`da1da96` merges `claude/owner-calls-2026-10-17` (another session's work:
45d4e81, 876a803, ab74cc0, 7270017, b38933c). Pull-request run 39016050844 was
all green. Push run 39016047198 failed one test and passed the rest, the
Arabic pass included.

| # | Phase | Was | Now | Formula and evidence |
|---|---|---:|---:|---|
| 2 | Readiness | 98 | **94** | `ReadinessRecoveryDayUITests` failed again at line 98 ("the recovery-day switch did not move to 1"), the same as at `76ed79b`. A second failure makes it a known failing test, so the +4 is withdrawn until it is diagnosed. Its passes were 4 of 6 runs |
| 8 | Regional Food Data | 50 | **87** | 20 + 25 + 15 + **15** + 25 × min(1, 15 ÷ 30) = 87.5, rounded down. In-app 5 → 15: each food search row names its source in its Attributions entry's words (7270017; `AttributionTests.foodSourceNameMatchesItsCredit`, `AllergenFilterUITests.testEachFoodSaysWhereItCameFrom`). Content: 15 dishes ship and are searchable (876a803; `NutritionBundleImportTests.testTheShippedRegionalDishesAreSearchableAndNotThePersonsOwn`; pipeline tests 109) |
| 12 | Migration & Completion | 80 | **81** | One of the three §6.21 App Intents is run by a test (`testTheWaterWidgetsIntentLogsOneGlass`). The planned +5 for "a test that runs the App Intents" × 1 ÷ 3 = 1.7, rounded down. `StartFastIntent` and `EndFastIntent` are not driven |
| 3 | Hydration | 92 | 92 | Audit rows 14 and 16 are now closed (App Intent driven; Health access per feature, 45d4e81). No points were planned beyond 92, so none are added |
| | others | | unchanged | |
| | **Total** | **1,088** | **1,122** | 1,088 − 4 + 37 + 1 = 1,122; 1,122 ÷ 1,200 = 93.5 % |

**Calls I made in scoring, none confirmed by the owner** (each also in
`CONTEXT.md`, "Scoring the 2026-10-17 merge"):
- D_full = 30 was the other session's build call. The owner has not set it. At D_full = 50, Slice 8 would be 82.
- The provenance points were meant for "the dish screen's provenance line". The source is shown on the search row, not on a dish screen. I counted it, because the gap was "shown by no view".
- App Intents are scored as 1 of 3, not the other session's +5.

**Recovery-day test.** The log shows one synthesised tap on the switch and then
6 s at value 0. Just before the tap, XCTest had to re-find Today's list three
times. My best reading is that the tap was synthesised from a frame that then
moved. That is unproven. The test now waits for the switch's frame to settle
before tapping, as the Training test does. If it still fails, the message
names the value, the frame, any alert and the card's text. No assertion is
removed.

## 2026-10-17 — `5893597` green on both runs: Hydration 92

**Outcome.** The tracker stands at **1,088 of 1,200 (90.7 %)**. Hydration goes
from 90 to **92**. The entry below set that condition: a merged head green on
both its push run and its pull-request run. `5893597` met it: run 39008793383
(push) and run 39008796757 (pull request) passed every job. That includes the
whole UI suite, the Arabic pass, and every caffeine and night-hydration test.

| # | Phase | Was | Now | Evidence |
|---|---|---:|---:|---|
| 3 | Hydration & Caffeine | 90 | **92** | `DrinkCaffeineTests` (13), the night-reminder core tests (4), and the two caffeine UI tests plus the "Not yet in Apple Health" UI test passed on both runs. Audit rows 2–5, 7 and 10 are closed (`docs/features/hydration-audit-2026-10-16.md`). Rows 14 and 16 are open on this branch |
| | others | | unchanged | |
| | **Total** | **1,086** | **1,088** | 1,088 ÷ 1,200 = 90.7 % |

**Modules navigation.** The three tests that failed after a fresh launch passed
on both runs: AllergenFilter, NotificationSettings and TrainingProgram, which now
check through `openModulesTab()` that Modules opened. No failure has come back,
so there is still no root cause. If one returns, its message says which tap
did not take.

## 2026-10-17 — the merged head's CI: Hydration held at 90

**Outcome.** The total stays **1,086 of 1,200 (90.5 %)**. Hydration does not go
to 92 yet. Commit `3c86b00` passed every check in one of its two CI runs, but
failed two UI tests in the other. Those failures are outside Hydration, but the
condition for raising it was a green merged head.

| Run | Event | Result |
|---|---|---|
| 39000825067 | pull request | all green, incl. AllergenFilterUITests (its re-run) and every caffeine and night-hydration test |
| 39000822026 | push | 2 UI failures: `NotificationSettingsUITests.testTurningEverythingOffAsksFirst` ("Settings is not offered", 196 s); `TrainingProgramUITests.testStartWorkoutOpensTheProgramPicker` (the Training screen did not open after tapping its row, 22 s) |

**What is known.** All three failures since the caffeine work came on the
first navigation after a fresh launch. Each tapped the Modules tab and then
failed on a row: AllergenFilter (run 38974645011), NotificationSettings and
TrainingProgram. Each of these tests passed on the same commit in another run.
The caffeine work changes no Modules or navigation code. History over 200 runs: `testTurningEverythingOffAsksFirst` failed 13 times
before (from 2026-09-29), and AllergenFilter's toggle test 7 times. Before the caffeine
work, 3 of 86 completed UI jobs had a Modules-navigation failure. Since it, 2 of 3
did. That is too few runs to call it a regression, and too many to call it
nothing.

**What is not known.** Whether the Modules tab tap was lost or the row tap
was. None of the three tests checked that Modules opened before looking for
a row. The result bundle could not be downloaded from this session (the
proxy refuses the artifact host).

**Done.** `openModulesTab()` (`UIScrollSupport.swift`) taps the tab and asserts
the Modules bar appears, naming the bars on screen if not. The three tests use
it, and the Training test's row tap now reports which bars it saw. No test is
loosened: each assertion they had is still made, and one more is added. The
next failure will say which tap did not take.

**Score formula.** Unchanged from the entry below: the sum of the 12 phase scores
is 1,086, and 1,086 ÷ 1,200 = 90.5 %. Hydration 90 → 92 (1,088) once a merged head is green on
both runs, or once these failures are diagnosed and shown not to touch it.
Notifications, Training and Slice 8 are not raised or lowered: their tests
pass in the other run, and the failing step is the shared navigation, not the
feature.

## 2026-10-17 — A4 driven, recovery-day test green, caffeine and night hydration merged

**Outcome.** The tracker stands at **1,086 of 1,200 (90.5 %)**: over 90 %.
Readiness takes its planned 98, and Slice 12 rises to 80 on the phone-migration
test. Hydration's caffeine and night-reminder work is merged and passed every
check but one unrelated UI test, so Hydration is **held at 90** until the run
on the merged head (`9da790f` plus this entry) reports.

### What ran (CI)

| Run | Head | Result |
|---|---|---|
| 38969848901, attempt 1 | `e55b51e` (main branch) | core and app green; **UI suite passed** (PhoneMigration and ReadinessRecoveryDay included); the separate Arabic screenshot pass afterwards failed |
| 38969848901, attempt 2 (re-run by the owner) | `e55b51e` | **all green**, Arabic pass included |
| 38974645011 | `9da790f` (caffeine branch) | core green (13 `DrinkCaffeineTests`, Migrations 063 to 065, the night-reminder tests); app build and "Untranslated strings" green; **UI 104 of 105**: both caffeine UI tests, the pending-Health assertion, PhoneMigration and ReadinessRecoveryDay passed; `AllergenFilterUITests.testAToggledAllergenIsStillThereAfterReopening` failed at line 246, "no Profile row in Modules", after 179 s |

**The allergen failure is not explained.** It passed in both attempts at
`e55b51e`, and the caffeine branch changes nothing on Modules or Profile. It is
the suite's first test alphabetically, on a fresh simulator, where the
first-launch reference install runs. That is a guess, not a cause. The run on
the merged head is its one re-run; if it fails again it is treated as real.

**The recovery-day failure of `76ed79b` did not recur**: the test has passed in
three runs since with no change to it or the app's Today screen. Not
root-caused; recorded here in case it returns.

### Re-score

| # | Phase | Was | Now | Why |
|---|---|---:|---:|---|
| 2 | Readiness | 94 | **98** | `ReadinessRecoveryDayUITests` passed in runs 38969848901 (twice) and 38974645011; the earlier failure did not recur |
| 3 | Hydration | 90 | **90** (92 pending) | Caffeine from drinks, custom and editable caffeine, the caffeine line on the logger, "Not yet in Apple Health", Health reconnected at launch, and Ramadan night reminders are built and tested (`docs/features/hydration-audit-2026-10-16.md`). Held for one run: the merged head's UI suite has not reported |
| 12 | Migration & Completion | 75 | **80** (estimate) | Scenario A4 driven: `PhoneMigrationUITests` passed three times; 6 of A4's 10 steps pass, 4 are device only (`docs/acceptance-checklist.md` §9). Split used: +5 of the 8 this session estimated for A4, in proportion to the steps driven. App Intents still not driven by a test |
| | others | | unchanged | |
| | **Total** | **1,077** | **1,086** | 1,086 ÷ 1,200 = 90.5 % (1,088 with Hydration's 92) |

### Also merged into this branch (`9eb4b4f`..`9da790f`)

Caffeine recorded with each drink and judged against intended sleep
(Migration 063); caffeine on custom drinks (064) and the person's own figure
for a catalog drink (065); the caffeine line on the drink logger; "Not yet in
Apple Health" on water entries; Apple Health reconnected at launch for someone
who connected before (it was hooked up only by tapping Connect, so nothing
synced after a relaunch); water reminders spread across the night on a fast
day. Choices in `CONTEXT.md`, each with an *Overrule by:* line.

## 2026-10-16 — Re-score of all 12 phases

**Outcome.** On the evidence in the repository and in CI, the tracker stands at
**1,077 of 1,200 (89.8 %)**, up from 964. Readiness is **held at 94** because
one of its UI tests failed in CI and is not yet diagnosed; if that test is
green on the re-run and stays green, Readiness takes its planned 98 and the
total is **1,081 (90.1 %)**. Slice 12's figure rests on a split of its 33
planned points that the handoff did not give; it is this session's estimate and
the owner (or whoever keeps the tracker) can move it.

### Method

The handoff's own per-phase targets are the ceiling: a phase gets its "AI-only"
or "with his inputs" figure only when every task the handoff tied to that rise
has a passing test or driven UI step at head. Evidence is CI at `76ed79b`
(run 38927873088: `swift test` green, 1,178 Swift Testing tests plus XCTest;
app build green; **AlmanacUITests 101 of 102**) and the earlier entries below
(iMac runs and revert-and-run checks of 16 Oct, not re-run here). Nothing on a
device was counted.

### The table

| # | Phase | Was | Now | Why |
|---|---|---:|---:|---|
| 1 | Foundation | 100 | 100 | |
| 2 | Readiness | 94 | **94** (98 pending) | A9 confirmed; recovery day built with core tests and a UI test (revert-checked 16 Oct); rows 7.10 and 7.11 pass in CI. **Held:** `ReadinessRecoveryDayUITests` failed at `76ed79b` (line 98, "the recovery-day switch did not move to 1"); it passed at `c10bc8d`, and nothing between touches the app or that test. Rule 4: no rise until diagnosed |
| 3 | Hydration & Caffeine | 90 | 90 | The §6 / A1 / A5 audit is not done |
| 4 | Training | 98 | 98 | |
| 5 | Nutrition | 92 | **96** | A6 serving count (`DishServingTests`, `KitchenSeedPlanTests` fails without it); Kitchen UI 9/9 and the template UI test pass in CI; carbohydrate kept per source (`tools/nutrition/README.md` "Carbohydrate", `NutritionDictionaryContractTests`). 98 needs T07/T08 |
| 6 | Fasting & Prayer | 88 | **96** | A1's four edge cases, revert-checked; A2 doc corrected; **T02 answered and built** (`FastsQuestionUITests` passes in CI). Cap 96 until a device run |
| 7 | Body & Wellness | 85 | **95** | Lab seeds (free T3, reticulocytes, liver panel, vitamin D binding protein, urinalysis: `LabCatalogSeed.swift`, `CatalogCoverageTests`); unit conversion and re-test (`LabConversionAndRetestTests`); profile fields (`ProfileFieldsTests`); Bristol credit (`AttributionsUITests`, CI). **G3, G4, G5 answered; G5 built** (163 verified LOINC codes). Contradiction: years of training is stored as a level, not a count, by design (`ProfileVocabulary.swift`) |
| 8 | Regional Food Data | 5 | **50** | Rubric approved (D2); entry below |
| 9 | Digestion & Urination | 85 | **95** | Bristol credit; **G1 built** (draft advisory, not clinician-reviewed) and **G2 built** (ring out of v1); Digestion UI suites pass in CI |
| 10 | Insights | 90 | **95** | G2 built; `testSettingsOffersNoDigestionRingInV1` passes in CI |
| 11 | Notifications | 82 | **93** | A3 (all NotificationSettings UI tests pass in CI); A1's ownership and horizon tests, revert-checked; A8 reminder times with core and UI tests. Cap 95 until a device run |
| 12 | Migration & Completion | 55 | **75** (estimate) | A10: document checksums before any write (failed first), de-duplication pinned; every earlier schema version upgrades to head (`testEveryEarlierVersionUpgradesToHead`, CI). Split used: A10 +12, migration chain +8. **Not earned:** scenario A4 driven on the simulator; App Intents (the three BRD §6.21 v1 actions exist in `WidgetIntents.swift`, but no test drives them); the device checklist is not owner-approved |
| | **Total** | **964** | **1,077** | 1,077 ÷ 1,200 = 89.8 % |

### What would move it, with evidence

- Readiness +4: the recovery-day UI test diagnosed and green.
- Slice 12 up to +13: scenario A4 as a driven UI test; a test that runs the
  App Intents; the owner's restore on a phone (+4 above 88, to 92).
- Hydration +2: the audit and its closed gaps.
- Slice 8: dishes (each 25 ÷ D_full, and the first lifts the 50 cap to 65).
- Device runs: +9 across phases 3, 11 and 12.

## 2026-10-16 — The owner approves the Slice 8 rubric (D2)

**Outcome.** The owner answered "Approve all": the Slice 8 rubric (D2) and the
regional-dish choices are confirmed (`docs/features/owner-decisions-2026-10-16.md`,
"Later the same day"). Slice 8 now counts at **50**, the cap with no authored
dish, so the tracker moves from 964 to **1,009 of 1,200 (84.1 %)**.

| Phase | Before | Now | Formula |
|---|---:|---:|---|
| 8 Regional Food Data | 5 | **50** | 20 + 25 + 15 + 5 + 25 × min(1, 0 ÷ D_full) = 65, capped at 50 with 0 dishes |
| The other eleven | 959 | 959 | not re-scored (no Swift or UI run in this container) |
| **Total** | **964** | **1,009** | 1,009 ÷ 1,200 = 84.1 % |

Evidence: the B1 table in the entry below; `tools/nutrition` 115 tests here and
in CI; CI run 38924264402 green for build, nutrition tests and `swift test`.

**What moves Slice 8 next:** only content. D3 (D_full) and the first batch of
dishes. Each dish adds 25 ÷ D_full, and the cap lifts with the first one, so
the remaining 15 already built count from then on: at D_full = 50, ten dishes
put Slice 8 at 65 + 5 = 70. The dish screen's provenance line (in-app, 10
points) is the one built gap, and needs the iMac.

## 2026-10-16 — Regional dishes through the nutrition pipeline (Slice 8, B1 to B4)

**Outcome.** Regional dishes now have a way into the shipped food database:
the owner (or the AI, from his material) fills three CSV sheets, and the
pipeline turns each dish into an Almanac food with an Arabic name, a
household measure and calories checked two ways. **0 dishes are authored**, so
nothing new ships yet. By the proposed rubric Slice 8 is **33 before this work
and 50 after** (the cap with no dishes), not 5 and not 40, and **none of it
counts until the owner approves the rubric (D2)**. Run in a Linux cloud
container: Python only. Swift and the UI suite were not run here; CI runs them
on the push (`73f51b7`), results below.

### B1 — the baseline, from the code

| Part (points) | Before | After | Evidence |
|---|---:|---:|---|
| Licensing and boundary (20) | 20 | 20 | Built before this work. Licence group on every food, value and portion row (`model.validate`); the bundle fails before writing on any group outside A, B, N (`licence.assert_shippable`, the tables' `CHECK`, `_verify_written`); native rows are group N (`dictionary/licence_groups.csv`); the app re-asserts it (`NutritionBundleImportTests.testARestrictedRowFailsTheImportAndChangesNothing`, `testNativeRowsShipAsGroupN`). B2 needed no change |
| Native-row pipeline (25) | 5 | 25 | Before: only a device-authored dish was reduced (`NutritionDishEditor.reduce`, `calculated_recipe`); the pipeline's native namespace was "Nothing yet". After: `sources/almanac.py` |
| Authoring and QA tooling (15) | 3 | 15 | Before: one dish at a time on the phone, no report. After: CSV bulk import and `processed/native-report.md` |
| In-app regional foods (15) | 5 | 5 | Arabic search over a bundled `almanac:` row is built and tested (`testSearchMatchesEveryLanguageFoldedAndReturnsEachFoodOnce`); the transliteration rides in the English name, so the same search finds it. **Not built:** the dish screen does not show provenance (`NutritionFood.sourceRecord` is read by the core, shown by no view); no Attributions change, since no derived value ships yet. Needs the iMac (Swift UI and a UI test) |
| Content (25) | 0 | 0 | 0 dishes; 25 × min(1, 0 ÷ D_full) |
| **Total** | **33** | **65 → 50** | capped at 50 with no authored dish in the bundle |

### B2 to B4 — what was built (`c1720d2`)

- `tools/nutrition/native/{dishes,components,portions}.csv`, headers only.
- `sources/almanac.py`: a dish is `almanac:regional-{id}`, food group
  `regional`, group N. Values are its components (USDA, CIQUAL, CoFID, AFCD
  canonical foods) reduced per 100 g of `yield_g`, by the same rule as
  `NutritionDishEditor.reduce`; every value `calculated_recipe`. Cooked or raw
  is required; the retention assumption goes to the manifest. The benchmark is
  named in `source_record`. `all` runs it after the other sources.
- Stops the stage: bad or repeated id, no English name, bad state, no
  components, non-positive weights, a component or benchmark that is not a
  shippable canonical food (SFDA refused even as a benchmark).
- Reports, does not stop: no Arabic name, no household measure, cooked with no
  yield, general Atwater against the components' energy (15 %) and against the
  benchmark (20 %), names shared by two dishes (folded for case, harakat and
  Arabic letter variants).
- With no dishes, no `almanac` source enters the bundle, so today's shipped
  bundle would build exactly as before.
- CI now runs `tools/nutrition`'s tests (`aa5de15`).

### What ran (here)

| Run | Result |
|---|---|
| `tools/nutrition` tests before the change | 102, 6 skipped (need the real lake), OK |
| After, system Python and a clean venv with only `openpyxl` + `lxml` (the CI step) | **115, 6 skipped, OK** (13 new in `test_almanac.py`) |
| Revert-and-run, `sources/almanac.py` | 8 mutations (yield ignored, trace as unknown, not-analysed skipped, licence guard removed, Arabic check removed, qualifier `measured`, duplicate id allowed, plus one equivalent mutation discarded): each of the 8 fails a test. The first run caught a vacuous test (not-analysed never reached the sum), fixed before the commit |
| `tools/recipes` tests | 12, OK |

**Not run here:** `swift test`, any UI test, the real lake (`all`, `qa`).
download.swift.org is refused in this container; a Swift 6.0.3 image was
fetched, and running it was declined by the session's permission check.
Swift results are CI's, below.

### Also in this push

- `MigrationFixtureTests.testEveryEarlierVersionUpgradesToHead` (`215d4ce`):
  an empty database at each earlier version upgrades to head with no broken
  foreign key. Result: CI's, below.
- `docs/device-checklist.md` (`73f51b7`): the owner's three iPhone checks
  (water to Health and back, a reminder on time, a restore), one page, the
  app's own labels. The restore check uses food, because water also lives in
  Apple Health and can come back after a restore.

### CI at `73f51b7`

- `73f51b7`: the new "Nutrition pipeline tests" step **failed** on macOS, on
  `test_fixture.test_committed_fixture_is_current`, which had never run in CI.
  Cause: macOS's SQLite dumps a REAL as `4.3021032504780115` where 3.45 writes
  `4.30210325047801145e+00`, the same double. Fixed in the test (`ee49c33`): it
  now compares both databases' schemas and rows. A changed value still fails it
  (checked); the two spellings compare equal (checked). 115 pass here.
- `7ae965b` (`ee49c33`'s code plus this entry), run 38924264402:
  **xcodebuild (app + widget) green**, including "Nutrition pipeline tests"
  (115, macOS) and "Untranslated strings"; **`swift test` green**: "Test run
  with 1178 tests passed", and the XCTest half, which holds
  `testEveryEarlierVersionUpgradesToHead`, passed (the job fails on any XCTest
  failure; its count was not copied out). AlmanacUITests: still running at
  15:55 UTC; this change touches no app code.

### Score

The tracker's figure is the plain average of 12 phases. This session re-scored
only Slice 8, and only by the rubric that awaits D2:

`(964 − 5 + 50) / 1,200 = 1,009 / 1,200 = 84.1 %`, **if D2 is approved as written**;
964 / 1,200 = 80.3 % until then.

The other phases were **not re-scored**: that needs the full suite and the UI
suite, which this container cannot run. The entries below this one record iMac
runs (16 Oct) for most of the planned AI-only rises (A1 to A11, G1, G2, G5, T02
built), but those runs are not this session's.

### Contradictions with the handoff

- The handoff is older than the branch: A1 to A11, G1 to G5, T02, T04 and T25
  were already done and pushed. A5's commits were on origin.
- D4 is settled in the code (group N exists). D5 is the code's rule already
  (`GeneralAtwater`). D6 and D7 stand as built (nine calorie nutrients; branded
  foods out). Logged as unconfirmed, not changed.
- `processing-design-v0.1.md`, `calorie-database-build-prep-2026-09-13.md` and
  `food-lake-addendum-2026-09-12.md` are not in the repository (the README
  points at `~/ALManac-food-data`), so they were not read.
- The carbohydrate basis is kept per source (Diet Profile OI-6): four
  canonical nutrients, `tools/nutrition/README.md` "Carbohydrate". Confirmed by
  reading.

### Unconfirmed decisions logged

`CONTEXT.md`, "Regional dishes in the nutrition pipeline": recipes only, no
typed-in values; group N (D4); 4/4/9/7 (D5); 15 % and 20 % thresholds; SFDA
refused as a benchmark (D8); household measures `borrowed`; transliteration
in the English name; `regional-` ids and tag; CSV only; carbohydrate not
harmonised across sources. Each has an *Overrule by:* line.

### What the owner can do next

1. Approve, amend or reject the Slice 8 rubric (D2) and pick D_full (D3).
2. Send reference material for the first dishes (D3); the AI fills the sheets.
3. Run `docs/device-checklist.md`.

## 2026-10-16 — Kitchen's recipes from the Wikibooks Cookbook (T04 built)

**Outcome.** Kitchen ships **298 recipes** from the Wikibooks Cookbook, the
source the owner picked. Each one shows a credit line and a link to its page.
70 state their servings; for the rest Kitchen asks "How many servings does
this make?" the first time one is chosen. Commit `322a200`.

**What was built.** `tools/recipes` (fetch through the MediaWiki API into the
food-data lake, review, build; 198-row ingredient table; USDA SR Legacy
household measures for cups, spoons and counts); the bundle
`Sources/AlmanacCore/Kitchen/Resources/wikibooks-recipes.json`; Migration
**062** (`kitchen_recipe_source`, `kitchen_recipe_import`);
`WikibooksRecipeBundle`, run by `NutritionModel` after the nutrition reference;
the Kitchen screen changes; the Attributions entry `wikibooks-cookbook`; a CI
step for the tool's tests. Details: `docs/features/kitchen.md` §8,
`tools/recipes/README.md`.

**Why 298 of 3,797.** A recipe is dropped whole if any line cannot be made into
a food and grams: 3,365 had such a line (the largest single cause is an
unmeasured oil line, in 133), 116 had no ingredient list, 10 had fewer than two
ingredients, 8 used pork or alcohol. More rows in `ingredients.csv` grow the
count.

**Decisions not made by the owner** (`CONTEXT.md`, "Kitchen recipes from
Wikibooks"): pork and alcohol recipes left out; imported recipes are
`almanac:` dishes with licence group `N` and their licence in their own row;
no methods shipped, a link instead; stated servings used; the person's own
recipes listed first; Saved meals excludes imported recipes; how lines become
grams.

**Verified.**
- Core: 1,178 + 391 tests, 1 skipped, 0 failures.
- `ImportedRecipesTests`: 6 tests. One installs the shipped bundle on the
  shipped reference: every recipe installs, every ingredient resolves, and a
  second run does nothing.
- Revert-and-run: five fixes reverted one at a time (the Saved meals filter,
  keeping the person's count, own recipes first, the seed's reset, removing
  dropped recipes). Each made a test fail.
- `tools/recipes/tests`: 12 pass.
- `KitchenUITests`: 9/9 on a fresh simulator install, including the new
  `testAnImportedRecipeIsCreditedAndAsksForServings`.
- `check_catalog --strict`: 1,208 keys, 0 without Arabic.

**Seen once, not explained.** On the first fresh-install run, two Kitchen
tests saw the imported recipes without their credit line and ahead of the
person's own. A probe on a copy of that same database, and two later runs
(one of them on a fresh install), showed the correct list. Recorded here in
case it comes back. That run also lost three tests to test-runner restarts.

**Not done.** Arabic recipe names (the pages are English), recipe images, the
method text. A Kitchen screen opened while the first-launch install is still
running shows only the person's own recipes until it is reopened. Not run on
a device.

## 2026-10-16 — The owner's answers to T02, T04, T25 and G1–G5

**Outcome.** The owner answered eight open items in the session
(`docs/features/owner-decisions-2026-10-16.md`). Three closed with no build
(T25 keep in PR #20; G3 photos later; G4 keep the failed-import record). Four
were built: G2 the digestion ring is out of v1; T02 Today asks which fasts are
kept (Migration 059); G1 a three-level digestion advisory in draft wording,
not clinician-reviewed, with two new logger questions (Migration 060); G5 163
verified LOINC codes with their LOINC names (Migration 061) and LOINC credited.
T04 was researched, not built (`docs/features/recipe-sources.md`): Wikibooks
Cookbook (CC BY-SA) is the one source confirmed; the owner picks.

| Run | Result |
|---|---|
| `swift test`, all of the above | **1,172 Swift Testing in 127 suites + 391 XCTest (1 skipped), 0 failures** |
| UI, wiped app: `FastsQuestionUITests`, `ReadinessRecoveryDayUITests`, `AttributionsUITests.testSettingsOffersNoDigestionRingInV1` | **3 of 3 passed** (the fasts test after removing a card-level identifier that hid its switches) |
| UI, wiped app: `DigestionQuickEntryUITests` + `DigestionHistoryUITests` | **10 of 10 passed**, including the new urgent-advisory test |
| `check_catalog.py --strict` | 0 strings without Arabic |

Each LOINC code was checked against the NLM LOINC lookup; the check caught one
wrong draft code (56536-6, thyroglobulin antibodies) and it was dropped.

**Not run:** the rest of the UI suite after these changes (CI runs it on the
push), `AttributionsUITests` beyond the one test (the LOINC entry's display),
and anything on a device. **Still open:** T07/T08 (the Diet Profile Addendum is
not in the repository), the owner's T04 pick, native-speaker review of the new
Arabic, and clinician review of the advisory before release.

## 2026-10-16 — The AI handoff of 2026-10-16 (A1–A11)

**Outcome.** One real fasting bug found and fixed (a fast left open for two or
more days was never closed). Backups now refuse a damaged document. Dish
serving counts and reminder times for readiness, bedtime, suhoor and iftar can
be set from the app. The whole UI suite passed on the iMac (97 of 97) and in CI
(96 of 96), so the "four or five known UI failures" no longer exist. The branch
is pushed. Blocked items (T02, T04, T07/T08, T25, G1–G5) were not touched.

### What ran

| Run | Result |
|---|---|
| `swift test` at `8763a96`, before any change | **1,150 Swift Testing in 126 suites + 387 XCTest (1 skipped), 0 failures**. Matches the handoff |
| `swift test` with every change below | **1,164 in 126 suites + 390 XCTest (1 skipped), 0 failures** |
| Full UI suite, suite by suite, app data wiped before each, iPhone 16e iOS 26.3.1, at the A1 change | **97 of 97 passed**, 19 suites, about 100 minutes. Per suite: BodyCompositionWellness 6/6, Attributions 12/12, BodyCircumference 1/1, NotificationSettings 5/5, AllergenFilter 4/4, BodyCompositionGrid 5/5, CrossTabNavigation 4/4, DigestionHistory 2/2, DigestionQuickEntry 7/7, Insights 5/5, Kitchen 7/7, OwnerRequestedFeatures 5/5, ProblemChannel 3/3, ReadinessRecoveryDay 1/1, ShiftsAndRhythm 6/6, Timeline 3/3, TrainingHistory 6/6, TrainingProgram 13/13, Arabic 2/2 |
| CI on PR #20 at `4fc8641` (run 38813190034) | **all three jobs green**. AlmanacUITests: **96 tests, 0 failures**, 82 min, fresh simulator. "Untranslated strings" passed |
| CI at `5d5cbed` (this work, pushed) | core and app + widget, "Untranslated strings" included: **green**. UI job still running when this was written |
| After A6 and A8: `KitchenUITests.testAServingCountSetOnASavedMealIsWhatItPreFills` and `testChoosingARecipeHandsItToTheLoggingForm` | **both passed** |
| After A8: all of `NotificationSettingsUITests`, app wiped | **6 of 6 passed**, after two test fixes (below) |
| `check_catalog.py --strict` on an app build with `SWIFT_EMIT_LOC_STRINGS=YES` | 1,203 keys, **0 without Arabic** |

`UIScrollSupport.swift:174`, the harness error recorded earlier, **did not
occur** in any of the 19 suite logs.

### A1 — fasting edge cases and notification fixes (P0)

| Case | Test | Passes | Fails with the fix reverted |
|---|---|---|---|
| (a) first `ensureDay` before Fajr makes no session | `ReligiousFastingDerivationTests.beforeFajrIsSuhoor` (and `preFajrSessionFromOlderBuildIsRemoved`) | yes | yes |
| (b) first call at/after Maghrib creates the session and ends it | `firstOpenAfterMaghribRecordsAKeptFast` | yes | yes |
| (c) overdue sessions from **prior days**, not only today's, are closed | `olderOpenFastIsClosedAtItsOwnMaghrib`, `olderOpenFastIsNotEndedByTheNextFast` (new) | yes | yes. **This was a bug:** `refresh` covered only yesterday and today. Fixed in `FastingCoordinator.refresh` |
| (d) a fresh install has a real path that creates a schedule | `ramadanIsCreatedAutomatically`; the app path is `FastingModel.configure` → `ensureToday` → `refresh` at launch | yes | yes |
| Scheduler ownership uses `hasPrefix(ownedPrefix)` | `NotificationPlannerTests.ownershipIsByPrefix` (new). The rule moved to `NotificationPlan.isOwned` so it can be tested; the scheduler calls it | yes | yes |
| Planner drops candidates outside `(now, now + horizon]` | `earlierTodayIsDropped`, `beyondTheHorizonIsDropped` (new) | yes | yes. With the filter removed, the three **older** horizon tests still passed; they did not guard it |

"Reverted" means the fix's line was put back to its broken form and the two
suites re-run (scripted, then restored). **T02** (the owner approves the
schedule setup flow) still blocks final sign-off.

### A2 — prayer-time claims (P1)

`docs/features/fasting.md` was wrong, and contradicted its own §6: the 30-day
cache, the 50 km check, `PrayerSettingsStore` (`b941ab4`) and the 230-city list
(`9bf1811`, 2026-09-19) are all built. The 19 Sep snapshot was right. The stale
line is struck and corrected, with files and tests named.

### A3 — UI failures (P1)

None left to diagnose: every suite passed (table above), including the two
`BodyCompositionWellnessUITests` and the `AttributionsUITests` tests the 6 Oct
handoff listed. **No fifth failure exists.** No test was weakened.

### A4 — PR #20 CI (P1)

Checked with `gh`. The `e1d2159` Arabic fix worked: "Untranslated strings"
passed at `4fc8641`, and all three jobs were green. Nothing needed fixing.

### A5 — push (P1)

Pushed `4fc8641..5d5cbed` (the two recovery-day commits plus this work's six),
no force. `git status -sb` showed the branch level with origin. The docs commit
for this entry is pushed after it.

### A6 — serving count (P2)

**Contradiction with the handoff:** there is no dish editor to add the control
to; no screen edits a dish. The count is a "Servings" swipe action on Saved
meals, opening a sheet (count from 2, range 1–50, shows the resulting serving).
No migration: the column is 052's. The Kitchen UI seed now resets serving counts.
Tests: `DishServingTests.servingsEdit`, `KitchenSeedPlanTests.applyClearsServingCounts`
(fails without the seed change), and the UI test above.

### A7 — BRD Arabic amendment (P2)

Amendment 1 appended to `docs/brd-v1_6.md`, with a pointer under the changelog;
the approved v1.6 text is unchanged. It records that all Arabic is a **draft**,
not reviewed by a native speaker. That review is the owner's to arrange.

### A8 — reminder times (P2)

Suhoor and iftar **are** derived from prayer times (Fajr − 20 min, Maghrib), so
their setting is an **offset**: 5–90 minutes before Fajr, 0–60 after Maghrib
(Migration **058**, `notification_rule.offsetMinutes`). Readiness and bedtime
take a clock time in `scheduledTimeHHMM`, used only as a **fallback** when no
sleep or shift time exists (§14.2's bedtime wording). Five planner tests, two
store tests, one UI test. Delivery on a device: **UNRUN**.

**A8 broke a UI test, and it is fixed in the test.** The new stepper and time
rows made `testEveryNotificationTypeHasASwitch` fail twice in a row ("no switch
for supplement", then "for suhoor"): the shared `reveal` helper swipes from
mid-screen, the list did not move, and the lower switches were never rendered.
The test now also drags along the list's leading edge, where only labels sit,
and still requires every switch on screen. **Not verified:** whether a
person's own swipe that starts on a stepper scrolls; on the simulator a
synthesized one did not appear to. Worth a look on the phone. The new suhoor
test first failed on its own lookup (SwiftUI names the stepper's buttons
`notification-offset-suhoor-Increment`), fixed in the test.

### A9 — readiness calibration (P2)

`calibrationStopsAtTwentyOne`, `calibrationIsNotAWindow`,
`shiftChangeDoesNotResetCalibration`: all pass. `calibrationDay = nil` at 28
valid days **is intended**: §9.7 calibrates the first 21 valid days, and
`ReadinessBaselineService` returns nil past 21. No behaviour change.

### A10 — restore checksums and de-duplication (P2)

**Contradiction with the handoff:** the database payload's checksum was already
validated (since 2026-09-23); the **documents** were not. Fixed: per-document
SHA-256, checked before anything is written; `testTamperedDocumentIsRejectedBeforeAnythingIsWritten`
failed first (a damaged document was restored and the live database swapped).
Older bundles without document digests still restore.
**De-duplication was already in place** for health_sample, hydration_log,
body_measurement and vitals_record (all keyed on the sample identifier); the
new `testResyncAfterRestoreDuplicatesNoSampleSharingAnIdentifier` passed on
the existing code and now pins it. Workouts and sleep were not covered by it.

**Phase 12 "re-deriving fasting windows on restore":** the spec's step 6d
(rebuild night-window assignments) is **already built**: `restoreBundle` runs
`NightNutritionWindowAssigner`. Re-deriving the sessions themselves is not in
the spec, so it was not built. **Found, not changed:** spec step 7a says to
clear all `sync_anchor` rows on restore; the code restores them and
`testRestoreReplacesTargetContentsWithSnapshot` requires that. Owner or spec call.

### A11 — docs

The checklist's run table, the README (58 migrations, the test counts, UI
timing) and a dated on-hold line in `docs/features/nutrition.md` §7. The
"627 / 68 / 7 of 17" the handoff named had already been replaced on 2026-10-06.

### Not run

- Notification delivery on a device, the widget, a real GPS fix.
- The full UI suite **after** the A6 and A8 app changes: only the affected suites
  (Kitchen, NotificationSettings) were re-run locally. CI's run at `5d5cbed` covers the rest.
- Native-speaker review of any Arabic.

### Unconfirmed decisions logged

All in `CONTEXT.md`, "The 2026-10-16 handoff", each with an *Overrule by:* line:
closing an overdue fast at its own Maghrib (religious only); servings on Saved
meals; first count 2, range 1–50; the seed resetting counts; suhoor/iftar as an
offset with their ranges; the iftar wording after Maghrib; readiness/bedtime
time as a fallback with 07:00 / 22:30 starts; old bundles accepted without
document digests.

## 2026-10-16 — A recovery day the person declares (§9.6)

Readiness ticket 03, the one remaining readiness gap that needed no owner
ruling. **Branch** `claude/eager-mcnulty-7c3b4a`, from
`claude/slices-7-9-completion` at `a4c5891` rather than from master, because
that branch already holds Migration 056 and this work needed the next number.

**The gap.** §9.6's second precedence rule, "Manually selected recovery day
(user set via UI)", had its flag (`ReadinessContext.manualRecoveryDay`) and its
wording in `ReadinessEngine` from the start, and nothing ever set the flag. It
was the only §9.6 rule that had never fired, and no test exercised it.

### What changed

1. **Migration 057**, `recovery_day_declaration`: one row per declared logical
   day, keyed on the day as `mood_log` and `soreness_log` are.
2. **`RecoveryDayStore`** (core): declare, clear, set, read. The caller names
   the day, so a back-dated declaration lands on the day it names.
3. **`ReadinessModel`** reads today's declaration into the context, and
   `setRecoveryDay` writes it and refreshes, so today's stored record follows.
4. **Today** has a "Recovery day" switch under the "For this cycle" card. It
   writes as it moves, so it can be moved back while the screen is open. Arabic
   for its two strings is in the app catalog.
5. **Docs:** `docs/features/readiness.md` has a section for it, and its row is
   gone from "Not built, and why". Four choices made without the owner are in
   `CONTEXT.md`, "Readiness: the declared recovery day (2026-10-16)".

Score, colour, confidence, headline and snapshot are unchanged by it; only the
recommendation is replaced. An active injury still decides the wording.

### Verification

| Run | Result |
|---|---|
| `swift test` on `a4c5891`, before any change | **1,143 Swift Testing tests in 125 suites + 382 XCTest (1 skipped)** — matches the figure recorded for that head on 2026-10-15 |
| `swift test` on this branch | **1,150 in 126 suites + 387 XCTest (1 skipped), 0 failures** |
| `ReadinessRecoveryDayUITests` (1, new), iPhone 16e, iOS 26.3.1 | **passed** (51 s), and again (54 s) starting from a day left declared |
| The same test with `manualRecoveryDay` forced to `false` in `ReadinessModel` | **failed**, at "declaring a recovery day did not change the recommendation (now: Moderate recovery — train at reduced intensity)", and nowhere earlier |
| `check_catalog.py --strict` on that build | the two new strings have Arabic; the 38 keys still without it are the 2026-10-15 screens' |

The before run was taken from an export of `a4c5891` holding only
`Package.swift`, `Sources` and `Tests`. Its 15 XCTest failures were all
`NutritionBundleImportTests` and `NutritionDictionaryContractTests`, which read
fixtures under `tools/` that the export left out; they are not counted as a
baseline failure. The 7 + 5 new tests: `RecoveryDayStoreTests` (7) and five in
`ReadinessEngineTests`. `BodyMeasurementTests.migrationUpgrade`'s literal list
gained 57, as its comment asks.

The UI test plants three prior days at rhr 52 / hrv 55 and today's pair at
51 / 53, so there is a real band sentence to compare against. It reads that
sentence off the screen rather than naming a band, because the simulator's
database is shared and other suites' history moves the baseline. It turns the
switch off before it reads anything and again at the end.

**Not run:** the rest of the UI suite. Nothing outside Today's dashboard and
`ReadinessModel` changed, and the Training Program reads the score, which this
does not move.

## 2026-10-15 — Slices 7 and 9 toward done

**Second pass, same day (owner's go-ahead).** The damaged iOS 26.3 runtime was
deleted (`xcrun simctl runtime delete`) and re-downloaded
(`xcodebuild -downloadPlatform iOS`, iOS 26.3.1, 23D8133, 10.5 GB). The app's
data was wiped (`xcrun simctl uninstall 71088226-… com.almanac.personal`) before
each run, and the three suites were run by name on the iPhone 16e:

| Run | Result |
|---|---|
| First run | 2 passed, 2 failed: the discontinue test (a real app bug, below) and one new digestion test (a test bug, below) |
| Final run, after both fixes | **4 of 4 passed** — `BodyCircumferenceUITests.testSidedLoggingWarningAndPersistence`, `BodyCompositionWellnessUITests.testDiscontinuingAPlanKeepsItVisible`, both `DigestionHistoryUITests` |

- **The discontinue test found a real bug.** The plan list showed only when
  some plan was active, so discontinuing your only plan hid it behind "No
  supplement plans yet." Fixed in `SupplementView` (`41e36de`). That is why it
  failed on CI's fresh simulator and passed on populated ones.
- **The circumference test passed unchanged.** Its recorded snapshot error was
  already fixed by `9c82961` (2026-10-07); it had not run cleanly since.
- **The new digestion test had a lookup bug**, fixed in `f94660d`.

**Score after the second pass.** Slice 9: **5 of 6**. Slice 7: **7 of 8**. The
one open item in each is an owner gate group (G1/G2; G3/G4/G5).

**Arabic, 2026-10-16.** PR #20's `xcodebuild (app + widget)` job failed at
its "Untranslated strings" step: 38 app-side strings from this branch had no
Arabic. All 38 are now in `Native/Almanac/Localizable.xcstrings`, using the
catalog's existing terms (موضع for a circumference point, تطبيق الصحة,
بريستول). The two single-count strings ("%lld bowel movements", "%lld
urinations") carry plural forms in both languages, so English also reads "1
bowel movement". Draft translations, not reviewed by a native speaker.

### First pass (before the runtime was replaced)

**Branch** `claude/slices-7-9-completion`, from master `c4b5f0a`. Done on the
owner's iMac (Xcode 26.3, x86_64).

**Score.** Slice 9 (digestion and urination): **4 of 6** checklist items done.
Slice 7 (body and wellness): **6 of 8** done. Every open item is either an owner
gate left blank or a UI run that could not happen (below). Neither slice can
pass 6/6 or 8/8 until the five gates are answered.

### What ran, and what it showed

| Run | Result |
|---|---|
| `swift test` on master `c4b5f0a`, before any change | **1,079 Swift Testing tests in 120 suites + 382 XCTest (1 skipped), 0 failures** |
| `swift test` on the branch head | **1,143 in 125 suites + 382 XCTest (1 skipped), 0 failures** |
| `xcodebuild build-for-testing` (app, widget, UI tests) with every change | **TEST BUILD SUCCEEDED** |
| `DigestionHistoryUITests` (2, new) | **UNRUN** — see below |
| `BodyCircumferenceUITests.testSidedLoggingWarningAndPersistence` | **UNRUN** — see below |
| `BodyCompositionWellnessUITests.testDiscontinuingAPlanKeepsItVisible` | **UNRUN** — see below |

**Why no UI test ran.** The iOS 26.3 simulator runtime image mounted on this
Mac is damaged: reading files from it fails with "Input/output error", and
`diskutil verifyVolume` on it exits 134. Inside a simulator,
`installcoordinationd` cannot be launched (exit 78, `posix_spawn … Input/output
error`), so installing, uninstalling or listing apps hangs. That is why the
first `xcrun simctl uninstall … com.almanac.personal` never returned, on the
iPhone 16e that had been working, before anything else was touched. Restarting
the simulator service, rebooting the device and switching to a fresh iPhone 17
did not help. **Fixing it needs a Mac restart or deleting and re-downloading
the iOS 26.3 simulator runtime**, which is the owner's call. The two
failing UI tests were therefore **not diagnosed and not changed**. Their
recorded error (`UIScrollSupport.swift:174`) points at code that
`UIScrollSupport` already rewrote on 2026-10-07 to read one snapshot; whether
that fixed them is unknown until they run.

### What changed

Slice 9:
1. **History** — `DigestionHistory` + `DigestionHistoryReader` (core) and
   Modules → Records → Digestion (`DigestionHistoryView`): 7/30/90 days, counts
   by Bristol type, colour name and urine grade, a bar per day, a day list.
   Nothing interpreted. `DigestionHistoryTests` (10).
2. **Colour and grade carry text** — every count and entry row uses the
   number-and-name labels; colours with no record read "Colour not recorded".
   Pinned by `DigestionHistoryTests.colourCounts` and the existing label tests.
3. **Urine colour → water target** — `UrineColourHydrationFeedback`, shown on
   the hydration screen as an offered raise, suspended on religious fast days.
   `UrineColourHydrationFeedbackTests` (9).
4. **Bristol attribution** — `AttributionCatalog` entry, "No licence
   identified". `AttributionTests.bristolScaleIsCredited`.

Slice 7:
1. **Body measurements** — correct and delete manual rows; a year's chart per
   metric. Weight stays out of `vitals_record`, now pinned by
   `VitalsRecordHealthBridgeTests.bodyMassIsNotAVital`. 6 new store tests.
2. **Circumference points** — `CircumferencePointCatalog`, Migration **056**
   (highest on master was 055): hide built-ins, add your own, a chart per point.
   `CircumferencePointCatalogTests` (9).
3. **Supplement reminders** — settable in the plan editor
   (`SupplementReminderSetting`), re-planned on save and on discontinue. 5 new
   planner tests, including the supplement suppression row at planner level.
4. **Context tags** — confirmed built; correlation use belongs to Slice 10
   (`docs/features/body-composition.md`).
5. **Labs** — 22 analytes and 2 panels seeded with citations
   (`laboratory-catalog-coverage.md` 0.4). `LabCatalogRemainingCoverageTests`
   (11); the vitamin count pins moved 24→25 and 20→21 because free 25-OH D is a
   vitamin D form.
6. **Unit conversion and re-test** — `LabUnitConversion`,
   `LabRetestSuggestion`; rules in `laboratory.md` §8a–8b, logged unconfirmed.
   `LabConversionAndRetestTests` (13). Not on a screen. The "6 Oct handoff" that
   queued this was not found in the repository; the rule follows
   `laboratory.md` §8 instead.

Also: `docs/features/laboratory-catalog-coverage.md` said import-job records
were "not built"; they were built in `d21d9a9`, and a failed import already
leaves a row. The doc now says so. Gate G4 is still open.

### Owner gates — all five were blank

| Gate | Item it blocks | State |
|---|---|---|
| G1 medical advisory | Slice 9 item 5 | open, nothing built |
| G2 digestion ring fill rule | Slice 9 item 5 | open, nothing built |
| G3 progress photos | Slice 7 item 7 | open, still deferred |
| G4 failed import leaves a job row | Slice 7 item 7 | open; the code already says "yes" |
| G5 verified LOINC codes | Slice 7 item 7 | open, none seeded |

### Not run

- Any UI test (simulator runtime damaged, above).
- Supplement notification arrival on a device.
- The new screens were compiled, not looked at: no screenshot was possible.
- The new screens in Arabic: their strings were translated on 2026-10-16
  (above), but no one has looked at them on a phone set to Arabic.

Decisions taken without the owner: `CONTEXT.md`, "Digestion and urination
(2026-10-15)" and "Body and wellness (2026-10-15)".

## 2026-10-06 — handoff work from a cloud session: Kitchen merge-ready and built out, readiness withhold, Vitals log

**Update 2026-10-07.** Both pieces this branch was waiting on are now on
master. Kitchen landed first, through the Kitchen-only branch. Fasting landed
through PR #5 and kept migration 050, as planned. This branch merged master in
both times, and the reservation set in `MigrationReservation.swift` is now
empty. What this branch still adds (templates with migration 055, the readiness
withhold, the Vitals log) merges through PR #6. The paragraphs below are as
written on 2026-10-06.

**Where this is.** Branch `claude/handoff-2026-10-06`, pushed, **not merged to
master**. `claude/kitchen-merge-ready` points at `ebdb51d`, Kitchen as built
plus what it needed to merge. Done in a Linux cloud container: Swift 6.3.3 ran
the core suite; there was **no Xcode**, so no Swift in `Native/` was compiled
and no UI test was run.

**Not done: the fasting and prayer work (handoff task 1).** It exists only as an
uncommitted working tree on the owner's iMac, and is not on GitHub under any
branch, so it could not be backed up, verified, committed or merged from here.
The two notification bugs it fixes are confirmed present on master by reading
the code: `NotificationScheduler.swift:62,111,122` test
`Self.ownedPrefix.hasPrefix($0)`, which is backwards, and
`NotificationPlanner.plan` never filters candidates to `(now, now + horizon]`.
They were left for that work to fix, to avoid a conflicting second fix.

**Merge order.** The fasting work lands first, as the handoff recommended, and
keeps its migration 050. This branch numbers its migrations 051–055 and reserves
050 in the tests (`Tests/AlmanacCoreTests/MigrationReservation.swift`). The
contiguity checks subtract the reservation rather than being loosened, and
`testNoReservedVersionHasLanded` fails the moment 050 merges, which is the
prompt to empty the set. Merging this branch first would force the larger work
to renumber, and would break any database that already applied its 050, since
`MigrationRunner` refuses a renamed migration.

### What changed

- **Kitchen, merge-ready (task 4).** Rebased onto `efb1c0b`; it already sat on
  it, so the original commits are kept. Migration 050 → **051**. Found and fixed
  a real defect: the shipped `almanac.sqlite` has no `almanac` row in
  `nutrition_source`, so `NutritionDishEditor.create` failed its foreign key on
  every device. Nothing in the app had created a dish, so it never showed.
  `create` now writes the row, and a test on the shipped bundle fails without
  that change. Added `KitchenSeedPlan` (`-AlmanacSeedKitchen`, DEBUG- and
  argument-gated, like `VitalsSeedPlan`) and `KitchenUITests` (4).
- **Readiness (task 2).** With vitals present and no personal baseline for any
  of them, the band sentence is withheld from `textDescription` and
  `recommendation`. Score, colour and confidence stay. See
  `docs/features/readiness.md`.
- **Vitals (task 3).** `VitalsRecordStore.log` includes today, and `VitalsView`
  uses it. `clearHandEnteredReadings` now reaches today's readings, and the
  readiness UI tests no longer clear today through the seeding spec.
- **Kitchen build-out (task 5), one commit per step.** 0: TheMealDB's terms
  could not be read from this network (403 on every route), so the gate is shut
  and nothing is imported (`docs/features/themealdb-terms.md`). 1:
  `DishAllergenCheck` is one check for Kitchen and Saved meals: hidden by
  default, collapsed and reachable, a warning page, and confirm before logging.
  2: migration **052** `serving_count`; one serving is the default amount. 3:
  migration **053**; pantry suggestions the owner adds or dismisses. 4:
  migration **054**, the ingredient table. Pantry, log and allergen check all go
  through it, and the allergen check reads more names, never fewer. 5:
  skipped.
- **Workout templates (task 6).** A template stored only a name, a container
  shape and notes, so the first pass stopped at a proposal. The owner then
  unblocked it ("exercises, but editable"), and it is built:
  - Migration **055**, `prescribedWorkoutItem`;
  - `PrescribedWorkoutStore.setItems` and `TemplateApplier`, which copies the
    exercises onto today's own session as planned bouts with nothing marked
    done;
  - screens: an exercise list in the template editor, **Start from a template**
    on Training, and today's rows open the shared `BoutActualsEditor`;
  - tests: `TemplateApplierTests` (8), and one UI test.
  See `docs/features/training.md`.
- **Housekeeping (task 7).** The checklist summary now carries real counts.
  Slice 8 and Slice 4's MET and exercise-library data are marked "owner building
  his own data first", with the licence emails kept as the fallback.

### Verification

`swift test` (Swift 6.3.3, x86_64 Linux):

| Tree | Swift Testing | XCTest |
|---|---|---|
| master `efb1c0b` | 938 tests, 99 suites, 0 failures | 373, 1 skipped, 0 failures |
| branch head | **987 tests, 107 suites, 0 failures** | **379, 1 skipped, 0 failures** |

The skipped test is the opt-in `NutritionRealBundleTests`. The handoff's 374
XCTest for master is one more than this run counted.

Revert-and-run checks, each fails without its fix and passes with it:

| Fix | Test | Without the fix |
|---|---|---|
| Dish foreign key | `testADishCanBeCreatedOnTheShippedReference` | "FOREIGN KEY constraint failed" |
| Readiness withhold | withhold, context and end-to-end tests | 6 XCTest + 3 Swift Testing assertions |
| Vitals log | `logIncludesToday`, with the old exclusive bound | 4 issues |

CI (`.github/workflows/ci.yml`), run on every push to this branch:

- the Linux job (Swift **6.0.3**) caught one test line that 6.3.3 accepts and
  6.0.3 does not, fixed in `62248d6`, and was green from then on;
- `xcodebuild` of the app and widget was **green**, so the `Native/` changes
  compile;
- the full UI suite (`test-ios`, about 2.5 hours on a fresh simulator) ran on
  `3653be0`: **83 run, 7 failed**.
  - Four of the failures are master's own.
  - Three are this branch's new tests failing on their first run: two Kitchen
    tests and the template test.
  - Three of master's failures passed here.
  - `TrainingProgramUITests` passed 13 of 13, including 7.10 and 7.11 on the
    new way of clearing today's readings.
  - The new failures' messages were not readable from the session (only the
    log tail is reachable). The definite cause in the template test and a
    likely one in the Kitchen allergen test are fixed, and a CI step now prints
    every failure message at the end of the log, so the next run says exactly
    what failed.

  The second run, `0e6fd55`, with every failure message printed: **83 run,
  5 failed**.
  - The template test and all of NotificationSettings passed.
  - Two failures are master's own.
  - One is a navigation flake in a test that runs before Kitchen.
  - Two are the Kitchen tests' own lookups: a "Pantry" name shared by two
    buttons, and the disclaimer searched for as plain text. Both are fixed.

  The third run, `12ffa44`: **83 run, 6 failed**.
  - The Kitchen pantry test and the template test pass.
  - The Kitchen allergen test reached its last stage and failed on a tap that
    left the hidden entry collapsed. The tap is fixed.
  - The other five are tests this branch does not touch, failing on some runs
    and passing on others.

  The fourth run, `83578ea`: **83 run, 6 failed**.
  - The Kitchen allergen test passed every check of the app, through the
    warning and the confirmation. It failed on its very last step, closing the
    confirmation: on iOS 26 that dialog has no Cancel button and is closed by
    tapping outside it. The test now does that. Not yet re-run.
  - The other five are the same tests as before, which this branch does not
    touch.

  The fifth run, `8e7b555`: **83 run, 3 failed**.
  - Two are master's own (BodyCircumference, ProblemChannel).
  - The Kitchen allergen test failed on its last check: the iOS 26
    confirmation popover did not close on a tap outside it, and it has no
    Cancel button. The page now asks with an alert, which always shows Cancel.
    This is the one app change the UI runs led to. Not yet re-run.

  The sixth run, `cccf311`: **83 run, 4 failed, none of them this branch's**.
  - Every new test passes: the four Kitchen tests and the template test.
  - The four failures (BodyCircumference, BodyCompositionWellness,
    ProblemChannel, one NotificationSettings) are all on master's own failing
    list and are not diagnosed.
  - `xcodebuild` and the Linux core suite are green.

  Details are in `docs/acceptance-checklist.md`.

**Not run:**

- any UI test locally;
- notification delivery and HealthKit, which need a device.

The four known UI failures (`BodyCircumferenceUITests` 1,
`BodyCompositionWellnessUITests` 2, `AttributionsUITests` 1) were not diagnosed.

## 2026-10-06 — Fasting and prayer times, completed

**What the owner saw:** a Fasting screen that said "No religious fast is
scheduled for today" every day of the year, prayer times only for someone who
granted GPS, and no suhoor or iftar reminder ever. Every rule behind those
screens had been built and unit-tested since 2026-09-17; the defects were in what
reached them. Details, and what each decision rests on, are in
`docs/features/fasting.md` §0, `docs/features/notifications.md` and `CONTEXT.md`
("Fasting and prayer").

**Fasting**

- **No fast day was ever detected** — nothing created a `religious_fast_schedule`
  row. Ramadan (this Hijri year and next) is now created on every refresh,
  inheriting the user's on/off choice; Mon/Thu and White Days are toggles; any
  date can be marked or unmarked; Eid and Tashreeq are never voluntary fast days.
- **A religious session is derived** from schedule + Fajr/Maghrib + first intake
  + time (`ReligiousFastingService`, `FastingIntakeLog`, `FastingCoordinator`),
  for yesterday and today, on launch, foreground, Health sync, prayer-time change
  and screen load. This removed: suhoor invalidating the day's fast (and suhoor
  water ending it with a negative duration), a first open after Maghrib leaving
  the fast open, the logical day being used where Fajr precedes 04:00, and a
  constraint error whenever an intermittent fast was running at Fajr.
- **Logging reaches the rules.** `FastingAwareNutritionLog`/`FastingAwareHydrationLog`
  had no caller; every app write path, both editors, every delete and the
  widget now go through them. Deleting the entry that ended a fast restores it.
  A caloric drink ends an intermittent fast.
- **Intermittent:** an IF started before 04:00 no longer vanishes from the
  screen; §11.1's suggestion is offered; a live timer with the protocol target.
- **Read side:** night-window contents, coming fast days, recent fasts, a widget
  that shows suhoor/iftar and cannot end a religious fast.

**Prayer times**

- City picker over the bundled 230-city list (it had no UI); a chosen city is no
  longer overwritten by the next GPS fix; a fix is named after the nearest city;
  one-shot location instead of a stream while foregrounded.
- Seven more methods and custom angles; Hanafi Asr (Migration050 `asrMethod`);
  per-prayer offsets on screen; Qibla bearing; Hijri date; next-prayer
  countdown.
- **Umm al-Qura's Ramadan Isha** is Maghrib + 120 min. It was 90 — half an hour
  early every night of Ramadan in the default method.
- `ensureCache` rebuilds a cache computed for another place or method.

**Notifications**

- **Past reminders fired again on every foreground** (the planner never applied
  the past/horizon filter its doc promised, and the scheduler maps a past instant
  to one second): opening the app after Maghrib re-announced iftar. Fixed; two
  planner tests that asserted the bug were corrected.
- **The scheduler's ownership check was reversed**: stale reminders were never
  removed, "Turn all off" cancelled nothing, "Queued now" read 0.
- **Dry-fast suppression is per fire instant**: a fast running now no longer
  mutes tomorrow's suhoor or tonight's water.
- **`prayer` alerts**, off by default (Migration050), per-prayer choice; Maghrib
  defers to iftar on a fast day.

Also: the Arabic-locale day-key fix (`fix/arabic-digit-day-keys`, b90742b — on an
Arabic phone the prayer cache keys were written in Arabic-Indic digits and
matched nothing) is included on this branch; restore now rebuilds night-window
assignments (spec line 1942 step 6d).

### Verification

`swift test`, full suite: **982 tests in 102 suites, 0 failures** (199.6 s), and the XCTest half 374 (1 skipped), 0 failures. New suites
`Religious fasting, derived` (28) and `Prayer times, completed` (15); four
existing tests updated (the two that asserted past reminders, the migration list,
the rule-seeding test).

UI (iPhone 16e, iOS 26.3): `NotificationSettingsUITests` 5 of 5 (now including
the `prayer` switch), `AttributionsUITests` Fasting and Prayer 2 of 2,
`OwnerRequestedFeaturesUITests.testFastingTogglesBetweenReligiousAndIntermittent`
1 of 1. `testFastingScreenOpensFromMore` first failed because its button is now
below the fold of a lazy list; it scrolls to it with `reveal` like the rest of
the suite. The full UI suite was not run.

**Merged with master's Kitchen (2026-10-07).** Kitchen landed first (owner's
call) with 051–054 and a reservation holding 050 for this work. Per
`docs/features/kitchen.md`: `Migration050_PrayerPreferences` sits ahead of
`Migration051_KitchenPantry`, `reservedUnmergedMigrationVersions` is empty, and
`BodyMeasurementTests.migrationUpgrade` lists 41–54. Merged result: `swift test`
**1023 tests in 109 suites, 0 failures**, XCTest 376 (1 skipped), 0 failures;
app and widget build. Kitchen logs food through `NutritionModel`, so it reaches
the fasting rules too. UI tests were not re-run on the merged result.

Driven on the iPhone 16e simulator (iOS 26.3), Riyadh chosen from the city list:
prayer times, countdown, Hijri date, Qibla, an offset moving Maghrib by a minute
in the cache; Ramadan 1448 and 1449 rows created on launch (1448: 2027-02-08 →
2027-03-08); a day marked as a fast showing the live Fajr→Maghrib progress;
**250 ml logged from Quick Log ending the fast at that minute**; deleting it from
Hydration **reopening the fast**; an intermittent fast started the previous
evening still shown after 04:00, and ended with its duration.

Not driven: anything that needs a notification to arrive (device-only, §4.1 of
the acceptance checklist), the widget on a home screen, and a real GPS fix.

## 2026-10-05 — the degenerate baseline is fixed, and the tests that asserted on it are repaired

**One product behaviour changed: a baseline assembled only from the day being
scored is now reported as no baseline.**

`ReadinessBaselineService.meanPerDay` returns nil for a metric when every day
contributing to its mean is the day being scored. The delta is then identically
zero by construction, so §9.2's `delta ≤ 0 → 95` and `pct ≥ -5% → 75` rows paid
out +95 and +75 of unearned credit for a comparison with itself. §9.1's own
redistribution rule then treats both vitals inputs as missing, which is the whole
of the fix — it invents no threshold, because a baseline made only of the day it
scores is vacuous by identity rather than by being short.
`ReadinessBaseline.validDayCount` is deliberately unchanged: §9.8 counts valid
days and §9.7's calibration legitimately counts a day that carried its first
reading, so only the baseline itself is unavailable.

Measured cost: the realistic case moves 74 → 72 with the recommendation
unchanged, and `confidence` moves `medium` → `veryLow`. It is a
stop-overclaiming fix, not a number fix.

**Two checklist rows failed on it, and both were asserting on nothing.**
`TrainingProgramUITests` planted every reading on today — three filler readings
per metric plus the pair under test — and that produced a score only because a
day could serve as its own baseline. "Scaled from N" and "Today is a rest day"
were both reading a number obtained by comparing a value with itself.

Repairing that needed a harness capability that did not exist: placing a reading
on a day other than today. The editor's "Measured at" control is a compact
`DatePicker`, so tapping it expands a **graphical calendar** whose day cells are
locale-formatted buttons (`Sunday 4 October` under en_GB, `Sunday, October 4`
under en_US), and `test-ios` resolves the newest installed runtime rather than
pinning one — a value string that works on a desk is not guaranteed on a runner,
so a green local run would be evidence of nothing. `VitalsSeedPlan` plants
readings from a `-AlmanacSeedVitals` launch argument instead: locale- and
version-independent, `swift test`-covered, DEBUG-gated *and* argument-gated, with
`VitalsSeedPlanTests` pinning that an ordinary launch asks for nothing. Note what
that gating is and is not: checked against a Release binary, `VitalsSeedPlan` and
the `-AlmanacSeedVitals` string are both *present* there, because AlmanacCore is
compiled whole into the app. What `#if DEBUG` removes is the single call site, so
a Release build has no path to `apply`. Reachability, not absence.
The mechanism and the measurement behind choosing it are recorded at
`XCUIApplication.seedVitals` in `Native/AlmanacUITests/UIScrollSupport.swift`.

**A second defect surfaced, and it had been hiding.** `VitalsView.reload` reads its
log with `records(metric:from:to:)`, whose `to:` is exclusive, so a reading taken
today is never in the list; the today card has no delete. So
`TrainingProgramUITests.clearHandEnteredReadings` could never remove one while
reporting success, and **16 readings on today** had accumulated across runs,
invisible the whole time. Both readiness rows still passed — `meanPerDay` averages
within a day before averaging across days, so sixteen same-day readings moved the
baseline only slightly and the bands held. That was luck, and it is exactly the
"the score depends on how many rows the test left behind" arrangement the rewrite
was meant to remove. Today is now cleared through the seeding spec (`rhr@0,hrv@0`),
and the helper's own doc says plainly what it cannot reach.

### Verification

`swift test`, full suite: **938 tests, 99 suites, 0 failures** (189.2 s) — 12 new,
all in `VitalsSeedPlanTests`: the guard, the spec grammar including the clear
form, day resolution against §7.1's 04:00 boundary, authoritative-not-additive,
and that a seeded reading is a real reading carrying `recordManual`'s own source,
unit, zone and plausibility check.

UI: both rows pass against a three-day seeded baseline, and **were also run with
the baseline removed, where both fail** — at "starting a day with a readiness
score must offer to scale the session by it", and only there. That is the check
that they are not silently back to asserting on a vacuous score.
`testAReadingCanBePlantedOnADayOtherThanToday` is the seeding hook's own test, so
its first failure would be about the hook rather than about a band three screens
later. Full `TrainingProgramUITests` file: **13 of 13, 0 failures** (1839 s,
iPhone 16e, iOS 26.3) — on a *shared and dirty* database, which is the harder
state. Not run against a virgin simulator, which is what CI sees.

App target, Release: `xcodebuild -configuration Release -destination
'generic/platform=iOS Simulator'` — **BUILD SUCCEEDED**, and the resulting binary
was inspected for the seeding symbols. See the gating note above for what that
found.

## 2026-10-04 (second pass) — the degenerate baseline, re-measured

**No product behaviour changed. The record was wrong and is now corrected.**

The note in the entry below, and the same claim in `CONTEXT.md` and
`docs/acceptance-checklist.md`, described a single-reading day as always scoring
**66**, framed as §9.7's "preliminary" state arriving as arithmetic, to be
revisited "when §9.7's calibration completes". Driven against the real engine
with real stores, both halves of that are wrong.

**Wrong: the 66.** It is what you get with no sleep data. The ordinary shape of a
scored day also carries a sleep episode, and then the same degenerate baseline
scores **74 — green — "Recovery is good — ready for a strong session."** An
8-hour night legitimately scores 100 on duration, so it dominates; the point is
that the two vacuous vitals inputs are added on top of it.

**Wrong: that it is a calibration-phase artefact.** With 27 prior sleep-only
valid days and today's single pair, `validDayCount = 28`, `calibrationDay = nil`
— calibration completed 7 valid days earlier — and the degenerate score is still
produced. The trigger is data shape, not phase. It recurs on every first entry
after any gap, for the life of the record, for exactly the sporadic
manual-entry user §6.7's fallback exists to serve. Ten consecutive
single-reading days score `66, 63, 63, 63, 63, 57, 49, 49, 49, 42`.

**The mechanism, which is worse than "the baseline includes today."** A window
day contributes to a metric's mean only if it carries that metric, so a
first-entry day has a *one-day* baseline consisting of the reading being scored.
`delta ≡ 0` by construction, and §9.2's `delta ≤ 0 → 95` and `pct ≥ -5% → 75`
rows — written for a baseline assembled over many stable days — pay out **+95 and
+75 of unearned credit** rather than reporting that no baseline exists.
`confidence` compounds it: both inputs are counted as *present*, so the score is
labelled `medium` confidence while being derived from a comparison with itself.

**Why it shipped.** `ReadinessBaselineServiceTests.logDays` seeds days *before*
the day under test, commented "so today's own data is never part of what today's
score is measured against". That is true of the helper and false of production,
where `recent(_:through:)` keeps `$0 <= date`. No test in the suite has ever
logged a vital on the day being scored.

**What a fix costs, measured — and it has since been paid.** Treating a
degenerate baseline as *no* baseline —
§9.1's own redistribution rule, inventing no threshold — moves the realistic case
74 → 72 and `confidence` `medium` → `veryLow`. The recommendation is unchanged.
So the fix is not a number fix; it is a stop-overclaiming fix. Whether a missing
personal baseline should also *withhold* a recommendation is a product question
and is left open. Also left open, from the handoff: per-test isolation for the UI
suite, which is a harness investment and not a gap.

> **Acted on in the 2026-10-05 entry above.** The treatment described here is
> what shipped. The cost it had not been priced against is that the fix removes
> the score the 7.10/7.11 UI tests were built on, so both had to be given a real
> baseline.

Full analysis and the measured table: `docs/features/readiness.md`.

### Gates

`swift test`, full suite: **921 tests, 98 suites, 0 failures** (190.9 s) —
unchanged, as expected for a documentation-only commit; the probes used to take
the measurements above were scratch and are not committed.

## 2026-10-04 — Manual vitals, and the readiness question that ignored its own answer

**The gap.** BRD §6.7 promises resting HR, HRV, steps and active energy
"imported (HealthKit-authoritative, §5.2) with **manual fallback**". There was
no fallback: `vitals_record` had exactly one writer, the HealthKit bridge. A
person without a watch — or one who declined the HRV permission §5.2's own
scenario names — could never produce a readiness score, because
`ReadinessEngine.evaluate` returns `score: nil` when duration, stages,
RHR+baseline and HRV+baseline are all missing. That is what left checklist rows
7.10 and 7.11 undrivable.

**Only RHR and HRV, because those are the two the formula weighs.**
`ReadinessFormula` has no term for steps or active energy, so a field for them
would be a control with nothing on the other side of it; the screen's footer
says so rather than leaving the absence to be discovered. No `VitalsModel`
either — `BodyCircumferenceView` and `SupplementView` both drive their store
straight from the view, and the one thing this screen needed beyond that was
`readinessModel.refresh()`.

### New

- **`VitalsMetric`, `VitalsEntryError`** (`Sources/AlmanacCore/Vitals/VitalsVocabulary.swift`)
  — the two hand-enterable metrics, their units and their plausible ranges
  (a typo guard, not a clinical range), and four typed reasons a reading was
  refused. The raw values are the contract with the HealthKit bridge and
  `ReadinessBaselineService`, so a rename here would silently stop every stored
  row from being found; `VitalsManualEntryTests` pins the vocabulary against the
  bridge through its public API.
- **`VitalsRecordStore.recordManual` / `update` / `delete` / `manualRecords` /
  `latestValue(for:since:)`** — the fallback itself. `recordManual` derives
  `logicalDay` from `TimeModel` rather than trusting the caller, stamps the
  metric's unit, and refuses a synced row's correction.
- **`VitalsView`** (`Native/Almanac/VitalsView.swift`) — today's two readings in
  the one prominent card, one "Log a reading" door, a fortnight of history with
  edit/delete on hand-entered rows only. Wired as `AppRoute.vitals` in the
  Modules **Records** section; Today's RHR/HRV "Inputs used" rows are doors into
  it.
- **`StoredSleepEpisode.measuredDurationMinutes`** — nil for a zero-duration row.

### Fixed

- **Today's score could be handed a reading from another night.** `ReadinessModel`
  read the newest row in `vitals_record`, which is the right answer while the only
  writer is the bridge and wrong the moment a person types a reading *about last
  night* this morning — it is timestamped yesterday, and "newest row wins" looks
  entirely reasonable while doing it. The read is now bounded to the day being
  scored, and with no resolvable day it reads nil rather than falling back to
  whole history, because the fallback is the bug.
- **A manual wake marker scored as the worst possible night.** §9.2's duration
  bands put 0 minutes at the bottom, so a zero-duration episode was a 10/100 sleep
  score rather than an absent measurement.
- **The readiness question discarded its answer.** `ProgramDayView`'s "Factor in
  your readiness score?" had both buttons calling the same `onStart()` and the
  session opened unscaled either way, so answering **Yes** produced exactly the
  session answering **No** did. This is the half of "7.10/7.11 are unreachable"
  that adding a score would never have revealed. The answer is now carried
  through `ProgramListView` as one `StartingSession` value — not a second
  `@State` flag, which could disagree with the day it belongs to — and
  `ProgramSessionView` opens already scaled when the answer was yes and a score
  exists. The toggle stays: the answer is changeable for as long as the sheet is.

### Found, and left as it is

> **Superseded by the second-pass entry above.** The "always scores 66" figure
> below was measured without sleep data; with an 8-hour episode the same state
> scores 74 and reads "ready for a strong session", and it is not confined to
> calibration. Read the newer entry instead.

**A day with a single reading of each metric always scores 66.** §9.8's baseline
is the last 28 valid days *including today*, and `meanPerDay` averages within a
day, so on a day with one RHR and one HRV the baseline *is* that reading:
`rhrScore` reads it as 95 and `hrvScore` as 75 whatever the numbers were, and
the score lands on 66 — moderate — every time. That is §9.7's "preliminary"
state arriving as arithmetic rather than as a label, and it is not changed here:
excluding today from the baseline would be a different reading of §9.8 than the
one the spec states. It is recorded in `docs/features/readiness.md`, and it is why
the 7.10/7.11 UI tests leave three ordinary readings behind before typing the
pair they want scored.

> **Superseded by the 2026-10-05 entry above, including the last sentence.** That
> arrangement was the defect's only consumer, and it is gone: a baseline made
> only of the scored day is now no baseline, so those rows run against a seeded
> three-day history and type exactly two readings.

### Verification

`swift test`, full suite: **921 tests, 98 suites, 0 failures**. Up from the
900/95 captured at the previous entry; 21 new tests across three suites — 14
manual-entry, 3 manual-wake-marker, 4 manual-readings-reach-readiness.

App target: `xcodebuild` against `Native/Almanac.xcodeproj`, scheme `Almanac`,
iPhone 16e simulator — **BUILD SUCCEEDED**.

UI: `AlmanacUITests/TrainingProgramUITests` — full-file run
(`-only-testing:AlmanacUITests/TrainingProgramUITests`) — **12 of 12**
(2026-10-04). The first run at 12 tests was 11 of 12, and the failure was the
useful kind: the two new readiness tests sort first by name, so the
abandon/delete test ran against a day now carrying their training sessions and
its drain loop miscounted how long the list takes to settle after a delete.
Checklist §7 is now fully driven, 7.10 and 7.11 included; those two
hand-enter their vitals through Modules → Vitals first. Harness fixes found while
driving: `AlmanacMetricRow` published its identifier on each of its three texts,
so a query for today's resting rate matched three elements and raised instead of
answering (the row is now one accessibility element, which is also what VoiceOver
should have been reading); `reveal` only scrolls one way, so re-entering the
Modules tab from a pushed screen needed the search direction chosen rather than
assumed — tapping the destination you are already on pops that stack to root and
rewinds the list past the row being looked for; and the abandon/delete test's
drain of today's log asked for a row, then swiped it, and a query issued while
the previous delete was still animating the list matched the row on its way out,
so the swipe failed with "no matches found" instead of swiping anything. The
drain now waits for the row count to hold still before choosing a row, which is
the same stale-frame problem the `reveal`→tap race had, one layer down.

## 2026-10-02 — Training Program: the layer above a session (core + UI)

The build half of the owner decisions in `docs/features/training-program.md` §10. Full
write-up in `docs/features/training-program.md`; what follows is what a reader
of this file needs to know.

**Core and UI implemented.** Native screens added (`ProgramListView`,
`ProgramDayView`, `ProgramSessionView`, `ExerciseProgressGraphsView`) and wired
into `AlmanacApp`, `MoreViews` and `TrainingDashboardView`. Core test suite passes
(900/900). Program flows are now also driven from the UI: three
`TrainingProgramUITests` cover Start Workout → picker, program/day authoring
(persistence + authoring order), and the day→session loop with the skip prompt
and readiness door; a full-file run passes 3 of 3 (see the checklist §7 and the
Verification block below). One tap-stability bug was found while driving and
fixed in the test harness, not the app (stale-frame tap after `reveal` on a
lazy `List`).

### New

- **`Migration049_TrainingProgram`** — `trainingProgram`, `programDay`,
  `programDayExercisePool`, three indexes; `workoutSession` gains
  `programDayId` / `rotationIndex` / `readinessAdjusted` plus an index,
  `workoutBout` gains `equipmentVariant` / `wasSkippedForSession`.
- **`ProgramStore`, `ProgramDayStore`, `ProgramDayExercisePoolStore`** — full
  CRUD, typed errors for the three closed sets, soft delete, `setPositions`,
  `setActive`, `setProgression`.
- **`RotationEngine`** — `nextRotationIndex(programDayId:)` and
  `plan(programDayId:rotationIndex:skipping:)`. Two queries per plan.
- **`ReadinessAdjustment`** — band → policy → adjusted prescription.
- **`ExerciseProgression`** — per-exercise suggestion, never a write.
- **`EquipmentVariantGraph`** — separate/combined mode over both graphs.
- **`ProgramVocabulary`** — `EquipmentVariant`, `EquipmentVariantDisplay`,
  `ProgressionCondition`, `ExerciseAvailability`.
- **`ExerciseProgressStore.history(exerciseCatalogIds:)`** — one batched read,
  because a per-item read inside the progression loop was a query per exercise.

### Three things decided while building, not found

**The readiness→prescription table is reconstructed.** `prescription-model-v0.1.md`
was never committed to this repo (`docs/features/training.md` §1), so the handoff's
"readiness adjustment computation" had no source. Two rules survive it — `release`
is the only type that may *increase* on a low-readiness day, and `quality_reps`
holds volume and drops complexity — and the rest was rebuilt from those plus
`ReadinessFormula`'s own six bands and its real 40/70 thresholds. No threshold or
band was invented. `ReadinessAdjustment.table` is the single place to overrule it.
Recorded in `CONTEXT.md`.

**`isActive = false` and `deletedAt` are different, on purpose.** Permanent
removal is reversible and keeps the item's prescription, progression rule and
rotation position; deletion is gone. The store has two reads because the two
questions have two answers — `items(programDayId:)` is the authoring view and
shows inactive items, `activeItems(programDayId:)` is the rotation view.

**A per-session skip writes nothing.** Holding its rotation position *is* the
absence of a write; the only record is `workoutBout.wasSkippedForSession`.
`ExerciseAvailability.mutatesPool` says so, so a call site can't assume both
mechanisms touch the database.

### Fixed pre-existing

`BodyMeasurementTests.swift:24`'s hardcoded `[41...48]` column-count assertion →
`[41...49]`. The file's own comment says a human should edit that line when a
migration lands; it did, with five new columns in scope across two tables.

### Verification

`swift test`, full suite: **900 tests, 95 suites, 0 failures** (168.7 s). Up from
the 768/88 baseline captured before any of this work started; 132 new tests
across seven suites — 10 migration, 18 program+day, 26 pool, 25 rotation,
20 readiness, 18 progression, 15 graphs.

App target: `xcodebuild` against `Native/Almanac.xcodeproj`, scheme `Almanac`,
iPhone 16e simulator — **SUCCEEDED**, no errors, with the four new program
screens in the target; the warnings it printed are pre-existing and in unrelated
files (`SettingsView.swift`, `ActivityRingViews.swift`, widget code signing).

UI: `AlmanacUITests/TrainingProgramUITests` — full-file run
(`-only-testing:AlmanacUITests/TrainingProgramUITests`) — **3 of 3**, twice in a
row (2026-10-02).
Drives 7.1–7.6 and the 7.9 No-leg of the acceptance checklist; the rest of §7
stays UNRUN (UI). One harness bug found and fixed while driving: the tap after
`reveal` could synthesize against a stale frame from a lazy `List` and land on
the row below "Start workout"; the tap now waits for the revealed frame to
settle (`waitUntilSettled`). The app code was not at fault.

## 2026-09-30 — Circadian context stops being a table nobody reads; catalog follow-ups; the README stops lying

Three items, plus the housekeeping.

**Circadian context (Slice 5).** `circadian_context` was written on every
readiness cycle and read by nothing. BRD §6.15 names "comparable-day filtering
(Day Type + Circadian Context)" and §13.2 says insights use `contextType` as a
filter; neither happened. A week spent moving from nights to days was pooled with
a settled one, so the resulting `r` reported a schedule change as a relationship
between sleep and readiness. Correlations now drop transition days, say how many
they dropped, and drop the filter itself when it would cost more than half the
window. A date with no row is *not* a transition — the table is silent about days
the linking service has not reached, and treating absence as one would delete
every unlinked day from every correlation. Today now states the day's context in
words; `.unknown` renders nothing rather than a line, because with no shift
schedule there is no claim to make.

`InsightsQuery` takes a `Clock` like everything else in the package. It was
reaching for `Date()`, which meant the only way to test a *window* was to write
fixtures relative to whenever the test happened to run — and a first draft of the
new tests silently lost half its sample that way, which is documented in the
test file because the symptom was a sample size, not a date error.

**Laboratory catalog (Slice 7).** The five differential percentages and the rest
of the electrolytes are seeded. The percentages were *unseedable* until `TextFold`
was fixed: it erased `%` along with case and punctuation, so "Neutrophils %"
folded to the absolute count's own alias and all five pairs resolved to the
absolute. The catalog's ambiguity handling exists to stop the importer choosing
at random; the fold was manufacturing the ambiguity. The percentages are
catalogued and matchable but deliberately **not** in the CBC panel — a
laboratory printing percentages alongside absolute counts is printing a derived
view of the same numbers.

Import-job records are assessed and **parked**: they need a migration, a store, a
status vocabulary and a screen, and whether a failed import leaves a row saying
so is a product decision. Written up rather than guessed at.

**The README was wrong in three places** and said so with confidence. It claimed
the 48-table domain schema was "NOT BUILT — spec text unavailable" (recovered
2026-09-15, ~76 tables across 45 migrations), that `ReadinessCycle` was not
built, and that restore was "unimplemented by design" (`restoreBundle`
implements §16.2 behind a working screen). Its "what was deliberately NOT built"
and "when the spec arrives" sections were written for a spec that has since
arrived. Each row now names the type that implements it.

**`docs/acceptance-checklist.md` exists.** None did. It records what was driven
and marks the rest UNRUN — notification delivery, HealthKit on a device, backup
restore, two calibration labels needing seeded data. A step is PASS only if it
was driven; "the code looks right" is not a result.

**Two defects found while driving it**, neither caused by the readiness work:
the Timeline UI tests had been failing since 2026-09-26 because the shared
`reveal` helper's swipe did not scroll that particular `List` and a budget-only
loop reported "not there"; and the new reminders screen's switches reloaded
their state once on appear, overwriting a write that had just succeeded.

+65 tests. Full core suite: 622 tests, 77 suites, zero failures.

## 2026-09-29 — Notifications: §14 wired to something that actually fires

Slice 11. A previous note claimed items 3 and 4 were blocked on
`day_record.dayType`. That is wrong, and so is the follow-on claim that the
suppression path needs it. `dayType` is a column nothing reads or writes
(Migration014 creates it, and that is all), and `NotificationSuppressionMatrix`
gets its five axes from fasting sessions, shift occurrences, sleep episodes and
the open readiness cycle. None of them is `dayType`.

**What was actually true:** `Sources/AlmanacCore/Notifications/` held ~480 lines
of trigger arithmetic, suppression logic and settings storage with **no
production caller at all**, while `NotificationScheduler` took raw
`[DateComponents]` and repeated them forever. Every §14 rule was implemented and
unreachable.

- **`NotificationPlanner`** is the missing piece: §14.1's "on each scheduling
  run" as one pull-based call. It reads the two existing assemblers, the existing
  pure matrix, and the new per-type switch table, and returns a
  `[PlannedNotification]` snapshot. All nine types wired end to end.
- **Suppression is evaluated per notification, at that notification's own fire
  instant** — not once for the pass. This is the one design decision worth
  stating. `isNightShift` and `isPostShiftSleep` carry their own timestamps and
  are then correct for a notification 30 hours out: a night shift tonight
  suppresses tonight's bedtime and leaves tomorrow's alone. The other three axes
  cannot be evaluated at an arbitrary instant (their stores have no
  point-in-time variant) and carry this pass's value forward, which is §14.1's
  own rerun-on-every-event architecture rather than a shortcut around it.
- **`Migration045` adds `notification_rule`** (§5.25, the spec's default table
  verbatim). Its four `suppressDuring*` columns are created and **never
  written**: `NotificationSuppressionMatrix` is the authority, and a second
  writable copy of the same matrix is a rule that can disagree with itself.
- **`NotificationScheduler` is now a diff, not a nuke-and-refill.** It adds what
  is missing, removes only what the plan no longer wants, and never touches a
  request it did not mint. It also reports what the OS *refused*, which the old
  `try?` swallowed. And the old repeating `UNCalendarNotificationTrigger`s are
  gone — one-shot triggers are why a rule change can now unschedule anything.
- **Wired pull-based, deliberately.** §14.1 names four event kinds that should
  re-run the pass, spread across most of the app; wiring a call into each is the
  multi-site failure mode `docs/features/fasting.md` records ("the seventh path
  added later will be the one that forgets"). Instead the pass is idempotent and
  safe to call from anywhere, and it is called from the two places all four
  events pass through anyway: the app's foreground handler (already the home of
  `ensureCache`/`ensureToday`, and suhoor/iftar triggers depend on both) and the
  settings screen after a switch. A missed call site costs one pass of
  staleness, not a wrong schedule.
- **Water has two switches and needs both** — the §5.25 default and the
  pre-existing hydration toggle. A user who turned water reminders off must not
  keep getting them because a schema default disagrees.
- **`NotificationSettingsView`** gives every type an individual switch (BRD
  §6.14's "all types individually toggleable") and states the real queued count
  from the OS rather than recomputing a possibly-stale plan.

**Product decisions not taken, on purpose:** no permission prompt on launch (a
prompt must follow a deliberate tap); the pre-workout snack suggestion is
delivered immediately, not scheduled, because §14.2 gives it no lead time; and
per-type user-set *times* exist in storage but only water's interval is exposed
in the UI, which is a follow-up rather than a claim.

**Not verified:** whether a notification actually arrives at a chosen minute. That
is device-only and is listed unrun in `docs/acceptance-checklist.md` rather than
ticked on the strength of the code looking right.

+39 Swift Testing tests (11 rule store, 28 planner) and 5 UI tests, all green.

## 2026-09-29 — The sleep stages finally reach the readiness score

First of readiness integration's five gaps (§9). Closes the one the handoff
called the highest-value item in the remaining set.

**A fifth of every readiness score has been the number 50, reached by
accident.** §9.1 gives sleep quality a 20% weight; §9.2 says "if no stage data →
50, flagged as missing". The 50 was the score on every run — not because stage
data was missing, but because `ReadinessModel.refresh()` built `ReadinessInputs`
without the `stages` field at all. The flag was honest about it
(`.sleepQuality` was reported missing, and confidence was depressed to match),
but the number was still shown to the user with the same weight as the
four-fifths that had actually been measured.

The samples were never missing. `health_sample` has held them since the sleep
bridge landed, and `SleepClassifier` has been reading them since. The only
reader of the stage rows was `private` to `SleepEpisodeHealthBridge` — the data
was in the database, being used by a different feature, one function away.

- **`SleepStageSampleStore`** is that read promoted out of the bridge, with a
  windowed form beside the load-everything form re-classification needs. The
  "a row whose `unit` is not a `SleepStage` is not a sleep sample" rule is a
  contract with `HealthKitProvider`; two readers of it would be two places to
  disagree about it. Same reasoning as the bridge not re-implementing
  `HealthSampleStore`'s persistence — a wrong-shaped duplicate that was once
  built here and deleted.
- **`SleepStageBreakdownReader`** turns one episode's window into the §9.2
  split, read from the *same* primary episode the duration comes from. A
  duration from one night and a quality from another would be a score about no
  night at all.
- **No asleep stage in the window is nil, not three zeros.** A breakdown of
  zeros would score 0 and tell the user they slept terribly on a night the app
  never observed — R-RDY's forbidden substitution, reached by the opposite
  route. Manual entries and devices that report no stages keep taking §9.2's
  documented 50-with-flag path, which is the correct answer rather than a
  workaround.

**This changes scores users have already seen.** Any night with HealthKit stage
data now moves the sleep-quality term off 50, usually *upward* — a real night
outscores neutral, so most scores rise. Historical `readiness_record` rows keep
their stored score (§9.9 forbids silent rewrites), so only newly-computed
scores move, but a user comparing this week to last will see a step that is a
correction rather than a change in their recovery. Recorded here because it is
not a bug fix that can hide.

**Still open, in the other four gaps:** `readiness_baseline` is still orphaned
(Migration014's table has no store, writer or reader, and
`ReadinessModel.recentBaseline` is still a naive raw-row average that always
yields `.general`); 2 of 9 `ReadinessContext` fields are wired, so §9.7's "Day X
of 21" is still unreachable; `CycleBoundaryCalculator.window(...)` is still
test-only; `ContextEvent` tags are still written by `ContextTagsView` and read
by nothing. `day_record.dayType` is still never set to `religious`, which still
holds back §9.8's Ramadan baseline and Appendix B's suppression matrix.

XCTest 374 (1 skipped), up from 364 — the ten new tests. Swift Testing 580 in
73 suites, unchanged by this work. One pre-existing failure in that Swift
Testing run (`BodyMeasurementTests`, which hardcodes the applied-migration list
and is red against the uncommitted Migration045) is not from this change.

## 2026-09-29 — Religious fasting orchestration: the dry-fast break rule and a lost night window

Closes the Tier-0 Slice 6 bug. Two independent defects, one of which the code
had explicitly refused to guess at and one of which was quietly locked in by a
test that asserted the broken behaviour was correct.

**Any intake ends a religious dry fast, water included** (the owner's call).
§11.1's "water never breaks a fast" is written for intermittent fasting and
says nothing about a *dry* fast; the service said so in a doc comment and left
it open. A dry fast that was drunk from is not a fast that was kept, so the
session now **ends** and records the real duration — hours genuinely fasted
before the intake are not erased. It is `end`, not `invalidate`, for that reason.

- `FastingSessionStore.recordIntake(at:)` owns it, deliberately **not** a flag on
  `recordNutritionEntry`, which keeps §11.1 byte-for-byte intact and still
  returns `.noOp` for `calories == 0`. A test pins the boundary: water does not
  break an IF session. Getting this wrong would have broken intermittent
  fasting for every user.
- `FastingAwareHydrationLog` wraps it, same shape and dependency direction as
  `FastingAwareNutritionLog` — Hydration does not learn that Fasting exists. It
  writes the drink first and unconditionally; a broken fast is still a real
  thing the user drank.

**The night window was lost for the whole day.** Window creation sat inside the
session-creation branch behind a `nextDayFajr != nil` guard, while every later
call returned earlier at the already-exists branch. The first `ensureDay` of a
day routinely runs before tomorrow's Fajr is cached, so the session was created
with no window and the window was then unreachable for the rest of that day —
leaving every suhoor and iftar entry in it unassigned. `ensureDay` now ensures
the window on every call, idempotently by lookup, because
`nutrition_window` has no uniqueness constraint on (date, windowType). A test
had asserted the old behaviour; it now asserts recovery and no-duplication.

**Still open, and it is a product decision rather than a bug:**
`day_record.dayType` is never set to `religious`. Nothing types the day, only
the session. The Appendix B suppression matrix and the §9.8 Ramadan readiness
baseline both read `dayType`, so Slice 11's notification scheduler and the
readiness integration are each only half-buildable until this is answered. It
does not block the work above, which is a property of the session.

**Not wired:** the four hydration write paths (`HydrationModel.log`,
`HydrationModel.logDrink`, the widget's `LogWaterIntent`, the Activity Rings
day-detail hydration editor) still write through `HydrationStore` directly, so
the break rule is not yet reached from the running app. The rule is correct and
tested; the call sites are the follow-up. Recorded in `docs/features/fasting.md`
rather than left to be rediscovered.

Full suite: 541 Swift Testing tests in 71 suites, zero failures (up from 517).

## 2026-09-29 — Insights gets real queries

`CorrelationEngine`, `CorrelationPairStore`, `TrendSnapshotStore`,
`AchievementEngine` and `AchievementRecordStore` had been complete and tested
since Slice 10 with **zero app consumers** — so `correlation_pair`,
`trend_snapshot` and `achievement_record` were permanently empty tables. The
engines were never the gap. The line between the tables and the numbers was,
and nothing drew it.

- **`InsightSeriesBuilder`** reads nine metrics out of the real stores.
  `InsightMetric` states per metric how several entries on one day become one
  value, because that is the part a reader has to trust: four drinks sum to a
  day's hydration, two mood check-ins average to a mood, and getting it wrong
  produces a chart that looks fine and means something else.
- **`InsightsQuery`** runs all three engines and persists what they say. There
  is no nightly batch — the horizon is a caller concern the engine header
  already states, and a stored number nobody refreshes is worse than none.
- **`InsightsView`**, linked from Trends. Trends stays as the one metric worth
  plotting; Insights is the read-across surface.

**The honesty rules are in the copy, because that is where a guardrail about
what a screen may say has to be satisfied.** Every trend states how many days of
the window were actually recorded. A short pair says "Not enough paired days —
3 of 14", not a dash and not a number. The direction word is "Higher together",
never "causes". The Associations footer states the caveat in full.

**Three defects fixed:**

- **`CorrelationPairStore` claimed "unordered" and was ordered.** `("sleep",
  "readiness")` and `("readiness", "sleep")` were two rows holding the same
  number. Both metrics are now sorted into a canonical order in and out, and
  `allPairs()` reads only canonical rows so a pre-fix database reports each pair
  once.
- **`TrendDirection` round-tripped by accident.** `TrendSnapshotStore` wrote
  `String(describing:)`, which happened to produce `"up"` and matched the reader
  by luck; a case rename would have silently written a value nothing could read
  back. It has a `String` raw value now.
- **`CorrelationResult` and `TrendSnapshot` were `Equatable` but not `Hashable`**,
  so neither could ride in a `Hashable` result type.

**Five of the nine achievement inputs are constants, each for a stated reason.**
No step target, no high-load threshold, no Diet Profile, and — the one the
engine's own header flags — no decided definition of a perfect log. So
`.perfectLog` is never awarded and a test fails if it ever is. The other four
badges do appear. Recorded in `docs/features/insights.md` §5.

**Not built:** Spearman and p-values (Pearson is the concrete default the
handoff proceeded on, and both need a decision about what the app claims
statistically); context tags as a correlation input (sparse by nature, would sit
at "insufficient" permanently); charts for anything but readiness.

Full suite: 364 XCTest (1 skipped) + **541 Swift Testing** (up from 517), zero
failures. UI suite: **46 tests, all passing** (5 new). Simulator build clean.

## 2026-09-28 — Training history, bout editing, and templates

Closes all three gaps `docs/features/training.md` §2 listed, and the
`PrescribedWorkoutStore` surface that had been in `AlmanacCore` since the
schema pass with no way to reach it.

- **`TrainingSessionReviewView`** — past sessions over 7/30/90 days, each with
  its bouts. The Training screen showed today only.
- **Bouts are editable.** Until now a bout could be logged or deleted but never
  corrected. `updateActuals` writes **only the actual columns**: a prescription
  is what was planned, and an editor offering it would make "I had meant to do
  four reps" indistinguishable from "I did four reps".
- **A HealthKit-derived session is read-only and says so.** Editing figures that
  came from a watch writes a number the next sync overwrites.
- **`TrainingTemplateView`** — list, create, edit, discontinue. A template is a
  name plus a container shape, and the screen says so rather than implying an
  exercise-level editor that would rewrite history.
- **`TrainingContainer` (ten) and `PrescriptionKind` (twelve) are now enums.**
  That is what lets a bout editor offer only the fields a type calls for — a
  timed hold has no load in it. Both transcribe lists that also exist as arrays
  on `Migration016_TrainingSchema` and as SQL CHECK constraints, so tests assert
  the enums equal the arrays; a silent drift would otherwise surface as a
  runtime constraint violation at the insert.
- **`containerType` is validated against the enum**, so a bad value is a typed
  error naming it rather than a raw SQLite CHECK failure at the insert.
- **`WorkoutSessionStore.sessions(from:to:)`** — a review screen otherwise asks
  per day and stitches, which is how one ends up showing fewer days than it
  claims when a single query throws.

**A bug I introduced and fixed before it shipped:** the bout editor's
`int`/`double` helpers returned nil for an unparseable field, so mistyping a
load would have silently blanked it — the figure would become "not recorded"
with no trace. Every field is now validated before anything is written, and a
bad one names itself.

**A pre-existing test bug, fixed:** `BodyCircumferenceUITests` read a live
switch through an element captured *before* `app.terminate()`, so its "must be
0 after toggling off" assertion was reading a snapshot of a dead hierarchy and
could pass or fail on whatever the previous run had left. It now re-queries
after the relaunch.

**Still not built: "apply template to a session".** There is nothing in the
store to apply — a template is a container shape and bouts come from logging —
so it needs a product decision about whether a template prescribes exercises or
only the shape of a session. Recorded, not guessed.

Full suite: 364 XCTest (1 skipped) + **517 Swift Testing** (up from 503), zero
failures. UI suite: **42 tests, all passing** (6 new). Simulator build clean.

## 2026-09-28 — One timeline, and a screen that reads it

Closes the Timeline item. `Timeline` — the generic merge type, the one that
promises a total order over anything a module provides — had **no consumer at
all** outside tests. `TrackingTimeline` was reachable only from the Activity
Rings day editor, which is a *correction* surface: a place to fix a value, not a
place to read a day back. Every other screen assembled its own record list by
hand, which is why Today's record names four domains and knows nothing about the
other eight.

- **`DayTimelineView`** (Modules → Records → Timeline) reads a logical day, or
  seven or thirty of them, in occurrence order. Ruled rows and no prominent card:
  the day is the object and it is the heading, so a filled panel would be
  spending the emphasis on decoration.
- **Nothing is grouped by domain.** The merge type's whole argument is one total
  order over occurrence time; grouping by module would throw that away in favour
  of a list that reads like the hand-rolled ones it replaces.

**Two real defects fixed rather than worked around:**

- **`items(from:to:)` and `items(for:)` were two code paths answering the same
  question, and disagreed.** The range query composed only the three
  table-backed providers (lab, nutrition, hydration); the day query appended the
  health-domain one. So a range silently omitted sleep, workouts, mood,
  soreness, vitals, body composition and custom measurements — and the
  deficiency was invisible, because nothing called the range form. There is now
  one implementation, `items(fromDay:toDay:timeModel:)`, and `items(for:)` is a
  one-day call to it. `TimelineTests` pins that a one-day range and the one-day
  call return identical ids, and that a half-open day range counts no day twice.
- **`items(from:to:)` is now documented as the lesser timeline** rather than
  left looking equivalent. The health-domain provider places entries by *logical
  day*, and a pair of UTC instants does not determine a set of logical days
  without a timezone — picking one would file a 03:00 entry under whichever day
  the wrong zone decided, which is the exact confusion §7.2's night window
  exists to prevent.

**`TrackingTimelineItem` now carries `occurredAt` and `basis`.** A reading
surface needs the time of day on every row, and the item handed back rendered
strings with no timestamp in them. The first attempt recovered the time by
matching on a hand-built id string (`"domain-table-id"`) — which any change to
a provider's naming would have silently broken. Carrying the field is one line
at the mapping site and both new fields default, so the existing calendar
compiles unchanged.

**Also corrected:** `docs/architecture/health-data-foundation.md` §7.1's
`TimelineProviding` sketch had a `static` domain, `Date` bounds and a
`db:` parameter, none of which match what was built. The doc now shows the real
signature with a table saying which was right and why.

Full suite: 364 XCTest (1 skipped) + 503 Swift Testing, zero failures. UI suite:
**37 tests, all passing** (3 new). Simulator build clean.

## 2026-09-28 — Digestion quick entry

Closes the second of the two item-9 gaps. `DigestionStore` and `UrinationStore`
had been complete and green since 2026-09-16 with **zero** `Native/` call sites —
a user could not record a bowel movement or a urination at all.

- **Quick Log now offers Digestion**, and the sheet covers both kinds: a
  segmented control, time, Bristol type, stool colour, the symptom flags, notes,
  and today's entries with swipe-to-delete. Saving returns to Quick Log rather
  than closing it, matching that sheet's existing convention.
- **The scale and the chart are pushed screens, not inline lists.** Seven
  described rows plus eight grade rows in the log form would push the colour
  field, the symptoms, the notes and today's list most of a screen down — and
  this is a *log* form, so everything below the fold is something the user came
  to do. A seven-option wheel would have hidden six of seven behind a spin,
  which defeats the point of a reference scale.
- **No advisory is shown, and the BRD says why.** §6.3's wording "requires
  clinician review before App Store release", so `clinicianEscalationLevel` stays
  NULL and the screen interprets nothing: no colour is called concerning, no
  grade is called dark, blood is the fact the user recorded. The escalation rule
  the BRD *does* give ("amount/type of blood, black stool, …") is keyed on values
  this screen stores precisely so a future rule can read them.
- **Only two of the eight urine grades are named** — 1 pale, 8 dark brown, the two
  the type's own doc comment states. A plausible ladder of eight colour
  descriptions would be eight clinical claims invented here, a clause earlier
  than the clinician review §6.3 is held back for. A test fails if anyone names
  one.
- **`urgency` is not offered.** A bare `Int?` that neither the BRD nor the spec
  gives a scale for; a picker would be inventing the scale.
- **The digestion ring's fill rule was not invented.** BRD §350 says it is
  "explicitly undecided … there is no universal daily bowel-movement target", so
  `.fillRuleUnavailable` is the spec working, and the Settings toggle turning on
  a ring that then says so is correct rather than a bug.
- **Store gaps closed:** `logs(from:to:)` and `delete(id:)` on both stores;
  `StoolColor` as a closed enum; `BristolType.displayName`/`summary`/
  `accessibilityLabel`; `UrinationColorGrade.displayName`/
  `accessibilityLabel`. Colour is offered as **text, never a swatch** — BRD
  §6.3's "never rely on colour alone" means a colour chip relies on colour
  alone.

**Open item:** the Attributions screen does not credit the Bristol scale, and
`BristolType`'s seven names are reproduced published wording (Heaton & Lewis
1997). Recorded in `docs/features/digestion.md` §5.

Full suite: 361 XCTest (1 skipped) + **503 Swift Testing** (up from 492), zero
failures. UI suite: **34 tests, all passing** (7 new). Simulator build clean.

## 2026-09-27 — Supplements and context tags get screens

Closes the two rows `docs/features/body-composition.md` §1 still listed as
"Not built". `SupplementPlanStore`, `SupplementLogStore` and `ContextEventStore`
had been complete and green since 2026-09-16 with **zero** `Native/` call
sites — a user could not create a plan, log a dose, or record a confounder.

- **`SupplementView`** puts today's adherence in the one prominent card and the
  plan list and 14 days of history in ruled sections beneath. Tapping a plan
  logs it, tapping again removes it.
- **`ContextTagsView`** is day navigation, the ten known tags, notes and 30 days
  of history — and deliberately has **no prominent card**, because nothing on it
  is a measurement. The accent means Almanac recorded something, so it is not
  available on a screen of tags.
- **A discontinued plan stays listed.** It is deactivated rather than deleted so
  `supplement_log` keeps a real plan to point at, so showing only active plans
  would make a discontinued supplement look deleted.
- **The adherence headline refuses to average a fact into a guess.** A
  `custom` frequency's schedule is in the plan's own notes, so a list
  containing one reports no count rather than dividing by a denominator it
  invented.
- **Saving a context day edits rather than appends.** `context_event.date` has
  no unique index, and `event(for:)` returns only the first row, so inserting
  unconditionally would silently hide half of what the user just said. Update
  when the day has a row, insert when it does not. **The store's tolerance of
  two rows for one day stays an open question** — fixing it needs a migration
  and a decision about existing duplicates.
- **The context save control is keyed to "differs from stored", not to "has
  something to write".** Those are different conditions, and conflating them
  makes it impossible to *clear* a day: a day carrying a tag has something to
  write the moment that tag is removed, and an emptiness guard would disable
  the only control that could record it. **This was a real bug, caught by the
  UI test** — the first version of the screen could only edit a day that already
  had a row, so it could never create the first one and was unusable.

**Store gaps closed**, all of them behind §5's own "plan CRUD" description:
`SupplementPlanStore.allPlans` and `.update`; `SupplementLogStore.setTaken`,
`.delete` and an all-plans `entries(from:to:)`; `ContextEventStore.events(from:to:)`
and `.updateNotes`. `update` deliberately does not touch `isActive` or the
reminder — both have their own single-purpose methods, so an edit form cannot
clear a reminder by omitting it.

**The UI tests need a wiped data container.** The suite shares one installed
app, so a row written by one test is still there for the next and three tests
were rewritten after failing on their second run. `xcrun simctl uninstall <udid>
com.almanac.personal` before a run is a prerequisite, not a nicety.

Full suite: 361 XCTest (1 skipped) + **492 Swift Testing** (up from 481), zero
failures. UI suite: **27 tests, all passing** (6 new). Simulator build clean.

## 2026-09-27 — The night nutrition window resolves entries

Closes item 5 of the still-open list in `docs/features/fasting.md`.
`nutrition_window` rows had been created and looked up correctly since
2026-09-17, but §7.2's assignment rule had no column to land in and no
code to run it, so a 03:50 suhoor entry was resolvable in principle and
recorded in nothing.

- **`Migration044`** adds `nutrition_window_id` to `nutrition_log` **and**
  `hydration_log`. §5.11 gives the column on the first and §5.13 does not
  on the second, while §7.2's own prose says "any NutritionLog *or
  HydrationLog*". Both get it — a dry fast is opened by water. The
  contradiction and the decision are in
  `docs/architecture/spec-reconciliation.md` §8. The name is
  snake_case to match the two tables it sits in, not §5.11's camelCase:
  half-applying the §3 naming split in one new column would be worse than
  either convention.
- **`NightNutritionWindowAssigner`** is the rule. Matching is by
  timestamp containment, never by logical day — between 04:00 and Fajr the
  two disagree (at 04:10 Riyadh on D+1 the logical day is already D+1
  while the fast is still running) and the window wins. The spec's own
  03:50 example is a case where they *agree*, which makes it the weaker
  test; the one that pins the rule down uses 04:10.
- **Coarse timestamps are left unassigned.** A `"2026-09"` value spans
  the window on paper but has no instant for `Maghrib(D) ≤ timestamp <
  Fajr(D+1)` to be true of. Unassigned is the honest value; assigned
  would be a guess reading as a fact.
- **Every assignment writes, including to NULL.** Editing an entry out
  of the window clears it. A conditional `WHERE nutrition_window_id IS
  NULL` would be the cheaper statement and would make the column a record
  of the first resolution rather than the current one.
- **`nutrition_window.windowType` is now `NutritionWindowType`**, not a
  raw `String`. Its `standardLogicalDay` case is reachable and never
  written: the spec names it and then gives no rule for creating one, and
  inventing one would be a product decision nobody has made.
- **`NutritionWindowStore.rowToWindow` now throws** instead of returning
  nil for an unreadable row. A silent skip would drop a window from the
  list the rebuild walks, and its entries would then be written as NULL —
  a wrong answer that looks right.

**Rebuild.** `assignUnassigned()` is spec line 1942 step 6d ("Rebuild
nutrition_window assignments for religious fast days"). It **clears each
window's assignments before refilling it**, and that order is the whole
correctness point: an entry that a recalculated boundary pushed out of a
window is not findable by querying the window's *new* span, because by
definition it is not in it. Only asking which rows name the window finds
them. `assignUnassigned(inWindow:)` is the scoped form, called from
`ReligiousFastingService.ensureDay` so that marking a day as a fast
retroactively claims an iftar the user logged before marking it.

**The cost worth naming.** The assigner is called at six write paths
(`NutritionModel.log`, `HydrationModel.log`, `HydrationModel.logDrink`,
both Activity Rings day-detail editors, the widget's `LogWaterIntent`),
because every one of them sets the timestamp the rule is defined against.
That is discipline, not design — the seventh path added later will be the
one that forgets and nothing enforces it. A whole-history rebuild is the
backstop, and **it is not yet called from the restore procedure**, which
is not built at all.

**The read side does not exist.** No screen anywhere displays a night
window's contents. The column is written and correct; showing "what you
ate during the fast" is the user-visible half of §7.2 and is not this
item.

Full suite: 361 XCTest (1 skipped) + **481 Swift Testing** (up from 465;
+16 new), zero failures. Simulator build (iPhone 16e, Debug) clean.

## 2026-09-27 — Body composition writes back to HealthKit

Closes the "outbound half" §4 of `docs/features/body-composition.md` describes
and leaves open. `pendingHealthKitWrite` (Migration018) had been written by no
code and read by no code, `HealthKitProvider.write` refused every body domain,
and the three metrics the feature doc calls "bi-directional (read ✅ write ✅)"
were read-only in fact.

- **`BodyCompositionWriteback`** is the outbound drain, beside the inbound
  bridge in `BodyCompositionMeasurementHealthBridge.swift` and sharing its
  metric table. `BodyCompositionMeasurementStore.log` sets
  `pendingHealthKitWrite = 1` — the only writer of the column — and
  `HealthModel.syncNow()` drains it next to the waist writeback.
- **The queue is the flag, not `healthKitUUID IS NULL`** (which is what the
  waist writeback uses). Only a metric HealthKit can hold is ever flagged:
  `skeletal_muscle_kg` and `visceral_rating` have no type at all (Appendix C),
  so inferring the queue from a null UUID would leave those rows retrying a
  write that can never succeed.
- **The two directions do not agree on the unit string, which would have been a
  silent failure.** The store spells body fat `pct` (the BRD's own word);
  HealthKit's label is `%`, and `HealthKitProvider.write` compares the unit
  against its own table and throws `unavailable` on anything else. So `outbound`
  carries metric, domain, store unit *and* health unit, and a test asserts its
  key set equals the inbound bridge's.
- **A row in a unit its metric is not stored in is left queued, not relabelled.**
  A `weight` in pounds sent under HealthKit's `kg` is a wrong number wearing a
  right label. Stays flagged, so the mismatch shows in the row rather than
  being silently dropped or pushed wrong.
- **The echo needed a guard, and it was a latent crash rather than a duplicate.**
  `healthKitUUID` is a column-level `UNIQUE`, but the upsert's conflict target
  is the *partial* index on `(source, healthKitUUID)` — so an inbound sample
  carrying a UUID a manual row already holds is not caught by the upsert and
  fails outright with `SQLITE_CONSTRAINT`. The bridge now skips it, mirroring
  `BodyMeasurementHealthBridge`'s guard. `HealthKitProvider` already drops its
  own exports by bundle identifier, so this is the belt to that braces.

Two defects found and fixed in the code this touches:

- **`BodyMeasurementWriteback.drainOnce` threw out of its loop on the first
  failure,** so one unwritable waist row stopped every row after it from ever
  being tried, and it reported the wrong thing — a single row's failure looked
  like the whole drain's. Now every row is attempted and the first failure is
  rethrown once the loop finishes: the row stays unmatched by the query (which
  is the retry) *and* `HealthModel` still surfaces the error to the user. Its
  existing test asserted the throw and the pending row; both still hold, which
  is why the fix is invisible to it.
- **`HydrationWriteback` had a per-row `catch` and so was silent** about a
  completely failed drain, while the two other writebacks threw. Not changed
  here — it is a third behaviour, and picking one is a product call about
  whether a silent retry or a visible error is wanted. Flagged rather than
  guessed at.

Also generalised, and worth naming because it changes another module's
behaviour: **every originated write now carries `HKMetadataKeySyncIdentifier`**
rather than the waist alone. A retried write is now the same sample instead of
a second one for water and all three body metrics too — hydration had the same
duplicate-on-retry exposure the waist comment warned about, and the fix is the
same line of code, so leaving body composition as the only metadata-free domain
would have been incoherent. `storedWaistIdentifier` is now
`storedIdentifier`, and the returned identifier is the *stored* sample's for
every writable domain (an equal-version retry is ignored by HealthKit, and
returning the fresh object's UUID would record a UUID that does not exist).
`HealthKitProvider.writableDomains` is the single list that now drives both the
write guard and the share-permission request, so adding a writable domain is
one line rather than two that must agree. `NSHealthUpdateUsageDescription` now
says "body measurements" instead of naming only water and waist.

**Verified:** `swift test` — 361 XCTest (1 skip) and 465 Swift Testing, 0
failures, including 12 new cases in `BodyCompositionWritebackTests`. The Debug
simulator build succeeds with no new warnings.

## 2026-09-27 — Nutrition derived values (`edibleGrams`) and `NutritionSummary` coverage

Closes to-do #17 and the "Still open" item 2 of the 2026-09-15 nutrition port.
Two independent gaps, both of which had been left open because the work depended
on reference data that now ships.

- **`EdibleYieldCalculator`** (`Sources/AlmanacCore/Nutrition/NutritionEdibleYield.swift`)
  is the port of the source branch's `edibleGrams`, which the 2026-09-15 pass
  skipped because it needed CoFID's per-reference-food edible proportions (the
  2,887 rows imported 2026-09-25).
- **The result is a four-way split, not a `Double?`** — `.known` / `.notAnalysed`
  / `.unstated` / `.unusable` — because the data forces it. CoFID states a
  proportion for 2,887 of 8,354 foods, so the common case is *nobody stated
  one*; an optional would put that next to a real "not analysed" and invite both
  wrong defaults. `factor?.value ?? 1.0` invents "nothing is discarded" for ~65%
  of the catalogue; `?? gross` reports a gross mass as an edible one. Both return
  a plausible number for a food the data says nothing about, which is the same
  rule `NutritionTotals.incompleteNutrients` already follows one step later.
- **Out-of-range is refused, not clamped.** A proportion outside `(0, 1]` is
  `.unusable`, kept separate from `.unstated` because the data *claimed*
  something and the fault is the bundle's. A bad input mass (NaN, infinite,
  non-positive) throws `NutritionError` instead, because that is the caller's
  mistake, not a gap in the data. Verified empirically along the way: SQLite
  stores `Inf` as REAL but converts `NaN` to NULL, so a NaN proportion is
  indistinguishable from "not analysed" at the storage layer — the test list
  uses `[1.5, 0.0, -0.2, .infinity]`.
- **A dish's own `nutrition_dish.edible_proportion` wins** over the bundle's
  `nutrition_food_factor` row for the same food: it is the figure a person
  decided, and `NutritionDishEditor` is the only writer of `nutrition_dish`.
  `EdibleYieldCalculator` is a `struct` taking `Database` and builds its own
  `NutritionCatalog`/`NutritionDishEditor`, because both collaborators' `db` is
  `private`.
- **`grams(fromVolumeMillilitres:for:)` applies `specific_gravity`,** and is
  documented as the *only* volume case that reaches it: a household measure is
  already converted to grams by `nutrition_portion.gram_weight` via
  `NutritionCatalog.grams(of:amount:unit:modifier:)`, so mL typed by a person is
  the sole remaining case.
- **No production caller, stated rather than glossed.** Nothing in the device
  schema has a slot for an as-purchased mass — `nutrition_log.grams` is the mass
  the food was eaten at, and no screen asks anyone to say "this is raw". The
  missing piece is the column, not the calculation; flagged in
  `docs/features/nutrition.md` §10 rather than left for someone to discover.
- **`NutritionSummary` had no coverage at all** — `DayEnergyTests` builds
  `NutritionTotals` by hand, so the arithmetic that produces them was untested.
  `NutritionSummaryTests` (14 tests) runs the real read against a real catalogue
  and pins the four ways a total declines to be complete, each a field the UI
  must be able to show: an unstated amount is named not zeroed, an unknown food
  is named by ref, a `not_analysed` nutrient marks the day incomplete, and a
  nutrient only some meals report is absent rather than smaller. Also pinned: a
  nutrient reported on two bases is dropped rather than added, an energy figure
  names the routes it came from (`energyBases`), and a soft delete removes a meal
  rather than zeroing it.
- **The logical-day test caught its own premise, not the code's.** It first
  asserted that `2026-09-16T21:30Z` belongs to the 17th in Riyadh. It does not:
  Riyadh is UTC+3 and a day opens at 04:00 local, so the 17th runs
  `01:00Z → 01:00Z` and that instant is 00:30 local — before the boundary, so day
  16. Rewritten to be genuinely two-sided: `2026-09-17T00:30Z` → day 16 and
  `2026-09-18T00:30Z` → day 17, each of which a naive `yyyy-MM-dd` range files
  under the *opposite* day, asserted on both totals and on which food landed
  where.
- **Verified:** `swift test` — 361 XCTest (1 skip) and 453 Swift Testing, 0
  failures. No UI surface changed, so no simulator build was needed for this
  item.

## 2026-09-27 — One rule weight, and the primitive that owns it

Closes the finding `1435669` recorded against `AlmanacPalette.divider` as a known
inconsistency rather than fixing. `docs/ui/measure.sh` reported rules at **0.33pt, 0.67pt
and 1.00pt on the same screen**, in both appearances.

- **The three weights had three unrelated causes**, which is why it survived review —
  each was individually defensible and only the screen they shared was wrong:
  `Divider().overlay(divider)` drew the *system's* idea of a hairline (0.33pt, 14 sites);
  `AlmanacCard`'s 1pt stroke was *centred on the shape's edge*, so half the rule fell
  outside and antialiased across two device-pixel rows (0.67pt, every card in the app);
  and `Rectangle().fill(divider).frame(height: 1)` is 1pt by construction (3 sites).
- **`AlmanacRule`** is now the only thing that draws a rule, at
  `AlmanacMetrics.ruleWeight`. All 19 hand-drawn sites are gone. `Divider()`'s weight is
  a system implementation detail that has changed across OS releases, so a structural
  device whose weight is not in the token file is not one the design system controls.
- **1pt, not a true device-pixel hairline.** 1/3pt is one device pixel at 3x but half of
  one at 2x, so the app's structural device would change weight with the display it
  shipped on. 1pt is also the weight all three existing intentions already asked for.
- **The card border is inset by half its width** so the whole 1pt lands inside the shape
  rather than straddling it. Visually a half-pixel; it is the difference between a border
  that measures 1pt and one that measures 0.67pt. `AlmanacSecondaryButtonStyle` had the
  same stroke and is fixed the same way.
- **`ExerciseProgressView`'s empty state was a hand-rolled `AlmanacCard`** — same padding,
  background, clip and border, written out a second time with the un-inset stroke. It is
  an `AlmanacCard` now.
- **Vertical rules included.** `TrendsView`'s two summary-cell dividers had the same
  defect, so `AlmanacRule` takes an `axis`. **Left alone: `TrendsView`'s `AxisGridLine`** —
  a chart gridline belongs to Swift Charts, scales with the plot, and is not a structural
  rule.
- The `62` indent on metric-list rules is now `AlmanacRule.metricTextInset`, named and
  documented, rather than a literal a caller had to know the cost of.
- **Verified:** the Debug simulator build succeeds; **21/21 UI tests pass**; and
  `measure.sh --capture` reports **one weight, 1.00pt, and "no findings"** on all three
  captures (light, dark, largest Dynamic Type) — the check that was failing is the
  evidence the fix landed. `swift test` could not be run to completion: an unrelated
  parallel session was writing `NutritionEdibleYield.swift` and `EdibleYieldTests.swift`
  into this tree during the build (`input file … was modified during the build`). This
  change touches no file under `Sources/` or `Tests/`.

## 2026-09-27 — Navigation decisions closed; no code changed

The tab-bar roster and the quick-log button's default target had been carried as
an open decision out of the UI Design Reference v1.0 (§5, §11). Both are now
closed. **No source changed in this pass** — the shell was already built in
`1c9a003` and refined in `837e21f` / `4ca270c`; what was missing was the record.

- **Roster: Today, Trends, Modules** (`AlmanacApp.swift:4-8`), the Design
  Reference's own two placeholder tabs plus the module anchor. The rule that
  picks it: **a tab slot is earned by daily-use frequency, not build state and
  not domain depth.** Laboratory — the deepest, most differentiated module — is
  off the bar because it is used per blood draw. Hydration is off it because the
  quick-log action already owns that verb.
- **Modules stays a tab, not a side drawer.** The Design Reference specified a
  drawer; the shell shipped a tab. `ModulesView` is already an app-owned
  `NavigationStack` index, so the drawer's content is in place and only the
  gesture is missing. A drawer would add a full-screen gesture to arbitrate
  against every scroll view in a shell already reworked once for exactly that
  class of bug (`AlmanacApp.swift:80-83`).
- **The quick-log button has no single default target.** It opens the
  `QuickLogView` console: water is the one-tap path (250 / 500 / 750 mL inline),
  Food, Training and Body open focused sheets. Declining to name water as *the*
  target costs water nothing, and a single-target button would push food — a
  three-times-a-day action — to two taps.
- **Supersedes spec §2 D-3** ("5-tab bar: Home · Log · Train · Insights ·
  Settings"), a pre-spec owner decision. D-4 ("Log tab scope: all input modules")
  is partially honoured — the console offers four of them; the rest are in
  Modules. Both recorded, not silently dropped.
- **The build-state table in the decision reference was stale** and is corrected
  in the record: Nutrition, Trends, Training and weight were all listed as
  unbuilt, and all four are built. The sequencing question that table supported
  dissolved with it.

Full reasoning, including what was deliberately not built and why, is in
`docs/features/owner-decisions-2026-09-26.md` §13-15.

## 2026-09-26 — Technical Spec committed to the repository; OI-4 closed

The spec was not lost, but it was not **in** the repository either: it was kept
outside it, at a path recorded as `../almanac-tech-spec-v1.0.md`. That
reference had two faults — a separator typo (`v1.0` for `v1_0`) and a location
that did not exist — so every check for it failed and the file was reported
absent. Both documents are now committed under `docs/`:

- `docs/almanac-tech-spec-v1_0.md` — the 96 KB, 2,300-line original of
  2026-08-05, authoritative per `docs/architecture/spec-reconciliation.md` §1.
- `docs/almanac-technical-spec-v1_0.md` — the 31 KB reconstruction of
  2026-09-15, kept for the record; it does not supersede the original.

Both were copied byte-for-byte from the owner's files and verified by SHA-256.
`Migration014`'s header and `spec-reconciliation.md` now point at the in-repo
paths.

**This closes OI-4** on the body-measurements module. §6.1 and Appendix C list
seventeen HealthKit types and none is `waistCircumference`; the body types
present are `bodyMass`, `bodyFatPercentage` and `leanBodyMass`, all
bi-directional. Waist is unmodelled, not deferred, so the spec needs a
`waistCircumference` row and the circumference build already exceeds it. Three
further divergences were found and recorded in
`docs/features/body-measurements-implementation.md`: no `body_measurement`
table exists in either spec, §6.1's contextual-permission rule is not how this
app asks, and the spec's generic `custom_measurement_log` is not the shape
circumference needs. §7.1 was checked and matches — 04:00 logical day, stored
on insert, never re-timestamped.

## 2026-09-25 — Editorial design foundation and shell

The first vertical slice of the approved UI Design Reference v1.0 is live in
Debug:

- `Native/Almanac/DesignSystem.swift` centralizes the canvas/surface/text/accent
  tokens, Dynamic Type roles, status tones, card/button primitives and the
  appearance override. Fraunces and Almarai ship under the SIL Open Font
  License with their licence files; Neue Montreal is intentionally not
  redistributed and falls back to the system face until licensed files are
  supplied.
- The root shell is now Today, Trends, an always-available Quick Log action and
  Modules. Modules owns the full module index; the three former domain tabs are
  reachable there and use embedded navigation stacks rather than nesting a
  second stack inside Modules. The bar is laid out in flow rather than attached
  with `safeAreaInset`: a navigation stack swallowed that inset, so every scroll
  view kept the full screen height and the last row of a long list — Settings —
  stayed pinned behind the bar with no way to scroll it clear. The quick-log
  action is the bar's one memorable element and sits on the exact centreline: a
  fixed-width spacer holds the middle while Today and Trends share the left half
  and Modules takes the right, instead of four equal columns that pushed the
  action a quarter of the way off-centre.
- A design-token pass replaced the warm-cream canvas and electric-blue accent
  with values chosen for the product rather than for a template: a true-neutral
  page, one step of panel surface, hairline rules as the structural device, and
  a desaturated ink-blue accent that marks something Almanac measured. Fraunces
  is now used only for the screen title and the readiness number — at 22pt and
  below its high-contrast strokes are the weakest part of the cut, so headings
  inside content are set in the sans. Panels are ruled areas of the page rather
  than uniformly filled cards, and only the object a screen is about (the
  readiness card on Today) gets the filled surface. Tracked-out all-caps
  eyebrows, middle-dot meta strings and the "Could not complete the action"
  error title are gone; the alert title is now the specific failure the store
  raised.
- Today is a scrolling editorial ledger: readiness headline, explicit waiting
  state, recommendation, check-in, daily signals, input provenance and the
  Activity Rings rhythm calendar. The calendar keeps the existing model and
  editor seam, adds non-color states/VoiceOver labels, and switches to a list
  layout at accessibility text sizes.
- Trends reads bounded, chronological readiness records through a new core
  store seam and renders a Swift Charts line with scrub selection, summary
  statistics and an honest empty state. Correlations are not implied.
- Quick Log provides one-tap water presets plus focused food, training and body
  entry sheets; the existing domain forms accept an optional completion hook so
  the sheet remains usable for a second entry. The body metric catalogue is
  shared with the Measurements editor so the two write paths cannot diverge.
- The foundation is intentionally applied to the shell, Today, Trends, Quick Log
  and Modules index first. Training, Hydration, Nutrition, Fasting, Prayer,
  Laboratory, Profile, Measurements and Settings remain native module screens
  until a later styling pass; this is a recorded scope boundary, not an
  assumption that they already share the new visual language.
- The named motion budget for this slice is: readiness-score reveal, quick-log
  save confirmation, hydration/nutrition goal crossing, and golden-day/streak
  milestones. The first two are implemented; goal crossing and milestone
  animation remain deliberately reserved rather than adding generic motion.
- Verification: `swift test` passes 421 Swift Testing tests, the Debug
  simulator build succeeds, and all 12 `AttributionsUITests` pass on the
  iPhone 16e simulator, including one that scrolls Modules to its end and
  asserts the last row clears the bar. Large Dynamic Type was checked
  separately; the calendar and readiness card reflow instead of using a
  fixed-width score layout.

Outstanding product/design decisions remain: licensed Neue Montreal files,
custom icon artwork, and final on-device status colors. The quick-log default
action and the Modules-as-drawer question are **closed** — see
`docs/features/owner-decisions-2026-09-26.md` §13-15, recorded 2026-09-27.
Arabic strings and RTL layout are not yet localized; the
Almarai registration is in place for that later pass. The first-slice privacy
and empty-state copy is provisional pending the tone decision recorded in the
reference.

## 2026-09-25 — More navigation and Today tracking calendar

The app now owns its navigation instead of relying on iOS to overflow the sixth
root tab.

- The root `TabView` has exactly five destinations: Today, Training, Hydration,
  Nutrition and More. More is an app-owned `NavigationStack` with Laboratory,
  Profile, Measurements, Prayer, Fasting and Settings links. Existing Laboratory
  and Settings screens were made embeddable so More does not create nested
  navigation stacks.
- `ProfileView` edits the existing `ProfileStore` fields and refreshes the Today
  greeting after save. `MeasurementsView` reuses the body-composition and custom
  measurement stores, shows recent values, and accepts manual body/custom adds.
- `PrayerView` is reachable from More. `PrayerModel` reuses the core
  `PrayerTimeEngine`, ensures a rolling cache on launch/foreground, resumes
  authorized location updates, recalculates after a location/method change, and
  pauses location updates in the background.
- `FastingView` is reachable from More. `FastingModel` runs the existing
  `ReligiousFastingService.ensureDay` orchestration after prayer-cache refresh,
  shows the day's religious session/window state, and can be refreshed manually.
- `TrackingCalendarModel` provides a native graphical date picker on Today. A
  selected calendar date is converted to Almanac's explicit logical-day label
  (04:00 boundary), then `TrackingTimeline` merges the module-provided laboratory,
  nutrition and hydration providers with the specialised training, measurement,
  mood, soreness, sleep and vitals stores into one ordered, value-preserving
  read-only history. Viewing history never writes historical readiness data.
- HealthKit body-composition and vitals bridges now derive logical days through
  the same DST-safe `TimeModel` as sleep/workouts. Migration 037 stores a
  timezone identifier for new samples; identified rows are re-bucketed on app
  configuration; legacy offset-only rows are repaired only when their stored
  offset still matches the sample's current zone, otherwise they wait for a
  safe re-sync. Migration 038 carries the same zone context for custom
  measurement timestamps. A 03:30 sample on a fallback transition remains in
  the previous Almanac day.

## 2026-09-25 — BRD v1.6 Activity Rings Calendar

The Today tracking surface now implements the v1.6 §6.16 product surface rather
than the superseded free-date picker:

- `ActivityRingCalendar` is a derived, local-first month reader. It uses the
  existing hydration settings/logs, live workout sessions, and nutrition logs;
  it does not persist a second ring-state cache.
- Hydration and training are binary rings. The month query uses `TimeModel` and
  the 04:00 logical-day boundary, including month-end and DST-safe bounds.
  Civil calendar dates are rendered as calendar dates, while records are
  assigned to their logical day.
- A logged nutrition day reports `dietProfileRequired`; the ring does not invent
  hit/off/mess thresholds before the separate Diet Profile spec exists. A day
  with no nutrition log renders no nutrition ring. Golden completion requires a
  Nutrition `hit`, so the current dependency cannot produce a false golden day.
  "Logged" is read from the same rows as the day's own energy total, food *and*
  drinks that carry calories: a drinks-only day is a nutrition day. It is
  deliberately not the same as "any drink logged" — water is 0 kcal, is already
  reported by the hydration ring, and would otherwise put "nutrition logged" on
  a day that has none.
- Digestion has a persisted Settings toggle. Its visual indicator is distinct and
  explicitly unavailable because the daily fill rule is intentionally undefined.
- The current explicit hydration goal is used for the displayed month until the
  separate §6.10 historical target-snapshot work exists; no retroactive target
  history is invented here.
- Today now has previous/next month controls, a selectable month grid, a
  separate today halo, non-color ring states plus VoiceOver labels, day detail,
  and a correction surface for hydration, nutrition, and training logs. The
  correction surface recalculates the rings through the owning stores.
- Migration 039 adds the singleton Activity Rings display preference. Core
  tests cover the public month seam; UI tests cover the grid, navigation,
  day-detail/editor path, and the Settings toggle.
- Final verification: 332 XCTest tests (1 skipped), 420 Swift Testing tests,
  simulator build, and all 10 UI tests pass.

## 2026-09-25 — Fasting edit reconciliation

- `FastingAwareNutritionLog.update` now revises the stored meal and reruns the
  fasting decision against the edited food, amount and occurrence time.
- Removing a meal's calories restores an affected normally-ended, shortened or
  invalidated fast; moving a shortened or invalidated meal later/into the fast
  re-applies the correct end or invalidation. The existing active/recent-session
  scope is explicit.
- Edit-path regression tests cover timestamp, amount, restoration, invalidation,
  extension, unknown-time and metadata-only cases.

## 2026-09-25 — Atomic bundle document restore

- Bundle documents are staged before touching the live document root, then
  committed with rollback protection. A failed write now leaves both the
  document tree and live database unchanged.

## 2026-09-25 — Circular wake-time averaging

- `NotificationTriggerAssembler` now uses a circular mean for the seven-day
  fallback wake time, so observations straddling midnight average to the
  correct time-of-day. Exactly opposed observations return no prediction rather
  than an arbitrary midpoint.
- Added ordinary, across-midnight and undefined-midpoint regression tests.

## 2026-09-25 — Production nutrition reference bundle ships

The generator, cross-language importer and Nutrition UI already existed, but the
only generated database lived outside the repository and no app launch path
called the importer. A fresh install therefore had an empty food catalogue.

- Rebuilt from the exact official USDA 2026-04-30, CIQUAL 2025, CoFID 2021 and
  AFCD Release 3 inputs. The resulting 8.5 MB SQLite resource contains **8,354
  foods and 49,036 values**; pipeline QA reports zero fidelity, token, licence
  or portion-fidelity problems.
- The real `.sqlite` file is committed at
  `Sources/AlmanacCore/Nutrition/Resources/almanac.sqlite` through one targeted
  `.gitignore` exception. `Package.swift` copies it into AlmanacCore's resource
  bundle, so the app and tests resolve the same artefact.
- `AttributionCatalog` now guards all four shipped nutrition datasets as well as
  the exercise sources. USDA, CIQUAL, CoFID and AFCD each carry publisher,
  source-provided notice, source and licence links; the three transformed
  datasets state what the normalization changed.
- `NutritionReferenceBundle.installIfNeeded(into:)` imports on first launch and
  after a bundle SHA change, while returning without mutation for an unchanged
  bundle. `NutritionModel.configure()` starts the first install on a utility
  task using a second SQLite connection. WAL lets the rest of the app remain
  usable while the long reference write transaction runs. An existing catalogue
  remains searchable while its SHA is checked; a first install shows preparation
  progress, and a failure offers retry without discarding a valid old catalogue.
- The public seam test installs the real resource into a migrated in-memory
  database, searches the resulting catalogue and proves a second install is a
  no-op. The existing fixture and real-bundle tests continue to cover importer
  transactions, licence guards, portions and user-dish preservation.
- Fresh-install simulator verification: the Today dashboard was already visible
  4.26 seconds after launch while the background import continued, then finished
  at 34.32 seconds with 8,354 foods, 49,036 values, 123 household measures,
  2,941 food factors and one import audit row. A second launch left the audit
  count at one.
- Final checks: pipeline QA passed; Python 3.14 real-lake integration passed 102
  tests (1 opt-in skip); the full Swift run passed 325 XCTest tests (1 skip) and
  419 Swift Testing tests; the Debug simulator build and all nine UI tests pass,
  including the new More destinations, Today tracking calendar, Prayer, and Fasting screen coverage.

Still not done: owner-supplied Saudi/Gulf dish data, and the derived
`edibleGrams`/specific-gravity calculation recorded as to-do #17.

## 2026-09-24 — Exercise graphics + Attributions page

Implements the two requirements in `docs/exercise-sources.md` and
`docs/attribution-requirement.md` (both added to this repo in this pass).

- **`WorkoutGuideSeed`** — the catalogue is now all 302 `bryllim/workout-guide`
  exercises (Bryl Lim, CC BY-SA 4.0), each bundled with the 512×512 PNG drawn
  for it (~9.7 MB, one per exercise, not all 906 frames). The exercise list,
  licence, author and per-frame upstream attribution come from workout-guide's
  own `manifest.json`, copied into the resource bundle rather than retyped.
  `prescriptionType` is a mechanical mapping from the source's own
  `exerciseType`/`isStretch` fields, not 302 hand-assigned rows.
- **The rule is enforced, not asserted.** `ExerciseGraphicAudit` fails the
  build (and the app's own launch) if any shipped exercise lacks a graphic that
  is really in the bundle. `AttributionAudit` does the same for a bundled
  source with no Attributions entry. Both also run in `LaboratoryModel.open()`.
- **`Attributions` page** — `Native/Almanac/AttributionsView.swift`, under
  Settings → About. Compiled-in entries plus a per-author list read from the
  local catalogue, so it works offline. Every CC BY-SA entry carries title,
  author, source link and licence link; the Everkinetic entry is marked
  modified with the derivation described, as CC BY-SA requires.
- **Migrations 034/035** — `exerciseCatalog.licenseAuthor` and
  `.graphicPath`. **035 also soft-deletes the old wger rows**: those 21
  exercises have no compliant graphic, so leaving them live would break the
  rule the app enforces on itself and an upgraded app would refuse to open.
  Soft delete, not erase — bouts logged against them still resolve.

**Why the wger seed was removed rather than given borrowed graphics:** measured
against all four sources, "Pause Bench", "Thruster" and "Glute-Ham Raise" have
no clean-licensed illustration anywhere (only free-exercise-db, whose photo
provenance is unverified), and others only match the wrong movement ("Wall
Squat" → "Squat"). A wrong demonstration is worse than none. Table in
`docs/exercise-sources.md`.

**Also fixed (found while verifying):** `AppGroupDatabase.legacyFileURL()` —
introduced with the widget/App-Group work in `2108af0` — returned a path inside
an `Application Support/Almanac` directory it never created, so a **fresh
install with no App Group container could not open its database at all**
("SQLite error 14"). Caught by reinstalling from scratch rather than trusting a
relaunch. One `createDirectory` call restores the behaviour the pre-widget code
had.

**Verified (iMac, this session):** `swift test` — XCTest 292 (1 opt-in skip),
Swift Testing 394, 0 failures. Debug simulator build of the shared `Almanac`
scheme succeeds. Fresh simulator install: app launches, database created,
migrations 34+35 recorded, 302 live catalogue rows, **0 without a graphic**,
all 302 graphics present and non-empty in the installed bundle.

**Not verified:** nothing outstanding for this feature — see the UI test
target below, which closes the gap this entry previously carried.

### 2026-09-24 addendum — `AlmanacUITests` target

The gap above ("not driven interactively") is now closed by a UI test target.

- **`Native/AlmanacUITests/AttributionsUITests.swift`** — 3 XCTest UI tests on
  a real simulator: the Attributions page credits every bundled source with
  title, author, source link and licence link; a derived image is marked
  modified *and* says what changed; the per-exercise author list is present;
  and every visible row of the exercise picker draws a demonstration graphic.
- Wired into `project.pbxproj` (target `AB00000000000000000008`,
  `TEST_TARGET_NAME = Almanac`) and the shared `Almanac` scheme's `TestAction`.
  Run with:

  ```sh
  xcodebuild test -project Native/Almanac.xcodeproj -scheme Almanac \
    -configuration Debug -sdk iphonesimulator \
    -destination 'platform=iOS Simulator,id=<simulator-udid>' ONLY_ACTIVE_ARCH=YES
  ```

- Historical note: when this target had six roots, iOS collapsed the sixth tab
  into **More** and presented the overflow as a table. The app now owns a
  five-tab shell and an app-owned More page; the UI helper covers both shapes.


## 2026-09-24 — HealthKit non-water domains: sleep, vitals, body composition

`docs/next-slice-brief.md` §4 recorded this slice as **blocked** on the spec's
§6/Appendix C HealthKit permission map, which is not on this machine. The block
turned out to be unnecessary: the map was already encoded in the codebase —
`HealthDomain` names all eleven domains, the three bridges each declare the
metric and unit their samples land under, and `SleepStage` is defined in terms
of `HKCategoryValueSleepAnalysis`. Only the `HealthDomain` → HealthKit
identifier mapping in the iOS adapter was missing, and that is a 1:1 reading of
names the core already fixed.

**What was actually broken:** `HealthKitProvider` returned an empty change set
for every domain except `.water`, and nothing in `Native/` ever called
`VitalsRecordHealthBridge`, `BodyCompositionMeasurementHealthBridge` or
`SleepClassifier`. Three bridges, fully built and tested, feeding nothing.

### New

- **`Sources/AlmanacCore/Sleep/SleepEpisodeHealthBridge.swift`** — the one
  domain with no writer. Sleep was the only `HealthDomain` whose samples could
  not reach a table: `SleepClassifier` and `SleepEpisodeStore` existed with
  nothing feeding them. Composes `HealthSampleStore` (a previous bridge
  re-implemented that persistence and was deleted — Migration021) and
  re-classifies each touched day through §8.1–§8.3.

  Two non-obvious things it had to get right, both found by tests:
  - An episode is keyed by the day it **wakes**, and with a 04:00 boundary a
    sample's own logical day is only a hint about where its episode ends. Each
    touched day is therefore widened by the day after it: withdrawing the
    23:00–03:00 stage of a night leaves the remaining stages ending at 07:00, on
    a day the withdrawn sample never mentioned.
  - An episode's identity is its first sample's UUID, so withdrawing that one
    sample re-identifies an unchanged night. The upsert cannot see that (the new
    identity is a different key), and the dashboard sums every episode on the
    day, so superseded rows are retired explicitly. `sleep_episode` has no
    `deletedAt` column, so this is a hard delete, scoped to rows that have a
    `healthKitUUID` and only on a day that was just reclassified — manual
    wake-time entries are never touched.

- **`Sources/AlmanacCore/Health/HealthSummaryStore.swift`** — the display
  surface `next-slice-brief` §4 flagged as the genuinely new design work.
  Reads the three tables the bridges write as one list. The three do not agree
  on soft deletion (`body_composition_measurement.deletedAt`,
  `vitals_record` has no such column, `sleep_episode` is keyed by source), so
  each spec carries its own scope predicate.

- **`Native/Almanac/HealthModel.swift` / `HealthView.swift`** — the sync driver
  and Settings → Health data. It was placed in Settings rather than as a
  seventh tab; the current app-owned More page now carries that navigation.

### Two mappings that are not the obvious identifier

- `.heartRate` reads **`restingHeartRate`**, not raw heart rate.
  `VitalsRecordHealthBridge` files it under the `rhr` metric and
  `ReadinessModel` reads it as resting heart rate averaged over 28 days as the
  readiness baseline. Feeding it all-day instantaneous readings would report
  "120 bpm" after a run and make every readiness score wrong — worse than
  reporting none. The cost: a user with no Apple Watch sees no resting heart
  rate, which is the honest answer rather than a fabricated one.
- `.restingEnergy` reads **`basalEnergyBurned`**. HealthKit has no
  `restingEnergyBurned`; basal energy and resting metabolic rate are close but
  not the same measurement.

`HKCategoryValueSleepAnalysis.asleepUnspecified` maps to `.asleepCore` — sleep
of unknown depth, and core is the stage always present in a night, so it cannot
distort the deep/REM weighting. A stage value outside the known set is dropped,
not guessed.

### Not done, deliberately

- **HealthKit workouts.** Matching a workout to a logged bout needs a
  duplicate/merge policy — a real decision. `WorkoutHealthKitMatcher` stays
  built and unwired. `HealthDomain.workouts` is excluded from
  `HealthKitProvider.readableDomains`.
- **Water is still `HydrationModel`'s.** It is the only write-back domain;
  syncing it from two places would race on the same anchor.

### Verification

- `swift test`: XCTest 302 (1 opt-in skip) + Swift Testing 394, 0 failures.
  10 new core tests across `SleepEpisodeHealthBridgeTests` and
  `HealthSummaryStoreTests`. The summary tests drive the **real** bridges
  through `HealthSyncService` and read the summary back, so a screen wired to
  the wrong table or metric fails rather than showing nothing.
- Simulator build succeeds; 4/4 UI tests pass, including a new one asserting
  the Health screen is reachable and never renders a blank list.
- Fresh install: 35 migrations, 302 exercises, 0 health rows — correct, since
  the simulator has no Health app and no authorisation.

**Not verified:** real sample ingestion. The simulator cannot authorise
HealthKit, so no actual sleep or vitals sample has been synced end to end. The
plumbing is covered by tests over `FakeHealthProvider`; a device is required to
confirm HealthKit returns what the mapping expects — in particular whether
`restingHeartRate` is populated for the user, which decides whether the Today
dashboard has a resting heart rate at all.


## 2026-09-25 — HealthKit workouts: the last unwired domain

Closes the whole of `docs/features/training.md` §6 step 1 — the item deferred
from the 2026-09-24 slice. Every `HealthDomain` now has a mapping in
`HealthKitProvider` and a writer in core.

**Decided with the user:** an unmatched workout becomes its own session (so watch
workouts count with no manual logging), and two records are "the same workout"
at 60% overlap.

### One correction worth reading

I described that second rule to the user as *"60% of the shorter window"*, and
that description was **wrong**. A 45-minute run inside an 8-hour session shares
100% of the shorter window, so that rule does the exact thing it was meant to
prevent — it absorbs the run into the day's session. The metric that actually
separates the cases is overlap over the **union** of both windows: the same pair
scores ~9% there, while two near-identical windows still score ~98%. Shipped as
60%-of-union, and the correction was flagged before implementing rather than
after.

`WorkoutHealthKitMatcher` also had a latent bug the new tests exposed: its
tiebreak was `max(by: overlap)` with no further key, so two equally-overlapping
sessions resolved by **input order** — a workout could move between sessions on
alternate syncs. It now breaks ties on a total order (confidence, then
duration, then id).

### New

- **`Sources/AlmanacCore/Training/WorkoutSessionHealthBridge.swift`** — one
  `HKWorkout` maps to exactly one session. No confident match → a new session
  with no bouts; a match → the user's session is *claimed* and enriched, never
  duplicated. A withdrawn workout soft-deletes a session the bridge created but
  only *releases the claim* on one the user logged, because that record is
  theirs and a source withdrawing its own sample is not permission to erase
  something Almanac never owned.
- **`Migration036_WorkoutSessionSource`** — `source` + `healthKitUUID` on
  `workoutSession`, with a partial unique index. The two columns deliberately
  mean different things: `source` records who *created* the row, `healthKitUUID`
  only that a workout is linked to it. Conflating them is what made the first
  draft of the withdrawal path delete users' own logs.
- **`WorkoutActivity`** — turns an activity identifier into a label, with a
  camel-case fallback. Deliberately **not** the ~80-row decision table §6 step
  1(c) anticipated: `workoutSession.sessionType` is free text with no semantic
  consumer, so the table would mostly re-spell what the fallback produces. The
  doc records when to promote it to a closed enum.

### Two pre-existing bugs that auto-logging would have made visible

- **`TrainingModel.logBout`** attached a manually logged bout to
  `sessions(date:).first`. Once a watch workout created a session, that would
  have become the target and the user's own sets/reps would report as the
  watch workout's detail. It now prefers a session with no `healthKitUUID`.
- **`WorkloadComputer`** summed only bouts, so a session-only workout
  contributed *no* training load — which would have made Q1's "training load
  counts watch workouts" true of the database and invisible on the Training tab.
  `summary(for:bouts:)` now adds the duration of sessions that have no bouts,
  skipping any that do, or the same workout would count twice.

### `HealthSample.activity`

The one platform-neutral type every sync passes through gained a single optional
`activity` field, carrying an opaque identifier. Not an enum: an enum there could
only mirror Apple's ~80 values and would rot each iOS release. The identifier
crosses the boundary and the decision about it stays in testable core.

`HealthKitProvider` derives the identifier from `String(describing:)` rather than
`rawValue`, which is an `NSUInteger` index in this SDK. Safe because the
identifier only ever becomes a *display label* — a workout is identified by its
UUID — so a change in reflection could at worst alter a label, never a link.

### Verification

- `swift test`: XCTest 313 (1 opt-in skip) + Swift Testing 402, 0 failures.
  19 new tests: 8 bridge, 4 matcher, 4 workload, 2 summary, 1 migration fixture.
- Simulator build clean; 4/4 UI tests pass.
- Fresh install: 36 migrations, both new columns present, 302 exercises, 0
  sessions and 0 anchors — correct, since the simulator cannot authorise
  HealthKit.

**Not verified:** real sample ingestion, for the same reason as the 2026-09-24
entry. A device is required, and the specific things to watch there are whether
HealthKit returns resting heart rate for the user, and what activity identifiers
its SDK actually reflects.


## 2026-09-23 — Slice 12 remainder: ZIP wrapper, HealthKit reconcile, migration fixtures, widgets (iMac)

## 2026-09-23 — Slice 12 remainder: ZIP wrapper, HealthKit reconcile, migration fixtures, widgets (iMac)

Finishes the Slice 12 work the earlier entry scoped as deferred: the actual
ZIP container, restore-time de-duplication, migration fixtures, and the
iOS-only widgets/App Intents.

- **`Sources/AlmanacCore/Backup/BackupZipper.swift`** — the ZIP wrapper the
  2026-09-19 entry explicitly out-scoped. Hand-rolled pure-Swift ZIP codec
  (STORE entries, CRC-32, local offset 0), because `FileManager.zipItem`/
  `unzipItem` and the `Archive` framework do not exist in this SDK and iOS
  cannot shell out to `/usr/bin/zip`. Envelope semantics: exactly one
  `.almanac-backup` entry; foreign DEFLATE entries are refused
  (`notABackupFile`), not decoded; path traversal is guarded; CRC validated
  on read. `BackupView` export shares a `.zip` twin; import accepts both
  `.zip` and raw `.almanac-backup`. Verified against `/usr/bin/unzip`
  interop and CRC-corruption rejection (4 tests).
- **`HydrationStore.reconcileAfterRestore()`** — restore-time HealthKit
  de-dup, wired into `BackupBundle.restoreBundle` right after the restored
  database is swapped in. Collapses only provable overlap: a
  `healthkit`-sourced hydration row whose `external_id` equals a **live**
  manual row's `healthkit_external_id`; the manual row wins and the HealthKit
  row is soft-deleted (matching the table's sticky-delete semantics so a
  re-sync of the same anchor range cannot resurrect it). Timestamp-window
  matching across *different* sources stays deliberately unresolved — the
  "keep both, or confirm?" question remains a product decision, recorded as
  such in the method's doc comment. 4 tests.
- **Migration fixtures** (`MigrationFixtureTests.swift`) — build a real
  database through the first N migrations
  (`AlmanacMigrations.all.filter { $0.version <= n }`), seed, upgrade to head
  (now 34), verify data + foreign keys. Covers v010 → head, v015 → head (the
  export/re-import path), and the v012 refusal. `migrate` exposing only
  newly-applied versions is the assertion seam.
- **Widgets + App Intents** (`Native/AlmanacWidgets/`) — `WaterWidget`
  (today's total + goal from the shared `HydrationStore`, one-tap +250 ml via
  `LogWaterIntent`) and `FastingWidget` (active session + start/end via
  `StartFastIntent`/`EndFastIntent`). The database moved to App Group
  `group.com.almanac.personal` so the widget extension and the app open the
  *same* SQLite file (`AppGroupDatabase`, compiled into both targets; falls
  back to Application Support when the group container is unavailable, e.g.
  unsigned builds). New `AlmanacWidgets.appex` target embedded into the app,
  with its own entitlements file and the widget Info.plist's
  `NSExtensionPointIdentifier`.
- **Verified on this iMac:** full `swift test` — Swift Testing 386/386 in 61
  suites, plus 37 XCTest suites including `BackupZipperTests`,
  `MigrationFixtureTests`, `RestoreHealthReconcileTests`. Debug simulator
  build of the shared `Almanac` scheme succeeds; the app launches with the
  `.appex` embedded; with entitlements signed in, `almanac.sqlite` is created
  inside the `group.com.almanac.personal` container (verified via
  `simctl get_app_container groups`) and no Application Support copy exists.
  The HealthKit entitlement under ad-hoc `-` signing is refused by SpringBoard
  on install (expected; a provisioning profile resolves it).

Also landed in this working tree from a parallel session (committed together,
tests green): Migration034, `Attribution.swift`/`ExerciseAuthorCredits` and
the Attribution views/UI wiring.

**Out of scope, unchanged:** HealthKit timestamp-window conflict policy (keep
both vs confirm — product question), Slices 8/9/10 (SFDA email, clinician
review, insights UI).

## 2026-09-23 — Slice 12: whole-app backup bundle + restore UI (iMac)

The 2026-09-19 pass built `BackupService.restore(from:)` (happy-path snapshot
restore). This pass builds the `.almanac-backup` container on top of it — the
restore/export half of Slice 12 that the handoff scoped as AI-delegatable once
`BackupService` existed:

- **`Sources/AlmanacCore/Backup/BackupBundle.swift`** — one self-contained
  `*.almanac-backup` file carrying the live database *and* every document
  file. The container is itself a SQLite database (`bundle_meta`,
  `bundle_db`, `bundle_files`), so the same open/query machinery works on
  bundle and app alike — no archive library.
  - `writeBundle(to:documentsRoot:note:)` — online-backup snapshot of the
    live DB (never a file copy, WAL-consistent), `wal_checkpoint(TRUNCATE)`
    so the payload is the whole database, every regular file under the
    document root keyed by its relative path (symlink-resolved on both
    sides before the prefix is stripped), then the container assembled in
    one transaction and finished in DELETE journal mode so no `-wal`/`-shm`
    sidecar survives next to a file about to be shared. Records to
    `backup_manifest` exactly like `snapshot(to:)`.
  - `readBundleInfo(at:)` — validates structure + the db digest without
    touching the live database; a schema mismatch is *reported* (an old
    backup can be listed) not thrown.
  - `restoreBundle(at:documentsRoot:)` — refuses a mismatched
    `schema_version` and a failed checksum before mutating anything; writes
    documents *before* the database (orphan files after a failed restore are
    harmless, metadata pointing at never-written documents is the bug this
    order prevents); database is swapped wholesale via the online backup
    API, replacing rather than merging. Files on disk that are not in the
    bundle are left alone, unreferenced rather than deleted. Document paths
    are escape-checked against the document root.
  - `listBundles(in:)` — keyed on the files themselves, not
    `backup_manifest` (that table lives inside the database a restore
    replaces); broken `.almanac-backup` files are skipped, newest first.
- **`BackupService`** — new error cases (`notABackupFile`,
  `incompatibleSchemaVersion`, `corruptBundle`, `missingPayload`,
  `cannotWriteDocument`, `cannotReadDirectory`) with user-facing
  descriptions; `db`/`clock`/`currentSchemaVersion` made internal for the
  extension.
- **`Native/Almanac/BackupView.swift`** — Settings → Data → Backup &
  restore: create a backup with one tap, ShareLink the latest, list backups
  on device (old-schema ones marked "restore not available"), confirm-and-
  restore (app restarts via `exit(0)` after restore because the in-memory
  connection no longer matches the replaced file). Wired in SettingsView
  behind `if let db = labModel.db`.
- **`Tests/AlmanacCoreTests/BackupBundleTests.swift`** — 7 tests: database+
  documents round trip, wholesale-replace + stray-files-left-alone, schema
  gate rejects before mutating, tampered payload rejected before mutating,
  corrupt/missing files rejected, manifest recording, list newest-first +
  skips broken.

**Verified on the iMac (this session):** full `swift test` — XCTest 281 (1
env-gated skip, 0 failures), Swift Testing 370/370 — plus a Debug simulator
build of the shared `Almanac` scheme (`generic/platform=iOS Simulator`,
`ONLY_ACTIVE_ARCH=YES`) **succeeds** with the new Settings section and
BackupView present.

**Deliberately out of scope, unchanged from the handoff / 2026-09-19 entry:**
BRD §6.18's ZIP container (the actual format is the SQLite snapshot; wrapping
it in ZIP is a separate later slice), transactional rollback *mid-apply*
(the schema/checksum gates make the meaningful failure modes happen before
any mutation, but a document-write failure code paths past some document
writes — flagged in the file header, not silently claimed), HealthKit
re-sync + sourceIdentifier/timestamp de-duplication (needs the §6.18
"reconcile separately" decision and HealthKit, both outside the Linux core),
migration fixtures (v010 → current; export-v015-restore-v016), widgets and
App Intents (iOS/Xcode + product scope questions, separate slices). The
BackupView UI compiled in the simulator but was not interactively driven
(share sheet, confirm dialog, post-restore restart).

## 2026-09-22 — first Apple-platform verification (this iMac)

On the machine itself (Intel iMac18,3, macOS 15.8 Sequoia; Xcode 26.3 /
17C529 is the ceiling — no macOS Tahoe is reachable from this hardware):

- **Native target compiles.** A Debug simulator build of the shared `Almanac`
  scheme (iPhone 17, iOS 26.3 simulator runtime) succeeds with
  `ONLY_ACTIVE_ARCH=YES`. Without it, the app target also builds an arm64
  simulator slice while the local package only produced an x86_64
  `AlmanacCore` module — “Unable to find module dependency: 'AlmanacCore'”.
- **App launches in the Simulator without crashing** during DB open and
  migration. `almanac.sqlite` is created under
  `Application Support/Almanac/` with 73 tables and the migrations recorded
  in `schema_migrations`, and **survives terminate/relaunch**.
- **HealthKit water path audited end-to-end by reading the code**, not just
  tests: `HealthSyncService` (rows + anchor commit atomically),
  `HydrationWriteback`'s pending queue (`healthkit_synced_at IS NULL`,
  row-by-row retry), sticky user soft-deletes in `HydrationStore.apply`,
  own-write echo filtering and anchor archiving in `HealthKitProvider` —
  all present and correctly wired to Settings.
- **One wiring gap found and fixed** (Native-only, uncommitted): the
  inbound/outbound sync ran only when Connect was tapped. `.log`/`.delete`
  on `HydrationModel` now run the same sync after every local change
  (`syncAfterChange`), and scene activation triggers `syncOnForeground`,
  so water logged in Health appears without re-tapping Connect. No
  `Sources/AlmanacCore` file was touched; Linux core tests were not
  re-run because nothing in the core changed.
- **Still outstanding:** interactive entry/navigation, keyboard, VoiceOver,
  device signing/deployment, and the cross-app Health-app round trip
  (items 10–11 in `Native/README.md`), which needs a human drive of the
  Simulator's Health app.

## 2026-09-22 — Lab import automation (M1 + M2)

The conflict-review machinery existed end-to-end (`upsertReport`
fingerprinting, `recordReportConflict`, `resolveReportConflict`,
`ReportConflictView`) but nothing produced proposals in a real run, so the
review screen was permanently empty. Two milestones (`docs/next-slice-brief.md`)
close that gap:

- **M1 — dev fixture.** `Native/Almanac/LabReportFixture.swift` (DEBUG-only,
  added to the Xcode project's Sources phase): when the app has no reports
  yet, upserts one report and an unordered reissue with a corrected header —
  `.conflict`, held for review. Verified in the iPhone 17 simulator via
  sqlite: exactly one `lab_report` row and one `conflict` revision after
  launch, and still exactly one after terminate/relaunch (idempotent at the
  store level — re-sends resolve to `replayIgnored`).
- **M2 — CSV import automation.**
  `Sources/AlmanacCore/Laboratory/LabReportCSVImport.swift`: RFC-4180-lite
  parser, rows grouped by `source_report_id` into one report, written through
  the same `upsertReport`/`record` seams as manual entry. Conservative per
  `docs/features/laboratory.md`: verbatim source text; blank dates stay
  unknown; comparator-led numerics (`<0.01`, `~5`) parse to quantitative with
  the comparator while non-numeric values stay `.text`; empty values become
  absent observations (`notReportedBySource`); unmatched analytes stay
  unmatched and visible; re-importing the same file is a fingerprint no-op;
  unranked changes are held as conflicts (`holdAsConflict`). Native surface:
  paste sheet (`CSVImportView`, Laboratory tab).
- **Verification:** 8 new core tests (`LabCSVImportTests`) — full suite green
  under the Xcode 26.3 toolchain; native Debug simulator build succeeds;
  fixture verified live in the simulator (report + one conflict on first
  launch, unchanged after relaunch).

## Verified core

Swift 6.3.3 on x86_64 Linux (`yamal`, `source env.sh`): **115 XCTest tests —
114 pass, 1 opt-in test skipped, zero failures.** Plain `swift build && swift
test`; the default parallel build works on this machine. The skipped test
imports the real bundle, and passes when enabled:

```sh
ALMANAC_NUTRITION_BUNDLE=~/ALManac-food-data/build/almanac.sqlite \
    swift test --filter NutritionRealBundleTests
```

Python 3.14, `tools/nutrition`: **101 unittest tests, zero failures**, including
the real-lake integration tests:

```sh
cd tools/nutrition && ALMANAC_NUTRITION_INTEGRATION=1 python3 -m unittest discover -s tests -t .
```

Earlier records: 85 tests on Swift 6.0.3 in the 2026-09-08 session container
(`-j 1 -Xswiftc -disable-batch-mode`); 79 on Swift 6.3.3 per the user log. No
change has been run on an Apple platform.

## Nutrition module (2026-09-13)

The 2026-09-13 handoff's build order, steps 1–6:

1. Nutrient dictionary and qualifier vocabulary as data: `tools/nutrition/dictionary/`.
2. USDA Foundation Foods extracted, and 3. canonicalised (395 foods).
4. Bundle step with the failing licence assertion (`A`, `B`, `N` or the build
   fails), built while USDA was the only source.
5. CIQUAL 2025, CoFID 2021 and AFCD R3 extracted and canonicalised; union; the
   bundle holds 8,354 foods and 49,036 values. `qa` re-reads every mapped raw
   cell with independent readers: passed, 0 tokens coerced.
6. AlmanacCore: `LicenceGroup.native` (`N`, ships; the `almanac` namespace moved
   from `A` to `N`); `NutrientValue.basis`; migration 008 (`nutrition_*`
   reference tables with licence and qualifier CHECKs);
   `NutritionReferenceImporter` (re-runs the licence assertion against Swift's
   own registry before copying anything, in one transaction); `NutritionCatalog`
   (food, values, bases, calories, folded search); `GeneralAtwater` and
   `EnergyEstimate` (4/4/9/7 on total carbohydrate, publisher's figure as a
   labelled fallback).

Details: `docs/features/nutrition.md`. Pipeline contract:
`tools/nutrition/README.md`. Findings in the data:
`~/ALManac-food-data/PROCESSING-LOG-2026-09-13.md`.

Not done: Almanac-native dish data (blocked on Yazeed); wiring the bundle
import into the app target (needs the Apple toolchain); food logging and portions.

## Nutrition portions, pipeline side (2026-09-15)

`tools/nutrition/` step 1 of the 2026-09-14 handoff's build order: a fourth
canonical file (`portions.csv`) and bundle table (`nutrition_portion`)
carrying USDA `food_portion` (household measures) and CoFID "1.2 Factors"
(specific gravity, edible proportion). Details: `docs/features/nutrition.md`
§8; contract: `tools/nutrition/README.md` "Canonical format".

Python 3.14, `tools/nutrition`: **102 unittest tests, zero failures**,
including the real-lake integration tests and a new fidelity check
(`qa.portion_fidelity`) that re-reads every raw portion cell independently —
0 problems against the full 8,354-food lake (3,064 raw cells re-read: 123
household measures, 2,887 edible proportions, 54 specific gravities).

**Not reconciled with AlmanacCore.** A concurrent branch (uncommitted at the
time of writing) independently built its own `nutrition_portion` table
(migration 010) scoped to household measures only, with `edible_proportion`
living on a separate `nutrition_dish` table for the user's own `almanac:`
dishes — it has no slot for CoFID's per-reference-food edible proportion or
specific gravity. `NutritionReferenceImporter` was deliberately left
untouched here rather than risk clobbering that in-progress, uncommitted
work; the Swift test counts above predate it and were not re-verified this
session. See `docs/features/nutrition.md` §8 before starting that
reconciliation.

## Nutrition: transactions, portions, native dishes, the food log (2026-09-15)

The AlmanacCore side of the 2026-09-14 `claude/ponytail-anxf91` handoff,
reconciled onto `codex/manual-entry`'s bundle-imported schema (migration 008
wins over that branch's competing `nutrition_food`/`nutrition_value` — richer,
namespaced, per-basis, already populated with 8,354 real foods). Its own
migration 008 comment called this "a mechanical merge, but a real one"; in
practice the two schemas differed enough (namespace, basis, multi-language
names vs. a flat single-language table) that every ported file needed
rewriting against `NutritionCatalog`'s actual shape, not just repointing.

- **`Database.transaction` nests** (`Database.swift`): a call made while one is
  already open now uses a `SAVEPOINT` instead of failing, guarded by a
  per-connection `NSRecursiveLock` so a second thread mid-transaction gets a
  genuine outer transaction rather than silently attaching to the first
  thread's work. `DatabaseTests.swift`, 9 tests, ported unchanged — it never
  depended on the nutrition schema.
- **Migrations 009-011**: `nutrition_log`/`nutrition_log_revision` (009, the
  food log — untyped `food_ref`, no foreign key, so removing a reference
  source can never erase a meal); `nutrition_dish` + `nutrition_portion` +
  `nutrition_dish_component` (010); the portion-identity unique index (011).
  `nutrition_dish` holds `yield_grams`/`edible_proportion` for `almanac:`
  foods in its own table rather than widening migration 008's `nutrition_food`
  — that table intentionally mirrors the bundle schema, and a dish-only column
  would break the mirror. (§8 above names the still-open question these three
  tables don't answer: CoFID ships edible-proportion/specific-gravity for
  *every* reference food, not just dishes, and that doesn't fit here either.)
- **`NutritionDishEditor`** (`NutritionDish.swift`): create/edit/delete for
  `almanac:` foods; `setRecipe`/`recompute` with cycle detection and
  missing-ingredient/unmeasured-nutrient/unit-conflict reporting
  (`RecipeReduction`). Reduction always writes basis `.per100g` (a dish is
  solid) and `ref.namespace.licenceGroup` for the value rows — the source
  branch hardcoded licence group A there, which would have mislabelled every
  computed dish value.
- **`NutritionCatalog`** gained portion read/write (`addPortion`, `portion(of:
  unit:modifier:)`, `grams(of:...)`, English-plural matching, ambiguity
  returned rather than guessed) — ported as-is, schema-independent.
  `edibleGrams`/`removeSource` were not ported: the first needs the
  reference-food edible-proportion CoFID data §8 is about, the second is
  already subsumed by the importer fix below.
- **`NutritionLogStore`/`NutritionSummary`** (food log, revisions, timeline
  integration, day totals): ported with call sites adjusted to
  `values(for:basis:)`/`EnergyEstimate.preferred(from:basis:)` instead of the
  source branch's single-basis catalog. `EnergyEstimate.scaled(toGrams:)` and
  `NutrientValue.scaled(toGrams:)` (`NutritionScaling.swift`) needed adding —
  this codebase's `EnergyEstimate` had no scaling method yet.
- **Defect found and fixed: `NutritionReferenceImporter` blanket-deleted and
  reimported every table on every `importBundle` call.** The bundle already
  carries an `almanac` source row and, per the fixture, can carry `almanac:`
  food rows of its own — a curated native food is ordinary reference data,
  replaced on reimport like any other. A user-authored dish is not, and the
  blanket delete would have erased every dish on the next bundle update, with
  nothing to distinguish the two: both are `namespace = 'almanac'`. Fixed by
  scoping the delete to `food_ref NOT IN (SELECT food_ref FROM
  nutrition_dish)` — only `NutritionDishEditor.create` ever inserts a
  `nutrition_dish` row, so its presence is exactly "a person authored this
  here," regardless of namespace. `nutrition_source`/`nutrition_nutrient` are
  upserted row-by-row rather than replaced, because a preserved dish's values
  still reference both and SQLite enforces foreign keys per-statement, not at
  transaction end — deleting either out from under a surviving row fails
  immediately, even mid-transaction. (SQLite also refuses `ON CONFLICT` after
  an `INSERT ... SELECT`; only a `VALUES`-sourced insert accepts it, hence the
  per-row loop instead of a set-based upsert.)
  `NutritionBundleImportTests.testReimportingReplacesAndDropsARemovedSource`
  and a new `NutritionDishTests` case
  (`testReimportingTheBundlePreservesADeviceAuthoredDishAndReplacesABundleShippedOne`)
  cover both directions.
- **Arabic search-folding regression coverage** added to
  `NutritionReferenceTests.swift` (hamza/harakat/tatweel folding, internal and
  surrounding whitespace, Arabic-Indic digits) against `NutritionCatalog.search`
  — `TextFold` itself is unchanged and shared with Laboratory; these three
  tests just pin that `NutritionCatalog` exercises it the same way.

**Verified:** `swift build && swift test` on Swift 6.3.3 (`yamal`, `source
env.sh`) — 174 tests, 0 failures, 1 opt-in test skipped (unchanged from
before). Satisfies the ponytail handoff's outstanding item 3 ("test on
6.3.3"); its item 2 (populate the catalog) was already done independently on
this branch (8,354 foods); its item 1 (the schema duplication) is this
section.

**Still open, not attempted here** — flagged rather than guessed at, per the
existing rule that publicly accessible is not the same as reconciled:
1. Unifying `nutrition_portion` (this section) with the pipeline's
   three-kind portion table (§8) — needs that work to land first; both are
   uncommitted and it would be reconciling against a moving target.
2. `edibleGrams` and any specific-gravity lookup — blocked on the same thing.
3. The Saudi/Gulf native dish *data* — unchanged, still blocked on supply, not
   a build task; `NutritionDishEditor` can author dishes today, there just
   aren't any yet.
4. Portions/dish-components on a *non-native* reference food do not survive
   that food's own reimport (`ON DELETE CASCADE` from `nutrition_food`, which
   a bundle-namespace food is still fully replaced on) — pre-existing
   behaviour of the "replace on reimport" design, not introduced here, and
   out of scope for this pass.
5. A second, apparently unrelated concurrent session added hydration tracking
   (`Sources/AlmanacCore/Hydration/`, migration 012) to this same working tree
   while this work was in progress. No collision occurred — its migration
   number was claimed after this session's 009-011 — but it is a reminder this
   checkout had two sessions writing to it at once.

## Targeted corrections

- Unranked report imports default to `holdAsConflict`. Incoming report content
  is retained. `resolveReportConflict` accepts/rejects atomically, requiring an
  actor and reason and recording resolution time. Resolved proposals no longer
  count as unresolved, including replays of rejected equal-version content.
  Resolution fields are available through `reportRevisions`.
- Explicit observation corrections compare only with the current revision.
  A → B → deliberate A creates three attributable revision events. Import
  replay detection still searches historical fingerprints and creates no copy.
- Unchanged report content advances a newer source ordering marker. A/v1 →
  A/v3 → B/v2 retains A/v3. Conflicting equal versions are held for review.
  Overlapping partial issue dates do not establish ordering.
- Date-only strings have no textual offset. Time, calendar and offset syntax
  are validated. Unknown-offset local times remain unknown; timeline filtering
  conservatively widens the possible span and labels it potential.
- `saveManualEdit` commits value and metadata together. A failed metadata
  change rolls back the content revision too.

`RequestedFixTests` covers these regressions. Existing laboratory, import,
manual-entry, timeline, migration, catalog and synchronization tests also pass.
The earlier file-backed create/reopen/edit/history test remains in the suite.

## Schema and integrity

Migration 007 is appended; migrations 001–006 are unchanged. It removes the
unique observation fingerprint constraint (needed for deliberate reverts),
keeps the lookup index, and adds report-conflict resolution attribution.
Observation identity, revision numbering and the one-current-revision rule
remain intact. Catalog IDs and existing data are preserved.

The repository contains a reusable catalog, aliases, panels, reports,
observations with revisions, metadata correction history, module-provided
timeline queries, and the existing body-mass sample store. No additional
tracker or import automation was added.

The catalog coverage document remains the inventory of seeded and unseeded
tests. The catalog is not complete. Reference intervals remain result-specific;
no global intervals, medical interpretation or automatic conversion were added.

## Interface status

Native manual-entry code is authored in `Native/Almanac`, with an iOS 17+
Xcode app target and shared scheme in `Native/Almanac.xcodeproj`. It uses the
existing local `AlmanacCore` package.

Implemented screens: report list/create/edit/detail; result entry/editing with
canonical and alias search; longitudinal test history and source-report links;
separate content/metadata revision history; and report-conflict accept/reject.
Original units, source text, comparators, laboratory ranges, specimens and
unknown/partial dates remain visible and editable. Saving a correction requires
a reason and uses the atomic core edit API.

Linux Swift parsing passes for all four UI source files. Project references,
local package path and shared-scheme XML pass consistency checks. This does not
establish SwiftUI type correctness or a usable running Apple application.
See `Native/README.md` for the Apple build command and outstanding interactive
acceptance steps. No screenshots or runtime verification are claimed.

## Remaining boundaries

- *Written when the only build environment was Linux. The Apple build claims
  here were true then and are false now:* `Native/` builds, launches and is
  tested on a simulator daily, and CI builds the app, the widget and the UI test
  suite on every push. For the current state read the evidence at the top of
  this file, not this section. The standing boundaries are the four below.
- Document import and document-file backup/restore remain deferred. The SQLite
  snapshot does not include document files.
- The current storage model is a local personal database. There is no multi-user
  account boundary or server authorization layer; do not claim cross-user RLS.
- Timeline filtering still runs in Swift over current records.
- No automatic unit conversion, OCR, AI interpretation or new tracker.
- The Technical Spec **is** in this checkout, at
  `docs/almanac-tech-spec-v1_0.md`, committed in `84f07e8`. An earlier version of
  this line pointed one directory above the repository root, which no longer
  resolves. See `docs/architecture/spec-reconciliation.md`.

To verify the modified core on yamal after importing this branch:

```sh
cd ~/projects/almanac
source env.sh
swift build
swift test
```

---

## 2026-09-15 — Technical Spec recovered; Slice 2 (Core Daily) built

**The spec was never lost.** `../almanac-tech-spec-v1.0.md`, 96 KB, dated
2026-08-05: the 48-table schema, readiness formula v1.0, sleep classification,
circadian and fasting engines, notification suppression matrix, HealthKit
permission map. Everything this codebase has been declining to infer.
`docs/architecture/spec-reconciliation.md` records what that changes.

### Added

- **Migration 014 — `core_daily_schema`.** Fourteen §5 tables transcribed
  verbatim: `profile`, `day_record`, `circadian_context`, `shift_schedule`,
  `shift_occurrence`, `shift_recurrence_pattern`, `sleep_episode`,
  `readiness_cycle`, `vitals_record`, `mood_log`, `soreness_log`,
  `injury_note`, `readiness_record`, `readiness_baseline`. Column names are
  the spec's camelCase, which does not match migrations 001-013 — deliberate,
  see the reconciliation doc.
- **`Sources/AlmanacCore/Sleep/`** — §8 episode detection (30-minute merge
  rule), primary-sleep determination (user correction → shift-aware →
  post-shift elevation → general 26-hour window → none), episode typing,
  multi-source priority with no duration summing.
- **`Sources/AlmanacCore/Readiness/`** — §9 and Appendix A: five input
  scorers, provisional (capped at 90) and final weights, proportional
  redistribution of missing inputs, confidence tiers, colour grades, text
  bands with context suffixes, recommendation precedence, calibration and
  baseline rules.
- **`Sources/AlmanacCore/Circadian/`** — §13 context determination.

### Corrected

- **`TimeModel`'s default boundary is 04:00** (§7.1). It was `.midnight`, a
  documented placeholder chosen while the spec was believed lost, and
  `Native/Almanac/HydrationModel.swift` had silently taken it — hydration was
  being grouped by calendar date, not by Almanac's logical day.
- `Tests/…/TimeModelTests.swift`: the four calendar-arithmetic tests now ask
  for `.midnight` explicitly instead of relying on the default, and a new test
  pins the default at 04:00.
- `Tests/…/HydrationFeatureTests.swift:46`: added `?? 0` to an optional passed
  to `XCTAssertEqual(_:_:accuracy:)`. It compiles under the 6.3.3 toolchain on
  `yamal` but not under 6.1.2; the fix is valid on both.

### Verified

Swift 6.1.2 on x86_64 Linux: **258 XCTest tests — 257 pass, 1 opt-in test
skipped, zero failures.** 54 of those are new (16 sleep, 22 readiness, 9
circadian, 6 schema, 1 time model).

Note the toolchain: this run used 6.1.2, not the 6.3.3 in `env.sh`, because it
was executed from a Linux VM that has no access to `~/.local/swift` on the
host. Re-running `source env.sh && swift test` on `yamal` itself is the
confirmation that matters.

### Not built yet in Slice 2

- Stores for `profile`, `mood_log`, `soreness_log`, `injury_note`,
  `vitals_record`, and §8.4 readiness-cycle linking of mood and soreness.
- HealthKit sleep and vitals import (the `.water`-only provider is the pattern).
- Check-in UI and dashboard.

---

## 2026-09-16 — Slice 7 (Body Composition) design + first TDD pass; two pre-existing bugs fixed, two more flagged

Design docs first: `docs/features/body-composition.md` (Slice 7) and
`docs/features/fasting.md` (Slice 6) — most of both slices turned out to
already be specified verbatim in the recovered tech spec, so the design pass
was mostly citation plus a handful of real owner decisions (Ramadan
auto-detect with manual correction; vendor an Adhan port for prayer times;
progress photos deferred to a later update). Owner chose to build Body
Composition first.

### Added (migration 018, TDD red/green)

- **`body_composition_measurement`, `custom_measurement_definition`,
  `custom_measurement_log`, `supplement_plan`, `supplement_log`,
  `context_event`** — transcribed from spec §5.18/§5.20, minus
  `progress_photo` (deferred) and `lab_result` (superseded by the existing
  laboratory module). `body_composition_measurement` adds `deletedAt` and a
  `(source, healthKitUUID)` partial unique index beyond the spec's literal
  text — needed for a working upsert/soft-delete, see below.
- **`BodyCompositionMeasurementStore`** — log/read by id, latest-per-metric,
  ranged history for charting. 4 tests.
- **`BodyCompositionMeasurementHealthBridge`** — inbound HealthKit sync for
  `bodyMass`/`bodyFatPercentage`/`leanBodyMass` (Appendix C's only
  bi-directional body-composition types), following
  `VitalsRecordHealthBridge`'s upsert-by-`(source, healthKitUUID)` shape.
  5 tests.
- Two new `HealthDomain` cases: `bodyFatPercentage`, `leanBodyMass`.

### Fixed — a real schema collision, found designing this slice

`VitalsRecordHealthBridge` (Slice 2) was writing HealthKit `bodyMass` into
`vitals_record` as `metric = 'weight'`, colliding with §5.18's dedicated
table (no `conditions`/InBody-source support in `vitals_record`). Recorded as
a sixth spec/repo divergence in `docs/architecture/spec-reconciliation.md`
§7. Fixed: `.bodyMass` removed from `VitalsRecordHealthBridge.metricMap`;
weight now exclusively goes through the new bridge/table. No data migration
needed — no durable database exists yet.

### Fixed — two pre-existing bugs, found and repaired while building this slice

Both confirmed pre-existing (git-clean files, untouched by this session)
before being fixed:

1. **`vitals_record`'s upsert always threw.**
   `VitalsRecordHealthBridge.apply`'s `ON CONFLICT(source, healthKitUUID)
   WHERE healthKitUUID IS NOT NULL` had no matching index — Migration014 only
   gave the table a single-column `healthKitUUID UNIQUE`. Every update threw
   `SQLite error 1: ON CONFLICT clause does not match any PRIMARY KEY or
   UNIQUE constraint`. Fixed in Migration019 (adds the matching partial
   unique index).
2. **`vitals_record`'s soft-delete always threw.** The same bridge's delete
   path set `createdAt = NULL` to mark a retracted sample, but `createdAt` is
   `NOT NULL` — `SQLite error 19: NOT NULL constraint failed`. Fixed in
   Migration020 (adds a proper `deletedAt` column); `VitalsRecordStore`'s
   read methods now exclude soft-deleted rows.
3. **`sleep_episode` was also missing `deletedAt`** — same shape as #2,
   found by running the full suite afterward. Migration021 adds the column.
   **This alone does not fix `SleepEpisodeHealthBridgeTests`** — see below.

Confirmed by running `VitalsRecordHealthBridgeTests` before Migration019/020
existed: 4 of 5 cases failed with exactly these two errors. `297 tests, all
green` (2026-09-16 project status doc, commit `c83e88c`) evidently did not
include this suite passing against a real upsert/delete path.

### Flagged, not fixed — two larger pre-existing defects found running the full suite

Both confirmed pre-existing and unrelated to Slice 7 (git-clean files before
this session touched anything nearby):

1. **`SleepEpisodeHealthBridge` is not just missing a column — it's built
   against the wrong table shape entirely.** Its INSERT references
   `startTime`, `endTime`, `recordedAt`, `recordedTzOffset`; the real
   `sleep_episode` (Migration014, §5.6) has `startTimestamp`, `endTimestamp`,
   `timezoneOffset`, `createdAt`, plus required `durationMinutes`,
   `episodeType`, `logicalDay`, `updatedAt` the bridge never sets. 4 tests
   fail on `no such column`. This needs a real rewrite against the actual
   schema, not a migration — flagged in `Migration021`'s doc comment rather
   than attempted here.
2. **`SyncAnchorStore` still queries `sync_anchor` by the old `domain`-keyed
   shape.** `spec-reconciliation.md` §4.1 records that Migration015 already
   moved this table to the spec's `sampleType`-keyed shape (2026-09-16,
   commit `c83e88c`) — but `SyncAnchorStore.swift` was never updated to
   match. Every call fails with `no such column: domain`. This cascades into
   18 XCTest failures across `HealthSyncTests`, `HydrationSyncTests`,
   `SyncAnchorStoreTests`, `BackupServiceTests`, and `TimelineTests` — the
   collision doc's own "resolved" status is only half true: the schema
   moved, the consuming code didn't. Needs `SyncAnchorStore` rewritten
   against `sampleType`, which is a real task, not a line fix — not
   attempted here.

### Verified

`swift build && swift test` on Swift 6.3.3 (`yamal`, `source env.sh`): new
Slice 7 work (9 tests, `BodyCompositionMeasurementStoreTests` +
`BodyCompositionMeasurementHealthBridgeTests`) and the two fixed
`vitals_record` bugs all green. The two flagged defects above are the only
failures left in the suite; both predate this session.

### Added — remaining Slice 7 seams (same session, continued)

The other three seams from `docs/features/body-composition.md` §6, same
migration 018, same TDD pattern:

- **`CustomMeasurementStore`** — owner-defined circumference measurements
  (definition CRUD, unique names, log/history per definition). 5 tests.
- **`SupplementPlanStore`** (create/deactivate/active-list, soft-state like
  `InjuryNoteStore`) + **`SupplementLogStore`** (adherence logging, per-day
  and per-plan-range reads). 5 + 3 tests.
- **`ContextEventStore`** — tag logging/read-by-date, reusing
  `SorenessLogStore`'s JSON-array-tags pattern. 3 tests.

**Slice 7 status after this session:** all six §5.18/§5.20 stores this
design doc scoped are built and green (23 tests across 6 suites, migration
018 unchanged). Not built: any UI, progress photos (deferred), supplement
reminders (blocked on Slice 11's notification scheduler, not yet built).

### Fixed — the `SyncAnchorStore` defect flagged above (same session, continued)

Rewrote `SyncAnchorStore` (`Sources/AlmanacCore/Sync/SyncAnchorStore.swift`)
to query `sync_anchor` by its actual Migration015 shape
(`sampleType`/`anchorData`/`lastSyncTimestamp`) instead of the pre-Migration015
one (`domain`/`anchor_token`/`last_synced`). Public API unchanged — every
caller (`HealthSyncService`, `BackupServiceTests`) already says `domain` as
its own vocabulary; only the SQL underneath was wrong. Spec §5.24 has no
error column at all, but `testFailureKeepsLastGoodAnchor` requires one (real
behavior — a failed sync must stay visible without losing the last good
anchor), so `lastError` is added beyond the spec's literal text, same
treatment as `deletedAt` earlier in this session. Migration022.

No new tests written — the existing ones (`SyncAnchorStoreTests`,
`HealthSyncTests`, `HydrationSyncTests`, `BackupServiceTests`) already pinned
the required behavior; they were the red this fix turns green.

### Deleted, not fixed — `SleepEpisodeHealthBridge` (same session, continued)

Fixing it would have meant matching its INSERT to `sleep_episode`'s real
columns, but that table holds *merged, classified* episodes (spec §8's
30-minute merge rule) — one row per night, not one row per raw HealthKit
sample. The bridge wrote exactly the latter: idempotent upsert of one
`HealthSample` into one row, no merge logic at all. Correcting the column
names would have shipped something that still produces a spurious "episode"
per stage transition (`inBed`/`asleepCore`/`asleepDeep`/`asleepREM`/`awake`
each arrive as separate HealthKit samples).

That raw-sample-upsert behavior — insert/update/soft-delete/never-resurrect,
keyed by `(source, externalID)` — already exists, generically, and already
works: `HealthSampleStore` (`Sources/AlmanacCore/Health/HealthSampleStore.swift`),
proven via `.bodyMass` in `HealthSyncTests`/`HydrationSyncTests`, with zero
domain-specific branching (`healthDomain` is a stored filter value, not a
switch). `SleepEpisodeHealthBridge` was a wrong-shaped duplicate of it, not
a variant with real reasons to differ.

**Deleted:** `SleepEpisodeHealthBridge.swift`, `SleepEpisodeHealthBridgeTests.swift`,
and the `sleep_episode.deletedAt` migration that existed only to serve the
deleted bridge (nothing else writes to `sleep_episode`, confirmed by
grep — `SleepClassifier` is a pure in-memory classifier with no persistence
of its own; wiring classified `SleepEpisode`s into `sleep_episode` is a
real, separate task, still "not started" per Slice 2's own list above).
The migration that had been `Migration022` (`SyncAnchorLastErrorColumn`)
was renumbered down to `021` to close the gap — free, since nothing has
shipped yet.

No new test written: reusing `.sleep` through `HealthSampleStore` exercises
the same code path already covered by `.bodyMass`'s tests, with no new
branching to pin.

### Added — `SleepEpisodeStore`, wiring `SleepClassifier`'s output (same session, continued)

`SleepClassifier` (§8) is pure and stateless by design — its own doc comment
says persistence is the caller's job, and until now nothing was that caller.
**`SleepEpisodeStore`** (`Sources/AlmanacCore/Sleep/SleepEpisodeStore.swift`)
is it: `upsert(_:timezoneOffset:logicalDay:)` writes a classified
`SleepEpisode` into `sleep_episode`, plus `episode(id:)` and
`episodes(for:)` reads. 5 tests, all green on the first pass.

Identity for idempotent re-classification is `healthKitUUID` alone — no new
migration needed. Every episode the classifier produces has
`source = .healthkit` (`groupIntoEpisodes` hardcodes it), and the column
already carries a genuine single-column `UNIQUE` (Migration014) — the
composite-index problem `vitals_record`/`body_composition_measurement` had
doesn't apply here. `healthKitUUIDs.first` stands in for the whole merged
group: reprocessing the same raw samples regroups them identically
(`groupIntoEpisodes` sorts by start first), so the first UUID is stable
across runs.

Deliberately not built: converting raw `health_sample` rows (via
`HealthSampleStore(healthDomain: .sleep)`, wired last session) into
`SleepStageSample`s for the classifier to consume — HealthKit's sleep
category value (an Int) needs mapping to `SleepStage`, which is a distinct,
separately-scoped task. Also not built: triggering readiness-cycle creation
from a newly-stored primary episode (Slice 2's own long-standing gap, "not
built" above — unrelated to this fix, not widened here) and a
`correctType` mutation for a user override (`userCorrectedAt` has no source
in `SleepEpisode` yet; `upsert` writes `userCorrectedType` when already set
but nothing sets it today).

### Verified

`swift build && swift test`: **XCTest suite 262 tests, 0 failures. Swift
Testing suite 105 tests in 23 suites, 0 failures.** Every defect found this
session — the sixth spec/repo collision, two `vitals_record` bugs, the
`sleep_episode` non-fix (deleted instead), `SyncAnchorStore`'s stale column
names — is fixed, deliberately resolved by deletion, or wired up properly
instead of patched. Nothing outstanding from this session remains red.

---

## 2026-09-17 — Slice 6 (Fasting): intermittent fasting core

Migration022, TDD. `docs/features/fasting.md` has the full picture; summary:

- **`fasting_session`** (spec §5.21, `protocol`/`isDryFast`/`correctionHistory`
  transcribed verbatim) — the only Slice 6 table built this pass.
  `religious_fast_schedule`/`prayer_settings`/`prayer_times_cache`/
  `nutrition_window` are still design-only: all four depend on the
  prayer-time engine (vendoring an Adhan port), a separate, self-contained
  task deliberately not mixed into this pass.
- **`FastingSessionStore`** (`Sources/AlmanacCore/Fasting/`) — `start`,
  and `recordNutritionEntry(calories:at:)` implementing §11.1's
  break/invalidate/shorten decision tree exactly: zero calories never
  breaks a fast; a calorie entry ends the active session; a backdated entry
  before a session's start invalidates it (and clears `isActive`, so a new
  session isn't blocked); a backdated entry inside an already-ended
  session's span shortens it and recomputes duration; both corrections are
  appended to `correctionHistory`. 7 tests.
- **`IFSuggestion.shouldSuggest`** — the 14-hour (configurable) trigger, a
  pure function mirroring `SleepClassifier`'s "pure and synchronous, caller
  handles persistence" shape. 3 tests.
- **`idx_fasting_session_one_active`** — a partial unique index enforcing
  "only one active session at a time" at the schema level, beyond the
  spec's literal text — added because the break/backdate logic assumes
  exactly one active session exists.

Scope line drawn deliberately: backdating reconciles only against the
active session or the single most-recently-started ended session, not
arbitrary session history — every example in spec §11.1 only needs that
much.

Not built: wiring the suggestion trigger to `NutritionLogStore` (needs
"hours since last calorie entry," a small integration nothing calls yet),
and all of religious fasting / the prayer-time engine (`docs/features/fasting.md`
§6).

**Verified:** `swift build && swift test` — XCTest 262/262, Swift Testing
115/115 (was 105; 10 new tests, zero regressions).

### Added — `IFSuggestionService`, wiring the trigger to `NutritionLogStore` (same session, continued)

`IFSuggestionService` (`Sources/AlmanacCore/Fasting/IFSuggestionService.swift`):
`shouldSuggestFast(at:thresholdHours:)` end to end, `hoursSinceLastCalorieEntry(before:lookbackHours:)`
exposed separately for a UI that wants to show the actual gap. 6 tests.

`ponytail:` "a calorie entry" is approximated as *a food log entry with a
stated amount* rather than a real computed kcal figure — a precise number
needs `NutritionCatalog`/`EnergyEstimate` (what `NutritionSummary` does, at
real fixture cost: no existing test seeds a full nutrient-value fixture for
this, `NutritionSummary` itself has zero test coverage today). Since this is
only a prompt (a false positive costs one wrong suggestion, not a state
change), the coarse signal was judged good enough; the actual
session-breaking path (`FastingSessionStore.recordNutritionEntry`) still
takes a real `calories` number, because that one changes stored state.

**Verified:** XCTest 262/262, Swift Testing 121/121 (was 115; 6 new tests,
zero regressions).

### Added — `FastingAwareNutritionLog`, wiring break detection to `NutritionLogStore.record` (same session, continued)

`FastingAwareNutritionLog` (`Sources/AlmanacCore/Fasting/FastingAwareNutritionLog.swift`):
`record(_:)` calls `NutritionLogStore.record`, computes the entry's *real*
energy via `NutritionCatalog`/`EnergyEstimate` (unlike `IFSuggestionService`'s
coarser approximation — this one changes stored state, ending/shortening/
invalidating a session, so it earns the real kcal figure), and calls
`FastingSessionStore.recordNutritionEntry` with it. The timestamp is the
draft's own `eatenAt`, not "now" — a backdated meal is exactly what the
break logic reconciles. 4 tests, including the first real Atwater/
publisher-energy fixture in the test suite (seeded `nutrition_source`/
`nutrition_nutrient`/`nutrition_food`/`nutrition_value` rows directly, the
same pattern `NutritionLogTests` already uses for a bare food-exists
fixture, extended with an actual energy value).

Architecture note: this lives in the Fasting module, not folded into
`NutritionLogStore` — Nutrition "holds nothing, stores nothing" beyond the
food log and must not know a higher-level feature exists on top of it, same
dependency direction as `IFSuggestionService`.

Not built: the same wiring for `NutritionLogStore.update` — editing an
existing meal's timestamp or amount is arguably the *more* central
backdating case than a fresh `record` call, not attempted this pass.

**Verified:** XCTest 262/262, Swift Testing 125/125 (was 121; 4 new tests,
zero regressions).

---

## 2026-09-17 — Slice 2 UI: readiness dashboard, mood/soreness check-in, feedback

The Slice 2 UI build order assumed `ReadinessCycleStore` and a persisted
`ReadinessRecord` already existed ("stores are already built, just wire
them"). Neither did — `readiness_cycle`/`readiness_record` were schema-only
(Migration014), and `ReadinessEngine.evaluate` was a pure function nothing
had ever called against real inputs. Built as prerequisites, TDD:

- **`ReadinessCycleStore`** (Migration023 adds a unique index enabling the
  companion store's upsert) — read/create `readiness_cycle` rows.
  Deliberately does not derive a cycle from `SleepEpisodeStore`'s primary
  episode; determining the primary episode and closing the previous cycle
  (§8.4) is a separate, not-yet-built task. `ensureCycle` makes a bare cycle
  from whatever timestamp the caller has. 6 tests.
- **`ReadinessRecordStore`** — persists a `ReadinessOutcome` into
  `readiness_record`, upserting by `readinessCycleId` (one row per cycle,
  not a history of re-evaluations through the day). Separately handles
  §9.10 feedback (`feedbackValue`, a string — `"thumbs_up"`/`"thumbs_down"`,
  not a `Bool`) and `latestUnratedRecord(before:)`, which finds a past,
  already-scored, unrated cycle for a feedback prompt shown at the start of
  the *next* cycle. 7 tests.

### Added — the UI itself (`Native/Almanac/`, new "Today" tab, first in the app)

- **`ReadinessModel`**: the one place assembling `ReadinessInputs`/
  `ReadinessContext` from Profile/Vitals/Mood/Soreness/SleepEpisode/Injury
  and calling `ReadinessEngine.evaluate`. Computes a naive 28-day RHR/HRV
  baseline on the fly (no `readiness_baseline`-backed store exists, §9.8);
  wires only `InjuryNoteStore.injuriesAffectingTraining()` into
  `ReadinessContext` (§9.6 precedence rule 1) since it's the one real store
  behind that struct's fields — manual recovery/rest/deload/religious-fast/
  shift-transition context and §9.7 calibration-day counting stay at their
  defaults, documented inline, pending Training/Fasting's religious half/
  Circadian.
- **`ReadinessDashboardView`**: score, colour, band text + recommendation,
  confidence tier, and which inputs were actually used (missing ones say so
  rather than being silently omitted).
- **`MoodSorenessCheckInView`**: one combined sheet, not two separate
  screens — spec §17's own screen map (`MoodSorenessScreen: 1-10 sliders +
  body area tagging`) treats mood and soreness as a single check-in against
  the same cycle. `MoodCheckInView`/`SorenessCheckInView` are its two
  composable halves. Soreness is overall score + which body areas, not a
  score per area — `soreness_log` (Migration014) has no column for that, and
  neither does the spec's own screen map.
- **`FeedbackPromptView`**: asks about a *previous* cycle's outcome, never
  today's — §9.10 explicitly forbids the 👍/👎 prompt appearing right under
  the score that produced it.

### Not verified here

`Native/Almanac` is an Xcode target (SwiftUI, iOS 17+) with no SwiftPM
presence — nothing under it compiles or runs on this Linux machine.
`swift build`/`swift test` cover only `AlmanacCore` (138/138 green,
unchanged by the UI commit). `project.pbxproj`'s six new file entries were
added by hand, matching the existing entries' shape; unverified until opened
in Xcode. No UI tests — matching every other `Native/Almanac` screen in this
repo (Hydration, Nutrition have none either), and there is no simulator or
Xcode on this machine to write or run any against.

**Verified (AlmanacCore only):** XCTest 262/262, Swift Testing 138/138 (was
125; 13 new tests — `ReadinessCycleStoreTests`, `ReadinessRecordStoreTests`
— zero regressions).

---

## 2026-09-17 — Slice 3 polish: vendored Adhan, `AdhanCalculator`

`batoulapps/adhan-swift` (commit `0bc1000`, MIT) vendored verbatim as a new
`Adhan` SwiftPM target — `docs/architecture` decision already recorded this
choice in `docs/features/fasting.md` §3; this session executed it.
`Sources/AlmanacCore/Prayer/AdhanCalculator.swift` wraps it:
`prayerTimes(latitude:longitude:date:timeZone:method:)`, with
`PrayerCalculationMethod` mapping `prayer_settings.calculationMethod`'s
vocabulary onto Adhan's own enum. Verified against a real external
reference (`api.aladhan.com`, method 4) for Riyadh, 2026-09-17: matched to
the minute on five of six prayers, one minute off on Asr. 5 tests.

**Verified:** Swift Testing 143/143 (was 138; 5 new, zero regressions).

---

## 2026-09-17 — Slice 6 (Fasting + Prayer): religious fasting and prayer infrastructure

Migration024: `religious_fast_schedule`, `prayer_settings`,
`prayer_times_cache`, `nutrition_window` (§5.11, §5.21–5.22), the four
tables the intermittent-fasting-only Migration022 deliberately left out.
Deliberately not touched: no `nutritionWindowId` column added to
`nutrition_log`/`hydration_log` — that's a separate cross-module task
(§6 of `docs/features/fasting.md`).

- **`PrayerSettingsStore`**: the `prayer_settings` singleton, self-healing
  like `ProfileStore`. 5 tests.
- **`PrayerTimeCacheStore`**: plain CRUD over `prayer_times_cache`, upsert
  by date. `deleteFuture(after:)` never removes an `isManualOverride` row.
  6 tests.
- **`PrayerTimeEngine`** (§12.3/§12.4): `recalculateCache` (30 days,
  applying per-prayer offsets, skipping manual overrides),
  `ensureCache` (the "fewer than 7 days cached" trigger), and
  `applyLocationUpdate` — a real haversine distance check, not a stub: ~6km
  within Riyadh is ignored, ~845km to Jeddah triggers the full
  update-settings/invalidate-future/recalculate flow, and past cached dates
  are never touched. 8 tests.
- **`ReligiousFastScheduleStore`** (§11.2): Ramadan matches a stored
  Gregorian range (from the new `ramadanRange(hijriYear:)` helper); Mon/Thu
  and White Days are matched live via
  `Calendar(identifier: .islamicUmmAlQura)` — confirmed working correctly
  on Linux/Swift 6.3.3 (a real risk with an ICU-backed exotic calendar,
  checked rather than assumed). A manual correction always overrides the
  calculated result, either direction. 9 tests.
- **`NutritionWindowStore`** (§7.2): `window(containing:)` matches by
  timestamp range, not calendar-date string — confirmed against the spec's
  own defining example, a 03:50 suhoor entry on calendar day D+1 correctly
  resolving to D's night window. 5 tests.
- **`FastingSessionStore.endScheduled(id:at:)`**: a scheduled, non-break end
  for §11.2's "at Maghrib(D)" auto-end — doesn't touch `correctionHistory`
  the way `recordNutritionEntry`'s outcomes do. 2 tests.
- **`ReligiousFastingService.ensureDay`**: composes all of the above —
  creates a religious `FastingSession` (dry, starting at Fajr) plus its
  night window if none exists for a fast day, or ends the existing one past
  Maghrib. Idempotent, pull-based (no scheduler exists), same pattern as
  `ReadinessCycleStore.ensureCycle`. 7 tests.

42 new tests this session (143 → 185). Not built: the 200+-city manual-fallback
JSON (§12.2), `nutritionWindowId` wiring into Nutrition/Hydration, and
Appendix B notification suppression (blocked on Slice 11) — all recorded in
`docs/features/fasting.md` §6. Nothing in the app calls any of this yet;
every surface here is pull-based, waiting on UI/dashboard integration.

**Verified:** full clean rebuild (`rm -rf .build && swift build`) plus
Swift Testing 185/185 (was 143; 42 new tests, zero regressions).

---

## 2026-09-16 (backfilled 2026-09-17) — Slice 4 (Training/Exercise): schema and stores

Never logged here despite existing in code with earlier filesystem
timestamps than every "Slice 6"/"Slice 7" entry above — discovered and
backfilled while starting the Slice 4 continuation session. Full account
now lives in `docs/features/training.md` (also backfilled this session,
since Training never got a design doc at all — the source design,
`prescription-model-v0.1.md`, was never committed to this repo; only its
effects survive in code comments). Summary:

Migration016: `exerciseCatalog`, `prescribedWorkout`, `workoutSession`,
`workoutBout` — a 12-prescription-type/10-container-type model, deliberately
built instead of the tech spec's own §5.17 sets/reps/load tables (recorded
as a fifth spec/repo divergence in `docs/architecture/spec-reconciliation.md`
§6). `ExerciseCatalogStore`, `PrescribedWorkoutStore`, `WorkoutSessionStore`,
`WorkoutBoutStore` — full CRUD, idempotent soft delete. `WgerCC0Seed` — 21
real CC0-licensed wger exercises (fetched live from wger's API, correcting
an earlier illustrative "squat/deadlift/bench" list that turned out to be
CC-BY-SA 4 in wger's actual catalog, not CC0). 33 tests.

**Not built then, still not built:** any HealthKit bridge, any UI, any
calorie-burn computation (blocked on unresolved Compendium/MET licensing).
See `docs/features/training.md` §5 for the full account of why the obvious
HealthKit-bridge approach (modeled on `BodyCompositionMeasurementHealthBridge`)
is the wrong shape here, for the same reason `SleepEpisodeHealthBridge` was
deleted.

---

## 2026-09-17 — Slice 4 continuation: WorkloadComputer

`WorkloadComputer` (`Sources/AlmanacCore/Training/`): turns a session's
bouts into one `WorkoutLoadSummary` (tonnage, distance, duration, reps,
rounds, average RPE). Deliberately partial — `interval`/`quality_reps`/
`hold_stretch`/`release`/`session_only` aren't modeled, matching the "start
simple" instruction this was reconstructed from (the source spec for exact
per-type formulas doesn't exist on disk — see `docs/features/training.md`
§1). 13 tests.

Caught in passing: `nutrition_window` (added by Migration024, Slice 6, in
the previous session) matches `NutritionReferenceTests`' `nutrition_%` LIKE
assertion and broke it — a real regression from that session, missed
because only the Swift Testing summary line was checked, not the separate
XCTest summary below it. Fixed by excluding `nutrition_window` from that
query with a comment explaining the naming collision (spec §5.11 names it
that way even though Fasting, not Nutrition, owns it).

**Verified:** XCTest 262 tests, 1 skipped, 0 failures (was 1 failure — the
`nutrition_window` regression above — before the fix). Swift Testing
198/198 (was 185; 13 new tests).

---

## 2026-09-17 — Slice 4 continuation: quick-add Training UI

`Native/Almanac/`: `TrainingModel` (owns today's ad-hoc session + bouts,
same `configure(db:)`/`refresh()` pattern as `HydrationModel`/
`ReadinessModel`), `TrainingDashboardView` (new "Training" tab: today's
`WorkloadComputer` summary + bout list + delete), `ExercisePickerView`
(searchable catalog list), `LogBoutView` (the quick-add sheet — fields shown
depend entirely on the picked exercise's `prescriptionType`, per
`docs/features/training.md` §2). `ReadinessDashboardView` gained a
"Training" section (today's summary, shown only when non-empty) and now
takes a second `trainingModel` parameter.

Also fixed: `WgerCC0Seed.seed` was never actually called anywhere — the 21
CC0 wger exercises built 2026-09-16 would have sat unseeded at every real
app launch. Now called from `LaboratoryModel.open()`, same place/pattern as
`LabCatalogSeed.seed`.

Scoped down deliberately: quick-add against one ad-hoc daily session only —
no `PrescribedWorkoutStore` template/container UI (that store has existed
in `AlmanacCore` since the schema pass and still isn't reachable from the
app), no bout editing (delete only), no past-day session review.

Not verified by a build here, same caveat as every other `Native/Almanac`
UI change: no SwiftPM presence, Xcode-only, nothing to compile on this
Linux machine. `AlmanacCore` itself is unaffected (this session touched no
`Sources/AlmanacCore` files) — Swift Testing 198/198, XCTest 262 (1
skipped), unchanged from the prior entry.

---

## 2026-09-18 — Ticket 3: caffeine context validation found and fixed a real threshold bug

Commit `6eeeb06` (2026-09-16) had already added shift-aware tests for
`CaffeineLogStore.computeContext`, but its own message admitted they were
checked against "the thresholds actually shipped" rather than an
independent source — i.e. the expected values were derived the same way
the code derives them, so the suite could never disagree with the code. No
file in this repo (`almanac-tech-spec-v1.0.md` §5.14,
`docs/architecture/spec-reconciliation.md` §4.3) states numeric hour
boundaries for `early`/`normal`/`late`/`very_late`; BRD §6.2, the actual
source, isn't in the repo.

Confirmed the real boundaries with the product owner: **early ≥12h,
normal 8–12h, late 3–8h, very_late <3h** (lower bound inclusive). The
shipped code had **early ≥6h, normal 3–6h, late 1–3h, very_late <1h** —
every band off by roughly a factor of two.

Rewrote `ShiftAwareCaffeineContextTests` (13 scenarios: day/night/evening
workers, no-schedule, occurrence-without-sleep-window, multiple-contexts-
same-day, the three real boundaries at 12h/8h/3h, a split shift, a rest
day inside a 4-on-4-off rotation using its own sleep window rather than
the neighboring night shift's, caffeine logged at the exact instant a
shift ends, and a recurring rotating pattern) against the confirmed
thresholds first, confirmed 7 of 13 failed against the old code (46%
accuracy — temporarily reverted just `CaffeineLogStore.swift` via `git
stash` to prove this rather than assert it), then fixed
`computeContext`'s four comparisons and its doc comment. 13/13 pass now.

**Verified:** Swift Testing 202/202 (was 198; 4 new scenarios — split
shift, rest day, shift-end boundary, plus one boundary test split into
three — zero regressions), XCTest 262 (1 skipped), unchanged.

---

## 2026-09-18 — Ticket 1: readiness-cycle boundary logic (yamal-buildable scope)

Built from `almanac-handoff-2026-09-18.md` (project root, one level up from
this repo) — the three referenced decision docs
(`decision-ticket-1-readiness-cycle-2026-09-18.md` etc.) don't exist
anywhere in either repo, so this was built from the handoff's own summary
of the decided model, confirmed with the product owner before starting
rather than guessed at silently.

`ReadinessCycleStore`'s own doc comment already flagged that boundary
computation — picking a wake time and deriving a cycle window from it — was
"not yet built anywhere in this repo." This slice builds that piece, plus
three supporting components, all on real `sleep_episode`/`readiness_cycle`
tables rather than a parallel schema:

- **`CycleBoundaryCalculator`** (`Sources/AlmanacCore/Readiness/`) — pure,
  stateless. `.detected`/`.manual` wake sources compute identically (decision
  1.2: manual is a substitute, not a different rule); `.trackingOff` falls
  back to a fixed calendar day rolling over at 23:59:00 local (decision 1.3)
  — deliberately not `TimeModel`'s existing `DayBoundary.wakeOffset`, which
  only takes whole hours and is about which day a *logged entry* belongs to,
  a different question from when a readiness cycle itself resets. 5 tests.
- **`SleepEpisodeStore.upsertManualWake`** (decision 1.2) — a user-entered
  wake time substituting for a missing sleep entry. Reuses `sleep_episode`
  (`source = .manual`, already a first-class case) rather than a new table;
  idempotent per `logicalDay` by querying for an existing manual primary
  row first, unlike the classifier's `upsert` which can only key off
  `healthKitUUID`. 4 tests.
- **`SleepTrackingSettingsStore`** (Migration025, `sleep_tracking_settings`)
  — the "Track sleep" toggle, a singleton row following `PrayerSettingsStore`'s
  self-healing pattern. Defaults to `true` with no row yet, matching decision
  1.1 (wake detection is the default). 3 tests.
- **`SleepTrackingToggleService.disableTracking`** (decision 1.4) — mid-cycle
  toggle-off. Deliberately does not touch `readiness_cycle` at all: the open
  cycle's boundary is preserved simply by not writing to it, and the *next*
  cycle switches to the calendar-day rule for free, the next time something
  calls `CycleBoundaryCalculator` with tracking off. The toggle-off instant
  is recorded as the cycle's sleep-ended time by reusing `upsertManualWake`
  — the schema has no "in-progress, end not yet known" shape for
  `sleep_episode` (every row requires both a start and an end), so the
  manual-wake slot doubles as the pending-confirmation entry. No separate
  "prompt state" table: the service's return value
  (`sleepEpisodeIdPendingConfirmation`) is the signal a caller's UI would
  check — the handoff explicitly scoped the confirm/edit prompt itself as a
  stub, no copy specified. 3 tests.

**Not built:** anything HealthKit-side (real wake-time detection from
sleep sessions) — explicitly deferred to iMac per the handoff. No UI beyond
what the four components above expose as return values; the confirm/edit
prompt is unbuilt by design.

**Verified:** Swift Testing 216/216 (was 202; 14 new tests, zero
regressions), XCTest 262 (1 skipped), unchanged.

---

## 2026-09-18 — Ticket 4: training/workout schema gaps (yamal-buildable scope)

Same handoff as Ticket 1 above. Training's schema/stores/UI (Migration016,
2026-09-16/17) already covered most of Ticket 4's ask — see
`docs/features/training.md`. Checked against that doc and the actual
schema before building anything, specifically to avoid a repeat of the
2026-09-16 schema-collision incident: three genuine gaps remained, all
built here, nothing duplicated.

- **`workoutSession.sessionType`** (Migration026) — the user-selected
  sport/activity ("CrossFit", "football", "running", ...), which
  `workoutSession` had no column for at all. Deliberately a plain nullable
  `TEXT`, no `CHECK` constraint — unlike the twelve prescription types
  (closed and enumerable by design, §2), the set of sports a session can be
  is open-ended; the ticket's own examples end in "etc." 2 tests.
- **`ExerciseProgressStore`** (`Sources/AlmanacCore/Training/`) — the actual
  point of collecting per-exercise data that `WorkloadComputer` doesn't
  cover: `WorkloadComputer` aggregates one session's bouts into a summary,
  this follows one exercise's `actual*` fields (never prescribed — same
  provenance rule as everywhere else in Training) across every session it
  appears in, oldest first. A plain join over `workoutBout`/`workoutSession`,
  filtered to live rows on both sides. 4 tests.
- **`WorkoutHealthKitMatcher`** — pure time-overlap matching, ready to wire
  to a real HealthKit bridge later, built and tested against a standalone
  `HealthKitWorkoutSample` fake rather than `HealthSample` (extending
  `HealthSample` for workout activity type is its own undecided design
  question, training.md §5). Enforces "one HK workout per Almanac session,
  never split" by picking the single greatest-overlap candidate when more
  than one candidate's window overlaps the session's. 5 tests.

**Not built:** any real HealthKit ingestion (blocked on iMac and on an
unscoped workout-domain HealthKit decision per the handoff — flagged as a
follow-up ticket, not guessed at here). No UI for `sessionType` or
`ExerciseProgressStore` — both are storage/logic only, same "not verified
by a build here" caveat as every other `Native/Almanac` UI gap in this repo.

**Verified:** full clean rebuild (`rm -rf .build && swift build`) plus
Swift Testing 227/227 (was 216; 11 new tests, zero regressions), XCTest 262
(1 skipped), unchanged.


## 2026-09-18 — Ticket 5: nutrition portion-schema reconciliation (`nutrition_food_factor`, Migration027)

`docs/features/nutrition.md` §8 flagged the pipeline's `nutrition_portion`
(`household_measure`/`specific_gravity`/`edible_proportion`, Processing
Design v0.1 §4) as unreconciled with AlmanacCore's own `nutrition_portion`
(Migration010, household measures only). `specific_gravity` and
`edible_proportion` are per **reference food** — thousands of CoFID rows —
so they cannot reuse `nutrition_dish.edible_proportion` (one row per
device-authored `almanac:` dish; that stays exactly as it was). New table
`nutrition_food_factor` (Migration027) holds both, keyed `(food_ref, kind,
source_record)`, CHECK constraints mirroring the bundle's own qualifier/value
rule verbatim. `NutritionReferenceImporter` now imports `household_measure`
rows into the existing `nutrition_portion` table (row-by-row — `unit_fold`
needs `TextFold`, so not a bulk `INSERT...SELECT`) and the other two kinds
into the new table (a plain bulk copy). Both ride the existing cascade-
delete-then-reinsert transaction, so a device-authored dish's own portions
still survive a reimport and nothing duplicates on a repeat import.
`NutritionCatalog.foodFactor(of:kind:)` is the read side. 4 new tests in
`NutritionBundleImportTests.swift` against the real fixture
(`tools/nutrition/fixtures/bundle_v1.sql`); one existing test updated
(module-prefixed-table assertion) and one pre-existing test
(`testReimportingReplacesAndDropsARemovedSource`) fixed — its hand-built
"source removed" bundle deleted `nutrition_food`/`nutrition_source` rows for
the dropped namespace but not the matching `nutrition_portion` rows, which
the real pipeline's own `PRAGMA foreign_key_check` gate would never allow to
ship inconsistently; this only surfaced once something finally read
`nutrition_portion`.

Verified on yamal: `swift test` green, Swift Testing 237/237, XCTest 266
(1 skipped), zero regressions.

## 2026-09-18 — Slice 11 start: notification suppression matrix

The wayfinder's "Ticket 9: suppression matrix" turned out to already be
fully specified — tech spec §14 and Appendix B, both complete — just not
built. `NotificationSuppressionMatrix.shouldSuppress(_:in:)` transcribes
Appendix B's nine notification types × five suppression axes verbatim, pure
and stateless (`Sources/AlmanacCore/Notifications/`) — no storage, no
`UNUserNotificationCenter` (Darwin-only, not on Linux, same reason
`WorkoutHealthKitMatcher` stops at pure matching logic). One cell is
genuinely confusing in the spec itself: `suhoor`'s "during dry fast" column
reads "🚫 (send = end of fast approaching)", which doesn't quite make sense
since suhoor fires *before* the fast starts (§14.2) — transcribed literally
(🚫 = suppress) rather than silently reinterpreted, flagged in the doc
comment rather than resolved. 10 tests in
`NotificationSuppressionMatrixTests.swift`, every documented cell asserted
both directions (suppress and send).

**Not built:** everything else Slice 11 needs before this is useful —
per-type trigger-time computation (§14.2: water's interval math, suhoor/
iftar off `PrayerTimeEngine`, the 14-day "usual meal time" derivation for
contextual hydration, etc.), a context assembler that reads
`FastingSessionStore`/shift data/`ReadinessCycleStore`/post-shift-sleep
detection into a `NotificationSuppressionContext`, and the actual
`Native/Almanac/NotificationScheduler.swift` wiring (iOS-app-target,
currently hydration-only) that would call `UNUserNotificationCenter` per
§14.1's four-step scheduling run. This pass is the suppression-decision
piece alone, the one part of Slice 11 that was both fully spec'd and
Linux-buildable.

Verified on yamal: `swift test` green (same run as Ticket 5 above, committed
separately).

## 2026-09-18 — Slice 11 continued: trigger-time computation and store-reading assemblers

Builds on the suppression matrix above with the two pieces §14.1's actual
scheduling run needs to produce real fire times, mirroring that same
pure-logic/store-reading split:

`NotificationTriggerTimeComputer` (pure, `Sources/AlmanacCore/Notifications/`)
computes each type's trigger instant from already-resolved primitives per
§14.2: suhoor (-20min before Fajr, fast days only), iftar (at Maghrib, fast
days only), water reminders (every `intervalMinutes` — default 90 — from
wake to 2h before the sleep window, spec silent on whether the first
reminder is at wake itself or one interval later; read here as one interval
later, flagged not guessed), bedtime (-30min default before the sleep
window), and readiness (primary sleep episode end, else an estimate the
caller supplies). Three named types are deliberately absent, each flagged in
the doc comment rather than half-built: Meal/Supplement reminders are plain
user-set clock times with nothing to compute (app-layer settings, not core
logic); Contextual pre-workout snack needs a "planned workout" concept this
repo doesn't have (`PrescribedWorkoutStore` is a template with no time
attached, `WorkoutSessionStore` only records what already happened);
Contextual pre-meal hydration needs a 14-day usual-meal-time derivation off
`NutritionLogStore.eatenAt`, a `PartialDateTime` that can be coarser than
minute-precision or fully unknown — left for its own pass.

`NotificationTriggerAssembler` reads `ShiftScheduleStore`,
`PrayerTimeCacheStore`, `ReligiousFastScheduleStore`, and
`SleepEpisodeStore` per `LogicalDay` and feeds the pure computer, including
a 7-day trailing arithmetic-mean-of-wake-time fallback for readiness when
neither a primary episode nor a shift-derived wake time is available
(plain mean of seconds-since-midnight, not a circular mean — correct for
the ordinary case, not attempted for someone whose wake time straddles
midnight, flagged in the doc comment).

`NotificationSuppressionContextAssembler` closes the gap the suppression
matrix commit above left open: reads `FastingSessionStore`,
`ShiftScheduleStore`, `SleepEpisodeStore`, `ReadinessCycleStore`, and
`ReadinessRecordStore` into a `NotificationSuppressionContext` for the
matrix to consume. Documented honestly: 3 of its 5 axes
(`isDryFastActive`, `isConfirmedIFActive`, `isReadinessAlreadyFinal`) can
only reflect "right now" in the database, not an arbitrary past instant,
because `FastingSessionStore.activeSession()` and
`ReadinessCycleStore.openCycle()` have no point-in-time query — justified
against §14.1's own architecture, which reruns the whole scheduling pass
(and so this whole assembly) on every log entry, shift change, and app
launch rather than computing once and trusting a stale answer.

Small addition to `TimeModel`: `day(before:)`, mirroring the existing
`day(after:)`, needed to walk backward through logical days for the 7-day
average.

36 new tests across `NotificationTriggerTimeComputerTests.swift`,
`NotificationTriggerAssemblerTests.swift`, and
`NotificationSuppressionContextAssemblerTests.swift`.

**Still not built:** the actual `Native/Almanac/NotificationScheduler.swift`
`UNUserNotificationCenter` wiring (iOS-app-target, Darwin-only, needs
Xcode) that would call all of this per §14.1's four-step run, plus the
three flagged-absent trigger types above.

Verified on yamal: `swift test` green, 274 tests (1 skipped —
`ALMANAC_NUTRITION_BUNDLE` not set), zero regressions.

## 2026-09-18 — Slice 11 continued: contextual pre-meal hydration trigger

Builds one of the three types the trigger-time-computation commit above
left flagged rather than built. §14.2: "Contextual: Pre-meal Hydration
Suggestion — Default: OFF. Trigger: ~60 min before usual meal time
(derived from last 14 days of logged meal timestamps). Suppression:
suppressDuringDryFast = 1." The other two flagged types are still not
built, and still can't be without a real product decision: Meal/Supplement
reminders need an undefined settings question (how many preferred times,
stored where), and Contextual pre-workout snack needs a "planned workout"
concept that doesn't exist anywhere in this repo yet.

`NotificationTriggerTimeComputer.contextualHydrationTrigger(usualMealTime:
leadMinutes:)` (pure) applies the fixed 60-minute lead (default,
overridable) to an already-resolved usual meal time, mirroring every
other function in that type.

`NotificationTriggerAssembler.contextualHydrationTrigger(for:before:
leadMinutes:)` does the actual store-reading: queries
`NutritionLogStore.logged(from:to:)` over the 14 days strictly before the
given `LogicalDay` (non-circular — the same `[day-14, day)` pattern the
7-day wake-time average already established, so a day's own not-yet-eaten
meals never contribute to predicting that day), filters to entries whose
`mealType` matches, `basis == .occurrence` (an `eatenAt` that actually
carries a time of day — excludes both coarser-than-minute precision and
the `.recorded`-fallback case where the app only knows when the entry was
logged, not when the meal happened), and averages their seconds-since-
midnight the same way the wake-time average does. Returns `nil` when
nothing qualifies, rather than guessing.

7 new tests across `NotificationTriggerTimeComputerTests.swift` (1) and
`NotificationTriggerAssemblerTests.swift` (6): the pure lead-time
arithmetic; averaging across several qualifying entries; excluding
coarse-precision entries; excluding `.recorded`-fallback entries (using
`FixedClock` to pin the fallback timestamp inside the query window, so
the test is actually exercising the `.occurrence`-only filter rather than
passing by accident via a date-range miss); excluding other meal types;
excluding the day itself; and `nil` when nothing is logged at all.

Verified on yamal: `swift test` green, 281 tests (1 skipped —
`ALMANAC_NUTRITION_BUNDLE` not set), zero regressions — up from 274,
matching the 7 new tests exactly.

**Still not built:** Meal/Supplement reminders and Contextual pre-workout
snack (both need real product/schema decisions, not just wiring), and the
`UNUserNotificationCenter` wiring itself (iOS-only, needs Xcode).

## 2026-09-18: Readiness-cycle primary-episode linking (§7.3/§8.4)

`ReadinessCycleStore`'s own doc comment flagged this as the one piece of
Slice 2's readiness-cycle work left unbuilt: `createCycle`/`ensureCycle`
make bare rows, but nothing tied a *known-primary* sleep episode
(`SleepClassifier`'s job, already fully built — priority: user correction
→ shift-aware → general-longest → none, `effectiveType == .primary`
before an episode is ever persisted) to its `readiness_cycle` row. Picking
*which* episode is primary was never in scope here; this is purely "now
that we know, what does that mean for `readiness_cycle` and everything
downstream of it."

Two new `ReadinessCycleStore` methods split the write in two, matching
§7.3's own split: `linkPrimaryEpisode(id:primarySleepEpisodeId:
primaryWakeTimestamp:cycleStartTimestamp:)` backfills a cycle's primary
episode without touching `cycleEndTimestamp`; `closeCycle(id:
cycleEndTimestamp:)` sets it, called separately because the two are
decided by different events (this cycle's own wake vs. the *next*
cycle's wake).

`ReadinessCyclePrimaryLinkingService` (new) does the actual assembly, via
`linkPrimaryEpisode(for: logicalDay)` or `linkPrimaryEpisode(episodeId:)`:
resolves `anchorDate` from the wake instant itself
(`TimeModel.logicalDay(_:)`, per §8.4 — not the episode's own stored
night-label, which is the caller's chosen grouping, not necessarily the
same rule), creates-or-backfills that day's cycle, closes whichever cycle
was open before it, and relinks mood/soreness logs (via the pre-existing
`ReadinessCycleLinkingService`) into both the newly-closed cycle's final
window and the new cycle's still-open one.

Self-caught correctness bug before ever requesting a compile: the first
draft looked up "the previous cycle to close" via `openCycle()` *after*
creating the new cycle row. Since `openCycle()` orders by id descending
and a brand-new row is both open and highest-id, it would mask the real
previous cycle and silently skip closing it on every run past the first.
Fixed by capturing both `cycle(anchorDate:)` and `openCycle()` (self-
excluded by id) *before* any write in the operation — the same
non-circularity discipline as the 7-day wake-time average never using a
day's own not-yet-happened data.

12 new tests (4 on `ReadinessCycleStore`'s two new methods, 8 on the
service — including one full close→unlink→relink cascade proving a log
wrongly linked to a cycle while it was still open gets correctly moved to
the next cycle once it closes). One test-data bug (not implementation)
caught on the first `swift test` run: `primarySleepEpisodeId` is a real
FK into `sleep_episode`, and two tests used a fabricated id — fixed by
creating genuine `SleepEpisodeStore` rows first.

Verified on yamal: `swift test` green, 293 tests (1 skipped, env-gated),
zero regressions — up from 281, matching the 12 new tests exactly.

**Still not built:** `circadianContextId` wiring on `readiness_cycle`
remains its own separate, unstarted task. Out-of-order backfill (a
correction arriving for a night earlier than the most recently processed
one) and a correction that reaches back past an already-closed cycle
boundary are not handled — `link()` always treats the immediately-prior
open cycle as the one to close, which is correct for the normal forward-
in-time case this was built for, but not verified against replay/backfill
scenarios.

## 2026-09-18: circadianContextId wiring, out-of-order/reach-back linking, Slice 11 Meal/Supplement reminders + pre-workout snack trigger

User instruction: the three "still open" items this same session's own
previous note flagged were quoted back verbatim, followed by "do them" —
explicit authorization under Auto Mode to also make the two product/schema
decisions those items had been blocked on (meal/supplement reminder
settings storage shape; a minimal "planned workout" concept), documented
inline the same way `decision-ticket-*` docs capture earlier calls, rather
than asking with nobody there to answer. Landed as two commits.

### Commit `03de2f2` — circadianContextId + out-of-order/reach-back linking

`readiness_cycle.circadianContextId` has been a real column since
Migration014 but nothing ever wrote it — `CircadianContextEngine` (§13)
was pure and completely unwired. New `CircadianContextStore` persists its
output, one row per date, upserted via a new unique index on
`circadian_context.date` (Migration028 — nothing enforced one-per-date
before, though nothing had ever written a second row either).
`ReadinessCyclePrimaryLinkingService.link()` now computes and attaches a
context id on every link (`linkCircadianContext`), walking a small
backward shift history through `ShiftScheduleStore.occurrence(for:)`.

`link()` also no longer assumes "whichever cycle is open" is the
predecessor being closed — the gap flagged in the previous note. It now
derives true chronological neighbors fresh from
`ReadinessCycleStore.allCycles()` (new method) on every call: the nearest
cycle with a `cycleStartTimestamp` below the new wake time (predecessor,
closed against this wake), and the nearest one above it (successor, this
cycle's own end). This fixes out-of-order backfill (an earlier night
processed after a later one already exists) and reach-back corrections
(a wake time moved earlier, including past an already-closed neighbor's
boundary) — both previously corrupted a cycle's boundaries, since the old
code only ever looked at "the" open cycle. `ReadinessCycleStore.closeCycle`
now takes `cycleEndTimestamp: Date?` (was non-optional) so a correction
that removes what used to be a cycle's successor can reopen it again.

Explicitly out of scope, flagged in the service's own doc comment rather
than built: multi-hop reordering — a correction that jumps a cycle past
more than one existing neighbor in a single move. `link()` only ever
touches the cycle being linked and its two immediate neighbors, which
covers every scenario this repo actually produces; a true multi-hop
reorder would need to walk every affected cycle's own neighbors in turn.

6 new tests: 3 on `ReadinessCycleStore` (`closeCycle` nil-reopens,
`createCycle` attaches a `circadianContextId`, `allCycles` returns every
row), 3 on the service (circadian context computed and attached,
out-of-order backfill fixes both neighbors, a reach-back correction
re-closes the true predecessor). The correction test needed both the
original and corrected episode to share a `healthKitUUID` — caught
before compiling by re-reading `SleepEpisodeStore.upsert`'s own doc
comment: its upsert conflict target is a **partial** unique index on
`healthKitUUID` (`WHERE healthKitUUID IS NOT NULL`), so two episodes with
no UUID never conflict and silently insert as two rows instead of
correcting one — exactly the failure mode a "same night, corrected"
test needs to avoid.

Verified on yamal (installed a Swift 6.0.3 toolchain into the cloud
sandbox to compile and run tests directly, since the device bridge has
none): `swift build` clean, full suite 299/299 Swift Testing tests
(6 new), zero regressions. Committed after clearing a stale
`.git/index.lock` left in the connected folder (needed a delete-
permission grant for this session, since `device_bash` cannot unlink
inside a connected folder until that's approved).

### Commit `6496104` — Slice 11: Meal/Supplement reminder storage, pre-workout snack trigger

**Meal Logging Reminder** (§14.2: "Default: OFF. User sets preferred
times.") — new self-healing `meal_reminder_setting` table, one row per
`NutritionMealType` (Migration029), same self-healing-singleton pattern
as `sleep_tracking_settings` but keyed on `mealType` instead of a single
`id = 1` row. `MealReminderSettingsStore.setReminder`/`setting`/
`allSettings`; a meal type with no row yet reads back as "off, no time
set" rather than a separate not-configured case.

**Supplement Reminders** (§14.2: "Default: OFF per supplement. User sets
time per supplement plan.") — `reminderEnabled`/`reminderMinuteOfDay`
columns added directly to `supplement_plan` (Migration030), since the
spec ties the reminder to one specific plan, not a shareable schedule.
`SupplementPlanStore.setReminder`/`activePlansWithReminders` (active,
enabled, time-set — exactly what "one notification per active supplement
at its configured time" needs).

Both store the reminder time as minutes-since-local-midnight (0–1439),
not a `Date` — a repeating daily reminder has no instant to store.
Resolving a stored minute-of-day onto a real day is
`NotificationTriggerAssembler.mealReminderTrigger(for:on:)` /
`supplementReminderTriggers(on:)`; `NotificationTriggerTimeComputer`
itself gained no new function for either, since there's no rule to keep
pure and separate — just arithmetic simple enough to live directly in the
assembler.

**Contextual: Pre-workout Snack Suggestion** (§14.2: trigger when the gap
between last logged meal and planned workout start exceeds a threshold,
default 3 hours) needed "planned workout start," which nothing in this
repo represented — `PrescribedWorkoutStore` is a reusable template with
no time attached, `WorkoutSessionStore` only records sessions already
completed. New `planned_workout` table (Migration031): deliberately thin
— a scheduled instant plus an optional link to a template, no status or
recurrence, since the trigger only ever needs "the next planned workout
after now." Named snake_case/camelCase like the rest of the
Readiness/Sleep/Notifications domain rather than Training's camelCase
tables, since it's new scheduling support, not one of §5's original
tables.

`NotificationTriggerTimeComputer.shouldSuggestPreWorkoutSnack` deliberately
returns `Bool`, not `Date` like every other function in that enum — the
spec gives this suggestion no lead time and calls it "computed at log
time and at app launch," a live condition re-checked at specific moments,
not something scheduled ahead of a future instant.
`NotificationTriggerAssembler.shouldSuggestPreWorkoutSnack(now:)` reads
`PlannedWorkoutStore.nextUpcoming(after:)` and the most recent logged
meal before `now` (new private `lastLoggedMealTime`, windowed 3 days
back — needed its own `[from, to)` handling distinct from
`usualMealTime`'s: today's own meal must count here, where
`usualMealTime` deliberately excludes it).

31 new tests across `MealReminderSettingsStoreTests` (new, 6),
`PlannedWorkoutStoreTests` (new, 6), `SupplementStoreTests` (+4 reminder
tests), `NotificationTriggerTimeComputerTests` (+5 pure-function tests),
`NotificationTriggerAssemblerTests` (+10: meal reminder resolution,
supplement reminder filtering, pre-workout snack in all four shapes).

Verified on yamal: `swift build` clean, full suite 330/330 Swift Testing
tests pass, zero regressions from either commit. The only test failures
anywhere in the full run (`NutritionBundleImportTests`,
`NutritionDictionaryContractTests` — 15 XCTest cases, "file doesn't
exist") are a pre-existing, unrelated fixture-path gap in the sandboxed
build environment, not caused by this work — confirmed present and
identical before and after both commits, and untouched by anything this
increment changed.

**Still explicitly out of scope**, same as before: `UNUserNotificationCenter`
wiring itself remains iOS/Xcode-only. Multi-hop cycle reordering (flagged
above — closed the next day, see below). No UI for any of this session's
storage — settings screens for meal/supplement reminder times, or a way to
actually create a `planned_workout` row from the app, are separate work;
this increment only built the storage and trigger logic the notification
engine needs.

## 2026-09-18: Multi-hop cycle reordering — anchor-date reconciliation

### Commit `3414294` — `ReadinessCyclePrimaryLinkingService` anchor-date reconciliation

Closes the gap `03de2f2` flagged: a correction that reorders a cycle past
more than its immediate neighbor.

Traced the actual shape of that gap before building anything: `anchorDate`
is a monotonic function of wake time under `DayBoundary.almanac` (§7.1's
fixed 04:00 cutoff), so a correction that *keeps* a cycle's own anchor date
can never cross a fully-established adjacent day's cycle — there's no
calendar day between two consecutive ones to land on. The only way a
correction actually reorders past more than the immediate neighbor is by
moving the wake far enough to land on a *different* anchor date
(`upsertManualWake`) — and when that happens, `link()` was computing a
fresh `anchorDate` and creating/updating a *different* row for it, while
the old row for the previous anchor date was simply abandoned: still
listing the same `primarySleepEpisodeId`, now duplicated across two rows,
and its own neighbor's `cycleEndTimestamp` left stale forever since
nothing ever revisited it. The "walk every affected cycle's neighbors in
turn" framing in `03de2f2`'s own doc comment didn't correspond to a
reachable case — boundary-chain math self-heals in every configuration
that's actually reachable, since rows are never deleted; the orphaned row
was the real, reachable bug.

Fix (confirmed with the user before building, given it reframes what
"multi-hop" actually means here — see `docs/adr/0001-orphaned-readiness-cycle-row-clears-to-bare.md`):
`ReadinessCycleStore.clearToBare(id:)` reverts a row to the same shape
`ensureCycle` produces before classification ever runs.
`ReadinessCycleLinkingService.unlinkLogsFromCycle(cycleId:)` detaches its
logs without relinking them anywhere. `link()` now, before treating
`allCycles()` as ground truth: finds any other row still claiming this
episode as primary under a different anchor date, detaches its logs and
clears it to bare, then repairs whichever cycle used to close against it
(finds that former predecessor fresh, since the orphan's `nil`
`cycleStartTimestamp` now correctly excludes it from `allCycles()`'s
neighbor-finding, and re-closes/relinks it against its new true
successor). The existing predecessor/successor logic for the *current*
cycle's own position is unchanged — it already re-derives neighbors fresh
from `allCycles()` every call, so it "just works" once the orphan is gone.

2 new tests in `ReadinessCyclePrimaryLinkingServiceTests`: the orphaned
row gets cleared and its old neighbor's boundary is preserved
(`correctionAcrossAnchorDateClearsOrphanedRow`); a log inside the
orphan's old window gets picked back up by the neighbor whose window now
extends to cover it (`orphanClearingRescopesLogsToTheExtendedNeighbor`).

Verified via `swift:6.0` in local Docker (Docker Desktop won't mount
`/mnt/kingston` directly — synced the package into a `$HOME`-rooted copy
and ran there; no SPM dependencies, so a plain copy is self-contained).
Full suite 332/332 Swift Testing tests pass (330 prior + 2 new), zero
regressions.

**Still explicitly out of scope**: `UNUserNotificationCenter` wiring and
settings-screen UI remain iOS/Xcode-only, unchanged from before.

## 2026-09-19: Slice 11 status re-verification (correcting a stale build prompt)

A "Slice 11 Build Prompt" handed to a session described the meal/supplement
reminder and contextual pre-workout snack trigger types (§14.2) as still
blocked on a product-decision interview, and Slice 11 as "15% complete."
Both claims were already false by the time that prompt was used: commit
`6496104` (2026-09-18, see above) had already built both trigger types —
`meal_reminder_setting` (Migration029), `supplement_plan.reminderEnabled`/
`reminderMinuteOfDay` (Migration030), and `planned_workout` (Migration031) —
with 31 passing tests. The same prompt also named
`Native/Almanac/HealthKit/HealthSyncService.swift` as an existing
integration point; no such file or `HealthKit/` subdirectory exists. The
real HealthKit code lives at `Native/Almanac/HealthKitProvider.swift`, and
there is no separate sync-service class yet for a scheduler to hook into.

Re-verified on yamal via the native toolchain (`source env.sh && swift
test`, no Docker needed — see the toolchain notes elsewhere in this repo):
full suite **347/347 Swift Testing tests pass, 50 suites, zero failures**
(up from 332; the previously-noted `NutritionBundleImportTests`/
`NutritionDictionaryContractTests` fixture-path failures are gone too).

**Actual remaining scope for Slice 11, unchanged from the 2026-09-18
entries above:** `UNUserNotificationCenter` wiring in
`Native/Almanac/NotificationScheduler.swift` (currently a hydration-only
stub) to consume `NotificationTriggerAssembler`/
`NotificationSuppressionContextAssembler`'s output, its integration into
whatever calls `HealthKitProvider` and into the readiness-cycle callback,
and settings-screen UI for the reminder times/`planned_workout` rows. All
of this is iOS/Xcode-only and cannot be built or verified on yamal.

## 2026-09-19: Slice 12 — `BackupService.restore()`, cycle 1 (happy path only)

`handoff-slices-8-10-12-execution.md` (outer workspace root) proposed
Slices 8/9/10/12; the user picked Slice 12 to drive test-first this
session, scoped to a single confirmed seam: `BackupService.restore(from:)`
restoring a valid, same-schema snapshot into a target database.

Before writing the test, three of that handoff doc's own claims turned
out stale against the actual tree, worth recording since another session
may still be working from it:

- **Migration count.** The doc says "Current migrations: 001–016." Actual:
  `Migrations.swift` registers **001–031** — Migration016 is Slice 4, but
  15 more (Nutrition meal type, BodyComposition/Wellness, Vitals fixes,
  Fasting, religious fasting/Prayer, sleep tracking settings, and more)
  have landed since.
- **Backup format.** The doc describes export as "ZIP format." The actual
  `snapshot(to:)` writes a raw SQLite file via the online backup API
  (`sqlite3_backup_init`/`_step`/`_finish`) plus a `backup_manifest` table
  row in the source DB — there is no ZIP container and no separate
  manifest file. This session's restore implementation targets that real
  format; wrapping it in a ZIP (per BRD §6.18) is a separate, later slice.
- **Migration testing.** The doc says "no migration testing." Actual:
  `MigrationRunnerTests.swift` already covers apply-in-order, idempotency,
  full-rollback-on-failure, duplicate-version rejection, and
  edited/tampered-migration detection — against synthetic migrations, not
  yet an end-to-end real-schema export/restore round trip (which couldn't
  exist until restore did something).

**What changed:** `BackupService.restore(from:)` (previously
`throws -> Never`, unconditionally throwing `.restoreNotImplemented`) now
opens the snapshot file as a `Database` and backs it up into `self.db`
using the existing `Database.backup(into:)` extension in the reverse
direction — the same online-backup mechanism `snapshot()` already uses,
just source and destination swapped. The `.restoreNotImplemented` error
case is removed along with the stub.

Test-first: `testRestoreReplacesTargetContentsWithSnapshot` in
`SyncAndBackupTests.swift` (replacing the now-obsolete
`testRestoreIsExplicitlyUnimplemented`) snapshots a source DB containing
one `sync_anchor` row, restores it over a target DB that already has a
*different* row, and asserts the target ends up with exactly the
snapshot's row — proving restore replaces wholesale rather than merging.
Confirmed red against the `Never`-returning stub, green after the change.
Full suite: 266 XCTest + 347 Swift Testing, zero failures.

**Explicitly out of scope for this slice** (separate future TDD cycles,
per the seam scope confirmed with the user before writing any test):
schema-version mismatch rejection, corrupt/non-SQLite file rejection,
transactional rollback if restore fails partway, HealthKit
de-duplication by `sourceIdentifier` + timestamp, manifest/checksum
validation before applying, and the ZIP container format itself.

Slice 8 was not touched this session — it remains gated on personal-action
items (SFDA email, regional-dish reference material) rather than on
available engineering time. Slices 9 and 10 were picked up later the same
day; see the entry below.

## 2026-09-19: Slices 9 & 10 — schema, stores, and the Insights engine

Continuation of the same session, test-first throughout (red confirmed
against each missing type/table before writing the implementation).
Scoped deliberately to what the handoff doc marks safe to build without
further product sign-off, and to what's buildable on yamal (no UI, no
Xcode/Apple SDK here).

**Slice 9 (Digestion & Urination) — schema only, per the handoff's own
"Schema only for v1" scoping:**

- **Migration032_DigestionSchema** (`Migration032.swift`) creates
  `bowel_movement` and `urination_record`, both indexed on
  `logicalDay`. Both carry a nullable `clinicianEscalationLevel` column
  that nothing writes to yet — BRD §6.3's escalation *wording* needs
  clinician review before ship, and that's a process gate on copy, not on
  the column existing. No escalation-classification logic was written;
  inventing a blood/symptom → escalation-tier mapping without clinical
  sign-off is exactly the "guessing medical wording" the handoff calls
  out as unsafe. Bristol type (1–7) and urination color grade (1–8) are
  plain validated enums (`BristolType`, `UrinationColorGrade`).
- `DigestionStore` and `UrinationStore` (`Sources/AlmanacCore/Digestion/`):
  log + read-by-id + read-by-logical-day, mirroring `SorenessLogStore`'s
  shape. 5 new tests across `DigestionStoreTests.swift` and
  `UrinationStoreTests.swift`.
- UI (quick-entry screens, color/Bristol pickers) is explicitly deferred —
  it's SwiftUI, needs Xcode, and the handoff lists it under
  "pre-App-Store hardening" alongside final medical wording anyway.

**Slice 10 (Insights) — engine + schema, UI deferred:**

- Three pure-logic engines in `Sources/AlmanacCore/Insights/`:
  - `CorrelationEngine.pearson(_:minimumSampleSize:)` — Pearson r with a
    14-sample floor (BRD's own "14+ days of paired data" example) below
    which it returns `.insufficientData` rather than a number — the
    "Limited/insufficient state" guardrail from BRD §6.15. Zero-variance
    inputs return `r = 0`, not NaN. 4 tests: perfect positive/negative
    correlation against hand-computable series, the zero-variance edge
    case, and the insufficient-sample gate.
  - `TrendEngine.snapshot(of:)` — average/min/max plus an up/down/flat
    direction from comparing the older half of the series to the newer
    half (steadier than first-vs-last against one noisy point). 4 tests.
  - `AchievementEngine.badges(for:)` — the five legacy badges from the
    superseded BRD ≤ v1.5 §6.16 (steps, high load, fasted day, nutrition
    targets, perfect log) as a pure function over a
    `DailyAchievementInputs` struct. This remains as legacy core data, not
    a v1.6 product surface; the current calendar is Activity Rings §6.16.
    `isPerfectLog` is taken as a given boolean, not computed here — the
    handoff explicitly leaves "all Wellness data filled in, or all
    recommended entries logged?" as an open, undecided question, and this
    session isn't picking an answer on the doc's behalf. 4 tests.
- Schema: **Migration033_InsightsSchema** creates `correlation_pair`,
  `trend_snapshot`, `achievement_record` (all three named and shaped per
  the handoff's own schema sketch). `correlation_pair.pValue` is nullable
  and unpopulated — `CorrelationEngine` computes `r` and a sample size,
  not a p-value, so the column exists without a fabricated statistic
  behind it.
- `TrendSnapshotStore`, `CorrelationPairStore`, `AchievementRecordStore`
  persist each engine's output, upsert semantics (recomputing a
  metric/pair/day replaces its prior row rather than accumulating history
  — matches BRD §6.17's "recalculates on edit" for achievements). 6 tests
  in `InsightsStoresTests.swift`.
- Trend/correlation *query building* (pulling the actual paired series out
  of `ReadinessRecordStore`, sleep, steps, etc.) was not built — the
  handoff's sequencing question ("build engine now, defer complex UI
  until Slice 2/4 UI lands") only asked for the engine and schema at this
  stage, and wiring real queries is naturally scoped with whatever screen
  first consumes them.

Full suite after both slices: 266 XCTest + **370 Swift Testing** (up from
347; +23 across Slices 9 and 10), zero failures.

**Still gated on personal-action items, unchanged:** Slice 8 (SFDA email,
dish reference material); final Slice 9 medical wording and clinician
review; Slice 10's correlation-approach sign-off (this session proceeded
on the handoff's own stated recommendation, Option A/Pearson, since it
was already a concrete default, not an open question); Slice 10 Insights
UI and real metric-query wiring, deferred alongside Slice 2/4 UI per the
handoff's sequencing note. The former Slice 10 achievement-calendar
surface is superseded by Activity Rings Calendar and is no longer part of
that UI scope.
