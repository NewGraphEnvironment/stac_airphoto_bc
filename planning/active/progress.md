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
- Code-check on the withdrawal code: round 1, 3 findings; round 2, 3 findings, one inside a round 1 fix, so the loop ends by
  an enumeration, not a quiet round. The two readers of the roll list now take a roll by one pattern over the whole line;
  8,000 random malformed lists read the same in both. Round 3 is still to run, with the lock and the records in its diff
- The build's scripts are ready in `data/logs/rebuild95/`: `run_01.sh`, `ledger_compare.py`, `move_aside.py [--go]`, `compare.py [folder]`
- The records are drafted: `CLAUDE.md`, `NEWS.md`, `README.Rmd`, `README.md`
- stacs, its branch `26-remove-named-items`: round 1, 4 findings, fixed; round 2, 4 findings, **not fixed yet** (its archive
  folder's `review-round2.md`): one set-based delete with a count check that rolls back, instead of a delete per id, which
  fails above about 1,100 ids on pgstac 0.9.6; other spellings of a link the still-published check misses; a failed read-back
  that reads as a refusal; and the README's dryrun paragraph. Then round 3 and an enumeration, the pull request, v0.7.0
- Next: those four stacs fixes, then Phase 2's lock and rewrite check
- The records are committed as drafts, ahead of what they describe: `NEWS.md` already says `pyarrow` 26.0.1 and stacs v0.7.0,
  which Phase 2 makes true, and the counts are what the build must reach
- Check scripts kept beside the build's, in `data/logs/rebuild95/tools/`: the guard-removal runs for both repositories, the
  comparison of the two list readers, stacs against a scratch pgstac, and the reviewers' instructions and material
