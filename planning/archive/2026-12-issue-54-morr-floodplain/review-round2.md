# Code-check round 2 (#54)

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of all 14 H3s under `## Mechanisms` (tables skipped), plus "An ordered dispatch makes severity ordering load-bearing, and nothing enforces it". About 30 other headings not read.
- code-check-r.md: "`download.file(quiet = TRUE)` never tells you the HTTP status — read it from `curl`", "A URL handed to a reader goes through R's 60 s connection timeout", "`$` on a list partial-matches, so a longer sibling key answers for a missing one", "`[[` on a named ATOMIC vector with an absent key is an error, not `NULL`", "jsonlite writes an empty name as the element's position". About 155 not read.
- code-check-spatial.md: "bcdata: an empty result raises AttributeError, it does not return an empty collection", "bcdata: `filter()` translates the calls inside it, so build strings, value lists and transforms before the query", "sf: reproject the polygon to get a lat/lon bbox, never transform the projected bbox corners", "A GDAL failure partway through `sf::st_read()` returns the rows read so far, with only a warning", "bcdata returns a column whose values are all missing as character, not numeric", "The BC WFS caps an un-paged `GetFeature` at 10,000 features and still answers HTTP 200", "bcdata's error text does not carry a WFS failure's cause, so read it from the response", "sf and terra can link different GDALs, so a probe through one says nothing about the other". About 125 not read.
- code-check-shell.md: no heading applies (the diff has no shell code). None read.

## What the source record covers, against what 01_fetch.R reads from the cache onward

| input the guarded code reads | in the record? | notes |
|---|---|---|
| GeoPackage bytes (the polygon) | yes, `sha256` | checked against the item's `file:checksum` on every run |
| item URL, asset key, asset href | yes, `item`, `asset`, `href` | |
| layer, and which `in_wsg` row | yes, `layer`, `in_wsg` | the round 1 fix; holds |
| fetch distance (query bbox widening, window cut) | yes, `fetch_buffer_m` | |
| simplify tolerance for the window cut | yes, `window_simplify_m` | |
| catalogue contents at query time | no | accepted: the cache pins it, as for every AOI |
| catalogue layer id (`BCDC_CENTROIDS`), `aoi_fetch_query_shape()` / `aoi_window_keep()` / `aoi_floodplain_pick()` code (the 3005 transform included) | no | accepted. But the stated backstop does not reach it: 01 stamps the **current** `pipeline_sha` onto the window on every run while it reuses the old cache, so 03's pipeline_sha check passes on a window built from a cache that older code queried. The same holds for watershed and bbox caches today, so it is not new |
| neighbour cache | no | refetched when older than the centroid cache (mtime). Accepted |
| DEM (`aoi_dem()`: bbox + fetch buffer + `aoi_dem_corner()`) | no | accepted. Two routes skip the remedy that deletes it: `FORCE_REFRESH = TRUE` (the check is skipped and the DEM is reused), and deleting only the centroid cache (`aoi_source_check()` returns early when the cache is absent, and the stale DEM is reused). `dem_shortfall_m` checks selected frames only, so a candidate sized short on an old DEM can drop to `footprint_misses_aoi` with no message |
| AOI polygon used for candidacy (`st_intersects(fp, aoi)`) | read live each run, so the sha check binds it to the record | consistent |

Nothing outside the accepted list is uncovered. The comparison itself held up when I probed it: `as.character()` on both sides matches TRUE/true and 8000/8000L. A key missing from the old record reads as moved. Extra keys (`queried_utc`) are ignored.

## Findings

- **[severity: bug]** scripts/01_fetch.R:265-268 (the `no_rotation_rule` arm), with :278-286 (`norot`). The comment says "A frame already published is not withheld: it falls through to the refusal below." That holds only for a published frame whose footprint **misses** the AOI. `selection_basis` comes from a first-match `case_when()` that tests `airp_id %in% cand_ids ~ "footprint"` before `published_ids ~ "published"`. So a published film frame whose footprint still reaches the AOI, which is most published frames, gets `selection_basis == "footprint"`. If its roll then has no rotation (the table edit the `norot` comment names), it is withheld as `no_rotation_rule`, `sel_ids` drops it, and `norot` never fires. The #23 union ("every frame already published is rebuilt") breaks with no message from 01. The frame's existing GeoTIFF/COG is then an orphan to 03. 05 refuses it only under `--require-all-published`, and a plain 05 run just counts it as "not rebuilt". Reproduced on a 3-row tibble with the diff's two `case_when()`s: a frame that is both a candidate and published came out `footprint` / `no_rotation_rule`, and a published non-candidate came out `published` / `selected`. The defect is latent today: no published frame has an NA rotation. To fix it, key the arm on publication itself, e.g. `!(as.character(airp_id) %in% published_ids)`, rather than on `selection_basis == "footprint"`, which stands in for "not published" only when the frame is not a candidate.
  - **Rule:** code-check.md "An ordered dispatch makes severity ordering load-bearing, and nothing enforces it" ; code-check.md "A proxy is not the property"

## Note (not a defect)

The new arm sits above `no_thumbnail_url`, so it also reclassifies frames outside morr_ff04. In the current `data/window/neexdzii_kwa.parquet`, 168 in-window 1963 `bc41` film frames with no rotation are ledgered `no_thumbnail_url`. A re-run of 01 for neexdzii_kwa will relabel any of them that are footprint candidates as `no_rotation_rule`, so the report's reason counts for an already-published AOI will move. They are withheld either way, so nothing published changes. The code comment names only "the 1963-64 `bc4xxx` rolls in morr_ff04's window".

index, diff and changed files read from file
