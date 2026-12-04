# Task: Rebuild on fly 0.24.1: 264 published Neexdzii Kwa frames face the wrong way at flight-line ends (#53)


Every published item was built on fly 0.19.0 (`processing:software` `{"fly": "0.19.0+0eeb977c3893"}`). fly is now 0.24.1. One change in between moves published frames: fly 0.20.0 ([fly#87](https://github.com/NewGraphEnvironment/fly/issues/87)) stopped turning **the last frame of a flight line** onto the jump to the next line, and takes the backward bearing instead. Those frames are published facing the turn, so their pictures are drawn rotated on the ground, by a median of about 90 degrees.

## Plan as approved (2026-12-04)

### Plan: Rebuild on fly 0.24.2 — reuse unchanged frames across a fly bump (#53, folds in #37)

## Context

Every published item was built on fly 0.19.0. fly 0.20.0 changed which bearing the last frame of a flight line takes, so 264 of the 9,824 published Neexdzii Kwa frames have footprints turned by a median of 89.7°. The owner chose option 1: rebuild **only** the frames whose footprint changed, plus `888782` (bcc432 196), which now newly reaches the AOI. Unchanged items keep `{"fly": "0.19.0+0eeb977c3893"}` and `processing:version` `e16dd5307f57`. That needs a lasting pipeline change: after a fly bump, a frame whose raster-shaping inputs are unchanged is reused, not regenerated, and it keeps the provenance it was written with. The rebuild targets fly 0.24.2 (released 2026-12-04, fly's DEM-read speedup): `fly_footprint(dem =)` reads the DEM through `rasterize()`, about ten times faster, and its NEWS says output is byte-identical. The owner asked to wait for that release. #37's check that the published-id snapshot is fresh is folded in.

What the code does today (read 2026-12-04, origin/main `2868c7b`):
- `aoi_georef_manifest_unvouch()` (`scripts/aoi.R:643`) regenerates a GeoTIFF when any of these changed: rotation, bearing, footprint digest, **fly_sha**, **pipeline_sha** or source md5. So a fly bump regenerates every frame, and so does any commit to `scripts/` (this branch included).
- `aoi_georef_manifest_merge()` (`aoi.R:675`) rewrites every row fly reports successful, and fly reports success for a GeoTIFF it reused. Once fly_sha leaves the reuse key, the merge would relabel a reused frame with the current run's fly: the defect #23 removed.
- `03_cog.py` `vouched()` refuses a GeoTIFF whose manifest fly_sha or pipeline_sha differs from the run. `frame_tags()` stamps `FLY_VERSION`, `FLY_SHA` and `PIPELINE_SHA` from the **window**. `run_constants()` makes the windows agree on one fly and one commit, and requires that commit to match the code.
- `05_stac_register.py` takes `processing:software` and `processing:version` from the window row (`airphoto_props.build_properties()`). `stac_validate.tags_disagree()` compares those properties with the COG tags.
- The manifest has `fly_sha` but no `fly_version`, so a reused frame's `FLY_VERSION` tag has no source.
- Local state: 10,100 GeoTIFFs, 10,100 COGs, and 10,100 manifest rows, all `0eeb977c3893` / `e16dd5307f57`. Installed fly is 0.24.1 (`90e37e4`).

## Decided at the gate

- Option 1, `888782` added, reuse at 02/03 (not 01), and both 03 guards kept. Owner, 2026-12-04, from the issue body.
- Rebuild on fly 0.24.2, the release with fly's DEM-read speedup. Owner, 2026-12-04, in chat (wait for that release).
- **Mechanism, decided in the plan:**
  - **02's reuse key** becomes rotation, bearing, footprint digest and source md5. fly_sha and pipeline_sha leave it; without that, any commit to `scripts/` would regenerate every frame and reuse would never happen. They stay in the manifest as the provenance of what wrote the file.
  - **What protects against a fly or 02 change that alters pixels without moving the footprint** is a standing check, `scripts/georef_reuse-check.R`, run after any fly bump or change to 02's fly call. It re-warps a seeded sample of whole rolls under the current fly into a temp dir and compares them with the GeoTIFFs on disk, as `georef_parallel-check.R` does. It compares pixels, transform, CRS and band/mask shape, and reports any difference in dataset tags.
  - **The manifest gains `fly_version`**, so 03 and 05 take a frame's provenance from the manifest, the record of what wrote the raster. Existing rows are filled once by `scripts/georef_manifest-migrate.R` from each COG's `FLY_VERSION` tag. It refuses unless the COG's `FLY_SHA` and `PIPELINE_SHA` tags equal the row's. The reader stays strict.
  - **03 tags each COG with its manifest row's provenance**, not the window's. A frame whose row differs from this run's (a reused one) must rewrite **byte-identical** to the COG already on disk, or 03 refuses. The refusal names the GeoTIFF paths to delete so 02 regenerates them. That covers "refuse a frame written in this run under anything else": a changed placement, tag or writer on a reused frame cannot ship under the old label. A frame written this run carries this run's fly and pipeline, as before.
  - **05 takes `processing:software` and `processing:version` from the manifest row**, through the same Python helper 03 uses, so `stac_validate.tags_disagree()` still compares two writers. `run_constants()` is unchanged: every window is re-sized on the one new fly.
  - **#37:** `aoi_published_check()` in `aoi.R` runs in `01_fetch.R` before the AOI loop. It downloads the live `collection.json` to a tempfile, not `fromJSON(url)`, and compares its item ids with `published.parquet`. Any difference, or a failed fetch, aborts and names `06_catalogue_fetch.R`.
  - The branch is named by hand, `53-rebuild-reuse-unchanged-frames`, since the issue title names 0.24.1. The issue title and body are updated to the new release.
- **Publish after the merge.** The branch rebuilds locally and proves the counts and byte-identity. The sync, registration, verify and the v1.1.0 tag are owed after the merge, as #36 and #47 did. Owner, 2026-12-04, at the gate.

## Phase 1: The new fly, and what it moves (measure before building)
- [x] Install fly v0.24.2 (first-party, `pak::pak("NewGraphEnvironment/fly@v0.24.2")`); check that `aoi_require_fly()` passes and `tests/test_aoi.R`'s footprint-column guard still passes
- [x] Write `scripts/georef_reuse-check.R`:
  - (1) Per AOI, footprint the whole window under the installed fly on the PSOCK cluster (`aoi_georef_footprint_job`), digest it (`aoi_footprint_digest`) and compare with the window's recorded `footprint_digest`. Writes the changed frames to a CSV; this is the issue's measurement, se_a, se_b and se_c included.
  - (2) On a seeded sample of whole rolls whose frames are unchanged, warp into a temp dir (`aoi_georef_jobs(dest_root = tmp, check = FALSE)`) and compare with the GeoTIFFs on disk. Exit 1 on any pixel, grid or mask difference.
  - Output goes to `data/logs/reuse/<stamp>/`.
- [x] (review 8) On success, record the pair of flies checked in `data/raw/georef/reuse_checked.csv`, which 02 requires before it reuses a GeoTIFF written by another fly; (review 14) compare `footprint_basis` and `height_source` beside the digest
- [x] Run it. Expect 264 published NK frames changed (measured on 0.24.1; 0.24.2 holds its footprint output to 0.24.1 byte for byte, so the count should match). Record se_a/b/c in `findings.md` and the issue body. **If the warp differs on unchanged frames, reuse is unsound: stop and put option 2 (rebuild everything) back to the owner.**

## Phase 2: Tests first (failing)
- [x] `tests/test_aoi.R`, unvouch:
  - a row that differs only in fly_sha or pipeline_sha is kept, and its file is not deleted;
  - a row that differs in rotation, bearing, footprint digest or source md5 is regenerated;
  - a file with no row is regenerated.
- [x] `tests/test_aoi.R`, merge:
  - a reused frame keeps its old row (fly_sha, fly_version, pipeline_sha);
  - a frame written this run gets the run's row;
  - a failed frame gets no row.
- [x] `tests/test_aoi.R`: the manifest reader takes the `fly_version` column and refuses the old schema; `aoi_published_check()` refuses on a missing id, an extra id or a failed fetch, and passes on equal sets (fetcher injected, no network).
- [x] `tests/test_cog.py`:
  - `vouched()` accepts a manifest row whose provenance differs from the run;
  - the tags carry the row's provenance;
  - a reused frame whose rewrite differs from the COG on disk, or has no COG on disk, is refused, and the message names the GeoTIFF;
  - a frame written this run still gets the run's provenance.
- [x] Python test for 05/`airphoto_props`: provenance comes from the manifest row, and an item with no manifest row is refused.

## Phase 3: 02 reuses unchanged frames (`scripts/aoi.R`, `scripts/02_georef.R`)
- [x] `aoi_georef_manifest_read()`: add `fly_version` to the schema; `aoi_georef_jobs()` writes `prov$fly_version` into `want`
- [x] `aoi_georef_manifest_unvouch()`: drop fly_sha and pipeline_sha from `same`, and return which paths are reused (the files that survive the unlink)
- [x] (review 5, 8) Reuse refused for a row whose pipeline_sha is `-dirty-` and not this run's, and for a GeoTIFF written by another fly with no passing reuse check recorded for that pair
- [x] `aoi_georef_manifest_merge()`: write rows only for frames written this run; reused frames keep theirs. 02 logs the reused and regenerated counts
- [x] `scripts/georef_manifest-migrate.R` (one-off, kept as a record): fills `fly_version` from each COG's tags, refuses on a mismatch of `FLY_SHA` or `PIPELINE_SHA` or a missing GeoTIFF or COG (review 6), and writes through `aoi_georef_manifest_write()`
- [x] Check `georef_parallel-check.R` still compares manifest rows correctly with the new column

## Phase 4: 03 and 05 take a frame's provenance from its manifest row
- [x] Python helper (in `airphoto_props.py` or `centroids.py`): read the manifest, and lay a frame's row provenance (`fly_version`, `fly_sha`, `pipeline_sha`) over its window row
- [x] `03_cog.py`:
  - `vouched()` drops the run-equality checks for fly and pipeline;
  - jobs carry the overlaid meta and a `reused` flag;
  - in `convert()`, a reused frame whose new bytes differ from the COG on disk, or that has no COG on disk, replaces nothing and returns `refused`; `main()` names every refused GeoTIFF after the run and exits 1 (review 2)
  - (review 4) `load_windows()` refuses two AOI windows that disagree on any field 03 tags
- [x] `cog_rewrite-check.py` and `cog_parallel-check.py` use the same overlaid meta, so they still describe 03's own call
- [x] `05_stac_register.py`: `build_properties()` is fed the overlaid meta; refuse a COG with no manifest row

## Phase 5: #37 — published snapshot is fresh before selection
- [x] `aoi_published_check()` in `aoi.R`, called once near the top of `01_fetch.R`; fails toward abort; ids derived as 06 derives them and compared as character (review 7)

## Phase 6: Local rebuild (nothing published)

Starts only after the last `scripts/` or `data-raw/` commit (review 11), so the `/code-check branch` rounds run before it and Phase 7 touches markdown only. A code fix after it means re-running from 01.

- [x] Snapshot `data/window`, `data/select`, the manifest and the `data/stac` item JSONs to `data/_pre53/`
- [x] `06_catalogue_fetch.R` not re-run: the live collection and the snapshot held the same 10,100 ids (`aoi_live_item_ids()` against `aoi_published_ids()`, 2026-12-04), and 01's new guard re-checks it. Migration run: 10,100 rows → `0.19.0`
- [x] `georef_reuse-check.R --n=20000` on the final code: every unchanged frame re-warped, not a sample (review 8), which records the fly pair
- [x] `01_fetch.R` for all four AOIs; diff the windows' `footprint_digest` against `_pre53`, which must equal Phase 1's lists; `888782` selected
- [x] `02_georef.R`: regenerated equals changed plus new, and the rest are reused. Count across the whole run (review 15) and confirm by mtime (the cold-path rule), not by the log alone
- [x] `03_cog.py`: written equals regenerated, and the rest unchanged
- [x] `05_stac_register.py --require-all-published`, then `stac_validate.py`. Diff item JSON against `_pre53`: only the rebuilt items and the new one differ
- [x] `cog_render-compare.py <turned ids…>` (shows the turn) and `--expect-same` on a sample of reused ids

## Phase 7: Docs and issue
- [x] `CLAUDE.md`:
  - Current State (fly versions on the catalogue);
  - the caching line (reuse key);
  - a "fly bump" procedure: install, then `georef_reuse-check.R` (whose warp verdict is keyed on the manifest's digest, so the order matters only for its footprint report; review round 3), then 01 for every AOI, then 02, 03 and 05;
  - Build properties: provenance comes from the manifest, so it can differ per item.
- [x] `scripts/README.md` and the `stac_validate.py` docstrings (review 3); CLAUDE.md also says a lock or 03 change that moves COG bytes regenerates reused frames, and that a change to 02's `fly_georef()` call means deleting the GeoTIFFs or running the reuse check (review 8, 9)
- [x] `NEWS.md` `## Unreleased` entry with the measured counts
- [x] Issue #53: retitle to the new fly, tick tasks, and record se_a/b/c and the decisions; #37 closes with the PR

## Owed at the end (reported, done after merge)
- [ ] Publish: back up the item JSONs, run `04_s3_upload.R`, `stacs register --mode drift`, `stacs verify`, `cog_render-compare.py --expect-same`, tag v1.1.0 once the sync publishes, then re-run `06_catalogue_fetch.R` (10,101 items; review 7); mark #53 done by hand afterwards

## Validation
- [x] Plan review folded (`review-plan.md`)
- [x] `Rscript tests/test_aoi.R` and `uv run pytest` pass
- [x] `georef_reuse-check.R` passes on the new fly; `georef_parallel-check.R` and `cog_parallel-check.py` still pass
- [x] `/code-check branch` clean: 8 rounds, ended by enumeration (`review-verdict.md`)
- [x] PWF checkboxes match landed work; `/planning-archive`

Verification of the outcome:
- the counts in Phase 6 (regenerated = written = changed + new);
- item JSON differs from `_pre53` only on those items;
- `stac_validate.py` passes on all items;
- the render check is byte-identical on reused frames.

