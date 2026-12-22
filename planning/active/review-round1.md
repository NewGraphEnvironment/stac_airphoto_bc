## Checklist read

- `code-check-python.md`: in full.
- `code-check-r.md` (136 headings): read 23, not read 113. Read: "Read-back shape must match write-back shape"; "`on.exit()` at a script's top level never fires"; "pak Behavior"; "Reproducibility"; "`nzchar(NA)` is TRUE"; "`paste()` with a zero-length argument"; "`identical()` on two reader results"; "CSV whitespace"; "`sort()` and `order()` collate by `LC_COLLATE`"; "`deparse(body(f))` excludes formal defaults"; "`package_version()` errors on a pre-release version string"; "`match()` treats NA as a matchable VALUE"; "`as.integer("NaN")` is `0`"; "`tempfile()` lives in the session tempdir"; "Verify a float-formatting fix in its consumer"; "Rscript reads a script as it runs"; "`bind_rows()` of all-`NULL`"; "`system2(stdout = TRUE)` warns"; "`clusterApply()` returns `NULL` for no tasks"; "A `function(...)` mock hides arguments"; "`tryCatch()` nests its handlers"; "`normalizePath()` renames through a symlink"; "`ifelse()` with an all-NA test".
- `code-check-shell.md` (77 headings): read 5, not read 72. Read: "Quoting"; "Paths"; "Assert capabilities, not versions"; "`git worktree prune` deregisters every missing worktree"; "A Python CLI redirected to a log".
- `code-check-spatial.md` (101 headings): read 8, not read 93. Read: "Canonicalize geometry before hashing it"; "Check an alpha-masked raster by its mask flags"; "GDAL reserves 3,276 MB per process"; "`sf::gdal_utils()` does not raise"; "A shift measured on one grid"; "sf and terra can link different GDALs"; "`atan2(0, 0)` is 0"; "gdalwarp writes INTO an existing destination".
- `code-check.md` (39 headings): the prose of all 14 under "Mechanisms" (evidence tables skipped), and 10 more: "Do not edit files a long test run is reading"; "Test the cold/create path"; "Do not write to an artifact a human is testing on"; "A preview flag is only safe if it previews"; "Documentation Staleness"; "An ordered dispatch"; "An assertion that matches an interpolated value"; "Process Visibility"; "Secrets in Committed Files"; "Credentials". Not read: 15.
- The full sections were read without their `evidence` blocks.

The changed files were read at the committed branch tip (`15e2b36`), not from the bundled copy. In full: `01_fetch.R`, `02_georef.R`, `test_pipeline.R`, `run_pipeline.sh`, `georef_reuse-check.R`, `window_agree-check.py` and `test_window_agree.py`. In their changed parts and what those call: `aoi.R`, `airphoto_receipt.py`, `test_aoi.R`, `test_receipt.py` and the Markdown files.

index, diff and changed files read from file

## Findings

- **[severity: bug]** scripts/window_agree-check.py:89-110, 146-149 (and CLAUDE.md:142, research/build_checks.md:44) — `--snapshot` passes a frame whose rotation or placement shift changed. `differs()` compares only `footprint_digest` and `footprint_bearing`. CLAUDE.md says the flag "exits 1 on any frame that moved", the script prints "All N frames are as <dir> has them", and build_checks.md calls it "the refusal, for a rebuild that is meant to move nothing". Reproduced on a one-frame window: rotation 0 to 180 and `shift_x_m_3005` 0 to 250 against the snapshot gave exit 0 and "All 1 frames are as ... has them". Both values come from `data-raw/` tables or `aoi_rotation_default()`, so an edit there changes them and leaves the footprint alone. 02 then deletes and re-warps the GeoTIFF a half turn round, or 03 moves the COG 250 m, after the check said nothing moved. The between-window check does not have this hole, because `load_windows()` compares rotation and shift. Fix: compare `rotation`, `shift_x_m_3005` and `shift_y_m_3005` with the snapshot too, or narrow all three statements to footprint and bearing.
  - **Rule:** code-check.md "A proxy is not the property"

- **[severity: bug]** CLAUDE.md:122-123 — "a test pins the call, and fails until the GeoTIFFs are deleted or the reuse check is run (#59)" is false. The test (`tests/test_aoi.R:560`) compares `body(aoi_georef_job)` with a quoted literal and reads no GeoTIFF and no `reuse_checked.csv`. After a change to the call it stays red whatever is deleted or run, and turns green as soon as the literal is edited, with neither remedy done. A reader who sees it green would conclude the GeoTIFFs were dealt with. The test's own message has the order right (run the check or delete the GeoTIFFs, then update the test).
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: bug]** scripts/README.md:233 — the Prerequisites table still says "No fly version is pinned — `aoi_require_fly()` asserts that `dem` reaches `fly_filter()`, `fly_footprint()` and `fly_georef()`". `aoi_require_fly()` now also refuses any fly below 0.24.3 (`AOI_FLY_FLOOR`). The diff corrected the same sentence in CLAUDE.md and `run_pipeline.sh` and missed this copy, the one a person setting up a machine reads.
  - **Rule:** code-check.md "Documentation Staleness"

- **[severity: fragile]** scripts/window_agree-check.py:21 and 153-155 (and CLAUDE.md:140-141) — "02_georef.R will regenerate them" is not true of every frame counted. `moved_from_manifest()` counts every manifest row whose window digest differs, selected or not. 02 visits only frames the current ledger selects, in the AOIs it was given, and nothing prunes a manifest row for a deselected frame. A frame that lost its bearing changes digest and becomes `no_bearing` in the same 01 run: it is counted here, 02 leaves its old GeoTIFF alone, and 03 then refuses that GeoTIFF as not selected. No frame is in this state today (0 moved on the live windows). Fix: count only selected frames, or say "02 will regenerate those it selects".
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** scripts/window_agree-check.py:7 and scripts/aoi.R:694 — "02_georef.R and test_pipeline.R run this before any work" is false for the harness, and so can be the refusal's "Nothing was deleted or warped". `test_pipeline.R` calls `aoi_windows_agree()` at line 74, after `fly_fetch()` (line 58) has downloaded the sample and `aoi_fetch_drop_broken()` (line 65) has deleted any broken thumbnail. With windows from older code, the usual refusal, the harness does its network fetch first and then stops. The new test pins the check only against the georef helpers, not the fetch. Fix: move the call above the fetch.
  - **Rule:** code-check.md "A guard that fails toward pass"

- **[severity: fragile]** CLAUDE.md:139 and scripts/run_pipeline.sh:17-18 — "after any commit under `scripts/` or `data-raw/`, 01 must run for every AOI" overstates the rule. `pipeline_sha.sh` excludes markdown, so a commit that touches only `scripts/README.md` does not move `pipeline_sha` and 02 still runs. Followed as written, it costs a full 01 over every AOI for a docs edit. Fix: say "any commit that changes code under" those directories.
  - **Rule:** code-check.md "Documentation Staleness"

## Checked, no finding

- `Rscript tests/test_aoi.R` passes in a clone (4 skipped for want of a centroid cache) and `uv run --locked pytest tests -q` gives 220 passed.
- Nine single-line mutations in throwaway clones. Eight each redden a named assertion: reused-row bearing, reach 1, `as.numeric()` in the manifest read, the rotation refusal, treating only exit 1 as a refusal, the write before the first warp, 02's window check removed, and an extra `fly_georef()` argument. The ninth, `order()` without `method = "radix"` in `aoi_georef_manifest_write()`, left the suite green; the shipped code is correct there.
- On copies of the live files, the manifest and all five ledgers read and write back byte-identical.
- Measured numbers in the docs reproduce from the live data: 3,752 shared frames with 0 disagreements, 18,399 of 20,999 published frames in one window, 35,220 in-window rows, and Neexdzii Kwa neighbours 874 to 1,700.
- `fly_bearing()` at v0.24.3 reads frames i-2 to i+1, and no roll in the five neighbour caches repeats a frame number, so ±2 gives the whole roll's bearing.
- The sweep pattern matches the names fly 0.24.3 writes, sidecar included, and spares whole GeoTIFFs.
- Private text: searched the added lines for host names, network addresses and ports, home-directory paths, credentials, e-mail addresses and private repository names. None found.
