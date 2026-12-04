# Code-check round 1 — #55 branch (HEAD d2ffbf1 vs origin/main cc3f9f2)

## Checklist read

- code-check-python.md: in full.
- code-check-r.md: read 8 headings in full ("`on.exit()` at a script's top level never fires"; "`tryCatch(warning = )` DISCARDS the value the expression produced"; "Do not abort inside a handler for a warning raised from C++; note it and abort after the call returns"; "`tempfile()` lives in the session tempdir, so a path printed in an error names a file R is about to delete"; "`system2(stdout = TRUE)` warns on a non-zero exit instead of raising, so a `tryCatch(error =)` around it never fires"; "`clusterApply()` returns `NULL` for no tasks, not an empty list"; "`tryCatch()` nests its handlers, so a `stop()` in one is caught by a later one"; "`sort()` and `order()` collate by `LC_COLLATE`, so a canonical form is locale-dependent"); 128 not read.
- code-check-spatial.md: read 3 headings in full ("GDAL reserves 3,276 MB per process before reading a cell, and PSOCK workers outlive their master"; "gdalwarp writes INTO an existing destination and keeps its grid"; "`parallel::mclapply()` over a remote raster aborts every fork on macOS, and the wrapper exits 0"); 98 not read.
- code-check-shell.md: none read in full (the diff's only shell is a `ps`/`sleep` loop launched from R; checked against the index); 77 not read.
- code-check.md: prose of all 14 H3s under `## Mechanisms` (tables skipped); 25 others not read.
- index, diff and changed files read from file.

Also run, in a detached worktree: `uv run --locked pytest tests/ -q` (114 passed) and
`Rscript tests/test_aoi.R` (all passed, 4 skipped). Read-only probe of the local selected
sets for finding 1; a 12-second simulation of the sampler loop for finding 2.

## Findings

- **[severity: bug]** scripts/georef_parallel-check.R:362-365 with :407-418 — the sample
  dedupes shared frames at the frame level, but `build()` rebuilds each AOI's jobs at
  the roll level. `taken` drops a frame already seen in an earlier AOI only when
  computing that AOI's `by_roll`. `build()` then takes
  `sel$airp_id[sel$film_roll %in% roll_ids]` from the unfiltered `inp$selected`. So when
  a roll sits in two AOIs' strata (the second AOI has its own frames on it too) and both
  copies are picked, the frames the two AOIs share go into both AOIs' jobs. Those jobs
  are for the same year and write the same `dest_root/<year>/<name>.tif`. A read-only probe
  of the local selected sets found this happens for real: one roll is in both se_a's and
  se_b's candidate rolls, and 6 frames would go into both builds. Two outcomes follow.
  (a) In the parallel run, two workers can `fly_georef()` the same output path at once.
  Serially the second job just reuses the first job's file. (b) After both runs, `man()`
  calls `aoi_georef_manifest_merge()` on `bind_rows(want)`, which now repeats those dests.
  It stops with "Manifest rows to merge repeat a GeoTIFF path.", so the check errors
  instead of giving a verdict. `full_join(ks, kp, by = "airp_id")` would also go
  many-to-many. Which `--seed`/`--n` choices pick that roll from both AOIs is chance. A
  large `--n` always does, so a whole-collection parity run cannot complete. Nothing under
  `data/` is harmed: it writes into the temp root.
  - **Rule:** none

- **[severity: fragile]** scripts/georef_parallel-check.R:397-401 with :511-519 — on any error after
  the sampler starts, the background `ps` loop outlives the script for up to 6 h.
  `on.exit` creates `rss.stop` and then, within milliseconds, `unlink(root, recursive = TRUE)`
  removes it with the rest of `root`. The loop checks for the stop file only once every 2 s,
  so it almost always misses it and runs to its 6 h deadline. Every pass, `>> rss.txt` into
  the deleted directory fails. bash reports that before it applies `2>/dev/null` (the
  redirections are processed left to right), and the background process got the R session's
  stderr from `system2(wait = FALSE)`. So
  `bash: …/rss.txt: No such file or directory` reaches the terminal or log every 2 s after
  the check has exited. Reproduced in a 12 s simulation with the same script string: the loop
  was still running after R exited, printing that error each pass. The success path is fine
  (`Sys.sleep(3)` comes before the unlink, and `sampler <- NULL`). Fix sketch: sleep
  longer than the poll interval before unlinking, or have the loop also exit once `dir` is
  gone (`[ -d dir ]`).
  - **Rule:** none

No other issues found. Specifically checked and found sound:
- 02's manifest `dest` strings are unchanged (`file.path(dest_root, yr)` with the default
  root gives the same paths), so no GeoTIFF is newly judged stale.
- `clusterApplyLB` results come back in job order. Its empty-input `NULL` is guarded by the
  `length(jobs) == 0` early return.
- `job_fun` does not partial-match `fun`, and every worker-side function uses only `pkg::` calls.
- fly_georef and fly_footprint return one row per input, so the new missing-frame abort
  cannot fire on a frame fly declined.
- 03's pool: `BrokenProcessPool` is caught before the generic handler. A worker's
  `SystemExit` crosses back, since `_process_worker` catches `BaseException`. `.tif.tmp`
  leftovers are outside 04's `--include '*.tif'`. Concurrent `mkdir(exist_ok=True)` is safe.
