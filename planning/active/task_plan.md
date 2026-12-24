# Task: Backlog move 3: publish the withheld Morice floodplain frames (#75)

**If we do it:** the 81 Morice floodplain frames on the five 1964 bc4xxx rolls, withheld as `no_rotation_rule`, are published with measured rotations, and the two bcd13305 frames that fail to warp are published or their cause is recorded. **If we never do:** those 83 frames stay out of the collection at every build.

## Context

81 Morice floodplain frames on four 1964 `bc4xxx` rolls are withheld as `no_rotation_rule`
(`bc4261` 28, `bc4262` 28, `bc4269` 15, `bc4277` 10; ledger, 2026-12-23), because this
pipeline has no measured value and no series rule for those rolls, and a wrong rotation publishes the picture a quarter or half turn out. Two 2013
digital frames (`bcd13305` 100 and 101, ids `2073143`, `2073144`) are ledgered `georef_failed`.
This move measures the rolls (#60), finds why the two frames fail (#63), and rebuilds
`morr_ff04` once. The publish follows the merge, as it did for the first Morice build.

What exploration found (2026-12-23, fly 0.24.3, read-only):

- **fly can measure a roll from its own thumbnails.** `fly::fly_rotation_calibrate()` warps each
  flight line at all four rotations and scores neighbouring frames where they overlap. No
  orthophoto is needed. A roll gets a value only when at least two decisive lines agree, two of
  them on bearings 90° or more apart. fly's shipped table (`inst/extdata/film_rotations.csv`)
  already holds `bc4261` at 270, with two more 1964 `bc4xxx` rolls at 270; the other four of our
  five are `not_sampled` there.
- **The two tables agree where they overlap:** `bc5282` 0 and `bc83062` 90, the only two rolls in
  both fly's table and `data-raw/rotation_roll.csv`. Two rolls is thin, so the script carries its
  own controls (Phase 1).
- **The neighbour cache holds the five rolls whole** (`bc4260` 261 frames, `bc4261` 252, `bc4262`
  278, `bc4269` 274, `bc4277` 269, all with thumbnails, 305 mm, 1:15,840), so every flight line
  is available to measure.
- **None of the five rolls is in another AOI's window**, so only `morr_ff04`'s selection
  changes. The series default reaches one other window (Plan review): `se_c` holds 11 in-window
  rows on 1964 rolls `bc4239` (3) and `bc4240` (8), all `footprint_misses_aoi`, which gain a
  rotation and stay unselected.
- **#63, half answered:** the catalogue rows for frames 100 and 101 carry no
  `camera_calibration_url` and no `patb_georef_url` (`georef_metadata_ind` `N`); frames 099 and
  102 carry both. So fly sizes the two from an inferred format because the catalogue gives it
  nothing else: the cause is the catalogue row, not fly's join. Why the warp then fails, by
  reading (Plan review, checked 2026-12-23): the four thumbnails 099 to 102 are all 884 x 972,
  fly's inferred format for focal length 92 is 100.34 x 56.91 mm (`camera_formats.csv`, key
  `92`), and `fly_georef()` skips a frame its corner mapping would stretch by more than 8%.
  `research/build_checks.md` already counts the two as "skipped rather than stretched". The
  473 inferred-format frames that warp in Neexdzii Kwa are on other rolls.
- `rotation_roll.csv` has one reader, `aoi_rotation_table()` (`scripts/aoi.R:181`). The published
  vocabulary is pinned in `scripts/airphoto_props.py:200` (`ROTATION_SOURCES`).
- The import script's source tables in the private orthophoto catalogue repo have not changed
  since the commit `rotation_roll.csv` is stamped with.
- fly is current (0.24.3). `fresh`, which 01 calls for the Neexdzii Kwa watershed on every run, is
  behind (0.56.0 installed, 0.63.1 newest).

## Decided at the gate

- **How the rolls are measured: fly's overlap measurement** (owner, 2026-12-23). No orthophotos,
  no review page.
- **The label is `measured`** (owner, 2026-12-23). The word's meaning widens to "a measurement
  decided it and no person has looked": the orthophoto correlator or the overlap method.
  `ROTATION_SOURCES` does not change.
- **The series gets a default, with an issue to settle it** (owner, 2026-12-23: "publish default
  with an issue to figure it out and update so we get to it"). A `bc4xxx` roll with no measured
  row takes the series value and publishes as `assumed_by_series`; a follow-up issue tracks
  measuring every roll that publishes on the default.
- **The default is bounded to rolls flown in 1964** (mine, from the evidence): every measured
  `bc4xxx` roll is 1964. A 1963 roll keeps no rule and stays withheld; no 1963 frame in any
  window today has both a thumbnail and a footprint that reaches its AOI, so this withholds
  nothing now. The follow-up issue names the 1963 rolls.
- **The overlap rows live in their own table**, `data-raw/rotation_roll_overlap.csv`, written by
  `data-raw/rotation_calibrate-overlap.R`; `aoi_rotation_table()` reads both tables and refuses a
  roll in both (mine). Not through the import script: its source is the private repo's
  correlator table, which these rolls were never in, and a re-import would restamp both tables
  for no change.
- **Publish after the merge, by the owner**, as the first Morice build did. A tag names a
  published state, and the sync is a production write.
- **A roll that does not decide** takes the series default like any unmeasured 1964 roll, is
  listed in the AOI report with the other `assumed_by_series` rolls, and is named in the
  follow-up issue.
- **Evidence beside the table** (mine, after the Plan review): the legs and pairs files sit in
  `data-raw/` with the table they explain. They move `pipeline_sha` only when the rolls are
  measured again, which moves the table too.
- **The look before the sync is a side-by-side picture** (mine, after the Plan review): the
  render check draws a frame alone over a checkerboard, which cannot show a quarter turn, and
  no control here exercises 270. A small script draws a new frame beside a published frame
  from another roll over the same ground.
- **`fresh` is updated before the rebuild** (the house rule for an outdated first-party
  package), as its own step with a check that the watershed outline did not move.
- **`bcc72` is fixed in this move** (owner, 2026-12-23, answering the review's one open
  decision). fly's table has the roll at 270 and this collection publishes five of its frames
  (ids 1389712 to 1389716, in `se_a` and `se_b`) at 90 on the series assumption. If the
  measurement here also gives 270, the roll gets a measured row and the five frames are
  rebuilt a half turn round and published with the 81. If it does not, they are left alone
  and an issue is filed. The sync overwrites five published pictures, which the bucket keeps
  no old copies of; another build and sync at the old rotation would put them back.
- **All 81 publish at 270** (owner, 2026-12-24, after the script's gate stopped the first run and
  the pictures were looked at). `bc4261` and `bc4277` are `measured`; `bc4262` and `bc4269` did not
  decide and take the 1964 default. `bc4269`'s one decisive leg, at 180, is a named exception in
  the script (`FALSE_LEGS`): its frames match digital frames at 270.
- **`bc5688` is turned in this move** (owner, 2026-12-24). The reviewed 180 was wrong and 0 is right,
  so its 31 published frames were a half turn out. The value is corrected at its source (the
  private orthophoto repo, on a branch with its own PR) and re-imported; the 31 frames are
  rebuilt and published with the rest. Their position error is its own issue.
- **Not run, and why:** the reuse check (the installed fly is unchanged, and both fly pairs the manifest
  holds are recorded as passed in `data/raw/georef/reuse_checked.csv`), the rewrite check (no
  `uv.lock` change),
  the parity checks (neither stage's parallel path changes). `run_pipeline.sh` and
  `test_pipeline.R` are not run either: both end in the S3 upload.

## Phase 1: Measure the five rolls (#60)

All four phases are batch 4 of the move. Everything this phase changes under `scripts/` or
`data-raw/` lands before the rebuild, because a later code commit there moves `pipeline_sha`
and 02 and 03 then refuse the windows.

Changed by the Plan review: the table excludes the controls; the pass rule reads decisive legs,
not only the roll's state; a pairs file joins the legs file; the default's test waits for the
measured value; the report text, the import script's comment and the side-by-side script moved
here from Phase 4; the stop branch says what does not land.

- [x] Before building: the backlog's members re-check for batch 4, as /planning-init step 4 gives it
- [x] Tests first, in `tests/test_aoi.R`, failing until the code lands: `aoi_rotation_table()`
      returns the imported rows and the overlap rows together; it stops on a roll in both
      tables; every overlap row has a rotation in 0/90/180/270 and source `measured`; the
      existing assertion that the real table's sources are the three known words still holds
- [x] Write `data-raw/rotation_calibrate-overlap.R`. It queries the catalogue for whole rolls as
      `scripts/01_fetch.R:121` does: the five, `bcc72`, and the three controls. It runs
      `fly::fly_rotation_calibrate()` with fly's defaults (as 02's `fly_georef()` call uses them)
      into `data/logs/rotation_overlap/<UTC stamp>/` (the review estimates about 6 GB of trial
      GeoTIFFs; not measured). It writes three files:
      `data-raw/rotation_roll_overlap.csv` (line 1 a provenance comment naming the method, fly
      version and SHA, and the date; then `film_roll`, `rotation`, `rotation_source`; one row
      for each of the five rolls, and for `bcc72`, whose state is `shipped`, and never a
      control, which `aoi_rotation_table()` would refuse as a roll in both tables);
      `data-raw/rotation_roll_overlap_legs.csv` (every qualifying leg of every roll measured,
      scored or not: roll, frames, bearing, status, whether a rotation was refused, whether it
      was decisive, verdict, margin, pairs scored, the mean score at each rotation, the roll's
      state); and `data-raw/rotation_roll_overlap_pairs.csv` (every scored pair, from which a
      verdict can be recomputed)
- [x] Controls in the script, checked before anything is written. On `bc5301` (0), `bc7325`
      (90) and `bc5688` (180), each `reviewed` by a person in `rotation_roll.csv`: any decisive
      leg naming another rotation than the table's is a miss, and at least two of the three
      rolls must reach `shipped` at their table value. `bc4261` must give fly's shipped 270; it
      is a replay of the method that built fly's table, not an independent answer.
      `thumbnails_unavailable` on any roll means run again, not a result. On a miss the script
      writes nothing and stops
- [x] Run it on the build machine. Record per roll: state, rotation, decisive legs and their
      bearings. `bcc72` gets its row only at `shipped` and 270, the value fly ships for it;
      anything else writes no row for it, leaves its five frames alone, and is recorded for
      the issue Phase 4 then files. Commit the script and the three CSVs
- [x] (Did not apply in the end: the gate stopped the first run, and the owner's two answers above
      settled it.) If the script stops on a control, or two decided `bc4xxx` rolls disagree: land no table,
      no reader and no default, and do not run Phase 3. Write the result under
      `## Open decisions` for the owner. A miss on a reviewed control also puts that roll's
      published frames in question (`bc7325` is 1971, 305 mm, and fly's shipped values for 305 mm
      rolls of 1964 to 1973 are 270): say so there. Go on to Phase 2 and to Phase 4's records of
      what was found
- [x] `aoi_rotation_table()` (`scripts/aoi.R`) reads both tables, needs both files, and stops on
      a roll in both. Its roxygen (`scripts/aoi.R:174-180`) and `aoi_rotation_for()`'s (`:243`)
      say where a `measured` value can come from
- [x] Now the value is known, the default's tests first: `aoi_rotation_default("bc4261", 1964)`
      and `("bc4239", 1964)` give it, `("bc4134", 1963)` gives `NA`. Then
      `aoi_rotation_default()` gains the series rule: `bc4` + three digits, flown 1964, takes
      the value every decided 1964 `bc4xxx` roll gave (fly ships three at 270; ours add up to
      four). Its roxygen table gains the row with the roll count behind it
- [x] Text under `scripts/` and `data-raw/` that this move makes stale: the report's
      `no_rotation_rule` paragraph (`scripts/aoi.R:2289-2292`), the `aoi_rotation_withheld()`
      comment (`:310`), and the vocabulary comment in
      `data-raw/tables_import-georef_validate.R:69-75`, where `measured` is "the correlator"
- [x] Write `scripts/cog_render-beside.py`, with a test beside the render tests: given pairs of
      ids, it draws the two local COGs of each pair side by side on their common north-up
      extent, one PNG a pair, under `data/logs/render/<UTC stamp>-beside/`. It reads only
- [x] `Rscript tests/test_aoi.R` passes with none skipped; `uv run pytest` passes

## Phase 2: The two `bcd13305` frames (#63)

Changed by the Plan review: the cause is mostly known by reading (Context), so the probe
confirms it; the probe is handed what 02 hands fly; the expected outcome is named.

- [x] Before building: the backlog's members re-check for batch 4, as /planning-init step 4 gives it
- [x] Reproduce the skip with every warning kept (`withCallingHandlers`), writing to a temp dir:
      hand `fly::fly_georef()` what 02 hands it, the whole `morr_ff04` window and the AOI's DEM,
      with the fetch result cut to frames 099, 100 and 101 (099 is the working case). Rows
      alone, or no DEM, size another footprint. The review reads `aoi_georef_inputs()` as
      stopping unless `require_fly = FALSE` while the windows carry the older fly stamp; check
      that before relying on it. Record fly's own message for each frame
- [x] Decide by the message. Expected: fly's inferred format for focal length 92 does not fit
      this camera's 884 x 972 thumbnail, so the cause is in fly. File an issue in fly with the
      reprex, the versions and the exact lines, described by the catalogue condition (a digital
      frame with neither a calibration link nor a PAT-B link, between neighbours that have
      both); the frames stay `georef_failed` this build. Only if the message shows the cause is
      in what this pipeline passes: fix it here, failing test first, before Phase 3
- [x] Record the cause where the next build's reader sees it: a "Frames that fail to warp"
      section in `research/collection_history.md` (ids, roll, the catalogue gap, fly's message,
      what would publish them), and one line under Known issues in `CLAUDE.md` pointing to it

## Phase 3: Rebuild on this move's committed code

Changed by the Plan review: the code review runs before the snapshot; the snapshot comparison
reads every difference, not the 20 the script prints; `se_c`'s 11 rows are expected; ledgers
are compared by outcome, with doubles to a tolerance; counts are taken after 02; the
collection file is the named exception to "nothing moved"; all five reports are committed.
Changed by the owner's answer on `bcc72`: its rows in `se_a` and `se_b` are expected to move,
and its five published frames are the second named exception. Changed by the answer on `bc5688`:
wherever the boxes below allow for `bcc72`, its rows in the `neexdzii_kwa` and `morr_ff04`
windows and its 31 published frames move too, to rotation 0, still `reviewed`.

- [x] Before building: the backlog's members re-check for batch 4, as /planning-init step 4 gives it
- [x] `/code-check` over the branch's code so far, fixes landed. From here on, any commit that
      changes `scripts/` or `data-raw/` (markdown aside) means 01 through 05 again
- [x] Update `fresh` to its newest release and report both versions (0.56.0 installed, 0.63.1
      newest on 2026-12-23). Since 0.58.0 `frs_watershed_at_measure()` returns 2D geometry, so
      before 01, resolve the Neexdzii Kwa outline and compare its XY with
      `data/aoi/neexdzii_kwa.gpkg`. If it moved, stop and write it under `## Open decisions`
- [x] With every code and table change committed and the tree clean, snapshot what the build
      must not move into `data/_pre75/`: `data/window`, `data/select`, the georef manifest, and
      a sha256 list of every COG, item JSON and receipt under `data/stac`
- [x] `Rscript scripts/01_fetch.R` for every AOI. A `fetch_failed` among the newly selected
      frames: run 01 once more; one that still fails is reported, and every count below is
      taken from the ledgers
- [x] Compare the windows with the snapshot through `window_agree-check.py`'s own
      `snapshot_differences()`, imported as `tests/test_window_agree.py` does: the command line
      prints 20 lines and a count. Accept only if the frames that differ are exactly the
      in-window rows on 1964 `bc4xxx` rolls (154 in `morr_ff04`, 11 in `se_c`, on 2026-12-23)
      and, where `bcc72` got a row, its in-window rows in `se_a` and `se_b` (count them from
      the snapshot), and each differs in `ROTATION` and `ROTATION_SOURCE` alone. Anything
      else is a stop
- [x] Ledgers after 01, against the snapshot: `airp_id`, `selection_basis` and
      `rejected_reason` compared exactly, doubles to a tolerance (this is the first run since
      doubles are parsed exactly, which moves last digits once). Expected to differ: in
      `morr_ff04`, 81 rows from `no_rotation_rule` to `selected` and the two `bcd13305` rows
      back to `selected` until 02 runs; the rotation columns on the 1964 `bc4xxx` rows of
      `morr_ff04` and `se_c`, and on the `bcc72` rows of `se_a` and `se_b`. Nothing else
- [x] `Rscript scripts/02_georef.R`, then `uv run python scripts/03_cog.py`, then
      `uv run python scripts/05_stac_register.py --require-all-published`. After 02,
      `morr_ff04` reads 12,633 selected and 2 `georef_failed` (12,635 and 0 if Phase 2 fixed
      the two), and 0 `no_rotation_rule`
- [x] Nothing published moved: every COG, item JSON and receipt in the snapshot's sha256 list is
      byte-identical after the build, with two expected exceptions: `collection.json` (81
      more item links, and its interval now starts in 1964), and, where `bcc72` got a row,
      the COG, item JSON and receipt of its five published frames (ids 1389712 to 1389716),
      which 02 warps again at the new rotation. The new files are the 81 frames' COGs, item
      JSONs and receipts
- [x] `uv run python scripts/stac_validate.py` passes every item: 21,080 expected (21,082 with
      the two)
- [x] Commit all five `data/reports/*.md` as 02 left them (each carries the run date)
- [x] `uv run python scripts/cog_render-beside.py`: for each of the four rolls that reach the
      floodplain, one new frame beside a published frame from a `reviewed` or `measured` roll
      over the same ground (pairs found by footprint overlap in the window), and one
      `bcc72` frame beside a neighbour likewise. For the five `bcc72` frames also run
      `uv run python scripts/cog_render-compare.py 1389712 1389713 1389714 1389715 1389716`,
      which draws published, local and what differs. Name the pairs and the stamps in the
      archive README: these are what the owner looks at before the sync

## Merge order

The PR in the private orthophoto catalogue repo that corrects `bc5688` merges first or together with
this branch's PR, by merge commit: line 1 of both imported tables names its commit. The PR body and
the final report both say so.

## Phase 4: Records

Markdown and issues only, so nothing here moves `pipeline_sha`. Changed by the Plan review: the
code-side text moved to Phase 1; the list of stale statements grew; counts and the year range
of the published collection wait for the sync.

- [x] Before building: the backlog's members re-check for batch 4, as /planning-init step 4 gives it
- [x] File the follow-up issue the owner asked for, in this repo: measure every `bc4xxx` roll
      that takes the series default, and the 1963 rolls that have no rule. Its body names the
      rolls on the default today (`bc4239` and `bc4240` in `se_c`, unselected, and any of the
      five that did not decide), how to measure one (the overlap script), and what the overlap
      method cannot see (a scan mirrored about the flight line). It also lists the selected
      rolls at `assumed_by_series` of the class fly's table measures otherwise, 305 mm and
      flown through 1973, since `bcc72` was one. It names move 3 and is placed nowhere in
      the backlog file
- [x] (Does not apply: it got a row.) Only if `bcc72` got no row in Phase 1: file an issue for it, with the two values, the
      five published frames, what the measurement here gave, and the picture
- [x] `research/rotation_placement.md`: the overlap measurement, its rule, the controls' results,
      the per-roll results, what it cannot see, the 1964 series rule with the count behind it,
      and its "Produced by" line
- [x] `README.Rmd` (lines 78, 80 and 176) says what `measured` now means and where rotation is
      measured; re-render `README.md`, and `index.html` if it renders from the same source.
      `scripts/README.md`: the script table gains the two new scripts, and the ledger paragraph
      if it needs it
- [x] `CLAUDE.md`: the withheld bullet, the Build properties row for `airphoto:rotation_source`
      (two tables, the widened `measured`, the 1964 rule), the list of fly functions used, the
      note on where the measured tables come from, the side-by-side script beside the render check
- [x] `NEWS.md`, under `## Unreleased`: the 81 frames, the method, the series rule, the five
      `bcc72` frames turned a half turn, the two frames' outcome. `research/collection_history.md`: the build's counts, written as built
      and awaiting the sync
- [x] `planning/backlog.md`: batch 4's `**Touches:**` line names the files this move touched
- [x] Every count in these files is taken from the ledgers and `data/stac` after the build, not
      from this plan

## Owed at the end (reported, done after merge)

- [ ] Publish, by the owner: look at the side-by-side pictures first. If a new frame sits
      turned against its neighbour, or the rebuilt `bcc72` frame does (it looked right as
      published, which would mean the overlap method is wrong on a roll), do not sync. Otherwise back up the
      collection and item JSONs, sync to the bucket, register only what changed, verify, run the
      render check expecting the published copy to match on the named frames, cut the next tag
      once the sync publishes, and refresh the published-id snapshot
- [ ] After the sync: add the published date, tag and backup stamp to
      `research/collection_history.md`; bring the published collection's count and year range
      (it now starts in 1964) up to date in `CLAUDE.md`, `README.Rmd` and its renders;
      re-measure the bucket's size and object count; and mark #75, #60 and #63 done by hand

## Validation

- [x] Tests pass
- [ ] `/code-check` clean (once over the branch's code before the rebuild, Phase 3, and once
      over the records with `/code-check branch`)
- [ ] The PR body uses no closing keyword for #75, #60 or #63: they are done at the publish.
      This holds for a headless run too, whatever its resume instruction says about one
- [ ] PWF checkboxes match landed work
- [ ] `/planning-archive` on completion

How each change is proved:

- **The measurement:** the script's controls (three rolls a person checked against
  orthophotos, at 0, 90 and 180) pass before it writes; the pairs file lets every verdict be
  recomputed. Nothing independent exercises 270, which is why the side-by-side look exists.
- **The table and the rule:** `Rscript tests/test_aoi.R`, none skipped; `uv run pytest`.
- **The build:** every window difference is a 1964 `bc4xxx` row changing rotation alone; the
  sha256 list shows no published file moved but the collection file; `stac_validate.py` passes
  every item; the ledger counts above.
- **The two frames:** fly's captured message is in the research file, and either the frames are
  in `data/stac` or the fly issue exists.
- **Orientation, by eye:** the side-by-side pictures, before the sync.
