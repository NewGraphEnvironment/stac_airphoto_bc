# How a floodplain AOI is fetched and recorded

**Verified:** as of the dates in the text; moved unchanged from `CLAUDE.md` on 2026-12-21 · **Issues:** #54, #67 ·
**Produced by:** `scripts/aoi.R` (`aoi_fetch_query_shape()`, `aoi_window_keep()`), `scripts/01_fetch.R`

The three ways a floodplain AOI such as `morr_ff04` differs from a watershed or a bounding box: its window, its source record, and where its provenance is kept. `CLAUDE.md` keeps the refusal and its remedy (The AOI is a parameter).

## What differs for a floodplain AOI (#54)

**A floodplain AOI** is one row of a layer in a `stac-floodplains-bc` item's
`floodplain` asset: for `morr_ff04`, the `in_wsg == TRUE` row of `all_ff04` in
`morr_all_ff04`, the MORR group's own ff04 floodplain (473.4 km²). It is read from
the asset on every run, never copied here, and its bytes must match the item's
`file:checksum`. Three things differ from the other types:
- **The window.** `st_buffer()` on its 115,132-vertex outline does not finish, so 01
  queries the WFS with the outline's bounding box widened by 8 km
  (`aoi_fetch_query_shape()`) and keeps the rows within 8 km of the outline
  simplified at 30 m (`aoi_window_keep()`). Candidacy still intersects footprints
  with the full outline. The DEM is cropped around the bounding box for the same reason.
- **The source record.** `data/centroids/<id>.source.json` records what the centroid
  cache was queried for: item, asset, layer, `in_wsg`, sha256, href and both
  distances. 01 resolves every AOI before the first fetch and refuses a cache whose
  record is missing or differs in any field. The remedy is to delete the four caches
  it names (centroids, record, neighbours, DEM). `FORCE_REFRESH` is not a remedy here:
  the check runs under it too, and setting it edits a tracked script, which dirties
  `pipeline_sha`.
  The report names the source in a "Floodplain:" line.
- **Provenance.** The sha256 is kept in that record and in the tracked report, not on
  items or COGs: a per-AOI value on a frame two AOIs share would make
  `load_windows()` refuse, and 05 keeps the first window row it reads.
