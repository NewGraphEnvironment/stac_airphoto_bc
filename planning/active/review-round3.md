## Checklist read

- `code-check-python.md`: in full.
- `code-check.md`: the 14 headings under `## Mechanisms`, prose, `|` rows and evidence blocks skipped; the other 25 by index line only.
- `code-check-r.md`: 7 headings, the first 1,500 characters of each (read-back shape; `nzchar(NA)`; `paste()` zero-length; `identical()` on two readers; CSV whitespace; `match()` and NA; `expect_false(identical())`); 138 by index line only.
- `code-check-spatial.md`: 4 headings (shift measured on one grid; `atan2(0, 0)`; coordinate stored as an attribute; drawn footprint); 99 by index line only.
- `code-check-shell.md`: none read beyond the index; the diff changes no shell.

index, diff and changed files read from file (read again in full after the folder was completed)

## Findings

No defect in what the code does, and no correction is wrong. The rule's basis holds (next section). Each item below is a sentence that is wrong, with the right value. The first three are in files under `scripts/` or `data-raw/`, so they are cheaper to fix before 01 runs.

- **[severity: fragile]** data-raw/placement_measure-digital.py:40-42 — "nearer their ground than the catalogue has them out to there, and farther from it beyond" is true beyond seven only for a frame past its line's last match. Between two matches, 8 to 10 numbers from the nearer one, a hidden frame placed so came out nearer: median 394 m against 541 m left alone, mean 441 m against 901 m, nearer in 61% of 174 trials; at 11 or more the two are about equal (515 m against 486 m). 7 of the 65 frames left on corrected lines are of that kind, each 8 or 9 from a match: `bc7327` 180, 181 and 278, `bcc95057` 164 to 167. `findings.md` has no row for "between, 8 or more", so a reader cannot see it. The fix is the sentence ("farther from it beyond, past the last match"); the seven itself is the owner's. Issue #91's body carries the same sentence.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"
- **[severity: fragile]** scripts/01_fetch.R:193-194 — "A frame absent from the table is outside the measured rolls and stays where the catalogue puts it" was true of the imported table, which lists its rolls' unmoved frames as `none`. It is false since this diff: 201 published frames on 13 rolls measured here are in neither table, because `placement_digital_shift.csv` lists only frames that move.
  - **Rule:** code-check.md "Written data outlives the fix"
- **[severity: fragile]** data-raw/rotation_screen-reference.py:15 — "two surveys place one spot up to 240 m differently". The new table holds 281 m (`bcb90099` 122) and 266 m (`bcb90063` 83), both 2012 against 2013 with both confident. The same figure is in planning/active/task_plan.md:79. The 300 m bar, `SURVEYS_M`, still covers it.
  - **Rule:** code-check.md "One fact derived twice"
- **[severity: fragile]** planning/active/findings.md:167 and planning/active/progress.md:115 — "1,317 pairs". The times (02:34 to 07:09, 4 h 35 min), the 29 rolls, the 1,355 frames and the 572 all include `bc7824`, whose 30 pairs the count leaves out. It is 1,347: 298 + 317 + 341 + 361 + 30 in the five logs, and 1,347 rows with a survey in the table at 2203457.
  - **Rule:** code-check.md "One fact derived twice"
- **[severity: fragile]** planning/active/progress.md:116 — "about 1 h 45 min of runs" for the outward passes. `times.txt` gives 23:19, 45:27, 7:38 and 13:37, which is 1 h 30 min (1 h 35 min from the first start to the last end).
  - **Rule:** code-check.md "One fact derived twice"
- **[severity: fragile]** planning/active/findings.md:174 — "Each confident frame on lines over 500 m off was hidden". The test left out every line with fewer than four matched frames (9 lines, 18 of the 600 frames in the table now) and every frame matched only on another survey than its line's. So the table says nothing about the case where a frame takes the nearest match's shift. My test below fills that gap, and the rule holds there.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"
- **[severity: fragile]** planning/active/findings.md:189 — "100 frames moved 9 to 14 km ... none of 215 rows stood clear at either reach". It was 100 frames at each of two reaches, drawn apart: 197 different frames. The two reaches were 2,500 and 1,000 m. 34 confident frames come from searches at 1,500 m (29) and 4,500 m (5), which this control did not try.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"
- **[severity: fragile]** planning/active/task_plan.md:53-54 — "for the six rolls the imported table holds as `none`, this repo's table overrules it". As built it does on five rolls and 185 frames (`bc7746` 50, `bc7796` 46, `bc7824` 23, `bc84041` 4, `bcb90062` 62). `bcb90064` has no match, so its 26 frames stay `none`, with 28 on the other rolls. The "239 frames" is right only for what the private table says. Issue #91's body says "It does on six rolls ... 239 published frames".
  - **Rule:** code-check.md "Written data outlives the fix"
- **[severity: fragile]** planning/active/findings.md:159 — "over the first nine pairs". That run's log shows ten, frames 145 to 154.
  - **Rule:** none
- **[severity: fragile]** tests/test_placement_measure.py:294 — "Each round reaches one frame further". The test passes `--next 2` and asserts `[[2, 3], [4, 5], [6, 7]]`: each round reaches two further.
  - **Rule:** none

## The hidden-frame test, worked out again

Own code, from `data-raw/placement_digital.csv`, on the 64 lines over 500 m off (600 matched frames). Each matched frame is hidden with every match nearer than g numbers, for each g that leaves the nearest match exactly g away; "past" uses the matches on one side only. Errors in m, as median (mean). n is trials, not frames.

| nearest match kept | n | left where it is | placed | placed is nearer |
|---|---:|---|---|---:|
| between two, 4 to 7 | 638 | 580 (938) | 252 (335) | 79% |
| between two, 7 | 100 | 571 (974) | 315 (403) | 68% |
| between two, 8 to 10 | 174 | 541 (901) | 394 (441) | 61% |
| past the last, 4 to 7 | 1904 | 635 (970) | 504 (652) | 58% |
| past the last, 7 | 386 | 581 (984) | 619 (795) | 49% |
| past the last, 8 to 10 | 886 | 544 (946) | 766 (1000) | 40% |
| past, one or two matches kept (nearest one's shift), 1 to 3 | 522 | 651 (920) | 256 (361) | 81% |
| past, one or two kept, 4 to 7 | 478 | 719 (956) | 563 (700) | 62% |
| past, one or two kept, 7 | 104 | 737 (984) | 646 (844) | 55% |
| past, one or two kept, 8 or more | 822 | 541 (967) | 713 (1263) | 34% |

- **What the rule rests on holds**: nearer out to seven as a band, and with one or two matches at every distance to seven.
- Seven is the break-even for a frame past the last match: at exactly seven the median is slightly worse and the mean better. 12 of the 500 placed frames are at that distance past the last match.
- The seven corrected lines with one or two matched frames hold at most two neighbouring ones each, so the longer distances are tested on other lines thinned to one or two matches, not on those lines themselves.

## What was run

- **The table in `findings.md`**: all seven rows repeat to the metre from the table as it stood after the second outward run, one survey a line.
- **Counts that hold**: 1,355 frames, 84 lines, 665 confident, 93 by looking outwards; 600 and 500 on 64 lines; 1,155 on 70 lines and 1,199 on 74; 65, 120 on 10 and 70 on 10 left; 29 m, 646 m, 9,134 m; 21 of 600 from another survey; 21 of 29 rolls with one survey, never 2019; 20 of 84 lines with more than one.
- **The exploration section**: all 35 roll rows (published, lines, references by survey), the 40 listed frames and distances, 277 clear rows by size, 1,394, 1,244, 1,347, 111, 109, 47 and 62, 11 rolls with numbers 123 to 153, 656 pairs in 5,505 s.
- **`bc5688`**: of its 62 rows only 134 and 137 on 2013 changed (`confident`, both at turn 270); the control's 30 frames within 18.0 m, 29 of 31 confident, 12.6 minutes; the 205 to 237 m in `confident()`.
- **`bc7824` and `bc5309`**: frame spacing, the bends at 146 and 91, 145 to 149 confident at 4,500 m, 46 to 531 m from the prediction.
- **Docstrings, argparse help, CSV headers and comments** of the changed files read against the code; `#97` and `#100` are what the text says they are.
- **Not confirmed**: "15 new or rewritten tests failed, and 3 could not start, on the old code". With the old script and the old table, the tests as committed in ae3ed99 give 13 failed and 4 that could not start; the tests may have differed when that was written.
- `uv run pytest -q tests/test_placement_measure.py`: 38 passed.
