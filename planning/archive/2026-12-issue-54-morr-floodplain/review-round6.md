# Code-check round 6 (#54): terminal enumeration of the branch's claims

## Checklist read

- `code-check-python.md`: read in full. No Python changed on the branch (`git diff --stat main...HEAD` lists no `.py`), so no rule there applies.
- `code-check.md`: read the prose of every H3 under `## Mechanisms` (evidence blocks and table rows skipped), with "One fact derived twice", "A guard's scope, escape hatches, and remedies", "Written data outlives the fix" and "Verification that reads its own output" read closely, and "Documentation Staleness".
- Other files by index line only.
- Probes, all read-only:
  - `data/select/*.csv` (csv module);
  - `data/_pre54/published.parquet`, `data/catalogue/published.parquet` and `data/window/morr_ff04.parquet` (pyarrow);
  - `data/stac/collection.json`, `data/centroids/morr_ff04.source.json` and `data/aoi/morr_ff04.gpkg` (vertices and area through sf);
  - `data/logs/rebuild54/{selection,gate,02_georef,03_cog,05_register,stac_validate,render,01_fetch}.log`, `data-raw/rotation_roll.csv`, the base64 badges inlined in `index.html`, `planning/active/{findings,task_plan}.md`;
  - `gh issue view 60`;
  - `scripts/pipeline_sha.sh`, which still prints `fcad261a0c57`, the build's SHA; since `fcad261` only `scripts/README.md` changed under `scripts/` and `data-raw/`;
  - three GETs and one POST to the public endpoints. The README example's search with `morr_ff04` swapped in is a 4.26 MB body, and the API answered HTTP 200 in 10 s.
- `Rscript tests/test_aoi.R`: rc 0, 223 PASS, "All assertions passed."
- Public-repo scan of every added line (`git diff main...HEAD`, `planning/active/*.md` included): no home-directory path, host, port, private repo name or credential. `images.a11s.one` and the `stac-floodplains-bc` S3 href are public endpoints.
- Index, diff and changed files read from file.

## Enumeration

Population key:
- **S01**: selected by 01, 12,554 (`selection.log`).
- **SL**: ledger `selected`, 12,552.
- **C**: item links in `data/stac/collection.json`, 20,999; the union of the five ledgers' `selected` ids equals that set exactly.
- **N**: new to the collection, 10,898 (= SL − P = C − P).
- **P**: published before #54, 10,101; `_pre54` and `catalogue` snapshots equal.

### CLAUDE.md

| # | Line: claim | Population | Verdict | Evidence |
|---|---|---|---|---|
| 1 | 17 "01 selects 12,554 frames" | S01 | holds | `selection.log` `selected 12554`; 02 log `12552/12554` |
| 2 | 17 "two of which fly cannot warp (`georef_failed`)" | S01 − SL | holds | ledger: `2073143`, `2073144` |
| 3 | 17 "so 12,552 reach the collection" | SL ∩ C | holds | all 12,552 are links; neither failed id is |
| 4 | 17 "10,898 of them new" | N | holds | SL − P = 10,898; 03 log `10898 COGs written, 10101 unchanged` |
| 5 | 17 "20,999 items once published as v1.2.0" | C | holds (version is a forecast) | 05 log; union = links |
| 6 | 17 "Its 81 1964 `bc4xxx` frames are withheld … (#60)" | ledger | holds | 81 `no_rotation_rule`, all 1964, bc4261/4262/4269/4277; #60 open |
| 7 | 18 "Neexdzii Kwa (9,825), … SE (276), … Morice (12,552, of which 1,654 are also Neexdzii Kwa frames): 20,999" | SL per AOI | holds today (see finding 2 for after the publish) | NK 9,825; SE union 276, 0 shared with NK or MORR; MORR ∩ NK 1,654; 9,825 + 276 + 12,552 − 1,654 = 20,999 |
| 8 | 118 `--n=30000`, "the selection (~21,000 since #54)" | unique selected | holds | `georef_reuse-check.R:216-221` de-duplicates across AOIs (`taken`); 21,001 unique (selection.log) |
| 9 | 197 "`morr_ff04` (floodplain, #54)" | — | holds | `aoi_registry()` |
| 10 | 200-203 one `in_wsg == TRUE` row of `all_ff04`, 473.4 km², read every run, bytes must match `file:checksum` | — | holds | `aoi_floodplain_read()` → `aoi_multihash_check()`, `aoi_floodplain_pick()`; local copy 473.37 km² |
| 11 | 205 "115,132-vertex outline", `st_buffer()` "does not finish" | — | holds | `st_coordinates()` rows = 115,132; findings.md:55, 30 min / 17 GB |
| 12 | 205-207 bbox widened by 8 km, keep within 8 km of outline simplified at 30 m | — | holds | `aoi_fetch_query_shape()`, `aoi_window_keep()`, `aoi_fetch_buffer()` = 8000, `aoi_window_simplify()` = 30; 01 log "17691 … (of 26200 …)" |
| 13 | 207-208 "Candidacy still intersects footprints with the full outline" | — | holds | `01_fetch.R:214-216` intersects `fp` with `aoi` |
| 14 | 208 "The DEM is cropped around the bounding box" | — | holds | `aoi_dem()` `st_as_sfc(st_bbox(aoi))` for type floodplain |
| 15 | 210-212 record holds "item, asset, layer, `in_wsg`, sha256, href and both distances" | — | holds | `aoi_source_record()`; `morr_ff04.source.json` (plus `queried_utc`, not compared) |
| 16 | 212-213 "01 resolves every AOI before the first fetch and refuses a cache whose record is missing or differs in any field" | AOIs of the run | holds | `01_fetch.R:47-48`; `aoi_source_check()` compares every field of the record and also refuses a DEM with no matching record |
| 17 | 213-214 "delete the four caches it names (centroids, record, neighbours, DEM)" | — | holds | `aoi_source_caches()` |
| 18 | 214-215 "`FORCE_REFRESH` is not a remedy here: it edits a tracked script, which dirties `pipeline_sha`, and it re-queries every AOI" | runs | **wrong in scope** (finding 1) | `01_fetch.R:61` re-queries only the ids the run names; CLAUDE.md:366 says so |
| 19 | 216 "The report names the source in a 'Floodplain:' line" | — | holds | `aoi_source_line()`; report L10 |
| 20 | 217-219 sha256 not on items: "would make `load_windows()` refuse, and 05 keeps the first window row" | — | holds (conditional on it being tagged) | `03_cog.py:325-330` compares tagged fields of shared frames; `05_stac_register.py:151` `setdefault` |
| 21 | 229-231 **round 5 rewrite:** "An 01 run that includes `morr_ff04` reads the live `morr_all_ff04` item and its asset (images.a11s.one and the stac-floodplains-bc bucket); if either is down, 01 stops before the first fetch" | 01 runs naming morr | **holds** | `01_fetch.R:47` resolves every named id unconditionally (cache or not); `aoi_floodplain_read()` fetches the item, then the asset href (the source record shows `stac-floodplains-bc.s3…`); `aoi_fetch_url()` stops on curl error or non-200. The catalogue query and downloads come later. `aoi_published_check()` reads the airphoto bucket's collection.json first, but that is not a fetch of this AOI and uses neither host |
| 22 | 335 series rule: `bc5xxx` ≤1974 → 0, 1975-76 → 90, `bc[6-9]xxx`/`bcb`/`bcc` → 90; any other roll has none and its frame is withheld unless published | — | holds (notation accepted) | `aoi_rotation_default()`; all 67 rolls in `rotation_roll.csv` fall in the regexes, so no measured roll contradicts "withheld" |
| 23 | 366 "delete its centroid and neighbour caches. `FORCE_REFRESH = TRUE` re-queries every AOI the run names and dirties the tree" | — | holds | `01_fetch.R:61,116` |
| 24 | 367 `<aoi>.source.json` is a floodplain's source record | — | holds | `aoi_path("source")`; only written for type floodplain |

### NEWS.md

| # | Line: claim | Population | Verdict | Evidence |
|---|---|---|---|---|
| 25 | 5 "10,898 new photos" | N | holds | as #4 |
| 26 | 7-9 photos whose footprints reach the floodplain (473.4 km²), item `morr_all_ff04` | N | holds | all 10,898 new have `selection_basis = footprint` |
| 27 | 9 "12,554 frames are selected there" | S01 | holds | selection.log |
| 28 | 9-10 "1,654 of them are already published as Neexdzii Kwa frames and are reused byte for byte" | S01 ∩ P | holds | S01 ∩ P = S01 ∩ NK-selected = 1,654; 02 log "1654 reused" |
| 29 | 10-12 "Of the 10,900 others, two (2013 digital, roll `bcd13305`) are not published … inferred format" | S01 − P | holds | window `media` "Digital - Colour", `footprint_basis` `inferred_format`, 2013; neither in P |
| 30 | 12-13 "So 10,898 are new, and the collection goes from 10,101 items to 20,999" | N, P, C | holds | 05 log |
| 31 | 15-16 "81 frames from 1964, on four `bc4xxx` rolls, reach the floodplain and are withheld" | ledger | holds | 81, all `footprint` basis, 1964, 4 rolls |
| 32 | 16-17 "No roll of that series has been measured and there is no series rule" | — | holds | 0 `bc4` rows in `rotation_roll.csv`; regexes |
| 33 | 18-19 **round 5 rewrite:** "They are counted in `data/reports/morr_ff04.md`, and #60 names their rolls and measures them" | — | **holds** | report L26 (era table, pre1980 81) and L74 (reason table 81); #60's table names bc4260-4262, 4269, 4277, the four rolls plus bc4260 (0 withheld); its Work list's first box is measuring them. "measures" describes the open issue's scope |
| 34 | 19-20 "A film frame already published is never withheld; one with no rotation still stops `01_fetch.R`" | — | holds | `aoi_rotation_withheld()` excludes `published_ids`; `norot` stop |
| 35 | 22-23 "Every published frame is unchanged. All 10,101 GeoTIFFs and COGs were reused, and their item JSON matches" | P | holds | 02 log: NK 9825, se_a 173, se_b 171, se_c 102, MORR 1654 reused; 03 "10101 unchanged"; gate "0 digests moved"; findings.md:117,122,124 |
| 36 | 25-31 type paragraph: one row every run, checksum refusal, 115,132 vertices, bbox + 8 km cut to 30 m simplified outline, record of file/layer/row/distances, "01 checks it for every AOI before fetching any, and refuses a cache or DEM built for another" | — | holds | as #10-#17 |

### README.Rmd, README.md, index.html

| # | Claim | Population | Verdict | Evidence |
|---|---|---|---|---|
| 37 | badge `photos-20999` (all three renders) | C | holds post-publish (accepted) | README.md; index.html base64 badge decodes to "photos: 20999" |
| 38 | "Neexdzii Kwa…, the upper Wedzin Kwa (Morice River) floodplain and three small southeast BC areas, 20,999 photos spanning 1967–2019" | C | holds post-publish | collection temporal extent 1967-07-11 to 2019-09-18 |
| 39 | "Swap the id for any other registered area — se_a, se_b, se_c, morr_ff04" | — | holds | registry; the example's POST with morr's outline returns HTTP 200 (4.26 MB body, 10 s) |
| 40 | Roadmap "(20,999 photos, 1967–2019) … a floodplain is read from its stac-floodplains-bc item" | C | holds post-publish | link resolves (HTTP 200) |
| 41 | Roadmap "A film roll with no measured rotation and no series default is not published until it is measured" | — | holds | `aoi_rotation_withheld()`; 0 selected film frames with NA rotation across all five ledgers |

### scripts/README.md

| # | Line: claim | Verdict | Evidence |
|---|---|---|---|
| 42 | 40-43 three entry types; floodplain read every run, checked against `file:checksum` | holds | `aoi_resolve()` switch |
| 43 | 49 `morr_ff04` row | holds | registry |
| 44 | 54-56 "To add an area of an existing type, add an entry… Nothing else changes. A new floodplain whose outline is large is handled by its type… never buffered" | holds | branches key on `aoi_entry(id)$type`; no hard-coded id list in scripts or tests (grep); no `st_buffer` of a floodplain anywhere (grep: only `aoi.R:1262`, non-floodplain) |
| 45 | 145 re-query by deleting caches; `FORCE_REFRESH` "re-queries every AOI the run names and dirties the tree" | holds | as #23 |
| 46 | 179-182 reason list (8 values) and `no_rotation_rule` "unless it is already published" | holds | `aoi_reasons()` has exactly those eight |

### data/reports/morr_ff04.md (and the reason paragraph in all five reports)

| # | Claim | Verdict | Evidence |
|---|---|---|---|
| 47 | window 17691; selected 12552 (11450 footprint, 1102 published); years 1968–2019 | holds | ledger rows, basis counts, `photo_year` min/max |
| 48 | Floodplain line (layer, in_wsg, href, item, sha256, queried time) | holds | `morr_ff04.source.json` |
| 49 | era, reason, terrain, rotation, placement, height tables; roll lists | holds | each count matches the ledger; tables sum to 17,691 or 12,552 |
| 50 | `no_rotation_rule` paragraph, "such as the 1963–64 `bc4xxx` rolls … quarter turn" | holds | describes every row bearing the reason; 1963 bc4 rolls have no rule either (none has a thumbnail) |
| 51 | NK, se_a, se_b, se_c summaries (regenerated) | holds | match their ledgers (9825/170, 173/55, 171/57, 102/3) |

### Copies elsewhere of facts the branch changed

| Fact | Copy | Verdict |
|---|---|---|
| collection size | CLAUDE.md:15 (accepted), :89, :350; scripts/README.md:282; `cog_rewrite-check.py:33,36` | dated or published state, accepted |
| region list and AOI types | CLAUDE.md:18, :197; README.Rmd:41, :173; scripts/README.md:40-49; `aoi.R:1075` | agree |
| reason vocabulary | scripts/README.md:179-180; report paragraph; `aoi_reasons()` | agree |
| series rule | CLAUDE.md:335; `aoi.R:195-204` docstring; README.Rmd:78, :174 | agree |
| `--n` | `georef_reuse-check.R:37` | stale, accepted and deferred |
| `FORCE_REFRESH` advice | CLAUDE.md:214-215 (finding 1), :366; scripts/README.md:145; `tests/test_aoi.R:1089` (a test label carrying the same "every AOI"); `03_cog.py:329`, `aoi.R:243` | the last two are accepted and deferred |
| live-asset dependency | CLAUDE.md:229-231 | holds (#21) |
| NK's per-AOI count after the publish | promised in task_plan.md:74, absent from CLAUDE.md | finding 2 |
| planning history (findings.md:32, :43, :64; task_plan.md:7, :25) | — | planning record of earlier states, not raised |

## Findings

- **[severity: claim, low] CLAUDE.md:215: "`FORCE_REFRESH` … re-queries every AOI."**
  - What it gets wrong: it states the default run's scope as every run's. `01_fetch.R:61` re-queries only the ids the run names. Line 366 of the same file says "every AOI the run names", so the two copies of one fact disagree.
  - The sentence also leaves out the reason that settles it. `aoi_source_check()` runs before the loop under `FORCE_REFRESH` too (`01_fetch.R:46-48`), so with a changed source `FORCE_REFRESH` is refused outright and could never be the remedy.
  - The same overbroad phrase is in the test label at `tests/test_aoi.R:1089`. That is `tests/`, outside `pipeline_sha`'s paths (`scripts/`, `data-raw/`), so it could be fixed now.
  - Suggested text: "it would be refused here anyway (the check runs under it), it edits a tracked script, and it re-queries every AOI the run names."
  - Round 5 (#17) saw this and did not raise it, because the instruction holds. It is raised here because it is exactly the named mechanism: the default run's scope stated as every run's, with the fact's other copy changed and this one left.
  - Rule: agent-operations §3, "Treat `every`, `each`, `all N` … as words to check"; code-check.md "One fact derived twice" (one fact, two copies that disagree).

- **[severity: claim, low] planning/active/task_plan.md:74 ticks a CLAUDE.md note that was never written, and CLAUDE.md:18's per-AOI counts go stale on the first 01 run after the publish.**
  - The box is ticked `[x]` for "…and that after MORR is published the next 01 grows `neexdzii_kwa`'s published-union selection". No such sentence is in CLAUDE.md, NEWS.md or scripts/README.md (grep for "grow" and "published union": no hit).
  - The effect is real. 776 of the 10,898 new frames are rows in `data/select/neexdzii_kwa.csv`, all `footprint_misses_aoi`. Once they are published, `01_fetch.R:236-238` labels them `selection_basis = published`. They have bearings (gate: the 3,083 shared in-window frames agree on `footprint_bearing`) and thumbnails, and they are not withheld, so the next NK run selects them.
    - "Neexdzii Kwa watershed (9,825)" becomes 10,601.
    - "of which 1,654 are also Neexdzii Kwa frames" becomes 2,430.
    - The 20,999 total does not change.
  - No code defect: the union selection is by design.
  - Fix: write the promised sentence (e.g. date the per-AOI counts to this build, or say NK's count will include the MORR frames in its window after the publish), or untick the box.
  - Rule: code-check.md "Written data outlives the fix" ("When a derived value changes, enumerate every artifact quoting it"); "Documentation Staleness".

Outside the repo, not a finding:
- #60's table gives `bc4269` 28 window frames and a 153 total. The ledger has 29 for `bc4269` (15 withheld, 14 `footprint_misses_aoi`), so 154. NEWS cites #60 only for the roll names, which are right.

Both of round 5's rewrites hold as now worded (#21, #33). No bug, security issue or public-repo leak found. Every number in the five documents reconciles against the ledgers, `collection.json` and the rebuild logs.
