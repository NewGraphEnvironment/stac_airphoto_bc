# Code-check round 7 (terminal): #55, HEAD fdbec32 vs origin/main cc3f9f2

## Checklist read

- `code-check-python.md`: in full.
- `code-check-r.md`, by heading (6 read, 130 not): "`system2(stdout = TRUE)` warns on a
  non-zero exit instead of raising, ..."; "`tryCatch()` nests its handlers, so a `stop()` in
  one is caught by a later one"; "`on.exit()` at a script's top level never fires"; "Rscript
  reads a script as it runs, ..."; "`clusterApply()` returns `NULL` for no tasks, not an
  empty list"; "`tempfile()` lives in the session tempdir, ...". The other headings name no
  tool or shape the round 6 fix uses.
- `code-check-shell.md`, by heading (1 read, 76 not): "A `pgrep -f` waiter matches a
  waiter's command line, so it never exits" (`ps -p` liveness, matching on a command line).
- `code-check-spatial.md`, by heading (1 read, 100 not): "GDAL reserves 3,276 MB per process
  before reading a cell, and PSOCK workers outlive their master".
- `code-check.md`: the opening prose of all 14 H3s under `## Mechanisms`. No heading under
  "Rules that stand alone" or "Security" was needed.

Index, diff and changed files read from file.

## Probes run (scratchpad only; nothing under the main checkout's data/ written)

- **Does `ps -o command=` keep `.workRSOCK` on a worker's line?** A 1-worker PSOCK cluster,
  then `system2("ps", c("-p", pid, "-o", "command="), stdout = TRUE)` as
  `aoi_georef_live_workers()` calls it: the line is 266 characters, starts with the R
  binary, and carries `parallel:::.workRSOCK` at about column 95. Not truncated with no tty,
  with `COLUMNS=60`, or under a pseudo-terminal set to 80 columns. So the match does not fail
  toward pass on a narrow terminal, which was the first way it could have.
- **Does `fly_georef()` start processes of its own** that the PID file would not list?
  fly 0.24.1 installed: no `parallel`, `future`, `mirai`, `mclapply`, `makeCluster` or
  `system` in its body, and no `workers` argument. Only the cluster's own workers write.
- The parity logs under `data/logs/parallel/` (read only) for the numbers the docs quote:
  `…T150123Z-georef` speedup 4.1, 530 succeeded, files, manifest and order the same, peak
  725 MB; `…T144847Z-cog` 195.62 s / 46.79 s = 4.18, peak 393.3 MB.

## Review of the round 6 fix

| question | verdict |
|---|---|
| Placement | `aoi_georef_orphans_refuse()` is 02's first call after the argument parse, before the cluster, before `aoi_georef_inputs()`, and in serial runs too. Nothing is read or written before it. An orphan cannot appear after the check, since orphans start no new work, so the check has no window. PASS |
| PID reuse by a non-worker | `aoi_georef_live_workers()` needs `.workRSOCK` on the PID's command line, so a recycled PID held by anything else counts as gone. Since a live worker's PID cannot be reused, this never fails toward pass. PASS |
| PID reuse by another R session's PSOCK worker | Counts as live, so the guard refuses. That fails toward refuse, but the doc comment's claim is false and the message's remedy points at a stranger's process: finding 1 |
| A PID file left by a run that never started workers | A serial run writes none. A run killed between `makeCluster()` and the `writeLines()` leaves none, and its workers were idle (no job is sent before the setup returns), so they exit on the socket's EOF. A file left by a run whose workers are all gone is removed at the next start. PASS |
| A run whose cluster setup failed partway | Failure before the PIDs are recorded: no file, and `aoi_georef_cluster_stop()` asks idle workers to stop. Failure after the file is written (the fly check): the `finally` in `aoi_georef_cluster()` sees the `pidfile` attribute, because the `tryCatch()` expression assigns `cl` in the function's own frame. It kills, waits, and removes the file. A failed `writeLines()` raises inside the same `tryCatch()`, so the workers are stopped. PASS |
| Ending the cluster | `aoi_georef_cluster_stop()` kills, waits up to 30 s, SIGKILLs any survivor, and only then removes the file. A second Ctrl-C that interrupts the wait leaves the file in place, so the next run still checks those PIDs. A SIGKILLed process runs no more code, so removing the file without waiting after SIGKILL leaves no writer behind. PASS |
| Concurrent 02 runs | A run started while a parallel run is live refuses on the first run's PID file and leaves the file alone. Two runs started within one setup window both proceed. That case is unsupported and accepted. PASS |
| Do the tests pin the guard? | The function is pinned: the refusal on a live recorded worker, no refusal and the file removed for a live non-worker PID and a dead one, and the file removed on stop. Its wiring in 02 is not pinned: finding 2 |

## Table 1: outputs a later step trusts on evidence other than their bytes

Built from the diff's write calls: `fly_georef()` in `aoi_georef_job()`;
`aoi_georef_manifest_write()` (twice per AOI); `writeLines()` in `aoi_georef_cluster()`;
`aoi_ledger_write()` (unchanged); `convert()` (`write_bytes`, `replace`); the two checks'
`write_csv` / `csv.writer`; the `ps` loop's `>>`; the checks' temp trees.

| output | writer | reader | evidence trusted | cut short (error / worker death / interrupt / master SIGKILL / failed delete) | verdict |
|---|---|---|---|---|---|
| GeoTIFF `data/raw/georef/thumbs/{year}/*.tif` | `fly_georef()` on a worker or in process | next 02 (`fly_georef(overwrite = FALSE)`, `aoi_georef_manifest_unvouch()`), 03 (`vouched()`) | a path exists (fly); a matching manifest row (02, 03) | Error: errors come back as values, so nothing is in flight at the `stop()`. Worker death: kill and wait before the `stop()`. Interrupt: `finally` kills, and the partial file has no row (accepted). Failed stale delete: R5's `stop()`. **Master SIGKILL**: the workers finish their year with no row for their paths, and 02 refuses to start while any recorded worker lives. Once they are gone, the next run finds each such file with no row and deletes it as stale. 03 meanwhile refuses any GeoTIFF with no row (`03_cog.py:397-417`). Only the cluster's workers write (`fly_georef` starts no processes) | PASS |
| `data/raw/georef/manifest.csv` | tmp, then `file.rename()` | 02, 03 | is itself the evidence | the rename is atomic; a leftover `.tmp` is read by nothing | PASS |
| `data/raw/georef/workers.pid` (new) | `aoi_georef_cluster(pidfile =)`, `writeLines()` in place | `aoi_georef_orphans_refuse()` | the PIDs, plus a live command line carrying `.workRSOCK` | Written during setup, before any job, so a kill that leaves it partial or absent leaves only idle workers, which exit on EOF. Removed only after the workers are killed, or when none is live. A PID reused by another R cluster's worker reads as live, which fails toward refuse (finding 1) | PASS |
| ledger `data/select/<id>.csv`, report | `aoi_ledger_write()` (unchanged, after the manifest write) | 03, 05, report | `rejected_reason` | a kill between the two writes leaves the ledger at its old outcome, which fails safe | PASS for the diff |
| COG `data/stac/thumbs/{year}/*.tif` | `convert()`: `.tif.tmp`, then `replace` | 05 (bytes; mtime), 04 sync (size, mtime) | mtime and size | atomic replace; `shutdown(wait=True, cancel_futures=True)` lets running writes finish; an unchanged frame keeps its mtime (tested both modes) | PASS |
| `*.tif.tmp` | as above | nothing (excluded from the sync) | n/a | accepted tradeoff | PASS |
| `georef_log`, `data/logs/parallel/*` | 02, the checks | nothing | n/a | accepted tradeoff | PASS |
| `rss.txt` in the check's temp root | the `ps` loop | `rss_peak()` in the same run | its numbers | moves only a timing figure; removed with the temp root | PASS |
| the checks' temp output trees | `convert_all()` / `aoi_georef_run()` with a temp `dest_root` | the same check | sha256 / md5 | read by bytes only | PASS |

Out of the diff, unchanged: `scripts/test_pipeline.R` still calls `fly_georef()` into
`data/raw/georef/thumbs` directly. It writes no manifest row and calls no guard, so 03
refuses its GeoTIFFs and the next 02 deletes them as stale. It vouches for nothing.

## Table 2: claims the diff wrote or changed

| where | claim | verdict |
|---|---|---|
| CLAUDE.md pipeline table | 02 "one year per PSOCK worker (`--workers=N`)"; 03 "on a process pool (`--workers N`)" | PASS (`aoi_georef_jobs()` one spec per year; `ProcessPoolExecutor`) |
| CLAUDE.md:92-94 | default "cores less two, and no more than half the RAM at a per-worker budget set from measured peaks"; "`1` runs serially in process" | PASS (`aoi_georef_workers()`, `default_workers()`; 1 GiB / 512 MiB over logged 725 / 393 MB; `cl <- NULL`, `workers <= 1` loop) |
| CLAUDE.md:95 | 02 "never forks, and never splits a year" | PASS (`makeCluster()` default PSOCK; one spec per year) |
| CLAUDE.md:96-97 | "25-65 s against ~0.15 s per warp" | PASS as round 6 measured (24.7 s / 64.5 s; 0.15 s per frame in the 462-frame year) |
| CLAUDE.md:98-100 | footprints for every year of an AOI run on the workers before any frame is warped; `GDAL_CACHEMAX=128` before sf; must load the parent's fly | PASS (`aoi_georef_jobs()` before unvouch and run; `Sys.setenv` before `library(sf)`; `aoi_fly_id()` refusal, tested) |
| CLAUDE.md:101-104 | messages and warnings returned; error, missing frame, dead worker abort by name; PIDs killed on stop and on a worker death; `georef_failed` as when serial | PASS (tests; dead-worker naming accepted) |
| CLAUDE.md:105-108 | "Before an AOI's first warp, 02 saves the manifest without rows for every path that AOI is about to write" | PASS: unvouch and its write run per AOI, before that AOI's `aoi_georef_run()`. The paths fly will write are exactly those absent after the stale delete, and each loses its row |
| CLAUDE.md:108-110 | "Rows come back only for frames fly reports written, so after an error, a worker's death or Ctrl-C the next run regenerates such a file and 03 refuses it" | PASS: merge takes `results$success`; a file with no row is deleted as stale by the next 02 and refused by 03 |
| CLAUDE.md:110-112 | "A master killed outright never stops its workers, so 02 records their PIDs in `data/raw/georef/workers.pid` and refuses to start while any is still running" | PASS (`aoi_georef_pidfile()`, `aoi_georef_orphans_refuse()` first in 02; parallel runs only write the file, and only parallel runs have workers) |
| CLAUDE.md:113-115 | 03 via `cog_worker.py`; "At most 2 × workers frames are in flight" | PASS (`refill()` bound) |
| CLAUDE.md:117-123 | checks run serial and parallel in temp dirs, exit 1 unless byte-identical; skip the run guards | PASS |
| CLAUDE.md:125-126 | output dir; "02 4.1x (530/530 identical), 03 4.18x (500/500)" | PASS (logs re-read above) |
| NEWS.md:5-11 | flags; defaults; 530/530 with the same manifest rows; 500/500; 4.1x / 4.18x | PASS (same logs) |
| NEWS.md:13-17 | per-AOI footprint check first; earlier AOIs done; stale deleted before the AOI's first warp; 03's guards refuse around them | PASS |
| NEWS.md:17-19 | "Before an AOI's first warp, the manifest is also saved without rows for any GeoTIFF that AOI is about to write" | PASS (as CLAUDE.md:105-108) |
| NEWS.md:19-21 | a file cut short "by a failed or interrupted run" reads as zeros and "is then vouched for by nothing: the next run regenerates it and 03 refuses it" | PASS |
| NEWS.md:21-22 | "02 refuses to start while workers from a killed run are still running" | PASS |
| NEWS.md:22-23 | "Most of 02's time is `fly_footprint()` sampling the DEM (fly#113)" | PASS (round 6 findings table) |
| 02_georef.R:6, 11-17 (header) | `--workers=1` serial; one job per year, each the serial loop's one call; per-AOI footprints first; "Any worker failure aborts the run by name, and nothing the run was writing is left vouched for by the manifest" | PASS (with the orphan refusal, a SIGKILLed master's workers can no longer be vouched for by a re-run) |
| 02_georef.R:35-36 | `on.exit()` never fires at top level; "a PSOCK worker outlives a master that dies" | PASS (round 6 probe) |
| 02_georef.R:62-65 (in the AOI loop) | stale deleted, no row for any path this run writes, saved before the first warp: "a file cut short by any ending of this run is then vouched for by nothing" | PASS (read in the loop as the AOI's pass; the SIGKILL ending is now covered by the refusal) |
| 03_cog.py:27-30 | pool, each worker its own files; same bytes as serial; failing frame by name; dead worker "naming the frames that did not finish" | PASS (over-names, never under-names) |
| 03_cog.py:80-82 | 512 MiB over a 393 MB peak (500 frames, 8 workers) | PASS (log) |
| 03_cog.py `convert`, `default_workers`, `convert_all`, `--workers` help | as written | PASS (tests) |
| aoi.R section header | per-year jobs, footprints first, never split; 25 s / 65 s vs ~0.15 s; PSOCK because forks lose GDAL's curl handles (fly#54); cache cap (fly#58) | PASS |
| aoi.R `aoi_georef_worker_budget` | "725 MB (524 frames on 8 workers)" | PASS (round 6: 524 sampled, 530 with shared) |
| aoi.R `aoi_georef_workers`, `aoi_workers_arg`, `aoi_georef_inputs`, `aoi_georef_jobs` ("Writes nothing"), duplicate-path comment | as written | PASS |
| aoi.R:629-642 `aoi_georef_manifest_unvouch` | stale delete; "every row for a path in `want` now absent is dropped. Those are the paths this run writes"; "however the run ended (an error, a kill, an interrupt)"; "`aoi_georef_orphans_refuse()` keeps the next run from starting until they are gone" | PASS (R6 finding 3 fixed: `writing <- want$dest[...]`) |
| aoi.R `aoi_georef_manifest_merge`, `_footprint_job`, `_job`, `_capture` docs | as written | PASS |
| aoi.R `aoi_georef_cluster` doc | working dir, fly loaded, cache capped, refused unless the worker fly matches; stop in a `finally` | PASS |
| aoi.R `aoi_georef_cluster_stop` doc | "`stopCluster()` only asks: a worker busy with a chunk finishes it ... So each worker recorded at start is killed afterwards" | PASS (now kill and wait) |
| aoi.R:774 `aoi_georef_pidfile` | "Where 02 records its worker PIDs while its cluster runs" | PASS |
| aoi.R:777-778 `aoi_georef_live_workers` | "A worker's command line carries `.workRSOCK`, which a reused PID's will not" | **FAIL**: finding 1 |
| aoi.R:787-791 `aoi_georef_orphans_refuse` doc | a SIGKILLed master never reaches `finally`; a run started meanwhile would vouch for an orphan's file; "The PID file is removed once its workers are known gone" | PASS |
| aoi.R:796-798 refusal message | "Georef workers from an earlier 02 run are still running ... Wait for them to exit, or kill them" | **FAIL** in the reuse case only: finding 1 |
| aoi.R `aoi_georef_kill` doc | "SIGTERM these worker PIDs and wait, up to `wait_s`, until none is running" | PASS (the SIGKILL that follows is not mentioned, but nothing denies it) |
| aoi.R `aoi_georef_run` doc and handler comment | as written | PASS |
| cog_worker.py, cog_parallel-check.py, georef_parallel-check.R headers and comments | as written | PASS (unchanged since round 6) |
| tests/test_aoi.R:483-491 comment | 02 calls `aoi_georef_inputs()` before jobs, unvouch and run | PASS |

## Findings

- **[severity: low]** scripts/aoi.R:777-778, and the message at :796-798. The doc says a
  worker's command line "carries `.workRSOCK`, which a reused PID's will not". That is false
  when the PID is reused by another R session's PSOCK worker, such as the parity check, a
  test run or another project's cluster on the same machine: every PSOCK worker's command
  line carries `parallel:::.workRSOCK` (probe above). Then
  `aoi_georef_orphans_refuse()` reports "Georef workers from an earlier 02 run are still
  running" and tells the operator to kill them, which would kill a stranger's worker. It
  fails toward refuse, so nothing is vouched wrongly. The case is rare: a SIGKILLed master,
  then the PID counter wrapping onto a new R worker before the next 02. One way to close
  it is to record each worker's start time (`ps -o lstart=`) beside its PID and require
  both to match. Otherwise, reword the doc and the message to "a PSOCK worker (perhaps
  another session's)".
  - **Rule:** code-check.md, "A guard's scope, escape hatches, and remedies" (a remedy in
    the error message is code the caller will run); code-check-spatial.md, "GDAL reserves
    3,276 MB per process before reading a cell, and PSOCK workers outlive their master"
    (the pattern matches any session's workers).
- **[severity: low, test gap]** scripts/02_georef.R:37-38 versus tests/test_aoi.R. The guard
  works in 02 only through two lines there: the `aoi_georef_orphans_refuse()` call, and
  `pidfile = aoi_georef_pidfile()` on the cluster. Delete either one and the guard never
  fires in production: with no PID file written, the refusal always passes. Yet every test
  stays green, because the tests call the function directly with a temp path. The same
  file already pins 02's call order from parse data ("02_georef.R reads its inputs before
  any work", :505-510). One more `ok()` there would pin it: the call to
  `aoi_georef_orphans_refuse` comes before `aoi_georef_cluster` and every work call, and
  the `aoi_georef_cluster` call passes `pidfile`.
  - **Rule:** code-check.md, "Restore the bug and prove the guard fires".

No other row fails. The round 6 FAIL rows (the orphan race, the two run-wide sentences, the
`want` scope at aoi.R:635) all pass at HEAD.
