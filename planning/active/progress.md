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
