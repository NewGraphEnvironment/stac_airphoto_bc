# Code check, round 5 (branch 87, HEAD 09d73c8)

## Checklist read

The folder prepared for this round held an empty `index` and only `code-check-python.md` of the full texts. The index and the other four were read from round 4's folder, prepared the same day; its Python file is byte for byte this round's.

- `code-check-python.md`: in full
- `code-check.md`: the prose of all 14 H3s under `## Mechanisms`, table rows skipped, plus 2 headings ("Documentation Staleness", "Do not edit files a long test run is reading"); 23 other headings not read
- `code-check-r.md`: 2 headings read ("Two renders of one Rmd at the same time swap their text, because both write `<name>.knit.md`", "Rscript reads a script as it runs, so never edit a script while a run of it is in flight"), the rest not
- `code-check-shell.md`: 1 heading read ("`aws s3 cp` cannot tell a missing key from a missing bucket"), the rest not
- `code-check-spatial.md`: 3 headings read ("A shift measured on one grid is wrong when applied on another", "GDAL applies `-srcnodata` and an alpha mask together, and the mask loses", "A raster's drawn footprint is its valid data, not its extent"), the rest not

Headings in the R, shell and spatial files that name something only the frozen code uses were not read again; rounds 1 to 3 covered that code.

index (round 4's copy), diff and changed files read from file

## Findings

Both are in markdown, so fixing them moves no `pipeline_sha` and leaves the build standing. Neither is inside a round 4 fix: all five of those fixes hold.

- **[severity: fragile]** `NEWS.md:15` — "the other three ... are `reviewed`, set by eye against later frames and the terrain" is not true of `bcb00003`. Every record of that roll shows it set against the terrain alone.
  - `research/rotation_placement.md:121-124` gives its evidence as the valley floor from the terrain model, and all 8 of its frames are drawn that way in `data/logs/render/20261228-rotation/d.png`. The Phase 2 table in `findings.md` has no row for it, and no log I found compares it with a later frame.
  - In that work it was itself the later frame: `bcc73` 23 matched it as published, and that match was misleading because `bcb00003` was a half turn out. So the sentence credits it with the kind of check that failed there.
  - It is true of `bc5674` and `bcc73`, which had both. This text becomes the release note. Say that `bc5674` and `bcc73` were set against later frames and the terrain, and `bcb00003` against the terrain.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** `planning/active/task_plan.md:198` — the box now ticked says "the only rows that changed are the measured rolls' rotation and label and `bc5688`'s 31 shifts and labels". Three rolls that are not `measured` changed too: `bc5674`, `bcc73` and `bcb00003`, 19 published frames, now `reviewed`.
  - `data/logs/rebuild87/p6_window.log` lists all three, and `progress.md` counts them in the 21 turned. `bcb00003` was never measured at all. Nothing unexpected moved; only the ticked wording is short.
  - Low impact, and the same kind as round 4's pictures box: a plan line written before the three rolls were added, ticked as done. Add "and the three reviewed rolls'".
  - **Rule:** code-check.md "Documentation Staleness"

## Enumeration: 40 group claims in the text added since round 3

Same mechanism as rounds 1 to 4, and both findings are it.

| # | where | claim | member that could differ | result |
|---|---|---|---|---|
| 1 | `NEWS.md` | 21 turned, a quarter or half turn, each roll's old and new value | each of five rolls | holds: 6, 1 (90 to 0); 5, 1, 8 (90 to 270) |
| 2 | `NEWS.md` | `bc5675` and `bcc74` measured from their own frames | each | holds |
| 3 | `NEWS.md` | the other three set against later frames and the terrain | `bcb00003` | **finding** |
| 4 | `NEWS.md` | the other three "did not decide that way or were not measured" | `bcb00003` | holds: not measured |
| 5 | `NEWS.md` | nine rolls, 1,130 frames, same value, label only | each roll | holds: 236, 133, 105, 233, 31, 233, 80, 10, 69, all at 90; `compare.log` has only 52 grids moved, the 21 turned and `bc5688`'s 31 |
| 6 | `NEWS.md`, `CLAUDE.md` | 229 rolls on a default | rolls in the items | holds |
| 7 | `NEWS.md`, `CLAUDE.md` | 31 frames move 1.3 to 2.0 km | 123, 135, 147 | holds: 1,285, 2,032 and 1,770 m |
| 8 | `NEWS.md` (round 4 fix) | 30 shifts measured against 2019 | each of 30 | holds: each within 0.1 m of its 2019 row |
| 9 | `NEWS.md` | 147 matched none, takes its line's shift | 147 | holds: a fit over the line's other nine |
| 10 | `NEWS.md` | tried on all 22; also made holes in dark ground | `bcb01002`'s 5 | holds as written: tried on each; on those 5 the collar stays, with scraps cut out, which `build_checks.md` says |
| 11 | `CLAUDE.md` | collection, every item and every receipt backed up; stops by id | receipts | holds: the copy takes every `.json`, and the check reads both listings |
| 12 | `CLAUDE.md` | most footprints a few percent too large | 135 | holds: 29 of the 30 matched frames fit best below full size against 2019, median 0.94 |
| 13 | `CLAUDE.md` | many `roll_model` placements extrapolated | `bc5688` 147 | holds: 135 of 212, 147 not among them |
| 14 | `README` | `roll_model`: held-out check, or the measured frames around it | 147 | holds |
| 15 | `README` | most measured rotations from orthophotos, a few rolls from overlap | the 11 new rolls | holds: 32 of 46 rolls and 3,208 of 4,383 frames; "a few" is now 14 rolls |
| 16 | `README` | one roll's position against later digital frames | other rolls | holds |
| 17 | five area reports | every label and placement count | each AOI | holds against the ledgers joined to the items |
| 18 | five area reports | every roll in the `assumed_by_series` lists | each AOI | holds: 106, 129, 24, 24, 19 |
| 19 | `task_plan.md` | only the measured rolls' rows and `bc5688`'s changed | the three `reviewed` rolls | **finding** |
| 20 | `task_plan.md` | GeoTIFFs moved aside, COGs left | each roll named | holds: 1,161 files |
| 21 | `task_plan.md` (round 4 fix) | ten frames of the five turned rolls beside the terrain | each roll | holds: 2, 1, 2, 1, 4 |
| 22 | `task_plan.md` (round 4 fix) | each `bc5688` line beside its digital frame | the middle line | holds: 137 |
| 23 | `task_plan.md` | two frames of every changed roll | `bc5675`, `bcc74` | one each, and each has only one published frame |
| 24 | `progress.md` | windows agree on 3,752 shared frames | any | holds, in the log |
| 25 | `progress.md` | 1,182 changed, none unexpected; 21 and 1,161 | any | holds |
| 26 | `progress.md` | 02 wrote 1,182, 03 wrote 1,182 and left 19,898 | any | 03 holds in its log; 02 agrees with the 1,182 items that carry this build's commit |
| 27 | `progress.md` | 21,080 of 21,080 pass | any | holds |
| 28 | `progress.md` | other items and receipts differ only by the lock's hash | each of 19,898 | holds: items recomputed here, receipts from `compare.log` |
| 29 | `progress.md` | 22 collar frames byte for byte the published | each row | holds |
| 30 | `progress.md` | guard passes on 20,999 and 20,999, refuses with one out | item, receipt | holds: run again |
| 31 | `progress.md` | suites pass | each part, each file | holds: 7 parts, 8 files, none skipped |
| 32 | `progress.md` | 18 frames, published pixels and grid | each row | holds: 0 pixels differ |
| 33 | `collection_history.md` (round 4 fix) | fly 0.24.3 from pipeline commit `34eff7ccf3f3` | each of 1,182 items | holds: all carry both |
| 34 | `collection_history.md` (round 4 fix) | 31 move, 30 by their own shifts and 147 by its line's | 147 | holds |
| 35 | `collection_history.md` | 11,521 on 229 (12,672 on 243); 4,383 (3,251) | each label | holds |
| 36 | `collection_history.md` | 77 minutes, two hours, 36 and 6 | each step | holds |
| 37 | `rotation_placement.md` | all 30 within 17 m of 2019, median 0 | 125, 126, 127, 153 | holds: at most 17.02 m |
| 38 | `rotation_placement.md` | 2013 gave none; 28 it can place, median 109, at most 237 m | 134, 137, 147 | holds: 134 and 137 lock at another turn, 147 is not one of the 30 |
| 39 | `rotation_placement.md` (round 4 fix) | 148: 0 m, no longer confident, 156 m apart | 148; any other frame that lost confidence | holds: margins 0.022 and 0.042; it is the only one |
| 40 | `rotation_placement.md` (round 4 fix) | highway and two ponds line up in both | 147, 148 | holds in both pictures, to about 50 m |

## Other copies of the same facts

Searched `NEWS.md`, `CLAUDE.md`, `README.Rmd`, `README.md`, `index.html`, `scripts/`, `data-raw/`, `research/` and `planning/active/`.

- No copy of the wording round 4 corrected is left outside the review files.
- The three README forms carry the same two changed sentences.
- `CLAUDE.md:22` and `:64` say item JSONs are backed up and do not mention receipts. Incomplete beside line 30, not false.
- Issues #81 and #82 agree with the tables. #81 says pictures beside modern frames and the terrain decided `bc5674` and `bcc73`, and puts `bcb00003` apart, which is the wording `NEWS.md` lost.

## Private text

Lines added since the freeze were searched for user paths, addresses, ports, host tools, local env files and credentials: nothing found.

Not run: the test suites, any pipeline stage, and the digital measurement. Not checked: `findings.md`'s suite timings, which no log holds, and the exit codes of the three 01 processes.
