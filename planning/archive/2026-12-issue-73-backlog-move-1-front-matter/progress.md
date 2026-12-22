# Progress — Backlog move 1: repo front matter, and CLAUDE.md under budget (#73)

## Session 2026-12-21

- Plan-mode exploration — phases approved by user
- Created branch `73-backlog-move-1-repo-front-matter-and-cla` off origin/main
- Scaffolded PWF baseline from issue #73 with approved phases
- Next: start Phase 1

## Phase 1, 2026-12-21

- Completed: the shared sticker template copied over `data-raw/make_hexsticker.R` and run (both PNGs checked: `stac` / icon / `airphoto bc`); `LICENSE` (MIT, 2026); `README.Rmd` title line with the sticker, `pagetitle:`, `stac_elevation_bc` in both places, a License section; README.md and index.html re-rendered; NEWS `## Unreleased`.
- Next: Phase 2

## Phase 2, 2026-12-21

- Completed: CLAUDE.md 36,183 → 28,168 bytes above the marker (the drift check's awk count), below the marker byte-identical (`cmp`); `research/README.md` and eight topic files, each with its provenance line; `--dryrun` reworded for stacs v0.6.0 in CLAUDE.md and `scripts/README.md`. A diff check found every removed line in `research/` or the new CLAUDE.md, except lines reworded or split on purpose, each read by hand.
- Tests: `uv run pytest` 202 passed; `Rscript tests/test_aoi.R` all assertions passed.
- Next: Plan review findings, `/code-check branch`, archive, PR

## Review, 2026-12-21

- Plan review (background, beside Phase 1): 10 findings, folded or declined in `review-plan.md`; four rules the move had taken out of CLAUDE.md went back.
- `/code-check branch`: five rounds, ended by enumeration (`review-verdict.md`). Round 1: private refs in planning text (rewritten out of the unpushed commits) and a dropped "take 90". Round 2: the source record's floodplain scope, and #23's count (10,100). Round 3, 101 sentences enumerated: 7 wrong (the backup list's completeness, the 05 half of the shared-frame rule, a research header). Round 4, 49 rows: the 05 half again, put back in the base text's words. Round 5, 19 rows: 0 wrong.
- CLAUDE.md lands at 28,612 bytes above the marker.
- Next: `/planning-archive`, then `/gh-pr-push`
