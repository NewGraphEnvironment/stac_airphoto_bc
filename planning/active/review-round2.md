# Code-check round 2, #53 (`git diff 2868c7b...HEAD`, HEAD 70e9e69)

## Checklist read

- `code-check-python.md`: in full.
- `code-check.md`: the prose of all 14 H3s under `## Mechanisms` (tables and evidence skipped). No headings under `## Rules that stand alone`, `## Security` or `## Spreadsheets and PDFs` read; about 25 not read.
- `code-check-r.md`, by heading: "Read-back shape must match write-back shape"; "CSV whitespace: `trim_ws` and `strip.white` do not do what the name suggests"; "`match()` treats NA as a matchable VALUE, so two unknowns join to each other"; "`paste()` with a zero-length argument returns length ONE, not zero"; "`nzchar(NA)` is TRUE — non-empty checks silently pass NA"; "A URL handed to a reader goes through R's 60 s connection timeout". About 130 not read.
- `code-check-spatial.md`: no headings read in full this round (round 1 read the five that touch this diff). About 115 not read.
- `code-check-shell.md`: no headings read. The diff changes no shell code. About 115 not read.

Index, diff and changed files read from file.

## What each token covers, and what it misses (gaps not in round 1's table)

### Token 1: the manifest row, kept verbatim for a reused frame

Since #53, `aoi_georef_manifest_merge()` keeps a reused frame's row as it is. Before, every frame fly reported as a success got `want`'s row, so every field was refreshed on each run. Now only the key fields are known to be current: `rotation`, `footprint_bearing`, `footprint_digest`, `source_md5`, plus the fly and dirty gates.

| Row field a consumer reads | In 02's reuse key? | Who reads it | Gap |
|---|---|---|---|
| `source` (path of the JPG) | No (`source_md5` is) | 03 `vouched()`: `Path(row["source"]).exists()` | A reused row keeps the old path. This is finding 2. |
| `airp_id` | No | 03 `vouched()` compares it with the window | Same shape. It would need two frames with identical digests, so it is not reported. |
| `fly_version`, `fly_sha`, `pipeline_sha` | Gated (pair, dirty rule) | 03 tags, 05 labels | Covered by the round-1 fix. |

### Token 2: the `reuse_checked.csv` pair

How it is computed: a row is written by the **latest passing** run of `georef_reuse-check.R` for that pair. Nothing ever removes it.

| What the gate stands for | Covered? |
|---|---|
| The most recent check of this fly pair passed | **No.** A later failing run leaves the earlier pass in force. This is finding 1. |
| The check covered more than a sample | No. `frames` is recorded but nothing reads it. The plan's `--n=20000` run is meant to be what records the pair, but the pair from the 1,495-frame sample is already on disk. |

## Findings

- **[severity: bug]** `scripts/georef_reuse-check.R:44-54` of the new file (the `pass` block at the end of `main()`), with `scripts/aoi.R` `aoi_georef_reuse_checked()` and `scripts/centroids.py` `load_reuse_checked()`. A run that fails does not withdraw a pair recorded by an earlier passing run.
  - **The mechanics.** `aoi_georef_reuse_checked_add()` is called only when `pass` is TRUE. A failing run returns FALSE and exits 1, but it leaves `data/raw/georef/reuse_checked.csv` as it was. 02 (`fly_ok`) and 03 (`reuse_refused()`) both read every row of that file as standing permission to reuse.
  - **Why it bites now.** The file already holds the pair for this bump (`0eeb977c3893,69b7b4c6afc3,1495,…`), written by the 1,495-frame sample run in Phase 1. Phase 6's open item, "`georef_reuse-check.R --n=20000` on the final code … which records the fly pair", treats the full run as the control. It cannot be one. If the full run finds an unchanged frame that warps differently, the pair stays recorded. 02 then reuses every GeoTIFF written by the old fly, and 03 publishes each one, even though the most thorough check refuted the pair. The exit 1 is the only signal, and it reaches nothing that 02 or 03 reads.
  - **Why it matters.** The gate's claim is "this fly warps an unchanged footprint identically". It should stand for the latest evidence about that pair, not for the best result ever seen. A sample passes more easily than a census, so the record fails toward pass.
  - **One fix.** On a failing run, drop that run's pairs from the file (or write a row marking them failed, which both readers refuse). The Phase 6 run then really decides. A second option: before Phase 6, delete the sample run's row so that only the full run can record it.
  - **Rule:** code-check.md "A guard that fails toward pass" ; code-check.md "Written data outlives the fix"

- **[severity: fragile]** `scripts/aoi.R` `aoi_georef_manifest_merge()` (the `ok_rows` line, `& !want$dest %in% reused`) together with `scripts/03_cog.py:380-382` (`vouched()`'s `source` check). A reused frame's row now keeps its `source` path verbatim, but `source` is not in 02's reuse key (`source_md5` is). 03 refuses a GeoTIFF whose `row["source"]` does not exist.
  - **How to reach it.** The JPG keeps its bytes but its path changes, for example when `data/raw/thumbs` is moved or re-fetched under another layout. 02 still finds the frame unchanged, because the md5 matches. It reuses the frame and keeps the old path. 03 then refuses: "source … is missing or changed since it was georeferenced. Re-run 02_georef.R for their AOI". Re-running 02 reuses the frame again and keeps the same stale path, so the remedy loops. Only deleting the GeoTIFF by hand gets out.
  - **Before #53** the merge replaced the row of every successful frame with `want`'s, which refreshed `source` on every run.
  - **How likely.** The trigger is narrow: 02 always builds `source` from `data/raw/thumbs` relative to the repo root. And it fails safe: nothing is mislabelled. So this is a remedy that does not converge, not a publishing defect.
  - **One fix.** Compare `source` as well in `same`, or refresh the non-provenance fields of a reused row from `want` and keep only `fly_version`, `fly_sha` and `pipeline_sha` from the old row.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies" ; code-check.md "Written data outlives the fix"

Checked and holding, so not findings:
- The round-1 fix, axis by axis. `reuse_refused()` takes "to" as the windows' fly. 02 takes the installed fly, and `aoi_georef_inputs(require_fly = TRUE)` makes the two equal. The dirty rule compares against the windows' pipeline_sha, which `run_constants()` pins to the current code, and 02 compares against its own run's. So the two agree whenever 02 and 03 run at one commit, and 03 refuses when they do not (a row with another dirty label). The remaining reuse axes (rotation, digest, source md5, no row, not selected) were already enforced by `vouched()` and the selection check. Short-circuiting in `vouched(...) or reuse_refused(manifest[str(src)], …)` means the row always exists when it is indexed.
- No test drives `main()`'s call to `reuse_refused()`: every test calls it directly. Reading the code shows the call is wired correctly, so this is a gap in the tests, not a defect.
- 05 as a second caller of `with_provenance()`. A frame 05 labels from a row 03 did not tag from (02 re-run after 03) produces a COG whose tags disagree with the item, and `stac_validate.tags_disagree()` refuses that. A frame 05 labels with an old fly whose COG carries that same fly is labelled truthfully. Dirty labels reaching 05 when 03 is skipped were already possible before this branch, because nothing refuses `-dirty-` at publish.
- `cog_rewrite-check.py` catches `BaseException` around `with_provenance()`, so a missing row cannot kill a Pool worker and hang `pool.map`.
- `load_windows()`'s wider agreement check passes on the current windows (16,414 stems loaded, read-only probe). The snapshot's `airp_id` is integer, so `as.character()` in `aoi_published_check()` cannot write `2e+05`.
- `uv run pytest tests/ -q`: 141 passed. `Rscript tests/test_aoi.R`: all assertions passed.
