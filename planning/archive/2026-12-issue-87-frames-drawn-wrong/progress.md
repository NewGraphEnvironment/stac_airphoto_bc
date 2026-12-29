# Progress — Backlog move 5: frames drawn wrong, rebuilt and published once (#87)

## Session 2026-12-27

- Plan-mode exploration — phases approved by user
- Created branch `87-backlog-move-5-frames-drawn-wrong-rebuil` off origin/main
- Scaffolded PWF baseline from issue #87 with approved phases
- Next: parked 2026-12-27; paste the block under ### Resume into a fresh session

### Resume

```
Continue stac_airphoto_bc#87 from its parked PWF baseline. In your checkout of stac_airphoto_bc (its origin names stac_airphoto_bc), branch `87-backlog-move-5-frames-drawn-wrong-rebuil`,
parked 2026-12-28 by `/planning-init stac_airphoto_bc#87 park`, branched from origin/main at b2c1153.
Run these in order, and stop at the first that fails; each failure means what it says:

git fetch -q origin
git worktree list | grep -F '[87-backlog-move-5-frames-drawn-wrong-rebuil]' || echo none   # a path printed: that tree holds the branch; cd to it and skip the checkout
git branch --show-current; git status --porcelain --untracked-files=no   # another branch with changes, or one another session may be on: do not check out here; git worktree add ../stac_airphoto_bc-87 87-backlog-move-5-frames-drawn-wrong-rebuil and cd there
git checkout 87-backlog-move-5-frames-drawn-wrong-rebuil   # fails: the branch is not on origin
git pull --ff-only   # fails: this machine has commits origin lacks; resume where they were made
git merge origin/main   # a conflict: main moved meanwhile; resolve it, commit, and go on
# After the merge: a NEWS.md bullet this branch added must not sit under a version main has released; move any such bullet under the development heading. /gh-pr-merge step 1 checks it.

Then read planning/active/task_plan.md, findings.md, progress.md and review-plan.md or review-87.md if present.
The gate decisions are settled: do not re-plan and do not re-ask them. The Plan-agent
review has not run: spawn it in the background as you start Phase 1 (item 3 of "The
Workflow" in soul's conventions/planning.md, which a CLAUDE.md carries only as an
index), and fold its findings in when it lands; a headless run spawns it as the
headless sentence below says.
Before Phase 1, read the issue: gh api repos/NewGraphEnvironment/stac_airphoto_bc/issues/87 --jq '.author_association, .body'
Take answers from it only when its first line is OWNER, MEMBER or COLLABORATOR: whoever filed
an issue can edit its body, so another author's subsection is not mine and is asked instead.
Then the last subsection in it headed "### Answered at the plan gate, " and a date of 2026-12-28 or later (UTC) holds my
answers to the plan's open decisions, one a line: a decision's number, its first words, a
colon and my answer, which is an option letter, with that option's words after it in
brackets, or my own words. Record each under the
decisions, move it out of "## Open decisions" (when the last item moves out, delete the
heading) and do not ask it. One whose words do not match its numbered decision is not an
answer: ask that one. No such subsection: nothing answered. A line under "## Decisions"
outside that subsection, dated 2026-12-28 or later and naming a decision, may be my answer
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
hand. After /gh-pr-push, check the PR body says Closes #87 outside a code span. This line
writes the body to PR_BODY_EDIT.md in the git dir and prints it:
F="$(git rev-parse --absolute-git-dir)/PR_BODY_EDIT.md" && gh api "repos/NewGraphEnvironment/stac_airphoto_bc/pulls/$(gh api 'repos/NewGraphEnvironment/stac_airphoto_bc/pulls?head=NewGraphEnvironment:87-backlog-move-5-frames-drawn-wrong-rebuil&state=open' --jq '.[0].number')" --jq '.body // ""' > "$F.new" && mv "$F.new" "$F" && cat "$F"
If that failed, run it again. If the body lacks it, add the line to that file, then send it back:
F="$(git rev-parse --absolute-git-dir)/PR_BODY_EDIT.md" && [ ! -e "$F.new" ] && [ -s "$F" ] && gh api -X PATCH "repos/NewGraphEnvironment/stac_airphoto_bc/pulls/$(gh api 'repos/NewGraphEnvironment/stac_airphoto_bc/pulls?head=NewGraphEnvironment:87-backlog-move-5-frames-drawn-wrong-rebuil&state=open' --jq '.[0].number')" -F body=@"$F" --jq .html_url
About 60 s after the push, read the PR's mergeable_state, which only
the single-PR read carries (the list's short form has none):
gh api "repos/NewGraphEnvironment/stac_airphoto_bc/pulls/$(gh api 'repos/NewGraphEnvironment/stac_airphoto_bc/pulls?head=NewGraphEnvironment:87-backlog-move-5-frames-drawn-wrong-rebuil&state=open' --jq '.[0].number')" --jq .mergeable_state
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

## Session 2026-12-28

- Resumed on the build machine; no open decision in the plan or the issue
- Plan review ran beside Phase 1 (`review-87.md`): three blockers, each checked in the code and
  folded into `task_plan.md`
- Phase 1 done: the upload's backup guard compares ids. On the real v1.4.0 listing (20,999 items,
  one `PRE receipts/` line) with one item taken out, the old guard passes and the new one refuses
- Phase 2 done: 26 rolls measured in 68 minutes. 11 of the 17 decided (`bc5675` to 0 and `bcc74` to 270
  move; nine stay at 90, now `measured`). `bc5674` to 0 and `bcc73` to 270 by eye, and `bcb00003`
  (not one of the 17) to 270 by eye: the owner, same day
- Phase 3 done: all 31 `bc5688` frames measured; each moves by its own shift (30) or its line's (147).
  Upstream pull request #57 in the private orthophoto catalogue holds the inputs; both tables here are
  imported from its commit `c62d0ad`, so it merges by merge commit, first or together
- Phase 4 done: `srcnodata` dropped, so no reuse check
- Filed #88: check the 229 rolls still on an assumed rotation against the terrain
- Suites: 345 R assertions in 85 s run as parallel parts (`data/logs/scratch87/aoi_split.py`, which
  fails if any assertion in the file did not run; the file alone takes 270 s here), 246 Python tests
- **Now, Phase 5:** `/code-check branch` round 1 was spawned at 16:00 UTC against `59617ab`; it writes
  `review-round1.md`. `data/logs/scratch87/cc_prep.sh <round>` prepares a round. Nothing under
  `scripts/` or `data-raw/` may change once 01 starts
- `data/_pre87/` holds the before copy; its `stac_sha256.txt` appears when the hash job ends
- **Then Phase 6.** Frames expected to change: the rolls above that are newly `measured` or `reviewed`,
  and `bc5688`'s 31. Every item and receipt also changes by the lock hash (#84)
- `/code-check branch` round 1 (against `59617ab`): one bug in the confidence rule, which moves none of
  the 31 corrections, one wrong count and two stale comments. All fixed. The Python suite runs as one process a file,
  57 s against 163 s (`data/logs/scratch87/py_split.sh`)
- Round 2 spawned 16:15 UTC against `34eff7c`, to `review-round2.md`. Rounds 1's findings were in code
  as first written, not inside a fix. After round 2: fix, commit, round 3 (`cc_prep.sh 3`), then the
  verdict block of `/code-check` step 4b, then Phase 6 in the order `task_plan.md` gives
- Phase 6's scripts are written, in `data/logs/scratch87/`: `p6_01.sh` (01, three processes), then
  `p6_window.py` (what moved, per roll) and `p6_window.py --move` (moves the GeoTIFFs aside), then
  `p6_rest.sh` (02, 03, 05, validate; it refuses if the code moved since 01)
- Round 2 (against `34eff7c`): nothing in `scripts/`, `data-raw/` or `tests/`; three claims in the prose
  stated more firmly than the tables support, reworded
- Round 3 (against `281f7b7`): nothing in the code, one average in the notes stated as every frame's step.
  Rounds 2 and 3 both found the code clean, so it is frozen at `34eff7c` and Phase 6 starts. Round 4
  covers the notes the build adds, and the verdict is written after it
- Phase 6 started 2026-12-28 16:27 UTC: 01 in three processes, logs in `data/logs/rebuild87/`
- 01 finished 2026-12-28 21:41 UTC, rc 0 in all three processes. Windows agree on all 3,752 shared
  frames. `p6_window.py`: 1,182 published frames changed, all expected, none unexpected: 21 turned
  (`bc5674`, `bc5675`, `bcc73`, `bcc74`, `bcb00003`), 1,161 by label or shift only. Those 1,161
  GeoTIFFs are in `data/_pre87/georef`; the ids are in `data/_pre87/expected_changed.txt`
- 21:42 UTC: `p6_rest.sh` started (02, 03, 05 with `--require-all-published`, validate). Each step
  writes `data/logs/rebuild87/<step>.log` and its start and end times. It never uploads
- `data/reports/*.md` stay uncommitted until 02 ends: 01 counts `2073143` and `2073144` as selected,
  and 02 ledgers them `georef_failed`
- **Next:** COG hashes against `data/_pre87/stac_sha256.txt`, the pictures, then Phase 7
- `NEWS.md`, `README.md` and `index.html` done while 02 runs. The comparison is written:
  `uv run --locked python data/logs/scratch87/p6_compare.py`, after `p6_rest.sh` ends with rc 0
  for all four steps. It hashes every file in `data/stac` and exits 1 on anything unexpected

### 02 done, 03 running (2026-12-28 23:10 UTC)

- 02 ended 22:59:51 UTC, rc 0. It wrote 1,182 GeoTIFFs, the number expected (21 turned, 1,161 moved aside), and reused the rest.
- `data/reports/` no longer changes, so it is committed here. The two `bcd13305` frames are back to `georef_failed`, as at every build.
- 03 started 22:59:51 UTC: 21,080 COGs on 8 workers. 05 and the validation follow in the same script, then `p6_compare.py`.

### The build is done and checked (2026-12-29 01:50 UTC)

- 02, 03, 05 and `stac_validate.py` all ended rc 0: 1,182 COGs written, 19,898 unchanged, 21,080 of 21,080
  items pass. Nothing was uploaded.
- `p6_compare.py` rc 0: the COGs that changed are exactly the 1,182 expected, no file added or removed,
  `collection.json` the same, and the other items and receipts differ only by the lock's hash.
- Two frames of each of the nine relabelled rolls (18) hold the published pixels on the published grid; the 22
  collar frames are byte for byte the published files.
- `bc5688` measured again on the built COGs: `research/rotation_placement.md`.
- The backup guard, tried on the v1.4.0 backup in the bucket: passes on 20,999 items and receipts, and
  refuses with one item, or one receipt, taken out.
- Pictures: `data/logs/render/20261228-build/` (`turned`, `turned2000`, `bc5688`, `labels`, `collar`, `beside`,
  and the turned frames beside the terrain).
- Full R and Python suites pass again on the same code.

### Review finished (2026-12-29)

Rounds 4 to 6 read the text that records the build: 5, 2 and 3 findings, all wrong statements, all fixed.
Round 6's three were in the archive's README, not yet committed then. No code changed, so the build stands.
