# Almanac body figure: design (approved by owner, 25 Dec 2026)

Nothing is built. Lines marked [Claude's call] were proposed by Claude and approved with the design.

## Why
People want to see their body change over a diet or training period. Most will not share photos, for privacy, and photos would slow the app.

## Goal
A grey, headless shop-dummy figure (neck kept) that mirrors the user's measurements and shows change between dates.

## Non-goals (version 1)
Photos or camera scanning; a realistic likeness; "what if" previews; medical interpretation.

## Failure
A figure that shows change the user did not have, or passes an estimate off as a measurement.

## Screen
- Bottom of Body circumferences. Recent entries above are cut to the last 3 plus "See all".
- Label: "This figure is an estimate, not an accurate picture of your body."
- Date slider. Pick two dates to see each part's difference in cm.
- Outline of the older body (the earlier picked date), off by default.
- Symmetrical by default (average of sides); a switch shows real left and right. [Claude's call] With only one side logged, both use it.
- Tap a part to see its value and date, or log it. Same logical day (04:00 rollover) is a correction; a later day is a new reading. [Claude's call] Apple Health entries are never overwritten; a manual reading is added.
- [Claude's call] Every part is reachable without tapping the 3D figure; strings in English and Arabic.

## Parts
Neck, shoulders (measured around), chest, waist, hips, arm, forearm, thigh, calf. Shoulders and forearm are new built-in points; arm, thigh and forearm have sides. Custom points do not change the figure. [Claude's call] Readings in an existing custom point called "forearm" or "shoulders" move into the built-in point.

## Starting shape
- Male or female from the profile, plus one body type: Lean, Average, Muscular, Skinny fat, Higher body fat, Much higher body fat.
- Setup asks for every measurement; any can be skipped.
- Skipped parts are estimated from sex, height, weight and body type, drawn lighter grey.
- [Claude's call] If sex, height or weight is missing, ask for it before showing the figure.
- On a date, an unmeasured part keeps its last known value and shows that date. Before its first reading it is estimated using the weight at that date.

## Body type changes
- The type changes only when the user accepts; body fat % never changes the shape by itself.
- The app asks after a lasting change (average of 3+ readings over about 4 weeks). A dramatic single change (5+ points) needs a second reading first. The user picks the new type.
- [Claude's call] "Lasting change" = that average is 5+ points from the value when the type was last chosen. After "keep my type", compare from the new value.
- Gentle wording, e.g. "That's quite a change. Want to check it with another reading in a day or two?"
- Reminder to log every 3 months. [Claude's call] Counted from the last circumference reading.

## Approaches considered
| Approach | For | Against |
|---|---|---|
| A. Adapt a MakeHuman body (assets CC0) | Looks human | Tuning shape controls to centimetres |
| B. Draw our own mannequin in code | No third-party licence; direct control of sizes; preferred look | Body types harder to show |
| C. License SMPL (from EUR 1,500 a year) | Likely most realistic | Recurring fee |

Chosen: B. First a throwaway test on the owner's iPhone where only waist and chest change. A is the backup if it looks wrong.

## Constraints
- Swift / SwiftUI, iOS 17+, on-device only, additive migrations.
- ANSUR II (public US Army body measurements) is the candidate source for estimates. It does not represent civilians or Saudi users. Confirm terms before shipping.
- Performance on a real iPhone is untested.

## Left to the builder
3D framework, mesh generation, estimation formulas, data storage.
