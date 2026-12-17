# Plan review for #52 (Plan agent, 2026-12-14), with verdicts

Blockers raised: 1
Owner forks: 0

The reviewer read only, against the baseline plan and the work in progress. Each finding was probed before it was taken in or declined.

1. **Blocker/Ordering: 05's `check_item` would read receipts from `data/stac/receipts/` while they sit in staging.** Taken in: already in the Phase 3/4 patch. `check_item(..., receipt_path=)` reads from staging in 05, and from the href in `stac_validate.main`.
2. **Gap: 03's tags are COG bytes the recipe misses.** These are `PHOTO_DATE`, `SCALE`, `FILM_ROLL`, `FOOTPRINT_BASIS`, the source labels and the rest (`03_cog.py:77-89`, `frame_tags`). A catalogue refresh that changes one but not the footprint ring would move the bytes under the same recipe, and that would read as software.
   - Probed: `frame_tags()` writes every `CATALOGUE_TAGS` and `PROVENANCE_TAGS` value, and the footprint digest covers only the ring.
   - Taken in, as mechanism under the owner's decision that the recipe holds every data input: `recipe.config.settings` is the COG's tags from 03's own `frame_tags()`, except `FLY_VERSION`, `FLY_SHA` and `PIPELINE_SHA` (in `recipe.code`). This replaces the separate rotation and shift settings, which were two of those tags.
3. **Assumption: the Python toolchain and lock are read when 05 runs, not when 03 ran.** Probed: `uv.lock` is outside `pipeline_sha.sh`'s scope, so a lock bump followed by 05 alone would name software that wrote nothing.
   - Taken in: 03 always runs over every frame (it takes no AOI ids). At the end of a successful run it stamps `data/cog_env.json`: the lock sha256, python, rasterio and rasterio's GDAL. At the start of a run under a different environment it deletes a stale stamp. 05 refuses unless the stamp equals its own environment, and the receipt's context is taken from the stamp.
4. **Acceptance: `item_verdict` reads `same` vacuously when no part matches an asset.** Taken in: a negative control (a tampered thumbnail checksum reads `inconsistent`), and an assertion that no note says an asset went uncompared.
5. **Acceptance: after `register --mode all`, `stacs verify` never runs the receipt check.** Taken in: `stac_validate.py` now runs `item_verdict` on every local item, so the Phase 5 validation is the census over all 20,999 items, and the test covers the tamper case.
6. **Gap: the plan's receipt shape omits required blocks.** Already in `airphoto_receipt.py` (`fingerprint`, `summary`, `tolerance`, `config.files`, blank toolchain values left out); the plan now says so.
7. **Ordering: no parallel parity check after changing 02's cluster and `want` rows.** Taken in: `georef_parallel-check.R` added to Phase 2.
8. **Ordering: Phase 5 builds before `/code-check branch`, and any later `scripts/` fix moves `pipeline_sha`.** Taken in: the code-check runs before Phase 5.
9. **Assumption: re-running 01 could move a footprint digest under a changed R toolchain, and 02 would then regenerate.** Taken in: copy `data/window/` aside before 01, diff every `footprint_digest` after, and stop before 02 on any change.
10. **Assumption: the 01 re-run changes `neexdzii_kwa`'s ledger (9,825 to 10,601, all reused) and needs fwapg and the live floodplain item.** Taken in as an expectation: run `01_fetch.R morr_ff04` first as the cheap probe.
11. **Scope: `require_receipt = true` before the publish makes `register` refuse until the sync.** Declined, with the reason recorded: the owed publish order is sync, then register, so nothing routine is blocked between merge and publish; `verify` with no drift does no receipt work.
12. **Gap: the `fly_commit` vs `prov$fly_sha` check in `aoi_georef_jobs` cannot fail** (both read the installed `RemoteSha`). Probed: true. Taken in: removed. The real window check is `aoi_georef_inputs()`.
13. **Gap: 05 does not repeat 03's agreement check between window and manifest.** Taken in through finding 2: `stac_validate.py` compares the receipt's settings with the tags actually in the COG, so a window rebuilt after 03 cannot put a value in a receipt that the COG lacks.
14. **Acceptance: `_utc_seconds` truncates microseconds, so `processing:datetime` changes value as well as spelling.** Taken in: the microseconds are kept (`…36.944754Z`).
15. **Acceptance: the manifest `source_sha256` check is circular.** Agreed: it is kept only as a guard against hand edits. Finding 2's tag comparison is the independent check.

## Files the plan names

pyproject.toml
uv.lock
tests/test_stacs_config.py
scripts/aoi.R
scripts/02_georef.R
scripts/georef_manifest-migrate.R
scripts/georef_parallel-check.R
tests/test_aoi.R
scripts/centroids.py
scripts/airphoto_receipt.py
scripts/05_stac_register.py
scripts/airphoto_props.py
scripts/03_cog.py
scripts/stac_validate.py
stacs.toml
tests/test_receipt.py
tests/test_cog.py
CLAUDE.md
scripts/README.md
NEWS.md
