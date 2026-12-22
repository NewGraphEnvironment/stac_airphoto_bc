# Plan review for #73

Blockers raised: 0
Owner forks: 0

A background Plan agent reviewed the plan against the issue, its members and the code. Phase 2 was already in the tree when it read it. Each finding was probed before folding or declining.

## Findings and verdicts

1. **Gap: the five planned files could not reach 27,000 bytes.** Confirmed: the tree reached 28,168 with three extra files. **Folded:** the target is < 30,000, the plan records the three files, and the remaining text is rules and commands.
2. **Gap: rules moved out with the design records.** Confirmed for:
   - `load_windows()` refusing a per-AOI value on a shared frame (floodplain provenance);
   - `GDAL_CACHEMAX=128` and loading the parent's fly in 02's workers;
   - 03's workers going through `scripts/cog_worker.py`;
   - `processing:version` staying out of the receipt mapping.
   **Fixed:** each goes back into CLAUDE.md as a clause. The other passages it named (the `--require-all-published` rule, versioning, `require_receipt`, bucket versioning, the `published` selection basis) were already kept.
3. **Gap: moving `pipeline_sha` costs a re-run of 01 and 02 before 03.** Confirmed: `scripts/03_cog.py:349-352` refuses windows stamped with another sha. It was already decided at the backlog pass ("the next build re-runs 01 anyway", #73 body), and move 2 (#74) moves it again. **Folded:** named in the PR body and findings. No code change.
4. **Assumption: `collection_history.md` is a run record.** **Declined:** #67 names "the dated figure tables" for research/. The file holds the backup stamps (five of six exist nowhere else) and the figures that described each published state, not a run's method. It is the index a session uses to find a backup.
   Per-file pointers sit beside the rule each explains, which is the case planning.md allows.
5. **Scope: backlog Touches lines and issue bodies.** **Fixed:**
   - move 2's and move 4's Touches lines name the research files that now hold the text;
   - #69's and #71's bodies point at `research/provenance_receipts.md`.
6. **Assumption: "(stacs v0.6.0)" types a version into prose.** **Fixed:** "the stacs `pyproject.toml` pins".
7. **Pages:** a legacy Jekyll build renders research/*.md, so a `{{` or `{%` would fail it. Probed: none. **Folded** into validation.
8. **Licence scope.** MIT's grant covers the whole repo, including `data-raw/` tables and the company icon. **Partly fixed:** the DSM wording is now the sibling's own ("where the delivery published one"). The licence scope beyond code is a licensing question for the owner, asked in the final report. Not changed here: the owner's gate decision was "MIT, as the sibling catalogues", which carry the same icon.
9. **Acceptance specs.**
   - The line-diff check did need hand reading: every unmatched line was read, as Phase 2's progress entry says.
   - The `cmp` was taken from the marker in each file, as advised.
   - **Folded:** the shared research check is run over research/.
10. **Minor: cred and chef have no `pagetitle`.** True; the title line is what was borrowed. No change.

## Files the plan names

CLAUDE.md
README.Rmd
README.md
index.html
LICENSE
NEWS.md
data-raw/make_hexsticker.R
man/figures/logo.png
man/figures/logo_small.png
scripts/README.md
research/README.md
planning/backlog.md
