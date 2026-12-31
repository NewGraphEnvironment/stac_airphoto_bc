# Progress — Backlog move 7: lock pyarrow past the Brotli flaw and withdraw 177 misplaced frames, published once (#95)

## Session 2026-12-31

- Plan-mode exploration — phases approved by user
- Created branch `95-backlog-move-7-lock-pyarrow-past-the-bro` off origin/main
- Scaffolded PWF baseline from issue #95 with approved phases
- Plan review: no blockers, ten findings, in `review-plan.md`
- Snapshot in `data/_pre95/`: 63,241 checksums, equal to the last build's list. The first try lost one line to six
  writers sharing a file, so one process writes it now
- Phase 1: `stacs remove` is built and in review, its statement and then the whole command run against a scratch pgstac
- Phase 3: written while Phase 1 was in review. On the real published list it withdraws 177 (89, 48, 40) and keeps 20,903
