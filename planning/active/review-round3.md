# Review round 3: branch against origin/main, by enumeration (#94)

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of all 14 H3 under Mechanisms (one long paragraph under "A proxy is not the property" was cut), plus "Test the cold/create path of idempotent code, not just the warm no-op", "A preview flag is only safe if it previews", "Documentation Staleness", "An ordered dispatch makes severity ordering load-bearing, and nothing enforces it" and "An assertion that matches an interpolated value cannot see the claim around it". The other headings were not read.
- code-check-r.md: 10 sections. "Read-back shape must match write-back shape"; "Cross-function consistency for label/string normalization"; "`modifyList()` can ignore an unnamed or empty list"; "`nzchar(NA)` is TRUE ..."; "CSV whitespace ..."; "`match()` treats NA as a matchable VALUE ..."; "`expect_false(identical(x, y))` cannot fail ..."; "Long non-ASCII text makes base R extraction crawl"; "Inside a dplyr verb, a column named like a local variable wins"; "`tryCatch()` nests its handlers ...". The rest were not read.
- code-check-shell.md: "A heredoc whose body contains its own delimiter ends early ..." and "`aws s3 cp` cannot tell a missing key from a missing bucket". The rest were not read.
- code-check-spatial.md: no section read; the diff adds no spatial call.

index, diff and changed files read from file. Of `changed`, the parts around the diff were read, from the checkout.

## The mechanism

One fact, two holders. The pipeline was written on "the published set only grows, and every member has a row, a COG and an item here". That is held in code, in prose and in committed tables. The diff changed it in 01 and 05, and each round found another holder that still has the old form. The same shape gave the two list readers that disagreed. So the list below is by who holds the fact, not by the word "published".

## Findings

- **[severity: bug]** scripts/README.md:236-237 — "`rotation_screen-reference.py` looks for a COG behind every published frame, so run it only once the published-id snapshot is refreshed" sends the reader to a run that always refuses. The script stops when a roll in its committed tables is no longer published on an assumed rotation (`refuse_stray()`), and all three hold the withdrawn rolls: `rotation_screen.csv` 9 rows, `rotation_screen_eye.csv` 27, `rotation_screen_roll.csv` 3. Run on a copy:

  | snapshot | mode | result |
  |---|---|---|
  | today's, 21,080 | `--rolls` | refused: `bc5255` |
  | less the 177, 20,903 | `--rolls` and default | refused: `bc5255`, `bc82049`, `bc82050`, `bc89069` |

  `bc5255` is there since #88 and not from this branch; the three rolls are. The reason given is wrong too: the default run refuses before it opens any COG, `--rolls` opens none, and the rest open only the COGs of the frames they score and their references. A frame on an assumed rotation is never a reference. Either the script leaves out rows of rolls on the withdrawn list, or the sentence says that it refuses while its tables name a roll that is withdrawn. This section was reworded in rounds 1 and 2.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** index.html:2954, 3157, 3169-3171 — the page GitHub Pages serves from `main` still says 21,080 photos, twice, and that the 177 frames of the three rolls are published off their ground. `README.Rmd` renders both `README.md` and `index.html`; this branch updated the first and not the second, and Phase 5 of `task_plan.md` names only the two READMEs. After the merge the public page contradicts the README and the collection.
  - **Rule:** code-check.md "Written data outlives the fix"

- **[severity: fragile]** CLAUDE.md:63, scripts/aoi.R:498, scripts/06_catalogue_promote.sh:38 — three more copies of the sentence rounds 1 and 2 corrected elsewhere. CLAUDE.md's Fetch row: "select footprint overlap ∪ already published". `aoi_published_check()`: "`01_fetch.R` selects footprint overlap union published". The promote script on 05: "merges into it, refusing to shrink it"; 05 now shrinks it by the listed frames.
  - **Rule:** code-check.md "Documentation Staleness"

- **[severity: fragile]** scripts/README.md:239 — "To put a roll back ... delete its row, commit, and run every stage" does not bring back a frame that was selected only because it was published. Once the withdrawal is published and the snapshot refreshed, nothing selects it. 01's own two expressions, run: published and off the AOI gives `selected`; listed gives `withdrawn`; off the list after the publish gives `footprint_misses_aoi`. No effect on these three rolls, whose 177 are all selected by footprint. Today 173 published frames, on 33 rolls, are selected by no AOI's footprint. The sentence should say so, for the next roll listed.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

## 1. Who holds something about the published set: 48 rows, 6 wrong

"Between" is after the build and before the publish: the live collection and the snapshot still hold 21,080. "After" is once it is published.

| # | place | what it holds | between | after |
|---|---|---|---|---|
| 1 | 01 `aoi_published_check()` call | snapshot equals the live collection | equal, passes | refuses until 06 re-runs, and says so |
| 2 | 01:33 and 01:217 comments | every published frame, but a withdrawn roll's | right | right |
| 3 | 01 `selection_basis` | `published` for a frame off the AOI | right; the reason comes first | right |
| 4 | 01 `rejected_reason` | `withdrawn` before `no_bearing` and `selected` | right | right |
| 5 | 01 no-rotation stop | "can now only be one already published" | right | right |
| 6 | `aoi_rotation_withheld()` and its test label | a published frame is never withheld "here" | right, for that function | right |
| 7 | aoi.R:242, `aoi_rotation_default()` | rolls published on 2026-12-30 were checked | dated, right | right |
| 8 | aoi.R:358-370, `aoi_withdrawn_rolls()` | withheld though published; 05 drops exactly those | right | right |
| 9 | aoi.R:427-433, `aoi_published_ids()` | one snapshot for every AOI | right | right |
| 10 | aoi.R:468, `aoi_backup_check()` | every linked id is in the backup, by id | right, 177 included | right; unlinked files do not count |
| 11 | aoi.R:498, `aoi_published_check()` doc | footprint overlap union published | **wrong** | **wrong** |
| 12 | aoi.R:1925, `aoi_dem_corner()` | every published frame, but a withdrawn roll's | right | right |
| 13 | report: "because already published" | counts selected frames only | right | right |
| 14 | report: `withdrawn` reason text | withheld even where published | right | right |
| 15 | 02 | works from the selected set | right | right |
| 16 | 03, stale and orphan refusals | files of frames a ledger selects | right, once moved aside | right |
| 17 | 04, `stac_validate.py` | local items only | right, once moved aside | right |
| 18 | 04 backup, sync, sample | linked ids; no `--delete`; local items | right | right |
| 19 | 05 docstring, help, comments | the one way out is the list | right | right |
| 20 | 05 `main()` | see table 2 | right | right |
| 21 | 06 fetch | ids of the live collection | right | right, 20,903 |
| 22 | 06 backfill | live links have a catalogue row | right | right; a wider snapshot passes |
| 23 | 06 validate COUNT | patched items equal live links | right for `data/stac_patched` | right |
| 24 | 06 validate SENTINEL | counted over the patched ids | right | right |
| 25 | 06 promote, step 4 over `data/stac` | every live link has a local item | would fail by 177; cannot run, since the script refuses items with `file:checksum` | right |
| 26 | 06 promote:38 comment | 05 refuses to shrink the collection | **wrong** | **wrong** |
| 27 | 06 promote and `run_pipeline.sh` closing text | register deletes nothing; remove goes between | right | right |
| 28 | `test_pipeline.R` | samples selected frames, then default 05 and 04 | right | right |
| 29 | `georef_reuse-check.R` `published` columns | snapshot ids; reports, never gates | counts 177 not selected | right once refreshed |
| 30 | `window_agree-check.py` | windows and manifest rows | right; rows of moved files are only counted | right |
| 31 | `cog_render-compare.py`, `-beside`, `-terrain` | local items and COGs | right | right |
| 32 | `cog_rewrite-check.py`, both parallel checks | local COGs or selected frames | right | right |
| 33 | `georef_manifest-migrate.R` | manifest rows; needs their files for the oldest step only | right, manifest is current | right |
| 34 | `rotation_screen-reference.py` | table rolls are published on an assumed rotation | refuses for `bc5255` | **refuses for the three rolls too** |
| 35 | `placement_measure-digital.py`, `rotation_calibrate-overlap.R` | named rolls, none withdrawn | right | right |
| 36 | scripts/README.md:33, 63, 156, 190-193, 296 | every published frame, but a withdrawn roll's | right | right |
| 37 | scripts/README.md:223-229 | what 01 and 05 do with a listed roll | right | right |
| 38 | scripts/README.md:236-237 | when to run the rotation screen | **wrong** | **wrong** |
| 39 | scripts/README.md:239 | how a roll comes back | right for these three | **wrong for a frame selected only as published** |
| 40 | scripts/README.md:265-293 | register, remove, verify | matches the sibling checkout's `remove` | right |
| 41 | CLAUDE.md:15-26 counts and withdrawn list | 20,903; 10,601; 276; 12,456; 2,430 | ahead of the build, right for it | right |
| 42 | CLAUDE.md:18 | 01 selects every published frame in `neexdzii_kwa`'s window | right: that window holds no listed frame | right |
| 43 | CLAUDE.md:63 Fetch row | footprint overlap ∪ already published | **wrong** | **wrong** |
| 44 | CLAUDE.md:192-205, 336-337, 353-362 | registration, snapshot, known issues | right; 228 rolls less 3 is 225 | right |
| 45 | NEWS.md, README.Rmd, README.md | 20,903, 177 withdrawn | ahead, right | right |
| 46 | index.html | 21,080, 177 published off their ground | right today | **wrong** |
| 47 | research/, data/reports/, planning/backlog.md | dated counts; reports are rewritten by 01 | right | right; the #94 entry in `collection_history.md` is still owed |
| 48 | tests | the committed list; a frozen 20,999 listing | right | right |

Wrong: rows 11, 26, 38, 39, 43 and 46. Row 34 is the behaviour behind row 38.

## 2. How a published link leaves or stays in 05's `main()`: 18 rows, none wrong

"Test" is the one in tests/test_stac_register.py that fails when the check is removed, from 17 edits made one at a time on a copy. The unedited copy passes all of that file.

| # | way | outcome | check | test |
|---|---|---|---|---|
| 1 | on a listed roll, in a window, not selected | leaves | `merge_links()` | `exactly_the_listed_frames_leave` |
| 2 | the same, and the merge keeps it | refused | still-linked check | `a_withdrawn_link_left_in_the_collection` |
| 3 | not listed, and the merge loses it | refused | loss check | `a_link_lost_in_the_merge` |
| 4 | fewer links written than published less withdrawn | refused | count check | none: the loss check fires first on every lost id |
| 5 | not built here, not listed, default run | stays, counted | stale count | `a_published_item_not_built_here_keeps_its_link` |
| 6 | the same, with the flag | refused | stale list | `one_other_missing_item_is_still_refused` |
| 7 | listed roll, but this frame is in no window, default run | stays, counted | stale count | none; the README says it |
| 8 | the same, with the flag | refused | stale list | `a_published_frame_of_the_roll_in_no_window_is_a_loss` |
| 9 | listed roll, frame only padded in as a neighbour | as 7 and 8 | `load_build_meta()` drops the row | none; no published frame is in this state |
| 10 | listed roll in no window at all | refused | `withdrawn_frames()` | `a_listed_roll_in_no_window` |
| 11 | listed roll, a ledger still selects a frame | refused | `withdrawn_frames()` | `a_frame_a_ledger_still_selects` for the function; none for `main()` passing the ledgers |
| 12 | listed frame whose COG was left behind | refused | `build_items()`, not selected | none here; row 2's check is behind it |
| 13 | row deleted from the list, 01 not re-run | stays; refused with the flag | stale list | as 6 |
| 14 | published link spelled another way | replaced by id | `link_id()` | none; unchanged by the branch |
| 15 | two published links with one id | refused by the count check | count check | none; unchanged by the branch |
| 16 | `--no-merge` | every link not built here leaves | none, documented | none; unchanged by the branch |
| 17 | any refusal | nothing written, no ids file | returns before the writes | `one_other_missing_item_is_still_refused` |
| 18 | second run after the publish | nothing leaves, the ids file is kept | `if gone` | `after_the_publish_a_second_run` |

Two limits, neither a wrong row. A second withdrawal before `stacs remove` has run replaces the ids file, and `stacs verify` then names the first ids as orphans. And a clone holding only one AOI's window meets row 10, which fits the documented need for every AOI's window.

## Checked, no finding

- Counts, from the windows, ledgers and snapshot, read only: 21,080 published, 177 on the three rolls (48, 40, 89 by the earlier rounds), 12,633 less 177 is 12,456, overlap 2,430, union 20,903, assumed rolls 228 to 225.
- The extent is the same without the 177: bounding box and dates of the other 20,903 local items are equal to those of all 21,080.
- The two list readers agree on 19 more files, among them CRLF, a lone CR, a byte order mark before a comment, bytes that are not UTF-8, no final newline, an unclosed quote and an empty file.
- tests/test_aoi.R: only the withdrawn-roll section was run, on a copy, and it passes. tests/test_stac_register.py passes on a copy.
- Every sentence the diff wrote was read against the code. Those not in the findings hold, `pyarrow` and the stacs version aside, which are ahead of the lock as stated.
- Private text in the diff's added lines: home paths, IP addresses, tailnet names, credentials, keys and ssh logins. None found.
