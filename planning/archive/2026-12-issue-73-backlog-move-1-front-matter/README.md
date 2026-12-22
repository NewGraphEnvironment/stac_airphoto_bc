## Outcome

Backlog move 1 (#73) in one PR.
- **Front matter.** The README carries the catalogue hex sticker (`stac` / icon / `airphoto bc`), drawn by the shared template now copied over `data-raw/make_hexsticker.R` (#15). An MIT `LICENSE` matches the sibling catalogues, and a License section says it does not cover the photographs or the catalogue (#50). The sister line names `stac_elevation_bc` with no tile count (#51).
- **CLAUDE.md.** It went from 36,183 to 28,612 bytes above the conventions marker, under the 30,000-byte warning, by moving design records, history and dated counts into a new `research/` (eight topic files and an index) (#67). The `--dryrun` sentence now describes the pinned stacs, which probes the API and the host (#49).

What was learned: condensing text out of CLAUDE.md drops qualifiers that the surrounding structure carried. A check that the old text is still present cannot see that. The Plan review found four rules the move had taken out. `/code-check` took five rounds, ending on an enumeration of every sentence written, to find the rest:
- "take 90" dropped;
- the "floodplain" scope lost;
- a count made false by reordering;
- a backup list grown a "complete" it never had;
- one sentence twice over-claimed, then put back in the base text's own words.

The sticker script's commit moves `pipeline_sha`, so `03_cog.py` refuses the existing windows until 01 and 02 are re-run. This was decided at the backlog gate, and move 2 moves it again.

## Measurement

- **CLAUDE.md above the marker** (the shared drift check's count, `awk 'NR < m' | wc -c`): 36,183 → 29,515 after the five planned moves, which was under the warning with no room. It reached 28,047 after three more files, and 28,612 after the rules the reviews restored. The planned 27,000 target was dropped, because what remains is rules and commands.
- **Below the marker:** byte-identical (`cmp` from the marker in each file).
- **Bucket `backup/`:** 9 collection backups and 6 item-JSON prefixes, read 2026-12-21. The old text listed 6 stamps as if complete.
- **Review:** round 3 enumerated 101 sentences (7 wrong), round 4 49 (3 wrong), round 5 19 (0 wrong).
- **Tests:** `uv run pytest` 202 passed; `Rscript tests/test_aoi.R` all assertions passed. No code they exercise changed.

## Owed

- Report: copy the new `man/figures/logo.png` to the company site's `static/img/hex/stac_airphoto_bc.png`. The site serves the old layout. That is another repo, so it is named in the report and not done here.

Closed by: the pull request for branch 73-backlog-move-1-repo-front-matter-and-cla
