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

## Errors Encountered

| Error | Resolution |
|-------|------------|
