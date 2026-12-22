# Findings — Backlog move 2: georef code before the next build (#74)

## Issue context

**If we do it:** 02's manifest round-trips byte for byte, the test harness warps the way 02 does, the reuse key's gaps are closed or recorded, a committed check catches window disagreement before 02 rewrites a published GeoTIFF, and the next build runs on fly 0.24.3. **If we never do:** every 02 run rewrites about 2,000 manifest lines it did not touch, the harness drifts from the stage it tests, and window agreement depends on someone remembering a one-off script.

Move 2 of [`planning/backlog.md`](https://github.com/NewGraphEnvironment/stac_airphoto_bc/blob/main/planning/backlog.md). Run `/planning-init <this issue>`: one phase per batch, one PR.

When the plan finds that a batch, or one of its members, is more than one PR's work, it carries the first piece and files each other piece as its own issue naming move 2, and places it nowhere in the backlog file.

## Batch 3: Georef code before the next build

**Why here:** every member edits 02 or its helpers, so `pipeline_sha` moves once and one fly 0.24.3 reuse check covers them all. Installed fly is 0.24.2; 0.24.3 is released. fly still has open work on a killed download leaving a truncated file, so 01's JPEG marker check stays.
**Touches:** `scripts/aoi.R`, `scripts/02_georef.R`, `scripts/test_pipeline.R`, `scripts/georef_reuse-check.R`, `scripts/README.md`, `CLAUDE.md`, `research/parallel_build.md`, `research/build_checks.md`, `NEWS.md`, `tests/test_aoi.R`, a new `scripts/window_agree-check.py`.
**Decided at the gate:** pad roll neighbours to ±2 (moves the Neexdzii Kwa window, so a reuse check), or keep ±1 and only check.

| issue | title |
|---|---|
| #70 | 02 rewrites footprint_bearing in the georef manifest by an ulp on rows it did not touch |
| #57 | test_pipeline.R georeferences in its own loop and writes no manifest rows |
| #59 | Georef reuse: inputs the reuse key does not cover, and two loose doc lines |
| #64 | Commit a window agreement check to run before 02, and pad bearings for i-2 |
| #68 | Pin the next build to fly >= 0.24.3, and retire 02's cut-short-output workaround if fly now covers it |


## What exploration measured (2026-12-22, read-only, on the live build tree)

- **#70:** an untouched read and write of the manifest moves 2,005 of 20,999 lines. Parsing the bearing with arrow (`arrow::Array$create(x)$cast(arrow::float64())`) moves 0 and gives identical bytes. arrow is already a dependency. The loss is all in R's `as.numeric()`.
- **#64, padding:** I recomputed every in-window bearing at ±1, ±2, ±3 and whole roll, for all five windows (35,220 rows). ±1 and ±2 differ on **0** frames, and ±2 equals the whole roll. Neexdzii Kwa's neighbours go from 874 to 1,700. The neighbour caches already hold whole rolls, so no re-query is needed.
- **#68:** the only R code that changed between fly 0.24.2 and 0.24.3 is `fly_georef.R` (warp to a temporary file, then rename).
  - Dropping manifest rows before a warp is **still needed**, for another reason. A run killed after the rename but before the merge leaves a whole new file under an old row that names another fly.
  - 0.24.3 adds a hazard: a killed warp leaves `.<name>.partial.<random>.tif` in the georef tree. 03's `glob("**/*.tif")` matches dotfiles (probed), so 03 would write everything and then exit 1 on it.
- **#59:** ledger and window rotation agree on every row today. All 20,999 manifest rows have a blank R toolchain (written before #52).


## Found while building (2026-12-22)

Settled facts are in `research/build_checks.md`, `research/parallel_build.md` and `research/rotation_placement.md`. What stays here:

- A CSV double read by R's `as.numeric()` or readr's parser can come back one unit in the last place off: 2,005 of 20,999 manifest bearings, and 2,812 `morr_ff04` ledger bearings with readr's parser. arrow's cast is exact.
- Python's `Path.glob("**/*.tif")` matches hidden files, so a tool's hidden temporary file is taken as an input.
- No neighbour cache holds a duplicate roll and frame key today. One that did could make a bearing depend on row order (from the plan review).
- `Rscript` exits 143 on SIGTERM without running `on.exit`, so an ordinary aborted 02 leaves fly's temporary files too, not only a hard kill.
- A window file left behind by a retired AOI stops 02, as it already stopped 03.
- Still owed: what the "50 or more warnings" at the end of the reuse check are. Phase 5's run prints them as they happen.
