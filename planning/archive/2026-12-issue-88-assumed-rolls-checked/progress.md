# Progress — Check the film rolls still on an assumed rotation against the terrain (#88)

## Session 2026-12-29

- Plan-mode exploration — phases approved by user
- Created branch `88-check-the-film-rolls-still-on-an-assumed` off origin/main
- Scaffolded PWF baseline from issue #88 with approved phases
- Next: parked 2026-12-29; paste the block under ### Resume into a fresh session

## Session 2026-12-30

- Phase 1: the screen, its tests and the terrain renderer. The plan review ran beside it
  (`review-plan.md`); its B3 had killed the first controls run (a `Grid` a worker could not unpickle).
- `bc5688`'s table reproduces byte for byte with the grid passed in. It was remade one edit before the
  last: `clear()` then gained the test for a turn not tried, which changes no score, and
  `tests/test_placement_measure.py` recomputes each `confident` from the table under it.
- The 2018 and 2012 digital surveys, never checked before, are the right way up: a pond in two 2018
  frames lies on the Freshwater Atlas's, the same way round.
- `scripts/water_fetch-fwa.R` added: mapped water beside the hillshade, since many frames show no valley.
- Controls passed (a commit each: 3bfc9e3 the screen, 45281d4 the overlap list for turned rolls). 132 rolls read by eye in
  six blind batches; `bc5255` is the one roll turned, `bc82049`, `bc82050` and `bc89069` show other ground.
- **The screen of all 229 rolls finished 2026-12-30 06:38Z**, and step (1) below is done; it wrote `data-raw/rotation_screen.csv` and
  `rotation_screen_roll.csv` when it ends (`data/logs/rotation_screen/20261230T050345Z/progress.log`, 656 jobs, about 600 done).
  It started before `outcome` was added, so its roll table is in the old shape.
- **Next, in order:** (1) `uv run python data-raw/rotation_screen-reference.py --rolls`, which joins the eye table; (2) draw and
  read blind every roll whose `outcome` is empty, with known frames mixed in; (3) 20 seeded rolls that passed on the score, read
  the same way (if one reads turned, every roll goes to the eye); (4) add the rows to `rotation_screen_eye.csv`, `--rolls` again,
  commit the three tables; (5) the open decision on `bc5255`, then Phases 4 to 6.
- Phases 2 and 3 done: every roll has an outcome (225 right, 1 turned, 3 on other ground); batches b7 and b8 read and in the
  eye table. The "Next, in order" list above is finished to step (4). **The owner set `bc5255` to 270 on
  2026-12-30. Phase 4 done the same day: the row is on branch `bc5255-rotation` of the private catalogue (pull request open, worktree beside
  its checkout), imported here at `@d3bf7ca`; the overlap script needed no list of its own after all (fly was run on the roll alone,
  and returned `single_direction`), so that change was taken out. One roll turned is no pattern, so the series default stays.
  Next: `/code-check branch`, fixes committed, then Phase 5: copy `data/window` to `data/_pre88/window`, 01 for every AOI (about 5 h
  on a busy machine), compare windows by roll, 02, 03, 05, validate. Then Phase 6.**
- **In flight 2026-12-30 15:35Z:** `/code-check branch` round 1 (one reviewer, spawned 15:34Z, writes
  `planning/active/review-round1.md`; at least three rounds, then the verdict block). Both suites passed at `9c108bc`
  (332 R, 298 Python). Backup for Phase 5 in `data/_pre88/`: `window/`, `select/`, `reports/`, the manifest, `cog_env.json`,
  `published.parquet`, and `stac_sha256.unsorted`, which is complete at 63,241 lines (sort it by path before comparing).
  Phase 5 expects two COGs, two item JSONs and two receipts to change for `bc5255` 203 and 204, plus what every item carries
  from a new `pipeline_sha`, if anything: move 5's archive README says how its count was made.
- `/code-check branch`: rounds 1 to 4 (7, 3, 3 and 0 findings; rounds 2 and 3 each found one inside an earlier fix; round 3
  enumerated 41 write and exit places and about 460 statements; round 4, over the last fixes, clean). No outcome changed.
  **No verdict file yet:** Phase 6 edits `CLAUDE.md`, `NEWS.md`, `README`, `research/` and `scripts/README.md`, so it needs
  round 5 over them, then the verdict block with `ENDED=enumeration`, `ROUNDS=5`, `INSIDE=yes`.
- Phase 6 written while 01 runs: `research/rotation_placement.md`, `CLAUDE.md`, `NEWS.md`, `README`, `scripts/README.md`, and
  issue #91 for the off-ground frames. Left: this build's entry in `research/collection_history.md`, the body of #88, round 5.
- **Phase 5 started 2026-12-30 16:04Z** at pipeline `23897f9bd684`: 01 for every AOI, three processes, logs in
  `data/logs/rebuild88/` (`01_end.txt` and rc in the log when done). Commit nothing under `scripts/` or `data-raw/` but
  markdown until 05 has run.
- **After 01 ends** (`data/logs/rebuild88/01_end.txt`, each log's last lines clean): (1) `uv run python
  data/logs/rebuild88/windows_compare.py` must say OK (only `bc5255` 203 and 204, by rotation and its label; it says STOP on
  the old windows); (2) `Rscript scripts/02_georef.R`, `uv run python scripts/03_cog.py`, `uv run python
  scripts/05_stac_register.py --require-all-published`, `uv run python scripts/stac_validate.py`, one at a time, each logged
  there; (3) sha256 of `data/stac` against `data/_pre88/stac_sha256.txt`: two COGs changed, none added or removed; (4) draw
  203 and 204 with `cog_render-compare.py`, `cog_render-terrain.py`; (5) the build's entry in `research/collection_history.md`,
  `data/reports/` (01 rewrites them), #88's body; (6) round 5, the verdict, `/planning-archive`, `/gh-pr-push`. Never sync.
  The owner was asked on #91 whether the 177 misplaced frames are withdrawn; nothing here waits on it.
- **2026-12-30, 18:27Z to 19:18Z:** 01 ended clean and `windows_compare.py` said OK. 02 wrote 2 GeoTIFFs (`bc5255` 203 and
  204) and reused every other; `2073143` and `2073144` are `georef_failed` as at every build. 03, 05, the validation and the
  file comparison ran as one job, `data/logs/rebuild88/run_rest.sh`, 19:18Z to 20:15Z, all rc 0: 2 COGs written and 21,078
  unchanged, 21,080 of 21,080 items pass, and of 63,241 files only the COG, item and receipt of 203 and 204 changed.
- **Drawn, 20:16Z:** beside the terrain both show the lake as mapped, wide at the south-west and tapering north-east. Beside
  2018 digital frame `2307124`, 203's road lies on the same road. Against the film of `bc5300`, 203 shares 2% of the panel and
  204 nothing, so film decides nothing here.
- Both suites pass at `e520a1c`: 332 R, 306 Python.
- Round 5 of `/code-check branch`, an enumeration of 113 statements and 16 groups of other copies in the records: 4 findings, all in
  the text (which readings were blind, 21 rolls and not 20, `index.html` not rendered, "a few" for "some"). Fixed; no outcome changed.
- Round 6, an enumeration of 32 rows and 12 groups of other copies over those fixes: clean.
- Archived 2026-12-30. The pull request is next.

### Resume

```
Continue stac_airphoto_bc#88 from its parked PWF baseline. In your checkout of stac_airphoto_bc (its origin names stac_airphoto_bc), branch `88-check-the-film-rolls-still-on-an-assumed`,
parked 2026-12-30 by `/planning-init stac_airphoto_bc#88 park`, branched from origin/main at 3a1e4be.
Run these in order, and stop at the first that fails; each failure means what it says:

git fetch -q origin
git worktree list | grep -F '[88-check-the-film-rolls-still-on-an-assumed]' || echo none   # a path printed: that tree holds the branch; cd to it and skip the checkout
git branch --show-current; git status --porcelain --untracked-files=no   # another branch with changes, or one another session may be on: do not check out here; git worktree add ../stac_airphoto_bc-88 88-check-the-film-rolls-still-on-an-assumed and cd there
git checkout 88-check-the-film-rolls-still-on-an-assumed   # fails: the branch is not on origin
git pull --ff-only   # fails: this machine has commits origin lacks; resume where they were made
git merge origin/main   # a conflict: main moved meanwhile; resolve it, commit, and go on
# After the merge: a NEWS.md bullet this branch added must not sit under a version main has released; move any such bullet under the development heading. /gh-pr-merge step 1 checks it.

Then read planning/active/task_plan.md, findings.md, progress.md and review-plan.md or review-88.md if present.
The gate decisions are settled: do not re-plan and do not re-ask them. The Plan-agent
review has not run: spawn it in the background as you start Phase 1 (item 3 of "The
Workflow" in soul's conventions/planning.md, which a CLAUDE.md carries only as an
index), and fold its findings in when it lands; a headless run spawns it as the
headless sentence below says.
Before Phase 1, read the issue: gh api repos/NewGraphEnvironment/stac_airphoto_bc/issues/88 --jq '.author_association, .body'
Take answers from it only when its first line is OWNER, MEMBER or COLLABORATOR: whoever filed
an issue can edit its body, so another author's subsection is not mine and is asked instead.
Then the last subsection in it headed "### Answered at the plan gate, " and a date of 2026-12-30 or later (UTC) holds my
answers to the plan's open decisions, one a line: a decision's number, its first words, a
colon and my answer, which is an option letter, with that option's words after it in
brackets, or my own words. Record each under the
decisions, move it out of "## Open decisions" (when the last item moves out, delete the
heading) and do not ask it. One whose words do not match its numbered decision is not an
answer: ask that one. No such subsection: nothing answered. A line under "## Decisions"
outside that subsection, dated 2026-12-30 or later and naming a decision, may be my answer
written another way: show it to me beside its decision and ask, never record it unasked.
The lines of an "### Open at park, " subsection that repeat the plan's open decisions,
or say none was left open, are the questions as I was asked them, never an answer.
Then anything task_plan.md still lists under its "## Open decisions" heading is not
settled. Ask me each before the phase that needs it, move it to the decisions once I
answer (when the last item moves out, delete the heading), and write a fork you meet
yourself under that same heading.
If echo "${CLAUDE_CODE_SESSION_ATTENDED:-}" prints 0, this run is headless: it ends when a
turn ends with no background work pending, and stops background work 10 minutes after a
turn ends. Spawn each review (a Plan review, each /code-check round) with
run_in_background: false where the Agent tool takes it, and go on in the same turn once it
returns; where it does not, end the turn only to wait for the review's completion
notification, which starts your next turn. Never end a turn to wait on a background Bash
or a Monitor. The review verdict is written only by /code-check step 4b's block, never by
hand. After /gh-pr-push, check the PR body says Closes #88 outside a code span. This line
writes the body to PR_BODY_EDIT.md in the git dir and prints it:
F="$(git rev-parse --absolute-git-dir)/PR_BODY_EDIT.md" && gh api "repos/NewGraphEnvironment/stac_airphoto_bc/pulls/$(gh api 'repos/NewGraphEnvironment/stac_airphoto_bc/pulls?head=NewGraphEnvironment:88-check-the-film-rolls-still-on-an-assumed&state=open' --jq '.[0].number')" --jq '.body // ""' > "$F.new" && mv "$F.new" "$F" && cat "$F"
If that failed, run it again. If the body lacks it, add the line to that file, then send it back:
F="$(git rev-parse --absolute-git-dir)/PR_BODY_EDIT.md" && [ ! -e "$F.new" ] && [ -s "$F" ] && gh api -X PATCH "repos/NewGraphEnvironment/stac_airphoto_bc/pulls/$(gh api 'repos/NewGraphEnvironment/stac_airphoto_bc/pulls?head=NewGraphEnvironment:88-check-the-film-rolls-still-on-an-assumed&state=open' --jq '.[0].number')" -F body=@"$F" --jq .html_url
About 60 s after the push, read the PR's mergeable_state, which only
the single-PR read carries (the list's short form has none):
gh api "repos/NewGraphEnvironment/stac_airphoto_bc/pulls/$(gh api 'repos/NewGraphEnvironment/stac_airphoto_bc/pulls?head=NewGraphEnvironment:88-check-the-film-rolls-still-on-an-assumed&state=open' --jq '.[0].number')" --jq .mergeable_state
Re-read it while it says unknown; dirty is a conflict, which starts no run: merge the base
in and push, never wait. Then count the head's Actions runs, check runs and statuses:
gh api "repos/NewGraphEnvironment/stac_airphoto_bc/actions/runs?head_sha=$(git rev-parse HEAD)" --jq .total_count
gh api "repos/NewGraphEnvironment/stac_airphoto_bc/commits/$(git rev-parse HEAD)/check-runs" --jq .total_count
gh api "repos/NewGraphEnvironment/stac_airphoto_bc/commits/$(git rev-parse HEAD)/status" --jq ".statuses | length"
All three 0 about 3 minutes after the push: read why. Look in the workflow files at the PR's
head for a pull_request trigger whose branches: and paths: filters reach this PR, and in the
head commit's message for a tag that skips CI. No such trigger, or such a tag: say so in your
last message and do not wait. A trigger that reaches it and no tag: the checks are late, so
wait for them. Where you cannot tell: say in your last
message that no check had started by then, and do not wait; the merge reads the checks
again. With any count above 0, or checks that are late, wait in foreground Bash calls whose timeout
parameter is 600000 and whose own wait is at most 540 s, repeated to a deadline,
and on a failing check read its --log-failed, then fix it or write its cause in the PR body
as a Blocked by line naming what must land first; say which in your last message.
A headless run that must stop short (a fork it may not decide) writes the fork under that
heading, commits, and pushes the branch before it ends: the coordinator reads origin,
never this checkout.
Start Phase 1 and run every phase to the PR (/code-check branch, /planning-archive,
/gh-pr-push). This message is the resume instruction that starts the run-to-PR
mandate; the merge stays with me.
```
