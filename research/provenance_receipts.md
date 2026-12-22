# What a provenance receipt holds

**Verified:** as of the dates in the text; moved unchanged from `CLAUDE.md` on 2026-12-21 · **Issues:** #52, #67, #69, #71 ·
**Produced by:** `scripts/airphoto_receipt.py`, written through stacs v0.6.0

The blocks of each item's receipt, which of them make its identity, and what it does not yet record. `CLAUDE.md` keeps where receipts live and what refuses one (Provenance receipts).

## What a receipt holds (#52)

Every item links one receipt, crate's record of how its COG was made (form v1.0.0,
register v1.0.0, mapping v1.1.0), written and mirrored by stacs (`stacs.receipt`). It sits
at `data/stac/receipts/<id>.json` and the same key in the bucket. It is not beside the
item, because every reader of `data/stac/*.json` takes each file there for an item. The
item links it as asset `receipt` (role `metadata`, `application/json`, `file:checksum` of
its bytes) and carries `receipt:recipe_id`. `scripts/airphoto_receipt.py` decides what goes
in it:

| block | holds | identity? |
|---|---|---|
| `recipe.code` | `fly` (full commit, `version` `<fly_version>+<fly_sha>`), `stac_airphoto_bc` (full commit, version null) | yes |
| `recipe.inputs` | `thumbnail` (the manifest's `source_sha256`), `footprint` (its digest) | yes |
| `recipe.config.settings` | every tag 03 writes into the COG (`frame_tags()`), less `FLY_*` and `PIPELINE_SHA` | yes |
| `result.parts` | the COG, keyed by its href relative to the item: sha256, bytes | the result |
| `context` | `time` (COG mtime), `toolchain` (02's R, sf, terra and their GDALs from the manifest row; 03's Python, rasterio and its GDAL from the stamp), `lockfile_sha256`, `inputs.thumbnail.href` | never |

So every input the pipeline reads into the COG's bytes is in the recipe (the GDAL-set
`AREA_OR_POINT` tag and the encoding are software's), and a rebuild whose bytes move
under one `recipe_id` moved only by software. `stacs.receipt.compare()`
of the two receipts names which `context` fields moved; `stacs verify` reads such an
item `rebuilt`, not `changed`. A frame written before #52 has no R toolchain recorded,
so its context leaves it out rather than guessing. Byte equality is the only result
check: crate has no raster fingerprint yet, so a re-encode with identical pixels still
compares `different` (crate#96; adopting it here is #69). An item carries no `via`
link to its receipt's inputs yet (#71); the receipt records the thumbnail's URL in
`context.inputs`.

The mapping makes `processing:datetime` (the receipt's `context.time`, spelled `…Z`)
and `processing:software` (`{fly: <version>+<sha>}`, as before) mirrored fields.
`processing:version` is not in the mapping and stays this repo's.
