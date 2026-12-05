# Code check, round 1: #54 floodplain AOI type (branch so far plus the staged diff)

## Checklist read

- code-check-python.md: in full.
- code-check-r.md: read "`download.file(quiet = TRUE)` never tells you the HTTP status — read it from `curl`", "A URL handed to a reader goes through R's 60 s connection timeout", "`$` on a list partial-matches, so a longer sibling key answers for a missing one", "`curl`'s `timeout` handle option drops the fraction of a second", "`tempfile()` lives in the session tempdir, so a path printed in an error names a file R is about to delete", "`on.exit()` at a script's top level never fires", "Never name a durable artifact by a hash the library reserves the right to change", "`paste()` with a zero-length argument returns length ONE, not zero"; 128 headings not read.
- code-check-shell.md: no heading read (the diff has no shell); 77 not read.
- code-check-spatial.md: read "bcdata: `filter()` translates the calls inside it, so build strings, value lists and transforms before the query", "The same leak reaches R and OGR SQL, and a GeoPackage's bytes are not its content", "A GDAL failure partway through `sf::st_read()` returns the rows read so far, with only a warning", "bcdata returns a column whose values are all missing as character, not numeric", "The BC WFS caps an un-paged `GetFeature` at 10,000 features and still answers HTTP 200", "bcdata's error text does not carry a WFS failure's cause, so read it from the response"; 95 not read.
- code-check.md: the prose of all 14 H3s under `## Mechanisms` (table rows and evidence blocks skipped); the 25 standalone, Security and Spreadsheet headings not read.
- index, diff and changed files read from file; the repo's CLAUDE.md, `planning/active/task_plan.md`, and the staged `scripts/01_fetch.R` and `scripts/aoi.R` read from the checkout.

## What the token covers

The guard: `aoi_source_check()` lets a centroid cache through when the sidecar's `sha256` matches
`aoi$source_sha256`. That sha256 is computed by `aoi_multihash_check()` over **the downloaded GeoPackage file,
whole**. What the cached rows actually depend on:

| input the cached rows depend on | in the sha256? | consequence when it changes and the cache exists |
|---|---|---|
| the GeoPackage bytes (the polygon in it) | yes | refused, as intended |
| registry `item_url`, `asset` | indirectly (another asset is another file, so another sha256) | refused |
| registry `layer` (`all_ff04`) | **no**. The file holds `all_ff02`, `all_ff04` and `all_ff06` (probed live), all under one sha256 | **passes**: the cache queried for one layer is reused for another |
| registry `in_wsg` (`TRUE`) | **no**. Both rows of `all_ff04` are in the same file | **passes** |
| `aoi_fetch_buffer()` (8000) | no | passes. True of watershed and bbox caches before this diff too |
| `aoi_window_simplify()` (30), and the `aoi_fetch_query_shape()` / `aoi_window_keep()` code | no (`pipeline_sha` is not recorded with the cache) | passes |
| the catalogue's contents at query time | no | passes, by design (`FORCE_REFRESH`), as for every AOI |
| `data/dem/<id>.tif` (not this cache, but built from the same polygon's bbox) | no, and the remedy does not name it | a floodplain republished larger keeps the old DEM. Selected frames are covered by the `dem_shortfall_m` abort. An unselected frame is not: sized off the DEM, it can be classed `footprint_misses_aoi` with no error |

Probe (worktree at HEAD with the staged `aoi.R`; the live asset downloaded to the scratchpad): with a sidecar
written for `all_ff04`/`in_wsg = TRUE` (473.4 km2), `aoi_source_check()` returned TRUE for an AOI built from
`all_ff06`/`TRUE` (487.7 km2) and for one built from `all_ff04`/`FALSE` (6.0 km2). Both carried the same sha256.

## Findings

- **[severity: fragile]** scripts/aoi.R `aoi_source_write()` / `aoi_source_check()` (the `rec <- list(...)` and `identical(was, now)` lines); scripts/01_fetch.R:57. The sidecar keys the centroid cache only on the GeoPackage's sha256. Which polygon was taken *from* that file (`entry$layer`, `entry$in_wsg`) is not recorded, and neither are the window constants the cached rows were cut with (`aoi_fetch_buffer()`, `aoi_window_simplify()`). The asset holds the sibling layers `all_ff02` and `all_ff06`, and the `in_wsg = FALSE` row, under one sha256. So an edit to the registry entry (another layer, the other row) runs with a cache queried for a different polygon. There is no refusal. Candidacy then intersects footprints with the new outline over a window cut to 8 km of the old one, and frames near any ground the new outline adds are missing from the window. They are silently absent: they appear nowhere in the ledger, not even as `footprint_misses_aoi`. The guard's own doc says it refuses "a centroid cache queried for another floodplain", and that is exactly the case it passes. Fix: write `layer`, `in_wsg` (and `item`/`asset`, the buffer and the simplify tolerance) into the sidecar, and refuse unless every field matches. The `aoi_source_check()` test drives only a changed sha256, so it cannot reach this.
  - **Rule:** code-check.md "Written data outlives the fix" ; code-check.md "A proxy is not the property"

## Checked and not a finding

- Interrupted write: `aoi_source_write()`'s comment says an interruption never leaves "a record over an old cache". On the refresh path, a previous sidecar survives a crash between the cache rename and the sidecar write. It names the old sha256, so the next run refuses when the floodplain changed, and passes correctly when it did not. That is safe toward refusal; only the comment is too broad.
- `read_utc` is `Sys.time()` when the sidecar is written, after the WFS query, not when the floodplain was read. The report line says "read". That is a wording point, not a failure.
- The order is download, then sha256, then `st_read()`, so a read cannot move the bytes before they are checked. A GeoPackage's bytes are not its content, so a republish with the same content still refuses. That over-keys toward refusal, which is safe.
- The query shape (bbox + 8 km) contains every point within 8 km of the outline. bcdata 0.5.3 pages and unions the geometry (`sf_text()`), and the new duplicate-`airp_id` check covers unstable paging. `curl_fetch_disk()` gives the status, `timeout_ms` is whole milliseconds, R's `$` anchor does not match before a trailing newline, `bbox + c(...)` keeps class `bbox`, and `fl_dem_aoi()` accepts an `sfc`. The item's asset href is absolute and carries a `1220…` checksum (probed live). `.source.json` and `.parquet.tmp` do not match `centroids.py`'s `*.parquet` glob.
- `Rscript tests/test_aoi.R`: all assertions passed on the staged tree.

/Users/airvine/Projects/repo/stac_airphoto_bc/planning/active/review-round1.md
