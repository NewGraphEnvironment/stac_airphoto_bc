# Plan review for #91, before the baseline, 2027-01-01

Blockers raised: 3
Owner forks: 2

One review by a fresh reader of the plan, the issue and the code, which wrote nothing. Every
finding was probed here before it was folded in or declined. No second review ran: the review
raised owner forks, so the plan goes to the owner either way.

## Findings and verdicts

1. **Blocker: one table cannot hold `bc5688`'s untouched rows and rows with new columns.**
   Confirmed: `data-raw/placement_digital.csv` has 15 columns and no roll; `shifts()` takes the
   roll and the lines from constants and keys on frame number; 11 of the 29 rolls have frame
   numbers between 123 and 153. Folded: `bc5688`'s 62 rows gain `film_roll`,
   `flight_line_segment_id` (78132, 78133, 78134, read from the window) and `reach_m`; `shifts()`
   keys on `airp_id`; the column and row order of both tables is stated.
2. **Blocker, and owner fork: a frame with no measurement on a corrected line cannot move.**
   Confirmed by count: 111 of the 1,355 frames have no digital reference, 109 on lines that do
   have measured frames, 47 between measured frame numbers and 62 past the last; 20 of 84 lines
   have more than one survey. Folded: the table gets a row for every published frame, and
   `shifts()` places every frame of a corrected line. What a frame past the measured ones does
   is the owner's: open decision 1.
3. **Blocker: `confident()` for a chosen survey was never defined, and the plan contradicted
   itself on the existing tests.** Confirmed: `confident()` needs a 2019 row, and 21 of the 29
   rolls have one survey that is not 2019; the test file has nine tests, not four, and two of
   them patch `LINES`. Folded: the rule is written out as `confident(rows, survey)` with 2019 as
   its default, and each existing test is named as kept or rewritten. Probed on `bc5688`'s
   committed rows: under the written rule 2019 has 13, 8 and 9 confident frames on its lines and
   2013 has 12, 7 and 9, so 2019 still gives every line and the 31 corrections can come out
   byte for byte; the two 2013 rows marked `True` at turn 270 become `False`.
4. **Scope, and owner fork: two rules narrowed "every frame on such a line moves".** The
   owner saw both in the gate reply and approved the plan, but not what the reviewer adds: a
   moved frame can then sit 0.5 km or more from an unmoved neighbour on its own line. Not
   decided by the review: open decision 2, whose default is the plan's rule for a line with too
   few matches, now also applied to a scattered line (the approved plan left a scattered line
   whole).
5. **Gap: the 300 m scatter rule was a hand step that a later `--shifts` would undo.**
   Confirmed. Folded: it is a rule of `shifts()` with a test, and the bar is an argument.
6. **Gap: two rows that could not be tried would count as agreeing.** Confirmed in part: 8 of
   the screen's 656 rows have every score at -1 and a shift of kilometres; none is on the 29
   rolls, and the agreement itself was read, not run. Folded as a rule and a test.
7. **Gap: the rim rule had no definition.** Confirmed: `measure()` returns no reach. Folded:
   a shift within one `same_m` of its reach; `reach_m` is a column; `bc7824` is a run of its own.
   `bc5688`'s longest shift is 2,032 m, under 2,350.
8. **Assumption: references were chosen about the shifted position.** Confirmed:
   `published_frames()` adds the shift and returns only the COG path. Folded: it also returns
   the GeoTIFF path and the unshifted position, and the placement path uses those.
9. **Ordering: committed tests would fail between the measurement and the reader.** Confirmed:
   `tests/test_aoi.R` reads the whole shift table as `bc5688`'s, and a Python test holds its
   frame numbers to `FRAMES`. Folded: the reader is Phase 3, the measurement Phase 4.
10. **Ordering: no freeze before the build.** Confirmed against the archived plan of the last
    correction, which had one. Folded as Phase 5, with the three stale sentences in code fixed
    before the build.
11. **Ordering: the only independent check comes after the build.** Accepted as a stated
    limit, not a change: a picture cannot be drawn of a shift no COG carries yet. The plan now
    says which lines have one survey and that dropping one after the pictures costs another 01.
12. **Gap: "the same shift" must be compared as numbers.** Confirmed: `1659` in one table is
    `1659.0` in the other. Folded, with the return shape `01_fetch.R` needs, and the difference
    from `aoi_rotation_table()` named as deliberate.
13. **Assumption: this repo's table overrules the imported `none` on six rolls.** Confirmed:
    239 published frames. Folded into the decision's text and the edit of #91; the plan's
    "30 of the 35 rolls" was wrong and is 29.
14. **Acceptance: the snapshot check prints 20 lines for each AOI.** Confirmed (`SHOW = 20`).
    Folded: the windows are compared frame by frame, and the check then runs with no snapshot.
15. **Gap: the snapshot was thinner than the last two builds'.** Confirmed against
    `data/_pre95`. Folded, and it now comes before the `fresh` install.
16. **Gap: five tracked reports are rewritten by a build.** Confirmed by `git ls-files data`.
    Folded into Phase 7 and the file list.
17. **Acceptance: the census did not say what `collection.json` should do.** Folded: the same,
    or only the bounding box.
18. **Acceptance: three checks were misstated.** Confirmed: 34 of the 40 listed frames have a
    digital reference; "a second survey within 300 m" could not fail, and is gone; the re-measure
    on built COGs now names the row it reads.
19. **Scope: installing `fresh` is not asked by the issue.** Declined in part: an outdated
    first-party package the build uses is installed, by this repo's conventions. The risk the
    reviewer names is real, so the window comparison is named as the check that the watershed's
    outline did not move.
20. **Gap: four loose ends.** Three folded (the `**Touches:**` line, the backlog check named in
    words, a new `## Unreleased` heading). The fourth, a pointer in `progress.md` to a resume
    block, is not a gap: the block is appended when the plan is parked.

What the reviewer checked and found right is not repeated here.

## Files the plan names

```
data-raw/placement_measure-digital.py
data-raw/rotation_screen-reference.py
data-raw/placement_digital.csv
data-raw/placement_digital_shift.csv
data-raw/placement_frame.csv
data-raw/rotation_screen.csv
scripts/aoi.R
scripts/01_fetch.R
scripts/02_georef.R
scripts/03_cog.py
scripts/05_stac_register.py
scripts/stac_validate.py
scripts/window_agree-check.py
scripts/cog_render-beside.py
scripts/cog_render-terrain.py
scripts/cog_render-compare.py
scripts/README.md
tests/test_placement_measure.py
tests/test_aoi.R
tests/test_rotation_screen.py
planning/backlog.md
CLAUDE.md
README.Rmd
README.md
NEWS.md
research/rotation_placement.md
research/collection_history.md
research/item_properties.md
data/reports/morr_ff04.md
data/reports/neexdzii_kwa.md
data/reports/se_a.md
data/reports/se_b.md
data/reports/se_c.md
```
