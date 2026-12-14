# Progress — Write a provenance receipt for every item through stacs (#52)

## Session 2026-12-13

- Plan-mode exploration — phases approved by user
- Created branch `52-write-a-provenance-receipt-for-every-ite` off origin/main
- Scaffolded PWF baseline from issue #52 with approved phases
- Next: start Phase 1

## Phase 1, 2026-12-14
- stacs pinned at `v0.6.0` (`pyproject.toml`, `uv.lock`, the pin test). The lock diff moves stacs alone (7 lines; rasterio, pystac and rio-stac unchanged). `uv run pytest tests/` 142 passed
- Rewrite check under the new lock: 20,999 same, 0 not (`data/logs/rewrite/20261214T043844Z.csv`, 04:13-04:38Z on 8 workers)
- `05_stac_register.py --out <scratch>` under the new lock, pre-receipt code: all 21,000 JSONs (20,999 items and the collection) byte-identical to `data/stac`
- Plan review returned (15 findings, 1 blocker); folded into `task_plan.md`, verdicts in `review-plan.md`
- Next: commit Phase 2 (already written), run the migration and the parallel check
