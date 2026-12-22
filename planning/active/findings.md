# Findings — Backlog move 1: repo front matter, and CLAUDE.md under budget (#73)

## Issue context

**If we do it:** the README carries the hex sticker, a licence and a current sister-collection line, and CLAUDE.md drops back under its 30 KB budget above the conventions marker, with its design records kept in `research/`. **If we never do:** the code stays public with no reuse rights, the README keeps a stale count, and every session here keeps loading 36 KB of design history.

Move 1 of [`planning/backlog.md`](https://github.com/NewGraphEnvironment/stac_airphoto_bc/blob/main/planning/backlog.md). Run `/planning-init <this issue>`: one phase per batch, one PR.

When the plan finds that a batch, or one of its members, is more than one PR's work, it carries the first piece and files each other piece as its own issue naming move 1, and places it nowhere in the backlog file.

## Batch 1: Repo front matter

**Why here:** one README render carries all three.
**Touches:** `README.Rmd`, `README.md`, a new `LICENSE`, `data-raw/make_hexsticker.R`, `man/figures/logo.png`, `man/figures/logo_small.png`. The sticker script is under data-raw, so its commit moves `pipeline_sha`; the next build re-runs 01 anyway.
**Decided at the gate:** the licence, MIT as the sibling catalogues.

| issue | title |
|---|---|
| #15 | Add hex sticker to README |
| #50 | Add a LICENSE (MIT, matching the other stac_* catalogues) |
| #51 | README: the stac_elevation_bc sister line says ~58k GeoTIFFs; it reports 102,460 |

## Batch 2: CLAUDE.md and the scripts README

**Why here:** #49's stale sentence sits in the Pipeline section #67 trims, so one pass over CLAUDE.md. Measured 2026-12-18: 36,183 bytes above the marker, up from 33 KB when #67 was filed. The pinned stacs (v0.6.0) probes the API and the host on `register --dryrun`, so the sentence is stale in both `scripts/README.md` and `CLAUDE.md`.
**Touches:** `CLAUDE.md`, `scripts/README.md`, and a new research directory with its README and one topic file per design record.
**Decided at the gate:** nothing.

| issue | title |
|---|---|
| #67 | CLAUDE.md is 33 KB above the marker: move design records to research/ |
| #49 | scripts/README: --dryrun now probes the API and host (on the next stacs pin) |


## Errors Encountered

| Error | Resolution |
|-------|------------|

## Sticker render (Phase 1)

- On a machine without Helvetica, the template's `Helvetica` is not found, and showtext falls back to `sans` (warnings only); both PNGs read cleanly at either size.
- `title:` → `pagetitle:` plus a body `# ` heading: README.md loses the setext title and gains the heading with the `<img>`; index.html keeps `<title>stac_airphoto_bc</title>`, and the sticker is embedded as a data URI with `align="right" height="139"`.
- The local `data/stac/collection.json` has `license: proprietary`, so the README licence line says what MIT does not cover. Whether the catalogue should carry a licence like the siblings' CC BY is not in this move.

## CLAUDE.md budget (Phase 2)

- The shared drift check warns above 30,000 bytes (`ABOVE_WARN=30000`, `awk 'NR < m'` up to the marker). Measured 36,183 before, 28,168 after.
- A first pass (Current State history, parallel mechanics, floodplain mechanics, receipt blocks, COG bands) left 29,515: under the line with no headroom. The second pass moved check internals, PAT-B detail and the rotation rationale, to 28,047, then 28,168 once the fly export line got its parameters back.
- The move was done by a one-off script, each block asserted to occur once, the removed text written verbatim into `research/`; `collection_history.md` was then rewritten by hand into chronological order, keeping every figure.
- stacs v0.6.0 README: `--dryrun` "writes nothing, and it still reaches the host, and for `register` the API too"; `all` and `ids` stop before fetching any item body. Nothing here runs `--dryrun` (no CI, no script, no test), so #49's offline check is empty.
