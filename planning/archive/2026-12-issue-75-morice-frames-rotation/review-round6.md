## Checklist read

- `index`: every H3 heading; first sentences for the Python and first part of the R section.
- `code-check.md`: "A guard's scope, escape hatches, and remedies", "One fact derived twice", "A proxy is not the property" and "Documentation Staleness", opening text only, table rows cut short.
- `code-check-python.md`, `code-check-r.md`, `code-check-shell.md`, `code-check-spatial.md`: not opened past the index. HEAD changes no code.

index, diff and changed files read from file

## Enumeration

HEAD was `17fbe42`, "Code-check round 5 fixes (#75)", when this round started. It changes markdown only.

**Statements checked: 58** (sentences, list items and table rows). TRUE 49, FALSE 6, NOT CHECKABLE past the plan's own record 3. All six false ones are outside HEAD: five in the draft archive summary, one in #60. The search for other copies found one more, in a released section of `NEWS.md`.

### HEAD, #60 and #82

| where | n | verdict | probe |
|---|---:|---|---|
| `NEWS.md:11-13`, reworded by round 5's fix | 1 | TRUE | the five `bc5688` pictures opened: 127, 131, 147 and 152 show other ground than the digital frame, and 136 matches only when shifted 1,609 m |
| `research/collection_history.md:28-30`, reworded | 1 | TRUE | at v1.2.0 `rotation_roll.csv` holds no `bc4xxx` roll and `aoi_rotation_default()` has no `bc4` branch |
| `planning/active/task_plan.md:7-9`, reworded | 1 | TRUE | the same two reads on `origin/main` |
| `planning/active/progress.md:149-151` | 2 | TRUE | `review-round5.md`: 49 statements, 2 false. The three texts are `collection_history.md`, `task_plan.md` and #60, whose edit history shows the old sentence until 2026-12-24 13:18 UTC |
| #60, first paragraph, sentences 1 to 3 | 3 | TRUE | installed fly's table: `bc4218`, `bc4234` and `bc4261`, all 270, all 1964, and no other `bc4xxx`. "No series rule" is true of main, and this branch adds it, as the issue's Result says |
| #60, first paragraph, "a quarter turn out" | 1 | **FALSE** | finding 6 |
| #82, second paragraph | 3 | TRUE | ids 1284857, 1284861, 1284877, 1284882 are frames 127, 131, 147, 152. The four digital frames are named in the right order. The five checked frames fall on bearings 161, 104 and 57, the three lines #82 lists |

### The draft archive summary (line numbers of the draft)

| lines | n | verdict | probe |
|---|---:|---|---|
| 3, Outcome lead | 2 | TRUE | the live `collection.json` still has 20,999 items from 1967; the local one has 21,080 from 1964 |
| 4-7, four bullets | 9 | 7 TRUE, 2 by record only | overlap table, legs file, script lines 85-99, `rotation_source` before and after, window rows of the two 2013 frames, fly#121 open. The two "owner chose" sentences rest on `task_plan.md` |
| 9, what was learned | 4 | 3 TRUE, 1 **FALSE** | leg 233-274 of `bc4269` at 180, fly#122 open. Finding 1 |
| 11, wrong turns | 4 | 2 TRUE, 1 by record only, 1 **FALSE** | both run logs. The dropped correlation left no output. Finding 2 |
| 13, merge order | 1 | TRUE | line 1 of both tables names one commit, the head of the other pull request, which is open |
| 17, Measurement lead | 3 | TRUE | both links resolve from the archive folder; every log is from 2026-12-24 UTC; fly 0.24.3 in 03's log |
| 18, windows | 1 | **FALSE** as "frames" | finding 3 |
| 19-21, ledgers, files, items | 5 | TRUE | ledger recounted: 12,633, 2 and 0, with 81 before. 62,998 lines in the list; 36 x 3 + 1 = 109; 81 x 3 = 243; validation 21,080 of 21,080 |
| 22, frame 136 | 1 | TRUE | `findings.md`, reproduced within 12 m by round 5 |
| 23, times | 1 | TRUE | creation and last-write times of the logs: 3:51:37, 1:28:50, 1:41:11, 27:42 |
| 25, tests | 1 | TRUE | round 5 ran both; no code has changed since |
| 29, evidence paths | 1 | TRUE | the folders exist and git ignores them |
| 33-36, 38, five table rows | 5 | TRUE | all five pictures opened; each named feature is in both panels at the same way round |
| 31 and 37, the `bcc72` row under "known" | 1 | the match is TRUE, "known" is **FALSE** | finding 4 |
| 40, folders, and whose reading | 2 | TRUE | directory listings; `1389714` published against local is a half turn |
| 44-53, Owed | 4 | 3 TRUE, 1 **FALSE** | word for word the plan's own section. Finding 5 |
| 55, Closed by | 1 | TRUE | the branch name; the same form as earlier archive summaries |

Line 24 is the placeholder and was not checked.

### Other tracked copies of the two corrected facts

Searched for rotation unknown, not measured, no rule, withheld, wrong ground, 1.4 km and `bc5688`, outside `planning/archive`.

| fact | copies now false |
|---|---|
| no rotation known or measured for the 1964 rolls | 1: `NEWS.md:117-121`, the released v1.2.0 section (finding 7) |
| all `bc5688` frames out of place | 0 tracked. 1 in the draft summary (finding 1). `research/rotation_placement.md:95-98` names the five |

Private text: none in HEAD's added lines or in the draft (home paths, host names, private repository names and links).

### Note, not a finding

- The draft's line 29 sends the owner to every picture under `20261224T*`. Five of them are `bc5688` frames drawn without a shift, and they do not match their neighbours. The table lists only the shifted one. A line saying those five show the known offset (#82) would keep them from reading as a failed check.

## Findings

Line numbers in the first five are the draft's; its committed path will be `planning/archive/2026-12-issue-75-morice-frames-rotation/README.md`.

- **[severity: fragile]** draft archive README:9 — (finding 1) "`bc5688` is also drawn on the wrong ground, on all three of its flight lines (#82)" is the overstatement round 5 removed from `NEWS.md`. Five of 31 published frames were checked. The roll also has at least 14 flight lines in `data-raw/rotation_roll_overlap_legs.csv`, not three: three is the number that hold published frames. Suggested: "Five of its 31 published frames were checked for position, on all three flight lines those frames lie on, and all five are drawn on the wrong ground (#82)."
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** draft archive README:11 — (finding 2) "the script's first refusal on `bc4260` was its own zero-row bug" misplaces the refusal. The first run refused on control `bc5688` and on `bc4269`, and that refusal was sound: it is how the wrong 180 was found. Only the second run's refusal, the one naming `bc4260`, was the bug (`data/logs/rotation_overlap/run.log:62-64`, `run2.log:62-63`). As written, the record dismisses the refusal that mattered. Suggested: "the script's second refusal, naming `bc4260`, was its own zero-row bug; the first, on `bc5688` and `bc4269`, was right to stop."
  - **Rule:** none

- **[severity: fragile]** draft archive README:18 — (finding 3) "35,220 frames compared with the snapshot; 319 changed" counts window rows, not frames. Overlapping areas share frames: the five windows hold 31,468 different frames, and 249 of them changed. Suggested: "35,220 window rows (31,468 frames) compared with the snapshot; 319 rows (249 frames) changed". `planning/active/progress.md:124` has the same "35,220 frames compared".
  - **Rule:** code-check.md "A proxy is not the property"

- **[severity: fragile]** draft archive README:31 and :37 — (finding 4) the table's heading calls the second frame of each pair "known". For `bcc72` all three (`1387841` on `bc7434`, `976519` on `bc88029`, `1006424` on `bcc839`) are film at 90, `assumed_by_series`, and #81 lists `bc7434` among the rolls to doubt. The other five rows have digital frames, which need no roll rotation. The owner decides the sync on this table and would read three assumed neighbours as settled. Suggested: head the column "new beside neighbour", and add to the `bcc72` row "neighbours are film on the series default, on three other rolls".
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** draft archive README:45-46 — (finding 5) "(it looked right as published, which would mean the overlap method is wrong on a roll)" reads as a fact that the published `bcc72` frames looked right. The build found the opposite: `findings.md` has the published 90 a half turn out, and `1389714` published against local shows it. In the instruction that decides the sync, it argues for the wrong outcome. Suggested: "or a rebuilt `bcc72` frame does (which would mean the published 90 was right and the overlap method wrong on that roll), do not sync." `planning/active/task_plan.md`, "Owed at the end", has the same words.
  - **Rule:** code-check.md "Documentation Staleness"

- **[severity: fragile]** issue #60, first paragraph, last sentence — (finding 6) "A guess, if wrong, publishes the picture a quarter turn out" leaves out the half turn, which is what a wrong value did both times in this move (`bcc72` guessed at 90, `bc5688` reviewed at 180). `scripts/aoi.R:343` and the reports already say "a quarter or half turn". Round 5's fix edited this paragraph but not this sentence. Suggested: "a quarter or half turn out".
  - **Rule:** code-check.md "Documentation Staleness"

- **[severity: fragile]** `NEWS.md:118-120` — (finding 7) the v1.2.0 section says of the 1964 rolls "No roll of that series has been measured and there is no series rule, so their scan orientation is unknown". This is the third tracked copy of round 5's second finding, and round 5 missed it. It was false when written: fly's table has held three rolls of the series since 2026-10-02. The plan leaves released sections unedited, so either keep it by that rule and say so, or change the one clause to "This pipeline has no measured value for a roll of that series and no series rule".
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

None of the seven puts a rotation, a count of published files or a picture in doubt, and none touches a file that moves `pipeline_sha`. Round 5's three reworded sentences are all true.
