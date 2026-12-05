# Plan review: #54, adding the MORR ff04 floodplain

**Verdict: the plan should not go to Phase 3 as written.** One blocker: as I read the code, 01 will stop on the MORR AOI. Several of the counts and checks the plan uses to prove the build are also wrong in ways that would mislead.

The core reuse design does hold. With the caches as they are on disk, a commit that moves `pipeline_sha` still leaves all 10,101 published GeoTIFFs and COGs reused byte for byte. The risk to that sits in two places the plan does not gate: catalogue drift between the two AOIs' caches, and its own suggested remedy, `FORCE_REFRESH`.

Note: the branch moved while I reviewed. HEAD is now `3b6ec70` (the tests). Phase 2 code is staged but not committed, and `data/_pre54/` has been written, including `staged/`. File:line references are to HEAD, except where marked "staged".

---

## Blocker

### B1. 01 stops on MORR: thirteen 1963–64 `bc4xxx` rolls have no rotation
- `aoi_rotation_default()` (`scripts/aoi.R:206-215`) covers only these rolls:
  - `bc5xxx` up to 1974, which gets 0;
  - `bc5xxx` in 1975–76, which gets 90;
  - `bc[6-9]xxx`, `bcb` and `bcc`, which get 90.
- Anything else gets `NA` rotation. `01_fetch.R:251-260` (staged `:268`) stops on any **selected** film frame with `NA` rotation: "Measure the roll, or extend aoi_rotation_default() deliberately."
- I measured this read-only on the staged MORR centroid cache:
  - 533 film frames in the window have neither a measured rotation nor a default.
  - All 533 are on 13 rolls: `bc4134`, `bc4154`–`bc4166` (1963) and `bc4260`, `bc4261`, `bc4262`, `bc4269`, `bc4277` (1964).
  - 153 of the 533 have thumbnails.
- The issue gives the selected years as **1964**–2019. The only 1964 rolls in the window are those `bc42xx` rolls, so at least one selected frame has no rotation, and 01 aborts on MORR. That happens after it has already spent its time on neexdzii_kwa and se_a/b/c.
- Neexdzii Kwa's window holds 312 `bc4` frames too, but none is selected, which is why the problem has never surfaced.
- **What the plan needs:** an owner decision before the Phase 2 commit, since any fix is in `scripts/` and so moves `pipeline_sha`. Options:
  - extend `aoi_rotation_default()` to `bc4xxx` (which value? no `bc4` roll has been measured, and a wrong guess is a quarter turn);
  - measure the rolls;
  - withhold the frames under a new rejected reason, which needs a new entry in `aoi_reasons()` and `aoi_report_write()`.

  It also changes the expected counts and the start of the temporal extent ("now from 1964" holds only if those frames are kept).
- There is a related check the issue did not exercise. `aoi_rotation_for()` stops on any frame that is film by `media` but was sized `gsd_scaled` (`aoi.R` around line 257). It runs over the **whole** window, neighbours included, not just selected frames. The issue only counted selected frames, so this has not been tested on MORR.

---

## Acceptance (counts and checks that would mislead)

### A1. The expected selection and overlap leave out the union rule
- 01 selects footprint overlap **∪ already published** within the window. See `01_fetch.R:203-227`: `selection_basis == "published"` for any published frame in the window, whether or not it touches the AOI.
- The issue's 11,533 / 552 counts only frames whose footprint touches the floodplain.
- Measured on the staged cache against `data/catalogue/published.parquet` (10,101 ids, the same as the live collection):
  - **1,654** published frames sit in the MORR window, and every one is also in-window for neexdzii_kwa.
  - All 1,654 keep a bearing (0 differ, see A2) and have thumbnails, so all will be selected.
- Expected numbers, therefore:
  - MORR selects about **12,635** (11,533 by footprint plus about 1,102 because already published);
  - about **1,654** frames are shared with neexdzii_kwa, not 552;
  - about 10,981 are new (unchanged);
  - the collection grows to about 21,082.
- The plan's Phase 3 targets ("11,533 selected; 552 shared") and the issue-body update would record the wrong figures.
- The "Two regions → three" counts in the docs must be unique counts. Per-AOI selections overlap, as CLAUDE.md line 17 already does (9,825 + 276 = 10,101).

### A2. The shared-frame check is too narrow, and it is the only thing guarding the GeoTIFFs
- `03_cog.py:load_windows()` (`:300-334`) refuses if two windows disagree on `footprint_digest`, any `CATALOGUE_TAGS` field or any `PROVENANCE_TAGS` field. It does this for **every** in-window frame both windows hold that has a thumbnail URL, not just selected frames.
  - That is 3,083 frames, measured on the staged cache.
- The plan checks 552 frames, on digest, rotation and placement only. Rotation and placement come from the same tables, so they cannot differ. The fields that can differ are the digest, `footprint_bearing`, the catalogue fields, `footprint_basis` and `height_source`.
- **Why this has to be a hard gate between 01 and 02:**
  1. 02 runs neexdzii_kwa first and reuses everything.
  2. 02 then runs morr_ff04. For any shared selected frame whose MORR digest differs, `aoi_georef_manifest_unvouch()` (`aoi.R:744-747`) **deletes the published GeoTIFF** and writes a new one from the MORR inputs.
  3. Only then does 03 refuse.
  4. Recovery means regenerating the frame under fly 0.24.2 and commit P. That changes `processing:version` (and `processing:software`, for 0.19.0 frames), so the item JSON changes. That breaks "10,101 byte-identical" and needs owner sign-off.
- Read-only evidence that the risk is currently zero:
  - Comparing neexdzii_kwa's 2026-09-26 centroid cache with the 2026-12-04 06:28 staged MORR cache over the 3,083 shared in-window frames: **0 differences** in any column (`id` and `objectid` excluded).
  - `fly::fly_bearing()` on both padded windows: **0 bearing differences**.
  - The two DEMs are on the same grid: FLT4S, 30 m, origin (0,0), EPSG:3979.
  - fly reads each frame through a crop aligned to the DEM grid (`fly_dem_sample`: `terra::align(..., snap="out")`), so the DEM's extent does not change the values read.
- **What the plan needs:** after 01 and before 02, run 03's own `load_windows()` as a dry check. For example, load `scripts/03_cog.py` with `importlib`/`runpy` and call `load_windows()`, which exits on any disagreement. Also diff `footprint_digest` and `footprint_bearing` for all shared in-window rows.

### A3. The 02 and 03 counts need to say how they are counted
- 02 logs reuse per AOI, so the reused counts sum to about 10,101 + 1,654, not 10,101.
- #53 counted by unique path and mtime (archive `task_plan.md`, Phase 6: "confirm by mtime (the cold-path rule), not by the log alone").
- Expected results:
  - 02: about 10,981 new GeoTIFF paths, and 10,101 old paths with unchanged mtime;
  - 03: `written` about 10,981, `unchanged` 10,101, the "reused" banner 10,101 (every old row's `pipeline_sha` differs from P), refused 0.

### A4. Other checks to add
- Diff `footprint_digest` against `_pre54` for every window frame of neexdzii_kwa and se_a/b/c (must be 0), as #53 did. Comparing selections alone is weaker.
- Render check: include frames from the 76 `bc5xxx` 1975–76 "review each" frames, frames at `assumed_by_series`, digital frames, and whatever B1 decides.

---

## Ordering

### O1. The branch code-check runs after the build
- Phase 5's `/code-check branch` (3-round floor), "fixes as follow-up commits", comes after Phase 3. Phase 2 has only a single check.
- Any fix in `scripts/` or `data-raw/` moves `pipeline_sha` (`scripts/pipeline_sha.sh`). 03's `run_constants()` (`03_cog.py:336-356`) then refuses, and 01–05 must run again.
- #53 ran its code-check rounds **before** the rebuild, so the later phases touched only markdown (archive `task_plan.md`, Phase 6, "review 11").
- **What the plan needs:** move the multi-round branch check before Phase 3, or state that any `scripts/` fix in Phase 5 reruns 01–05.

### O2. The build must start from a clean commit
- The parent is already snapshotting `_pre54` while the Phase 2 code is staged but not committed.
- If 01 runs before the commit, every window and new GeoTIFF is stamped `<sha>-dirty-<hash>`. 02 and 03 (`aoi.R:729-730`, `03_cog.py:402-404`) then refuse to reuse those GeoTIFFs in any later run.
- The plan says "code-check, then commit, then Phase 3". Hold to that.

---

## Gap

### G1. The source guard passes when the column is missing
- `aoi_source_check()` (staged `aoi.R:1291`) and `aoi_source_write()` (`:1279`) skip any AOI without a `source_sha256` column. A test pins that behaviour (`tests/test_aoi.R:1089`).
- If a later edit drops that column from a floodplain AOI (a `select`, a rebuild with `st_sf()`), the guard silently passes and no sidecar is written.
- **What the plan needs:** key the check on `aoi_entry(id)$type == "floodplain"`, refuse a floodplain AOI that has no `source_sha256`, and add a test for that case.

### G2. The remedy breaks things or misses the DEM
- The remedy says "delete the caches or set `FORCE_REFRESH` in 01_fetch.R" (staged `aoi.R:1292`; plan, "Decided at the gate").
- `FORCE_REFRESH` is a constant in a tracked script (`01_fetch.R:27`). Setting it:
  - edits `scripts/`, so `pipeline_sha` goes `-dirty-`, with the consequences in O2;
  - re-queries **every** AOI run, so a bare `01_fetch.R` also refreshes neexdzii_kwa. That can move published digests and regenerate frames, which is the same trap as 03's own remedy text at `03_cog.py:329`.
- Neither path rebuilds the DEM: `aoi_dem()` builds only if the file is absent (`aoi.R:1266`). If a republished floodplain has a larger bounding box, the old DEM is kept. Only `dem_shortfall_m` on selected frames would notice.
- **What the plan needs:** make the remedy "delete `data/centroids/<id>.parquet`, `.source.json`, `data/neighbours/<id>.parquet` and `data/dem/<id>.tif`", and drop `FORCE_REFRESH` from it.

### G3. The source check fails late
- The check runs inside the AOI loop, and morr_ff04 is registered last. A changed floodplain, or images.a11s.one or the bucket being down, stops 01 only after neexdzii_kwa and se_* have been fetched and sized (about 23 min in #53).
- From now on, every 01 run, including future fly-bump rebuilds of the other AOIs, depends on that live asset.
- **What the plan needs:** resolve and check every AOI before the loop. Also record the new network dependency in CLAUDE.md, beside "The only database the pipeline touches is fwapg" (CLAUDE.md about line 207).

### G4. Docs the plan misses
- `scripts/README.md:39-51` lists the registry as watershed or bbox, and says "add an entry to `aoi_registry()`. Nothing else changes." That is no longer true.
- `README.Rmd:102` ("Swap the id for … se_a, se_b, se_c") needs updating.
- CLAUDE.md line 340 ("re-query with `FORCE_REFRESH = TRUE`") needs the G2 caveat.

### G5. The overlap will grow neexdzii_kwa's selection in the next build
- After MORR is published and `06_catalogue_fetch.R` is re-run, `published.parquet` holds about 21k ids.
- The next 01 run will then select, for neexdzii_kwa, every MORR-published frame in its window as "published". That is up to about 1,429 frames: of the 3,083 shared in-window frames, those MORR selects and NK does not already hold.
- This does not affect this build, where the snapshot is the pre-MORR 10,101. But CLAUDE.md should say so, or the next build's "NK selects exactly what it did" check will fail as a surprise.

---

## Assumption

### S1. The neighbours caches were not compared
- Shared frames take their bearings partly from ±1 neighbours. Those come from neexdzii_kwa's 2026-09-26 neighbour cache and MORR's fresh one.
- Since fly 0.20, `fly_bearing()`'s `leg_end()` also reads frame i−2 (`fly::fly_bearing`, the `i > 2 && adjacent(i - 1, i - 2)` branch). The ±1 padding (`01_fetch.R:91-135`) therefore does not, in principle, make a bearing depend on the catalogue alone. A frame at the edge of one window can see i−2 in one window and not in the other.
- That produced 0 differences on today's data. But it is the case A2's gate exists to catch, and the plan has no fallback if it fires. Padding ±2 would change neexdzii_kwa's windows and could move published frames.

### S2. The issue's numbers come from a different method and fly
- The issue measured on fly 0.24.1, without the rotation step. Selection rules that depend on 01's rotation, `clash` and `norot` logic were not exercised. B1 is the result.

### S3. "Recorded in the run provenance"
- The sha256 goes into the sidecar (gitignored) and the report (tracked). It does not go on items or COGs.
- That is defensible. A per-AOI property on a shared frame would collide in `load_windows()` (it compares `PROVENANCE_TAGS`), and in 05's `setdefault` (`05_stac_register.py:151`).
- The plan should state this reading of the owner's words and the reason for it.
- The report's "read <time>" (staged `aoi.R:1751-1756`) is when the **cache** was queried, not when this run read the polygon. Reword it.

---

## Scope / minor

- `00_review_samples.R:39-46` runs over every AOI by default. For MORR it downloads the asset and calls `fly_filter()`, which does `st_union()` + `st_make_valid()` on the 115k-vertex outline and footprints all 17.5k frames. That is slow but finishes; nothing in it buffers.
- `georef_reuse-check.R:153` and `georef_parallel-check.R:55` iterate `names(aoi_registry())` and need MORR's selected set, window, ledger and DEM. They fail with a clear message if 01 has not run. Footprinting the reuse check's MORR window adds about 20–30 min at each fly bump. The `--n=30000` note is right (about 21k unique).
- No script switches on `entry$type` except `aoi_resolve()`. The new `aoi_fetch_query_shape()`, `aoi_window_keep()` and `aoi_dem()` use `aoi_entry(id)$type`. Only watershed opens a DB connection (`aoi.R:1100-1103`). `06_catalogue_fetch.R` queries by id, and `test_pipeline.R` uses `aoi_ids()[1]` (neexdzii_kwa). None of these break.
- Staged nit: `aoi_source_line()` was inserted between the roxygen line "Render the per-AOI markdown report from the ledger" and `aoi_report_write()`, so that doc comment now attaches to the wrong function.

---

## Answers to the seven questions

1. **Order and reuse: yes, the design holds, with conditions.** Traced:
   - **02 keeps the 10,101.** In `aoi_georef_manifest_unvouch()` (`aoi.R:727-736`):
     - `clean` is TRUE for the manifest rows `e16dd5307f57` / `7bb99ce484d7` (not dirty);
     - `fly_ok` holds through the recorded `0eeb977c3893 -> 69b7b4c6afc3` pair (`data/raw/georef/reuse_checked.csv`), plus the 273 rows already on `69b7b4c6afc3`;
     - the digest, rotation and source md5 are unchanged, because 01 rebuilds from the same caches on the same fly.
   - **03 passes them and writes the same bytes.**
     - `vouched()` and `reuse_refused()` (`03_cog.py:365-408`) pass;
     - `cog_meta()` sets `_reused` because the pipeline differs, so the COG must rewrite byte-identical (`:230`);
     - the tags come from the manifest provenance plus window fields that `load_windows()` forces to agree.
   - **05 keeps item JSONs byte-identical.**
     - `processing:datetime` is the COG mtime;
     - the catalogue properties for shared frames come from neexdzii_kwa's cache (last wins in sorted order, `05_stac_register.py:169`).
   - **Conditions:** B1 fixed, O1/O2 respected, and A2's gate passing before 02.
2. **Shared digests: identical on today's data.**
   - The DEM extents are both a bounding box plus 18 km; `fl_dem_aoi` crops to the extent of the buffered AOI with `snap="out"`. The plan's bounding-box DEM therefore has essentially the **same** extent as an outline buffer, not just a superset.
   - Both DEMs are on the same grid, and fly reads each frame through a grid-aligned crop.
   - The 3,083 shared rows are equal in the catalogue, and bearings are equal.
   - Remaining risk: catalogue changes since 06:28, and the i−2 bearing case (S1). The scope to check is 3,083 frames, not 552 (A2).
3. **Other expensive AOI operations:**
   - 01: `st_write()` of the outline and `st_intersects(fp, aoi)`, which is prepared, so cheap. Neither buffers.
   - `fl_dem_aoi`: buffers the outline. Fixed by the bounding box.
   - `00_review_samples.R`: `st_union()`/`st_make_valid()` (minor).
   - Nothing else calls `st_buffer()`, `st_union()` or `st_intersection()` on the AOI.
4. **Iterating every AOI:** see Scope. Nothing breaks on the new type, and only the watershed type opens a DB connection.
5. **Sidecar design:** sound in direction, and the cold path is handled by moving the staged caches. It passes when the column is missing (G1), its remedy dirties the tree and refreshes every AOI (G2), it does not cover the DEM (G2), and it fails late (G3).
6. **Verification:** the counts are wrong (A1, A3). The window agreement check is too narrow and must gate 02 (A2). Add the per-AOI digest diff against `_pre54` and wider render samples (A4).
7. **Missed from the issue:** nothing in its work list. But the expected numbers are carried over from it uncorrected for the union (A1), and the rotation coverage was never measured (B1).

### Critical files for implementation
- /Users/airvine/Projects/repo/stac_airphoto_bc/scripts/aoi.R: `aoi_rotation_default()` (206-215), `aoi_source_check()` and `aoi_source_write()` (staged ~1279-1305), `aoi_dem()` (staged 1424-1460), `aoi_georef_manifest_unvouch()` (721-759)
- /Users/airvine/Projects/repo/stac_airphoto_bc/scripts/01_fetch.R: the union selection (203-247), the `norot` stop (251-260; staged 268), the source check (staged 57)
- /Users/airvine/Projects/repo/stac_airphoto_bc/scripts/03_cog.py: `load_windows()` (300-334), `run_constants()` (336-356), `vouched()` and `reuse_refused()` (365-408)
- /Users/airvine/Projects/repo/stac_airphoto_bc/scripts/05_stac_register.py: `load_build_meta()` (135-152), centroid last-wins (169)
- /Users/airvine/Projects/repo/stac_airphoto_bc/planning/active/task_plan.md
