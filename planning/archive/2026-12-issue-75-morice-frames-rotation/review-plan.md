# Plan review for #75: backlog move 3, publish the withheld Morice floodplain frames

Blockers raised: 0
Owner forks: 1

Reviewed 2026-12-23 by a Plan agent that read the plan against issues #75, #60 and #63, the
backlog section and the code; it ran nothing that writes. Each finding was probed in this
session before it was folded or declined. No pipeline guard refuses the plan.

## Findings

1. **Acceptance, Phase 3 (the snapshot comparison).** `scripts/window_agree-check.py:43` sets
   `SHOW = 20`, so the command line prints 20 differences and a count: "exactly the measured
   rolls' rows" cannot be read off it. **Confirmed, folded:** the comparison calls the script's
   own `snapshot_differences()`.
2. **Acceptance, Context and Phase 3 (what the default moves).** `se_c`'s window holds 11
   in-window rows on 1964 rolls `bc4239` (3) and `bc4240` (8), all `footprint_misses_aoi`,
   which gain a rotation under the series default. **Confirmed** (window parquet: 11 in window,
   4 more as padded neighbours; `morr_ff04` 154 in window), **folded:** the expected set is the
   in-window rows on 1964 `bc4xxx` rolls in both windows, and the follow-up issue names the two
   rolls.
3. **Acceptance, Phase 3 (ledgers byte for byte).** The first 01 run since doubles are parsed
   exactly moves ledger doubles in the last digit (`research/build_checks.md`, the dry-run
   table). **Confirmed, folded:** outcomes compared exactly, doubles to a tolerance.
4. **Acceptance, Phase 3 (counts before 02).** 01 writes the two `bcd13305` frames as
   `selected`; only 02 sets `georef_failed`. **Confirmed** (`scripts/02_georef.R:76`),
   **folded:** counts stated after 01 and after 02, with a rule for a `fetch_failed`.
5. **Ordering, Phase 4 (code edits after the rebuild).** Editing `scripts/aoi.R` after Phase 3
   moves `pipeline_sha` (`scripts/pipeline_sha.sh:16`), and 02 and 03 then refuse the windows;
   the report text is written into all five tracked reports. **Confirmed, folded:** every edit
   under `scripts/` and `data-raw/` moved to Phase 1, the code review runs before the snapshot,
   and all five reports are committed as 02 leaves them.
6. **Assumption, findings ("the two tables agree where they overlap").** fly ships `bcc72`
   (1972) at 270 on two decisive legs, and this collection publishes its frames 125 to 129
   (ids 1389712 to 1389716, `se_a` and `se_b`) at 90, `assumed_by_series`. **Confirmed** (fly's
   table and legs file; both ledgers). Either five published frames are a half turn out or the
   overlap method is wrong on a roll. **An owner fork, not decided here:** written under
   `## Open decisions`. Folded regardless: the script measures `bcc72`, and one of the five is
   drawn beside a neighbour for the look before the sync.
7. **Acceptance, Phase 1 (controls).** All eight rolls are whole in the neighbour cache with 6
   to 14 qualifying legs each (the reviewer's count; not re-run here). `bc4261` is a replay of
   fly's own method, not a known answer; no control exercises 270; the pass rule read the
   roll's state only, so a disagreeing decisive leg or a thumbnail outage read as "did not
   decide". `bc7325` is 1971 and 305 mm (**confirmed** in the neighbour cache), the class fly
   ships at 270, so a miss there would question published `reviewed` frames. **Folded:** a miss
   is any decisive leg naming another rotation; an outage is a re-run; the stop branch says
   what a control miss means.
8. **Checked, holds: driving `fly_rotation_calibrate()`.** Its inputs are what the roll query
   returns; its `rotation` is the value `fly_georef()` takes from the column; its defaults
   match 02's call; both output files can be built from its return. Its trial GeoTIFFs are
   about 6 GB by the reviewer's estimate (not measured), noted in Phase 1.
9. **Gap, Phase 1 (evidence files).** A verdict recomputes from the pairs, not from leg rows.
   **Folded:** a pairs file, and every qualifying leg kept. Where the evidence lives is a
   mechanism, decided: `data-raw/`, beside the table.
10. **Assumption, Phase 1 (the overlap table).** A control written into the overlap table would
    be a roll in both tables, and 01 would stop for every AOI; an absent file and the test of a
    value not yet measured were undefined. **Folded:** the table holds the five rolls only, the
    reader lands after the table and needs both files, and the default's tests are written
    once the value is known.
11. **Assumption, Phase 2 (the cause is open).** Mostly answerable by reading: the thumbnails
    of frames 099 to 102 are all 884 x 972 (**confirmed**, `sips`), fly's inferred format for
    focal length 92 is 100.34 x 56.91 mm (**confirmed**, `camera_formats.csv`), and
    `fly_georef()` skips a frame stretched past 8% (**confirmed**, `fly_georef.R:473`).
    **Folded:** the probe confirms it, is handed the whole window and the DEM, and a fly issue
    is the expected outcome. The reviewer's note that `aoi_georef_inputs()` needs
    `require_fly = FALSE` was not probed and is marked so in the plan.
12. **Scope, Phase 3 (updating `fresh`).** No issue asks for it, and fresh 0.58.0 changed
    `frs_watershed_at_measure()` to return 2D geometry (**confirmed**, fresh's changelog).
    **Kept, not an owner fork:** the house rule treats an outdated first-party package the work
    uses as an install the build runs. **Folded:** its own step, with a comparison of the
    resolved outline against the cached one before 01.
13. **Acceptance, Phase 3 (the look by eye).** `cog_render-compare.py` draws a frame alone
    over a checkerboard, which cannot show a quarter turn or a mirror. **Confirmed** (its
    docstring). **A mechanism, decided:** a small script draws a new frame beside a published
    one over the same ground.
14. **Gap, Phase 3 (counts and the stop branch).** The expected counts held only if every roll
    decides, and `collection.json` changes. **Folded:** with the default every one of the 81
    is selected whichever rolls decide; no Phase 3 after a control miss; the collection file is
    the named exception.
15. **Assumption ("no fly bump").** Holds for another reason: the windows and manifest carry
    older flys, and both pairs are recorded as passed. **Folded** into the reason given.
16. **Gap, Phase 4 (stale statements not listed).** The year range and count of the published
    collection (`CLAUDE.md`, `README.Rmd`, its renders), `README.Rmd:78`, the script table in
    `scripts/README.md`, the fly functions listed in `CLAUDE.md`, two roxygen blocks, and the
    research file's "Produced by" line. **Folded;** the published count and year range go
    under "After the sync". That `index.html` renders from `README.Rmd` was not probed.
17. **Gap (issues and backlog).** #60's work list still says "against orthophotos" and
    "through its import script"; the PR must not close the issues; "five phases" was four; the
    backlog's Touches line is short. **Folded;** the gate decisions are written into the issue
    bodies by the planning session.

## Files the plan names

scripts/aoi.R
scripts/01_fetch.R
scripts/02_georef.R
scripts/03_cog.py
scripts/05_stac_register.py
scripts/stac_validate.py
scripts/window_agree-check.py
scripts/cog_render-compare.py
scripts/cog_render-beside.py
scripts/airphoto_props.py
scripts/pipeline_sha.sh
scripts/README.md
data-raw/rotation_roll.csv
data-raw/rotation_calibrate-overlap.R
data-raw/rotation_roll_overlap.csv
data-raw/rotation_roll_overlap_legs.csv
data-raw/rotation_roll_overlap_pairs.csv
data-raw/tables_import-georef_validate.R
tests/test_aoi.R
tests/test_render.py
tests/test_window_agree.py
data/reports/morr_ff04.md
data/reports/neexdzii_kwa.md
data/reports/se_a.md
data/reports/se_b.md
data/reports/se_c.md
research/rotation_placement.md
research/collection_history.md
research/build_checks.md
CLAUDE.md
NEWS.md
README.Rmd
README.md
index.html
planning/backlog.md
