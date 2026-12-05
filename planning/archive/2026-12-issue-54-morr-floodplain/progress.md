# Progress — Add the MORR ff04 floodplain (upper Wedzin Kwa) (#54)

## Session 2026-12-04

- Plan-mode exploration — phases approved by user
- Created branch `54-add-the-morr-ff04-floodplain-upper-wedzi` off origin/main
- Scaffolded PWF baseline from issue #54 with approved phases
- Next: start Phase 1

## Phase 1, 2026-12-04
- Completed: floodplain-type tests in `tests/test_aoi.R`: registry, multihash, layer pick, query shape, window filter, source guard. Run red: every new assertion fails or the run halts on the missing functions, and every pre-existing assertion passes.
- `aoi_multihash_ok()` became `aoi_multihash_check()`: it returns the digest or refuses.
- Plan review spawned in the background at 2026-12-05T01:56Z.
- Next: Phase 2.

## Phase 2, 2026-12-05
- Completed: the `floodplain` type (`aoi_floodplain_read()`, `aoi_multihash_check()`, `aoi_floodplain_pick()`, `aoi_fetch_query_shape()`, `aoi_window_keep()`, source record and guard), `morr_ff04` registered, DEM from the bbox, the report's source line, `no_rotation_rule` (owner's decision, asked mid-build after the plan review found the `bc4xxx` gap).
- Live smoke test: 473.37 km², a 115,132-vertex multipolygon in EPSG:3005, sha256 matching the item, resolved in 5 s. The window filter keeps all 17,557 staged frames in 5 s, and the bbox query covers 26,200 frames (3 WFS pages).
- `/code-check` on the code before the build, 3 rounds:
  - round 1: the source record covered the file, not the polygon;
  - round 2: a defect inside a fix, the withholding rule keyed on `selection_basis`, plus the DEM left unchecked;
  - round 3: clean, ending on an enumeration of the 15 places the mechanism (a guard keyed narrower than its property) reaches, all exact. One docstring it made stale was fixed.
  Every new guard is mutation-checked.
- Plan review: `review-plan.md`, folded into `task_plan.md`.
- Next: Phase 3, from this commit, clean tree.

## Phase 3, 2026-12-05
- Completed: the local build on `fcad261`:
  - 01: 26.7 min, then a retry of 43.7 min after a transient cluster failure;
  - the gate before 02, which passed;
  - 02: 31.7 min, 10,900 to write and 2 `georef_failed`;
  - 03: 23.3 min, 10,898 written and 10,101 unchanged byte for byte;
  - 05: 8.2 min, 20,999 items, none of the published missed;
  - `stac_validate.py` passes;
  - the old item JSONs are byte-identical to the bucket;
  - the render check.
  Numbers are in `findings.md` and logs in `data/logs/rebuild54/`.
- Filed #60 (measure the 1964 `bc4xxx` rolls).
- Nothing published.
- Next: Phase 4 docs.

## Phases 4 and 5, 2026-12-05
- Completed:
  - docs: CLAUDE.md, NEWS `## Unreleased`, README.Rmd re-rendered to README.md and index.html, scripts/README.md;
  - issue #54's body updated with the build;
  - #60's counts corrected to the built window.
- Branch `/code-check`, rounds 4–6 on the claims:
  - round 4: six claim defects, the count of new frames among them;
  - round 5: defects inside round 4's fixes, two cut back rather than reworded;
  - round 6: a terminal enumeration of 51 claims, two fixed.
  Verdict: enumeration, 6 rounds, `review-verdict.md`. `pipeline_sha` stayed `fcad261a0c57` throughout, so the build is current.
- Tests: `Rscript tests/test_aoi.R` all pass (223); `uv run pytest` 141 passed.
- Subagents: one plan review and six review rounds, seven in all, past the bound of about five; each round's findings are in its file.
- Next: `/planning-archive`, `/gh-pr-push`.
