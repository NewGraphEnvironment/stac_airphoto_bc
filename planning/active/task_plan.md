# Task: Add the MORR ff04 floodplain (upper Wedzin Kwa): ~11,500 photos, ~11,000 new (#54)

Add the historic airphotos whose footprints touch the upper Wedzin Kwa (Morice) floodplain, using the **ff04** (functional floodplain) delineation that stac-floodplains-bc publishes for the MORR watershed group.

## Context

#54 adds the historic air photos whose footprints touch the MORR group's ff04 functional floodplain (473.4 km², `in_wsg == TRUE` row of layer `all_ff04` in the `floodplain` asset of item `morr_all_ff04`, collection `stac-floodplains-bc`). The issue measured 11,533 selectable frames, 552 already published under `neexdzii_kwa` and 10,981 new. That roughly doubles the collection, from 10,101 items to about 21,100. Both prerequisites are closed and published: #55 (parallel 02/03) and #53 (reuse across a fly bump, v1.1.0). The installed fly is 0.24.2 (`69b7b4c6`), the fly #53 built on.

What the code lacks today (read 2026-12-04 at `fd64f62`):
- `aoi_registry()` / `aoi_resolve()` (`scripts/aoi.R:1064-1127`) know only `watershed` and `bbox`.
- `01_fetch.R:56` queries the WFS with `sf::st_buffer(aoi, 8000)`. On the 115,132-vertex outline that ran 30 min and used 17 GB without finishing.
- `aoi_dem()` hands `aoi_resolve(id)` to `flooded::fl_dem_aoi()`, which calls `sf::st_buffer()` on it (18 km). Same trap.
- `03_cog.py::run_constants()` refuses windows built at different `pipeline_sha`, so after the code commit 01 has to run for **every** AOI. #53's reuse rule then keeps all 10,101 published GeoTIFFs: committed tree, and fly pairs already checked.
- The item's asset carries `file:checksum` (sha256 multihash) and `file:size`, so a download can be verified against what the producer listed.

## Decided at the gate

Approved by the owner at the plan gate, 2026-12-04.

- **Owner, 2026-12-04, in the issue body:** AOI `morr_ff04` is the `in_wsg == TRUE` row; the floodplain is read live from the asset on each run, its sha256 recorded, and no copy kept in the repo; it builds after #55 and #53; MORR is published as its own catalogue version.
- **Mechanism (decided here):**
  - **Type `floodplain`.** The registry entry holds the API item URL, the asset key, the layer and the `in_wsg` filter. `aoi_resolve()` downloads the asset to a tempfile with curl (refusing anything but HTTP 200) and refuses bytes whose sha256 does not match the item's `file:checksum`. It then reads the layer and refuses unless exactly one row has `in_wsg == TRUE`. The verified sha256 travels on the polygon as a `source_sha256` column.
  - **The 8 km window, floodplain type only.** A WFS `INTERSECTS` query on the AOI's bounding box buffered by 8 km (a 5-vertex polygon), then `st_is_within_distance(centroids, st_simplify(aoi, dTolerance = 30), 8000)`. This is the issue's method, and it differs from a true buffer only within 30 m of the 8 km line. Candidacy still intersects footprints with the **full** outline. `watershed` and `bbox` AOIs keep today's path, so their windows do not move.
  - **DEM for a floodplain AOI** is built from the AOI's bounding-box polygon. Its buffered extent contains the buffered outline's, so the crop is a superset, and it is instant.
  - **The sha256 is recorded in two places.** One is a sidecar beside the centroid cache (`data/centroids/<id>.source.json`: item, href, sha256, read time). The other is a "Source" line in `data/reports/<id>.md`, which is tracked. A centroid cache whose sidecar is missing, or names another sha256, is refused, with the remedy (delete the caches or `FORCE_REFRESH`). So a republished floodplain stops the run as a changed input.
  - **Cold path, not the staged caches.** The caches staged on 2026-12-04 have no sidecar. They are moved to `data/_pre54/staged/` and 01 rebuilds centroids, neighbours and DEM through the new code. The staged window is then the reference: the frame-id difference is reported, and it is expected to be only frames at the 8 km line plus catalogue changes since 06:28 UTC.
  - **Label:** "Upper Wedzin Kwa (Morice) floodplain".
- **1963–64 `bc4xxx` film is withheld** (owner, 2026-12-04, asked mid-build after the plan review found it). No roll of the series has been measured and `aoi_rotation_default()` has no rule for it. 01 would have stopped on the first selected one: 153 frames with thumbnails on five 1964 rolls. A footprint-selected film frame with no rotation is now `no_rotation_rule`, counted in the report and not published. A frame already published still stops the run. An issue to measure the rolls is filed at the end.
- **Plan review folded in** (`review-plan.md`, 2026-12-05):
  - the source record carries every input the cache depends on, and is keyed on the AOI type;
  - the remedy deletes all four caches instead of `FORCE_REFRESH`;
  - every AOI is resolved and checked before the first fetch;
  - the counts are corrected for the union rule;
  - 03's window-agreement check runs between 01 and 02;
  - the multi-round code check runs before the build.
- **"Recorded in the run provenance" is read as the source record and the tracked report**, not item or COG fields. A per-AOI value on a frame two AOIs share would make `load_windows()` refuse, and 05 keeps the first window row it reads.
- **Publish after the merge**, as #36, #47 and #53 did: the branch builds and proves locally, and the sync, registration and **v1.2.0** tag are owed after the merge. This publishes ~11,000 items and ~35 GB to the bucket, so approving this plan confirms that order.

## Phase 1: Tests first (failing), `tests/test_aoi.R`
- [x] Registry: `morr_ff04` is `type = "floodplain"` with item URL, asset, layer and `in_wsg` filter; `aoi_ids("morr_ff04")` accepts it
- [x] Checksum: `aoi_multihash_check()` (named `_ok` in the approved plan; it returns the digest or refuses, so `_check`) accepts a file whose sha256 matches a `1220…` multihash, and refuses a wrong digest or a non-sha256 prefix
- [x] Layer pick: on a tempdir gpkg fixture, exactly one `in_wsg` TRUE row is returned in EPSG:3005; zero or two TRUE rows refuse
- [x] Window filter: points 7,990 m and 8,010 m from a fixture polygon are kept and dropped. The query shape for a floodplain AOI is a 5-vertex polygon (never a buffer of the outline)
- [x] Cache guard: a centroid cache with no sidecar, or with another sha256, refuses; a matching one passes
- [x] Run `Rscript tests/test_aoi.R` and confirm the new assertions fail and the existing ones pass

## Phase 2: The floodplain AOI type (`scripts/aoi.R`, `scripts/01_fetch.R`)
- [x] `aoi.R`: `aoi_registry()` gains `morr_ff04`; `aoi_resolve()` gains the `floodplain` branch (`aoi_floodplain_read()`, `aoi_multihash_check()`); the registry header comment names the third type
- [x] `aoi.R`: `aoi_fetch_query_shape(aoi, id)` and `aoi_window_keep(raw, aoi, id)` (identity for the other types); `aoi_path()` kind `source`; `aoi_source_check()` / `aoi_source_write()`
- [x] `aoi.R`: `aoi_dem()` takes an optional already-resolved `aoi` (no second download) and, for a floodplain, uses its bounding-box polygon
- [x] `aoi.R`: `aoi_report_write()` adds the Source line where the AOI has one
- [x] `01_fetch.R`: query through the shape, filter the window, write the sidecar with the cache, refuse a cache whose source differs, refuse duplicate `airp_id` in the WFS result, pass `aoi` to `aoi_dem()`
- [x] `Rscript tests/test_aoi.R` passes, plus a live smoke test: `aoi_resolve("morr_ff04")` returns 473.4 km² with the asset's sha256
- [x] `no_rotation_rule` (owner's decision above): `aoi_reasons()`, the ledger rule in 01 (footprint-selected only), the report's reason text, a test
- [x] Round 1 and plan review fixes: source record fields and type key, remedy, pre-loop resolve and check, mutation-checked
- [x] `/code-check` (three-round floor) over the branch's code **before** Phase 3, committed clean. The build stamps this commit's `pipeline_sha`, and any later change to `scripts/` means re-running 01–05. The build starts only from a clean, committed tree

## Phase 3: Local build (nothing published)
- [x] Snapshot the pre-build state to `data/_pre54/`: windows, ledgers, manifest, `data/stac` item JSON sha256. Move the staged MORR caches to `data/_pre54/staged/`
- [x] `Rscript scripts/01_fetch.R` (every AOI, one commit). Record:
  - the MORR window, neighbours and selection, counted by unique id. Expected, from the plan review's measurement on the staged cache: about 12,635 selected (11,533 by footprint plus about 1,102 already published), about 1,654 shared with `neexdzii_kwa`, about 10,981 new less the withheld `bc4xxx`, and about 21,082 in the collection;
  - the frame-id difference from the staged window;
  - the time taken;
  - that `neexdzii_kwa`, se_a, se_b and se_c select exactly what they did before
- [x] **Gate before 02:** run 03's own `load_windows()` dry, which exits on any disagreement between windows over every shared in-window frame (about 3,083). Also diff `footprint_digest` and `footprint_bearing` over all of them. And diff `footprint_digest` of every `neexdzii_kwa` and se_* window row against `data/_pre54/window`, which must be 0. A disagreement stops here, before 02 can delete a published GeoTIFF
- [x] Count `no_rotation_rule` frames, and those that 01's whole-window `clash` check (film by media, GSD-sized) would stop on
- [x] `Rscript scripts/02_georef.R`, counted by unique path and mtime (02 logs reuse per AOI): every old GeoTIFF path has an unchanged mtime, about 10,981 new paths, failures counted and named
- [x] `uv run python scripts/03_cog.py`: 10,101 COGs unchanged byte for byte against `data/_pre54/cog_sha256.txt`, the new ones written, 0 refused
- [x] `uv run python scripts/05_stac_register.py --require-all-published`, then `uv run python scripts/stac_validate.py`. Every pre-existing item JSON is byte-identical to its bucket copy, and the collection's link count and extent (now from 1964) are reported
- [x] `uv run python scripts/cog_render-compare.py <ids>`: new MORR frames (film at `assumed_by_series`, `bc5xxx` 1975–76 "review each" frames, digital) viewed by eye, and shared frames byte-identical. Also add `data/reports/morr_ff04.md`

## Phase 4: Docs and issue
- [x] `README.Rmd`: area list, counts, photo badge, year range. Re-render `README.md`, `README.html` and `index.html`
- [x] `CLAUDE.md`: Current State with unique counts, Two regions → three, the registry's third type, the floodplain window method, the source guard and its remedy, the live-asset network dependency beside fwapg, the `FORCE_REFRESH` caveat, `no_rotation_rule`, the reuse-check `--n` note (`--n=30000` once MORR is in), and that after MORR is published the next 01 grows `neexdzii_kwa`'s published-union selection
- [x] `scripts/README.md` registry section and `README.Rmd`'s AOI list name the third type
- [x] `NEWS.md` `## Unreleased`: MORR added, the floodplain type and the new counts
- [x] Issue #54 body: tick the work done, add the measured counts and the decisions above

## Phase 5: Close-out
- [x] `/code-check branch` over what changed since the pre-build check (docs, report), 3-round floor. A fix in `scripts/` re-runs 01–05
- [x] File the issue to measure the `bc4xxx` rolls: #60
- [ ] `/planning-archive` (README with Measurement and Evidence), `/gh-pr-push`

## Owed at the end (reported, done after merge)
- [ ] After the publish (it moves `pipeline_sha`): two error remedies still prescribe `FORCE_REFRESH = TRUE`, `scripts/03_cog.py:329-330` and `scripts/aoi.R:243` (pinned by `tests/test_aoi.R:604-606`); make them name the caches to delete (round 5)
- [ ] After the publish (it moves `pipeline_sha`): `scripts/georef_reuse-check.R:37` says `--n=20000` covers every selected frame; since #54 it takes `--n=30000` (round 4)
- [ ] Publish: back up the collection and item JSONs, `04_s3_upload.R`, `stacs register --mode drift`, `stacs verify`, `cog_render-compare.py --expect-same` on the named frames, tag **v1.2.0** once the sync publishes, re-run `06_catalogue_fetch.R`; mark #54 done by hand afterwards

## Validation
- [x] Tests pass (`Rscript tests/test_aoi.R`; `uv run pytest`)
- [x] `/code-check` clean
- [x] PWF checkboxes match landed work
- [ ] `/planning-archive` on completion

How each change is proved:
- **The new type:** the guards are driven both ways by Phase 1, and the live smoke test shows area and sha256.
- **The window:** compared with the staged one.
- **Selection:** compared with the issue's counts.
- **No regression for published frames:**
  - the other AOIs' ledgers are unchanged;
  - 03 rewrites all 10,101 old COGs byte-identical;
  - every old item JSON is byte-identical to the bucket;
  - the render check shows shared frames identical.
- **Disk:** 241 GB free; the current ~90 GB for 10,101 frames suggests ~95 GB more.

