# Review round 1: commit 5b4519b (#94)

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of all 14 H3 under Mechanisms, plus "Documentation Staleness", "An ordered dispatch makes severity ordering load-bearing, and nothing enforces it" and "An assertion that matches an interpolated value cannot see the claim around it". The other headings were not read in full.
- code-check-r.md: 10 sections. "Read-back shape must match write-back shape"; "CSV whitespace: `trim_ws` and `strip.white` ..."; "`nzchar(NA)` is TRUE ..."; "`read.delim()` quotes by default ..."; "Cross-function consistency for label/string normalization"; "Inside a dplyr verb, a column named like a local variable wins"; "`match()` treats NA as a matchable VALUE ..."; "`modifyList()` can ignore an unnamed or empty list"; "Base name shadowing in formal args"; "Rscript reads a script as it runs ...". The rest were not read in full.
- code-check-shell.md: "Quoting" (most of it; the output was cut). "A heredoc whose body contains its own delimiter ends early ..." was cut and not read. The rest were not read in full.
- code-check-spatial.md: "pystac `Collection.add_item()` rewrites the item's self href ...". The rest were not read in full.

index, diff and changed files read from file. Of `changed`, the parts around the diff were read, from the checkout.

## Findings

- **[severity: bug]** scripts/aoi.R:368 (`aoi_withdrawn_rolls()`) — a hand-edit slip in the reason makes R read the wrong rolls, or none, with no refusal, while 05 reads the right ones. The header has 4 columns, so an unquoted comma in the first rows makes `read.csv()` take the first field as row names, and `film_roll` becomes the reason text. A stray `"` in a reason swallows rows. Reproduced with both functions:

  | list | R (01) | Python (05) |
  |---|---|---|
  | `bcA,other ground, whole roll,91,d` and `bcB,far off, half roll,91,d` | `other ground`, `far off` | `bcA`, `bcB` |
  | 3 quoted rows, the third reason `"a 5" strip shows other ground"` | none (a warning only) | `bcA`, `bcB`, `bcC` |
  | 4 rows, a stray `"` in the second | `bcD` | `bcA` to `bcD` |

  01 then selects the published frames of the listed rolls, and 02 and 03 build them. Only 05 stops (`withdrawn_frames()`), after hours, and its remedy, "Re-run 01_fetch.R for every AOI", gives the same result each time. Nothing wrong is published. The docstrings are false here: aoi.R "it reads the same file, by the same rules" and "Refused when absent or malformed: read as "none", a withdrawn roll would be built", and 05's "The same file and refusals as `aoi_withdrawn_rolls()`". The committed list reads the same three rolls on both sides.
  The other direction is narrower: 05 drops every line starting with `#` before parsing, so a quoted reason with a line break followed by `#` loses the next roll in Python (`bcA`) and not in R (`bcA`, `bcB`).
  `fill = FALSE` alone does not fix it: the all-rows comma case and the stray quote still read wrong, and an unquoted `#91` in a reason is then refused. Both readers need to refuse a row whose field count is not the header's, and R a result with fewer rows than the file has.
  - **Rule:** code-check-r.md "`read.delim()` quotes by default, so a `"` in a field silently swallows rows"

- **[severity: fragile]** scripts/README.md:227 — "Every other published item missing from a run is still refused" is true only under `--require-all-published`, which the steps below it do not name ("Then 02, 03 and 05") and `run_pipeline.sh` does not pass. By default 05 keeps the item's old link, prints a count and exits 0; the branch's own `test_a_published_item_not_built_here_keeps_its_link` pins that. The same default lets a listed roll's frame stay: with published frames 1 and 2 on a listed roll and 2 in no window, 05 withdrew 1, kept the link to 2 and exited 0 (run on a copy; the branch tests this case only with the flag). No such frame exists today: all 177 are in `morr_ff04`'s window. The steps should name the flag, or the sentence should say what the default does.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** scripts/01_fetch.R:33, scripts/01_fetch.R:217, scripts/README.md:63 — three sentences still say every published frame is selected, which this change makes false: "Selection keeps every published frame", two lines below the new `withdrawn_rolls`; "every frame already published is rebuilt ... so no published item keeps the old geometry"; and step 1's "plus every frame already published".
  - **Rule:** code-check.md "Documentation Staleness"

## Checked, no finding

- The 177 ids: `airp_id` is int32 in every window, so 05's string ids match the link ids. All 177 published frames of the three rolls are in `morr_ff04`'s window, none only as a roll neighbour, all selected by footprint.
- 05's loss check, count check, still-linked check and stale list except the listed ids and nothing else. The branch's 22 tests in test_stac_register.py pass on a copy. tests/test_aoi.R was not run.
- The withdraw steps against 02, 03, 05, stac_validate.py, 04 and window_agree-check.py, by reading: the manifest rows left behind trip none of them, and 04's backup check is by id. Putting a roll back: 02 re-warps with this run's provenance, so 03 writes the COG rather than refusing it.
- 04 uploads only `*.tif` and `*.json`, so `withdrawn_ids.txt` stays local. Its one-id-a-line form is what `stacs remove` in the sibling checkout reads.
- Private text in the diff: hosts, paths, credentials, private repository links. None found.
