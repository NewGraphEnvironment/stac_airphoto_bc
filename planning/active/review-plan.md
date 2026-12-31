# Plan review, #95 (2026-12-31)

Blockers raised: 0
Owner forks: 0

One `Plan` reviewer, by reading alone. Each finding and what was done:

1. **The removal SQL would first run for real on production.** Folded: the statement, and then the whole
   command, were run against a scratch pgstac 0.10.0. An absent id removed nothing.
2. **`_send()` and `remote_script()` do not fit a removal as they are.** Folded: a kind of its own, its own
   failure message, and the success line only after the database's count matches.
3. **A placed roll cannot go back by restoring its files.** True: a shift changes the COG's bytes, and 03
   refuses a reused frame whose COG changes. Folded into the scripts README: delete the row and let 02 warp
   the frames again from the thumbnails.
4. **Nothing writes the 177 ids for the removal.** Folded: 05 writes the list, and a run that withdraws
   nothing leaves an earlier list alone.
5. **Two scripts print text that becomes wrong** (`run_pipeline.sh`, `06_catalogue_promote.sh`). Folded into Phase 3,
   since a later edit would move the pipeline commit.
6. **Other readers of the 177**: the rotation screen maps published frames to COGs, so it fails on them between
   the build and the snapshot refresh. Noted in the scripts README; it is not run in this move.
7. **"Wins over already published" is hard to test inline.** Folded: a helper, and a test of its place in 01.
8. **Comparing outcomes needs the old ledgers.** Folded: `data/_pre95/` holds them.
9. **Authority to merge and release stacs.** Declined: the option the owner chose says so in its text.
10. **The stacs release is low risk.** No action.

## Files the plan names

```
scripts/aoi.R
scripts/01_fetch.R
scripts/05_stac_register.py
scripts/run_pipeline.sh
scripts/06_catalogue_promote.sh
scripts/README.md
tests/test_aoi.R
tests/test_stacs_config.py
pyproject.toml
uv.lock
README.Rmd
README.md
CLAUDE.md
NEWS.md
research/collection_history.md
research/rotation_placement.md
```
