## Checklist read

- `code-check-python.md`: in full.
- `code-check-r.md`: read "Read-back shape must match write-back shape"; "A `data-raw/` script must load the source tree, not the installed package"; "`on.exit()` at a script's top level never fires"; "Regenerated binaries churn git even when nothing changed"; "Tests that silently do not run"; "`$` on a list partial-matches…"; "`nzchar(NA)` is TRUE…"; "`paste()` with a zero-length argument returns length ONE, not zero"; "`identical()` on two reader results tests the reader, not the file"; "`sort()` and `order()` collate by `LC_COLLATE`…"; "`match()` treats NA as a matchable VALUE…"; "`expect_false(identical(x, y))` cannot fail…"; "`unlist()` prefixes a `split()` group's name…"; "`[[` on a named ATOMIC vector with an absent key is an error…"; "`data.frame()` recycles a scalar against a zero-length column"; "`tempfile()` lives in the session tempdir…"; "Rscript reads a script as it runs…"; "`bind_rows()` of all-`NULL`…"; "`c(name = x)` keeps `x`'s own name…"; "Numeric routines that err at their edge, and `round()`". The other headings were not read past the index.
- `code-check-spatial.md`: read the five bcdata / BC WFS sections; "A raster's drawn footprint is its valid data, not its extent"; "Check an alpha-masked raster by its mask flags, not its colorinterp"; "`atan2(0, 0)` is 0…"; "A shift measured on one grid is wrong when applied on another". The other headings were not read past the index.
- `code-check-shell.md`: read "A verification command can be shadowed by a shell function or alias" and "On this Mac `stat` and `date` are GNU…" (the diff has no shell code). The other headings were not read past the index.
- `code-check.md`: the prose of all 14 H3s under Mechanisms, in full, plus "Do not edit files a long test run is reading", "A preview flag is only safe if it previews", "Documentation Staleness", "An ordered dispatch…", "A link to a repo-hosted artifact must be *tracked*…", "An assertion that matches an interpolated value cannot see the claim around it", "A pluralisation marker…" and "A stored value is not wrong just because the raw number looks wrong". The other headings were not read past the index.

index, diff and changed files read from file

## The FALSE_LEGS exception against what the guard reads

| what | the exception token | the guard (`overlap_refusals()`) |
|---|---|---|
| roll | `film_roll` | `series_rolls` only; a control, the replay roll as a replay, or `bcc72` cannot be excused |
| leg | `first_frame`, as fly cut the leg in this run | `cal$legs`; a leg cut at another first frame is refused again |
| value | `rotation` | `rotation` where `status == "scored"` and `decisive` |
| leg end, frames scored, margin, bearing | not in the token | not read |
| the roll's verdict | not touched | fly's `state` still counts the leg, so the roll gets no row and takes the default |
| a series roll absent from the return | not in the token | accepted in silence. A fresh run cannot reach it: `overlap_measure()` stops on a roll the catalogue does not return, and fly returns one row a roll. Only a hand-made `--from` file could |

Driven on the saved return: with the exception, no refusal; with none, `bc4269` is refused; with `bc5688` known at 180, it is refused by name; `bcc72` at 90 gets no row. No uncovered input changes what this build publishes.

## Findings

- **[severity: fragile]** `research/rotation_placement.md:100-101` — "the four rotations came within 0.05 of each other on 41 of 42 comparisons" is false. The 41 of 42 is the gap between the best rotation and the runner-up (`margin` in the saved result of that trial). All four rotations lie within 0.05 of each other on 35 of the 42, and one of those 35 is a pair that never scored (all four at the -1 start value). The trial also reached two rolls only, `bc5688` (32 comparisons) and `bc5301` (10), none of them a 1964 roll, which "a roll's frames" does not say. `planning/active/findings.md` has it right ("margins under 0.05"). The conclusion, that the trial did not discriminate, holds. Suggested: "the best rotation led the next by under 0.05 on 41 of 42 comparisons, on `bc5688` and `bc5301`". Round 1 listed this figure as not checked. Markdown only, so `pipeline_sha` does not move.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** `research/rotation_placement.md:78-80` — "Frames were drawn beside a digital frame of the same ground …: the 1964 rolls at all four rotations" covers one roll too many. The table just above lists five 1964 rolls, and four were drawn: `bc4261`, `bc4262`, `bc4269`, `bc4277`. `bc4260` has no picture and no decisive line, so nothing here confirms its 270; a reader would take it as looked at. No `bc4260` frame reaches an area we publish, so no picture is at risk today. Name the four rolls. This sentence is one round 1's fix reworded.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

Neither finding is in code or in a file that moves `pipeline_sha`, and neither puts a rotation in doubt.

## Checked and holding

- **What the new code changes in the windows:** recomputed over all five. Only the 1964 `bc4xxx` rows (154 in window in `morr_ff04`, 11 in `se_c`), `bcc72` in `se_a` and `se_b`, and `bc5688` in `neexdzii_kwa` and `morr_ff04` move, plus padded neighbours of the same rolls.
- **Pictures, looked at again:** `bc4261`, `bc4262`, `bc4269` and `bc4277` match at 270, `bcc72` at 270, `bc5688` frame 136 at 0. All 81 frames to be published lie on lines looked at or on measured rolls: `bc4269` 123-137 is on the two lines drawn, and `bc4262` 117-144 is on the two lines of frames 119 and 142.
- **Round 1's fixes:** the seven rolls named at 270 are exactly fly's rolls that disagree with the 90 default, `bcc72` aside, and none is in a window. The controls sentence matches the code in the script header, the research file and `scripts/README.md`. The `FALSE_LEGS` comment matches the legs file. No other copy of a corrected statement was found in `CLAUDE.md`, `README.Rmd`, `research/`, `scripts/` or `tests/`.
- **By-series table:** 11, 1 + 2 and 53 over the 67 imported rolls, and four 1964 rolls at 270. No roll in either table is at 180.
- **Research table:** decisive and scored line counts match the legs file for all nine rolls.
- **`--from`:** run in a scratch copy, it writes the three CSVs byte for byte.
- **`bc5688`:** the import's stamped commit exists and holds 0 with a person's agreement recorded, so `reviewed` is right. Its 31 published frames are 123 to 153 in both areas, all `none` in the placement table; so is every `bcc72` frame there is a row for.
- **`bcd13305`:** the only two `georef_failed` rows in any ledger; both formats and the 0.909 and 0.624 ratios agree with fly's table and the image size.
- **Side-by-side script:** run on two `bcc72` frames as now published, it draws both over the same ground.
- **Tests:** `Rscript tests/test_aoi.R` passes; `uv run pytest -q`, 229 passed.
- **Private text:** added lines searched for home paths, addresses, ports, host labels, credentials and session links; none found.
- **Not checked:** the 1.4 km offset of `bc5688` frame 136, and #81's text on GitHub (only its local draft was read).
