## Checklist read

- code-check.md: the prose of all 14 H3s under `## Mechanisms`, with `|` table rows and evidence lines skipped. Also "Documentation Staleness".
- No other checklist file: the fix under review is two prose lines and touches no code.

## Method

- Fix under review: `591f269` (round 4's fix diff): CLAUDE.md:199 and planning/active/task_plan.md:56. `review-round4.md` is a record, not a claim, as in earlier rounds.
- Sources:
  - the base text (`git show a5c174a:CLAUDE.md`, lines 226-228, the floodplain Provenance bullet);
  - `scripts/05_stac_register.py:149-166` (`load_build_meta()`: windows in sorted path order, `in_window` False rows skipped, `setdefault`), `:182-189` (`meta_by_id` from the centroid caches), and every `window` hit in the file (`:98`, `:149-163`, `:291`, `:296`, `:357`, `:428`): `load_build_meta()` is 05's only read of the windows;
  - `scripts/03_cog.py:301-336` (`load_windows()`: refuses a disagreement on `footprint_digest`, `CATALOGUE_TAGS`, `PROVENANCE_TAGS`);
  - `scripts/aoi.R:1000-1030` (`GDAL_CACHEMAX`, `library(sf)`, `aoi_fly_id`), `scripts/03_cog.py:261,277` (`cog_worker`);
  - `research/floodplain_aoi.md` (headings and lines 28-30).
- Copies of the fact by the claim it makes, not only the three tokens: grep of CLAUDE.md, research/, planning/active/ (review files excluded), README.Rmd, scripts/README.md and NEWS.md for "first window row", "load_windows", "load_build_meta", "05 keeps", "05 takes", "item's values", "first window", "sorts first", "window row", "last cache", "per-AOI value". The only other "window row" hits (CLAUDE.md:86, scripts/README.md:70, :291) are about 03 and the rewrite check, unchanged since base.
- Block-marker check on the rewrapped CLAUDE.md:196-200: no line opens with `>`, `#`, a list marker or `1.`.
- Nothing in the repo was edited except this file, and nothing was run that writes.

## Clean

No issues found.

## Enumeration

| # | part | file:line | sentence (abridged) | source checked | verdict |
|---|---|---|---|---|---|
| 1 | a (r4 row 4) | CLAUDE.md:199 | "and 05 keeps the first window row it reads" | base:228 word for word; 05:160-165 (sorted windows, `setdefault`, first `in_window` row per id); `load_build_meta()` is 05's only window read. It no longer claims the item's catalogue fields come from that row | holds |
| 2 | a (r4 row 15) | CLAUDE.md:199 | the 05 half (= row 1) | = row 1 | holds |
| 3 | a (r4 row 36) | task_plan.md:56 | checkbox no longer says `load_windows()` refuses any per-AOI value; it says rounds 3 and 4 narrowed it | = rows 6-8 | holds |
| 4 | b | CLAUDE.md:197-199 | "No per-AOI value goes on an item or COG: on a frame two AOIs share, 03's `load_windows()` refuses a COG tag the windows disagree on, and 05 keeps the first window row it reads." (whole sentence as now read) | 03:326-333; 05:160-165; base:226-228 | holds |
| 5 | b | task_plan.md:56 | "no per-AOI value goes on an item or COG" is one of the rules the move had taken out | base:226-228 kept it in CLAUDE.md; the move put it in research/floodplain_aoi.md:28-30 | holds |
| 6 | b | task_plan.md:56 | "rounds 3 and 4 narrowed it" | r3 fix (`f1f7a45`) wrote "a COG tag", narrowing round 1's "a per-AOI value"; r4 fix (`591f269`) replaced "the item's values" with the base wording | holds |
| 7 | b | task_plan.md:56 | "03's `load_windows()` refuses a COG tag two windows disagree on" | 03:326-333 | holds |
| 8 | b | task_plan.md:56 | "05 keeps the first window row it reads, the base text's own words" | base:228, word for word | holds |
| 9 | b | task_plan.md:56 | "Four rules" | four clauses (per-AOI value; 02 workers; 03 workers; `processing:version`) | holds |
| 10 | b | commit `591f269` subject | "the 05 half of the shared-frame rule back to the base text's words" | = row 8 | holds |
| 11 | c (r4 row 3) | CLAUDE.md:198-199 | 03's `load_windows()` refuses a COG tag the windows disagree on | 03:326-333 | holds |
| 12 | c (r4 row 14) | CLAUDE.md:198-199 | load_windows half (= row 11) | = row 11 | holds |
| 13 | c (r4 row 16) | CLAUDE.md:199-200 | window, record and reasoning: `research/floodplain_aoi.md` | the file's bullets "The window." (:15), "The source record." (:20), "Provenance." (:28) | holds |
| 14 | c (r4 row 45) | CLAUDE.md:199-200 | pointer rewrapped (= row 13) | = row 13 | holds |
| 15 | c (r4 row 37) | task_plan.md:56 | GDAL_CACHEMAX / parent's fly; cog_worker.py; processing:version; bc5xxx take 90 | aoi.R:1008-1023; 03:261,277; r4 rows 17-18 (their lines are unchanged) | holds |
| 16 | d | CLAUDE.md:198-199 | the only hits for "first window row" and "load_windows" above the marker (line 402); no "load_build_meta" | = row 4 | holds |
| 17 | d | research/floodplain_aoi.md:29-30 | "a per-AOI value ... would make `load_windows()` refuse, and 05 keeps the first window row it reads" | base:226-228 word for word | holds |
| 18 | d | task_plan.md:56 | = rows 5-9 | | holds |
| 19 | d | review-plan.md:12 | "`load_windows()` refusing a per-AOI value on a shared frame" | a review record of the Plan agent's finding, unchanged by round 4; it restates base:227-228 and claims no more than base about which row 05 reads | holds |

Count: 19 rows, 0 wrong. All three of round 4's wrong rows now hold. No sentence in CLAUDE.md above the marker, research/ or planning/active/ claims more than the base sentence or the code supports about which window row 05 reads.
