# Findings — Check the film rolls still on an assumed rotation against the terrain (#88)

## Issue context

**If done:** every published film frame whose scanning rotation is only assumed has been checked against the terrain, and any still drawn a quarter or half turn out is found. **If never:** turned frames stay published until someone happens to draw one beside its neighbour.

## Why

Move 5 (#87) measured the 17 rolls #81 listed, and one more turned up by accident. `bcb00003` (2000) was used as a modern reference frame, and is itself a half turn out in all 8 published frames. It takes the series default of 90 that 229 published rolls still take. Nothing in the pipeline would have shown it.

The terrain model settles it, because it owes nothing to any film: draw a frame beside the valley floor from the DEM already cached for its area, and a turned frame has its river on the wrong side.

## How

- For each roll still labelled `assumed_by_series`, draw one or two frames with clear relief beside the DEM of the same ground, valley floor marked.
- A frame on flat ground shows nothing this way: use a digital frame, or a roll that is measured or reviewed. Never one that is itself only assumed, which is how `bcb00003` misled.
- `data-raw/placement_measure-digital.py` scores a frame against digital frames at all four turns, and separates them clearly where the ground has not changed much. It can rank the rolls to look at first.
- A roll found turned moves published frames, so it needs a rebuild and a publish.

## What each roll can be checked against (measured 2026-12-29)

From the windows and the published list, each frame's catalogue position to the nearest reference frame's:

| flown | rolls | frames | a digital frame within 1.5 km | only known film within 1 km | neither |
|---|---:|---:|---:|---:|---:|
| 1960s | 7 | 256 | 6 | 0 | 1 |
| 1970s | 30 | 1,262 | 24 | 4 | 2 |
| 1980s | 57 | 1,983 | 44 | 12 | 1 |
| 1990s | 101 | 6,531 | 95 | 5 | 1 |
| 2000s | 34 | 1,489 | 29 | 2 | 3 |
| all | 229 | 11,521 | 198 | 23 | 8 (28 frames) |

"Known film" is a roll labelled `measured` or `reviewed`. The seven rolls moves 3 and 5 found wrong were flown in 1972, 1975 and 2000. Take a score only when it wins by the script's margin: on `bc5688` the best raw score was twice a false match at 270, 1.5 km off.

This is move 6 in `planning/backlog.md`. Its plan asks which rolls (all 229, or the 1970s and 2000s first) and whether the four frames below are corrected too.

## Also seen: frames right way up but off their ground

Measured in passing against digital frames, not corrected, and not known to be the film frame's error in every case:

| frame | off by about |
|---|---:|
| `bc7483` 268, 274 | 1.0 and 1.2 km |
| `bc7328` 239 | 1.4 km |
| `bc7434` 124 | 1.9 km (against 1977 and later film) |

`bc5688` was corrected in move 5 (#82). Most of its footprints are also too large, by a median of 6% against 2019, which is not.

From backlog move 5 (#87).


## The four off-ground frames, scored by name (2026-12-30, `data/logs/rotation_screen/20261230T050619Z`)

All four read the turn they are published at. The shift is what would lay each on its ground, EPSG:3005 east, north.

| frame | against | shift (m) | distance (m) | clear |
|---|---|---|---:|---|
| `bc7483` 268 | 2012 digital | 873, -477 | 995 | yes |
| `bc7483` 268 | known film | 1014, -454 | 1,111 | yes |
| `bc7483` 274 | 2012 digital | 1169, 7 | 1,169 | yes |
| `bc7483` 274 | known film | 1289, 7 | 1,289 | yes |
| `bc7328` 239 | 2013 digital | 1349, -378 | 1,401 | no |
| `bc7434` 124 | known film | 1590, 510 | 1,670 | no |

`bc7328` 239 and `bc7434` 124 do not stand clear of a second place, so their shifts are not to be used as they are.

## Controls: how far the score can be trusted (2026-12-30, `data/logs/rotation_screen/20261230T045103Z`)

30 rolls of known rotation (3 of them found turned in move 5), three frames each, most relief first.

| reference | rolls | agrees | undecided | rows | read as published | of them clear | clear at another turn |
|---|---:|---:|---:|---:|---:|---:|---:|
| digital | 27 | 16 | 11 | 93 | 89 | 53 | 0 |
| known film | 30 | 15 | 15 | 89 | 80 | 43 | 0 |

- Both kinds pass the bar set after the plan review (half agree, none clear at a wrong turn); film only just.
- The most a wrong turn led the published one is 0.035, under the 0.05 margin. All 9 frames drawn turned read so.
- Only 6 rows are of frames 9 km across or more; all read as published, 4 clear.
- Scoring the least-relief frames instead was not tried: the planned rule met the bar.

## Three rolls that show other ground (2026-12-30, by eye beside the terrain and mapped water)

Every frame drawn of these rolls fits its terrain at no turn, and no digital match was found within 4 km at any
bearing for the four 1982 frames tried. The pictures are of another place than the catalogue position.

| roll | year | published frames | drawn | what gives it away |
|---|---|---:|---:|---|
| `bc82049` | 1982 | 48 | 9 | an open pit, plant and tailings pond; a town and highway; a long lakeshore; none on the map there |
| `bc82050` | 1982 | 40 | 8 | a shoreline running east-west where the mapped lake runs north-east |
| `bc89069` | 1989 | 89 | 10 | a wide braided river where creeks are mapped; 112 should be open lake and shows a glacier |

A rotation cannot be judged on them. They are not corrected here: they go to the issue on frames off their ground.
`bc7824` (1975, 23 frames) is the right way up but drifts from its ground along the roll: about 0.5 km at frame 145,
about 3.6 km at 155.

## A turned roll (2026-12-30)

`bc5255` (1967, frames 203 and 204, southeast): published at the assumed 0. In 204 a lake wide at one end and
tapering at the other matches the Freshwater Atlas's only after 270 degrees clockwise. No reference frame reaches the roll.

## From a reading to a table value (2026-12-30)

A scan is drawn turned clockwise by its bearing plus its table value: measured by laying the raw thumbnails of 12
frames on 7 rolls (values 0, 90 and 270) on their COGs, every one within 1 degree. So a roll's right value is the
published one plus the clockwise turn its picture needs, and `bc5255` is 0 + 270 = 270.

`bc5255`'s own overlap (fly 0.24.3, 116 frames in 6 lines): two decisive lines, both 270; two more best at 270, two at 180
and not decisive. fly returns `single_direction`, not decided, since no two decisive lines fly bearings 90 degrees apart.
So the overlap gives it no row, and its value is the owner's to set (Open decisions).

## By eye, 132 rolls so far (2026-12-30)

- 269 frames in `data-raw/rotation_screen_eye.csv`: 228 right, 28 off their ground, 12 unreadable, 1 turned. Every roll read
  has at least one settled frame. All 21 pictures of known frames (16 frames) mixed in unlabelled were read as drawn, 14 of them turned.
- Four rows were settled on a second look, with the roll known, and say so: `bc7824` 167 (a half turn when blind),
  `bcb90064` 238 (fitted at no turn), `bc79013` 183 and `bcc801` 106 (unreadable). `bc79013` has only that frame, so its
  outcome rests on a reading that was not blind.
- Sheets, keys and readings: `data/logs/rotation_screen/eye88/b1` to `b6`; the scripts beside them (`blind.py`, `keyed.py`,
  `nextbatch.py`, `state.py`, `tally.py`, `beside.py`) hold paths into a session scratchpad that has to be edited to reuse them.
- Right way up but displaced, for the off-ground issue: `bcb90064` (26 frames), `bcc95057` 150 (over half a frame), some of
  `bcc1036` (46 and 97, drawn but not entered in the table), `bc7824`.

## Errors that cost a retry

- A dataclass from a module loaded by `importlib.util.spec_from_file_location` cannot be pickled to a worker until the
  module is in `sys.modules` under its spec name: the first controls run died on it with the wrapper reporting exit 0.
- A lookup that loops in Python over every reference for every frame took over 100 s of set-up; masked with numpy it takes 20.
- On this machine under a load of 100 to 200, a frame that needs 2 s of CPU takes 25 to 30 s: more workers do not help.

## The screen: all 229 rolls (2026-12-30, `data/logs/rotation_screen/20261230T050345Z`)

| flown | agrees | undecided | no reference | rolls |
|---|---:|---:|---:|---:|
| 1960s | 2 | 4 | 1 | 7 |
| 1970s | 9 | 18 | 3 | 30 |
| 1980s | 14 | 36 | 7 | 57 |
| 1990s | 39 | 58 | 4 | 101 |
| 2000s | 16 | 13 | 5 | 34 |

No frame stood clear at a turn other than the published one. With the eye: 225 rolls right, 1 turned (`bc5255`), 3 on other ground.
All 20 seeded rolls that passed on the score, and `bc78099`, which also passed, read right by eye, and all 27 pictures of known frames (17 frames, some
drawn more than once) mixed in unlabelled were read as drawn, so the other 59 that passed stand on the score. In all, 344 frames on 170 rolls were read.

### Clear matches more than 500 m from the catalogue position

Median over all 277 clear rows: 211 m. 40 frames are over 500 m:

| frame | distance by survey (m) |
|---|---|
| `bc5302` 196 | 2013: 1040 |
| `bc5303` 28 | 2013: 1004 |
| `bc5307` 211 | 2013: 644 |
| `bc5307` 212 | 2013: 550 |
| `bc5309` 26 | 2013: 774 |
| `bc5481` 199 | 2013: 1309 |
| `bc7327` 263 | 2013: 749 |
| `bc7483` 260 | 2012: 720 |
| `bc7483` 268 | 2012: 995 |
| `bc77034` 167 | film: 839 |
| `bc77034` 174 | film: 1685 |
| `bc7746` 112 | 2013: 1550 |
| `bc7746` 130 | 2013: 535 |
| `bc7746` 161 | 2013: 530 |
| `bc7747` 70 | 2013: 541 |
| `bc7796` 102 | 2013: 1725, 2019: 1635 |
| `bc7796` 137 | 2012: 1263 |
| `bc78099` 205 | 2013: 850 |
| `bc79173` 121 | 2013: 1413 |
| `bc80108` 76 | film: 848 |
| `bc82035` 114 | film: 1967 |
| `bc84041` 216 | 2012: 565 |
| `bc89041` 269 | 2012: 1147 |
| `bc89062` 230 | 2012: 521 |
| `bcb90062` 245 | 2013: 1149 |
| `bcb90063` 4 | 2013: 533 |
| `bcb90099` 123 | 2012: 1007 |
| `bcb90099` 149 | 2012: 914 |
| `bcb90099` 171 | 2012: 774 |
| `bcc1041` 239 | 2013: 652 |
| `bcc687` 190 | 2013: 582 |
| `bcc837` 146 | film: 925 |
| `bcc90046` 170 | 2013: 549 |
| `bcc90047` 18 | 2013: 732 |
| `bcc90047` 22 | 2013: 735 |
| `bcc93066` 1 | film: 2482 |
| `bcc992` 218 | 2013: 780 |
| `bcc992` 219 | 2013: 739 |
| `bcc995` 209 | 2013: 954 |
| `bcc995` 262 | 2013: 995 |

## Noted while running (2026-12-30)

- A script that writes files, piped into `head -1`, is killed by SIGPIPE part way: its later files are left
  empty and nothing says so. One occurrence, the checklist folder of review round 2. Send its output to a file instead.
- The fetch of 2026-12-30 moved only `bc5255`: 31 of its frames across the windows, by rotation (0 to 270) and
  label, 2 of them published (203 and 204). Every other window row is the same, by AOI and roll.
