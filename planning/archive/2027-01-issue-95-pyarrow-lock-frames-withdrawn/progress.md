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
- stacs, its branch `26-remove-named-items`: three rounds, 4, 4 and 3 findings, all fixed, two inside earlier fixes; it ended on
  an enumeration of 24 inputs, 32 exits and 63 sentences. The removal is now one DELETE over the whole list (177 ids in
  0.8 s on pgstac 0.9.6, 0.4 s on 0.10.0), refused while the collection links a named id or an item the API lacks, so it
  runs after the registration. 1,136 tests pass. No verdict file there: the branch has no plan
- Round 3 on the withdrawal code, an enumeration (48 places that hold something about the published set, 18 ways a link leaves
  or stays): no way to lose or keep a wrong item; 4 findings in documents, fixed. `index.html`, the served page, renders
  from `README.Rmd` too, which the plan missed. What is left for round 4 is the lock, the pins and the build's records
- Phase 1 done: stacs PR 27 merged and v0.7.0 released, 2026-12-31. Its CI passed after the merge, and a commit on its main points the
  README's install line at v0.7.0, which the tag had left at v0.6.0
- Phase 2: the lock moved `pyarrow` to 26.0.1 and stacs to v0.7.0 and nothing else. The rewrite check started 16:00 UTC on 8
  workers, in the background: `data/logs/rebuild95/rewrite.log`, and `rewrite_end.txt` when it ends (`rc=0` is a pass). No stage
  runs and no script changes until it does
- Next: on a pass, Phase 4: `bash data/logs/rebuild95/run_01.sh` in the background, `ledger_compare.py`, `move_aside.py --go`, then 02,
  03 and 05. On a difference, the plan's fallback: put `pyarrow` back and keep the stacs pin
- The records are committed as drafts, ahead of what they describe: `NEWS.md` already says `pyarrow` 26.0.1 and stacs v0.7.0,
  which Phase 2 makes true, and the counts are what the build must reach
- Check scripts kept beside the build's, in `data/logs/rebuild95/tools/`: the guard-removal runs for both repositories, the
  comparison of the two list readers, stacs against a scratch pgstac, and the reviewers' instructions and material
- Phase 2 done: the rewrite check read 21,080 same, 0 not, in 3 h 42 min (16:00 to 19:42 UTC) on a busy machine, so the lock
  stands and the fallback is not needed
- Phase 4 started 19:43 UTC: 01 for every area, in the background (`01_*.log` and, at its end, `01_end.txt` in
  `data/logs/rebuild95/`). No file under `scripts/` or `data-raw/` changes until 05 has run
- stacs v0.8.0 came out the same day, from other work: it can read the STAC host from the environment. This build stays on v0.7.0,
  since moving the lock again would need the rewrite check again
- 01's first run (19:42 to 22:51 UTC) finished for four areas and stopped for `morr_ff04` at its eighth year: 6 of 6 local R
  workers did not connect within 125 s, on a busy machine. No download failed. The window was written, the ledger was not.
  The four finished ledgers match the snapshot row for row
- `morr_ff04` re-run alone from 22:53 UTC on the same pipeline commit, with 10 minutes for workers to connect
  (`run_01_morr.sh`; `01_end.txt` when it ends). The first run's log is kept as `01_morr_ff04.failed1.log`
- 01 done: `morr_ff04`'s re-run ended rc 0 at 01:40 UTC on 2027-01-01 (2 h 48 min). `ledger_compare.py` OK: 177 to `withdrawn`
  (48, 40, 89), `bcd13305`'s two back to selected until 02, nothing else. The windows agree and all 35,220 frames are as in
  the snapshot. 708 files moved to `data/withdrawn/`; 20,903 COGs left. 02 then 03 started 01:42 UTC (`run_02_03.sh`,
  `0203_times.txt`, `0203_end.txt`)
- PR #96 merged to main during the build: the STAC host's ssh target is now `STACS_HOST`, passed with `--host`. It leaves the
  lock alone but changes `scripts/`, so main is merged only AFTER 05 has written `data/stac` and validated. It conflicts in
  `scripts/run_pipeline.sh` and `scripts/06_catalogue_promote.sh` (the printed `register` text). In that merge every
  `stacs remove` line gains the same `--host` (`scripts/run_pipeline.sh`, `scripts/README.md` twice, `CLAUDE.md`); v0.7.0
  takes it
- 02 done, rc 0, 01:40 to 06:25 UTC on 2027-01-01 (4 h 44 min, against 50 min last build: a busy Mac). 12,456 of `morr_ff04`'s
  12,458 georeferenced, no GeoTIFF rewritten, manifest unchanged. The ledgers still differ from the snapshot only by the 177
- 03's first run was stopped at 76 minutes by this run's own 6 h limit over both stages. It had written nothing. 03, 05 into
  `data/_scratch95`, 05 into `data/stac`, the validation and the comparisons now run in one chain that stops at the first
  failure, started 07:43 UTC: `run_rest.sh`, `rest_times.txt`, `rest_end.txt`
- Phase 4 done, 11:57 UTC on 2027-01-01 (the chain started 07:41). 03: 0 written, 20,903 unchanged (2 h 47 min). 05 into the
  scratch folder and then `data/stac`: 20,903 items, 177 links lost (48, 40, 89), extent the same. Validation 20,903 of 20,903.
  `compare.py` OK on both: 177 of each file gone, no COG moved, no recipe id moved, items differ only in the receipt's checksum
- Next: merge main (PR #96), then review round 4
- Main merged (PR #96); the two conflicts were wording, both sides kept, and every printed `stacs remove` line takes `--host`.
  348 Python tests and `tests/test_aoi.R` pass on the merged tree. The drafted records match the build. Review round 4 next
- Review round 4, an enumeration since round 3 (43 sentences and numbers, 22 places with a `stacs` command, 28 copies of a changed
  fact, 55 locked packages, 6 passages of `index.html`): 2 findings, both wrong statements in `research/`, fixed. No code defect
