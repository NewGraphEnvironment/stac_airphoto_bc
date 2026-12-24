## Checklist read

- Index of all five files: headings, for naming rules.
- `code-check.md`: "A guard's scope, escape hatches, and remedies" (the prose, and its evidence table in part) and "Documentation Staleness" (in full). No other section was read past the index.
- `code-check-python.md`, `code-check-r.md`, `code-check-shell.md`, `code-check-spatial.md`: index only.

diff read from file (and it matches `git diff fc12430~1 fc12430` outside `planning/` byte for byte)

## Enumeration

Population: 23 sentences that `fc12430` added, changed or reflowed outside `planning/`. **TRUE 21, FALSE 1, NOT A CLAIM 1.**

| # | where | sentence | verdict | measured against |
|---:|---|---|---|---|
| 1 | `README.Rmd:176` | a roll with neither is not published "until it has one or the other" | TRUE | `aoi_rotation_for()`, `aoi_rotation_withheld()` |
| 2 | overlap script `:17-19` | the table holds "the rolls below that earn a row, never a control" | TRUE | `overlap_rows()` run on the saved return: `bc4261`, `bc4277`, `bcc72` |
| 3 | overlap script `:27-28` | "A roll once reviewed … comes off the lists below: this script does not check, and `aoi_rotation_table()` refuses a roll in both tables" | **FALSE** in its first clause; the other two hold | the lists themselves; a run without `bc4261` (finding 1) |
| 4 | overlap script `:28-29` | fly's full return is kept, pass or fail | TRUE | `saveRDS()` comes before the refusals |
| 5 | overlap script `:33` | "The five bc4xxx rolls of 1964 in morr_ff04's window" | TRUE | `data/_pre75/window/morr_ff04.parquet`: exactly these five; its other eight `bc4xxx` rolls are 1963 |
| 6 | overlap script `:47-48` | frames 123, 128, 133 and 137 match at 270 | TRUE | round 3 looked at the pictures; not looked at again |
| 7 | overlap script `:48-49` | they are on two other lines, so this line's 180 is wrong too | TRUE | legs file: 123 and 128 on line 62-129, 133 and 137 on 130-199; the excused line is 233-274 |
| 8 | overlap script `:59` | `false_legs` are the series legs already found wrong | TRUE | `FALSE_LEGS`, one row, a series roll |
| 9 | overlap script `:59-60` | each excuses that leg at that rotation, and nothing else | TRUE | the match is on roll, first frame and rotation |
| 10 | import script `:9-10` | one row per film roll whose rotation was measured there | TRUE | 67 rows, all `reviewed`, `measured` or `disputed`; none assumed |
| 11 | `research/rotation_placement.md:84` | "Zero and 180 are the two highest scores on all six lines" | TRUE | legs file, six of six |
| 12 | same, `:84-85` | on one of them 180 passed the sign test | TRUE | legs file: one decisive line, at 180 |
| 13 | same, `:96` | frame 136 is about 1.6 km from its ground | TRUE | the two correlation runs named in the brief (1.55 to 1.68, 1.60 to 1.72); not repeated |
| 14 | `scripts/01_fetch.R:271` | "guessing can ship it turned" | TRUE | a wrong value writes a valid GeoTIFF |
| 15 | `scripts/README.md:215` | `georef_failed` marks a selected frame fly could not warp | TRUE | `02_georef.R:73-76` |
| 16 | same, `:215-216` | the two there are, and why, are in `research/collection_history.md` | TRUE | five ledgers in `data/_pre75/select`: 2, both on `bcd13305`; the file's "Frames that fail to warp" |
| 17 | same, `:216-217` | `overwrite = FALSE` skips files on disk, so a re-run reports success for them | TRUE | the installed `fly_georef()` sets `success` to TRUE and moves on |
| 18 | `scripts/aoi.R:246` | stops the run "rather than shipping it turned" | TRUE | 01's stop on a selected film frame with no rotation |
| 19 | `scripts/aoi.R:342-344` | unknown orientation; a wrong guess is a quarter or half turn; withheld until the roll has a rotation | TRUE | the four rotations; the owner's 2026-12-04 decision in the #54 archive names withholding |
| 20 | `scripts/aoi.R:2322-2325` | the same, as printed in each AOI report | TRUE | as 19 |
| 21 | side-by-side script `:8-9` | "Judge on a bend, a junction or a shoreline, never on a straight road or river, which lines up after a half turn too" | TRUE (the reason) | geometry; round 3's fixture |
| 22 | same, `:9` | "Give each pair as `NEW:KNOWN`" | NOT A CLAIM | |
| 23 | same, `:9-10` | the best known frame is a digital one, whose placement owes nothing to a roll's rotation | TRUE | `aoi_rotation_for()` gives a rotation to film only |

### Round 3's findings

| finding | answered | other copies of the old statement |
|---|---|---|
| 1, side-by-side docstring | yes | none; `scripts/README.md:77`, `CLAUDE.md` and the research file agree with it |
| 2, 1.4 km | yes | none in tracked files. Issue #82 not read (no API calls) |
| 3, `bc4260` in the `SERIES_ROLLS` comment | yes | none |
| 4, "alike on every line" | yes, both places | none |
| 5, "until it is measured" | yes, all three | `CLAUDE.md:20-21` and `research/collection_history.md:28-29` still say it of the 81 frames. Both describe the published state, and round 3 already left them to the rewrite after the rebuild |
| 6, which rolls get a row | the first half yes; the second half's new wording is finding 1 | none |
| 7, `georef_failed` paragraph | yes | none |
| 8, "rotation is known" | yes | none |

Round 3's note on "a guess is a quarter turn" is also done in all four places. The generated `README.md`, `index.html` and `data/reports/*.md` keep the old wording until they are rewritten, as expected.

### The two deletions in `scripts/README.md`

Nothing still true and needed was lost.

- **`georef_failed`:** the fly 0.9.0 refusal, the missing table and "11 of 88" on `se_c` all describe the time before #23. The one lasting fact, that a re-run reports success for files it skipped, was kept.
- **Committed reports:** no report holds `digital_unknown_format` any more, and they were regenerated after #23 (`neexdzii_kwa` on 2026-12-17). That they are the only tracked files under `data/` is still true, and `.gitignore` says so.

The four changed R files parse. Added lines were searched for home paths, addresses, ports, credentials and session links: none.

## Findings

1. **[severity: fragile]** `data-raw/rotation_calibrate-overlap.R:27` — "A roll once reviewed in rotation_roll.csv comes off the lists below" is false for `CONTROLS`, and incomplete for `bc4261`.
   - `CONTROLS` is one of the lists below, and `main()` stops unless every roll on it is `reviewed` in that file. Those three must stay.
   - `bc4261` is on `SERIES_ROLLS` and is also `REPLAY`. Taken off `SERIES_ROLLS` alone, a fresh run no longer measures it and refuses with "bc4261 (replay): fly's table has 270, this run gave NA (not returned)". Reproduced with the script's own functions on the saved return, less that roll. `bc4262` and `bc4277` come off cleanly.
   - Followed as written, either mistake stops a run before anything is written: with no controls the script refuses, since two must reproduce. So no wrong rotation reaches a table or a picture. **Touches `data-raw/`, so fixing it now restarts the build. It does not justify that: fix it with the next edit that moves the pipeline commit anyway.**
   - Suggested: "A roll once reviewed in rotation_roll.csv comes off SERIES_ROLLS and CHECK_ROLLS (and REPLAY, if named there; name another)".
   - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"
