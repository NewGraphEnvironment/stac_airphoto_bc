## Checklist read

- `code-check-python.md`: in full.
- `code-check-r.md`: read "Read-back shape must match write-back shape"; "A `data-raw/` script must load the source tree, not the installed package"; "Regenerated binaries churn git even when nothing changed"; "`$` on a list partial-matches…"; "`nzchar(NA)` is TRUE…"; "`paste()` with a zero-length argument returns length ONE, not zero"; "`identical()` on two reader results tests the reader, not the file"; "`sort()` and `order()` collate by `LC_COLLATE`…"; "`match()` treats NA as a matchable VALUE…"; "`expect_false(identical(x, y))` cannot fail…"; "`unlist()` prefixes a `split()` group's name…"; "`[[` on a named ATOMIC vector with an absent key is an error…"; "`data.frame()` recycles a scalar against a zero-length column"; "`tempfile()` lives in the session tempdir…"; "`sprintf("%g", x)` writes `Inf` and `NA`…"; "Rscript reads a script as it runs…"; "`bind_rows()` of all-`NULL`…"; "`c(name = x)` keeps `x`'s own name…"; "Numeric routines that err at their edge, and `round()`". The other headings were not read past the index.
- `code-check-shell.md`: no section read past the index (the diff has no shell code).
- `code-check-spatial.md`: read the five bcdata / BC WFS sections ("an empty result raises AttributeError…", "`filter()` translates the calls inside it…", "returns a column whose values are all missing as character…", "The BC WFS caps an un-paged `GetFeature`…", "bcdata's error text does not carry a WFS failure's cause…"); "A raster's drawn footprint is its valid data, not its extent"; "Check an alpha-masked raster by its mask flags, not its colorinterp"; "`atan2(0, 0)` is 0…". The other headings were not read past the index.
- `code-check.md`: the prose of all 14 H3s under Mechanisms, plus "Documentation Staleness", "An assertion that matches an interpolated value cannot see the claim around it" and "A stored value is not wrong just because the raw number looks wrong". The other headings were not read past the index.

index, diff and changed files read from file

## The FALSE_LEGS exception against what the guard reads

| what | the exception token | the guard (`overlap_refusals()`) |
|---|---|---|
| roll | `film_roll` | `cal$film_roll`, for `series_rolls` only; a control or replay roll cannot be excused |
| leg | `first_frame` | the row of `cal$legs` |
| value | `rotation` | `rotation` where `status == "scored"` and `decisive` |
| leg extent and the frames scored | not in the token | `last_frame`, `n_frames` and `bearing` are not read either |
| fly version, thumbnails | not in the token | not read; stamped on line 1 of each CSV |
| the roll's verdict | not touched | `state` still counts the leg, so the roll stays undecided and gets no row |

Driven on the saved return (`20261224T034652Z`):

- With no exception, the run is refused and names `bc4269`. With it, the run is accepted.
- A second decisive leg on `bc4269` at another first frame is still refused.
- The same leg with another `last_frame` is still excused. It is the same line at the same wrong value, so nothing that matters gets through.
- Not covered, and not live in this run: a `thumbnails_unavailable` leg on a roll that still ships passes. No leg in the committed file has that status.

No uncovered input changes what this build publishes.

## Findings

- **[severity: bug]** `scripts/aoi.R:238` — "`bcc72` (1972), measured at 270 the same way, is the one roll known to break the last row" is false. fly's shipped table, which the sentence just above cites for `bc4218` and `bc4234`, holds eight rolls at 270 that `aoi_rotation_default()` puts at 90: `bc7012`, `bc7049` (1967), `bcc16`, `bcc23`, `bcc24` (1969), `bcc72` (1972), `bcc87` (1973) and `bcc00116` (2000). Found by running the function over the table. It matters because this comment is what a reader trusts the 90 default on. 1,533 selected frames sit on 305 mm rolls flown through 1973 at that assumed 90 (`bcc72` left out), the class seven of the eight belong to, and #81 lists those seven. None of the other seven rolls is in any AOI's window today, so no frame's value changes; the sentence does. Fix it before the rebuild, because an edit under `scripts/` moves `pipeline_sha`.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** `scripts/aoi.R:244-245` — "A wrong default is at least visible: 90 degrees off, not subtly wrong" is the old copy of a claim this diff corrects in `research/rotation_placement.md` ("90° or 180° off and visible beside a frame of the same ground … drawn alone, a turned frame looks like any other") and contradicts in `CLAUDE.md`. The case named a few lines above it, `bcc72`, was 180 degrees off and published unnoticed. Same `pipeline_sha` reason to fix it now.
  - **Rule:** code-check.md "Documentation Staleness"

- **[severity: fragile]** `data-raw/rotation_calibrate-overlap.R:144-147` (and the `false_legs` line of the roxygen, "already looked at and found wrong") — the comment says each excused leg was "looked at beside digital frames of the same ground". The excused leg is `bc4269` frames 233-274. The frames drawn are 123, 128, 133 and 137, on legs 62-129 and 130-199; none is on the excused leg. The conclusion holds: those four clearly match at 270, and rotation is one value per roll. But the leg is called wrong by inference from two other lines, and the comment on the one bypass of this guard should say so.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** `data-raw/rotation_calibrate-overlap.R:22-23` — "Nothing is written unless the measurement first reproduces what is already known: three rolls a person has reviewed and one fly has already measured" overstates the gate. The code needs two of the three controls (`reproduced < 2L`), and the third may decide nothing. On the saved return with `bc5688` set to undecided, there were 0 refusals. `research/rotation_placement.md` ("writes only if its controls reproduce") and `scripts/README.md` ("Writes nothing unless its controls reproduce") repeat it. All three controls did reproduce in the run behind the committed tables.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** `research/rotation_placement.md`, "The method and the reviewer were each wrong once" — "Frames were drawn at all four rotations beside a digital frame" covers both bullets, but the saved `bc5688` pictures show only 0 and 180, so "match at 0 only" was tested against 180 alone. 0 is right in the picture, and four decisive legs say 0. Say "at 0 and 180" for that roll.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

## Checked and holding

- **Tables:** `--from` on the saved run, in a scratch copy, writes the three CSVs byte for byte. All 50 scored legs' verdicts recompute from the 498-row pairs file with fly's own verdict function.
- **Research table:** every count, year and result matches the legs file; four 1964 rolls at 270 (two here, two in fly's table); no roll in either table at 180.
- **By-series table:** 11 / 1+2 / 53 match the 67 imported rows.
- **What moves in the windows:** the new code changes only the 1964 `bc4xxx` rows (154 in window in `morr_ff04`, 11 in `se_c`), `bcc72` in `se_a` and `se_b`, and `bc5688` in `neexdzii_kwa` and `morr_ff04`.
- **Placement:** every `bc5688` frame in the placement table is `none`, and `bcc72` is not in it, so no shift measured on a turned picture is applied. In the re-import only line 1 of `placement_frame.csv` changed.
- **Pictures looked at:** `bc4262`, `bc4269` and `bcc72` at 270, and `bc5688` at 0, are right against their references.
- **`bcd13305`:** the two frames are the only `georef_failed` rows in any ledger, and both formats quoted match fly's table.
- **Side-by-side script:** run on a real pair, it draws.
- **Tests:** `Rscript tests/test_aoi.R` passes; `uv run pytest -q`, 229 passed.
- **Private text:** added lines searched for home paths, addresses, ports, host labels, credentials and session links; none found.
- **Not checked:** the "41 of 42 comparisons" figure (no saved output found) and the 1.4 km offset.
