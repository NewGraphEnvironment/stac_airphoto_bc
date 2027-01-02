## Checklist read

- `code-check-python.md`: in full.
- `code-check.md`: the 14 headings under `## Mechanisms`, prose, `|` rows skipped; the other 25 by index heading only.
- `code-check-r.md`: 9 headings (read-back shape; `match()` and NA; CSV whitespace; `ifelse()` all-NA; `identical()` on two readers; `nzchar(NA)`; `paste()` zero-length; `tryCatch(warning = )`; `expect_false(identical())`). The rest by index heading only.
- `code-check-spatial.md`: 6 headings (shift measured on one grid; coordinate stored as an attribute; alpha mask flags; `atan2(0, 0)`; drawn footprint; GDAL memory per process). The rest by index heading only.
- `code-check-shell.md`: none beyond the index headings; the diff changes no shell.

index, diff and changed files read from file

Reviewed at 1472896.

## Clean

No issues found. What was traced, by lens:

### 1. The stages and the new shifts

- **A shift change cannot be published under an old label.** The shift table sits in `data-raw/`, so changing it moves `pipeline_sha`, and a GeoTIFF 02 kept then reads as reused. Three of the 1,100 newly placed frames were run through 03's own `vouched()`, `reuse_refused()`, `cog_meta()` and `convert()` in a scratch folder: with the kept GeoTIFF each came back `refused` and its COG was left alone; with a manifest row as a fresh 02 run writes it, each was `written`, moved by exactly its shift and tagged with its new source. This is the known #87 behaviour, and Phase 6 of the plan moves those GeoTIFFs aside first.
- **Frames in two AOIs' windows:** 36 of the 1,131. Both windows join one table by `airp_id`, and 03's `load_windows()` compares source and shift between windows, so a half-rebuilt pair is refused and never mixed.
- **Every corrected frame is in a window.** Today they read `none` (1,100), `correlator` (30) and `roll_model` (1); the last two groups are `bc5688`.
- **Receipt and validator:** both labels are in `PLACEMENT_SOURCES`; the shift and source are COG tags, so they enter the receipt's settings and move `recipe_id`.
- **One shift is `-0.0`** (`data-raw/placement_digital_shift.csv:340`). The COG tag and the validator both read it as `0`, and stacs folds `-0.0` to `0` in its digest, so nothing downstream differs.
- `window_agree-check.py --snapshot` will exit 1 on the moved frames. That is its job, and the plan already says so.

### 2. The measuring code's failure paths

Run through `main()` with the correlator stubbed, on a scratch copy of the table:

- **A roll named twice,** with `--rolls --replace` or `--along`: row count unchanged, every other roll's rows unchanged and in order.
- **`--along` restarted:** it keeps no record of places already tried, so it searches the 330 still unmatched frames again. That costs time and changes no kept row; each round is saved before the next.
- **`--along` with nothing left to find:** ends at once, exit 0.
- **A line with one frame, and one with no match:** the single matched frame takes its own shift; the unmatched line is left whole.
- **Equal frame numbers on one line:** `line_shifts()` keys by number, so a second matched frame would take the first one's shift. No film line in any window has one (0 cases), so it cannot happen on this data.
- **`placed_by()`** with one or two matches gives the nearest one's shift, and is never called with none.

Two behaviours to know, not counted as findings:

- `--rolls` writes only at the end, so an `--out` in a folder that does not exist fails after all the measuring is done (reproduced: `FileNotFoundError` after every job had run).
- `write()` rewrites the table in place, so a kill inside that short write would leave it cut off. The committed copy is the recovery; rounds since the last commit would be lost.

### 3. Whether `confident()` can accept a false match

- **The search and the edge test use the same centre.** A synthetic frame 2,581 m off was laid by the real `lay()` about six centres. Wherever the true place was inside the reach it gave the same shift to the cell. At 992 m from the centre with a 1,000 m reach it was refused as too near the edge; at 1,421 m it was not confident.
- **Rows read back from the table** keep their centre and reach. `confident()` worked out again over every row differs on one, `bc7327` frame 1400677, whose lead is at the margin (the accepted rounding case).
- **No matched row is vouched for by another survey whose own match is at the edge** (0 cases; `confident()` tests the edge on the row's own survey only).
- **Almost nothing rests on weak evidence:** of 665 matched frames outside `bc5688`, 660 have a survey that stands clear. The other 5 rest on two weak surveys that agree, or are the margin case above.
- **The matches found outwards look real.** They lie a median 190 m from the place predicted, where chance matches would spread over the whole search. Of the 11 frames over 500 m from it, 10 now lie within 161 m of where their neighbours put them. The other, `bc5309` 43, is 579 m off, is last on its line, and scores 0.252 against 0.104 for the next best.

### 4. Tests that could not fail

None. Each new test has a change that turns it red. 44 single edits to the script and 16 to `aoi_placement_table()` were run against a scratch copy, after the unedited copy passed.

| test | an edit that turned it red |
|---|---|
| one survey is enough, whichever | not run as an edit; it asserts both answers for the survey named |
| match at the rim | edge test removed |
| survey that could not be tried | rows scoring -1 kept |
| references digital only, each year apart | film let in; the 1,500 m limit dropped |
| references about the catalogue position | published position used; COG read for the GeoTIFF |
| frame with no digital frame near | its row dropped |
| grid follows frame and reach | fixed resolution; reach ignored |
| shifts keep a confident frame | unsure frames treated as sure |
| farther than seven stays | `PLACE` 6 or 8 |
| placed by neighbours' corrected positions | `LINE_MIN` 2 |
| another turn refuses its line | refusal removed |
| moves only past the bar | `>` made `>=` |
| which survey a frame takes | older on a tie; no second survey |
| `bc5688` keeps its rule | second survey allowed |
| rolls and lines stay apart | lines merged |
| roll measured again only by name | refusal removed; old rows kept |
| found frame is a neighbour next round | rows left untyped; `--next` ignored |
| committed corrections come from the table | all matches fitted, not the nearest four |
| R placement block | 15 of 16 edits, each by name |

Behaviour that no test reaches (these edits stayed green). The code is right today, by the runs above:

- `lay()`: adding the centre back, moving the film and mosaic to it, and recording it.
- `confident()`: measuring the edge from a moved centre.
- `along_jobs()`: passing the centre on, and choosing references near the new place.
- `measure_along()`: keeping a frame's old rows when its new ones are not confident.
- `run()`: judging all of a frame's rows together, each on its own survey.
- `measure_rolls()`: the row order within a roll.
- `aoi_placement_table()`: two tables that differ in the north shift alone.

`test_every_published_frame_of_a_measured_line_is_in_the_table_once_for_each_survey` checks that no row repeats and that each has a line. It cannot see a missing frame, which its name suggests; round 1 checked that none is missing.

## What was run

- The traces, table checks, synthetic frame and edits described above, all in the session scratchpad.
- `uv run --no-sync pytest` on `test_placement_measure.py`, `test_window_agree.py`, `test_cog.py`, `test_receipt.py` and `test_rotation_screen.py`: 250 passed.
- The placement block of `tests/test_aoi.R` by itself: passes. The whole file was not run.
- No pipeline stage was run and no tracked file changed.
- Private text in the lines read, by kind (home paths, host names, addresses, ports, credentials, private repository names): nothing found.
