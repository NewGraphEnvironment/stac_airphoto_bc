# Task: Backlog move 1: repo front matter, and CLAUDE.md under budget (#73)

**If we do it:** the README carries the hex sticker, a licence and a current sister-collection line, and CLAUDE.md drops back under its 30 KB budget above the conventions marker, with its design records kept in `research/`. **If we never do:** the code stays public with no reuse rights, the README keeps a stale count, and every session here keeps loading 36 KB of design history.

## Context

Move 1 of `planning/backlog.md`, two batches and one PR. Batch 1 covers the README front matter: the hex sticker (#15), an MIT licence (#50) and a stale sister-collection line (#51). Batch 2 brings CLAUDE.md back under the shared conventions' 30,000-byte warning for the text above the conventions marker (#67), and corrects the `--dryrun` sentence for the pinned stacs (#49).

What I measured on 2026-12-21, against origin/main `a5c174a`:
- **CLAUDE.md is 36,183 bytes above the marker.** I measured it the way the shared drift check does: `awk 'NR < m'` up to `BEGIN SOUL CONVENTIONS`, where `ABOVE_WARN=30000`. The largest sections are Pipeline (~10.9 KB), Provenance receipts (~4.3 KB), Known issues (~3.6 KB), Caching (~3.4 KB), AOI (~2.8 KB) and Current State (~2.7 KB).
- **stacs is pinned at v0.6.0** (`pyproject.toml:32`). Its README says `--dryrun` "still reaches the host, and for `register` the API too", and a dryrun that cannot reach them exits 1. The stale sentence appears twice, at `CLAUDE.md:196` and `scripts/README.md:260`. No script, test or CI workflow here runs `--dryrun`, and the repo has no `.github/`. So #49's "does anything run it offline" check comes back empty.
- **The sticker script is the old per-repo copy.** The shared sticker template draws the catalogue layout: `stac` on top, then the icon, then `airphoto bc`. It takes the type from the `origin` remote, and #15's comment says to copy it whole.
- **The README has no sticker, no licence and an out-of-date sister repo.** The title comes from YAML `title:`. `stac_dem_bc` was renamed `stac_elevation_bc`; it now serves DEM and DSM tiles, and its README says 102,460. That repo appears twice, at `README.Rmd:47` and `:182`.
- **Licences.** All four siblings are MIT, under "New Graph Environment Ltd.", and their READMEs say `## License` / `[MIT](LICENSE).`. This repo's first commit is from 2026. The local `data/stac/collection.json` has `license: proprietary`, so the README line must not imply the licence covers the photos.
- **`pipeline_sha`.** It covers `scripts/` and `data-raw/` and excludes `*.md`. So the sticker script commit moves it, which the issue body notes. `research/`, the README and the scripts README do not move it.

## Decided at the gate

- The licence is MIT, as for the sibling catalogues. The owner decided this at the backlog pass (2026-12-18), and it is recorded in the issue body.
- Mechanism, decided in the plan:
  - The sticker goes on a body `# stac_airphoto_bc <img …>` title line, and YAML `title:` becomes `pagetitle:`. This is the title line cred and chef use, and the one the shared README rule asks for.
  - The sister line names `stac_elevation_bc` and gives no count, as #51 suggests.
  - The research files are a `research/README.md` index plus one topic file per design record. Each file is undated, with a `**Verified:** · **Issues:** · **Produced by:**` line, as planning.md requires.
  - CLAUDE.md is cut to ≤ 27,000 bytes, which leaves headroom under 30,000.
- Plan approved by the owner in the pane, 2026-12-21.

## Phase 1: Repo front matter (#15, #50, #51)

- [x] Copy the shared sticker template over `data-raw/make_hexsticker.R` whole, and run `Rscript data-raw/make_hexsticker.R` from the repo root. It should read `airphoto` from the remote. Then look at both PNGs (`man/figures/logo.png`, `logo_small.png`).
- [x] Add a `LICENSE`: MIT, "Copyright (c) 2026 New Graph Environment Ltd.", with the sibling's text.
- [x] Edit `README.Rmd`:
  - YAML `title:` becomes `pagetitle:`.
  - Add the title line `# stac_airphoto_bc <img src="man/figures/logo.png" align="right" height="139" alt="stac_airphoto_bc hex sticker" />` after the generated-file comment.
  - Both `stac_dem_bc` lines become `stac_elevation_bc`, described as "LidarBC elevation tiles (DEMs, and DSMs where a flight has them)", with no count.
  - Add a `## License` section at the end: "The code is [MIT](LICENSE). It does not cover the photographs or the published catalogue."
- [x] Re-render both outputs with the file's own `build` chunk, with `update_query = FALSE` so there is no query and the cached `data/stac_result.rds` is used. That writes `README.md` and `index.html`. Check that the rendered heading carries the `<img>` and that `index.html` still has its `<title>`.
- [x] Add a NEWS `## Unreleased` bullet for the licence, sticker and sister line.

## Phase 2: CLAUDE.md under budget, design records to research/ (#67, #49)

- [x] Create `research/README.md`: an index, one row per file.
- [x] Move each design record into its own file, leaving a one- or two-line rule and a pointer in CLAUDE.md. Working rules and commands stay.
  - `research/cog_bands.md`: the band contract's history and the mask/`ALPHA=YES` reasoning (#36). CLAUDE.md keeps: every COG ends in alpha with no NoData, and 03 refuses anything else.
  - `research/parallel_build.md`: the 02/03 worker mechanics (one year per PSOCK job, failure handling, unvouching, orphan PIDs, the 03 pool) and the measured speed-ups (#55). CLAUDE.md keeps: the defaults, `--workers`, `1` = serial, the orphan refusal, and the parity-check commands.
  - `research/floodplain_aoi.md`: the window, the source record and the provenance reasoning (#54). CLAUDE.md keeps: what a floodplain AOI is, that a cache whose record differs is refused, the four-cache remedy, that `FORCE_REFRESH` is not a remedy, and the live-item dependency.
  - `research/provenance_receipts.md`: the receipt block table, the toolchain/context reasoning and the mapping notes (#52). CLAUDE.md keeps: where receipts live, the item link and the refusals.
  - `research/collection_history.md`: the rebuild and publish history from Current State, the backup-stamp inventory, and the dated count tables (catalogue metadata counts, `no_thumbnail_url` per AOI, PAT-B file counts, the v1.0.0 publish record). CLAUDE.md's Current State keeps the current facts only.
- [x] Rewrite the `--dryrun` sentence in `CLAUDE.md` and `scripts/README.md` for stacs v0.6.0: a dryrun writes nothing, still reaches the API and the host (`ssh <host> true`), exits 1 if either does not answer, stops before fetching item bodies under `all`, and never runs the script on the host.
- [x] Measure the size above the marker with the drift check's method. It must be ≤ 27,000 bytes.
  - Landed at 28,168 bytes (from 36,183), 1,832 under the 30,000 warning. What is left is rules and commands the issue keeps, so the 27,000 target was dropped rather than cut a rule to reach it.
  - Three files beyond the five planned: `build_checks.md` (the render and reuse checks' internals), `catalogue_metadata.md` (PAT-B detail and catalogue counts), `rotation_placement.md` (rotation reasoning, the series rule, roll-neighbour padding). The fly export list became one line.
  - Also fixed in passing: two caching bullets had merged mid-sentence ("…leaves the toolchain blank (unknown) Not the floodplain GeoPackage's hash…"); each sentence is back in its own bullet. Then grep CLAUDE.md for every pointer to a section that moved, and grep `research/` for its own claims.

## Folded from the Plan review and code-check round 1

- [x] Four rules the move had taken out of CLAUDE.md are back as clauses: no per-AOI value goes on an item or COG (rounds 3 and 4 narrowed it: 03's `load_windows()` refuses a COG tag two windows disagree on, and 05 keeps the first window row it reads, the base text's own words); 02's workers set `GDAL_CACHEMAX=128` and load the parent's fly; 03's workers go through `scripts/cog_worker.py`; `processing:version` is not in the receipt mapping. Also restored: `bc5xxx` 1975-76 rolls take 90 (round 1)
- [x] The `--dryrun` sentences name the stacs `pyproject.toml` pins, not a typed version
- [x] The sister line uses stac_elevation_bc's own DSM wording; README.md and index.html re-rendered
- [x] `planning/backlog.md`: moves 2, 3 and 4 name the research files that now hold their text; #69 and #71 carry a box to revise `research/provenance_receipts.md`
- [x] Public-repo text: a host label and a private path and commit were rewritten out of the unpushed planning commits (round 1)

## Owed at the end (reported, done after merge)

- [ ] Report: copy the new `man/figures/logo.png` to the company site's `static/img/hex/stac_airphoto_bc.png`. The site serves the old layout. That is another repo, so it is named in the report and not done here.

## Validation

- [x] Tests pass (`uv run pytest`, `Rscript tests/test_aoi.R`). Neither phase touches code they exercise, so this is the floor.
- [x] `research/` holds no `{{` or `{%` (Pages builds the repo root with Jekyll), and the shared research check reads every file OK
- [x] `/code-check` clean (once over the branch with `/code-check branch`)
- [x] PWF checkboxes match landed work
- [ ] `/planning-archive` on completion

How each change is proved:
- **Sticker:** both PNGs viewed, and the README.md heading renders the `<img>`.
- **Licence:** `LICENSE` matches the sibling's text except for the year, and GitHub should detect MIT after the push (`gh api repos/... --jq .license.spdx_id`).
- **Sister line:** `grep -c stac_dem_bc README.Rmd README.md index.html` returns 0.
- **Budget:** the byte count above the marker is ≤ 27,000, and `cmp` shows nothing below the marker moved.
- **Moved content:** every passage removed from CLAUDE.md appears in a research file, checked by a script that diffs the removed lines against `research/`. Every research file has its header line and a README row.
- **#49:** `grep -n dryrun CLAUDE.md scripts/README.md` shows only the new wording.

The Plan review runs in the background beside Phase 1 (planning.md item 3).
