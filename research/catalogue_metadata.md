# What the BC Data Catalogue's metadata holds for the published frames

**Verified:** as of the dates in the text; moved unchanged from `CLAUDE.md` on 2026-12-21 · **Issues:** #21, #23, #62, #67 ·
**Produced by:** the local item JSONs (v1.2.0) and `scripts/06_catalogue_fetch.R`, 2026-12-05

Counts of the catalogue metadata the items carry, and why the PAT-B files are linked rather than read. Which properties and assets an item carries is in `CLAUDE.md` (Catalogue metadata on items).

## Catalogue metadata counts

Measured over all 20,999 published items (local item JSONs, v1.2.0), 2026-12-05:
`georef_metadata` true on 3,991, `patb_georef` 3,991, `camera_calibration` 3,518,
`flight_log` 16,517. `georef_metadata_ind` and `patb_georef_url` are perfectly
diagonal over the same 20,999 catalogue rows (`06_catalogue_fetch.R`).

## PAT-B files (#21)

- **PAT-B files are linked, not parsed** (#21). They arrive in four spellings —
  `.ori`, `.ORI`, `.zip`, `.csv`, `.OR` — keyed three different ways (by
  `airp_id`, by `roll_frame`, and by an internal photo number we have no join
  for), and they are **shared bundles**: 3,991 items point at **14** distinct
  files (2026-12-05, all 20,999 items), so an asset href does not identify which record inside the file is this
  frame. #23 did not read them: it sizes with fly and a DEM, which the private
  validation checked against these solutions (width within 0-2%). Reading the
  exterior orientation directly is still open.
