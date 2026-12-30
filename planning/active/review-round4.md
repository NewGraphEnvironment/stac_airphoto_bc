## Checklist read

- `code-check-python.md`: in full.
- `code-check.md`: the prose of all 14 headings under Mechanisms (table rows and evidence blocks skipped), and 5 more: "Do not edit files a long test run is reading", "Test the cold/create path of idempotent code, not just the warm no-op", "A preview flag is only safe if it previews", "Documentation Staleness", "An assertion that matches an interpolated value cannot see the claim around it". 20 headings not read.
- `code-check-r.md`: "Rscript reads a script as it runs, so never edit a script while a run of it is in flight". The rest not read: the two R files change in comments only (their parsed code is identical to 27a7895's).
- `code-check-shell.md`, `code-check-spatial.md`: no section read; the fixes change no shell script and no spatial code.
- index, diff and changed files read from file (the index's headings as `CLAUDE.md` prints them; of the diff, the fixes and the files they touch).

## List 1: every caller and write in `main()` of `rotation_screen-reference.py`, in order (19 steps)

Run against the real windows and the committed tables, scoring stubbed and every output in scratch, except where the last column says "read".

| # | mode | line | step | writes | can refuse or fail | checked by |
|---:|---|---|---|---|---|---|
| 1 | all | 351 | `published_frames()` | none | id in no window; no manifest row | run |
| 2 | all | 352-357 | `Places`, the assumed rolls | none | no | run |
| 3 | `--rolls` | 359 | `table(FRAMES_OUT)`, `typed()`, `eye_table()`, `roll_rows()` | none | file missing, odd `clear`, stray roll, unknown reading, lost column | run: mistyped reading refused, tables unchanged |
| 4 | `--rolls` | 359 | `write_rolls()` | **roll table, the only write** | after it: two counts printed | run: byte for byte the committed table |
| 5 | `--controls` | 362-365 | `control_rolls()`, `jobs()` twice | none | a COG that does not open | read |
| 6 | `--frames` | 367-374 | names checked, jobs built | none | unknown id; none with a reference, exit 1 | read, and its test |
| 7 | full, `--limit` | 378-380 | all three tables read, `refuse_stray()`, `refuse_odd()` | none | stray roll in any; unknown reading | its test, 4 cases |
| 8 | full, `--limit` | 381 | `jobs()` | none | a COG that does not open | read |
| 9 | `--limit` | 382-383 | thinned | none | `--limit 0` counts as no limit, so it is a full run (round 3, not raised) | run |
| 10 | scoring modes | 385 | `run()` | `progress.log`, in the run's log folder | a failed job ends the run, no table touched | read |
| 11 | `--controls`, `--limit`, `--frames` | 387 | `write()` | `scored.csv`, in the log folder | after it: `report()`, which only prints | run for `--limit`: no table touched |
| 12 | full | 391 | `eye_table()`, the second read | none | see 13 | run |
| 13 | full | 391 | `roll_rows()` | none | stray roll, unknown reading, lost column | run: all three stop here, **both tables still the committed bytes** |
| 14 | full | 392 | `write()` | **frame table, the first write** | disk error; no rows at all (`IndexError` after the file is emptied). Not reachable while a table is on disk and rolls have references | run with nothing scored |
| 15 | full | 394 | print | none | no | run |
| 16 | full | 395 | `write_rolls()` | **roll table, from rows made at 13** | disk error only | run: byte for byte the committed table |
| 17 | full | 281-284 | counts printed | none | no: `verdict` and `outcome` are on every row | run |
| 18 | callers of `write_rolls()` | 359, 395 | two, both pass finished rows | | | searched: no other in tracked files |
| 19 | callers of `eye_table()` | 359, 391 | two, both before any write in their mode | | | searched: no other in tracked files |

After the first write of a full run nothing reads a file, refuses, or parses: only the disk can fail. The tables can no longer come from two runs because of the eye table.

Not raised: an eye table emptied or deleted while a full run scores is taken as "nothing read" and both tables are written; the run prints "still to read 149", and `--rolls` puts it right once the table is back.

Defect restored, in a scratch worktree, tests as at HEAD (49 pass there):

| script under test | result |
|---|---|
| the file at 27a7895 | the new test fails, on the frame table existing; the other 48 pass |
| HEAD with the rows built after the frame table | the new test fails, the same way |
| HEAD with the rows built from the eye table as read at the start | the new test fails: nothing refuses |

The wording fixes have no test: the committed tables' test reads readings, not `judged_on`.

## List 2: every statement the fixes add or change (14), and its other copies

| # | where | statement | verdict | evidence |
|---:|---|---|---|---|
| 1 | screen:391 | "may refuse an eye table edited since the start: neither is written" | true | list 1, step 13 |
| 2 | screen:28-30, unchanged | a full run refuses "before anything is written" | true now | steps 7 and 13 |
| 3 | screen:376-377, unchanged | "before hours of scoring and any write" | true | step 7 |
| 4 | `rotation_screen_eye.csv`:53, `bc7824` 167 | read as a half turn blind (b2 7d), then not blind | true | key and recorded reading of that cell |
| 5 | :54, `bc79013` 183 | unreadable when read blind (b2 5a), then not blind | true | the same |
| 6 | :144, `bcb90064` 238 | fitted at no turn when read blind (b5 11b), then not blind | true | the same |
| 7 | the whole eye table | no other row's reading differs from its blind one | true | all 344 rows against the 8 batches: 316 were read blind, 4 differ (these three and `bcc801` 106, which already said so), no cell label is wrong. Only `judged_on` changed, in only these 3 rows |
| 8 | import script:142 | "four rolls set by eye there (#81, #87, #88)" | true | `bc5674`, `bcc73`, `bcb00003`, `bc5255`: the guard went 67, 70, 71, and all four are `reviewed` in `rotation_roll.csv` |
| 9 | `aoi.R`:248-251 | shows beside a frame already placed, or beside the terrain, never alone | true | the two scripts named exist and say the same; `bc5255` was found by the second |
| 10 | findings.md:114 | 21 pictures of 16 known frames, all read as drawn, 14 turned | true | recounted from the keys of b1 to b6: 21, 16, 14, none misread. All 8 batches: 27 pictures, 17 frames, 18 turned, none misread |
| 11 | findings.md:115-116 | four rows settled on a second look, and what each blind reading was | true | row 7. That the roll was known is the author's account; the rows' "not blind" agrees |
| 12 | findings.md:115 | they "say so" | true | all four rows |
| 13 | findings.md:116-117 | `bc79013` has only that frame, so its outcome rests on a reading that was not blind | true | 1 published frame, `no_reference` by score. It is the only roll with no blind row at all. On five others (`bc7824`, `bc80079`, `bcb90064`, `bcc04008`, `bcc801`) every blind row is unreadable and "right" comes from rows marked not blind; the sentence does not say otherwise, and each of those rows says so |
| 14 | the new test's name | leaves both tables as they were | true | as absent files in the test, and as the committed bytes in list 1 |

Other tracked copies: findings.md:141-142 (27 pictures, 17 frames) agrees with row 10. `rotation_screen_roll.csv` holds readings, not their wording, and rebuilds byte for byte. No other copy of rows 1 to 7 or 11 to 13 outside the review files, which are history.

Listed for the later phase, not findings: `scripts/README.md`:77 calls `cog_render-beside.py` "the look that shows a wrong rotation" while line 78 gives the terrain renderer the same job; `CLAUDE.md`'s render-check paragraph names only the first of them.

Earlier rounds' fixes still hold: `typed()` keeps the run's own `clear`; a full run refuses a stray roll or an unknown reading in any of the three tables before it scores; one row per frame in the eye table.

The added lines hold no user path, address, port, credential, email address or tunnel.

## Clean
No issues found.
