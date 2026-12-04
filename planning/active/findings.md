# Findings — Rebuild on fly 0.24.1: 264 published Neexdzii Kwa frames face the wrong way at flight-line ends (#53)

## Issue context

## Problem

Every published item was built on fly 0.19.0 (`processing:software` `{"fly": "0.19.0+0eeb977c3893"}`). fly is now 0.24.1. One change in between moves published frames: fly 0.20.0 ([fly#87](https://github.com/NewGraphEnvironment/fly/issues/87)) stopped turning **the last frame of a flight line** onto the jump to the next line, and takes the backward bearing instead. Those frames are published facing the turn, so their pictures are drawn rotated on the ground, by a median of about 90 degrees.

## Measured on neexdzii_kwa (2026-12-04)

The NK window (14,858 frames plus 874 roll neighbours, 15,732 in all) was sized with `fly_footprint(dem =)` twice, once with fly `0eeb977` (0.19.0) and once with 0.24.1. Both runs used the same cached centroids, neighbours and MRDEM grid that the published build used, and the window was built the way `01_fetch.R` builds it. The 0.19.0 run reproduces the published ledger exactly: bearing, `height_source` and `footprint_terrain` all match on all 14,858 frames.

- **264 of the 9,824 published NK frames change footprint** (2.7%; fly measured 2.88% across the whole catalogue). They fall on 129 rolls: 240 film frames and 24 digital.
  - Every one changes only because its bearing changed. 239 of the 264 turn by more than 10 degrees; the median turn is 89.7 degrees and the largest 180.
  - Area is unchanged to within 1% on 263 of the 264, and one frame shrinks by 1.9%. Turning a footprint does not change its area; the small changes come from the turned footprint covering slightly different terrain, which moves the elevation it is sized from.
- **No flying-height correction reaches these frames.** `height_source` moves on 0 frames, so the roll tables added in fly 0.21–0.23 (fly#91, fly#93) do not touch NK.
- **No infrared frame enters.** 0 window frames went from unsized to sized, so fly 0.21.0's infrared sizing (fly#89) adds nothing here.
- **Selection moves by 2 frames each way:**
  - `888782` (bcc432 196) newly reaches the AOI and would be added.
  - `888992` (bcc430 144) and `1584350` (bcc06039 178) no longer reach the AOI. Both are published, so the published-id union keeps them anyway.
  - `537478` (bcc92100 190) is published by the union and now also reaches the AOI by footprint.
- se_a, se_b and se_c were not measured.

## Decisions (2026-12-04, owner)

- **Option 1: rebuild only the frames whose footprint changed.** Unchanged items keep `{"fly": "0.19.0+..."}`, which stays true.
- **`888782` (bcc432 196), the frame that newly reaches the AOI, is added.**
- **The pipeline change is wanted for itself, not only for this rebuild.** When fly is bumped, a published frame whose raster-shaping inputs come out identical under the new fly (footprint digest, rotation, placement, source JPG) is reused rather than regenerated. The reason: new areas will be built on whatever fly is current, and any frame they share with an area already published must not force a rebuild of it. How much is shared varies: a quick estimate (scale-sized footprints, no DEM) for a MORR ff04 floodplain AOI finds 11,514 candidate frames with thumbnails, of which 538 (4.7%) are already published under neexdzii_kwa; a BULK floodplain AOI would share far more, since the Neexdzii Kwa lies inside it.
- **Where the reuse happens: at 02/03, not at 01.** `03_cog.py` already refuses two AOI windows that disagree on a shared frame's footprint digest, rotation or placement, and refuses windows built on different fly versions or commits (`run_constants()`: "Re-run 01_fetch.R for every AOI with one fly and one commit"). Keep both guards. On a fly bump, re-run 01 for **every** AOI (cheap: sizing from cached centroids and DEMs), so every ledger is current. Then let 02/03 reuse a GeoTIFF or COG whose raster-shaping inputs are unchanged apart from the fly build. A reused item keeps the provenance it was written with. This also covers frames shared between AOIs (552 between `neexdzii_kwa` and #54's MORR AOI): with every window on one fly, two AOIs cannot describe a shared frame differently.
- **A reused frame keeps the provenance it was written with** (`processing:software` `{"fly": "0.19.0+..."}`, and its COG tags). Do not relabel it with the current fly: #23 removed exactly that kind of relabelling as a defect. The checks that compare an item with its COG tags, and the run-constant check, must accept a reused frame whose recorded fly differs from the current run, and must still refuse a frame written in this run under anything else.
- **Order: after #55 (parallel 02/03), before #54.** Publish this rebuild as its own catalogue version before MORR is built.

## Options considered

1. **Only the frames whose footprint changed, plus the one new frame.** About 265 COGs and items for NK, plus whatever se_a, se_b and se_c turn up. The other items keep `{"fly": "0.19.0+..."}`, which stays true, because their footprints are identical under 0.24.1 by the measurement above. Two costs:
   - `02_georef.R`'s manifest regenerates any GeoTIFF whose fly build changed, so it would need a deliberate way to reuse unchanged frames across a fly bump.
   - The catalogue would carry two fly versions.
2. **Everything on 0.24.1**, as #23 and #36 did. One fly version on every item, no pipeline change. Costs the full run (about 3 h locally under #36) and a full sync.

## Tasks

- [ ] Measure se_a, se_b and se_c the same way.
- [ ] **Folded in: #37.** Before selection, `01_fetch.R` compares the published-id snapshot (`data/catalogue/published.parquet`) with the item links of the live `collection.json`, and aborts on any difference, naming `06_catalogue_fetch.R` as the remedy. It fails toward abort when the collection cannot be fetched. Both this rebuild and #54 select on footprint ∪ published, so a stale snapshot can drop a published frame.
- [x] Choose option 1 or 2: option 1 (Decisions).
- [ ] Change `02_georef.R`'s manifest check so a fly bump alone does not regenerate a frame whose recorded inputs are otherwise identical, with a test showing a frame that did change is still regenerated.
- [ ] Rebuild, register (`05 --require-all-published`), sync and verify, with the old item JSONs backed up first.
- [ ] Spot-check a few turned frames with `cog_render-compare.py` against the published copies.









## Measured on fly 0.24.2 (2026-12-04, `georef_reuse-check.R`, footprint half)

Each AOI's whole window was re-sized under fly 0.24.2 (`69b7b4c`). The digest of each footprint was compared with the one 01_fetch.R recorded under fly 0.19.0. The windows, centroids, neighbours and DEMs were the published build's.

| AOI | window frames | digest changed (window) | published changed | footprint time |
|---|---|---|---|---|
| neexdzii_kwa | 14,858 | 380 | 264 | 575 s |
| se_a | 818 | 18 | 4 | 33 s |
| se_b | 840 | 23 | 5 | 37 s |
| se_c | 1,013 | 38 | 3 | 38 s |

- **NK reproduces the issue's 264 exactly** (measured there on 0.24.1; 0.24.2 holds footprint output to 0.24.1).
- **272 unique published frames change.** se_a and se_b share 4 of their 9, so they add 5 between them, and se_c adds 3. In all, 248 film and 24 digital frames on 137 rolls.
- Every one changes because its bearing changed. 246 turn by more than 10 degrees; the median turn is 89.7 degrees and the largest 180.
- `height_source` moved on 0 published frames.
- "Selected changed" equals "published changed" in every AOI. A frame that newly reaches an AOI (`888782`) shows only when 01 re-selects, in Phase 6.
- Every window is footprinted on whole rolls, 400 frames to a job, on 8 workers. fly 0.24.2's faster DEM read made NK 575 s.
- Log: `data/logs/reuse/20261204T184659Z/footprints.csv` (gitignored). The warp half of that run crashed on the tag comparison: a GeoTIFF with no dataset tags gave `order(NULL)`. Fixed before the rerun.

## Warp parity on fly 0.24.2 (2026-12-04, `georef_reuse-check.R --n=1500`)

48 whole rolls (1,537 selected frames, seed 53) were warped under fly 0.24.2 with 02's own jobs into a temp dir and compared with the GeoTIFFs fly 0.19.0 wrote:

| sampled frame | bytes identical | shape differs |
|---|---|---|
| footprint unchanged | 1,495 | 0 |
| footprint changed | 0 | 42 |

- **Every unchanged footprint warps byte for byte the same**, dataset tags included. So a GeoTIFF reused across 0.19.0 → 0.24.2 is the raster 0.24.2 would write. Reuse is sound for this bump.
- **Every changed footprint differs**, so the comparison tells the two apart.
- The pair `0eeb977c3893 -> 69b7b4c6afc3` is recorded in `data/raw/georef/reuse_checked.csv`. Phase 6 reruns over every frame on the final code.
- This run's footprint half took 276 s on NK, against 575 s on the first run, with 8 workers both times. The first run shared the machine with this session's test runs.
- Log: `data/logs/reuse/20261204T190538Z/` (gitignored).

## Warp parity over every frame (2026-12-04, `georef_reuse-check.R --n=20000`, final code `7bb99ce`)

All 10,100 selected frames (236 rolls) were re-warped under fly 0.24.2 and compared with their GeoTIFFs on disk. "Unchanged" is now keyed on the manifest's footprint digest (code-check round 3).

- **9,828 of 9,828 unchanged frames are byte-identical**, dataset tags included.
- **All 272 changed frames differ**, the same 272 the footprint half lists.
- The pair `0eeb977c3893 -> 69b7b4c6afc3` is re-recorded from the full set (9,828 frames). The sample's row was withdrawn when the run started.
- The run took 27 min on 8 workers (19:57–20:24Z). NK's footprint half took 192 s.
- Log: `data/logs/reuse/20261204T195701Z/` (gitignored).

## Local rebuild on fly 0.24.2 (2026-12-04, pipeline `7bb99ce484d7`, nothing published)

| stage | time (UTC) | result |
|---|---|---|
| 01, all four AOIs | 20:24–20:47 (23 min) | NK selects 9,825 (9,824 + `888782`); se_a 173, se_b 171, se_c 102, unchanged. Changed digests among selected: NK 265 (264 + `888782`), se_a 4, se_b 5, se_c 3, so 273 unique. Tagged fields (`height_source`, `footprint_basis`, rotation, placement, catalogue) differ on 0 digest-unchanged selected frames |
| 02 | 20:48–20:58 (10 min; #36's cold run took 88) | **273 GeoTIFFs written by mtime, 9,828 reused.** Manifest: 9,828 rows `0.19.0+0eeb977c3893` / `e16dd5307f57`, 273 rows `0.24.2+69b7b4c6afc3` / `7bb99ce484d7`. se_b logs "1 to write" because se_a wrote 4 of its 5 earlier in the run |
| 03 | 20:58–21:10 (12 min) | **273 written, 9,828 unchanged, 0 refused.** By sha256 against `_pre53`: 9,828 COGs identical, 272 changed, 1 new (`bcc432_196`) |
| 05 `--require-all-published` | about 21:14 | 10,101 items; 0 published items missed; links 10,100 → 10,101, 0 removed |
| `stac_validate.py` | | 10,101 of 10,101 items pass |

- **Item JSON against `_pre53`.** 9,828 are byte-identical. The 272 that differ are exactly the reuse check's changed set, and they differ only in geometry, bbox, `proj:*`, the asset checksum and the three `processing:` fields. `888782` is new.
- **`processing:software` across the catalogue:** `0.19.0+0eeb977c3893` on 9,828 items, `0.24.2+69b7b4c6afc3` on 273.
- **Selection** moves as the issue said:
  - `888782` (bcc432 196) is added by footprint; its bearing went 261.6° → 147.5°;
  - `888992` and `1584350` are kept as published;
  - `537478` is now selected by footprint.
- **Render check** against the bucket (`data/logs/render/20261204T211813Z`, `…211833Z`):
  - The five turned frames (840910, 1402357, 485616, 539753, 2328248) differ in bytes and grid. 485616, viewed by eye, is turned onto its flight line.
  - `888782` is not yet published (HTTP 403).
  - `--expect-same` over six reused frames plus the seeded ones: 10 of 10 byte-identical.
- **Against the bucket** (2026-12-04, about 21:32Z): all 9,828 reused items' local JSON is byte-identical to the published copy (32 threads, 0 errors). Each item carries `file:checksum`, so their COGs are the published bytes too.
- Logs: `data/logs/rebuild53/` (gitignored).

## Errors Encountered

| Error | Resolution |
|-------|------------|
| `georef_reuse-check.R`: `order(names(t_new))`: argument 1 is not a vector | A GeoTIFF with no dataset tags; `raster_tags()` returns `character()` and sorts by name inside |
| `georef_manifest-migrate.R` refused 3 phantom rows with empty paths | `paste0()` over an empty selection is one string; build each refusal list only where it has members |
| `find ... -exec cp {} dir/ +` refused by the shell's `find` wrapper | `rsync --include='*.json' --exclude='*'` |
