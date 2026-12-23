# How 02 and 03 run in parallel

**Verified:** as of the dates in the text; moved from `CLAUDE.md` on 2026-12-21 · **Issues:** #55, #67, #68 ·
**Produced by:** `scripts/02_georef.R`, `scripts/03_cog.py`, `scripts/cog_worker.py`; the speed-ups by the parity checks, 2026-12-04

How the georeferencing and COG stages divide their work, handle a failed worker, and keep a cut-short run from vouching for a file it did not record, with the measured speed-up. `CLAUDE.md` keeps the defaults, the refusal and the parity-check commands (Pipeline).

## How 02 and 03 run in parallel

**02 and 03 run in parallel** (#55). Default workers: cores less two, and no more
than half the RAM at a per-worker budget set from measured peaks (`aoi_georef_worker_budget()`,
`WORKER_BUDGET_BYTES`). `1` runs serially in process.
- **02** runs one job per year on PSOCK workers, never forks, and never splits a year.
  `fly_georef()` footprints its whole window before warping, and a footprint is mostly
  DEM sampling (fly#113): 25-65 s against ~0.15 s per warp, so a split re-pays it.
  Within an AOI, every year's footprints (the drift and digest check) run on the
  workers before any of its frames is warped. Each worker sets `GDAL_CACHEMAX=128` before loading sf, and must load the
  parent's fly.
- **Failures.** Workers return their messages and warnings to the parent. A job that
  errors, a result missing a frame, or a dead worker aborts the run by name. Worker PIDs
  are killed when the cluster stops, and on a worker death before the error unwinds. A
  frame fly cannot warp is still `georef_failed`, as when serial.
- **Nothing being written is vouched for.** Since fly 0.24.3 each GeoTIFF is warped to a
  hidden temporary file and renamed into place whole, where before a run cut short left a
  file that read as all zeros. Rows are still dropped, for what the rename does not cover: a
  run that ends between the rename and the manifest write leaves a whole new file, and an
  old row for that path would vouch for it under the fly and commit that wrote the file
  before it (#68). So before an AOI's first warp, 02 saves
  the manifest without rows for every path that AOI is about to write
  (`aoi_georef_manifest_unvouch()`). Rows come back only for frames fly reports
  written, so after an error, a worker's death or Ctrl-C the next run regenerates such
  a file and 03 refuses it. A master killed outright never stops its workers, so 02
  records their PIDs in `data/raw/georef/workers.pid` and refuses to start while any
  is still running (`aoi_georef_orphans_refuse()`).
- **Unfinished warps are swept.** A process ended by a signal leaves its
  `.<name>.partial.<random>.tif` behind, and 03's `**/*.tif` matches hidden files, so 03
  would write every COG and then fail. 02 deletes them before it starts
  (`aoi_georef_partials_sweep()`).
- **03** writes from a `ProcessPoolExecutor`, each worker writing its own files, through
  `scripts/cog_worker.py` (03 cannot be imported by name). At most 2 × workers frames are
  in flight, so a dead worker's message names the frames it might have been writing.

## Measured speed-up

Measured 2026-12-04 on the 10-core build machine, under load: 02 4.1x (530/530
identical), 03 4.18x (500/500), by the parity checks (`georef_parallel-check.R`,
`cog_parallel-check.py`), whose output is under `data/logs/parallel/<stamp>-{georef,cog}/`.
