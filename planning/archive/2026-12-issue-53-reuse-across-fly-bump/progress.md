# Progress — Rebuild on fly 0.24.1: 264 published Neexdzii Kwa frames face the wrong way at flight-line ends (#53)

## Session 2026-12-04

- Plan-mode exploration — phases approved by user (waited for fly 0.24.2, released 18:32Z, the DEM-read speedup)
- Created branch `53-rebuild-reuse-unchanged-frames` off origin/main
- Scaffolded PWF baseline from issue #53 with approved phases
- Next: start Phase 1

## Phases 1–5, 2026-12-04
- Phase 1: fly 0.24.2 (`69b7b4c`) installed. `georef_reuse-check.R` written and run: 264 published NK frames change, as the issue measured, plus 8 in se_a/b/c (272 unique). 1,495 of 1,495 sampled unchanged frames warp byte-identical.
- Plan review returned at about 18:46Z; folded into `review-plan.md` and the phases.
- Phases 2–5: tests first, then 02 reuse and manifest `fly_version`, then 03 and 05 provenance from the manifest, then the #37 check. Commits `977cb5c`, `a861d3a`, `e323a5d`.
- Phase 6 began early on two local-only steps, so the reuse check could read the new schema: the snapshot to `data/_pre53/` and the manifest migration (10,100 rows → `0.19.0`; old file at `manifest.csv.pre53`).
- Next: `/code-check branch`, then the rest of Phase 6 on the final code.

## Code-check and Phase 6, 2026-12-04
- `/code-check branch`: 4 rounds, ended clean, no defect inside an earlier fix (`review-verdict.md`). Round 1: 03 now applies 02's reuse rules (`70e9e69`). Round 2: the reuse check withdraws before it records, and reused rows refresh `source` (`0692b2b`). Round 3: the warp verdict is keyed on the manifest's digest (`7bb99ce`). Round 4: clean.
- Docs for the reuse mechanism committed in `efe81cc`. Markdown only; `pipeline_sha` stayed at `7bb99ce484d7`.
- Phase 6 on the final code:
  - reuse check over every frame: 9,828 of 9,828 identical;
  - 01, 02, 03 and 05, then `stac_validate`: 273 rebuilt, 9,828 reused byte for byte, 10,101 items valid;
  - render check as expected.
- Next: Phase 7 (NEWS, CLAUDE.md Current State, issue body), a code-check round over the docs, archive, PR.
