# Progress — Backlog move 2: georef code before the next build (#74)

## Session 2026-12-22

- Plan-mode exploration — phases approved by user
- Created branch `74-backlog-move-2-georef-code-before-the-ne` off origin/main
- Scaffolded PWF baseline from issue #74 with approved phases
- Next: start Phase 1
- Phase 1: `aoi_dbl()` and `aoi_ledger_read()`; on the live tree the manifest and all five ledgers now read and write back byte-identical (manifest: 2,005 lines moved before)
- fly 0.24.3 installed (no running R job had fly open); the floor needs it
- Phase 2: `aoi_georef_write()`, `aoi_georef_partials_sweep()`, the floor, the rotation refusal, the pinned call. Each guard went red with its defect restored
- Plan review folded (`review-plan.md`)
- Phase 3: `aoi_roll_neighbours()` at ±2, `window_agree-check.py`, called by 02 and the harness through `aoi_windows_agree()`
- Phase 4: docs. Next: `/code-check branch`, then Phase 5
- 2026-12-22: `/code-check branch` round 1 and the full fly 0.24.3 reuse check started together on 15e2b36; neither has reported. The reuse check runs a copy of the script with `options(warn = 1)`, so its log shows each warning
- Code-check round 1: 6 findings, all fixed. `--snapshot` now compares rotation, shift and every other COG tag value, not only footprint and bearing; `test_pipeline.R` checks the windows before it downloads; four doc statements corrected
- Code-check round 2: 3 findings, all fixed; one was inside round 1's fix (`--snapshot` missed the `FILENAME` tag), so the comparison is rebuilt on 03's own `frame_tags()` and round 3 is an enumeration
- Code-check round 3, an enumeration of 37 claims and 17 guards: 5 findings, all text, all fixed (two by cutting the clause, since those sentences had been reworded twice). No code changed
