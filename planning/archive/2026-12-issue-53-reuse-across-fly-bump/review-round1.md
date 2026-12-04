# Code-check round 1, #53 (`git diff 2868c7b...HEAD`, HEAD 6996a56)

## Checklist read

- `code-check-python.md`: in full.
- `code-check.md`: the prose of all 14 H3s under `## Mechanisms` (tables and evidence skipped). No headings under `## Rules that stand alone`, `## Security` or `## Spreadsheets and PDFs` read in full; about 25 not read.
- `code-check-r.md`, by heading: "Read-back shape must match write-back shape"; "`on.exit()` at a script's top level never fires"; "A URL handed to a reader goes through R's 60 s connection timeout"; "`download.file(quiet = TRUE)` never tells you the HTTP status — read it from `curl`"; "`curl`'s `timeout` handle option drops the fraction of a second"; "`paste()` with a zero-length argument returns length ONE, not zero"; "`nzchar(NA)` is TRUE — non-empty checks silently pass NA"; "`match()` treats NA as a matchable VALUE, so two unknowns join to each other"; "`sort()` and `order()` collate by `LC_COLLATE`, so a canonical form is locale-dependent"; "`identical()` on two reader results tests the reader, not the file". About 125 not read.
- `code-check-spatial.md`, by heading: "terra `metags()`: the empty case is `NULL`, and the sidecar is half the artefact"; "Check an alpha-masked raster by its mask flags, not its colorinterp"; "`sf::gdal_utils()` does not raise when GDAL cannot open the source"; "gdalwarp writes INTO an existing destination and keeps its grid"; "GDAL reserves 3,276 MB per process before reading a cell, and PSOCK workers outlive their master". About 110 not read.
- `code-check-shell.md`: no headings read in full. The diff changes no shell code; `pipeline_sha.sh` was read as it stands. About 115 not read.

Index, diff and changed files read from file.

## What each token covers, and what it misses

### Token 1: the manifest row (02's reuse key)

The key is `rotation`, `footprint_bearing`, `footprint_digest` and `source_md5`, plus `fly_ok` (same fly, or a recorded pair) and `clean` (pipeline not `-dirty-`, or the same tree). The code it guards is `fly_georef(job$fr, job$ph, dest_dir, rotation = "auto", dem)` in `aoi_georef_job()`. The fly 0.24.2 body reads `photos_sf$rotation`, `$film_roll`, `$media` and `$bearing`, fly's own roll table, `fetch_result$dest`, and the footprints it builds from `ph` and `dem`.

| Input the warp reads | Covered by | Gap |
|---|---|---|
| Source JPG bytes (`fr$dest`) | `source_md5` | none |
| Footprint ring, from `ph` geometry, scale, heights and `dem` | `footprint_digest`, computed by a separate `fly_footprint(ph, dem)` that 02 asserts equals the window's | 02 cannot check that the ring matches the one `fly_georef()` builds internally; it holds by construction. |
| Bearing, which `rotation = "auto"` uses where `rotation` is NA | `footprint_bearing`, and inside the digest | none |
| The window's `ph$rotation` column, which fly reads | The key stores the **ledger**'s `led$rotation` | Covered only while ledger and window agree. Both are written by 01. 03's `vouched()` compares against the window. The gap predates this branch. |
| fly's algorithm and its internal roll table | `fly_ok` (a `reuse_checked.csv` pair) | Only as far as Token 2 reaches. |
| 02's own `fly_georef()` arguments (`rotation = "auto"`, the frames handed in) | nothing | Accepted in the plan (review 8): documented, not gated. |
| GDAL, PROJ, sf and terra versions in R (the warp kernel and the GeoTIFF writer) | nothing | Not in the key and not in the pair. The key before #53 lacked them too, so not introduced here. |

### Token 2: the `reuse_checked.csv` pair `(from_fly_sha, to_fly_sha)`

How it is computed: a pass of `georef_reuse-check.R` over a seeded sample (default 500 frames, whole rolls) of selected frames. The sample is limited to frames whose footprint digest under the installed fly equals the **window**'s digest. Each is compared by bytes, then grid, CRS, band and mask flags, then pixels. One pair is recorded for each `written_by` value among those frames.

What it guards: 02 reuses **every** GeoTIFF whose row has `from` while `to` is installed.

| Input the guarded reuse depends on | Covered by the pair? |
|---|---|
| fly's warp, given an unchanged footprint | Yes, on the sample only. The plan's `--n=20000` makes it the whole set for this bump. |
| The frame is one the check judged | No: any frame with that `from` sha. Sampling is by design. |
| 02's pipeline commit at reuse time, against the one at check time | No. Accepted. |
| The R GDAL environment at reuse time, against the one at check time | No. The bytes reused are the old ones, so this matters only for the claim "the current env would write the same". |
| Whether 02 ran at all before 03 publishes | **No. This is the finding below.** |

## Findings

- **[severity: fragile]** `scripts/03_cog.py:364` (`vouched()`) and `:390` (`cog_meta()`), with `scripts/05_stac_register.py:274`. The two new reuse gates are enforced in 02 only. 02 refuses to reuse a GeoTIFF written by another fly unless `reuse_checked.csv` holds the pair (`scripts/aoi.R:727`). It also refuses one written from a `-dirty-` tree by another run (`aoi.R:729`). This branch removed 03's checks that a GeoTIFF's `fly_sha` and `pipeline_sha` equal the run's, and put neither 02 gate in their place. Those checks were what forced 02 to run for every AOI after a fly bump or a code commit.
  - **What now gets through.** 03 vouches for any GeoTIFF whose rotation, digest and source match, whichever fly or tree wrote it. It marks the frame `_reused`, and if the COG on disk matches it reports it `unchanged`. 05 then labels the item from the manifest row.
  - **How to reach it.** Re-run 01 for every AOI after the fly bump, then run `02_georef.R neexdzii_kwa` only, or let 02 abort before a later AOI's unvouch. Then run 03 and 05. Every se_a/b/c frame (none of them changed footprint) is published reused across a fly pair no `georef_reuse-check.R` ever passed. A frame written from a dirty tree is published the same way, with `processing:version` `<sha>-dirty-<hash>` from a run other than this one. 02's rule regenerates exactly that frame. Before this branch, 03 refused both cases.
  - **Probe** (not a test in the tree). The existing `_reuse_case()` was given a row with `fly_sha="neverchecked"` and `pipeline_sha="abc-dirty-1234"`. `vouched()` returned None, `convert()` over a matching COG returned `"unchanged"`, and `build_properties(with_provenance(...))` gave `processing:version` `abc-dirty-1234`.
  - **Why it matters.** 03 is the last gate before bytes and labels are published. The guarantee "a frame reused across flies has a passing reuse check" holds only when the operator runs 02 for every AOI first, and the stages are routinely run one at a time.
  - **One fix.** 03 (or `with_provenance()` when it is given the run's provenance) applies the same two predicates to every `_reused` frame: same fly or a pair in `reuse_checked.csv`, and no `-dirty-` pipeline_sha unless it is the run's. It refuses otherwise, with the remedy "re-run 02_georef.R for that AOI".
  - **Rule:** code-check.md "A fix lands in one of two callers that share a harness" ; code-check.md "A guard's scope, escape hatches, and remedies"

Checked and holding, so not findings:
- `aoi_georef_manifest_unvouch()`'s `reused` list equals `same` for the files on disk, because a stale file that survives its delete aborts.
- The merge keeps reused rows, and its orphan check works.
- An empty `checked` gives `character(0)` from `paste()`, so `%in%` stays correct.
- fly reports success for an existing output before it refuses any frame, so a reused frame never ends up `georef_failed` with its row kept.
- `georef_path_for()` and the manifest keys use the same relative form in 03, 05 and both check scripts.
- `aoi_live_item_ids()` reads the HTTP status off curl and uses `timeout_ms`.
- 06 refuses a snapshot that is missing any live id, so the #37 remedy converges.
- `uv run pytest tests/ -q` gave 133 passed; `Rscript tests/test_aoi.R` reported all assertions passed.
