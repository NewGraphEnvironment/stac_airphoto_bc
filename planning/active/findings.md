# Findings — Add the MORR ff04 floodplain (upper Wedzin Kwa) (#54)

## Issue context

## Goal

Add the historic airphotos whose footprints touch the upper Wedzin Kwa (Morice) floodplain, using the **ff04** (functional floodplain) delineation that stac-floodplains-bc publishes for the MORR watershed group.

## The AOI

- **Source:** item `morr_all_ff04` in `stac-floodplains-bc` on images.a11s.one, asset `floodplain` (`floodplain.gpkg`).
- **Layer:** `all_ff04`, row `in_wsg == TRUE`. This is the MORR group's own floodplain, 473.4 km², matching the item's `floodplain_ff04_km2` of 473.37. The `in_wsg == FALSE` row is the strip outside the group (about 6 km²) and is left out.
- **Proposed id:** `morr_ff04`, after the item it comes from.

## Measured (2026-12-04, fly 0.24.1)

Window: catalogue centroids within 8 km of the floodplain (17,557 frames), plus their ±1 roll neighbours (872). Footprints were sized with `fly_footprint(dem =)` on MRDEM-30, on its native grid, with the same 18 km margin as `aoi_dem()`.

| | frames |
|---|---:|
| footprint touches the floodplain | 12,037 |
| ...with a thumbnail URL | 11,534 |
| ...and a bearing (what `01_fetch.R` would select) | **11,533** |
| ...already published under `neexdzii_kwa` | 552 (4.8%) |
| ...**new** | **10,981** |

- **Years:** 1964–2019.
- **Media:** 6,734 colour film, 3,452 BW film, 1,328 digital (scale-sized estimate).
- **Footprint basis (selected):** 10,199 `dem_agl`, 1,328 `gsd_scaled`, 6 `nominal_scale`.
- **Height source:** 10,195 `reported`, 4 `corrected_unit_slip`, 6 `implausible`.

This would roughly double the collection, from 10,100 items to about 21,100.

**Scale-sized estimate against the full run.** The same frames sized from scale alone, with no DEM and no neighbours, give 11,514 with thumbnails, 0.2% under the full run's 11,534. About 190 frames at the floodplain's edge swap in or out between the two. The estimate took under a minute; the full sizing took 26.5 min on top of the neighbour and DEM downloads. The quick-estimate path is fly#112.

## Caches staged for the build

The window centroids, roll neighbours and MRDEM crop are written in the pipeline's own format at `data/centroids/morr_ff04.parquet`, `data/neighbours/morr_ff04.parquet` and `data/dem/morr_ff04.tif`, on the machine the published build runs on:

- The neighbour cache is newer than the centroid cache, as the staleness check requires.
- The DEM is on EPSG:3979, as `aoi_dem()` requires. It covers the floodplain's bounding box plus 18 km, which is a superset of the polygon buffer `aoi_dem()` would crop.
- The window was selected by distance to the floodplain simplified at 30 m, not by `st_buffer()` of the full outline. A frame within a few metres of the 8 km line could differ from what the WFS query would return.
- They pin the catalogue as of 2026-12-04. Delete them, or set `FORCE_REFRESH`, if the build runs much later.

## Decisions (2026-12-04, owner)

- **AOI: `morr_ff04`**, the `all_ff04` layer's `in_wsg == TRUE` row (473.4 km²). The outside strip is left out.
- **The floodplain is read live** from the item's `floodplain` asset on each run, and its sha256 is recorded in the run provenance, so a republished floodplain shows up as a changed input. No copy is kept in this repo.
- **Order: after #55 and #53**, each published first. MORR is published as its own catalogue version.

## Work

- [ ] **Order: after #53.** The 552 frames shared with `neexdzii_kwa` are published on fly 0.19.0. Without #53's reuse rule, building MORR on the current fly regenerates them.
- [ ] A new AOI type in `aoi_registry()`, `floodplain`: a stac-floodplains-bc item id and a layer, resolved by reading the item's `floodplain` asset. Record the asset's checksum in the run provenance, because the floodplain can be republished.
- [ ] **Do not buffer the full outline.** `all_ff04` has 115,132 vertices, and `st_buffer(aoi, 8000)` on it ran for 30 minutes and used 17 GB without finishing. `01_fetch.R` buffers the AOI for the WFS query, so the floodplain type needs a bounding-box query, then a distance filter against a simplified outline (2 s here).
- [ ] Register `morr_ff04` and run 01–05. Back up item JSONs, sync, register, and check renders as #36 did.
- [ ] README and CLAUDE.md: the collection's area list, counts and badge.




## Note from #53

`georef_reuse-check.R --n=20000` re-warps every frame only while the selection stays under 20,000. With MORR added (~11,500 candidates), pass a larger `--n` at the next fly bump.

## Errors Encountered

| Error | Resolution |
|-------|------------|
| `mv` of the staged centroid and neighbour caches into one folder: both are named `morr_ff04.parquet`, so the second was refused | Renamed each with its kind as a prefix in `data/_pre54/staged/`; nothing lost |

## Plan review (2026-12-05, `review-plan.md`)

- **B1, confirmed by probe:** the staged MORR window holds 13 `bc4xxx` rolls (1963–64), none in `rotation_roll.csv`, none covered by `aoi_rotation_default()`. The five 1964 rolls have 153 frames with thumbnails. The owner chose to withhold them (`no_rotation_rule`).
- **A1, from the review's measurement, not yet re-measured:** the union rule selects every published frame in the window, so MORR's expected numbers are about 12,635 selected and about 1,654 shared with `neexdzii_kwa`, not 11,533 and 552. These are checked in Phase 3.
- **A2:** 03's `load_windows()` compares every shared in-window frame (about 3,083), and 02 deletes and regenerates a published GeoTIFF whose digest moves before 03 can refuse. So a dry `load_windows()` gates 02.
- The rest (G1–G4, O1, S3) were folded into the code and the plan, as `task_plan.md`'s Decided section lists.

## Code-check round 1 (`review-round1.md`)

- The sidecar keyed the cache on the GeoPackage sha256 alone. That one file holds `all_ff02`/`all_ff04`/`all_ff06` and both `in_wsg` rows, so an edit to the layer or the row passed. The record now carries item, asset, layer, `in_wsg`, sha256, href and both distances. Every field must match, and a mutation dropping `layer` turns two tests red.

## Code-check round 2 (`review-round2.md`), a defect inside a fix

- The `no_rotation_rule` arm keyed on `selection_basis == "footprint"`. That `case_when()` labels a published frame that still reaches the AOI "footprint", so it would have been withheld silently instead of stopping the run. Moved into `aoi_rotation_withheld()`, keyed on the published-id set, and tested; a mutation dropping the key turns the test red.
- Deleting only the centroid cache left the DEM unchecked. The guard now covers the DEM too, under `FORCE_REFRESH` as well; mutation-checked.
- The reason sits after `no_thumbnail_url`, so the published AOIs' reports keep their reason counts (168 `bc41` frames in `neexdzii_kwa` with no thumbnail would otherwise have moved).
