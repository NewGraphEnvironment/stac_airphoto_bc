# Code-check round 5 (#52): claims check of e5944d5..e9e58df, outside `planning/`

## Checklist read

- code-check.md: "A guard's scope, escape hatches, and remedies" and "One fact derived twice" by heading, the Mechanisms list from the index
- Rules carried in CLAUDE.md: "Documents that share an ancestor corroborate nothing" (every "every", "each", "all", "no", "only" checked over the whole set), "Public-repo text describes the package" (feature-workflow)

index and diff read from file

## Method

Counted from the artifacts, not from `findings.md` or round 4: the ledgers `data/select/*.csv`, windows `data/window/*.parquet` against `data/logs/rebuild52/window_before/`, the georef manifest against `manifest_before.csv`, GeoTIFF and COG mtimes against `02_stamp`/`03_stamp`, all 20,999 item JSONs against `stac_before/`, all 20,999 receipts, the scratch second 05 run (`stac05b/` in the session scratchpad), the run logs and stamps in `data/logs/rebuild52/`, `data/catalogue/published.parquet`, the old report at `e5944d5`, `scripts/01_fetch.R:225-268`, `scripts/airphoto_receipt.py:258-305`, `pyproject.toml`, and `gh` for each cited issue (stacs#22's body read in full, stacs tags listed). The pre-run ledgers are gone, so the "before" side of the 776 was rebuilt independently: each item's `processing:datetime` (COG mtime) separates the 10,898 COGs written 2026-12-05 (the #54 frames) from the 10,101 written before. Scripts: session scratchpad `r5/m1.py`, `m2.py`, `m3.py` (read-only).

## Claims

| # | claim | file:line | source | measured | verdict |
|---|---|---|---|---|---|
| 1 | Neexdzii Kwa watershed 10,601, counted by unique frame | CLAUDE.md:18 | `select/neexdzii_kwa.csv` | 10,601 selected (9,655 footprint, 946 published) | supported |
| 2 | three SE AOIs 276 | CLAUDE.md:18 | `select/se_*.csv` | 173+171+102, union 276, no overlap with NK or MORR | supported |
| 3 | Morice floodplain 12,552 | CLAUDE.md:18 | `select/morr_ff04.csv` | 12,552 selected (2 `georef_failed` separate) | supported |
| 4 | of which 2,430 are also Neexdzii Kwa frames | CLAUDE.md:18 | ledgers | NK ∩ MORR = 2,430 | supported |
| 5 | total 20,999 | CLAUDE.md:18 | ledgers, items | union 20,999 = the 20,999 item ids | supported |
| 6 | 01 selects for `neexdzii_kwa` every published frame in its window | CLAUDE.md:18 | `01_fetch.R:239-266`, ledger, `published.parquet` | 10,601 published ids in NK's ledger, 0 not selected (every AOI the same) | supported |
| 7 | in the 01 re-run under #52 (2026-12-17) | CLAUDE.md:18 | `01b_start/01b_end`, `01b_fetch.log:1` | NK run 2026-12-17T20:28Z-21:49Z, exit 0; #52 is this branch's issue | supported |
| 8 | 776 MORR frames that miss the Neexdzii Kwa joined its selection with basis `published` (fix 2) | CLAUDE.md:18 | ledgers, item `processing:datetime`, old report | NK selection = 9,655 footprint (all pre-#54) + 170 published (pre-#54) + 776 published written 2026-12-05; all 776 are MORR-selected; basis `published` means not in `cand_ids` (footprint misses) | supported |
| 9 | 9,825 → 10,601 | CLAUDE.md:18 | old report at e5944d5, ledger | 9,825 (9,655 + 170) → 10,601 | supported |
| 10 | overlap 1,654 → 2,430, measured from the ledgers | CLAUDE.md:18 | ledgers, item dates | MORR frames written before 2026-12-05: 1,614 + 40 = 1,654, all NK (MORR ∩ SE = 0); now 2,430 | supported |
| 11 | The total does not change | CLAUDE.md:18 | ledgers, items | 20,999 before and after | supported |
| 12 | 06 snapshot holds all 20,999 published ids (unchanged sentence) | CLAUDE.md:18 | `published.parquet` | 20,999 `airp_id`, equal to the item ids | supported |
| 13 | #52 built locally 2026-12-17, not yet published | CLAUDE.md:24 | `05_end.txt` 2026-12-17T23:07Z; no 04 log in `rebuild52/` or any later log dir | supported (bucket not probed, by instruction) | supported |
| 14 | crate has no raster fingerprint yet (crate#96); adopting it here is #69 | CLAUDE.md:376 | `gh` titles | crate#96 "A raster fingerprint, so a re-encoded raster with the same pixels can compare equivalent" (open); #69 "Fingerprint each COG in its receipt, once crate has a raster fingerprint" (open) | supported |
| 15 | An item carries no `via` link to its receipt's inputs yet (fix 1) | CLAUDE.md:376-377 | all 20,999 items | every item's only link is `collection`; 0 `via` | supported |
| 16 | the receipt records the thumbnail's URL in `context.inputs` (fix 1) | CLAUDE.md:377-378 | all 20,999 receipts, `airphoto_receipt.py:277` | every receipt has `context.inputs.thumbnail.href`, https, equal to the ledger's `thumbnail_image_url` for all 20,999 | supported |
| 17 | stacs's mapping v1.2.0 adds it (stacs#22) (fix 1) | CLAUDE.md:378 | stacs#22 body, stacs tags | mapping v1.2.0 does add `rel: via` input links, but it is crate's mapping ("What changed in crate: Receipt mapping v1.2.0 …"); stacs#22 is stacs adopting it, still open, and stacs's newest tag is v0.6.0, the pin in use | **not supported as written** (finding 1) |
| 18 | adopting it means the pin and copying the links `stac_fields()` returns onto the item | CLAUDE.md:378-379 | stacs#22 ("`receipt.stac_fields` returns `links`"), `pyproject.toml:32`, `05_stac_register.py:391-401` | the extension URL already rides `stac_extensions`, which is copied; links are the missing piece | supported |
| 19 | `apply_stac_fields()` copies only extensions, properties and assets | CLAUDE.md:379-380 | `airphoto_receipt.py:282-305` | reads `fields["stac_extensions"]`, `["properties"]`, `["assets"]` only | supported |
| 20 | Built in full before the publish: 01 to 05 over every AOI | NEWS.md:44 | `01a_fetch_morr.log`, `01b_fetch.log:1`, `02_georef.log`, `03_cog.log`, `05_stac.log` | 01 over all 5 AOIs (morr in 01a, four in 01b), 02 all 5, 03 and 05 all 20,999; 04 (the sync) not run, as "before the publish" says | supported |
| 21 | moved no footprint digest | NEWS.md:44 | windows vs `window_before/` | same ids and rows (15,732/1,019/1,046/1,197/18,559); 0 digests moved; only `pipeline_sha` moved | supported |
| 22 | wrote no GeoTIFF | NEWS.md:45 | manifest, mtimes, `02_georef.log` | manifest byte-identical; 0 of 20,999 GeoTIFFs newer than `02_stamp`; MORR's "2 to write" are the two that fail | supported |
| 23 | and no COG | NEWS.md:45 | `03_cog.log`, mtimes | "0 COGs written, 20999 unchanged"; 0 COGs newer than `03_stamp` | supported |
| 24 | 20,999 items, each with a receipt and its own `recipe_id` | NEWS.md:45-46 | items, receipts | 20,999 items, 20,999 receipts, every item has a `receipt` asset, 20,999 distinct `recipe_id`, none missing | supported |
| 25 | No item changed beyond the receipt fields and the spelling of `processing:datetime` (fix 3) | NEWS.md:46 | items vs `stac_before/` | all 20,999 differ in exactly {crate receipt extension, `receipt:recipe_id`, `receipt` asset, `processing:datetime`}; `processing:datetime` the same instant on all 20,999; `collection.json` byte-identical | supported |
| 26 | every item passes `stac_validate.py` and `stacs audit` with receipts required | NEWS.md:46-47 | `validate.log`, `audit.log`, `checks_end.txt` | "20999 of 20999 items pass"; "checked 20999 … receipts required … OK"; both exit 0 | supported |
| 27 | a second run wrote every receipt and item byte for byte the same | NEWS.md:47-48 | `stac05b/` vs `data/stac/` | 21,000 item + collection JSONs and 20,999 receipts, 0 differ | supported |
| 28 | neexdzii_kwa report: window 14,858; 10,601 (9,655 / 946); 1968–2019 | data/reports/neexdzii_kwa.md:7-9 | ledger | match | supported |
| 29 | neexdzii_kwa report: era tables (selected and by reason) | neexdzii_kwa.md:13-25 | ledger | 6,693/1,959/1,949; misses 2,658/652/698; no_thumbnail 249 | supported |
| 30 | neexdzii_kwa report: rotation, placement, height tables | neexdzii_kwa.md:41-62 | ledger, selected rows | 1,099/4,495/301/2,644/2,062; 252/10,233/116; 626/2/193/9,780 | supported |
| 31 | neexdzii_kwa report: rolls at `assumed_by_series` (111 rolls) | neexdzii_kwa.md:62 | ledger | set equal | supported |
| 32 | neexdzii_kwa report: reasons 4,008 / 249 / 10,601 | neexdzii_kwa.md:70-72 | ledger | match | supported |
| 33 | morr_ff04, se_a, se_b, se_c reports: only the date moved, content still current | data/reports/*.md:3 | ledgers | summaries, basis splits, year ranges and assumed-roll lists match the current ledgers | supported |
| 34 | Generated 2026-12-17 (all five) | data/reports/*.md:3 | `01a/01b` stamps | both 01 runs on 2026-12-17 | supported |
| 35 | Copies elsewhere of a changed fact (9,825 / 1,654 / 776 / "not yet built" / "next build" / `via`) | README.md, scripts/README.md, CLAUDE.md, NEWS.md | grep | only NEWS.md:75's 1,654, the v1.2.0 count, historical and correct; README states only 20,999; CLAUDE.md's no-thumbnail counts (249/503/9/7/3) still match the ledgers | supported |
| 36 | Public-repo rule on the added tracked text | diff | read | no host, machine, tunnel, port, env file or private repo (the localhost/port line sits only in the untracked `01b_fetch_try1.log`) | supported |

36 rows.

## Findings

- **[severity: minor]** CLAUDE.md:378 — "stacs's mapping v1.2.0 adds it (stacs#22)". The source the sentence cites says otherwise on two counts. Mapping v1.2.0 is crate's (stacs#22: "What changed in crate: Receipt mapping v1.2.0 … adds"), as the same section says of v1.1.0 ("crate's record … mapping v1.1.0, written and mirrored by stacs"). And stacs has not adopted it: stacs#22 is open, and stacs's newest tag is v0.6.0, the pin already in use, so "adopting it means the pin" has no tag to pin to yet. Read in the present tense, the sentence sends a reader to a stacs release that does not exist. Wording the source supports: "crate's mapping v1.2.0 adds it; stacs takes it up in stacs#22 (open), and adopting it here means a stacs pin carrying it and copying the links …".
  - **Rule:** none
  - **Inside the round 4 fix?** yes (fix 1)

Fixes 2 and 3 match their sources. In fix 2, the 776 now also checks independently: of NK's 946 published-basis frames, 776 have COGs written 2026-12-05 (the #54 frames) and all are MORR-selected; the other 170 match the old report. Fix 3 matches the census of all 20,999 items. Apart from the finding above, fix 1's rewording added no wrong claim: no item carries a `via` link, every receipt records the source URL, and `apply_stac_fields()` copies only the three keys.
