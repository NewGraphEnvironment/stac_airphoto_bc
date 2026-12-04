# Findings — Run 02 georef and 03 COG writing in parallel (#55)

## Issue context

## Problem

The two longest stages of a build run on one core.

- **`02_georef.R`** calls `fly::fly_georef()` once per year (`purrr::map_dfr(years, ...)`), and `fly_georef()` warps its frames one after another.
- **`03_cog.py`** writes COGs in a plain `for src in sources:` loop.

In the #36 cold rebuild of 10,100 frames, 02 took 88 min and 03 took 55 min, on a 10-core machine. The MORR AOI (#54) adds about 11,000 frames.

## Proposed

- **02:** split each year's frames across PSOCK workers (not forks: `mclapply()` aborts on GDAL's curl handles on macOS and exits 0). Hand each worker the year's whole footprinted window, so `fly_georef()` derives the same bearings it does today, and merge the per-worker manifest rows in the parent.
- **03:** a `ProcessPoolExecutor` over sources. Each write is already independent and deterministic (`--check-determinism`).
- **Memory:** each GDAL process reserves its own block cache, so cap the worker count by memory as well as by cores, and make it an option.

## Decisions (2026-12-04, owner)

- **Order: this issue first, then #53, then #54.** Its own PR, checked against serial output before either build uses it.
- **The parallelism lives in this repo's scripts, not in fly.** A `workers` option on `fly::fly_georef()` would help other callers too, but it is not needed here and is not filed.

## Acceptance

- [ ] On a fixed sample of frames, a parallel run and a serial run produce byte-identical GeoTIFFs, COGs and manifest rows.
- [ ] Wall time is measured for both on the same sample, on the build machine.
- [ ] A worker error fails the run and names the frame. It must not read as success.
- [ ] Order: before #53's rebuild and #54's MORR build, which both run 02 and 03.

## Measurements, 2026-12-04, on the build machine (10 cores, 64 GB)

The machine is shared. Load average was about 14 during the second georef run, with another session's R job and system daemons busy, so absolute times are noisy. Comparisons on one seed are the evidence.

### Where 02's time goes

`fly_footprint()` with the DEM is mostly `fly_dem_sample()`. Profiling a 19-frame window: 18.6 s total, of which 17.6 s (94%) was `terra::extract()`. That is two extracts per frame, each over about 210,000 cells at 1:60,000 and each about 0.25 s. Filed as fly#113.

| year (neexdzii_kwa) | frames | window frames | `fly_footprint()` | warp |
|---|---|---|---|---|
| 1984 | 12 | 19 | 24.7 s | 0.43 s/frame |
| 1993 | 224 | 462 | 64.5 s | 0.15 s/frame |

Serially, 02 footprints each year twice: the parent's drift check, then inside `fly_georef()`. A footprint costs more than all of its year's warps put together. That changed the design: splitting a year makes every chunk pay the footprint again, so jobs became one per year, and the parent's footprints moved onto the cluster.

### 02 parity and timing (seed 55: 33 whole rolls, 524 sampled frames, 530 with shared ones, 27 years, 8 workers)

| layout | serial build + run | parallel build + run | speed-up | identical |
|---|---|---|---|---|
| chunked years, parent footprints serial (first design) | 150 + 229 = 379 s | 150 + 103.5 = 253.5 s | 1.5x overall (2.22x on the run alone) | 530 / 530 |
| per-year jobs, footprints on the cluster (shipped) | 247.6 + 333.7 = 581.3 s | 63.5 + 78.3 = 141.9 s (+3.4 s starting workers) | 4.1x | 530 / 530, the same file sets, manifest rows and result order |

The two serial runs differ by 53% on identical work. That is machine load, not code: the serial path is the same in both. Against the first run's serial time, the shipped layout is 2.7x. Worker peak RSS was 725 MB.

### 03 parity and timing (seed 55, 500 frames, 8 workers)

500 / 500 COGs byte-identical. Serial 195.6 s (0.39 s/frame), parallel 46.8 s: 4.18x. Worker peak RSS 393 MB.

### What the numbers set

- `aoi_georef_worker_budget()` is 1 GiB and `WORKER_BUDGET_BYTES` is 512 MiB. On 64 GB the default stays at cores less two (8). On a smaller machine, memory caps it.
- No minimum chunk size: years are not split.

Evidence: `data/logs/parallel/20261204T14*` (gitignored, on the build machine): `-cog/` and `-georef/`, each with `summary.csv` and `timing.csv`.

## Errors Encountered

| Error | Resolution |
|-------|------------|
| `clusterApplyLB(cl, jobs, f, fun = fun)` ran nothing: `fun =` matched clusterApplyLB's own formal | Renamed the capture argument `job_fun` |
| `ProcessPoolExecutor` cannot pickle a function from 03_cog.py loaded under a test's name | `scripts/cog_worker.py`, an importable shim that loads 03 by path in each worker |
| Phase 2 committed with `test_aoi.R` red (`no unguarded fly caller`), output read after the commit | `aoi_require_fly()` in the check script, fixed in the next commit; read the suite's last line before committing |
