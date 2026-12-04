# Code-check round 7 (#53): doc claims since e38ec81, by enumeration

Scope: every added or changed line in `git diff e38ec81..HEAD -- CLAUDE.md NEWS.md scripts/README.md` (HEAD 5d8cbbd) that states a behaviour, quantity, scope word or order. That includes the two round 6 rewrites in 0281a89. The sentence set was taken again from the diff, not from round 6's table.

## Checklist read

- `planning/active/review-round6.md` (its two findings and its 41 rows)
- The doc diff `git diff e38ec81..HEAD -- CLAUDE.md NEWS.md scripts/README.md`, written to a file and read whole; the 0281a89 stat
- `/tmp/codecheck.MxXksD/code-check.md`, `## Mechanisms` prose with the `|` rows skipped, in particular "A guard's scope, escape hatches, and remedies" (quantifiers; compression runs both ways; terminate by enumeration)
- Code:
  - `scripts/aoi.R`: `aoi_published_check`, `aoi_georef_manifest_unvouch` (`fly_ok`, `clean`, `same`, `stale`, `reused`), `aoi_georef_reuse_checked`, `_withdraw`, `_add`, `aoi_georef_manifest_merge`
  - `scripts/03_cog.py`: module docstring, `write_cog` (which returns bytes and writes no file at `dst`), `convert`, `convert_all`, `run_constants`, `vouched`, `reuse_refused`, `cog_meta`, `main`
  - `scripts/centroids.py`: `PROVENANCE`, `load_manifest`, `with_provenance`, `load_reuse_checked`
  - `scripts/05_stac_register.py`: the `with_provenance` call in `build_items`
  - `scripts/georef_reuse-check.R`, whole file
  - `scripts/georef_manifest-migrate.R`, whole file
  - `scripts/cog_rewrite-check.py`, docstring, `rewrite`, `main`
  - `scripts/01_fetch.R`, lines 20-45 (`aoi_published_check()` at :34, before the AOI loop)
- Measurements:
  - `planning/active/findings.md`, whole
  - `data/logs/reuse/20261204T195701Z/footprints.csv`: recomputed 272 unique published frames with a changed digest, 264 NK and 8 more from the se AOIs, on 137 rolls, median turn 89.7 and largest 179.99 degrees; `888782` is bcc432 frame 196, neither published nor selected at the time of the check
  - `data/logs/reuse/20261204T195701Z/warps.csv`: 10,100 rows, 9,828 `TRUE|bytes_identical` and 272 `FALSE|shape_differs`, every one written by `0eeb977c3893`
  - `data/logs/rebuild53/02_georef.log` (regenerated 264 + 4 + 1 + 3; 265 + 4 + 1 + 3 to write), `03_cog.log` ("273 COGs written, 9828 unchanged", exit 0), `05_stac.log` (10,100 published + 10,101 local -> 10,101; 0 not rebuilt), `stac_validate.log` (10,101 of 10,101 pass)
  - `data/raw/georef/manifest.csv`: 9,828 rows `0.19.0/0eeb977c3893/e16dd5307f57`, 273 rows `0.24.2/69b7b4c6afc3/7bb99ce484d7`
  - `data/raw/georef/reuse_checked.csv`: one row, `0eeb977c3893 -> 69b7b4c6afc3`, 9,828 frames, log `20261204T195701Z`
  - `data/stac` item JSONs: `processing:software` 0.19.0+0eeb977c3893 on 9,828, 0.24.2+69b7b4c6afc3 on 273
- Private facts: grep of the diff's added lines for user paths, host names, IPs, ports, ssh, env files, credentials and private repo names: no hits

index and diff read from file

## Findings

- **[fragile] CLAUDE.md:112-113**: "So a `uv.lock` bump or a 03 change that moves COG bytes regenerates every reused frame under the current fly." The quantifier is wider than the code. 03 refuses frame by frame: `convert()` returns "unchanged" for a reused frame whose rewrite matches the COG on disk, and "refused" only when the bytes differ. `main()` lists only the refused frames, and the remedy deletes only those. A change that moves the bytes of some frames (a GDAL or deflate change that touches some content and not the rest) regenerates the reused frames it moved, and the rest stay reused under their old fly. The sentence holds as written only when the change moves every reused frame's bytes. Round 6 marked this row "holds for frames whose bytes move" and still counted it as supported. The qualifier it found is not in the sentence.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

No contradiction was found among the three files. Round 6's two rewrites now match the code: CLAUDE.md:123-126 and georef_reuse-check.R:148-150 and 297-305, and NEWS.md:20-25 and aoi.R:727-736. scripts/README.md:65 says "records the fly pair" in the singular, where the code records one pair per writer fly. That is an understatement, not a contradiction: on today's disk the check records exactly one pair. No private fact is published.

## Claims

| # | File:line | Claim | Verdict | Evidence |
|---|---|---|---|---|
| 1 | CLAUDE.md:16 | #53 built locally 2026-12-04, not yet published | supported | findings "Local rebuild ... nothing published"; render check: 888782 HTTP 403 |
| 2 | CLAUDE.md:16 | 272 frames whose footprint turned at a flight-line end under fly 0.20+ were rebuilt on 0.24.2 | supported | footprints.csv: 272 unique published, changed digest; 02 log regenerated 264+4+1+3; manifest 273 rows on 0.24.2; round 6's heading probe 272/272 |
| 3 | CLAUDE.md:16 | plus `888782`, which now reaches Neexdzii Kwa | supported | findings: NK selects 9,825 = 9,824 + 888782, by footprint |
| 4 | CLAUDE.md:16 | the other 9,828 reused byte for byte, keeping fly 0.19.0 as provenance | supported | 03 log "9828 unchanged"; manifest 9,828 rows on 0.19.0; data/stac processing:software 9,828 on 0.19.0 |
| 5 | CLAUDE.md:35-36 | every item records the fly version and SHA that wrote its raster | supported | 05_stac_register.py:274 `with_provenance(build, manifest row)`; centroids.py:114-126 |
| 6 | CLAUDE.md:36-38 | since #53 it can differ by item; a frame reused across a fly bump keeps its writer | supported | aoi.R `aoi_georef_manifest_merge` keeps the three fields for `reused`; items 9,828 / 273 |
| 7 | CLAUDE.md:83-84 | the rewrite check uses the fly and pipeline its manifest row records; exits 1 unless every rewrite matches | supported | cog_rewrite-check.py:72 `cog.with_provenance(window_row, manifest_row, ...)`; `return 1 if bad` |
| 8 | CLAUDE.md:95-97 | after a fly bump 02 keeps a GeoTIFF with the same rotation, bearing, footprint digest and source md5, whichever fly or commit wrote it (qualified by the two rules) | supported | aoi.R:731-736 `same` |
| 9 | CLAUDE.md:97-98 | the manifest row keeps fly_version, fly_sha and pipeline_sha as the record of what wrote it | supported | `aoi_georef_manifest_merge` loop over the three for `keep` |
| 10 | CLAUDE.md:98-99 | 03 tags the COG from that row, 05 labels the item from it | supported | 03 `cog_meta` → `with_provenance`; 05:274 |
| 11 | CLAUDE.md:100-101 | two rules; 02 regenerates; 03 `reuse_refused()` refuses and names 02 as the remedy | supported | aoi.R:744-747 unlink `stale`; 03_cog.py:398-404 messages name 02_georef.R; main(): "Re-run 02_georef.R for their AOI" |
| 12 | CLAUDE.md:102-104 | another fly: reused only for a pair the check passed, recorded in reuse_checked.csv | supported | aoi.R:727-728 `fly_ok`; 03_cog.py:398 |
| 13 | CLAUDE.md:105-106 | dirty tree: reused only by that same tree | supported | aoi.R:729-730 `clean`; 03_cog.py:401 |
| 14 | CLAUDE.md:108 | a reused frame's COG must also rewrite byte for byte | supported | `convert()`: `_reused` and bytes differ (or no COG) → "refused" |
| 15 | CLAUDE.md:108-109 | 03 leaves that COG in place, writes the rest, lists every refused GeoTIFF, exits 1 | supported | "refused" returns before the write; `convert_all` continues; main() SystemExit lists "Every one: ..." |
| 16 | CLAUDE.md:110 | delete them and re-run 02, which regenerates them under the current fly | supported | a missing dest is in `writing` and its row is dropped; merge gives it `want`'s provenance |
| 17 | CLAUDE.md:110-112 | non-reused frames are still written, so after a lock bump a refusing run has already replaced part of the reference | supported | `convert()` writes every non-`_reused` frame whose bytes differ; the refusal is raised after `convert_all` |
| 18 | CLAUDE.md:112 | run the rewrite check before 03 | supported | follows from 17; cog_rewrite-check.py writes only a temp dir and the report |
| 19 | CLAUDE.md:112-113 | a lock bump or a 03 change that moves COG bytes regenerates **every** reused frame under the current fly | **unsupported** (Finding) | refusal is per frame (`convert()`); only the reused frames whose bytes move are refused and regenerated |
| 20 | CLAUDE.md:113-114 | a change to 02's `fly_georef()` call is not gated; delete, or run the reuse check | supported | same fly_sha → `fly_ok`, committed → `clean`, so reused; the check uses `aoi_georef_jobs` (02's jobs) |
| 21 | CLAUDE.md:117 | pak installs the fly tag; the check runs before 01 | supported | order is a procedure; the check reads the windows (footprint half) |
| 22 | CLAUDE.md:117 | `--n` above the selection re-warps every frame | supported | georef_reuse-check.R:62 allows 6 digits; :235 picks rolls while the sum < n; warps.csv 10,100 rows for 10,100 selected |
| 23 | CLAUDE.md:118 | 01 with no ids does every AOI | supported | 01_fetch.R `ids <- aoi_ids()` |
| 24 | CLAUDE.md:119 | 02 && 03 && 05 `--require-all-published` | supported | the flag is in 05 (05 log "Published items not rebuilt by this run: 0") |
| 25 | CLAUDE.md:120-121 | the check re-sizes every window under the installed fly, lists what moved, against the window, so run it before 01 | supported | georef_reuse-check.R:159-210, compared with `win$footprint_digest` |
| 26 | CLAUDE.md:121-122 | it re-warps frames into a temp dir and compares each with its GeoTIFF on disk | supported | :140 `tempfile`; :256 `dest_root = root`; :273 `compare_warp` |
| 27 | CLAUDE.md:122-123 | the verdict is keyed on the manifest's footprint digest, so order does not matter | supported | :270-272 `row_digest` from the manifest |
| 28 | CLAUDE.md:123-124 | (round 6 rewrite) it withdraws every pair into the installed fly when it starts | supported | :150, before any sizing; aoi.R:780-786 drops every `to_fly_sha == to` |
| 29 | CLAUDE.md:124-125 | (round 6 rewrite) on a pass it records a pair for each fly that wrote a frame it judged unchanged | supported | :297-301 `table(written_by[footprint_unchanged & !is.na])` |
| 30 | CLAUDE.md:125-126 | (round 6 rewrite) a sampled run can leave a pair withdrawn, and 02 then regenerates those frames | supported | unsampled writer fly → no row → `fly_ok` FALSE → `stale` → unlink (aoi.R:737-747) |
| 31 | CLAUDE.md:126-127 | output to `data/logs/reuse/<stamp>/` | supported | :137 |
| 32 | CLAUDE.md:313 | processing:* is what wrote the raster, from the manifest row since #53; a reused frame keeps its own | supported | `with_provenance` in 03 and 05 |
| 33 | CLAUDE.md:313 | 03 refuses windows stamped with another (unchanged clause, re-read) | supported | 03_cog.py `run_constants` pipeline_sha against `current_pipeline_sha()` |
| 34 | CLAUDE.md:348 | 02 reuses only with the same four inputs, written by this fly or one a check passed, and by a committed tree or this same tree; otherwise deletes it | supported | aoi.R `same`, `fly_ok`, `clean`, `unlink(want$dest[stale])` |
| 35 | NEWS.md:7-8 | fly 0.20.0 stopped turning the last frame toward the jump and takes its bearing from the frame before | supported | findings Problem (fly#87); round 6 probe: every turn is the forward/backward heading switch |
| 36 | NEWS.md:8-10 | 272 published frames change for that reason: 264 NK, 8 se, 137 rolls | supported | footprints.csv recomputed: 272, 264, 8, 137 |
| 37 | NEWS.md:10 | median turn 90, largest 180 | supported | recomputed 89.7, 179.99 |
| 38 | NEWS.md:11 | they are rebuilt on 0.24.2 | supported | manifest 273 rows on 0.24.2 (272 + 888782) |
| 39 | NEWS.md:11-12 | 888782 (bcc432, frame 196), turned, now reaches NK, making 10,101 items | supported | footprints.csv bcc432/196; findings bearing 261.6 → 147.5; 05 log 10,101 |
| 40 | NEWS.md:14-15 | the other 9,828: COGs, checksums and item JSON are what is published now | supported | findings "Against the bucket": 9,828 item JSONs byte-identical to the bucket; stac_validate 10,101 pass (local COG = item checksum) |
| 41 | NEWS.md:15-16 | their processing:software still reads 0.19.0+0eeb977c3893 | supported | data/stac count 9,828 |
| 42 | NEWS.md:16-17 | fly 0.24.2 warps each footprint to the identical raster, 9,828 of 9,828 | supported | warps.csv 9,828 `TRUE|bytes_identical` |
| 43 | NEWS.md:17-18 | the catalogue now carries two fly versions, each naming the writer | supported | 9,828 / 273; manifest agrees |
| 44 | NEWS.md:20 | the pipeline now reuses such a frame on a fly bump | supported | aoi.R `aoi_georef_manifest_unvouch` |
| 45 | NEWS.md:20-25 | (round 6 rewrite) kept when three things hold: four inputs, the check passed, committed or same tree | supported | aoi.R:727-736 `same` = inputs & `fly_ok` & `clean` |
| 46 | NEWS.md:27 | the frame keeps the fly and pipeline commit that wrote it | supported | `aoi_georef_manifest_merge` |
| 47 | NEWS.md:27-28 | a reused frame whose COG would change is refused, never relabelled | supported | `convert()` "refused", nothing written |
| 48 | NEWS.md:32-33 | selection keeps every published frame, read from a snapshot | supported | 01 selects footprint ∪ `aoi_published_ids()` (findings; CLAUDE.md caching) |
| 49 | NEWS.md:33-34 | 01 compares the snapshot with the live collection.json before selecting; stops if they differ or cannot be read | supported | 01_fetch.R:34 before the AOI loop; aoi.R:372-397 stops on fetch error/non-200, an empty collection, or a set difference |
| 50 | scripts/README.md:64 | the rewrite check adds the manifest row's fly and pipeline | supported | cog_rewrite-check.py:72 |
| 51 | scripts/README.md:64 | a COG with no window row or no GeoTIFF is an `error:` (unchanged, re-read) | supported | :66-67; `write_cog` raises on a missing GeoTIFF, caught as BaseException |
| 52 | scripts/README.md:65 | the reuse check re-sizes every AOI window and lists the frames whose footprint moved | supported | georef_reuse-check.R:159-210 |
| 53 | scripts/README.md:65 | re-warps a seeded sample of whole rolls (`--n` above the selection = every frame) into a temp dir and compares | supported | :213-273 |
| 54 | scripts/README.md:65 | on a pass records the fly pair, which 02 needs before reusing a GeoTIFF from another fly | supported (singular understates: one pair per writer fly) | :297-305; aoi.R `fly_ok` |
| 55 | scripts/README.md:65 | output to data/logs/reuse/<stamp>/ | supported | :137 |
| 56 | scripts/README.md:66 | migrate adds fly_version from COG tags; refuses any row whose tags disagree or whose files are missing | supported | georef_manifest-migrate.R:44-77; nothing written on any refusal |
| 57 | scripts/README.md:141 | 02 skips GeoTIFFs whose four inputs are unchanged; a changed input regenerates | supported | aoi.R `same`, `stale` |
| 58 | scripts/README.md:141 | since #53 across a fly bump once the check passed for that pair; keeps the fly and commit that wrote it | supported | `fly_ok`; merge |
| 59 | scripts/README.md:141 | a GeoTIFF from an uncommitted tree is regenerated by any other tree | supported | `clean` |
| 60 | all three | no sentence contradicts another | supported | CLAUDE.md:15,17 (10,100 / 9,824) describe the published state, and :16 marks the rebuild unpublished; CLAUDE.md:349 "replaces only when bytes differ" is a necessary condition, consistent with refusal |
| 61 | all three | no private fact published | supported | grep of the added lines: no hits |

Total rows: 61. Unsupported: 1 (row 19).
