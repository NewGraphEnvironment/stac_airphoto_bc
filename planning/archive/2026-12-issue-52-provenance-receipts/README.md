## Outcome

Every item now links a crate provenance receipt (`receipts/<id>.json`, written through stacs v0.6.0) and mirrors its `receipt:recipe_id`. The recipe holds what a COG is made from: the thumbnail's sha256, the footprint digest, every tag 03 writes, and fly and this pipeline by full commit. The context records what is never identity: 02's R toolchain (now kept per GeoTIFF in the georef manifest, with fly's full commit), 03's Python toolchain and `uv.lock`'s sha256. So a byte change under one `recipe_id` can only be software, and the context names which. 03 stamps the environment it wrote every COG under and a digest of the manifest values receipts read; 05 refuses any other, and `stac_validate.py` holds every receipt to its item, its COG's actual tags and the manifest. `stacs.toml` declares `require_receipt = true`. The review took five rounds: round 1 found that the stamp did not bind 05 to the manifest 03 wrote for, and was taken at the end of 03's run; round 2 found the fix keyed on the manifest's bytes, which 02's R round trip moves on rows it does not write (#70), so the stamp now digests only the columns receipts read, with a test that measures which those are. Rounds 4 and 5 corrected four claims in the docs. Not yet published: see Owed.

## Measurement

- stacs v0.1.1 → v0.6.0 moved no byte: the rewrite check over 20,999 frames all `same`, and a scratch 05 under the new lock byte-identical on all 21,000 JSONs (2026-12-14)
- The georef manifest migration filled `fly_commit` on 20,999 rows from two fly commits and left the R toolchain blank (unknown) on all 20,999 (2026-12-14). The parallel check after 02's change: 514 frames on 8 rolls identical serial vs parallel, 2.68x
- Local build, 2026-12-17: 01 over every AOI moved no footprint digest in any window (morr 18,559, neexdzii 15,732, se_a 1,019, se_b 1,046, se_c 1,197 rows); 02 reused every frame and wrote none; 03 wrote 0 COGs; 05 wrote 20,999 items and 20,999 receipts with 20,999 distinct `recipe_id`s. No item changed beyond the receipt fields and the `processing:datetime` spelling (same instant on all 20,999). `stac_validate.py` 20,999 of 20,999, `stacs audit --expect 20999` with receipts required OK, the render check byte-identical, and a second 05 run byte-identical on every receipt and JSON
- `neexdzii_kwa` selects 10,601 (was 9,825): 776 published MORR frames joined with basis `published`; the overlap with MORR is 2,430 and the union stays 20,999 (counted from the ledgers)
- 01 for `morr_ff04` took 3 h, all of it footprinting 16,555 frames against the DEM; no thumbnail was re-downloaded
- Wrong turn: 01 against a local fwapg first failed on a missing password, because fresh prefers the deprecated `PG_*_SHARE` variables; unsetting them inside R for one run worked (findings, Errors Encountered)

## Evidence

`data/logs/rebuild52/*` (untracked, as earlier rebuilds), `data/logs/parallel/20261214T044432Z-georef/`, `data/logs/rewrite/20261214T*`, `data/logs/render/20261217T231000Z/`; review rounds `review-round*.md` and `review-verdict.md` in this directory.

## Owed

- Publish: `04_s3_upload.R` (item JSONs plus 20,999 receipts; COGs unchanged), `stacs register --config stacs.toml --mode all`, `stacs verify`, `cog_render-compare.py --expect-same`, tag **v1.3.0** once the sync publishes
- Mark #52 and #45 done by hand once the publish lands

Follow-ups filed: crate#96 (a raster fingerprint) and #69 (adopt it), #70 (02's bearing round trip), #71 (`via` links to receipt inputs).

Closed by: the pull request for branch 52-write-a-provenance-receipt-for-every-ite
