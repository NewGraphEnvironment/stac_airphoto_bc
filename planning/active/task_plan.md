# Task: Backlog move 5: frames drawn wrong, rebuilt and published once (#87)

**If we do it:** the published frames drawn wrong are drawn right, or labelled: rolls published on an assumed scanning rotation are measured, roll `bc5688`'s 31 frames lie where they were taken, and 22 frames lose their black film collar, all in one rebuild and one publish, behind a backup guard that counts items alone. **If we never do:** frames stay published turned, about 1.6 km off their ground, or with a black collar over the map, and the next sync's backup guard can pass with an item missing.

## Context

Move 5 carries four issues that each change what published frames look like, so they
share one rebuild and one publish: the upload's backup guard counts a folder as an item
(#86), 17 film rolls publish on an assumed scanning rotation nobody measured (#81), roll
`bc5688`'s 31 frames are drawn on the wrong ground, one by about 1.6 km (#82), and 22
frames keep a black film collar (#78). The outcome is one pull request holding the code,
the measured tables and a finished local build; the sync to the bucket stays the owner's,
after the merge, as in move 3.

## Decided at the gate

By the owner, 2026-12-27 (the 17 were called "all" the rolls on a default; review round 1 counted 243,
of which 229 remain, #88):

- **Rolls (#81): all 17 that publish on a default.** The five 1972-73 rolls (`bcc73`,
  `bcc74`, `bc7434`, `bc7481`, `bc7483`; 102 published frames), `bc5674` and `bc5675`
  (7), and the ten 1971 rolls (`bc7327`, `bc7328`, `bc7329`, `bc7359` to `bc7364`,
  `bc7381`; 1,431). A roll that decides is relabelled `measured`, which rewrites its
  frames' COG tags, items and receipts even where the value holds.
- **`bc5688` (#82): shift each flight line.** Where a line's two measured frames agree
  within 200 m, the whole line moves by their mean. The measured frames are labelled
  `correlator`, the rest of the line `roll_model`. A line that does not agree is not
  moved and is asked about. Corrected in the private source table, then imported.
- **Collars (#78): `srcnodata = "0"` if it works.** Kept if the pictures show the collar
  gone and no holes inside the image; otherwise dropped, and the 22 frames recorded as a
  known issue.

By this plan (mechanism):

- **One overlap run measures old and new rolls together.** The script writes its three
  tables all or none from one run, so the run repeats the 2026-12-24 rolls, and the rows
  already in the table (`bc4261`, `bc4277`, `bcc72` at 270) must reproduce or nothing is
  written.
- **Pictures come before the rebuild, from the COGs already built.** A published frame
  drawn beside a digital frame shows whether its default is right, so a roll is checked by
  eye before its row is written, not after a seven-hour build.
- **`bc5688`'s offsets come from a committed script**, with a committed table of what it
  measured, as the overlap measurement has. Move 3's 1.6 km came from a script nobody kept.
- **All code and tables are reviewed and frozen before the rebuild.** Any commit under
  `scripts/` or `data-raw/` moves `pipeline_sha` and restarts the build (move 3's wrong
  turn), so `/code-check branch` runs over the code first and the markdown is reviewed
  after.
- **The collar change is proved by the full reuse check**, which re-warps every frame:
  exactly the 22 may move.
- **The publish is the owner's, after the merge**, as in move 3 (Owed at the end).
- **`fresh` is one release behind on this machine** (0.66.0 installed, 0.67.0 released);
  the build installs it before 01 and reports it. fly is current (0.24.3).

By the owner, 2026-12-28, during the build:

- **`bc5688`: each frame its own shift.** Two of the three lines failed the 200 m rule, because the
  shift changes steadily along them. A frame with a confident match moves by its own measured
  shift (`correlator`); one without takes the shift its line's steady change gives (`roll_model`).
  Asked as 23 and 8 frames; it is 30 and 1. Seven of the 8 had been called unconfident only
  because the two digital surveys differ by about 220 m there, and each match is unmistakable.
- **`bc5674` to 0 and `bcc73` to 270, as `reviewed`.** The overlap did not decide them; the
  pictures beside modern frames and the terrain did.
- **`bcb00003` (8 frames, 2000) joins the build, at 270, as `reviewed`.** Found a half turn out
  while checking the others. Not one of the 17.

Corrected by the plan review, 2026-12-28 (`review-87.md`, each checked in the code first):

- **Relabelled and shifted frames are regenerated.** 02's reuse key holds neither a label nor
  a shift, and 03 refuses a reused frame whose COG would change. So their GeoTIFFs are moved
  aside before 02, and those frames also take this build's fly and commit tags.
- **The 22 collar frames leave the manifest before the reuse check**, if `srcnodata` is kept.
  Judged by it they would fail it, and a failure makes 02 regenerate 20,963 frames.
- **"Nothing else changed" is held strictly for COGs.** #84's lock bump rewrites every receipt
  and so every item's receipt checksum, so those are compared with that one field left out.
- **The overlap script takes a list of rolls held back by picture**, so a roll whose picture
  disagrees gets no row without editing a generated table by hand.
- **`bc5688`'s rows reach the private placement table through an input file its script reads**,
  since that script regenerates the table whole.

Not in this move: the 1963 `bc4xxx` rolls and `bc4260`, `bc4239`, `bc4240` (nothing of
theirs publishes); `bc4262` and `bc4269` (measured 2026-12-24, not decided); a mask
threshold per frame; a frame-numbering slip on rolls other than `bc5688` (its own issue
in this repo if Phase 3 finds one). No comment on #87 or its four members asks for anything.

What exploration found, which shaped the phases:

- The `fly_georef()` call the test pins is in `scripts/aoi.R` (`aoi_georef_job()`, line
  1124), not `scripts/02_georef.R`; the pin is `tests/test_aoi.R` line 561.
- fly's `srcnodata` under the default `mask = "border"` is a fallback: it applies only to
  a frame whose mask declined, so one call-wide argument reaches only the 22.
- Measured 2026-12-27 on the local COGs: exactly-black pixels are 2.2 to 2.7% of each of
  `bc89069`'s 16 frames and of `bcc07062` 019, and 0.35 to 0.64% of `bcb01002`'s 5, so
  `srcnodata` may do little on that roll.
- fly never sampled any of the 17 rolls (its excluded table lists each as `not_sampled`).
- The private source table holds 59 `bc5688` frames, all `none`; the import script guards
  exact counts per label (252 `correlator`, 211 `roll_model`, 9,776 `none`), which move.
- The 2026-12-24 overlap run measured 9 rolls in under an hour.

## Phase 1: the backup guard (#86, batch 6)

- [x] Before building: the backlog's members re-check for batch 6, as /planning-init step 4 gives it
- [x] Test first, in `tests/test_aoi.R`: a helper that counts item JSONs in an `aws s3 ls`
      listing by key (`^[0-9]+\.json$`), given the v1.4.0 shape (20,999 item lines and one
      `PRE receipts/` line) and the same listing with one item missing; restore the line
      count and watch the test fail
- [x] `scripts/04_s3_upload.R`: the guard counts with the helper, and counts the receipts
      under the backup's `receipts/` folder against the item links the same way. Built by id,
      not by count: an unlinked item JSON would stand in for a missing one
- [x] `NEWS.md`, under `## Unreleased`

## Phase 2: measure the 17 rolls (#81, batch 7)

- [x] Before building: the backlog's members re-check for batch 7, as /planning-init step 4 gives it
- [x] Tests first, in `tests/test_aoi.R`: `overlap_rows()` gives a roll on the new
      assumed-rolls list a row when it decides, at whatever value; `overlap_refusals()`
      refuses a run in which a row already in the table does not reproduce
- [x] `data-raw/rotation_calibrate-overlap.R`: the 17 rolls as a named list beside
      `SERIES_ROLLS`, `CHECK_ROLLS` and `CONTROLS`; the header line names #81 beside #60;
      a named list of rolls held back by picture, each with its reason, read by `overlap_rows()`
- [x] Run it once (68 minutes, on six workers) (about two hours; commit first and touch nothing it reads). Record the
      run folder and each roll's state, decisive lines and value
- [x] Draw the pictures from the COGs already built (`scripts/cog_render-beside.py`): for
      each of the 7 doubtful rolls, and each roll that decides off its default, one or two
      published frames beside a digital frame of the same ground, judged on a bend, a
      junction or a shoreline; for every 1971 roll, decided or not, one. Where no digital
      frame covers the ground, a frame of a measured or reviewed roll, said so
- [x] Write a row only where the overlap and the picture agree:
      decides at its default and the picture matches: `measured` at that value;
      decides off its default and the picture shows that turn: `measured` at the new value;
      overlap and picture disagree: no row, the roll stays as published, and the
      disagreement is filed with fly as a first-party defect and named in the report;
      does not decide and the picture matches: stays `assumed_by_series`;
      does not decide and the picture shows it turned: ask the owner (a value set by eye is
      `reviewed`, at the private source), and go on with the other phases
- [x] Commit `data-raw/rotation_roll_overlap.csv` and its legs and pairs tables; `tests/test_aoi.R`
      for `aoi_rotation_table()` over the new rows

## Phase 3: roll bc5688's positions (#82, batch 8)

- [x] Before building: the backlog's members re-check for batch 8, as /planning-init step 4 gives it
- [x] Tests first (`tests/`, pytest): a measurement of one COG's offset against another by
      correlation recovers a known shift on a synthetic pair, and gives no confident answer
      on an unrelated pair
- [x] `data-raw/placement_measure-digital.py`: reads `bc5688` from `data/raw/georef/`
      (never shifted, so it still measures after the build) and the digital COGs, writes one row per
      measured frame and digital frame (shift east and north, score at each rotation) to a
      committed table beside the placement table. Control: frame 136 (`1284866`) against
      `bcd13306_255`, `bcd13306_254` and `bcd19503_441` reproduces 1,609, 1,554 and
      1,678 m, each within a stated tolerance, with rotation 0 scoring best. A test applies the
      returned shift and checks that the frames line up
- [x] Measure two frames on each line (all 31 were measured) (123 to 135, 136 to 143, 144 to 153) against the
      digital frames over the same ground; 127, 131, 136, 147 and 152 have known partners.
      A line with no second confident fit counts as not agreeing: not moved, and asked about
- [x] Check for a numbering slip (there is none): compare each line's shift with the line's frame spacing
      along its bearing. If the along-line part is a whole number of frames and the
      across-line part is near zero, record it, and file an
      issue in this repo for a look at other rolls
- [x] Apply the owner's rule per line (then the owner's answer of 2026-12-28) (two frames within 200 m: the line moves by their
      mean). Open the pull request in the private orthophoto catalogue that adds those
      rows as an input its placement script reads, and regenerates the table (31 rows differ); import from its commit with
      `data-raw/tables_import-georef_validate.R`, updating the import's guarded counts to
      the new ones in the same commit
- [x] Confirm 03 and `stac_validate.py` accept a shift of this size, and that an item's
      geometry follows the shifted COG, on one frame in a temp dir

## Phase 4: the film collars (#78, batch 9)

- [x] Before building: the backlog's members re-check for batch 9, as /planning-init step 4 gives it
- [x] List any of the 81 frames added 2026-12-24 whose mask also declined: "the 22" predates them
- [x] Look first: `uv run python scripts/cog_render-compare.py` on the 22 frames; record
      how much collar each shows
- [x] Trial outside the data tree: warp the 22 with `srcnodata = "0"` into a temp dir, as
      the parity checks do; draw each before and after; record the collar removed and the
      interior pixels lost
- [x] Apply the owner's rule (dropped: holes in the image). If the collar is gone and the image has no holes: add
      `srcnodata = "0"` to `aoi_georef_job()` (`scripts/aoi.R`) and update the pinned call
      in `tests/test_aoi.R`. If not: change no code, and Phase 7 records the 22 as a known issue
- [x] (not kept, so not run) If kept: copy aside the manifest, `reuse_checked.csv` and the 22 GeoTIFFs, take the 22 out of
      `data/raw/georef/` and the manifest, then `Rscript scripts/georef_reuse-check.R --n=30000`,
      before 01. It must pass on every other frame. If dropped: do not run it

## Phase 5: review and freeze the code

- [x] `Rscript tests/test_aoi.R` and `uv run pytest`, all passing
- [x] `/code-check branch` over the code and tables, three rounds at least, every fix
      landed, before Phase 6 starts
- [x] Re-read origin (`git fetch`, `git log HEAD..origin/main`); merge `origin/main` if it
      moved, before the build and not after. If that moves `uv.lock`, `cog_rewrite-check.py` first

## Phase 6: one rebuild, on the build machine

- [x] Install `fresh`'s current release and report the versions (0.66.0 to 0.67.0; fly 0.24.3 unchanged)
- [x] Copy to `data/_pre87/`: `window`, `select`, `reports`, the manifest, `reuse_checked.csv`, every
      item JSON and receipt, `collection.json`, and a sha256 list of every file in `data/stac`
- [x] `Rscript scripts/01_fetch.R` for every AOI, as three processes at once (`neexdzii_kwa`; `morr_ff04`; the three `se_*`), since each AOI writes its own files (about four hours in one; it reads the live
      floodplain item first)
- [x] `uv run python scripts/window_agree-check.py --snapshot data/_pre87/window`: the
      only rows that changed are the measured and `reviewed` rolls' rotation and label and `bc5688`'s 31
      shifts and labels; list the count per roll with a
      comparison of the two folders (the check prints 20 lines and exits 1, as expected here;
      a frame in two windows is listed twice)
- [x] Move aside the GeoTIFFs of each roll newly `measured` at an unchanged value (`bc7328`, `bc7359`,
      `bc7360`, `bc7362`, `bc7363`, `bc7364`, `bc7381`, `bc7434`, `bc7481`) and of `bc5688` 123 to 153, leaving their COGs, so 02 regenerates them
- [x] `Rscript scripts/02_georef.R`, `uv run python scripts/03_cog.py`,
      `uv run python scripts/05_stac_register.py --require-all-published`,
      `uv run python scripts/stac_validate.py`. Never `run_pipeline.sh` or
      `test_pipeline.R`: both end in the upload
- [x] Count what changed against the published copy by checksum: the frames of each
      relabelled or turned roll, `bc5688`'s 31, the collar frames if kept, and
      `collection.json`; none removed, no other COG. Items and receipts: no other difference
      once the receipt's lock hash and the item's receipt checksum are left out
- [x] The pictures the owner looks at before the sync: `cog_render-compare.py` on two
      frames of every changed roll, the six `bc5688` frames measured and the 22 collar
      frames; `cog_render-beside.py` for each `bc5688` line beside its digital frame. Ten frames of
      the five turned rolls are drawn beside the terrain instead (`terrain.png`, `terrain2000.png`)

## Phase 7: the record

- [x] `research/rotation_placement.md`: the 17 rolls' results and pictures, `bc5688`'s
      offsets per line, the numbering-slip answer, the new `roll_model` counts
- [x] `research/collection_history.md` (the build and its counts) and
      `research/build_checks.md` (`srcnodata` and the reuse check, if kept)
- [x] `CLAUDE.md`: known issues for `bc5688` and the collars as they now stand, the
      `roll_model` count, the backup guard; `README.Rmd` and its render where a statement
      moved; `data/reports/`; `NEWS.md` under `## Unreleased`
- [x] Update #86, #81, #82 and #78's bodies to what was built and measured
- [x] `/code-check` over these markdown changes

## Owed at the end (reported, done after merge)

- [ ] The pull request in the private orthophoto catalogue merges first or together with
      this one, by merge commit: line 1 of both imported tables names its commit
- [ ] Publish, by the owner: look at the side-by-side pictures first, and do not sync if a
      frame sits turned or off its neighbour. Otherwise back up the collection and every
      item JSON, with the log reading as many item JSONs as item links and not one more;
      sync; register (every item, since each receipt checksum moves); verify; run the render check expecting the published
      copy to match on the named frames; cut the next tag once the sync publishes; refresh
      the published-id snapshot
- [ ] After the sync: add the published date, tag and backup stamp to
      `research/collection_history.md`; re-measure the bucket's size and object count;
      mark #87, #86, #81, #82 and #78 done by hand

## Validation

- [x] Tests pass
- [x] `/code-check` clean (once over the branch's code before the build, and over the markdown after)
- [x] PWF checkboxes match landed work
- [x] `/planning-archive` on completion

How each change is proved:

- **Guard:** the test fails with the old line count restored and passes with the helper.
- **Rotations:** the run's controls reproduce; every row written has a picture that
  agrees; the snapshot check shows only those rolls' rows changed.
- **`bc5688`:** frame 136 reproduces move 3's three offsets; each moved line's two frames
  agree within 200 m; after the build, each line's frames match their digital neighbours.
- **Collars:** before and after pictures of all 22; the reuse check passes on every other frame.
- **Build:** `stac_validate.py` passes on every item; the changed-file count equals the
  expected set; nothing is removed.
