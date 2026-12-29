# Code check, round 4 (branch 87, HEAD fa75283)

## Checklist read

- `code-check-python.md`: in full
- `code-check.md`: the prose of all 14 H3s under `## Mechanisms`, table rows skipped, plus "Documentation Staleness"; 24 other headings not read
- `code-check-r.md`: 1 heading read ("Two renders of one Rmd at the same time swap their text"), the rest not
- `code-check-shell.md`: none read; this change has no shell in it
- `code-check-spatial.md`: 3 headings read ("A shift measured on one grid is wrong when applied on another", "A raster's drawn footprint is its valid data, not its extent", "A plain difference of two DEMs can hide a half-cell shift between them"), the rest not

index, diff and changed files read from file

## Findings

All five are in markdown, so fixing them moves no `pipeline_sha` and leaves the build standing. The build's counts all hold.

- **[severity: fragile]** `NEWS.md:21` — "30 carry a shift measured against 2019 or 2013 digital frames" is false: all 30 are against 2019. Every `correlator` row of `data-raw/placement_digital_shift.csv` equals the 2019 row of `data-raw/placement_digital.csv` to within 0.1 m, and `SHIFT_SURVEY` is `"2019"`. It also contradicts `research/rotation_placement.md:145` ("its own shift against 2019") and the new line 156 (the 2013 survey "gave none of them"). It matters because this text becomes the release note, and line 156's argument rests on 2013 being independent. The 2013 survey only helped decide whether a match could be trusted. Earlier rounds changed the prose on this roll's shifts.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** `research/collection_history.md:51` — "`bc5688`'s 31 move by their own shifts" is false for one frame. 30 do; 147 takes its line's fitted shift and is `roll_model`, as `NEWS.md:23`, `research/rotation_placement.md:147` and the plan say. This is the "30, and one by its line" fact that earlier rounds already changed once.
  - **Rule:** code-check.md "Documentation Staleness"

- **[severity: fragile]** `research/collection_history.md:48` — "on fly 0.24.3 (`34eff7ccf3f3`)" gives the pipeline commit in the place of fly's. `data/logs/rebuild87/03.log` reads `fly_sha=b563e4a39108, pipeline_sha=34eff7ccf3f3`, and the items carry `0.24.3+b563e4a39108`. A reader matching this line to an item's `processing:software` finds no such build. Name it as the pipeline commit.
  - **Rule:** none

- **[severity: fragile]** `research/rotation_placement.md:154` — "all 30 `correlator` frames lie within 17 m of their 2019 ground" and "Frame 147 still matches neither survey clearly" together leave out frame 148. On the built COGs the script's own rule no longer accepts 148: `confident` is `False` for it as well as for 147. Its 2019 margin is 0.022 and its 2013 margin 0.042, both under 0.05, and the two answers are 156 m apart, over the 150 m allowed for two weak matches.
  - The offsets are as written: 148's 2019 row is at zero, so 17 m does hold over all 30 rows. But 29 of them are confident matches and one is not.
  - "The 28 it can place" are likewise the frames whose 2013 row is at turn 0, 148 among them; 19 of the 28 stand clear by 0.05.
  - The frame does not look misplaced: beside 2019 frame `bcd19503_524` its ponds, side road and highway line up. Say that 148 is no longer a confident match and was checked by eye, as is said for 147. Round 1 raised the same frame.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** `planning/active/task_plan.md:214` — the ticked box says `cog_render-beside.py` was drawn "for every turned roll". `data/logs/render/20261228-build/beside/` holds `bc5688` frames only. The five turned rolls were drawn beside the terrain instead (`terrain.log`, `terrain2000.log`, 10 frames), which `progress.md` says and the plan does not. "Owed at the end" sends the owner to the side-by-side pictures before the sync, where no turned roll will be found. Word the box as what was done, or draw the pairs.
  - **Rule:** none

## The mechanism, and where it reaches

The same one as rounds 1 to 3: a statement about a group is written as true of each member. Four of the five findings are it (2019 or 2013; 31 and "their own"; all 30; every turned roll). Each group claim in the added text:

| claim | the member that could differ | result |
|---|---|---|
| 30 shifts, "2019 or 2013" | which survey each came from | **finding**: all 2019 |
| 31 "by their own shifts" | 147 | **finding** |
| 30 within 17 m; 147 alone unclear | 148 | **finding** |
| "for every turned roll" | `bc5674`, `bc5675`, `bcc73`, `bcc74`, `bcb00003` | **finding**: none beside a known frame |
| 31 frames move 1.3 to 2.0 km | 123, 135, and 147's fitted shift | holds: 1,285 to 2,032 m |
| 21 turned, each roll's count and value | each of five rolls | holds: 6, 1, 5, 1, 8 |
| `measured` or `reviewed`, per turned roll | each of five | holds |
| 1,130 on nine rolls, label only | each roll | holds: 236, 133, 105, 233, 31, 233, 80, 10, 69 |
| 18 frames, same pixels and grid | each row of `labels/summary.csv` | holds |
| 22 collar frames byte for byte | each row of `collar/summary.csv` | holds |
| no other COG moved | every COG | holds, and see below |
| "many" `roll_model` placements extrapolated | 135 of 212, in the table | holds |
| "most" footprints too large | 2019 scales | holds: 29 of 30 |

## Traced, and sound

- **What changed.** Recomputed without the comparison script: today's item checksums against the sha256 list from before the build give exactly 1,182 COGs, the same ids as `expected_changed.txt`. `compare.log` has 63,241 files before and after, none added or removed, and `collection.json` the same.
- **Labels.** 12,672 frames on 243 rolls before and 11,521 on 229 after; `measured` 3,251 and 4,383.
- **The five area reports.** Every rotation and placement count, and every roll in the `assumed_by_series` lists, equals the ledgers joined to today's items.
- **The lock.** The receipts' lock hash is the current `uv.lock`'s, and #84 is the last commit to it.
- **Times and counts.** 01, 02 (77 minutes), 03 (two hours), 05 (36 minutes) and the validation (6) match their start and end files. 02 set out to write 322, 31 and 831 frames, 1,184 in all; the two `bcd13305` frames failed as at every build, which leaves the 1,182 stated.
- **`bc5688` again.** 2019: median 0, at most 17.0 m. 2013 at turn 0 without 147: 28 frames, median 109 m, at most 237 m. Frame 147's features line up in its picture.
- **The backup guard.** Run again on the saved listings: passes on 20,999 and 20,999, and refuses with one item or one receipt taken out. `CLAUDE.md`'s wording matches `04_s3_upload.R`.
- **Suites.** Every part passes, none skipped, and nothing in `scripts/`, `data-raw/` or `tests/` has changed since `34eff7c`.
- **`README.Rmd`, `README.md` and `index.html`** carry the same two changed sentences. The page's table data is unchanged; only its element id moved.
- **Private text.** Added lines searched for user paths, host names, addresses, ports, credentials and private links: nothing found.

Not run: the two test suites, any pipeline stage, and the digital measurement.
