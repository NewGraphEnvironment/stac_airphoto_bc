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

## Phase 4: `srcnodata` on the 22 collar frames (2026-12-28, fly 0.24.3)

Warped into a temp folder with and without `srcnodata = "0"`. Without it all 22 match the GeoTIFF on
disk byte for byte, so the trial is the build's own warp. **Dropped, by the owner's rule: it makes
holes in the image.** Pictures: `data/logs/render/20261228-collar/` (before | after).

| roll | frames | what it does | exactly-black pixels in the middle 80% of the thumbnail |
|---|---:|---|---:|
| `bc89069` | 16 | most of the collar goes; shaded forest is speckled with holes | 311 to 6,711 (0.03 to 0.67%) |
| `bcb01002` | 5 | the collar stays, with ragged scraps cut out of it | 8 to 43 |
| `bcc07062` | 1 | part of the collar goes; dark ground is speckled | 231 |

None of the 117 frames written since 2026-12-22 had its mask declined, so "the 22" is complete.

## Phase 3: where `bc5688` lies (2026-12-28)

`data-raw/placement_digital.csv`, by `data-raw/placement_measure-digital.py`: all 31 frames against
the 2019 and the 2013 digital frames, apart. Rotation 0 wins on 30 of 31 against 2019 (147 locks at
270) and on 29 of 31 against 2013 (134 and 137 do not).

- **A first version compared one film frame with one digital frame at the footprint's own scale and
  found nothing** (best scores 0.10 to 0.15 at every turn). The best scale against 2019 is 0.88 to 1.02,
  median 0.94. With scale and bearing free the
  same frames score 0.2 to 0.34 against at most 0.18 elsewhere.
- Control: frame 136 gives 1,752 m (2019) and 1,667 m (2013), nearly due north. Move 3 had 1,554,
  1,609 and 1,678 m from single digital frames.

Against 2019, the frames that lock at rotation 0:

| line | frames | mean shift east, north (m) | farthest two apart | off the mean, max | off a straight-line change along the line, max |
|---|---:|---|---:|---:|---:|
| 123 to 135 | 13 | -262, 1689 | 753 | 425 | 109 |
| 136 to 143 | 8 | -300, 1671 | 110 | 71 | 55 |
| 144 to 153 | 9 | -709, 1595 | 482 | 267 | 52 |

- Only the middle line passes the owner's 200 m rule. On the other two the shift changes steadily,
  by about 67 and 55 m a frame on average: the catalogue spaces the frames about 13% too far apart.
- **Not a numbering slip.** The part of the shift along the line is 2.5 to 3.9, 1.4 to 1.5 and 0 to
  0.9 frames, and the part across it is 230 to 357, about 1,550 and about 1,740 m.
- The 2013 frames differ from the 2019 ones by 0 to 240 m, their own placement error included.

## Phase 2: the 17 rolls beside other frames (2026-12-28)

Drawn beside a digital frame (12 rolls), or beside `bcc72` and scored against film flown from 1977 on
(the five southeast rolls, where no digital frame exists). Score at each extra turn of the published
frame, best shift within 2.5 km; "0" means right as published.

| roll | frames | best turn | score there, and the best other turn |
|---|---|---:|---|
| `bc7481` | 131, 122 | 0 | 0.253, 0.051; 0.108, 0.040 |
| `bc7483` | 268, 274 | 0 | 0.176, 0.047; 0.228, 0.046 (about 1.0 and 1.2 km off its ground) |
| `bc7434` | 124, 241 | 0 | 0.055, 0.045; 0.049, 0.043 |
| `bc7327` | 247, 262 | 0 | 0.089, 0.035; 0.052, 0.051 |
| `bc7328` | 239 | 0 | 0.116, 0.059 (about 1.4 km off); 245 does not decide |
| `bc7329` | 19, 26 | 0 | 0.058, 0.039; 0.128, 0.037 |
| `bc7359` | 180, 206 | 0 | 0.131, 0.040; 0.139, 0.049 |
| `bc7362` | 2 | 0 | 0.117, 0.040; 92 does not decide |
| `bc7360`, `bc7361`, `bc7363`, `bc7364` | 111 and 103, 256, 288, 50 and 111 | 0 | by eye: lakes, a meadow, a gullied ridge, a river bend |
| `bc7381` | 114, 96 | 0 | 0.056, 0.043; 0.047, 0.041 |
| `bc5674` | 264, 254 | 270 | 0.046, 0.040; 0.053, 0.040: rotation 0, not 90 |
| `bc5675` | 2 | 270 | 0.050, 0.044: rotation 0, not 90 |
| `bcc73` | 19 | 180 | 0.063, 0.036: rotation 270, not 90; 23 barely decides (0.044, 0.043) |
| `bcc74` | 38 | 180 | 0.055, 0.040: rotation 270, not 90 |

By eye, the valley in `bc5674` 264 and `bc5675` 2 runs southeast from the town where `bcc72` 125 shows
it running northeast: a quarter turn.

**Corrected the same day.** Frames 123 and 141 to 146 were first called unconfident because the 2013
and 2019 answers differ by 205 to 237 m there; each survey's match stands 0.09 to 0.28 clear of every
other place and turn. Only 147 has no match. Off the 2019 answer, the line fit would have been 40 to
160 m worse for them.

### What the overlap measured, and the terrain (2026-12-28)

Run `data/logs/rotation_overlap/20261228T142951Z`, fly 0.24.3, 68 minutes. The controls, the replay and
all three rows already in the table reproduced.

| result | rolls |
|---|---|
| decided at the published value, 90 | `bc7328`, `bc7359`, `bc7360`, `bc7362`, `bc7363`, `bc7364`, `bc7381`, `bc7434`, `bc7481` |
| decided at another value | `bc5675` 0 (was 90), `bcc74` 270 (was 90) |
| did not decide; the picture matches | `bc7327`, `bc7329`, `bc7361`, `bc7483`: stay `assumed_by_series` at 90 |
| did not decide; the picture shows it turned | `bc5674` 0, `bcc73` 270: `reviewed`, the owner |

Every roll that decided agrees with its picture, so none is held back.

**A modern frame is not a safe reference while its own roll is only assumed.** `bcc73` 19 matched a 1980
frame when turned and `bcc73` 23 matched a 2000 frame as published, which cannot both be. The terrain
model settled it: `bcb00003`, the 2000 roll, is itself a half turn out in all 8 published frames.
Pictures: `data/logs/render/20261228-rotation/` (`a` to `d`: frame | valley floor in blue).

**Seen on the way, not fixed here:** `bc7483` 268 and 274 lie about 1.0 and 1.2 km off the ground the
2012 frames show, `bc7328` 239 about 1.4 km and `bc7434` 124 about 1.9 km. `bc5688`'s footprints are
also too large, by a median of 6% against 2019.

### The test suites, run in parts (2026-12-28)

`tests/test_aoi.R` spends most of its time starting worker clusters, about 30 s each on a busy
machine. Run as 7 independent parts it takes 75 to 106 s against 272 s, with every assertion
accounted for; the Python suite, one process a file, 57 s against 163 s. The two runners are helpers
under the ignored `data/logs/scratch87/`, so they are not in the repo.
