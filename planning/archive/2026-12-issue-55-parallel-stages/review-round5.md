# Code-check round 5 (#55), HEAD 3e20ef1 against origin/main cc3f9f2

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of all 14 H3s under `## Mechanisms`, tables skipped. Not read: the 13 headings under "Rules that stand alone", Security, and Spreadsheets and PDFs.
- code-check-r.md, read by heading: "Read-back shape must match write-back shape"; "`on.exit()` at a script's top level never fires"; "`tryCatch()` nests its handlers, so a `stop()` in one is caught by a later one"; "`clusterApply()` returns `NULL` for no tasks, not an empty list"; "`system2(stdout = TRUE)` warns on a non-zero exit instead of raising, so a `tryCatch(error =)` around it never fires"; "Rscript reads a script as it runs, so never edit a script while a run of it is in flight". The other ~150 headings were not read.
- code-check-spatial.md, read by heading: "gdalwarp writes INTO an existing destination and keeps its grid"; "GDAL reserves 3,276 MB per process before reading a cell, and PSOCK workers outlive their master". The other ~140 headings were not read.
- code-check-shell.md: no heading read. The diff adds one `bash -c` loop (the RSS sampler), and earlier rounds reviewed it.

What I ran: `uv run --locked pytest tests/ -q` (114 passed) and `Rscript tests/test_aoi.R` (all assertions passed, 4 skipped), both in a detached worktree at HEAD. That worktree has since been removed. I also ran one probe of `aoi_georef_manifest_unvouch()` against a read-only temp dir (finding 1). Read-only checks on the main checkout: the live manifest is dated 2026-09-29, and none of the 10,100 GeoTIFFs is newer than it or than 2026-11-25. So no branch run has touched the real tree, and no partial file from before round 4 can be sitting there under a vouching row.

## Findings

- **[severity: fragile]** scripts/aoi.R:653-658 (`aoi_georef_manifest_unvouch()`): `unlink(want$dest[stale])` is not checked. Nothing confirms the file is gone, and a later step trusts that it is. When the unlink cannot delete the file (a read-only directory, a file with the immutable flag, a directory at that path), the file is still there. `writing <- want$dest[!file.exists(want$dest)]` then leaves it out, so its old, mismatched row stays. `fly_georef(overwrite = FALSE)` then sees the file exists and returns `success = TRUE` without warping. `aoi_georef_manifest_merge()` finally writes the **new** inputs' row for the **old** bytes. 03's `vouched()` then publishes a stale raster under the new rotation, footprint and provenance labels. This is the round-4 mechanism again: the manifest vouches for a path, not its bytes. Reproduced: a file in a 0555 temp dir, old row digest "old", want digest "new". After unvouch the file was still present and the old row kept. After merge with a `success = TRUE` result the row read "new". The same unchecked unlink is on main, so this predates the branch. The branch moves it into the function whose roxygen now promises the property. Fix: after the unlink, `if (any(file.exists(want$dest[stale]))) stop("Could not delete stale GeoTIFF(s): ", ...)`, before anything is written.
  - **Rule:** code-check.md "A guard that fails toward pass"

- **[severity: fragile]** NEWS.md:75-77, CLAUDE.md:26-27, scripts/02_georef.R:13-14 (docs): "Every year's footprint check now runs before any frame is warped, so a refusal arrives before anything is written" holds only within one AOI. The same goes for "Stale GeoTIFFs are also all deleted before the first warp" and the header's "before any frame is warped". `02_georef.R` loops over AOIs, and the default run covers every registered AOI, four of them. Each AOI is footprinted, unvouched, warped and merged before the next AOI's inputs are read. So a refusal in AOI 2 or later (fly mismatch, ledger schema, bearing or footprint drift) arrives after AOI 1's GeoTIFFs, manifest rows and ledger are written. That leaves a consistent state, so nothing is lost. But a release note and CLAUDE.md state a guarantee the code does not give. Say "per AOI" (or "before any of that AOI's frames is warped"). The round-4 sentences themselves (CLAUDE.md's "Nothing being written is vouched for" bullet, the NEWS "Before the first warp ..." sentence, the header's "nothing the run was writing is left vouched for") are true per AOI and match the code.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

## The round-4 question: can a vouching row be on disk while its path is being written?

Each path in `want` falls into one of three states at `aoi_georef_manifest_unvouch()`:

| state at unvouch | file | row on disk after the pre-warp write | fly | verdict |
|---|---|---|---|---|
| exists, row matches | kept | kept | reuses (`!overwrite && file.exists` → success, no write) | no write, so no hazard |
| exists, row absent or mismatched | deleted | dropped (absent after delete) | writes | safe, **unless the unlink fails** (finding 1) |
| absent | n/a | dropped | writes | safe; this is what closes round 3's absent-path-with-old-matching-row case |

Rows return only through `aoi_georef_manifest_merge()` on `results$success`. fly sets `success = TRUE` only after `georef_one()` returns, or for an existing file. Any file that exists by then has passed the "row matches" arm. Every writer of `fr` is in `want`: fly's `out_file` is `file.path(dest_dir, sub("\\.[^.]+$", ".tif", basename(src)))`, the same formula `aoi_georef_jobs()` uses, over the same `fr`. Duplicate dests are refused in `aoi_georef_jobs()`, before unvouch.

Each scenario the brief named:

- **Multiple AOIs in one run.** Each loop iteration re-reads the manifest from disk, after the previous AOI's merge and write. Its own unvouch and write come before its own first warp. `aoi_georef_run()` returns only when every job has returned (`clusterApplyLB` collects all). On a worker death it kills and waits. On an interrupt the loop exits. So no AOI's workers are still writing when the next AOI unvouches. Verdict: closed.
- **Frames two AOIs share.** B reads A's merged row. If B's want row equals A's, F is reused and not written. If it differs, B deletes F, drops the row and saves before writing. A B that fails or is interrupted leaves F with no row. 03 then refuses F (no row), or reports its COG as an orphan if F is gone. Verdict: closed. That B can overwrite A's F with other inputs is pre-existing (main does the same) and outside this round.
- **A failed AOI, then a re-run.** The on-disk manifest is the unvouched one. Years that completed have files but no rows, so the re-run finds no row, deletes them and regenerates them. Wasteful, but safe, and NEWS says so. A failure between `aoi_georef_run()` returning and the second manifest write fails the same way. Verdict: closed.
- **`fly_georef(overwrite = FALSE)` reuse.** It reuses only files in the "exists, row matches" arm, and every row was put there after a completed write. One exception is finding 1. The other is a legacy partial from before round 4 sitting under a matching row: measured absent on the live tree (above). Verdict: closed apart from finding 1.
- **03's `vouched()`.** Reads the manifest that `aoi_georef_manifest_write()` writes (tmp then `file.rename()`, return value checked), so it never sees a half-written CSV. With no row, 03 refuses, whether the frame is selected or not. Run while 02 is mid-run, it sees the unvouched manifest, so a file being written is refused. `run_pipeline.sh` is `set -euo pipefail`, so 03 does not follow a failed 02. Verdict: closed.

## Enumeration: everywhere in the diff an output is trusted on evidence other than its bytes

| # | where | trusted on | verdict |
|---|---|---|---|
| 1 | 02: GeoTIFF reused by `fly_georef(overwrite = FALSE)` (`aoi_georef_manifest_unvouch()`) | file exists + manifest row | closed for cut-short writes; open when the stale unlink fails (finding 1) |
| 2 | 03 `vouched()`: GeoTIFF converted and published | manifest row + source JPG md5 | closed by the same rows-only-after-success rule; refuses anything with no row |
| 3 | 02 ledger outcome `selected` from fly's `success` | fly's result, which counts a reused file as success | consistent: a reused file is in arm 1 of the table above |
| 4 | the manifest itself, read by 02 and 03 | file presence | tmp + `file.rename()`, return value checked; a leftover `manifest.csv.tmp` is read by nobody |
| 5 | 03 `convert()` "unchanged" | `dst.read_bytes() == new` | bytes, so not this mechanism; writes go tmp + `replace`, so `dst` is never partial |
| 6 | 03 `.tif.tmp` left by a killed worker | n/a | 03's `**/*.tif` globs (sources, orphans) do not match it; S3 sync `--include '*.tif'` (accepted) |
| 7 | 05/04 COG checksums and sync | bytes (`file:checksum`), mtime moves only with bytes | not this mechanism |
| 8 | parity checks (`georef_parallel-check.R`, `cog_parallel-check.py`) | md5/sha256 in temp dirs; manifest rows in memory | bytes; they write no manifest |
| 9 | `fetch_result` thumbnails (`aoi_georef_inputs()`) | the JPG exists (fly_fetch downloads in place, checks size > 0) | pre-existing, moved verbatim, 01's domain; `source_md5` records whatever bytes are there. Out of scope, not flagged |
| 10 | DEM cache `data/dem/<aoi>.tif` (`aoi_dem()`) | the file exists | pre-existing; the footprint-digest check against the window catches a DEM that changed after 01. Out of scope |
| 11 | worker fly identity (`aoi_georef_cluster()` / `aoi_fly_id()`) and `prov$fly_sha` | installed DESCRIPTION on disk, not the loaded code | a fly reinstalled mid-run would label bytes from the workers' already-loaded fly with the new SHA. The same holds serially on main (provenance read per AOI). Speculative, not flagged |

index, diff and changed files read from file
