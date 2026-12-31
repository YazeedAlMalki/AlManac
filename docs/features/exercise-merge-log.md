# Exercise merge log

Written by `tools/exercises` (`python3 -m almanac_exercises build`); do not edit by hand.
Sources: free-exercise-db `f00c92c7dcf1`, wger `8f72cb2feba9`, and the 302 workout-guide rows already shipped.

Rule (owner, 2026-10-19): one record per real exercise. Rows are matched on the name (normalised: case, plurals, equipment words, `push-up`/`pushup`…) plus muscle group plus equipment. Equal names are **same**; a name overlap of 0.75 or more is **unsure** and is merged too, unless the names differ by a word that makes a different variation (incline, seated, weighted, one-arm…). Every source's fields are kept on the record, tagged with the source; where they disagree both values are kept and listed under Conflicts.

| | Count |
|---|---:|
| workout-guide rows | 302 |
| free-exercise-db rows | 876 |
| wger rows | 872 |
| new records shipped | 138 |
| merges into workout-guide rows | 132 |
| records with more than one source | 152 |
| records with a conflict | 30 |
| held (no graphic) | 679 |
| hidden (no allowed picture) | 645 |
| workout-guide pairs kept apart | 0 |
| pictures shipped | 440 |
| picture bytes | 4767856 |
| largest picture bytes | 20517 |

## Conflicts

Both values are kept. The record shows its base row's value until the owner says otherwise.

| Record | Field | Values |
|---|---|---|
| `workout-guide:exercise-deadlift` | primaryMuscle | Lats (wger:184); Lower Back (free-exercise-db:Barbell_Deadlift); Posterior Chain (workout-guide:exercise-deadlift) |
| `workout-guide:exercise-shrug` | primaryMuscle | Traps (free-exercise-db:Barbell_Shrug); Upper Back (workout-guide:exercise-shrug) |
| `workout-guide:exercise-squat` | primaryMuscle | Hamstrings (wger:1627); Quads (workout-guide:exercise-squat, free-exercise-db:Barbell_Squat, wger:615) |
| `workout-guide:exercise-dumbbell-bent-over-row` | primaryMuscle | Lats (wger:81); Upper Back (free-exercise-db:Bent_Over_Two-Dumbbell_Row) |
| `workout-guide:exercise-bodyweight-squat` | primaryMuscle | Glutes (wger:1315); Quads (workout-guide:exercise-bodyweight-squat, free-exercise-db:Bodyweight_Squat, wger:1312) |
| `workout-guide:exercise-cable-rear-delt-fly` | primaryMuscle | Rear Delts (workout-guide:exercise-cable-rear-delt-fly); Shoulders (free-exercise-db:Cable_Rear_Delt_Fly, wger:822) |
| `free-exercise-db:Dumbbell_Rear_Lunge` | primaryMuscle | Glutes (wger:1651); Quads (free-exercise-db:Dumbbell_Rear_Lunge) |
| `workout-guide:exercise-dumbbell-shrug` | primaryMuscle | Traps (free-exercise-db:Dumbbell_Shrug); Upper Back (workout-guide:exercise-dumbbell-shrug) |
| `workout-guide:exercise-front-squat` | primaryMuscle | Glutes (wger:257); Quads (workout-guide:exercise-front-squat, free-exercise-db:Front_Barbell_Squat) |
| `workout-guide:exercise-leg-press` | primaryMuscle | Hamstrings (wger:371); Quads (workout-guide:exercise-leg-press, free-exercise-db:Leg_Press) |
| `workout-guide:exercise-one-arm-dumbbell-row` | primaryMuscle | Lats (wger:1701); Upper Back (free-exercise-db:One-Arm_Dumbbell_Row) |
| `workout-guide:exercise-reverse-curl` | primaryMuscle | Biceps (free-exercise-db:Reverse_Barbell_Curl, wger:495); Forearms (workout-guide:exercise-reverse-curl) |
| `workout-guide:exercise-reverse-hyperextension` | primaryMuscle | Glutes (workout-guide:exercise-reverse-hyperextension); Hamstrings (free-exercise-db:Reverse_Hyperextension) |
| `workout-guide:exercise-scapular-pull-up` | primaryMuscle | Lats (workout-guide:exercise-scapular-pull-up); Traps (free-exercise-db:Scapular_Pull-Up) |
| `workout-guide:exercise-seated-row` | primaryMuscle | Lats (wger:921); Upper Back (free-exercise-db:Seated_Cable_Rows) |
| `workout-guide:exercise-smith-machine-squat` | primaryMuscle | Glutes (wger:1747); Quads (workout-guide:exercise-smith-machine-squat, free-exercise-db:Smith_Machine_Squat) |
| `workout-guide:exercise-split-squat` | primaryMuscle | Hamstrings (free-exercise-db:Split_Squats); Quads (workout-guide:exercise-split-squat) |
| `workout-guide:exercise-sumo-deadlift` | primaryMuscle | Hamstrings (free-exercise-db:Sumo_Deadlift); Posterior Chain (workout-guide:exercise-sumo-deadlift); Quads (wger:630) |
| `workout-guide:exercise-superman` | primaryMuscle | Glutes (wger:636); Lower Back (workout-guide:exercise-superman, free-exercise-db:Superman) |
| `free-exercise-db:T-Bar_Row_with_Handle` | primaryMuscle | Lats (wger:919); Upper Back (free-exercise-db:T-Bar_Row_with_Handle) |
| `workout-guide:exercise-trap-bar-deadlift` | primaryMuscle | Posterior Chain (workout-guide:exercise-trap-bar-deadlift); Quads (free-exercise-db:Trap_Bar_Deadlift) |
| `workout-guide:exercise-worlds-greatest-stretch` | primaryMuscle | Hamstrings (free-exercise-db:Worlds_Greatest_Stretch); Mobility (workout-guide:exercise-worlds-greatest-stretch) |
| `workout-guide:exercise-reverse-snow-angel` | primaryMuscle | Traps (wger:1215); Upper Back (workout-guide:exercise-reverse-snow-angel) |
| `workout-guide:exercise-jumping-jack` | primaryMuscle | Calves (wger:1316, wger:1669); Quads (wger:320, wger:1314) |
| `workout-guide:exercise-torso-twist-stretch` | primaryMuscle | Core (wger:1377); Mobility (workout-guide:exercise-torso-twist-stretch) |
| `workout-guide:exercise-cossack-squat` | primaryMuscle | Glutes (wger:1407); Quads (workout-guide:exercise-cossack-squat) |
| `workout-guide:exercise-wall-sit` | primaryMuscle | Glutes (wger:1408); Quads (workout-guide:exercise-wall-sit) |
| `workout-guide:exercise-dumbbell-romanian-deadlift` | primaryMuscle | Glutes (wger:1750); Hamstrings (workout-guide:exercise-dumbbell-romanian-deadlift, wger:1652) |
| `workout-guide:exercise-belt-squat` | primaryMuscle | Glutes (wger:1935); Quads (workout-guide:exercise-belt-squat) |
| `workout-guide:exercise-pistol-squat` | primaryMuscle | Hamstrings (wger:456); Quads (workout-guide:exercise-pistol-squat) |

## Merges

| Record | Members (name) | Matches |
|---|---|---|
| `workout-guide:exercise-arm-circles` | `free-exercise-db:Arm_Circles` Arm Circles<br>`workout-guide:exercise-arm-circles` Arm Circles | same 1.0: `workout-guide:exercise-arm-circles` ~ `free-exercise-db:Arm_Circles` |
| `workout-guide:exercise-arnold-press` | `free-exercise-db:Arnold_Dumbbell_Press` Arnold Dumbbell Press<br>`workout-guide:exercise-arnold-press` Arnold Press | same 1.0: `workout-guide:exercise-arnold-press` ~ `free-exercise-db:Arnold_Dumbbell_Press` |
| `free-exercise-db:Barbell_Ab_Rollout` | `free-exercise-db:Barbell_Ab_Rollout` Barbell Ab Rollout<br>`wger:41` Barbell Ab Rollout | same 1.0: `free-exercise-db:Barbell_Ab_Rollout` ~ `wger:41` |
| `workout-guide:exercise-bench-press` | `free-exercise-db:Barbell_Bench_Press_-_Medium_Grip` Barbell Bench Press - Medium Grip<br>`wger:1295` Barbell Bench Press - NB<br>`wger:73` Bench Press<br>`workout-guide:exercise-bench-press` Bench Press | same 1.0: `workout-guide:exercise-bench-press` ~ `free-exercise-db:Barbell_Bench_Press_-_Medium_Grip`<br>unsure 0.67: `workout-guide:exercise-bench-press` ~ `wger:1295`<br>same 1.0: `workout-guide:exercise-bench-press` ~ `wger:73` |
| `workout-guide:exercise-ez-bar-curl` | `free-exercise-db:Barbell_Curl` Barbell Curl<br>`workout-guide:exercise-ez-bar-curl` EZ-Bar Curl | same 1.0: `workout-guide:exercise-ez-bar-curl` ~ `free-exercise-db:Barbell_Curl` |
| `workout-guide:exercise-deadlift` | `free-exercise-db:Barbell_Deadlift` Barbell Deadlift<br>`wger:184` Deadlifts<br>`workout-guide:exercise-deadlift` Deadlift | same 1.0: `workout-guide:exercise-deadlift` ~ `free-exercise-db:Barbell_Deadlift`<br>same 1.0: `workout-guide:exercise-deadlift` ~ `wger:184` |
| `workout-guide:exercise-barbell-glute-bridge` | `free-exercise-db:Barbell_Glute_Bridge` Barbell Glute Bridge<br>`workout-guide:exercise-barbell-glute-bridge` Barbell Glute Bridge | same 1.0: `workout-guide:exercise-barbell-glute-bridge` ~ `free-exercise-db:Barbell_Glute_Bridge` |
| `free-exercise-db:Barbell_Hack_Squat` | `free-exercise-db:Barbell_Hack_Squat` Barbell Hack Squat<br>`wger:43` Barbell Hack Squats | same 1.0: `free-exercise-db:Barbell_Hack_Squat` ~ `wger:43` |
| `workout-guide:exercise-hip-thrust` | `free-exercise-db:Barbell_Hip_Thrust` Barbell Hip Thrust<br>`wger:294` Hip Thrust<br>`wger:901` Barbell Hip Thrust<br>`workout-guide:exercise-hip-thrust` Hip Thrust | same 1.0: `workout-guide:exercise-hip-thrust` ~ `free-exercise-db:Barbell_Hip_Thrust`<br>same 1.0: `workout-guide:exercise-hip-thrust` ~ `wger:294`<br>same 1.0: `workout-guide:exercise-hip-thrust` ~ `wger:901` |
| `workout-guide:exercise-incline-bench-press` | `free-exercise-db:Barbell_Incline_Bench_Press_-_Medium_Grip` Barbell Incline Bench Press - Medium Grip<br>`wger:538` Incline Bench Press - Barbell<br>`wger:539` Incline Bench Press - MP<br>`workout-guide:exercise-incline-bench-press` Incline Bench Press | same 1.0: `workout-guide:exercise-incline-bench-press` ~ `free-exercise-db:Barbell_Incline_Bench_Press_-_Medium_Grip`<br>same 1.0: `workout-guide:exercise-incline-bench-press` ~ `wger:538`<br>unsure 0.75: `workout-guide:exercise-incline-bench-press` ~ `wger:539` |
| `workout-guide:exercise-shrug` | `free-exercise-db:Barbell_Shrug` Barbell Shrug<br>`workout-guide:exercise-shrug` Barbell Shrug | same 1.0: `workout-guide:exercise-shrug` ~ `free-exercise-db:Barbell_Shrug` |
| `workout-guide:exercise-squat` | `free-exercise-db:Barbell_Squat` Barbell Squat<br>`wger:1627` Barbell squat<br>`wger:1805` Barbell Squat<br>`wger:615` Squats<br>`workout-guide:exercise-squat` Squat | same 1.0: `workout-guide:exercise-squat` ~ `free-exercise-db:Barbell_Squat`<br>same 1.0: `workout-guide:exercise-squat` ~ `wger:1627`<br>same 1.0: `workout-guide:exercise-squat` ~ `wger:1805`<br>same 1.0: `workout-guide:exercise-squat` ~ `wger:615` |
| `workout-guide:exercise-bench-dip` | `free-exercise-db:Bench_Dips` Bench Dips<br>`workout-guide:exercise-bench-dip` Bench Dip | same 1.0: `workout-guide:exercise-bench-dip` ~ `free-exercise-db:Bench_Dips` |
| `workout-guide:exercise-dumbbell-bent-over-row` | `free-exercise-db:Bent_Over_Two-Dumbbell_Row` Bent Over Two-Dumbbell Row<br>`wger:81` Bent Over Dumbbell Rows<br>`workout-guide:exercise-dumbbell-bent-over-row` Dumbbell Bent Over Row | unsure 0.75: `workout-guide:exercise-dumbbell-bent-over-row` ~ `free-exercise-db:Bent_Over_Two-Dumbbell_Row`<br>same 1.0: `workout-guide:exercise-dumbbell-bent-over-row` ~ `wger:81` |
| `workout-guide:exercise-bodyweight-squat` | `free-exercise-db:Bodyweight_Squat` Bodyweight Squat<br>`wger:1312` Bodyweight Squat HD<br>`wger:1315` Bodyweight Squat HD<br>`workout-guide:exercise-bodyweight-squat` Bodyweight Squat | same 1.0: `workout-guide:exercise-bodyweight-squat` ~ `free-exercise-db:Bodyweight_Squat`<br>same 1.0: `wger:1312` ~ `wger:1315`<br>unsure 0.67: `workout-guide:exercise-bodyweight-squat` ~ `wger:1312` |
| `workout-guide:exercise-cable-crunch` | `free-exercise-db:Cable_Crunch` Cable Crunch<br>`wger:173` Crunches With Cable<br>`workout-guide:exercise-cable-crunch` Cable Crunch | same 1.0: `workout-guide:exercise-cable-crunch` ~ `free-exercise-db:Cable_Crunch`<br>same 1.0: `workout-guide:exercise-cable-crunch` ~ `wger:173` |
| `workout-guide:exercise-rope-hammer-curl` | `free-exercise-db:Cable_Hammer_Curls_-_Rope_Attachment` Cable Hammer Curls - Rope Attachment<br>`workout-guide:exercise-rope-hammer-curl` Rope Hammer Curl | unsure 0.75: `workout-guide:exercise-rope-hammer-curl` ~ `free-exercise-db:Cable_Hammer_Curls_-_Rope_Attachment` |
| `free-exercise-db:Cable_One_Arm_Tricep_Extension` | `free-exercise-db:Cable_One_Arm_Tricep_Extension` Cable One Arm Tricep Extension<br>`wger:803` One Arm Triceps Extensions on Cable | same 1.0: `free-exercise-db:Cable_One_Arm_Tricep_Extension` ~ `wger:803` |
| `workout-guide:exercise-cable-rear-delt-fly` | `free-exercise-db:Cable_Rear_Delt_Fly` Cable Rear Delt Fly<br>`wger:822` Cable Rear Delt Fly<br>`workout-guide:exercise-cable-rear-delt-fly` Cable Rear Delt Fly | same 1.0: `workout-guide:exercise-cable-rear-delt-fly` ~ `free-exercise-db:Cable_Rear_Delt_Fly`<br>same 1.0: `workout-guide:exercise-cable-rear-delt-fly` ~ `wger:822` |
| `workout-guide:exercise-leg-press-calf-raise` | `free-exercise-db:Calf_Press_On_The_Leg_Press_Machine` Calf Press On The Leg Press Machine<br>`wger:146` Calf Press Using Leg Press Machine<br>`workout-guide:exercise-leg-press-calf-raise` Leg Press Calf Raise | same 1.0: `free-exercise-db:Calf_Press_On_The_Leg_Press_Machine` ~ `wger:146`<br>unsure 0.75: `workout-guide:exercise-leg-press-calf-raise` ~ `free-exercise-db:Calf_Press_On_The_Leg_Press_Machine` |
| `workout-guide:exercise-childs-pose` | `free-exercise-db:Childs_Pose` Child's Pose<br>`wger:1002` Child's pose<br>`workout-guide:exercise-childs-pose` Child's Pose | same 1.0: `workout-guide:exercise-childs-pose` ~ `free-exercise-db:Childs_Pose`<br>same 1.0: `workout-guide:exercise-childs-pose` ~ `wger:1002` |
| `free-exercise-db:Chin-Up` | `free-exercise-db:Chin-Up` Chin-Up<br>`wger:152` Chin Up<br>`wger:154` Chin-ups | same 1.0: `free-exercise-db:Chin-Up` ~ `wger:152`<br>same 1.0: `free-exercise-db:Chin-Up` ~ `wger:154` |
| `workout-guide:exercise-close-grip-bench-press` | `free-exercise-db:Close-Grip_Barbell_Bench_Press` Close-Grip Barbell Bench Press<br>`wger:1897` Close-Grip Bench Press<br>`workout-guide:exercise-close-grip-bench-press` Close-Grip Bench Press | same 1.0: `workout-guide:exercise-close-grip-bench-press` ~ `free-exercise-db:Close-Grip_Barbell_Bench_Press`<br>same 1.0: `workout-guide:exercise-close-grip-bench-press` ~ `wger:1897` |
| `workout-guide:exercise-concentration-curl` | `free-exercise-db:Concentration_Curls` Concentration Curls<br>`wger:1649` Concentration Curl<br>`wger:202` Dumbbell Concentration Curl<br>`workout-guide:exercise-concentration-curl` Concentration Curl | same 1.0: `workout-guide:exercise-concentration-curl` ~ `free-exercise-db:Concentration_Curls`<br>same 1.0: `workout-guide:exercise-concentration-curl` ~ `wger:1649`<br>same 1.0: `workout-guide:exercise-concentration-curl` ~ `wger:202` |
| `free-exercise-db:Cross_Body_Hammer_Curl` | `free-exercise-db:Cross_Body_Hammer_Curl` Cross Body Hammer Curl<br>`wger:1502` DB Cross Body Hammer Curls | same 1.0: `free-exercise-db:Cross_Body_Hammer_Curl` ~ `wger:1502` |
| `workout-guide:exercise-crunch` | `free-exercise-db:Crunches` Crunches<br>`wger:1319` Crunches HD<br>`wger:167` Crunches<br>`workout-guide:exercise-crunch` Crunch | same 1.0: `workout-guide:exercise-crunch` ~ `free-exercise-db:Crunches`<br>unsure 0.5: `workout-guide:exercise-crunch` ~ `wger:1319`<br>same 1.0: `workout-guide:exercise-crunch` ~ `wger:167` |
| `workout-guide:exercise-dead-bug` | `free-exercise-db:Dead_Bug` Dead Bug<br>`workout-guide:exercise-dead-bug` Dead Bug | same 1.0: `workout-guide:exercise-dead-bug` ~ `free-exercise-db:Dead_Bug` |
| `workout-guide:exercise-decline-bench-press` | `free-exercise-db:Decline_Barbell_Bench_Press` Decline Barbell Bench Press<br>`wger:185` Decline Bench Press Barbell<br>`workout-guide:exercise-decline-bench-press` Decline Bench Press | same 1.0: `workout-guide:exercise-decline-bench-press` ~ `free-exercise-db:Decline_Barbell_Bench_Press`<br>same 1.0: `workout-guide:exercise-decline-bench-press` ~ `wger:185` |
| `free-exercise-db:Decline_Dumbbell_Bench_Press` | `free-exercise-db:Decline_Dumbbell_Bench_Press` Decline Dumbbell Bench Press<br>`wger:186` Decline Bench Press Dumbbell | same 1.0: `free-exercise-db:Decline_Dumbbell_Bench_Press` ~ `wger:186` |
| `workout-guide:exercise-decline-push-up` | `free-exercise-db:Decline_Push-Up` Decline Push-Up<br>`wger:1112` Push-Ups | Decline<br>`wger:188` Decline Pushups<br>`workout-guide:exercise-decline-push-up` Decline Push-up | same 1.0: `workout-guide:exercise-decline-push-up` ~ `free-exercise-db:Decline_Push-Up`<br>same 1.0: `workout-guide:exercise-decline-push-up` ~ `wger:1112`<br>same 1.0: `workout-guide:exercise-decline-push-up` ~ `wger:188` |
| `workout-guide:exercise-chest-dip` | `free-exercise-db:Dips_-_Chest_Version` Dips - Chest Version<br>`workout-guide:exercise-chest-dip` Chest Dip | unsure 0.67: `workout-guide:exercise-chest-dip` ~ `free-exercise-db:Dips_-_Chest_Version` |
| `workout-guide:exercise-donkey-calf-raise` | `free-exercise-db:Donkey_Calf_Raises` Donkey Calf Raises<br>`workout-guide:exercise-donkey-calf-raise` Donkey Calf Raise | same 1.0: `workout-guide:exercise-donkey-calf-raise` ~ `free-exercise-db:Donkey_Calf_Raises` |
| `workout-guide:exercise-drag-curl` | `free-exercise-db:Drag_Curl` Drag Curl<br>`workout-guide:exercise-drag-curl` Drag Curl | same 1.0: `workout-guide:exercise-drag-curl` ~ `free-exercise-db:Drag_Curl` |
| `workout-guide:exercise-dumbbell-bench-press` | `free-exercise-db:Dumbbell_Bench_Press` Dumbbell Bench Press<br>`wger:1676` Dumbbell Bench Press<br>`workout-guide:exercise-dumbbell-bench-press` Dumbbell Bench Press | same 1.0: `workout-guide:exercise-dumbbell-bench-press` ~ `free-exercise-db:Dumbbell_Bench_Press`<br>same 1.0: `workout-guide:exercise-dumbbell-bench-press` ~ `wger:1676` |
| `workout-guide:exercise-bicep-curl` | `free-exercise-db:Dumbbell_Bicep_Curl` Dumbbell Bicep Curl<br>`wger:92` Biceps Curls With Dumbbell<br>`workout-guide:exercise-bicep-curl` Bicep Curl | same 1.0: `workout-guide:exercise-bicep-curl` ~ `free-exercise-db:Dumbbell_Bicep_Curl`<br>same 1.0: `workout-guide:exercise-bicep-curl` ~ `wger:92` |
| `workout-guide:exercise-dumbbell-fly` | `free-exercise-db:Dumbbell_Flyes` Dumbbell Flyes<br>`workout-guide:exercise-dumbbell-fly` Dumbbell Fly | same 1.0: `workout-guide:exercise-dumbbell-fly` ~ `free-exercise-db:Dumbbell_Flyes` |
| `free-exercise-db:Dumbbell_Rear_Lunge` | `free-exercise-db:Dumbbell_Rear_Lunge` Dumbbell Rear Lunge<br>`wger:1651` Dumbbell Rear Lunge | same 1.0: `free-exercise-db:Dumbbell_Rear_Lunge` ~ `wger:1651` |
| `free-exercise-db:Dumbbell_Shoulder_Press` | `free-exercise-db:Dumbbell_Shoulder_Press` Dumbbell Shoulder Press<br>`wger:1337` Shoulder Press (Dumbbell) | same 1.0: `free-exercise-db:Dumbbell_Shoulder_Press` ~ `wger:1337` |
| `workout-guide:exercise-dumbbell-shrug` | `free-exercise-db:Dumbbell_Shrug` Dumbbell Shrug<br>`workout-guide:exercise-dumbbell-shrug` Dumbbell Shrug | same 1.0: `workout-guide:exercise-dumbbell-shrug` ~ `free-exercise-db:Dumbbell_Shrug` |
| `workout-guide:exercise-dumbbell-side-bend` | `free-exercise-db:Dumbbell_Side_Bend` Dumbbell Side Bend<br>`wger:1650` Dumbbell Side Bend<br>`wger:556` Side Bends on Machine<br>`workout-guide:exercise-dumbbell-side-bend` Dumbbell Side Bend | same 1.0: `workout-guide:exercise-dumbbell-side-bend` ~ `free-exercise-db:Dumbbell_Side_Bend`<br>same 1.0: `workout-guide:exercise-dumbbell-side-bend` ~ `wger:1650`<br>same 1.0: `workout-guide:exercise-dumbbell-side-bend` ~ `wger:556` |
| `workout-guide:exercise-step-up` | `free-exercise-db:Dumbbell_Step_Ups` Dumbbell Step Ups<br>`workout-guide:exercise-step-up` Step-Up | same 1.0: `workout-guide:exercise-step-up` ~ `free-exercise-db:Dumbbell_Step_Ups` |
| `workout-guide:exercise-front-squat` | `free-exercise-db:Front_Barbell_Squat` Front Barbell Squat<br>`wger:257` Front Squats<br>`workout-guide:exercise-front-squat` Front Squat | same 1.0: `workout-guide:exercise-front-squat` ~ `free-exercise-db:Front_Barbell_Squat`<br>same 1.0: `workout-guide:exercise-front-squat` ~ `wger:257` |
| `workout-guide:exercise-cable-front-raise` | `free-exercise-db:Front_Cable_Raise` Front Cable Raise<br>`wger:1731` Front Raise (Cable)<br>`workout-guide:exercise-cable-front-raise` Cable Front Raise | same 1.0: `workout-guide:exercise-cable-front-raise` ~ `free-exercise-db:Front_Cable_Raise`<br>same 1.0: `workout-guide:exercise-cable-front-raise` ~ `wger:1731` |
| `workout-guide:exercise-front-raise` | `free-exercise-db:Front_Dumbbell_Raise` Front Dumbbell Raise<br>`workout-guide:exercise-front-raise` Front Raise | same 1.0: `workout-guide:exercise-front-raise` ~ `free-exercise-db:Front_Dumbbell_Raise` |
| `workout-guide:exercise-plate-front-raise` | `free-exercise-db:Front_Plate_Raise` Front Plate Raise<br>`wger:254` Front Raises with Plates<br>`wger:827` Front Plate Raise<br>`workout-guide:exercise-plate-front-raise` Plate Front Raise | same 1.0: `workout-guide:exercise-plate-front-raise` ~ `free-exercise-db:Front_Plate_Raise`<br>same 1.0: `workout-guide:exercise-plate-front-raise` ~ `wger:254`<br>same 1.0: `workout-guide:exercise-plate-front-raise` ~ `wger:827` |
| `workout-guide:exercise-good-morning` | `free-exercise-db:Good_Morning` Good Morning<br>`wger:268` Good Mornings<br>`workout-guide:exercise-good-morning` Good Morning | same 1.0: `workout-guide:exercise-good-morning` ~ `free-exercise-db:Good_Morning`<br>same 1.0: `workout-guide:exercise-good-morning` ~ `wger:268` |
| `workout-guide:exercise-hack-squat` | `free-exercise-db:Hack_Squat` Hack Squat<br>`wger:1414` Hack Squats<br>`workout-guide:exercise-hack-squat` Hack Squat | same 1.0: `workout-guide:exercise-hack-squat` ~ `free-exercise-db:Hack_Squat`<br>same 1.0: `workout-guide:exercise-hack-squat` ~ `wger:1414` |
| `workout-guide:exercise-hammer-curl` | `free-exercise-db:Hammer_Curls` Hammer Curls<br>`wger:1932` Hammer Curl<br>`wger:272` Hammer Curls<br>`workout-guide:exercise-hammer-curl` Hammer Curl | same 1.0: `workout-guide:exercise-hammer-curl` ~ `free-exercise-db:Hammer_Curls`<br>same 1.0: `workout-guide:exercise-hammer-curl` ~ `wger:1932`<br>same 1.0: `workout-guide:exercise-hammer-curl` ~ `wger:272` |
| `workout-guide:exercise-hamstring-stretch` | `free-exercise-db:Hamstring_Stretch` Hamstring Stretch<br>`workout-guide:exercise-hamstring-stretch` Hamstring Stretch | same 1.0: `workout-guide:exercise-hamstring-stretch` ~ `free-exercise-db:Hamstring_Stretch` |
| `workout-guide:exercise-handstand-push-up` | `free-exercise-db:Handstand_Push-Ups` Handstand Push-Ups<br>`wger:907` Handstand Push Up<br>`workout-guide:exercise-handstand-push-up` Handstand Push-up | same 1.0: `workout-guide:exercise-handstand-push-up` ~ `free-exercise-db:Handstand_Push-Ups`<br>same 1.0: `workout-guide:exercise-handstand-push-up` ~ `wger:907` |
| `workout-guide:exercise-hanging-leg-raise` | `free-exercise-db:Hanging_Leg_Raise` Hanging Leg Raise<br>`wger:283` Hanging Leg Raises<br>`workout-guide:exercise-hanging-leg-raise` Hanging Leg Raise | same 1.0: `workout-guide:exercise-hanging-leg-raise` ~ `free-exercise-db:Hanging_Leg_Raise`<br>same 1.0: `workout-guide:exercise-hanging-leg-raise` ~ `wger:283` |
| `workout-guide:exercise-incline-cable-fly` | `free-exercise-db:Incline_Cable_Flye` Incline Cable Flye<br>`workout-guide:exercise-incline-cable-fly` Incline Cable Fly | same 1.0: `workout-guide:exercise-incline-cable-fly` ~ `free-exercise-db:Incline_Cable_Flye` |
| `workout-guide:exercise-incline-dumbbell-curl` | `free-exercise-db:Incline_Dumbbell_Curl` Incline Dumbbell Curl<br>`wger:204` Dumbbell Incline Curl<br>`workout-guide:exercise-incline-dumbbell-curl` Incline Dumbbell Curl | same 1.0: `workout-guide:exercise-incline-dumbbell-curl` ~ `free-exercise-db:Incline_Dumbbell_Curl`<br>same 1.0: `workout-guide:exercise-incline-dumbbell-curl` ~ `wger:204` |
| `free-exercise-db:Incline_Dumbbell_Flyes` | `free-exercise-db:Incline_Dumbbell_Flyes` Incline Dumbbell Flyes<br>`wger:1643` Dumbbell Incline Fly<br>`wger:308` Incline Dumbbell Fly | same 1.0: `free-exercise-db:Incline_Dumbbell_Flyes` ~ `wger:308`<br>same 1.0: `free-exercise-db:Incline_Dumbbell_Flyes` ~ `wger:1643` |
| `workout-guide:exercise-incline-dumbbell-press` | `free-exercise-db:Incline_Dumbbell_Press` Incline Dumbbell Press<br>`wger:1277` Incline Dumbbell Press<br>`workout-guide:exercise-incline-dumbbell-press` Incline Dumbbell Press | same 1.0: `workout-guide:exercise-incline-dumbbell-press` ~ `free-exercise-db:Incline_Dumbbell_Press`<br>same 1.0: `workout-guide:exercise-incline-dumbbell-press` ~ `wger:1277` |
| `workout-guide:exercise-incline-push-up` | `free-exercise-db:Incline_Push-Up` Incline Push-Up<br>`free-exercise-db:Incline_Push-Up_Medium` Incline Push-Up Medium<br>`wger:1111` Push-Ups | Incline<br>`wger:313` Incline Push up<br>`workout-guide:exercise-incline-push-up` Incline Push-up | same 1.0: `workout-guide:exercise-incline-push-up` ~ `free-exercise-db:Incline_Push-Up`<br>unsure 0.67: `workout-guide:exercise-incline-push-up` ~ `free-exercise-db:Incline_Push-Up_Medium`<br>same 1.0: `workout-guide:exercise-incline-push-up` ~ `wger:1111`<br>same 1.0: `workout-guide:exercise-incline-push-up` ~ `wger:313` |
| `workout-guide:exercise-inverted-row` | `free-exercise-db:Inverted_Row` Inverted Row<br>`workout-guide:exercise-inverted-row` Inverted Row | same 1.0: `workout-guide:exercise-inverted-row` ~ `free-exercise-db:Inverted_Row` |
| `free-exercise-db:JM_Press` | `free-exercise-db:JM_Press` JM Press<br>`wger:1302` JM Press | same 1.0: `free-exercise-db:JM_Press` ~ `wger:1302` |
| `workout-guide:exercise-leg-extension` | `free-exercise-db:Leg_Extensions` Leg Extensions<br>`wger:369` Leg Extension<br>`wger:851` Leg Extension<br>`workout-guide:exercise-leg-extension` Leg Extension | same 1.0: `workout-guide:exercise-leg-extension` ~ `free-exercise-db:Leg_Extensions`<br>same 1.0: `workout-guide:exercise-leg-extension` ~ `wger:369`<br>same 1.0: `workout-guide:exercise-leg-extension` ~ `wger:851` |
| `workout-guide:exercise-leg-press` | `free-exercise-db:Leg_Press` Leg Press<br>`wger:371` Leg Press<br>`workout-guide:exercise-leg-press` Leg Press | same 1.0: `workout-guide:exercise-leg-press` ~ `free-exercise-db:Leg_Press`<br>same 1.0: `workout-guide:exercise-leg-press` ~ `wger:371` |
| `workout-guide:exercise-lying-leg-curl` | `free-exercise-db:Lying_Leg_Curls` Lying Leg Curls<br>`workout-guide:exercise-lying-leg-curl` Lying Leg Curl | same 1.0: `workout-guide:exercise-lying-leg-curl` ~ `free-exercise-db:Lying_Leg_Curls` |
| `free-exercise-db:Machine_Bicep_Curl` | `free-exercise-db:Machine_Bicep_Curl` Machine Bicep Curl<br>`wger:1424` Biceps Curl Machine | same 1.0: `free-exercise-db:Machine_Bicep_Curl` ~ `wger:1424` |
| `workout-guide:exercise-preacher-curl` | `free-exercise-db:Machine_Preacher_Curls` Machine Preacher Curls<br>`workout-guide:exercise-preacher-curl` Preacher Curl | same 1.0: `workout-guide:exercise-preacher-curl` ~ `free-exercise-db:Machine_Preacher_Curls` |
| `free-exercise-db:Narrow_Stance_Leg_Press` | `free-exercise-db:Narrow_Stance_Leg_Press` Narrow Stance Leg Press<br>`wger:373` Leg Presses (narrow) | unsure 0.75: `free-exercise-db:Narrow_Stance_Leg_Press` ~ `wger:373` |
| `workout-guide:exercise-one-arm-dumbbell-row` | `free-exercise-db:One-Arm_Dumbbell_Row` One-Arm Dumbbell Row<br>`wger:1701` One-Arm Heavy Row<br>`workout-guide:exercise-one-arm-dumbbell-row` One-Arm Dumbbell Row | same 1.0: `workout-guide:exercise-one-arm-dumbbell-row` ~ `free-exercise-db:One-Arm_Dumbbell_Row`<br>unsure 0.75: `workout-guide:exercise-one-arm-dumbbell-row` ~ `wger:1701` |
| `free-exercise-db:Overhead_Squat` | `free-exercise-db:Overhead_Squat` Overhead Squat<br>`wger:441` Overhead Squat | same 1.0: `free-exercise-db:Overhead_Squat` ~ `wger:441` |
| `workout-guide:exercise-pallof-press` | `free-exercise-db:Pallof_Press` Pallof Press<br>`workout-guide:exercise-pallof-press` Pallof Press | same 1.0: `workout-guide:exercise-pallof-press` ~ `free-exercise-db:Pallof_Press` |
| `workout-guide:exercise-plank` | `free-exercise-db:Plank` Plank<br>`wger:1317` Plank<br>`wger:458` Plank<br>`workout-guide:exercise-plank` Plank | same 1.0: `workout-guide:exercise-plank` ~ `free-exercise-db:Plank`<br>same 1.0: `workout-guide:exercise-plank` ~ `wger:1317`<br>same 1.0: `workout-guide:exercise-plank` ~ `wger:458` |
| `workout-guide:exercise-cable-pull-through` | `free-exercise-db:Pull_Through` Pull Through<br>`wger:1751` Cable pull through<br>`workout-guide:exercise-cable-pull-through` Cable Pull-Through | same 1.0: `workout-guide:exercise-cable-pull-through` ~ `free-exercise-db:Pull_Through`<br>same 1.0: `workout-guide:exercise-cable-pull-through` ~ `wger:1751` |
| `workout-guide:exercise-pull-up` | `free-exercise-db:Pullups` Pullups<br>`wger:475` Pull-ups<br>`workout-guide:exercise-pull-up` Pull-up | same 1.0: `workout-guide:exercise-pull-up` ~ `free-exercise-db:Pullups`<br>same 1.0: `workout-guide:exercise-pull-up` ~ `wger:475` |
| `workout-guide:exercise-wide-push-up` | `free-exercise-db:Push-Up_Wide` Push-Up Wide<br>`workout-guide:exercise-wide-push-up` Wide Push-up | same 1.0: `workout-guide:exercise-wide-push-up` ~ `free-exercise-db:Push-Up_Wide` |
| `workout-guide:exercise-push-press` | `free-exercise-db:Push_Press` Push Press<br>`workout-guide:exercise-push-press` Push Press | same 1.0: `workout-guide:exercise-push-press` ~ `free-exercise-db:Push_Press` |
| `workout-guide:exercise-push-up` | `free-exercise-db:Pushups` Pushups<br>`wger:1551` Push-Up<br>`wger:1675` Push-Ups<br>`workout-guide:exercise-push-up` Push-up | same 1.0: `workout-guide:exercise-push-up` ~ `free-exercise-db:Pushups`<br>same 1.0: `workout-guide:exercise-push-up` ~ `wger:1551`<br>same 1.0: `workout-guide:exercise-push-up` ~ `wger:1675` |
| `workout-guide:exercise-rack-pull` | `free-exercise-db:Rack_Pulls` Rack Pulls<br>`workout-guide:exercise-rack-pull` Rack Pull | same 1.0: `workout-guide:exercise-rack-pull` ~ `free-exercise-db:Rack_Pulls` |
| `workout-guide:exercise-reverse-curl` | `free-exercise-db:Reverse_Barbell_Curl` Reverse Barbell Curl<br>`wger:495` Reverse Curl<br>`workout-guide:exercise-reverse-curl` Reverse Curl | same 1.0: `workout-guide:exercise-reverse-curl` ~ `free-exercise-db:Reverse_Barbell_Curl`<br>same 1.0: `workout-guide:exercise-reverse-curl` ~ `wger:495` |
| `workout-guide:exercise-reverse-crunch` | `free-exercise-db:Reverse_Crunch` Reverse Crunch<br>`wger:1772` Reverse crunch<br>`workout-guide:exercise-reverse-crunch` Reverse Crunch | same 1.0: `workout-guide:exercise-reverse-crunch` ~ `free-exercise-db:Reverse_Crunch`<br>same 1.0: `workout-guide:exercise-reverse-crunch` ~ `wger:1772` |
| `workout-guide:exercise-reverse-hyperextension` | `free-exercise-db:Reverse_Hyperextension` Reverse Hyperextension<br>`workout-guide:exercise-reverse-hyperextension` Reverse Hyperextension | same 1.0: `workout-guide:exercise-reverse-hyperextension` ~ `free-exercise-db:Reverse_Hyperextension` |
| `free-exercise-db:Ring_Dips` | `free-exercise-db:Ring_Dips` Ring Dips<br>`wger:501` Ring Dips | same 1.0: `free-exercise-db:Ring_Dips` ~ `wger:501` |
| `workout-guide:exercise-romanian-deadlift` | `free-exercise-db:Romanian_Deadlift` Romanian Deadlift<br>`wger:507` Romanian Deadlift<br>`workout-guide:exercise-romanian-deadlift` Romanian Deadlift | same 1.0: `workout-guide:exercise-romanian-deadlift` ~ `free-exercise-db:Romanian_Deadlift`<br>same 1.0: `workout-guide:exercise-romanian-deadlift` ~ `wger:507` |
| `workout-guide:exercise-russian-twist` | `free-exercise-db:Russian_Twist` Russian Twist<br>`workout-guide:exercise-russian-twist` Russian Twist | same 1.0: `workout-guide:exercise-russian-twist` ~ `free-exercise-db:Russian_Twist` |
| `workout-guide:exercise-scapular-pull-up` | `free-exercise-db:Scapular_Pull-Up` Scapular Pull-Up<br>`workout-guide:exercise-scapular-pull-up` Scapular Pull-up | same 1.0: `workout-guide:exercise-scapular-pull-up` ~ `free-exercise-db:Scapular_Pull-Up` |
| `workout-guide:exercise-seated-row` | `free-exercise-db:Seated_Cable_Rows` Seated Cable Rows<br>`wger:1117` Seated Cable Row<br>`wger:921` Seated Cable Rows<br>`workout-guide:exercise-seated-row` Seated Cable Row | same 1.0: `workout-guide:exercise-seated-row` ~ `free-exercise-db:Seated_Cable_Rows`<br>same 1.0: `workout-guide:exercise-seated-row` ~ `wger:1117`<br>same 1.0: `workout-guide:exercise-seated-row` ~ `wger:921` |
| `workout-guide:exercise-seated-calf-raise` | `free-exercise-db:Seated_Calf_Raise` Seated Calf Raise<br>`wger:1365` Calf Raise with machine (seated)<br>`workout-guide:exercise-seated-calf-raise` Seated Calf Raise | same 1.0: `workout-guide:exercise-seated-calf-raise` ~ `free-exercise-db:Seated_Calf_Raise`<br>same 1.0: `workout-guide:exercise-seated-calf-raise` ~ `wger:1365` |
| `free-exercise-db:Seated_Dumbbell_Curl` | `free-exercise-db:Seated_Dumbbell_Curl` Seated Dumbbell Curl<br>`wger:1289` Seated Dumbbell Curls | same 1.0: `free-exercise-db:Seated_Dumbbell_Curl` ~ `wger:1289` |
| `workout-guide:exercise-seated-leg-curl` | `free-exercise-db:Seated_Leg_Curl` Seated Leg Curl<br>`workout-guide:exercise-seated-leg-curl` Seated Leg Curl | same 1.0: `workout-guide:exercise-seated-leg-curl` ~ `free-exercise-db:Seated_Leg_Curl` |
| `free-exercise-db:Seated_Triceps_Press` | `free-exercise-db:Seated_Triceps_Press` Seated Triceps Press<br>`wger:1749` Seated Triceps Press<br>`wger:549` Seated Triceps Press | same 1.0: `free-exercise-db:Seated_Triceps_Press` ~ `wger:549`<br>same 1.0: `free-exercise-db:Seated_Triceps_Press` ~ `wger:1749` |
| `workout-guide:exercise-single-leg-glute-bridge` | `free-exercise-db:Single_Leg_Glute_Bridge` Single Leg Glute Bridge<br>`wger:1740` Single Leg Glute Bridge<br>`workout-guide:exercise-single-leg-glute-bridge` Single-Leg Glute Bridge | same 1.0: `workout-guide:exercise-single-leg-glute-bridge` ~ `free-exercise-db:Single_Leg_Glute_Bridge`<br>same 1.0: `workout-guide:exercise-single-leg-glute-bridge` ~ `wger:1740` |
| `workout-guide:exercise-smith-machine-bench-press` | `free-exercise-db:Smith_Machine_Bench_Press` Smith Machine Bench Press<br>`workout-guide:exercise-smith-machine-bench-press` Smith Machine Bench Press | same 1.0: `workout-guide:exercise-smith-machine-bench-press` ~ `free-exercise-db:Smith_Machine_Bench_Press` |
| `free-exercise-db:Smith_Machine_Close-Grip_Bench_Press` | `free-exercise-db:Smith_Machine_Close-Grip_Bench_Press` Smith Machine Close-Grip Bench Press<br>`wger:598` Smith Machine Close-grip Bench Press | same 1.0: `free-exercise-db:Smith_Machine_Close-Grip_Bench_Press` ~ `wger:598` |
| `workout-guide:exercise-smith-machine-squat` | `free-exercise-db:Smith_Machine_Squat` Smith Machine Squat<br>`wger:1747` Smith machine squat<br>`workout-guide:exercise-smith-machine-squat` Smith Machine Squat | same 1.0: `workout-guide:exercise-smith-machine-squat` ~ `free-exercise-db:Smith_Machine_Squat`<br>same 1.0: `workout-guide:exercise-smith-machine-squat` ~ `wger:1747` |
| `workout-guide:exercise-split-squat` | `free-exercise-db:Split_Squats` Split Squats<br>`wger:1366` Dumbbell Split Squat<br>`workout-guide:exercise-split-squat` Split Squat | same 1.0: `workout-guide:exercise-split-squat` ~ `free-exercise-db:Split_Squats`<br>same 1.0: `workout-guide:exercise-split-squat` ~ `wger:1366` |
| `workout-guide:exercise-standing-calf-raise` | `free-exercise-db:Standing_Calf_Raises` Standing Calf Raises<br>`wger:622` Standing Calf Raises<br>`workout-guide:exercise-standing-calf-raise` Standing Calf Raise | same 1.0: `workout-guide:exercise-standing-calf-raise` ~ `free-exercise-db:Standing_Calf_Raises`<br>same 1.0: `workout-guide:exercise-standing-calf-raise` ~ `wger:622` |
| `workout-guide:exercise-standing-dumbbell-press` | `free-exercise-db:Standing_Dumbbell_Press` Standing Dumbbell Press<br>`workout-guide:exercise-standing-dumbbell-press` Standing Dumbbell Press | same 1.0: `workout-guide:exercise-standing-dumbbell-press` ~ `free-exercise-db:Standing_Dumbbell_Press` |
| `free-exercise-db:Standing_Leg_Curl` | `free-exercise-db:Standing_Leg_Curl` Standing Leg Curl<br>`wger:367` Leg Curls (standing) | same 1.0: `free-exercise-db:Standing_Leg_Curl` ~ `wger:367` |
| `workout-guide:exercise-straight-arm-pulldown` | `free-exercise-db:Straight-Arm_Pulldown` Straight-Arm Pulldown<br>`wger:1726` Straight-Arm Pulldown (Cable)<br>`workout-guide:exercise-straight-arm-pulldown` Straight-Arm Pulldown | same 1.0: `workout-guide:exercise-straight-arm-pulldown` ~ `free-exercise-db:Straight-Arm_Pulldown`<br>same 1.0: `workout-guide:exercise-straight-arm-pulldown` ~ `wger:1726` |
| `workout-guide:exercise-sumo-deadlift` | `free-exercise-db:Sumo_Deadlift` Sumo Deadlift<br>`wger:630` Sumo Deadlift<br>`workout-guide:exercise-sumo-deadlift` Sumo Deadlift | same 1.0: `workout-guide:exercise-sumo-deadlift` ~ `free-exercise-db:Sumo_Deadlift`<br>same 1.0: `workout-guide:exercise-sumo-deadlift` ~ `wger:630` |
| `workout-guide:exercise-superman` | `free-exercise-db:Superman` Superman<br>`wger:636` Superman<br>`workout-guide:exercise-superman` Superman | same 1.0: `workout-guide:exercise-superman` ~ `free-exercise-db:Superman`<br>same 1.0: `workout-guide:exercise-superman` ~ `wger:636` |
| `free-exercise-db:T-Bar_Row_with_Handle` | `free-exercise-db:T-Bar_Row_with_Handle` T-Bar Row with Handle<br>`wger:919` T-Bar row | unsure 0.75: `free-exercise-db:T-Bar_Row_with_Handle` ~ `wger:919` |
| `workout-guide:exercise-trap-bar-deadlift` | `free-exercise-db:Trap_Bar_Deadlift` Trap Bar Deadlift<br>`workout-guide:exercise-trap-bar-deadlift` Trap Bar Deadlift | same 1.0: `workout-guide:exercise-trap-bar-deadlift` ~ `free-exercise-db:Trap_Bar_Deadlift` |
| `workout-guide:exercise-tricep-kickback` | `free-exercise-db:Tricep_Dumbbell_Kickback` Tricep Dumbbell Kickback<br>`wger:655` Tricep Dumbbell Kickback<br>`workout-guide:exercise-tricep-kickback` Tricep Kickback | same 1.0: `workout-guide:exercise-tricep-kickback` ~ `free-exercise-db:Tricep_Dumbbell_Kickback`<br>same 1.0: `workout-guide:exercise-tricep-kickback` ~ `wger:655` |
| `workout-guide:exercise-tricep-pushdown` | `free-exercise-db:Triceps_Pushdown` Triceps Pushdown<br>`wger:1185` Triceps Pushdown<br>`wger:805` Tricep Pushdown on Cable<br>`workout-guide:exercise-tricep-pushdown` Tricep Pushdown | same 1.0: `workout-guide:exercise-tricep-pushdown` ~ `free-exercise-db:Triceps_Pushdown`<br>same 1.0: `workout-guide:exercise-tricep-pushdown` ~ `wger:1185`<br>same 1.0: `workout-guide:exercise-tricep-pushdown` ~ `wger:805` |
| `workout-guide:exercise-rope-tricep-pushdown` | `free-exercise-db:Triceps_Pushdown_-_Rope_Attachment` Triceps Pushdown - Rope Attachment<br>`wger:1900` Tricep Rope Pushdowns<br>`workout-guide:exercise-rope-tricep-pushdown` Rope Tricep Pushdown | unsure 0.75: `workout-guide:exercise-rope-tricep-pushdown` ~ `free-exercise-db:Triceps_Pushdown_-_Rope_Attachment`<br>same 1.0: `workout-guide:exercise-rope-tricep-pushdown` ~ `wger:1900` |
| `workout-guide:exercise-upright-row` | `free-exercise-db:Upright_Barbell_Row` Upright Barbell Row<br>`workout-guide:exercise-upright-row` Upright Row | same 1.0: `workout-guide:exercise-upright-row` ~ `free-exercise-db:Upright_Barbell_Row` |
| `workout-guide:exercise-weighted-pull-up` | `free-exercise-db:Weighted_Pull_Ups` Weighted Pull Ups<br>`workout-guide:exercise-weighted-pull-up` Weighted Pull-up | same 1.0: `workout-guide:exercise-weighted-pull-up` ~ `free-exercise-db:Weighted_Pull_Ups` |
| `workout-guide:exercise-wide-grip-lat-pulldown` | `free-exercise-db:Wide-Grip_Lat_Pulldown` Wide-Grip Lat Pulldown<br>`wger:1697` Lat Pulldown (Wide Grip)<br>`workout-guide:exercise-wide-grip-lat-pulldown` Wide-Grip Lat Pulldown | same 1.0: `workout-guide:exercise-wide-grip-lat-pulldown` ~ `free-exercise-db:Wide-Grip_Lat_Pulldown`<br>same 1.0: `workout-guide:exercise-wide-grip-lat-pulldown` ~ `wger:1697` |
| `workout-guide:exercise-worlds-greatest-stretch` | `free-exercise-db:Worlds_Greatest_Stretch` World's Greatest Stretch<br>`workout-guide:exercise-worlds-greatest-stretch` World's Greatest Stretch | same 1.0: `workout-guide:exercise-worlds-greatest-stretch` ~ `free-exercise-db:Worlds_Greatest_Stretch` |
| `free-exercise-db:Zottman_Curl` | `free-exercise-db:Zottman_Curl` Zottman Curl<br>`wger:1683` Zottman curl | same 1.0: `free-exercise-db:Zottman_Curl` ~ `wger:1683` |
| `workout-guide:exercise-dumbbell-sumo-deadlift` | `wger:1088` Dumbbell sumo deadlift<br>`workout-guide:exercise-dumbbell-sumo-deadlift` Dumbbell Sumo Deadlift | same 1.0: `workout-guide:exercise-dumbbell-sumo-deadlift` ~ `wger:1088` |
| `workout-guide:exercise-seated-knee-tuck` | `wger:1105` Seated Knee Tuck<br>`wger:1106` Seated Knee Tuck<br>`workout-guide:exercise-seated-knee-tuck` Seated Knee Tuck | same 1.0: `workout-guide:exercise-seated-knee-tuck` ~ `wger:1105`<br>same 1.0: `workout-guide:exercise-seated-knee-tuck` ~ `wger:1106` |
| `workout-guide:exercise-side-lying-hip-abduction` | `wger:1202` Side Lying Hip Abduction<br>`workout-guide:exercise-side-lying-hip-abduction` Side-Lying Hip Abduction | same 1.0: `workout-guide:exercise-side-lying-hip-abduction` ~ `wger:1202` |
| `workout-guide:exercise-single-leg-romanian-deadlift` | `wger:1211` Romanian deadlift, single leg<br>`workout-guide:exercise-single-leg-romanian-deadlift` Single-Leg Romanian Deadlift | same 1.0: `workout-guide:exercise-single-leg-romanian-deadlift` ~ `wger:1211` |
| `workout-guide:exercise-reverse-snow-angel` | `wger:1215` Reverse Snow Angel<br>`workout-guide:exercise-reverse-snow-angel` Reverse Snow Angel | same 1.0: `workout-guide:exercise-reverse-snow-angel` ~ `wger:1215` |
| `workout-guide:exercise-machine-chest-press` | `wger:129` Chest Press<br>`wger:1918` Legend Chest Press<br>`workout-guide:exercise-machine-chest-press` Machine Chest Press | same 1.0: `workout-guide:exercise-machine-chest-press` ~ `wger:129`<br>unsure 0.67: `workout-guide:exercise-machine-chest-press` ~ `wger:1918` |
| `workout-guide:exercise-meadows-row` | `wger:1304` Meadows Row<br>`workout-guide:exercise-meadows-row` Meadows Row | same 1.0: `workout-guide:exercise-meadows-row` ~ `wger:1304` |
| `workout-guide:exercise-lying-leg-raise` | `wger:1313` Lying Leg Raise<br>`wger:377` Leg Raises, Lying<br>`workout-guide:exercise-lying-leg-raise` Lying Leg Raise | same 1.0: `workout-guide:exercise-lying-leg-raise` ~ `wger:1313`<br>same 1.0: `workout-guide:exercise-lying-leg-raise` ~ `wger:377` |
| `workout-guide:exercise-jumping-jack` | `wger:1314` Jumping Jack HD<br>`wger:1316` Jumping Jack HD<br>`wger:1669` Jumping Jacks<br>`wger:320` Jumping Jacks<br>`workout-guide:exercise-jumping-jack` Jumping Jack | same 1.0: `wger:1314` ~ `wger:1316`<br>unsure 0.67: `workout-guide:exercise-jumping-jack` ~ `wger:1314`<br>same 1.0: `workout-guide:exercise-jumping-jack` ~ `wger:1669`<br>same 1.0: `workout-guide:exercise-jumping-jack` ~ `wger:320` |
| `workout-guide:exercise-side-plank` | `wger:1321` Side Plank<br>`wger:580` Side Plank<br>`workout-guide:exercise-side-plank` Side Plank | same 1.0: `workout-guide:exercise-side-plank` ~ `wger:1321`<br>same 1.0: `workout-guide:exercise-side-plank` ~ `wger:580` |
| `workout-guide:exercise-torso-twist-stretch` | `wger:1377` TORSO TWIST<br>`workout-guide:exercise-torso-twist-stretch` Torso Twists | same 1.0: `workout-guide:exercise-torso-twist-stretch` ~ `wger:1377` |
| `workout-guide:exercise-band-pull-apart` | `wger:1380` Band pull-aparts<br>`workout-guide:exercise-band-pull-apart` Band Pull-Apart | same 1.0: `workout-guide:exercise-band-pull-apart` ~ `wger:1380` |
| `workout-guide:exercise-cossack-squat` | `wger:1407` Cossack squat<br>`workout-guide:exercise-cossack-squat` Cossack Squat | same 1.0: `workout-guide:exercise-cossack-squat` ~ `wger:1407` |
| `workout-guide:exercise-wall-sit` | `wger:1408` Wall-sit<br>`workout-guide:exercise-wall-sit` Wall Sit | same 1.0: `workout-guide:exercise-wall-sit` ~ `wger:1408` |
| `workout-guide:exercise-dragon-flag` | `wger:1409` Dragon-flag<br>`workout-guide:exercise-dragon-flag` Dragon Flag | same 1.0: `workout-guide:exercise-dragon-flag` ~ `wger:1409` |
| `workout-guide:exercise-bicycle-crunch` | `wger:1412` bicycle crunches<br>`workout-guide:exercise-bicycle-crunch` Bicycle Crunch | same 1.0: `workout-guide:exercise-bicycle-crunch` ~ `wger:1412` |
| `workout-guide:exercise-overhead-tricep-extension` | `wger:1513` Overhead Cable Tricep Extension<br>`workout-guide:exercise-overhead-tricep-extension` Overhead Tricep Extension | same 1.0: `workout-guide:exercise-overhead-tricep-extension` ~ `wger:1513` |
| `workout-guide:exercise-bird-dog` | `wger:1572` Bird Dog<br>`workout-guide:exercise-bird-dog` Bird Dog | same 1.0: `workout-guide:exercise-bird-dog` ~ `wger:1572` |
| `workout-guide:exercise-dumbbell-hip-thrust` | `wger:1642` Dumbbell Hip Thrust<br>`workout-guide:exercise-dumbbell-hip-thrust` Dumbbell Hip Thrust | same 1.0: `workout-guide:exercise-dumbbell-hip-thrust` ~ `wger:1642` |
| `workout-guide:exercise-dumbbell-romanian-deadlift` | `wger:1652` Dumbbell Romanian Deadlift<br>`wger:1750` Romanian Deadlift<br>`workout-guide:exercise-dumbbell-romanian-deadlift` Dumbbell Romanian Deadlift | same 1.0: `workout-guide:exercise-dumbbell-romanian-deadlift` ~ `wger:1652`<br>same 1.0: `workout-guide:exercise-dumbbell-romanian-deadlift` ~ `wger:1750` |
| `workout-guide:exercise-neutral-grip-pull-up` | `wger:1696` Pull-Ups (Neutral Grip)<br>`workout-guide:exercise-neutral-grip-pull-up` Neutral-Grip Pull-up | same 1.0: `workout-guide:exercise-neutral-grip-pull-up` ~ `wger:1696` |
| `workout-guide:exercise-machine-glute-kickback` | `wger:1723` Glute Kickback (Machine)<br>`workout-guide:exercise-machine-glute-kickback` Machine Glute Kickback | same 1.0: `workout-guide:exercise-machine-glute-kickback` ~ `wger:1723` |
| `workout-guide:exercise-hip-abduction-machine` | `wger:1748` Machine Hip Abduction<br>`workout-guide:exercise-hip-abduction-machine` Hip Abduction Machine | same 1.0: `workout-guide:exercise-hip-abduction-machine` ~ `wger:1748` |
| `workout-guide:exercise-clamshell` | `wger:1823` Clamshell<br>`workout-guide:exercise-clamshell` Clamshell | same 1.0: `workout-guide:exercise-clamshell` ~ `wger:1823` |
| `workout-guide:exercise-banded-clamshell` | `wger:1842` Banded Clamshell<br>`workout-guide:exercise-banded-clamshell` Banded Clamshell | same 1.0: `workout-guide:exercise-banded-clamshell` ~ `wger:1842` |
| `workout-guide:exercise-butterfly-stretch` | `wger:1843` Butterfly Stretch<br>`workout-guide:exercise-butterfly-stretch` Butterfly Stretch | same 1.0: `workout-guide:exercise-butterfly-stretch` ~ `wger:1843` |
| `workout-guide:exercise-wrist-extension` | `wger:1881` DB Wrist Extension<br>`workout-guide:exercise-wrist-extension` Wrist Extension | same 1.0: `workout-guide:exercise-wrist-extension` ~ `wger:1881` |
| `workout-guide:exercise-overhead-press` | `wger:1893` Overhead Barbell Press<br>`wger:687` Overhead Press<br>`workout-guide:exercise-overhead-press` Overhead Press | same 1.0: `workout-guide:exercise-overhead-press` ~ `wger:1893`<br>same 1.0: `workout-guide:exercise-overhead-press` ~ `wger:687` |
| `workout-guide:exercise-weighted-push-up` | `wger:1902` Weighted push-ups<br>`workout-guide:exercise-weighted-push-up` Weighted Push-up | same 1.0: `workout-guide:exercise-weighted-push-up` ~ `wger:1902` |
| `workout-guide:exercise-pec-deck` | `wger:1904` Pec Deck<br>`workout-guide:exercise-pec-deck` Pec Deck | same 1.0: `workout-guide:exercise-pec-deck` ~ `wger:1904` |
| `workout-guide:exercise-belt-squat` | `wger:1935` Belt Squat<br>`workout-guide:exercise-belt-squat` Belt Squat | same 1.0: `workout-guide:exercise-belt-squat` ~ `wger:1935` |
| `workout-guide:exercise-goblet-squat` | `wger:203` Dumbbell Goblet Squat<br>`workout-guide:exercise-goblet-squat` Goblet Squat | same 1.0: `workout-guide:exercise-goblet-squat` ~ `wger:203` |
| `workout-guide:exercise-walking-lunge` | `wger:206` Dumbbell Lunges Walking<br>`workout-guide:exercise-walking-lunge` Walking Lunge | same 1.0: `workout-guide:exercise-walking-lunge` ~ `wger:206` |
| `workout-guide:exercise-flutter-kick` | `wger:235` Flutter Kicks<br>`workout-guide:exercise-flutter-kick` Flutter Kick | same 1.0: `workout-guide:exercise-flutter-kick` ~ `wger:235` |
| `workout-guide:exercise-cable-fly` | `wger:237` Fly With Cable<br>`wger:924` Cable Fly<br>`workout-guide:exercise-cable-fly` Cable Fly | same 1.0: `workout-guide:exercise-cable-fly` ~ `wger:237`<br>same 1.0: `workout-guide:exercise-cable-fly` ~ `wger:924` |
| `workout-guide:exercise-glute-bridge` | `wger:265` Glute Bridge<br>`workout-guide:exercise-glute-bridge` Glute Bridge | same 1.0: `workout-guide:exercise-glute-bridge` ~ `wger:265` |
| `workout-guide:exercise-kettlebell-swing` | `wger:331` Kettlebell Swings<br>`workout-guide:exercise-kettlebell-swing` Kettlebell Swing | same 1.0: `workout-guide:exercise-kettlebell-swing` ~ `wger:331` |
| `workout-guide:exercise-landmine-press` | `wger:346` Landmine press<br>`workout-guide:exercise-landmine-press` Landmine Press | same 1.0: `workout-guide:exercise-landmine-press` ~ `wger:346` |
| `workout-guide:exercise-lateral-raise` | `wger:348` Lateral Raises<br>`workout-guide:exercise-lateral-raise` Lateral Raise | same 1.0: `workout-guide:exercise-lateral-raise` ~ `wger:348` |
| `workout-guide:exercise-leg-curl` | `wger:364` Leg Curl<br>`workout-guide:exercise-leg-curl` Leg Curl | same 1.0: `workout-guide:exercise-leg-curl` ~ `wger:364` |
| `workout-guide:exercise-pistol-squat` | `wger:456` Pistol Squat<br>`workout-guide:exercise-pistol-squat` Pistol Squat | same 1.0: `workout-guide:exercise-pistol-squat` ~ `wger:456` |
| `workout-guide:exercise-barbell-row` | `wger:508` Row<br>`workout-guide:exercise-barbell-row` Barbell Row | same 1.0: `workout-guide:exercise-barbell-row` ~ `wger:508` |
| `workout-guide:exercise-machine-shoulder-press` | `wger:543` Shoulder Press, on Machine<br>`workout-guide:exercise-machine-shoulder-press` Machine Shoulder Press | same 1.0: `workout-guide:exercise-machine-shoulder-press` ~ `wger:543` |
| `workout-guide:exercise-jump-squat` | `wger:614` Squat Jumps<br>`workout-guide:exercise-jump-squat` Jump Squat | same 1.0: `workout-guide:exercise-jump-squat` ~ `wger:614` |
| `workout-guide:exercise-high-knees` | `wger:983` High knees<br>`workout-guide:exercise-high-knees` High Knees | same 1.0: `workout-guide:exercise-high-knees` ~ `wger:983` |

## Kept apart: two workout-guide rows

These matched, but merging would fold one shipped workout-guide row into another that people's logged sets already point at. Left as two records for the owner.

| Row | Row | Score |
|---|---|---:|

## Held: no demonstration graphic

No member has an image this build can ship, so the record is not shipped (every exercise must have one). wger's own images are on wger.de, which this build does not read.

| Members |
|---|
| `free-exercise-db:Kettlebell_Halo` Kettlebell Halo |
| `free-exercise-db:Kettlebell_Halo_With_Overhead_Extension` Kettlebell Halo with Overhead Extension |
| `free-exercise-db:Kettlebell_Overhead_Triceps_Extension` Kettlebell Overhead Triceps Extension |
| `wger:1000` Floor dips |
| `wger:1001` High plank |
| `wger:1003` Kettlebell deadlifts |
| `wger:1004` Forward shoulder rotation |
| `wger:1005` Backward shoulder rotation |
| `wger:1006` Chin tuck |
| `wger:1007` Head turns |
| `wger:1008` Left neck stretch |
| `wger:1009` Right neck stretch |
| `wger:1010` Back neck stretch |
| `wger:1011` Front neck stretch |
| `wger:1012` Alternating bicep curls<br>`wger:1192` Alternating Biceps Curls With Dumbbell |
| `wger:1013` Left levator scapulae stretch |
| `wger:1014` Right levator scapulae stretch |
| `wger:1015` Clockwise neck circles |
| `wger:1016` Counterclockwise neck circles |
| `wger:1017` Neck half circles |
| `wger:1018` Head tilts |
| `wger:1019` Side plank right |
| `wger:1020` Pistol squats right |
| `wger:1021` Calf raises, right leg |
| `wger:1022` Single Arm Plank to Row |
| `wger:1027` Elevated prayer stretch |
| `wger:1028` Quadruped thoracic rotation left |
| `wger:1029` Quadruped thoracic rotation right |
| `wger:1080` Hindu Pushups |
| `wger:1081` Shoulder dislocates |
| `wger:1082` Bent over row to external rotation |
| `wger:1083` YWTs |
| `wger:1084` Dumbbell Floor Press<br>`wger:1674` Dumbbell Floor Press |
| `wger:1085` Dumbbell Bent Over Row |
| `wger:1086` Close-grip Press-ups |
| `wger:1087` Dumbbell Hang Power Cleans |
| `wger:1089` Medicine ball twist |
| `wger:1090` Vpushup |
| `wger:1091` Plank Shoulder Taps |
| `wger:1092` Bag training |
| `wger:1093` Rowing Machine |
| `wger:1094` Seated Bench Press |
| `wger:1096` Abduction while standing |
| `wger:1098` Seated rear delt rise |
| `wger:1099` Dynamic side hold |
| `wger:1100` Wall balls |
| `wger:1101` Horizontal traction isometry |
| `wger:1102` Alternate back lunges |
| `wger:1103` walking bridge |
| `wger:1104` Walking |
| `wger:1109` Cable Concentration Curl |
| `wger:1113` Push-Ups | Parallettes |
| `wger:1114` Rest (for timed workouts) |
| `wger:1115` 3D lunge warmup |
| `wger:1116` Dumbbell farmer's carry |
| `wger:1119` Remo maquina agarre estrecho |
| `wger:112` Body-Ups |
| `wger:1120` Remo maquina agarre estrecho supino |
| `wger:1124` Jalón abierto |
| `wger:1125` Jalón abierto supino |
| `wger:1126` Jalón cerrado |
| `wger:1127` Jalón cerrado supino |
| `wger:1131` Extensión de gluteos en polea |
| `wger:1132` Extensión de gluteo en  máquina |
| `wger:1136` JALONES PECHO NEUTRO |
| `wger:1137` PULL OVER POLEA ALTA |
| `wger:1138` JALON EN BANCO INCLINADO |
| `wger:1141` Arabesque |
| `wger:1143` Back extensión |
| `wger:1186` One Arm Bent Row |
| `wger:1187` High Pull |
| `wger:1188` Flexión lateral |
| `wger:1190` Curl de biceps con agarre prono |
| `wger:1193` Russian Twist |
| `wger:1194` PALLOF PRESS |
| `wger:1195` Side Slides + Squats |
| `wger:1196` Wall Drills |
| `wger:1198` Inverted Rows |
| `wger:12` Seated Hip Adduction |
| `wger:1200` Tibialis raises |
| `wger:1201` Dragon squat |
| `wger:1203` Calf raises, left leg |
| `wger:1204` Cycling cardio session |
| `wger:1205` Wrist curl, dumbbells |
| `wger:1207` Scorpion Kick |
| `wger:1208` Prisoner Squat |
| `wger:1209` Shoulder width three-point push-up |
| `wger:1210` Skydiver with arms in T-position |
| `wger:1214` Front lever tuck |
| `wger:1216` Recruitment Pulls |
| `wger:1217` Finger Pushup |
| `wger:1218` knee push-ups |
| `wger:1219` Australian pull-ups |
| `wger:1223` Claps over the head |
| `wger:1224` Dumbbell drag curls |
| `wger:1225` Dumbbell wide bicep curls |
| `wger:1226` Dumbbell bicep curl to press |
| `wger:1227` Dumbbell rear delt row |
| `wger:1228` Dumbbell close grip bench press |
| `wger:1229` Dumbbell upright-row |
| `wger:1230` Triceps stretch left |
| `wger:1231` Triceps stretch right |
| `wger:1232` Standing biceps stretch left |
| `wger:1233` Standing biceps stretch right |
| `wger:1234` Dumbbell Single-leg Hip Thrust |
| `wger:1238` Frog stand |
| `wger:124` Braced Squat |
| `wger:1240` Standing Soleus Stretch |
| `wger:1241` Exercise Band Dorsiflexion |
| `wger:1242` Exercise Band Plantarflexion |
| `wger:1243` Double Leg Calf Raise |
| `wger:1244` Yoga exercise: Cow-cat |
| `wger:1245` Front Lever |
| `wger:1246` TRX roll out |
| `wger:1248` Ice Scream maker |
| `wger:1252` Front lever pull-up |
| `wger:1259` TRX Obliques |
| `wger:1260` TRX hammer curl |
| `wger:1261` TRX gorilla biceps curl |
| `wger:1262` Trx Single Arm Bicep Curl |
| `wger:1263` Back bridge |
| `wger:1266` TRX Tricep Extension |
| `wger:1269` TRX dips |
| `wger:1270` Low Pulley Cable Fly |
| `wger:1271` Low Pulley Cable fFly<br>`wger:1272` Low Pulley Cable fFly |
| `wger:1273` Pullover |
| `wger:1274` Sitting Calf Stretch (Dorsiflexion) |
| `wger:1275` Plantarflexion Stretch with Band |
| `wger:537` Incline Bench Press - Dumbbell<br>`wger:1276` Incline Dumbbell Bench Press |
| `wger:1278` Dumbbell Chest Press |
| `wger:1280` Biceps Close Grip Pull Down |
| `wger:1282` Isometria trazioni impugnatura inversa |
| `wger:1283` Incline Chest-Supported Dumbbell Row |
| `wger:1284` Pseudo Planche Push-up |
| `wger:1285` Talons fesses |
| `wger:1286` Dynamic Planche |
| `wger:1287` Reach ups |
| `wger:1288` Planche de cote dynamique |
| `wger:1290` Reverse Grip Barbell Curls |
| `wger:1292` Trazioni impugnatura inversa |
| `wger:1293` One armed push-ups |
| `wger:1294` Arco femorale una gamba |
| `wger:1296` Low-Cable Cross-Over - NB |
| `wger:1298` High-Cable Cross Tricep Extention - NB |
| `wger:1303` Helms Row |
| `wger:1307` Front Plank |
| `wger:1318` High Knee Skips HD |
| `wger:132` Burpees |
| `wger:1320` Bench Dips On Floor HD |
| `wger:1322` Kopfüber Gewichtaufheben |
| `wger:1324` Bodyweight lunge HD |
| `wger:1325` Lateral Push Off |
| `wger:1333` Forearm Curls (underhand grip) |
| `wger:1336` Triceps Overhead (Dumbbell) |
| `wger:1338` Schoulder Raise (Dumbbell) |
| `wger:1348` Lower Back Extensions |
| `wger:1353` Dumbbell Hex Press |
| `wger:1360` Double Kettlebell Clean and Press |
| `wger:1361` Double Kettlebell Front Squat |
| `wger:1363` Blackroll |
| `wger:137` Butterfly Narrow Grip |
| `wger:1370` Dumbbell Deadlift |
| `wger:1372` Triceps Dips (Assisted) |
| `wger:1373` box jumps |
| `wger:1374` Rotary Torso Machine |
| `wger:1378` Cable Lateral Raises (Single Arm) |
| `wger:1381` Upper Back |
| `wger:1384` Pullover Machine |
| `wger:1387` Hamstring Kicks |
| `wger:1388` Single Leg RDL<br>`wger:1389` Single Leg RDL |
| `wger:139` Butterfly Reverse |
| `wger:1390` Toe Touch |
| `wger:1391` Elephant Walks |
| `wger:1392` Good Morning |
| `wger:1393` Single Leg Hamstring Stretch |
| `wger:1394` Sit & Reach |
| `wger:1395` Crossbody Leg Swings |
| `wger:1396` Standing Pancake |
| `wger:1397` Standing Pancake Good Morning |
| `wger:1398` Hamstring Chokes |
| `wger:1399` Roll Down |
| `wger:1400` Crossbody Hamstring Stretch |
| `wger:1406` Plank-to-Elbow Extension |
| `wger:1410` Plank with Alternating Leg Lift |
| `wger:1411` Heel Touches |
| `wger:1415` Dumbbell Crunches |
| `wger:1425` Toe Taps |
| `wger:1426` Standing Side Crunches |
| `wger:1429` Dumbbell Shoulder Rotations |
| `wger:1430` Plate Pinch Hold |
| `wger:1433` Reverse Wood Chops |
| `wger:1434` Lat Pull DB |
| `wger:1435` Scapula Pulls |
| `wger:1436` Pin Bench Press BB |
| `wger:1437` Pin Squat |
| `wger:1439` Pin OHP |
| `wger:1440` Push OHP |
| `wger:1441` Incline OHP DB |
| `wger:1442` Kreis Press DB |
| `wger:1443` Shoulder Raise Side and Front DB |
| `wger:1444` Incline Chest Press DB |
| `wger:1445` Jerk OL |
| `wger:1446` Clean and Jerk OL |
| `wger:1447` Snatch OL |
| `wger:1448` Seated W Curl |
| `wger:1449` ClimbMill |
| `wger:145` Cable Woodchoppers |
| `wger:1450` Cobra Stretch |
| `wger:1451` Torso rotation stretch |
| `wger:1452` Knee to Chest Stretch |
| `wger:1455` Towel Superman |
| `wger:1457` Cable Press Around |
| `wger:1458` Cross-Body Cable Y-Raise |
| `wger:1461` No Leg Drive Dumbbell Chest Press |
| `wger:1462` punches |
| `wger:1463` Dumbbell Underhand Dead Row |
| `wger:1464` Pause Hack Squats |
| `wger:1465` Spider Curl |
| `wger:1466` Calf Raise using Hack Squat Machine |
| `wger:1467` Incline Close Grip Barbell Bench Press |
| `wger:1468` Floor Skull Crusher |
| `wger:1469` Bent over Cable Flye |
| `wger:1470` 1-Arm Half-Kneeling Lat Pulldown |
| `wger:1471` Kroc Row |
| `wger:1472` Cable Shrug-In |
| `wger:1473` Reverse Cable Flye |
| `wger:1474` W-Raise |
| `wger:1475` Black Widow Knee Slides |
| `wger:1476` Butterfly Sit Up |
| `wger:1477` Seated Corkscrew |
| `wger:1478` Levitation Crunch |
| `wger:1479` Sit Up Elbow Thrust |
| `wger:148` Calf Raises on Hackenschmitt Machine |
| `wger:1480` Lying Triceps Extensions |
| `wger:1481` Drag Pushdown |
| `wger:1482` Dumbbell Cheat Curl |
| `wger:1483` Bizeps Curls Trifecta |
| `wger:1484` Omni Cable Cross-over |
| `wger:1485` Rocking Triceps Pushdown |
| `wger:1486` Alternating High Cable Row |
| `wger:1487` Hyper Y W Combo |
| `wger:1488` Dumbbell Pullover |
| `wger:1489` Plank Jacks |
| `wger:1490` Lying Triceps Kickback |
| `wger:1491` Remada unilateral no cabo |
| `wger:1492` High Row |
| `wger:1493` Bayesian Curl |
| `wger:590` Sitting Calf Raises<br>`wger:1494` Sitting Calf Raises |
| `wger:1496` DB Upper Chest Variation |
| `wger:1497` DB Underhand bench press |
| `wger:1498` Elbows Tucked DB Bench Press |
| `wger:1499` DB Skull Crushers |
| `wger:1500` DB UCV |
| `wger:1501` Alternative DB Gorilla rows |
| `wger:1503` Dumbbell Frog Press |
| `wger:1504` Dumbbell Bradford press |
| `wger:1508` High-Incline Smith Machine Press |
| `wger:1509` Cable Tricep Kickback |
| `wger:1510` Neutral Grip Lat Pulldown |
| `wger:1511` Kong Curl |
| `wger:1512` Drop Curl |
| `wger:1514` Lateral Walk |
| `wger:1515` Leg Press Toe Press |
| `wger:1516` Handstand |
| `wger:1519` Overhead Triceps Extension |
| `wger:1521` Pendular hack |
| `wger:1524` Battle Ropes |
| `wger:1525` Ball Slams |
| `wger:1526` Ski Machine |
| `wger:1527` Pendulum Squat |
| `wger:1528` Glute Drive |
| `wger:1529` Toes to bar |
| `wger:1530` Lying Dumbbell Curls |
| `wger:1531` Cable Curls |
| `wger:1535` lying bicep curl |
| `wger:1536` Delt Stretch |
| `wger:1537` Pull-up Isometric Hold |
| `wger:1542` Wide Pull Up |
| `wger:1545` Archer Pull Up |
| `wger:1546` Larsen Press |
| `wger:1548` Stair Master<br>`wger:1549` Stair Master |
| `wger:1554` Clap Push-UP |
| `wger:1556` Devil’s Press |
| `wger:1567` Alternating dumbbell hammer curl |
| `wger:1573` Ab wheel |
| `wger:1574` Schwimmen |
| `wger:1575` Standing Dowel Shoulder press |
| `wger:1576` Snap Down |
| `wger:1577` Bretzel stretch |
| `wger:1578` Hip hinge |
| `wger:1579` Bronco |
| `wger:158` Close-grip Lat Pull Down |
| `wger:1580` Perpendicular Unilateral Landmine Row |
| `wger:1581` Trap press |
| `wger:1582` Side-laying interior rotation |
| `wger:1583` Supine press |
| `wger:1584` March or jog in place |
| `wger:1589` Estiramiento de piernas y cadera |
| `wger:1590` Estiramiento de brazos y cuello |
| `wger:1591` Respiración profunda (de pie o sentado) |
| `wger:1592` Meditación guiada o libre |
| `wger:1593` Smith Machine Split Squat<br>`wger:1594` Smith Machine Split Squat |
| `wger:1602` Dumbbell Scaption |
| `wger:1603` Leg curl with elastic |
| `wger:1604` Sliding Lateral Lunge |
| `wger:1605` Copenhagen Adduction Exercise |
| `wger:1606` Arm Raises (T/Y/I) |
| `wger:1607` Typewriter Pull-ups |
| `wger:1608` Bodyweight Biceps Curl |
| `wger:161` Cross-Bench Dumbbell Pullovers |
| `wger:1612` kettlebell sumo deadlift |
| `wger:1613` rubber band glute kickback |
| `wger:1614` Dumbbell Hip Thrust |
| `wger:1615` Treadmill Cardio |
| `wger:1616` Patada de burro con mancuerna |
| `wger:1618` Cardio en bicicleta estática |
| `wger:1620` Seated Dumbbell Calf Raise |
| `wger:1621` Unilateral Cable row<br>`wger:1636` Unilateral Cable row |
| `wger:1630` Blaze |
| `wger:1634` Rope Pullover/row |
| `wger:1635` Modified pulldown |
| `wger:1637` Single arm row |
| `wger:1638` Barbell Clean and press |
| `wger:1639` Dumbbell Bent Over Face Pull |
| `wger:1640` Dumbbell Front Squat |
| `wger:1641` Kettlebell One Legged Deadlift |
| `wger:1645` Dumbbell Shrug |
| `wger:1648` Weighted Crunch |
| `wger:1653` Dumbbell Side Squat |
| `wger:1654` Machine lateral wise |
| `wger:1655` Machine Chest Press Exercise<br>`wger:1883` Machine Chest Press |
| `wger:1656` Cable Chest Press - Decline |
| `wger:1657` Preacher Curl - Internally Rotated |
| `wger:1658` Preacher Curl - Externally Rotated |
| `wger:1659` Lat Pulldown - Cross Body Single Arm |
| `wger:1661` Cable Triceps Press |
| `wger:1662` Cable Tri Extension - Internal Rotation |
| `wger:1665` Cable Tri Extension - External Rotation |
| `wger:1666` Curl  - With Shoulder Elevated |
| `wger:1668` One Arm Overhead Cable Tricep Extension |
| `wger:1670` Leg Swings (Front–Back) |
| `wger:1672` Seated Hip Abduction |
| `wger:1679` Wall Angels |
| `wger:1680` seated figure four |
| `wger:1684` Dumbbell Thruster |
| `wger:1686` Glute Bridge Single-Arm Press |
| `wger:1687` Bear crawl pull through |
| `wger:1688` Kickstand RDL |
| `wger:1689` Cable Fly Middle Chest |
| `wger:1690` Cable Fly Upper Chest |
| `wger:1691` Cable Fly Lower Chest |
| `wger:1692` Incline Smith Press |
| `wger:1693` Incline Static Hold |
| `wger:1694` Flat Machine Press |
| `wger:1695` Pull-Ups (Wide Grip)<br>`wger:1765` Pull-Ups (Wide Grip)<br>`wger:1880` Wide Grip Pull Up |
| `wger:1698` Barbell Row (Overhand) |
| `wger:1699` Barbell Row (Underhand) |
| `wger:1700` Barbell Romanian Deadlift (RDL) |
| `wger:1702` Jalón al pecho con agarre ancho |
| `wger:1703` Patadas traseras |
| `wger:1704` Tuck L-sit |
| `wger:1706` Bulgarian Squat with Dumbbells |
| `wger:1707` Elevación lateral polea |
| `wger:1709` Reverse Fly Standing |
| `wger:171` Incline Crunches |
| `wger:1710` Butchers Block Stretch |
| `wger:1711` Sleeper Stretch |
| `wger:1712` Horizontal Shoulder Flexion Stretch |
| `wger:1713` Doorway Pectoral Stretch |
| `wger:1714` Shoulder Dumbbell Pendular Exercise |
| `wger:1715` Shoulder External Rotation with Dumbbell |
| `wger:1716` Incline Shoulder Press Up |
| `wger:1717` Neck extension |
| `wger:1718` Remo alto polea alta |
| `wger:1719` Jalon caballero unialteral |
| `wger:172` Crunches on Machine |
| `wger:1724` Standing Adduction (Cable) |
| `wger:1725` Seated Row (Machine)<br>`wger:1770` Seated machine row |
| `wger:1727` Side Straight-Arm Pulldown (Cable) |
| `wger:1728` Shoulder Internal Rotation (Cable) |
| `wger:1729` Shoulder External Rotation (Cable) |
| `wger:1730` Side Lateral Raise (Cable) |
| `wger:1732` Face pulls with yellow/green band |
| `wger:1733` Isometric Squat to Failure |
| `wger:1734` Single-Leg Lunge with Kettlebell: |
| `wger:1735` Single-leg side glute press |
| `wger:1736` Single-Leg Deadlift with Dumbbell |
| `wger:1737` Assisted chin-ups |
| `wger:1738` Neutral-grip pull-ups or TRX rows |
| `wger:1739` Shrimp Squad |
| `wger:174` Crunches With Legs Up |
| `wger:1741` L-Sit Pull-ups |
| `wger:1742` Back Lever |
| `wger:1743` Windshield Wipers |
| `wger:1744` Machine Side Lateral Raises |
| `wger:1745` Cable Front Raise with a small bar |
| `wger:1746` Floor dumbbell bench press |
| `wger:1752` Side lateral raise - Front (Cable) |
| `wger:1753` Side lateral raise - Back (Cable) |
| `wger:1754` 45° lateral raises |
| `wger:1755` Shoulder Y-pull cable |
| `wger:1757` supino<br>`wger:1763` supino |
| `wger:1766` Plank Reach |
| `wger:1768` bicep |
| `wger:1769` cabel |
| `wger:177` Cycling |
| `wger:1773` Legend Incline Bench Press |
| `wger:1774` Chair dips |
| `wger:1775` Pec deck rear delt fly |
| `wger:1776` Suitcase Carry |
| `wger:1777` Deficit Push ups |
| `wger:1778` Supino inclinado<br>`wger:1793` Supino Inclinado |
| `wger:1779` Landmine Rotation |
| `wger:178` Deadbug |
| `wger:1795` unilateral cross body cable pull down |
| `wger:1798` Supino |
| `wger:1800` Supino Inclinado |
| `wger:1803` Trap Bar Squat |
| `wger:1804` ankle dorsiflexion rocks |
| `wger:1806` Lat Pull Down |
| `wger:1807` Behind the Back Cable Lateral Raise |
| `wger:1808` Parallel Bar Hold |
| `wger:1809` Reverse Hyperextension |
| `wger:1810` Sphinx |
| `wger:182` Deadhang |
| `wger:1822` Open Book |
| `wger:1824` Dumbell Tate Press |
| `wger:1825` Chest-Supported Rear Delt Raise |
| `wger:1826` Band pull-apart with external rotation |
| `wger:1827` Double-Leg Abdominal Press |
| `wger:1828` Abdominal Draw-In |
| `wger:1829` Landmine Squat to Press |
| `wger:1830` Barbell Step Back Lunge |
| `wger:1831` Hammerstrength Decline Chest Press |
| `wger:1832` Ring Support Hold |
| `wger:1833` Floor Glider Hamstring Curls |
| `wger:1834` Trap-3 Raise |
| `wger:1835` External Rotation Stretch |
| `wger:1838` Banded Shoulder Drills |
| `wger:1839` Solo Hip Flexor Stretch<br>`wger:1867` Hip Flexor Stretch |
| `wger:1840` Bent-Leg Hamstring Stretch |
| `wger:1841` Seated Shoulder Extension Stretch |
| `wger:1844` Frog Stretch |
| `wger:1845` Seated Pancake Good Morning |
| `wger:1846` Horse Stance (Side Splits) |
| `wger:1847` Straddle L-Sit |
| `wger:1852` L-sit |
| `wger:1853` L-Sit (Foot Supported) |
| `wger:1854` Calves foam roller |
| `wger:1855` Hamstring Foam roller |
| `wger:1856` Foam Roller Anterior tibialis |
| `wger:1857` Foam Roller Iliotibial band |
| `wger:1858` Foam Roller quadriceps |
| `wger:1859` Foam Roller Gluteus |
| `wger:1860` Foam Roller Adductors |
| `wger:1861` Side stretch |
| `wger:1862` Hip Circles |
| `wger:1863` Hip Crossover |
| `wger:1864` Ankle Roll |
| `wger:1865` Banded Ankle Mobility |
| `wger:1868` Lunge with Twist Stretch |
| `wger:1869` Lying Figure Four Stretch |
| `wger:1870` Lying Hamstring Stretch with Band |
| `wger:1871` Lying Knee to Chest Stretch |
| `wger:1872` Pigeon Stretch |
| `wger:1874` Runners Lunge Stretch |
| `wger:1875` Standing IT Band Stretch |
| `wger:1876` Supported Calf Stretch |
| `wger:1877` Banded Scapular Retraction |
| `wger:1879` Incline DB Y-Raise |
| `wger:1882` High-Cable Lateral Raise |
| `wger:1884` Shinbox IR Stretch |
| `wger:1885` YTWL Exercise |
| `wger:1886` Supine Hip Abduction |
| `wger:1889` Decline Bench Leg Raise |
| `wger:1903` Walking Lunges |
| `wger:1905` Pullback |
| `wger:1906` Hip Bridge |
| `wger:1907` Unilateral Lunges |
| `wger:1908` Butterfly Superman |
| `wger:1909` Leg Wheel |
| `wger:1910` Kneeling Superman |
| `wger:1911` Cat Plank |
| `wger:1912` Core Rotation |
| `wger:1913` Unilateral Hip Thrust |
| `wger:1914` Isometria alle parallele |
| `wger:1915` Quadruped Hip Abduction |
| `wger:1916` Tuck planche |
| `wger:1919` Extreme Pec Stretch |
| `wger:1920` Extreme Shoulder Stretch |
| `wger:1921` Extreme Lat Stretch |
| `wger:1922` Seated Cable chest fly |
| `wger:1924` 3008 Abdominal Crunch |
| `wger:1925` Barbell Silverback Shrug |
| `wger:1927` Inverted Lat Pull Down |
| `wger:1928` Seated V-Grip Row |
| `wger:193` Diagonal Shoulder Press |
| `wger:1931` Dumbbell Curl |
| `wger:1933` Abdominal Crunch |
| `wger:1936` Cable Rear-Delt Fly (single arm) |
| `wger:194` Dips |
| `wger:197` Dips Between Two Benches |
| `wger:20` Arnold Shoulder Press |
| `wger:205` Dumbbell Lunges Standing |
| `wger:208` Dumbbells on Scott Machine |
| `wger:211` Dumbbell Triceps Extension |
| `wger:222` Facepull |
| `wger:238` Fly With Dumbbells |
| `wger:239` Fly With Dumbbells, Decline Bench |
| `wger:245` Skullcrusher Dumbbells |
| `wger:256` Front Raises |
| `wger:258` Front pull wide |
| `wger:259` Front Pull narrow |
| `wger:260` Full Sit Outs |
| `wger:275` Hammercurls on Cable |
| `wger:279` Hand Grip |
| `wger:282` Handstand Pushup |
| `wger:284` Hercules Pillars |
| `wger:285` High Knee Jumps |
| `wger:289` High Pull |
| `wger:291` Hindu Squats |
| `wger:292` Hip Raise, Lying |
| `wger:297` Hollow Hold |
| `wger:301` Hyperextensions |
| `wger:31` Axe Hold |
| `wger:312` Incline Plank With Alternate Floor Touch |
| `wger:319` Jogging |
| `wger:323` Cable Cross-over |
| `wger:341` Squats on Multipress |
| `wger:349` Lateral Rows on Cable, One Armed |
| `wger:351` Lateral-to-Front Raises |
| `wger:354` Lat Pull Down (Leaning Back) |
| `wger:355` Lat Pull Down (Straight Back) |
| `wger:365` Leg Curls (laying) |
| `wger:366` Leg Curls (sitting) |
| `wger:374` Leg Presses (wide) |
| `wger:375` Leg Press on Hackenschmidt Machine |
| `wger:376` Leg Raise |
| `wger:378` Leg Raises, Standing |
| `wger:382` L Hold |
| `wger:386` Diamond push ups |
| `wger:394` Long-Pulley (low Row) |
| `wger:395` Long-Pulley, Narrow |
| `wger:397` Low Box Squat - Wide Stance |
| `wger:406` Lying Rotator Cuff Exercise |
| `wger:418` Military Press mit SZ-Bar |
| `wger:423` Muscle up |
| `wger:427` Negative Crunches |
| `wger:439` Overhand Cable Curl |
| `wger:445` Pause Bench |
| `wger:448` Pendelay Rows |
| `wger:454` Pike Push Ups |
| `wger:46` Barbell Lunges Standing |
| `wger:465` Preacher Curls |
| `wger:468` Prone Scapular Retraction - Arms at Side |
| `wger:477` Pull Ups on Machine |
| `wger:478` Push Press |
| `wger:48` Barbell Reverse Wrist Curl |
| `wger:484` Rack Deadlift |
| `wger:487` Rear Delt Raises<br>`wger:829` Rear Delt Raise |
| `wger:490` Renegade Row |
| `wger:493` Reverse Bar Curl |
| `wger:498` Reverse Grip Bench Press |
| `wger:50` Barbell Triceps Extension |
| `wger:500` Reverse Plank |
| `wger:505` Roman Chair |
| `wger:51` Barbell Wrist Curl |
| `wger:510` Rowing, Lying on Bench |
| `wger:512` Rowing seated, narrow grip |
| `wger:513` Rowing, T-bar |
| `wger:516` Front Wood Chop |
| `wger:84` Bent Over Rowing Reverse<br>`wger:525` Bent Over Rowing Reverse |
| `wger:527` Run |
| `wger:529` Run - Interval Training |
| `wger:530` Run - Treadmill |
| `wger:545` Scissors |
| `wger:56` Abdominal Stabilization |
| `wger:567` Shoulder Press, Dumbbells |
| `wger:569` Shoulder Press, on Multi Press |
| `wger:57` Bear Walk 2 |
| `wger:570` Shoulder Shrug |
| `wger:571` Shrugs, Barbells |
| `wger:572` Shrugs, Dumbbells |
| `wger:575` Shrugs on Multipress |
| `wger:576` Side Crunch |
| `wger:577` Side Dumbbell Trunk Flexion |
| `wger:578` Side-lying External Rotation |
| `wger:583` Side to Side Push Ups |
| `wger:584` Single-arm Preacher Curl |
| `wger:595` Skipping - Standard |
| `wger:599` Snach |
| `wger:604` Speed Deadlift |
| `wger:607` Splinter Sit-ups |
| `wger:616` Squat Thrust |
| `wger:621` Standing Bicep Curl |
| `wger:623` Standing Rope Forearm |
| `wger:624` Stationary Bike |
| `wger:628` Straight-arm Pull Down (bar Attachment) |
| `wger:629` Straight-arm Pull Down (rope Attachment) |
| `wger:632` Sumo Squats |
| `wger:650` Thruster |
| `wger:659` Triceps Extensions on Cable |
| `wger:660` Triceps Extensions on Cable With Bar |
| `wger:661` Triceps on Machine |
| `wger:672` Trunk Rotation With Cable |
| `wger:674` Rowing with TRX band |
| `wger:675` Turkish Get-Up |
| `wger:683` Power Clean |
| `wger:684` Underhand Lat Pull Down |
| `wger:688` Upper External Oblique |
| `wger:691` Upright Row, on Multi Press |
| `wger:693` Upright Row, SZ-bar |
| `wger:694` Upright Row w/ Dumbbells |
| `wger:702` Calf raises, one legged |
| `wger:711` Wall Handstand |
| `wger:713` Wall Pushup |
| `wger:716` Wall Slides |
| `wger:718` Wall Squat |
| `wger:722` Weighted Step-ups |
| `wger:723` Wide-grip Pulldown |
| `wger:75` Benchpress Dumbbells |
| `wger:76` Bench Press Narrow Grip |
| `wger:79` Bent High Pulls |
| `wger:801` Dumbbell Push-Up |
| `wger:804` Sloper hanging |
| `wger:82` Bent-over Lateral Raises |
| `wger:820` Fingerboard 20 mm edge |
| `wger:821` Pullup on fingerboard |
| `wger:828` Incline Bench Reverse Fly |
| `wger:83` Bent Over Rowing |
| `wger:9` 2 Handed Kettlebell Swing |
| `wger:908` Zone 2 Running |
| `wger:909` Reverse Nordic Curl |
| `wger:91` Biceps Curls With Barbell |
| `wger:910` Nordic Curl |
| `wger:911` Incline Skull Crush |
| `wger:912` Straight Bar Cable Curls |
| `wger:913` Reverse Preacher Curl (Close Grip) |
| `wger:914` Reverse EZ Bar Cable Curls |
| `wger:915` BUS DRIVERS |
| `wger:916` Smith Press |
| `wger:917` Straight Bar Cable Front Raise |
| `wger:922` SEATED CABLE MID TRAP SHRUG |
| `wger:923` LYING DUMBBELL ROW SS SEATED SHRUG |
| `wger:925` SMITH MACHINE SLIGHT INCLINE PRESS |
| `wger:926` Machine chest fly |
| `wger:927` Suspended crossess |
| `wger:94` Biceps Curls With SZ-bar |
| `wger:95` Biceps Curl With Cable |
| `wger:957` Quadriped Arm and Leg Raise |
| `wger:958` Biceps with TRX |
| `wger:959` TRX Rows |
| `wger:960` Kettlebell Swing |
| `wger:961` Swimming 50m sprints |
| `wger:962` Elliptical |
| `wger:974` Curl with kettlebell two hands |
| `wger:975` one-handed kettlebell curls |
| `wger:976` Medicine ball booklet crunch |
| `wger:977` Box squat |
| `wger:978` Knee Raises |
| `wger:979` Leg raises pull up bar |
| `wger:980` commando pull-ups |
| `wger:981` Step-ups |
| `wger:984` Lunges |
| `wger:985` Push-up rotations |
| `wger:986` Side split squats left |
| `wger:987` Side split squats right |
| `wger:988` Bulgarian split squats left |
| `wger:989` Bulgarian split squats right |
| `wger:990` Kneeling kickbacks |
| `wger:991` Split squats left |
| `wger:992` Split squats right |
| `wger:993` Jump rope: basic jumps |
| `wger:994` Forward arm circles |
| `wger:995` Backward arm circles |
| `wger:996` Mountain climbers |
| `wger:997` 4-count burpees |
| `wger:998` No push-up burpees |
| `wger:999` Reverse lunges |

## Hidden: no allowed picture

free-exercise-db's photos have no licence the owner allows, and no drawing replaces these (`tools/exercises/picture-matches.json` has every check). Migration 076 hides them on a phone that already has them. Any of them can come back once it has an allowed picture.

| Exercise | Name | Why |
|---|---|---|
| `3_4_Sit-Up` | 3/4 Sit-Up | no drawing found |
| `90_90_Hamstring` | 90/90 Hamstring | no drawing found |
| `Ab_Crunch_Machine` | Ab Crunch Machine | no drawing found |
| `Ab_Roller` | Ab Roller | no drawing found |
| `Adductor` | Adductor | no drawing found |
| `Adductor_Groin` | Adductor/Groin | no drawing found |
| `Advanced_Kettlebell_Windmill` | Advanced Kettlebell Windmill | no drawing found |
| `All_Fours_Quad_Stretch` | All Fours Quad Stretch | no drawing found |
| `Alternate_Hammer_Curl` | Alternate Hammer Curl | no drawing found |
| `Alternate_Heel_Touchers` | Alternate Heel Touchers | no drawing found |
| `Alternate_Incline_Dumbbell_Curl` | Alternate Incline Dumbbell Curl | no drawing found |
| `Alternate_Leg_Diagonal_Bound` | Alternate Leg Diagonal Bound | no drawing found |
| `Alternating_Cable_Shoulder_Press` | Alternating Cable Shoulder Press | no drawing found |
| `Alternating_Deltoid_Raise` | Alternating Deltoid Raise | no drawing found |
| `Alternating_Floor_Press` | Alternating Floor Press | no drawing found |
| `Alternating_Hang_Clean` | Alternating Hang Clean | no drawing found |
| `Alternating_Kettlebell_Press` | Alternating Kettlebell Press | no drawing found |
| `Alternating_Kettlebell_Row` | Alternating Kettlebell Row | no drawing found |
| `Alternating_Renegade_Row` | Alternating Renegade Row | no drawing found |
| `Ankle_On_The_Knee` | Ankle On The Knee | no drawing found |
| `Anterior_Tibialis-SMR` | Anterior Tibialis-SMR | no drawing found |
| `Anti-Gravity_Press` | Anti-Gravity Press | no drawing found |
| `Around_The_Worlds` | Around The Worlds | no drawing found |
| `Atlas_Stone_Trainer` | Atlas Stone Trainer | no drawing found |
| `Atlas_Stones` | Atlas Stones | no drawing found |
| `Axle_Deadlift` | Axle Deadlift | no drawing found |
| `Back_Flyes_-_With_Bands` | Back Flyes - With Bands | no drawing found |
| `Backward_Drag` | Backward Drag | no drawing found |
| `Backward_Medicine_Ball_Throw` | Backward Medicine Ball Throw | no drawing found |
| `Balance_Board` | Balance Board | no drawing found |
| `Ball_Leg_Curl` | Ball Leg Curl | no drawing found |
| `Band_Assisted_Pull-Up` | Band Assisted Pull-Up | fail: the drawing found is shows an assisted pull-up machine, not a band |
| `Band_Good_Morning` | Band Good Morning | fail: the drawing found is shows a barbell, not a band |
| `Band_Good_Morning_Pull_Through` | Band Good Morning (Pull Through) | no drawing found |
| `Band_Hip_Adductions` | Band Hip Adductions | fail: the drawing found is shows a seated machine, not a standing band |
| `Band_Skull_Crusher` | Band Skull Crusher | fail: the drawing found is shows a barbell, not a band |
| `Barbell_Full_Squat` | Barbell Full Squat | no drawing found |
| `Barbell_Guillotine_Bench_Press` | Barbell Guillotine Bench Press | no drawing found |
| `Barbell_Incline_Shoulder_Raise` | Barbell Incline Shoulder Raise | no drawing found |
| `Barbell_Rollout_from_Bench` | Barbell Rollout from Bench | no drawing found |
| `Barbell_Shoulder_Press` | Barbell Shoulder Press | no drawing found |
| `Barbell_Shrug_Behind_The_Back` | Barbell Shrug Behind The Back | no drawing found |
| `Barbell_Side_Bend` | Barbell Side Bend | no drawing found |
| `Barbell_Side_Split_Squat` | Barbell Side Split Squat | no drawing found |
| `Barbell_Walking_Lunge` | Barbell Walking Lunge | fail: the drawing found is shows dumbbells, not a barbell |
| `Battling_Ropes` | Battling Ropes | no drawing found |
| `Bear_Crawl_Sled_Drags` | Bear Crawl Sled Drags | no drawing found |
| `Behind_Head_Chest_Stretch` | Behind Head Chest Stretch | no drawing found |
| `Bench_Jump` | Bench Jump | no drawing found |
| `Bench_Press_-_Powerlifting` | Bench Press - Powerlifting | no drawing found |
| `Bench_Press_-_With_Bands` | Bench Press - With Bands | no drawing found |
| `Bench_Press_with_Chains` | Bench Press with Chains | no drawing found |
| `Bench_Sprint` | Bench Sprint | no drawing found |
| `Bent_Over_Barbell_Row` | Bent Over Barbell Row | no drawing found |
| `Bent_Over_Dumbbell_Rear_Delt_Raise_With_Head_On_Bench` | Bent Over Dumbbell Rear Delt Raise With Head On Bench | no drawing found |
| `Bent_Over_Low-Pulley_Side_Lateral` | Bent Over Low-Pulley Side Lateral | no drawing found |
| `Bent_Over_One-Arm_Long_Bar_Row` | Bent Over One-Arm Long Bar Row | no drawing found |
| `Bent_Over_Two-Arm_Long_Bar_Row` | Bent Over Two-Arm Long Bar Row | no drawing found |
| `Bent_Over_Two-Dumbbell_Row_With_Palms_In` | Bent Over Two-Dumbbell Row With Palms In | no drawing found |
| `Bent_Press` | Bent Press | no drawing found |
| `Bicycling` | Bicycling | no drawing found |
| `Bicycling_Stationary` | Bicycling, Stationary | no drawing found |
| `Board_Press` | Board Press | no drawing found |
| `Body-Up` | Body-Up | no drawing found |
| `Body_Tricep_Press` | Body Tricep Press | no drawing found |
| `Bodyweight_Flyes` | Bodyweight Flyes | no drawing found |
| `Bodyweight_Mid_Row` | Bodyweight Mid Row | no drawing found |
| `Bodyweight_Walking_Lunge` | Bodyweight Walking Lunge | no drawing found |
| `Bosu_Ball_Cable_Crunch_With_Side_Bends` | Bosu Ball Cable Crunch With Side Bends | no drawing found |
| `Bottoms-Up_Clean_From_The_Hang_Position` | Bottoms-Up Clean From The Hang Position | no drawing found |
| `Bottoms_Up` | Bottoms Up | no drawing found |
| `Box_Jump_Multiple_Response` | Box Jump (Multiple Response) | no drawing found |
| `Box_Skip` | Box Skip | no drawing found |
| `Box_Squat` | Box Squat | no drawing found |
| `Box_Squat_with_Bands` | Box Squat with Bands | no drawing found |
| `Box_Squat_with_Chains` | Box Squat with Chains | no drawing found |
| `Brachialis-SMR` | Brachialis-SMR | no drawing found |
| `Bradford_Rocky_Presses` | Bradford/Rocky Presses | no drawing found |
| `Butt-Ups` | Butt-Ups | no drawing found |
| `Butt_Lift_Bridge` | Butt Lift (Bridge) | no drawing found |
| `Butterfly` | Butterfly | no drawing found |
| `Cable_Chest_Press` | Cable Chest Press | no drawing found |
| `Cable_Deadlifts` | Cable Deadlifts | fail: the drawing found is shows a barbell, not a cable |
| `Cable_Iron_Cross` | Cable Iron Cross | fail: the drawing found is shows gymnastic rings, not cables |
| `Cable_Judo_Flip` | Cable Judo Flip | no drawing found |
| `Cable_Reverse_Crunch` | Cable Reverse Crunch | fail: the drawing found is shows no cable |
| `Cable_Rope_Overhead_Triceps_Extension` | Cable Rope Overhead Triceps Extension | no drawing found |
| `Cable_Rope_Rear-Delt_Rows` | Cable Rope Rear-Delt Rows | no drawing found |
| `Cable_Russian_Twists` | Cable Russian Twists | fail: the drawing found is shows a floor twist with a ball, not a cable twist on a stability ball |
| `Cable_Seated_Crunch` | Cable Seated Crunch | no drawing found |
| `Cable_Seated_Lateral_Raise` | Cable Seated Lateral Raise | no drawing found |
| `Cable_Shoulder_Press` | Cable Shoulder Press | no drawing found |
| `Cable_Wrist_Curl` | Cable Wrist Curl | fail: the drawing found is shows a barbell, not a cable |
| `Calf-Machine_Shoulder_Shrug` | Calf-Machine Shoulder Shrug | no drawing found |
| `Calf_Press` | Calf Press | no drawing found |
| `Calf_Raise_On_A_Dumbbell` | Calf Raise On A Dumbbell | fail: the drawing found is shows no dumbbell under the feet |
| `Calf_Raises_-_With_Bands` | Calf Raises - With Bands | no drawing found |
| `Calf_Stretch_Elbows_Against_Wall` | Calf Stretch Elbows Against Wall | no drawing found |
| `Calf_Stretch_Hands_Against_Wall` | Calf Stretch Hands Against Wall | no drawing found |
| `Calves-SMR` | Calves-SMR | no drawing found |
| `Car_Deadlift` | Car Deadlift | no drawing found |
| `Car_Drivers` | Car Drivers | no drawing found |
| `Carioca_Quick_Step` | Carioca Quick Step | no drawing found |
| `Cat_Stretch` | Cat Stretch | no drawing found |
| `Catch_and_Overhead_Throw` | Catch and Overhead Throw | no drawing found |
| `Chain_Handle_Extension` | Chain Handle Extension | no drawing found |
| `Chain_Press` | Chain Press | no drawing found |
| `Chair_Leg_Extended_Stretch` | Chair Leg Extended Stretch | no drawing found |
| `Chair_Lower_Back_Stretch` | Chair Lower Back Stretch | no drawing found |
| `Chair_Squat` | Chair Squat | no drawing found |
| `Chair_Upper_Body_Stretch` | Chair Upper Body Stretch | no drawing found |
| `Chest_And_Front_Of_Shoulder_Stretch` | Chest And Front Of Shoulder Stretch | no drawing found |
| `Chest_Push_from_3_point_stance` | Chest Push from 3 point stance | no drawing found |
| `Chest_Push_multiple_response` | Chest Push (multiple response) | no drawing found |
| `Chest_Push_single_response` | Chest Push (single response) | no drawing found |
| `Chest_Push_with_Run_Release` | Chest Push with Run Release | no drawing found |
| `Chest_Stretch_on_Stability_Ball` | Chest Stretch on Stability Ball | no drawing found |
| `Chin_To_Chest_Stretch` | Chin To Chest Stretch | no drawing found |
| `Circus_Bell` | Circus Bell | no drawing found |
| `Clean` | Clean | no drawing found |
| `Clean_Deadlift` | Clean Deadlift | no drawing found |
| `Clean_Pull` | Clean Pull | no drawing found |
| `Clean_Shrug` | Clean Shrug | no drawing found |
| `Clean_and_Jerk` | Clean and Jerk | no drawing found |
| `Clean_and_Press` | Clean and Press | no drawing found |
| `Clean_from_Blocks` | Clean from Blocks | no drawing found |
| `Clock_Push-Up` | Clock Push-Up | no drawing found |
| `Close-Grip_Dumbbell_Press` | Close-Grip Dumbbell Press | no drawing found |
| `Close-Grip_EZ-Bar_Curl_with_Band` | Close-Grip EZ-Bar Curl with Band | fail: the drawing found is shows no band |
| `Close-Grip_EZ-Bar_Press` | Close-Grip EZ-Bar Press | no drawing found |
| `Close-Grip_Front_Lat_Pulldown` | Close-Grip Front Lat Pulldown | no drawing found |
| `Close-Grip_Push-Up_off_of_a_Dumbbell` | Close-Grip Push-Up off of a Dumbbell | no drawing found |
| `Close-Grip_Standing_Barbell_Curl` | Close-Grip Standing Barbell Curl | no drawing found |
| `Cocoons` | Cocoons | no drawing found |
| `Conans_Wheel` | Conan's Wheel | no drawing found |
| `Cross_Over_-_With_Bands` | Cross Over - With Bands | no drawing found |
| `Crossover_Reverse_Lunge` | Crossover Reverse Lunge | no drawing found |
| `Crucifix` | Crucifix | no drawing found |
| `Crunch_-_Hands_Overhead` | Crunch - Hands Overhead | no drawing found |
| `Dancers_Stretch` | Dancer's Stretch | no drawing found |
| `Deadlift_with_Bands` | Deadlift with Bands | no drawing found |
| `Deadlift_with_Chains` | Deadlift with Chains | no drawing found |
| `Decline_Reverse_Crunch` | Decline Reverse Crunch | no drawing found |
| `Decline_Smith_Press` | Decline Smith Press | no drawing found |
| `Deficit_Deadlift` | Deficit Deadlift | no drawing found |
| `Depth_Jump_Leap` | Depth Jump Leap | no drawing found |
| `Dip_Machine` | Dip Machine | fail: the drawing found is shows parallel bars, not a machine |
| `Dips_-_Triceps_Version` | Dips - Triceps Version | no drawing found |
| `Double_Kettlebell_Alternating_Hang_Clean` | Double Kettlebell Alternating Hang Clean | no drawing found |
| `Double_Kettlebell_Jerk` | Double Kettlebell Jerk | no drawing found |
| `Double_Kettlebell_Push_Press` | Double Kettlebell Push Press | no drawing found |
| `Double_Kettlebell_Snatch` | Double Kettlebell Snatch | no drawing found |
| `Double_Kettlebell_Windmill` | Double Kettlebell Windmill | no drawing found |
| `Double_Leg_Butt_Kick` | Double Leg Butt Kick | no drawing found |
| `Downward_Facing_Balance` | Downward Facing Balance | no drawing found |
| `Drop_Push` | Drop Push | no drawing found |
| `Dumbbell_Alternate_Bicep_Curl` | Dumbbell Alternate Bicep Curl | no drawing found |
| `Dumbbell_Bench_Press_with_Neutral_Grip` | Dumbbell Bench Press with Neutral Grip | no drawing found |
| `Dumbbell_Clean` | Dumbbell Clean | no drawing found |
| `Dumbbell_Floor_Press` | Dumbbell Floor Press | no drawing found |
| `Dumbbell_Incline_Row` | Dumbbell Incline Row | no drawing found |
| `Dumbbell_Incline_Shoulder_Raise` | Dumbbell Incline Shoulder Raise | no drawing found |
| `Dumbbell_Lying_Pronation` | Dumbbell Lying Pronation | no drawing found |
| `Dumbbell_Lying_Supination` | Dumbbell Lying Supination | no drawing found |
| `Dumbbell_Raise` | Dumbbell Raise | no drawing found |
| `Dumbbell_Scaption` | Dumbbell Scaption | no drawing found |
| `Dumbbell_Seated_Box_Jump` | Dumbbell Seated Box Jump | no drawing found |
| `Dumbbell_Tricep_Extension_-Pronated_Grip` | Dumbbell Tricep Extension -Pronated Grip | no drawing found |
| `Dynamic_Back_Stretch` | Dynamic Back Stretch | no drawing found |
| `Dynamic_Chest_Stretch` | Dynamic Chest Stretch | no drawing found |
| `EZ-Bar_Skullcrusher` | EZ-Bar Skullcrusher | no drawing found |
| `Elbow_Circles` | Elbow Circles | no drawing found |
| `Elbow_to_Knee` | Elbow to Knee | no drawing found |
| `Elbows_Back` | Elbows Back | no drawing found |
| `Elevated_Back_Lunge` | Elevated Back Lunge | no drawing found |
| `Elevated_Cable_Rows` | Elevated Cable Rows | no drawing found |
| `Elliptical_Trainer` | Elliptical Trainer | no drawing found |
| `Exercise_Ball_Crunch` | Exercise Ball Crunch | no drawing found |
| `Extended_Range_One-Arm_Kettlebell_Floor_Press` | Extended Range One-Arm Kettlebell Floor Press | no drawing found |
| `External_Rotation` | External Rotation | fail: the drawing found is shows standing, not lying on the side |
| `External_Rotation_with_Band` | External Rotation with Band | no drawing found |
| `External_Rotation_with_Cable` | External Rotation with Cable | no drawing found |
| `Farmers_Walk` | Farmer's Walk | no drawing found |
| `Fast_Skipping` | Fast Skipping | no drawing found |
| `Finger_Curls` | Finger Curls | no drawing found |
| `Flat_Bench_Leg_Pull-In` | Flat Bench Leg Pull-In | no drawing found |
| `Flat_Bench_Lying_Leg_Raise` | Flat Bench Lying Leg Raise | no drawing found |
| `Floor_Glute-Ham_Raise` | Floor Glute-Ham Raise | no drawing found |
| `Floor_Press` | Floor Press | no drawing found |
| `Floor_Press_with_Chains` | Floor Press with Chains | no drawing found |
| `Foot-SMR` | Foot-SMR | no drawing found |
| `Forward_Drag_with_Press` | Forward Drag with Press | no drawing found |
| `Frankenstein_Squat` | Frankenstein Squat | no drawing found |
| `Freehand_Jump_Squat` | Freehand Jump Squat | no drawing found |
| `Frog_Hops` | Frog Hops | no drawing found |
| `Frog_Sit-Ups` | Frog Sit-Ups | no drawing found |
| `Front_Box_Jump` | Front Box Jump | no drawing found |
| `Front_Cone_Hops_or_hurdle_hops` | Front Cone Hops (or hurdle hops) | no drawing found |
| `Front_Incline_Dumbbell_Raise` | Front Incline Dumbbell Raise | no drawing found |
| `Front_Leg_Raises` | Front Leg Raises | no drawing found |
| `Front_Squat_Clean_Grip` | Front Squat (Clean Grip) | no drawing found |
| `Front_Squats_With_Two_Kettlebells` | Front Squats With Two Kettlebells | no drawing found |
| `Front_Two-Dumbbell_Raise` | Front Two-Dumbbell Raise | no drawing found |
| `Full_Range-Of-Motion_Lat_Pulldown` | Full Range-Of-Motion Lat Pulldown | no drawing found |
| `Gironda_Sternum_Chins` | Gironda Sternum Chins | no drawing found |
| `Glute_Ham_Raise` | Glute Ham Raise | no drawing found |
| `Glute_Kickback` | Glute Kickback | no drawing found |
| `Goblet_Squat` | Goblet Squat | fail: the drawing found is shows a dumbbell, not a kettlebell |
| `Good_Morning_off_Pins` | Good Morning off Pins | no drawing found |
| `Gorilla_Chin_Crunch` | Gorilla Chin/Crunch | no drawing found |
| `Groin_and_Back_Stretch` | Groin and Back Stretch | no drawing found |
| `Groiners` | Groiners | no drawing found |
| `Hamstring-SMR` | Hamstring-SMR | no drawing found |
| `Hang_Clean` | Hang Clean | no drawing found |
| `Hang_Clean_-_Below_the_Knees` | Hang Clean - Below the Knees | no drawing found |
| `Hang_Snatch` | Hang Snatch | no drawing found |
| `Hang_Snatch_-_Below_Knees` | Hang Snatch - Below Knees | no drawing found |
| `Hanging_Bar_Good_Morning` | Hanging Bar Good Morning | no drawing found |
| `Hanging_Pike` | Hanging Pike | no drawing found |
| `Heaving_Snatch_Balance` | Heaving Snatch Balance | no drawing found |
| `Heavy_Bag_Thrust` | Heavy Bag Thrust | no drawing found |
| `Hip_Circles_prone` | Hip Circles (prone) | no drawing found |
| `Hip_Extension_with_Bands` | Hip Extension with Bands | no drawing found |
| `Hip_Flexion_with_Band` | Hip Flexion with Band | no drawing found |
| `Hip_Lift_with_Band` | Hip Lift with Band | no drawing found |
| `Hug_A_Ball` | Hug A Ball | no drawing found |
| `Hug_Knees_To_Chest` | Hug Knees To Chest | no drawing found |
| `Hurdle_Hops` | Hurdle Hops | no drawing found |
| `Hyperextensions_Back_Extensions` | Hyperextensions (Back Extensions) | no drawing found |
| `Hyperextensions_With_No_Hyperextension_Bench` | Hyperextensions With No Hyperextension Bench | no drawing found |
| `IT_Band_and_Glute_Stretch` | IT Band and Glute Stretch | no drawing found |
| `Iliotibial_Tract-SMR` | Iliotibial Tract-SMR | no drawing found |
| `Inchworm` | Inchworm | unsure: the drawing found is only the plank part of the movement |
| `Incline_Bench_Pull` | Incline Bench Pull | no drawing found |
| `Incline_Cable_Chest_Press` | Incline Cable Chest Press | no drawing found |
| `Incline_Dumbbell_Bench_With_Palms_Facing_In` | Incline Dumbbell Bench With Palms Facing In | no drawing found |
| `Incline_Hammer_Curls` | Incline Hammer Curls | no drawing found |
| `Incline_Push-Up_Close-Grip` | Incline Push-Up Close-Grip | no drawing found |
| `Incline_Push-Up_Depth_Jump` | Incline Push-Up Depth Jump | no drawing found |
| `Incline_Push-Up_Reverse_Grip` | Incline Push-Up Reverse Grip | no drawing found |
| `Incline_Push-Up_Wide` | Incline Push-Up Wide | no drawing found |
| `Intermediate_Groin_Stretch` | Intermediate Groin Stretch | no drawing found |
| `Intermediate_Hip_Flexor_and_Quad_Stretch` | Intermediate Hip Flexor and Quad Stretch | no drawing found |
| `Internal_Rotation_with_Band` | Internal Rotation with Band | no drawing found |
| `Inverted_Row_with_Straps` | Inverted Row with Straps | no drawing found |
| `Iron_Crosses_stretch` | Iron Crosses (stretch) | no drawing found |
| `Isometric_Chest_Squeezes` | Isometric Chest Squeezes | no drawing found |
| `Isometric_Neck_Exercise_-_Front_And_Back` | Isometric Neck Exercise - Front And Back | no drawing found |
| `Isometric_Neck_Exercise_-_Sides` | Isometric Neck Exercise - Sides | no drawing found |
| `Isometric_Wipers` | Isometric Wipers | no drawing found |
| `Jackknife_Sit-Up` | Jackknife Sit-Up | no drawing found |
| `Janda_Sit-Up` | Janda Sit-Up | no drawing found |
| `Jerk_Balance` | Jerk Balance | no drawing found |
| `Jerk_Dip_Squat` | Jerk Dip Squat | no drawing found |
| `Jogging_Treadmill` | Jogging, Treadmill | no drawing found |
| `Keg_Load` | Keg Load | no drawing found |
| `Kettlebell_Arnold_Press` | Kettlebell Arnold Press | fail: the drawing found is shows two dumbbells, not one kettlebell |
| `Kettlebell_Dead_Clean` | Kettlebell Dead Clean | no drawing found |
| `Kettlebell_Figure_8` | Kettlebell Figure 8 | no drawing found |
| `Kettlebell_Hang_Clean` | Kettlebell Hang Clean | no drawing found |
| `Kettlebell_One-Legged_Deadlift` | Kettlebell One-Legged Deadlift | no drawing found |
| `Kettlebell_Pass_Between_The_Legs` | Kettlebell Pass Between The Legs | no drawing found |
| `Kettlebell_Pirate_Ships` | Kettlebell Pirate Ships | no drawing found |
| `Kettlebell_Pistol_Squat` | Kettlebell Pistol Squat | fail: the drawing found is shows no kettlebell |
| `Kettlebell_Seated_Press` | Kettlebell Seated Press | no drawing found |
| `Kettlebell_Seesaw_Press` | Kettlebell Seesaw Press | no drawing found |
| `Kettlebell_Sumo_High_Pull` | Kettlebell Sumo High Pull | no drawing found |
| `Kettlebell_Thruster` | Kettlebell Thruster | no drawing found |
| `Kettlebell_Turkish_Get-Up_Lunge_style` | Kettlebell Turkish Get-Up (Lunge style) | no drawing found |
| `Kettlebell_Turkish_Get-Up_Squat_style` | Kettlebell Turkish Get-Up (Squat style) | no drawing found |
| `Kettlebell_Windmill` | Kettlebell Windmill | no drawing found |
| `Kipping_Muscle_Up` | Kipping Muscle Up | no drawing found |
| `Knee_Across_The_Body` | Knee Across The Body | no drawing found |
| `Knee_Hip_Raise_On_Parallel_Bars` | Knee/Hip Raise On Parallel Bars | no drawing found |
| `Knee_Tuck_Jump` | Knee Tuck Jump | no drawing found |
| `Kneeling_Arm_Drill` | Kneeling Arm Drill | no drawing found |
| `Kneeling_Cable_Crunch_With_Alternating_Oblique_Twists` | Kneeling Cable Crunch With Alternating Oblique Twists | no drawing found |
| `Kneeling_Forearm_Stretch` | Kneeling Forearm Stretch | no drawing found |
| `Kneeling_High_Pulley_Row` | Kneeling High Pulley Row | no drawing found |
| `Kneeling_Hip_Flexor` | Kneeling Hip Flexor | no drawing found |
| `Kneeling_Jump_Squat` | Kneeling Jump Squat | no drawing found |
| `Kneeling_Single-Arm_High_Pulley_Row` | Kneeling Single-Arm High Pulley Row | no drawing found |
| `Kneeling_Squat` | Kneeling Squat | no drawing found |
| `Landmine_180s` | Landmine 180's | no drawing found |
| `Landmine_Linear_Jammer` | Landmine Linear Jammer | no drawing found |
| `Lateral_Bound` | Lateral Bound | no drawing found |
| `Lateral_Box_Jump` | Lateral Box Jump | no drawing found |
| `Lateral_Cone_Hops` | Lateral Cone Hops | no drawing found |
| `Lateral_Raise_-_With_Bands` | Lateral Raise - With Bands | no drawing found |
| `Latissimus_Dorsi-SMR` | Latissimus Dorsi-SMR | no drawing found |
| `Leg-Over_Floor_Press` | Leg-Over Floor Press | no drawing found |
| `Leg-Up_Hamstring_Stretch` | Leg-Up Hamstring Stretch | no drawing found |
| `Leg_Lift` | Leg Lift | no drawing found |
| `Leg_Pull-In` | Leg Pull-In | no drawing found |
| `Leverage_Chest_Press` | Leverage Chest Press | no drawing found |
| `Leverage_Deadlift` | Leverage Deadlift | no drawing found |
| `Leverage_High_Row` | Leverage High Row | no drawing found |
| `Leverage_Incline_Chest_Press` | Leverage Incline Chest Press | no drawing found |
| `Leverage_Iso_Row` | Leverage Iso Row | no drawing found |
| `Leverage_Shoulder_Press` | Leverage Shoulder Press | no drawing found |
| `Leverage_Shrug` | Leverage Shrug | no drawing found |
| `Linear_3-Part_Start_Technique` | Linear 3-Part Start Technique | no drawing found |
| `Linear_Acceleration_Wall_Drill` | Linear Acceleration Wall Drill | no drawing found |
| `Linear_Depth_Jump` | Linear Depth Jump | no drawing found |
| `Log_Lift` | Log Lift | no drawing found |
| `London_Bridges` | London Bridges | no drawing found |
| `Looking_At_Ceiling` | Looking At Ceiling | no drawing found |
| `Low_Cable_Crossover` | Low Cable Crossover | no drawing found |
| `Low_Pulley_Row_To_Neck` | Low Pulley Row To Neck | no drawing found |
| `Lower_Back-SMR` | Lower Back-SMR | no drawing found |
| `Lower_Back_Curl` | Lower Back Curl | no drawing found |
| `Lunge_Pass_Through` | Lunge Pass Through | no drawing found |
| `Lunge_Sprint` | Lunge Sprint | no drawing found |
| `Lying_Bent_Leg_Groin` | Lying Bent Leg Groin | no drawing found |
| `Lying_Cable_Curl` | Lying Cable Curl | unsure: the drawing found is on a bench, not on the floor |
| `Lying_Cambered_Barbell_Row` | Lying Cambered Barbell Row | no drawing found |
| `Lying_Close-Grip_Bar_Curl_On_High_Pulley` | Lying Close-Grip Bar Curl On High Pulley | no drawing found |
| `Lying_Close-Grip_Barbell_Triceps_Press_To_Chin` | Lying Close-Grip Barbell Triceps Press To Chin | no drawing found |
| `Lying_Crossover` | Lying Crossover | no drawing found |
| `Lying_Face_Down_Plate_Neck_Resistance` | Lying Face Down Plate Neck Resistance | no drawing found |
| `Lying_Face_Up_Plate_Neck_Resistance` | Lying Face Up Plate Neck Resistance | no drawing found |
| `Lying_Glute` | Lying Glute | no drawing found |
| `Lying_Hamstring` | Lying Hamstring | no drawing found |
| `Lying_High_Bench_Barbell_Curl` | Lying High Bench Barbell Curl | no drawing found |
| `Lying_One-Arm_Lateral_Raise` | Lying One-Arm Lateral Raise | no drawing found |
| `Lying_Prone_Quadriceps` | Lying Prone Quadriceps | no drawing found |
| `Lying_Rear_Delt_Raise` | Lying Rear Delt Raise | no drawing found |
| `Lying_Supine_Dumbbell_Curl` | Lying Supine Dumbbell Curl | no drawing found |
| `Lying_T-Bar_Row` | Lying T-Bar Row | no drawing found |
| `Lying_Triceps_Press` | Lying Triceps Press | no drawing found |
| `Machine_Shoulder_Military_Press` | Machine Shoulder (Military) Press | no drawing found |
| `Medicine_Ball_Chest_Pass` | Medicine Ball Chest Pass | no drawing found |
| `Medicine_Ball_Full_Twist` | Medicine Ball Full Twist | no drawing found |
| `Medicine_Ball_Scoop_Throw` | Medicine Ball Scoop Throw | no drawing found |
| `Middle_Back_Shrug` | Middle Back Shrug | no drawing found |
| `Middle_Back_Stretch` | Middle Back Stretch | no drawing found |
| `Mixed_Grip_Chin` | Mixed Grip Chin | no drawing found |
| `Monster_Walk` | Monster Walk | no drawing found |
| `Moving_Claw_Series` | Moving Claw Series | no drawing found |
| `Muscle_Snatch` | Muscle Snatch | no drawing found |
| `Muscle_Up` | Muscle Up | unsure: the drawing found is on a bar, not on rings |
| `Natural_Glute_Ham_Raise` | Natural Glute Ham Raise | no drawing found |
| `Neck-SMR` | Neck-SMR | no drawing found |
| `Oblique_Crunches` | Oblique Crunches | no drawing found |
| `Oblique_Crunches_-_On_The_Floor` | Oblique Crunches - On The Floor | no drawing found |
| `Olympic_Squat` | Olympic Squat | no drawing found |
| `On-Your-Back_Quad_Stretch` | On-Your-Back Quad Stretch | no drawing found |
| `On_Your_Side_Quad_Stretch` | On Your Side Quad Stretch | no drawing found |
| `One-Arm_High-Pulley_Cable_Side_Bends` | One-Arm High-Pulley Cable Side Bends | no drawing found |
| `One-Arm_Incline_Lateral_Raise` | One-Arm Incline Lateral Raise | no drawing found |
| `One-Arm_Kettlebell_Clean` | One-Arm Kettlebell Clean | no drawing found |
| `One-Arm_Kettlebell_Clean_and_Jerk` | One-Arm Kettlebell Clean and Jerk | no drawing found |
| `One-Arm_Kettlebell_Floor_Press` | One-Arm Kettlebell Floor Press | no drawing found |
| `One-Arm_Kettlebell_Jerk` | One-Arm Kettlebell Jerk | no drawing found |
| `One-Arm_Kettlebell_Military_Press_To_The_Side` | One-Arm Kettlebell Military Press To The Side | no drawing found |
| `One-Arm_Kettlebell_Para_Press` | One-Arm Kettlebell Para Press | no drawing found |
| `One-Arm_Kettlebell_Push_Press` | One-Arm Kettlebell Push Press | no drawing found |
| `One-Arm_Kettlebell_Row` | One-Arm Kettlebell Row | no drawing found |
| `One-Arm_Kettlebell_Snatch` | One-Arm Kettlebell Snatch | no drawing found |
| `One-Arm_Kettlebell_Split_Jerk` | One-Arm Kettlebell Split Jerk | no drawing found |
| `One-Arm_Kettlebell_Split_Snatch` | One-Arm Kettlebell Split Snatch | no drawing found |
| `One-Arm_Kettlebell_Swings` | One-Arm Kettlebell Swings | no drawing found |
| `One-Arm_Long_Bar_Row` | One-Arm Long Bar Row | no drawing found |
| `One-Arm_Medicine_Ball_Slam` | One-Arm Medicine Ball Slam | no drawing found |
| `One-Arm_Open_Palm_Kettlebell_Clean` | One-Arm Open Palm Kettlebell Clean | no drawing found |
| `One-Arm_Overhead_Kettlebell_Squats` | One-Arm Overhead Kettlebell Squats | no drawing found |
| `One-Arm_Side_Laterals` | One-Arm Side Laterals | no drawing found |
| `One_Arm_Against_Wall` | One Arm Against Wall | no drawing found |
| `One_Arm_Chin-Up` | One Arm Chin-Up | no drawing found |
| `One_Arm_Lat_Pulldown` | One Arm Lat Pulldown | no drawing found |
| `One_Half_Locust` | One Half Locust | no drawing found |
| `One_Handed_Hang` | One Handed Hang | no drawing found |
| `One_Knee_To_Chest` | One Knee To Chest | no drawing found |
| `Open_Palm_Kettlebell_Clean` | Open Palm Kettlebell Clean | no drawing found |
| `Otis-Up` | Otis-Up | no drawing found |
| `Overhead_Lat` | Overhead Lat | no drawing found |
| `Overhead_Slam` | Overhead Slam | no drawing found |
| `Overhead_Stretch` | Overhead Stretch | no drawing found |
| `Overhead_Triceps` | Overhead Triceps | no drawing found |
| `Pallof_Press_With_Rotation` | Pallof Press With Rotation | no drawing found |
| `Palms-Down_Dumbbell_Wrist_Curl_Over_A_Bench` | Palms-Down Dumbbell Wrist Curl Over A Bench | no drawing found |
| `Palms-Down_Wrist_Curl_Over_A_Bench` | Palms-Down Wrist Curl Over A Bench | no drawing found |
| `Palms-Up_Barbell_Wrist_Curl_Over_A_Bench` | Palms-Up Barbell Wrist Curl Over A Bench | no drawing found |
| `Palms-Up_Dumbbell_Wrist_Curl_Over_A_Bench` | Palms-Up Dumbbell Wrist Curl Over A Bench | no drawing found |
| `Pelvic_Tilt_Into_Bridge` | Pelvic Tilt Into Bridge | no drawing found |
| `Peroneals-SMR` | Peroneals-SMR | no drawing found |
| `Peroneals_Stretch` | Peroneals Stretch | no drawing found |
| `Physioball_Hip_Bridge` | Physioball Hip Bridge | no drawing found |
| `Pin_Presses` | Pin Presses | no drawing found |
| `Piriformis-SMR` | Piriformis-SMR | no drawing found |
| `Plate_Pinch` | Plate Pinch | no drawing found |
| `Plate_Twist` | Plate Twist | no drawing found |
| `Platform_Hamstring_Slides` | Platform Hamstring Slides | no drawing found |
| `Plie_Dumbbell_Squat` | Plie Dumbbell Squat | no drawing found |
| `Plyo_Kettlebell_Pushups` | Plyo Kettlebell Pushups | no drawing found |
| `Plyo_Push-up` | Plyo Push-up | no drawing found |
| `Posterior_Tibialis_Stretch` | Posterior Tibialis Stretch | no drawing found |
| `Power_Clean` | Power Clean | no drawing found |
| `Power_Clean_from_Blocks` | Power Clean from Blocks | no drawing found |
| `Power_Jerk` | Power Jerk | no drawing found |
| `Power_Partials` | Power Partials | no drawing found |
| `Power_Snatch` | Power Snatch | no drawing found |
| `Power_Snatch_from_Blocks` | Power Snatch from Blocks | no drawing found |
| `Power_Stairs` | Power Stairs | no drawing found |
| `Press_Sit-Up` | Press Sit-Up | no drawing found |
| `Prone_Manual_Hamstring` | Prone Manual Hamstring | no drawing found |
| `Prowler_Sprint` | Prowler Sprint | no drawing found |
| `Push-Ups_With_Feet_Elevated` | Push-Ups With Feet Elevated | no drawing found |
| `Push-Ups_With_Feet_On_An_Exercise_Ball` | Push-Ups With Feet On An Exercise Ball | no drawing found |
| `Push_Press_-_Behind_the_Neck` | Push Press - Behind the Neck | no drawing found |
| `Push_Up_to_Side_Plank` | Push Up to Side Plank | no drawing found |
| `Pushups_Close_and_Wide_Hand_Positions` | Pushups (Close and Wide Hand Positions) | no drawing found |
| `Pyramid` | Pyramid | no drawing found |
| `Quad_Stretch` | Quad Stretch | no drawing found |
| `Quadriceps-SMR` | Quadriceps-SMR | no drawing found |
| `Quick_Leap` | Quick Leap | no drawing found |
| `Rack_Delivery` | Rack Delivery | no drawing found |
| `Rack_Pull_with_Bands` | Rack Pull with Bands | no drawing found |
| `Rear_Leg_Raises` | Rear Leg Raises | no drawing found |
| `Recumbent_Bike` | Recumbent Bike | no drawing found |
| `Return_Push_from_Stance` | Return Push from Stance | no drawing found |
| `Reverse_Band_Bench_Press` | Reverse Band Bench Press | no drawing found |
| `Reverse_Band_Box_Squat` | Reverse Band Box Squat | no drawing found |
| `Reverse_Band_Deadlift` | Reverse Band Deadlift | no drawing found |
| `Reverse_Band_Power_Squat` | Reverse Band Power Squat | no drawing found |
| `Reverse_Band_Sumo_Deadlift` | Reverse Band Sumo Deadlift | no drawing found |
| `Reverse_Barbell_Preacher_Curls` | Reverse Barbell Preacher Curls | no drawing found |
| `Reverse_Cable_Curl` | Reverse Cable Curl | fail: the drawing found is shows a barbell, not a cable |
| `Reverse_Flyes` | Reverse Flyes | fail: the drawing found is shows standing bent over, not lying on an incline bench |
| `Reverse_Flyes_With_External_Rotation` | Reverse Flyes With External Rotation | no drawing found |
| `Reverse_Machine_Flyes` | Reverse Machine Flyes | fail: the drawing found is shows dumbbells, not a machine |
| `Rhomboids-SMR` | Rhomboids-SMR | no drawing found |
| `Rickshaw_Carry` | Rickshaw Carry | no drawing found |
| `Rickshaw_Deadlift` | Rickshaw Deadlift | no drawing found |
| `Rocket_Jump` | Rocket Jump | no drawing found |
| `Rocky_Pull-Ups_Pulldowns` | Rocky Pull-Ups/Pulldowns | no drawing found |
| `Romanian_Deadlift_from_Deficit` | Romanian Deadlift from Deficit | no drawing found |
| `Rope_Climb` | Rope Climb | no drawing found |
| `Rope_Crunch` | Rope Crunch | no drawing found |
| `Rope_Jumping` | Rope Jumping | no drawing found |
| `Rope_Straight-Arm_Pulldown` | Rope Straight-Arm Pulldown | no drawing found |
| `Round_The_World_Shoulder_Stretch` | Round The World Shoulder Stretch | no drawing found |
| `Rowing_Stationary` | Rowing, Stationary | no drawing found |
| `Runners_Stretch` | Runner's Stretch | no drawing found |
| `Running_Treadmill` | Running, Treadmill | no drawing found |
| `Sandbag_Load` | Sandbag Load | no drawing found |
| `Scissor_Kick` | Scissor Kick | no drawing found |
| `Scissors_Jump` | Scissors Jump | no drawing found |
| `Seated_Band_Hamstring_Curl` | Seated Band Hamstring Curl | no drawing found |
| `Seated_Barbell_Twist` | Seated Barbell Twist | no drawing found |
| `Seated_Bent-Over_One-Arm_Dumbbell_Triceps_Extension` | Seated Bent-Over One-Arm Dumbbell Triceps Extension | no drawing found |
| `Seated_Bent-Over_Rear_Delt_Raise` | Seated Bent-Over Rear Delt Raise | no drawing found |
| `Seated_Bent-Over_Two-Arm_Dumbbell_Triceps_Extension` | Seated Bent-Over Two-Arm Dumbbell Triceps Extension | no drawing found |
| `Seated_Biceps` | Seated Biceps | no drawing found |
| `Seated_Cable_Shoulder_Press` | Seated Cable Shoulder Press | no drawing found |
| `Seated_Calf_Stretch` | Seated Calf Stretch | no drawing found |
| `Seated_Dumbbell_Palms-Down_Wrist_Curl` | Seated Dumbbell Palms-Down Wrist Curl | no drawing found |
| `Seated_Dumbbell_Palms-Up_Wrist_Curl` | Seated Dumbbell Palms-Up Wrist Curl | no drawing found |
| `Seated_Dumbbell_Press` | Seated Dumbbell Press | no drawing found |
| `Seated_Flat_Bench_Leg_Pull-In` | Seated Flat Bench Leg Pull-In | no drawing found |
| `Seated_Floor_Hamstring_Stretch` | Seated Floor Hamstring Stretch | no drawing found |
| `Seated_Front_Deltoid` | Seated Front Deltoid | no drawing found |
| `Seated_Glute` | Seated Glute | no drawing found |
| `Seated_Good_Mornings` | Seated Good Mornings | no drawing found |
| `Seated_Hamstring` | Seated Hamstring | no drawing found |
| `Seated_Hamstring_and_Calf_Stretch` | Seated Hamstring and Calf Stretch | no drawing found |
| `Seated_Head_Harness_Neck_Resistance` | Seated Head Harness Neck Resistance | no drawing found |
| `Seated_Leg_Tucks` | Seated Leg Tucks | no drawing found |
| `Seated_One-Arm_Dumbbell_Palms-Down_Wrist_Curl` | Seated One-Arm Dumbbell Palms-Down Wrist Curl | no drawing found |
| `Seated_One-Arm_Dumbbell_Palms-Up_Wrist_Curl` | Seated One-Arm Dumbbell Palms-Up Wrist Curl | no drawing found |
| `Seated_One-arm_Cable_Pulley_Rows` | Seated One-arm Cable Pulley Rows | no drawing found |
| `Seated_Overhead_Stretch` | Seated Overhead Stretch | no drawing found |
| `Seated_Palm-Up_Barbell_Wrist_Curl` | Seated Palm-Up Barbell Wrist Curl | no drawing found |
| `Seated_Palms-Down_Barbell_Wrist_Curl` | Seated Palms-Down Barbell Wrist Curl | no drawing found |
| `Seated_Side_Lateral_Raise` | Seated Side Lateral Raise | no drawing found |
| `Seated_Two-Arm_Palms-Up_Low-Pulley_Wrist_Curl` | Seated Two-Arm Palms-Up Low-Pulley Wrist Curl | no drawing found |
| `See-Saw_Press_Alternating_Side_Press` | See-Saw Press (Alternating Side Press) | no drawing found |
| `Shotgun_Row` | Shotgun Row | no drawing found |
| `Shoulder_Circles` | Shoulder Circles | no drawing found |
| `Shoulder_Press_-_With_Bands` | Shoulder Press - With Bands | no drawing found |
| `Shoulder_Raise` | Shoulder Raise | no drawing found |
| `Shoulder_Stretch` | Shoulder Stretch | no drawing found |
| `Side-Lying_Floor_Stretch` | Side-Lying Floor Stretch | no drawing found |
| `Side_Bridge` | Side Bridge | no drawing found |
| `Side_Hop-Sprint` | Side Hop-Sprint | no drawing found |
| `Side_Jackknife` | Side Jackknife | no drawing found |
| `Side_Lateral_Raise` | Side Lateral Raise | no drawing found |
| `Side_Laterals_to_Front_Raise` | Side Laterals to Front Raise | no drawing found |
| `Side_Leg_Raises` | Side Leg Raises | no drawing found |
| `Side_Lying_Groin_Stretch` | Side Lying Groin Stretch | no drawing found |
| `Side_Neck_Stretch` | Side Neck Stretch | no drawing found |
| `Side_Standing_Long_Jump` | Side Standing Long Jump | no drawing found |
| `Side_To_Side_Chins` | Side To Side Chins | no drawing found |
| `Side_Wrist_Pull` | Side Wrist Pull | no drawing found |
| `Side_to_Side_Box_Shuffle` | Side to Side Box Shuffle | no drawing found |
| `Single-Arm_Cable_Crossover` | Single-Arm Cable Crossover | no drawing found |
| `Single-Arm_Linear_Jammer` | Single-Arm Linear Jammer | no drawing found |
| `Single-Arm_Push-Up` | Single-Arm Push-Up | no drawing found |
| `Single-Cone_Sprint_Drill` | Single-Cone Sprint Drill | no drawing found |
| `Single-Leg_High_Box_Squat` | Single-Leg High Box Squat | no drawing found |
| `Single-Leg_Hop_Progression` | Single-Leg Hop Progression | no drawing found |
| `Single-Leg_Lateral_Hop` | Single-Leg Lateral Hop | no drawing found |
| `Single-Leg_Leg_Extension` | Single-Leg Leg Extension | no drawing found |
| `Single-Leg_Stride_Jump` | Single-Leg Stride Jump | no drawing found |
| `Single_Dumbbell_Raise` | Single Dumbbell Raise | no drawing found |
| `Single_Leg_Butt_Kick` | Single Leg Butt Kick | no drawing found |
| `Single_Leg_Push-off` | Single Leg Push-off | no drawing found |
| `Sit-Up` | Sit-Up | no drawing found |
| `Sit_Squats` | Sit Squats | no drawing found |
| `Skating` | Skating | no drawing found |
| `Sled_Drag_-_Harness` | Sled Drag - Harness | no drawing found |
| `Sled_Overhead_Backward_Walk` | Sled Overhead Backward Walk | no drawing found |
| `Sled_Overhead_Triceps_Extension` | Sled Overhead Triceps Extension | no drawing found |
| `Sled_Push` | Sled Push | no drawing found |
| `Sled_Reverse_Flye` | Sled Reverse Flye | no drawing found |
| `Sled_Row` | Sled Row | no drawing found |
| `Sledgehammer_Swings` | Sledgehammer Swings | no drawing found |
| `Smith_Incline_Shoulder_Raise` | Smith Incline Shoulder Raise | no drawing found |
| `Smith_Machine_Behind_the_Back_Shrug` | Smith Machine Behind the Back Shrug | no drawing found |
| `Smith_Machine_Bent_Over_Row` | Smith Machine Bent Over Row | no drawing found |
| `Smith_Machine_Calf_Raise` | Smith Machine Calf Raise | no drawing found |
| `Smith_Machine_Hang_Power_Clean` | Smith Machine Hang Power Clean | no drawing found |
| `Smith_Machine_Hip_Raise` | Smith Machine Hip Raise | no drawing found |
| `Smith_Machine_Leg_Press` | Smith Machine Leg Press | no drawing found |
| `Smith_Machine_One-Arm_Upright_Row` | Smith Machine One-Arm Upright Row | no drawing found |
| `Smith_Machine_Overhead_Shoulder_Press` | Smith Machine Overhead Shoulder Press | no drawing found |
| `Smith_Machine_Pistol_Squat` | Smith Machine Pistol Squat | no drawing found |
| `Smith_Machine_Stiff-Legged_Deadlift` | Smith Machine Stiff-Legged Deadlift | no drawing found |
| `Smith_Single-Leg_Split_Squat` | Smith Single-Leg Split Squat | no drawing found |
| `Snatch` | Snatch | no drawing found |
| `Snatch_Balance` | Snatch Balance | no drawing found |
| `Snatch_Deadlift` | Snatch Deadlift | no drawing found |
| `Snatch_Pull` | Snatch Pull | no drawing found |
| `Snatch_Shrug` | Snatch Shrug | no drawing found |
| `Snatch_from_Blocks` | Snatch from Blocks | no drawing found |
| `Speed_Band_Overhead_Triceps` | Speed Band Overhead Triceps | no drawing found |
| `Speed_Box_Squat` | Speed Box Squat | no drawing found |
| `Spell_Caster` | Spell Caster | no drawing found |
| `Spider_Crawl` | Spider Crawl | no drawing found |
| `Spider_Curl` | Spider Curl | unsure: the drawing found is a straight bar held above a preacher pad, not an EZ bar hanging in front of it |
| `Spinal_Stretch` | Spinal Stretch | no drawing found |
| `Split_Clean` | Split Clean | no drawing found |
| `Split_Jerk` | Split Jerk | no drawing found |
| `Split_Jump` | Split Jump | no drawing found |
| `Split_Snatch` | Split Snatch | no drawing found |
| `Split_Squat_with_Dumbbells` | Split Squat with Dumbbells | no drawing found |
| `Squat_Jerk` | Squat Jerk | no drawing found |
| `Squat_with_Bands` | Squat with Bands | no drawing found |
| `Squat_with_Chains` | Squat with Chains | no drawing found |
| `Squat_with_Plate_Movers` | Squat with Plate Movers | no drawing found |
| `Stairmaster` | Stairmaster | no drawing found |
| `Standing_Alternating_Dumbbell_Press` | Standing Alternating Dumbbell Press | no drawing found |
| `Standing_Barbell_Press_Behind_Neck` | Standing Barbell Press Behind Neck | no drawing found |
| `Standing_Bent-Over_One-Arm_Dumbbell_Triceps_Extension` | Standing Bent-Over One-Arm Dumbbell Triceps Extension | no drawing found |
| `Standing_Bent-Over_Two-Arm_Dumbbell_Triceps_Extension` | Standing Bent-Over Two-Arm Dumbbell Triceps Extension | no drawing found |
| `Standing_Biceps_Stretch` | Standing Biceps Stretch | no drawing found |
| `Standing_Bradford_Press` | Standing Bradford Press | no drawing found |
| `Standing_Cable_Chest_Press` | Standing Cable Chest Press | no drawing found |
| `Standing_Cable_Lift` | Standing Cable Lift | no drawing found |
| `Standing_Cable_Wood_Chop` | Standing Cable Wood Chop | no drawing found |
| `Standing_Concentration_Curl` | Standing Concentration Curl | no drawing found |
| `Standing_Dumbbell_Calf_Raise` | Standing Dumbbell Calf Raise | fail: the drawing found is shows no dumbbells |
| `Standing_Dumbbell_Reverse_Curl` | Standing Dumbbell Reverse Curl | no drawing found |
| `Standing_Dumbbell_Straight-Arm_Front_Delt_Raise_Above_Head` | Standing Dumbbell Straight-Arm Front Delt Raise Above Head | no drawing found |
| `Standing_Dumbbell_Upright_Row` | Standing Dumbbell Upright Row | no drawing found |
| `Standing_Elevated_Quad_Stretch` | Standing Elevated Quad Stretch | no drawing found |
| `Standing_Front_Barbell_Raise_Over_Head` | Standing Front Barbell Raise Over Head | no drawing found |
| `Standing_Gastrocnemius_Calf_Stretch` | Standing Gastrocnemius Calf Stretch | no drawing found |
| `Standing_Hamstring_and_Calf_Stretch` | Standing Hamstring and Calf Stretch | no drawing found |
| `Standing_Hip_Circles` | Standing Hip Circles | no drawing found |
| `Standing_Hip_Flexors` | Standing Hip Flexors | no drawing found |
| `Standing_Lateral_Stretch` | Standing Lateral Stretch | no drawing found |
| `Standing_Long_Jump` | Standing Long Jump | no drawing found |
| `Standing_Low-Pulley_Deltoid_Raise` | Standing Low-Pulley Deltoid Raise | no drawing found |
| `Standing_Low-Pulley_One-Arm_Triceps_Extension` | Standing Low-Pulley One-Arm Triceps Extension | no drawing found |
| `Standing_Military_Press` | Standing Military Press | no drawing found |
| `Standing_Olympic_Plate_Hand_Squeeze` | Standing Olympic Plate Hand Squeeze | no drawing found |
| `Standing_One-Arm_Cable_Curl` | Standing One-Arm Cable Curl | no drawing found |
| `Standing_One-Arm_Dumbbell_Triceps_Extension` | Standing One-Arm Dumbbell Triceps Extension | no drawing found |
| `Standing_Palm-In_One-Arm_Dumbbell_Press` | Standing Palm-In One-Arm Dumbbell Press | no drawing found |
| `Standing_Palms-In_Dumbbell_Press` | Standing Palms-In Dumbbell Press | no drawing found |
| `Standing_Palms-Up_Barbell_Behind_The_Back_Wrist_Curl` | Standing Palms-Up Barbell Behind The Back Wrist Curl | no drawing found |
| `Standing_Pelvic_Tilt` | Standing Pelvic Tilt | no drawing found |
| `Standing_Rope_Crunch` | Standing Rope Crunch | no drawing found |
| `Standing_Soleus_And_Achilles_Stretch` | Standing Soleus And Achilles Stretch | no drawing found |
| `Standing_Toe_Touches` | Standing Toe Touches | no drawing found |
| `Standing_Two-Arm_Overhead_Throw` | Standing Two-Arm Overhead Throw | no drawing found |
| `Star_Jump` | Star Jump | no drawing found |
| `Step-up_with_Knee_Raise` | Step-up with Knee Raise | no drawing found |
| `Step_Mill` | Step Mill | no drawing found |
| `Stiff-Legged_Barbell_Deadlift` | Stiff-Legged Barbell Deadlift | no drawing found |
| `Stiff-Legged_Dumbbell_Deadlift` | Stiff-Legged Dumbbell Deadlift | no drawing found |
| `Stiff_Leg_Barbell_Good_Morning` | Stiff Leg Barbell Good Morning | no drawing found |
| `Stomach_Vacuum` | Stomach Vacuum | no drawing found |
| `Straight_Bar_Bench_Mid_Rows` | Straight Bar Bench Mid Rows | no drawing found |
| `Straight_Raises_on_Incline_Bench` | Straight Raises on Incline Bench | no drawing found |
| `Stride_Jump_Crossover` | Stride Jump Crossover | no drawing found |
| `Sumo_Deadlift_with_Bands` | Sumo Deadlift with Bands | no drawing found |
| `Sumo_Deadlift_with_Chains` | Sumo Deadlift with Chains | no drawing found |
| `Supine_Chest_Throw` | Supine Chest Throw | no drawing found |
| `Supine_One-Arm_Overhead_Throw` | Supine One-Arm Overhead Throw | no drawing found |
| `Supine_Two-Arm_Overhead_Throw` | Supine Two-Arm Overhead Throw | no drawing found |
| `Suspended_Fallout` | Suspended Fallout | no drawing found |
| `Suspended_Push-Up` | Suspended Push-Up | no drawing found |
| `Suspended_Reverse_Crunch` | Suspended Reverse Crunch | no drawing found |
| `Suspended_Row` | Suspended Row | no drawing found |
| `Suspended_Split_Squat` | Suspended Split Squat | no drawing found |
| `Svend_Press` | Svend Press | no drawing found |
| `The_Straddle` | The Straddle | no drawing found |
| `Tire_Flip` | Tire Flip | no drawing found |
| `Toe_Touchers` | Toe Touchers | no drawing found |
| `Torso_Rotation` | Torso Rotation | no drawing found |
| `Trail_Running_Walking` | Trail Running/Walking | no drawing found |
| `Tricep_Side_Stretch` | Tricep Side Stretch | no drawing found |
| `Triceps_Stretch` | Triceps Stretch | no drawing found |
| `Tuck_Crunch` | Tuck Crunch | no drawing found |
| `Two-Arm_Kettlebell_Clean` | Two-Arm Kettlebell Clean | no drawing found |
| `Two-Arm_Kettlebell_Jerk` | Two-Arm Kettlebell Jerk | no drawing found |
| `Two-Arm_Kettlebell_Military_Press` | Two-Arm Kettlebell Military Press | no drawing found |
| `Two-Arm_Kettlebell_Row` | Two-Arm Kettlebell Row | no drawing found |
| `Underhand_Cable_Pulldowns` | Underhand Cable Pulldowns | no drawing found |
| `Upper_Back-Leg_Grab` | Upper Back-Leg Grab | no drawing found |
| `Upper_Back_Stretch` | Upper Back Stretch | no drawing found |
| `Upright_Row_-_With_Bands` | Upright Row - With Bands | no drawing found |
| `Upward_Stretch` | Upward Stretch | no drawing found |
| `V-Bar_Pulldown` | V-Bar Pulldown | no drawing found |
| `V-Bar_Pullup` | V-Bar Pullup | no drawing found |
| `Vertical_Swing` | Vertical Swing | no drawing found |
| `Walking_Treadmill` | Walking, Treadmill | no drawing found |
| `Weighted_Ball_Hyperextension` | Weighted Ball Hyperextension | no drawing found |
| `Weighted_Bench_Dip` | Weighted Bench Dip | no drawing found |
| `Weighted_Crunches` | Weighted Crunches | fail: the drawing found is shows a plate, but the exercise is listed with a medicine ball |
| `Weighted_Jump_Squat` | Weighted Jump Squat | no drawing found |
| `Weighted_Sit-Ups_-_With_Bands` | Weighted Sit-Ups - With Bands | no drawing found |
| `Weighted_Squat` | Weighted Squat | no drawing found |
| `Wide-Grip_Pulldown_Behind_The_Neck` | Wide-Grip Pulldown Behind The Neck | no drawing found |
| `Wide-Grip_Rear_Pull-Up` | Wide-Grip Rear Pull-Up | no drawing found |
| `Wide-Grip_Standing_Barbell_Curl` | Wide-Grip Standing Barbell Curl | no drawing found |
| `Wide_Stance_Stiff_Legs` | Wide Stance Stiff Legs | no drawing found |
| `Wind_Sprints` | Wind Sprints | no drawing found |
| `Windmills` | Windmills | no drawing found |
| `Wrist_Circles` | Wrist Circles | no drawing found |
| `Wrist_Roller` | Wrist Roller | no drawing found |
| `Wrist_Rotations_with_Straight_Bar` | Wrist Rotations with Straight Bar | no drawing found |
| `Yoke_Walk` | Yoke Walk | no drawing found |
