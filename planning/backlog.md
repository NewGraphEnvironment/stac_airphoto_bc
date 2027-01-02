# stac_airphoto_bc backlog: move order

**Verified:** 2026-12-18 against 16 open issues · **Produced by:** a read of every unbatched open
issue body (`gh issue list --state open`) and its comments · CLAUDE.md measured at 36,183 bytes
above the conventions marker (`head -481 CLAUDE.md | wc -c`); installed fly 0.24.2, fly's newest
tag 0.24.3; stacs pinned at its newest tag v0.6.0, whose `register --dryrun` probes the API and
the host; open work searched in the fly, stacs and crate repositories

**Verified:** 2026-12-26 against 7 open issues · **Produced by:** a read of the four unbatched
open issue bodies and their comments, after move 3 published as v1.4.0 · installed fly 0.24.3,
fly's newest tag; stacs pinned at its newest tag v0.6.0, so move 4 still waits (the receipt
mapping and the raster fingerprint are both open in stacs and crate) · open work searched in fly:
the border mask and the rotation calibration each have an open issue, neither in flight

**Verified:** 2026-12-29 against 4 open issues · **Produced by:** a read of the one unbatched open
issue body, after move 5 published as v1.5.0 · the 229 rolls on a series rotation counted from the
windows and the published list: 11,521 frames; 198 rolls have a frame within 1.5 km of a digital
one, 23 more have one within 1 km of film whose rotation is known, and 8 (28 frames) have neither ·
stacs' newest tag is still v0.6.0 and its mapping v1.2.0 work is open, so move 4 waits · open work
searched in fly: its overlap measurement has an open issue on one wrong flight line, not in flight

**Verified:** 2026-12-30 against 6 open issues · **Produced by:** a read of the three unbatched open
issue bodies and their comments, after move 6 merged · published collection counted at 21,080 item
links; `bc82049` 48, `bc82050` 40 and `bc89069` 89 of them, all in the `morr_ff04` window alone ·
`uv lock --upgrade-package pyarrow` tried on a copy: it lands on 27.0.0, and
`pyarrow==26.0.1` moves only `pyarrow` · stacs' newest tag is still v0.6.0, whose code deletes nothing,
so move 4 waits

How to use this file: `/backlog-sweep` writes it. Take the first move in **Moves** that is not
ticked and not **waiting**; `/planning-init <umbrella>` plans it, one phase per batch, one PR.
A move that waits only on other moves is `open`, with them in `waits on`; `**waiting**` is for
a blocker outside this file (the owner, another repo, a PR, a count).
When the plan finds that a batch, or one of its members, is more than one PR's work, it carries the first piece and files each other piece as its own issue, naming the move it was split from, and places it nowhere in this file. The split may be recorded by number only in a `**Verified:**` paragraph, a pass's own prose, the move's state cell, its batch's carry line or an `## Order` table's `gate` cell, which `backlog_moves.sh unplaced` reads as provenance: the next `/backlog-sweep` reads the issue as unplaced, and folds it into a move other than the one it was split from.
A move added by hand, outside a pass, takes a Moves row and a `### <n>. ` batch section for each of its batches, whose first line is its carry line (`- [ ] Carried by move <m>, #<umbrella>`), then a `**Touches:**` line: a `### Batch <n>:` heading is read by neither `tick` nor `lanes`, and `list` warns on it.
`/gh-pr-merge` step 9c ticks the move on merge, and opens a move `**waiting** on PR #N` (this
repo's PR, and no other condition) when that PR merges; `/compact-prep` names the next, skipping a
move whose `waits on` names a move not yet ticked. A plan that defers one of its batches sets that
section's first line to `- [ ] Not yet in a move`: the tick leaves it open and says so, and `next`
names it once the move is done, for the next pass to place. A `NONE` from
`backlog_moves.sh next` that names batch sections means those batches have no move yet, and a
plain `NONE` is not the end either while an open issue is named nowhere here (`/compact-prep`
counts them): run `/backlog-sweep` again, the backlog is not finished.

## Moves

| move | umbrella | batches | state | lane | waits on | model |
|---|---|---|---|---|---|---|
| - [x] 1 | #73 | 1, 2: repo front matter; CLAUDE.md and the scripts README (5 issues) | done: https://github.com/NewGraphEnvironment/stac_airphoto_bc/pull/77 | A | — | sonnet |
| - [x] 2 | #74 | 3: georef code before the next build (5 issues) | done: https://github.com/NewGraphEnvironment/stac_airphoto_bc/pull/79 | B | — | opus |
| - [x] 3 | #75 | 4: the Morice floodplain gaps (2 issues) | done: https://github.com/NewGraphEnvironment/stac_airphoto_bc/pull/83 | B | 2 | fable then opus |
| - [ ] 4 | #76 | 5: receipt follow-ups (2 issues) | **waiting** on a stacs release that maps crate's receipt mapping v1.2.0 or carries a raster fingerprint | C | — | opus |
| - [x] 5 | #87 | 6, 7, 8, 9: frames drawn wrong, rebuilt and published once (4 issues) | done: https://github.com/NewGraphEnvironment/stac_airphoto_bc/pull/90 | A | — | fable then opus |
| - [x] 6 | #88 | 10: rolls on an assumed rotation, against reliable ground (1 issue) | done: https://github.com/NewGraphEnvironment/stac_airphoto_bc/pull/92 | A | — | fable then opus |
| - [x] 7 | #95 | 11, 12: the pyarrow lock bump; 177 frames withdrawn, published once (2 issues) | done: https://github.com/NewGraphEnvironment/stac_airphoto_bc/pull/99 | A | — | opus |
| - [ ] 8 | #91 | 13: frames that lie off the ground they show (1 issue) | open | A | 7 | fable then opus |

## Order

| # | tracking | batch | issues | gate | headless | why here |
|---|---|---|---:|---|---|---|
| 1 | #73 | repo front matter: #15, #50, #51 | 3 | the licence: MIT, as the sibling catalogues | — | one README render carries all three |
| 2 | #73 | CLAUDE.md and the scripts README: #67, #49 | 2 | — | likely | #49's stale sentence sits in the Pipeline section #67 trims; one pass over CLAUDE.md |
| 3 | #74 | georef code before the next build: #70, #57, #59, #64, #68 | 5 | pad roll neighbours to ±2 (moves the Neexdzii Kwa window, so a reuse check) or leave ±1 and check only | — | every member edits 02 or its helpers, so `pipeline_sha` moves once and one fly 0.24.3 reuse check covers them |
| 4 | #75 | the Morice floodplain gaps: #60, #63 | 2 | how the five bc4xxx rolls are measured, and whether the series gets a default | — | both add withheld frames to `morr_ff04`, so one rebuild and one publish |
| 5 | #76 | receipt follow-ups: #69, #71 | 2 | carry only the one stacs has released, if only one | — | one stacs pin bump, one rewrite check, one republish of item JSONs and receipts |
| 6 | #87 | the backup guard before the next sync: #86 | 1 | — | — | the move's publish is the next sync, and the guard must count items alone before it runs |
| 7 | #87 | rolls on an assumed rotation: #81 | 1 | which rolls to measure in this move, most doubtful first; a roll that measures off its default moves published frames | — | the same beside-a-digital-frame check as batch 8, and one rebuild and publish |
| 8 | #87 | roll bc5688's positions: #82 | 1 | a shift per flight line in the placement table (corrected at its source and imported) or a flag on the items | — | measured against the same digital frames as batch 7; moves 31 published frames |
| 9 | #87 | film collars kept: #78 | 1 | `srcnodata` for the 22 frames, a lower mask threshold, or leave them as a known issue | — | changes the pinned `fly_georef()` call, so a reuse check or regenerated GeoTIFFs, then the same publish |
| 10 | #88 | rolls on an assumed rotation, against reliable ground: #88 | 1 | which rolls: all 229, or the 64 flown in the 1970s and 2000s first; and whether the four frames seen 1 to 2 km off their ground are measured and corrected here | — | one screen, one look by eye, then one rebuild and one publish for whatever is found |
| 11 | #95 | the pyarrow lock bump: #93 | 1 | — | likely | any lock change rewrites every receipt, so it rides on a publish that happens anyway |
| 12 | #95 | withdraw 177 frames: #94 | 1 | how the 177 ids leave the API; whether frames 203 and 204 of `bc5255` go out first | — | the publish batch 11 rides on, and a stacs release for the removal would change the lock too |
| 13 | #91 | frames off their ground: #91 | 1 | which frames: the flight lines measured off first, or the three withdrawn rolls too | — | puts a withdrawn roll back by taking it off batch 12's list |

### 1. Repo front matter

- [x] Carried by move 1, #73 (merged in https://github.com/NewGraphEnvironment/stac_airphoto_bc/pull/77)

**Touches:** `README.Rmd`, `README.md`, a new `LICENSE`, `data-raw/make_hexsticker.R`, `man/figures/logo.png`, `man/figures/logo_small.png`

Adds the hex sticker to the README title line from the shared template, an MIT licence and its
README line, and replaces the sister collection's stale tile count and old name with a link. The
sticker script lives under data-raw, so its commit moves `pipeline_sha`: the next build re-runs 01
anyway. Members: #15, #50, #51.

### 2. CLAUDE.md and the scripts README

- [x] Carried by move 1, #73 (merged in https://github.com/NewGraphEnvironment/stac_airphoto_bc/pull/77)

**Touches:** `CLAUDE.md`, `scripts/README.md`, and a new research directory with its README and one topic file per design record

Moves design records out of CLAUDE.md (36.2 KB above the marker on 2026-12-18, up from 33 KB when
#67 was filed) into research topic files, and rewrites the dryrun sentence in both CLAUDE.md and
the scripts README for the pinned stacs, which now probes the API and the host. Members: #67, #49.

### 3. Georef code before the next build

- [x] Carried by move 2, #74 (merged in https://github.com/NewGraphEnvironment/stac_airphoto_bc/pull/79)

**Touches:** `scripts/aoi.R`, `scripts/02_georef.R`, `scripts/test_pipeline.R`, `scripts/georef_reuse-check.R`, `scripts/README.md`, `CLAUDE.md`, `research/parallel_build.md`, `research/build_checks.md`, `NEWS.md`, `tests/test_aoi.R`, a new `scripts/window_agree-check.py`

Makes the manifest round-trip byte for byte, has the test harness warp through 02's own helpers,
closes or records the reuse-key gaps and fixes the loose doc lines, commits the window agreement
check, and moves to fly 0.24.3, retiring 02's cut-short handling if fly's atomic write covers it.
fly still has open work on a killed download leaving a truncated file, so 01's JPEG marker check
stays. Ends with a fly 0.24.3 reuse check. Members: #70, #57, #59, #64, #68.

### 4. The Morice floodplain gaps

- [x] Carried by move 3, #75 (merged in https://github.com/NewGraphEnvironment/stac_airphoto_bc/pull/83, published as v1.4.0)

**Touches:** `data-raw/rotation_roll.csv`, `data-raw/placement_frame.csv`, `data-raw/rotation_roll_overlap.csv`, `data-raw/rotation_calibrate-overlap.R`, `data-raw/tables_import-georef_validate.R`, `scripts/aoi.R`, `scripts/01_fetch.R`, `scripts/cog_render-beside.py`, `scripts/README.md`, `tests/test_aoi.R`, `tests/test_render_beside.py`, `data/reports/`, `README.Rmd`, `CLAUDE.md`, `research/rotation_placement.md`, `research/collection_history.md`, `NEWS.md`

Measures the scanning rotation of the five 1964 bc4xxx rolls so their 81 withheld frames publish,
finds why bcd13305 frames 100 and 101 fail to warp (a fly issue if the cause is there), then
rebuilds `morr_ff04` on move 2's code and publishes. Members: #60, #63.

### 5. Receipt follow-ups

- [ ] Carried by move 4, #76

**Touches:** `scripts/airphoto_receipt.py`, `scripts/stac_validate.py`, `pyproject.toml`, `uv.lock`, `tests/test_stacs_config.py`, `CLAUDE.md`, `research/provenance_receipts.md`, `NEWS.md`

Pins the stacs that implements either piece, links each item to its thumbnail, fingerprints each
COG in its receipt, and republishes item JSONs and receipts; no COG changes. Waits on stacs and
crate. Members: #69, #71.

### 6. The backup guard before the next sync

- [x] Carried by move 5, #87 (merged in https://github.com/NewGraphEnvironment/stac_airphoto_bc/pull/90, published as v1.5.0)

**Touches:** `scripts/04_s3_upload.R`, `NEWS.md`

Counts only the item JSONs at the top of the backup prefix, so the guard no longer counts the
receipts folder as an item and passes with one item missing; optionally checks the receipts'
count too. Lands before the move's sync. Members: #86.

### 7. Rolls on an assumed rotation

- [x] Carried by move 5, #87 (merged in https://github.com/NewGraphEnvironment/stac_airphoto_bc/pull/90, published as v1.5.0)

**Touches:** `data-raw/rotation_calibrate-overlap.R`, `data-raw/rotation_roll_overlap.csv`, `scripts/aoi.R`, `tests/test_aoi.R`, `research/rotation_placement.md`

Measures the rolls that publish on their series default, the 1972-73 305 mm rolls like `bcc72`
first, from their own overlapping frames, then draws a frame of each beside a digital frame of the
same ground. The gate is which rolls this move takes. Members: #81.

### 8. Roll bc5688's positions

- [x] Carried by move 5, #87 (merged in https://github.com/NewGraphEnvironment/stac_airphoto_bc/pull/90, published as v1.5.0)

**Touches:** `data-raw/placement_frame.csv`, `data-raw/tables_import-georef_validate.R`, `research/rotation_placement.md`

Measures two frames on each of the roll's three flight lines against digital frames of the same
ground, checks whether the offset is frames numbered out of place along the line, and either
shifts each line in the placement table or flags the items. Members: #82.

### 9. Film collars kept

- [x] Carried by move 5, #87 (merged in https://github.com/NewGraphEnvironment/stac_airphoto_bc/pull/90, published as v1.5.0)

**Touches:** `scripts/02_georef.R`, `tests/test_aoi.R`, `research/build_checks.md`, `research/collection_history.md`, `CLAUDE.md`, `README.Rmd`, `README.md`

Looks at the 22 frames fly's border mask declined on, decides how to drop their collar, and
regenerates them. The move then rebuilds on every batch's change and publishes once. Members: #78.

### 10. Rolls on an assumed rotation, against reliable ground

- [x] Carried by move 6, #88 (merged in https://github.com/NewGraphEnvironment/stac_airphoto_bc/pull/92, published as v1.6.0)

**Touches:** `data-raw/placement_measure-digital.py`, `data-raw/rotation_roll.csv`, `data-raw/placement_frame.csv`, `data-raw/rotation_roll_overlap.csv`, `scripts/aoi.R`, `tests/test_aoi.R`, `tests/test_placement_measure.py`, `research/rotation_placement.md`, `research/collection_history.md`, `CLAUDE.md`, `NEWS.md`, `README.Rmd`, `README.md`

Scores each roll's frames at all four turns against digital frames of the same ground, then looks by
eye at every roll that scores best at another turn or does not decide, beside the terrain where there
is relief. The score must win by the margin the script already asks for: on `bc5688` the best raw
score was twice a false match at 270, 1.5 km off. The 23 rolls with no digital frame nearby are
checked beside film whose own rotation is known, and the 8 with neither beside the terrain. The seven
rolls found wrong so far were all flown in 1972, 1975 or 2000. A roll found turned is corrected, by
way of the imported table where it was set by eye, and its frames are rebuilt and published once.
Members: #88.

### 11. The pyarrow lock bump

- [x] Carried by move 7, #95 (merged in https://github.com/NewGraphEnvironment/stac_airphoto_bc/pull/99, published as v1.6.0)

**Touches:** `uv.lock`, `NEWS.md`

Locks `pyarrow` at 26.0.1 by naming the version, since a plain upgrade takes 27.0.0, then runs the
rewrite check before any stage runs under the new lock and before batch 12 moves a file, while the
local COGs are still the reference. If the check finds a COG that differs, the bump leaves this move
and the withdrawal goes on without it. Members: #93.

**Done when:** the rewrite check passes on every local COG, and once 03 has run under the new lock, a 05
into a scratch folder differs from the items on disk only in the receipt checksums.

### 12. Withdraw 177 frames

- [x] Carried by move 7, #95 (merged in https://github.com/NewGraphEnvironment/stac_airphoto_bc/pull/99, published as v1.6.0)

**Touches:** `scripts/aoi.R`, `scripts/01_fetch.R`, `scripts/05_stac_register.py`, `scripts/README.md`, a new `data-raw/withdrawn_roll.csv`, `tests/test_aoi.R`, a new `tests/test_stac_register.py`, `tests/test_stacs_config.py`, `pyproject.toml`, `uv.lock`, `README.Rmd`, `README.md`, `CLAUDE.md`, `research/collection_history.md`, `research/rotation_placement.md`, `NEWS.md`

Adds a tracked list of withdrawn rolls, a ledger reason in 01 that wins over "already published", and
in 05 the removal of exactly the listed ids from the merge, still refusing any other loss. The local
GeoTIFFs and COGs of the 177 move aside, since 03 refuses what no ledger vouches for and 05 builds an
item for every COG it finds. Every item's receipt checksum moves with batch 11, so "no other frame
moved" is shown by COG checksums and recipe ids, not by item bytes. Then 01 for every area, 02, 03, 05,
one sync, one registration and one tag. Members: #94.

**Gate:** how the 177 ids leave the API: a removal of named ids added to stacs and pinned here
(recommended, since stacs deletes nothing today and its check fails on ids left behind), or one
removal by hand. And whether frames 203 and 204 of `bc5255` go out with this publish (recommended) or
before it.

**Done when:** the collection and the API agree at 20,903 items, and the 177 files of each kind are
still in the bucket with nothing linking to them.

### 13. Frames that lie off the ground they show

- [ ] Carried by move 8, #91 (the three withdrawn rolls split off as #100, 2027-01-01)

**Touches:** `data-raw/placement_measure-digital.py`, `data-raw/rotation_screen-reference.py`, `data-raw/placement_digital.csv`, `data-raw/placement_digital_shift.csv`, `data-raw/withdrawn_roll.csv`, `scripts/aoi.R`, `scripts/03_cog.py`, `tests/test_placement_measure.py`, `tests/test_aoi.R`, `scripts/README.md`, `data/reports/`, `README.Rmd`, `README.md`, `CLAUDE.md`, `research/rotation_placement.md`, `research/collection_history.md`, `research/item_properties.md`, `NEWS.md`

Measures every frame on each affected flight line against digital frames of the same ground, shifts
the ones that stand clear, and looks for the true ground of the three withdrawn rolls. A roll that is
placed comes off batch 12's list, so it is built on that batch's code. Members: #91.

**Gate:** which frames this move takes: the flight lines measured off their ground first, with the
three withdrawn rolls as a second piece (recommended), or all of them.

### Singles, tracks and closures, 2026-12-30

- Placed: the three issues no move held (#91, #93, #94) form moves 7 and 8; move 4 keeps #69 and #71,
  still waiting on stacs. No closures.

### Singles, tracks and closures, 2026-12-26

- Placed: the four issues no move held (#78, #81, #82, #86) form move 5; move 4 keeps #69 and #71,
  still waiting on stacs. No closures.
- Lanes: move 5 shares `CLAUDE.md` and `NEWS.md` with move 4, which is waiting; neither needs the
  other's code, so neither waits on the other.

## Singles

## Closed and transferred

- #36: closed: done; every task in the body is ticked, and `scripts/03_cog.py` creates the in-memory copy with alpha set (line 180)
- #39: closed: superseded by #42; the script it names is gone, and `stacs register --mode drift` compares bodies, documented in CLAUDE.md and `scripts/run_pipeline.sh`
