# Progress — Write a provenance receipt for every item through stacs (#52)

## Session 2026-12-13

- Plan-mode exploration — phases approved by user
- Created branch `52-write-a-provenance-receipt-for-every-ite` off origin/main
- Scaffolded PWF baseline from issue #52 with approved phases
- Next: start Phase 1

## Phase 1, 2026-12-14
- stacs pinned at `v0.6.0` (`pyproject.toml`, `uv.lock`, the pin test). The lock diff moves stacs alone (7 lines; rasterio, pystac and rio-stac unchanged). `uv run pytest tests/` 142 passed
- Rewrite check under the new lock: 20,999 same, 0 not (`data/logs/rewrite/20261214T043844Z.csv`, 04:13-04:38Z on 8 workers)
- `05_stac_register.py --out <scratch>` under the new lock, pre-receipt code: all 21,000 JSONs (20,999 items and the collection) byte-identical to `data/stac`
- Plan review returned (15 findings, 1 blocker); folded into `task_plan.md`, verdicts in `review-plan.md`
- Next: commit Phase 2 (already written), run the migration and the parallel check

## Phase 2, 2026-12-14
- 02 records who wrote each GeoTIFF. `aoi_georef_writer()` returns fly's full `RemoteSha` and `aoi_georef_toolchain()`: R, sf and its GDAL (3.8.5, which the warp uses), terra and its GDAL (3.13.0). `aoi_provenance()` is left alone, since 01 copies every element of it into the window. The merge keeps the writer columns for a reused row. The cluster refuses workers whose toolchain is not the parent's; the toolchain function is sent by value, since a PSOCK worker has none of aoi.R's helpers (first attempt: "could not find function").
- Plan review finding 12: the `fly_commit` vs `prov$fly_sha` check could not fail; removed.
- Migration on m1: 20,999 rows, `fly_commit` filled on 20,999 (`0eeb977c38931b74ad40a0e51ad714bca937dde4`, `69b7b4c6afc31dcf187b88c6d642498e9c65acfb`), the R toolchain blank on 20,999; old file at `manifest.csv.pre52`; a second run reports it current
- `tests/test_aoi.R`: 269 assertions pass. `load_manifest()` requires `fly_commit`; `tests/test_cog.py` fixture updated, plus a refusal test
