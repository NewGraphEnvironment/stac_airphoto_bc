## Checklist read

- `code-check-python.md`: in full.
- `code-check.md`: the 14 headings under `## Mechanisms`, prose, `|` rows skipped; the other 25 headings by index line only.
- `code-check-r.md`: 11 headings (read-back shape; `nzchar(NA)`; `paste()` zero-length; `identical()` on two readers; CSV whitespace; `match()` and NA; `expect_false(identical())`; `[[` on an atomic vector; `data.frame()` recycling; `c(name = x)`; `ifelse()` all-NA; evidence blocks skipped, each read to its first 2,600 characters). 134 by index line only.
- `code-check-spatial.md`: 6 headings (shift measured on one grid; `atan2(0, 0)`; drawn footprint; alpha mask flags; coordinate stored as an attribute; label slice), evidence blocks skipped. 97 by index line only.
- `code-check-shell.md`: none read beyond the index; the diff changes no shell.

index, diff and changed files read from file

## What each token covers

| token | computed from | what the guarded code reads | not covered |
|---|---|---|---|
| `confident` (column) | the run's unrounded turn, shift, centre, reach and scores, over all of a frame's rows in that run | `settled()`, `line_shifts()`, `placed_by()`: survey, `airp_id`, frame number, turn, shift, catalogue position | the turn is checked again in `line_shifts()`. The GeoTIFF's rotation and footprint are not recorded: a later change of either does not clear the flag, but both act about the frame's centre, so the translation still holds. On an `--along` row, surveys from the first look that are not near the new place are not judged: 4 such rows were replaced, none clear, none confident |
| `KEPT` (roll name) | a literal | survey choice in `settled()`, the straight line in `line_shifts()`, the sort in `shifts()` | that the 31 rows still equal the imported ones. `--rolls --replace` or `--along` on that roll can move them; `aoi_placement_table()` then refuses by name and a test pins their hash |
| survey label | the digital frame's year | `confident()`, `settled()` | two digital projects flown in one year are one survey |
| `none` (survey) | no digital frame within 1,500 m of the catalogue position | `line_shifts()` uses the row's number and catalogue position only | nothing found |
| `placement_source` | `line_shifts()` | `aoi_placement_table()`'s join | an imported `none` is overruled by design; any other imported row that differs is refused |

## Clean

No issues found.

What was run:

- **Corrections worked out again** from `data-raw/placement_digital.csv` with separate code: the same 1,131 frames, the same source for each (630 `correlator`, 501 `roll_model`), every shift within rounding (0.06 m), 65 frames left on corrected lines.
- **The table against the windows:** no published frame of its rolls missing, none extra; frame numbers, flight lines and rolls equal; catalogue positions within 1 mm. No frame number is used twice on one line, so keying a line by number loses nothing.
- **Sign and units:** `measure()`, `lay()` with a moved centre, and 03's translation all take metres east and north added to the west and north edges.
- **The reader**, run alone on the committed tables: 11,154 rows, no id twice, every measured shift returned as written, no imported row lost. 185 imported `none` rows are overruled, by design; `bc5688`'s 31 are equal in both. The placement tests of `tests/test_aoi.R` pass when run by themselves; the whole file was not run.
- **`bc5688`'s 31 rows** are byte for byte the base commit's.
- **`rotation_screen-reference.py`:** old and new versions, loaded side by side, give the same 20,903 frames, the same jobs (references, order, grid) for 150 film frames on both kinds of reference, and an identical scored row for one frame.
- **Matched frames against their matched neighbours** (466 frames): median 77 m, most 702 m (`bc5302` 259). Each of the eight over 400 m is the run's own confident match.
- **Python tests:** `test_placement_measure.py`, `test_rotation_screen.py` and `test_stac_register.py` pass.
- **Private text in the added lines:** nothing found for home paths, host names, addresses, ports, private repository names, credentials or local env files.
