# Code check, round 3 (#54)

## Checklist read

- `code-check-python.md`: in full.
- `code-check.md`: the prose of all 14 H3s under `## Mechanisms`, table rows skipped. Also "Test the cold/create path of idempotent code", "Documentation Staleness" and "An ordered dispatch makes severity ordering load-bearing". 22 other H3s not read.
- `code-check-r.md`: "`download.file(quiet = TRUE)` never tells you the HTTP status", "A URL handed to a reader goes through R's 60 s connection timeout", "`on.exit()` at a script's top level never fires", "`identical()` on two reader results tests the reader, not the file", "`match()` treats NA as a matchable VALUE", "`tempfile()` lives in the session tempdir", "`curl`'s `timeout` handle option drops the fraction of a second" and "jsonlite writes an empty name as the element's position". 128 not read.
- `code-check-spatial.md`: "bcdata: an empty result raises AttributeError", "bcdata: `filter()` translates the calls inside it", "sf: reproject the polygon to get a lat/lon bbox", "`sf::st_read()` promotes a mixed POLYGON/MULTIPOLYGON layer", "A GDAL failure partway through `sf::st_read()` returns the rows read so far" and "The BC WFS caps an un-paged `GetFeature` at 10,000 features". 95 not read.
- `code-check-shell.md`: none. The diff has no shell. 77 not read.

The index, the diff and the changed files were read from file, along with the repo's CLAUDE.md, `scripts/02_georef.R` (`aoi_georef_jobs()`) and `scripts/00_review_samples.R`.

## Probes run

- `Rscript tests/test_aoi.R` on the working tree: "All assertions passed".
- I fetched the live item and its GeoPackage into the scratchpad and read them only. The asset `href` is absolute. `file:checksum` is a 1220 multihash that matches `shasum -a 256` of the download. Layer `all_ff04` has 2 rows, and `in_wsg` is logical with one TRUE and one FALSE. The layer is MULTIPOLYGON in EPSG:3005.
- `data-raw/rotation_roll.csv` has 68 data lines, every one with 3 fields, and none has a blank or NA rotation.
- The centroid caches (neexdzii_kwa, se_a, se_b, se_c; 17,529 rows) have no duplicate `airp_id`. `airp_id` is integer, both in the caches and in `published.parquet`, so `as.character()` writes no `1e+05`.
- `media` in those caches takes only `Digital - Colour`, `Film - BW` and `Film - Colour`, with no NA. So `^Film` splits them cleanly.
- bcdata 0.5.3 sorts its paged requests (`pagination_sort_col()`: OBJECTID and the like).
- `flooded::fl_dem_aoi()` accepts an `sfc`.

## Mechanism and enumeration

**The mechanism.** In each earlier finding, a guard keyed on one value that was convenient to read, and that value was narrower than the property it stood for. It is a key, or a trigger, built from fewer inputs than the thing it protects depends on ("A proxy is not the property"; "Written data outlives the fix": *a cache keyed by fewer inputs than the write depends on*).

- **Round 1.** The polygon's identity was keyed on the file's sha256. But one file holds several layers and both `in_wsg` rows.
- **Round 2.** "Published" was keyed on the `selection_basis` label. That label is written by a precedence rule that tests something else.
- **Round 2.** "Caches built from this source exist" was keyed on the centroid cache alone. But the DEM is a second cache built from the same source.

The shared assumption is that one artifact, or one field, determines everything downstream of the source. That was never checked against the dependency set.

**Where the mechanism reaches.** Every guard or rule in the diff whose test stands in for a property, with a verdict for each:

| # | Guard / rule (file) | Property it stands for | Verdict, with evidence |
|---|---|---|---|
| 1 | Fields of the source record, `aoi_source_record()` (aoi.R) | The centroid cache was built from this polygon, with this query and this window | **Exact within the declared scope.** The cache depends on the polygon: file bytes (`sha256`), `layer` and `in_wsg` row, with `item`, `asset` and `href` as provenance. The bbox query depends on the polygon and `fetch_buffer_m`. The cut depends on the polygon, `fetch_buffer_m` and `window_simplify_m`. All of these are recorded. Left out, as designed: the catalogue, the window code, `BCDC_CENTROIDS` (as for every AOI). `st_transform(…, 3005)` is the identity on this layer (probe). |
| 2 | The same record, for the DEM (aoi.R `aoi_source_check`) | The DEM was built from this polygon's bbox | **Exact for every input that depends on the floodplain.** The bbox comes from the polygon fields, and `fetch_buffer_m` is recorded. `aoi_dem_corner()` and `aoi_dem_source()` are not recorded, but no AOI type records them. The only harmful direction, a DEM too small after `aoi_dem_corner()` grows, is refused by the `dem_shortfall_m` stop. Its remedy (delete the DEM only) passes the source check, because the record still matches. A DEM can sit beside a record only if it was built after a check passed against that record: the check runs before the query, and the record is rewritten only when the cache is. |
| 3 | The check's trigger, `!any(file.exists(c(cache, dem)))` (aoi.R) | No artifact built from the floodplain will be reused | **Exact.** The artifacts 01 reuses across runs are the centroid cache, the DEM and the neighbour cache. The neighbour cache depends on rolls and the catalogue, not on the polygon, and is refetched whenever it is older than the centroid cache (01_fetch.R:115). That holds after every re-query. The window, selected set, ledger and `data/aoi` polygon are rewritten on every run, and nothing in the code reads `data/aoi`. |
| 4 | A floodplain with no `source_sha256` is refused (aoi.R `aoi_source_record`) | The polygon was checked against `file:checksum` | **Exact.** The only thing that makes a floodplain AOI is `aoi_floodplain_read()`. It sets `source_sha256` to the value `aoi_multihash_check()` returns, and that function returns only on a match. |
| 5 | `aoi_multihash_check()` | The bytes downloaded are the file the item lists | **Exact.** The pattern is strictly `^1220[0-9a-f]{64}$` after lowercasing. R's TRE regex `$` does not match before a trailing newline. All 64 hex digits are compared. Probe: the live checksum matched the bytes. |
| 6 | `aoi_floodplain_pick()` | The layer's one in-group row | **Exact.** It refuses a missing layer, a missing column, any NA, and anything other than exactly one hit. Probe: `in_wsg` is stored as logical, so `as.logical()` changes nothing. A string `"1"`/`"0"` would become NA and be refused, which is the safe direction. |
| 7 | `aoi_fetch_query_shape()` and `aoi_window_keep()`, both keyed on `type == "floodplain"` | The query was a bbox, so it must be cut back | **Exact pairing.** Both read one predicate, `aoi_entry(id)$type`, so the cut runs exactly when the bbox query does. The bbox widened by d contains every point within d of the outline, so the cut can only remove rows. The difference from a true buffer is at most 30 m and was accepted by the owner. |
| 8 | `aoi_dem()` swaps in the bbox for a floodplain | The DEM covers every footprint in the window | **Exact.** The bbox buffered by d plus the corner contains the outline buffered by the same amount, so the crop is a superset on MRDEM's own grid (snap out). |
| 9 | `aoi_rotation_withheld()` | An unpublished film frame on a roll with no measured rotation and no series default | **Exact.** The film test (`!is.na(media) & grepl("^Film", media)`) is the same predicate as `aoi_rotation_for()` and 01's `film`. For a film frame, `is.na(rotation)` holds exactly when there is no table hit and no default, because every table row carries a rotation (probe). "Published" is read from `aoi_published_ids()`, which `aoi_published_check()` compares with the live collection at the top of 01. It does not depend on `selection_basis`. The arm order in `case_when` changes only which reason is recorded, not whether a frame is withheld, since every arm above `TRUE` is a rejection. |
| 10 | `norot` stop (01_fetch.R:276) | No selected film frame lacks a rotation | **Exact.** It is computed directly. Its comment ("can now only be one already published") follows from #9: a frame that is selected, film and has no rotation was not withheld, so it is published. |
| 11 | `anyDuplicated(raw$airp_id)` (01_fetch.R:71) | The paged WFS result is complete | **Covers it, given bcdata.** bcdata sorts its pages and returns `numberMatched` rows, so with no repeat there is no gap (pigeonhole). The existing caches hold no duplicate, so the new stop does not fire on today's data. |
| 12 | Every AOI resolved once (`aois`, 01_fetch.R:47) | The polygon that is checked is the one queried, recorded and used for the DEM | **Exact.** One object goes to `aoi_source_check`, `aoi_fetch_query_shape`, `aoi_window_keep`, `aoi_source_write` and `aoi_dem(aoi = aoi)`. No second download can disagree with it. |
| 13 | `aoi_source_line()` in the report | The floodplain this ledger was built from | **Exact.** This run either passed the check against the record or wrote the record. |
| 14 | Callers outside the guard | Every reader of a floodplain's cache uses the polygon the cache was built for | **Not covered in `scripts/00_review_samples.R`, with no consequence.** It reads the centroid cache and the DEM, and resolves the polygon live, without `aoi_source_check()`. But it only downloads samples into `data/raw/samples/<id>/` and prints statistics; nothing downstream reads them. 02, 03 and 05 never resolve the polygon. They read the window and DEM that 01 wrote together, and 02's drift and digest checks catch a mismatch. |
| 15 | Docstring of `aoi_rotation_default()` (aoi.R:202-204, unchanged by the diff) | The rationale for returning NA | **Stale claim, no runtime effect.** "an unknown series stops the run on the frames that matter" is no longer true for unpublished frames, which are now withheld as `no_rotation_rule`. Only a published one still stops (#10). The point the rationale exists for, no quarter turn shipped, still holds. Listed here because it is a claim the diff made false, not as a failure. |

## Clean

None of the 15 places has a guard whose test is narrower than its property within the declared scope. The one caller outside the guard (#14) publishes nothing. The one stale sentence (#15) changes no behaviour.

index, diff and changed files read from file
