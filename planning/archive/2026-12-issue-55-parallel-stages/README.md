## Outcome

02 (georeferencing) and 03 (COG writing) now run in parallel. 02 runs one job per year on PSOCK workers. 03 runs a `ProcessPoolExecutor` that writes through `scripts/cog_worker.py`. Both take `--workers`, and `1` runs serially in process.

The plan split each year across workers. Measurement reversed that. `fly_footprint()` with a DEM costs 25-65 s per call, almost all of it in two `terra::extract()` calls per frame (filed as fly#113), against ~0.15 s per warp. A split re-pays that footprint, so jobs became one per year, and the parent's per-year footprint check also moved onto the cluster.

The plan review (`review-plan.md`) found a parity sample that never split a year, and windows on the local tree from an older fly. The check scripts sample whole rolls and skip the run guards.

Eight code-check rounds hardened the failure paths. Three things now hold:
- A GeoTIFF fly writes in place and a run cuts short reads as all zeros. Such a file is vouched for by nothing: `aoi_georef_manifest_unvouch()` saves the manifest without rows for the paths an AOI will write, before its first warp.
- A stale file that survives its delete is refused.
- A run refuses to start while a killed run's workers are still writing (`workers.pid`).

The ending was an enumeration of every output trusted on evidence other than its bytes, and of every claim in the docs (`review-verdict.md`).

## Measurement

Taken on the 10-core, 64 GB build machine, which other sessions' jobs were also using (load average ~14). Absolute times are noisy; comparisons on one seed are the evidence.

- **What a footprint costs.** `fly_footprint()` took 24.7 s for a 19-frame window and 64.5 s for a 462-frame one. 94% of a profiled call is `terra::extract()`, at about 210,000 cells per frame at 1:60,000. A warp costs 0.15-0.43 s per frame.
- **02, seed 55** (33 whole rolls, 530 frames, 27 years, 8 workers):
  - First design (chunked years, footprints serial in the parent): 379 s serial against 253.5 s parallel, 1.5x.
  - Shipped design (per-year jobs, footprints on the cluster): 581.3 s against 141.9 s, 4.1x. Both runs of the serial path did identical work, so their gap is machine load. Against the first run's serial time it is 2.7x.
  - 530/530 GeoTIFFs, results and manifest rows identical. Worker peak RSS 725 MB.
- **03, seed 55** (500 frames, 8 workers): 195.6 s against 46.8 s, 4.18x. 500/500 COGs byte-identical. Worker peak RSS 393 MB.
- **What the numbers set:**
  - Per-worker memory budgets of 1 GiB for R and 512 MiB for Python. The default stays at cores less two on this machine.
  - No year splitting.
- **What they do not say:** a full-collection time. The sample's ratio is not a forecast of the 88 and 55 min serial baseline, so it is owed below.

## Evidence

`data/logs/parallel/20261204T14*` and `data/logs/parallel/20261204T150123Z-georef` on the build machine (gitignored): `-cog/` and `-georef/` directories, each with `summary.csv` and `timing.csv`. The profile and the per-year footprint timings came from scratch scripts and are recorded in `findings.md`.

## Owed

- Once #53's rebuild runs, comment its 02 and 03 full-collection wall times on #55, beside the 88 and 55 min serial baseline.

Closed by: the pull request for branch 55-run-02-georef-and-03-cog-writing-in-para
