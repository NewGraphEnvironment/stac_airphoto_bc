## Outcome

Backlog move 6 (#88): all 229 film rolls published on an assumed scanning rotation were checked against ground that owes nothing to the roll. 225 are the right way up, one was turned and is rebuilt, and three show another place. Nothing is published yet; the sync is the owner's.

- **Turned:** `bc5255` (1967) was a quarter turn out. It is set to 270, `reviewed`, by the owner, and its published frames 203 and 204 are rebuilt.
- **On other ground:** `bc82049`, `bc82050` and `bc89069`, 177 published frames, fit at no turn. They are #91, with the frames seen right way up but off their ground. Whether to withdraw the 177 until they are placed is the owner's decision there.
- **Labels:** the other 228 rolls keep `assumed_by_series`, which says how the value was set. What the check found is in `data-raw/rotation_screen_roll.csv`.
- **New tools:** `data-raw/rotation_screen-reference.py` scores a roll at all four turns, `scripts/cog_render-terrain.py` draws a frame beside its terrain and mapped water, and `scripts/water_fetch-fwa.R` fetches that water. A roll a new window brings in needs the same check before it is published.

What was learned: a lake's outline settles a frame that the terrain model cannot, since many frames show no valley at 30 m and a lake has no symmetry. A frame that fits at no turn is not a rotation problem at all, which is how three misplaced rolls came out of a check for turned ones. Six of the 225 rest only on readings made with the roll known, not blind: `bc7824`, `bc79013`, `bc80079`, `bcb90064`, `bcc04008` and `bcc801`, 62 frames.

Wrong turns: two controls runs were started side by side and starved each other. `bc5255` was first said to have one published frame; it has two. The text first said every frame was read blind and that 20 rolls passed on the score were read by eye; 28 frames were read only with the roll known, and it is 21 rolls. fly's overlap measurement was tried on `bc5255` and does not decide it: both its decisive lines say 270, on parallel bearings.

The pull request in the private orthophoto catalogue that holds `bc5255`'s value merges first or together with this one, by merge commit: line 1 of both imported tables names its commit.

## Measurement

Method, controls and limits: [`research/rotation_placement.md`](../../../research/rotation_placement.md); the build: [`research/collection_history.md`](../../../research/collection_history.md).

- **The score:** 80 rolls agree, 129 are undecided, 20 have no reference. On 30 rolls of known rotation, 182 rows, no frame stood clear at a wrong turn.
- **By eye:** 344 frames on 170 rolls, 316 of them read blind. 27 pictures of known frames, 18 of them turned, were mixed in and all were read as drawn. 59 rolls stand on the score alone.
- **Files:** of 63,241 before the build, six changed: the COG, item and receipt of 203 and 204. None was added or removed.
- **Items:** 21,080 of 21,080 pass validation.
- **Labels:** `assumed_by_series` 11,521 frames on 229 rolls before, 11,519 on 228 after.
- **Time:** 01 took 2 h 23 min for every AOI in three processes, 02 50 min, 03 35 min, 05 17 min, validation 3 min.
- **Review:** six rounds, 7, 3, 3, 0, 4 and 0 findings, all fixed. Rounds 2 and 3 each found one inside an earlier round's fix, so rounds 3, 5 and 6 were enumerations. None changed an outcome.
- **Tests:** 332 R checks and 306 Python tests pass.

## Evidence

Local, not tracked: `data/logs/rebuild88/`, `data/logs/rotation_screen/eye88/`, and `data/logs/render/`. **The pictures to look at before the sync are in `data/logs/render/20261230-build/`:**

| folder | what it shows |
|---|---|
| `terrain/` | 203 and 204 beside their terrain and mapped water: the lake has its mapped shape |
| `beside/` | each beside a 2018 digital frame: in 203 the road lies on the same road |
| `compare/` | published, rebuilt and the difference |

These readings are the session's, not a person's.

## Owed

All done 2027-01-01: published as v1.6.0 (`research/collection_history.md`, #88 and #95).

- If a value was set in the private orthophoto catalogue's table, its pull request merges
      first or together with this one, by merge commit
- If frames changed, the publish, by the owner: look at the pictures first, and do not sync if
      a frame sits turned. Otherwise back up, sync, register, verify, run the render check
      expecting the published copy to match on the changed frames, cut the next tag once the sync
      publishes, and refresh the published-id snapshot
- After a sync: add the published date, tag and backup stamp to
      `research/collection_history.md`, re-measure the bucket, and mark #88 done by hand once the
      frames are published

Closed by: the pull request for branch 88-check-the-film-rolls-still-on-an-assumed
