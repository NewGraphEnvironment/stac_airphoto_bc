# Progress — Run 02 georef and 03 COG writing in parallel (#55)

## Session 2026-12-04

- Plan-mode exploration — phases approved by user
- Created branch `55-run-02-georef-and-03-cog-writing-in-para` off origin/main
- Scaffolded PWF baseline from issue #55 with approved phases
- Next: start Phase 1

## Phase 1, 2026-12-04
- Completed: `convert()` / `convert_all()` / `--workers` in `03_cog.py`; `scripts/cog_worker.py`, the importable shim a spawned worker reaches `convert()` through (03 cannot be imported by name, and the tests load it as `cog`); `scripts/cog_parallel-check.py`; 6 new tests (pool = serial bytes, second run unchanged, failing frame named in both modes, dead worker named). Restore-the-bug: swallowing a pooled frame's error turns the failing-frame test red.
- Smoke: 40 frames, 40 identical, serial 14.7 s, 8 workers 3.7 s (3.9x), worker peak RSS 289 MB.
- Next: Phase 2

## Phase 2, 2026-12-04
- Completed: `aoi_georef_inputs()` (02's input loading, shared with the check), `aoi_georef_jobs()`, `aoi_georef_job()`, `aoi_georef_capture()`, `aoi_georef_run()`, `aoi_georef_cluster()` / `_stop()`, `aoi_georef_manifest_merge()`, `aoi_georef_workers()`, `aoi_workers_arg()`, `aoi_georef_chunks()` in `scripts/aoi.R`; `02_georef.R` restructured (all years checked, then stale unlinks, then one run, then one manifest merge); `scripts/georef_parallel-check.R`.
- Plan review returned mid-phase (`review-plan.md`). Fixed: B1 (whole-roll sample), B2 (check skips the fly-match and drift checks; this tree's windows are from an older fly), G2, G3, G4, G6, G7, G11. Plan corrected for G1, G5.
- Caught by the tests: `clusterApplyLB()`'s own `fun` formal swallowed the job function passed as `fun =`; renamed `job_fun`. The read-before-work source guard in `test_aoi.R` was rewritten for the new layout and shown red with the ledger check removed. Relay and missing-frame guards shown red with each removed.
- Smoke: 111 frames (whole rolls), all identical, serial 27.3 s, 8 workers 15.1 s (1.81x), worker peak RSS 566 MB.
- Next: Phase 3

## Phase 3, 2026-12-04
- Completed: both checks at the 500-frame default. 03: 500/500 identical, 4.18x. 02 (first design): 530/530 identical but 1.5x end to end. Profiled `fly_footprint()` (94% in two `terra::extract()` per frame, filed fly#113) and revised 02 to per-year jobs with the footprints on the cluster: 530/530 identical, 4.1x (2.7x against the first run's serial time; the machine was loaded). Memory budgets set from the measured worker peaks (725 MB R, 393 MB Python).
- Next: Phase 4 docs

## Phase 4, 2026-12-04
- Completed: CLAUDE.md (pipeline rows, a "02 and 03 run in parallel" note with the parity-check commands), NEWS.md `## Unreleased`. Script usage headers were updated in Phases 1 and 2.
- Next: `/code-check branch`, then archive and PR

## Code check, 2026-12-04
- `/code-check branch`, 8 rounds (past the five-round bound; rounds 3-7 each found a real defect). R1: shared frames in the georef check, and an RSS sampler left running. R2: clean. R3: a worker killed mid-warp leaves an all-zero GeoTIFF that an old row could vouch for. R4: R3's fix missed an interrupt; replaced by `aoi_georef_manifest_unvouch()` (no row for any path being written, saved before the first warp). R5: unchecked stale `unlink()`; docs scoped per AOI. R6 (enumeration): a master killed outright leaves workers writing; PID file plus `aoi_georef_orphans_refuse()`. R7 (enumeration re-run, every row passing): the orphan refusal's doc and message, and a parse-data pin on 02's guard lines. R8: clean on that fix.
- Ended by enumeration (`review-verdict.md`, reviewed c5b8a37).
- Next: `/planning-archive`, then `/gh-pr-push`
