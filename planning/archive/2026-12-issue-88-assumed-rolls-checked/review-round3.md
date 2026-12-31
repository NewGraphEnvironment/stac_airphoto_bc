## Checklist read

- `code-check-python.md`: in full.
- `code-check.md`: the prose of all 14 headings under Mechanisms (table rows and evidence blocks skipped), and 7 more: "Do not edit files a long test run is reading", "Test the cold/create path of idempotent code, not just the warm no-op", "A preview flag is only safe if it previews", "Documentation Staleness", "An ordered dispatch makes severity ordering load-bearing, and nothing enforces it", "A link to a repo-hosted artifact must be *tracked*, not merely present", "An assertion that matches an interpolated value cannot see the claim around it". 18 headings not read.
- `code-check-spatial.md`: "Negative coordinates get parsed as CLI options — every BC bbox hits this", "sf: reproject the polygon to get a lat/lon bbox, never transform the projected bbox corners", "A shift measured on one grid is wrong when applied on another", "A raster's drawn footprint is its valid data, not its extent", "GDAL reserves 3,276 MB per process before reading a cell, and PSOCK workers outlive their master", "Check an alpha-masked raster by its mask flags, not its colorinterp", "`terra::densify()` on lon/lat follows great circles, so a raster extent's parallel edges bow poleward", "`arrow::write_parquet()` of a geoarrow table is not GeoParquet", "FWA main flow is not edge type 1000 alone", "`st_union()` fails after `st_transform()` of a source mixing XY and XYZ rings", "A GDAL failure partway through `sf::st_read()` returns the rows read so far, with only a warning", "Ask the file about its field names, not R", "`atan2(0, 0)` is 0, so two points at one place have a bearing of due north", "GDAL's `average` warp across a rotated CRS weights the wrong pixels; average in the target CRS instead". 89 not read.
- `code-check-r.md`: "`on.exit()` at a script's top level never fires", "A database driver's value is not a base R type — and it fails twice", "Regenerated binaries churn git even when nothing changed" (first 5,000 characters), "Postgres row order is never fixed unless the query fixes it, so a pick, a float sum and a presence check can each depend on it", "`sprintf("%g", x)` writes `Inf` and `NA` into SQL as bare words, which Postgres reads as column names", "`paste()` with a zero-length argument returns length ONE, not zero", "Rscript reads a script as it runs, so never edit a script while a run of it is in flight", "`sort()` and `order()` collate by `LC_COLLATE`, so a canonical form is locale-dependent", "`read.delim()` quotes by default, so a `"` in a field silently swallows rows", "`c(name = x)` keeps `x`'s own name, so a value from a named vector becomes `name.X`", "A `data-raw/` script must load the source tree, not the installed package". 131 not read.
- `code-check-shell.md`: no section read, 79 not read; the diff changes no shell script.
- index, diff and changed files read from file (the scripts, tests, tables and planning files read in the repo, the tables whole, by script).

## Set A: every write, exit, refusal, skip and drop (41 members)

`rotation_screen-reference.py` is "screen", `cog_render-terrain.py` is "terrain".

| where | what | depends on | checked before a write | what a user sees |
|---|---|---|---|---|
| screen:172 | exit | every published id is in a window | yes, first thing | count and one id |
| screen:173-180 | `KeyError` | every published id has a manifest row | yes | traceback with the id |
| screen:96, 108-113 | drops own-roll references, surveys with none near, those past 200 | by design | n/a | `reference_frames`, `reference_rolls` columns |
| screen:125-130 | drops frames past 3 a roll, or with no reference | by design | n/a | `scored` column; `no_reference` |
| screen:215 | error if a COG is missing | each picked COG opens | yes, before scoring | traceback |
| screen:242 | refuse a stray roll | the eye, frame and roll tables | full run: at start, all three. Again after the frame table is written | roll names |
| screen:247 | refuse an unknown reading | the eye table | full run: at start. **Again after the frame table is written, from a second read (finding 1)** | the reading |
| screen:239 | `KeyError` on a `clear` that is not True or False | the frame table | yes (`--rolls` only) | traceback |
| screen:229-233 | write, truncating in place; empty `rows` fails after the truncation | rows not empty | not here. `--frames` stops at :370; a full run with a table on disk refuses first; no reachable empty case found | |
| screen:277 | roll table | frame rows, windows, eye table | all built before this one write | counts by verdict and outcome |
| screen:300-310 | `progress.log` | nothing | n/a | a crash loses the rows, no table touched |
| screen:355-357 | `--rolls` | wins over any other flag given with it | yes, both refusals | counts |
| screen:361 | `--controls`: 3 jobs redrawn at four turns | list not empty | n/a | "9 of 9" |
| screen:365 | refuse an unknown or digital id | ids are published film | yes | the ids. An id given twice is refused with an empty set (not raised) |
| screen:368-371 | `--frames`: frame with no reference dropped, exit 1 if none is left | a reference near | yes | ids named |
| screen:379 | `--limit` | n is not 0 | no: `--limit 0` is a full run that replaces both tables, though the help says it writes none (reproduced; not raised, as it takes a senseless value) | the job count |
| screen:384 | `scored.csv`, to the log | rows | yes | the report lines |
| screen:388 | frame table | rows, **and an eye table that still reads** | eye table checked hours earlier (finding 1) | row count |
| placement: `load`, `mosaic`, `measure`, `clear`, `default_grid` | write, exit and refuse nothing. `mosaic` skips an image off the grid, as before. `clear` now says no to a turn or place that scored -1 | n/a | n/a | n/a |
| terrain:119 | exit | every id has an item | yes | the ids |
| terrain:122 | exit | a DEM is cached | yes | the remedy |
| terrain:125 | goes on without water | `fwa.parquet` exists | n/a | says so |
| terrain:83, 85, 89 | refuse a frame | DEM reach, 95% cover by one DEM, relief or water | yes, nothing drawn for it | name and reason, exit 1 |
| terrain:132 | error if a local COG is missing | COG on disk | before any PNG, as all are drawn first | traceback, no picture made (not raised) |
| terrain:143 | PNGs | all drawn | yes | one line a picture |
| water:13 | stop | a DEM is cached | yes | the remedy |
| water:19-30 | database error ends the run | connection and three queries per DEM | yes, before the write | R error |
| water:31 | drops repeats | by design | n/a | n/a |
| water:32 | stop | each kind present over all DEMs together, not per DEM | yes. In the file on disk all five DEMs hold all three kinds | message |
| water:36 | parquet, in place | the three above | yes | counts by kind |

## Set B: every sentence, row and copy

Sizes: screen 47 docstring sentences, 6 comment blocks, 18 messages and help lines; terrain 19, 2 and 11; `water_fetch-fwa.R` 4 comment sentences and 2 messages; placement 7 docstrings changed or added; `aoi.R` 6 sentences and 1 table row; the import script 1 label; `scripts/README.md` 2 rows (8 sentences); tests 28 names, 7 docstring sentences, 12 comments and 1 label; 5 CSV header lines; 1,230 CSV rows (656 + 344 + 229 + 1); findings.md 62 sentences and 72 table rows; progress.md 35 sentences (the resume block left out); task_plan.md 117 sentences and boxes. About 460 statements and 1,230 rows. Copies elsewhere: 19 places read.

| group | members | verdict | evidence |
|---|---:|---|---|
| `rotation_screen.csv` rows | 656 | true | roll, frame, year and reference kind recomputed from the windows; survey, turn and clear equal the run's `progress.log`, 0 differ |
| `rotation_screen_roll.csv` rows | 229 | true | rebuilt from the other two, byte for byte the committed file |
| `rotation_screen_eye.csv` rows | 344 | 341 agree, **3 false (finding 2)** | ids, rolls and frame numbers against the windows; the 315 "read blind" rows and one named mixed against the batch keys and the readings recorded for each batch. The 28 other "not blind" rows are not checkable |
| `rotation_roll.csv` row | 1 | true | 270 at the stamped commit; picture drawn again: the lake fits after 270 clockwise and not as published |
| CSV headers | 5 | true | |
| screen: verdicts, order, limits, counts in docstring and comments | 71 | true | against the code, and widths measured on the COGs (film 1.3 to 18.6 km, digital 2.7 to 5.5 km; `bc5688` 136 to 154 cells for "about 160") |
| screen:9-10, "either known or on a series rule" | 1 | loose, not raised | leaves out `disputed` (390 frames on 2 rolls), which line 14 names |
| screen:28-30, "no longer assumed in the windows" | 1 | true only once 01 has run | `--rolls` still accepts `bc5255` today. Accepted behaviour, not raised |
| screen:30, "before anything is written" | 1 | true for the eye table as it stood at the start | finding 1 |
| terrain, water, placement, README rows | 51 | true, 1 not checkable | "as the photos are" (the photos' sun) is not checkable here |
| `aoi.R` table and the three defaults | 7 | true | counted from both tables: 71 + 14 + 2 = 87; 0/0/4, 11/0/1, 3/2/0, 0/62/4 |
| import label "71 rolls" | 1 | true | the comment that explains it is not (finding 3) |
| tests: names, docstrings, comments, label | 48 | true | 76 Python tests and `test_aoi.R` pass |
| findings: four frames, controls, screen by decade, 500 m list, off-ground rolls | 72 rows | true | recomputed, or read off the run logs |
| findings: sentences | 62 | 1 false (finding 3); about 12 not checkable here | the raw-thumbnail bearings, fly's overlap result, timings and the wide 1982 search were not run again |
| progress.md, task_plan.md | 152 | true or history | "One row per frame" (task_plan Phase 1) predates "each digital year is scored apart", which the same file states. 63,241 lines, 332 and 298 tests: line count checked, test counts of that commit not |

### Stale, for Phase 6 (not findings)

| file | what |
|---|---|
| CLAUDE.md:350-351 | "229 published rolls still take a series rotation, few of them ever looked at" |
| CLAUDE.md:82-86 | the look for a turned frame names only `cog_render-beside.py`; `cog_render-terrain.py` needs no known neighbour |
| CLAUDE.md, "The only database the pipeline touches is fwapg, for the Neexdzii Kwa watershed polygon" | `water_fetch-fwa.R` reads lakes, rivers and streams there too |
| research/rotation_placement.md:45-56 | the series rule gives no exception for `bc5xxx` through 1974; "229 published rolls still take a series default; checking them is #88" |
| research/rotation_placement.md:102 | "229 still take a default (#88)" |
| research/collection_history.md | no entry for this build yet |
| NEWS.md | no `## Unreleased` section yet (line 19's 229 is a released entry, and stays) |
| README.Rmd:80 and README.md:78 | `assumed_by_series` is "no measurement"; still true of the label, but a reader is not told the rolls were checked |
| scripts/README.md:82 | the tests row names neither new test file |
| data/reports/se_c.md:56 | lists `bc5255` as assumed; the 01 run in Phase 5 rewrites it |

## Findings

- **[severity: fragile]** data-raw/rotation_screen-reference.py:388-391 (with :276 and :375-377) — Hits rounds 1 and 2's fixes to the same refusal. A full run checks the eye table before it scores, then `write_rolls()` reads that file again after scoring and after the frame table has been replaced. An edit made to the eye table in between, a mistyped reading or a row on a roll that is not assumed, stops the run with the frame table new and the roll table old: two committed tables from different runs, which the docstring's "before anything is written" and the comment at :373 say cannot happen. The table is kept by hand and is edited during a run in practice: the committed screen ran from 05:03Z to 06:36Z on 2026-12-30, and commit 1fc4a65 added 272 lines to the eye table at 06:29Z. Reproduced with scoring stubbed and output in scratch, one reading mistyped while the stub "scored": the run stopped on it, frame table replaced, roll table not. `--rolls` recovers it once the typo is fixed. Fix: build the roll rows before either write (`out = roll_rows(...)`, then write the frame table, then the roll table), so both files depend on one read of the eye table and nothing can refuse between them.
  - **Rule:** code-check.md "A guard that fails toward pass"

- **[severity: bug]** data-raw/rotation_screen_eye.csv:53, 54 and 144 — Three rows say "read blind" beside a reading that was not the blind one. The readings recorded for the blind batches (`data/logs/rotation_screen/eye88/b2/read.txt` and `b5/read.txt`) say something else:

  | frame | table | blind reading on record |
  |---|---|---|
  | `bc7824` 167 (b2 7d) | off_ground | **180**, a half turn out |
  | `bcb90064` 238 (b5 11b) | right | fits at no turn |
  | `bc79013` 183 (b2 5a) | right | unreadable |

  The first is the one that matters: a blind reading of a turned frame was changed on a later look, and nothing in the tables or in findings.md says so. `bc79013` has one published frame, so its outcome rests on that row alone. A fourth changed row, `bcc801` 106, does say so ("unreadable when read blind, then not blind"). The outcomes themselves hold. Scored again here against the digital frames over a wider search (4.2 km), `bc7824` 147, 148 and 149 and 22 of `bcb90064`'s 26 frames, 238 among them, stand clear at the published turn, the second roll 3.5 to 4.2 km off its ground, and `bc79013` 183 reads the published turn best against 2013 without standing clear. Fix: word the three rows as `bcc801` 106 is worded, giving the blind reading, and say in findings.md that three blind readings besides that one were changed on a second look.
  - **Rule:** none

- **[severity: bug]** Statements this branch made false, or a copy an earlier fix missed:
  - data-raw/tables_import-georef_validate.R:140-143 — the comment accounts for the counts the import is held to: "and three rolls set by eye there (#81)". This diff moved the guard from 70 to 71 because a fourth, `bc5255` (#88), was set by eye. The comment asks for deliberate updates "rather than letting a changed table ride through unread", and now explains 70.
  - scripts/aoi.R:249-250 — "A wrong default is a quarter or half turn, which shows only beside a frame already placed on the same ground (`scripts/cog_render-beside.py`)". `cog_render-terrain.py`, added here, shows it with no such frame, and it is how `bc5255` was found, a roll no reference frame reaches. This is the help text for the function whose default was wrong, so it sends the next reader to the one tool that could not have shown it.
  - planning/active/findings.md:114 — "All 21 known frames mixed in unlabelled": 21 pictures of 16 frames. Round 1 corrected the same wording at line 138 (27 pictures of 17 frames) and the count of turned ones on this line, and not this.
  - **Rule:** code-check.md "Documentation Staleness"

Earlier fixes that hold: the stored `clear` is what both tables use; one row per frame in the eye table; a full run refuses a stray roll or an unknown reading in any of the three tables before it scores; `--frames` names a frame with no reference; the 2.2 km comment and `TURNED_BEFORE` are right as now worded; three wrong defaults in `aoi.R`.

Added lines were searched for user paths, addresses, ports, credentials, email addresses, tunnels and licence wording: nothing to report.
