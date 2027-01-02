# Rotation and placement: what is assumed, and why

**Verified:** as of the dates in the text; moved from `CLAUDE.md` on 2026-12-21, the overlap measurement added 2026-12-24 and extended to 17 more rolls 2026-12-28, with `bc5688`'s placement; the 229 rolls on a default checked 2026-12-30; 29 rolls placed against digital frames 2027-01-02 · **Issues:** #23, #54, #60, #67, #75, #81, #82, #87, #88, #91, #94, #100 ·
**Produced by:** `scripts/aoi.R` (`aoi_rotation_default()`), `data-raw/rotation_roll.csv`, `data-raw/placement_frame.csv`, `data-raw/rotation_calibrate-overlap.R` and the three `data-raw/rotation_roll_overlap*.csv` files it writes, `data-raw/placement_measure-digital.py` and its two `data-raw/placement_digital*.csv`

Why a frame's rotation is a per-roll value rather than derived per frame, what the series default assumes, where placement is extrapolated, and why the window carries roll neighbours. `CLAUDE.md` keeps the rules (Known issues, Item properties and COG tags).

## Rotation and placement: what is assumed, and why

- **Rotation is a per-roll constant, supplied as a column, and that deliberately
  disarms fly's refusal.** fly 0.9+ rotates each footprint onto its flight line
  and refuses a film frame without its roll's rotation, because the corner
  mapping records how the negative was scanned. A user `rotation` column is the
  highest-precedence input, so a wrong value writes a valid GeoTIFF turned a
  quarter or half turn with `success = TRUE`. That is why the value is measured or
  series-assumed per roll, labelled, and never derived per frame; and why a frame
  with **no bearing** (an axis-aligned ring, where the value would assume the
  aircraft flew north) is withheld as `no_bearing` rather than written.
- **Assumed rotations are a series rule, and one bin has no reliable default.**
  `bc5xxx` rolls flown 1975-76 take 90 and every one is listed in the AOI report
  for review by eye; the five rolls known there disagree (three at 0: `bc5674`,
  `bc5675`, `bc5688`; two at 90). A wrong default is 90° or 180° off and visible beside a frame of the same
  ground, not subtly wrong; drawn alone, a turned frame looks like any other.
- **Roll-model placements are not measured on the frame itself.** Of the 212 in the imported table,
  211 are on three rolls, and 135 of those lie outside the measured area, where the roll's
  shift is extrapolated along the roll untested. The other is `bc5688` 147, between measured frames of
  its own line. Another 500 are placed by matched neighbours on their flight line (both below).

## Why the window is padded with roll neighbours

The window is padded with each frame's roll neighbours so `fly_bearing()`, which takes
a heading from the next frame, else the previous, gives a frame the same bearing
whichever AOI's window it sits in: 74 of 669 frames shared by `se_a`/`se_b` differed
without it.

The padding is ±2 (#64; ±1 before). Since fly 0.20, `fly_bearing()` tells a flight line's
last frame by whether the step before it continues the line, so it reads from frame i−2 to
i+1. Recomputed 2026-12-22 over all 35,220 in-window rows of the five windows, ±1, ±2 and
the whole roll gave the same bearing on every frame. ±2 moved nothing then, and it is what
keeps a frame at a window's edge from being turned two ways later. Neexdzii Kwa's
neighbours went from 874 to 1,700.

## The series rule (`aoi_rotation_default()`)

`assumed_by_series` comes from `aoi_rotation_default()`: `bc4xxx` flown in 1964 → 270,
`bc5xxx` ≤1974 → 0, `bc5xxx` 1975-76 → 90 and review each, `bc` + a digit 6-9 + three or
more digits, `bcb` and `bcc` → 90; any other roll (a 1963 `bc4xxx`, a later `bc5xxx`, an
unseen series) has none, and a frame on it is withheld as `no_rotation_rule` unless already
published (#54).

The 1964 value rests on four measured rolls, all 270: `bc4261` and `bc4277` here, `bc4218` and
`bc4234` in fly's shipped table.

The 90 for `bc6xxx` on, `bcb` and `bcc` holds for 62 of the 66 rolls known here. The other four
are 270: `bcc72`, `bcc73` and `bcc74` (1972) and `bcb00003` (2000). One roll of the `bc5xxx` series
through 1974 is 270 too, not 0: `bc5255` (1967). The rolls that publish on a series default were all
checked in #88 (below).

## Measuring a roll from its own overlap

Neighbouring frames on a flight line overlap by about 60%, so at the right rotation their
common ground agrees. `fly::fly_rotation_calibrate()` warps each line at all four rotations
and scores that. A line is decisive when one rotation beats each of the others on enough pairs (a
sign test at 0.05), and a roll is decided when at least two decisive lines agree, two of
them on bearings 90° or more apart. No orthophoto is needed.
`data-raw/rotation_calibrate-overlap.R` runs it on whole rolls and writes only if at least two of
its three controls reproduce and no decisive line of any of them disagrees.

Measured 2026-12-24 (UTC) on fly 0.24.3, up to six lines a roll, and the same again on
2026-12-28 beside the 17 rolls below:

| roll | year | decisive lines | result |
|---|---|---|---|
| `bc4260` | 1964 | 0 of 6 | not decided |
| `bc4261` | 1964 | 3 of 6, all 270 | 270, as in fly's table |
| `bc4262` | 1964 | 1 of 6, 270 | not decided |
| `bc4269` | 1964 | 1 of 6, **180** | not decided |
| `bc4277` | 1964 | 3 of 6, all 270 | 270 |
| `bcc72` | 1972 | 2 of 2, both 270 | 270, as in fly's table; published at 90 until then |
| `bc5301` (control) | 1968 | 2 of 6, both 0 | 0, as reviewed |
| `bc7325` (control) | 1971 | 4 of 6, all 90 | 90, as reviewed |
| `bc5688` (control) | 1975 | 4 of 6, all 0 | 0; the reviewed value was 180 |

**The method and the reviewer were each wrong once, and pictures settled both.** Frames were
drawn beside a digital frame of the same ground, whose placement owes nothing to a roll's
rotation:

- **`bc4269` is 270, not 180.** A lake, a creek and avalanche tracks match at 270 on four frames,
  on two lines other than the one that said 180; a roll has one rotation.
  Zero and 180 are the two highest scores on all six lines, and on one of them 180 passed the
  sign test. The script names that line as a checked exception (`FALSE_LEGS`), and the roll
  takes the series default. Filed as NewGraphEnvironment/fly#122.
- **`bc5688` is 0, not 180.** The review had read one frame, where a straight highway lines up at
  180; it lines up at 0 too. Frame 136 shows a river bend, two bridges and a rail junction,
  which match at 0 and not at 180. The roll's 31 published frames were a half turn out. The value was
  corrected at its source and imported again.

So the lesson for a review by eye: judge a rotation on something with no symmetry, a bend, a
junction or a shoreline, never on a straight line.

### 17 of the rolls that published on a default

The most doubtful of the 243 that did. The other 229 are the next section.

| roll | year | decisive lines | result |
|---|---|---|---|
| `bc7328`, `bc7359` | 1971 | 4 of 6, 4 of 4, all 90 | 90 |
| `bc7360`, `bc7362` | 1971 | 2 of 6, 5 of 5, all 90 | 90 |
| `bc7363`, `bc7364`, `bc7381` | 1971 | 6 of 6, 6 of 6, 5 of 6, all 90 | 90 |
| `bc7434`, `bc7481` | 1972, 1973 | 5 of 6, 3 of 6, all 90 | 90 |
| `bc7327`, `bc7329`, `bc7361`, `bc7483` | 1971, 1973 | 3, 2, 2 and 2, all 90, on one bearing | not decided; pictures match at 90, so they stay assumed |
| `bc5675` | 1975 | 2 of 6, both 0 | 0; published at 90 until then |
| `bcc74` | 1972 | 2 of 5, both 270 | 270; published at 90 until then |
| `bc5674` | 1975 | 4 of 6, all 0, on two bearings 85° apart, short of the 90° fly asks | not decided; **0** by eye, `reviewed` |
| `bcc73` | 1972 | 0 of 2, both best at 270 | not decided; **270** by eye, `reviewed` |

Each roll was also drawn, or scored at all four turns, beside another frame of the same ground: a
digital one for 12 rolls, and film for the five southeast rolls, where no digital frame exists.
Every roll that decided agrees with its picture.

**Film is a safe reference only when its own roll is known.** `bcc73` 19 matched a 1980 frame a half
turn round, and `bcc73` 23 matched a 2000 frame as published; a roll has one rotation. Drawn beside
the valley floor from the terrain model, which owes nothing to any film, all five `bcc73` frames are
a half turn out, and so is the 2000 frame: `bcb00003`, in all 8 published frames. The 1980 frame's
roll, `bc80055`, is itself only on a series rotation, so neither modern frame was a measured reference.
`bcb00003` is 270 now, by eye. Where the ground has relief, the terrain is the better reference.

What the method cannot see: a scan mirrored about the flight line, which agrees with itself
exactly; and anything about where the roll lies. No roll in either table is at 180, so no control
covers that value.

### The 229 rolls that still published on a default

Checked 2026-12-30 (#88): 11,521 frames. A roll found right kept its label.

**Scored first.** `data-raw/rotation_screen-reference.py` lays up to three frames of each roll on digital frames of the
same ground, or on film whose own rotation is known, at all four turns. A roll `agrees` when two of its frames stand clear
at the published turn. On 30 rolls of known rotation, 182 rows, no frame stood clear at a wrong turn; 16 of 27 agreed
against digital frames and 15 of 30 against film.

| flown | agrees | undecided | no reference | rolls |
|---|---:|---:|---:|---:|
| 1960s | 2 | 4 | 1 | 7 |
| 1970s | 9 | 18 | 3 | 30 |
| 1980s | 14 | 36 | 7 | 57 |
| 1990s | 39 | 58 | 4 | 101 |
| 2000s | 16 | 13 | 5 | 34 |

**Then by eye.** 170 rolls, every one that did not agree among them, were drawn beside their terrain and the Freshwater
Atlas's lakes and rivers (`scripts/cog_render-terrain.py`), 344 frames. 316 were read without
their names in eight batches. The other 28 were read only with the roll known, 21 of them on the three rolls on other
ground, and four of the 316 were settled that way on a second look; those rows say `not blind` in
`data-raw/rotation_screen_eye.csv`. 27 pictures of known
frames, some drawn turned, were mixed in, and every one was read as drawn. 21 rolls that had agreed on the score were read
too, 20 of them drawn by seed, and all were right. Mapped water did most of the work: many frames show no valley on a 30 m terrain model, and
a lake's shape has no symmetry.

**Result:** 225 rolls right, one turned, three on other ground.

- **`bc5255`** (1967, frames 203 and 204) was a quarter turn out: a lake wide at one end and tapering at the other fits only
  after 270 degrees clockwise. Its own overlap has two decisive lines, both 270, on parallel bearings, so fly does not
  decide it. `reviewed`, set by the owner. After the rebuild, the road in 203 lies on
  the same road in a 2018 digital frame (`2307124`).
- **`bc82049`, `bc82050` and `bc89069`** fit at no turn: they show another place (#100), so their rotation is not known.
  Their 177 frames are withdrawn (`data-raw/withdrawn_roll.csv`, #94) until they are placed, so 226 of the 229 rolls
  checked stay published, 225 of them still on a default. Placing one means finding its ground first and its rotation after.
- **Six of the rolls read by eye and counted as right have no blind reading that says so**, and none of them agrees on the score: `bc7824`,
  `bc79013`, `bc80079`, `bcb90064`, `bcc04008` and `bcc801`, 62 published frames. Read blind, their frames were unreadable
  or were read another way; the readings that settled them were made with the roll known.

What it cannot see: 59 rolls stand on the score alone. A roll with one misplaced line can still be right on the frames
drawn. A roll a new window brings in is not covered.

**From a picture to a value.** A scan is drawn turned clockwise by its bearing plus its table value (12 frames on 7
rolls at 0, 90 and 270, each within 1 degree), so the right value is the published one plus the clockwise turn the
picture needs.

## Where `bc5688` lies

The catalogue puts the roll's 31 published frames (1975, 123 to 153) 1.3 to 2.0 km south of the ground
they show. `data-raw/placement_measure-digital.py` lays each on the 2013 and on the 2019 digital
frames of the same ground, over every shift up to 2.5 km, at all four turns, and over a small range of
scales and bearings. Most footprints are too large: the best scale against 2019 is 0.88 to 1.02, median
0.94 (0.88 against 2013, where the search stops). A first version that held the size fixed found no
clear match on any of the five frames it was tried on.

| line | frames | mean shift east, north (m) | farthest two frames apart (m) | off a steady change along the line, at most (m) |
|---|---:|---|---:|---:|
| 123 to 135 | 13 | -262, 1689 | 753 | 109 |
| 136 to 143 | 8 | -300, 1671 | 110 | 55 |
| 144 to 153 | 9 of 10 | -709, 1595 | 482 | 52 |

- **Each frame moves by its own shift against 2019, not its line's mean** (the owner): on two lines
  the shift changes by 55 and 67 m a frame on average, so a mean would leave their ends up to
  425 m out. 30 frames are labelled `correlator`. Frame 147 has no confident match, takes its line's
  steady change, and is `roll_model`.
- **It is not frames numbered out of place.** That would put the shift along the line, by a whole
  number of frames. It lies mostly across the second and third lines, and along the first it is 2.5 to
  3.9 frames.
- **The two surveys differ from each other by 0 to 240 m**, so a corrected frame is right to about that,
  not to a metre.
- **Measured again on the built COGs** (2026-12-28), all 30 `correlator` frames lie within 17 m of their
  2019 ground, median 0. That shows each shift was applied, not that it is right, since the same survey gave
  it. The 2013 survey, which gave none of them, puts the 28 it can place a median of 109 m and at most 237 m off. Frame 147 still matches
  neither survey clearly. Frame 148 reads 0 m against 2019 but is no longer a confident match: neither
  survey stands clear, and they put it 156 m apart, over the 150 m allowed. Beside 2019 frame
  `bcd19503_524` the highway and two ponds line up in both.

## Where the frames of 29 other rolls lie

Checking the rolls on an assumed rotation (#88) found frames the right way up and 0.5 to 3.6 km from their ground.
Every published frame of 29 rolls, 1,355 in all, was then laid on digital frames of the same ground (#91,
2027-01-02), by the same script as `bc5688`, on a grid that follows each frame's width.

**What the error is.** Along a flight line it changes steadily, then bends where the catalogue's own spacing between
frames changes: `bc5309` turns at frame 91, where the step goes from 2,594 m to 2,436 m. The catalogue looks
interpolated between fixed points, while the plane kept its spacing. `bc7824` is the worst: from 147 on the catalogue
steps about 1,430 m where the plane flew about 1,880 m, so its last frame, 167, lies 9.1 km from its catalogue position. So no one line can be fitted
through a flight line's shifts.

**How a frame is matched.** First over 2.5 km about its catalogue position (4.5 km for `bc7824`): 572 matched. Then, over 1 to
1.5 km about the place its matched neighbours give it, working outwards: 93 more. 665 frames in all. Laid on wrong ground instead, 9 to
14 km off, none of 400 tries matched. Where two surveys both match a frame (66 frames) they are a median of 105 m
apart and at most 281 m, so a matched frame is right to about that.

**Which frames move** (the owner, 2027-01-01 and 2027-01-02). A flight line with a matched frame over 500 m off is corrected: 64 of 84.
On it a matched frame moves by its own shift (`correlator`, 600 frames). Another within seven frame numbers of a matched one is placed by its
neighbours' corrected positions (`roll_model`, 500 frames): between two in proportion, past the last on a straight line through the
nearest four, or by the nearest one's shift where fewer than three are matched. At a bar of 300 m 1,155 frames would
move, and with no bar 1,199.

**How far to trust a placed frame.** Matched frames were hidden and placed from the rest (errors in m, median / 90th percentile; a
frame counts once for each side and distance tried):

| from the nearest match | trials | left where it is | placed |
|---|---:|---|---|
| between two, next to one | 450 | 620 / 1788 | 77 / 215 |
| between two, 2 to 3 away | 272 | 659 / 1959 | 169 / 458 |
| between two, 4 to 7 away | 199 | 559 / 1913 | 230 / 706 |
| past the last, next to it | 94 | 746 / 1777 | 146 / 381 |
| past the last, 2 to 3 away | 180 | 758 / 1810 | 291 / 810 |
| past the last, 4 to 7 away | 794 | 595 / 2006 | 418 / 1187 |
| past the last, 8 or more away | 751 | 488 / 1523 | 945 / 2202 |

So a `roll_model` frame past its line's last match can still be a kilometre out. Beyond seven numbers such a frame is better
left. Between two matches 8 to 10 away, placing would still win (61% of trials); 7 frames are of that kind and were left with the rest.

| roll | published | lines corrected | matched | placed between | placed past | left | farthest move (m) |
|---|---:|---|---:|---:|---:|---:|---:|
| bc5302 | 101 | 5 of 5 | 37 | 21 | 23 | 20 | 3182 |
| bc5303 | 37 | 4 of 4 | 26 | 6 | 5 | 0 | 2661 |
| bc5307 | 6 | 1 of 2 | 2 | 0 | 2 | 2 | 663 |
| bc5309 | 67 | 4 of 4 | 51 | 10 | 6 | 0 | 1687 |
| bc5481 | 3 | 1 of 2 | 1 | 0 | 0 | 2 | 1286 |
| bc7327 | 95 | 2 of 2 | 31 | 54 | 7 | 3 | 1860 |
| bc7328 | 236 | 6 of 6 | 90 | 119 | 27 | 0 | 1564 |
| bc7483 | 17 | 2 of 2 | 17 | 0 | 0 | 0 | 1295 |
| bc7746 | 50 | 2 of 2 | 40 | 10 | 0 | 0 | 1629 |
| bc7747 | 29 | 1 of 2 | 14 | 1 | 0 | 14 | 580 |
| bc7796 | 57 | 3 of 4 | 36 | 4 | 6 | 11 | 4599 |
| bc78099 | 47 | 2 of 3 | 26 | 4 | 3 | 14 | 1061 |
| bc7824 | 23 | 1 of 1 | 17 | 6 | 0 | 0 | 9134 |
| bc79173 | 11 | 1 of 2 | 8 | 0 | 2 | 1 | 1499 |
| bc84041 | 6 | 1 of 2 | 1 | 0 | 3 | 2 | 565 |
| bc89041 | 47 | 1 of 6 | 8 | 1 | 0 | 38 | 1294 |
| bc89062 | 11 | 1 of 1 | 5 | 2 | 4 | 0 | 774 |
| bcb90062 | 77 | 3 of 3 | 25 | 16 | 21 | 15 | 2489 |
| bcb90063 | 33 | 2 of 4 | 19 | 2 | 0 | 12 | 943 |
| bcb90064 | 26 | 0 of 2 | 0 | 0 | 0 | 26 | 0 |
| bcb90099 | 94 | 4 of 4 | 59 | 4 | 18 | 13 | 1353 |
| bcc1036 | 100 | 5 of 7 | 21 | 8 | 32 | 39 | 2499 |
| bcc1041 | 33 | 2 of 2 | 20 | 9 | 4 | 0 | 1325 |
| bcc687 | 21 | 1 of 2 | 7 | 1 | 1 | 12 | 749 |
| bcc90046 | 6 | 1 of 1 | 4 | 2 | 0 | 0 | 549 |
| bcc90047 | 11 | 2 of 2 | 7 | 0 | 4 | 0 | 1480 |
| bcc95057 | 91 | 2 of 3 | 13 | 42 | 5 | 31 | 2496 |
| bcc992 | 2 | 1 of 1 | 2 | 0 | 0 | 0 | 778 |
| bcc995 | 18 | 3 of 3 | 13 | 1 | 4 | 0 | 1164 |

**255 frames stay where the catalogue puts them:** 65 on corrected lines, too far from a match; 120 on ten lines with no match over 500 m
off; and 70 on ten lines where nothing matched, among them all 26 of `bcb90064`, which were seen by eye to be displaced.

**Six more rolls** are off their ground and were not measured, since no digital frame lies within 1.5 km of them: `bc7434`, `bc77034`,
`bc80108`, `bc82035`, `bcc837` and `bcc93066`, 39 published frames.

**What this cannot see.** Only rolls where a frame was scored or read off its ground in #88 were measured, and that scored up to three
frames a roll, so a displaced line on another roll would not show. 56 of the 64 corrected lines rest on one survey alone.

The commands, in order: `--rolls` for 28 rolls and for `bc7824` with `--reach-m 4500`; `--along` for all 29,
at its defaults and with `--reach-m 1500 --next 8`, until neither matched any more; then `--shifts`.

## Tried and dropped: film against film

Correlating a roll's frames with reviewed film rolls of other years was tried on `bc5688` and
`bc5301` on 2026-12-24 and dropped: the rotations scored too alike to tell apart. It did not search
scale or bearing.
