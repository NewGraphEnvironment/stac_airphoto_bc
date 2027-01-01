# morr_ff04 — Upper Wedzin Kwa (Morice) floodplain

Generated 2026-12-31

## Summary

- Frames in the 8 km fetch window: **17691**
- Frames selected: **12456** (11354 by footprint, 1102 because already published)
- Year range obtained: **1964–2019**
- Floodplain: layer `all_ff04` (in_wsg TRUE) of `https://stac-floodplains-bc.s3.us-west-2.amazonaws.com/morr_all_ff04/floodplain.gpkg`, item https://images.a11s.one/collections/stac-floodplains-bc/items/morr_all_ff04, sha256 `fc4a97a2677de5702b8b318e9632dd797e233fa02a786bb8130573a2adfa61f2`; catalogue queried 2026-12-05T02:58:52Z

## Selected by era

|era       | selected|
|:---------|--------:|
|1980_1999 |     6959|
|2000plus  |     2874|
|pre1980   |     2623|

## Every frame accounted for, by era

|era       | footprint_misses_aoi| no_thumbnail_url| selected| withdrawn| georef_failed| no_bearing|
|:---------|--------------------:|----------------:|--------:|---------:|-------------:|----------:|
|1980_1999 |                 2544|               88|     6959|       177|             0|          0|
|2000plus  |                  867|                0|     2874|         0|             2|          0|
|pre1980   |                 1141|              415|     2623|         0|             0|          1|

## How each footprint was sized

|footprint_terrain | frames|
|:-----------------|------:|
|dem_agl           |  15739|
|gsd_scaled        |   1915|
|nominal_scale     |     37|

- Frames with a terrain-corrected footprint: **15739**
- `dem_coverage` range: **1–1**
- Frames below fly's 0.95 coverage threshold: **0**

## Where rotation, placement and height came from (selected frames)

|rotation_source   | frames|
|:-----------------|------:|
|(none: digital)   |   1424|
|assumed_by_series |   7620|
|disputed          |    259|
|measured          |   2162|
|reviewed          |    991|

|placement_source | frames|
|:----------------|------:|
|correlator       |    125|
|none             |  12310|
|roll_model       |     21|

|height_source       | frames|
|:-------------------|------:|
|(not judged)        |   1424|
|corrected_unit_slip |      4|
|implausible         |     18|
|reported            |  11010|

- Rolls at `assumed_by_series`: `bc4262`, `bc4269`, `bc5302`, `bc5303`, `bc5307`, `bc5309`, `bc5481`, `bc7327`, `bc7329`, `bc7361`, `bc7708`, `bc7723`, `bc7726`, `bc7736`, `bc7739`, `bc7744`, `bc7745`, `bc7796`, `bc78030`, `bc78099`, `bc78100`, `bc78118`, `bc79013`, `bc79173`, `bc82042`, `bc83046`, `bc83047`, `bc83048`, `bc83059`, `bc87062`, `bc88016`, `bc88017`, `bc89033`, `bc89035`, `bc89041`, `bc89073`, `bc89074`, `bcb01001`, `bcb01002`, `bcb03008`, `bcb94044`, `bcc01002`, `bcc01004`, `bcc01006`, `bcc03008`, `bcc06054`, `bcc06149`, `bcc07020`, `bcc07021`, `bcc07046`, `bcc07051`, `bcc07052`, `bcc07053`, `bcc07054`, `bcc07055`, `bcc07062`, `bcc07063`, `bcc07067`, `bcc1036`, `bcc195`, `bcc430`, `bcc433`, `bcc434`, `bcc763`, `bcc801`, `bcc802`, `bcc90025`, `bcc90038`, `bcc90039`, `bcc90040`, `bcc90045`, `bcc90068`, `bcc92099`, `bcc92101`, `bcc92102`, `bcc92104`, `bcc92105`, `bcc94040`, `bcc94056`, `bcc94061`, `bcc94067`, `bcc94069`, `bcc94070`, `bcc94071`, `bcc94073`, `bcc94148`, `bcc942`, `bcc95054`, `bcc95055`, `bcc95056`, `bcc95057`, `bcc95058`, `bcc95059`, `bcc96049`, `bcc96050`, `bcc96063`, `bcc96066`, `bcc96067`, `bcc96068`, `bcc96069`, `bcc96071`, `bcc96096`, `bcc96099`, `bcc96100`, `bcc96103`, `bcc96111`, `bcc96123`, `bcc96138`, `bcc96141`, `bcc96142`, `bcc96156`, `bcc96157`, `bcc96160`, `bcc96161`, `bcc96162`, `bcc97146`, `bcc97147`, `bcc97149`, `bcc97150`, `bcc97151`, `bcc97152`, `bcc97156`, `bcc97160`, `bcc97161`, `bcc992`, `bcc995`
- Rolls at `disputed`: `bc81050`, `bcc668`
- `bc5xxx` rolls flown 1975-76, **review each by eye**: `bc5671`, `bc5688`, `bc5710`

## Why frames were rejected

|rejected_reason      | frames|
|:--------------------|------:|
|footprint_misses_aoi |   4552|
|georef_failed        |      2|
|no_bearing           |      1|
|no_thumbnail_url     |    503|
|selected             |  12456|
|withdrawn            |    177|

Rejection reasons:

- `no_footprint` — `fly` could not size this frame, so it has no ground
  footprint to select on. Keyed on `footprint_terrain` being absent, which
  is the property itself; it used to be keyed on a `footprint_basis` string
  fly stopped writing once it could size digital frames, and those frames
  then fell through to `footprint_misses_aoi` — reported as *sized, but
  missing the AOI* for a frame that was never sized at all.
- `footprint_misses_aoi` — sized, but the ground footprint does not reach
  the AOI. Expected: the window is buffered by 8 km precisely so no
  overlapping frame is missed, and most of that buffer does not overlap.
- `withdrawn` — a frame on a roll listed in `data-raw/withdrawn_roll.csv`: it
  shows other ground than where it would be published, so it is withheld, even
  where it is already published, until the roll is placed (#94).
- `no_bearing` — a film frame with no adjacent roll neighbour in the window,
  so fly draws its footprint axis-aligned. Its per-roll rotation would place
  the picture as though the aircraft flew due north, so it is withheld.
- `no_rotation_rule` — a film frame on a roll with no measured rotation and
  no series default (`aoi_rotation_default()`), such as the 1963 `bc4xxx`
  rolls. Its scan orientation is unknown and a wrong guess turns the picture a
  quarter or half turn, so it is withheld until the roll has a rotation (#54).
- `no_thumbnail_url` — the catalogue has no thumbnail for this frame.
- `fetch_failed` / `georef_failed` — the frame was selected and the
  pipeline could not produce an asset for it.
