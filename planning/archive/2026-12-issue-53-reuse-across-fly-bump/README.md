## Outcome

fly 0.20.0 changed which bearing the last frame of a flight line takes. Under fly 0.24.2, 272 published frames have footprints that turn by a median of 90 degrees. The owner chose to rebuild only those frames, plus `888782`, which the turn brings into the Neexdzii Kwa, and to keep every other item as published.

That needed a pipeline change of lasting use. 02 now reuses a GeoTIFF whose rotation, bearing, footprint digest and source JPG are unchanged, whichever fly or commit wrote it. The georef manifest (now with `fly_version`) records what wrote each one, and 03 and 05 publish the frame under that. Two rules guard the reuse, applied by 02 and again by 03:
- a GeoTIFF from another fly is reused only for a fly pair that `georef_reuse-check.R` has passed;
- a GeoTIFF from an uncommitted tree is reused only by that tree.

A reused frame whose COG would change is refused and listed. #37 is folded in: 01 refuses a published-id snapshot that differs from the live collection.

The design moved under review, and each move is evidence. The plan review added both reuse rules, the full list of refused frames, and the wider window-agreement check. The code-check rounds then found three cases where a record one stage wrote was trusted by another after it stopped being true:
- 03 did not repeat 02's rules (round 1);
- a failed check left an earlier pass in force, and a reused row kept a stale source path (round 2);
- the check judged "unchanged" against the window, which 01 rewrites, rather than against the manifest (round 3).

Rounds 5–8 held the documentation to the code. The local rebuild is complete; publishing follows the merge.

## Measurement

- **What fly 0.24.2 moves.** Every window was re-sized against the digests fly 0.19.0 gave. 264 published Neexdzii Kwa frames change footprint, exactly as the issue measured on 0.24.1. se_a, se_b and se_c change 4, 5 and 3, sharing 4, so 272 unique frames on 137 rolls (248 film, 24 digital). All 272 changed by bearing alone; `height_source` moved on 0. This turned "se_a/b/c not measured" into 8.
- **Whether reuse is sound.** All 10,100 frames were re-warped under 0.24.2 (`--n=20000`). 9,828 of 9,828 unchanged footprints are byte-identical to the 0.19.0 GeoTIFFs, and all 272 changed ones differ. A 1,537-frame sample earlier gave 1,495 of 1,495. This is what licensed option 1. Had the warp differed, the plan sent option 2 (rebuild everything) back to the owner.
- **The rebuild, on pipeline `7bb99ce484d7`:**
  - 01 took 23 min; NK selects 9,825 (`888782` added);
  - 02 took 10 min, against 88 for #36's cold run: 273 GeoTIFFs written by mtime, 9,828 reused;
  - 03 took 12 min: 273 written, 9,828 unchanged, 0 refused;
  - 05: 10,101 items, none missed; `stac_validate.py` passes on 10,101.
- **What publication will change:**
  - 9,828 item JSONs are byte-identical to the bucket copies (all compared), still `0.19.0+0eeb977c3893`;
  - the 272 that differ are exactly the turned frames, and they and `888782` carry `0.24.2+69b7b4c6afc3`;
  - the collection goes from 10,100 to 10,101 links.
- **Render check.** The turned frames differ from the bucket; 485616, viewed by eye, is turned onto its flight line. Reused frames are byte-identical.
- **Parallel paths unchanged:** `cog_parallel-check.py` 500 of 500 identical (6.59x); `georef_parallel-check.R` 524 of 524 identical, manifest rows equal (3.92x).
- **Wrong turns kept.** The first reuse check crashed comparing tags on a GeoTIFF that had none. The migration's first dry run refused three phantom rows, from `paste0()` over an empty selection. Round 3 showed the check, as first written, would have failed every bump that moves a footprint if run after 01.

## Evidence

- Local logs, gitignored:
  - reuse checks: `data/logs/reuse/20261204T*`
  - rebuild stages: `data/logs/rebuild53/*`
  - render checks: `data/logs/render/20261204T2118*`
  - parallel checks: `data/logs/parallel/20261204T21*`
- Snapshot of the pre-rebuild state: `data/_pre53/` (windows, ledgers, manifest, item JSONs, COG sha256)
- Reviews: `review-plan.md`, `review-round*.md` and `review-verdict.md` (8 rounds, ended by enumeration) in this directory

## Owed

- Publish: back up the item JSONs, run `04_s3_upload.R`, `stacs register --mode drift`, `stacs verify`, `cog_render-compare.py --expect-same`, tag v1.1.0 once the sync publishes, then re-run `06_catalogue_fetch.R` (10,101 items; review 7); mark #53 done by hand afterwards

Closed by: the pull request for branch 53-rebuild-reuse-unchanged-frames
