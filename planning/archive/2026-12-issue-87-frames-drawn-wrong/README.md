## Outcome

Backlog move 5 (#87) in one PR: the published frames drawn wrong are rebuilt once, on fly 0.24.3. Nothing is published yet; the sync is the owner's.

- **The backup guard compares ids (#86).** The upload stops unless every published item has both its JSON and its receipt in the backup. It used to count the backup's lines, one of which was a folder, so one missing item would have passed.
- **21 frames are turned (#81).** `bc5675` and `bcc74` by measuring their own overlapping frames; `bc5674` and `bcc73` by eye against later frames and the terrain, and `bcb00003` by eye against the terrain, each set by the owner. Nine more rolls measured at the value they already had, and their 1,130 frames are relabelled.
- **`bc5688`'s 31 frames lie on their ground (#82).** The catalogue's positions are 1.3 to 2.0 km out. 30 take their own measured shift and 147 its line's.
- **The film collars stay (#78).** Treating black as empty made holes in dark ground, so it was dropped and the 22 frames are a known issue.

What was learned: a reference frame needs a known rotation of its own. `bcc73` 19 matched a 1980 frame a half turn round and `bcc73` 23 matched `bcb00003` as published; `bcb00003` was itself a half turn out, and only the terrain settled it. 229 published rolls still take a series rotation, and few were ever looked at (#88). Four more frames were seen 1.0 to 1.9 km off their ground and are not moved: `bc7483` 268 and 274, `bc7328` 239 and `bc7434` 124 (#88).

Wrong turns: the first correlation of `bc5688` held each frame's size fixed and found nothing, because most of its footprints are too large. A first rule for a confident match rejected frames 123 and 141 to 146, so the owner was first told that 23 frames had their own shift; it is 30. The plan took #81's 17 rolls for all that published on an assumed rotation; there were 243.

The pull request in the private orthophoto catalogue that makes the two imported tables merges first or together with this one, by merge commit: line 1 of both names its commit.

## Measurement

Method and per-roll results: [`research/rotation_placement.md`](../../../research/rotation_placement.md); the collar trial: [`research/build_checks.md`](../../../research/build_checks.md); the build: [`research/collection_history.md`](../../../research/collection_history.md).

- **Files:** of 63,241 before the build, 1,182 COGs changed, exactly the frames expected; none added or removed, and `collection.json` the same. Every item and receipt was rewritten for the lock's new hash (#84), with no other difference outside those frames.
- **Items:** 21,080 of 21,080 pass validation.
- **Labels:** `assumed_by_series` 12,672 frames on 243 rolls before, 11,521 on 229 after; `measured` 3,251 before, 4,383 after.
- **`bc5688` on the built COGs:** its 30 measured frames read a median of 0 m and at most 17 m against 2019, the survey their shifts came from. Against 2013, 28 of them read a median of 109 m and at most 237 m, about how far apart the two surveys are.
- **Relabelled frames:** 18, two on each roll, hold the published pixels. The 22 collar frames are byte for byte the published files.
- **Time:** 01 took 5 h 14 min for every AOI, 02 1 h 17 min, 03 2 h, 05 36 min, validation 6 min, on a busy machine.
- **Review:** six rounds, 3, 3, 1, 5, 2 and 3 findings, all fixed: one bug and two weak spots in round 1, and wrong statements after that. None was inside an earlier round's fix. Round 5 listed the 40 statements about a group in the text added since round 3, and round 6 found nothing in the committed text.
- **Tests:** the R file's 258 labels and all eight Python test files pass.

## Evidence

Local, not tracked: `data/logs/rebuild87/`, `data/logs/rotation_overlap/20261228T142951Z`, and `data/logs/render/`. **The pictures to look at before the sync are in `20261228-build/`.** `20261228-rotation/` and `20261228-collar/` were drawn before the build: the first shows the five rolls still turned, the second the dropped trial. In `20261228-build/`:

| folder or file | what it shows |
|---|---|
| `terrain.png`, `terrain2000.png` | ten of the 21 turned frames, on all five rolls, each beside its terrain |
| `beside/` | seven `bc5688` frames, each beside a 2019 digital frame |
| `turned/`, `turned2000/`, `bc5688/` | published, rebuilt and the difference |
| `labels/`, `collar/` | frames whose picture must not change |

These readings are the session's, not a person's.

## Owed

All done 2026-12-29: published as v1.5.0 (`research/collection_history.md`, #87).

- The pull request in the private orthophoto catalogue merges first or together with
      this one, by merge commit: line 1 of both imported tables names its commit
- Publish, by the owner: look at the side-by-side pictures first, and do not sync if a
      frame sits turned or off its neighbour. Otherwise back up the collection and every
      item JSON, with the log reading as many item JSONs as item links and not one more;
      sync; register (every item, since each receipt checksum moves); verify; run the render check expecting the published
      copy to match on the named frames; cut the next tag once the sync publishes; refresh
      the published-id snapshot
- After the sync: add the published date, tag and backup stamp to
      `research/collection_history.md`; re-measure the bucket's size and object count;
      mark #87, #86, #81, #82 and #78 done by hand

Closed by: the pull request for branch 87-backlog-move-5-frames-drawn-wrong-rebuil
