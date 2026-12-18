# Code-check round 3, branch `52-write-a-provenance-receipt-for-every-ite` (e5944d5 vs 7f9f61f)

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of every H3 under `## Mechanisms` (all fourteen; table rows and evidence blocks skipped). Most weight on "One fact derived twice", "Written data outlives the fix", "A proxy is not the property", "Verification that reads its own output" and "A guard's scope, escape hatches, and remedies". Headings under "Rules that stand alone", Security and Spreadsheets not opened (about 21 not read).
- code-check-r.md: "Read-back shape must match write-back shape"; "CSV whitespace: `trim_ws` and `strip.white` do not do what the name suggests"; "`system2(stdout = TRUE)` warns on a non-zero exit instead of raising, so a `tryCatch(error =)` around it never fires". Others not read (about 195).
- code-check-shell.md: "Git plumbing calls whose default answers a different question". Others not read (about 120).
- code-check-spatial.md: none opened; nothing in the diff changes a spatial code path.

Also run:
- `pytest tests -q` in a detached worktree at e5944d5: 202 passed. The worktree was removed afterwards.
- The round 2 fix measured on a copy of the real manifest, in the scratchpad and never under `data/`. The copy went through three read/write trips using the exact body of `aoi_georef_manifest_read()` and `aoi_georef_manifest_write()`. The file's sha256 moved on the first trip (`99ba251a…` → `3176db72…`). `manifest_digest()` stayed `ff1c0c3a…` on the original, after one trip and after three.

## Mechanism

All three earlier defects have one cause. The stamp stands in for one property: "the manifest values this receipt reads are the ones 03 wrote this COG for, under this software". Each time, the stamp was computed from a different artifact than the code it guards reads, or at a different time, and the design assumed the two agree:

- R1.1: the stamp read the environment, while the receipt read the manifest. These are different artifacts.
- R1.2: the stamp read `uv.lock` at the end of 03, while the COGs were written from the start onwards. This is a different time.
- R2.1: the stamp read the manifest's bytes, while the receipt reads parsed values of some of its columns. This is a different representation. Bytes no receipt reads can move.

So in every guard below, I checked the guard's producer against the guarded code's producer: which artifact each side reads, which read of it, and when.

## Enumeration

| guard | computed from | what the guarded code reads, and when | verdict |
|---|---|---|---|
| stamp `lockfile_sha256` (03 → 05) | `uv.lock` bytes, read once at 03's start (`env = cog_env()`, 03:444) | 05 copies it into `context.lockfile_sha256`. `require_cog_env()` compares it with `uv.lock` at 05 time | covered (installed set vs lock is accepted) |
| stamp `python`, `rasterio`, `rasterio_gdal` | 03's master process at start. Its spawn workers run the same interpreter | 05 copies the stamp's values into `context.toolchain`. 05's own process is compared with them | covered |
| stamp `manifest_digest`, 03 side | `load_manifest()` read #1 inside `cog_env()` (03:444) | 03 vouches GeoTIFFs and tags COGs from read #2 (03:445). If the two reads differ, 05 sees a third state, and passes only if that state equals read #1, which needs A→B→A. A single 02 run gives A→unvouched→B. If read #2 lands on the unvouched state, rows are missing, `vouched()` returns "no manifest row", and 03 exits before the drop and the stamp | covered (fails closed) |
| stamp `manifest_digest`, 05 side | `load_manifest()` inside `require_cog_env()` (05:207) | receipts are built from `manifest` loaded in `main()` before `build_items()` (05:429), which is a separate, earlier read. A wrong pass needs read #1 ≠ stamp and read #2 = stamp, again A→B→A. If read #1 is the unvouched state, the rows are missing and that COG goes to `no_writer`, which refuses | covered (fails closed) |
| `manifest_digest()` column set (`MANIFEST_READ`) | `source_sha256`, `footprint_digest`, `fly_version`, `fly_sha`, `fly_commit`, `pipeline_sha`, the five R toolchain columns, keyed by `dest` | `build_receipt()` reads exactly these (measured by `_Reads` in `test_the_digest_covers_every_manifest_column_a_receipt_reads`). `with_provenance()` reads `PROVENANCE` ⊂ MANIFEST_READ. 05 reads `row["pipeline_sha"]`. `cog_tags()` reads the manifest only through `build`'s PROVENANCE copy. `check_item()`/`receipt_problems()` read row presence and `source_sha256`. No receipt path reads `airp_id`, `rotation`, `footprint_bearing`, `source` or `source_md5` | covered |
| what the file hash caught that the digest drops | `rotation`, `footprint_bearing`, `source`, `source_md5`, `airp_id`, column order | none is read into a receipt. A change in what they describe moves a digest column too: a rotation change comes from a commit or a fly bump, which moves `pipeline_sha` or `fly_sha`. A bearing change moves `footprint_digest`. A source change moves `source_sha256`. Window-side changes are refused by the settings-vs-COG-tags check | covered |
| digest under an idle 02 run | rows 02 did not touch are copied as strings. Reused rows keep the writer columns (`aoi_georef_manifest_merge`). `source_sha256` and `footprint_digest` are equal by the reuse key (md5, digest) | measured stable across R round trips (above). The one change an idle 02 makes is to fill a reused row's blank `source_sha256`. 05 would refuse that row's receipt anyway, so the extra refusal is legitimate | covered |
| digest representation | Python `csv` strings, `.get(c) or ""`, sorted canonical JSON | the receipt reads the same `load_manifest()` strings. A missing column and a blank cell read the same on both sides, and `build_receipt()` treats them the same way | covered |
| `drop_stale_cog_env()` (03 start) | stamp vs the `env` taken at start, the same value later stamped | a run under the same env keeps the old stamp while it writes. A crash then leaves COGs that may differ from the stamped run only through windows (caught per item by the settings-vs-tags check) or 03 code (pipeline commit, bound by the reuse byte-for-byte rule and `run_constants()`). `--check-determinism` writes one COG under `env` after the drop | covered |
| stamp written at 03's end | the same `env` dict | the stamp is written only after every refusal (stale, orphan, refused reuse, unmatched). The stale and orphan checks make every COG on disk one of this run's jobs | covered |
| `STAMP_ONLY` vs stamp keys | `("lockfile_sha256", "manifest_digest")` | `cog_env()` keys. Renamed together in e5944d5, so the digest is not copied into `context.toolchain`. A pre-e5944d5 stamp (`manifest_sha256`) differs as a dict and is refused or dropped | covered |
| receipt `recipe.code.stac_airphoto_bc` | the manifest row's `pipeline_sha` → `git rev-parse --verify --quiet <sha>^{commit}` in this clone | the commit that wrote the GeoTIFF. A reused frame's COG must rewrite byte for byte under 03, so the bytes are that commit's | covered |
| receipt `recipe.config.settings` | 05's `frame_tags(build)` over the window plus the manifest provenance | `receipt_problems()` compares them with the COG's actual tags, less `CODE_TAGS` and `AREA_OR_POINT`, on every item at 05 and again at 04. This check is independent of the window | covered |
| receipt `result.parts` / `context.time` | the item's `file:checksum` (COG at 05) and the COG's mtime (at `build_receipt()`) | `check_item()` re-hashes the COG at 05 and at 04 | covered |
| `stac_validate.py` (04), not stamp-bound | manifest at 04 time: row presence and `source_sha256` | receipts already built at 05 under a stamp-matched manifest, for COGs whose checksum is re-verified. A 02 run between 05 and 04 can only make the `source_sha256` check refuse | covered (fails closed) |
| `write_receipts()` `processing:software` equality | the receipt's mapped fields vs `build_properties(build)` | both come from the same row's `fly_version` and `fly_sha` | covered |
| `item_verdict(doc, doc, …)` | published = served = the same item | the item is held to its receipt in both directions. Passing it twice only removes the served-vs-published leg, which does not apply before a publish | covered |
| R: `aoi_georef_cluster()` toolchain check | `aoi_georef_toolchain()` on each worker vs the master's, at cluster start | `aoi_georef_writer()` records the master's toolchain into the rows. Footprints and warps run on those workers, or in-process when `workers = 1` | covered |
| R: `aoi_georef_writer()` | installed fly `RemoteSha`, refused unless it is 40 hex | `fly_commit` per row | covered |
| R: `aoi_fly_commit_resolve()` (migrate) | the installed sha, or `gh api`, refused unless it is 40 hex and starts with the short sha. On success `system2` merges stderr into the output, so an extra line refuses rather than passes | `fly_commit` for pre-#52 rows | covered (fails closed) |
| R/Python column lists | `AOI_GEOREF_WRITER_COLS` (R), `R_TOOLCHAIN` + `fly_commit` (Python), `aoi_georef_toolchain()` names | the same six names on both sides. A column R added later would not be read by Python either | covered |

## Clean

Every guard, stamp, digest and check the branch adds or changes reads the same artifact, representation and time as the code it guards, or fails closed where it does not. The round 2 fix covers every manifest value any receipt-writing or receipt-checking path reads. Nothing the file hash caught is read into a receipt. On the real manifest's data, the digest is stable across R round trips that move the file's bytes.

index, diff and changed files read from file
