# Plan review — #74

By a Plan agent, 2026-12-22, beside Phases 1 and 2. No design-level blocker.

Blockers raised: 1
Owner forks: 0

| finding | verdict |
|---|---|
| B1 running `test_pipeline.R` in the clone can upload to the real bucket | folded: the clone runs a copy cut off before its COG section |
| O1 the fly floor lands before fly 0.24.3 is installed | folded: installed before the floor was committed |
| O2 `/code-check branch` after Phase 5 could edit code the proof ran on | folded: code-check runs before Phase 5 |
| O3 take the clone after the live reuse check passes | folded |
| G1 the check compares only frames two windows share; 18,399 published frames sit in one window | folded: the check also reports every frame whose window digest is not its manifest row's. Reported, not refused: a rebuild moves frames on purpose |
| G2 `load_windows()` exits on the first difference, with the wrong remedy for mixed provenance | folded: provenance first, then every difference listed, `load_windows()` last |
| G3 the harness can delete published GeoTIFFs and skips the check | folded: one helper, called by both |
| G4 `scripts/README.md` and `run_pipeline.sh` contradict the check and the floor | folded into Phase 4 |
| A1 the kill test has nothing to warp | folded: delete a set of GeoTIFFs in the clone first, SIGKILL workers too, assert no rows left |
| A2 the dry run does not exercise the write path | folded: compare the regenerated frames' pixels with the live tree |
| A3 expected differences: two `georef_failed` frames retried, ledgers rewritten exactly, windows gain neighbours | folded |
| A4 clone the contents of `data/`, which the worktree already holds in part | folded |
| S1 any code edit now means 01 for every AOI before 02 | accepted, as approved at the gate |
| S2 an aborted run leaves partial files too, not only a kill | folded: comment corrected |
| S3 the reuse check says nothing about ±2 | noted: only the dry run's snapshot does |
| `aoi_georef_manifest_write()` sorts by locale | folded: radix order, which today's file is already in |

## Files the plan names

```
scripts/aoi.R
scripts/01_fetch.R
scripts/02_georef.R
scripts/test_pipeline.R
scripts/georef_reuse-check.R
scripts/airphoto_receipt.py
scripts/run_pipeline.sh
scripts/README.md
tests/test_aoi.R
CLAUDE.md
NEWS.md
research/build_checks.md
research/parallel_build.md
research/rotation_placement.md
```
