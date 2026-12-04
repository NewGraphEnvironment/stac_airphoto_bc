# Plan review for #53 (Plan agent, 2026-12-04, spawned 18:39Z)

Read against the issue, #37 and the code; findings probed and given a verdict below.

## Blocker
1. `cog_parallel-check.py` writes into empty temp dirs, so a reuse guard inside `convert()` would refuse every reused frame there. **Folded, already handled:** the check lays provenance on with `with_provenance()`, which sets no `_reused` flag, so its frames write as 03 would on a cold tree. Verify by running it.

## Gap
2. A guard inside `convert()` stops at the first refused frame. **Folded:** `convert()` returns a `refused` status for a reused frame whose COG would change, replacing nothing; `main()` lists every one after the run and exits 1.
3. Consumers the plan missed. **Folded:**
   - `cog_worker` passes `meta` through, and the flag is a meta key, so no signature changes.
   - `georef_parallel-check.R`'s merge call keeps the default `reused = character()`.
   - `--check-determinism` uses the overlaid meta.
   - `scripts/README.md` and the `stac_validate.py` docstrings join Phase 7.
4. `load_windows()` checks agreement for a shared frame only on rotation, placement and digest; its other tags come from whichever window sorts first. **Folded:** the agreement check covers every field 03 tags.
5. With pipeline_sha out of the key, a GeoTIFF written from a dirty tree could be reused and published. **Folded:** 02 does not reuse a row whose pipeline_sha is `-dirty-` unless it equals this run's.
6. The migration must refuse a row whose GeoTIFF or COG is missing. **Folded.**
7. #37: share 06's id derivation and compare as character. Re-run 06 after publishing, since 888782 makes 10,101 items. **Folded** (helper, and an Owed item).

## Assumption
8. `georef_reuse-check.R` is a procedure, not a control. **Folded, in part:** 02 refuses to reuse a GeoTIFF written by another fly unless a passing reuse check is recorded for that pair of flies (`data/raw/georef/reuse_checked.csv`, written by the check on success). For this bump the check runs over every frame, not a sample. A change to 02's own `fly_georef()` call is not gated; CLAUDE.md says to delete the GeoTIFFs, or run the check, when that call changes.
9. A uv.lock bump or a 03 change that moves COG bytes now refuses every reused frame, and the remedy regenerates them under the current fly. **Accepted as designed:** changed bytes need a new label. Documented in CLAUDE.md.
10. A rebuilt frame names a branch commit. **Holds:** `/gh-pr-merge` merges with a merge commit, which keeps it reachable.

## Ordering
11. A `scripts/` commit after Phase 6 starts breaks the run. **Folded:** Phase 6 (the rebuild) starts after the last `scripts/` commit, so `/code-check branch` runs before it. A fix after that means re-running from 01.
12. Phase 1 reads the old windows (`require_fly = FALSE`); the migration runs before any new-schema reader. **Already so.**

## Acceptance
13. "Expect 264" applies to published NK frames, not the whole window. **Folded:** expectations are stated per published or selected frame.
14. Diff every tagged window field, not only the digest. **Folded:** the reuse check also compares `footprint_basis`. `rotation`, `rotation_source` and placement come from tables the branch does not change, and catalogue fields from caches 01 does not refresh.
15. 02's per-AOI log miscounts shared frames. **Folded:** count across the whole run, by mtime.
16. The item-JSON diff and the `--expect-same` check are verifiable. **Holds.**
