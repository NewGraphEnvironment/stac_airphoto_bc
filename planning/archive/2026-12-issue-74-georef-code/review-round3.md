## Checklist read

- `code-check-python.md`: in full.
- `code-check-r.md` (136 headings): read 23, not read 113. Read: "Read-back shape must match write-back shape"; "`on.exit()` at a script's top level never fires"; "Cross-function consistency for label/string normalization"; "arrow in R: grouped slice needs the duckdb bridge"; "`nzchar(NA)` is TRUE"; "`paste()` with a zero-length argument"; "`identical()` on two reader results"; "CSV whitespace"; "`sort()` and `order()` collate by `LC_COLLATE`"; "A library call that dispatches on a global option"; "`deparse(body(f))` excludes formal defaults"; "`package_version()` errors on a pre-release version string"; "`tryCatch(warning = )` DISCARDS the value"; "`match()` treats NA as a matchable VALUE"; "`expect_false(identical(x, y))` cannot fail"; "`tolerance` in testthat is RELATIVE"; "`tempfile()` lives in the session tempdir"; "Verify a float-formatting fix in its consumer"; "Rscript reads a script as it runs"; "`bind_rows()` of all-`NULL`"; "`system2(stdout = TRUE)` warns"; "A `function(...)` mock hides arguments"; "`ifelse()` with an all-NA test".
- `code-check-shell.md` (77 headings): read 6, not read 71. Read: "Two bash 3.2 traps under `set -u`"; "Paths"; "Git plumbing calls whose default answers a different question"; "A verification command can be shadowed by a shell function or alias"; "`git check-ignore -v` prints the matching pattern"; "Assert capabilities, not versions".
- `code-check-spatial.md` (101 headings): read 5, not read 96. Read: "Canonicalize geometry before hashing it"; "GDAL reserves 3,276 MB per process"; "sf and terra can link different GDALs"; "`atan2(0, 0)` is 0"; "gdalwarp writes INTO an existing destination".
- `code-check.md` (39 headings): the prose of all 14 under "Mechanisms" (tables skipped), and 8 more: "Do not edit files a long test run is reading"; "Test the cold/create path"; "Do not write to an artifact a human is testing on"; "A preview flag is only safe if it previews"; "Documentation Staleness"; "An ordered dispatch makes severity ordering load-bearing"; "An assertion that matches an interpolated value"; "A pluralisation marker". Not read: 17.

index, diff and changed files read from file

## Mechanism

A sentence or a hand-kept list names a set by its best-known member, while the code gets the set from somewhere else. The two agree on the day they are written. The set is one of: the callers of a function, the checks behind a switch, the frames a report prints, the files a killed run leaves, the fields 03 reads. The code then gains a member, or always had one more, and the sentence stays as it was. All nine earlier findings fit this. So for each sentence below the question was "which set does this name, and what produces that set?"

## Findings

- **[severity: fragile]** scripts/aoi.R:787-788, with scripts/aoi.R:705, scripts/georef_parallel-check.R:20-21 and scripts/georef_reuse-check.R:45-46 — the docs of `check = FALSE` no longer match the switch. The diff put a third refusal behind it (`if (check && any(turned))`, line 849: ledger rotation against window rotation). `aoi_georef_jobs()` still says the switch "skips the bearing and footprint checks", and both scripts that pass it list the same two. So a reader of either script is not told that a rotation mismatch goes unreported there. The same sentence says the switch is "for scripts/georef_parallel-check.R alone", and line 705 says the same of `require_fly = FALSE`. `georef_reuse-check.R` passes both (lines 163 and 259). "Alone" was already wrong before this branch; the missing third check is new. Fix: name the three checks, and both callers.
  - **Rule:** code-check.md "Documentation Staleness" ; code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** scripts/aoi.R:913-914 — "so a run cut short leaves no unfinished file" is false. A process ended by a signal leaves its hidden `.<name>.partial.<random>.tif` in the georef tree. The same diff adds `aoi_georef_partials_sweep()` to delete those files, and says so at aoi.R:1060-1064, CLAUDE.md:154, research/parallel_build.md:35-38 and NEWS.md:10. What is true is that no unfinished file is left at a GeoTIFF's final name, as aoi.R:45 and :98 say. It matters because someone who believes this sentence would remove the sweep, and 03 then fails after writing every COG. The other copy of the old fact is aoi.R:1279, "vouch for it, cut short or not": under the 0.24.3 floor a file at its final name is always whole, so what that refusal now prevents is a row naming the wrong run. Fix: add "at its final name" at 914, and drop "cut short or not" at 1279.
  - **Rule:** code-check.md "Documentation Staleness"

- **[severity: fragile]** research/build_checks.md:42-43 — the window check "reports every GeoTIFF whose window now records another footprint". It prints a count and at most five `airp_id`s (`moved[:5]`, window_agree-check.py:167), and no file holds the rest. This is round 2's "every one is listed" in another file. The other three copies are right: the docstring (line 22), CLAUDE.md:140 and scripts/README.md:71 all say "how many". ALREADY CHANGED: this paragraph has been reworded twice, neither time for this. Fix: "reports how many GeoTIFFs were written on another footprint than their window now records".
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** scripts/aoi.R:1290 — `aoi_georef_orphans_refuse()` ends "Then run 02 again." The diff gives it a second caller, `test_pipeline.R:84`, where the operator was not running 02 and has to re-run the harness. This is round 1's finding (a message false for the second caller) in the one shared refusal that kept it. "By an earlier 02 run" in the same message stays true, because only 02 writes the PID file. Fix: "Then run this again."
  - **Rule:** code-check.md "A fix lands in one of two callers that share a harness"

- **[severity: fragile]** scripts/window_agree-check.py:18-20 — the docstring says `--snapshot` refuses a frame "that is in only one" of the windows and the copy. A frame of an AOI the copy does not hold is in only one, and it passes without being counted. `snapshot_differences()` says so at lines 96-97, and `test_a_snapshot_the_windows_match_passes_and_may_be_of_another_commit` pins it. The behaviour is right; the sentence is wrong when an AOI has been added since the copy was taken. ALREADY CHANGED: this entry has been reworded twice. Fix: "or, for an AOI the copy holds, that is in only one".
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

None of these changes what is written to a raster, a manifest, a ledger or an item. All five are text.

## A. Sentences

The diff adds 279 prose lines outside `planning/` (comments, docstrings, messages, Markdown, test labels), counted from `git diff -U0`. They are grouped below by claim, with the unchanged copies of each fact (marked "copy"). T = true, F = false, T* = true but loosely worded, so not a finding. "Measured" means measured in this round, on the live files read-only or on copies of them.

| where | claim | rests on | verdict |
|---|---|---|---|
| CLAUDE.md:37-42; NEWS:9; README:233; run_pipeline.sh:12-14; aoi.R:43-47, 97-99 | fly 0.24.3 floor; the finished warp is renamed into place; nothing unfinished at the final name | `AOI_FLY_FLOOR`; fly v0.24.3 `fly_georef.R`; installed fly is 0.24.3 | T |
| CLAUDE.md:89-91; airphoto_receipt.py:70-73 | the digest covers what receipts read; other columns can change without it; an idle 02 leaves the bytes alone | `MANIFEST_READ`; measured | T |
| CLAUDE.md:121-123; build_checks:34; test_aoi.R:559-563 | a test pins the `fly_georef()` call, its message names the remedy, nothing enforces it | test_aoi.R:561-567; mutated, goes red | T |
| CLAUDE.md:136-140; aoi.R:681-686; README:27, 64; run_pipeline.sh:16-18; NEWS:14-16 | 02 and the harness check the windows first; other code or two flies refused; markdown does not count | call order in both scripts; `run_constants()`; `pipeline_sha.sh`; measured refusal | T |
| CLAUDE.md:140-141; README:71; window_agree-check.py:22-23, 165-167 | how many GeoTIFFs are on another footprint; 02 regenerates those its ledgers select | `moved_from_manifest()`; the selected set and the manifest hold the same 20,999 frames (measured) | T |
| build_checks:42-43 | "reports every GeoTIFF" | prints a count and at most 5 ids | **F** |
| CLAUDE.md:141-144; README:71; build_checks:44-46 | `--snapshot` compares footprint, bearing and COG tags less fly and commit | `differs()`, `frame_tags()`, `RUN_CONSTANT` | T |
| CLAUDE.md:151-154; parallel_build:35-38; NEWS:10; aoi.R:1058-1064 | a killed run leaves hidden partials; 03 matches them; 02 sweeps them | fly source; `glob("**/*.tif")` matches a hidden file (probed); 03's orphan refusal comes after the writes | T |
| aoi.R:913-914 | "a run cut short leaves no unfinished file" | contradicted by the row above | **F** |
| aoi.R:1275-1280 (copy) | "vouch for it, cut short or not" | stale under the floor | **F** |
| aoi.R:914-920; parallel_build:3-6, 23-34 | a run can leave whole files with no row; rows are dropped before the first warp | `aoi_georef_write()` order; mutated, goes red | T |
| CLAUDE.md:369; README:158; NEWS:17-18; aoi.R:664-671; 01_fetch.R:102-104; rotation_placement:29-39 | ±2 padding; fly reads i-2 to i+1; no bearing moved; 874 to 1,700 neighbours; 35,220 rows | fly v0.24.3 `fly_bearing.R`; measured on all five windows | T |
| NEWS:11-13; aoi.R:562-568; test_aoi.R:1224-1225 | about 2,000 bearings moved; 2,005 of 20,999; arrow's parse is exact | measured: 2,005 through `as.numeric()`; round trip byte-identical | T |
| aoi.R:2052-2058 | ledger doubles parsed exactly; `aoi_id` read as text | measured: five ledgers byte-identical | T |
| NEWS:19-21 | the harness uses 02's functions and records rows; rotation mismatch refused; the call is pinned | test_pipeline.R:84-91; aoi.R:849 | T |
| aoi.R:1003-1012 | a reused row keeps fly, commit, toolchain and bearing; other fields are this run's | `aoi_georef_manifest_merge()`; mutated, goes red | T |
| aoi.R:1035-1041 | "the whole of what 02 does to the tree" | true per AOI; the sweep is once per run, outside it | T* |
| aoi.R:783-784, 616 and 02_georef.R:55-57 (copies) | bearing and footprint are checked before any warp | true; rotation is now checked too | T* |
| aoi.R:787-788, 705; georef_parallel-check.R:20; georef_reuse-check.R:45 (copies) | what the two switches skip, and for which script "alone" | three checks; two callers | **F** |
| aoi.R:844-845, 850-853; build_checks:36 | the manifest holds the ledger's rotation; fly and 03 read the window's; 01 writes both | `aoi_georef_jobs()`, `load_windows()`, 01_fetch.R:222-234 | T |
| aoi.R:524-525 | "deleted and counted as failed", for both callers | lines 527, 533 | T |
| aoi.R:693-694 | "Nothing was deleted or warped", for both callers | both call it before any delete | T |
| aoi.R:1069-1074 | the sweep's two messages | the function | T |
| aoi.R:1286-1290 (copy, second caller added) | "Then run 02 again" | wrong for test_pipeline.R | **F** |
| build_checks:29-37 | the four gaps in the reuse key; PROJ recorded nowhere | `AOI_GEOREF_WRITER_COLS`; 05's `require_cog_env()` | T |
| build_checks:41-42 | 3,752 shared, all agree; 18,399 of 20,999 in one window | measured | T |
| build_checks:46-47 | neither sees a replaced JPG; 02 does, by md5 | the windows hold no hash; the reuse key | T |
| window_agree-check.py:1-17, 26-28 | who runs it; provenance; shared; padding not compared; 6 places | `main()`, `read_windows()`, `bearing()`; four mutations go red | T |
| window_agree-check.py:18-20 | "or that is in only one" | not for an AOI the copy lacks | **F** |
| window_agree-check.py:46-47, 67, 79, 94-97, 114, 140, 146-147 | function docstrings and comments | each function | T |
| window_agree-check.py:151-154 | the remedy for a shared disagreement | 01's cache reuse; also works for the floodplain AOI, whose record still matches | T |
| README:23, 71, 77 | subset runs; the row for the check; the row for its test | as above | T |
| README:78; test_pipeline.R:35-37, 58-59, 81-83 | samples 3 a year, 100 at most; only ledger-selected frames; writes no ledger | lines 38-49; no ledger write in the script | T |
| georef_reuse-check.R:33-38, 150-152 | pairs withdrawn at the start; one recorded per fly judged unchanged; an unsampled fly stays withdrawn | `aoi_georef_reuse_checked_withdraw()` and `_add()` | T |
| research/README.md:12; build_checks:3-6 | what the file covers | its four sections | T |
| tests: test_aoi.R:48, 113-114, 528, 1060-1062, 1112; test_receipt.py:281-282; test_window_agree.py:1-4, 95, 145 | what each test is for | the tests; the ±1 fixture does turn frame 4 the other way | T |
| test_aoi.R:492-497 (copy) | the check comes "after the ledger's read_csv()" | that read is now inside `aoi_ledger_read()` | T* |

37 rows: 6 false, 3 loose, 28 true, 0 unverifiable. The six false rows are the five findings, since aoi.R:914 and :1279 are one.

## B. Guards

"Goes red" means the guard was removed or broken in a clone, and a named test failed.

| guard | reads | what it protects reads | not covered | callers, and its message for each |
|---|---|---|---|---|
| `aoi_require_fly()` floor | installed fly version | the fly that warps | nothing found | 00, 01, 02, test_pipeline and the two georef checks: true. Goes red |
| `aoi_dbl()` in the manifest and ledger readers | the text of each double | 02's rewrite of both files | text that is no number aborts, by design | goes red in both |
| manifest write order | `dest`, radix | byte identity | nothing; matches the live file | goes red |
| `aoi_georef_manifest_merge()` keeps the bearing | the old row | byte identity | a blank `source_sha256` is filled, on purpose; none is blank today | goes red |
| `aoi_georef_jobs()` rotation refusal | ledger and window rotation | manifest (ledger), fly and 03 (window) | skipped under `check = FALSE` (finding 1) | 02, test_pipeline: remedy true. Goes red |
| `aoi_georef_write()` saves the dropped rows first | `want` | 03's `vouched()` | nothing found | 02, test_pipeline. Goes red |
| `aoi_georef_partials_sweep()` | names under the georef tree | 03's `**/*.tif` | it relies on the PID file, which only a parallel 02 writes, so it would delete the partial of a live serial 02 or harness run. Two such runs already overwrite each other's manifest, so this adds no new way to fail | 02, test_pipeline: true. Goes red both ways (pattern too loose, hidden files skipped) |
| `aoi_georef_orphans_refuse()` | `workers.pid` | live workers | a serial run records no PID | 02: true. test_pipeline: "run 02 again" is false (finding 4) |
| `aoi_windows_agree()` | exit status | whatever follows it | a check that cannot start is refused too | 02, test_pipeline: true. Goes red, and so does removing either call |
| check: provenance | every in-window row, 03's `run_constants()` | 02's own SHA refusal, 03 | an AOI registered but with no window yet is not noticed; 02 on that AOI stops by itself | goes red |
| check: shared frames | footprint and bearing, then 03's `load_windows()` | 02's reuse key, 03's refusal | nothing 03 compares is missed | goes red three ways |
| check: `--snapshot` | footprint, bearing, `frame_tags()` | the COG's bytes | an AOI the copy lacks (finding 5); a replaced JPG, as documented | goes red without the tags |
| check: manifest report | manifest and window footprints | 02's regeneration | a moved bearing alone is not counted, and the text says footprint only | a report, as accepted |
| test_pipeline.R's ledger filter | `rejected_reason` | 03's `selected_ids()` | no test notices its removal: the call-order test sees only the ledger read. The filter itself is right | not applicable |
| the pinned-call test | `body(aoi_georef_job)` | every GeoTIFF | the worker's environment (`GDAL_CACHEMAX`), which moves no pixel by the parity check | goes red |
| call-order tests for 02 and the harness | parse data | the two scripts | order only, as their labels say | go red |
| `test_window_agree.py` | synthetic windows | the check | nothing found | six mutations, six red |

## Checked, no finding

- In a clone of the tip (`8813b4c`): `Rscript tests/test_aoi.R` passes (4 skipped for want of data), and `uv run --locked pytest tests -q` gives 224 passed.
- 22 single-edit mutations in a clone: 21 redden a named test. The one that does not is the harness's ledger filter, noted in table B.
- On the live windows, with the commit check stubbed: five windows agree on all 3,752 shared frames, all 35,220 match a snapshot of themselves, and no GeoTIFF is on another footprint. Without the stub, the check refuses them as built on other code, as intended.
- Private text: searched the added lines, `planning/` included, for host names, network addresses and ports, home-directory paths, credentials and private-repository references. None found.
