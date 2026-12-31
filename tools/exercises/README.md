# Almanac exercise library: free-exercise-db and wger data, free drawings

Builds `Sources/AlmanacCore/Training/Resources/exercise-library.json`, the
drawings in `Training/Resources/everkinetic/` and `open-exercise-art/`, their
licence records in `exercise-pictures.json`, and
`docs/features/exercise-merge-log.md`. It also compresses workout-guide's
drawings where they are; doing that twice changes nothing. The app installs the library after
workout-guide's rows (`ExerciseLibrarySeed`, Migration 066).

```sh
cd tools/exercises
python3 -m almanac_exercises fetch   # pinned commits → ~/ALManac-exercise-data (or ALMANAC_EXERCISE_DATA)
python3 -m almanac_exercises build   # → the bundled JSON, pictures and merge log
python3 -m unittest discover -s tests -t .
```

Needs Python ≥ 3.9 and Pillow. Source data never enters the repository; the
commits are pinned in `build.py` and `pictures.py`.

## Pictures (owner, 2026-12-31)

Only CC0 / public domain, CC BY, CC BY-SA and CC BY-ND pictures may ship; the
build stops on any other. `picture-matches.json` lists the 164 drawings
proposed for free-exercise-db's exercises with the verdict of the check by eye:
`pass` ships, `fail` and `unsure` do not. An exercise without a passed drawing
is hidden. free-exercise-db's photos are never used, and nothing new goes in a
folder of that name.

Each picture is at most 512 px on its longer side: white lines with 16 levels
of transparency, 4 bits a pixel. The build stops if one is over 30 KB or all of
them together are over 6 MB.

## The rule (owner, 2026-10-19)

One record per real exercise across workout-guide, free-exercise-db and wger.
Names are normalised (case, plurals, equipment words, `push-up` = `pushup`)
and compared together with muscle group and equipment:

- equal names: **same**, merged;
- names that differ only by neutral words (`NB`, `HD`, `Legend`), or overlap
  by 0.75 or more with no variation word between them: **unsure**, merged;
- a variation word (`incline`, `seated`, `weighted`, a body part…) keeps them
  apart.

Muscle group and equipment are checked per merged group, so a row that
states no equipment cannot chain a dumbbell curl to a machine curl. Every
member's fields are kept with its source; disagreements keep both values and
are listed in the merge log. A group with no graphic (wger-only) is held; one whose
photo has no replacement is hidden.
