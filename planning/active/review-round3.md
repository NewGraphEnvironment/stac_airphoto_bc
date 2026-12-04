# Code-check round 3 (#55)

## Checklist read

- code-check-python.md: in full.
- code-check-r.md, by heading: "`on.exit()` at a script's top level never fires", "`tryCatch()` nests its handlers, so a `stop()` in one is caught by a later one", "`system2(stdout = TRUE)` warns on a non-zero exit instead of raising, so a `tryCatch(error =)` around it never fires", "`clusterApply()` returns `NULL` for no tasks, not an empty list", "`match()` treats NA as a matchable VALUE, so two unknowns join to each other", "Do not abort inside a handler for a warning raised from C++; note it and abort after the call returns", "`tryCatch(warning = )` DISCARDS the value the expression produced", "Forked `parallel::mclapply()` workers segfault in `glm.fit` under macOS Accelerate BLAS", "`$` on a list partial-matches, so a longer sibling key answers for a missing one" (9 read; the rest not read, as naming no tool or shape this diff uses).
- code-check-spatial.md, by heading: "GDAL reserves 3,276 MB per process before reading a cell, and PSOCK workers outlive their master", "gdalwarp writes INTO an existing destination and keeps its grid", "`parallel::mclapply()` over a remote raster aborts every fork on macOS, and the wrapper exits 0" (3 read; the rest not read).
- code-check-shell.md, by heading: "A `pgrep -f` waiter matches a waiter's command line, so it never exits", "Put cleanup on the EXIT trap, not RETURN: a shell killed by a signal never runs RETURN" (2 read; the rest not read).
- code-check.md: the prose of every H3 under `## Mechanisms` (14), tables skipped.

## Mechanism

Round 1's two findings share one shape: an identity that is unique in the structure
where it was made is assumed unique in a structure derived from it (a frame is unique
within one AOI's selection, not across the AOIs' concatenated jobs; a stop file is
present while the sampler runs, not once the temp root is unlinked). Places this
mechanism reaches in the diff, each checked:

| place | identity, source -> derived | verdict |
|---|---|---|
| `aoi_georef_inputs()` `fetch_result` | thumbnail path (unique) -> `airp_id` by basename (not unique if one basename sits in two year dirs) | refused: both rows get one `dest`, and `aoi_georef_jobs()`'s duplicate-path check stops before any unlink |
| `aoi_georef_jobs()` year jobs | `airp_id` -> one year (from `selected`) | unique; `dest_dir` carries the year, so no two jobs in one AOI share a path |
| `aoi_georef_run()` missing-frame check | `fr$airp_id` vs the result's `airp_id` | keyed by the same id on both sides; in the footprint phase it also refuses a selected frame absent from the window (before: a silent `georef_failed`) |
| `aoi_georef_manifest_merge()` | `want$dest` vs fly's `results$dest` | `dest` unique in `want` (refused otherwise); fly builds its path with the same `file.path(dest_dir, sub(ext, ".tif", basename))` as `want` |
| 02 stale check | `want$dest` -> manifest row by `dest` | manifest kept unique by `dest` through the merge |
| 02 ledger fold | result `airp_id` -> ledger `airp_id` | unique per AOI |
| parity check `build()` | frame unique per AOI -> unique across AOIs | `owned` plus the duplicate refusal (round 1 fix) hold; two AOIs' jobs for one year share a `dest_dir` and can run at once in the check, but write distinct files |
| parity check warning dedup | `year` unique per AOI -> not across AOIs | cosmetic only (a warning shown once for two AOIs), check script only |
| 03 `convert_all()` | `src` path -> `dst` and `dst.tif.tmp` | one-to-one; results keyed by job index, not by stem |
| `cog_parallel-check.py` rows | relative GeoTIFF path | unique |

No further instance of the round 1 mechanism. One separate finding below, on what a
killed georef worker leaves at a GeoTIFF's final path.

## Findings

- **[severity: fragile]** scripts/aoi.R:719-722 (`aoi_georef_cluster_stop()`), with scripts/02_georef.R:69-76 and :110. When one PSOCK worker dies (the OOM case the design plans for), `clusterApplyLB()` errors at once while the other workers are still inside `gdalwarp`. The `finally` then SIGTERMs them. fly writes each GeoTIFF straight to its final path (`sf::gdal_utils("warp", destination = out_file)`, no temp file and rename). A GeoTIFF killed before close keeps the IFD GDAL wrote at creation, with zero block offsets, so it opens and reads as all zeros. Probe: rasterio wrote a 2-band 2000x2000 GTiff, then `os._exit()` before close. The 8 MB file opened, and both bands, alpha included, read 0 everywhere. The dying worker leaves the same kind of file on its own frame. On the next run, the stale check counts such a file as `same` whenever its manifest row already matches the inputs, i.e. a frame whose GeoTIFF was absent at the start of the failed run: the cold path CLAUDE.md asks for when measuring, or GeoTIFFs removed by hand. `fly_georef(overwrite = FALSE)` then reports success without re-warping. 03's alpha-mask and `check_same_raster()` checks pass on an all-fill frame, so a fully transparent COG would be published with a valid checksum. The serial loop had this exposure only on an interrupt. The parallel path adds one partial file per busy worker on every worker death. One way to close it: in 02, record `file.exists(want$dest)` after the stale unlink, and on any error from `aoi_georef_run()` unlink the `want$dest` that were absent then. Their manifest rows are not written in that run anyway, so this removes only files the failed run may have half-written. Or delete every such path in `finally` when the run did not finish.
  - **Rule:** code-check.md "A guard that fails toward pass"

index, diff and changed files read from file
