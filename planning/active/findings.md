# Findings — Backlog move 5: frames drawn wrong, rebuilt and published once (#87)

## Issue context

**If we do it:** the published frames drawn wrong are drawn right, or labelled: rolls published on an assumed scanning rotation are measured, roll `bc5688`'s 31 frames lie where they were taken, and 22 frames lose their black film collar, all in one rebuild and one publish, behind a backup guard that counts items alone. **If we never do:** frames stay published turned, about 1.6 km off their ground, or with a black collar over the map, and the next sync's backup guard can pass with an item missing.

The move order is in `planning/backlog.md`. Start it with `/planning-init <this issue>`: one phase per batch, one PR.

When the plan finds that a batch, or one of its members, is more than one PR's work, it carries the first piece and files each other piece as its own issue, naming move 5, and places it nowhere in the backlog file.

## 6. The backup guard before the next sync

**Why here:** this move's publish is the next sync, and `04_s3_upload.R`'s guard must count item JSONs alone before it runs.
**Touches:** `scripts/04_s3_upload.R`, `NEWS.md`
**Decided at the gate:** nothing.

| issue | title |
|---|---|
| #86 | 04's item-backup guard counts the receipts/ folder as an item |

## 7. Rolls on an assumed rotation

**Why here:** measured with the same check as batch 8, a frame drawn beside a digital frame of the same ground, and published in the same rebuild.
**Touches:** `data-raw/rotation_calibrate-overlap.R`, `data-raw/rotation_roll_overlap.csv`, `scripts/aoi.R`, `tests/test_aoi.R`, `research/rotation_placement.md`
**Decided at the gate:** which rolls this move measures, most doubtful first (the 1972-73 305 mm rolls like `bcc72`); a roll that measures off its default moves published frames.

| issue | title |
|---|---|
| #81 | Measure the film rolls that publish on an assumed scanning rotation |

## 8. Roll bc5688's positions

**Why here:** measured against the same digital frames as batch 7; moves 31 published frames in the same publish.
**Touches:** `data-raw/placement_frame.csv`, `data-raw/tables_import-georef_validate.R`, `research/rotation_placement.md`
**Decided at the gate:** a shift per flight line in the placement table (corrected at its source, then imported) or a flag on the items.

| issue | title |
|---|---|
| #82 | Roll bc5688's catalogue positions are wrong: frame 136 lies about 1.6 km from the ground it shows |

## 9. Film collars kept

**Why here:** changes the `fly_georef()` call `tests/test_aoi.R` pins, so a reuse check or regenerated GeoTIFFs, then the same publish.
**Touches:** `scripts/02_georef.R`, `tests/test_aoi.R`, `research/build_checks.md`, `research/collection_history.md`, `CLAUDE.md`, `README.Rmd`, `README.md`
**Decided at the gate:** `srcnodata` for the 22 frames, a lower mask threshold, or leave them as a known issue; look at the frames first.

| issue | title |
|---|---|
| #78 | 22 published frames keep their black film collar: fly's border mask declined on them |
