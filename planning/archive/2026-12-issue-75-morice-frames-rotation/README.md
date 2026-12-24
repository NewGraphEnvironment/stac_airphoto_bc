## Outcome

Backlog move 3 (#75) in one PR: the 81 withheld frames of the Morice floodplain are built, and two published film rolls are turned the right way round. Nothing is published yet; the sync is the owner's.
- **A way to measure a roll without an orthophoto (#60).** `data-raw/rotation_calibrate-overlap.R` runs `fly::fly_rotation_calibrate()` on whole rolls and writes a table only when its controls reproduce. `bc4261`, `bc4277` and `bcc72` measured 270.
- **A series rule for 1964.** `bc4262` and `bc4269` did not decide and take the new `bc4xxx` 1964 default of 270, labelled `assumed_by_series`. The owner chose this on 2026-12-24.
- **Two published rolls were a half turn out.** `bcc72` (5 frames, 90 to 270) and `bc5688` (31 frames, 180 to 0, a value a person had reviewed). The owner chose to turn `bc5688` in this move.
- **Two frames still fail to warp (#63).** The catalogue links no calibration for `bcd13305` 100 and 101, and fly's fallback is another camera's shape (NewGraphEnvironment/fly#121).

What was learned: the method and the reviewer were each wrong once, and pictures beside a digital frame settled both. One line of `bc4269` passed the overlap test at 180 when the roll is 270 (NewGraphEnvironment/fly#122). The review of `bc5688` had rested on a straight highway, which lines up at 0 and at 180 alike, so a rotation is judged on a bend or a junction. Five of `bc5688`'s 31 published frames were checked for position, on all three flight lines those frames lie on, and all five are drawn on the wrong ground (#82).

Wrong turns: the script's second refusal, naming `bc4260`, was its own zero-row bug; the first, on `bc5688` and `bc4269`, was right to stop. Frame 136's offset was first put at 1.4 km by eye; correlation gave 1.55 to 1.68 km. Correlating against film rolls of other years did not tell rotations apart and was dropped. A one-sentence comment fix restarted the build, because any code commit moves `pipeline_sha`.

The pull request in the private orthophoto catalogue that corrects `bc5688` at its source merges first or together with this one, by merge commit: line 1 of both imported tables names its commit.

## Measurement

Method, per-roll results and limits: [`research/rotation_placement.md`](../../../research/rotation_placement.md). The build: [`research/collection_history.md`](../../../research/collection_history.md). All on 2026-12-24 (UTC), fly 0.24.3.
- **Windows:** 35,220 window rows (31,468 frames) compared with the snapshot; 319 rows (249 frames) changed, all of them expected, in rotation and its label alone.
- **Ledgers:** `morr_ff04` 12,633 selected, 2 `georef_failed`, 0 `no_rotation_rule` (81 before).
- **Files:** of 62,998 published files, 109 changed: `collection.json`, and the COG, item and receipt of 36 turned frames. 243 are new, for the 81 frames. None was removed.
- **Items:** 21,080, all passing validation, from 1964 to 2019.
- **`bc5688` frame 136:** 1,609, 1,554 and 1,678 m from its true place against three digital frames, with rotation 0 the best score each time.
- **Time:** 01 took 3 h 51 min for every AOI, 02 1 h 29 min, 03 1 h 41 min, 05 28 min.
- **Review:** six rounds, 5, 2, 8, 1, 2 and 7 findings, all in statements; none was a wrong rotation or a fault in the code. 24 were fixed. The last, a clause in the released v1.2.0 notes that no roll of the series had been measured (fly's table held three), is left as released. Rounds 3 to 6 enumerated every statement in their scope, and round 3 the 34 code branches too.
- **Tests:** `tests/test_aoi.R` all assertions; pytest 229 passed.

## Evidence

Local, not tracked: `data/logs/rotation_overlap/20261224T*`, `data/logs/build75_*.log`, and the pictures to look at before the sync, `data/logs/render/20261224T*`.

| roll | pairs, new beside neighbour | reading |
|---|---|---|
| `bc4261` | `1506521:2070066` | matches (creeks, a pond) |
| `bc4262` | `1506761:2069987` | matches (a creek, a braided reach, small lakes) |
| `bc4269` | `1507302:2069813` | matches (lakes) |
| `bc4277` | `1507903:2072045` | matches (clearings, a ridge edge); the weakest, with no river or junction in it |
| `bcc72` | `1389712:1387841`, `1389714:976519`, `1389716:1006424` | match (an airstrip, a road junction, a river); the neighbours are film on the series default, from three other rolls |
| `bc5688` | `1284866:2073510`, drawn with the measured shift | matches (river bends, two bridges, a rail junction) |

The first four are in `20261224T125946Z-beside`, the rest in `20261224T130035Z-beside`; the five `bcc72` frames, published against local, are in `20261224T130047Z`. The unshifted `bc5688` pictures in those folders do not match their neighbours, because of the position error. The other neighbours are digital frames, whose placement needs no roll rotation. These readings are the session's, not a person's.

## Owed

- Publish, by the owner: look at the side-by-side pictures first. If a new frame sits
  turned against its neighbour, or a rebuilt `bcc72` frame does (which would mean the published
  90 was right and the overlap method wrong on that roll), do not sync. Otherwise back up the
  collection and item JSONs, sync to the bucket, register only what changed, verify, run the
  render check expecting the published copy to match on the named frames, cut the next tag
  once the sync publishes, and refresh the published-id snapshot
- After the sync: add the published date, tag and backup stamp to
  `research/collection_history.md`; bring the published collection's count and year range
  (it now starts in 1964) up to date in `CLAUDE.md`, `README.Rmd` and its renders;
  re-measure the bucket's size and object count; and mark #75, #60 and #63 done by hand

Closed by: the pull request for branch 75-backlog-move-3-publish-the-withheld-mori
