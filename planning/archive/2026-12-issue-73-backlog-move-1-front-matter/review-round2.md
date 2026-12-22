## Checklist read

- code-check-python.md: in full.
- code-check-r.md: by heading: "`system2(stdout = TRUE)` warns on a non-zero exit instead of raising", "`nzchar(NA)` is TRUE", "`normalizePath()` renames through a symlink and returns a missing path as it was", "`sub()` takes one replacement, not one per element", "Regenerated binaries churn git even when nothing changed", "`tempfile()` lives in the session tempdir" (6 read; the rest not read).
- code-check-shell.md: by heading: "`pwd` keeps typed case; key on `env pwd -P`" (1 read; the rest not read).
- code-check-spatial.md: no heading names a tool, shape or pattern this diff uses (0 read).
- code-check.md: the prose of all 14 H3s under `## Mechanisms`, table rows skipped; plus "Documentation Staleness" and "A link to a repo-hosted artifact must be *tracked*, not merely present".
- Index, diff and changed files read from file.

## Method

- Split the base CLAUDE.md above the marker (`git show a5c174a:CLAUDE.md`) into sentences and looked for each in the new CLAUDE.md plus `research/*.md`. I read every miss by hand. Each miss is a sentence that was reworded or moved: the Current State history, the fly export list, the series rule, the roll-neighbour count, the `--dryrun` sentence and the merged caching bullet. None is a rule that was lost.
- The `--dryrun` wording in CLAUDE.md and scripts/README.md agrees with stacs v0.6.0's README (lines 140-146) and its code (`register._run`: `_api_probe` and `probe(transport)` run before the `all`/`ids` dryrun return; this `stacs.toml` declares no queryables, so that extra read does not apply). `pyproject.toml` pins `tag = "v0.6.0"`.
- Every `research/*.md` path cited from CLAUDE.md, scripts/README.md, planning/backlog.md and research/ exists. Every section a CLAUDE.md pointer names exists.
- The branch's added text, the per-commit diffs and the commit messages contain no host label, private repo path or commit (index.html excluded from the grep, and its text changes read separately; it contains no `/Users/` path).
- LICENSE, `man/figures/logo*.png`, `data-raw/nge-icon_white.png`, index.html and every research file are tracked.
- The sticker script, at this repo's root with origin `stac_airphoto_bc` and no DESCRIPTION, takes the catalogue branch with type `airphoto`. `git_line()` reads the status attribute. `normalizePath()` is applied to both sides of the root comparison, and both sides come from getcwd. `save_sticker()` and adding annotate layers to `sticker()`'s return value are valid hexSticker use.

## Findings

- **[fragile] CLAUDE.md:193-195**: The rewrite gives the source-record check a wider scope than the code has. "01 records what each centroid cache was queried for in `data/centroids/<id>.source.json`, and refuses a cache whose record is missing or differs" reads as applying to every AOI. In fact `aoi_source_record()` (`scripts/aoi.R:1563-1565`) returns NULL for any AOI that is not a floodplain, and `aoi_source_write()` and `aoi_source_check()` then do nothing. On disk only `morr_ff04` has a `.source.json`. The base text said "records what *the* centroid cache was queried for", inside the floodplain bullet list. Read alone, as CLAUDE.md now invites, the new sentence says the caches of `neexdzii_kwa` and `se_a`/`se_b`/`se_c` would be refused, since they have no record. It also points a session at the four-cache delete for those AOIs. This was written in the move commit (42bf5cc), not in the round-1 fixes. Scope it: "01 records what a floodplain AOI's centroid cache was queried for …".
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies" (its "Compression runs both ways" paragraph: a sentence that gained a quantifier is unsupported until checked)

- **[fragile] research/collection_history.md:15**: "**#23**, published 2026-09-27: the 10,101 frames published before #54 were rebuilt." The chronological rewrite turns this into a count at #23, and it is wrong for that date. `888782` first entered the collection at #53 (NEWS.md:114-115: "So is `888782` … which makes 10,101 items"), so #23 and #36 rebuilt 10,100 frames. Two bullets later, the same file's #47 entry has "0 of 10,100 API items". The base CLAUDE.md had the same figure in a sentence framed as "the 10,101 published before #54". The file's header says "figures unchanged", and the reorder is what makes the figure false. Say 10,100 for #23 and #36, or keep the "before #54" framing out of the #23 line.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies" (the "Compression runs both ways" paragraph: a restatement that gains a tense change is unsupported until checked against its source)
