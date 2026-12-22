## Checklist read

- code-check-python.md: in full.
- code-check-r.md: by heading: "`system2(stdout = TRUE)` warns on a non-zero exit instead of raising", "`nzchar(NA)` is TRUE", "`normalizePath()` renames through a symlink and returns a missing path as it was", "`sub()` takes one replacement, not one per element", "`tempfile()` lives in the session tempdir", "Regenerated binaries churn git even when nothing changed" (6 read; the rest not read).
- code-check-shell.md: by heading: "`pwd` keeps typed case; key on `env pwd -P`" (1 read; the rest not read).
- code-check-spatial.md: no heading names a tool, shape or pattern this diff uses (0 read).
- code-check.md: the prose of all 14 H3s under `## Mechanisms`, table rows and evidence blocks skipped; plus "Documentation Staleness" and "A link to a repo-hosted artifact must be *tracked*, not merely present".

## Method

- Base text: `git show a5c174a:CLAUDE.md`, above the marker. Review copy: a detached worktree at `d0e049c`.
- A script took every sentence in `research/*.md` and looked for it, whitespace-normalised, in the base CLAUDE.md. Every miss (intros, headers, the hand-rewritten `collection_history.md`, two reworded paragraphs) was read by hand against its source. Blocks that matched verbatim were then read in their new context, since rounds 1 and 2 both found context loss.
- Sources checked: `scripts/01_fetch.R:240-265` (ledger outcomes); `scripts/03_cog.py:301-336` (`load_windows()`); `scripts/05_stac_register.py:149-166` (`load_build_meta()`); `scripts/georef_reuse-check.R:1-45`; `?fly::fly_georef`, plus the exports and formals of fly 0.24.2; stacs `v0.6.0:README.md:140-146`; `pyproject.toml:32` and its history (v0.6.0 pinned 2026-12-13, `507eda9`); the #23 and #36 commit messages (10,100 items); NEWS.md:78-115; the #55 archive (`findings.md:52,58`); `scripts/04_s3_upload.R` history (collection backups since `decc1fc`, 2026-08-29); a read-only `aws s3 ls` of the bucket's `backup/` prefix; `gh api repos/NewGraphEnvironment/<stac_*>/license` (5 of 5 MIT); `gh api repos/NewGraphEnvironment/stac_dem_bc` (redirects to stac_elevation_bc).
- The sticker script was read for bugs and none was found. `git_line()` reads the status attribute and returns NA on a missing or failing git. Both sides of the root test are getcwd-resolved. The type regex and `sub()` take scalars. `save_sticker()` follows the annotate layers. The branch's added lines carry no host label, private path or private repo (cred, chef and new_graphiti are public).

## Mechanism

The round 1 and round 2 findings share one assumption. The rewrite treated a sentence or a figure as carrying its own scope, so that once its words survived it could be condensed, moved or reordered. But the scope was often carried by the structure around it, or by a sibling clause:

- the condition "take 90", dropped with the rest of a bullet;
- "floodplain", supplied by the parent bullet list;
- "before #54", the time frame that made 10,101 true;
- "the pre-#23 ... are in", which named six specific stamps and claimed nothing more;
- "and 05 keeps the first window row it reads", the item half of a two-part consequence.

The verification matched each sentence of the old text against the new text plus `research/`, and checked that every figure was present. That is a citation-presence check: it asks what went missing. It cannot see a sentence that kept its words and gained or lost meaning in its new place: a scope widened, a quantifier added ("each republish"), or a two-part consequence cut to one. The two findings below are both of that shape, and so is the stale header that round 2's own fix created. This is code-check.md's "Compression runs both ways": re-read the source beside every compression, and treat any sentence that gained a quantifier, a tense change or a causal link as unsupported until checked.

## Findings

- **[fragile] CLAUDE.md:23-24, research/collection_history.md:8 and :39, research/README.md:15**: "The collection and item JSONs from before each republish are under `backup/`; `research/collection_history.md` lists the stamps". The history file says "the backups each one left", and its table is introduced as the JSONs "from before each republish". The bucket's `backup/` holds nine `collection-*.json` backups, and the table lists six.
  - Three collection-only backups are in no list: 2026-08-29 (two) and 2026-09-07, by date #16's and #21's publishes.
  - Item-JSON backups start only at 2026-09-27 (#23).
  - The #13 rebuild (2026-03-12), listed first under "Rebuilds and publishes", predates 04's backup code (`decc1fc`, 2026-08-29) and left none.
  - #62 is listed among the rebuilds and publishes but published nothing.

  The base text named each stamp by issue ("the pre-#23 ... are in ...") and claimed no completeness. The rewrite added the universal. A session looking for the collection as it stood before #23 is told the table is the whole inventory, and so misses the 2026-09-07 copy. Say "from before each republish since #23", and name the three earlier collection-only backups (or say they exist).
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies" (its "Compression runs both ways" paragraph: a sentence that gained a quantifier is unsupported until checked)

- **[fragile] CLAUDE.md:197-198**: "No per-AOI value goes on an item or COG: on a frame two AOIs share, `load_windows()` would refuse it." This is earlier-round change (3), the restored `load_windows()` clause. It holds for the COG only.
  - `load_windows()` (`scripts/03_cog.py:326`) compares `footprint_digest`, `CATALOGUE_TAGS` and `PROVENANCE_TAGS` across windows, all of which are COG tags.
  - Items are built from `load_build_meta()` (`scripts/05_stac_register.py:160-165`), which takes the first window row per `airp_id` (`setdefault`) and refuses nothing.

  So an item property that is not also a COG tag would be stamped silently from whichever window sorts first. That is the half the base sentence carried, "and 05 keeps the first window row it reads", and the restore dropped it. A session adding a per-AOI item property would expect a refusal that never comes. Restore the half, for example: "on a frame two AOIs share, `load_windows()` refuses a disagreeing COG tag, and 05 keeps the first window row it reads for the item".
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies" (its "Compression runs both ways" paragraph: compression dropped the condition that made the remedy true)

- **[fragile] research/collection_history.md:3-4**: The header says "moved from `CLAUDE.md` on 2026-12-21, figures unchanged". Round 2's fix, earlier change (9), corrected #23's figure from the base's 10,101 to 10,100. That correction is right: the #23 commit `c656fa1` says "10,100 items published 2026-09-27", and #36's says "All 10,100 GeoTIFFs regenerated". But the header now describes a file that no longer exists. A reader comparing this file with the old CLAUDE.md finds a changed figure under a header that says none changed. Say "figures unchanged but #23's, corrected to 10,100". `parallel_build.md:3` and `rotation_placement.md:3` say "moved unchanged" over reworded paragraphs. Their meaning is kept: the added "by the parity checks" is true per the #55 archive. Their headers are loose, not wrong.
  - **Rule:** code-check.md "Written data outlives the fix" (a figure changed, and the text quoting it was not re-enumerated)

## Enumeration

Every sentence the branch wrote or changed in CLAUDE.md (above the marker), `research/*.md`, README.Rmd, NEWS.md and scripts/README.md. Verbatim-moved blocks are one row per block, each sentence checked by script against the base and read in its new context.

| # | file | sentence (abridged) | source checked | verdict |
|---|---|---|---|---|
| 1 | CLAUDE.md Current State | 20,999 COGs in three regions: 10,601 / 276 / 12,552, 2,430 shared | base; 10,601+276+12,552−2,430 = 20,999 | holds |
| 2 | CLAUDE.md Current State | 01 selects every published frame in `neexdzii_kwa`'s window, so it holds MORR frames off the watershed | 01_fetch.R:241; base | holds |
| 3 | CLAUDE.md Current State | 81 `morr_ff04` frames on 1964 `bc4xxx` rolls withheld (#60) | base | holds |
| 4 | CLAUDE.md Current State | 69.5 GiB, 20,999 objects, 2026-12-05 | base, unchanged | holds |
| 5 | CLAUDE.md Current State | JSONs "from before each republish" are under `backup/` | bucket: 9 collection backups; #13 none | wrong |
| 6 | CLAUDE.md Current State | collection_history.md "lists the stamps" | 6 of 9 listed | wrong |
| 7 | CLAUDE.md Current State | Versioned as a catalogue (version string removed), 3 sentences | base | holds |
| 8 | CLAUDE.md Current State | Every item links a receipt, mirrors `receipt:recipe_id`; `require_receipt` | base; v1.3.0 | holds |
| 9 | CLAUDE.md Architecture | design records indexed in `research/README.md` | file exists | holds |
| 10 | CLAUDE.md fly | the five exports and their arguments; `fly_georef()` with a `rotation` column | fly 0.24.2 exports, formals, ?fly_georef | holds |
| 11 | CLAUDE.md Pipeline | render output under `data/logs/render/<stamp>/` | base | holds |
| 12 | CLAUDE.md Pipeline | the reuse check compares against the window, so run it before 01 | reuse-check.R:8-9 (footprint half only; the action is right) | holds |
| 13 | CLAUDE.md Pipeline | a sampled run can leave a pair withdrawn; 02 regenerates those frames | base | holds |
| 14 | CLAUDE.md Pipeline | reuse output dir; pointer | base | holds |
| 15 | CLAUDE.md Pipeline | 02: one job per year, PSOCK, `GDAL_CACHEMAX=128`, parent's fly | base | holds |
| 16 | CLAUDE.md Pipeline | 03's workers through `cog_worker.py` | base | holds |
| 17 | CLAUDE.md Pipeline | a run cut short leaves its writes unvouched; next run regenerates, 03 refuses | base (02's run) | holds |
| 18 | CLAUDE.md Pipeline | 02 refuses to start while a worker from an earlier run is alive | base | holds |
| 19 | CLAUDE.md Pipeline | pointer to parallel_build.md | file exists | holds |
| 20 | CLAUDE.md Pipeline | parity output dir | base | holds |
| 21 | CLAUDE.md pgstac | `--dryrun` writes nothing, asks the API for one item, `ssh <host> true`, exits 1 (at the pins) | stacs v0.6.0 README:140-143; pyproject.toml:32 | holds |
| 22 | CLAUDE.md pgstac | under `--mode all` stops before any item body; never runs the load script | stacs README:143-146 | holds |
| 23 | CLAUDE.md AOI | what a floodplain AOI is; read every run; checked against `file:checksum` | base | holds |
| 24 | CLAUDE.md AOI | 01 records a floodplain AOI's source record, refuses missing or differing; four-cache remedy | base; round 2 fix | holds |
| 25 | CLAUDE.md AOI | `FORCE_REFRESH` is not a remedy | base | holds |
| 26 | CLAUDE.md AOI | no per-AOI value goes on an item or COG | airphoto_props.py, 05: none today | holds |
| 27 | CLAUDE.md AOI | on a shared frame `load_windows()` would refuse it | 03_cog.py:326 (COG tags); 05:165 `setdefault` (items) | wrong |
| 28 | CLAUDE.md AOI | pointer to floodplain_aoi.md | file exists | holds |
| 29 | CLAUDE.md COG tags | set on an in-memory copy, never on a finished COG | base | holds |
| 30 | CLAUDE.md COG bands | alpha band, no NoData; Gray+Alpha, RGBA; alpha 0 is fill | base | holds |
| 31 | CLAUDE.md COG bands | 03 refuses an unmasked GeoTIFF, so an older fly cannot republish | base | holds |
| 32 | CLAUDE.md COG bands | pointer | file exists | holds |
| 33 | CLAUDE.md Source data | grey or RGB by roll, not year; each gains alpha | base | holds |
| 34 | CLAUDE.md Build properties | `assumed_by_series` pointer; no rule → none, withheld unless published | base; 01_fetch.R:264 | holds |
| 35 | CLAUDE.md Receipts | one receipt per item, written and mirrored by stacs | base | holds |
| 36 | CLAUDE.md Receipts | at `data/stac/receipts/<id>.json`, not beside the item, and why | base | holds |
| 37 | CLAUDE.md Receipts | item links it as asset `receipt`; carries `receipt:recipe_id` | base | holds |
| 38 | CLAUDE.md Receipts | `airphoto_receipt.py` decides what goes in it | base | holds |
| 39 | CLAUDE.md Receipts | every input in the recipe; moved bytes under one `recipe_id` → `rebuilt` | base | holds |
| 40 | CLAUDE.md Receipts | `processing:version` not in the mapping | base | holds |
| 41 | CLAUDE.md Receipts | pointer | file exists | holds |
| 42 | CLAUDE.md field names | publishes as the `nge:` rename did (v1.0.0, pointer) | collection_history #47 line | holds |
| 43 | CLAUDE.md Caching | neighbours bullet, count moved out | base | holds |
| 44 | CLAUDE.md Caching | `source_sha256` bullet with GeoPackage-hash and migrate sentences | base (#62 sentences) | holds |
| 45 | CLAUDE.md Caching | `fly_commit` and toolchain bullet | base | holds |
| 46 | CLAUDE.md Known issues | no thumbnail URL → `no_thumbnail_url`, not published; counts pointer | 01_fetch.R:263 | holds |
| 47 | CLAUDE.md Known issues | PAT-B linked, not parsed: several spellings, shared bundles | base | holds |
| 48 | CLAUDE.md Known issues | exterior orientation still open; pointer | base | holds |
| 49 | CLAUDE.md Known issues | a wrong rotation writes a valid turned GeoTIFF, `success = TRUE` | base | holds |
| 50 | CLAUDE.md Known issues | measured or series-assumed per roll; no bearing → `no_bearing` | base; 01_fetch.R:262 | holds |
| 51 | CLAUDE.md Known issues | `bc5xxx` 1975-76 take 90 but have no reliable default, listed for review | base; round 1 fix | holds |
| 52 | CLAUDE.md Known issues | `roll_model` placements extrapolated past what was measured | base's own heading | holds |
| 53 | CLAUDE.md Known issues | pointer | file exists | holds |
| 54 | research/README.md | what research/ holds; rules in CLAUDE.md (2 sentences) | tree | holds |
| 55 | research/README.md | moved out in #67 for the size budget; naming line | #67 | holds |
| 56 | research/README.md | seven index rows other than collection_history | each file's content | holds |
| 57 | research/README.md | collection_history row: "the backups they left" | bucket; #13, #62 | wrong |
| 58 | build_checks.md | header; intro (2) | files, issues | holds |
| 59 | build_checks.md | render paragraph (3), verbatim | base | holds |
| 60 | build_checks.md | reuse paragraph (6), verbatim | base | holds |
| 61 | catalogue_metadata.md | header; intro (2) | base figures, dates | holds |
| 62 | catalogue_metadata.md | counts (2), verbatim | base | holds |
| 63 | catalogue_metadata.md | PAT-B bullet (4), verbatim | base ("four spellings" lists five: base's own, not this branch's) | holds |
| 64 | cog_bands.md | header; intro (2) | base | holds |
| 65 | cog_bands.md | band contract (9) and tags (3), verbatim | base | holds |
| 66 | collection_history.md | header: "figures unchanged" | the #23 figure changed in round 2 | wrong |
| 67 | collection_history.md | intro: "the backups each one left" | bucket; #13 none; #62 no publish | wrong |
| 68 | collection_history.md | intro: current state in CLAUDE.md | tree | holds |
| 69 | collection_history.md | #13 line | base | holds |
| 70 | collection_history.md | #23 line: 10,100 rebuilt; #53 added `888782` → 10,101 | c656fa1; NEWS:114-115 | holds |
| 71 | collection_history.md | #36 line: same frames on fly 0.19.0 | #36 commit (10,100) | holds |
| 72 | collection_history.md | #47 line | base | holds |
| 73 | collection_history.md | #53 line | base; NEWS:108-115 | holds |
| 74 | collection_history.md | #54 line | base; NEWS:78-86; 10,101+10,898 = 20,999 | holds |
| 75 | collection_history.md | #62 line | base | holds |
| 76 | collection_history.md | #52 line (776; 9,825→10,601; 1,654→2,430; total unchanged) | base; arithmetic | holds |
| 77 | collection_history.md | backups lead-in: "from before each republish" | bucket (9 vs 6) | wrong |
| 78 | collection_history.md | six table rows | each stamp present in the bucket | holds |
| 79 | collection_history.md | no_thumbnail_url counts, dated | base | holds |
| 80 | collection_history.md | grey and RGB counts, dated | base | holds |
| 81 | floodplain_aoi.md | header; intro (2) | base | holds |
| 82 | floodplain_aoi.md | body (≈13), verbatim, in floodplain scope | base | holds |
| 83 | parallel_build.md | header ("moved unchanged" over one reworded sentence); intro (2) | base | holds |
| 84 | parallel_build.md | body, verbatim | base | holds |
| 85 | parallel_build.md | speed-up sentence, "by the parity checks" | #55 archive findings.md:52,58 | holds |
| 86 | provenance_receipts.md | header ("through stacs v0.6.0"); intro (2) | 507eda9 (2026-12-13) before v1.3.0 | holds |
| 87 | provenance_receipts.md | body and table, verbatim | base | holds |
| 88 | rotation_placement.md | header; intro (2) | base | holds |
| 89 | rotation_placement.md | three bullets, verbatim | base | holds |
| 90 | rotation_placement.md | padding paragraph, reworded (2) | base | holds |
| 91 | rotation_placement.md | series rule, reworded | base | holds |
| 92 | README.Rmd | title line with the sticker | rendered | holds |
| 93 | README.Rmd | sister line: elevation tiles, DEMs and DSMs where published | round 1; stac_elevation_bc README | holds |
| 94 | README.Rmd | Related line: LidarBC elevation collection | repo | holds |
| 95 | README.Rmd | License: code is MIT; not the photographs or catalogue | LICENSE; the scope is the owner's question | holds |
| 96 | NEWS.md | MIT, like the other `stac_*` catalogues (#50) | gh api: 5 of 5 MIT | holds |
| 97 | NEWS.md | the licence does not cover photographs or catalogue | the owner's question | holds |
| 98 | NEWS.md | sticker `stac` / icon / `airphoto bc`; `stac_elevation_bc`, renamed from `stac_dem_bc`, no count | script; gh redirect | holds |
| 99 | scripts/README.md | `--dryrun` writes nothing, asks for one item, `ssh <host> true`, exits 1 (at the pins) | stacs README:140-143 | holds |
| 100 | scripts/README.md | under `--mode all` stops before any item body | stacs README:143-144 | holds |
| 101 | scripts/README.md | never runs the load script; the database first exercised by a real run | stacs README:145-146 | holds |

Count: 101 rows, 7 wrong (rows 5, 6, 27, 57, 66, 67, 77), reported above as three findings.

Index, diff and changed files read from file.
