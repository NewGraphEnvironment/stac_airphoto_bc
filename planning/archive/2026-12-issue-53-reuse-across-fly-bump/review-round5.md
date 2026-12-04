# Code-check round 5 (#53): docs and reports after e38ec81

Scope: `git diff e38ec81..HEAD -- . ':(exclude)planning'`, which covers CLAUDE.md, NEWS.md, scripts/README.md and data/reports/*.md.

## Checklist read

- `/tmp/codecheck.MxXksD/index` (all five code-check families)
- `/tmp/codecheck.MxXksD/code-check.md`, `## Mechanisms` prose, with "A guard's scope, escape hatches, and remedies" read in full
- `/tmp/codecheck.MxXksD/diff_docs`, plus the report diff via `git diff e38ec81..HEAD -- data/reports/`
- Code: `scripts/aoi.R` (`aoi_georef_manifest_unvouch`, `_reuse_checked*`, `_manifest_merge`, `aoi_published_check`), `scripts/02_georef.R`, `scripts/03_cog.py` (`convert`, `convert_all`, `vouched`, `reuse_refused`, `cog_meta`, `main`), `scripts/centroids.py` (`with_provenance`, `load_manifest`, `load_reuse_checked`), `scripts/05_stac_register.py` (`build_items`, `--require-all-published`), `scripts/georef_reuse-check.R`, `scripts/georef_manifest-migrate.R`, `scripts/cog_rewrite-check.py`, `scripts/01_fetch.R`
- Measurements: `planning/active/findings.md` (all three named sections), `data/logs/reuse/20261204T195701Z/{warps,footprints,summary}.csv`, `data/logs/rebuild53/03_cog.log`, `data/raw/georef/manifest.csv`, `data/raw/georef/reuse_checked.csv`, `data/select/*.csv`, `data/_pre53/stac/`. I also spot-checked five `_pre53` item JSONs and `collection.json` against the bucket; all six were byte-identical.

index and diff read from file

## Findings

- **[bug] CLAUDE.md:106**: "A reused frame's COG must also rewrite byte for byte, or 03 replaces nothing, lists the GeoTIFFs and exits 1". The code does not support "replaces nothing". `convert()` (03_cog.py:217-236) writes each non-reused frame whose bytes differ as soon as its worker reaches it. Only `_reused` frames return `"refused"`, and `main()` exits 1 only after `convert_all()` has finished every job (03_cog.py:494-506). So in a run that refuses, every non-reused COG whose bytes move has already been replaced. Only the refused, reused frames are left untouched. The script's own message is scoped correctly: "Each was written by an earlier fly or pipeline ... so none was replaced". The doc sentence is not. This matters for the rewrite-check paragraph above it: after a `uv.lock` bump, a reader could believe that a refusing 03 run left the local COG reference intact.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"
- **[fragile] CLAUDE.md:342** (Caching strategy): "reuses a GeoTIFF only when ... under a checked fly pair and a clean tree". The "only when" is narrower than the code, and narrower than CLAUDE.md:102-104, which state it correctly. `aoi_georef_manifest_unvouch()` (aoi.R:726-730) reuses with no recorded pair when the fly is the same (`eq(had$fly_sha, want$fly_sha)`). It also reuses a dirty-tree GeoTIFF when the current tree is that same dirty tree (`eq(had$pipeline_sha, want$pipeline_sha)`); `reuse_refused()` in 03 does the same. Read literally, the bullet says every ordinary re-run of 02 on an unchanged fly needs a `reuse_checked.csv` entry, and that a dirty tree never reuses its own output.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"
- **[fragile] scripts/README.md:141** (02 row of "What gets skipped"): "GeoTIFFs already on disk whose recorded inputs (rotation, bearing, footprint digest, source JPG) are unchanged" are skipped. That is not true of a GeoTIFF written from a dirty tree: any other tree regenerates it even when all four inputs are unchanged (aoi.R:728-730, 737; 03_cog.py:402-404). Before this diff the row listed "pipeline commit" among the inputs, which covered that case. The diff dropped it without adding the dirty-tree exception that CLAUDE.md:104 states.
  - **Rule:** code-check.md "Documentation Staleness"
- **[fragile] CLAUDE.md:100-101**: "Two rules, applied by 02 and again by 03 (`reuse_refused()`), regenerate a GeoTIFF rather than reuse it". 02 regenerates (it unlinks in `aoi_georef_manifest_unvouch()`). 03 does not: `reuse_refused()` adds the frame to `stale`, `main()` raises SystemExit with "Re-run 02_georef.R ...", and nothing is regenerated (03_cog.py:449-456). The sentence gives 03 a behaviour it does not have.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

## Claims verified (no finding)

**CLAUDE.md**
- :16. 272 + `888782` = 273 rebuilt and 9,828 reused byte for byte, keeping fly 0.19.0. The manifest has 9,828 rows on `0.19.0/0eeb977c3893/e16dd5307f57` and 273 on `0.24.2/69b7b4c6afc3/7bb99ce484d7`. `03_cog.log` reads "273 COGs written, 9828 unchanged".
- :35-38. Provenance comes from the manifest row: 03 through `cog_meta()`→`with_provenance()`, 05 through `build_items()`→`with_provenance()`.
- :83 and README:64. `cog_rewrite-check.py` does lay the manifest row's provenance over the window row (`cog.with_provenance`).
- :95-99. Reuse is keyed on rotation, bearing (to 6 dp), digest and source md5. `aoi_georef_manifest_merge()` keeps fly_version, fly_sha and pipeline_sha for reused paths.
- :102-104. The fly-pair rule and the same-dirty-tree rule match both 02 (`fly_ok`, `clean`) and 03 (`reuse_refused`).
- :107-109. After deletion, 02 regenerates under the current fly. A lock bump or a 03 change that moves bytes refuses every reused frame, and after any code commit that is every frame, since the manifest keeps the old pipeline_sha.
- :109-110. A change to the `fly_georef()` call is not gated. With the same fly_sha, `fly_ok` holds whatever `reuse_checked.csv` says.
- :111-116 (procedure). `--n` accepts up to 6 digits. 20000 is at least the 10,101 selected frames, so every frame is re-warped. This holds only while the selection stays under 20,000. `05 --require-all-published` exists and tolerates new items.
- :118-123. The footprint half compares against the window. The warp half is keyed on `manifest$footprint_digest`. The script calls withdraw at start and add only on `pass`. Logs go to `data/logs/reuse/<stamp>/`.
- :307. `processing:*` comes from the manifest row, and run_constants still refuses mismatched windows.

**NEWS.md**
- The 272 frames split 264 Neexdzii Kwa + 8 southeast with no overlap. They are on 137 rolls; the median turn is 89.7 degrees and the maximum 179.99 (from `footprints.csv`, published and digest changed). `888782` is roll bcc432, frame 196, and is selected by footprint. 10,101 items.
- Of 9,828 unchanged frames, 9,828 are `bytes_identical` in `warps.csv`, all written by `0eeb977c3893`. Item JSON and COGs are identical to `_pre53`, and `_pre53` matches the bucket on the six files I spot-checked.
- #37: `aoi_published_check()` runs before selection. It stops on a set difference, on a non-200 response or fetch error, and on an empty collection.

**scripts/README.md**
- :65-66. The reuse-check and migrate rows match the code. The migrate script also refuses a COG with no FLY_VERSION tag, which the row's "COG tags disagree" covers.

**Reports**
- Every changed number in all four reports matches a recount of `data/select/*.csv`:
  - Neexdzii Kwa: 9,825 selected (9,655 by footprint, 170 published); era 6,141/1,844/1,840; misses 3,210/767/807, 4,784 in all; rotation_source assumed_by_series 4,125; placement_source none 9,460; height_source reported 9,077.
  - se_a: 118 by footprint, 55 published. se_b: 114 and 57. se_c: 99 and 3.
  - The unchanged se tables also match.

**Private facts**
- None. A grep of the added lines for host names, IP addresses, user paths, credentials and private repo names found nothing.
