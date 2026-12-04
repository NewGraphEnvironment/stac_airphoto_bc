# Task: Run 02 georef and 03 COG writing in parallel (#55)

The two longest stages of a build run on one core.

- **`02_georef.R`** calls `fly::fly_georef()` once per year (`purrr::map_dfr(years, ...)`), and `fly_georef()` warps its frames one after another.
- **`03_cog.py`** writes COGs in a plain `for src in sources:` loop.

In the #36 cold rebuild of 10,100 frames, 02 took 88 min and 03 took 55 min, on a 10-core machine. The MORR AOI (#54) adds about 11,000 frames.

## Context

The two longest build stages each run on one core. In #36's cold rebuild (on the build machine: 10 cores, 64 GB), 02 took 88 min and 03 took 55 min for 10,100 frames. The MORR AOI (#54) adds about 11,000 frames, and #53's rebuild runs both stages again. The owner decided (2026-12-04, in the issue body) that this issue goes first, in its own PR, checked against serial output, and that the parallelism belongs in this repo's scripts, not in fly.

What exploration found:

- `fly::fly_georef()` (0.24.1 installed) runs `fly_footprint(photos_sf, dem)` over the whole window it is handed, then loops over `fetch_result` one frame at a time. Each frame's per-frame error is caught as `success = FALSE` with a `message()`. So a worker handed **the year's whole roll window `ph` and a chunk of `fr`** derives the same footprints and bearings as today. With `workers = 1` there is one chunk per year, which is exactly today's call.
- `02_georef.R` interleaves each year's checks (bearing drift, footprint digest, stale unlink) with that year's warp. The manifest is updated via `<<-` inside `map_dfr`.
- The DEM is a `SpatRaster` from `aoi_dem(id)`, a local `data/dem/<id>.tif`. A SpatRaster cannot cross a PSOCK boundary, so each worker gets the path.
- PSOCK workers send their warnings and messages nowhere (`outfile = "/dev/null"`). fly's `no_bearing` and film-refusal warnings and its `Failed to georef X` messages would be lost.
- `03_cog.py`'s loop body (`shift_of`, `write_cog`, compare, atomic `.tif.tmp` replace) is independent per frame. `write_cog()` raises `SystemExit` naming the source, and `concurrent.futures` returns any `BaseException` to the parent. `cog_rewrite-check.py` already runs `write_cog()` on a `multiprocessing.Pool` (default `cpu_count() - 2`) and must keep calling `write_cog()` unchanged.
- The local tree on the build machine is complete (10,100 GeoTIFFs and COGs). But it was georeferenced by fly `0eeb977` and the installed fly is `90e37e4d4c63`, so the on-disk GeoTIFFs are not a byte reference. The reference is a serial run (`workers = 1`) of the same code.
- Any change under `scripts/` moves `pipeline_sha`, so 03 refuses the existing tree until 01 and 02 are re-run. That is expected: #53's rebuild does that. It is also why parity is checked by dedicated scripts that bypass the run guards, as `cog_rewrite-check.py` does.
- Conventions applied: use PSOCK, never forks (`mclapply` aborts on GDAL curl handles). Cap the GDAL cache in every worker (fly#58's 3,276 MB per-process reservation). Stop the cluster with `tryCatch(finally =)`, because `on.exit` at a script's top level never fires. Return each worker's error text and check `is.data.frame()` on every result.

## Decided at the gate

- **Owner, 2026-12-04 (issue body):** this issue goes first, then #53, then #54. It ships in its own PR. The parallelism lives in this repo's scripts, and no `workers` option is filed on fly.
- **Mechanism, decided in the plan:**
  - **02 job unit — revised by measurement in Phase 3.** As planned, a year was split into chunks, each handed its year's whole roll window. Phase 3 measured that one `fly_footprint()` call costs 25 s for a 19-frame window and 65 s for a 462-frame one, almost all of it DEM sampling (fly#113). A warp costs about 0.15 s per frame. So every chunk re-pays a footprint larger than the warps it shares out, and the first 500-frame run gave only 2.22x on 8 workers. Revised: **one job per year, never split**, and **every year's footprints (the parent's drift and digest check) also run on the cluster**, all of them before any warp. `aoi_georef_chunks()` and the minimum chunk size are gone. Review B1 (a split year) is moot.
  - **Every per-year check runs before any warp.** That covers bearing drift, footprint digest (footprints computed on the workers), and stale unlink. Today a refusal in a later year arrives after earlier years have been written. Afterwards it arrives before anything is written. The checks themselves are unchanged.
  - **Workers relay their conditions.** Each worker captures warnings and messages with `withCallingHandlers` and returns them, and the parent re-emits them in job order. An R error in a job fails the run and names that job's frames. A result missing any of the job's frames also fails the run and names the missing frames. A worker that dies outright (a segfault or OOM kill) fails the run. `clusterApplyLB` discards every result when a node dies, so it names the run's frames (the first 10) rather than the job (review G1). Worker PIDs are recorded and killed when the cluster stops, so no worker keeps writing after a failed run (review G2). On any failure the manifest is not written, as today, so the next run regenerates rather than trusts. *(Code-check round 4: that was not enough, since an old row could still vouch for a path a cut-short run had written in place. Before any warp, 02 now saves the manifest without rows for the paths it is about to write.)*
  - **`--workers N` on both stages; `1` means serial, in process.** For 02 it is `--workers=N`, stripped before `aoi_ids()`. For 03 it is `--workers N`. Each stage's default is `min(cores - 2, floor(0.5 × RAM / per-worker budget))`, at least 1. Each R worker sets `GDAL_CACHEMAX=128` before loading sf (reaching sf's GDAL, which does the warping) and `terra::gdalCache(128)`, and is checked to load the parent's fly. Python workers get no cap: they handle single thumbnails. The per-worker budget is a constant set from Phase 3's RSS measurement. `run_pipeline.sh` keeps the defaults.
  - **03 workers write their own files.** Each worker returns `written` or `unchanged`, not COG bytes. `--check-determinism` stays serial, on the first frame.
  - **Parity is checked by two scripts that write only to temp dirs.** They take a fixed, seeded sample, run serial and parallel, compare, and time both (Phase 3). This follows `cog_rewrite-check.py`'s shape, because the stages themselves refuse the existing tree once `pipeline_sha` moves.
- `scripts/test_pipeline.R` keeps its own serial `map_dfr` loop. It is a separate harness and out of scope.

## Phase 1: 03 COG writing in parallel
- [x] Tests first, in `tests/test_cog.py`, on the existing fixtures:
  - `convert_all()` with `workers=2` and `workers=1` writes byte-identical COGs and the same written/unchanged counts.
  - A non-alpha GeoTIFF in the set fails the run with a message naming its path, and other frames' results are not reported as success.
  - A second run reports every frame `unchanged`.
- [x] `scripts/03_cog.py`:
  - Factor the loop body into `convert(src, dst, meta) -> "written" | "unchanged"` and add `convert_all(jobs, workers)`, using a `ProcessPoolExecutor` with `submit`/`as_completed`.
  - On any exception, cancel the pending futures and raise `SystemExit` naming the source. `BrokenProcessPool` names the sources in flight.
  - Add `--workers` (default as decided). `1` runs the in-process loop.
  - Keep the unmatched and orphan guards and the summary line as they are. Leave `write_cog()`'s signature alone, since `cog_rewrite-check.py` calls it.
- [x] `scripts/cog_parallel-check.py [--n 500] [--workers N] [--seed]`:
  - Draw a seeded sample of local GeoTIFFs, stratified by year and band shape.
  - Run `convert_all()` serial and parallel into two temp `STAC` roots, sha256-compare every COG, and time both.
  - Write `summary.csv` to `data/logs/parallel/<stamp>/`. Exit 1 unless every COG is identical.
  - Bypass `run_constants()` the way `cog_rewrite-check.py` does.

*Review (Phase 2, see `review-plan.md`): `scripts/cog_worker.py` is the shim spawned workers reach `convert()` through. In flight is bounded at 2 × workers so a dead worker's message names the frames in flight (G3). Worker failures cross as strings (G4). `--workers` must be at least 1 (G11).*

## Phase 2: 02 georef in parallel
- [x] Tests first, in `tests/test_aoi.R`:
  - Chunking: the chunks partition the year's frames, each carries the year's whole window, and `workers = 1` gives one chunk per year. *(Removed in Phase 3 with chunking; replaced by a `combine = FALSE` order test.)*
  - A job function that `stop()`s fails `aoi_georef_run()` with a message naming that job's frames.
  - A result missing a frame fails and names it.
  - A worker's warning and message reach the parent.
  - Drive each test with the real PSOCK path (2 workers) and with the serial path.
- [x] `scripts/aoi.R`:
  - `aoi_georef_jobs()` is pure. It takes selected, window, fetch_result, ledger and the DEM path, runs the drift and digest checks, and returns jobs plus their `want` manifest rows.
  - `aoi_georef_run(jobs, workers, fun = aoi_georef_job)` holds the cluster lifecycle, the GDAL cache cap, condition relay, result checks, and job-order reassembly.
  - `aoi_georef_workers()` gives the default.
- [x] `scripts/02_georef.R`:
  - Parse `--workers=N`, then call `aoi_ids()` on what remains.
  - For each AOI: build jobs for all years, then the stale check and unlink for all years, then one `aoi_georef_run()`, then merge `want` rows for successful frames into the manifest and write it once.
  - The georef log, ledger fold and report stay unchanged.
  - Start one cluster for the run and stop it in `finally`.
- [x] Review fixes: `aoi_georef_manifest_merge()` and its tests (G6); refuse duplicate dests (G7); record and kill worker PIDs (G2); check that workers load the parent's fly (G11); the three 03 fixes (G3, G4, G11).
- [x] `scripts/georef_parallel-check.R [--n=500] [--workers=N] [--seed=]`:
  - Draw a seeded sample of **whole rolls** across AOIs, eras and media, until at least `n` frames (review B1). The serial reference uses `workers = 1` chunking, which is today's one call per year. Refuse unless at least one year was split. *(Phase 3: there is no split; serial is the per-year build and run in process, parallel is both on the cluster.)*
  - Skip the fly-match and bearing/digest checks (`require_fly = FALSE`, `check = FALSE`). This tree's windows were sized by an older fly (review B2), and parity compares serial with parallel under one fly.
  - Build jobs with the stage's own `aoi_georef_jobs()`, with `dest_dir` redirected to `tempdir()` (no unlink or manifest write on the real tree).
  - Run serial and parallel. Compare GeoTIFF md5 and manifest rows (dest made relative), and time both.
  - Sample each worker's RSS via `ps` on the PIDs registered with `clusterCall(cl, Sys.getpid)`.
  - Write `summary.csv` to `data/logs/parallel/<stamp>/`. Exit 1 unless everything is identical.

## Phase 3: Measure on the build machine
- [x] Run both check scripts at the default sample (500) and default workers. Record:
  - byte-identical GeoTIFFs, COGs and manifest rows (yes or no, with counts)
  - serial and parallel wall time, and the speed-up
  - per-worker peak RSS
  - the footprint share of a job's time
- [x] Set the per-worker memory budget constant from those numbers. Revise 02 to per-year jobs with footprints on the cluster (above), file the footprint cost on fly, then re-run both checks to confirm.
- [x] Record the numbers, their units, and what they changed in `findings.md`.

## Phase 4: Docs
- [x] `CLAUDE.md`:
  - Add `--workers` to the Pipeline table rows for 02 and 03.
  - Add a short "Parallel stages" note: PSOCK, the GDAL cap, failure semantics, and the two parity checks with their commands.
- [x] Update the headers of 02 and 03 (usage lines).
- [x] `NEWS.md` `## Unreleased`: both stages run in parallel, `--workers`, and the measured speed-up.

## Owed at the end (reported, done after merge)

- [ ] Once #53's rebuild runs, comment its 02 and 03 full-collection wall times on #55, beside the 88 and 55 min serial baseline.

## Validation

- [x] Tests pass: `uv run pytest`, `Rscript tests/test_aoi.R`
- [x] `/code-check` clean (once over the branch with `/code-check branch`)
- [x] PWF checkboxes match landed work
- [ ] `/planning-archive` on completion

How each acceptance item is proved:

| acceptance item | how it is proved |
|---|---|
| byte-identical GeoTIFFs, COGs, manifest rows | `georef_parallel-check.R` and `cog_parallel-check.py` exit 0 on a seeded 500-frame sample on the build machine |
| wall time for both | the same runs record serial and parallel times, reported in findings and the PR |
| a worker error fails and names the frame (an error in a job or a worker process; a frame fly cannot warp stays `georef_failed`, as serially) | the tests in Phases 1 and 2, each also seen failing against a version with the relay removed (restore-the-bug) |
| order before #53 and #54 | this PR merges before either build starts |

