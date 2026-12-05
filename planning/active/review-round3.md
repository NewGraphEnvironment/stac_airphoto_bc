# Code-check round 3 (#62)

Diff: `git diff 065ef16...HEAD` at 4792899, without planning/, README.md and index.html.

## Checklist read

- code-check-python.md: in full.
- code-check-r.md: read by heading. Read in full: "Read-back shape must match write-back shape", "`nzchar(NA)` is TRUE — non-empty checks silently pass NA", "`identical()` on two reader results tests the reader, not the file", "CSV whitespace: `trim_ws` and `strip.white` do not do what the name suggests", "readr crashes R on a byte its declared encoding does not define", "`match()` treats NA as a matchable VALUE, so two unknowns join to each other", "`bind_rows()` of all-`NULL` is a 0 x 0 tibble, and a typed template must take its types from the rows' source", "`vapply(..., USE.NAMES = FALSE)` strips ALL dimnames, row names included", "`expect_false(identical(x, y))` cannot fail when the two are different types", "`ifelse()` with an all-NA test returns a logical vector, whatever `yes` and `no` are". The rest (about 125 headings) not read.
- code-check-shell.md: no heading read; the diff has no shell code.
- code-check-spatial.md: no heading read; the diff's spatial code is unchanged (06's `sf::st_drop_geometry()` predates it).
- code-check.md: the prose of every H3 under `## Mechanisms` (all fourteen), without the table rows or evidence blocks. Rules that stand alone, Security and Spreadsheets not read.

## Mechanism

Rounds 1 and 2 share one assumption: the guard's predicate was evaluated only over members that already *look* well-formed, so a degenerate member never reached it and fell through to the pass side. In round 1 that was a row filter (`success == TRUE`), narrower than the population 02 actually reads: every `.jpg` on disk, so a failed transfer's partial file got through. In round 2 it was a value (`source_md5`) that was assumed present. With NA, the comparison `!=` returned NA, and the `is.na(why)` filter that followed read that as "no problem". Both are "A guard that fails toward pass" reached through "Zero-length, empty, and unset are three different things". To check for the class, ask of each guard, filter and comparison: what population does it run over, and is that the population the protected stage consumes? And where do a NA, an empty string and an absent member go?

## Enumeration

Each place the mechanism could reach in the new code, with what it runs over and how its degenerate cases resolve. Verdicts are on the tree at 4792899. A mutation table was run in a detached worktree, which has since been removed: each guard was deleted in turn and `tests/test_aoi.R` re-run.

- `aoi_source_inspect()`, existence (`file.exists`, else `"missing"`): **holds**. An NA path, a missing file and a broken symlink all give `"missing"`.
- `aoi_source_inspect()`, `size == 0` gives `"empty"`: **holds**. Deleting the check leaves the suite green, but an empty file is still refused, as `"not a JPEG"`, because `size >= 3 &&` short-circuits. The mutation is equivalent except for the message.
- `aoi_source_inspect()`, short read (`length(b) != size`): **holds**.
- `aoi_source_inspect()`, start-of-image `size >= 3 && identical(b[1:3], ff d8 ff)`: **holds**. Deleting it turns one test red.
- `aoi_source_inspect()`, end-of-image `size >= 2 && identical(b[(size-1):size], ff d9)`: **holds**. Deleting it turns three tests red.
- `aoi_source_inspect()`, hashes only when every check passed: **holds**. A failing row has blank hashes, and no caller reads them unless `why` is NA.
- `aoi_source_hashes()`, `bad <- !is.na(out$why)`: **holds**. Every non-NA reason refuses. Deleting the refusal turns five tests red. An empty input gives a 0-row result.
- `aoi_fetch_drop_broken()`, `on_disk <- !is.na(dest) & file.exists(dest)`: **holds**, and this is the round-1 fix. `fly_fetch()` 0.24.2 returns one row per selected frame, including frames it skipped as already on disk (`success = TRUE`, dest set). So the rows cover every path that 02's `list.files()` + basename match can pick up for this AOI's selection. Restoring `& success` turns "a failed transfer's partial file is deleted too" red.
- `aoi_fetch_drop_broken()`: the message pairs `dest[bad]` with `why[!is.na(why)]`, which are the same order and length; `unlink` is followed by a check that the file is gone; `success[bad] <- FALSE`. **Holds**. Deleting the flip turns one test red.
- `aoi_georef_manifest_add_sha256()`, a blank `source_sha256` is turned into NA (`!is.na & !nzchar`): **holds**. Deleting it turns one test red.
- `aoi_georef_manifest_add_sha256()`, `todo <- which(is.na(source_sha256))`: **holds**. A value already present is kept, which is the documented behaviour.
- `aoi_georef_manifest_add_sha256()`, `is.na(why) & (is.na(was) | !nzchar(was) | ins$source_md5 != was)`: **holds**, and this is the round-2 fix. When the file is good, `ins$source_md5` is never NA, so the `!=` is defined whenever `was` is non-blank. Restoring the old comparison turns the round-2 test red. A NA `source` reaches inspect as `"missing"`.
- `aoi_catalogue_ref_types()`, `Filter(!is.null && nrow > 0)`: **holds**. A 0-row batch adds nothing to the reference, but `aoi_catalogue_bind()` still casts it through `aoi_match_types()`, so its columns cannot clash in `bind_rows()`. Its only columns that escape the cast are ones no batch with rows has.
- `aoi_catalogue_ref_types()`, `seen <- any(!is.na(x[[col]]))` with fallback `has[1]`: **holds**. A null batch never sets the type. An empty string counts as a value, so a character batch beside an integer one aborts loudly. Replacing it with `has[1]` turns four tests red.
- `aoi_catalogue_ref_types()`, `setequal(cls, c("integer","numeric"))` gives double; any other mix aborts: **holds**. Removing it makes the suite abort, which is red.
- `aoi_catalogue_bind()`, a NULL reference (no batch has rows): **holds**. `aoi_match_types(x, NULL)` does nothing, and the reconcile then stops on missing ids.
- `aoi_catalogue_check_types()`: `moved`, `gone` and `added` are computed from `class()[1]` over named vectors, with no NA possible. **Holds**. Deleting `moved` turns one test red, and deleting `gone` turns one red. A parquet round trip of the live snapshot (29 columns: 16 character, 10 integer, 2 numeric, 1 Date, of which `se_anno_cad_data` is all NA) keeps every class, so the check cannot fire on unchanged input.
- `aoi_georef_jobs()`, `aoi_source_hashes()` over `unlist(lapply(specs, s$fr$dest))`: **holds**. That is exactly the set `aoi_georef_job()` warps: frames whose year is NA are left out of both. The reuse and parallel checks go through the same path. It runs before the footprints and before `aoi_georef_manifest_unvouch()` deletes anything.
- `aoi_georef_jobs()`, `match(fr$dest, hashes$source)`: **holds**. The keys are the same strings, `fr$dest` is never NA (it comes from `list.files`), and a NA dest would already have been refused as `"missing"`. The md5 is the one `tools::md5sum` gives (pinned by a test), so the reuse key in `aoi_georef_manifest_unvouch()` does not move.
- `aoi_georef_manifest_read()`: an exact name check against a template that now includes `source_sha256`, and a blank value reads as NA. **Holds**. The Python `load_manifest()` checks only the columns it needs and ignores the extra one.
- `georef_manifest-migrate.R` `main()`: exact-name dispatch to current, pre53 or pre62, and anything else is refused; the sha step reads only; the backup is taken before the write, and `overwrite = FALSE` refuses an existing backup; the written columns are the `current` set; a read-back through the strict reader compares every old column as text. **Holds**. On the build tree, `manifest.csv` against `manifest.csv.pre62`: 20,999 rows each, every old column identical as text, no blank `source_sha256`. `aoi_source_inspect()` over all 20,999 sources gives no `why` and matches md5 and sha256 on all 20,999.

Numbers in the diff's prose, re-derived on 2026-12-05:
- From `data/catalogue/published.parquet`: 3,991 Y, 3,991 PAT-B across 14 distinct files, 3,518 calibration, 16,517 flight logs, 0 off-diagonal, 20,999 rows.
- From `manifest.csv` and the JPGs on disk: 20,999 of 20,999 filled.
- From the `manifest.csv.pre62` bearings: "~10% of bearings" measures 9.5%. The largest difference is 1.4e-14, within the "2.8e-14 at most" the comment states.
- The regex `bc[6-9][0-9]{3,}` matches the CLAUDE.md wording, and `bc5688` is 180 in `data-raw/rotation_roll.csv`.

`Rscript tests/test_aoi.R`: all assertions pass. `uv run pytest -q`: 142 passed.

## Findings

- **[severity: fragile]** CLAUDE.md:368 (the new `source_sha256` bullet in Caching strategy): "Not the floodplain GeoPackage's `source_sha256`, which is in `data/centroids/<aoi>.source.json`." The record has no key by that name. `aoi_source_record()` (scripts/aoi.R:1468) writes the GeoPackage hash as `sha256`, and the file on disk has the keys `item, asset, layer, in_wsg, sha256, href, fetch_buffer_m, window_simplify_m, queried_utc`. The `source_sha256` name is used only by the resolved AOI object's column (scripts/aoi.R:1416, read at 1463). So the sentence that is meant to say "which is which" points a reader at a file that does not contain that name. The accepted tradeoff rests on the same wrong premise: it says the record "uses the same key". The only collision is with the in-memory column. Nothing reads the sentence as code, so nothing fails, but it is a wrong pointer in the one place written to prevent confusion between the two hashes. A fix is to say the GeoPackage hash is the resolved AOI's `source_sha256` column, recorded as `sha256` in `<aoi>.source.json`.
  - **Rule:** none

No other issue found. Every guard, filter and comparison in the enumeration holds on the tree at 4792899.

index, diff and changed files read from file
