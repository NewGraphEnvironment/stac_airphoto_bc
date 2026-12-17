# Code-check round 1, branch `52-write-a-provenance-receipt-for-every-ite` (a97d6ce vs 7f9f61f)

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of every H3 under `## Mechanisms` (all fourteen, table rows and evidence blocks skipped). Headings under "Rules that stand alone", Security and Spreadsheets were not opened (21 not read).
- code-check-r.md: "`system2(stdout = TRUE)` warns on a non-zero exit instead of raising, so a `tryCatch(error =)` around it never fires"; "`clusterApply()` returns `NULL` for no tasks, not an empty list"; "Forked `parallel::mclapply()` workers segfault in `glm.fit` under macOS Accelerate BLAS". Others not read (~190).
- code-check-shell.md: "Git plumbing calls whose default answers a different question"; "`gh api` prints an HTTP error's body on stdout and exits 1, ignoring `--jq`". Others not read (~110).
- code-check-spatial.md: none opened in full; the index lines for "sf and terra can link different GDALs", "Check an alpha-masked raster by its mask flags" and "GDAL reserves 3,276 MB per process ... PSOCK workers outlive their master" were checked against the diff and nothing in it changes those paths.

Also run, in a detached worktree at a97d6ce: `pytest tests/ -q` (188 passed) and `tests/test_aoi.R` sourced from the worktree root (all assertions passed, 4 skipped). Read-only: tags of three local COGs (only the `frame_tags()` keys plus `AREA_OR_POINT`), the manifest header and field counts (17 columns on every row), and fly's `fly_rectangles()` (a fixed-order vertex matrix rotated by the bearing, so the footprint digest moves with the bearing).

## Token coverage

### (a) `recipe_id`

Computed (stacs `recipe_id`, over `recipe` only) from:
`code.fly` {manifest `fly_commit`, `fly_version+fly_sha`, dirty hard-coded false}; `code.stac_airphoto_bc` {`git rev-parse` of the manifest `pipeline_sha`, dirty false}; `config.settings` = 03's `frame_tags()` over the window row with the manifest's provenance, less `FLY_*`/`PIPELINE_SHA`; `inputs.thumbnail` = manifest `source_sha256`; `inputs.footprint` = manifest `footprint_digest`; `seed` null.

| what the COG's bytes are made from | covered by |
|---|---|
| source JPG | `inputs.thumbnail` (manifest row) |
| footprint ring (DEM, catalogue row, bearing, fly sizing) | `inputs.footprint`; bearing enters through the vertex order, which `fly_rectangles()` rotates as a fixed-order matrix |
| per-roll rotation handed to `fly_georef()` | `ROTATION` in settings (window), equal to the manifest's only by 03's `vouched()` at 03 time |
| fly code, its film rotation table | `code.fly` commit |
| 02's `fly_georef()` call, 03's `COG_OPTIONS`/`ALPHA` | `code.stac_airphoto_bc` (the manifest row's commit; 03 rewrites byte for byte or refuses a reused frame, so the bytes are that commit's) |
| shift, catalogue tags, `FILENAME` | settings |
| GeoTIFF tags merged into the COG (`src_tags`) | not in the recipe; today only `AREA_OR_POINT`, excluded on both sides of `stac_validate`'s settings-vs-tags check, which fails closed on any other key |
| R toolchain, rasterio/GDAL | `context` (by design) |
| **that the GeoTIFF the COG was written from is the one the manifest row now describes** | **nothing** (finding 1) |

### (b) the environment stamp `data/cog_env.json`

Computed from `uv.lock`'s bytes, `platform.python_version()`, `rasterio.__version__`, `rasterio.__gdal_version__`, all read when the stamp is written (end of 03). 05 compares it with the same four in its own process.

| what it is taken to vouch for | covered? |
|---|---|
| the Python software that wrote every COG on disk | yes, for a venv synced to the lock; the lock is read as a file, not the installed set, and the platform (wheel build) is not recorded |
| the environment at the time the COGs were written | no: read at the end of the run, not the start (finding 2) |
| that every COG on disk is 03's output for the manifest and windows 05 now reads | no (finding 1) |

### (c) manifest writer columns kept for a reused row

Kept: `fly_version`, `fly_sha`, `pipeline_sha`, `fly_commit`, `r_version`, `sf_version`, `sf_gdal`, `terra_version`, `terra_gdal`. Reuse is decided on rotation, bearing, footprint digest, `source_md5`, a checked fly pair and a clean writer tree. 05 reads from the row `source_sha256` (this run's, equal to the writer's by md5 equality), `footprint_digest` (a reuse key) and the kept columns. Consistent; nothing found.

## Findings

- **[severity: fragile]** scripts/05_stac_register.py:300-320 (with scripts/airphoto_receipt.py `require_cog_env()`, scripts/03_cog.py:525-528) — The receipt's `recipe.inputs` (`source_sha256`, `footprint_digest`) and `recipe.code` (fly commit, pipeline commit) are read from the georef manifest **as it stands when 05 runs**, and nothing binds them to the GeoTIFF the COG on disk was actually written from. 03's `vouched()` makes that binding, but only at 03 time; the stamp records only the Python environment and survives any later run of 02. So `02_georef.R` then `05_stac_register.py` without 03 in between (a DEM or catalogue cache refresh that moves a footprint, a re-fetched thumbnail, a fly bump whose reuse check passed for only some frames) regenerates GeoTIFFs and rewrites their manifest rows while the old COGs stay, and 05 writes receipts whose `recipe_id` names inputs (and, for a regenerated frame, a fly commit and R toolchain) the COG was not made from. `stac_validate.py` does not catch it: the receipt checksum, the parts, `item_verdict` and the settings-vs-COG-tags check all pass whenever the tags did not move, and the `source_sha256` check compares the receipt with the same manifest it was built from (the accepted circular check). A fly bump is caught by `tags_disagree` (`FLY_SHA`); a footprint or source change under the same fly and commit is not. This is exactly the guarantee the stamp's docstring claims for the environment ("a lock bump followed by 05 alone cannot name software that wrote nothing"), and it is the claim `recipe_id` exists to make. One remedy: have 03 put the sha256 of `data/raw/georef/manifest.csv` (and of the window parquets it vouched against) into the stamp, and have `require_cog_env()` refuse when the manifest 05 loads differs. 02 rewrites the manifest byte-identically when nothing changes (sorted, `na = ""`), so an idle 02 run would not trip it.
  - **Rule:** code-check.md "Written data outlives the fix" ; code-check.md "A proxy is not the property"

- **[severity: fragile]** scripts/airphoto_receipt.py:101-107 (`stamp_cog_env()`, called at scripts/03_cog.py:527) — The stamp is computed when it is written, at the end of 03's run, not captured when the run starts. `lockfile_sha256()` re-reads `uv.lock` from disk at that point, while `rasterio.__version__`/`__gdal_version__` come from the module already loaded. A `uv.lock` change during a long 03 run (another session in the same checkout, a `git checkout`, a `uv lock`) stamps a lock the COGs were not written under, and 05 under the new lock then accepts it and writes that lock's sha into every receipt's `context.lockfile_sha256`. `drop_stale_cog_env()` computes `cog_env()` at the start but throws it away. Capture it once in `main()` before the first write, pass it to the drop and to the stamp.
  - **Rule:** code-check.md "A guard that fails toward pass"

index, diff and changed files read from file
