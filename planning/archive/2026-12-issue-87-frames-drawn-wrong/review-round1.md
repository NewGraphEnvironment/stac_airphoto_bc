# Code check, round 1 (branch 87, HEAD 59617ab)

## Checklist read

- `code-check-python.md`: in full
- `code-check.md`: the prose of all 14 H3s under `## Mechanisms`, table rows skipped, plus "Documentation Staleness" and "An assertion that matches an interpolated value cannot see the claim around it"; 23 other headings not read
- `code-check-r.md`: 16 headings read, 123 not. Read: "Read-back shape must match write-back shape", "`on.exit()` at a script's top level never fires", "`nzchar(NA)` is TRUE", "`paste()` with a zero-length argument", "`sort()` and `order()` collate by `LC_COLLATE`", "`match()` treats NA as a matchable VALUE", "`[[` on a named ATOMIC vector", "`data.frame()` recycles a scalar", "Rscript reads a script as it runs", "`bind_rows()` of all-`NULL`", "`system2(stdout = TRUE)` warns", "Forked `parallel::mclapply()` workers", "`clusterApply()` returns `NULL`", "`c(name = x)` keeps `x`'s own name", "`trace(exit =)`", "`tryCatch()` nests its handlers"
- `code-check-shell.md`: 2 headings read ("`aws s3 cp` cannot tell a missing key from a missing bucket", "Parallel writers sharing one output file interleave mid-record"), 76 not
- `code-check-spatial.md`: 9 headings read, 94 not. Read: "bcdata: `filter()` translates the calls inside it", "Check an alpha-masked raster by its mask flags", "GDAL reserves 3,276 MB per process", "A raster's drawn footprint is its valid data", "A shift measured on one grid is wrong when applied on another", "bcdata returns a column whose values are all missing", "The BC WFS caps an un-paged `GetFeature`", "gdalwarp writes INTO an existing destination", "A plain difference of two DEMs"

index, diff and changed files read from file

## What each token covers

| token | computed from | what the guarded code reads | not covered |
|---|---|---|---|
| ids in the backup listing (`aoi_backup_ids()`, `scripts/04_s3_upload.R`) | key names matching `<id>.json`, one listing for items and one for receipts | the published item JSONs and receipts the sync overwrites | size and content of each copy; an item JSON in the bucket that the collection does not link. COGs are left out on purpose. A failed or short listing is refused |
| `confident` (`placement_digital.csv`) | both surveys' rows of a frame together | `shifts()` reads the 2019 row's shift | **whether the 2019 row is the one that earned it: finding 1** |
| `turn` in `shifts()` | the 2019 row | the same row | nothing |
| `rows` in `overlap_refusals()` | roll and rotation already in the table | the new table's rotation | legs, scores and margins may move; they are only recorded |
| import counts (70 rolls; 282, 212, 9,745 and 10,239 frames) | row counts by label | every rotation, label and shift value | a value that changes under an unchanged count. `tests/test_aoi.R` pins seven rotations and `bc5688`'s 31 shifts; no other value is pinned. Older than this branch |
| `placement_source %in% (correlator, roll_model)` upstream | the row's label | the row's shift | that the shift was measured the way the label says (finding 1) |
| `ASSUMED_ROLLS` ("every other roll that publishes on a series default") | a typed list of 17 | what is published on a default | **229 published rolls: finding 2** |

## Findings

- **[severity: bug]** `data-raw/placement_measure-digital.py:205` (with `confident()`, line 191) — `confident` is earned by the frame's two surveys together, but `shifts()` takes it as vouching for the 2019 row and publishes that row's shift as `correlator`. When only the 2013 match stands clear, `confident()` drops the weak 2019 row from its test, so where that row points is never checked. Reproduced: a clear 2013 match at (-300, 1600) with a weak 2019 one at (900, -900) returns `True`, and `shifts()` writes (900, -900) as `correlator`.
  - In the committed table frames 130 and 148 are in this state. Their 2019 margins are 0.048 and 0.026, under `MARGIN`; their 2013 margins are 0.076 and 0.055.
  - Frame 130's two answers are 146 m apart, inside `SAME_M`. Frame 148's are 156 m apart, outside it, so the rule for two weak matches would have refused it.
  - The published values look sound: 148 lies 45 m from the line fitted through its neighbours without it. This is a hole in the rule, not a frame known to be misplaced.
  - Requiring the 2019 row to be at turn 0 and within `SURVEYS_M` of the clear one closes the hole and moves none of the 31 corrections, so the tables and the import stay as they are.
  - **Rule:** code-check.md "A proxy is not the property" ; code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** `data-raw/rotation_calibrate-overlap.R:39` — the comment on `ASSUMED_ROLLS` says these are "every other roll that publishes on a series default (#81)". They are not. From the ledgers in `data/select/` joined to the published-id snapshot, 243 published rolls (12,672 frames) carry `assumed_by_series` today. This branch gives 14 of them a row, which leaves **229 rolls and 11,521 published frames** on a default.
  - The plan and #81's decision state the scope the same way ("all 17 that publish on a default"), so the owner chose it on a count that is wrong. The choice may well stand; the count should be corrected before it is repeated in the pull request or the research files.
  - It is already repeated in the commit after the one reviewed: `research/rotation_placement.md:100`, "The 17 rolls that published on a default".
  - It matters for the data because `bcb00003` (2000), outside the 17, was found a half turn out by chance, and five of the 18 assumed rolls looked at here were wrong.
  - The build itself is not affected: nothing reads this list as complete.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** `scripts/aoi.R:2234` — "the 1975-76 `bc5xxx` rolls, whose three measured neighbours disagree" is stale: the branch changed the same fact to five rolls at line 216. `data-raw/tables_import-georef_validate.R:11` has a second one: it says `placement_frame.csv` has a row for every catalogue frame on the rolls in `rotation_roll.csv`, but `bc5674`, `bcc73` and `bcb00003` now have a rotation there and no placement rows. 01 handles that correctly (`none`, zero shift). Both are comments, listed because any later fix under `scripts/` or `data-raw/` restarts the build.
  - **Rule:** code-check.md "Documentation Staleness"

## Traced, and sound

- **Rotation rows through 01.** `aoi_rotation_for()` run over all five cached windows: 84 rolls, none twice. Only the 14 expected rolls change value or label, and no frame loses a rotation. The series table's counts in `scripts/aoi.R` match the two tables plus fly's two rolls.
- **Import.** Both imported tables match the upstream repo's tables value for value, and its `placement_digital.csv` is byte-identical to `data-raw/placement_digital_shift.csv`.
- **Shifts through 03, 05 and `stac_validate.py`, by reading.** The sign and CRS match `write_cog()`. No stage limits a shift's size, and 05 takes the geometry from the shifted COG. `correlator` and `roll_model` are both known labels.
- **Measurement geometry.** At `SIZE` 640 the largest `bc5688` frame fits at the full 2,500 m reach with no wrap.
- **Overlap workers.** Each roll writes under its own folder, so six at once do not collide. Every decisive leg of every roll given a row agrees with that row.
- **Upstream scripts.** The new full join adds three rolls that are not in that repo's inventory, so the placement and review scripts are unaffected.
- **Private text.** Added lines searched for host names, user paths, ports, addresses, credentials and private repository names: nothing beyond the accepted upstream name.

Not run: the two test suites, any pipeline stage, the overlap measurement, the digital measurement and the upstream scripts.
