# Code-check round 2, branch `52-write-a-provenance-receipt-for-every-ite` (d628448 vs 7f9f61f)

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of every H3 under `## Mechanisms` (table rows and evidence blocks skipped). Headings under "Rules that stand alone", Security and Spreadsheets not opened (21 not read).
- code-check-r.md: "Read-back shape must match write-back shape"; "Verify a float-formatting fix in its consumer, not through `as.numeric()`"; "`sort()` and `order()` collate by `LC_COLLATE`, so a canonical form is locale-dependent" (from the index line; measured below instead of read in full). Others not read (~195).
- code-check-shell.md: none opened in full (index lines checked; the diff's only shell-adjacent code is `git rev-parse` and `gh api` via `system2`, which round 1 read). ~120 not read.
- code-check-spatial.md: none opened in full; nothing in the diff changes a spatial code path.

Also run: `pytest tests/ -q` in a detached worktree at d628448 (190 passed). Read-only probes of the real data tree: the manifest's row order under the session locale and under `C` (identical, so collation does not move the bytes on today's paths); the manifest's `footprint_bearing` against each AOI window parquet; and the manifest through `aoi_georef_manifest_read()` plus the body of `aoi_georef_manifest_write()`, written to a tempfile, never to `data/`. The worktree was removed and the tree is clean.

## The round 1 fixes

**Fix 2 (stamp taken at the start).** It closes what it claims. 03 calls `cog_env()` once, before `load_manifest()` and before the first write, and passes that value to `drop_stale_cog_env()` and `stamp_cog_env()`. A `uv.lock` that moves during the run is no longer stamped. The early refusals (stale GeoTIFF, orphan COG) exit before the drop, so they leave an old stamp in place. That is harmless: 05 compares the stamp with the live lock and manifest, so an old stamp cannot pass once either has moved. The `--check-determinism` path drops a stamp from another environment before it writes, and keeps one from the same environment. The two reads of the manifest (one for the hash, one for `load_manifest()`) differ only if a concurrent 02 rewrites the file between them, and then 05 refuses. Nothing stale was found.

**Fix 1 (stamp carries the manifest's sha256).** It closes the 02-then-05 path in the direction it targets: any manifest rewrite after 03 makes 05 refuse. Nothing in 01, 03, 05, `stac_validate.py`, `georef_reuse-check.R`, `cog_rewrite-check.py` or `cog_parallel-check.py` writes the manifest. Only 02 and the one-off migration do. `stac_validate.py` (run by 04) does not read the stamp, so a 02 run between 05 and 04 cannot block the sync. The fix assumes 02 rewrites the manifest byte-identically when nothing changed. That holds for an idle run over the same AOIs in the same order, and fails for any other idle run (finding below). The failure is toward refusal.

## Token coverage, changes since round 1

(a) `recipe_id`: the round 1 row "that the GeoTIFF the COG was written from is the one the manifest row now describes" is now covered at 05 time by the stamp's `manifest_sha256`. 03's `vouched()` binds the GeoTIFF to the manifest, and 05 refuses a different manifest. Window-derived fields are still outside the stamp. They reach the receipt only as `config.settings`, and 05's own `check_item()` compares those with the COG's actual tags on every item, so a window rebuilt by 01 after 03 is refused there. No input to the COG's bytes was found uncovered.

(b) the stamp: "the environment at the time the COGs were written" is now **yes**. "Every COG on disk is 03's output for the manifest 05 reads" is now **yes** for the manifest, with the windows covered by the tags check as above. The stamp now also covers more than the receipt reads: it hashes every byte of the manifest, including `footprint_bearing` (not in any receipt) and the rows of AOIs a 02 run did not touch. This over-coverage is the finding below.

(c) the writer columns kept for a reused row: unchanged, and consistent.

## Findings

- **[severity: fragile]** scripts/aoi.R:577-585 (`aoi_georef_manifest_read()` / `aoi_georef_manifest_write()`), as keyed by scripts/airphoto_receipt.py:94-113 (`manifest_sha256()` in the stamp) — 02 reads the manifest anew for each AOI it runs. It parses `footprint_bearing` with `as.numeric()` and writes it back with `readr::write_csv()`. That round trip does not reproduce the text. Measured on the real manifest: one read and write, with no row touched, changed 2,005 of 20,999 lines (for example `141.29505710937119` became `141.29505710937121`), and every further trip changes 3 more, so it never converges. R's `as.numeric()` is not correctly rounded (on this aarch64 build, Python reads the same string as the original double), and readr writes the double that results. So an idle run of 02 for any AOI subset (`02_georef.R se_a`, or `run_pipeline.sh` with ids, followed by 05 alone) rewrites the bytes of every row outside that subset. That moves `manifest_sha256`, and 05 then refuses ("another manifest_sha256") although no GeoTIFF, input or receipt field changed. The remedy the message names, re-running 03 over every frame, does clear it. The manifest on disk already shows the effect: 993 `neexdzii_kwa` rows, and 4 in each `se_*`, hold a bearing one or two ulps (≤ 2.8e-14) from their window's. That is consistent with rows carried through later 02 runs of other AOIs. It fails closed, so no wrong receipt can come of it. But round 1's premise ("02 rewrites the manifest byte-identically when nothing changes") is false outside a full run in a fixed order. The stamp keys on bytes the receipt never reads, so it refuses work it was not meant to refuse. Two possible remedies: hash only the columns the receipt reads (`source_sha256`, `footprint_digest`, `fly_version`, `fly_sha`, `fly_commit`, `pipeline_sha` and the R toolchain, keyed by `dest`, canonicalised) instead of the file's bytes; or have 02 keep `footprint_bearing` as text for rows it does not rewrite.
  - **Rule:** code-check-r.md "Verify a float-formatting fix in its consumer, not through `as.numeric()`" ; code-check-r.md "Read-back shape must match write-back shape" ; code-check.md "A guard's scope, escape hatches, and remedies"
  - **Inside the round 1 fix?** yes (the round trip predates the branch; the fix made the manifest's bytes load-bearing)

Nothing else was found in the rest of the diff beyond what round 1 reported and what the accepted tradeoffs cover.

index, diff and changed files read from file
