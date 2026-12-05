# Code-check round 2 (#62)

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of every H3 under `## Mechanisms` (table rows skipped), "A guard that fails toward pass" through "Written data outlives the fix". The last two ("Serialization loses meaning silently", "One fact derived twice") were not read; none of the "Rules that stand alone" sections were read.
- code-check-r.md, code-check-shell.md, code-check-spatial.md: read from the index lines only. No full section was opened, because none of the R, shell or spatial index headings names a tool this diff uses in a way its first sentence does not already cover (readBin, digest, `file.exists`/`unlink`, readr text round trip, `dplyr::bind_rows`). All headings in those three files went unread in full text.
- index, diff and changed files read from file (the changed files were read from the repo at HEAD 1ff4635, which they match).

## What was checked

- **The round-1 fix (`aoi_fetch_drop_broken()`, scripts/aoi.R:503-523).** I read it against fly 0.24.2's `fly_fetch()`, the installed version. Rows with no URL get `dest = NA` and are skipped. A file already on disk with size > 0 is skipped and reported `success = TRUE`. A download returns `success = file.exists && size > 0`. The fix inspects every row whose `dest` exists and deletes only files that fail `aoi_source_inspect()`. The message's `ins$why[!is.na(ins$why)]` lines up with `bad`.
- **Restoring the pre-fix body in a detached worktree** (`/tmp/cc62r2-dropbroken`, since removed): "... a failed transfer's partial file is deleted too" goes FAIL and the run exits with "1 assertion(s) failed". The guard fires.
- **Other routes for a broken file to reach 02:**
  - An 01 run cut short between `fly_fetch()` and the drop. Its partial files stay on disk until the next 01, and 02's `aoi_source_hashes()` refuses them, naming each, before the unvouch deletes anything. The hash call in `aoi_georef_jobs()` comes before `aoi_georef_manifest_unvouch()` in 02_georef.R.
  - A broken file selected only by an AOI whose 01 was not re-run. 02 refuses it per AOI, which is an accepted tradeoff.
  - A frame shared by two AOIs within one 01 run. The first AOI deletes the file, and the second's `fly_fetch()` downloads it again. 02 then re-ledgers it `selected` when it warps.
- **Whether the fix deletes something it should not.** It deletes only files that fail the marker test. The one class of valid JPEG it would delete is one with bytes after FF D9, an accepted tradeoff. A whole JPEG on a failed row is kept, ledgered `fetch_failed`, and re-ledgered `selected` by 02.
- **The 06 type binding, `aoi_match_types()`, `aoi_catalogue_check_types()`, the migration's text round trip and its read-back, and the 03/05 consumers of the manifest.** `load_manifest()` requires only dest, airp_id and the provenance columns, and 03 keys reuse on md5 alone. Nothing new was found here.
- **Test suites:** `Rscript tests/test_aoi.R` reports "All assertions passed" (rc 0). `uv run pytest -q` gives 142 passed.

## Findings

- **[severity: fragile]** scripts/aoi.R:534 — `aoi_georef_manifest_add_sha256()` fills `source_sha256` for a row whose `source_md5` is blank.
  - **Why:** `ins$source_md5 != NA` is `NA`. A logical-NA subscript in an assignment with a length-1 value skips the element, so `why` stays `NA` and the row counts as filled.
  - **Probe:** a whole JPEG with `source_md5 = NA` gave `filled = 1`, a 64-hex sha256 and no `reported` row.
  - **Claims it breaks:** "only where a file still matches its `source_md5`" in CLAUDE.md:378, scripts/README.md:71, scripts/georef_manifest-migrate.R:21 and NEWS.md:16. A row with no md5 is the one row nothing can vouch for, and it gets a hash anyway.
  - **Reachability:** 0 of 20,999 rows in the build machine's manifest (and in `manifest.csv.pre62`) have a blank md5. 02 now refuses before it could write one, so today this reaches only a legacy or hand-edited manifest.
  - **Fix:** test `is.na(manifest$source_md5[todo]) | ins$source_md5 != manifest$source_md5[todo]`, or compare with an NA-safe equality as `aoi_georef_manifest_unvouch()`'s `eq()` does.
  - **Rule:** code-check.md "A guard that fails toward pass"

Nothing else found. Round 1's fix holds, and I found no other route that lets a broken or partial thumbnail into 02 without 02 refusing it, naming it.
