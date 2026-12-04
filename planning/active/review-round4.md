# Code-check round 4, #53 (`git diff 2868c7b...HEAD`, HEAD 7bb99ce)

## Checklist read

- `code-check-python.md`: in full.
- `code-check.md`: the prose of all 14 H3s under `## Mechanisms` (tables and evidence skipped). No headings under `## Rules that stand alone`, `## Security` or `## Spreadsheets and PDFs` read; about 25 not read.
- `code-check-r.md`, by heading: "`match()` treats NA as a matchable VALUE, so two unknowns join to each other"; "`paste()` with a zero-length argument returns length ONE, not zero"; "Read-back shape must match write-back shape"; "CSV whitespace: `trim_ws` and `strip.white` do not do what the name suggests"; "`on.exit()` at a script's top level never fires". About 135 not read. Rounds 1-3 read the URL, curl, `nzchar()`, `identical()`, `sort()` and `clusterApply()` headings that also touch this diff.
- `code-check-spatial.md`: no headings read this round. Rounds 1 and 3 read the `metags()`, `gdal_utils()`, alpha-mask, gdalwarp and GDAL-memory headings, and the round-3 fix touches none of their tools. About 120 not read.
- `code-check-shell.md`: no headings read. The diff changes no shell code. About 115 not read.

Index, diff and changed files read from file.

## The round-3 fix (`scripts/georef_reuse-check.R`, the warp half of `main()`)

- **Both sides of the comparison come from the right place.**
  - `want$footprint_digest` is the installed fly's digest. `aoi_georef_jobs()` computes it from `aoi_georef_footprint_job()` on the workers, and those workers load the parent's fly. It does not come from the window: the window's digest is read only into `was_digest`, and that is used only by the `check = TRUE` refusal.
  - `row_digest` is the manifest row for the same `on_disk` path. That path is the key 02 writes: `dest_root/<year>/<jpg basename>.tif`.
  - So `footprint_unchanged` is now the same predicate as 02's `eq(had$footprint_digest, want$footprint_digest)`.
- **Its verdict no longer depends on the run order.**
  - Before 01, window digest = manifest digest.
  - After 01, a turned frame's manifest digest differs from the installed fly's, so it is counted as changed and not judged.
  - The new frame `888782` has no row, so it is not judged.
  - A frame already rebuilt by the new fly counts as `(new, new)`, which is harmless.
- **The recorded pair is computed over the right frames.**
  - `written_by` and `row_digest` come from the same manifest row.
  - `pass` requires every `footprint_unchanged` frame to have the same raster.
  - So `by` counts exactly the frames that were judged and passed, keyed by the fly their row records. That is the `from` that 02's `fly_ok` and 03's `reuse_refused()` will look up for those rows.
  - Under `--n=20000` the warp universe is every selected frame that has a thumbnail, with frames shared between AOIs counted once. That is the set 02's `want` covers.
- **The judged set is wider than 02's reuse set, and that fails safe.** The check keys only on the digest. 02 also requires rotation, bearing and source md5 to match. A frame whose rotation or JPG changed while its digest held would land in `bad`, which is a refusal, never a false pass.
- **The footprint half and `moved` no longer feed the warp half.** They now write only `footprints.csv` and the `summary.csv` counts, which are still compared with the window.
  - Run after 01, they report 0 moved while `warps.csv` shows the turned frames as changed.
  - The header says this ("Run it before 01_fetch.R … to see what the bump moves"), and Phase 6 runs the check before 01.
  - It is a difference between the two reports, not a defect in the verdict.

## Round 3's record table, re-walked against HEAD

Every record holds. Since 0692b2b, only `scripts/georef_reuse-check.R` (above) and one roxygen line in `scripts/aoi.R` changed. The roxygen line now matches the merge (reused rows keep only their provenance). The round-1 fix (`reuse_refused()` after `vouched()`, short-circuited) and the round-2 fixes (withdraw keyed on the installed fly before any comparison; the merge copies back only `fly_version`, `fly_sha` and `pipeline_sha`) read the same as round 3 recorded. The manifest's `footprint_digest` now has one more reader, the reuse check, and it reads the column for what it records: the footprint the GeoTIFF was warped on.

One small correction to round 3's wording, with no behavioural effect. The withdraw runs after cluster creation, not "before any work that can fail". If cluster creation fails, the earlier pass stays recorded, but no comparison was made, so no new evidence is lost.

## Clean

No issues found.

`uv run pytest tests/ -q`: 141 passed. `Rscript tests/test_aoi.R`: all assertions passed.
