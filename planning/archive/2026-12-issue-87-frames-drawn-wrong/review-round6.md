# Code check, round 6 (branch 87, HEAD 36a836b)

## Checklist read

- `code-check-python.md`: in full
- `code-check.md`: the prose of all 14 H3s under `## Mechanisms`, table rows skipped, plus 3 headings ("Documentation Staleness", "Do not edit files a long test run is reading", "A link to a repo-hosted artifact must be *tracked*, not merely present"); the other 22 headings not read
- `code-check-r.md`: 1 heading read ("Two renders of one Rmd at the same time swap their text, because both write `<name>.knit.md`"), 141 not
- `code-check-shell.md`: 1 heading read ("`aws s3 cp` cannot tell a missing key from a missing bucket"), 78 not
- `code-check-spatial.md`: 3 headings read ("A shift measured on one grid is wrong when applied on another", "GDAL applies `-srcnodata` and an alpha mask together, and the mask loses" in its first 4,500 characters, "A raster's drawn footprint is its valid data, not its extent"), 100 not

Headings that name something only the frozen code uses were not read again; rounds 1 to 3 covered that code.

index, diff and changed files read from file

## Findings

All three are in the uncommitted draft, `data/logs/scratch87/archive_README.md`. Both round 5 fixes hold, and nothing committed since round 3 disagrees with them.

- **[severity: fragile]** `data/logs/scratch87/archive_README.md:31` — "the pictures to look at before the sync, `data/logs/render/20261228-*`" is true of one of the three folders the pattern matches. `20261228-rotation/` and `20261228-collar/` were drawn before the build.
  - In `20261228-rotation/` (files of 08:44, 02 started 14:42), `a.png`, `c.png` and `d.png` show `bcc73`, `bcc74`, `bc5674`, `bc5675` and `bcb00003` as published, still turned against their terrain, with nothing on the picture saying so. `20261228-collar/` shows the `srcnodata` trial that was dropped.
  - It matters because the plan's publish step says "look at the side-by-side pictures first, and do not sync if a frame sits turned". Someone following this line meets turned frames and has reason to stop a sound sync.
  - Name `20261228-build/` as the pictures to look at, and the other two as evidence from before the build.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** `data/logs/scratch87/archive_README.md:10` — "`bcc73` was first judged against `bcb00003`" is true of one of the two frames judged. `bcc73` 23 was set beside the 2000 frame; `bcc73` 19 was set beside a 1980 frame, and that one gave the right answer, a half turn.
  - `research/rotation_placement.md:120` and `planning/active/findings.md:137` both say so, and `findings.md:112` rests the roll's result on frame 19, calling 23 barely decided. `20261228-rotation/bcc73_019.png` and `bcc73_023.png` show the two references.
  - No record says which came first. As written, the sentence hides what raised the doubt: two frames of one roll gave opposite answers. Say that `bcc73` 19 matched a 1980 frame turned and `bcc73` 23 matched `bcb00003` as published, and the terrain settled it.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** `data/logs/scratch87/archive_README.md:12` — "The issue took its 17 rolls for all that published on an assumed rotation" puts the mistake in the wrong place. #81 as filed calls them "the rolls to measure next, most doubtful first", and itself names two more that publish on a default (`bc4262` and `bc4269`, 43 frames).
  - "All 17 that publish on a default" was written at the plan gate: `task_plan.md:20` still has it, with the correction above it, and #81 carried it only in the decision added that day, since corrected. A reader who opens #81 to check finds the opposite of what the README says.
  - Low impact. "The plan took #81's 17 rolls for all ..." is what the record supports. The 243 is right.
  - **Rule:** none

## The two round 5 fixes, checked first

- **`NEWS.md:15`** (reworded before). Holds for each of the three rolls. `bc5674` and `bcc73` have both a later frame (`bc5674_254.png`, `bc5674_264.png`, `bcc73_019.png`, `bcc73_023.png`) and the terrain (`a.png`, `c.png`). `bcb00003` has the terrain alone. The draft's own sentence on these rolls says the same.
- **`task_plan.md:198`** (reworded before). Holds: the 14 rolls in `p6_window.log` besides `bc5688` are the 11 newly `measured` and the 3 `reviewed`, and `bc5688` changes 31 rows.

## Enumeration: the draft's claims

| # | claim | member that could differ | result |
|---|---|---|---|
| 1 | the published frames drawn wrong are rebuilt once | frames seen off their ground and left | not counted as a finding: `bc7483` 268 and 274, `bc7328` 239 and `bc7434` 124 lie 1.0 to 1.9 km off and are not moved (`findings.md`, #88). The draft names what else is left, but not these |
| 2 | nothing published; fly 0.24.3 | the 1,182 | holds |
| 3 | the guard needs both JSON and receipt; the old one counted lines, one a folder | receipts | holds |
| 4 | 21 turned; which rolls by measuring, which by eye and against what | each of five rolls | holds: 6, 1, 5, 1, 8 |
| 5 | three set by the owner | `bcb00003` | holds: decision of 2026-12-28 |
| 6 | nine rolls at the value they had, 1,130 frames | each roll | holds: 236, 133, 105, 233, 31, 233, 80, 10, 69, all at 90 |
| 7 | 30 by their own shift, 147 by its line's; 1.3 to 2.0 km | 147 | holds |
| 8 | black as empty made holes in dark ground; 22 stay | `bcb01002`'s 5 | holds as written; `build_checks.md` gives that roll's own result |
| 9 | `bcc73` first judged against `bcb00003` | `bcc73` 19 | **finding** |
| 10 | 229 still on a series rotation, few looked at | rolls in the items | holds |
| 11 | first correlation held size fixed and found nothing | the frames it was tried on | holds, as `findings.md` has it |
| 12 | 123 and 141 to 146 rejected at first; 23, then 30 | count | holds: 7 and 23 |
| 13 | the issue took 17 for all; there were 243 | #81 as filed | **finding**; 243 holds |
| 14 | line 1 of both imported tables names the commit | each table | holds: both name the same one |
| 15 | 63,241 files, 1,182 COGs, none added or removed, `collection.json` the same | any | holds |
| 16 | every item and receipt rewritten, no other difference outside those frames | the other 19,898 | holds, in `compare.log` |
| 17 | 21,080 of 21,080 pass | any | holds |
| 18 | 12,672 on 243 to 11,521 on 229; 3,251 to 4,383 | each label | holds: recomputed from both sets of items; 14 rolls differ and no other |
| 19 | 30 frames, median 0, at most 17 m against 2019 | 148 | holds: 17.0 m; that 148 is no longer confident is in the linked file |
| 20 | 28 of them against 2013: median 109, at most 237 m | 134, 137 | holds: those two lock at another turn, and 147 is left out |
| 21 | 18 relabelled frames, two a roll, same pixels; 22 collar frames byte for byte | each row | holds |
| 22 | 5 h 14 min, 1 h 17 min, 2 h, 36 min, 6 min | each step | holds against the start and end files |
| 23 | 258 labels, eight Python files | each part, each file | holds: none skipped |
| 24 | pictures to look at, `20261228-*` | the two folders from before the build | **finding** |
| 25 | ten of 21, on all five rolls, each beside its terrain | each roll | holds: 2, 1, 2, 1, 4, and each lines up |
| 26 | seven `bc5688` frames, each beside a 2019 frame | 148, drawn apart from the other six | holds |
| 27 | published, rebuilt, difference; pictures that must not change | each folder | holds |
| 28 | the three `research/` links | from `planning/archive/<dir>/` | resolve, and the files are tracked |

## The text since round 3, and the branch

- `NEWS.md`, `CLAUDE.md`, the README's two changed sentences, `collection_history.md`, `rotation_placement.md`, `build_checks.md`, `progress.md` and `findings.md` agree with each other and with the draft on each count above.
- `bc5688` was recomputed from `cog_a.csv` and `cog_b.csv`: 147 and 148 are the only frames not confident, as `rotation_placement.md` says.
- The bodies of #78, #81, #82, #86 and #88 agree with the draft except as in the third finding.

## Private text

The draft was searched for user paths, addresses, ports, remote access terms and credentials, and read for bare names: nothing found.

Not run: the test suites, any pipeline stage, and the digital measurement.
