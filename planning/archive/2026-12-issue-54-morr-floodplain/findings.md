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
| 01 run 1 stopped on se_b: `fly_fetch()` could not start its `future` multisession cluster ("6 of 6 workers failed to connect", connectTimeout 125 s), under a load average of about 6 | Transient. `neexdzii_kwa` and se_a had finished on this commit, so 01 was re-run for `se_b se_c morr_ff04` only (`data/logs/rebuild54/01_fetch_try1.log`) |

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

## The build, 01 (2026-12-05, pipeline `fcad261a0c57`, fly 0.24.2 `69b7b4c6afc3`)

- **Time.** The first run took 26.7 min for `neexdzii_kwa` and se_a, then stopped on se_b's thumbnail fetch (Errors table). The retry for `se_b se_c morr_ff04` took 43.7 min, including MORR's cold catalogue query, neighbour query, DEM crop and the sizing of 18,559 frames.
- **MORR window.**
  - The bbox query returned 26,200 frames, cut to 17,691 within 8 km, plus 868 roll neighbours.
  - Against the staged window (06:28 UTC on 2026-12-04): 134 frames only in the new one, 0 only in the staged.
  - Neighbour cache: 53,988 rows on 220 rolls.
- **MORR selection.**
  - 12,554 selected: 11,452 by footprint, 1,102 because already published.
  - Of the 12,554, 1,654 are already published (all of them also selected by `neexdzii_kwa`) and 10,900 are new.
  - Rejected: 4,552 `footprint_misses_aoi`, 503 `no_thumbnail_url`, 81 `no_rotation_rule`, 1 `no_bearing`.
  - Selected years 1968–2019: the 1964 frames that reach the floodplain are all withheld.
  - Footprint basis 7,391 colour film, 3,737 BW film, 1,424 digital, 2 inferred; height source 11,108 reported, 18 implausible, 4 corrected unit slip.
- **The withheld frames.** 81 `no_rotation_rule`, all on four 1964 rolls: `bc4261` 28, `bc4262` 28, `bc4269` 15, `bc4277` 10. The fifth 1964 roll, `bc4260`, does not reach the floodplain. Filed as #60.
- **Against the plan review's estimate.** 12,635 selected and 1,654 shared were expected. The selection is 12,554, which is 81 fewer, the withheld frames. The 1,654 holds.
- **Collection.** 21,001 unique selected ids across the five AOIs, up from 10,101, with no published frame left unselected.
- **Gate before 02** (`data/logs/rebuild54/gate.log`):
  - 03's `load_windows()` and `run_constants()` agree over 30,303 frames, on one fly and one commit;
  - morr_ff04 × neexdzii_kwa: 3,083 shared in-window frames, 0 differ on digest or bearing;
  - se_a × se_b: 669 shared, 0 differ;
  - every row of the four published windows has an unchanged digest and bearing against `data/_pre54/window`.
- **The published AOIs' ledgers** select what they did (9,825, 173, 171, 102), but are not byte-identical CSVs. The window parquets hold identical bearings. The CSVs print some of the same doubles with a different last digit, so this is a writer difference, not a change, and 02's reuse rule rounds bearings to 6 places.
- The whole-window `clash` check (film by `media`, GSD-sized by fly) did not stop 01 on any AOI: 0 frames.

## The build, 02 (2026-12-05)

- **Time and counts.** 31.7 min. Every published AOI reused all its frames: 9,825, 173, 171 and 102, with 0 to write. MORR reused 1,654 and wrote 10,900 (log lines `georeferencing ... reused, ... to write`).
- **By mtime against a stamp touched before the run:** 20,999 GeoTIFFs, 10,898 newer than the stamp, and 0 of them a published frame's (against the stems of the 10,101 snapshot items). So no published GeoTIFF was rewritten.
- **Two frames failed** (`georef_failed`): `2073143` and `2073144`, frames 100 and 101 of 2013 digital roll `bcd13305`. fly sized both from an inferred format (`width_source` `focal_length=92`, basis `inferred_format`), while frames 099 and 102 on the same roll size from the camera calibration `121201_2011`; then fly could not warp them. Not published. The collection is therefore 21,001 − 2 = 20,999.

## The build, 03 and 05 (2026-12-05)

- **03, 23.3 min on 8 workers.** 10,898 COGs written and 10,101 unchanged, with 0 refused. 03 announced the 10,101 as reused from an earlier fly or pipeline, so they had to come out unchanged. All 10,101 old COGs are byte-identical to `data/_pre54/cog_sha256.txt`; 10,898 are new.
- **05 `--require-all-published`, 8.2 min.** 20,999 items, 0 published items not rebuilt, and the collection goes from 10,101 to 20,999 links. Overall bbox [-128.153, 48.961, -115.834, 54.736]; temporal extent 1967-07-11 to 2019-09-18, unchanged at the start because MORR's earliest selected frame is 1968. `stac_validate.py`: 20,999 of 20,999 pass.
- **Item JSON.** All 10,101 pre-existing item JSONs are byte-identical to `data/_pre54/stac` and to the bucket's own copies (downloaded read-only, all 10,101 compared). So the sync changes only the collection and adds 10,898 items.
- **Render check** (`data/logs/render/20261205T045018Z`).
  - Drawn: two new MORR assumed-by-series BW film frames (837966, 700414), two colour (1094827, 83258), one on `bc5710` (a reviewed roll; MORR has no new frame on a 1975–76 "review each" roll), two digital (2069987, 2069764) and two shared (2328136, 195243).
  - The new frames are reported "not yet published" (HTTP 403), as expected. Their local renders have binary alpha with transparent fill, and two viewed by eye look clean.
  - The shared frames, plus the four seeded spot-check frames, are byte-identical to the bucket at full resolution and every overview level.
  - Orientation of an assumed rotation is not something a thumbnail alone shows. The rule it follows (90° for every series from `bc7xxx` on) agrees with all 53 measured rolls of those series.

## Code-check round 4 (`review-round4.md`, branch, claims)

58 claims were listed. Six findings, all claims and no code defects:
- `no_rotation_rule` was missing from the reasons list in `scripts/README.md`.
- "Every other series → 90" in CLAUDE.md was false: only `bc[6-9]xxx`, `bcb` and `bcc` take 90.
- `georef_reuse-check.R:37` still says `--n=20000` covers everything. That file is in `scripts/` and moves `pipeline_sha`, so it is owed after the publish.
- 12,554 selected was written beside "10,900 new, 20,999 total". 10,101 + 10,900 = 21,001: two of the 10,900 are `georef_failed`, so 10,898 are new.
- The live-asset dependency held only for runs that include `morr_ff04`.
- Stale copies:
  - the README's rotation sentence was fixed;
  - the `FORCE_REFRESH` advice in `scripts/README.md` was qualified;
  - dated measurements elsewhere (`1,775 of 9,976`, `249/9,990`, `~11 min`) predate #54 and are left.

## Code-check round 5 (`review-round5.md`, branch, claims), defects inside round 4's fixes

- **Mechanism.** Each wrong claim took its number or set from the artifact nearest to hand and stated it about another population: 01's selection as the collection, MORR's rolls as "every other series", the default run as every run. And a changed fact kept its old form in its copies. The enumeration, about 55 claims, reconciles every number: the union of the five ledgers' `selected` ids equals the collection's 20,999 links.
- **Fixed:**
  - NEWS claimed the report lists the 81 withheld frames; it counts them, and #60 names the rolls.
  - CLAUDE.md's live-asset sentence was found wrong a second time, so it was cut back to the 01 claim alone rather than reworded again.
- **Deferred** (scripts/, after the publish): two error remedies prescribing `FORCE_REFRESH`.
- **Home-directory paths** in two committed review files were made repo-relative. History was not rewritten: the same path already appears in four files published on `main`, and a rebase would change `fcad261`, the `pipeline_sha` every new item and COG names.

## Code-check round 6 (`review-round6.md`, branch, terminal enumeration)

51 claims were enumerated, with population and evidence. Round 5's two rewrites hold. Two claims were wrong, neither inside a previous fix, and both are fixed:
- "`FORCE_REFRESH` … re-queries every AOI" contradicted CLAUDE.md's own caching line; it re-queries the AOIs the run names. It now gives the reason that settles it: the source check runs under `FORCE_REFRESH` too.
- The ticked note on `neexdzii_kwa`'s growth after the publish had never been written. Measured: 776 new MORR frames are `footprint_misses_aoi` in its ledger, so the next 01 takes it from 9,825 to 10,601, and the overlap from 1,654 to 2,430. Written into CLAUDE.md.
- #60's table was corrected from the staged cache to the built window (`bc4269` 29, total 154).
