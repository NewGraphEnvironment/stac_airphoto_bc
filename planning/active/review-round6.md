# Code-check round 6 (#88)

## Checklist read

- `code-check-python.md`: in full.
- `code-check.md`: "One fact derived twice" and "Documentation Staleness" in full, but for the first's evidence table; most of the prose of "A guard's scope, escape hatches, and remedies". The other headings were not opened beyond the index.
- `code-check-r.md`, `code-check-shell.md`, `code-check-spatial.md`: no section opened. The fixes touch no script, test or table (`git diff --stat e520a1c..HEAD` lists seven text files).
- The index: headings of every file, first sentences of the Python part and the first part of the R one.
- index, diff and changed files read from file.

## Enumeration

Recounted at b10cb44 from the artifacts, not from another document. "Eye table", "roll table" and "frame table" are `data-raw/rotation_screen_eye.csv`, `rotation_screen_roll.csv` and `rotation_screen.csv`. "Keys" are the `key.csv` and `read.txt` of the eight blind batches, joined to the eye table by `airp_id`.

### 1. Every sentence the fixes add or change

| # | where | statement | verdict | source |
|---:|---|---|---|---|
| 1 | rotation_placement.md:150-151 | 316 frames were read without their names in eight batches | true | keys: 316 table frames in b1 to b8 (41, 36, 30, 6, 76, 52, 35, 40), none twice. Eye table: 344 rows, 312 without `not blind`, plus the 4 in row 4 |
| 2 | :151 | the other 28 were read only with the roll known | true | 28 table rows are in no key, and all 28 say `not blind` |
| 3 | :151-152 | 21 of them are on the three rolls on other ground | true | `bc89069` 8, `bc82049` 7, `bc82050` 6. The other 7: `bc7824` 2, `bc80079` 2, `bcb90064`, `bcc04008`, `bcc1036` 1 each |
| 4 | :152 | four of the 316 were settled that way on a second look | true | `bc7824` 167, `bc79013` 183, `bcb90064` 238, `bcc801` 106: the only rows both in a key and marked `not blind`. For the other 312 the reading in the table is the one in the batch file, and each row's cell label matches its key |
| 5 | :152-153 | those rows say `not blind` in the eye table | true | 32 rows, 28 + 4, and no others |
| 6 | :153-154 | 27 pictures of known frames, some drawn turned, were mixed in, and every one was read as drawn (text only re-wrapped) | true | keys: 27 pictures of 17 frames, 18 turned, none misread |
| 7 | :154-155 | 21 rolls that had agreed on the score were read too | true | roll table joined to the eye table: 21 read rolls have verdict `agrees` |
| 8 | :155 | 20 of them drawn by seed | true | the batch list `b7.rolls` names 20 under "passed on the score, seed 88"; the 21st, `bc78099`, is in its other list |
| 9 | :155 | and all were right | true | outcome `right` for all 21; 38 frames right, 3 unreadable |
| 10 | :165 | six of the rolls counted as right have no blind reading that says so, and none of them agrees on the score | true, read whole | exactly six rolls of outcome `right` meet both conditions: four are `undecided` and two `no_reference`, none `agrees`. The first half alone would count 65, since the 59 unread rolls have no blind reading at all; the second half and the paragraph below (59 stand on the score alone) separate them. See the note after this table |
| 11 | :165-166 | the six names | true | the set computed from the tables equals the six named |
| 12 | :166 | 62 published frames | true | roll table: 23 + 1 + 3 + 26 + 3 + 6 |
| 13 | :166-167 | read blind, their frames were unreadable or were read another way | true for each | every one of the six has at least one frame read blind. `bc7824`: 150 unreadable, 167 a half turn. `bc79013`: 183 unreadable. `bc80079`: 264 unreadable. `bcb90064`: 258 unreadable, 238 fits at no turn. `bcc04008`: 100 unreadable. `bcc801`: 103 and 106 unreadable |
| 14 | :167 | the readings that settled them were made with the roll known | true for each | every `right` row of the six says `not blind`: 2, 1, 2, 2, 1 and 1 rows |
| 15 | README.Rmd:176 | and some on other rolls (#91) | true | frame table: 40 frames on 29 rolls stand clear more than 500 m off, none of them on the three rolls |
| 16 | README.md:212 | the same | true | rendered text equals the source |
| 17 | README.md:213 | the link to #91, now `[\#91](...)` | true | pandoc renders it as a link to issue 91 with text "#91" |
| 18 | index.html:3166-3168 | every roll published on a default was checked on 2026-12-30, against digital frames, known film or the terrain | true | roll table: 229 rolls, no empty outcome |
| 19 | index.html:3168 | frames stay where the catalogue puts them | true | unchanged claim |
| 20 | index.html:3168-3171 | for some that is not the ground they show: all 177 frames of the three rolls, and some on other rolls | true | 48 + 40 + 89 = 177; row 15 |
| 21 | index.html:3172-3174 | the two closing sentences, only re-wrapped | true | same words as before |
| 22 | index.html:3131-3132 | the data table's widget id, twice | not a claim | random at each render |
| 23 | findings.md:141 | all 20 seeded rolls that passed on the score, and `bc78099`, which also passed, read right by eye | true | rows 7 to 9; `bc78099` has verdict `agrees` |
| 24 | findings.md:141-142 | all 27 pictures of known frames (17 frames) were read as drawn | true | row 6 |
| 25 | findings.md:142 | so the other 59 that passed stand on the score | true | 80 agree, 21 read, 59 with no reading |
| 26 | progress.md:66 | both suites pass at `e520a1c`: 332 R, 306 Python | true by the logs | 332 PASS lines, none FAIL, "All assertions passed"; "306 passed". Both logs are dated in the two minutes after that commit. Not run again here |
| 27 | progress.md:67 | round 5 was an enumeration of 113 statements and 16 groups of other copies | true | its own "Size of the set" line; statements numbered 1 to 113, copies a to p |
| 28 | progress.md:67-68 | 4 findings, all in the text, and the four named | true | its Findings section, one to one |
| 29 | progress.md:68 | fixed; no outcome changed | true | each of the four is fixed in this diff, and no table is in it |
| 30 | progress.md:69 | left: round 6, the verdict, the archive, the pull request | true | none of the last three exists yet |

Note on row 10, for the author and not a finding: the bold half of that bullet, lifted out alone, names a set of 65. "Six of the rolls read by eye and counted as right" would hold on its own.

Lines earlier rounds had already changed, checked again: the "Then by eye" paragraph, the former `bc79013` bullet, the "All 20 seeded rolls" line, the README bullet and `index.html`. No finding lands on any of them.

### 2. The page and its sources

- The changed bullet, stripped of markup, is the same text in `README.Rmd`, `README.md` and `index.html`, word for word.
- With the widget id masked, `index.html` differs from its copy at `e520a1c` in that bullet alone. The table's data and everything else are byte for byte the same.

### 3. Other copies of the changed facts

| # | fact | copy | holds |
|---:|---|---|---|
| a | which readings were blind | findings.md:115-117, the four second looks | yes: the same four frames, with the same blind readings |
| b | | findings.md:113-114, 269 frames and 21 known pictures at 132 rolls | yes: a dated count at that point, and it does not say all were blind |
| c | | progress.md:20-21, 132 rolls read by eye in six blind batches | yes by roll: every roll in the table has at least one frame in a batch key, 132 of them by then. It does not say every frame was |
| d | | progress.md:26-28, the steps as planned | yes, a plan since carried out |
| e | the six rolls | issue 88, "How sure": the weakest six of the 225, 62 frames, settled only by readings with the roll known | yes: same names and count |
| f | rolls and frames read, 59 on the score alone | issue 88, "How sure"; rotation_placement.md:169 | yes: 170, 27, 59 |
| g | 20 seeded rolls | task_plan.md:38, 118, 126 and the "How each change is proved" list; issue 88, Decisions | yes: the control sample, drawn by seed |
| h | frames on other rolls off their ground | CLAUDE.md:354-355, "some frames of other rolls lie 0.5 to 3.6 km off" | yes |
| i | | NEWS.md:9-10 names only the three rolls | yes: it claims nothing about others |
| j | | issue 91, title and list of 40 frames | yes: 40 in the frame table |
| k | how a reading is recorded | the screen script's docstring; scripts/README.md:81 | yes: kept by hand in the eye table, no claim about blindness |
| l | 225, 1 and 3 | NEWS.md:6; findings.md:140; progress.md; issue 88; rotation_placement.md:158 | yes |

`research/collection_history.md`, `research/item_properties.md`, `planning/backlog.md` and the five reports carry none of the changed facts.

### 4. Size of the set

30 rows in part 1 (29 statements and one generated id), 2 checks of the page, 12 groups of other copies. None is false.

Private text: the fixes, round 5's committed file and the commit message were searched for home paths, host names, remote-access terms and the private catalogue's name. None found.

## Clean
No issues found.
