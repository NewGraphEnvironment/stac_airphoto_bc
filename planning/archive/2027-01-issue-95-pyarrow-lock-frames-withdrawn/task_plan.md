# Task: Backlog move 7: lock pyarrow past the Brotli flaw and withdraw 177 misplaced frames, published once (#95)

**If we do it:** the collection stops showing 177 photographs of one place under the location of another, and the pipeline's Parquet reader no longer carries a critical flaw, for one rebuild and one publish. **If we never do:** those frames stay up on the wrong ground, and the flaw stays in the lock.

## What the plan rests on

177 published frames of three film rolls (`bc82049` 48, `bc82050` 40, `bc89069` 89) show other ground
than where they are published. The owner decided on 2026-12-30 to withdraw them until they are placed
(#94; placing them is #91). Separately, the locked `pyarrow` 25.0.1 carries a critical memory flaw
fixed in 26.0.1 (#93). Any lock change rewrites every receipt, so both go out in one build and one
publish. The outcome: a collection of 20,903 items, the 177 files of each kind still in the bucket with
nothing linking to them, and a build that cannot bring them back by itself.

What the exploration found:

- The 177 are selected in `morr_ff04`'s ledger only, all by footprint. Each has a GeoTIFF, a COG, an
  item JSON and a receipt on disk (177 of each, counted). **All four must move aside**, not only the
  first two the issue names: a leftover item JSON makes `stac_validate.py` fail and would be synced.
- `scripts/03_cog.py` and `scripts/05_stac_register.py` already refuse a file for a frame no ledger
  selects, so one left behind stops the build.
- `scripts/05_stac_register.py` keeps every published link in three places: the merge, the two "must only
  grow" checks, and `--require-all-published`. All three must except the listed ids and nothing else.
- Withdrawing them does not shrink the extent: the bounding box and dates of the other 20,903 items are
  the same as with them. The extent checks stay as they are.
- `scripts/04_s3_upload.R` needs no change: it never deletes, and its backup check is by id, so unlinked
  files do not trip it.
- `uv lock --upgrade-package pyarrow==26.0.1` on a scratch copy moved only `pyarrow`.
- stacs v0.6.0 deletes nothing, and its `verify` fails on ids registered but no longer published. The
  database has a per-item delete that raises when the id is absent, so one statement over a list either
  removes all of them or none.
- The lock moves for both `pyarrow` and stacs, so **the stacs release comes first** and one rewrite
  check covers the final lock.

## Decided at the gate

- **The 177 leave the API by a new stacs command, pinned here** (the owner, 2026-12-31). The answer
  includes merging that stacs pull request and releasing it as v0.7.0 once its tests and review pass.
- **`bc5255` 203 and 204 go out with this publish** (the owner, 2026-12-31).
- **Withdrawal is by roll, in a tracked list** (mechanism, from the issue): all 177 are whole rolls, and
  #91 puts a roll back by deleting its row.
- **05 works out the withdrawn ids from the roll list and the windows** (mechanism), and refuses if a
  ledger still selects one, so the list and the ledgers cannot disagree. A withdrawn published id in no
  window counts as lost, and the run stops.
- **The local files move to a folder outside the trees the stages read** (mechanism); nothing is deleted.
- **The publish is not part of this run.** It follows the merge, on the owner's word, as in moves 5 and 6.
- No comment on #95, #93 or #94 asks for anything: they have none.

## Phase 1: Removal of named ids in stacs

In the stacs repository, on its own issue, branch and pull request.

- [x] File the issue there, then write failing tests in `tests/test_register.py` using its ssh stub, with
      the fake launcher extended to answer the delete
- [x] `stacs remove --config stacs.toml --ids-file ids.txt [--dryrun]`, reusing `_read_ids_file()`,
      `collection_item_links()`, `_api_probe()`, `probe()`, `_send()` and `remote_script()`'s guards
      (line count, database check, success line)
- [x] It refuses before writing when an id is still linked by the published collection, when the
      collection id does not match, or when the list is empty. Ids the API already lacks are reported and
      skipped, so a second run is safe
- [x] The removal is one statement, scoped to the collection, all or nothing. Afterwards it reads the ids
      back and fails if one is still served. It never touches the collection row
- [x] README, `CLAUDE.md` ("upsert-only" becomes "nothing is removed except ids named to `remove`") and
      `NEWS.md`; each new guard is removed once to see its test fail
- [x] Review the branch (done, three rounds), open the pull request, merge once CI passes, release v0.7.0

## Phase 2: Batch 11, the lock (#93)

- [x] Before building: the backlog's members re-check for batch 11, as /planning-init step 4 gives it
- [x] Snapshot first: copy `data/window` to `data/_pre95/window`, and a sha256 list of `data/stac` and every
      item's recipe id to `data/_pre95/`
- [x] Pin stacs v0.7.0 in `pyproject.toml` and `tests/test_stacs_config.py`, then
      `uv lock --upgrade-package pyarrow==26.0.1 --upgrade-package stacs`; only those two packages move
- [x] `uv run python scripts/cog_rewrite-check.py` over all 21,080 COGs, before any stage runs and before
      any file moves. Run it in the background with a deadline, alone
- [x] (Not needed: none differed) If any COG differs: put `pyarrow` back, keep the stacs pin, run the check again, set batch 11 back to
      "not yet in a move" in `planning/backlog.md`, and go on with the withdrawal
- [x] `NEWS.md` under `## Unreleased`

## Phase 3: Batch 12, the withdrawal code, tests first (#94)

- [x] Before building: the backlog's members re-check for batch 12, as /planning-init step 4 gives it
- [x] `tests/test_aoi.R`, failing first: a listed roll is withheld though published; an unlisted one is not; a
      list with no rows withholds nothing; a missing, duplicated or blank roll is refused; `withdrawn` is a
      ledger reason
- [x] `tests/test_stac_register.py` (new), failing first: exactly the listed published ids leave the
      collection; one other lost id still fails, with and without `--require-all-published`; a withdrawn
      frame still selected in a ledger is refused; a withdrawn published id in no window is refused; a
      second run after the publish removes nothing and passes
- [x] `data-raw/withdrawn_roll.csv`: `film_roll`, `reason`, `issue`, `date`; three rows
- [x] `scripts/aoi.R`: `aoi_withdrawn_rolls()`, `withdrawn` in `aoi_reasons()`, its line in
      `aoi_report_write()`. `scripts/01_fetch.R`: the reason comes after `footprint_misses_aoi` and before
      every other, so it wins over "already published"
- [x] `scripts/05_stac_register.py`: pull the merge into a function the tests can call, drop the withdrawn
      ids from it, except them in the loss checks and in `--require-all-published`, and print how many
      were withdrawn from each roll
- [x] `scripts/README.md`: the list, and how a roll goes back
- [x] After the plan review: `run_pipeline.sh` and `06_catalogue_promote.sh` say what now removes ids, and 05
      writes the withdrawn ids to `data/stac/withdrawn_ids.txt` for the removal
- [x] Both test suites, side by side; then review the branch before building, so no fix moves the
      pipeline commit after 01 has run

## Phase 4: The build

Started on a committed tree. The stages run one by one, never `scripts/run_pipeline.sh`, which ends in the
upload.

- [x] `scripts/01_fetch.R` for every area, in three processes as in the last build
      (`neexdzii_kwa`; `morr_ff04`; the three southeast areas)
- [x] `scripts/window_agree-check.py --snapshot data/_pre95/window` passes: no footprint, bearing or COG tag
      moved. The ledgers show 177 `withdrawn`, 48, 40 and 89, and no other frame changed outcome
- [x] Move the 177 GeoTIFFs, COGs, item JSONs and receipts to `data/withdrawn/`, keeping their paths.
      The list comes from the ledger; stop unless it is 177 of each
- [x] `scripts/02_georef.R`, then `scripts/03_cog.py`: no COG written, 20,903 unchanged
- [x] `scripts/05_stac_register.py --require-all-published --out` to a scratch folder: 177 withdrawn, 20,903
      items, and items differ from those on disk only in the receipt checksum. Then the same into
      `data/stac`, and `scripts/stac_validate.py`
- [x] Compare with the snapshot: 177 of each file gone, no other COG checksum and no recipe id changed

Machine times in the last build, with the Mac busy: 01 2 h 23 min, 02 50 min, 03 35 min, 05 17 min,
validation 3 min. 05 runs twice here. The rewrite check took about 11 minutes for 10,100 frames, so expect
about twice that or more.

## Phase 5: Records and the pull request

- [x] `NEWS.md`: what was withdrawn and why, and how a roll goes back
- [x] `README.Rmd` and `README.md`: 20,903 photos, the badge (still 20,999), and the known issue reworded
- [x] `CLAUDE.md`: counts, the withdrawn list, `stacs remove` in the registration section, the known issue;
      `research/collection_history.md` (the build) and `research/rotation_placement.md`
- [x] Review what changed since Phase 3, archive the planning files, open the pull request

## Owed at the end (reported, done after merge)

- [ ] The publish, on the owner's word. Look at the pictures of `bc5255` 203 and 204 first. Then sync,
      register every item, remove the 177 ids, and verify: 20,903 published and registered, no orphans.
      The render check then expects the published copies of 203 and 204 to match
- [ ] Confirm by exact key that the 177 COGs, items and receipts still answer in the bucket
- [ ] Cut the next version tag, refresh the published-id snapshot, and add the date, tag, backup stamp and
      bucket size to `research/collection_history.md`
- [ ] Mark #93, #94, #95 and #88's owed publish done by hand once the publish has verified

## Validation

- [x] Tests pass
- [x] `/code-check` clean (each commit, or once over the branch with `/code-check branch`)
- [x] PWF checkboxes match landed work
- [x] `/planning-archive` on completion

How each change is proved:

- **The lock moves no picture:** the rewrite check reads 21,080 same, none different.
- **Only the listed frames leave:** the tests plant one extra lost id and must fail on it; the real build
  is compared with the snapshot by COG checksum and recipe id, since every item's bytes move with the lock.
- **They do not come back:** 01 on the published snapshot, which still lists all 177, withholds them.
- **They can come back:** with a roll's row deleted, the tests select it again.
- **stacs removes only what it is told:** its tests run the real remote script against a fake database
  launcher, and each guard is shown to fail when taken out.

## Critical files

`scripts/aoi.R`, `scripts/01_fetch.R`, `scripts/05_stac_register.py`, `data-raw/withdrawn_roll.csv` (new),
`tests/test_aoi.R`, `tests/test_stac_register.py` (new), `tests/test_stacs_config.py`, `pyproject.toml`,
`uv.lock`; in stacs, `src/stacs/register.py`, `src/stacs/cli.py`, `tests/test_register.py`.
