# Code-check round 5 (#54): the mechanism behind round 4, and the claims it implies

## Checklist read

- `code-check-python.md`: read in full. No Python changed on the branch; nothing applies.
- `code-check.md`: read the opening prose of every H3 under `## Mechanisms`. Read in full "One fact derived twice", "A guard's scope, escape hatches, and remedies" (the remedy in an error message is code the caller runs), "Verification that reads its own output", "A proxy is not the property" and "Documentation Staleness". Read the rest of `## Rules that stand alone` and Security by index line.
- `code-check-spatial.md`: read in full "The BC WFS caps an un-paged `GetFeature` at 10,000 features and still answers HTTP 200" and "bcdata: `filter()` translates the calls inside it…". Read by index line the sf, terra-crop and GeoPackage headings the diff touches. 01 pages through bcdata (26,200 rows came back for MORR's box) and refuses a duplicate `airp_id`. The query shape is built before `filter()`.
- `code-check-r.md`: read by index line the headings for `curl` status and `timeout_ms`, `on.exit()`, `case_when` ordering, `jsonlite`, `file.rename()` and `Rscript` reading a script in flight. The diff follows each.
- `code-check-shell.md`: read by index line. There is no shell in the diff; `pipeline_sha.sh` was read to settle the `FORCE_REFRESH` claims.
- Probes, all read-only: `data/select/*.csv` (csv module), `data/catalogue/published.parquet` and `data/_pre54/published.parquet` (pyarrow), `data/stac/collection.json`, `data/centroids/morr_ff04.source.json`, `data/aoi/morr_ff04.gpkg` (vertex count and area, through sf), `data/logs/rebuild54/{selection,gate,01_fetch,02_georef,03_cog,05_register,stac_validate,render}.log`, `data-raw/rotation_roll.csv`, `planning/active/findings.md`, `gh issue view 60`. `Rscript tests/test_aoi.R`: rc 0, 223 PASS, "All assertions passed."
- The diff file leaves out `index.html`, which the branch changes too (the Pages render of README). Its text changes match README.Rmd's.
- Index, diff and changed files read from file.

## Mechanism and enumeration

**The mechanism.** Each wrong claim in round 4 took its number or its set from the artifact nearest to hand and stated it about a different population:

- the number from 01's selection log (12,554) was stated as the collection's;
- the set from the one AOI being built (MORR's bc4xxx rolls) was stated as "every other series";
- the scope from the default run was stated as "every 01 run";
- the vocabulary in the sentence being edited was left as the whole list.

The second half of the mechanism: a fact changed in one place keeps its old form in its copies (the reason list, `--n=20000`, the `FORCE_REFRESH` advice). Neither half is caught by reading a sentence alone, only by re-deriving it from the code or from the artifact the sentence is about.

So the candidate set is built in three parts:

1. every sentence the branch wrote or changed in CLAUDE.md, NEWS.md, README.Rmd (and its renders README.md and index.html), scripts/README.md and data/reports/morr_ff04.md;
2. for each number in them, the population it counts: selected by 01, `selected` in the ledger, in the collection, or new to it;
3. every copy elsewhere of a fact the branch changed: the collection size, the region list, the registry types, the reason vocabulary, the series rule, the `FORCE_REFRESH` re-query advice, `--n`, and the live-asset dependency.

Population key used below:
- **S01**: selected by 01, 12,554 (selection.log);
- **SL**: ledger `selected`, 12,552;
- **C**: in the local collection, 20,999 item links;
- **N**: new to the collection, 10,898;
- **P**: already published, 10,101.

### CLAUDE.md

| # | Sentence (line) | Population | Verdict | Evidence |
|---|---|---|---|---|
| 1 | L17 "01 selects 12,554 frames" | S01 | holds | selection.log `selected 12554`; 02 log `12552/12554 thumbnails georeferenced` |
| 2 | L17 "two of which fly cannot warp (`georef_failed`)" | S01 − SL | holds | ledger: `2073143`, `2073144`, `bcd13305`, 2013, basis `inferred_format` |
| 3 | L17 "so 12,552 reach the collection" | SL ∩ C | holds | all 12,552 ledger-selected ids are item links in `data/stac/collection.json`; neither failed id is |
| 4 | L17 "10,898 of them new" | N | holds | SL minus the NK and SE selected sets = 10,898; 03 log `10898 COGs written` |
| 5 | L17 "20,999 items once published as v1.2.0" | C | holds (the version is a forecast; NEWS stays `Unreleased`) | 20,999 links; union of the five ledgers' `selected` = the link set exactly |
| 6 | L17 "Built locally; the sync, registration and tag follow the merge" | — | holds | process statement |
| 7 | L17 "Its 81 1964 `bc4xxx` frames are withheld … until their rolls are measured (#60)" | ledger | holds | 81 `no_rotation_rule`, all 1964, on bc4261/62/69/77; #60 is open, "Measure the scanning rotation of the 1964 bc4xxx film rolls" |
| 8 | L18 "Three regions, counted by unique frame: … (9,825), … (276), … (12,552, of which 1,654 are also Neexdzii Kwa frames): 20,999" | SL per AOI | holds | NK 9,825; se_a∪b∪c 276 (0 shared with NK); morr∩NK 1,654; morr∩SE 0; 9,825 + 276 + 12,552 − 1,654 = 20,999 = C |
| 9 | L118 `--n=30000`, "--n above the selection (~21,000 since #54)" | unique selected | holds | union selected 20,999 < 30,000 |
| 10 | L197 "`morr_ff04` (floodplain, #54)" | — | holds | `aoi_registry()` |
| 11 | L200-203 floodplain definition, "(473.4 km²)", "read from the asset on every run … must match the item's `file:checksum`" | — | holds | `aoi_floodplain_read()` → `aoi_multihash_check()`; local copy measures 473.368 km² |
| 12 | L205 "115,132-vertex outline" | — | holds | `nrow(st_coordinates())` of `data/aoi/morr_ff04.gpkg` = 115,132 |
| 13 | L205-208 the bbox + 8 km query, the 30 m simplify keep, "Candidacy still intersects … the full outline", "The DEM is cropped around the bounding box" | — | holds | `aoi_fetch_query_shape()`, `aoi_window_keep()`, `01_fetch.R:216`, `aoi_dem()`; 01 log "Cached 17691 … (of 26200 in the query's bounding box)" |
| 14 | L210-212 the record holds "item, asset, layer, `in_wsg`, sha256, href and both distances" | — | holds | `aoi_source_record()`; `morr_ff04.source.json` also carries `queried_utc`, which is not compared and not in the list |
| 15 | L212-213 "01 resolves every AOI before the first fetch and refuses a cache whose record is missing or differs in any field" | — | holds | `01_fetch.R:47-48`; `aoi_source_check()` compares every field of `aoi_source_record()` |
| 16 | L213-214 remedy: "the four caches it names" | — | holds | `aoi_source_caches()` |
| 17 | L214-215 "`FORCE_REFRESH` is not a remedy here: it edits a tracked script, which dirties `pipeline_sha`, and it re-queries every AOI" | — | holds; the decisive reason is left out | the check runs under `FORCE_REFRESH` as well (`01_fetch.R:46-48`), so it would refuse anyway. "every AOI" means every AOI the run names (L366 says that) |
| 18 | L216 "The report names the source in a 'Floodplain:' line" | — | holds | `aoi_source_line()`; report L10 |
| 19 | L217-219 Provenance: "would make `load_windows()` refuse, and 05 keeps the first window row it reads" | — | holds, conditionally | `03_cog.py:325-330` refuses on tagged fields only; `05_stac_register.py:151` uses `setdefault` |
| 20 | L229-231 "Every 01 run that includes `morr_ff04` (a run naming no AOI does), and `00_review_samples.R`, read the live … item and its asset; if either is down, 01 stops before the first fetch" | runs | **wrong in scope for 00** (finding 2) | `00_review_samples.R:28,39`: it resolves only the ids it is given (`aoi_ids()`), so `00_review_samples.R se_a` reads nothing remote. No other script resolves an AOI: 02 and the georef checks take the cached DEM through `aoi_dem(build = FALSE)`, and `test_pipeline.R` takes `aoi_ids()[1]` |
| 21 | L335 series rule: "`bc[6-9]xxx`, `bcb` and `bcc` → 90; any other roll (`bc4xxx`, a later `bc5xxx`, an unseen series) has none, and a frame on it is withheld … unless already published" | — | holds, loosely | regex `^(bc[6-9][0-9]{3,}\|bcb[0-9]+\|bcc[0-9]+)$`, so `xxx` means three or more digits here (bc78030 matches) and exactly three in `bc5xxx`. A bc5xxx roll with no year also has none, covered by "any other roll". Not raised |
| 22 | L366 "To re-query one AOI, delete its centroid and neighbour caches. `FORCE_REFRESH = TRUE` re-queries every AOI the run names and dirties the tree, so pass it only with explicit ids" | — | holds; incomplete | `01_fetch.R:61,113-116`: a neighbour cache older than the centroid cache is refetched anyway. The dirty `pipeline_sha` lands on the named AOIs' windows only, and `03_cog.py:run_constants()` refuses windows that disagree on it. So an explicit-ids run must be followed by a 01 re-run of those ids on the clean tree before 03. Not raised: the sentence warns "dirties the tree" |
| 23 | L367 "`data/centroids/<aoi>.source.json` — a floodplain AOI's source record" | — | holds | `aoi_path("source", id)` |

### NEWS.md

| # | Sentence (line) | Population | Verdict | Evidence |
|---|---|---|---|---|
| 24 | L5 "10,898 new photos" | N | holds | as #4 |
| 25 | L7-9 "adds the historical air photos whose footprints reach … (473.4 km²)" | N | holds | all 10,898 new are `selection_basis = footprint`; the 1,102 `published`-basis frames add nothing |
| 26 | L9 "12,554 frames are selected there" | S01 | holds | selection.log. The report says "Frames selected: 12552" (SL); L10-12 reconcile the two |
| 27 | L9-10 "1,654 of them are already published as Neexdzii Kwa frames and are reused byte for byte" | S01 ∩ P | holds | 1,654 in both published snapshots, all in NK's selected set; 02 log "1654 reused"; 03 "10101 unchanged" |
| 28 | L10-12 "Of the 10,900 others, two (2013 digital, roll `bcd13305`) are not published, because fly sized them from an inferred format and could not warp them" | S01 − P | holds | ledger basis `inferred_format`; 02 log `1314 of 1316`. That fly failed *because of* the inferred format is inference, not logged |
| 29 | L12-13 "So 10,898 are new, and the collection goes from 10,101 items to 20,999" | N, P, C | holds | 05 log "10101 published + 20999 local -> 20999 written" |
| 30 | L15-16 "81 frames from 1964, on four `bc4xxx` rolls, reach the floodplain and are withheld" | ledger | holds | 81, all `selection_basis = footprint`, 4 rolls, 1964 |
| 31 | L16-17 "No roll of that series has been measured and there is no series rule" | — | holds | 0 `bc4` rows in `rotation_roll.csv`; regexes in `aoi_rotation_default()` |
| 32 | L17-18 "a guess, if wrong, would turn them a quarter turn" | — | holds, loosely | the table holds one 180 (`bc5xxx` 1975-76), so a wrong guess could be a half turn. This is the codebase's standing phrase; not raised |
| 33 | L18 "They are listed in `data/reports/morr_ff04.md`" | — | **wrong** (finding 1) | the report counts them (81, in two tables) and names no frame and no roll. `bc4` occurs nowhere in it except the generic reason text |
| 34 | L18 "and wait on #60" | — | holds | #60 open; its body names bc4261, bc4262, bc4269, bc4277 (and bc4260) |
| 35 | L18-19 "A film frame already published is never withheld; one with no rotation still stops `01_fetch.R`" | — | holds | `aoi_rotation_withheld()` excludes `published_ids`; `norot` stop |
| 36 | L21-22 "Every published frame is unchanged. All 10,101 GeoTIFFs and COGs were reused, and their item JSON matches what is published" | P | holds | findings L117 (0 published GeoTIFFs newer than the stamp), L122 (sha256 against `_pre54`), L124 (all 10,101 item JSONs byte-identical to the bucket); 03 log |
| 37 | L24-30 the type paragraph: one row read every run, checksum refusal, 115,132 vertices, bbox + 8 km, cut back at 30 m, record names "file, layer, row and distances", "01 checks it for every AOI before fetching any, and refuses a cache or DEM built for another" | — | holds | as #11-#16; the check runs for every AOI and is a no-op for non-floodplains |

### README.Rmd, README.md, index.html

| # | Sentence | Population | Verdict | Evidence |
|---|---|---|---|---|
| 38 | badge `photos-20999` | C | holds post-publish (accepted) | collection.json |
| 39 | "Neexdzii Kwa …, the upper Wedzin Kwa (Morice River) floodplain and three small southeast BC areas, 20,999 photos spanning 1967–2019" | C | holds post-publish | temporal extent 1967-07-11 to 2019-09-18; MORR's earliest selected frame is 1968 |
| 40 | "Swap the id for any other registered area — se_a, se_b, se_c, morr_ff04" | — | holds | registry |
| 41 | Roadmap "(20,999 photos, 1967–2019) … a floodplain is read from its stac-floodplains-bc item" | C | holds post-publish | as #38-39 |
| 42 | Roadmap "A film roll with no measured rotation and no series default is not published until it is measured" | — | holds | `aoi_rotation_withheld()`; no already-published frame lacks a rotation (01 would stop) |
| 43 | index.html: the same three sentences, re-rendered | — | holds | `git diff main...HEAD -- index.html` text matches README.md |

### scripts/README.md

| # | Sentence (line) | Verdict | Evidence |
|---|---|---|---|
| 44 | L40-43 three entry types, a floodplain "read from the asset on every run and checked against its `file:checksum`" | holds | `aoi_resolve()` switch |
| 45 | L49 table row `morr_ff04` | holds | registry |
| 46 | L54-56 "To add an area of an existing type, add an entry … A new floodplain whose outline is large is handled by its type: … bounding box … never buffered" | holds | the type branch is unconditional, so it holds for large outlines and small ones alike |
| 47 | L145 re-query: delete centroid and neighbour caches; `FORCE_REFRESH` "re-queries every AOI the run names and dirties the tree" | holds | as #22 |
| 48 | L179-182 the reason list with `no_rotation_rule`, and its definition "unless it is already published" | holds | `aoi_reasons()` has eight values, all listed; `aoi_rotation_withheld()` |

### data/reports/morr_ff04.md (and the reason paragraph in all five reports)

| # | Sentence | Population | Verdict | Evidence |
|---|---|---|---|---|
| 49 | "Frames in the 8 km fetch window: 17691" | window | holds (30 m tolerance accepted) | 17,691 ledger rows; 01 log |
| 50 | "Frames selected: 12552 (11450 by footprint, 1102 because already published)" | SL | holds | basis counts among `selected` |
| 51 | "Year range obtained: 1968–2019" | SL | holds | |
| 52 | Floodplain line (layer, in_wsg, href, item, sha256, query time) | — | holds | rendered from `morr_ff04.source.json`. "Generated 2026-12-04" is the local date; the query time is UTC (2026-12-05T02:58:52Z) |
| 53 | era, reason, terrain, rotation, placement and height tables | — | holds | every reason count matches the ledger; each table sums to 17,691 or 12,552 |
| 54 | Roll lists: assumed, disputed, 1975-76 bc5xxx | — | holds | generated from SL |
| 55 | `no_rotation_rule` paragraph, "such as the 1963–64 `bc4xxx` rolls … a guess is a quarter turn" (all five reports, `aoi.R:1881-1884`) | — | holds as an example of the rule | MORR's window holds 1963 bc4xxx frames (198 miss the AOI, 183 have no URL) and 1964 ones; quarter turn as #32 |

### Copies elsewhere of facts the branch changed

| Fact | Copy | Verdict |
|---|---|---|
| collection size 10,100/10,101 | CLAUDE.md:15 (accepted), :89, :350; scripts/README.md:282; `cog_rewrite-check.py:33,36` | dated measurements or the published state; hold (accepted) |
| "Two regions" / watershed-or-bbox | CLAUDE.md, README, scripts/README.md | none remain |
| reason vocabulary | scripts/README.md:179-180, the report paragraph, `aoi_reasons()` | agree (eight values) |
| series rule | CLAUDE.md:335, `aoi.R:195-204` docstring, README.Rmd:78/174 | agree |
| `--n=20000` | `scripts/georef_reuse-check.R:37` | stale; accepted and deferred |
| live-asset dependency | CLAUDE.md:229-231 | 00 over-scoped (finding 2) |
| `FORCE_REFRESH` as the way to re-query | `03_cog.py:329-330` remedy; `aoi.R:243` remedy, pinned by `tests/test_aoi.R:606`; findings.md:43 (planning, not raised) | stale remedies (finding 3) |

### Round 4's fixes reviewed

- Reason list (scripts/README.md:180-182): holds.
- Series rule (CLAUDE.md:335): holds. The notation is loose (#21), but nothing it says is false.
- 12,554 / 12,552 / 10,898 (CLAUDE.md:17-18, NEWS.md:9-13): every number now names its population, and each reconciles against the ledger, the logs and collection.json (#1-#5, #8, #26-#29).
- Live-asset scope (CLAUDE.md:229-231): fixed for 01, but the fix carries the same over-broad scope one clause over, onto `00_review_samples.R` (finding 2).
- `FORCE_REFRESH` qualifications (CLAUDE.md:366, scripts/README.md:145): hold. Their copies in two error messages were not updated (finding 3).
- `--n=30000` (CLAUDE.md:118): holds.

## Findings

- **[severity: claim]** NEWS.md:18: "They are listed in `data/reports/morr_ff04.md`", said of the 81 withheld 1964 frames, is false.
  - The report gives only the count, 81, in the era table (L26) and the reason table (L74), plus the generic reason paragraph.
  - It names no withheld frame and no roll; `bc4` appears in it only in the reason text's "such as the 1963–64 `bc4xxx` rolls".
  - The ledger that does list them, `data/select/morr_ff04.csv`, is gitignored (`.gitignore:7`, `data/*`), so a reader of the tracked repo cannot follow the pointer to them.
  - #60's body names the rolls.
  - The fix is NEWS-only: say "counted in `data/reports/morr_ff04.md`; the rolls are in #60" (or name the four rolls in NEWS). Making `aoi_report_write()` list the rolls would move `pipeline_sha`.
  - **Rule:** agent-operations §3, "Derive every number in a release note from the artifact it describes" (the pointer was written from the ledger, not from the report it names); code-check.md, "Verification that reads its own output" (none).

- **[severity: claim, low]** CLAUDE.md:229-230: "Every 01 run that includes `morr_ff04` (a run naming no AOI does), and `00_review_samples.R`, read the live `morr_all_ff04` item and its asset".
  - The scope qualifier attaches to 01 only, so the sentence says 00 always reads the live item.
  - `00_review_samples.R:28,39` resolves only the ids it is given (`aoi_ids()`), like 01, so `Rscript scripts/00_review_samples.R se_a` reads nothing remote.
  - This is round 4's finding 5 (an over-broad "every"), carried by its own fix into the next clause.
  - Suggested wording: "Every 01 or `00_review_samples.R` run that includes `morr_ff04` (a run naming no AOI does) reads …".
  - Related, not a claim: 00 resolves the live floodplain but never calls `aoi_source_check()`. After a republish it would sample a cache queried for the old polygon, though 01 would refuse that cache first.
  - **Rule:** agent-operations §3, "Treat `every`, `each`, `all N` … as words to check".

- **[severity: claim, low; deferred like `georef_reuse-check.R:37`]** Two error-message remedies still prescribe `FORCE_REFRESH = TRUE` as the way to re-query, the advice this branch qualified in CLAUDE.md:366 and scripts/README.md:145:
  - `scripts/03_cog.py:329-330`: "re-run 01_fetch.R for both AOIs, with FORCE_REFRESH = TRUE …". Followed literally, it stamps a `-dirty-` `pipeline_sha` on those two AOIs' windows only, so the next `03_cog.py` refuses in `run_constants()` (mixed `pipeline_sha`, and none equal to the code once the flag is reset). The remedy leads straight into a second refusal.
  - `scripts/aoi.R:243`: "re-query the centroid cache with FORCE_REFRESH = TRUE". It is pinned by `tests/test_aoi.R:604-606`, which greps for "FORCE_REFRESH".
  - The remedy that works is the one the docs now give: delete the AOI's centroid and neighbour caches. Both files are in `scripts/`, so fixing them moves `pipeline_sha`. Defer to after the publish with the `georef_reuse-check.R:37` comment, and update the test with them.
  - **Rule:** code-check.md, "A guard's scope, escape hatches, and remedies" (a remedy in the error message is code the caller will run); "Documentation Staleness".

- **[severity: public-repo]** Home-directory absolute paths added to tracked text in this public repo (`gh repo view`: PUBLIC):
  - `planning/active/review-plan.md:185-189`, five lines;
  - `planning/active/review-round1.md:46`, one line.
  - Each is a path under a user's home directory that names the local account. These files are archived and stay public. Replace them with repo-relative paths. Earlier archives (`planning/archive/2026-09-issue-20-…`, `-issue-23-…`, `2026-10-issue-40-…`) carry the same shape; this branch adds new instances.
  - No host, port, private repo name or credential was added: `images.a11s.one` and the `stac-floodplains-bc` S3 href are public endpoints.
  - **Rule:** feature-workflow.md, "Public-repo text describes the package, and points nowhere private"; code-check-shell.md, "Paths" (hardcoded `<home path>`).

No code defect found. Every number the branch wrote names the population it counts, and each reconciles against the ledgers, `collection.json` and the rebuild logs.
