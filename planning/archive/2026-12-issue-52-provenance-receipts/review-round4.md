# Code-check round 4 (#52): claims check of e5944d5..ca50e31, outside `planning/`

## Checklist read

- code-check.md: "A guard's scope, escape hatches, and remedies" (full text), "One fact derived twice" (full text); the Mechanisms list from the index
- agent-operations rules carried in CLAUDE.md: "Documents that share an ancestor corroborate nothing" (quantifier words checked over the whole set), "Public-repo text describes the package" (feature-workflow)

index and diff read from file

## Method

Counted from the artifacts, not from findings.md: ledgers `data/select/*.csv`, windows `data/window/*.parquet` against `data/logs/rebuild52/window_before/`, manifest against `manifest_before.csv`, every item JSON in `data/stac/` against `stac_before/`, receipts, the scratch 05 output in the session scratchpad (`stac05b/`), the run logs, issue titles through `gh`, and the code of `scripts/01_fetch.R`, `scripts/05_stac_register.py`, `scripts/airphoto_receipt.py`. Scripts in the session scratchpad `r4/` (read-only).

## Claims

| claim | source | measured | verdict |
|---|---|---|---|
| CLAUDE.md:18 Neexdzii Kwa 10,601 | `select/neexdzii_kwa.csv` | 10,601 selected (9,655 footprint, 946 published) | supported |
| CLAUDE.md:18 three SE AOIs 276 | `select/se_*.csv` | union 276 (173+171+102, no overlap) | supported |
| CLAUDE.md:18 Morice 12,552, of which 2,430 also Neexdzii Kwa | ledgers | 12,552; intersection 2,430; NK∩SE 0, MORR∩SE 0 | supported |
| CLAUDE.md:18 total 20,999 | ledgers, items | union 20,999; 20,999 item JSONs | supported |
| CLAUDE.md:18 01 selects for `neexdzii_kwa` every published frame in its window | ledger vs item ids / `catalogue/published.parquet` | 10,601 published ids in window, all `selected` (same for every AOI); snapshot = item ids | supported |
| CLAUDE.md:18 776 MORR frames that miss NK "are in its selection with basis `published`" | `01_fetch.R:239` (basis `published` = footprint misses), ledgers | 791 MORR frames are in NK's selection with basis `published`; 776 is the number that joined (946−170 = 776; 4,784→4,008 misses) | **contradicted as a state count** (finding 2) |
| CLAUDE.md:18 9,825 → 10,601; overlap 1,654 → 2,430 | old report (9,825), ledgers | 10,601, 2,430; deltas both 776 | supported |
| CLAUDE.md:18 since the 01 re-run under #52 (2026-12-17) | `01a_start/01b_end`, #52 title | 01 ran 2026-12-17; #52 is the receipt issue | supported |
| CLAUDE.md:24 #52 built locally 2026-12-17, not yet published | `05_end.txt` (2026-12-17T23:07Z), no 04 log | supported | supported |
| CLAUDE.md:376 crate has no raster fingerprint (crate#96); adopting it here is #69 | `gh` titles | crate#96 "A raster fingerprint, so a re-encoded raster with the same pixels can compare equivalent"; #69 "Fingerprint each COG in its receipt, once crate has a raster fingerprint" | supported |
| CLAUDE.md:376-377 "A receipt's inputs carry no link to the input itself (`rel: via`) yet" | `data/stac/receipts/*.json`, items | every receipt carries `context.inputs.thumbnail.href`; items carry only a `collection` link, no `via` | half right: no item `via` link, but the receipt's input does carry its href (finding 1) |
| CLAUDE.md:377-378 arrives with stacs's mapping v1.2.0 (stacs#22) | stacs#22 title and body | "Receipts: mapping v1.2.0, input links (rel via) …"; `stac_fields` to return `links` | supported |
| CLAUDE.md:378 "with no change here beyond the pin" | `airphoto_receipt.py:282-305` `apply_stac_fields` | merges only `stac_extensions`, `properties`, `assets`; a `links` key from `stac_fields` is dropped | **contradicted** (finding 1) |
| NEWS.md:44 01 to 05 over every AOI | `01a_*`, `01b_*`, `02/03/05` logs | 01 over all 5 AOIs; 02 all 5; 03 and 05 all 20,999 (04, the sync, not run: by pipeline order it follows 05) | supported |
| NEWS.md:44 moved no footprint digest | windows vs `window_before/` | same rows (15,732/1,019/1,046/1,197/18,559), 0 digests moved, no column but `pipeline_sha` moved | supported |
| NEWS.md:45 wrote no GeoTIFF | `02_georef.log`, manifest, mtimes | all reused; morr's "2 to write" are the two `bcd13305` that fail; manifest byte-identical; 0 GeoTIFFs newer than `02_stamp` | supported |
| NEWS.md:45 and no COG | `03_cog.log`, mtimes | "0 COGs written, 20999 unchanged"; 0 COGs newer than `03_stamp` | supported |
| NEWS.md:45-46 20,999 items, each with a receipt and its own `recipe_id` | items, receipts | 20,999 items, 20,999 receipts (same ids), every item has a `receipt` asset, 20,999 distinct `recipe_id`, none missing | supported |
| NEWS.md:46 No item changed beyond the receipt fields | items vs `stac_before/` | 0 items differ outside receipt extension, `receipt:recipe_id`, `receipt` asset **and** `processing:datetime`, whose string changed on all 20,999 (same instant, `+00:00`→`Z`) | **contradicted unless `processing:datetime` counts as a receipt field** (finding 3) |
| NEWS.md:46-47 every item passes `stac_validate.py` and `stacs audit` with receipts required | `validate.log`, `audit.log`, `checks_end.txt` | "20999 of 20999 items pass"; "checked 20999 … receipts required … OK"; exits 0 | supported |
| NEWS.md:47-48 a second run wrote every receipt and item byte for byte the same | scratch `stac05b/` vs `data/stac/` | 21,000 item+collection JSONs and 20,999 receipts, 0 differ | supported |
| data/reports/neexdzii_kwa.md: 10,601 (9,655 / 946), era tables, misses 4,008, no_thumbnail 249, window 14,858, years 1968–2019 | ledger | all match exactly | supported |
| neexdzii report rotation/placement/height tables | ledger, selected rows | 1,099/4,495/301/2,644/2,062; 252/10,233/116; 626/2/193/9,780 | supported |
| neexdzii report footprint_terrain table (unchanged) | ledger, all rows | 13,816/826/216 over 14,858 rows | supported |
| morr_ff04, se_a/b/c reports: only the date moved | ledgers | summaries and reason tables match the current ledgers (e.g. morr 12,552 = 11,450 + 1,102) | supported |
| Copies elsewhere (README.md, scripts/README.md, NEWS v1.2.0's 1,654) | grep | README states only 20,999; NEWS v1.2.0's 1,654 is the v1.2.0 historical count; no other copy of 9,825/1,654/"not yet built" | supported |
| Public-repo rule | diff's added lines | no host, machine, tunnel, port, env file or private repo in the added tracked text | supported |

## Findings

- **[severity: bug]** CLAUDE.md:376-378 — "with no change here beyond the pin" is contradicted by the code. `apply_stac_fields()` (`scripts/airphoto_receipt.py:282-305`) copies only `fields["stac_extensions"]`, `fields["properties"]` and `fields["assets"]` onto the item, so when stacs's mapping v1.2.0 makes `stac_fields()` return `links` (stacs#22's "`receipt.stac_fields` returns `links`"), this repo drops them unless `apply_stac_fields()` learns to add them (and `stac_validate.py`'s `item_verdict` check then has to agree). The same sentence also says "A receipt's inputs carry no link to the input itself": every receipt already carries `context.inputs.thumbnail.href` (`airphoto_receipt.py:277`; e.g. `receipts/1006039.json`). What is missing is the item's `via` link, not anything in the receipt. Either name the `apply_stac_fields()` change as the work owed, or drop "with no change here beyond the pin".
  - **Rule:** code-check.md, "A guard's scope, escape hatches, and remedies" (a remedy stated as needing nothing, never checked against the code that would carry it)
  - **Inside a previous fix?** no

- **[severity: fragile]** CLAUDE.md:18 — the rewrite turned the old delta ("776 MORR frames … join its selection") into a state count ("… are in its selection with basis `published`"). Measured: 791 MORR frames are in `neexdzii_kwa`'s selection with basis `published` (946 published-basis rows, 791 of them also selected for `morr_ff04`). 776 is the number that joined in the 2026-12-17 re-run, and the parenthetical deltas (9,825 → 10,601; 1,654 → 2,430) still match. As written, the count is 15 short of what the ledger holds. "776 … joined its selection" is accurate.
  - **Rule:** code-check.md, Mechanisms, "One fact derived twice" (a delta reported as a state)
  - **Inside a previous fix?** no

- **[severity: fragile]** NEWS.md:46 — "No item changed beyond the receipt fields." Every one of the 20,999 items also changed its `processing:datetime` string (`+00:00` → `Z`, same instant; the census found nothing else outside the receipt extension, `receipt:recipe_id` and the `receipt` asset). The bullet above it in the same entry names the receipt additions and the `processing:datetime` spelling as two separate changes, so a reader of the entry takes "the receipt fields" to exclude it. The sentence holds only if `processing:datetime`, mirrored from the receipt's `context.time`, counts as a receipt field. "No item changed beyond the receipt fields and the `processing:datetime` spelling" matches the census.
  - **Rule:** code-check.md, "A guard's scope, escape hatches, and remedies" (a "no" claim checked over the whole population)
  - **Inside a previous fix?** no
