# Review round 2: branch against origin/main (#94)

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of all 14 H3 under Mechanisms, plus "Do not edit files a long test run is reading", "Test the cold/create path of idempotent code, not just the warm no-op", "Percent-encode a URL at construction, not at consumption", "A preview flag is only safe if it previews", "Documentation Staleness", "An ordered dispatch makes severity ordering load-bearing, and nothing enforces it", "An assertion that matches an interpolated value cannot see the claim around it" (its evidence was cut), and "Secrets in Committed Files". The other 16 H3 were not read.
- code-check-r.md: 15 sections, the longest cut at 3,800 characters. "Read-back shape must match write-back shape"; "A `data-raw/` script must load the source tree ..."; "Base name shadowing in formal args"; "Cross-function consistency for label/string normalization"; "`$` on a list partial-matches ..."; "`modifyList()` can ignore an unnamed or empty list"; "`nzchar(NA)` is TRUE ..."; "`strsplit()` drops a trailing empty field ..."; "CSV whitespace ..."; "`sort()` and `order()` collate by `LC_COLLATE` ..."; "`match()` treats NA as a matchable VALUE ..."; "`expect_false(identical(x, y))` cannot fail ..."; "Rscript reads a script as it runs ..."; "`read.delim()` quotes by default ..."; "`ifelse()` with an all-NA test ...". The rest were not read.
- code-check-shell.md: 5 sections. "Reading a file line-by-line ..."; "Quoting" (cut at 3,800 characters); "A heredoc whose body contains its own delimiter ends early ..."; "Paths"; "`aws s3 cp` cannot tell a missing key from a missing bucket". The rest were not read.
- code-check-spatial.md: "pystac `Collection.add_item()` rewrites the item's self href ...". The rest were not read.

index, diff and changed files read from file. Of `changed`, the parts around the diff were read, from the checkout.

## Findings

- **[severity: fragile]** tests/test_stac_register.py:77 (`test_a_list_with_no_film_roll_column_is_refused`) — the test no longer reaches the check it names, and cannot fail when that check is removed. Its rows have 2 fields, so the 4-field check that round 1 added refuses them first ("2 line(s) are not 4 fields, e.g. roll,reason"). `match="film_roll"` still passes, because the message holds the list's path and pytest names the folder after the test (`test_a_list_with_no_film_roll_0`). Run on a copy with the two column-check lines deleted from `load_withdrawn_rolls()`: 29 of 29 tests still pass, and a 4-field list headed `roll,reason,issue,date` then raises `ValueError`. The R twin was moved to a 4-field header in the same fix, and does reach its check. Four fields in the head and the row, and a match on `has no film_roll column`, would test it.
  - **Rule:** code-check.md "An assertion that matches an interpolated value cannot see the claim around it"

- **[severity: fragile]** scripts/05_stac_register.py:427 (`load_withdrawn_rolls()` docstring, reworded in round 1) and scripts/aoi.R:387-388 (`aoi_withdrawn_rolls()`) — "so neither reads a list the other refuses" is false. The line pattern is the same, but the checks after it are not: R's `trimws()` strips space, tab, CR and LF, and Python's `strip()` strips every Unicode space. Reproduced with both functions:

  | list | R (01) | Python (05) |
  |---|---|---|
  | roll `bc82049` followed by a no-break space, as a paste from a web page leaves it | read, 8 characters, and `aoi_withdrawn("bc82049", ...)` is FALSE | refused, "with spaces around them" |
  | header ` film_roll,reason,issue,date` (leading space) | read as `bc82049` | refused, "has no film_roll column" |

  The first is the case the R docstring says is refused: 01 selects the roll's published frames, 02 and 03 build them, and only 05 stops, hours later. Nothing wrong is published. In 3,000 generated lists, the other differences were of these kinds or a byte order mark inside a value; the pattern itself never disagreed.
  - **Rule:** code-check-r.md "Cross-function consistency for label/string normalization"

- **[severity: fragile]** scripts/aoi.R:1925, scripts/05_stac_register.py:499-501, scripts/README.md:33 — three more copies of the sentence round 1 corrected elsewhere. `aoi_dem_corner()`: "every published frame in the window is rebuilt". The `--require-all-published` help: "fail unless every published item was rebuilt locally". The quick start: "fail if any published item was not rebuilt locally". A withdrawn roll's published frames are not rebuilt, and 05 passes with the flag (the branch's own `test_exactly_the_listed_frames_leave[args1]`).
  - **Rule:** code-check.md "Documentation Staleness"

## Checked, no finding

- Items lost or kept, on the real windows and published-id snapshot (read only): 21,080 published, 177 on the listed rolls by the windows and the same 177 by the snapshot's own `film_roll`; none published outside every window; the merge gives 20,903 links and 177 withdrawn. The merge, the loss check, the count check, the still-linked check and the stale list except those ids and no others.
- A listed roll's published frame can stay linked only when no window has it as an `in_window` row. A default run then keeps it and exits 0; `--require-all-published` refuses it. The README says so for a frame no window holds. None exists today.
- Round 1's fixes: an unquoted comma, a stray quote, an unquoted `#`, a short row and text after a closing quote are refused by both readers. The README steps name the flag.
- tests/test_stac_register.py: 29 pass on a copy. tests/test_aoi.R: only the withdrawn-roll section was run, on a copy, all pass; with `withdrawn` moved below `no_bearing` in 01, one fails as it should. The rest of that file was not run.
- Withdrawing and putting back a roll against 02, 03, 05, stac_validate.py and 04, by reading. A later 05 leaves `withdrawn_ids.txt` alone when it withdraws nothing, and `stacs remove` in the sibling checkout refuses a list with an id still linked and skips ids the API no longer serves.
- Private text in the diff's added lines: home paths, IP addresses, tailnet names, credentials, ssh logins and names of private repositories. None found.
