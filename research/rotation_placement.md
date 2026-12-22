# Rotation and placement: what is assumed, and why

**Verified:** as of the dates in the text; moved from `CLAUDE.md` on 2026-12-21 · **Issues:** #23, #54, #67 ·
**Produced by:** `scripts/aoi.R` (`aoi_rotation_default()`), `data-raw/rotation_roll.csv`, `data-raw/placement_frame.csv`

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
  180, `bc5688`). A wrong default is 90° or 180° off and visible, not subtly wrong.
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

`assumed_by_series` comes from `aoi_rotation_default()`: `bc5xxx` ≤1974 → 0, `bc5xxx`
1975-76 → 90 and review each, `bc` + a digit 6-9 + three or more digits, `bcb` and `bcc`
→ 90; any other roll (`bc4xxx`, a later `bc5xxx`, an unseen series) has none, and a frame
on it is withheld as `no_rotation_rule` unless already published (#54).
