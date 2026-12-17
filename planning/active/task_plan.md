# Task: Write a provenance receipt for every item through stacs (#52)

**If we do it:** every item carries a provenance receipt published beside it. The receipt records which code, environment and scan made its COG and the COG's sha256, and its `recipe_id` is mirrored onto the item. A rebuild can then be compared with the published catalogue and judged identical, equivalent or different, and `stacs verify` says whether an item's bytes moved under the same recipe (`rebuilt`) or because the recipe changed (`changed`). **If we never do:** provenance stays in this repo's own `nge:pipeline_sha` and `fly_sha` tags, which miss the Python environment (#45), and nothing outside the repo can compare two builds.


## Context

Every item will carry a crate provenance receipt, published beside it at `receipts/<id>.json`, with its `recipe_id` mirrored onto the item. A rebuild can then be judged identical, equivalent or different against the published copy, and `stacs verify` can tell `rebuilt` (same recipe, other bytes) from `changed`. The owner's test for this: a same-recipe byte change must be traceable to software alone. The recipe proves the data inputs did not move, and the context names which software did, on both the R side (02) and the Python side (03).

What exploration found (2026-12-13, on m1):
- stacs is at **v0.6.0** (the issue says v0.4.0); this repo pins v0.1.1. Its receipt form v1.0.0 requires **40-character commits** and a `dirty` flag. The manifest stores 12-character `fly_sha` and `pipeline_sha`.
- Manifest (20,999 rows): fly `0eeb977c3893` (0.19.0) ×9,828 and `69b7b4c6afc3` (0.24.2) ×11,171; pipeline `e16dd5307f57`, `fcad261a0c57`, `7bb99ce484d7`. Dirty: 0. Blank or bad `source_sha256`: 0. Every `footprint_digest` is a sha256 of the ring.
- Mapping v1.1.0 mirrors `processing:datetime` ← `context.time`, `processing:software` ← `recipe.code[repo].version` (a repo with a null version is left out), `file:checksum`/`file:size` ← `result.parts[<href relative to item>]`, plus `receipt:recipe_id` and a `receipt` asset (role `metadata`, `application/json`, `file:checksum` with no `file:size`). `processing:version` is not in the mapping, so it stays ours.
- fly warps through `sf::gdal_utils` (sf's GDAL 3.8.5) and samples the DEM through terra (GDAL 3.13.0). Nothing records either today.
- stacs `audit`/`validate`, `stac_validate.py` and `cog_render-compare.py` all read top-level `*.json` in `data/stac` as items, so receipts go in a subdirectory.

## Decided at the gate (owner, 2026-12-13)

- **Receipt path:** `s3://stac-airphoto-bc/receipts/<id>.json` (local `data/stac/receipts/<id>.json`), asset key `receipt`.
- **Both toolchains are recorded.** 02 writes its R toolchain (R, sf, sf's GDAL, terra, terra's GDAL) into the manifest at write time. Existing rows are left blank (unknown, not guessed). The receipt's `context.toolchain` carries 02's from the frame's row and 03's (python, rasterio, rasterio's GDAL), with `context.lockfile_sha256` = sha256 of `uv.lock`.
- **Bytes only now; a crate issue for pixel equivalence.** `result.parts` holds the COG's sha256 and size, with no tolerance, so a byte change compares `different`. File a crate issue for a raster content fingerprint (sha256 over decoded pixels in a fixed band/row/col/dtype order), which the contract's `parts.*.table` slot can then use to judge a pure re-encode `equivalent`. Also file a follow-up here to adopt it. #52 waits on nothing.
- **`processing:version` and the `PIPELINE_SHA` tag stay** (removing the tag would change every COG and re-upload 69.5 GiB). **#45 closes with this work**: the receipt records the lock and toolchain that #45 said nothing records. The issue's "recipe holds uv.lock" is superseded by crate's contract, which puts it in `context` (record only, never identity).
- **Publish after the merge**, as #36, #47, #53 and #54 did.

Mechanism, decided here:
- **Receipt shape.**
  - `output`: `{name: "stac-airphoto-bc", scope: <airp_id>, schema: null}`.
  - `recipe.code`: `fly: {commit: <40>, version: "<fly_version>+<fly_sha>", dirty: false}`, which keeps `processing:software` byte-identical to today. Also `stac_airphoto_bc: {commit: <40>, version: null, dirty: false}`, left out of `processing:software` as today.
  - `recipe.inputs`: `thumbnail: {sha256: source_sha256}` and `footprint: {sha256: footprint_digest}`. The footprint covers DEM, catalogue row and bearing.
  - `recipe.config.settings`: the COG's tags as 03's own `frame_tags()` writes them (catalogue fields, footprint basis, height source, rotation and its source, placement and shift, filename), less `FLY_VERSION`, `FLY_SHA` and `PIPELINE_SHA`, which `recipe.code` holds. Every byte 03 writes besides the pixels is then in the recipe (plan review, finding 2). `seed: null`.
  - `result.parts`: `{"<quoted relative path>": {bytes, sha256}}`.
  - `result` also carries the empty `fingerprint`, `summary` and `tolerance` blocks form v1.0.0 requires; `recipe.config.files` is `{}`.
  - `context`: `time` (COG mtime with its microseconds, `…Z`), `toolchain` (blank R values left out), `lockfile_sha256`, and `inputs.thumbnail.href` (the catalogue's public thumbnail URL; no `bytes`, since a stat could name a file the sha was not taken from).
- **Full commits.**
  - 02 records `fly_commit` (the full `RemoteSha`) in the manifest. The migration resolves the two existing short shas through `gh api repos/NewGraphEnvironment/fly/commits/<sha>` and refuses a result that does not start with the short sha.
  - The pipeline commit is resolved at 05 with `git rev-parse --verify <sha>^{commit}`.
  - A dirty `pipeline_sha` is refused: no commit names that code.
- **No durable write before the checks.** Receipts are staged and promoted with the items, after every check passes (05's existing rule).
- The writer refuses a row whose `source_sha256` is blank or not 64 lower-case hex digits (decided 2026-12-05).
- **03 stamps the Python environment it wrote under** (`data/cog_env.json`: lock sha256, python, rasterio, its GDAL) at the end of a successful run over every frame, and deletes a stamp from another environment when it starts. 05 refuses unless the stamp is its own environment, and the receipt's Python context comes from the stamp (plan review, finding 3).
- `require_receipt = true` lands in `stacs.toml` in this PR. Between the merge and the sync, `stacs register` refuses the published catalogue, so the owed publish syncs before it registers.

## Phase 1: stacs v0.6.0 pin, proven to move no byte
- [x] `pyproject.toml` tag `v0.6.0`; `uv lock --upgrade-package stacs`; diff `uv.lock` and confirm only stacs and its new deps moved (rasterio, pystac, rio-stac unchanged)
- [x] `tests/test_stacs_config.py`: `STACS_VERSION = "0.6.0"`; `uv run pytest tests/ -q` green
- [x] Before any stage runs under the new lock: `uv run python scripts/cog_rewrite-check.py` exits 0 over all 20,999 frames
- [x] `uv run python scripts/05_stac_register.py --out <scratch>`: every item JSON and `collection.json` is byte-identical to `data/stac` (pre-receipt code, new lock)

## Phase 2: 02 records who wrote each GeoTIFF, R toolchain included
- [x] `scripts/aoi.R`: a new `aoi_georef_writer()` returns `fly_commit` (full `RemoteSha`) and `aoi_georef_toolchain()`, and `aoi_provenance()` is left alone, because 01 copies every element of it into the window (`r`, `sf`, `sf_gdal`, `terra`, `terra_gdal`). The manifest schema in `aoi_georef_manifest_read()` gains those six columns. `aoi_georef_manifest_merge()` keeps them for reused rows, as it keeps `fly_version`/`fly_sha`/`pipeline_sha`
- [x] The `want` rows in 02 carry them. The worker check that each PSOCK worker loads the parent's fly also compares sf and terra versions
- [x] `scripts/georef_manifest-migrate.R`: add the columns. Fill `fly_commit` per distinct `fly_sha` via `gh api` (verify the prefix, refuse otherwise), leave the toolchain blank and report the count. It is idempotent
- [x] `tests/test_aoi.R`: the reader refuses the old schema; merge keeps writer columns for reused rows and takes this run's for written ones; migrate fills `fly_commit` and refuses a wrong prefix (mocked `gh`)
- [x] `scripts/centroids.py`: `load_manifest()` requires `fly_commit`; Python tests updated
- [x] Run the migration on m1's manifest; report the counts (expect 20,999 `fly_commit` filled, 20,999 toolchains blank)
- [x] `Rscript scripts/georef_parallel-check.R` (the cluster and `want` rows changed): serial and parallel byte-identical (plan review, finding 7)

## Phase 3: the receipt writer, in 05
- [x] New `scripts/airphoto_receipt.py`:
  - `build_receipt(row, build, cog_path, rel, airp_id, thumb_url, pipeline_commit, py_toolchain, lock_sha)` → dict, in the shape above
  - `pipeline_commit(sha12)` (git rev-parse; refuses dirty or unknown), `python_toolchain()`, `lockfile_sha256()`, and the settings from 03's `frame_tags()`
- [x] `scripts/03_cog.py`: the environment stamp (`data/cog_env.json`); 05 refuses a missing or different one
  - refusals: blank or bad `source_sha256`; `fly_commit` not starting with `fly_sha`; a part key that differs from the href's quoted path
- [x] `scripts/05_stac_register.py`:
  - write each receipt with `stacs.receipt.write` into a staging dir under `--out`
  - merge `receipt.stac_fields(receipt, assets={"thumbnail": rel}, receipt_asset="receipt", receipt_sha256=…)` into the item: extension, `receipt:recipe_id`, `processing:datetime`/`processing:software`, the thumbnail's file fields, and the `receipt` asset with href `s3_href("receipts/<id>.json")`
  - assert `processing:software` equals what `build_properties()` gives
  - promote receipts with the items only after every check
- [x] `scripts/airphoto_props.py`: `FIELD_PREFIXES["receipt"] = receipt.EXTENSION_URL`
- [x] `tests/test_receipt.py`:
  - shape, validated by `receipt.validate`
  - each refusal
  - `item_problems(item) == []`, and `item_verdict` reads `same` for an item against its own receipt, with a negative control (a tampered checksum reads `inconsistent`) and no note saying an asset went uncompared
  - **the owner's property**: `recipe_id` moves when the source sha, footprint digest, rotation, shift, fly commit or pipeline commit moves. It does not move when only the lock, the toolchain or the time moves. `receipt.compare()` of two such receipts names only the `context.*` and `result.parts` differences

## Phase 4: validation and the declared rule
- [x] `scripts/stac_validate.py`, per item:
  - its receipt file exists and its sha256 is the `receipt` asset's checksum
  - `receipt.item_problems` is empty
  - `stac_fields(receipt)` equals the item's mirrored fields
  - `recipe.inputs.thumbnail.sha256` equals the manifest's `source_sha256` (a guard against hand edits, not independent evidence)
  - the receipt's settings equal the tags actually in the COG, the independent check that the recipe names what the COG was made from
  - the receipt's part equals the COG on disk
- [x] `stacs.toml`: `require_receipt = true` under `[catalogue]`. `tests/test_stacs_config.py`: `_item()` carries the receipt fields `stac_fields` gives; a new test shows that an item without them fails `stacs audit` (restore-the-bug check: drop the key and watch it go red)

## Phase 5: local build (nothing published), after `/code-check branch`
Any `scripts/` commit after this phase means re-running 01-05 and the census (plan review, finding 8).
- [x] `/code-check branch` before the build, its fixes committed
- [x] Copy `data/window/` aside. Run `Rscript scripts/01_fetch.R morr_ff04` first (the cheap probe: it needs fwapg and the live floodplain item), then every AOI on a clean committed tree. Expect `neexdzii_kwa`'s ledger to grow 9,825 → 10,601 with basis `published`, all reused, and the total to stay 20,999
- [x] Diff every `footprint_digest` against the copy; stop before 02 on any change (plan review, finding 9)
- [x] `Rscript scripts/02_georef.R` (expect 0 written, all reused), `uv run python scripts/03_cog.py` (expect 0 replaced; writes the environment stamp)
- [x] `uv run python scripts/05_stac_register.py --require-all-published`, then `stac_validate.py`, then `uv run stacs audit --config stacs.toml --dir data/stac --expect 20999`
- [x] `cog_render-compare.py --expect-same`: COGs byte-identical to the bucket
- [x] Measure and record in findings:
  - receipts written (20,999), distinct `recipe_id`s
  - items whose diff against the pre-run copy touches anything but `stac_extensions`, `receipt:recipe_id`, `processing:datetime`'s spelling (`+00:00` → `Z`, same instant) and the `receipt` asset (expect 0)
  - a second 05 run writes byte-identical receipts

## Phase 6: docs and follow-ups
- [x] `CLAUDE.md`: Current State, the receipt in "Build properties on items", the manifest's new columns, the toolchain reading, and the publish order with `require_receipt`. Also `scripts/README.md`, and `NEWS.md` under `## Unreleased`
- [x] File the crate issue (raster content fingerprint) and a follow-up here to adopt it; note that the `via` input link arrives with stacs's mapping v1.2.0 work (the stacs issue on input links), with no change here beyond the pin

## Owed at the end (reported, done after merge)
- [ ] Publish: `04_s3_upload.R` (item JSONs plus 20,999 receipts; COGs unchanged), `stacs register --config stacs.toml --mode all`, `stacs verify`, `cog_render-compare.py --expect-same`, tag **v1.3.0** once the sync publishes
- [ ] Mark #52 and #45 done by hand once the publish lands

## Validation
- [x] Tests pass (`uv run pytest tests/ -q`, `Rscript -e 'testthat::test_file("tests/test_aoi.R")'`)
- [x] `/code-check branch` clean (run before Phase 5)
- [ ] PWF checkboxes match landed work
- [ ] `/planning-archive` on completion

How each change is proved:
- the lock bump: the rewrite check, plus byte-identical 05 output in Phase 1
- the receipt: crate's validator and stacs's own `item_problems`/`item_verdict`
- the owner's property: the `recipe_id`-moves/does-not-move tests
- the build: `stac_validate`, `stacs audit --expect 20999` and the render check, with the diff census showing that only receipt fields moved
