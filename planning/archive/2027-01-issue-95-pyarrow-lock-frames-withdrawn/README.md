## Outcome

Backlog move 7. 177 published frames of three film rolls, `bc82049` (48), `bc82050` (40) and `bc89069` (89), show other ground than where
they are published, so they are withdrawn until they are placed (#94, placed under #91). A tracked list, `data-raw/withdrawn_roll.csv`, holds a roll out
of every build, while a build still refuses to lose any other published frame. The same build locks `pyarrow` 26.0.1, past a critical
flaw in its Brotli decoder, and stacs v0.7.0, whose new `remove` command was written for this withdrawal (#93). The local build passed every
check. **Nothing is published yet.** What was learned: one fact about the published set was stated in many places, and each review round
found a copy the last fix had missed, until a round listed them all.

## Measurement

The build: [`research/collection_history.md`](../../../research/collection_history.md); the three rolls: [`research/rotation_placement.md`](../../../research/rotation_placement.md).

- **The lock:** all 21,080 COGs rewrote byte for byte under it, before any stage ran.
- **Files:** of 63,241 before the build, 531 are gone (177 COGs, 177 items, 177 receipts), one was added (`withdrawn_ids.txt`), and no COG moved.
- **Items:** 20,903 of 20,903 pass validation. Each differs from before only in its receipt's checksum, and no recipe id moved. The extent is the same.
- **Labels:** `assumed_by_series` 11,519 frames on 228 rolls before, 11,342 on 225 after.
- **Time, on a busy machine:** rewrite check 3 h 42 min; 01 3 h 9 min, then 2 h 48 min for `morr_ff04` again after its download workers failed to
  connect; 02 4 h 44 min; 03 2 h 47 min, after a first run stopped at 76 minutes by a time limit; 05 37 min; validation 4 min.
- **Review:** four rounds, 3, 3, 4 and 2 findings, all fixed. Round 2 found one inside a round 1 fix, so rounds 3 and 4 were enumerations.
- **Tests:** 371 R checks and 348 Python tests pass.

## Evidence

Local, not tracked: `data/logs/rebuild95/`, and the snapshot taken before the build, `data/_pre95/`. The withdrawn frames' local files are in `data/withdrawn/`.

## Owed

All done 2027-01-01: published as v1.6.0 (`research/collection_history.md`, #88 and #95).

- The publish, on the owner's word. Look at the pictures of `bc5255` 203 and 204 first. Then sync,
      register every item, remove the 177 ids, and verify: 20,903 published and registered, no orphans.
      The render check then expects the published copies of 203 and 204 to match
- Confirm by exact key that the 177 COGs, items and receipts still answer in the bucket
- Cut the next version tag, refresh the published-id snapshot, and add the date, tag, backup stamp and
      bucket size to `research/collection_history.md`
- Mark #93, #94, #95 and #88's owed publish done by hand once the publish has verified

Closed by: the pull request for branch 95-backlog-move-7-lock-pyarrow-past-the-bro
