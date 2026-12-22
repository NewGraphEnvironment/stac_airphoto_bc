## Checklist read

- code-check-python.md: in full.
- code-check-r.md: by heading: "Regenerated binaries churn git even when nothing changed" (1 read; the rest not read, since the fixes under review are prose and touch no R code).
- code-check-shell.md: by heading: "`pwd` keeps typed case; key on `env pwd -P`" (1 read; the rest not read).
- code-check-spatial.md: no heading names a tool, shape or pattern the fixes use (0 read).
- code-check.md: the prose of all 14 H3s under `## Mechanisms`, with table rows and evidence blocks skipped. Also "Documentation Staleness" and "A link to a repo-hosted artifact must be *tracked*, not merely present".

## Method

- Fixes under review: `git diff 42bf5cc..HEAD`, without `index.html` (rounds 1 to 3), plus round 3's fix diff.
- Sources:
  - the base CLAUDE.md (`git show a5c174a:CLAUDE.md`);
  - `scripts/03_cog.py:301-336` (`load_windows()`);
  - `scripts/05_stac_register.py:84-89` (`CENTROID_FIELDS`), `:149-166` (`load_build_meta()`) and `:182-195`, `:222` (`meta_by_id`);
  - `scripts/centroids.py:20-55` (`load_centroids()`, which merges caches in sorted path order);
  - `scripts/aoi.R:179-215` (rotation default and review), `:995-1027` (worker setup), `:1563-1624` (source record), `:2047-2065` (the review list in the report);
  - `scripts/04_s3_upload.R:39-70` and its history: collection backup added in `decc1fc` (#16, 2026-08-29), item backup in `8b01c68` (#23, 2026-09-26), none in `279e534`;
  - `scripts/06_catalogue_promote.sh:100-103`, which publishes through 04;
  - `pyproject.toml:32` and `uv.lock` (stacs tag v0.6.0), with the installed stacs 0.6.0 `register.py:418-422,1001` and `receipt.py:1262`;
  - NEWS.md:86-115;
  - stac_elevation_bc's README, line 24;
  - the bodies of #69 and #71;
  - a read-only `aws s3 ls s3://stac-airphoto-bc/backup/`: nine `collection-*.json` files and six `items-*/` dirs. The first items dir is `20260927T003819`, and the 0829 (two) and 0907 stamps have no items dir.
- Nothing in the repo was edited except this file, and nothing was run that writes.

## Findings

- **[fragile] CLAUDE.md:198-199**: "...and 05 takes the item's values from the first window row it reads." This is round 3's fix for row 27. The COG half is right: `load_windows()` (`03_cog.py:326-333`) refuses a disagreement on `footprint_digest`, `CATALOGUE_TAGS` or `PROVENANCE_TAGS`. The item half is a widened restatement of the base's "05 keeps the first window row it reads". Only the build properties come from the first window row (`load_build_meta()`, `setdefault`, `05_stac_register.py:165`). The item's catalogue properties, metadata-asset fields, date, longitude and latitude come from `CENTROID_FIELDS`, which are read from the merged per-AOI centroid caches. `meta_by_id[aid]` is reassigned for every row (`05_stac_register.py:189`), so on a shared frame the **last** cache in sorted path order wins, not the first window row. The `processing:*` fields come from the manifest row, and the geometry from the COG's bounds. A session adding a per-AOI value as a catalogue column would expect first-window semantics and get last-cache semantics, without a refusal in either case. This is the mechanism round 3 named, a sentence that gained scope ("the item's values"), arriving in the fix itself. Say instead "and 05 builds the item's build properties from the first window row it reads", or use the base's wording.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies" (the "Compression runs both ways" paragraph: a sentence that gained a quantifier is unsupported until the source is checked)

- **[fragile] planning/active/task_plan.md:56**: The folded checkbox says "`load_windows()` refuses a per-AOI value on a shared frame". That is round 1's wording, which round 3 found true only for COG tags (row 27) and narrowed in CLAUDE.md. The checkbox was not updated. This file becomes the archive README's evidence record, so it will carry a claim about the code that the code does not support. Append, for example, "(narrowed in round 3: COG tags only; items take the first window row's build properties)".
  - **Rule:** code-check.md "Documentation Staleness" (list each copy of a changed fact by the claim it makes and fix them together)

## Enumeration

Part (a) re-checks round 3's seven `wrong` rows against its fix. Part (b) covers every sentence that rounds 1 to 3 wrote or changed (`git diff 42bf5cc..HEAD`, without index.html; the review files are records, not claims). Part (c) covers round 3's `holds` rows that its fix touched.

| # | part | file:line | sentence (abridged) | source checked | verdict |
|---|---|---|---|---|---|
| 1 | a (r3 row 5) | CLAUDE.md:23-24 | backups of `collection.json`, and from #23 on of every item JSON, are under `backup/` | bucket: 9 collection files, 6 items dirs from 0927; `8b01c68` | holds |
| 2 | a (r3 row 6) | CLAUDE.md:24 | collection_history.md "lists them" | 3 named + 6 table stamps = 9 | holds |
| 3 | a (r3 row 27) | CLAUDE.md:198-199 | 03's `load_windows()` refuses a COG tag the windows disagree on | 03_cog.py:326-333 | holds |
| 4 | a (r3 row 27) | CLAUDE.md:199 | 05 takes the item's values from the first window row it reads | 05:165 (build only); 05:189 (catalogue fields, last cache wins); manifest; COG bounds | **wrong** |
| 5 | a (r3 row 57) | research/README.md:15 | "Each rebuild, publish and re-run, the backups in the bucket, and dated counts" | collection_history.md content | holds |
| 6 | a (r3 row 66) | collection_history.md:3-4 | header names #23's correction and the three added backups | the file's diff from base; the convention on reworded paragraphs | holds |
| 7 | a (r3 row 67) | collection_history.md:8-9 | rebuilds, publishes and re-runs in order; the backups in the bucket | line dates ascend 03-12 … 12-18; all 9 backups listed | holds |
| 8 | a (r3 row 77) | collection_history.md:39-43 | backups lead-in (see rows 25-29) | bucket; 04 history | holds |
| 9 | b | CLAUDE.md:137-139 | 02 runs one job per year on PSOCK workers, never splits a year; each worker sets `GDAL_CACHEMAX=128` before loading sf and must load the parent's fly | aoi.R:1003-1027 (setenv before `library(sf)`; refuses a different `aoi_fly_id`) | holds |
| 10 | b | CLAUDE.md:139-140 | 03's workers write through `scripts/cog_worker.py` (03 cannot be imported by name) | 03_cog.py:261,277; cog_worker.py:4,26 | holds |
| 11 | b | CLAUDE.md:178 | `--dryrun` … exits 1 … "(at the stacs `pyproject.toml` pins)" | pyproject.toml:32 tag v0.6.0; uv.lock:1007; installed stacs register.py:418-422,1001 | holds |
| 12 | b | CLAUDE.md:193-195 | 01 records what a floodplain AOI's centroid cache was queried for; refuses a missing or differing record | aoi.R:1563-1624 (NULL for a non-floodplain; checks cache or DEM) | holds |
| 13 | b | CLAUDE.md:197-198 | no per-AOI value goes on an item or COG | `CENTROID_FIELDS`, `build_properties()`: no per-AOI field; base's sha256 sentence | holds |
| 14 | b | CLAUDE.md:198-199 | load_windows half | = row 3 | holds |
| 15 | b | CLAUDE.md:199 | 05 half | = row 4 | **wrong** |
| 16 | b | CLAUDE.md:199-200 | window, record and reasoning: `research/floodplain_aoi.md` | file holds all three sections | holds |
| 17 | b | CLAUDE.md:322-323 | `processing:version` not in the receipt mapping; stays this repo's | stacs receipt.py:1262 mirrors datetime, software, recipe_id only | holds |
| 18 | b | CLAUDE.md:388-390 | `bc5xxx` 1975-76 take 90 but have no reliable default; every one listed for review | aoi.R:179-186 (roxygen: "They take 90 and every one is listed"), :212, :2047-2065 (lists every 1975-76 roll) | holds |
| 19 | b | README.Rmd:49 | DEMs, and DSMs where the delivery published one | stac_elevation_bc README:24 | holds |
| 20 | b | README.md:29-30 | rendered copy of row 19 | README.Rmd | holds |
| 21 | b | research/README.md:15 | = row 5 | | holds |
| 22 | b | research/{build_checks,catalogue_metadata,cog_bands,floodplain_aoi,parallel_build,provenance_receipts,rotation_placement}.md:3 | "moved from `CLAUDE.md` on 2026-12-21" (7 headers) | the convention | holds |
| 23 | b | collection_history.md:3-4 | = row 6 | | holds |
| 24 | b | collection_history.md:8-9, :13 | intro and heading "Rebuilds, publishes and re-runs" | = row 7; #62 is a re-run, #52 includes one | holds |
| 25 | b | collection_history.md:15 | #23: the 10,100 frames then published were rebuilt | round 3's check of `c656fa1`; NEWS:115 | holds |
| 26 | b | collection_history.md:15-16 | #53 later added `888782`, making 10,101 | NEWS:115 "which makes 10,101 items"; 272 + 1 + 9,828 | holds |
| 27 | b | collection_history.md:39 | 04 backs up `collection.json` before each sync | 04:41-50; 06_promote syncs through 04 | holds |
| 28 | b | collection_history.md:39-40 | from #23 on, every item JSON as well | `8b01c68` (#23) adds `items_key`; first items dir 0927 | holds |
| 29 | b | collection_history.md:40-41 | #13 predates that code and left none | `279e534` has no backup; `decc1fc` 2026-08-29; bucket starts 0829 | holds |
| 30 | b | collection_history.md:41-42 | three collection-only backups come first, named | bucket: those three, no items dirs | holds |
| 31 | b | collection_history.md:42-43 | from #23 on, the JSONs from before each republish | six stamps, each with both; no other backup since 0927, and every sync backs up | holds |
| 32 | b | scripts/README.md:260-261 | "(at the stacs `pyproject.toml` pins)" | = row 11 | holds |
| 33 | b | planning/backlog.md:68 | move 2 also touches `parallel_build.md`, `build_checks.md` | their manifest, reuse and vouching text | holds |
| 34 | b | planning/backlog.md:80 | move 3 also touches `rotation_placement.md`, `collection_history.md` | bc4xxx rule; #54 line on the 81 withheld frames | holds |
| 35 | b | planning/backlog.md:90 | move 4 also touches `provenance_receipts.md` | #69/#71 text in it | holds |
| 36 | b | task_plan.md:56 | round 1 restored "`load_windows()` refuses a per-AOI value on a shared frame" | = row 4; narrowed in round 3, the box was not | **wrong** |
| 37 | b | task_plan.md:56 | GDAL_CACHEMAX / parent's fly; cog_worker.py; processing:version; bc5xxx take 90 | rows 9, 10, 17, 18 | holds |
| 38 | b | task_plan.md:57 | `--dryrun` names the pins | row 11 | holds |
| 39 | b | task_plan.md:58 | sister line uses stac_elevation_bc's DSM wording; README.md re-rendered | rows 19-20 (index.html not read) | holds |
| 40 | b | task_plan.md:59 | backlog names the research files; #69 and #71 carry a box | rows 33-35; issue bodies line 15/17 | holds |
| 41 | b | task_plan.md:60 | host label and private path and commit rewritten out of planning | grep of the fixes' added lines: no host label, `/Users/` path or private repo | holds |
| 42 | b | task_plan.md:69 | `research/` holds no `{{` or `{%` | grep: none | holds |
| 43 | c (r3 row 4) | CLAUDE.md:22-23 | 69.5 GiB, 20,999 objects, 2026-12-05 (same bullet, sentence unchanged) | base | holds |
| 44 | c (r3 row 26) | CLAUDE.md:197-198 | no per-AOI value on item or COG | = row 13 | holds |
| 45 | c (r3 row 28) | CLAUDE.md:199-200 | pointer rewrapped | = row 16 | holds |
| 46 | c (r3 rows 58, 61, 64, 81, 83, 86, 88) | research/*.md:3 | headers: "unchanged" dropped | = row 22 | holds |
| 47 | c (r3 row 68) | collection_history.md:9-10 | current state and rules in CLAUDE.md (rewrapped) | tree | holds |
| 48 | c (r3 row 69) | collection_history.md:14 | #13 line under the renamed heading | base | holds |
| 49 | c (r3 row 78) | collection_history.md:45-52 | six table rows under the new lead-in | bucket: each stamp has a collection file and an items dir | holds |

Count: 49 rows, 3 wrong (rows 4, 15 and 36: one claim, the 05 half, plus its stale copy in task_plan.md), reported above as two findings. All six other rows that round 3 found wrong now hold.

Index, diff and changed files read from file.
