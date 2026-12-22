# Task: Backlog move 2: georef code before the next build (#74)

**If we do it:** 02's manifest round-trips byte for byte, the test harness warps the way 02 does, the reuse key's gaps are closed or recorded, a committed check catches window disagreement before 02 rewrites a published GeoTIFF, and the next build runs on fly 0.24.3. **If we never do:** every 02 run rewrites about 2,000 manifest lines it did not touch, the harness drifts from the stage it tests, and window agreement depends on someone remembering a one-off script.

The next build (move 3, the Morice gaps) runs on this code. Today every 02 run rewrites about 2,000 manifest lines it did not touch, the test harness warps through its own loop, nothing checks that overlapping windows agree before 02 rewrites a published GeoTIFF, and fly is a release behind. This move fixes the code under one `pipeline_sha` change and proves it with a fly 0.24.3 reuse check and a full dry run. It publishes nothing. Members: #70, #57, #59, #64, #68, all open and unclaimed.

## What exploration measured (2026-12-22, read-only, on the live build tree)

- **#70:** an untouched read and write of the manifest moves 2,005 of 20,999 lines. Parsing the bearing with arrow (`arrow::Array$create(x)$cast(arrow::float64())`) moves 0 and gives identical bytes. arrow is already a dependency. The loss is all in R's `as.numeric()`.
- **#64, padding:** I recomputed every in-window bearing at ±1, ±2, ±3 and whole roll, for all five windows (35,220 rows). ±1 and ±2 differ on **0** frames, and ±2 equals the whole roll. Neexdzii Kwa's neighbours go from 874 to 1,700. The neighbour caches already hold whole rolls, so no re-query is needed.
- **#68:** the only R code that changed between fly 0.24.2 and 0.24.3 is `fly_georef.R` (warp to a temporary file, then rename).
  - Dropping manifest rows before a warp is **still needed**, for another reason. A run killed after the rename but before the merge leaves a whole new file under an old row that names another fly.
  - 0.24.3 adds a hazard: a killed warp leaves `.<name>.partial.<random>.tif` in the georef tree. 03's `glob("**/*.tif")` matches dotfiles (probed), so 03 would write everything and then exit 1 on it.
- **#59:** ledger and window rotation agree on every row today. All 20,999 manifest rows have a blank R toolchain (written before #52).

## Decided at the gate

Approved by the owner with the plan, 2026-12-22.

1. **Pad to ±2** (the choice the issue leaves to the gate). It makes a bearing depend on the catalogue alone, and it moves no frame today. The agreement check is built as well.
2. **The reuse key gains no columns.**
   - *02's `fly_georef()` call:* closed by a test that pins the call and names the remedy when it changes. A digest column would need a manifest migration for a call that rarely changes.
   - *R's GDAL, PROJ and terra:* recorded, not gated. The manifest has a column for each row's GDAL and terra versions since #52. Gating on them would make an R library update regenerate and relabel all 20,999 frames.
   - *Ledger against window rotation:* closed, 02 refuses a disagreement.
   - *05 applies no reuse gate:* recorded. Since #52, 05 refuses unless 03, which applies both gates, finished on the same manifest.
3. **fly gets a version floor, 0.24.3, in `aoi_require_fly()`.** The atomic write shows in no argument or column, so a capability check cannot see it.
4. **02 runs the agreement check itself**, before it deletes anything, so nobody has to remember it. Consequence: 02 then refuses windows built at mixed or older commits, as 03 already does, so 01 must have run for every AOI first.
5. **`test_pipeline.R` is kept, not retired**, and still ends in the S3 upload, as documented.

## Phase 1: Manifest and ledger round-trip (#70, #64's ledger finding)

- [x] Before building: the backlog's members re-check for batch 3, as /planning-init step 4 gives it
- [x] Failing tests first in `tests/test_aoi.R`: read then write leaves the manifest's bytes unchanged, on values `as.numeric()` is known to move (`141.29505710937119`); the same for a ledger
- [x] `aoi_dbl()` in `scripts/aoi.R` (arrow's exact parse), used by `aoi_georef_manifest_read()` and for the ledger's numeric columns in `aoi_georef_inputs()`
- [x] `aoi_georef_manifest_merge()` keeps a reused row's recorded `footprint_bearing`, so a bearing that moved by less than the key's 6 places does not rewrite the row; test
- [x] Correct the comments that explain the old float round trip (`scripts/airphoto_receipt.py`, `CLAUDE.md`). The `MANIFEST_READ` digest stays as it is

## Phase 2: One georef path for 02 and the harness (#57, #68, #59)

- [x] Move 02's unvouch → write → run → merge → write sequence into one function in `scripts/aoi.R`, `aoi_georef_write()`; 02 calls it, and the existing call-order tests follow it
- [x] `test_pipeline.R` calls `aoi_georef_inputs()`, `aoi_georef_jobs()` and `aoi_georef_write()` serially on its sample, after `aoi_georef_orphans_refuse()`, and runs `aoi_fetch_drop_broken()` on its downloads; test that it makes no `fly_georef()` call of its own
- [x] Sweep leftover `.*.partial.*.tif` files (and their `.aux.xml`) from the georef tree at 02's start, after the orphan-worker refusal; test that whole GeoTIFFs survive
- [x] fly floor 0.24.3 in `aoi_require_fly()`, with an injectable version; test the refusing branch
- [x] `aoi_georef_jobs()` refuses frames whose ledger rotation is not the window's; test
- [x] A test pinning `aoi_georef_job()`'s `fly_georef()` call, whose failure names the remedy (run the reuse check, or delete the GeoTIFFs)
- [x] Rewrite the unvouch comments with the reason that still holds; keep 01's JPEG marker check

## Phase 3: Window agreement and ±2 padding (#64)

- [x] Move 01's neighbour selection into `aoi_roll_neighbours(window, roll_rows, reach = 2)` in `scripts/aoi.R`. Test with a turn at a window's edge: the bearing equals the whole roll's at reach 2 and differs at reach 1
- [x] `scripts/window_agree-check.py`: 03's own `load_windows()` and `run_constants()`, then `footprint_digest` and `footprint_bearing` over every frame two windows share, naming each disagreement; `--snapshot DIR` also compares every row's digest with an earlier copy of the windows. Exits 1 on any difference
- [x] Tests in a new `tests/test_window_agree.py`: agreement passes; a digest, bearing, provenance or snapshot difference fails and names the frame; a padded neighbour is not compared
- [x] 02 and `test_pipeline.R` run it before any work, through one helper; test the call order
- [x] It also reports how many GeoTIFFs' manifest footprints are not their window's: 18,399 published frames sit in one window only, which the shared comparison cannot see (plan review)

## Phase 4: Docs and code-check (#59, #68)

- [x] `scripts/README.md`'s per-AOI examples and `run_pipeline.sh`'s "no fly version is named" say what the check and the floor changed (plan review)
- [x] `georef_reuse-check.R` header and inline comment, and `scripts/README.md`: a pass records one pair per fly that wrote a frame it judged unchanged
- [x] `scripts/README.md`: new row for the agreement check, updated `test_pipeline.R` row, ±2
- [x] `CLAUDE.md`: fly floor, the check inside 02, ±2, partial files, what the reuse key covers
- [x] `research/build_checks.md` (each reuse-key gap: closed or recorded, and why), `research/parallel_build.md` (why rows are still dropped), `research/rotation_placement.md` (±2 and its measurement)
- [x] `NEWS.md` under `## Unreleased`
- [x] `/code-check branch`, before Phase 5, so the proof runs on the reviewed code; a later `scripts/` change repeats the Phase 5 steps it affects (plan review)

## Phase 5: fly 0.24.3, the reuse check and a dry run

- [x] (done in Phase 2, which the floor needs) Install fly 0.24.3 (`pak::pak("NewGraphEnvironment/fly@v0.24.3")`), after checking that no running R job on this Mac uses fly
- [x] On committed code, in the live tree: `georef_reuse-check.R --n=30000`, every selected frame, so pairs for both writers (fly 0.19.0 and 0.24.2) are recorded. This writes `reuse_checked.csv`, which the next build reads
- [x] Capture that run's warnings and say what the "50 or more warnings" are (#59)
- [x] Dry run of 01 → 02 → 03 → 05 for all five AOIs in a scratch worktree on an APFS clone of `data/`'s contents (`cp -cRp`; mtimes matter to 01's cache check), taken after the live reuse check passes. Expected: 02 writes 0 GeoTIFFs (it retries the two `georef_failed` frames) and leaves the manifest byte-identical, 03 writes 0 COGs, item JSONs and receipts are unchanged, and the snapshot check shows 0 moved frames. Never 04
- [x] In the clone, delete a set of GeoTIFFs, kill 02 and its workers (SIGKILL) mid-warp: no manifest row is left for them. Re-run it: partials swept, the frames regenerated with the live tree's pixels
- [x] Record results in `research/build_checks.md`; remove the clone and the worktree

If a frame does move, or the reuse check fails, I report it before the PR rather than adjusting the expectation. The last builds took about 44 min for 01, 32 for 02, 23 for 03 and 8 for 05, and the last full reuse check took 27 min for 9,828 frames, so this phase is about three hours of machine time.

## Files

`scripts/aoi.R`, `scripts/01_fetch.R`, `scripts/02_georef.R`, `scripts/test_pipeline.R`, `scripts/georef_reuse-check.R`, `scripts/airphoto_receipt.py` (comment), new `scripts/window_agree-check.py`, `tests/test_aoi.R`, new `tests/test_window_agree.py`, and the docs in Phase 4. `01_fetch.R`, `airphoto_receipt.py` and `rotation_placement.md` are beyond the issue's Touches list: the first and last for the padding, the second for a stale comment.

## Validation

- [x] Tests pass
- [x] `/code-check` clean (once over the branch with `/code-check branch`)
- [x] PWF checkboxes match landed work
- [ ] `/planning-archive` on completion

- `Rscript tests/test_aoi.R` and `uv run pytest tests/ -q` pass
- Each new guard is shown to fail against the code it replaces
- `georef_parallel-check.R` still gives identical output, serial and parallel
- `test_pipeline.R`'s georef section is run in the clone, from a copy cut off before its COG section, so it cannot reach the upload
- Phase 5's reuse check and dry run
- `/code-check branch` before the PR
