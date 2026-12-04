# Code-check round 6 (enumeration): #55, HEAD 10e7bbe vs origin/main cc3f9f2

## Checklist read

- `code-check-python.md`: in full.
- `code-check-r.md`, by heading (13 read): "`on.exit()` at a script's top level never fires";
  "`tryCatch()` nests its handlers, so a `stop()` in one is caught by a later one";
  "`system2(stdout = TRUE)` warns on a non-zero exit instead of raising, ...";
  "`clusterApply()` returns `NULL` for no tasks, not an empty list"; "Forked
  `parallel::mclapply()` workers segfault in `glm.fit` ..."; "Rscript reads a script as it
  runs, ..."; "Read-back shape must match write-back shape"; "`$` on a list partial-matches,
  ..."; "`ifelse()` with an all-NA test returns a logical vector, ..."; "`paste()` with a
  zero-length argument returns length ONE, not zero"; "`tempfile()` lives in the session
  tempdir, ..."; "`sort()` and `order()` collate by `LC_COLLATE`, ..."; "`match()` treats NA as
  a matchable VALUE, ...". The other headings name no tool or shape this diff uses: not read.
- `code-check-shell.md`, by heading (3 read): "Quoting"; "A `pgrep -f` waiter matches a
  waiter's command line, so it never exits"; "`timeout` is GNU coreutils — a portable
  deadline". Others not read.
- `code-check-spatial.md`, by heading (4 read): "`parallel::mclapply()` over a remote raster
  aborts every fork on macOS, and the wrapper exits 0"; "GDAL reserves 3,276 MB per process
  before reading a cell, and PSOCK workers outlive their master"; "gdalwarp writes INTO an
  existing destination and keeps its grid"; "Check an alpha-masked raster by its mask flags,
  not its colorinterp". Others not read.
- `code-check.md`: the opening prose of all 14 H3s under `## Mechanisms` (evidence tables
  skimmed only). No heading under "Rules that stand alone" or "Security" was needed.

Index, diff and changed files read from file.

## Probes run

- PSOCK orphan (scratchpad only): a 1-worker cluster given a job that sleeps 6 s and then
  writes a file; the master was `kill -9`ed at 3 s. The worker stayed alive, wrote the file
  after the master was gone, and exited only when its job ended. So a 02 master that dies
  without its `finally` (SIGKILL, an OOM kill) leaves each worker finishing its current job,
  which in 02 is a whole year of warps.
- `fly::fly_georef` (installed build, deparsed): the per-frame loop sets `success = TRUE`
  and skips the warp whenever `!overwrite && file.exists(out_file)`, checked when the loop
  reaches that frame, not at the start of the call.
- Local parity logs `data/logs/parallel/20261204T14*`, `…T150123Z-georef` (gitignored):
  read for the numbers the docs quote.
- `gh issue view` for fly#54, #58, #113: titles read; #54 and #58 are the issues the
  checklist's own evidence cites for the fork and GDAL-cache facts.

## Table 1: outputs a later step trusts on evidence other than their bytes

| output | writer | reader | evidence trusted | write cut short (error / kill / interrupt / failed delete): can it be trusted? |
|---|---|---|---|---|
| GeoTIFF `data/raw/georef/thumbs/{year}/*.tif` | `fly_georef()` via `aoi_georef_job()`, on a PSOCK worker or in process | next 02 (`fly_georef(overwrite = FALSE)`, `aoi_georef_manifest_unvouch()`); 03 (`vouched()`) | fly: the path exists. 02 and 03: a manifest row matching the inputs | **Job error**: `clusterApplyLB()` returns only once every job has, since errors come back as values, so nothing is in flight at the `stop()`. The frame gets no row. PASS. **Worker death**: `aoi_georef_kill()` SIGTERMs, waits up to 30 s, then SIGKILLs before the `stop()`. Paths were unvouched before the warp. PASS. **Parent error after the unvouch write**: no rows merged. PASS. **Interrupt**: SIGTERM in `finally`, file has no row (accepted tradeoff). PASS. **Failed stale delete**: R5's `stop()`, tested with a directory. PASS. **Master SIGKILL or OOM kill, no `finally`**: workers finish their year (probe above). A re-run that starts while they are still running unvouches only the paths absent *at its start*. A path an orphan creates after that point is then taken by the new run's fly as a success by existence, and its row is merged. **FAIL**: finding 1 |
| `data/raw/georef/manifest.csv` | `aoi_georef_manifest_write()`: tmp, then `file.rename()`, now twice per AOI | 02 (every AOI, next run), 03 | is itself the evidence | rename is atomic, so the old or the new file survives. A leftover `manifest.csv.tmp` is overwritten by the next write and read by nothing. PASS |
| ledger `data/select/<id>.csv`, report | `aoi_ledger_write()`, in-place `write_csv` (not changed by this diff, and still after the manifest write) | 03 (`selected_ids()`), 05, report | a frame's `rejected_reason` | A kill between the merged manifest write and the ledger write leaves the ledger at its old outcome. A frame now vouched but still `georef_failed` is refused by 03, and a frame now failed has no row. Fails safe. The in-place write predates the diff. PASS for the diff |
| COG `data/stac/thumbs/{year}/*.tif` | `convert()` via `cog_worker.convert` on the pool, or in process: `.tif.tmp`, then `replace` | 05 (checksum from bytes; `processing:datetime` from mtime), 04 `aws s3 sync` (size and mtime) | mtime and size | `replace` is atomic. On a frame failure, `shutdown(wait=True, cancel_futures=True)` lets running writes finish whole. A dead worker loses at most a `.tif.tmp` (excluded from the sync, accepted). An unchanged frame keeps its mtime in both modes (test). PASS |
| `*.tif.tmp` | as above | nothing (excluded from the sync) | n/a | accepted tradeoff |
| `georef_log`, `data/logs/parallel/*` | 02, the two checks | nothing | n/a | accepted tradeoff |
| `rss.txt` in the check's temp root | the `ps` loop | `rss_peak()` in the same run, after the stop file and 3 s | its numbers | A short read moves only a timing figure, and the temp root is removed `on.exit`. PASS |
| the parity checks' temp output trees | `convert_all()` / `aoi_georef_run()` with temp `dest_root` | the same check | bytes (sha256 / md5) | read by bytes only. PASS |

Not in scope, not measured: a tree built before #55 could already hold a GeoTIFF cut short
under the old serial code while a matching row survived. That needs a GeoTIFF deleted by
hand while its row stayed. This diff does not revisit existing files ("Written data
outlives the fix").

## Table 2: claims the diff wrote or changed

| where | claim | verdict |
|---|---|---|
| CLAUDE.md pipeline table | 02 "one year per PSOCK worker (`--workers=N`)"; 03 "on a process pool (`--workers N`)" | PASS: one job per year (`aoi_georef_jobs()`), `ProcessPoolExecutor` |
| CLAUDE.md:92 | default "cores less two, and no more than half the RAM at a per-worker budget set from measured peaks" | PASS: `aoi_georef_workers()`, `default_workers()`. Budgets 1 GiB and 512 MiB over logged peaks of 725 and 393 MB |
| CLAUDE.md:94 | "`1` runs serially in process" | PASS: `cl <- NULL` → `lapply`; `workers <= 1` → loop |
| CLAUDE.md:95 | 02 "never forks, and never splits a year" | PASS: `makeCluster()` default PSOCK; one spec per year |
| CLAUDE.md:96-97 | footprint "25-65 s against ~0.15 s per warp" | PASS as an order of magnitude (findings: 24.7 s and 64.5 s; warps 0.15 s/frame for the 462-frame year, 0.43 s for the 19-frame one) |
| CLAUDE.md:98-99 | "Within an AOI, every year's footprints … run on the workers before any of its frames is warped" | PASS (footprints in `aoi_georef_jobs()`, before the unvouch and the run) |
| CLAUDE.md:99-100 | "sets `GDAL_CACHEMAX=128` before loading sf, and must load the parent's fly" | PASS: `Sys.setenv` before `library(sf)`; `aoi_fly_id()` refusal (tested) |
| CLAUDE.md:101-104 | messages and warnings returned; error / missing frame / dead worker abort by name; PIDs killed on stop and on a death; `georef_failed` as when serial | PASS (tests in `tests/test_aoi.R`; a dead worker names the run's first 10 frames, accepted) |
| CLAUDE.md:106-108 | "Before the first warp, 02 saves the manifest without rows for every path it is about to write" | **FAIL**: finding 2. Holds per AOI, not across a run |
| CLAUDE.md:108 | "Rows come back only for frames written" | **FAIL**: finding 1. A row comes back for any path that exists when fly reaches it, written this run or not |
| CLAUDE.md:108-110 | "however a run ends (an error, a kill, Ctrl-C), the next run regenerates such a file and 03 refuses it" | **FAIL**: finding 1 (a killed master's orphans racing a re-run) |
| CLAUDE.md:111-113 | 03 pool via `cog_worker.py`; "At most 2 × workers frames are in flight" | PASS: `refill()` bound |
| CLAUDE.md:115-118 | checks run serial and parallel in temp dirs, exit 1 unless byte-identical; skip the run guards | PASS (georef also requires results, manifest rows and order to match) |
| CLAUDE.md:123-124 | output dir; "02 4.1x (530/530 identical), 03 4.18x (500/500)" | PASS against `…T150123Z-georef` (speedup 4.1, 530 succeeded, files/manifest/order same) and `…T144847Z-cog` (195.62/46.79 = 4.18). The georef run predates aa28585, but its summary has 530 distinct `airp_id`, so no frame was in two jobs |
| NEWS.md:5-11 | workers flags; defaults; "530 of 530 GeoTIFFs with the same manifest rows, and 500 of 500 COGs"; 4.1x / 4.18x | PASS (same logs) |
| NEWS.md:13-17 | per-AOI footprint check first; earlier AOIs done; stale deleted before the AOI's first warp; 03's guards refuse around them | PASS |
| NEWS.md:18-19 | "Before the first warp the manifest is also saved without rows for any GeoTIFF the run is about to write" | **FAIL**: finding 2 |
| NEWS.md:19-21 | a file cut short "by a failed or interrupted run … is then vouched for by nothing" | **FAIL**: finding 1 |
| NEWS.md:21-22 | "Most of 02's time is `fly_footprint()` sampling the DEM (fly#113)" | PASS (findings table; fly#113 title) |
| 02_georef.R:6, 11-13 | `--workers=1` serial; one job per year, each the serial loop's one `fly_georef()` call; per-AOI footprints first | PASS |
| 02_georef.R:14-16 | "Any worker failure aborts the run by name, and nothing the run was writing is left vouched for" | abort: PASS. "nothing … vouched": **FAIL**, finding 1 |
| 02_georef.R:35-36 | `on.exit()` never fires at top level; "a PSOCK worker outlives a master that dies" | PASS (probe) |
| 02_georef.R:61-63 | "a file cut short by any ending of this run is then vouched for by nothing" | **FAIL**: finding 1 |
| 03_cog.py:27-30 | pool, each worker its own files; same bytes as serial; a failing frame fails by name; a dead worker "naming the frames that did not finish" | PASS. The dead-worker list is the outstanding set: it can also name queued frames, or a frame that finished in the same `done` batch. It over-names, never under-names |
| 03_cog.py:80-82 | 512 MiB over 393 MB peak (500 frames, 8 workers) | PASS (log) |
| 03_cog.py `convert`, `default_workers`, `convert_all` docstrings and comments, `--workers` help | as written | PASS (tests: same bytes, unchanged on re-run, a failing frame named, a dead worker named) |
| aoi.R section header | per-year jobs, footprints first then warps, never split; 25 s / 65 s vs ~0.15 s; PSOCK because forks lose GDAL's curl handles (fly#54); cache cap (fly#58) | PASS (citations match the checklist's evidence; warp figure as above) |
| aoi.R `aoi_georef_worker_budget` | "725 MB (524 frames on 8 workers)" | PASS: findings record 524 sampled frames, 530 counting shared ones, in the run that logged 725 MB |
| aoi.R `aoi_georef_workers`, `aoi_workers_arg`, `aoi_georef_inputs`, `aoi_georef_jobs` ("Writes nothing"), the duplicate-path comment | as written | PASS (`aoi_georef_jobs` only footprints and md5s; fly reuses an existing path, so serially the second frame did reuse the first's file) |
| aoi.R:629-634 `aoi_georef_manifest_unvouch` | delete when the inputs changed | PASS (also deletes a file with no row, which the doc leaves out but does not deny) |
| aoi.R:635 | "Then every row for a path now absent is dropped. Those are the paths this run writes" | **FAIL**: finding 3. Only `want` paths are dropped |
| aoi.R:636-638 | "with no row, the next run regenerates it and 03 refuses it, however the run ended (an error, a kill, an interrupt)" | **FAIL**: finding 1 |
| aoi.R `aoi_georef_manifest_merge`, `_footprint_job`, `_job` docs | as written | PASS |
| aoi.R `aoi_georef_capture` | worker output goes to /dev/null; fly reports a frame it would not warp only by a warning | PASS: `defaultClusterOptions$outfile` is `/dev/null`; fly's refusal is `warning()`. A warp that errors is a `message()`, which is also captured |
| aoi.R `aoi_georef_cluster`, `aoi_fly_id`, `aoi_georef_cluster_stop`, `aoi_georef_kill` | as written | PASS (tests; the probe confirms "a worker busy with a chunk finishes it") |
| aoi.R `aoi_georef_run` doc and the error-handler comment | warning once per year; abort cases; dead worker names the run's frames; kill and wait | PASS |
| cog_worker.py docstring and comments | pool imports by module name; 03 not importable by name; loaded once per worker; only a string crosses back | PASS |
| cog_parallel-check.py docstring and comments | round robin over (year, band count) strata; temp dirs; sha256; guards skipped; exit 1 unless written and matched; peak RSS of the children | PASS (every stratum is covered when `n` ≥ the stratum count, as at the default) |
| georef_parallel-check.R header and comments | whole rolls round robin to ≥ n; serial = pre-#55 work; compares results, md5, manifest rows; nothing under data/ but logs; skips the guards; timings and RSS; sampler every 2 s or 6 h | PASS. Since R1 a roll shared by two AOIs is whole only in the first, and the draw also stops when the strata run out. Neither is a false claim about what is compared |

## Findings

- **[severity: fragile]** scripts/aoi.R:665 and :678, scripts/02_georef.R:95. A 02 master
  that is killed without reaching its `finally` (SIGKILL, an OOM kill) leaves its PSOCK
  workers running. The probe showed a worker finishing its job and writing after the master
  was gone, and in 02 that job is a whole year of warps. A re-run started while they are
  still running unvouches only the paths absent at its own start (`writing <-
  want$dest[!file.exists(want$dest)]`). After that, a path an orphan creates is one the new
  run's fly reports as a success because the file exists (`!overwrite &&
  file.exists(out_file)` → `success = TRUE`, checked per frame), and
  `aoi_georef_manifest_merge()` then gives it a row. If the orphan is itself killed
  mid-write, the new run has vouched for a file cut short. An OOM kill of the master is the
  case where memory pressure makes that likely, and the spatial checklist's remedy for such
  orphans ("reap before each attempt") is exactly such a kill. If the inputs changed between
  the runs, the new run vouches for a raster written from the old ones. So these sentences
  are false for this ending: CLAUDE.md:108-110 ("Rows come back only for frames written",
  "however a run ends (an error, a kill, Ctrl-C), the next run regenerates such a file"),
  NEWS.md:19-21, scripts/aoi.R:636-638 ("however the run ended (an error, a kill, an
  interrupt)"), scripts/02_georef.R:15-16 and :61-63 ("any ending of this run"). One way to
  close it: write the worker PIDs beside the manifest when the cluster starts, and have 02
  refuse to start, or kill and wait, while any of them is alive. Otherwise, scope the docs
  to endings that run the `finally`.
  - **Rule:** code-check-spatial.md, "GDAL reserves 3,276 MB per process before reading a
    cell, and PSOCK workers outlive their master"; code-check.md, "Written data outlives the
    fix" (a persisted entry claims a write that fly's `success` does not show happened).
- **[severity: fragile]** CLAUDE.md:106-108 and NEWS.md:18-19. "Before the first warp, 02
  saves the manifest without rows for every path it is about to write" and "Before the first
  warp the manifest is also saved without rows for any GeoTIFF the run is about to write" are
  run-wide claims. In a run over several AOIs, `aoi_georef_manifest_unvouch()` runs inside
  the AOI loop, so a later AOI's paths are unvouched before that AOI's first warp, not before
  the run's first. This is the same scope R5 corrected elsewhere, and these two sentences
  were left unscoped. The safety still holds per AOI; the sentence does not.
  - **Rule:** code-check.md, "A guard's scope, escape hatches, and remedies" (each claim's
    quantifier checked against the code's scope).
- **[severity: fragile]** scripts/aoi.R:635. "Then every row for a path now absent is
  dropped." The code drops rows only for absent paths in `want` (line 665, `writing <-
  want$dest[...]`). A row for an absent path outside this AOI's `want` is kept. The next
  sentence ("Those are the paths this run writes") assumes the narrower set the code uses.
  The test "a row this run does not touch is kept" covers a path that exists, so nothing
  pins the absent-and-outside case either way.
  - **Rule:** code-check.md, "A guard's scope, escape hatches, and remedies".
