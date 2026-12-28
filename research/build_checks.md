# How the render and reuse checks decide

**Verified:** as of the dates in the text; moved from `CLAUDE.md` on 2026-12-21 · **Issues:** #40, #53, #59, #64, #67, #74 ·
**Produced by:** `scripts/cog_render-compare.py`, `scripts/georef_reuse-check.R`, `scripts/window_agree-check.py`

What the render check compares, how the reuse check reaches its verdict, what the reuse key leaves out, and what the window check can and cannot see. When to run each, and the commands, are in `CLAUDE.md` (Pipeline).

## What the render check compares

For each frame it drew, it compares the bytes (sha256) and counts differing pixels
at full resolution and at every overview level. A frame not yet published is
reported, not fatal. Output goes to `data/logs/render/<stamp>/` (PNGs plus
`summary.csv`); the only things read are the item JSONs, the local COGs and the
bucket.

## How the reuse check decides

The check re-sizes every window under the installed fly and lists what moved (against
the window, so run it before 01). Then it re-warps frames into a temp dir and compares
each with its GeoTIFF on disk; its verdict is keyed on the manifest's footprint
digest, so it does not depend on the order. It withdraws every pair into the
installed fly when it starts. On a pass it records a pair for each fly that wrote a
frame it judged unchanged, so a sampled run can leave a pair withdrawn, and 02 then
regenerates those frames. Output goes
to `data/logs/reuse/<stamp>/`.

## What the reuse key does not cover

02 keeps a GeoTIFF whose rotation, bearing, footprint digest and source md5 are unchanged,
from a fly pair the reuse check passed. #59 listed what that leaves out:

| input | now |
|---|---|
| 02's own `fly_georef()` call | a test in `tests/test_aoi.R` pins `aoi_georef_job()`, and fails naming the remedy when it changes. No manifest column: that would need a migration for a call that rarely moves |
| the R stack's GDAL, PROJ and terra | not gated. The manifest records sf's and terra's versions and the GDAL each links, per row, since #52 (blank, meaning unknown, on every row written before), and the receipt carries them; PROJ is recorded nowhere. Gating would make an R library update regenerate and relabel every frame. A reused frame names the toolchain that did write it |
| the manifest holds the ledger's rotation, fly and 03 read the window's | `aoi_georef_jobs()` refuses a frame on which the two differ. They agreed on every row on 2026-12-22 |
| 05 applies neither reuse gate | not gated. 05 needs the stamp of a finished 03 run on the same manifest (`require_cog_env()`, #52), and that run applied both gates |

## What the window agreement check can see

It compares the frames two windows share: 3,752 on 2026-12-22, all in agreement. 18,399 of
the 20,999 published frames are in one window only, so it also reads the manifest and
counts the GeoTIFFs whose window now records another footprint. That is a report and not a
refusal, because a rebuild moves frames on purpose. `--snapshot` is the refusal, for a
rebuild that is meant to move nothing: it compares each frame's footprint, bearing and COG tags,
from 03's own `frame_tags()` less the fly and the commit. A replaced source JPG is in no window, so neither sees one; 02
does, by its md5.

## The fly 0.24.3 check and dry run of 2026-12-22

**Reuse check** (`--n=30000`, so every selected frame; 62 minutes). 20,999 GeoTIFFs came out
byte-identical and none differed in its tags. No footprint, bearing, height source or basis
changed in any of the five windows. The two selected frames with no GeoTIFF are #63's. It
recorded two pairs into 0.24.3: from 0.19.0 (9,828 frames) and from 0.24.2 (11,171).

**Its "50 or more warnings"** (#59) are 270 messages, all from fly:

| messages | about |
|---|---|
| 224 | sizing: 147 on frames outside the DEM, 39 on frames less than 95% covered by it, 22 on a flying height that cannot be reconciled, 10 on feet-to-metres slips, 4 on frames with no way to size, 1 on a missing bearing, 1 on a missing footprint |
| 44 | the frame-border mask declining, two messages for each of 22 frames, which keep their black collar (#78) |
| 2 | #63's two frames, skipped rather than stretched |

R prints only a count past 50, so read them with `options(warn = 1)`.

**`srcnodata = "0"` for those 22 was tried and dropped** (2026-12-28, #78). fly applies it only where
the mask declined, so it would have reached them alone. Warped into a temp folder without it, all 22
match the published build's GeoTIFF byte for byte; with it:

| roll | frames | what happens | exactly-black pixels in the middle 80% of the thumbnail |
|---|---:|---|---:|
| `bc89069` | 16 | most of the collar goes, and shaded forest is speckled with holes | 311 to 6,711 (0.03 to 0.67%) |
| `bcb01002` | 5 | the collar stays, with ragged scraps cut out of it | 8 to 43 |
| `bcc07062` | 1 | part of the collar goes, and dark ground is speckled | 231 |

A JPEG collar is near black, not black, and `srcnodata` matches one value exactly. None of the 117
frames written between 2026-12-22 and 2026-12-28 had its mask declined, so the 22 are all of them.
A change that moves only some rasters fails the reuse check by design, and a failure withdraws every
recorded fly pair: take those frames out of the manifest first, and prove them apart.

**Dry run** of 01, 02, 03 and 05 for every AOI, on a copy-on-write clone of `data/`:

| stage | result |
|---|---|
| 01 | the same frames selected and ledgered. Ledger doubles moved by at most 2.9e-15 relative, once, from the exact parse (#70) |
| `--snapshot` | 0 of 35,220 window frames moved |
| 02 | 0 GeoTIFFs written; the manifest byte-identical |
| 03 | 0 COGs written, 20,999 unchanged |
| 05 | 0 of 20,999 items, 0 receipts and not the collection differ |

01 alone reorders the era rows and columns of the reports in `data/reports/`; 02 puts them
back, so after both only the date differs.

**Killed run**, on the clone. `se_a`'s 173 GeoTIFFs were deleted and 02, with its four workers,
was killed (SIGKILL) while a warp was being written. That left 5 whole GeoTIFFs, one 3 MB
partial file, and no manifest row for any of the 173. The re-run deleted the partial,
regenerated the 5 with the rest, and all 173 matched the published build's files byte for
byte. No other AOI's row moved.

**Test harness**, on the clone, cut off before its COG stage: 42 sampled frames written, each
with a manifest row, all byte-identical to 02's.

**Serial against parallel** (`georef_parallel-check.R`): 511 of 511 files identical.
