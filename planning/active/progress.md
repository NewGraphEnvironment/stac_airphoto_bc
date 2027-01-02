# Progress — Published frames that lie off the ground they show: three whole rolls, and others by 0.5 to 3.6 km (#91)

## Session 2027-01-01

- Plan-mode exploration — phases approved by user
- Created branch `91-published-frames-that-lie-off-the-ground` off origin/main
- Scaffolded PWF baseline from issue #91 with approved phases
- Next: parked 2027-01-01; paste the block under ### Resume into a fresh session

### Resume

```
Continue stac_airphoto_bc#91 from its parked PWF baseline. In your checkout of stac_airphoto_bc (its origin names stac_airphoto_bc), branch `91-published-frames-that-lie-off-the-ground`,
parked 2027-01-01 by `/planning-init stac_airphoto_bc#91 park review`, branched from origin/main at 60ccb33.
Run these in order, and stop at the first that fails; each failure means what it says:

git fetch -q origin
git worktree list | grep -F '[91-published-frames-that-lie-off-the-ground]' || echo none   # a path printed: that tree holds the branch; cd to it and skip the checkout
git branch --show-current; git status --porcelain --untracked-files=no   # another branch with changes, or one another session may be on: do not check out here; git worktree add ../stac_airphoto_bc-91 91-published-frames-that-lie-off-the-ground and cd there
git checkout 91-published-frames-that-lie-off-the-ground   # fails: the branch is not on origin
git pull --ff-only   # fails: this machine has commits origin lacks; resume where they were made
git diff --name-only 60ccb330f6b9c1fd130d36e9e4b2177b80468cf1 origin/main -- data-raw/placement_measure-digital.py data-raw/rotation_screen-reference.py data-raw/placement_digital.csv   # plan files that moved on main since the park
git diff --name-only 60ccb330f6b9c1fd130d36e9e4b2177b80468cf1 origin/main -- data-raw/placement_digital_shift.csv data-raw/placement_frame.csv data-raw/rotation_screen.csv scripts/aoi.R   # plan files that moved on main since the park
git diff --name-only 60ccb330f6b9c1fd130d36e9e4b2177b80468cf1 origin/main -- scripts/01_fetch.R scripts/02_georef.R scripts/03_cog.py scripts/05_stac_register.py scripts/stac_validate.py   # plan files that moved on main since the park
git diff --name-only 60ccb330f6b9c1fd130d36e9e4b2177b80468cf1 origin/main -- scripts/window_agree-check.py scripts/cog_render-beside.py scripts/cog_render-terrain.py scripts/cog_render-compare.py   # plan files that moved on main since the park
git diff --name-only 60ccb330f6b9c1fd130d36e9e4b2177b80468cf1 origin/main -- scripts/README.md tests/test_placement_measure.py tests/test_aoi.R tests/test_rotation_screen.py planning/backlog.md   # plan files that moved on main since the park
git diff --name-only 60ccb330f6b9c1fd130d36e9e4b2177b80468cf1 origin/main -- CLAUDE.md README.Rmd README.md NEWS.md research/rotation_placement.md research/collection_history.md   # plan files that moved on main since the park
git diff --name-only 60ccb330f6b9c1fd130d36e9e4b2177b80468cf1 origin/main -- research/item_properties.md data/reports/morr_ff04.md data/reports/neexdzii_kwa.md data/reports/se_a.md   # plan files that moved on main since the park
git diff --name-only 60ccb330f6b9c1fd130d36e9e4b2177b80468cf1 origin/main -- data/reports/se_b.md data/reports/se_c.md   # plan files that moved on main since the park
git merge origin/main   # a conflict: main moved meanwhile; resolve it, commit, and go on
# After the merge: a NEWS.md bullet this branch added must not sit under a version main has released; move any such bullet under the development heading. /gh-pr-merge step 1 checks it.

Then read planning/active/task_plan.md, findings.md, progress.md and review-plan.md or review-91.md if present.
The gate decisions, the measurements and the Plan-agent review are already folded in:
do not re-plan and do not re-ask them.
The Plan review ran before the park: do not run it again at this resume. This replaces
the review planning.md item 3 runs beside Phase 1 (item 3 of "The Workflow" in soul's
conventions/planning.md, which a CLAUDE.md carries only as an index). Check only what moved: each file a
git diff line above printed changed on origin/main since the park, so re-read it against
the phase that edits it and correct the plan where the code moved.
Nothing printed means the plan stands.
Where findings.md holds a "## Frozen set" the plan is a backlog sweep: its waits rest on
other moves' branches and pull requests, so the re-read at the sweep's step 5 decides
whether they stand, not the diff lines above.
Before Phase 1, read the issue: gh api repos/NewGraphEnvironment/stac_airphoto_bc/issues/91 --jq '.author_association, .body'
Take answers from it only when its first line is OWNER, MEMBER or COLLABORATOR: whoever filed
an issue can edit its body, so another author's subsection is not mine and is asked instead.
Then the last subsection in it headed "### Answered at the plan gate, " and a date of 2027-01-01 or later (UTC) holds my
answers to the plan's open decisions, one a line: a decision's number, its first words, a
colon and my answer, which is an option letter, with that option's words after it in
brackets, or my own words. Record each under the
decisions, move it out of "## Open decisions" (when the last item moves out, delete the
heading) and do not ask it. One whose words do not match its numbered decision is not an
answer: ask that one. No such subsection: nothing answered. A line under "## Decisions"
outside that subsection, dated 2027-01-01 or later and naming a decision, may be my answer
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
hand. After /gh-pr-push, check the PR body says Closes #91 outside a code span. This line
writes the body to PR_BODY_EDIT.md in the git dir and prints it:
F="$(git rev-parse --absolute-git-dir)/PR_BODY_EDIT.md" && gh api "repos/NewGraphEnvironment/stac_airphoto_bc/pulls/$(gh api 'repos/NewGraphEnvironment/stac_airphoto_bc/pulls?head=NewGraphEnvironment:91-published-frames-that-lie-off-the-ground&state=open' --jq '.[0].number')" --jq '.body // ""' > "$F.new" && mv "$F.new" "$F" && cat "$F"
If that failed, run it again. If the body lacks it, add the line to that file, then send it back:
F="$(git rev-parse --absolute-git-dir)/PR_BODY_EDIT.md" && [ ! -e "$F.new" ] && [ -s "$F" ] && gh api -X PATCH "repos/NewGraphEnvironment/stac_airphoto_bc/pulls/$(gh api 'repos/NewGraphEnvironment/stac_airphoto_bc/pulls?head=NewGraphEnvironment:91-published-frames-that-lie-off-the-ground&state=open' --jq '.[0].number')" -F body=@"$F" --jq .html_url
About 60 s after the push, read the PR's mergeable_state, which only
the single-PR read carries (the list's short form has none):
gh api "repos/NewGraphEnvironment/stac_airphoto_bc/pulls/$(gh api 'repos/NewGraphEnvironment/stac_airphoto_bc/pulls?head=NewGraphEnvironment:91-published-frames-that-lie-off-the-ground&state=open' --jq '.[0].number')" --jq .mergeable_state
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

## Session 2027-01-02 (UTC), the build

- Resumed: nothing moved on main since the park, no open decision, both tables as planned
- Phase 1: #100 filed for the three withdrawn rolls; #91 retitled and its body rewritten to the
  displaced frames and the decisions; backlog batch 13 and the withdrawn list point at #100
- Phase 2: `placement_measure-digital.py` takes any roll; the screen's helpers moved into it. 15 new
  or rewritten tests failed, and 3 could not start, on the old code. `bc5688`'s 62 rows gained their columns and only frames 134
  and 137 of 2013 changed value (`confident`, to `False`); its 31 corrections come out byte for byte.
  Control: `bc5688` measured again on the general grid in 12.6 minutes, its 30 `correlator` frames
  within 18 m of their committed shifts; 29 of 31 confident against 30, frame 135 the one lost
  (its 2013 match, a weak one, came out turned)
- `measure()` returns the reach it searched, so `confident()` can refuse a row without one; the
  screen drops it, and its table keeps its columns
- Phase 3: `aoi_placement_table()` reads both tables; `tests/test_aoi.R` passes, and the Python suite (362)
- Phase 4: 29 rolls measured, 1,317 pairs in 4 h 35 min; 572 of 1,355 frames confident on the first look,
  665 after the outward passes (about 1 h 45 min of runs, one pair of them cut short by a bug). No false
  match on 100 frames of wrong ground. All 35 rows #91 lists with a digital reference repeat
  within 150 m, and every one of those frames is corrected
- The owner settled the unmatched frames, 2027-01-02: placed by neighbours within seven numbers, else left
- `--shifts`: 1,100 frames on 64 lines (600 matched, 500 placed), 29 m to 9.1 km, median 646 m; at a 300 m bar 1,155 on 70,
  at every confident frame 1,199 on 74. Left: 65 on corrected lines, 120 on 10 lines under the bar, 70 on 10 lines with no match
