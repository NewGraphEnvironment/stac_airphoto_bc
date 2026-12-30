# Plan review of #88 (Plan agent, 2026-12-30), and what was done with each finding

Read-only review against the issue and the code, run beside Phase 1. "Checked" is what this session confirmed itself.

| finding | what it says | disposition |
|---|---|---|
| B1 | `measure()`'s grid was `bc5688`'s; the assumed frames are 2 to 18 km across, so shifts wrap or it raises | taken: the grid scales to 160 cells a frame; controls reported by frame width, a width no control covers goes to the eye |
| B2 | `overlap_rows()` relabels any listed roll that decides, right or turned; `ASSUMED_ROLLS` is pinned at 17 | taken, checked: #88's rolls get their own list, and a row only at a value other than the published one |
| B3 | the pool cannot pickle a `Grid` | taken, checked: the first controls run died on it |
| G1 | a turn or place with too little overlap scores -1, so a noise score "wins" | taken, checked in the code: such a row is never clear |
| G2 | most relief first may hurt the score, since a flat footprint smears relief | the planned rule met its bar on the controls (16 of 27, 15 of 30), so the other was not tried |
| G3 | surveys up to 240 m apart in one mosaic make a seam | taken: each digital year is scored apart, and one that reads another turn is not outvoted |
| G4 | film references have almost no control | taken: controls are scored against digital and against film, apart |
| G5 | a control drawn turned only permutes the four scores | taken: three frames drawn turned, as a sign check |
| G6 | a screen that never decides passes its controls | taken: a kind of reference passes a roll only if at least half its control rolls agree and none reads another turn clear |
| G7 | a control's own roll must not be its reference | already so |
| G8 | the eye has no control | taken: known frames, some drawn turned, are mixed in unlabelled |
| A1 | the 0.05 margin comes from one roll | the controls report the largest wrong margin |
| A2 | two digital surveys (2012, 2018) were never checked | taken: drawn beside the terrain first |
| O1, O2 | review and commit before the rebuild, or 01 runs twice | taken |
| O3 | upgrading fresh just before the snapshot check confounds it | taken: the upgrade is left out |
| O4 | the byte check has no baseline | run the committed script too, only if the table differs |
| C1 | `window_agree-check.py --snapshot` names 20 frames and counts unpublished ones | taken: the windows are compared directly, by roll |
| C2 | three of the four off-ground frames are not in the screen | taken: `--frames` scores named frames |
| C3 | only three of move 5's five turned rolls can be scored | taken |
| C4 | `candidate` and `agrees` can both hold | `candidate` wins, stated |
| C5, C6 | no final outcome per roll; no rule from a reading to a table value | taken: an `outcome` column; the rule is pinned before Phase 4 sets a quarter turn |
