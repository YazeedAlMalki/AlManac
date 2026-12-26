# Body figure

A grey, headless figure drawn from a person's own measurements. Design:
`docs/superpowers/specs/2026-12-25-body-figure-design.md`.

## The shape

`figure-male.dat` and `figure-female.dat` are made by
`tools/body-figure/bake_body.py` from MakeHuman's shape files, commit
`a8bc2d54`, which its `LICENSE.ASSETS.md` puts under CC0. None of MakeHuman's
program code (AGPL) is used or copied.

`FigureBody` changes the shape until a tape around each of the nine parts reads
the wanted size. It draws nothing when a size is missing, or is under 0.68 or
over 2.1 times the starting shape's own, because the body would look distorted.

## Estimates

`FigureEstimator` guesses the parts a person has not measured from sex, height
and weight. `tools/body-figure/fit_ansur.py` works out its numbers from the US
Army's ANSUR II survey: 4,082 men and 1,986 women, measured in 2012.

- **Terms.** The Army's memo of 14 April 2017 says the databases "have been
  reviewed and cleared for UNLIMITED PUBLIC RELEASE". The download page (Penn
  State OPEN Design Lab) names no licence. Only the fitted numbers are in this
  repository, not the survey.
- **Limits.** It measured soldiers, so it does not stand for civilians or for
  people in Saudi Arabia. Arm and forearm were measured flexed.
- **Body types** move an estimate by amounts chosen by eye, not measured.

## On the screen

Bottom of Body circumferences (`Native/Almanac/BodyFigureView.swift`). Every
part is also in the list under the figure, which is how VoiceOver and anyone who
cannot tap the figure reaches it.

- The figure and the list show the later of two compared dates. The outline is
  always the earlier one, whichever was picked first.
- `BodyFigureView` is the whole list, with the screen's other rows passed in.
  Sheets attached to a group of sections open once per section and fail.
- UI tests plant readings on past days with `-AlmanacSeedFigure`
  (`FigureSeedPlan`), in debug builds only.
