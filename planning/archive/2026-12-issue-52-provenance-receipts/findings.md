# Findings — Write a provenance receipt for every item through stacs (#52)

## Issue context

The issue body as of 2026-12-13. References to other repositories' issues are written in words here, since this repo is public and its planning notes name only its own issues.

**If we do it:** every item carries a provenance receipt published beside it. The receipt records which code, environment and scan made its COG and the COG's sha256, and its `recipe_id` is mirrored onto the item. A rebuild can then be compared with the published catalogue and judged identical, equivalent or different, and `stacs verify` says whether an item's bytes moved under the same recipe (`rebuilt`) or because the recipe changed (`changed`). **If we never do:** provenance stays in this repo's own `nge:pipeline_sha` and `fly_sha` tags, which miss the Python environment (#45), and nothing outside the repo can compare two builds.

### What exists now

- stacs `v0.4.0` reads, writes and compares receipts and mirrors them onto an item (`receipt.write`, `receipt.stac_fields`, `receipt.compare`), passing crate's test vectors: the receipt form, register v1.0.0 and mapping v1.1.0. With `require_receipt = true` under `[catalogue]`, `stacs audit` refuses an item whose receipt fields are missing or do not hold up.
- This repo pins stacs `v0.1.1` (`pyproject.toml`, and `tests/test_stacs_config.py`), which has no receipt module.
- The build already records provenance per COG: `fly_version`, `fly_sha` and `pipeline_sha` (`scripts/02_georef.R`, `scripts/03_cog.py`), and each COG's `file:checksum`.

### Proposed

- Bump the stacs pin to `v0.4.0` (or later) in `pyproject.toml`, `uv.lock` and the pin test.
- Write one receipt per item with `receipt.write`. `recipe` holds fly's version and commit, this repo's commit, the Python environment (`uv.lock`, which closes #45's gap) and the source scan. `result` holds the COG's bytes and sha256.
- Merge `receipt.stac_fields` into the item in `scripts/05_stac_register.py`, and publish the receipt beside the item.
- Set `require_receipt = true` in `stacs.toml` once every item carries one, then re-register.

### Decided at the plan (issue body)

- Whether `nge:pipeline_sha` and the `PIPELINE_SHA` tag stay beside the receipt or are retired by it, and whether #45 closes here.
- The tolerance, if any, for a COG rebuilt on another machine.

Follows the stac_pointcloud_bc receipt pilot, which this catalogue now precedes (owner, 2026-12-05).

### Decided 2026-12-05 (issue body)

- The source thumbnail is a receipt input, `recipe.inputs.<name>.sha256`, from the georef manifest's `source_sha256` (#62); nothing is re-hashed.
- Its URL goes in `context.inputs.<name>.href` (public, unsigned; size in `bytes`), as crate v0.25.0's mapping v1.2.0 settled; the item gains a `via` link once stacs reads mapping v1.2.0 (open in stacs).
- A source whose bytes changed is reported and re-warped, never a reason to stop the build. A receipt may never name bytes the COG was not made from.
- The writer refuses a row whose `source_sha256` is blank or not 64 lower-case hex digits.
- This catalogue goes first, ahead of the pointcloud pilot.

### Comment (2026-12-05)

The crate answer on where an input's URL goes: `context.inputs.<name>.href` (http/https/s3, host, no credentials, published as written) and `bytes`, both context, never identity. Taken in by Phase 3 (`context.inputs.thumbnail.href`; `bytes` deliberately left out, see the plan).

## Exploration, 2026-12-13 (m1)

- **stacs is at v0.6.0.** v0.5.0 made `item_verdict` hold the item to its receipt in both directions; v0.6.0 refuses an href that leaves its base URL's scheme. Receipt form v1.0.0, register v1.0.0, mapping v1.1.0. Mapping v1.2.0 (input `via` links) is still open in stacs.
- **Form v1.0.0** requires `recipe.code.<repo>.commit` to be 40 hex characters, with `version` (string or null) and `dirty` (bool). `context.lockfile_sha256` and `context.toolchain` exist and the register marks both `record` (never identity), so the issue's "recipe holds uv.lock" is not how the contract works.
- **Mapping v1.1.0, STAC rows:**
  - `processing:datetime` ← `context.time` (a real UTC instant, `Z`)
  - `processing:software` ← `{repo: recipe.code[repo].version}`, where a null version is left out
  - `file:checksum`/`file:size` ← `result.parts[<asset href relative to item>]`, with percent-encoding not decoded
  - `receipt:recipe_id`
  - the receipt asset found by role `metadata` and type `application/json`, carrying `file:checksum` and no `file:size`
- **The manifest (20,999 rows, `data/raw/georef/manifest.csv`, mtime 2026-12-05):**
  - fly `0.19.0+0eeb977c3893` ×9,828 and `0.24.2+69b7b4c6afc3` ×11,171
  - pipeline `e16dd5307f57` ×9,828, `fcad261a0c57` ×10,898, `7bb99ce484d7` ×273
  - dirty 0, blank or bad `source_sha256` 0, every `footprint_digest` 64-hex
  - `data/stac`: 21,000 JSONs (20,999 items plus the collection) and 20,999 COGs
- **The published item shape** (695106): `processing:datetime` `2026-09-29T08:32:36.944754+00:00` (COG mtime, `+00:00`), `processing:software` `{"fly": "0.19.0+0eeb977c3893"}`, `processing:version` `e16dd5307f57`.
- **fly's GDAL:** fly 0.24.2 warps through `sf::gdal_utils` (`georef_one`, `fly_mask_one`, `fly_alpha_fraction`) and reads the DEM through terra. On m1, sf links GDAL 3.8.5 and terra GDAL 3.13.0: two GDALs in one R session, and only sf's writes the GeoTIFF.
- **Top-level `*.json` readers in `data/stac`:**
  - `stac_validate.py:163` (`*.json`)
  - `cog_render-compare.py:196` (`[0-9]*.json`)
  - stacs `validate`/`audit --dir` (`os.listdir`, `*.json` except `collection.json`)

  A receipt beside its item would be read as an item by all four, so receipts go in `receipts/`.
- **crate's table fingerprint** writes each row as JSON in a Python loop and sorts the rows. For a raster that is about 1.5M rows per frame, and the sort drops pixel positions, so it is no pixel fingerprint. A raster fingerprint has to be defined in crate.

## Errors Encountered

| Error | Resolution |
|-------|------------|

## Phase 5 local build, 2026-12-17 (m1, nothing published)

Logs: `data/logs/rebuild52/` (untracked, as earlier rebuilds): `01a_*`, `01b_*`, `02_*`, `03_*`, `05_*`, `validate.log`, `audit.log`, `render.log`, `05b_scratch.log`, and the pre-run copies `window_before/`, `stac_before/`, `manifest_before.csv`.

- **01**, on a clean tree at pipeline_sha e5944d5: `morr_ff04` first (17:28-20:26Z, 3 h, all of it footprinting 16,555 frames against the DEM; no thumbnail re-downloaded), then the other four (20:28-21:49Z). Every window keeps every row and every `footprint_digest`: morr 18,559, neexdzii 15,732, se_a 1,019, se_b 1,046, se_c 1,197 rows, 0 digests moved. `neexdzii_kwa` selects 10,601 (9,825 before: 776 published MORR frames join with basis `published`)
- **02** (21:49-22:22Z): every selected frame reused (neexdzii 10,601, se_a 173, se_b 171, se_c 102, morr 12,552), 0 written; the 2 `bcd13305` frames fail to warp again (#63). The manifest is byte-identical to the pre-run copy, so this whole-collection run did not show #70's round trip
- **03** (22:22-22:54Z): 0 written, 20,999 unchanged; stamp written with `manifest_digest`
- **05 --require-all-published** (22:54-23:07Z): 20,999 items, 20,999 receipts, merge assertions passed; `collection.json` byte-identical to before
- **Checks:** `stac_validate.py` 20,999 of 20,999 pass (every receipt check included); `stacs audit --expect 20999` with receipts required: OK; render check `--expect-same`: all frames drawn byte-identical to the bucket (`data/logs/render/20261217T231000Z`)
- **Census against the pre-run items:** 20,999 items, 20,999 distinct `recipe_id`s. 0 items differ in anything but the added receipt extension, `receipt:recipe_id` and the `receipt` asset; `processing:datetime` keeps its instant on all 20,999 (only the `+00:00` → `Z` spelling moves)
- **Determinism:** a second 05 run into a scratch directory wrote 20,999 receipts and 21,000 item and collection JSONs byte-identical to the first

## Errors Encountered (Phase 5)

| Error | Resolution |
|-------|------------|
| 01 for the four other AOIs: `fe_sendauth: no password supplied` (pointed at a local fwapg with `R_ENVIRON_USER=/dev/null` and an empty password) | fresh prefers the deprecated `PG_*_SHARE` variables over the standard ones, so unset them inside R for one run: `Rscript -e 'Sys.unsetenv(c("PG_HOST_SHARE", ...)); source("scripts/01_fetch.R")' <ids>` |
| `diff -rq` in the determinism check printed git's usage | `diff` is a shell wrapper here; compared the bytes in Python instead |
