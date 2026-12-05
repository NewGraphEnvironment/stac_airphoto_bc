## Outcome

The collection now covers the upper Wedzin Kwa (Morice) floodplain. That is the MORR group's own ff04 functional floodplain, 473.4 km², read from the `stac-floodplains-bc` item `morr_all_ff04`. The build adds 10,898 photos, taking the collection to 20,999 items. Every published frame is unchanged and was reused byte for byte. Publishing (sync, registration, v1.2.0) follows the merge.

That needed a third AOI type, `floodplain`:
- it reads one row of a layer from the item's asset on every run, and refuses bytes that do not match the item's `file:checksum`;
- it queries the catalogue by the outline's bounding box widened by 8 km, then cuts the result back to 8 km of the outline simplified at 30 m, because `st_buffer()` on the 115,132-vertex outline does not finish;
- it keeps a source record beside the centroid cache that must match in every field, or the cached centroids or DEM are refused before any AOI is fetched.

The plan review found something the issue's own measurement never exercised. The window holds 1963–64 `bc4xxx` film, for which no rotation is known, so 01 would have stopped on MORR after sizing every other AOI. The owner chose to withhold those frames as `no_rotation_rule` (81, all 1964); measuring the rolls is #60.

Review moved the design in two ways:
- **The source guard.** Round 1 showed the source record keyed the cache on the file's sha256, while one file holds every layer and both `in_wsg` rows. Round 2 found that the withholding rule, written in round 1's fix pass, keyed on a selection label rather than on publication, and that the DEM was unchecked.
- **The claims.** The docs' claims took four more rounds. They kept stating a number about the wrong population: 01's selection as the collection's count, and one AOI's rolls as "every other series".

## Measurement

- **Window and selection** (pipeline `fcad261a0c57`, fly 0.24.2).
  - The bbox query returned 26,200 frames, cut to 17,691 within 8 km (the staged window had 17,557; 134 are new, 0 gone), plus 868 roll neighbours.
  - 01 selects 12,554: 11,452 by footprint and 1,102 because already published. 1,654 are already published, all as Neexdzii Kwa frames.
  - Rejected: 81 `no_rotation_rule`, 503 `no_thumbnail_url`, 4,552 `footprint_misses_aoi`, 1 `no_bearing`.
  - 2 are `georef_failed` (2013 digital `bcd13305` frames 100–101, sized from an inferred format).
  - So 10,898 are new.
- **Against expectations.** The issue predicted 11,533 and 552, counting footprint overlap only. The plan review corrected this for the union rule to about 12,635 and 1,654. The build gave 12,554 (81 withheld) and 1,654.
- **Nothing published moved.**
  - The four published AOIs' windows have identical digests and bearings.
  - The 3,083 in-window frames shared by MORR and Neexdzii Kwa agree on both.
  - 02 rewrote none of the 10,101 published GeoTIFFs (by mtime).
  - 03 rewrote all 10,101 COGs byte-identical (sha256).
  - The 10,101 item JSONs are byte-identical to the bucket's own copies.
  - `stac_validate.py` passes 20,999 of 20,999.
- **Time, wall clock on the build machine:**
  - 01 took 26.7 min, then failed on a transient cluster start; the retry took 43.7 min, including MORR's cold queries and DEM;
  - 02: 31.7 min;
  - 03: 23.3 min on 8 workers;
  - 05: 8.2 min.
- **Wrong turns kept.**
  - The first 01 run died on se_b's thumbnail fetch, when `future` could not start its workers.
  - The staged caches collided on one filename when moved aside.
  - The first gate script assumed pandas.
  - The docs stated 10,900 new beside 20,999 total, which does not add up, until round 4.

## Evidence

- Build logs (gitignored): `data/logs/rebuild54/*`
- Render check: `data/logs/render/20261205T045018Z`
- Pre-build snapshot (windows, ledgers, manifest, item JSON, COG sha256) and the staged caches: `data/_pre54/`
- Reviews in this directory:
  - `review-plan.md`;
  - `review-round1.md` to `review-round6.md`;
  - `review-verdict.md`: 6 rounds, ended by enumeration.

## Owed

- After the publish (it moves `pipeline_sha`): two error remedies still prescribe `FORCE_REFRESH = TRUE`, `scripts/03_cog.py:329-330` and `scripts/aoi.R:243` (pinned by `tests/test_aoi.R:604-606`); make them name the caches to delete (round 5)
- After the publish (it moves `pipeline_sha`): `scripts/georef_reuse-check.R:37` says `--n=20000` covers every selected frame; since #54 it takes `--n=30000` (round 4)
- Publish: back up the collection and item JSONs, `04_s3_upload.R`, `stacs register --mode drift`, `stacs verify`, `cog_render-compare.py --expect-same` on the named frames, tag **v1.2.0** once the sync publishes, re-run `06_catalogue_fetch.R`; mark #54 done by hand afterwards

Closed by: the pull request for branch 54-add-the-morr-ff04-floodplain-upper-wedzi
