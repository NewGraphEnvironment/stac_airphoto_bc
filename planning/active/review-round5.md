# Code-check round 5 (#88)

## Checklist read

- `code-check-python.md`: in full.
- `code-check.md`: the prose of all 14 headings under Mechanisms (table rows and evidence blocks skipped), and "Documentation Staleness". 24 headings not read.
- `code-check-r.md`, `code-check-shell.md`, `code-check-spatial.md`: no section read. Since 23897f9 no script, data-raw or test file changed (`git diff --name-only 23897f9..HEAD -- scripts data-raw tests` lists only `scripts/README.md`), so nothing there applies to a changed line.
- index, diff and changed files read from file. Of these, `records.diff` was read whole; the branch `diff` and `changed` were read only where a changed sentence depends on them.

## Enumeration

Recounted from the tables, windows, ledgers, item JSONs, logs and hash lists at e520a1c, not from another document. "Windows" is `data/window` against `data/_pre88/window`. "Eye table", "roll table" and "frame table" are `rotation_screen_eye.csv`, `rotation_screen_roll.csv` and `rotation_screen.csv`. "Keys" are the eight blind batches' key and reading files.

### 1. Sentences and cells `records.diff` adds or changes

| # | where | statement | verdict | source |
|---:|---|---|---|---|
| 1 | CLAUDE.md:87 | the terrain script takes ids, draws a frame beside its own terrain and mapped water, needs no known frame | true | the script's usage and docstring |
| 2 | CLAUDE.md:237 | `water_fetch-fwa.R` reads mapped water from fwapg for the terrain pictures | true | its connection and query lines |
| 3 | CLAUDE.md:351 | 228 published rolls keep `assumed_by_series` | true | windows: 228 rolls, 11,519 frames; the item JSONs: 11,519 |
| 4 | CLAUDE.md:351 | every one was checked on 2026-12-30 | true | the roll table holds the same 229 rolls as the old windows, no empty outcome |
| 5 | CLAUDE.md:351-352 | the label says how the value was set, the roll table what the check found | true | `aoi_rotation_for()`; the table's `outcome` |
| 6 | CLAUDE.md:352-353 | a roll a new window brings in is unchecked; screen it first | true | the tables cover the 229 only |
| 7 | CLAUDE.md:353 | film is a safe reference only when its own rotation is known | true | unchanged rule |
| 8 | CLAUDE.md:354 | 177 published frames, all of three rolls, show other ground | true by roll | 48 + 40 + 89 = 177; 27 of them were drawn, all `off_ground`, none scored clear. The other 150 are inferred from the roll |
| 9 | CLAUDE.md:354-355 | some frames of other rolls lie 0.5 to 3.6 km off | true | 40 frames clear over 500 m, up to 2.5 km; `bc7824` 155 about 3.6 km by eye |
| 10 | CLAUDE.md:355 | no rotation puts them right | true | no frame of the 229 rolls reads another turn clear; the three rolls fit at none |
| 11 | NEWS.md:5-6 | every roll on an assumed rotation was checked: 229 rolls, 11,521 frames | true | old windows and the published list |
| 12 | NEWS.md:6 | 225 are the right way up | true | roll table |
| 13 | NEWS.md:6-7 | `bc5255`'s two frames (1967) were a quarter turn out, rebuilt at 270, `reviewed`, set by eye against a mapped lake | true | item properties and COG tags of 1259564 and 1259565; the two terrain pictures |
| 14 | NEWS.md:7-8 | the other rolls keep their label | true | row 3 |
| 15 | NEWS.md:9-10 | 177 frames of three rolls show other ground, not corrected, the catalogue's positions look wrong | true | row 8; #91 |
| 16 | README.Rmd:176 | every roll published on a default was checked on 2026-12-30, against digital frames, known film or the terrain | true | row 4; 221 rolls were scored, the 8 others read by eye |
| 17 | README.Rmd:176 | frames stay where the catalogue puts them | true | unchanged |
| 18 | README.Rmd:176 | for some that is not the ground they show: all 177 of three rolls | true | row 8 |
| 19 | README.Rmd:176 | "and a few on other rolls" | **false** | 40 frames on 29 other rolls, of 265 that stand clear, with at most three scored a roll (finding 4) |
| 20-23 | README.md:208-213 | the same four | as 16 to 19 | rendered text matches the source |
| 24-28 | the five reports, line 3 | Generated 2026-12-30 | true | 01's logs, 16:04Z to 18:27Z |
| 29 | se_c.md:44 | `assumed_by_series` 87 | true | ledger: 87 |
| 30 | se_c.md:45 | `reviewed` 5 | true | ledger: 5 |
| 31 | se_c.md:56 | 18 rolls named, `bc5255` gone | true | same set as the ledger; the other four reports' unchanged counts and rolls match theirs too |
| 32 | collection_history.md:4 | #88 among the issues | true | |
| 33 | :63 | built 2026-12-30, fly 0.24.3, pipeline `23897f9bd684`, not yet published | true | 03's log, item properties; the comparison with the published copy shows the two still differ |
| 34 | :63-64 | two frames written again, none added | true | 03's log: 2 written, 21,078 unchanged |
| 35 | :64-65 | `bc5255` 203 and 204 (1967), 0 to 270, `assumed_by_series` to `reviewed` | true | windows: the only published rows that differ, in those two columns alone |
| 36 | :65-66 | their COGs, items and receipts are the only files of 63,241 that moved | true | both hash lists: 63,241 lines each; six differ |
| 37 | :66 | none added or removed | true | the same |
| 38 | :66-67 | 11,519 frames on 228 rolls are now assumed | true | row 3 |
| 39 | :67 | 01 took 2 h 23 min in three processes | true | 2:22:44; the run script |
| 40 | :67 | 02 50 minutes, 03 35, 05 17, the validation 3 | true | 50:17, 35:29, 16:50, 3:18, from the logs' own times |
| 41 | rotation_placement.md:3 | the 229 rolls checked 2026-12-30; #91 | true | |
| 42 | :55-56 | one `bc5xxx` roll through 1974 is 270, not 0: `bc5255` (1967) | true | the rotation tables: 11 known at 0, one at 270 |
| 43 | :56-57 | the rolls that publish on a default were all checked in #88 | true | row 4 |
| 44 | :103 | the other 229 are the next section | true | 243 less the nine relabelled and the five found turned in #87: 229 |
| 45 | :134 | checked 2026-12-30: 11,521 frames | true | row 11 |
| 46 | :134 | a roll found right kept its label | true | row 3 |
| 47 | :136-137 | up to three frames a roll, on digital frames or known film, at all four turns | true | the script; most scored on a roll is 3 |
| 48 | :137-138 | `agrees` is two frames clear at the published turn | true | `verdict()`; it also needs none clear at another, which no roll had |
| 49 | :138 | 30 known rolls, 182 rows, none clear at a wrong turn | true | the controls' `scored.csv`: 93 + 89 rows drawn as published |
| 50 | :138-139 | 16 of 27 agreed on digital, 15 of 30 on film | true | the same, verdicts recomputed |
| 51-70 | :141-147 | the decade table, 20 cells | true | roll table by `photo_year`: 7, 30, 57, 101, 34; agrees 80, undecided 129, no reference 20 |
| 71 | :149 | 170 rolls read, every one that did not agree among them | true | eye table: 149 that did not agree, and 21 that did |
| 72 | :149-150 | drawn beside terrain and mapped lakes and rivers, 344 frames | true | eye table: 344 rows, 344 ids |
| 73 | :150-151 | "They were read without their names in eight batches" | **false** for 28 of 344 | the keys hold 316 of them (finding 2) |
| 74 | :151 | the frames looked at again with the roll known say so in the eye table | true, incomplete | 32 rows say "not blind": 4 were second looks, 28 were never read blind |
| 75 | :151-152 | 27 pictures of known frames, some turned, all read as drawn | true | keys against readings: 27, 18 turned, none misread |
| 76 | :152-153 | "20 rolls that had agreed on the score were read too" | **false** | 21 (finding 1) |
| 77 | :153 | and all were right | true | all 21 |
| 78 | :153-154 | mapped water did most of the work; many frames show no valley; a lake's shape has no symmetry | cannot tell | a reader's account; the readings' own notes agree |
| 79 | :156 | 225 right, one turned, three on other ground | true | roll table |
| 80 | :158-159 | `bc5255`: a lake wide at one end, tapering at the other, fits only after 270 degrees clockwise | true | the eye table row; both rebuilt frames now show it as mapped |
| 81 | :159-160 | two decisive lines, both 270, on parallel bearings, so fly does not decide | true | the saved calibration: decisive at bearings 356 and 355; `single_direction`, no rotation |
| 82 | :160 | `reviewed`, set by the owner | true | the imported table; that the owner set it is the record's account |
| 83 | :160-161 | the road in 203 lies on the same road in 2018 frame `2307124` | true | the picture: the two roads agree to a few pixels at both ends |
| 84 | :162 | three rolls fit at no turn, so their rotation is not known | true | all 27 readings `off_ground` |
| 85 | :163 | `bc79013` has one published frame, read with the roll known, not blind | true, incomplete | finding 2: five more rolls rest the same way |
| 86 | :165 | 59 rolls stand on the score alone | true | 80 less 21 |
| 87 | :165-166 | a roll with one misplaced line can still be right on the frames drawn | true | at most three scored a roll |
| 88 | :166 | a roll a new window brings in is not covered | true | row 6 |
| 89 | :168-169 | turned clockwise by bearing plus table value, 12 frames on 7 rolls at 0, 90 and 270, within 1 degree | true | measured again: 12 frames, 7 rolls, each within 1 |
| 90 | :169-170 | so the right value is the published one plus the clockwise turn | true | 0 + 270, and the rebuilt frames are right |
| 91 | scripts/README.md:77 | "a look that shows a wrong rotation", no longer "the look" | true | round 4's first listed passage, dealt with |
| 92 | scripts/README.md:82 | what `test_rotation_screen.py` and `test_render_terrain.py` cover | true | their test names |

Round 4's second listed passage, the render-check paragraph in `CLAUDE.md`, now names both scripts (row 1): dealt with.

### 2. Planning records, by the same method

| # | where | statement | verdict | source |
|---:|---|---|---|---|
| 93 | findings.md:195-196 | the fetch moved only 31 `bc5255` window rows, by rotation and label, 2 published | true | windows |
| 94 | progress.md:59-62 | 01, 02, 03, 05, validation and comparison: times, 2 written, 21,078 unchanged, 21,080 pass, 6 files changed | true | the logs |
| 95 | progress.md:63-65 | both frames show the lake; 203 shares 2% of the panel with `bc5300`, 204 nothing | true | the pictures; 1.5% and none, by the script's own function |
| 96 | task_plan.md, Phase 5, box 1 | reviewed, both suites pass, committed | true | rounds 1 to 4, last one clean; the logged suites pass |
| 97 | box 2 | 01 for every AOI, windows compared by roll | true | row 35 |
| 98 | box 3 | 02, 03, 05 and the validation, every item passes | true | 21,080 of 21,080 |
| 99 | box 4 | COGs that changed are the two, none added or removed | true | row 36 |
| 100 | box 5 | the changed frames drawn three ways, each reads right | true | four picture folders of 20:15Z to 20:16Z |
| 101 | box 6 | no sync | true | the published copies still differ |
| 102 | Phase 6, box 1 | `rotation_placement.md` holds the seven things listed | true | rows 45 to 90, with findings 1 and 2 |
| 103 | box 2 | history, `CLAUDE.md`, `NEWS.md`, `README` | true, but `index.html` was left | finding 3 |
| 104 | box 3 | the off-ground frames filed | true | #91, the list of 40 frames equals the frame table's |
| 105 | box 4 | the body of #88 revised | true | next table |

### 3. Issue 88, "What was found"

| # | statement | verdict | source |
|---:|---|---|---|
| 106 | 229 checked: 225 right, one turned, three on other ground | true | roll table |
| 107 | `bc5255` 203 and 204, a quarter turn, now 270 `reviewed`, rebuilt, in the bucket at the next publish | true | rows 13 and 33 |
| 108 | three rolls, 177 frames, fit at no turn, in #91 with the others off their ground | true | rows 8 and 104 |
| 109 | 170 rolls read by eye, 27 known pictures all read as drawn | true | rows 71 and 75 |
| 110 | the other 59 stand on the score, from at least two frames each | true | least `clear_as_published` among them is 2 |
| 111 | on 30 known rolls the score never stood clear at a wrong turn | true | row 49 |
| 112 | the other 228 rolls, 11,519 frames, keep the label; the roll table says what was found | true | row 3 |
| 113 | method and limits in the research file; a new window's roll is not covered; the sections below are as before the check | true | |

### 4. Other copies of the facts those sentences changed

| # | fact | copy | still true where it stands |
|---:|---|---|---|
| a | 229 rolls, 11,521 frames | NEWS.md:28 (v1.5.0) | yes, a release's own count |
| b | | collection_history.md:54 (#87's build) | yes, "after it" |
| c | | planning/backlog.md:16-17, 61 | yes, dated; the move is still open |
| d | | task_plan.md:7, findings.md:9 and 31 | yes, the state before |
| e | 243 rolls before | rotation_calibrate-overlap.R:39; collection_history.md:55 | yes |
| f | `bc5255`'s value and label | rotation_roll.csv; `aoi.R`:234 and 239-240; tests/test_aoi.R | yes, all 270 |
| g | the series rule's exceptions | `aoi.R`:231-242 | yes: 11, 0, 1 and 0, 62, 4 |
| h | which look shows a wrong rotation | `aoi.R`:248-251; the docstrings of `cog_render-beside.py` and `cog_render-terrain.py`; NEWS.md:49 (a past release) | yes |
| i | | CLAUDE.md:82, no check around a sync sees a turned frame | yes: the render check, `stac_validate.py` and the rewrite check do not; the screen is not one of them |
| j | nobody checked these rolls | task_plan.md:8; the screen's docstring:10 | yes, the reason for the work |
| k | | README.Rmd:80, item_properties.md:71, `assumed_by_series` is "no measurement" | yes, how the value was set |
| l | the roadmap sentence | index.html:3165-3166 | **no**: the old sentence, without the check or the misplaced frames (finding 3) |
| m | 20 agreed rolls read | findings.md:141-142, "All 20 seeded rolls ... so the other 59" | **no**: 80 less 20 is 60 (finding 1) |
| n | | task_plan.md:38, 118, 209, the control sample of 20 | yes, the 20 drawn by seed |
| o | read blind | findings.md:113-117, four second looks | yes for those four; it does not mention the 28 |
| p | counts of known rolls | rotation_placement.md:54, 62 of 66 | yes |

Size of the set: 92 sentences and cells in `records.diff` (20 of them one table), 13 planning records, 8 statements of the issue, 113 in all; 16 groups of other copies. False or false in part: rows 19, 23, 73 and 76, and copies l and m.

Private text: the added lines of the records, the branch's commit messages and the body of #91 were searched for home paths, addresses, ports, tunnels, host names, credentials, email addresses and private repository names: none found.

## Findings

- **[severity: bug]** research/rotation_placement.md:152 (and planning/active/findings.md:141-142) — "20 rolls that had agreed on the score were read too" is wrong: 21 were. The 20 drawn by seed, and `bc78099` (47 frames), which agrees on the score (2 of 3 clear) and was read in batch 7 as well. The page contradicts itself: its table gives 80 rolls that agree, and 80 less 20 is 60, not the 59 it says stand on the score alone. 59 is right. Write 21 (20 drawn by seed and `bc78099`), and the same in findings.md.
  - **Rule:** code-check.md "One fact derived twice"
- **[severity: bug]** research/rotation_placement.md:150-151 and :163 — "344 frames. They were read without their names in eight batches" holds for 316. The other 28 are in no batch key and were read only with the roll known: 21 on the three rolls on other ground, and 7 on `bc7824` (145, 155), `bc80079` (263, 265), `bcb90064` (259), `bcc04008` (102) and `bcc1036` (128). "Looked at again" does not describe them. It matters for the result: line 163 names `bc79013` as the roll whose reading was not blind, but five more rolls counted as right have no blind reading of "right": `bc7824`, `bc80079`, `bcb90064`, `bcc04008` and `bcc801` (61 published frames), whose blind readings were unreadable or were overturned. None of the six agrees on the score. Say 316 were read blind and 28 only with the roll known, and name all six rolls.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"
- **[severity: fragile]** index.html:3165-3166 — the tracked page that README.Rmd renders to, and that the site serves from `main`, was not rendered again. It still says only that these frames "stay where the catalogue puts them", with neither the check nor the 177 misplaced frames. On `main` the two agree, so this branch puts them out of step, and the merge publishes the old text. Render it, or make the same edit in it.
  - **Rule:** code-check.md "Documentation Staleness"
- **[severity: fragile]** README.Rmd:176 and README.md:212 — "and a few on other rolls" understates what was measured: 40 frames on 29 other rolls stand clear more than 500 m from where they are published, 40 of the 265 frames that stand clear, with at most three scored on a roll; `bc7824` and `bcb90064` are off by eye besides. `CLAUDE.md` says "some frames of other rolls", which holds. Say "and some on other rolls", or give the count.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"
