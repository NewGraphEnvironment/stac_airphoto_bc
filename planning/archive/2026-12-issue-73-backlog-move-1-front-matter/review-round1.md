## Checklist read

- code-check-python.md: in full.
- code-check-r.md: by heading: "`nzchar(NA)` is TRUE", "`tempfile()` lives in the session tempdir", "`system2(stdout = TRUE)` warns on a non-zero exit", "`Rscript -e` supplies `--args` itself", "`normalizePath()` renames through a symlink", "`sub()` takes one replacement" (6 read; the rest not read).
- code-check-shell.md: by heading: "`pwd` keeps typed case; key on `env pwd -P`" (1 read; the rest not read).
- code-check-spatial.md: no heading names a tool, shape or pattern this diff uses (0 read).
- code-check.md: the prose of all 14 H3s under `## Mechanisms`, table rows skipped; plus "Documentation Staleness" and "A link to a repo-hosted artifact must be *tracked*, not merely present".
- Index, diff and changed files read from file.

## Method

- I split the old CLAUDE.md text above the marker (`git show a5c174a:CLAUDE.md`) into sentences. A script then looked for each one in the new CLAUDE.md plus `research/*.md`. I read every miss by hand. Every removed rule, command, refusal and remedy is still in CLAUDE.md or now in a research file. Every figure (10,101; 272; 9,828; 12,554/12,552/10,898; 776; 9,825→10,601; 1,654→2,430; the six backup stamps; 249/503/9/7/3; 22/985; 3,991/3,518/16,517; 211/135; 74 of 669; 4.1x/4.18x) is in `research/`.
- The two caching bullets that had merged were split correctly. The GeoPackage-hash and migrate sentences are about `source_sha256` (#62), so they belong to the first bullet.
- Every section a pointer names exists: Pipeline, COG bands, The AOI is a parameter, Provenance receipts, Catalogue metadata on items, Build properties on items, Known issues, Reuse across a fly bump. Every research file a pointer names exists.
- The `--dryrun` wording in CLAUDE.md and scripts/README.md agrees with `stacs` v0.6.0's README (lines 140-146), and `pyproject.toml` pins v0.6.0.
- `backup/` is in the bucket (`04_s3_upload.R:41,58`).
- `stac_elevation_bc` is public, and its README gives DEM on every item and DSM on most.
- No test or script reads the CLAUDE.md or README text that changed.
- The sticker script reads the git status attribute rather than relying on `tryCatch`, and resolves both sides of the root comparison with `normalizePath()`. With no DESCRIPTION and an origin of `stac_airphoto_bc`, it takes the catalogue branch.
- README.md and index.html both carry the new heading, the License section and the sister line.

## Findings

- **[security] planning/active/task_plan.md:9 and planning/active/findings.md:42**: Both lines name a machine by its host label in a public repo's committed `planning/`. Neither measurement is about the machine. One is a byte count of CLAUDE.md. The other is a font fallback, which can be written as "on a machine without Helvetica". Separately, planning/active/task_plan.md:12 and :29 cite a private repo's file path, and :12 also its commit, as provenance for the sticker template. The private-refs gate leaves that name to a human, so nothing mechanical will catch it. The archived #52 planning files already carry the same host label, so this is a pattern rather than a first leak. These two lines are new, though, and will be archived with the branch. Restate both as general conditions, and describe the template's source in words ("the shared sticker template").
  - **Rule:** none (feature-workflow.md, "Public-repo text describes the package, and points nowhere private"; no code-check heading covers it)

- **[fragile] CLAUDE.md:301 and CLAUDE.md:383-385**: The rewrite dropped the fact that `bc5xxx` rolls flown 1975-76 *take 90*. The Build properties row now says only that `assumed_by_series` comes from `aoi_rotation_default()`, and that "a roll with no rule has none, and a frame on it is withheld as `no_rotation_rule`". Known issues now says those rolls "have no reliable default". Read together, the two lines suggest the 1975-76 rolls have no rule and their frames are withheld. In fact they are assigned 90, published, and listed for review by eye (`research/rotation_placement.md`, and the old CLAUDE.md). A session that checks the AOI report or edits `aoi_rotation_default()` from CLAUDE.md alone would draw the wrong conclusion about which frames are published. Restore the three words ("take 90 but have no reliable default").
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies" (its "Compression runs both ways" paragraph: dropping a condition when text moves out of a rule)
