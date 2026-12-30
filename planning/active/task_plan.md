# Task: Check the film rolls still on an assumed rotation against the terrain (#88)

**If done:** every published film frame whose scanning rotation is only assumed has been checked against the terrain, and any still drawn a quarter or half turn out is found. **If never:** turned frames stay published until someone happens to draw one beside its neighbour.

## What the plan rests on

229 published film rolls (11,521 frames, counted again from the windows and the published list on
2026-12-29) take their scanning rotation from a series rule nobody checked roll by roll. A wrong
value publishes a valid picture a quarter or half turn out, and no check in the pipeline sees it:
move 5 found `bcb00003` a half turn out in all 8 frames only by accident. This move checks every
one of the 229 against ground that owes nothing to the roll: digital frames first, then the terrain
model by eye. A roll found turned is corrected, rebuilt and handed to the owner to publish.

What the exploration found:

- `data-raw/placement_measure-digital.py` already scores a frame against digital frames at all four
  turns (`measure()`, with `load()`, `centre()`, `mosaic()`), but its roll, frames and surveys are
  constants for `bc5688`. Move 5 scored other rolls with an untracked helper that imported it and
  overrode the search grid. `tests/test_placement_measure.py` loads it the same way.
- Move 5 drew frames beside the terrain with an untracked helper: frame | hillshade from
  `data/dem/<aoi>.tif`, the lowest tenth of the elevations in blue. Nothing tracked draws it.
  `scripts/cog_render-beside.py` is its tracked sibling for two frames.
- Each window row carries `dem_elev_sd`, the spread of elevations under the frame: the way to pick
  frames with relief. Ten of the 229 rolls have no frame above 60 m, one none above 30 m.
- 25 of the 229 rolls have three published frames or fewer; the largest has 301.
- By AOI: 129 rolls reach `morr_ff04`, 108 `neexdzii_kwa`, and 41 lie only in the southeast AOIs.
  220 are published at 90, 7 at 0 and 2 at 270.
- `rotation_source` is an item property and a COG tag, so a changed label rewrites a COG.
- A commit under `scripts/` or `data-raw/` moves `pipeline_sha`, so 01 must run for every AOI
  before any later 02. This move adds scripts and tables there.
- The installed fly is its newest tag. The installed fresh is one release behind; 01 uses it for
  the Neexdzii Kwa watershed polygon.

## Decided at the gate

- **All 229 rolls, scored first** (the owner, 2026-12-29). A roll passes on the score alone only
  when two of its frames stand clear at the published turn. Every other roll, and a control sample
  of 20 that passed, is drawn beside the terrain and read by eye.
- **A roll found right keeps its label** (the owner, 2026-12-29). Its items stay
  `assumed_by_series`; the check is recorded in a committed table and in `research/`. Only rolls
  found turned change in the bucket.
- **The four frames seen off their ground are measured here and corrected later** (the owner,
  2026-12-29): `bc7483` 268 and 274, `bc7328` 239, `bc7434` 124. The screen records a shift for
  every frame it scores; corrections go to a new issue.
- **A new script beside the overlap one, not a wider `bc5688` script** (mechanism): the placement
  script's table must keep reproducing, and the screen answers another question. It reuses
  `measure()` by import.
- **A film reference comes only from a roll labelled `measured` or `reviewed`** (mechanism, from
  the issue): never `assumed_by_series` or `disputed`, which is how `bcb00003` misled.
- **A roll with fewer than two frames that can be scored goes to the eye** (mechanism).
- **No build if no roll is turned** (mechanism): the next build's 01 restamps the windows for the
  moved `pipeline_sha`, as every build does.
- No comment on the issue asks for anything: it has none.

## Changed after the plan review (mechanism, 2026-12-30; `review-plan.md` has each finding)

- **The search grid fits each frame.** The assumed frames are 2 to 18 km across and `bc5688`'s about
  2, so the grid puts 160 cells across whatever the frame. Controls are reported by frame width.
- **Each digital year is scored apart**, and a clear turn in one is never outvoted: `candidate` wins
  over `agrees`. A turn or place with too little overlap to try is not counted as beaten.
- **A kind of reference (digital, film) passes a roll only if it passes its own controls:** at least
  half its control rolls agree, and none reads another turn clear. Otherwise it only ranks, and its
  rolls go to the eye.
- **Readings by eye live in their own hand-kept table**, `data-raw/rotation_screen_eye.csv`, joined to
  the roll table by the script, so a second run cannot erase them. Every roll ends with an outcome:
  right, turned, or not readable.
- **The eye gets controls too:** known frames, some drawn turned, mixed in unlabelled.
- **#88's rolls get their own list in the overlap script,** and a row only at a value other than the
  published one, so a roll found right keeps its label.
- **Phase 5 starts after the branch review, on a committed tree,** compares the windows directly, and
  leaves the installed fresh alone.

## Open decisions

1. **`bc5255` (2 published frames, 1967, southeast): set it to 270?** It is published at the assumed 0. A mapped lake
   matches only after a quarter turn, and its own overlap has two decisive lines at 270, but they are parallel, so fly
   leaves it undecided. The value would be set in the private orthophoto catalogue's table and imported, as for the
   four rolls set by eye in move 5. Recommended: yes. Needed before Phase 5; the rebuild and publish follow from it.

## Phase 1: The screen, tests first

- [x] `tests/test_rotation_screen.py`, failing first: a synthetic frame drawn a quarter, a half and
      three quarters round reads that turn; a win under the margin reads undecided; two clear
      frames at the published turn pass a roll, one clear frame at another turn makes it a
      candidate, anything else sends it to the eye; a film reference on an assumed or disputed
      roll is refused; the frames picked for a roll are the same on a second run
- [x] `data-raw/rotation_screen-reference.py`: lists the rolls published on `assumed_by_series`
      from the five windows and the published snapshot, and prints the count (229 and 11,521 today,
      read, not written in); picks up to three frames a roll, most relief first by `dem_elev_sd`,
      from different flight lines where the roll has them; scores each with `measure()` against
      digital frames within 1.5 km, else against film on a `measured` or `reviewed` roll within
      1 km; writes one row per frame to `data-raw/rotation_screen.csv` (turn, the four scores, the
      score elsewhere, the shift, whether it stands clear by the placement script's margin, the
      reference rolls) and one row per roll to `data-raw/rotation_screen_roll.csv` (verdict:
      `agrees`, `candidate`, `undecided`, `no_reference`)
- [x] `data-raw/placement_measure-digital.py` changes only so a caller can pass its own search
      grid; run with `--out` to a scratch file, its table for `bc5688` matches the committed
      `data-raw/placement_digital.csv` byte for byte
- [x] `--controls`: a seeded sample of 30 rolls labelled `measured` or `reviewed`, the turned
      rolls of move 5 that can be scored among them, scored as published on digital frames and on film
      apart, and three frames drawn turned as a sign check. Record how many read the right turn, how
      many stand clear, how many read a wrong turn clear, and which frames of a roll score best (most
      or least relief). A kind that reads a wrong turn clear, or agrees on under half, passes no roll
- [x] `scripts/README.md` gains the script's line

## Phase 2: Score all 229 rolls

- [x] Time ten frames, then run the whole screen in the background with a deadline, logging to
      `data/logs/rotation_screen/<stamp>/`
- [ ] Commit both tables. Count the rolls by decade and verdict; the four verdicts sum to the roll
      count the script printed
- [ ] List every scored frame whose clear match lies more than 500 m off its catalogue position,
      and score `bc7483` 268 and 274, `bc7328` 239 and `bc7434` 124 by name (`--frames`), since two of
      those rolls are not on an assumed rotation

## Phase 3: Beside the terrain, by eye

- [x] `scripts/cog_render-terrain.py`, with `tests/test_render_terrain.py` first: each frame named
      beside the hillshade of its own ground from `data/dem/<aoi>.tif`, the lowest tenth of the
      elevations in blue, the relief printed; a frame the DEMs do not cover, or with too little
      relief to read, is refused by name. Output under `data/logs/render/<stamp>-terrain/`
- [ ] Draw two frames with the most relief for every roll that did not pass on the score, and for
      20 seeded rolls that did
- [ ] Read each picture on something with no symmetry (a river bend, a junction, a shoreline, a
      side valley), never a straight valley. Record the reading and what it was judged on in
      `data-raw/rotation_screen_eye.csv`
- [ ] Mix in about ten frames of known rolls, some drawn turned, and read them before looking at
      which they are
- [ ] A roll on flat ground, or outside the DEMs: draw it with `scripts/cog_render-beside.py`
      beside a digital frame, or film on a `measured` or `reviewed` roll
- [ ] If any of the 20 control rolls reads turned by eye, the score is not trusted: draw and read
      every roll, and say so in the report
- [ ] Collect every roll read as turned, and every roll that could not be read, with its pictures

## Phase 4: Settle the turned rolls

- [x] Pin which table value a reading of 90 or 270 gives, on `bc5675` (published at 90, now 0)
- [ ] Run `data-raw/rotation_calibrate-overlap.R` on the rolls collected, on a list of their own. A
      roll that decides at a value other than the published one gets its row in `data-raw/rotation_roll_overlap.csv` at the value it
      decides, once its picture agrees, by the script's own rule
- [ ] A roll the overlap does not decide: put its pictures to the owner, who sets the value. It is
      set in the private orthophoto catalogue's table and comes back through
      `data-raw/tables_import-georef_validate.R`; `aoi_rotation_table()` refuses a roll in both tables
- [ ] If the rolls found turned share a series and years, say so; changing
      `aoi_rotation_default()` is the owner's decision and is asked then, not assumed
- [ ] `tests/test_aoi.R` covers each new row. With no roll turned, tick this phase's boxes as not
      needed, skip Phase 5, and say so

## Phase 5: Rebuild what moved (only if a rotation changed)

- [ ] `/code-check branch` and both suites pass, and `scripts/` and `data-raw/` are committed
- [ ] Copy `data/window`, run `Rscript scripts/01_fetch.R` for every AOI, then compare the two
      window sets by roll: the published frames that moved are exactly those of the rolls whose
      rotation changed
- [ ] `Rscript scripts/02_georef.R`, `uv run python scripts/03_cog.py`,
      `uv run python scripts/05_stac_register.py --require-all-published`, then
      `uv run python scripts/stac_validate.py`: every item passes
- [ ] Count the COGs that changed: exactly the published frames of the changed rolls, none added
      or removed. `uv.lock` does not move, so no rewrite check is owed
- [ ] Draw the changed frames: `scripts/cog_render-compare.py` (published | rebuilt | difference),
      `scripts/cog_render-terrain.py` on the rebuilt COGs, and `scripts/cog_render-beside.py`
      beside a known frame. Each now reads right
- [ ] Do not sync. The stages are run one by one, never `scripts/run_pipeline.sh`, which ends in
      the upload

## Phase 6: Records

- [ ] `research/rotation_placement.md`: the screen, its controls, the result by decade, what was
      read by eye, what was found turned, and what the check still cannot see
- [ ] `research/collection_history.md` (the build, if one ran), `CLAUDE.md` (Known issues: the
      rolls on a series rotation, now checked), `NEWS.md` under `## Unreleased`, and `README.Rmd`
      with `README.md` only where a count they state changes
- [ ] File the off-ground frames as their own issue, with the list from Phase 2 and what a
      correction needs (every frame on each affected flight line). It is split from move 6 and
      placed nowhere in `planning/backlog.md`
- [ ] Revise the body of #88 to what was found

## Owed at the end (reported, done after merge)

- [ ] If a value was set in the private orthophoto catalogue's table, its pull request merges
      first or together with this one, by merge commit
- [ ] If frames changed, the publish, by the owner: look at the pictures first, and do not sync if
      a frame sits turned. Otherwise back up, sync, register, verify, run the render check
      expecting the published copy to match on the changed frames, cut the next tag once the sync
      publishes, and refresh the published-id snapshot
- [ ] After a sync: add the published date, tag and backup stamp to
      `research/collection_history.md`, re-measure the bucket, and mark #88 done by hand once the
      frames are published

## Validation

- [ ] Tests pass: `tests/test_rotation_screen.py`, `tests/test_render_terrain.py`,
      `tests/test_placement_measure.py`, `tests/test_aoi.R`, and the rest of both suites
- [ ] `/code-check` clean (once over the branch with `/code-check branch`)
- [ ] PWF checkboxes match landed work
- [ ] `/planning-archive` on completion

How each change is proved:

- **The screen sees a turned frame:** the controls. A known roll turned a quarter, a half and
  three quarters round on purpose must read that turn, and as published must read none.
- **Every roll is accounted for:** the per-roll table has one row for each roll the script
  counted, and each row carries a verdict from the score, a reading by eye, or both.
- **The score may stand in for the eye:** the 20 control rolls that passed on the score all read
  right beside the terrain; one that does not sends every roll to the eye.
- **The placement script is unchanged in what it measures:** its `bc5688` table reproduces byte
  for byte.
- **A rebuild moved only what it should:** the window snapshot check and the count of changed
  COGs both name exactly the changed rolls' frames, and every item validates.
- **A corrected roll is right:** drawn again beside the terrain after the rebuild.

Runs on the machine that holds the data tree: the GeoTIFFs, COGs, windows and DEMs are local
files, tracked nowhere.
