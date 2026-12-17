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
- `georef_parallel-check.R` on the committed Phase 2 code (a58a6e2 at 04:41Z, run at 04:44Z on 2026-12-14, no R file changed since): 514 frames on 8 rolls, 8 workers, files, manifest rows and order identical, 0 differing, 2.68x (`data/logs/parallel/20261214T044432Z-georef/`)

## Phases 3 and 4, 2026-12-17
- The receipt writer (`scripts/airphoto_receipt.py`), 03's environment stamp (`data/cog_env.json`), 05 writing receipts to a staging dir and merging `stac_fields()`, and `stac_validate.py`'s receipt checks, as planned. Two departures:
  - staging sits beside `--out` (`.<out>.receipts-staging`), not under it, so a failed run leaves nothing a bare sync would upload
  - no separate refusal for a part key that differs from the href's quoted path: 05 builds both from one `rel` (`quote(rel)`, `s3_href(rel)`), and `item_verdict` reads a mismatch as not `same`, which `check_item` refuses
- `require_receipt = true` in `stacs.toml`. Restore-the-bug: in a scratch copy with the line removed, `test_audit_catches_one_item_without_its_receipt_fields` and `test_require_receipt_is_declared` fail; with it, they pass
- `uv run pytest tests/ -q`: 188 passed
- Next: `/code-check branch`, then the Phase 5 local build

## /code-check branch, 2026-12-17
- Three rounds (`review-round1.md` to `review-round3.md`), ended by enumeration (`review-verdict.md`, reviewed e5944d5)
  - Round 1, two findings, both fixed (d628448): the stamp did not bind 05 to the manifest 03 wrote the COGs for, so 02 then 05 without 03 gave receipts naming inputs the COG was not made from; and it was taken at the end of 03, so a `uv.lock` moved mid-run was what it named. 03 now takes it once, beside its manifest read
  - Round 2, one finding inside round 1's fix, fixed (e5944d5): the stamp keyed on the manifest's sha256, but 02's R round trip moves `footprint_bearing` by an ulp (2,005 of 21,000 lines, reproduced), so an idle 02 run made 05 refuse. The stamp now carries a digest of the `MANIFEST_READ` columns, and a test records which columns the receipt code reads and fails on one outside the list (restore-the-bug: dropping `fly_commit` turns it red)
  - Round 3: the mechanism (each guard computed from another artifact, time or representation than the code it guards reads), and an enumeration of the 20 guards the branch adds or changes, every one covered or failing closed
- Follow-ups filed: crate#96 (a raster fingerprint), #69 (adopt it here), #70 (02's bearing round trip, pre-existing, harmless to reuse, which rounds to 6 places)
- `uv run pytest tests/ -q`: 202 passed
- Next: Phase 5, the local build

## Phase 5, 2026-12-17
- Local build on m1, nothing published: 01 (every AOI, no digest moved), 02 (all reused), 03 (0 written), 05 (20,999 items and receipts), `stac_validate.py`, `stacs audit --expect 20999`, the render check, the census (0 items with any change beyond the receipt fields) and a byte-identical second 05 run. Numbers in `findings.md`
- `data/reports/*.md` regenerated: `neexdzii_kwa` 9,825 → 10,601 selected, the others only their date
- Next: Phase 6 docs, then the PR

## Phase 6, 2026-12-17
- CLAUDE.md: Current State says built locally, not published; the region counts are the ledgers' (Neexdzii Kwa 10,601, overlap 2,430, union 20,999, measured); the receipts section names crate#96, #69 and stacs#22. NEWS.md: the build's measurements replace "the next build re-runs 01-05"
- Follow-ups filed earlier today: crate#96, #69, #70
- Code-check round 4 (`review-round4.md`), over the reports and docs since e5944d5: three claims wrong, all fixed. The `via` link needs `apply_stac_fields()` to copy links, not only the pin; 776 is how many MORR frames joined Neexdzii Kwa's selection, not how many it now holds as published (791); NEWS's "no item changed" left out the `processing:datetime` spelling
- Code-check round 5 (`review-round5.md`), a 36-row claim table over every sentence changed since e5944d5: one wrong claim, inside round 4's fix 1 (the `via` mapping v1.2.0 is crate's, and no stacs release carries it yet). Found short twice, so the sentence was cut to its verified facts and the adoption moved into #71
- Closing enumeration at 3275524: round 5's 36 claims, with the one it refuted cut to the two facts its rows 15-16 measured, re-measured on this tree (0 of 20,999 items carry a `via` link; 20,999 of 20,999 receipts record `context.inputs.thumbnail.href`), and #71's title checked. The cut is the only change outside `planning/` since round 5
