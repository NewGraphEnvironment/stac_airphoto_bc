# What the collection was built from, and how it got here

**Verified:** as of the dates each line gives; moved from `CLAUDE.md` on 2026-12-21, with
#23's count corrected to 10,100 and the three earlier backups added from a bucket listing · **Issues:** #13, #23, #36, #47, #52, #53, #54, #60, #62, #63, #67, #75, #87, #88, #93, #94, #95 ·
**Produced by:** the ledgers (`data/select/<aoi>.csv`), the local item JSONs and the bucket,
each read on the date its line names

The collection's rebuilds, publishes and re-runs in order, the backups in the bucket, and the
counts that described it at the time. The current state, and the rules a run follows, are in
`CLAUDE.md`.

## Rebuilds, publishes and re-runs

- **#13**, shipped 2026-03-12: the `fly_georef(rotation = "auto")` rebuild. #23 is its successor.
- **#23**, published 2026-09-27: the 10,100 frames then published were rebuilt (#53 later
  added `888782`, making 10,101).
- **#36**, published 2026-09-29: the same frames again on fly 0.19.0, where grayscale became
  Gray + Alpha (`cog_bands.md`).
- **#47**, published 2026-10-11 as v1.0.0: the `nge:` fields renamed. `05
  --require-all-published`, `04_s3_upload.R` (item JSON only; the render check found the COGs
  byte-identical), `stacs register --mode all`, `stacs verify` in sync, and 0 of 10,100 API
  items with an `nge:` key.
- **#53**, published 2026-12-04 as v1.1.0: 272 frames whose footprint turned at a flight-line
  end under fly 0.20+ were rebuilt on fly 0.24.2, plus `888782`, which now reaches Neexdzii
  Kwa. The other 9,828 were reused byte for byte and keep fly 0.19.0 as their provenance.
- **#54**, published 2026-12-05 as v1.2.0: the upper Wedzin Kwa (Morice) ff04 floodplain,
  `morr_ff04`. 01 selects 12,554 frames, two of which fly cannot warp (`georef_failed`), so
  12,552 reach the collection, 10,898 of them new: 20,999 items. Its 81 1964 `bc4xxx` frames
  were withheld as `no_rotation_rule`, since this pipeline had no measured
  value and no series rule for their rolls (#60).
- **#62**, 2026-12-05: 06 re-run; the snapshot holds all 20,999 published ids.
- **#52**, published 2026-12-18 as v1.3.0: every item links a provenance receipt
  (`provenance_receipts.md`). In its 01 re-run (2026-12-17), 776 MORR frames that miss the
  Neexdzii Kwa joined `neexdzii_kwa`'s selection with basis `published`, since 01 selects for
  it every published frame in its window (9,825 → 10,601; the overlap 1,654 → 2,430, measured
  from the ledgers). The total did not change.
- **#75**, built 2026-12-24 on fly 0.24.3, published 2026-12-25 as v1.4.0: the 81 withheld `morr_ff04`
  frames, on `bc4261` (28), `bc4262` (28), `bc4269` (15) and `bc4277` (10), all at rotation 270.
  `morr_ff04` selects 12,633 and the collection holds 21,080 items, from 1964 to 2019. 36
  published frames were warped again a half turn round: `bcc72` 125 to 129 (90 to 270) and
  `bc5688` 123 to 153 (180 to 0). Against a sha256 list taken before the build, their COGs,
  items and receipts and `collection.json` are the only published files that moved
  (`rotation_placement.md`). The sync uploaded those 117 COGs and every JSON; `stacs register
  --mode drift` sent the 117 items (81 missing, 36 changed), `stacs verify` reads 21,080
  published, 21,080 registered, 0 changed, no orphans, and the render check after the sync
  reads 16 of 16 frames byte-identical, two on each changed roll. The bucket holds 21,080
  thumbnails, 69.7 GiB, and 06 re-run the same day: the snapshot holds all 21,080 published ids (2026-12-25).
- **#87**, built 2026-12-28 on fly 0.24.3 from pipeline commit `34eff7ccf3f3`, published 2026-12-29 as v1.5.0:
  1,182 frames written again and none added. 21 are turned (`bc5674` 6 and `bc5675` 1, 90 to 0; `bcc73` 5, `bcc74` 1 and `bcb00003` 8,
  90 to 270), 1,130 on nine rolls change label from `assumed_by_series` to `measured`, and `bc5688`'s
  31 move, 30 by their own shifts and 147 by its line's (`rotation_placement.md`). Against a sha256 list taken before the build, no
  other COG moved, no file was added or removed, and `collection.json` is the same. Every item and
  receipt was rewritten, because #84 moved the lock's hash: leaving that hash and the receipt's
  checksum out, the other 19,898 did not change. After it, 11,521 frames on 229 rolls are
  `assumed_by_series` (12,672 on 243 before) and 4,383 are `measured` (3,251). 02 took 77 minutes, 03
  two hours, 05 36 minutes and the validation 6, on a busy machine. The sync uploaded those 1,182
  COGs and every JSON, after the backup guard's first real use (#86) found all 21,080 items and
  receipts in the backup. `stacs register --mode all` sent the 21,080 items, `stacs verify` reads
  21,080 published, all registered with the published body, no orphans, and the render check after
  the sync reads 20 of 20 frames byte-identical, among them frames of all six turned or moved rolls. The
  bucket holds 21,080 thumbnails, 69.7 GiB, and 06 re-run the same day: the snapshot holds all
  21,080 published ids (2026-12-29).
- **#88**, built 2026-12-30 on fly 0.24.3 from pipeline commit `23897f9bd684`, published 2027-01-01 as v1.6.0, with #95: two frames written
  again and none added. `bc5255` 203 and 204 (1967) turn a quarter turn, 0 to 270, and change label from
  `assumed_by_series` to `reviewed` (`rotation_placement.md`). Against a sha256 list taken before the build, their two COGs,
  items and receipts are the only files of 63,241 that moved; none was added or removed. 11,519 frames on 228 rolls are now
  `assumed_by_series`. 01 took 2 h 23 min in three processes, 02 50 minutes, 03 35, 05 17 and the validation 3.
- **#95**, built 2026-12-31 and 2027-01-01 on fly 0.24.3 from pipeline commit `535348664fcb`, published 2027-01-01 as v1.6.0: no frame
  written again and 177 withdrawn, all of rolls `bc82049` (48), `bc82050` (40) and `bc89069` (89), which show other ground
  than where they are published (#94). 21,080 items become 20,903, and the collection's bounding box and dates do not change.
  The same build locks `pyarrow` 26.0.1, past GHSA-9v8h-qqgm-4m35, and stacs v0.7.0 (#93). Under that lock all 21,080 COGs
  first rewrote byte for byte. Against a sha256 list taken before the build, those 177 frames' COGs, items and receipts are the only
  files gone, `withdrawn_ids.txt` is the only one added, and no COG moved. Every receipt was rewritten, because it
  records the lock's hash, so each item changed in its receipt's checksum and nowhere else. 11,342 frames on 225 rolls
  are now `assumed_by_series`. On a busy machine the rewrite check took 3 h 42 min, 02 4 h 44 min, 03 2 h 47 min (after a run stopped at 76 minutes by a time limit), 05 37
  minutes and the validation 4. 01 took 3 h 9 min in three processes, and `morr_ff04` stopped there because its
  download workers did not connect in time; alone it then took 2 h 48 min. The sync took 20 minutes with its validation and
  backup, and uploaded #88's two COGs and every JSON. `stacs register --mode all` sent the 20,903 items, `stacs remove` took
  out the 177, its first use here, and `stacs verify` reads 20,903 published, all registered with the published body, no orphans.
  The render check after the sync reads 6 of 6 frames byte-identical, among them `bc5255` 203 and 204. The withdrawn
  frames' 177 COGs, 177 items and 177 receipts still answer in the bucket, each at its old size. The bucket holds 21,080
  thumbnails, 69.7 GiB, and 06 re-run the same day: the snapshot holds the 20,903 published ids (2027-01-01).

## Backups

`04_s3_upload.R` backs up `collection.json` before each sync, and from #23 on every item
JSON as well, in the bucket under `backup/`. The #13 rebuild predates that code and left
none. Three collection-only backups come first: `collection-20260829T192735.json`,
`collection-20260829T194243.json` and `collection-20260907T104358.json`. From #23 on, the
collection and item JSONs from before each republish:

| before | stamp |
|---|---|
| #23 | `backup/*20260927T003819*` |
| #36 | `backup/*20260929T063100*` |
| #47 (`nge:`-named) | `backup/*20261010T175309*` |
| #53 | `backup/*20261204T145321*` |
| #54 | `backup/*20261205T002313*` |
| #52 | `backup/*20261217T212422*` |
| #75 | `backup/*20261224T232938*` |
| #87 | `backup/*20261228T211032*` |
| #88 and #95 | `backup/*20270101T090441*` |

## Frames with no thumbnail URL

Frames whose footprint reaches the AOI but have no thumbnail URL in the catalogue
(`no_thumbnail_url`, ledgers, 2026-12-05): Neexdzii Kwa 249, `morr_ff04` 503,
`se_a`/`se_b`/`se_c` 9/7/3.

## Frames that fail to warp

`2073143` and `2073144` (`bcd13305` frames 100 and 101, 2013) are `georef_failed` in
`morr_ff04`, the only two such frames in any ledger (2026-12-24, fly 0.24.3). The catalogue links
no calibration and no PAT-B file for them, though it does for frames 099 and 102 beside them.
fly then sizes them from its focal-length 92 format, 100.34 x 56.91 mm; the roll's camera
(`121201_2011`) is 87.09 x 79.21 mm. `fly_georef()` skips each with:

> image is 0.909:1 but the corner mapping would stretch it by 0.624x. Skipped rather than
> written squashed.

They publish when fly sizes such a frame from its roll's camera (NewGraphEnvironment/fly#121),
or when the catalogue links the calibration.

## Grey and RGB thumbnails

Grayscale (1 band) or RGB (3 bands) is by roll, not by year: of the local JPGs, 22 before
1986 are RGB and 985 from 1986 on are grey (2026-09-28).
