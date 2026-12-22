# How the render and reuse checks decide

**Verified:** as of the dates in the text; moved unchanged from `CLAUDE.md` on 2026-12-21 · **Issues:** #40, #53, #67 ·
**Produced by:** `scripts/cog_render-compare.py`, `scripts/georef_reuse-check.R`

What the render check compares and how the reuse check reaches its verdict. When to run each, and the commands, are in `CLAUDE.md` (Pipeline).

## What the render check compares (#40)

For each frame it drew, it compares the bytes (sha256) and counts differing pixels
at full resolution and at every overview level. A frame not yet published is
reported, not fatal. Output goes to `data/logs/render/<stamp>/` (PNGs plus
`summary.csv`); the only things read are the item JSONs, the local COGs and the
bucket.

## How the reuse check decides (#53)

The check re-sizes every window under the installed fly and lists what moved (against
the window, so run it before 01). Then it re-warps frames into a temp dir and compares
each with its GeoTIFF on disk; its verdict is keyed on the manifest's footprint
digest, so it does not depend on the order. It withdraws every pair into the
installed fly when it starts. On a pass it records a pair for each fly that wrote a
frame it judged unchanged, so a sampled run can leave a pair withdrawn, and 02 then
regenerates those frames. Output goes
to `data/logs/reuse/<stamp>/`.
