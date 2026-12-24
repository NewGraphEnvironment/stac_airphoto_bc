# Findings — Backlog move 3: publish the withheld Morice floodplain frames (#75)

## Issue context

**If we do it:** the 81 Morice floodplain frames on the five 1964 bc4xxx rolls, withheld as `no_rotation_rule`, are published with measured rotations, and the two bcd13305 frames that fail to warp are published or their cause is recorded. **If we never do:** those 83 frames stay out of the collection at every build.

Move 3 of [`planning/backlog.md`](https://github.com/NewGraphEnvironment/stac_airphoto_bc/blob/main/planning/backlog.md). Run `/planning-init <this issue>`: one phase per batch, one PR. It waits on move 2, whose window check and fly pin the rebuild runs on.

When the plan finds that a batch, or one of its members, is more than one PR's work, it carries the first piece and files each other piece as its own issue naming move 3, and places it nowhere in the backlog file.

**Before anything else, run 01 for every AOI, on this move's committed code.** Since move 2, 02 stops when the AOIs' windows were not all built on the code checked out, and the live windows predate it. A roll table or script change in this move does the same again, so commit first, then run 01 for every AOI, then 02.

## Batch 4: The Morice floodplain gaps

**Why here:** both add withheld frames to `morr_ff04`, so one rebuild and one publish.
**Touches:** `data-raw/rotation_roll.csv`, `scripts/aoi.R`, `data/reports/morr_ff04.md`, `research/rotation_placement.md`, `research/collection_history.md`, `NEWS.md`.
**Decided at the gate:** how the five rolls are measured, and whether the series gets a default in `aoi_rotation_default()`. A wrong rotation publishes a frame a quarter or half turn out.

| issue | title |
|---|---|
| #60 | Measure the scanning rotation of the 1964 bc4xxx film rolls |
| #63 | Two 2013 digital frames (bcd13305 100-101) fail to warp after sizing from an inferred format |

## Plan-mode exploration (2026-12-23, read-only, fly 0.24.3)

### The withheld frames (`data/select/morr_ff04.csv`)

| roll | year | `no_rotation_rule` | `footprint_misses_aoi` |
|---|---|---:|---:|
| `bc4260` | 1964 | 0 | 18 |
| `bc4261` | 1964 | 28 | 12 |
| `bc4262` | 1964 | 28 | 9 |
| `bc4269` | 1964 | 15 | 14 |
| `bc4277` | 1964 | 10 | 20 |

All 81 are `Film - BW`, have a thumbnail URL, a bearing, and `height_source` `reported`. The
eight 1963 rolls (`bc4134`, `bc4154`, `bc4155`, `bc4156`, `bc4159`, `bc4164`, `bc4165`,
`bc4166`) are `footprint_misses_aoi` or `no_thumbnail_url` on every row. Ledger outcomes for
the AOI: 12,552 selected, 2 `georef_failed`, 81 `no_rotation_rule`.

In the other ledgers: `neexdzii_kwa` holds 312 `bc4xxx` rows, all 1963, none selected; `se_c`
holds 11 on `bc4239` and `bc4240` (1964), all `footprint_misses_aoi`; `se_a` and `se_b` hold
none. No ledger but `morr_ff04` has a `no_rotation_rule` or `georef_failed` row.

### Whole rolls (`data/neighbours/morr_ff04.parquet`)

| roll | frames | with thumbnail | focal length | scale |
|---|---:|---:|---|---|
| `bc4260` | 261 | 261 | 305 | 1:15,840 |
| `bc4261` | 252 | 252 | 305 | 1:15,840 |
| `bc4262` | 278 | 278 | 305 | 1:15,840 |
| `bc4269` | 274 | 274 | 305 | 1:15,840 |
| `bc4277` | 269 | 269 | 305 | 1:15,840 |

### fly's overlap measurement

- `fly::fly_rotation_calibrate(photos_sf, dest_dir, max_legs = 6, mask, mask_threshold)` takes
  whole rolls as catalogue centroids with `film_roll`, `frame_number` and
  `thumbnail_image_url`, downloads the thumbnails, and returns one row per roll: `rotation`
  (or `NA`), `state`, and list-columns `legs` and `pairs`.
- A leg is six or more frames adjacent by frame number on one bearing; a leg longer than 11
  frames is scored on its central 11. A roll's state is `shipped` when at least two decisive
  legs agree and two of them are on bearings 90° or more apart. Other states:
  `legs_disagree`, `single_direction`, `one_decisive_leg`, `no_decisive_leg`,
  `thumbnails_unavailable`, `legs_unscorable`, `no_qualifying_leg`.
- It cannot see a scan mirrored about the flight line, and its verdict is for the public
  thumbnail.
- fly's shipped table, `inst/extdata/film_rotations.csv`, has 57 rolls. Three are 1964
  `bc4xxx`, all 305 mm, all 270: `bc4218`, `bc4234`, `bc4261` (legs on bearings 90.9, 89.7 and
  271.3, frames 142-215, 216-252, 113-141). `bc4260`, `bc4262`, `bc4269` and `bc4277` are in
  `film_rotations_excluded.csv` as `not_sampled`.
- Rolls in both fly's table and `data-raw/rotation_roll.csv`: `bc5282` (0 in both) and
  `bc83062` (90 in both). Every other roll of ours is `not_sampled` in fly's.
- `fly_georef()` takes a rotated film frame's rotation from the `rotation` column first, then
  its shipped table, then refuses. This pipeline supplies the column, so the value it supplies
  is the one used.
- Rolls in the `morr_ff04` neighbour cache that `rotation_roll.csv` labels `reviewed`, one per
  value the table holds, for the script's controls: `bc5301` (1968, 0, 284 frames), `bc7325`
  (1971, 90, 283), `bc5688` (1975, 180, 233).

### The two `bcd13305` frames (`data/window/morr_ff04.parquet`)

| frame | id | `camera_calibration_url` | `patb_georef_url` | `georef_metadata_ind` | `footprint_basis` | `footprint_terrain` |
|---|---|---|---|---|---|---|
| 099 | 2073142 | `…/121201_2011.zip` | `…/d_003_fi_13_georef.zip` | Y | `Digital - Colour` | `gsd_scaled` |
| 100 | 2073143 | none | none | N | `inferred_format` | `dem_agl` |
| 101 | 2073144 | none | none | N | `inferred_format` | `dem_agl` |
| 102 | 2073145 | `…/121201_2011.zip` | `…/d_003_fi_13_georef.zip` | Y | `Digital - Colour` | `gsd_scaled` |

All four: focal length 92, `ground_sample_distance` 30, scale 1:20,000, 2013-09-02, bearing
270 to 271. The two failing rows have `width_source` `focal_length=92`. Inferred-format frames
elsewhere: `neexdzii_kwa` 519 rows (473 selected, on `bcd12xxx` rolls), `se_c` 15 (none
selected), `morr_ff04` 6 (these two, and 4 on `bcd12004` that miss the AOI). 01 does not call
`fly_camera_patb()`.

### What reads and states the facts this move changes

- `data-raw/rotation_roll.csv`: read only by `aoi_rotation_table()`, `scripts/aoi.R:181`.
- `ROTATION_SOURCES`, `scripts/airphoto_props.py:200`: `measured`, `reviewed`, `disputed`,
  `assumed_by_series`.
- `aoi_rotation_default()`, `scripts/aoi.R:221`; its tests, `tests/test_aoi.R:569-596`; the real
  table's vocabulary assertion, `tests/test_aoi.R:636`.
- 01's withholding branch, `scripts/01_fetch.R:254-262`, and its stop on a selected film frame
  with no rotation, `:271-279`.
- Report text naming the 1963-64 rolls, `scripts/aoi.R:2289-2292`.
- Prose stating the 81 or the two frames: `CLAUDE.md:20`, `NEWS.md:96-103` (a released
  section, not edited), `research/collection_history.md:26-29`, `research/rotation_placement.md:45-46`,
  `README.Rmd:80` and `:176`, `scripts/README.md:182-184`.
- `window_agree-check.py --snapshot` exits 1 on any frame whose footprint, bearing or COG tags
  changed; rotation and its source are COG tags, so the measured rolls' rows will be listed.
- 01 resolves the Neexdzii Kwa watershed through `fresh` on every run (`scripts/aoi.R:1516-1526`).
  First-party installs on the build machine: fly 0.24.3 (current), fresh 0.56.0 (newest 0.63.1).
- The import script's two source tables are unchanged between the commit stamped on
  `rotation_roll.csv` and the private repo's head.
- origin/main moved once during exploration: an empty `.nojekyll` file. Nothing the plan reads.

## From the Plan review (2026-12-23), each checked in the planning session

- `se_c`'s window has 15 rows on 1964 rolls `bc4239` and `bc4240` (11 in window, 4 padded
  neighbours), all with no rotation and none selected. `morr_ff04` has 166 on its five rolls
  (154 in window). `neexdzii_kwa`, `se_a` and `se_b` have none.
- fly's shipped table has `bcc72` (1972, 305 mm, colour film) at 270 on two decisive legs
  (bearings 82.4 and 262.8, frames 68-139 and 1-67, margins 0.092 and 0.101; mean scores on the
  first leg 0.21 at 0, 0.35 at 90, 0.20 at 180, 0.44 at 270). `se_a` and `se_b` each select its
  frames 125 to 129 (ids 1389712 to 1389716) at 90, `assumed_by_series`.
- The control rolls in the neighbour cache: `bc5301` 1968, 153 mm; `bc5688` 1975, 153 mm, six
  scales; `bc7325` 1971, 305 mm, 1:15,840 and 1:16,000.
- Thumbnails `bcd13305_099` to `_102` are each 884 x 972 pixels. fly's inferred format for
  focal length 92 is 100.3392 x 56.9088 mm, the width and height of the two calibrated DMC III
  cameras at that focal length. `fly_georef()` skips a frame whose corner mapping would stretch
  the image by more than 8% (`fly_gcp_stretch_max()`).
- `window_agree-check.py` prints at most 20 differences (`SHOW = 20`).
- fresh 0.58.0: every reader built on `frs_db_query()`, `frs_watershed_at_measure()` among
  them, returns 2D geometry.
- Not checked in the planning session: the reviewer's count of qualifying legs per roll, its
  6 GB estimate for the trial GeoTIFFs, that `aoi_georef_inputs()` needs `require_fly = FALSE`,
  and that `index.html` renders from `README.Rmd`.

## Phase 1: the overlap measurement, and why its gate stopped it (2026-12-24 UTC, fly 0.24.3)

Run `data/logs/rotation_overlap/20261224T020747Z/` (13 minutes, 8.4 GB of trial files by `du`); fly's return is
`calibration.rds`. Nothing was written to `data-raw/`.

| roll | state | rotation | decisive legs |
|---|---|---|---|
| `bc4260` | `no_decisive_leg` | | none of 6 |
| `bc4261` | `shipped` | 270 | 3 of 6, all 270 |
| `bc4262` | `one_decisive_leg` | | 1 of 6, at 270 |
| `bc4269` | `one_decisive_leg` | | 1 of 6, at **180** (margin 0.082) |
| `bc4277` | `shipped` | 270 | 3 of 6, all 270 |
| `bcc72` | `shipped` | 270 | 2 of 2 |
| `bc5301` (control, 0) | `shipped` | 0 | 2 of 6 |
| `bc7325` (control, 90) | `shipped` | 90 | 4 of 6 |
| `bc5688` (control, reviewed 180) | `shipped` | **0** | 4 of 6, all 0 |

Two refusals: `bc5688` against its reviewed value, and `bc4269`'s one decisive leg against the
series.

**Looked at beside frames whose placement owes nothing to a roll's rotation** (digital frames,
which fly maps with a measured constant; for `bcc72`, frames of three other film rolls on the
series value). Pictures in the run's `look/` folder. This is the session's reading, not a
person's review:

- `bc4261`, `bc4262`, `bc4269`, `bc4277`: 270 matches and the other three do not (lakes, creeks,
  avalanche tracks), on 2 to 4 frames a roll. So `bc4269`'s decisive 180 leg is a false verdict of
  the overlap method.
- `bcc72`: 270 matches (an airstrip, a road, a river) on three of the five published frames; the
  published 90 is a half turn out.
- `bc5688`: **the reviewed 180 is wrong; 0 is right.** Frame 136 shows a rail junction, a river
  bend and two bridges that match a 2013 digital frame at 0 and are reversed at 180. The review
  rested on one frame, where "the highway continues" at 180: a straight highway continues at 0
  as well. Its 31 published frames (123 to 153, in both Neexdzii Kwa and `morr_ff04`) are a half
  turn out. Frame 136 is also about 1.6 km from its true place (1.55 to 1.68 km against three digital frames), by the catalogue's own centroid.
  Whether the roll's other frames are, was not measured.
  Shift and best score at rotation 0 (and the score at 180), each a correlation of frame 136
  against one digital frame: `bcd13306_255` 1,609 m, 0.238 (0.192); `bcd13306_254` 1,554 m, 0.248
  (0.189); `bcd19503_441` 1,678 m, 0.291 (0.249). The shift is nearly due north each time.
- Correlating frames with reviewed film rolls of other years did not discriminate (margins under
  0.05 on 41 of 42 comparisons, the control included), so it was dropped.

The other 18 rolls decided by eye were marked right as shown, or agree with the correlator's own
value; `bc5688` is the only one a reviewer turned with no correlator value behind it.

## Phase 2: why the two `bcd13305` frames fail (2026-12-24 UTC, fly 0.24.3)

Handed what 02 hands fly (the roll's 53 window rows and the AOI's DEM), frame 099 is written and
100 and 101 are skipped, each with this one warning:

> bcd13305_100_rgb_thumb.jpg: image is 0.909:1 but the corner mapping would stretch it by 0.624x.
> Skipped rather than written squashed.

- The catalogue links no calibration and no PAT-B file for the two, so fly falls back to its
  `focal_length` 92 row: 100.34 x 56.91 mm, its `width_spread_pct` 15.2 over 2 cameras.
- The roll's camera, by the other 51 rows, is calibration `121201_2011`: DMC II, 87.09 x 79.21 mm
  at 92.01 mm, which is 0.909:1, the image's own shape. fly's table holds both.
- So the cause is the missing catalogue link and then fly's 92 mm fallback, which the image's
  shape contradicts. Nothing this pipeline passes is wrong. `aoi_georef_inputs()` does refuse the
  older fly's windows unless `require_fly = FALSE`, as the review read it.

## A comment edit costs a rebuild

`pipeline_sha` moves with any non-markdown change under `scripts/` or `data-raw/`, a comment
included, and 02 refuses windows built on another commit. Cutting one false sentence from a
comment stopped a run of 01 four minutes in. The next run took 3 h 51 min. So the review's
pass over comments ends before 01 starts.
