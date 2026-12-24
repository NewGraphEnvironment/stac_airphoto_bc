## Checklist read

- `code-check-python.md`: in full.
- `code-check-r.md`: read "Read-back shape must match write-back shape"; "A `data-raw/` script must load the source tree, not the installed package"; "`$` on a list partial-matches, so a longer sibling key answers for a missing one"; "`paste()` with a zero-length argument returns length ONE, not zero"; "`match()` treats NA as a matchable VALUE, so two unknowns join to each other"; "`expect_false(identical(x, y))` cannot fail when the two are different types"; "`unlist()` prefixes a `split()` group's name…"; "`[[` on a named ATOMIC vector with an absent key is an error, not `NULL`"; "`data.frame()` recycles a scalar against a zero-length column"; "`tempfile()` lives in the session tempdir…"; "`bind_rows()` of all-`NULL`…"; "`c(name = x)` keeps `x`'s own name…". That is 12; the other headings were not read past the index.
- `code-check-spatial.md`: read the five bcdata / BC WFS sections, "A raster's drawn footprint is its valid data, not its extent", "Check an alpha-masked raster by its mask flags, not its colorinterp", "`atan2(0, 0)` is 0…", "A shift measured on one grid is wrong when applied on another" and "An offset regex must be anchored to a time…". That is 10; the others were not read past the index.
- `code-check-shell.md`: read "A verification command can be shadowed by a shell function or alias" and "On this Mac `stat` and `date` are GNU…" (the diff has no shell code). The others were not read past the index.
- `code-check.md`: the prose of all 14 H3s under Mechanisms, plus "Do not edit files a long test run is reading", "A preview flag is only safe if it previews", "Documentation Staleness", "An ordered dispatch makes severity ordering load-bearing…", "A link to a repo-hosted artifact must be *tracked*…", "An assertion that matches an interpolated value cannot see the claim around it" and "A stored value is not wrong just because the raw number looks wrong". The others were not read past the index.

index, diff and changed files read from file

## The verdict in short

No finding puts a rotation in doubt, and no code path publishes a picture turned the wrong way. Nine sentences the diff wrote are false, and four older copies went stale. **Six of the eight findings touch `scripts/` or `data-raw/`, so fix them before 01 runs.** Findings 2 and 7 are markdown only.

## The mechanism

A sentence says something of a whole set (`every`, `the rolls`, `never`, `until`) or gives a number, and the evidence behind it covers only the members someone looked at. All seven earlier errors have this shape: a member that does not fit is folded in (`bc4260`, the decisive line, the undrawn rotations), or a figure is written from memory and never recomputed. Reading the sentence cannot show it. Counting the set can.

It reaches these places, by count over every added sentence:

| place | the set or number | the member that does not fit |
|---|---|---|
| overlap script, `SERIES_ROLLS` comment | "the 1964 rolls withheld" | `bc4260` |
| overlap script, `FALSE_LEGS` comment; research, `bc4269` bullet | "every line" | the decisive line, and line 1-27 |
| overlap script header, lines 17 and 26 | "one row per decided roll"; "never gets a row" | the three controls; a series roll reviewed later |
| research, last paragraph but one | 1.4 km | the number itself |
| `README.Rmd`, `scripts/aoi.R` (two copies) | "until it is measured" | `bc4262`, `bc4269` |
| side-by-side script, docstring | "rivers, roads and lakes" | a straight road |

## Findings

1. **[severity: bug]** `scripts/cog_render-beside.py:6-10` — the docstring gives the instruction that caused the `bc5688` error. It says that beside a known frame "rivers, roads and lakes run the same way in both panels or they do not". A straight road runs the same way after a half turn: two fixtures with one straight road, one of them turned 180, came out as identical panels. `CLAUDE.md`, `scripts/README.md` and the research file all say never to judge on a straight road; the tool's own help says the opposite. The next sentence also asks for a known frame "from a roll a person reviewed, or one measured against orthophotos". `bc5688` met that while it was wrong, and the class that settled it and the 1964 rolls, a digital frame, is not named. Suggested: judge on a bend, a junction or a shoreline, never a straight road; the known frame is best a digital one, whose placement owes nothing to a roll's rotation. **Touches `scripts/`.**
   - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies" ; code-check.md "Documentation Staleness"

2. **[severity: bug]** `research/rotation_placement.md:95-97` — "Frame 136 of `bc5688` is about 1.4 km from the ground it shows" is wrong: it is about 1.65 km. Matching the frame by correlation against three digital frames gave 1.66 km (`bcd13306_255`), 1.60 km (`bcd13306_254`) and 1.72 km (`bcd19503_441`), nearly due north each time. The road and rail crossing, read by hand in `bcd13306_255`, gives 1.65 km. Rounds 1 and 2 both listed this figure as not checked. The same number is in the title and body of #82 and in `planning/active/findings.md:173`, and #82 proposes a shift from it. All three matches also score higher at 0 than at 180, which confirms the corrected rotation. Markdown and an issue only.
   - **Rule:** code-check.md "The probe is broken before the world is" ; code-check.md "One fact derived twice"

3. **[severity: fragile]** `data-raw/rotation_calibrate-overlap.R:32` — "The 1964 rolls morr_ff04 withheld for want of a rotation" lists five rolls, and `bc4260` had none withheld. Its 18 frames are all `footprint_misses_aoi`; the 81 are 28, 28, 15 and 10 on the other four. This is round 2's `bc4260` error in a second place. Suggested: "The 1964 rolls in morr_ff04's window; all but bc4260 had frames withheld". **Touches `data-raw/`.**
   - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

4. **[severity: fragile]** `data-raw/rotation_calibrate-overlap.R:46-47` and `research/rotation_placement.md:84-85` — "bc4269 scores 0 and 180 alike on every line", and in the research file "Every line of the roll scores 0 and 180 alike and well above 270". On five lines 0 and 180 are within 0.04. On the excused line they are 0.082 apart, and 180 beats 0 on nine pairs of ten, which is why it was decisive. On line 1-27 the lower of the two leads 270 by 0.083. So one size of gap is called "alike" on one line and "well above" on another. The conclusion, 270, rests on the pictures and holds. Suggested: "0 and 180 are the two highest on every line, within 0.04 of each other on five of the six". Both sentences are ones earlier rounds reworded (the `FALSE_LEGS` comment and the `bc4269` bullet). **The first touches `data-raw/`.**
   - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

5. **[severity: fragile]** `README.Rmd:176`, `scripts/aoi.R:343` and `scripts/aoi.R:2324` — a film roll with no rotation is said to be withheld "until it is measured". This diff publishes 43 of the 81 frames (`bc4262` 28, `bc4269` 15) on rolls that were not measured: they take the new series default. The third copy is printed in every AOI report. Suggested: "until the roll is measured or its series has a default". `CLAUDE.md:20-21` says the same and is already due a rewrite after the rebuild. **Two of the three touch `scripts/`.**
   - **Rule:** code-check.md "Documentation Staleness"

6. **[severity: fragile]** `data-raw/rotation_calibrate-overlap.R:17` and `:26-27` — two statements of which rolls get a row do not match the code.
   - "One row per decided roll": six of the nine rolls decided and three have rows, because `overlap_rows()` leaves the controls out.
   - "A roll reviewed in rotation_roll.csv never gets a row here: aoi_rotation_table() refuses a roll in both": the script never checks. With `bc4261` added to the import as `reviewed`, `--from` wrote its row anyway, and `aoi_rotation_table()` then stopped. It fails safe, but #81 plans to review and measure more rolls, which is how this is reached.
   - Suggested: "one row per decided roll that is not a control", and "do not list a roll already in rotation_roll.csv: this script would write its row, and aoi_rotation_table() then refuses both". **Touches `data-raw/`.**
   - **Rule:** code-check.md "A guard that fails toward pass" ; code-check.md "A guard's scope, escape hatches, and remedies"

7. **[severity: fragile]** `scripts/README.md:215-222` — "`georef_failed` is currently the outcome for most film frames, and that is deliberate" is the old state of a fact this diff now states elsewhere. `research/collection_history.md` says the two `bcd13305` frames are the only such frames in any ledger, and the ledgers agree (2, both digital). The paragraph predates #23. Markdown only.
   - **Rule:** code-check.md "Documentation Staleness"

8. **[severity: fragile]** `data-raw/tables_import-georef_validate.R:9` — "`rotation_roll.csv` one row per film roll whose scanning rotation is known" is no longer true: `bc4261`, `bc4277` and `bcc72` are known and are in the other table. The diff updated the vocabulary comment lower in this file and not this line. Suggested: "known from that validation". **Touches `data-raw/`.**
   - **Rule:** code-check.md "Documentation Staleness"

## Enumeration

### Population A: every sentence the diff adds or changes

330 units: the added lines outside `planning/` and `NEWS.md`, cut into sentences by script, with code lines kept one to a row and four docstring sentences the cut had dropped added by hand. The data rows of the legs and pairs files are not in it; they were compared as files instead.

| verdict | units |
|---|---:|
| TRUE | 177 |
| FALSE | 9 |
| NOT A CLAIM (code, headings, commands, fragments) | 144 |

| file | TRUE | FALSE | not a claim |
|---|---:|---:|---:|
| `CLAUDE.md` | 6 | 0 | 5 |
| `README.Rmd` | 7 | 1 | 0 |
| `data-raw/rotation_calibrate-overlap.R` | 45 | 4 | 45 |
| `data-raw/tables_import-georef_validate.R` | 2 | 0 | 0 |
| `data-raw/` CSV headers and changed rows | 4 | 0 | 0 |
| `research/collection_history.md` | 5 | 0 | 2 |
| `research/rotation_placement.md` | 35 | 2 | 3 |
| `research/README.md` | 1 | 0 | 0 |
| `scripts/README.md` | 3 | 0 | 0 |
| `scripts/aoi.R` | 24 | 0 | 5 |
| `scripts/cog_render-beside.py` | 15 | 2 | 12 |
| `tests/test_aoi.R` | 24 | 0 | 45 |
| `tests/test_render_beside.py` | 6 | 0 | 27 |

Every row that is not TRUE or NOT A CLAIM:

| row | where | sentence | measured against | finding |
|---:|---|---|---|---|
| 18 | `README.Rmd:176` | "…is not published until it is measured" | the new default; ledger counts | 5 |
| 29 | overlap script `:17` | "one row per decided roll" | saved return: 6 decided, 3 rows | 6 |
| 32 | overlap script `:26` | "never gets a row here" | script driven in a scratch copy | 6 |
| 34 | overlap script `:32` | "The 1964 rolls morr_ff04 withheld…" | `morr_ff04` ledger | 3 |
| 45 | overlap script `:46` | "alike on every line" | legs and pairs files | 4 |
| 156 | `research/rotation_placement.md:84` | "Every line… alike and well above 270" | legs file | 4 |
| 165 | `research/rotation_placement.md:96` | "about 1.4 km" | three digital frames | 2 |
| 201 | side-by-side script `:9` | which frame may be the known one | `bc5688`'s own history | 1 |
| 328 | side-by-side script `:7` | "rivers, roads and lakes run the same way… or they do not" | fixture | 1 |

One TRUE row has a limit: "Writes three files, all or none" holds for every refusal, since each comes before the first write. A disk error between two files would still leave some written.

### Population B: other copies of each changed fact

Tracked files outside `planning/` and `NEWS.md`, found by grep on each fact's own terms. `README.md`, `index.html` and `data/reports/*.md` are generated and are rewritten later in this branch, so their old wording is not counted.

| fact | other copies read | stale |
|---|---|---|
| `bc5688` is 0 | `scripts/aoi.R` (3), research (4), tests (fixtures only) | 0 |
| what `measured` means | `CLAUDE.md`, `README.Rmd`, `scripts/aoi.R`, import script, `scripts/airphoto_props.py` | 0 |
| where the rotation tables live | `CLAUDE.md` (2), `scripts/README.md` (2), `scripts/aoi.R` (2), both `data-raw/` scripts, `scripts/01_fetch.R` | 1 (finding 8) |
| the 1964 rule | `scripts/aoi.R` (4), research (2), `README.Rmd`, `scripts/README.md`, `CLAUDE.md`, `research/collection_history.md` | 2 (finding 5, the two in `scripts/aoi.R`; `README.Rmd:176` is counted in A) |
| 1963 `bc4xxx` as the example | `scripts/aoi.R` (3), research (1) | 0 |
| `bc5xxx` 1975-76 is one at 0, two at 90 | `scripts/aoi.R` (3), research (2), `CLAUDE.md` | 0 |
| whether a turned frame shows by eye | `CLAUDE.md` (2), `scripts/README.md`, `scripts/aoi.R`, research (2), the side-by-side script | 1 (finding 1; already counted in A) |
| the controls' rule | script header, research, `scripts/README.md` | 0 |
| the two `bcd13305` frames | `CLAUDE.md`, `research/collection_history.md` (2), `scripts/README.md` | 1 (finding 7) |

So five stale copies, one of them also in A. Two notes that are not findings:

- `scripts/aoi.R:246`, `:343` and `:2323` and `scripts/01_fetch.R:272` say a wrong guess is "a quarter turn"; it can be a half turn, as `bcc72` was. The diff did not write them. Since `scripts/aoi.R:343` and `:2324` need an edit anyway, "a quarter or half turn" costs nothing now.
- The #54 entry in `research/collection_history.md:28-29` says in the present tense that the 81 frames "are withheld". It needs a new entry, or a past tense, once this move publishes.

### Population C: branches and stops

34 branches, each driven or read. All do the right thing on the inputs a real run gives them; the odd cases are noted in the table, and none is a finding.

| code | branches | driven | result |
|---|---:|---|---|
| `overlap_refusals()` | 10 | outage on an undecided roll; control missing; control against its value; fewer than two controls; replay wrong or missing; series against 270; excused leg; no decisive leg; saved return passes; `bc5688` known at 180 | all right. An outage on a roll that still ships passes, as round 1 noted. A series roll absent from the return is accepted, reachable only by a hand-made `--from` file |
| `overlap_rows()` | 4 | series roll; `bcc72` at 270; `bcc72` undecided or at another value; no decided roll | right; zero rows give a zero-row table that `aoi_rotation_table()` still reads |
| `overlap_measure()` | 2 stops | read only: no fly SHA; a roll with no frames | right |
| `main()` | 6 | bad argument; missing run folder; refusal; success. Read only: fly's table lacks a roll; a control not `reviewed` | right. `--from` on the first run's folder, which holds a bare return, stops with an R error that does not name the cause; nothing is written |
| `aoi_rotation_table()` | 3 | missing file; a roll twice; normal read | right |
| `aoi_rotation_default()` | 2 changed | 1964, as number and text; 1963, 1965 and no year; five-digit and three-digit rolls | right |
| `cog_render-beside.py` | 7 | two grids; no shared ground; boxes only; bad pair (three forms); unknown id; grey beside RGB at another resolution; a real pair | right. Two frames whose boxes touch exactly along an edge get a read error, not the "share no ground" message |

## Checked and holding

- **What moves in the windows:** recomputed over all five. Only 1964 `bc4xxx` rows (`morr_ff04`, `se_c`), `bcc72` (`se_a`, `se_b`) and `bc5688` (`neexdzii_kwa`, `morr_ff04`) change, and their padded neighbours.
- **Published now:** 31 `bc5688` items at 180 (frames 123 to 153), 5 `bcc72` items at 90, no `bc4xxx` item, and no other item at 180. Every `bc5688` row in the placement table is `none`.
- **`--from`:** in a scratch copy it writes the three CSVs byte for byte. Without the exception it refuses and names `bc4269`.
- **Tables:** 67 imported rolls (12 at 0, 55 at 90); fly's table has exactly the seven other rolls at 270 that the comment names, none in a window; `bc4218`, `bc4234` and `bc4261` are its only `bc4xxx` rolls.
- **fly's rule as described:** the sign test at 0.05, two agreeing lines on bearings 90 degrees or more apart, and six lines a roll all match its source. Median overlap is 59 to 72 percent on the lines scored of the eight rolls measured here from the neighbour cache.
- **Pictures looked at:** `bc4269` at 270 on four frames, `bcc72` at 270 on three, `bc5688` frame 136 at 0. The highway in frame 127 lines up at 0 and at 180, as the text says.
- **`bcd13305`:** both frames lack both links, 099 and 102 have them, and both formats match fly's camera table.
- **Issues:** #81 lists the default rolls, most doubtful first; fly#121 and fly#122 are what the text says they are.
- **Tests:** `Rscript tests/test_aoi.R` passes; `uv run pytest -q`, 229 passed.
- **Private text:** added lines searched for home paths, addresses, ports, credentials and session links; none found.
- **Not checked:** the excused `bc4269` line against a digital frame. None of its scored frames has one covering half of it or more, so its 180 is wrong by inference from the roll's other two lines, which is what the comment says.
