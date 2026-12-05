# Plan review for #62 (+ #65), 2026-12-05

A Plan agent ran in the background while Phases 1-3 were being built. Each finding was probed before it was folded in or declined.

| # | Kind | Finding | Verdict |
|---|------|---------|---------|
| 1 | Blocker | The EOI guard reads `if (FALSE)` | **Disproved.** That was the mutation check, caught mid-run. The committed `aoi.R` has `if (!eoi)` (`git show HEAD:scripts/aoi.R`), and the mutant turns the "cut" and "every broken" tests red |
| 2 | Blocker | The migration cannot reuse `aoi_source_hashes()` because it stops | **Folded.** A non-stopping `aoi_source_inspect()` returns `why` for each path. `aoi_source_hashes()` refuses over it, and the backfill uses the inspect step |
| 3 | Gap | `georef_manifest-migrate.R` returns early once `fly_version` exists, and its read-back goes through the strict reader | **Folded.** The script runs each missing step in turn, writes once, and reads back through the strict reader at the end |
| 4 | Gap | The backfill has no unit test | **Folded.** `aoi_georef_manifest_add_sha256()` goes in `aoi.R`, tested for match, mismatch, missing, broken and idempotent cases |
| 5 | Gap | The broken-source remedy can loop when the server serves the bad bytes again | **Folded.** 01 inspects every thumbnail after `fly_fetch()`, deletes a broken one, and ledgers it `fetch_failed`. 02 never sees it, and 02's refusal stays as a backstop |
| 6 | Gap | 06 can silently move a column's type, for example to double, and the backfill would then publish `12.0` | **Folded.** 06 compares each column's class with the snapshot it replaces and refuses on a change, naming the column |
| 7 | Gap | README.md is generated from README.Rmd | **Folded.** Edit `README.Rmd:84` and re-render README.md and index.html. README.html is the same render: checked whether it is tracked |
| 8 | Gap | CLAUDE.md:386 "12 distinct files" is undated, `scripts/README.md:71,146` need the change, and CLAUDE.md:361 is already dated | **Folded.** All three handled in Phase 5. The "1,775 of 9,976" #65 names is the README's |
| 9 | Gap | No doc tells other clones to migrate | **Folded.** CLAUDE.md Caching and NEWS |
| 10 | Gap | The merge's handling of `source_sha256` for a reused row is untested | **Folded.** A test pins that the `want` row's value wins |
| 11 | Gap | md5 format equality with `md5sum` and `hashlib` is unpinned | **Partly there already.** A test compares with `tools::md5sum`. Adding fixed vectors ("abc") for md5 and sha256, independent of every implementation |
| 12 | Ordering | 02's refusal is per AOI, and the reuse check hits it after footprinting | **Accepted and worded.** With finding 5's 01 check, 02 meets a broken file only as a backstop. The plan's wording is corrected to "before anything of that AOI is deleted" |
| 13 | Ordering | Nothing may run 02 or the reuse check between Phase 3 and the migration | **Accepted.** Only the parallel check ran in between, and it reads no manifest (`georef_parallel-check.R:178`) |
| 15 | Assumption | 05 has no `pipeline_sha` check, so the worktree fallback is moot, and broken anyway (no `data/`) | **Confirmed by grep.** The fallback is dropped |
| 16 | Assumption | POSIXct has no `aoi_match_types()` rule | **Declined.** It fails loudly and the catalogue has no POSIXct column |
| 17 | Assumption | The hash is taken in the master and fly re-reads later | **Declined, noted.** The exposure equals HEAD's md5. Only a concurrent 01 could change the file |
| 18 | Assumption | Padding after EOI would be refused | **Accepted as is.** All 20,999 end exactly at `FF D9`. With finding 5, such a frame is ledgered `fetch_failed` and visible in the report, not a stop |
| 19 | Acceptance | The 06 test copies 06's bind instead of calling it | **Folded.** `aoi_catalogue_bind()` is called by both 06 and the test |
| 20 | Acceptance | The parallel check cannot fail on sha256 | **Accepted.** It proves the parallel path is unaffected. The sha256 proofs are the fixed vectors and the `shasum` spot check |
| 21 | Acceptance | Nothing checks sha256 at publish | **Noted.** Recorded on #52: its receipt writer must refuse a blank or malformed `source_sha256` |
| 22 | Scope | `source_sha256` also names the floodplain GeoPackage's hash in `.source.json` | **Kept.** The owner approved the name at the gate. CLAUDE.md says which file each one lives in |
