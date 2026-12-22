## Outcome

Backlog move 2 (#74) in one PR: the georeferencing code the next build runs on, changed under one `pipeline_sha`. Nothing was published.
- **Manifest and ledgers (#70).** Doubles are read with arrow's exact cast, so 02 writes back what it read.
- **One warp path (#57, #68).** 02 and `test_pipeline.R` both go through `aoi_georef_write()`. fly 0.24.3 is the floor, and 02 deletes the hidden partial files a killed run leaves.
- **Reuse key (#59).** Each input it leaves out is closed by a check or recorded with its reason. No column was added.
- **Windows (#64).** `window_agree-check.py` runs inside 02 before anything is deleted, and rolls are padded to two frames each side.

What was learned: fly's atomic rename does not remove the need to drop manifest rows before a warp. A run killed after the rename leaves a whole new file under a row that names another fly. And a comparison built from a hand-written list of fields misses one: `--snapshot` first compared two fields, then a longer list that lacked `FILENAME`, and is now built on 03's own `frame_tags()`.

Two wrong turns in the proof. The dry run's copy of `data/` was taken while the reuse check was still running, not after it, so the finished `reuse_checked.csv` was copied in before 02 ran. And the first kill test proved only the manifest half, because its one partial file was renamed into place just before the kill landed; it was repeated until a partial survived.

After this merges, 02 refuses the current windows until 01 has run for every AOI.

## Measurement

Details in [`research/build_checks.md`](../../../research/build_checks.md); all on 2026-12-22.
- **Manifest:** an untouched read and write moved 2,005 of 20,999 lines before, 0 after.
- **Padding:** bearings at one and at two frames differ on 0 of 35,220 window rows; two frames equal the whole roll.
- **Reuse check, fly 0.24.3:** 20,999 of 20,999 GeoTIFFs byte-identical, tags included; 62 minutes.
- **Dry run of 01, 02, 03 and 05:** 0 frames moved, 0 GeoTIFFs and 0 COGs written, 0 items and 0 receipts changed.
- **Killed run:** 0 manifest rows left for 173 deleted frames; 173 of 173 rebuilt byte-identical.
- **Harness:** 42 of 42 frames byte-identical, each with a manifest row. **Serial against parallel:** 511 of 511 identical.
- **Warnings:** the check's "50 or more" are 270, all fly's. They showed 22 published frames that keep their black collar, filed as #78.
- **Review:** 6, 3 and 5 findings over three rounds, all fixed; one was inside an earlier fix. The last round enumerated 37 groups of claims and 17 guards.
- **Tests:** `tests/test_aoi.R` all assertions, none skipped; pytest 224 passed.

One gap is left: no test notices if `test_pipeline.R` stops filtering its sample by the ledger.

## Evidence

`data/logs/reuse/20261222T160002Z/`, `data/logs/parallel/20261222T193950Z-georef/` (local, not tracked)

Closed by: the pull request for branch 74-backlog-move-2-georef-code-before-the-ne
