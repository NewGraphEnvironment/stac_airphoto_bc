# Code-check enumeration, #62 (after round 3), 2026-12-05

Round 3 named the mechanism: a guard predicate run only over members that already looked well-formed. It enumerated every guard, filter and comparison in the new code (aoi_source_inspect, aoi_source_hashes, aoi_fetch_drop_broken, aoi_georef_manifest_add_sha256, aoi_catalogue_ref_types, aoi_catalogue_bind, aoi_catalogue_check_types, aoi_georef_jobs, aoi_georef_manifest_read, georef_manifest-migrate.R main()). It mutation-tested each in a worktree, and found none above its source of truth (review-round3.md). Its one finding was a prose pointer, so the remaining candidate set is every prose claim the branch wrote. The set comes from `git diff 065ef16...HEAD -U0 -- CLAUDE.md NEWS.md scripts/README.md README.Rmd`, added lines. That is 25 claims:

| # | Claim | Evidence | Verdict |
|---|-------|----------|---------|
| 1 | Current State: 06 re-run 2026-12-05, snapshot holds all 20,999 ids | `published.parquet` 20,999 rows | holds |
| 2 | rewrite check ~11 min for 10,100 frames (2026-10) | line added in `83f165c`, 2026-10-07 | holds |
| 3 | reuse check: MORR's window adds ~20-30 min | #54's full sizing measured 26.5 min | holds |
| 4 | rotation rule `bc` + 6-9 + three or more digits | `aoi.R` regex `^(bc[6-9][0-9]{3,}...` | holds |
| 5-8 | 3,991 / 3,991 / 3,518 / 16,517 over 20,999 items, diagonal | item JSONs and parquet (rounds 1, 3) | holds |
| 9 | FORCE_REFRESH then needs a clean-tree 01 before 03 | 03 refuses windows with another `pipeline_sha` (`run_constants`) | holds |
| 10 | reuse key includes `source_md5` | `aoi_georef_manifest_unvouch()` | holds |
| 11 | sha256 from the same read as the md5 | `aoi_source_inspect()` single `readBin` | holds |
| 12 | sha256 keys nothing; no item field or COG tag | 05 `--out` rewrote all 21,000 JSON byte-identical; 03 tags unchanged | holds |
| 13 | floodplain hash: the resolved AOI's `source_sha256`, recorded as `sha256` | `morr_ff04.source.json` keys; `aoi.R` | holds after round 3's fix |
| 14 | 02 refuses a pre-#62 manifest; migrate fills only where md5 matches | strict reader; `aoi_georef_manifest_add_sha256()` + round 2 fix | holds |
| 15 | 01 deletes a broken file, failed transfers included, ledgers fetch_failed | `aoi_fetch_drop_broken()` + round 1 fix; `01_fetch.R` ledger | holds |
| 16 | `no_thumbnail_url` counts 249/503/9/7/3, frames reaching the AOI | ledgers; outcome assigned after `selection_basis` | holds |
| 17 | 3,991 items point at 14 distinct files | item JSON hrefs | holds |
| 18 | quarter or half turn; `bc5688` 180 | `rotation_roll.csv` | holds |
| 19 | NEWS: nothing published changes | 05 compare; no COG tag code changed | holds |
| 20 | NEWS: 06 binds by value-bearing batches, refuses moved types | `aoi_catalogue_bind()`, `aoi_catalogue_check_types()` | holds |
| 21 | NEWS: 20,999 of 20,999 filled | migration run | holds |
| 22 | NEWS: broken thumbnail deleted by 01, next 01 refetches | `fly_fetch(overwrite = FALSE)` on an absent file | holds |
| 23 | NEWS / scripts/README: remedies, 00_review_samples, migrate steps | diff | holds |
| 24 | README.Rmd: the count removed | diff | holds |
| 25 | scripts/README 02 row: source JPG md5 | unvouch | holds |

None sits above its source. The loop ends on this enumeration.
