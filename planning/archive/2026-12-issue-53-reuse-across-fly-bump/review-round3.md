# Code-check round 3, #53 (`git diff 2868c7b...HEAD`, HEAD 0692b2b)

## Checklist read

- `code-check-python.md`: in full.
- `code-check.md`: the prose of all 14 H3s under `## Mechanisms` (tables and evidence skipped). No headings under `## Rules that stand alone`, `## Security` or `## Spreadsheets and PDFs` read; about 25 not read.
- `code-check-r.md`, by heading: "Read-back shape must match write-back shape"; "CSV whitespace: `trim_ws` and `strip.white` do not do what the name suggests"; "`on.exit()` at a script's top level never fires"; "`clusterApply()` returns `NULL` for no tasks, not an empty list". About 135 not read. Round 1 and round 2 read the URL, curl, `paste()`, `match()`, `nzchar()` and `identical()` headings that also touch this diff.
- `code-check-spatial.md`, by heading: "terra `metags()`: the empty case is `NULL`, and the sidecar is half the artefact"; "`sf::gdal_utils()` does not raise when GDAL cannot open the source"; "Check an alpha-masked raster by its mask flags, not its colorinterp". About 115 not read.
- `code-check-shell.md`: no headings read. The diff changes no shell code. About 115 not read.

Index, diff and changed files read from file.

## The mechanism

Your reading holds, with one refinement. In each of the three earlier findings, one stage
writes a record that is true when written, and another stage reads its presence as proof
that it is still true. Nothing on the event that makes it false removes or overrides it:

- round 1: 02's decision ("this frame may be reused") was trusted by 03 with no evidence
  that 02 had run since the bump;
- round 2a: a pair in `reuse_checked.csv` ("A warps like B") outlived a later failing check;
- round 2b: a reused row's `source` outlived a move of the JPG.

The refinement: in each case the *invalidating event* had no write path to the record.
So the useful enumeration is, for every record, (1) the condition that makes it true,
(2) the events that falsify it, and (3) whether the reader re-checks the condition, or the
falsifying event rewrites the record.

| Record | Writer → reader | True when | Falsified by | Re-established? |
|---|---|---|---|---|
| manifest `dest` | 02 → 03, 05, checks | key | — | key; 03, 05 and both checks build the same relative path (`georef_path_for`, `str(src)`) |
| manifest `airp_id` | 02 → 03 | the frame the GeoTIFF was warped for | catalogue remap of a filename | 03 `vouched()` compares with the window; reused rows take want's (accepted) |
| manifest `rotation` | 02 → 02, 03 | the rotation warped at | rotation table change | 02 key vs ledger; 03 vs window (ledger/window gap predates the branch) |
| manifest `footprint_bearing` | 02 → 02 | bearing warped at | fly or DEM change | 02 key; 03 relies on the digest, which encodes bearing |
| manifest `footprint_digest` | 02 → 02, 03 | footprint warped on | fly, DEM, catalogue change | 02 key vs fly now; 03 vs window |
| manifest `source`, `source_md5` | 02 → 03 | the JPG warped | JPG moved or re-fetched | 02 key on md5; merge now refreshes `source` (round-2b fix holds); 03 checks both |
| manifest `fly_version`, `fly_sha`, `pipeline_sha` | 02 (and the migration) → 03 tags, 05 labels | the fly and commit that wrote the bytes | a write by another fly that the row does not record | written only from `prov` on a write, kept only for `reused` paths. `reused` is computed before the fly call and trusted after it; that holds because fly 0.24.2 skips an existing output (`if (!overwrite && file.exists(out_file))`, read from the installed body). Should that change upstream, 03's byte compare still refuses any reused frame whose GeoTIFF changed. |
| `reuse_checked.csv` pair | `georef_reuse-check.R` → 02 `fly_ok`, 03 `reuse_refused()` | the latest check of that pair passed | a later failing or interrupted check | withdrawn at start, recorded only on pass (round-2a fix holds; withdraw runs after argument parsing, so a bad `--n` withdraws nothing, and runs before any work that can fail). 05 does not read it; see below. |
| `_reused` flag | 03 `cog_meta()` → 03 `convert()` | 02 reused the frame | — (same process) | it is an equality test on provenance, not 02's regeneration status. Both ways it can disagree with 02 fall safe: a frame 02 wrote at another commit is refused (remedy converges); a frame reused at the run's own fly and commit is labelled with the fly and commit that wrote it. |
| window run constants | 01 → 03 `consts` | the fly 01 sized with | fly reinstall | 02 refuses a window whose fly is not installed; 03 compares rows against the windows' fly, which is the pair's `to` when 02 ran |
| COG on disk, as the reference for a reused frame | earlier 03 → 03 | it is the published object | a local rewrite after the last sync | not re-checked against the bucket. Not introduced here: the same rewrite under the same label was already possible through a lock bump (#45). Measured: all 10,100 local COGs have mtime 2026-09-29, the #36 publish date, and 03 moves mtime only on a byte change. |
| published-id snapshot | 06 → 01 | equals the live collection | a publish | 01 compares it with the live `collection.json` before selecting; a failed read refuses. A `--limit` run of 06 writes a partial snapshot, which this check now refuses. |

The one reader that skips a gate is 05: it labels from the manifest without
`reuse_refused()` or the digest check. It publishes only a COG that some 03 run wrote. Its
tags must equal the item's (`tags_disagree()` compares every build field and both provenance
fields), so it can republish only what is already on disk, under the label that COG
carries. Round 2 reached the same conclusion. Not a finding.

## Findings

- **[severity: fragile]** `planning/active/task_plan.md:100` (Phase 7's CLAUDE.md "fly bump" procedure), against `scripts/georef_reuse-check.R:7-8` and the footprint comparison in its `main()` (`digest_same <- eq(digest_now, win$footprint_digest)`). The plan writes the procedure as "re-run 01 for every AOI, then `georef_reuse-check.R`, then 02, 03 and 05". The script requires the opposite order ("BEFORE 01_fetch.R re-sizes the windows"), and Phase 6 follows the script.
  - **Why the order matters.** The check judges a frame "footprint unchanged" by comparing the installed fly's digest with the **window**'s digest. The property it needs is that the new digest equals the footprint the GeoTIFF on disk was written on, which is the manifest row's digest. The two are equal only until 01 re-sizes the windows. After 01 runs under the new fly, every frame compares equal, the 264 turned frames included. Their GeoTIFFs on disk were warped on the old footprint, so they land in `bad`, and the check exits 1 on any bump that moves a footprint. With `--n=20000` that is certain.
  - **What goes wrong.** Nothing is published wrongly: with no pair recorded, 02 regenerates every frame. But the standing procedure Phase 7 is about to write into `CLAUDE.md` would produce a failure on exactly the bumps this feature exists for. The plan's own rule for that outcome ("If the warp differs on unchanged frames, reuse is unsound: stop and put option 2 … back to the owner") would then send a wrong conclusion to the owner.
  - **One fix.** Write the procedure in the script's order: install, `georef_reuse-check.R`, then 01, 02, 03, 05. Or key `footprint_unchanged` on the on-disk GeoTIFF's manifest digest, which makes the check independent of the order.
  - **Rule:** code-check.md "A proxy is not the property" ; code-check.md "A guard's scope, escape hatches, and remedies"

Checked and holding, so not findings:
- The round-1 fix. `reuse_refused()` gets the same row that `with_provenance()` labels from. The `vouched(...) or ...` short-circuit guarantees the row exists. The 03 and 02 predicates are equivalent: same fly or a recorded pair, and a `-dirty-` label only from this tree. One compares with the windows' values and the other with the installed ones, and `require_fly` plus `run_constants()` make those equal.
- The round-2a fix. Withdrawal is keyed on the installed fly, which is the `to` of every pair the run can record, so the evidence about other `to` flies is left alone, correctly. A pass records only `written_by` values among frames it judged.
- The round-2b fix. `had` is read from `uv$manifest`, which still holds every reused row (the orphan check proves it). Only the three provenance fields are copied back, and every other field is want's, equal on the key. A frame another AOI wrote earlier in the same run takes this run's provenance, which is correct.
- Stale doc, not behaviour: the `aoi_georef_manifest_unvouch()` roxygen (`scripts/aoi.R:710-711`) still says the merge keeps reused rows "as they are". Since 0692b2b it keeps only their provenance.
- `cog_parallel-check.py` uses `with_provenance()`, not `cog_meta()`. That is right, because `_reused` would refuse every frame written into its empty temp tree.
- No selected frame lacks a GeoTIFF (ledgers: 0 `georef_failed`), so the `--n=20000` census will not fail on `no_geotiff_on_disk`.
- `uv run pytest tests/ -q`: 141 passed. `Rscript tests/test_aoi.R`: all assertions passed.
