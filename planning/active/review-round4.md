# Review round 4: an enumeration

## Checklist read

- `code-check-python.md`: in full.
- `code-check.md`: the prose of all 14 mechanisms, plus "Documentation Staleness", "An assertion that matches an interpolated value cannot see the claim around it" (part), "A link to a repo-hosted artifact must be *tracked*, not merely present", "A preview flag is only safe if it previews". 18 of 39 headings; 21 not read.
- `code-check-shell.md`: "Quoting", "An apostrophe in a `${VAR:?message}` inside double quotes is an unterminated quote", "A heredoc whose body contains its own delimiter ends early, and the rest runs as shell", "Over Tailscale SSH to a Mac, `ssh` exits 0 whatever the remote command returned". 4 of 81; 77 not read.
- `code-check-r.md`: "`tryCatch(warning = )` DISCARDS the value the expression produced", "CSV whitespace: `trim_ws` and `strip.white` do not do what the name suggests", "`modifyList()` can ignore an unnamed or empty list", "Read-back shape must match write-back shape", "`tempfile()` lives in the session tempdir, so a path printed in an error names a file R is about to delete". 5 of 144; 139 not read.
- `code-check-spatial.md`: "pystac `Collection.add_item()` rewrites the item's self href and fetches the root over the network". 1 of 103; 102 not read.
- index, diff and changed files read from file: `since_round3.diff` in full except the later pyarrow wheel lines (compared by parsing instead); `diff` for the documents, tests and roll list; the changed code was read in the checkout, which is what `changed` copies. `index` was used through the copy of the same headings in the repository's conventions.

## Findings

- **[severity: fragile]** research/rotation_placement.md:165-166 — "so 225 rolls that were published on a default stay published" is the wrong number for what it says. The section is about the 229 rolls that were published on a default. All but the three withdrawn ones stay published, which is 226: `bc5255` was on a default too and is still published, now labelled `reviewed`. 225 is the number that are still *on* a default. Measured: 229 rolls in `data-raw/rotation_screen_roll.csv`, 226 of them selected in the ledgers (225 `assumed_by_series`, 1 `reviewed`), and the three missing are the withdrawn rolls. `CLAUDE.md:359` and `research/collection_history.md:74-75` word the same fact correctly ("keep" / "are now `assumed_by_series`"). Either "226 ... stay published" or "225 rolls stay published on a default" is true. This is a line added since round 3, not one of the reworded lines listed in the brief.
  - **Rule:** code-check.md "One fact derived twice"
- **[severity: fragile]** research/provenance_receipts.md:4 — the header still says the receipts are "written through stacs v0.6.0". This build rewrote all 20,903 receipts under v0.7.0 (`compare.log`: 20,903 receipts changed; `.venv` and `uv.lock` hold v0.7.0). It is the one present-tense copy of the stacs version the bump missed; the `NEWS.md` copies at lines 86 and 116 belong to past releases and are right. It matters because a receipt does not record the stacs version that wrote it, so this line is the only place a reader would look. Not one of the lines listed in the brief.
  - **Rule:** code-check.md "Documentation Staleness"

No code defect found. The withdrawal code, both list readers, the lock and the printed commands hold up. `tests/test_stac_register.py` 42 passed and `tests/test_stacs_config.py` 12 passed, run here.

Private text: the lines the branch adds were searched for host names, addresses, ssh logins and home paths. None found.

## A. Sentences and numbers since round 3 (43 rows)

Reports are generated, so each is checked as a set of tables against its ledger.

| # | where | claim | measured | verdict |
|---|---|---|---|---|
| 1 | CLAUDE.md:184-185 | `stacs.toml` declares API, id, bucket, `thumbnail`, and how it writes on the host | those keys, no `host` | true |
| 2 | CLAUDE.md:185-186 | the host is `STACS_HOST`, an ssh target; nothing here names it | no login or address in any tracked setting or script | true |
| 3 | CLAUDE.md:187 | the API and the host are in no module | as read | true |
| 4 | CLAUDE.md:190 | the `register` command | parses, builds a target | true |
| 5 | CLAUDE.md:193-195 | `remove` with the same `--host`, between the two, all or none | `_remove()`: one statement, refuses a linked id and an unregistered published one | true |
| 6 | CLAUDE.md:394-396 | use the `stacs register` command under Pipeline | it is there | true |
| 7 | collection_history.md:4 | issues #93, #94, #95 added | all cited below it | true |
| 8 | :68 | built 2026-12-31 and 2027-01-01 | 01 start 2026-12-31T19:42Z, end 2027-01-01T11:56Z | true |
| 9 | :68 | fly 0.24.3, commit `535348664fcb` | `03.log`, `pipeline_sha.txt` | true |
| 10 | :68 | not yet published | 05 read 21,080 published links | true |
| 11 | :68-69 | no frame written again | 03: 0 written, 20,903 unchanged | true |
| 12 | :69 | 177: 48, 40, 89 | ledgers and `05.log` agree | true |
| 13 | :70 | 21,080 become 20,903 | `05.log`; union of the ledgers is 20,903 | true |
| 14 | :70 | bounding box and dates unchanged | extent equal to the snapshot's; only `links` differ, 177 fewer, 0 new | true |
| 15 | :71 | `pyarrow` 26.0.1, stacs v0.7.0 | `uv.lock`, `.venv` | true |
| 16 | :71 | past GHSA-9v8h-qqgm-4m35 | not checked: no network used | unmeasured |
| 17 | :71-72 | 21,080 COGs first rewrote byte for byte | `rewrite.log`: 21,080 same, 0 not | true |
| 18 | :72-73 | only those 177 frames' files gone, only `withdrawn_ids.txt` added, no COG moved | `compare.log` | true |
| 19 | :73-74 | every receipt rewritten, because of the lock hash | 20,903 changed; the hash differs between an old and a new receipt | true |
| 20 | :74 | each item changed only in its receipt's checksum | `compare_scratch.log`: 0 differ beyond it. The check also masks `file:size`, but an item's receipt asset carries none | true |
| 21 | :74-75 | 11,342 frames on 225 rolls | recomputed: 11,342 on 225 | true |
| 22 | :75 | rewrite check 3 h 42 min | 16:00:13 to 19:41:55 | true |
| 23 | :75 | 02 4 h 44 min | 01:40:30 to 06:24:54 | true |
| 24 | :75 | 03 2 h 47 min | 07:41:24 to 10:28:09 | true of the run that finished; an earlier 03 was stopped at 76 minutes, which the entry does not say |
| 25 | :75-76 | 05 37 minutes, validation 4 | 37:04, 3:49 | true |
| 26 | :76 | 01 3 h 9 min in three processes | 19:42:13 to 22:51:20 | true |
| 27 | :76-77 | `morr_ff04` stopped: download workers did not connect | `failed1.log`: 6 of 6 failed to connect | true |
| 28 | :77 | alone 2 h 48 min | 22:52:12 to 01:40:01 | true |
| 29 | rotation_placement.md:3 | issue #94 added | cited at :165 | true |
| 30 | :165 | their 177 frames are withdrawn | ledgers | true |
| 31 | :165-166 | 225 rolls published on a default stay published | 226 | **false**, finding 1 |
| 32 | 06_catalogue_promote.sh:109-110 | ssh, target in `$STACS_HOST` | quoted heredoc prints it literally | true |
| 33 | scripts/README.md:113-114 | the `register` command is under After the Pipeline | it is | true |
| 34 | :252 | SSH, key, `STACS_HOST` once per machine | as the commands need | true |
| 35 | :264-266 | `stacs.toml` declares how it writes; the command takes the target from `STACS_HOST` | as read | true |
| 36 | :277-278 | `remove`, with and without `--dryrun` | both parse | true |
| 37 | run_pipeline.sh:74-85 | host wording, `register`, `remove` | prints literally, parses | true |
| 38 | stacs.toml:25-26 | the host is not named here; commands pass `--host` | as read | true |
| 39 | pyproject.toml:32 | tag v0.7.0 | matches the lock and `.venv` | true |
| 40 | data/reports/morr_ff04.md | 12,456 selected, 11,354 and 1,102 by basis, 177 withdrawn, eras, sources, rejection table | every table equals the ledger, and each sums to 12,456 or 17,691 | true |
| 41 | data/reports/neexdzii_kwa.md | date and the new reason's text | counts unchanged, 10,601 | true |
| 42 | data/reports/se_a.md, se_b.md, se_c.md | the same | 173, 171, 102 | true |
| 43 | NEWS.md | no line changed since round 3; its counts rechecked: 20,903, 177, 48, 40, 89, 1982 and 1989 | ledgers | true |

## B. `stacs` commands and where the host comes from (22 rows)

Run or parsed with the installed v0.7.0, without reaching the network. With no host configured and none passed, `register` and `remove` print `ERROR: --host is required (flag, or host in [transport])` and exit 2. With `STACS_HOST` unset, the printed form stops in bash and zsh before stacs starts. With it set, the value is passed whole. v0.7.0 does not read `STACS_HOST` itself, and no text says it does.

| # | where | what | verdict |
|---|---|---|---|
| 1 | CLAUDE.md:190 | `register --mode all --host` | works |
| 2 | CLAUDE.md:191 | `verify`, no host | works: `verify` builds no transport, and would refuse `--host` |
| 3 | CLAUDE.md:193-194 | `remove`, "with the same `--host`" | right |
| 4 | CLAUDE.md:185-186 | host is `STACS_HOST` | right |
| 5 | CLAUDE.md:204-208 | `--dryrun` asks the API and runs `ssh <host> true` | right at v0.7.0 |
| 6 | CLAUDE.md:394-396 | points to the command | right |
| 7 | CLAUDE.md:31 | `register` refuses an item with no receipt | right |
| 8 | scripts/README.md:113-114 | points to the command | right |
| 9 | scripts/README.md:234 | after the sync, `remove` (After the Pipeline) | right; the order, after `register`, is in the section it names |
| 10 | scripts/README.md:252 | prerequisites | right |
| 11 | scripts/README.md:260 | `register` | works |
| 12 | scripts/README.md:261 | `verify` | works |
| 13 | scripts/README.md:264-266 | host from `STACS_HOST` | right |
| 14 | scripts/README.md:277 | `remove --dryrun` | works |
| 15 | scripts/README.md:278 | `remove` | works |
| 16 | scripts/README.md:287-293 | `verify` fails on orphans, `--dryrun` | right |
| 17 | scripts/run_pipeline.sh:74-77 | `register`, `verify` | works |
| 18 | scripts/run_pipeline.sh:85 | `remove` | works |
| 19 | scripts/06_catalogue_promote.sh:109-113 | `register`, `verify` | works; no `remove` there, and none needed: it refuses a tree built since #23 |
| 20 | stacs.toml:1-2 | "register, verify and audit read it" | incomplete, since `remove` reads it too; not wrong about the three, so not a finding |
| 21 | stacs.toml:25-26 | host passed with `--host` | right |
| 22 | NEWS.md:17-18, collection_history.md:20, 43, 58 | `remove` is new; past runs of `register` | right; the older ones are history |

All agree with each other.

## C. Other copies of a changed fact (28 rows)

| # | where | fact | verdict |
|---|---|---|---|
| 1 | CLAUDE.md:15-17 | 20,903; 10,601; 276; 12,456; 2,430 shared | current, all recomputed |
| 2 | CLAUDE.md:21 | 21,080 objects, measured 2026-12-29 | historical, dated, and still what the bucket holds |
| 3 | CLAUDE.md:24 | three rolls, 177 | current |
| 4 | CLAUDE.md:140 | about 21,000 selected | current as an approximation |
| 5 | CLAUDE.md:354 | 6 published and 16 withdrawn keep a collar | current; 16, 5, 1 in `build_checks.md` |
| 6 | CLAUDE.md:359 | 225 rolls keep `assumed_by_series` | current |
| 7 | CLAUDE.md:362 | the three rolls are withdrawn | current |
| 8 | NEWS.md:6 | 229 rolls, 11,521 frames checked | historical, of the check |
| 9 | NEWS.md:9 | 177 and 20,903 | current |
| 10 | NEWS.md:16-18 | 26.0.1, v0.7.0 | current |
| 11 | NEWS.md:47 | 21,080 | historical, v1.4.0 |
| 12 | NEWS.md:86, 116 | stacs v0.6.0 | historical, v1.3.0 |
| 13 | NEWS.md:122-156 | 20,999 | historical |
| 14 | README.Rmd:40, README.md:7 | badge 20,903 | current |
| 15 | README.Rmd:43, README.md:16 | 20,903 | current |
| 16 | README.Rmd:175, README.md:198 | 20,903 | current |
| 17 | README.Rmd:176, README.md:211 | three rolls, 177, withdrawn | current |
| 18 | index.html | table E | current |
| 19 | pyproject.toml:32, tests/test_stacs_config.py:31 | v0.7.0 | current |
| 20 | research/provenance_receipts.md:4 | v0.6.0 | **stale**, finding 2 |
| 21 | research/collection_history.md:28-62 | 20,999 and 21,080 | historical |
| 22 | research/collection_history.md:66 | 11,519 on 228 | historical, #88's build |
| 23 | research/rotation_placement.md:132-149 | 229, 11,521, 225 right | historical, of the check |
| 24 | research/build_checks.md:42-89 | 20,999; 22 collars | historical, dated |
| 25 | research/catalogue_metadata.md:10-21 | 20,999 | historical, dated |
| 26 | scripts/aoi.R, 06_catalogue_fetch.R, tests/test_aoi.R | 20,999 | historical, each names v1.2.0 or a date |
| 27 | scripts/georef_reuse-check.R:40 | about 21,000 | current as an approximation |
| 28 | data-raw/withdrawn_roll.csv, both tests that pin it | the three rolls | current, and equal |

"Current" counts describe the collection as this build leaves it. The live collection still links 21,080 until the sync; `NEWS.md` holds them under Unreleased and `collection_history.md` says not yet published.

## D. uv.lock (55 packages before, 55 after)

Compared by parsing both files.

| package | version | source | files |
|---|---|---|---|
| `pyarrow` | 25.0.1 to 26.0.1 | the same registry | sdist and every wheel replaced, 28 wheels to 42 |
| `stacs` | 0.6.0 to 0.7.0 | tag v0.6.0 to v0.7.0, commit `138f77e9` to `eb9620ef` | none |
| `stac-airphoto-bc` (this repository) | 0.1.0 | unchanged | its record of the stacs tag only |

Nothing else moved, and no lock-level setting changed. `pyproject.toml`, `uv.lock`, `tests/test_stacs_config.py` and the installed package agree on v0.7.0 and one commit. `uv lock --check --offline` on a copy passes. The lock's hash is the one 03 stamped in `data/cog_env.json`, so the merge did not move it after the build.

## E. index.html against README.Rmd and README.md (6 rows)

| passage | index.html | verdict |
|---|---|---|
| opening, 20,903 photos | the same | agrees |
| photos badge | the embedded picture reads 20903 when decoded (20999 on main) | agrees |
| Area expansion, 20,903 | the same | agrees |
| Measured placement, three rolls withdrawn | word for word, apart from markup and curly quotes | agrees |
| old counts (21,080, 20999) | 0 in the text | agrees |
| table of links | 1,643 rows, data identical to main's, no withdrawn roll in it | agrees |

## F. data/stac/withdrawn_ids.txt and the sync

It is not uploaded. `scripts/04_s3_upload.R` syncs `data/stac` in two passes, each excluding everything and then including only `*.tif` or only `*.json`, and it never deletes. So the file stays on the machine that ran 05, and `stacs remove` must run there. Nothing written says it is uploaded, and every command names the local path. It holds 177 ids, equal to the ledgers' `withdrawn` set. `stac_validate.py` passed with it in place.

## The rest of the diff, read once

- Each way a published link can leave is refused except a listed roll's, in the merge, in the check of the written file and under `--require-all-published`.
- A stale `withdrawn_ids.txt` is safe: `remove` refuses the whole list if the published collection links one of them, and skips an id the API no longer serves.
- The merge moved the pipeline commit to `e571733fb8ba`. Neither `04_s3_upload.R` nor `stac_validate.py` compares it, so the built tree can still be published as it is; running 02 or 03 again would first need 01 for every AOI, as `CLAUDE.md` says.
