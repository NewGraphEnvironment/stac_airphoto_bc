# stac_airphoto_bc

## Unreleased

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
