# Code-check round 6 (#53): doc claims since e38ec81, with round 5's rewordings

Scope: `git diff e38ec81..HEAD -- CLAUDE.md NEWS.md scripts/README.md`, with the round 5 fixes in 170aa44 (`git diff 8d9b903..HEAD -- CLAUDE.md scripts/README.md`) read as carefully as the rest.

## Checklist read

- `planning/active/review-round5.md` (all four findings and the verified list)
- The doc diff, read with `git diff e38ec81..HEAD -- CLAUDE.md NEWS.md scripts/README.md`, and the round 5 fix diff
- `/tmp/codecheck.MxXksD/code-check.md`, `## Mechanisms` prose, in particular "A guard's scope, escape hatches, and remedies"
- Code:
  - `scripts/aoi.R`: `aoi_georef_manifest_unvouch`, `aoi_georef_manifest_merge`, `aoi_georef_reuse_checked`, `_withdraw`, `_add`, `aoi_published_check`
  - `scripts/03_cog.py`: module docstring, `convert`, `convert_all`, `reuse_refused`, `cog_meta`, `main`
  - `scripts/centroids.py`: `with_provenance`, `load_reuse_checked`
  - `scripts/05_stac_register.py`: manifest provenance in `build_items`
  - `scripts/georef_reuse-check.R`, whole file
  - `scripts/georef_manifest-migrate.R`, header and refusals
  - `scripts/cog_rewrite-check.py`, whole file
  - `scripts/01_fetch.R`: where it calls `aoi_published_check()`
- Measurements:
  - `planning/active/findings.md`, sections "Measured on fly 0.24.2", "Warp parity over every frame" and "Local rebuild on fly 0.24.2"
  - `data/logs/reuse/20261204T195701Z/{footprints,warps}.csv`: 9,828 `TRUE|bytes_identical` and 272 `FALSE|shape_differs`, all written by `0eeb977c3893`
  - `data/logs/rebuild53/03_cog.log`: "273 COGs written, 9828 unchanged"
  - `data/raw/georef/manifest.csv`: 9,828 rows on 0.19.0/0eeb977c3893/e16dd5307f57 and 273 on 0.24.2/69b7b4c6afc3/7bb99ce484d7
  - `data/raw/georef/reuse_checked.csv`
- One probe of my own, to test the "turned at a flight-line end" attribution. For each of the 272 changed published frames, I took the bearing to the next frame on its roll and the bearing from the previous frame, from the window centroids with a cos(latitude) correction. The difference between the two equals the logged `turn_deg` (or 180 minus it) to within 5 degrees on 272 of 272. So every turn is a switch from the forward heading to the backward one, which is fly 0.20.0's change.

index and diff read from file

## Findings

- **[fragile] CLAUDE.md:122**: "It withdraws every pair into the installed fly when it starts, and records the pairs again only on a pass." "Again" says a pass restores the pairs it withdrew. The code does not do that. `aoi_georef_reuse_checked_withdraw()` drops every row whose `to_fly_sha` is the installed fly. On a pass, `aoi_georef_reuse_checked_add()` records only `names(table(warps$written_by[warps$footprint_unchanged]))`, the flies that wrote the sampled frames with unchanged footprints (georef_reuse-check.R:290-296).
  - Under a sampled run (the default `--n=500`), a pair whose GeoTIFFs were not sampled stays withdrawn after a pass. 02 then regenerates those frames. That fails safe, and 02 logs it, but it contradicts what the sentence tells the reader to expect.
  - The script header says it correctly: "the pair (the fly each compared GeoTIFF's manifest row records, the installed fly) is recorded". The procedure's `--n=20000` samples every frame, so it covers every fly on disk.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"
- **[fragile] NEWS.md:20-22**: "A georeferenced frame is kept when its rotation, bearing, footprint and source thumbnail are unchanged, and only once `georef_reuse-check.R` has shown the new fly warps an unchanged footprint to the same raster." This states as sufficient a condition the code does not treat as sufficient. Any other tree regenerates a GeoTIFF written from an uncommitted tree, even when all four inputs are unchanged and the pair is checked (`clean` in aoi.R:727-728; `reuse_refused()` in 03_cog.py:402-404).
  - Round 5 flagged this exact omission in the scripts/README.md 02 row, and 170aa44 fixed it there and in CLAUDE.md, but not in NEWS. The three files now disagree on the reuse rule.
  - **Rule:** code-check.md "A fix lands in one of two callers that share a harness"

## Claims

| # | File:line | Claim | Verdict | Evidence |
|---|---|---|---|---|
| 1 | CLAUDE.md:16 | 272 frames whose footprint turned at a flight-line end under fly 0.20+ were rebuilt on 0.24.2 | holds | footprints.csv has 272 unique published frames with a changed digest. My probe found a forward/backward heading switch on 272/272. 273 manifest rows are on 0.24.2 |
| 2 | CLAUDE.md:16 | plus `888782`, which now reaches Neexdzii Kwa | holds | findings "Local rebuild": NK selects 9,825 = 9,824 + 888782, by footprint |
| 3 | CLAUDE.md:16 | the other 9,828 reused byte for byte, keeping fly 0.19.0 | holds | manifest 9,828 rows 0.19.0. 03 log "9828 unchanged". sha256 against `_pre53`: 9,828 identical (findings) |
| 4 | CLAUDE.md:16 | built locally, not yet published | holds | findings "nothing published"; render check: 888782 HTTP 403 |
| 5 | CLAUDE.md:35-38 | every item records the fly that wrote its raster; can differ by item; a reused frame keeps its writer | holds | 05 `build_items` → `with_provenance(manifest row)`; 03 `cog_meta` → `with_provenance` |
| 6 | CLAUDE.md:83 | rewrite check uses the fly and pipeline its manifest row records | holds | cog_rewrite-check.py:72 `cog.with_provenance(window_row, manifest_row, …)` |
| 7 | CLAUDE.md:95-97 | 02 keeps a GeoTIFF with the same rotation, bearing, digest and source md5, whichever fly or commit wrote it (qualified by the two rules after it) | holds | aoi.R `same` = rotation, bearing (6 dp), digest, source_md5, fly_ok, clean |
| 8 | CLAUDE.md:97-99 | the manifest row keeps fly_version, fly_sha, pipeline_sha; 03 tags from it, 05 labels from it | holds | `aoi_georef_manifest_merge` copies the three for `reused`; 03 `cog_meta`; 05 :274 |
| 9 | CLAUDE.md:100-101 | (round 5 fix) two rules; 02 regenerates, 03 `reuse_refused()` refuses and names 02 as the remedy | holds | aoi.R unlinks `stale`. reuse_refused messages: "run it, then 02_georef.R" and "re-run 02_georef.R". main(): "Re-run 02_georef.R for their AOI" |
| 10 | CLAUDE.md:102-104 | another fly: reused only for a pair the check passed, recorded in reuse_checked.csv | holds | `fly_ok` (aoi.R:725-726); reuse_refused :399 |
| 11 | CLAUDE.md:105-106 | dirty tree: reused only by that same tree | holds | `clean` (aoi.R:727-728); reuse_refused :402 |
| 12 | CLAUDE.md:108-109 | (round 5 fix) a reused frame's COG must rewrite byte for byte; if not, 03 leaves it in place, writes the rest, lists every refused GeoTIFF, exits 1 | holds | `convert()` returns "refused" before the write. `convert_all` continues. main() prints 20 and the SystemExit message lists "Every one". A missing COG is also refused, and the message names it |
| 13 | CLAUDE.md:110 | delete those and re-run 02, which regenerates them under the current fly | holds | a missing dest goes in `writing`, its row is dropped and it is warped fresh; merge gives it want's (current) provenance |
| 14 | CLAUDE.md:110-112 | (round 5 fix) non-reused frames are still written, so after a lock bump a refusing run has replaced part of the reference; run the rewrite check before 03 | holds | `convert()` writes every non-`_reused` frame whose bytes differ; the refusal is raised after `convert_all` |
| 15 | CLAUDE.md:112-113 | a lock bump or a 03 change that moves COG bytes regenerates every reused frame | holds for frames whose bytes move | Every reused frame whose bytes move is refused, and the stated remedy regenerates it. After a 03 commit every frame is `_reused` (pipeline_sha differs) |
| 16 | CLAUDE.md:113-114 | a change to the `fly_georef()` call is not gated; delete, or run the reuse check | holds | same fly_sha ⇒ `fly_ok`; a commit is clean ⇒ reused. The check uses 02's jobs (`aoi_georef_jobs`/`aoi_georef_job`) |
| 17 | CLAUDE.md:116-119 | procedure: pak, reuse check `--n=20000` before 01, 01 every AOI, 02 && 03 && 05 `--require-all-published` | holds | `arg_value` accepts 6 digits. The pick loop runs while sum < n, so n ≥ selection takes every roll; 10,100 < 20,000. 01 with no ids does every AOI |
| 18 | CLAUDE.md:120-121 | the check re-sizes every window, lists what moved, against the window, so run it before 01 | holds | footprint half compares with `win$footprint_digest` over each AOI's whole window |
| 19 | CLAUDE.md:121-123 | re-warps into a temp dir, compares with the GeoTIFF on disk, verdict keyed on the manifest digest, independent of order | holds | `root <- tempfile()`; `row_digest` from the manifest |
| 20 | CLAUDE.md:122 | withdraws every pair into the installed fly at start, records the pairs again only on a pass | **partial** (Finding 1) | withdraw is all `to == installed`; add is only the `written_by` flies of sampled unchanged frames |
| 21 | CLAUDE.md:123 | output to `data/logs/reuse/<stamp>/` | holds | `out <- file.path("data","logs","reuse",stamp)` |
| 22 | CLAUDE.md:311 | processing:* is what wrote the raster, from the manifest row since #53; 03 refuses windows stamped with another | holds | `with_provenance` in 03 and 05; `run_constants` :348 |
| 23 | CLAUDE.md:346 | (round 5 fix) reuses only with the same four inputs, written by this fly or one a check passed, and by a committed tree or this same tree; otherwise 02 deletes it | holds | `same` in aoi.R matches all three clauses; `unlink(want$dest[stale])` |
| 24 | CLAUDE.md:15,17 | unchanged lines: 10,100 published, NK 9,824 | no contradiction | describe the published state; :16 says the rebuild is unpublished |
| 25 | CLAUDE.md:347 | unchanged line: 03 replaces only when bytes differ | no contradiction | "only when" is a necessary condition; a refused reused frame is not replaced |
| 26 | NEWS.md:7-8 | fly 0.20.0 stopped turning the last frame toward the jump and takes the bearing from the frame before | holds | findings Problem (fly#87). My probe: every turn = forward/backward heading difference |
| 27 | NEWS.md:9-10 | 272 change for that reason: 264 NK + 8 se, 137 rolls | holds | findings "Measured on fly 0.24.2"; footprints.csv 272 unique; probe 272/272 |
| 28 | NEWS.md:10 | median turn 90, largest 180 | holds | 89.7 and 179.99 (findings; round 5) |
| 29 | NEWS.md:11-12 | rebuilt on 0.24.2, plus 888782 (bcc432 196), which makes 10,101 items | holds | 05 log: 10,101 items, links 10,100 → 10,101 |
| 30 | NEWS.md:14-16 | the other 9,828 unchanged byte for byte: COGs, checksums, item JSON as published; still `0.19.0+0eeb977c3893` | holds (local census against `_pre53`; bucket spot-checked) | findings: 9,828 COGs and 9,828 item JSONs identical to `_pre53`. processing:software 0.19.0 on 9,828. Round 5 checked 6 files against the bucket; render `--expect-same` 10/10 |
| 31 | NEWS.md:16-17 | fly 0.24.2 warps each of their footprints to the identical raster (9,828 of 9,828) | holds | warps.csv 9,828 `TRUE|bytes_identical` |
| 32 | NEWS.md:17-18 | catalogue carries two fly versions, each naming the fly that wrote the raster | holds | 9,828 on 0.19.0 and 273 on 0.24.2 |
| 33 | NEWS.md:20-22 | kept when the four inputs are unchanged and only once the check has passed | **incomplete** (Finding 2) | omits the dirty-tree rule that CLAUDE.md:105 and README:141 now carry |
| 34 | NEWS.md:23 | the frame keeps the fly and pipeline commit that wrote it | holds | `aoi_georef_manifest_merge` |
| 35 | NEWS.md:23-24 | a reused frame whose COG would change is refused, never relabelled | holds | `convert()` returns "refused" with nothing written |
| 36 | NEWS.md:28-30 | 01 compares the snapshot with the live collection.json before selecting, and stops if they differ or the collection cannot be read | holds | 01_fetch.R:34 runs before any AOI loop. `aoi_published_check` stops on a set difference, on a fetch error or non-200, and on an empty collection |
| 37 | README:64 | rewrite check adds the manifest's fly and pipeline; skips 03's guards; errors on no window row or no GeoTIFF | holds | :72; a missing manifest row is also an `error:` (`with_provenance` SystemExit, caught as BaseException). The sentence does not say "only" |
| 38 | README:65 | reuse check re-sizes every window, lists what moved; re-warps a seeded sample of whole rolls (`--n` above the selection = every frame); records the pair on a pass, which 02 needs for another fly; logs to data/logs/reuse | holds | as rows 17-21 |
| 39 | README:66 | migrate adds fly_version from COG tags, refuses a row whose tags disagree or whose files are missing | holds | georef_manifest-migrate.R: no_tif, no_cog, FLY_SHA/PIPELINE_SHA mismatch |
| 40 | README:141 | (round 5 fix) 02 skips a GeoTIFF with the four inputs unchanged; across a fly bump once the check passed for that pair; keeps its writer; a dirty-tree GeoTIFF is regenerated by any other tree | holds | `same`, `fly_ok`, `clean` in aoi.R; merge |
| 41 | README:60 | unchanged: a file is replaced only when its bytes change | no contradiction | a necessary condition |
| — | all three | private facts | none | grep of added lines for user paths, host names, IPs, ssh, credentials and private repo names: no hits |
