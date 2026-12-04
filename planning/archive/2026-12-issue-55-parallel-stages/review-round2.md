# Code-check round 2 (#55), branch diff origin/main...aa28585

## Checklist read

- code-check-python.md: in full.
- code-check-r.md: by heading. Read "`on.exit()` at a script's top level never fires",
  "`tryCatch()` nests its handlers, so a `stop()` in one is caught by a later one",
  "`system2(stdout = TRUE)` warns on a non-zero exit instead of raising, ...",
  "Forked `parallel::mclapply()` workers segfault in `glm.fit` under macOS Accelerate BLAS",
  "`clusterApply()` returns `NULL` for no tasks, not an empty list",
  "Rscript reads a script as it runs, ...", "`tempfile()` lives in the session tempdir, ...",
  "Inside a dplyr verb, a column named like a local variable wins",
  "`summarise()` and `mutate()` evaluate in order, ...",
  "`tryCatch(warning = )` DISCARDS the value the expression produced",
  "Do not abort inside a handler for a warning raised from C++; ...". 11 read; the other
  headings (about 150) not read.
- code-check-spatial.md: by heading. Read "GDAL reserves 3,276 MB per process before
  reading a cell, and PSOCK workers outlive their master",
  "`parallel::mclapply()` over a remote raster aborts every fork on macOS, ...",
  "terra keeps a result in memory whenever it fits, ...",
  "gdalwarp writes INTO an existing destination and keeps its grid". 4 read; the other
  headings (about 125) not read.
- code-check-shell.md: by heading. Read "`wait` with no argument waits for every background
  job in the shell", "A `pgrep -f` waiter matches a waiter's command line, so it never exits",
  "Put cleanup on the EXIT trap, not RETURN: ...", "`timeout` is GNU coreutils — a portable
  deadline". 4 read; the other headings (about 115) not read.
- code-check.md: the prose of all 14 H3s under `## Mechanisms` (table rows skipped). No
  heading under "Rules that stand alone", "Security" or "Spreadsheets and PDFs" read.

## What was checked

- Ran in a detached worktree of HEAD (since removed): `uv run --locked pytest tests/ -q`
  gave 114 passed, and `Rscript tests/test_aoi.R` passed every assertion (4 skipped). No
  parity check was run, and nothing was written under the main checkout's data/.
- Round-1 fix 1 (`owned` in georef_parallel-check.R): each frame's `airp_id` goes into
  `owned` for exactly one AOI, the first that has it. `rolls` is built only from owned
  frames, so a shared roll shows up once per AOI with disjoint frame sets. `build()`
  intersects each AOI's picked rolls with that AOI's `owned`, so no frame reaches two AOIs'
  `fr`, and the `anyDuplicated(want$airp_id)` refusal is there as a backstop. A shared year
  directory under the temp root only gets distinct basenames. An AOI with no owned frames
  is stored as `character(0)`, not NULL. Sound.
- Round-1 fix 2 (on.exit sleep): the sampler checks for its stop file at least every
  ~2 s plus one `ps` call, so a 3 s sleep comes before `unlink(root)`. The success path
  stops the sampler itself and sets `sampler <- NULL`, so on.exit does not stop it twice.
  on.exit is registered inside `main()`, not at top level, so it fires. The 6 h deadline
  covers a SIGKILL. Sound.
- 03 pool: `_process_worker` catches BaseException, so a worker's SystemExit crosses back
  as a string. BrokenProcessPool, a RuntimeError, is caught before the generic arm. The
  in-flight list is read from `live` before the failing future is deleted. On macOS
  (spawn), workers get the parent's sys.path, so `cog_worker` imports, and the main
  module is guarded. Each dst is unique, and `mkdir(exist_ok=True)` tolerates races. A
  `.tif.tmp` left by a terminated worker is outside both the orphan glob (`*.tif`) and
  04's `--include '*.tif'` sync filter, so it is never published.
- 02: fly_georef returns one row per fetch_result row, and fly_footprint returns one per
  input row with empty geometry when a frame is unsized (read from the installed fly). So
  the new "no result for N frame(s)" abort cannot fire on input the serial loop accepted.
  The worker opens the DEM with `terra::rast(path)`, the same raster `aoi_dem()` checks.
  `aoi_georef_run()` returns early on zero jobs, before `clusterApplyLB()` could return
  NULL. A dead worker leaves this AOI's manifest unwritten, so partial GeoTIFFs from
  killed workers have no matching row: the next 02 deletes them and 03 refuses them.

## Clean

No issues found.

index, diff and changed files read from file
