# Code check, round 3 (branch 87, HEAD 281f7b7)

## Checklist read

- `code-check-python.md`: in full
- `code-check.md`: the prose of all 14 H3s under `## Mechanisms`, table rows skipped (a few very long paragraphs only in part); 25 other headings not read
- `code-check-r.md`: 11 headings read, long ones only in their first 35 lines, the rest not. Read: "Read-back shape must match write-back shape", "`match()` treats NA as a matchable VALUE", "`paste()` with a zero-length argument", "`sort()` and `order()` collate by `LC_COLLATE`", "Rscript reads a script as it runs", "`system2(stdout = TRUE)` warns", "`bind_rows()` of all-`NULL`", "CSV whitespace", "`[[` on a named ATOMIC vector", "`nzchar(NA)` is TRUE", "`on.exit()` at a script's top level never fires"
- `code-check-shell.md`: 2 headings read ("`aws s3 cp` cannot tell a missing key from a missing bucket", "Parallel writers sharing one output file interleave mid-record"), the rest not
- `code-check-spatial.md`: 7 headings read, the rest not. Read: "A shift measured on one grid is wrong when applied on another", "A raster's drawn footprint is its valid data", "Check an alpha-masked raster by its mask flags", "GDAL reserves 3,276 MB per process", "bcdata returns a column whose values are all missing", "bcdata: `filter()` translates the calls inside it", "The BC WFS caps an un-paged `GetFeature`"

index, diff and changed files read from file

## Findings

Nothing in `scripts/`, `data-raw/` or `tests/`, so nothing here holds up 01. One claim in markdown.

- **[severity: fragile]** `research/rotation_placement.md:146` — "on two lines the shift changes by 55 to 66 m from one frame to the next" gives two fitted averages as if they were the range of every step. From `data-raw/placement_digital_shift.csv`, the steps between neighbouring frames run from 31 to 111 m on 123 to 135, and from 27 to 83 m on 144 to 153. The slopes of the two fitted lines are 66.8 and 55.1 m a frame, so the upper figure also rounds to 67. "By about 67 and 55 m a frame on average" is what the table supports. No correction changes, and the conclusion (a line's mean would leave its ends up to 425 m out) holds.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

## The mechanism behind the earlier findings, and where it reaches

A value worked out over a group is then stated, or trusted, as true of each member. `confident` was earned by two rows and read as vouching for one; 17 was the length of a list and read as the population; a median, an axis and a "not checked" were read as holding for every frame, line and roll. Each place it reaches in this diff:

| flag, label or claim | the group it comes from | the member it is used for | result |
|---|---|---|---|
| `confident` | both surveys' rows of one frame | the 2019 row, in `shifts()` | holds, by reading: the 2019 row is always in the set tested for turn 0 and distance, on both branches |
| `roll_model` on 147 | nine frames' fitted line | one frame | holds: it lies between measured frames and is labelled as fitted |
| `state` and `rotation` in `overlap_rows()` | a roll's decisive lines | every frame of the roll | holds: every decisive line of all 14 rolls with a row names the row's value |
| rows already in the table | the earlier run | the new run | holds: all 67 lines of the nine rolls measured on 2026-12-24 are identical in the new table |
| `aoi_backup_check()` | one listing for items, one for receipts | each published id | holds: compared id by id |
| import counts | label totals | each row | round 1's limit stands: a value can change under an unchanged count. `bc5688`'s 31 rows and seven rotations are pinned by `tests/test_aoi.R` |
| 243, 229, 11,521 | the cached windows joined to the published ids | "still take a default" | recomputed: 243 rolls today, 229 after this branch, 11,521 frames |
| series table in `scripts/aoi.R` | 70 + 14 + 2 rolls | each cell | recomputed: 4; 11; 3 and 2; 62 and 4. fly's seven others at 270 are as listed, and none is in a cached window |
| the 17 rolls' table | the legs table | each roll's lines, values, bearings and year | recomputed: all as written, `bc5674`'s two bearings included |
| `bc5688`'s line table | the shifts table | mean, farthest pair, distance off the line | recomputed: all as written |
| "55 to 66 m from one frame to the next" | a fitted slope | each step | **the finding above** |

## Round 2's fixes, checked first

- `CLAUDE.md:395`, "few of them ever looked at": agrees with round 2's count of five.
- The `bc5674` row, "two bearings 85° apart": 170.5 against 85.0, 86.4 and 88.1.
- The footprint scales: 0.88 to 1.015, median 0.94, over the 30 frames matching at turn 0 against 2019, 29 of them below 1; median 0.88 against 2013. All as written.
- "A first version that held the size fixed found no clear match on any of the five frames it was tried on": the poor result is in `planning/active/findings.md`, but no committed file records that it was five frames. Not contradicted, and not confirmed.

## Traced, and sound

- **Surveys.** They differ by 0 to 237 m where both match at turn 0. 205 to 237 m holds for frames 123 and 141 to 146.
- **Import.** The 31 rows in the upstream copy equal `data-raw/placement_digital_shift.csv`, and precedence there is manual, then these, then its own fit.
- **Collars.** 117 GeoTIFFs on disk are newer than 2026-12-22, as `research/build_checks.md` says. That none had its mask declined was not re-measured.
- **The build's helper scripts** (untracked) were read: the list of GeoTIFFs to move aside takes label and shift changes at an unchanged rotation, and nothing is moved if any footprint changed.
- **Origin** has nothing this branch lacks.
- **Private text.** Added lines searched for host names, user paths, addresses, ports and credentials: nothing found.
- `README.md` still has the text from before `README.Rmd` changed. The plan's Phase 7 has the render open, so it is not a finding.

Not run: the two test suites, any pipeline stage, the overlap and digital measurements, and the upstream scripts.
