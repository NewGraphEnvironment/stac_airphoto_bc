# Code-check round 8 (#53): the 1984f5a deletion

Scope: `git diff 5d8cbbd..1984f5a -- . ':(exclude)planning'` (HEAD 1984f5a).

## Checklist read

- `planning/active/review-round7.md`, whole (its finding and its 61 Claims rows)
- `git diff --stat 5d8cbbd..1984f5a` and the diff outside `planning/`, plus `--word-diff=porcelain` on CLAUDE.md
- CLAUDE.md lines 90-135 at HEAD (the "Reuse across a fly bump" section)
- `scripts/03_cog.py` `convert()` (lines ~217-236: "unchanged" before the `_reused` test, "refused" only when the bytes differ)
- A grep of every non-`planning/` `.md`, `.py` and `.R` file for "every reused" and "regenerates every": no hits
- `/tmp/codecheck.MxXksD/index`, the headings, in particular code-check.md "A guard's scope, escape hatches, and remedies"

index and diff read from file

## Checks

1. **The diff is exactly the deletion.** Outside `planning/`, the stat is `CLAUDE.md | 3 +--` (1 insertion, 2 deletions). The word diff removes only "So a `uv.lock` bump or a 03 change that moves COG bytes regenerates every reused frame under the current fly." The one inserted line is the rewrap that joins "...run the rewrite check before 03." to "A change to 02's own `fly_georef()` call is not". Nothing else changed.
2. **The paragraph still holds.** It now runs: the byte-for-byte rule (row 14), refusal, the rest written, every refused GeoTIFF listed, exit 1 (row 15), delete and re-run 02 (row 16), non-reused frames still written, so run the rewrite check before 03 (rows 17-18), then "A change to 02's own `fly_georef()` call is not gated" (row 20). No sentence leans on the removed one. Row 20 stands on its own: such a change keeps `fly_sha` and leaves the tree committed, so `aoi_georef_manifest_unvouch` reuses the GeoTIFF (it does not test `pipeline_sha`), and the unchanged GeoTIFF rewrites to the same COG, so 03 does not refuse it. No "So" or "This" is left dangling. `convert()` at HEAD still returns "unchanged" before it tests `_reused`, which is the per-frame behaviour round 7 used to reject row 19.
3. **Round 7's other rows still hold.** Outside `planning/`, 5d8cbbd..1984f5a changes only CLAUDE.md, so every code file, log and data file the rows cite is as round 7 read it. Rows 1-18 and 20-61 stand. Rows that cite CLAUDE.md:113 or later are now one line early (113 → 112, and so on). That is a citation offset, not a change to any claim.

The working tree's uncommitted change to `planning/active/task_plan.md` is outside scope.

## Clean

No issues found.
