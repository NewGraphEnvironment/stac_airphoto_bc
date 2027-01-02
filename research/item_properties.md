# What each item and COG carries

**Verified:** as of the dates in the text; moved from `CLAUDE.md` on 2026-12-29 · **Issues:** #16, #21, #23, #30, #47, #52, #53, #54, #60 ·
**Produced by:** `scripts/airphoto_props.py`, `scripts/03_cog.py` and `scripts/05_stac_register.py`, which write them

The properties and assets of a STAC item and the GDAL tags of its COG, with what each value means.
`CLAUDE.md` keeps the rules a run follows (Item properties and COG tags). Counts over the published
items are in `catalogue_metadata.md`.

## An item

One STAC collection (`stac-airphoto-bc`), one item per physical photo (`airp_id`), multiple assets:

```json
{
  "id": "695106",
  "properties": {
    "title": "695106 — bc5281_084 — 1968-07-15",
    "airphoto:georef_metadata": false,
    "airphoto:media": "Film - BW",
    "airphoto:bcgs_tile": "093l01044",
    "airphoto:nts_tile": "093L01"
  },
  "assets": {
    "thumbnail":     { "href": ".../thumbs/1968/bc5281_084_thumb.tif" },
    "visual":        { "href": ".../scans/1968/bc5281_084.tif" },
    "flight_log":    { "href": "...logbooks/...jpg", "roles": ["metadata"] },
    "patb_georef":   { "href": "...patb_files/...", "roles": ["metadata"] }
  }
}
```

## Embedded COG metadata

Each COG carries GDAL tags (visible in QGIS Layer Properties → Information):
`AIRP_ID`, `PHOTO_DATE`, `SCALE`, `FILM_ROLL`, `FRAME_NUMBER`, `FOCAL_LENGTH`, `FLYING_HEIGHT`, `FILENAME`,
and since #23 `FOOTPRINT_BASIS`, `HEIGHT_SOURCE`, `ROTATION`, `ROTATION_SOURCE`,
`PLACEMENT_SOURCE`, `SHIFT_X_M_3005`, `SHIFT_Y_M_3005`, `FLY_VERSION`, `FLY_SHA`, `PIPELINE_SHA`.

Set by `03_cog.py` on an in-memory copy before the one COG write (#30), never on a
finished COG (why: `research/cog_bands.md`). No run timestamp is tagged: the write is
deterministic, so an unchanged frame keeps its bytes and its checksum.

## Catalogue metadata on items (#21)

Ten `airphoto:` properties and three `metadata`-role assets, built by
`scripts/airphoto_props.py` — the single source both the generator and the
backfill read, so they cannot drift.

| property | note |
|---|---|
| `scale`, `focal_length`, `flying_height`, `film_roll`, `frame_number` | predate #21 |
| `media` | the catalogue's film/sensor, e.g. `Film - BW` |
| `georef_metadata` | **boolean.** `Y`/`N` in the catalogue; `bool("N")` is `True`, so the coercion is explicit and anything else omits the key |
| `ground_sample_distance` | **centimetres.** `0` is a missing-value sentinel (473 digital frames; smallest real value 12) and is omitted, not published |
| `bcgs_tile` | lowercase, e.g. `093l01044`; mixes 1:20,000 / 1:10,000 / 1:5,000 |
| `nts_tile` | uppercase, e.g. `093L01` |
| `footprint_basis` | from `fly`, not the catalogue; absent on items published before #16 |

Assets `patb_georef`, `camera_calibration` and `flight_log` link the catalogue's
retrievable files. Their contents are **not** parsed — see `catalogue_metadata.md`.

## Build properties on items (#23, #30)

From `data/window/<aoi>.parquet` via `airphoto_props.build_properties()`, and
mirrored in the COG tags; `stac_validate.py` refuses an item whose tags and
properties disagree.

| property | note |
|---|---|
| `airphoto:rotation`, `airphoto:rotation_source` | film only. `measured` (a measurement decided it and no person has looked: the orthophoto correlator, or the roll's own overlapping frames) / `reviewed` / `disputed` (`bc81050`, `bcc668`) from `aoi_rotation_table()`, which reads `data-raw/rotation_roll.csv` (imported) and `data-raw/rotation_roll_overlap.csv` (written by `data-raw/rotation_calibrate-overlap.R`, #60) and refuses a roll in both; `assumed_by_series` from `aoi_rotation_default()` (the series rule: `research/rotation_placement.md`); a roll with no rule has none, and a frame on it is withheld as `no_rotation_rule` unless already published (#54) |
| `airphoto:placement_source`, `airphoto:shift_x_m_3005`, `airphoto:shift_y_m_3005` | from `aoi_placement_table()`, which reads `data-raw/placement_frame.csv` (imported) and `data-raw/placement_digital_shift.csv` (measured here against digital frames, #91; it overrules an imported `none`): `manual` / `correlator` (the frame's own fit) / `roll_model` (its roll's bias, or its matched neighbours' positions) / `none`; metres east/north, applied to the raster after georeferencing, never to the centroids |
| `airphoto:height_source` | fly's: `reported`, `corrected_unit_slip` (fly#54), `corrected_roll_table` (fly#60, logbook-read roll heights), `implausible`; absent where fly did not judge a height (GSD-sized digital). Open vocabulary: fly owns it |
| `processing:software`, `processing:version` | what wrote the raster (processing extension v1.2.0, #47), from the frame's georef manifest row since #53, so a frame reused across a fly bump keeps its own. `processing:software` is `{"fly": "<fly_version>+<fly_sha>"}`, semver build metadata; `processing:version` is `pipeline_sha`, the last commit that changed the code (`scripts/`, `data-raw/`, markdown excluded), so a docs commit between a run and its publish does not relabel it; `<commit>-dirty-<hash>` when that code had uncommitted changes (`scripts/pipeline_sha.sh`, shared by R and Python). `03_cog.py` refuses windows stamped with another |
| `processing:datetime` | the COG's mtime, which moves only when its bytes do; since #52 the receipt's `context.time`, spelled `…Z` |
| `receipt:recipe_id` | the receipt's recipe identity (#52, `provenance_receipts.md`) |
