# Rotation and placement: what is assumed, and why

**Verified:** as of the dates in the text; moved from `CLAUDE.md` on 2026-12-21, the overlap measurement added 2026-12-24 · **Issues:** #23, #54, #60, #67, #75, #81, #82 ·
**Produced by:** `scripts/aoi.R` (`aoi_rotation_default()`), `data-raw/rotation_roll.csv`, `data-raw/placement_frame.csv`, `data-raw/rotation_calibrate-overlap.R` and the three `data-raw/rotation_roll_overlap*.csv` files it writes

Why a frame's rotation is a per-roll value rather than derived per frame, what the series default assumes, where placement is extrapolated, and why the window carries roll neighbours. `CLAUDE.md` keeps the rules (Known issues, Build properties on items).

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
  for review by eye; their three measured neighbours disagree (two at 90, one at
  0, `bc5688`). A wrong default is 90° or 180° off and visible beside a frame of the same
  ground, not subtly wrong; drawn alone, a turned frame looks like any other.
- **Roll-model placements are carried past what was measured.** Of the 211
  `roll_model` frames on three rolls, 135 lie outside the measured area, where
  the roll's shift is extrapolated along the roll untested.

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
`bc4234` in fly's shipped table. The rolls that publish on a default, and which to doubt
first, are listed in #81.

## Measuring a roll from its own overlap (#60)

Neighbouring frames on a flight line overlap by about 60%, so at the right rotation their
common ground agrees. `fly::fly_rotation_calibrate()` warps each line at all four rotations
and scores that. A line is decisive when one rotation beats each of the others on enough pairs (a
sign test at 0.05), and a roll is decided when at least two decisive lines agree, two of
them on bearings 90° or more apart. No orthophoto is needed.
`data-raw/rotation_calibrate-overlap.R` runs it on whole rolls and writes only if at least two of
its three controls reproduce and no decisive line of any of them disagrees.

Measured 2026-12-24 (UTC) on fly 0.24.3, up to six lines a roll:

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

What the method cannot see: a scan mirrored about the flight line, which agrees with itself
exactly; and anything about where the roll lies. Frame 136 of `bc5688` is about 1.6 km from the
ground it shows, by the catalogue's own centroid. Four more of its frames (127, 131, 147, 152),
drawn beside digital frames, show other ground too; how far out they are was not measured (#82). No roll in either table is at 180, so
no control covers that value.

Correlating a roll's frames with reviewed film rolls of other years was tried on `bc5688` and
`bc5301` and dropped: the rotations scored too alike to tell apart.
