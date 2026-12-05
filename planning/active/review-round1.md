# Code check, round 1 (#62)

Branch `62-06-catalogue-fetch-r-fails-when-a-batch`, `git diff 065ef16...HEAD`, without planning/, README.md and index.html.

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of all 14 H3s under `## Mechanisms` (table rows and evidence blocks skipped); none of the other 25 headings read in full.
- code-check-r.md: "Read-back shape must match write-back shape"; "`download.file(quiet = TRUE)` never tells you the HTTP status — read it from `curl`"; "`match()` treats NA as a matchable VALUE, so two unknowns join to each other"; "`nzchar(NA)` is TRUE — non-empty checks silently pass NA"; "`identical()` on two reader results tests the reader, not the file". 131 of 136 headings not read.
- code-check-spatial.md: "bcdata returns a column whose values are all missing as character, not numeric". 100 of 101 headings not read.
- code-check-shell.md: no heading read (the diff changes no shell). 77 not read.

index, diff and changed files read from file.

## What was checked and held

- Tests: `Rscript tests/test_aoi.R` all assertions pass; `uv run pytest -q` 142 passed.
- CLAUDE.md numbers re-derived from the local item JSONs, ledgers, snapshot and manifest (2026-12-05). All hold: 20,999 items; `georef_metadata` true 3,991; `patb_georef` 3,991 over 14 distinct hrefs; `camera_calibration` 3,518; `flight_log` 16,517. Snapshot: 20,999 rows, diagonal (N/no URL 17,008, Y/URL 3,991, off-diagonal 0). `no_thumbnail_url`: 249 / 503 / 9 / 7 / 3. Manifest: 20,999 rows, current columns, 0 blank `source_sha256`, 0 blank `source_md5`. Rotation regex `^bc[6-9][0-9]{3,}$` matches the prose; `bc5688` is 180 and flown 1975.
- "batch 5 of 42": 42 batches of 500 over the local collection's link order. `ground_sample_distance` is all null in batches 5, 8, 9, 10 and 35. Batch 5 is the first, which is where `bind_rows()` stopped. The comment calls it one example and is right.
- `digest(serialize = FALSE)` md5 equals `tools::md5sum()`, so the reuse key does not move (pinned by the test and by the published vectors for "abc").

## Findings

- **[severity: fragile]** scripts/aoi.R:502-503 (`aoi_fetch_drop_broken()`, `ok <- which(fetch_results$success %in% TRUE)`), called from scripts/01_fetch.R:331-333. A download cut short in transit is never deleted, but the comment at 01_fetch.R:331-332, CLAUDE.md (Caching strategy: "is deleted by 01 and ledgered `fetch_failed`") and NEWS.md all say it is.
  - Why: `fly::fly_fetch()` (0.24.2) wraps `download.file()` in `tryCatch(error = )`. A transfer cut short makes `download.file()` raise. fly then returns the row with `success = FALSE` and `dest` set, and leaves the partial file on disk. Measured against a local server that sent 100 of 1,000 promised bytes: R warned "Transferred a partial file", `ok = FALSE`, and a 100-byte file stayed at `dest`. (An HTTP 404 leaves no file, so only a cut-short transfer has this problem.) `aoi_fetch_drop_broken()` inspects only `success == TRUE` rows, so it never reads the file. 01 ledgers the frame `fetch_failed` and leaves the file in place.
  - The file then reaches 02. `aoi_georef_inputs()` (aoi.R:701) builds `fetch_result` from every `.jpg` on disk whose basename matches the **pre-fetch** `selected` parquet, whatever the ledger says. So `aoi_source_hashes()` refuses the whole AOI. Reproduced: `aoi_fetch_drop_broken()` on that row leaves the file, and `aoi_source_hashes()` then stops with "cut short (no end-of-image marker)".
  - Effect: one network hiccup in 01 stops 02 for the whole AOI. That is the outcome the 01 comment says cannot happen ("so it never reaches 02"). The remedy 02 prints (delete it, re-run 01) does work. If the operator re-runs 01 without deleting the file, fly sees a non-empty file and reports `success = TRUE` without fetching. Only then does `aoi_fetch_drop_broken()` delete it, and the frame needs a third 01 to be downloaded again.
  - Possible fix: inspect every row whose `dest` is non-NA and exists, failed rows included. Delete a broken file whatever `success` says, and leave `success` FALSE for those rows. The test `fr` fixture gives the failed row `dest = NA`, so no test reaches this case.
  - **Rule:** code-check.md "A fixture that cannot reach the failure mode" ; code-check.md "A guard's scope, escape hatches, and remedies"

/Users/airvine/Projects/repo/stac_airphoto_bc/planning/active/review-round1.md
