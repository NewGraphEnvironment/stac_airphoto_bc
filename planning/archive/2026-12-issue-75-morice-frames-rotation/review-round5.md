## Checklist read

- `code-check-python.md`: in full.
- `code-check.md`: the prose of all 14 H3s under Mechanisms, table rows skipped. The headings outside Mechanisms (25 H3s) were read in the index only; "Documentation Staleness" is one of them.
- `code-check-r.md`, `code-check-shell.md`, `code-check-spatial.md`: 0 headings read past the index. The delta changes no code, and no heading in them is about its prose.

index, diff and changed files read from file

## Enumeration

`git diff 3ed9de4..HEAD` holds no change under `scripts/` or `data-raw/` other than `scripts/README.md`.

**Statements checked: 49** (sentences and list items), plus 139 values and roll lists in the five generated reports. TRUE 45, FALSE 2, NOT CHECKABLE 2.

**Copies of changed facts checked: 158 lines** in tracked files outside `planning/`, tests, reports, CSVs and `index.html`, from seven greps (a line hit by two of them counts twice), and the bodies of #60, #63, #75, #81, #82, fly#121 and fly#122. None contradicts a changed rotation, count or label.

### Statements

| where | statements | verdict | probe |
|---|---:|---|---|
| `CLAUDE.md:20-22` | 1 | TRUE | 21,080 item JSONs, dates 1964-08-10 to 2019-09-18; 81 new ids, all 1964; 36 manifest rows with another rotation |
| `NEWS.md:5-9`: 81 built, 21,080, two rolls measured, two on the default | 3 | TRUE | item JSONs: `bc4261` 28 and `bc4277` 10 `measured`; `bc4262` 28 and `bc4269` 15 `assumed_by_series`; all 270 |
| `NEWS.md:10-11`: 36 frames, their numbers and rotations | 1 | TRUE | manifest against the snapshot: `bcc72` 125-129 90 to 270, `bc5688` 123-153 180 to 0, nothing else |
| `NEWS.md:11-12`: "The `bc5688` frames also lie on the wrong ground" | 1 | **FALSE as worded** | 5 of 31 looked at (finding 1) |
| `NEWS.md:13-19`: the label, the script, the two 2013 frames | 4 | TRUE | `data-raw/rotation_roll_overlap.csv`; `morr_ff04` window rows: no calibration and no PAT-B link on either frame |
| `README.md` | 4 | TRUE | 34 imported rolls and 3 overlap rolls are `measured`; only film takes a rotation |
| `planning/backlog.md:80` | 1 | TRUE | all named files are in the branch's diff (note below) |
| `research/collection_history.md` header and #75 entry | 5 | TRUE | ledgers, item JSONs, sha256 comparison |
| `research/collection_history.md:28-29`: "since no rotation was known for their rolls" | 1 | **FALSE** | fly's shipped table at v0.24.2 (finding 2) |
| `research/rotation_placement.md:96-99` | 3 | TRUE | the pictures; own correlation (below); both tables hold 0, 90 and 270 only |
| `scripts/README.md:209-211` | 2 | TRUE | `aoi_footprint_cols()` (9 columns, all in the ledgers); the report's no-DEM branch in `scripts/aoi.R` |
| `planning/active/findings.md`: frame 136's shifts | 2 | TRUE | own correlation: 1,603, 1,542 and 1,675 m against the recorded 1,609, 1,554 and 1,678, all nearly due north. 0 beats 180 each time. The score values depend on the filter and were not reproduced |
| `planning/active/findings.md`: a comment edit costs a rebuild | 5 | 4 TRUE, 1 not checkable | log times 05:20 to 09:12 UTC, 3 h 51 min. The stopped run left no log, so "four minutes in" has none |
| `planning/active/progress.md`, both Phase 3 entries | 16 | 15 TRUE, 1 not checkable | below. The members re-check left no record; #60 and #63 are open |

### The build, recomputed

- **Windows:** 35,220 in-window rows compared with the snapshot. 319 moved, in rotation and its label alone: 154 in `morr_ff04` and 11 in `se_c` on 1964 `bc4xxx` rolls, `bc5688` 48 and 59, `bcc72` 25 and 22.
- **Ledgers:** 81 rows went from `no_rotation_rule` to `selected`. No other outcome moved in any area. The ids selected over the five ledgers are exactly the 21,080 items.
- **sha256:** every file under `data/stac` was hashed again. 62,998 before, 63,241 now: 109 changed (36 COGs, 36 items, 36 receipts, `collection.json`), 243 new (81 of each), 0 removed.
- **Logs:** 02 ended 10:42, 03 12:23 and 05 12:51 UTC. 03 wrote 117 and left 20,963. Validation passed 21,080 of 21,080.
- **Tests, run again:** `tests/test_aoi.R` all pass, none skipped; pytest 229 passed.
- **Reports:** every count, year range, by-era cell and roll list in the five equals its ledger (31, 25, 25, 25 and 33 values). None missing.
- **Render:** `README.md` and `index.html` both carry every changed `README.Rmd` paragraph. The only differences left are markup, badges, code highlighting and inline R.

### The pictures

I agree with all seven pairs the progress entry says match:

| pair | what decides it |
|---|---|
| `1506521:2070066` (`bc4261`) | the river's bends, the dark side channel at the top, the creek's bend on the right |
| `1506761:2069987` (`bc4262`) | the creek joining the river, the braided reach above it |
| `1507302:2069813` (`bc4269`) | the lake at top left with its shape, two small lakes on the ridge |
| `1507903:2072045` (`bc4277`) | the curved opening at lower right, the clearing at lower left, the rock patches. The weakest of the seven, with no river or junction, but none of these survives a half turn |
| `1389712:1387841` (`bcc72`) | the road junction at the town, the river's side loop |
| `1389714:976519` (`bcc72`) | the airstrip, the road fork below it, the junction at bottom left |
| `1389716:1006424` (`bcc72`) | the river and road in the top-left corner only |

Published against local, frame 127 of `bcc72` is a clean half turn. `bc5688` frames 127, 131, 136, 147 and 152 each show other ground than the frame beside them, as written. Frame 136 with its shift matches at 0 on the river bends, the two bridges and the rail junction. The three flight lines in #82 are right by bearing: 123-135 at about 161 degrees, 136-143 at about 104, 144-153 at about 57.

### Copies of each changed fact

| fact | copies now false |
|---|---|
| rotation of `bcc72` and `bc5688` | 0. The `bc5688` at 180 in `tests/test_aoi.R` is a fixture |
| 1964 rolls withheld or not | 0 of the state itself. The cause is finding 2 |
| what `measured` means; where the tables live | 0 |
| which rolls have a rule | 0 |
| `bc5688`'s position | 1, `NEWS.md` (finding 1). No live copy of 1.4 km is left |
| count and years, built against published | 0. `README.Rmd`, its renders, the badge and `CLAUDE.md:15-23` still give 20,999 and 1967, as intended until the sync |
| the `georef_failed` pair | 0 |

#81's table recounts exactly: 6, 10, 86, 1,431, 6, 1 and 43 frames.

### Notes, not findings

- `research/rotation_placement.md:73` says `bcc72` was "published at 90 until then". The live item still says 90. It comes true at the sync, so it needs no edit.
- `scripts/aoi.R:312` and `:318-319` still say "a quarter turn" of a wrong rotation, about a film frame sized as digital. Not this branch's fact, and an edit there would cost a rebuild.
- `planning/backlog.md:80` leaves out `research/README.md` and the generated files. No open batch names that file.
- Private text: added lines searched for home paths, addresses, ports, host labels, session links and private repo names. The delta adds none. Over the whole branch, the only private repo name is where main already has it, the same number of times.

## Findings

- **[severity: fragile]** `NEWS.md:11-12` — "The `bc5688` frames also lie on the wrong ground" says it of all 31 published frames, and five were looked at (127, 131, 136, 147, 152). `research/rotation_placement.md` names those five, and #82 says "at least five of them, and probably all". This line becomes the release note, where a reader would take it as measured for every frame. Suggested: "At least five of the `bc5688` frames, on all three of its flight lines, also lie on the wrong ground, one by about 1.6 km, which this does not correct (#82)." Markdown only; not a sentence an earlier round reworded.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** `research/collection_history.md:28-29` — the 81 frames "were withheld as `no_rotation_rule`, since no rotation was known for their rolls" gives a cause that is not true of `bc4261`, 28 of the 81. fly's shipped table has had `bc4261` at 270 since 2026-10-02, and it is in v0.24.2, the fly that build ran on. This branch's own table in `research/rotation_placement.md:69` says "270, as in fly's table". What was missing was a row in this repo's table and a series rule. A reader would conclude the value did not exist, when the pipeline did not read it. Suggested: "were withheld as `no_rotation_rule`, since this pipeline had no measured row and no series rule for their rolls (#60)." Markdown only; this commit wrote the clause, in place of "until their rolls are measured". The same cause stands in `planning/active/task_plan.md:8-9` and in the first sentence of #60.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"; code-check.md "Documentation Staleness"

Neither finding puts a rotation, a count or a picture in doubt, and neither touches a file that moves `pipeline_sha`.
