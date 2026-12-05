# Findings — 06_catalogue_fetch.R fails when a batch has no ground_sample_distance (#62)

## Issue context

## Problem

`scripts/06_catalogue_fetch.R` stops after its last batch when one batch of 500 catalogue rows carries no `GROUND_SAMPLE_DISTANCE` at all:

```
Error in `dplyr::bind_rows()`:
! Can't combine `..4$ground_sample_distance` <integer> and `..5$ground_sample_distance` <character>.
```

`bcdata::collect()` returns a column whose values are all missing as character, not numeric. With 10,101 published items every batch held at least one value. With the 20,999 items published in v1.2.0 (#54), batch 5 of 42 is all missing. Nothing is written, so `data/catalogue/published.parquet` keeps the 10,101-item snapshot from 2026-12-04.

## Why it matters

01 selects the union of footprint overlap and the published-id snapshot (`aoi_published_ids()`). Until the snapshot is refreshed, the next 01 for `neexdzii_kwa` misses the 776 MORR frames it should take with basis `published` (CLAUDE.md, Current State). The backfill reads the same file.

## Fix

Coerce each batch's columns to one type before `bind_rows()`. Either cast the numeric catalogue columns right after `collect()` (`ground_sample_distance` and any other column a batch can return empty), or bind with the types taken from a batch that has values. Re-run `06_catalogue_fetch.R` and check it reconciles 20,999 ids.

The change is under `scripts/`, so it moves `pipeline_sha`. That is fine now that v1.2.0 is published: the next build re-runs 01–05 anyway.

Relates to #54 (its checklist re-runs 06 after the publish)


## Same PR: two edits owed since #54

Both wait only on a `scripts/` commit after the v1.2.0 publish, which this fix is:
- [ ] Two error remedies still prescribe `FORCE_REFRESH = TRUE`, `scripts/03_cog.py:329-330` and `scripts/aoi.R:243` (pinned by `tests/test_aoi.R:604-606`). Make them name the caches to delete; `FORCE_REFRESH` edits a tracked script and dirties `pipeline_sha`.
- [ ] `scripts/georef_reuse-check.R:37` says `--n=20000` covers every selected frame; since #54 it takes `--n=30000`.


## Plan

Decided 2026-12-05: this issue and #65 ship in **one PR**, planned from here (`/planning-init 62`). Both change `scripts/` and docs, so `pipeline_sha` moves once. The PR closes both. Once 06 has re-run and reconciled 20,999 ids, tick #54's last box and close it by hand.

Also in the same PR (decided 2026-12-05, option B of #52's provenance work):
- [ ] 02 records each source JPG's **sha256** (lowercase hex, crate's hash) in `data/raw/georef/manifest.csv`, beside `source_md5`, computed from the bytes it warps.
- [ ] Fill the column for the 20,999 existing rows from the JPGs on disk, only where the file's md5 matches the row's `source_md5` (all 20,999 matched on 2026-12-05). Never re-download for this.
- [ ] A row whose md5 does not match gets no sha256 and is reported, not refused.
- [ ] 03 and 05 tolerate the new column. Nothing published changes: no item field, no COG tag. So the PR needs no publish; the next build re-runs 01–05 because `pipeline_sha` moves.
- [ ] A broken source file (empty, not a JPEG, an error page) is refused for use and named.



## #65 (ships in this PR)

**If done:** the docs stop stating figures measured before #54 as if they described the whole collection, and two small gaps the #54 review left are closed. **If never:** a reader takes a figure for 10,000 frames as true of 21,000, or follows a remedy that leaves 03 refusing.

Left by the #54 review rounds (none blocking):
- `CLAUDE.md`, caching section: "pass it only with explicit ids" leaves out that 03 then refuses mixed `pipeline_sha` until those ids are re-run with 01 on a clean tree.
- `CLAUDE.md`, rotation table: `bc[6-9]xxx` is loose (the rule's regex takes 3+ digits), and "a guess is a quarter turn" ignores the one measured 180 (`bc5688`).
- Dated measurements that read as whole-collection figures:
  - README "1,775 of 9,976";
  - CLAUDE.md "~11 min for 10,100 frames" for `cog_rewrite-check.py`, which now covers 20,999;
  - CLAUDE.md "249/9,990" missing thumbnails, which is Neexdzii Kwa's count, unlabelled.
  Each should carry its date and population, or be re-measured.
- `scripts/00_review_samples.R` resolves `morr_ff04` live but never calls `aoi_source_check()`. Its output feeds nothing downstream, so this is consistency only.
- `georef_reuse-check.R` and `georef_parallel-check.R` iterate every registered AOI, so footprinting the MORR window adds roughly 20-30 min to the reuse check at each fly bump. Worth a note in CLAUDE.md's fly-bump procedure, or an AOI argument.

The `scripts/` items move `pipeline_sha`; v1.2.0 is published, so that is now harmless.


## Plan

Decided 2026-12-05: ships in the same PR as #62, planned from #62 (`/planning-init 62`). That PR closes this issue.


## Exploration, 2026-12-05

- `aoi_match_types(x, ref)` (`scripts/aoi.R`) casts a WFS batch to a reference frame's types and aborts on a cast that drops a value; 01 uses it with the centroid cache as reference. 06 has no cache.
- The current snapshot (10,101 rows, 29 columns) types `ground_sample_distance` as integer, with 2,183 NA.
- `aoi_georef_manifest_read()` is strict by column name; Python `load_manifest()` (`scripts/centroids.py`) only requires its keys, so 03 and 05 already read an extra column.
- Every one of the 20,999 manifest sources on the build machine exists, is non-empty, begins `FF D8 FF` and ends `FF D9` (probe 2026-12-05).

## Phase 1: 06 re-run, 2026-12-05

`Rscript scripts/06_catalogue_fetch.R` on the branch: 20,999 published ids, 42 batches, every batch whole, 20,999 rows x 29 columns written. Every column has the class it had in the 10,101-row snapshot (`ground_sample_distance` integer). Batch 5 (all-null `ground_sample_distance`) bound.

- `georef_metadata_ind` x `patb_georef_url` over 20,999: N 17,008 / Y 3,991, off-diagonal 0, neither Y nor N 0.
- NA counts: `ground_sample_distance` 4,312 (plus 473 zero sentinels), `flight_log_url` 4,482, `camera_calibration_url` 17,481, `patb_georef_url` 17,008, `se_anno_cad_data` 20,999.
- The old `bind_rows()` refuses the two-batch fixture ("Can't combine ... <integer> and ... <character>"); the integer/double rule removed, the suite aborts.

## Phase 4: backfill, 2026-12-05

`Rscript scripts/georef_manifest-migrate.R` on the build machine, 1 min 34 s: 20,999 rows, `source_sha256` filled on 20,999, blank on 0 (fly_version 0.19.0 x 9,828, 0.24.2 x 11,171). A second run reports the manifest current. 20 seeded rows (seed 62) match `/usr/bin/shasum -a 256`; all 20,999 are 64 lower-case hex.

The first run wrote `footprint_bearing` through `as.numeric()`, and readr's round trip moved the last digit on 2,005 rows (at most 2.8e-14). The strict read-back passed, since it compares bearings with `all.equal()`, and the reuse key rounds to 6 decimals. The old columns should still come out as they went in, so the script now writes them as the text it read. The run was redone from `manifest.csv.pre62`, and `cut -d, -f1-10` of the result is byte-identical to it.

## Phase 5: figures re-measured, 2026-12-05

Over the 20,999 local item JSONs (v1.2.0): `georef_metadata` true 3,991, `patb_georef` 3,991, `camera_calibration` 3,518, `flight_log` 16,517. These agree with the 06 snapshot's non-null counts. The `patb_georef` hrefs name 14 distinct files. Ledger `no_thumbnail_url` counts: Neexdzii Kwa 249, `morr_ff04` 503, `se_a` 9, `se_b` 7, `se_c` 3.

## Errors Encountered

| Error | Resolution |
|-------|------------|
| Migration rewrote `footprint_bearing` text on 2,005 rows (float round trip) | Write the old columns as the text read; redo from `.pre62` |
| `rmarkdown::render()` from a scratch copy of README.Rmd cannot find `fig/` | Render in place with `output_dir` and `intermediates_dir` in scratch |
