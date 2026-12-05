# Task: 06_catalogue_fetch.R fails when a batch has no ground_sample_distance (#62), with #65

`scripts/06_catalogue_fetch.R` stops after its last batch when one batch of 500 catalogue rows carries no `GROUND_SAMPLE_DISTANCE` at all (`bind_rows()`: integer vs character). `bcdata::collect()` returns a column whose values are all missing as character. With the 20,999 items published in v1.2.0 (#54), batch 5 of 42 is all missing, so `data/catalogue/published.parquet` keeps the 10,101-item snapshot of 2026-12-04, and the next 01 for `neexdzii_kwa` misses the 776 MORR frames it should take with basis `published`.

The same PR carries #62's two edits owed since #54, the source-sha256 column decided for #52 (option B), and #65's loose ends. It closes #62 and #65.

## Context

- `06_catalogue_fetch.R` aborts at `bind_rows()` once a batch of 500 has no `ground_sample_distance` value: the WFS returns an all-null column as character. Over 20,999 ids, batch 5 of 42 hits this, so `data/catalogue/published.parquet` is still the 10,101-id snapshot. Until it is refreshed, the next 01 for `neexdzii_kwa` misses 776 MORR frames that should carry basis `published`.
- #52 (receipts) needs each source JPG's sha256, recorded in the georef manifest by 02. The decision was option B on 2026-12-05.
- Small edits owed since #54: two remedies that prescribe `FORCE_REFRESH`, the reuse check's `--n`, and #65's dated figures and doc lines. They all change `scripts/` and docs, so `pipeline_sha` moves only once.

## What exploration found

- **The type fix is already in the repo.** `aoi_match_types(x, ref)` (`scripts/aoi.R:1052`) casts a batch to a reference frame's types and aborts if the cast would drop a value. 01 uses it for roll neighbours, with the centroid cache as the reference. 06 has no cache, so the reference has to come from the batches themselves.
- **The manifest reader is strict by name.** `aoi_georef_manifest_read()` (`aoi.R:450`) refuses any other column set and names `georef_manifest-migrate.R` as the remedy. A new column therefore needs a migration step. The Python `load_manifest()` (`scripts/centroids.py:93`) only requires its keys to be present, so 03 and 05 already accept an extra column. Tests will pin that.
- **Where md5 is computed today.** `aoi.R:696`, in the `want` rows of the georef prepare step, which `aoi_georef_manifest_unvouch()` compares (`:749`).
- **The thumbnails on disk.** Probed on the build machine 2026-12-05: all 20,999 manifest sources exist and none is empty. Every one starts with JPEG SOI `FF D8 FF` and ends with EOI `FF D9`. A check on both markers therefore refuses no good file and catches a truncated download.
- crate wants `sha256` as exactly 64 lower-case hex digits (its receipt contract).

## Decided at the gate

Approved by the owner at the plan gate, 2026-12-05. Mechanism forks decided in the plan:

- **06's reference types.** For each column, the class seen in the batches where that column holds a value. If both integer and double appear, the column becomes double. Any other mix aborts and names the column. Every batch is then passed through `aoi_match_types()` against that reference. A column that is null in every batch stays as it is. Why: 06 must run with no cache, and an integer batch beside a 12.5 batch must not be truncated.
- **Column name `source_sha256`**, placed after `source_md5`, lower-case hex. It follows `source_md5`. The reuse key stays md5: sha256 is recorded for #52 and keys nothing.
- **Both hashes come from one `readBin` of the file**, in a new `aoi_source_hashes(paths)`, so md5 and sha256 always describe the same bytes.
- **A broken source refuses the 02 run before anything of that AOI is deleted or warped** (per AOI: review finding 12). 01 catches it first, after download (review finding 5). Broken means missing, empty, no SOI, or no EOI. The refusal names every such path and the remedy: delete it and re-run 01, whose `fly_fetch(overwrite = FALSE)` downloads it again. This follows the repo's refuse-by-name pattern.
- **The backfill extends `georef_manifest-migrate.R`** as its second step. It leaves `fly_version` (#53) alone and keeps the old file as `manifest.csv.pre62`. A row whose md5 does not match, or whose source is missing or broken, gets a blank sha256 and is reported, never refused. Nothing is re-downloaded.
- **The README's "1,775 of 9,976" loses its count**, because readme.md keeps counts of published things out of a README. CLAUDE.md's figures are re-measured over 20,999, dated, and their population named.
- **The reuse check's cost per AOI** gets a note in CLAUDE.md's fly-bump procedure, not an AOI argument. A fly bump has to check every AOI anyway.

## Phase 1: 06 binds batches of mixed types (#62)
- [x] `aoi_catalogue_ref_types(rows)` in `scripts/aoi.R` (the reference rule above). 06 binds `lapply(rows, aoi_match_types, ref)`
- [x] `tests/test_aoi.R`: the exact failing shape (an integer batch beside an all-NA character batch) binds to integer. Integer beside double gives double, with 12.5 kept. A conflict such as Date beside integer aborts and names the column. Restore the old `bind_rows()` and check the first case goes red
- [x] Re-run `Rscript scripts/06_catalogue_fetch.R`. It must reconcile 20,999 ids. Record the cross-tab and the per-column NA counts in findings
- [x] Tick #54's "Re-run 06" box, with the count

## Phase 2: remedies that prescribe FORCE_REFRESH, and the reuse check's --n (#62)
- [x] `scripts/aoi.R:243` and `scripts/03_cog.py:329-330`: name the caches to delete (`data/centroids/<id>.parquet`, `data/neighbours/<id>.parquet`), not `FORCE_REFRESH`
- [x] `tests/test_aoi.R:604-606`: pin the cache path in place of `FORCE_REFRESH` (and `tests/test_cog.py` pins 03's remedy)
- [x] `scripts/georef_reuse-check.R:37`: `--n` above the selection, `--n=30000` since #54 (about 21,000 selected)

## Phase 3: 02 records each source's sha256 and refuses a broken source (#62, for #52)
- [x] `aoi_source_hashes(paths)` in `aoi.R`: md5 and sha256 from one read, plus the broken-file refusal, naming every path and the remedy
- [x] The prepare step (`aoi.R:696`) writes `source_md5` and `source_sha256` from it. `aoi_georef_manifest_read()`'s `empty` gains `source_sha256`, and its error names the migrate step
- [x] `tests/test_aoi.R`: update the row builders (`:783-890`) and the header (`:936`). Check sha256 against an independent value (`openssl::sha256` on a fixture, or a fixed vector). Test each refusal (missing, empty, error-page HTML, truncated JPEG) and that a good JPEG passes. Show a pre-#62 manifest is refused with the migrate remedy
- [x] `tests/test_cog.py`: a manifest carrying `source_sha256` loads, and `vouched()`, `with_provenance()` and `cog_meta()` give the same result as without it
- [x] `Rscript scripts/georef_parallel-check.R --n=50`: serial and parallel manifest rows stay byte-identical with the new column (206 of 206, `data/logs/parallel/20261205T173901Z-georef`). This proves the parallel path is unaffected, not the hash: review finding 20
- [x] Plan review folded in (`review-plan.md`): `aoi_source_inspect()` split from the refusal; 01 deletes a broken download and ledgers it `fetch_failed` (`aoi_fetch_drop_broken()`), leaving 02's refusal as a backstop; `aoi_catalogue_bind()` is called by both 06 and the test; 06 refuses a snapshot whose column classes moved (`aoi_catalogue_check_types()`); fixed md5 and sha256 vectors; a merge test for a reused row's sha256. Each new guard is mutation-checked

## Phase 4: backfill the 20,999 existing rows (#62)
- [x] `georef_manifest-migrate.R` gains the sha256 step (`aoi_georef_manifest_add_sha256()`, unit-tested for match, mismatch, missing, broken and idempotent). Each missing step runs in turn and the file is written once. It reads back through the strict reader, and every old column must match the old file as text
- [x] Run it on the build machine. Expect 20,999 filled and 0 reported. Spot-check 20 seeded rows with `shasum -a 256`, a separate implementation. Done 2026-12-05: 20,999 filled, 0 blank, 20 of 20 match `shasum`, the old ten columns byte-identical to `manifest.csv.pre62` (after the bearing fix in findings)
- [x] `uv run python scripts/05_stac_register.py --out <scratch>` over the migrated manifest, compared with `data/stac`: item JSON unchanged, so nothing published moves. 05 has no `pipeline_sha` check (review finding 15), so it runs from the branch. Done 2026-12-05: 20,999 items valid, 21,000 JSON (items + collection) byte-identical to `data/stac`

## Phase 5: #65's loose ends and docs
- [x] `scripts/00_review_samples.R`: call `aoi_source_check()` for each AOI it resolves, as 01 does (`01_fetch.R:48`)
- [x] CLAUDE.md edits:
  - the `FORCE_REFRESH` sentence names the clean-tree re-run 03 then needs;
  - the rotation table says `bc` + `[6-9]` + 3 or more digits;
  - "a quarter turn" becomes "90° or 180° (`bc5688`)";
  - the fly-bump procedure gets the MORR footprinting cost;
  - the cog_rewrite-check timing is labelled with its date and its 10,100-frame population;
  - "249/9,990" is re-measured from the ledgers or labelled as Neexdzii Kwa's, with its date;
  - "1,775 of 9,976" (lines 361-362) is re-measured over the 20,999 local item JSONs, dated
- [x] README line 100: drop the count (in `README.Rmd`; README.md re-rendered, and index.html takes the rendered paragraph only, since its htmlwidget id churns on every render)
- [x] CLAUDE.md, Current State and Caching: 06 has re-run, giving the published snapshot of 20,999. The manifest carries `source_sha256`
- [x] NEWS.md `## Unreleased`: the 06 fix, `source_sha256` in the manifest, the broken-source refusal. No item field and no COG tag changes

## Owed at the end (reported, done after merge)
- [ ] Mark #54 done by hand once this PR merges. Its last box is ticked in Phase 1

## Validation
- [x] `Rscript tests/test_aoi.R` and `uv run pytest` pass
- [x] `/code-check branch` clean (three-round floor): 3 rounds, 3 findings fixed, ended on an enumeration (`review-verdict.md`)
- [x] PWF checkboxes match landed work
- [x] `/planning-archive`, then `/gh-pr-push` (closes #62 and #65)

How each change is proved:
- 06: the live re-run reconciles 20,999, and the test goes red against the old bind.
- sha256: an independent `shasum` matches the manifest on a sample, and the parallel check stays byte-identical.
- Nothing published changes: a 05 `--out` diff against `data/stac`. No publish is needed. The next build re-runs 01-05 because `pipeline_sha` moves.

