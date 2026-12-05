# Code-check round 4 (#54): claims in the docs and reports

## Checklist read

- `code-check-python.md`: read in full.
- `code-check.md`: read the opening prose of every H3 under `## Mechanisms`. Read in full "A guard's scope, escape hatches, and remedies", "Documentation Staleness" and "An ordered dispatch makes severity ordering load-bearing, and nothing enforces it". Read the rest of `## Rules that stand alone` by index line only. The Security and Spreadsheets sections were not read: nothing in the diff touches them.
- `code-check-spatial.md`: read in full "The BC WFS caps an un-paged `GetFeature` at 10,000 features and still answers HTTP 200". Read by index line: "bcdata: `filter()` translates the calls inside it…", "sf: reproject the polygon to get a lat/lon bbox…", "A GeoPackage is a SQLite database…", "Canonicalize geometry before hashing it…". The other headings were not read: no tool in the diff uses them.
- `code-check-r.md`: read by index line: "A URL handed to a reader goes through R's 60 s connection timeout", "`download.file(quiet = TRUE)` never tells you the HTTP status", "`curl`'s `timeout` handle option drops the fraction of a second", "`on.exit()` at a script's top level never fires", "An ordered dispatch…" (via `case_when`), "`nzchar(NA)` is TRUE". The new code follows each of them: `curl_fetch_disk` status, `timeout_ms`, and `on.exit` inside a function. The rest were not read.
- `code-check-shell.md`: not read. The diff has no shell.
- Index, diff and changed files read from file.

Probes: ledgers `data/select/*.csv`, `data/_pre54/published.parquet`, `data/stac/collection.json`, `data/logs/rebuild54/{01_fetch,02_georef,03_cog,05_register,stac_validate}.log`, `planning/active/findings.md`, `data-raw/rotation_roll.csv`. Read through pyarrow and csv in a scratch script. I also ran `Rscript tests/test_aoi.R`: rc 0, 223 PASS, "All assertions passed." Only planning/ has changed since `fcad261`, so the build's `pipeline_sha=fcad261a0c57` still matches the code, and the post-round-3 docstring edit was in the built commit.

## Claims list

Ledger figures are from `data/select/morr_ff04.csv` (17,691 rows) unless a line says otherwise.

### CLAUDE.md

| # | Claim (line) | Verdict | Evidence |
|---|---|---|---|
| 1 | L17 "12,554 frames selected" | **wrong-ish**, a definition mismatch | The ledger has 12,552 `selected` and 2 `georef_failed`. The report prints "Frames selected: **12552**". 12,554 is 02's input ("georeferencing 12554 thumbnails", 02 log). See finding 4 |
| 2 | L17 "10,900 of them new" | holds | 12,554 − 1,654 published (in `_pre54/published.parquet`) = 10,900. 02 log: "1654 reused, 10900 to write" |
| 3 | L17 "20,999 items once published" | holds | `data/stac/collection.json`: 20,999 item links. 05 log: "20999 written". The union of selected ids across the 5 ledgers is 20,999 |
| 4 | L17 "two new frames fly could not warp are `georef_failed`" | holds | `2073143` and `2073144` on `bcd13305`, 2013, neither in the published set |
| 5 | L17 "Built locally; the sync, registration and tag follow the merge" | holds | process statement |
| 6 | L17 "Its 81 1964 `bc4xxx` frames are withheld … (#60)" | holds | 81 `no_rotation_rule`, all from 1964, on bc4261 28, bc4262 28, bc4269 15 and bc4277 10. #60 is "Measure the scanning rotation of the 1964 bc4xxx film rolls" (open) |
| 7 | L18 "Three regions, counted by unique frame: … (9,825) … (276) … (12,554, of which 1,654 are also Neexdzii Kwa frames)" | 9,825, 276 and 1,654 hold. **12,554 does not reconcile** | Neexdzii has 9,825 selected and se_a∪b∪c has 276 unique. All 1,654 published morr frames are in Neexdzii's selected set. But 9,825 + 276 + 12,554 − 1,654 = 21,001, not 20,999: the other two counts are published frames, and 12,554 includes 2 frames that will not be published. Finding 4 |
| 8 | L118 `--n=30000`, "--n above the selection (~21,000 since #54) re-warps every frame" | holds | `georef_reuse-check.R` samples whole rolls until `sum(frames) >= n`, over ids unique across AOIs (`taken`, L215-241). The unique selected count is 20,999 |
| 9 | L197 "`morr_ff04` (floodplain, #54)" | holds | `aoi_registry()` |
| 10 | "the `in_wsg == TRUE` row of `all_ff04` in `morr_all_ff04` … (473.4 km²)" | holds | registry entry. The area is from findings.md L12 (the item's `floodplain_ff04_km2` 473.37) |
| 11 | "read from the asset on every run, never copied here, and its bytes must match the item's `file:checksum`" | holds | `aoi_floodplain_read()` → `aoi_multihash_check()`. 01 also writes a local gitignored copy to `data/aoi/morr_ff04.gpkg`, but it is never read as the source |
| 12 | "`st_buffer()` on its 115,132-vertex outline does not finish" | holds, as measured | findings.md L55: ran 30 min and took 17 GB without finishing |
| 13 | "01 queries the WFS with the outline's bounding box widened by 8 km (`aoi_fetch_query_shape()`)" | holds | `aoi_fetch_query_shape()`, `aoi_fetch_buffer()` = 8000 |
| 14 | "keeps the rows within 8 km of the outline simplified at 30 m (`aoi_window_keep()`)" | holds | `aoi_window_keep()` with `st_is_within_distance(…, 8000)` and `dTolerance = 30`. 01 log: "Cached 17691 centroids … (of 26200 in the query's bounding box)" |
| 15 | "Candidacy still intersects footprints with the full outline" | holds | `01_fetch.R:216` `st_intersects(fp, st_transform(aoi, …))`, where `aoi` is the full polygon |
| 16 | "The DEM is cropped around the bounding box for the same reason" | holds | `aoi_dem()`: `aoi <- sf::st_as_sfc(sf::st_bbox(aoi))` for a floodplain |
| 17 | "records … item, asset, layer, `in_wsg`, sha256, href and both distances" | holds | `aoi_source_record()` builds those 8 fields; `queried_utc` is added on write |
| 18 | "01 resolves every AOI before the first fetch and refuses a cache whose record is missing or differs in any field" | holds | `01_fetch.R:47-48`; `aoi_source_check()` compares every `names(rec)` |
| 19 | "delete the four caches it names (centroids, record, neighbours, DEM)" | holds | `aoi_source_caches()` |
| 20 | "`FORCE_REFRESH` is not a remedy here: it edits a tracked script, which dirties `pipeline_sha`, and it re-queries every AOI" | holds | `01_fetch.R:27` is a constant in `scripts/`, which `pipeline_sha.sh` covers. The source check also runs under it (L46-48), so a changed source is still refused |
| 21 | "The report names the source in a 'Floodplain:' line" | holds | `aoi_source_line()`; `data/reports/morr_ff04.md` L10 |
| 22 | "a per-AOI value on a frame two AOIs share would make `load_windows()` refuse, and 05 keeps the first window row it reads" | holds, conditionally | `03_cog.py:323-329` refuses a disagreement on tagged fields, so a per-AOI value would be refused if tagged. `05_stac_register.py:151` `meta.setdefault` keeps the first row |
| 23 | L229 "Every 01 run now also reads the live `morr_all_ff04` item and its asset …; if either is down, 01 stops before the first fetch" | **wrong in scope** | only a run whose ids include `morr_ff04`, which the default all-AOI run does (`01_fetch.R:47`). `01_fetch.R se_a` reads nothing. `00_review_samples.R:39` also calls `aoi_resolve()`. Finding 5 |
| 24 | Caching: "To re-query one AOI, delete its centroid and neighbour caches. `FORCE_REFRESH = TRUE` re-queries every AOI the run names and dirties the tree" | holds | `01_fetch.R:61,116` |
| 25 | Caching: "`data/centroids/<aoi>.source.json` — a floodplain AOI's source record" | holds | `aoi_path("source", id)` |

### NEWS.md

| # | Claim (line) | Verdict | Evidence |
|---|---|---|---|
| 26 | "the historical air photos whose footprints reach the MORR group's own ff04 functional floodplain (473.4 km²)" | holds for the new photos | all 10,900 new frames have `selection_basis = footprint`. 1,102 published frames are selected without reaching it |
| 27 | "12,554 frames are selected there" | **wrong-ish**, as claim 1 | the report and ledger say 12,552 selected plus 2 `georef_failed` |
| 28 | "1,654 of them are already published as Neexdzii Kwa frames and are reused byte for byte" | holds | all 1,654 are in Neexdzii's selected set. 02 log: 1654 reused. 03 log: "10101 unchanged"; findings L122: sha256 matched `_pre54/cog_sha256.txt` |
| 29 | "10,900 are new, so the collection goes from 10,101 items to 20,999" | holds | 05 log: "10101 published + 20999 local -> 20999 written" |
| 30 | "Two of the new frames (2013 digital, roll `bcd13305`) are not published, because fly sized them from an inferred format and could not warp them" | holds as two facts | both rows have `footprint_basis = inferred_format` and `width_source = focal_length=92`, and both are `georef_failed`. The 02 log carries no per-frame error, so the causal link is unverified (findings L118 states the same two facts) |
| 31 | "81 frames from 1964, on four `bc4xxx` rolls … withheld as `no_rotation_rule`" | holds | ledger, as claim 6 |
| 32 | "No roll of that series has been measured and there is no series rule" | holds | `rotation_roll.csv` has 0 `bc4` rows. `aoi_rotation_default()` matches only `^bc5…` and `^(bc[6-9]…|bcb…|bcc…)` |
| 33 | "They are listed in `data/reports/morr_ff04.md`" | **partly** | the report counts them (81 in two tables) but lists no frame ids or rolls. Only findings.md and #60 name the rolls. Low; not raised as a finding |
| 34 | "A film frame already published is never withheld; one with no rotation still stops `01_fetch.R`" | holds | `aoi_rotation_withheld()` excludes `published_ids`; `01_fetch.R:276` `norot` stops |
| 35 | "Every published frame is unchanged. All 10,101 GeoTIFFs and COGs were reused, and their item JSON matches what is published" | holds | 02 log: 9,825 + 173 + 171 + 102 reused with 0 to write, plus MORR's 1,654 reused. 03 log: "10101 unchanged". findings L117: 0 published GeoTIFFs newer than the stamp. findings L124: all 10,101 item JSONs byte-identical to the bucket |
| 36 | "refuses bytes that do not match the item's `file:checksum`" | holds | `aoi_multihash_check()`; tests drive both ways |
| 37 | "Its outline has 115,132 vertices, and `st_buffer()` on it does not finish" | holds, as measured | findings L55 |
| 38 | "queried by the outline's bounding box widened by 8 km, and cut back to 8 km of the outline simplified at 30 m" | holds | as claims 13-14 |
| 39 | "A record beside the centroid cache names the file, layer, row and distances … 01 checks it for every AOI before fetching any, and refuses a cache or DEM built for another" | holds | `aoi_source_check()` checks the cache and the DEM (`any(file.exists(c(cache, dem)))`) |

### README.Rmd / README.md

| # | Claim | Verdict | Evidence |
|---|---|---|---|
| 40 | badge `photos-20999` | holds post-publish (accepted tradeoff) | collection.json: 20,999 |
| 41 | "Neexdzii Kwa …, the upper Wedzin Kwa (Morice River) floodplain and three small southeast BC areas, 20,999 photos spanning 1967–2019" | holds post-publish | collection.json temporal extent is 1967-07-11 to 2019-09-18 |
| 42 | "Swap the id for any other registered area — se_a, se_b, se_c, morr_ff04" | holds | `aoi_registry()` |
| 43 | Roadmap: "(20,999 photos, 1967–2019) … a floodplain is read from its stac-floodplains-bc item" | holds | as claims 40 and 11 |

### scripts/README.md

| # | Claim | Verdict | Evidence |
|---|---|---|---|
| 44 | "given as a watershed …, as a WGS84 bbox, or as a floodplain (one row of a layer …, read from the asset on every run and checked against its `file:checksum`)" | holds | `aoi_resolve()` switch |
| 45 | table row "`morr_ff04` \| upper Wedzin Kwa (Morice) ff04 floodplain, the MORR group's own" | holds | registry, `in_wsg = TRUE` |
| 46 | "To add an area of an existing type, add an entry to `aoi_registry()`. Nothing else changes." | holds | |
| 47 | "the WFS is queried by bounding box and cut back to 8 km of the outline, never buffered" | holds | `aoi_fetch_query_shape()`, `aoi_window_keep()` |

### data/reports/morr_ff04.md (new) and the reason paragraph added to all 5 reports

| # | Claim | Verdict | Evidence |
|---|---|---|---|
| 48 | "Frames in the 8 km fetch window: **17691**" | holds | 17,691 ledger rows. 01 log L79 |
| 49 | "Frames selected: **12552** (11450 by footprint, 1102 because already published)" | holds | ledger selected 12,552. Basis: footprint 11,452 minus the 2 `georef_failed` = 11,450; published 1,102 |
| 50 | "Year range obtained: **1968–2019**" | holds | the selected years. The 1964 frames are withheld |
| 51 | Floodplain line: layer, in_wsg, href, item, sha256, query time | holds | rendered from `data/centroids/morr_ff04.source.json` by `aoi_source_line()`. The href and item are public URLs |
| 52 | era and reason tables (all cells) | holds | every row sums to its era total (9,768 + 3,743 + 4,180 = 17,691). Each reason total matches the ledger `Counter` exactly |
| 53 | footprint_terrain 15739/1915/37; rotation, placement and height tables | holds | each sums to 17,691 or to 12,552 selected |
| 54 | "`bc5xxx` rolls flown 1975-76, review each: bc5671, bc5688, bc5710" | holds | the ledger's selected bc5xxx rolls from 1975-76 |
| 55 | "`no_rotation_rule` — a film frame on a roll with no measured rotation and no series default (`aoi_rotation_default()`), such as the 1963–64 `bc4xxx` rolls … withheld until the roll is measured" | holds | `aoi_rotation_withheld()`. 1963 bc4xxx frames exist in morr's window (198 miss and 183 have no URL), so "1963–64" describes the rule's reach correctly |
| 56 | morr "`footprint_misses_aoi` — … the window is buffered by 8 km" | holds within 30 m | accepted tradeoff |

### aoi.R docstring edit after round 3 (`aoi_rotation_default()`)

| # | Claim | Verdict | Evidence |
|---|---|---|---|
| 57 | "Anything else — a `bc5xxx` roll outside those years, a series this table has never seen — is `NA`" | holds | the function body. bc5xxx after 1976 → NA; bc4xxx → NA |
| 58 | "`01_fetch.R` withholds a film frame left `NA` as `no_rotation_rule` (`aoi_rotation_withheld()`, #54), and stops the run if one is already published" | holds | `01_fetch.R:264-265` (after the footprint, bearing and URL arms, so it is withheld only where it would otherwise be selected) and L276-278. `film` uses the same `^Film` test in both places (`01_fetch.R:202`, `aoi_rotation_for()`) |

### Stale copies elsewhere of facts the diff changed (grep for 10,100 / 10,101 / Two regions / watershed or bbox / --n=20000 / reasons list / series rule)

- `Two regions`, `watershed or bbox`: no stale copy remains in CLAUDE.md, README or scripts/README.md.
- `--n=20000`: **stale in `scripts/georef_reuse-check.R:37`** (finding 3).
- The reasons list: **stale in `scripts/README.md:179-180`** (finding 1).
- The series rule: **stale in `CLAUDE.md:334`** (finding 2).
- `10,101` / `10,100`: CLAUDE.md:15 states the live count (holds until the publish, then stale). CLAUDE.md:89 and :349, scripts/README.md:280 and `cog_rewrite-check.py:33` are dated measurements (hold). README.Rmd:84 / README.md:100 "1,775 of 9,976 frames" was already a pre-#53 measurement presented as the collection (finding 6).

## Findings

- **[severity: claim]** scripts/README.md:179-180 — "Reasons: `selected`, `no_footprint`, `footprint_misses_aoi`, `no_bearing`, `no_thumbnail_url`, `fetch_failed`, `georef_failed`." omits `no_rotation_rule`, which this branch added to `aoi_reasons()` (aoi.R) and which carries 81 rows in `data/select/morr_ff04.csv`. The paragraph presents the list as the full ledger vocabulary ("each with exactly one outcome"), so a reader reconciling the morr ledger against it finds 81 rows with an undocumented reason. The diff edited this file but not this copy.
  - **Rule:** code-check.md, "Documentation Staleness"; agent-operations §3 "Documents that share an ancestor corroborate nothing" (each copy of a changed fact)

- **[severity: claim]** CLAUDE.md:334 — the Build properties table says `assumed_by_series` comes from `aoi_rotation_default()` with "… every other series → 90". That is false, and it now contradicts this branch's own NEWS ("there is no series rule" for bc4xxx). The code gives 90 only to `^(bc[6-9][0-9]{3,}|bcb[0-9]+|bcc[0-9]+)$`. bc4xxx, bc5xxx after 1976 and any unseen series get `NA`, and are now withheld as `no_rotation_rule`. The aoi.R docstring table says "every other (`bc7xxx` on, bcb, bcc)", which is correct. This line was not in the diff, but it is a copy of the rule the branch's withholding depends on.
  - **Rule:** code-check.md, "Documentation Staleness"; writing.md "State each claim by the code's definition"

- **[severity: claim]** scripts/georef_reuse-check.R:37 — "Pass --n=20000 or more to compare every selected frame rather than a sample." is now false. The unique selected set is 20,999 (`taken` dedups across AOIs, L215-241), so `--n=20000` samples about 95% of it. CLAUDE.md:118 was updated to `--n=30000` with the reason; this copy was not. Note: this file is under `scripts/`, so fixing the comment before the publish moves `pipeline_sha` off `fcad261`. 03's `run_constants()` would then refuse the built windows until 01 is re-run. Fix it after the publish, or accept a 01 re-run (01 restamps the windows only; 03 tags COGs from the manifest, so no COG changes).
  - **Rule:** code-check.md, "Documentation Staleness"

- **[severity: claim]** CLAUDE.md:17-18 and NEWS.md:9 — "12,554 frames selected" / "12,554 frames are selected there" / "the Morice floodplain (12,554, …)". The AOI's own report (`data/reports/morr_ff04.md` L7: "Frames selected: **12552**") and its ledger (12,552 `selected` + 2 `georef_failed`) say 12,552. CLAUDE.md:18 frames the three numbers as "counted by unique frame", and Neexdzii's 9,825 is a ledger `selected` count of published frames. Yet 9,825 + 276 + 12,554 − 1,654 = 21,001, while the collection is 20,999. Either say "12,554 reached 02, 12,552 selected after two `georef_failed`", or use 12,552, with 10,898 new rather than 10,900. Otherwise a reader checking the docs against the report gets two numbers for one count.
  - **Rule:** code-check.md, "One fact derived twice"; agent-operations §3 (derive every number in a release note from the artifact it describes)

- **[severity: claim]** CLAUDE.md:229 — "Every 01 run now also reads the live `morr_all_ff04` item and its asset …; if either is down, 01 stops before the first fetch." Only a 01 run whose ids include `morr_ff04` resolves it (`01_fetch.R:47`, `lapply(ids, aoi_resolve)`). That includes the default all-AOI run, but `Rscript scripts/01_fetch.R se_a` reads nothing remote. The scope also leaves out `scripts/00_review_samples.R:39`, which calls `aoi_resolve(id)` and so takes the same live dependency. The sentence sets the operator's expectation of when a remote outage blocks work, so it should say "every 01 run that includes `morr_ff04` (the default)".
  - **Rule:** agent-operations §3, "Treat `every` … as words to check"

- **[severity: claim]** Lower-weight stale copies of the collection's size or scope, none touched by the diff:
  - README.Rmd:174 / README.md:202: "elsewhere rotation follows a per-series default". Since #54 a film frame with no series default is withheld instead.
  - README.Rmd:84 / README.md:100: "1,775 of 9,976 frames have one" reads as the collection; it is a 2026-09-07 measurement over 9,976 items, now about half of 20,999.
  - CLAUDE.md:89: "~11 min for 10,100 frames" is a dated measurement; the rewrite check now covers 20,999 frames.
  - CLAUDE.md:380: "249/9,990 photos missing thumbnail URLs" is Neexdzii Kwa's count, unlabelled. MORR adds 503.
  - scripts/README.md:144: "(set `FORCE_REFRESH = TRUE` to re-query)" is the one copy of the advice CLAUDE.md:365 now qualifies (it dirties the tree, and a floodplain's DEM is not rebuilt by it).
  - CLAUDE.md:15: "10,101 georeferenced thumbnail COGs" is correct until the publish. It goes stale with the publish that follows the merge, while README already says 20,999.
  - **Rule:** code-check.md, "Documentation Staleness"

No bug, security or public-repo issue found in the diff. It adds no host name, port, home-directory path, private repo name or credential to tracked text: `images.a11s.one` and the `stac-floodplains-bc` S3 URL are public endpoints already published by the catalogue. The aoi.R docstring edit (claims 57-58) holds.
