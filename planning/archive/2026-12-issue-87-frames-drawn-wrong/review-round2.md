# Code check, round 2 (branch 87, code at 34eff7c)

## Checklist read

- `code-check-python.md`: in full
- `code-check.md`: the prose of all 14 H3s under `## Mechanisms`, table rows skipped, plus "Documentation Staleness" and "An assertion that matches an interpolated value cannot see the claim around it"; 23 other headings not read
- `code-check-r.md`: 12 headings read, 127 not. Read: "Read-back shape must match write-back shape", "`on.exit()` at a script's top level never fires", "`nzchar(NA)` is TRUE", "`paste()` with a zero-length argument", "`sort()` and `order()` collate by `LC_COLLATE`", "`match()` treats NA as a matchable VALUE", "`[[` on a named ATOMIC vector", "Rscript reads a script as it runs", "`bind_rows()` of all-`NULL`", "CSV whitespace"; and the first 5,000 characters of "`system2(stdout = TRUE)` warns" and "Two repos pinning the same remote"
- `code-check-shell.md`: 3 headings read ("`aws s3 cp` cannot tell a missing key from a missing bucket", "Parallel writers sharing one output file interleave mid-record", "`pipefail` fails `cmd | head -N | grep -q` on SIGPIPE"), 75 not
- `code-check-spatial.md`: 10 headings read, 93 not. Read: "bcdata: `filter()` translates the calls inside it", "A shift measured on one grid is wrong when applied on another", "A raster's drawn footprint is its valid data", "GDAL reserves 3,276 MB per process", "`parallel::mclapply()` over a remote raster", "The BC WFS caps an un-paged `GetFeature`", "bcdata returns a column whose values are all missing", "A plain difference of two DEMs", "`atan2(0, 0)` is 0", "Check an alpha-masked raster by its mask flags"

index, diff and changed files read from file

## Findings

Nothing in `scripts/`, `data-raw/` or `tests/`. All three findings are in markdown, so fixing them moves no `pipeline_sha` and does not hold up 01.

- **[severity: fragile]** `CLAUDE.md:395` — "229 published rolls still take a series rotation nobody checked" is not true of all 229. 229 is the right count of published rolls on a default (recomputed: 229 rolls, 11,521 frames), but it includes five whose pictures were checked and agree with their default: `bc7327`, `bc7329`, `bc7361` and `bc7483` (this branch) and `bc4269` (2026-12-24, four frames). `research/rotation_placement.md:55` has a milder form: "checking them is #88". Say that 229 take a default and that five of them have been looked at, or #88 starts by redoing them.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** `research/rotation_placement.md:113` — the `bc5674` row says "4 of 6, all 0, on one bearing". The committed legs table has its four decisive lines on two bearings: 170.4 degrees, and 85.0, 86.4 and 88.1. The widest pair is 85.4 degrees apart, just under the 90 fly requires, which is why fly reports `single_direction`. The words fit the four rolls in the row for `bc7327`, `bc7329`, `bc7361` and `bc7483`, whose lines do lie within 4 degrees of one axis. For `bc5674` they understate the evidence for a rotation that was then set by eye.
  - **Rule:** none

- **[severity: fragile]** `research/rotation_placement.md:135` — "the footprints are 4 to 7% too large, and at their own size the same frames match nowhere" is not what `data-raw/placement_digital.csv` shows.
  - Against 2019, over the 30 frames that match at turn 0, the best scale runs from 0.88 to 1.015, median 0.94. That is about 6% too large in the middle, 14% at one end, and 1.5% too small at the other.
  - Against 2013 the median is 0.88, about 14% too large. The two surveys disagree on the size, and the text does not say so. 10 of the 29 rows matching at turn 0 sit at 0.865, the smallest scale the script tries, so that figure is a floor.
  - Two frames do match close to their own size: 143 at 0.985 (score 0.452, the best in the table) and 135 at 1.015.
  - The corrections are not affected: they use the shift alone. The same sentence is in `planning/active/findings.md` and in #88's body, where it is offered as a measured fact for later work.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

## Round 1's fixes, checked first

- **`confident()`** (changed twice before). The 2019 row is now held to the answer. In a scratch copy, a clear 2013 match with 2019 elsewhere returns `False`; with `+ ours` taken out it returns `True`, so the new test case fires on the old rule. Under the new rule every frame's `confident` value in the committed table is unchanged, and `shifts()` still gives the committed 31 corrections exactly. I found no further way for a 2019 row to be used without being tested.
- **The three comments** (17 of 243 rolls, five known neighbours, which rolls have placement rows) match the tables. The 17 and 243 were recomputed from the windows.
- **Round 1's token table** holds. The `confident` row's gap is closed by the fix; the others are as described.

## Traced, and sound

- **The plan's list for moving GeoTIFFs aside is complete.** The new tables were run over all five cached windows. The published frames whose label or shift changes at an unchanged rotation are exactly the nine rolls named (`bc7328` 236, `bc7359` 133, `bc7360` 105, `bc7362` 233, `bc7363` 31, `bc7364` 233, `bc7381` 80, `bc7434` 10, `bc7481` 69) and `bc5688`'s 31. Five rolls change value (`bc5674`, `bc5675`, `bcc73`, `bcc74`, `bcb00003`; 21 published frames) and 02 regenerates those itself. 1,182 published frames change in all, no selected film frame is left without a rotation, and no other roll moves.
- **A moved-aside GeoTIFF is rebuilt.** With the file gone and its manifest row present, `aoi_georef_manifest_unvouch()` drops the row and 02 writes the frame as new, so 03 does not treat it as reused.
- **01 as three processes.** Every table, cache, ledger, log and report path carries the AOI id. fly's camera cache is in memory. The one shared tree 01 writes is `data/raw/thumbs`: `fly_fetch()` downloads straight to the final name, so two processes fetching one missing thumbnail could collide. Every selected thumbnail in all five AOIs is on disk now, so none is downloaded and the case does not arise in this build. It would for an AOI with thumbnails still to fetch.
- **Backup guard.** The copy includes `receipts/`, the listing parse takes only `<id>.json` keys, and a failed or empty listing refuses.
- **Overlap script.** The refusal for rows already in the table, the held list and the worker path read correctly; every decided roll's decisive legs agree with its row.
- **Import and upstream.** The upstream copy of the corrections is byte-identical to `data-raw/placement_digital_shift.csv`; precedence there is manual, then these, then its own fit. The stamped commit is that checkout's head.
- **Line figures.** Means, farthest pairs, distance off the mean and off a steady change, metres a frame, and the along and across parts of the shift all recompute to the published values. The surveys differ by 0 to 237 m.
- **Origin** has nothing this branch lacks.
- **Private text.** Added lines searched for host names, user paths, addresses, ports and credentials: nothing found.

Not run: the two test suites, any pipeline stage, the overlap and digital measurements, and the upstream scripts.
