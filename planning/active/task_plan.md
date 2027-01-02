# Task: Published frames that lie off the ground they show: three whole rolls, and others by 0.5 to 3.6 km (#91)

**If done:** every frame listed here lies on the ground it shows, and the three withdrawn rolls can be published again. **If never:** the 177 frames of those rolls stay out of the collection, and others stay published 0.5 to 3.6 km from their ground.

The issue as filed covers both the displaced frames and the three withdrawn rolls. This plan takes the displaced frames; the three rolls go to an issue of their own (Decided at the gate, Phase 1).

## Context

A check of every roll on an assumed rotation (#88) found frames that are the right way up but
published 0.5 to 3.6 km from the ground they show, because the catalogue's positions for their
flight lines are wrong. `bc5688` had the same fault and was corrected in #82: each frame was
laid on digital frames of the same ground and moved by the shift that measurement gave. This
move does the same for the other rolls #91 names, so that a frame opened in a GIS lies on its
own ground.

Counted 2027-01-01 from the windows, the published list and `data-raw/rotation_screen.csv`:

- 35 rolls are named as displaced: 29 with a frame scored clear more than 500 m off (40
  frames), and six named by eye or before (`bc7824`, `bcb90064`, `bcc95057`, `bcc1036`,
  `bc7328`, `bc7434`). They hold 1,394 published frames.
- Six of the 35 have no digital frame within 1.5 km of any published frame: `bc7434`,
  `bc77034`, `bc80108`, `bc82035`, `bcc837`, `bcc93066`, 39 published frames. Their scores came
  from film, whose own position is the catalogue's.
- The other 29 rolls hold 1,355 published frames, 1,244 of them within 1.5 km of a digital
  frame, on 1,347 frame-and-survey pairs (2012, 2013 and 2019 surveys, most of them 2013 alone).
- 29 of the 35 rolls are in no row of `data-raw/placement_frame.csv`: that table is imported
  from a private orthophoto catalogue repo and holds only frames of its own area. The other six
  (`bc7746`, `bc7796`, `bc7824`, `bc84041`, `bcb90062`, `bcb90064`, 239 published frames) are in
  it as `none`, which that import reads as measured there and left where it is.
- `data-raw/placement_measure-digital.py` is written for `bc5688` alone (its roll, frames,
  lines, surveys and 12 m grid are constants). `data-raw/rotation_screen-reference.py` already
  holds the general pieces: `published_frames()`, `Places`, `surveys()`, `grid_for()`,
  `frame_jobs()`.
- The screen took 5,505 s for 656 frame-and-survey pairs on 5 workers, so 1,347 pairs are
  about 3 hours, more at a longer reach.
- Of the 1,355 frames, 111 have no digital reference; 109 of them sit on lines that do have
  measured frames, 47 between measured frame numbers and 62 past the last one. 20 of the 84
  lines have more than one survey.

## Decided at the gate

By the owner, 2027-01-01:

- **This move takes the displaced rolls only.** The three withdrawn rolls (`bc82049`, `bc82050`,
  `bc89069`, 177 frames) stay withdrawn and get an issue of their own: finding their ground is
  open-ended. The six rolls with no digital frame nearby stay where they are and are listed as
  a known issue.
- **Shifts measured here are kept in a table in this repo**, read beside the imported one, as
  rotations measured here already are (`rotation_roll_overlap.csv`). The owner asked whether
  that is awkward between the public and the private repo. The shifts are measured from
  published COGs by a script that is already public here, its two tables are already tracked
  here, and nothing private comes in. `bc5688`'s 31 rows stay byte for byte, so the copy the
  private repo holds still equals them. One thing does change (the review, below): where the
  imported table says `none` and this repo's moves the frame, this repo's overrules it: 185 frames on five
  of its six rolls, as built (none of `bcb90064` matched). The private table goes on saying `none`.
- **A flight line is corrected when one of its clearly matched frames is more than 500 m off.**
  Every frame on such a line then moves; lines under the bar are left alone.
- **On a corrected line, a frame with no clear match of its own follows its line's steady
  change**, between measured frames and past them (answered after the Plan review, which
  raised it). A frame past the last measured one moves on trust: on `bc7824` that is about
  310 m for each frame number past it.
- **On a line over the bar with only one or two clear matches, or matches that scatter more
  than 300 m about a steady change, each clearly matched frame moves by its own shift and the
  line's other frames stay and are listed** (answered after the Plan review). A moved frame can
  then sit 0.5 km or more from an unmoved neighbour on its line. The plan as first approved
  left a scattered line whole; this answer replaces that.

- **On a line over the bar, a frame with no clear match is placed by its matched neighbours when
  it is within seven frame numbers of one, and stays and is listed when it is farther** (the
  owner, 2027-01-02, asked with the measurements in `findings.md`). This replaces the two answers
  above it, which rested on a line's change being steady: it bends where the catalogue changes its
  frame spacing. There is one rule for every line, so no line is "too few" or "scattered".

By the plan (mechanism), each with its reason:

- **Only digital frames are a reference for a position.** A digital frame's placement owes
  nothing to a film roll's catalogue position; a film reference's does.
- **One survey gives a line's shifts**: the survey with the most confident frames on that
  line, the newer on a tie. Two surveys place one spot up to 280 m apart, so mixing them along
  a line would tear neighbours. "Over 500 m" is read on that survey. Checked on `bc5688`'s
  committed rows: 2019 has 13, 8 and 9 confident frames on its three lines and 2013 has 12, 7
  and 9, so 2019 gives all three, as the owner set on 2026-12-28.
- **A best match at the rim of the search is not confident.** `bc7824` drifts to about 3.6 km,
  past the 2.5 km the search reaches now, so the reach becomes an argument, and a shift within
  one `same_m` of the reach means the true one may lie beyond.
- **`bc5688` is the control, and it is not measured again into the table.** Its 62 rows gain
  the new columns and keep every measured value. The general grid is not exactly its 12 m
  grid, so its re-measured shifts are held to within 150 m (`SAME_M`) of the committed ones,
  not to the byte.
- **The helpers both scripts need move into `placement_measure-digital.py`**, and the screen
  keeps its names pointing at them: the screen already imports that module, and the other way
  round would be a circle.
- **The reader allows an equal row in both tables**, where `aoi_rotation_table()` refuses a
  roll in both even when they agree. Deliberate: `bc5688`'s 31 frames are in both, and taking
  them out of the imported table would need a change in the private repo.
- **The item vocabulary does not change**: `correlator` for a frame's own shift, `roll_model`
  for its line's.
- **The publish is the owner's**, after the merge, as in moves 5 and 7.

## The rules, written out

What Phase 2 builds and tests. The review asked for these in full: the plan first gave them
only in part.

**As built, 2027-01-02:** `shifts()` below is replaced by the rule above it. A confident frame takes
its shift from the line's survey, or from another it is confident on where that one has none (21 of 600). The
others are placed by their neighbours' corrected positions (`placed_by()`), between two matched frames or
past the last. `--along` is new: it searches unsettled frames again near where their neighbours put
them. The table gained `centre_x_m`, `centre_y_m` and each frame's catalogue position. `bc5688` keeps
#82's survey and straight line, since its 31 rows are in the imported table too.

- **A row** is one frame on one survey. A published frame with no digital frame within 1.5 km
  of its catalogue position (the window's position without any shift) has one row, with
  survey `none` and no measured value, so the table names every published frame of each roll
  in it.
- **`confident(rows, survey)`**, for one frame's rows and one survey: that survey's row
  exists, is at turn 0, has a winning score above -1, and its shift is shorter than its reach
  less one `same_m`; and either at least one row stands clear (`clear()`), and every clear row
  and this row are at turn 0 and within 300 m (`SURVEYS_M`) of each other, or no row stands
  clear, there are at least two rows, and all are at turn 0 and within 150 m (`SAME_M`). A row
  whose winning score is -1 is never confident and never counts as agreeing. With survey 2019
  this is today's rule, and the default stays 2019 so the existing parametrized test passes
  unchanged. 150 m and 300 m stay absolute whatever the frame's width.
- **The table's `confident` column** is that row's answer for its own survey, as the run gave
  it. For `bc5688`'s 2013 rows it is worked out once from the committed values (two of them,
  frames 134 and 137, read `True` at turn 270 today and become `False`).
- **`shifts(rows, off_m = OFF_M)`** works per roll and flight line
  (`flight_line_segment_id`), keyed on `airp_id`, never on frame number: 11 of the 29 rolls
  have frame numbers between 123 and 153. On each line: the line's survey; the line is
  corrected when a confident frame on that survey is over `off_m`; a confident frame at
  another turn refuses the line by name. On a corrected line with three or more confident
  frames whose shifts lie within 300 m of their straight-line change along the line, each
  confident frame takes its own shift (`correlator`) and every other frame of the line,
  whether it has no row on that survey, no reference, or no confident match, takes the line's
  change at its frame number, between the confident frames and past them (`roll_model`). A corrected line with fewer than three confident frames, or with
  one more than 300 m off that change, moves only its confident frames, each by its own shift
  (`correlator`); its other frames get no row and are printed as left. The bar is an argument so
  the counts at 300 m and at every confident frame need no edit to the constant.
- **Order.** `placement_digital.csv`: the 15 columns it has, then `film_roll`,
  `flight_line_segment_id`, `reach_m`; rows by roll, frame number, survey, with `bc5688`'s 62
  in the order they have. `placement_digital_shift.csv`: its six columns, `bc5688`'s 31 rows
  first as they are, then by roll and frame number.

## Phase 1: the scope on the record

- [x] File an issue for the three withdrawn rolls: what each shows (from #91's table), that no
      turn fits, that four 1982 frames matched nothing within 4 km, the leads not yet tried (the
      catalogue's flight logs, a wider search against digital frames, the rest of each roll
      outside the window), that a roll comes back by the "Withdrawn rolls" steps in
      `scripts/README.md`, and that it was split from backlog move 8
- [x] Edit #91's body to what this move now covers: the 29 rolls measured, the six left as a
      known issue, the gate decisions under `## Decisions` (one of them: this repo's table
      overrules the imported `none` on six rolls), and a pointer to the new issue. Retitle it
      to the displaced frames alone
- [x] `planning/backlog.md`: batch 13's carry line names the split issue and the date; its
      `**Touches:**` line drops `data-raw/withdrawn_roll.csv` and `data-raw/placement_frame.csv`
      and gains `scripts/aoi.R`, `tests/test_aoi.R`, `data-raw/rotation_screen-reference.py`,
      `scripts/README.md`, `research/item_properties.md` and `data/reports/`. Check that the
      backlog's own listing of unplaced issues then names the new issue
- [x] Added at the build: the `issue` column of `data-raw/withdrawn_roll.csv` names #100, where
      the three rolls are now placed, so that file stays on the **Touches:** line

## Phase 2: the measuring script takes any roll

Tests first, in `tests/test_placement_measure.py`; each new one fails before the code lands.
The review changed this phase most: the rules above are new, and so is what happens to each
existing test.

- [x] The nine existing tests: the four of `measure()` and `test_confident` stay as they are.
      `test_shifts_keep_a_confident_frame_and_put_the_rest_on_their_line` and
      `test_shifts_refuse_a_line_with_too_few_or_turned_frames` are rewritten for lines read
      from the rows (they patch `LINES` today); a turned confident frame still refuses, and too
      few no longer refuses: the confident frames move and the rest are left. `test_the_committed_corrections_come_from_the_committed_table`
      is rewritten by `airp_id` and holds `bc5688`'s 31 rows to the byte.
      `test_the_committed_table_calls_a_frame_confident_by_the_rule` covers `bc5688`'s 62 rows
      only: for a new roll the column is the run's own answer, and worked out again from
      rounded scores a lead at the margin can come out the other way
- [x] New tests, one for each rule under "The rules, written out": references are digital
      only, each survey year apart; the grid follows the frame's width; the rim; a winning
      score of -1; one survey alone confident when it stands clear; a frame with no reference
      has its one row; the line's survey and its tie; the bar, and `off_m` as an argument; a
      corrected line's confident frames and its other frames, between and past the confident
      ones; a line with too few or too scattered matches moves only its confident frames; two rolls sharing frame numbers stay apart
- [x] Move `published_frames()`, `Places`, `surveys()`, `LIMIT`, `grid_for()` and
      `frame_jobs()` into `data-raw/placement_measure-digital.py`, film kind kept;
      `data-raw/rotation_screen-reference.py` keeps those names bound to them.
      `published_frames()` also returns each frame's GeoTIFF path and its catalogue position
      without the shift. `tests/test_rotation_screen.py` passes unchanged
- [x] `bc5688`'s 62 rows gain `film_roll`, `flight_line_segment_id` (78132 for frames 123 to
      135, 78133 for 136 to 143, 78134 for 144 to 153, from the window) and `reach_m` 2,500, and
      their 2013 rows' `confident`. Show by a diff against the committed file that no other
      value moved
- [x] `--rolls <roll ...>` measures every published frame of each roll: the film frame from
      its GeoTIFF (never shifted), references chosen about the unshifted catalogue position,
      `--reach-m` (default 2,500). A roll already in the table is refused unless named with
      `--replace`. `ROLL`, `FRAMES`, `LINES`, `SURVEYS` and `SHIFT_SURVEY` go, but for the
      default survey of `confident()`; the module's docstring and the comment at its lines 25 to
      27 say what the script does now
- [x] `--shifts` writes `data-raw/placement_digital_shift.csv` for every roll in the table and
      prints, per roll and line: frames, confident, its survey, moved as `correlator`, moved as
      `roll_model` between and past measured frames, left, the largest shift, and the most any
      confident frame lies off its line's change. `--shifts --off-m N --out FILE` writes
      elsewhere, for the counts at another bar
- [x] Run to a scratch file on `bc5688` (`--rolls bc5688 --replace --out <scratch>`): each of
      its 30 `correlator` frames reads within 150 m of its committed shift. `--shifts` from the
      committed table writes `bc5688`'s 31 rows byte for byte

## Phase 3: the shift table reaches the window

Before the measurement, so that no commit leaves the tests failing (the review: two committed
tests read the whole shift table as `bc5688`'s). Tests first, in `tests/test_aoi.R`, on
temporary files and the 31 committed rows.

- [x] Tests for `aoi_placement_table()`: a row of the table measured here replaces an imported
      `none`; a frame in neither is still `none`, 0, 0; a frame in both with the same source and
      the same shift as numbers is one row (`1659` and `1659.0` are the same shift); a frame in
      both with a different shift or source is refused by name; a frame twice in the measured
      table is refused; a source that is not `correlator` or `roll_model`, or a shift that is
      not finite, is refused; it returns one row per `airp_id` and the four columns
      `01_fetch.R` matches on. The two tests at `tests/test_aoi.R` lines 672 to 680 are
      rewritten to read `bc5688`'s rows by `film_roll`, and a new one holds every other row of
      the measured table to the window value it gives
- [x] `aoi_placement_table()` in `scripts/aoi.R` reads `data-raw/placement_frame.csv` and
      `data-raw/placement_digital_shift.csv` by those rules; the comment above
      `aoi_rotation_table()` that says the placement table comes from the import alone, and the
      docstring line in `scripts/03_cog.py` naming the one file, say both. `01_fetch.R` is not
      changed: it already joins whatever the function returns
- [x] `Rscript tests/test_aoi.R` and `uv run pytest tests` pass

## Phase 4: measure the 29 rolls

On the machine that holds `data/raw` and `data/stac`. Commit first, and edit nothing under
`data-raw/` or `tests/` while a run is going.

- [x] Measure 28 rolls at the default reach, five workers, log under
      `data/logs/placement/<stamp>/`: `bc5302 bc5303 bc5307 bc5309 bc5481 bc7327 bc7328 bc7483
      bc7746 bc7747 bc7796 bc78099 bc79173 bc84041 bc89041 bc89062 bcb90062 bcb90063 bcb90064
      bcb90099 bcc1036 bcc1041 bcc687 bcc90046 bcc90047 bcc95057 bcc992 bcc995`. Then `bc7824`
      in a run of its own at `--reach-m 4500`. Time each with `date -u` at the start and the end
- [x] Count, from the table: frames, frames with no reference, confident frames, and the lines
      and published frames that move at each bar (300 m, 500 m, every confident frame). The 500 m count is the one applied; the others go in the
      record beside it
- [x] The refactor gives the screen's answers: each of the 34 listed frames that has a digital
      reference (35 rows; the other six of the 40 were scored on film, on rolls this move
      leaves) reads within 150 m of the screen's shift on the same survey. This shows the
      script still measures as it did, not that a shift is right. Name any of the 34 whose line
      is not corrected, with the reason
- [x] Report, per corrected line: its survey, how far a second confident survey puts its
      frames where there is one, the most a confident frame lies off the line's change
      (`bc5688`: 109 m), how many frames take the line's change, how many of those lie past
      the last measured frame, and how many frames are left on lines with too few or too
      scattered matches. Say which lines have one survey only: for those the
      pictures in Phase 6 are the only check that owes nothing to that survey, and dropping a
      line after them means another run of 01
- [x] `--shifts`, then commit both tables with the measured counts in the message
- [x] Added: hide each confident frame and place it from the rest, by four ways, by distance; lay 100
      frames on wrong ground; the outward passes (`--along` at 1,000 m and 3 frames, then 1,500 m
      and 8, each run until nothing was gained)

## Phase 5: review and freeze the code

Added by the review: any change under `scripts/` or `data-raw/` after the build moves
`pipeline_sha`, and 02 and 03 then refuse until 01 has run for every AOI again.

- [x] `Rscript tests/test_aoi.R` and `uv run pytest tests` pass on the committed tables
- [x] `/code-check branch`, its fixes committed
- [x] `git fetch`, and merge `origin/main` if it moved
- [x] No sentence in code still says the placement table is imported alone, or that this
      script's corrections are carried to another repo and back

## Phase 6: rebuild on this machine; nothing is published

Run each stage by itself: `scripts/run_pipeline.sh` and `scripts/test_pipeline.R` end in the
upload. The tree is committed and clean before 01, and nothing a stage reads is edited while it
runs. Nothing here writes off the machine; 01 reads the live floodplain item and the published
collection.

- [x] Before anything: read free disk space. Into `data/_pre91/`, as the last two builds kept:
      `data/window`, `data/select`, `data/raw/georef/manifest.csv`,
      `data/raw/georef/reuse_checked.csv`, `data/cog_env.json`, `data/stac/collection.json`,
      `data/catalogue/published.parquet`, `uv.lock`, and a list of every file under `data/stac`
      with its sha256
- [x] Not installed, on purpose: 0.69.0 is out, the only `fresh` code 01 runs is the same in 0.67.0,
      and newer releases stop older packages other work on the machine may load. As planned: install the current `fresh` (installed 0.67.0, released 0.68.1) and report the version;
      fly 0.24.3 and flooded 0.8.4 are current. `fresh` resolves the Neexdzii Kwa watershed, so
      the window comparison below is also the check that its outline did not move
- [ ] `Rscript scripts/01_fetch.R` for every AOI (about 3 to 5 hours; `morr_ff04` reads the
      live floodplain item first)
- [ ] Compare `data/window` with `data/_pre91/window` frame by frame: the same frames in every
      window, and the frames whose `placement_source` or shift differ are exactly the
      `airp_id`s added to `data-raw/placement_digital_shift.csv`, no more and no fewer; no
      footprint or bearing differs. (`scripts/window_agree-check.py --snapshot` exits 1 here and
      prints only 20 lines for each AOI, so it cannot give the list.) Then the check with no
      snapshot: it passes and reports no GeoTIFF on another footprint
- [ ] Copy those frames' COGs, items and receipts into `data/_pre91/`, then move their
      GeoTIFFs from `data/raw/georef/` to `data/_pre91/georef/`, not their COGs: 02's reuse key
      holds no shift (#87)
- [ ] `Rscript scripts/02_georef.R`, `uv run python scripts/03_cog.py`,
      `uv run python scripts/05_stac_register.py --require-all-published`,
      `uv run python scripts/stac_validate.py`
- [ ] Census against the sha256 list: the COGs, items and receipts that changed are exactly
      the moved frames'; no file is added or removed; `collection.json` is the same or differs
      only in its bounding box, and say which; 20,903 items validate
- [ ] Measure the moved frames again on their built COGs
      (`data-raw/rotation_screen-reference.py --frames`, to its log; about as long as Phase 4):
      each `correlator` frame's digital row for the survey that gave its shift reads within
      150 m of zero. Say in the record that this shows the shift was applied, not that it is
      right
- [ ] Pictures for the owner to look at before any sync, under `data/logs/render/`:
      `scripts/cog_render-beside.py NEW:KNOWN` for two frames of every corrected line beside a
      digital frame, one of them a frame placed by its line where there is one and the farthest
      past the measured frames where any is, chosen on a bend, a junction or a shoreline;
      `scripts/cog_render-terrain.py` for a frame with no digital frame over it; and
      `scripts/cog_render-compare.py` for the same frames, published beside rebuilt

## Phase 7: the record

Markdown only, so `pipeline_sha` does not move and 01 runs once.

- [ ] `research/rotation_placement.md`: a section for the rolls placed against digital frames,
      with the per-roll table, the counts at each bar, what the two surveys' spread means for a
      corrected frame, the lines left and why, the frames placed past what was measured, the six
      rolls with no digital reference, and what the measurement cannot see (a roll's other lines
      where no frame was scored in #88 were never looked at). Its header line gains the date
      and #91
- [ ] `research/collection_history.md`: the build, its counts and times; the per-AOI frame
      counts do not change
- [ ] `CLAUDE.md`: Known issues (the corrected rolls, the six left, the three still withdrawn
      under their new issue), and the sentence on imported tables gains the table measured here
      and that it overrules an imported `none`. `research/item_properties.md` and
      `scripts/README.md`: where a placement shift comes from
- [ ] `data/reports/*.md`: the five tracked reports 01 and 02 rewrote, committed as built
- [ ] `README.Rmd`: the placement sentences, then render `README.md`
- [ ] `NEWS.md`: a new `## Unreleased` heading above v1.6.0, with how many frames on how many
      rolls moved and by how much, and the table that now holds shifts measured here
- [ ] Resolve every issue number the branch adds against its title before the PR

## Owed at the end (reported, done after merge)

- [ ] The publish, on the owner's word. Look at the pictures from Phase 6 first, and do not
      sync if a frame sits off its neighbour. Then back up, sync, register the items that
      differ, verify, and run the render check expecting the published copies of the named
      frames to match
- [ ] Cut the next version tag once the sync publishes, refresh the published-id snapshot, and
      add the date, tag, backup stamp and bucket size to `research/collection_history.md`
- [ ] Mark the publish done on #91 by hand once it has verified

## Validation

- [ ] Tests pass: `Rscript tests/test_aoi.R`, `uv run pytest tests`
- [ ] `/code-check` clean, once over the branch in Phase 5, and again over anything changed
      after it
- [ ] PWF checkboxes match landed work
- [ ] `/planning-archive` on completion

How each change is proved:

- The general script: `bc5688` re-measured within 150 m of its committed shifts, its 31
  committed corrections rewritten byte for byte, and a diff showing its 62 measured rows kept
  every value.
- The measurement: the 34 listed frames with a digital reference reproduce the screen's shift,
  which shows the script was not changed by the refactor; confident frames lie near their
  line's steady change, which is the check a line's own frames make on each other.
- The reader: the tests in Phase 3, each failing before the code, and `bc5688`'s 31 window rows
  unchanged.
- The build: the windows differ in exactly the frames of the table; the file census shows no
  other COG, item or receipt moved; every item validates; the moved frames read about zero on
  their built COGs.
- The pictures are the only check that owes nothing to the survey a shift came from, and the
  sync waits on a person looking at them.

## Files the plan touches

`data-raw/placement_measure-digital.py`, `data-raw/rotation_screen-reference.py`,
`data-raw/placement_digital.csv`, `data-raw/placement_digital_shift.csv`, `scripts/aoi.R`,
`scripts/03_cog.py` (one docstring line), `tests/test_placement_measure.py`, `tests/test_aoi.R`,
`tests/test_rotation_screen.py` (read, not changed), `scripts/01_fetch.R` (read, not changed),
`planning/backlog.md`, `CLAUDE.md`, `README.Rmd`, `README.md`, `NEWS.md`, `scripts/README.md`,
`research/rotation_placement.md`, `research/collection_history.md`,
`research/item_properties.md`, `data/reports/*.md`.
