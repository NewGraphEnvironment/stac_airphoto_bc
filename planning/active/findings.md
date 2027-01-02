# Findings — Published frames that lie off the ground they show: three whole rolls, and others by 0.5 to 3.6 km (#91)

## Issue context

**If done:** every frame listed here lies on the ground it shows, and the three withdrawn rolls can be published again. **If never:** the 177 frames of those rolls stay out of the collection, and others stay published 0.5 to 3.6 km from their ground.

This issue is the placing. Withdrawing the 177 frames meanwhile is #94, carried by #95. This is move 8 in `planning/backlog.md` and starts after #95 merges, since a roll placed here is put back by taking it off the list #94 adds.

Found while checking every roll on an assumed rotation (#88). None of this is a rotation: turning these frames does not help.

## Three rolls that show another place

Every frame drawn of them, beside the terrain and the Freshwater Atlas, fits at no turn. The four 1982 frames tried matched no digital frame within 4 km at any bearing.

| roll | flown | published frames | drawn | what gives it away |
|---|---|---:|---:|---|
| `bc82049` | 1982 | 48 | 9 | an open pit, a plant and a tailings pond; a town and a highway; none mapped there |
| `bc82050` | 1982 | 40 | 8 | a shoreline running east-west where the mapped lake runs north-east |
| `bc89069` | 1989 | 89 | 10 | a wide braided river where creeks are mapped; frame 112 should be open lake and shows a glacier |

The catalogue's positions for them look wrong for the whole roll. 16 `bc89069` frames also keep their black film collar (#78).

**Decided by the owner, 2026-12-30:** the 177 frames are withdrawn until they are placed (#94). A roll goes back once its frames lie on their own ground.

## Right way up, but off their ground

By eye: `bc7824` (23 frames) drifts along the roll, from about 0.5 km at frame 145 to about 3.6 km at 155. `bcb90064` (26 frames), `bcc95057` 150 (over half a frame) and some of `bcc1036` are displaced too.

Named before, scored again on 2026-12-30: `bc7483` 268 and 274 are 1.0 and 1.2 km off. `bc7328` 239 (about 1.4 km) and `bc7434` 124 (about 1.7 km) match, but do not stand clear of a second place, so their shifts are not to be used as they are.

40 frames of the up to three scored on each roll stand clear more than 500 m from their catalogue position (median over all clear matches: 211 m):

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

Shifts, scores and references: `data-raw/rotation_screen.csv`; readings by eye: `data-raw/rotation_screen_eye.csv`.

## What a correction needs

Every frame on each affected flight line, not only the ones scored, as `bc5688` had in #82: `data-raw/placement_measure-digital.py` measures a roll, and `confident()` says which frames may take their own shift. For the three misplaced rolls the true ground has to be found first.


## Exploration, 2027-01-01

Counted from `data/window/*.parquet`, `data/catalogue/published.parquet`, `data-raw/rotation_screen.csv`
and `data-raw/placement_frame.csv`, with `published_frames()`, `Places` and `surveys()` of
`data-raw/rotation_screen-reference.py` (a digital reference within 1,500 m, as its `LIMIT`).

- 277 rows of the screen stand clear at the published turn; the median shift is 211 m. By size:
  92 under 150 m, 94 from 150 to 300 m, 50 from 300 to 500 m, 41 over 500 m (40 frames on 29
  rolls; one frame is clear over 500 m on two surveys).
- The 35 rolls hold 1,394 published frames; 1,244 have a digital frame within 1,500 m, on
  1,347 frame-and-survey pairs.
- The screen's full run scored 656 pairs in 5,505 s on 5 workers
  (`data/logs/rotation_screen/20261230T050345Z/progress.log`).
- Of the 35 rolls, six have every frame in `data-raw/placement_frame.csv`, all as `none`:
  `bc7746`, `bc7796`, `bc84041`, `bcb90062`, `bc7824`, `bcb90064`. The other 29 are in no row.
- `scripts/01_fetch.R` joins `aoi_placement_table()` by `airp_id` and gives a frame with no row
  `none`, 0, 0. Nothing else reads the placement table: 02, 03 and 05 read the window.
- `placement_measure-digital.py`'s `REACH_M` is 2,500 m; #91 reads `bc7824` 155 as about 3.6 km off.
- `shifts()` refuses a line with fewer than three confident frames; several of the 29 rolls
  have two or three published frames in all (`bcc992` 2, `bc5481` 3).

| roll | published | lines | with a digital reference | film only | none | digital surveys (frames) | scored clear over 500 m: frame, survey, m |
|---|---:|---:|---:|---:|---:|---|---|
| `bc5302` | 101 | 5 | 88 | 7 | 6 | 2013: 88 | 196, 2013, 1040 |
| `bc5303` | 37 | 4 | 32 | 0 | 5 | 2013: 32 | 28, 2013, 1004 |
| `bc5307` | 6 | 2 | 4 | 0 | 2 | 2013: 4 | 212, 2013, 550; 211, 2013, 644 |
| `bc5309` | 67 | 4 | 59 | 5 | 3 | 2013: 59 | 26, 2013, 774 |
| `bc5481` | 3 | 2 | 3 | 0 | 0 | 2013: 3 | 199, 2013, 1309 |
| `bc7327` | 95 | 2 | 95 | 0 | 0 | 2013: 95 | 263, 2013, 749 |
| `bc7328` | 236 | 6 | 231 | 3 | 2 | 2013: 231 | by eye |
| `bc7434` | 10 | 3 | 0 | 10 | 0 | none | by eye |
| `bc7483` | 17 | 2 | 17 | 0 | 0 | 2012: 17 | 268, 2012, 995; 260, 2012, 720 |
| `bc77034` | 10 | 2 | 0 | 7 | 3 | none | 174, film, 1685; 167, film, 839 |
| `bc7746` | 50 | 2 | 50 | 0 | 0 | 2013: 45, 2012: 12 | 112, 2013, 1550; 161, 2013, 530; 130, 2013, 535 |
| `bc7747` | 29 | 2 | 29 | 0 | 0 | 2013: 29 | 70, 2013, 541 |
| `bc7796` | 57 | 4 | 53 | 4 | 0 | 2019: 20, 2013: 37, 2012: 26 | 102, 2013, 1725 and 2019, 1635; 137, 2012, 1263 |
| `bc78099` | 47 | 3 | 42 | 0 | 5 | 2013: 42 | 205, 2013, 850 |
| `bc7824` | 23 | 1 | 23 | 0 | 0 | 2012: 22, 2019: 2, 2013: 6 | by eye |
| `bc79173` | 11 | 2 | 10 | 1 | 0 | 2013: 10 | 121, 2013, 1413 |
| `bc80108` | 6 | 2 | 0 | 3 | 3 | none | 76, film, 848 |
| `bc82035` | 9 | 3 | 0 | 1 | 8 | none | 114, film, 1967 |
| `bc84041` | 6 | 2 | 4 | 2 | 0 | 2012: 4 | 216, 2012, 565 |
| `bc89041` | 47 | 6 | 39 | 3 | 5 | 2013: 20, 2012: 22 | 269, 2012, 1147 |
| `bc89062` | 11 | 1 | 4 | 2 | 5 | 2012: 4 | 230, 2012, 521 |
| `bcb90062` | 77 | 3 | 59 | 18 | 0 | 2012: 50, 2019: 3, 2013: 24 | 245, 2013, 1149 |
| `bcb90063` | 33 | 4 | 31 | 2 | 0 | 2013: 23, 2012: 21 | 4, 2013, 533 |
| `bcb90064` | 26 | 2 | 26 | 0 | 0 | 2013: 17, 2012: 18 | by eye |
| `bcb90099` | 94 | 4 | 77 | 14 | 3 | 2013: 25, 2012: 68 | 149, 2012, 914; 123, 2012, 1007; 171, 2012, 774 |
| `bcc1036` | 100 | 7 | 97 | 3 | 0 | 2013: 97 | by eye |
| `bcc1041` | 33 | 2 | 29 | 4 | 0 | 2013: 29 | 239, 2013, 652 |
| `bcc687` | 21 | 2 | 18 | 2 | 1 | 2013: 18 | 190, 2013, 582 |
| `bcc837` | 3 | 1 | 0 | 2 | 1 | none | 146, film, 925 |
| `bcc90046` | 6 | 1 | 5 | 1 | 0 | 2013: 5 | 170, 2013, 549 |
| `bcc90047` | 11 | 2 | 8 | 2 | 1 | 2013: 8 | 22, 2013, 735; 18, 2013, 732 |
| `bcc93066` | 1 | 1 | 0 | 1 | 0 | none | 1, film, 2482 |
| `bcc95057` | 91 | 3 | 91 | 0 | 0 | 2013: 91 | by eye |
| `bcc992` | 2 | 1 | 2 | 0 | 0 | 2013: 2 | 218, 2013, 780; 219, 2013, 739 |
| `bcc995` | 18 | 3 | 18 | 0 | 0 | 2013: 18 | 262, 2013, 995; 209, 2013, 954 |

"Lines" counts the flight lines among a roll's published frames.

## Open work on a file this plan edits, read 2027-01-01 after the park

#97 is open on `data-raw/rotation_screen-reference.py`: its `--rolls` path and its full run stop
in `refuse_stray()`, because the committed tables hold rolls that are withdrawn or no longer
assumed. This plan does not fix that and does not depend on it: the only path of that script
it runs is `--frames` (Phase 6), which does not call `refuse_stray()`. Moving the helpers in
Phase 2 must leave that refusal as it is, so #97 still describes the script afterwards.

## `bc7824` drifts to the end of the roll, and can be measured there (2027-01-02)

- The catalogue steps its frames 1,921 m apart up to 146, 1,110 m to 147, then about 1,429 m to 167; the
  matches say the plane kept its spacing, so the error grows by about 435 m a frame (not the 310 m the
  plan took from the readings by eye).
- At the planned 4,500 m reach only 145 to 149 are confident. The line leaves that reach at about
  frame 157, and carried on it puts 167 about 8,800 m off.
- A 9,500 m reach over the first ten pairs lost 145 and 146: a wider search finds more rival places, so no frame past 149 would be
  gained that way. Stopped there.
- Searched over 1,500 m about the place the line predicts instead, frames 153, 154, 157 to 161 and
  163 to 167 stand clear on at least one survey, all at turn 0, 46 to 531 m from the prediction. So a second pass about the
  line's own prediction measures frames that would otherwise move on trust.

## A line's error is not steady: it bends where the catalogue changes its frame spacing (2027-01-02)

The first look (1,347 pairs, 02:34 to 07:09 UTC, `data/logs/placement/20270102T023410Z/`) gave 572 of
1,355 frames a confident match on the first look. Read along their lines, the shifts change direction where the catalogue's
own step from frame to frame changes: `bc5309` line 55987 turns at frame 91 (2,594 m to 2,436 m), `bc7824`
at 146. The catalogue looks interpolated between fixed points. So one straight line along a flight line is the wrong shape, and
carried past a bend it is far out: it put `bcb90062` 220 to 237 2 to 9 km off, and frames 233 to 235,
matched since, lie about 200 m off.

Each confident frame on lines over 500 m off with at least four was hidden and placed from the rest (errors in m, median / 90th percentile,
after the two outward passes of 2027-01-02):

| hidden frame | n | left where it is | straight shift along the line | from its neighbours' corrected positions |
|---|---:|---|---|---|
| between matches, next to one | 450 | 620 / 1788 | 189 / 518 | 77 / 215 |
| between, 2 to 3 frames away | 272 | 659 / 1959 | 294 / 709 | 169 / 458 |
| between, 4 to 7 away | 199 | 559 / 1913 | 297 / 813 | 230 / 706 |
| past the last, next to it | 94 | 746 / 1777 | 285 / 757 | 146 / 381 |
| past, 2 to 3 away | 180 | 758 / 1810 | 416 / 1003 | 291 / 810 |
| past, 4 to 7 away | 794 | 595 / 2006 | 514 / 1412 | 418 / 1187 |
| past, 8 or more away | 751 | 488 / 1523 | 876 / 2155 | 945 / 2202 |

A frame hidden from both sides is counted once for each side and distance tried, so n is trials, not frames.

Laid on wrong ground, 9 to 14 km away, no frame stood clear: 100 frames at each of the four reaches used
(1,000, 1,500, 2,500 and 4,500 m; 430 rows; `wrong_ground.py` and `wrong_ground2.py` in the same
folder). So a clear match is not chance.

The third review round worked the test out again by its own code, with more trials: placing is nearer
in 79% of trials 4 to 7 from a match between two, 58% past the last, 49% at exactly seven past the last;
61% at 8 to 10 between two, and 40% at 8 to 10 past the last. With only one or two matches kept, where the nearest one's shift is used, it is 81% at 1 to 3 and
62% at 4 to 7. So seven is the break-even past the last match, and between two matches a
few more could be placed: 7 of the 65 frames left are of that kind (`bc7327` 180, 181, 278, `bcc95057` 164 to 167).

Errors that cost a retry: the first two outward passes stopped after one round each, because a new row's
line id was a number and the table's was text, so new matches never became neighbours. Fixed, with a test
that fails without the fix, and both passes run again.

## Looked at before the build (2027-01-02)

Film frames moved by their shift, drawn beside the digital frames of the same ground from the GeoTIFFs (`data/logs/render/pre91/`, 12 frames):

- Matched: `bc7824` 167 (9.1 km) and 160 (5.7 km), `bcb90062` 233 and `bc5302` 259, the match farthest from where its neighbours put it, all
  lie on their ground: road bends, a power line, gullies.
- Placed between matches: `bcc95057` 160 and 200 are close to exact.
- Placed past the last match: `bcb90099` 175 and `bc5302` 173 are visibly off, by several hundred metres and about 1 km;
  `bc5302` 126 shows no ground it can be matched to. So frames thrown far from the nearest match's own shift were tested apart (hidden
  frames, one to seven past the last match; median / 90th percentile, m):

| thrown | trials | placed | left | nearer when placed | frames moved so |
|---|---:|---|---|---:|---:|
| under 500 m | 3,067 | 276 / 778 | 559 / 1550 | 76% | 136 |
| 500 to 1,000 m | 699 | 514 / 1121 | 715 / 1995 | 61% | 24 |
| 1,000 to 1,500 m | 268 | 614 / 1530 | 990 / 3207 | 59% | 8 |
| 1,500 to 2,000 m | 101 | 658 / 1939 | 1143 / 4795 | 60% | 5 |
| 2,000 m and more | 75 | 693 / 3067 | 2719 / 7741 | 68% | 4 |

Placing still wins in every row, so the rule stands. The nine thrown 1,500 m or more are the ones to look
at before a sync: `bc5302` 125, 126, 127, 172, 173 and 174, `bc7328` 49 and 50, `bcc1036` 81.
