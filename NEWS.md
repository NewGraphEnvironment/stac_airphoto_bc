# stac_airphoto_bc

## Unreleased

- 1,100 film frames on 28 rolls move onto the ground they show, by 29 m to 9.1 km, median 646 m. The
  catalogue's positions for their flight lines are wrong. 600 move by a shift measured on the frame itself
  against digital frames of the same ground (`correlator`), and 500 to the place their measured neighbours
  give them (`roll_model`), which can still be a kilometre out. The pictures are the same: only
  their position, `airphoto:placement_source` and the two shift fields change (#91).
- `data-raw/placement_digital_shift.csv` holds the shifts measured here, and is read beside the imported placement table,
  where it overrules a `none`. `data-raw/placement_measure-digital.py` measures any film roll (#91).
- Still off their ground: 39 frames on six rolls with no digital frame near them, the 26 of `bcb90064`, and
  65 on corrected lines too far from a measured frame (`research/rotation_placement.md`). The three
  withdrawn rolls stay out (#100).

## v1.6.0 (2027-01-01)

- Every film roll published on an assumed rotation was checked against ground that owes nothing to the
  roll: 229 rolls, 11,521 frames. 225 are the right way up. `bc5255`'s two frames (1967) were a quarter
  turn out and are rebuilt at 270, `reviewed`, set by eye against a mapped lake. The other rolls keep
  their `assumed_by_series` label (#88).
- 177 frames are withdrawn, and the collection holds 20,903: all of rolls `bc82049` (48), `bc82050` (40) and
  `bc89069` (89) in the Morice floodplain, flown in 1982 and 1989. They show other ground than where
  they were published, since the catalogue's positions for them look wrong. Their COGs, items and
  receipts stay in the bucket at the same addresses, with nothing linking to them, and a roll comes
  back once it is placed (#91, #94).
- `data-raw/withdrawn_roll.csv` lists the withdrawn rolls. No build publishes a roll while it is
  listed, and a build still refuses to lose any other published frame (#94).
- `pyarrow` is 26.0.1 in `uv.lock`, past a critical memory flaw in its Brotli decoder
  (GHSA-9v8h-qqgm-4m35); every Parquet file this pipeline reads is one it wrote (#93). `stacs` is
  v0.7.0, whose new `stacs remove` takes withdrawn items out of the API. Every COG rewrites byte for
  byte under the new lock. Every receipt's `context.lockfile_sha256` is rewritten for it, and so every
  item's receipt checksum; no recipe moves.

## v1.5.0 (2026-12-29)

- `certifi` is 2026.11.20 in `uv.lock`, past the bundle that trusted emSign's compromised
  intermediates (#84). Every COG rewrites byte for byte under the new lock. Every receipt's
  `context.lockfile_sha256` is rewritten for it, and so every item's receipt checksum; the
  lock moves no recipe.
- The upload stops unless every published item has its JSON and its receipt in the backup, by
  id. It used to count the backup's lines, one of which was the receipts folder, so it would
  have passed with one item missing (#86).
- 21 published frames were scanned a quarter or half turn from how they were drawn, and are
  rebuilt the right way round: `bc5675` and `bc5674` (90 to 0), and `bcc73`, `bcc74` and `bcb00003`
  (90 to 270). `bc5675` and `bcc74` are `measured` from their own overlapping frames; the other
  three did not decide that way or were not measured, and are `reviewed`, set by eye: `bc5674` and
  `bcc73` against later frames and the terrain, `bcb00003` against the terrain (#81).
- Nine more rolls that published on an assumed rotation are now `measured`, at the same value:
  `bc7328`, `bc7359`, `bc7360`, `bc7362`, `bc7363`, `bc7364`, `bc7381`, `bc7434` and `bc7481`. Their
  1,130 frames change label, not position. 229 rolls still take a series default (#81, #88).
- Roll `bc5688`'s 31 frames (123 to 153) move 1.3 to 2.0 km, onto the ground they show. The
  catalogue's positions for them are wrong. 30 carry a shift measured against 2019 digital
  frames of the same ground (`correlator`), and 147, which matched none, takes the shift of the
  frames around it on its line (`roll_model`) (#82).
- 22 frames keep their black film collar. Treating black as empty was tried on all 22 and
  dropped, since it also made holes in dark ground (#78).

## v1.4.0 (2026-12-25)

- The 81 withheld frames of the Morice floodplain are published, all from 1964, so the collection
  holds 21,080 frames from 1964 to 2019 (#60, #75). Two of their four film rolls are measured
  at rotation 270 from their own overlapping frames (`data-raw/rotation_calibrate-overlap.R`,
  through `fly::fly_rotation_calibrate()`). The other two did not decide and take 270 as the
  new default for `bc4xxx` rolls flown in 1964, labelled `assumed_by_series`.
- 36 published frames were a half turn out and are rebuilt the right way round: `bcc72` 125 to
  129 (90 to 270, now `measured`) and `bc5688` 123 to 153 (180 to 0). Five of the `bc5688`
  frames were checked for position and all five lie on the wrong ground, one by about 1.6 km,
  which this does not correct (#82).
- `airphoto:rotation_source` `measured` now also covers a roll measured from its own overlapping
  frames, not only one fitted against orthophotos.
- `scripts/cog_render-beside.py` draws a frame beside another of the same ground, the look that
  shows a turned frame (#75).
- Two 2013 frames (`bcd13305` 100 and 101) still cannot be placed. The catalogue links no
  calibration for them and fly's fallback is another camera's shape
  (NewGraphEnvironment/fly#121, #63).
- The code is MIT-licensed (`LICENSE`), like the other `stac_*` catalogues (#50). The licence does not
  cover the photographs or the published catalogue.
- The README carries the catalogue hex sticker, `stac` / icon / `airphoto bc` (#15), and names
  `stac_elevation_bc`, which `stac_dem_bc` was renamed to, without a tile count (#51).
- The build needs fly 0.24.3 or later, which never leaves an unfinished GeoTIFF at its final
  name. 02 deletes the temporary files a killed run leaves (#68).
- 02 leaves the georef manifest byte for byte as it was when it writes no GeoTIFF; it used to
  move the last digit of about 2,000 bearings. Ledgers no longer change that way either
  (#70, #64).
- 02 stops, before deleting anything, when two AOIs' windows disagree on a frame they share or
  were not built on the code checked out (`scripts/window_agree-check.py`). So after a code
  change, 01 must run for every AOI before 02 (#64).
- Windows carry each frame's roll neighbours to ±2 rather than ±1, all that fly's bearing
  reads. No bearing moved (#64).
- `scripts/test_pipeline.R` georeferences through 02's own functions and records manifest rows
  (#57). 02 refuses a frame whose ledger and window rotations differ, and a test pins the
  `fly_georef()` call, which the reuse key does not cover (#59).

## v1.3.0 (2026-12-18)

### A provenance receipt for every item (#52)

Every item links a provenance receipt, published beside it at `receipts/<id>.json` as
asset `receipt`, and mirrors its `receipt:recipe_id`. The receipt is crate's (form
v1.0.0, written through stacs v0.6.0). It records how the item's COG was made, and
what came out:

- `recipe`: what the COG is made from. That is the source thumbnail's sha256, the
  footprint's digest (it moves with the DEM, the catalogue row and the bearing), every tag
  03 writes into the COG (the catalogue fields, rotation, placement and shift among them),
  and fly and this pipeline by full commit. Two items with one `recipe_id` were made the
  same way.
- `result`: the COG's sha256 and size.
- `context`, recorded but never part of the identity: both toolchains, 02's (R, sf and
  terra, and the GDAL each links) and 03's (Python, rasterio and its GDAL), and `uv.lock`'s
  sha256.

So when a rebuild's bytes move under an unchanged recipe, no data input moved, and
comparing the two receipts names the software that did. `stacs verify` reads such an
item `rebuilt` rather than `changed`.

- No COG changes: every checksum stays. Every item JSON changes. It gains the
  receipt extension, `receipt:recipe_id` and the `receipt` asset, and
  `processing:datetime` is spelled with `Z` (the same instant). `processing:software`
  and `processing:version` are unchanged.
- `stacs.toml` declares `require_receipt = true`. Until the receipts are synced,
  `stacs register` refuses the published items, so a publish syncs before it registers.
- The georef manifest records fly's full commit (`fly_commit`) and the R toolchain
  that warped each frame. `scripts/georef_manifest-migrate.R` fills `fly_commit` for an
  older manifest and leaves the toolchain blank (unknown) on frames written before.
  02 refuses PSOCK workers whose toolchain is not its own.
- 03 stamps the Python environment it wrote every COG under and a digest of the georef
  manifest values it wrote them for (`data/cog_env.json`), and 05 refuses to write receipts under any other,
  so a receipt never names inputs or software its COG was not made from.
- stacs is pinned at v0.6.0. The rewrite check and a scratch 05 run were byte-identical
  under the new lock.
- #45 is answered here: the receipt records the lock and toolchain that
  `pipeline_sha` does not cover.

Built in full before the publish: 01 to 05 over every AOI moved no footprint digest,
wrote no GeoTIFF and no COG, and gave 20,999 items, each with a receipt and its own
`recipe_id`. No item changed beyond the receipt fields and the spelling of `processing:datetime`, every item passes
`stac_validate.py` and `stacs audit` with receipts required, and a second run wrote every
receipt and item byte for byte the same.

### Also

- `06_catalogue_fetch.R` binds batches whose types differ, and ran over all 20,999
  published items. A batch where a column such as `ground_sample_distance` is all null
  comes back as character, and over v1.2.0 that stopped the run (#62). Each column now
  takes its type from the batches that hold a value, and 06 refuses a snapshot whose
  column types moved from the one it replaces.
- The georef manifest records each source thumbnail's sha256 (`source_sha256`, lower
  case hex) beside its md5, from the same read, for #52's provenance receipts. The md5
  stays the reuse key. `scripts/georef_manifest-migrate.R` fills it for a manifest from
  before, from the JPGs on disk, only where a file still matches its md5: 20,999 of
  20,999 on the build machine. 02 refuses a manifest without the column until it is run.
- A thumbnail that is empty or not a whole JPEG (an error page, a cut-short download) is
  deleted by 01 and ledgered `fetch_failed`, so the next 01 fetches it again; 02 refuses
  one it still meets, naming it.
- Two error remedies name the caches to delete instead of `FORCE_REFRESH`, which edits a
  tracked script. `00_review_samples.R` checks a floodplain's caches against its source,
  as 01 does. Loose ends from #54 in CLAUDE.md and the README (#65).

## v1.2.0 (2026-12-05)

### The upper Wedzin Kwa (Morice) floodplain, 10,898 new photos (#54)

The collection adds the historical air photos whose footprints reach the MORR group's
own ff04 functional floodplain (473.4 km²), as `stac-floodplains-bc` publishes it in
item `morr_all_ff04`. 12,554 frames are selected there. 1,654 of them are already
published as Neexdzii Kwa frames and are reused byte for byte. Of the 10,900 others, two
(2013 digital, roll `bcd13305`) are not published, because fly sized them from an
inferred format and could not warp them. So 10,898 are new, and the collection goes
from 10,101 items to 20,999.

81 frames from 1964, on four `bc4xxx` rolls, reach the floodplain and are withheld as
`no_rotation_rule`. No roll of that series has been measured and there is no series
rule, so their scan orientation is unknown, and a guess, if wrong, would turn them a
quarter turn. They are counted in `data/reports/morr_ff04.md`, and #60 names their rolls and
measures them. A film
frame already published is never withheld; one with no rotation still stops `01_fetch.R`.

Every published frame is unchanged. All 10,101 GeoTIFFs and COGs were reused, and
their item JSON matches what is published.

A new AOI type, `floodplain`, reads one row of a layer in a `stac-floodplains-bc`
item's `floodplain` asset on every run, and refuses bytes that do not match the item's
`file:checksum`. Its outline has 115,132 vertices, and `st_buffer()` on it does not
finish. So the catalogue is queried by the outline's bounding box widened by 8 km, and
cut back to 8 km of the outline simplified at 30 m. A record beside the centroid cache
names the file, layer, row and distances it was queried for. 01 checks it for every AOI
before fetching any, and refuses a cache or DEM built for another.

## v1.1.0 (2026-12-04)

### 272 frames turned onto their flight line, the rest kept as published (#53)

fly 0.20.0 stopped turning the last frame of a flight line toward the jump to the
next line, and takes its bearing from the frame before instead. Under fly 0.24.2, 272
published frames change footprint for that reason: 264 in the Neexdzii Kwa and 8 in
the southeast AOIs, on 137 rolls. The median turn is 90 degrees and the largest 180.
They are rebuilt on fly 0.24.2. So is `888782` (roll bcc432, frame 196), whose turned
footprint now reaches the Neexdzii Kwa, which makes 10,101 items.

The other 9,828 items are unchanged, byte for byte: their COGs, checksums and item JSON
are what is published now, and their `processing:software` still reads
`{"fly": "0.19.0+0eeb977c3893"}`. That is still true of them, since fly 0.24.2 warps
each of their footprints to the identical raster (9,828 of 9,828 compared). So the
catalogue now carries two fly versions, each naming the fly that wrote the raster.

The pipeline now reuses such a frame on a fly bump. A georeferenced frame is kept when
three things hold:
- its rotation, bearing, footprint and source thumbnail are unchanged;
- `georef_reuse-check.R` has shown the new fly warps an unchanged footprint to the
  same raster;
- it was written from committed code, or from the same uncommitted tree as this run.

The frame keeps the fly and pipeline commit that wrote it. A reused frame
whose COG would change is refused, never relabelled.

### 01_fetch.R checks the published-id snapshot first (#37)

Selection keeps every published frame, and reads which frames are published from a
snapshot. `01_fetch.R` now compares that snapshot with the live `collection.json` before
selecting, and stops if they differ or the collection cannot be read.

### Georeferencing and COG writing run in parallel (#55)

`02_georef.R` runs one job per year on PSOCK workers (`--workers=N`), and
`03_cog.py` writes COGs on a process pool (`--workers N`). Both default to cores
less two, capped by memory, and `1` runs serially. On seeded samples on 8
workers, parallel output was byte-identical to serial: 530 of 530 GeoTIFFs with
the same manifest rows, and 500 of 500 COGs. Parallel was 4.1x faster for 02 and
4.18x for 03.

Within each AOI, every year's footprint check now runs before any frame is
warped, so a refusal arrives before that AOI writes anything. Earlier AOIs in the
same run are already done. An AOI's stale GeoTIFFs are also all deleted before
its first warp, so an AOI that fails partway leaves more of them to regenerate. 03's
orphan and manifest guards refuse to publish around them. Before an AOI's first
warp, the manifest is also saved without rows for any GeoTIFF that AOI is about to
write. fly leaves a file cut short by a failed or interrupted run reading as all
zeros, and such a file is then vouched for by nothing: the next run regenerates it
and 03 refuses it. 02 refuses to start while workers from a killed run are still
running. Most of 02's time is
`fly_footprint()` sampling the DEM (fly#113).

## v1.0.0 (2026-10-11)

### Item fields renamed (#47)

The run provenance moves from `nge:` fields to the
[processing extension](https://github.com/stac-extensions/processing) v1.2.0,
which items now list in `stac_extensions`. A saved filter on an old name no
longer matches. The `nge:`-named item JSONs are kept in
`s3://stac-airphoto-bc/backup/items-20261010T175309/`.

| was | now |
|---|---|
| `nge:produced_datetime` | `processing:datetime` |
| `nge:fly_version` | `processing:software` → `fly`, the part before `+` |
| `nge:fly_sha` | `processing:software` → `fly`, the part after `+` |
| `nge:pipeline_sha` | `processing:version` |

The fly build is one string, `<version>+<sha>` (semver build metadata), for
example `{"fly": "0.19.0+0eeb977c3893"}`. The fly version is the part of that
string before `+`, so a filter that compared `nge:fly_version` for equality has
to compare the start of the `fly` entry instead.

The rename changes no value, and no COG: their tags keep the names
`FLY_VERSION`, `FLY_SHA` and `PIPELINE_SHA`, so no `file:checksum` moves. Only
item JSON changes.
