---
name: herdr-review
description: "Get a code review from another agent (codex, grok, opencode) running in a Herdr pane next to you, so the owner can watch it work. Use when the user asks for a review by codex, grok or opencode \"in herdr\", \"in a pane\", \"where I can see it\", or says /herdr-review. Requires HERDR_ENV=1."
---

# Review by another agent, in a Herdr pane

You open a narrower pane beside your own, start a reviewer agent there (codex, grok or opencode), label
it as your helper (`↳ codex review` in Herdr's sidebar), give it the review job, wait for it,
then read and check its findings. The owner can watch the reviewer work and talk to it
directly in that pane.

## 0. Preconditions

```bash
test "${HERDR_ENV:-}" = 1 || echo "not inside Herdr"
```
Not inside Herdr: say so and stop (do not control Herdr from outside).

Decide, and say in one line before starting:
- **What** is reviewed: a branch against `origin/main`, uncommitted changes, or a PR.
- **Where**: the folder that has it checked out (a worktree). The reviewer starts there.
- **Who**: `codex`, `grok`, `opencode`, or several (default: codex). Run them in parallel when asked.

Project rules come first. If the project has its own review gate (for example a review room
every PR must pass before merge), this review does not replace it.

## 1. Open a pane and start the reviewer

```bash
DIR=/path/to/worktree            # where the change is checked out
NAME=review-codex-479            # [a-z][a-z0-9_-]{0,31}, unique among live agents
# --ratio is the share YOUR pane keeps: 0.65 leaves the reviewer the narrower third
P=$(herdr pane split --current --direction right --ratio 0.65 --cwd "$DIR" \
     | python3 -c 'import json,sys; print(json.load(sys.stdin)["result"]["pane"]["pane_id"])')
sleep 1
```
codex: use the no-questions profile if it exists, else plain codex (it will ask the owner in
the pane, which shows as "needs you"):
```bash
if [ -f ~/.codex/review.config.toml ]; then
  herdr agent start "$NAME" --kind codex --pane "$P" --timeout 60000 -- -p review
else
  herdr agent start "$NAME" --kind codex --pane "$P" --timeout 60000
fi
```
grok: `herdr agent start "$NAME" --kind grok --pane "$P" --timeout 60000`

opencode: `herdr agent start "$NAME" --kind opencode --pane "$P" --timeout 60000`. It reviews with
whatever model the owner configured in opencode; a small or local model is slower and reports
more false findings, so check its list with extra care.

Then label it as your helper (herdrok's `herdr-sidebar` indents the label within a few seconds),
so the sidebar shows it under a `↳` name instead of a plain
`codex` (use `grok review` for grok, `opencode review` for opencode):
```bash
herdr pane report-metadata "$P" --source herdrok.review --display-agent "↳ codex review"
```

A second reviewer goes below the first, sharing that narrow column:
`herdr pane split "$P" --direction down --ratio 0.5 --cwd "$DIR"`, then start and label it the
same way.

## 2. Give it the job

Wait for its start screen to settle (**a prompt sent too early is lost**: seen with both
codex and grok), then send the job without waiting:

```bash
sleep 5
OUT=/tmp/herdr-review-$NAME.md; rm -f "$OUT"
herdr agent prompt "$NAME" "You are reviewing code; do not edit, stage or commit any file in this folder. \
Review <WHAT: e.g. the changes on branch fix/479-x compared to origin/main: git diff origin/main...HEAD, plus git diff for uncommitted work>. \
Context: <one or two lines: what the change is meant to do, the ticket>. \
Look for bugs, wrong behaviour, missing tests, security problems, and anything that breaks build or deploy. \
For each finding give file:line, severity (critical / important / minor), what goes wrong, and the fix. \
Write the findings as Markdown to $OUT, then reply DONE."
```
Then check it took: `herdr agent get "$NAME"` should show `working` within a few seconds. If it
is still `idle` and `herdr agent read "$NAME" --source visible` shows an empty input box, send
the same prompt once more.

## 3. Wait

A real review takes minutes, longer than one tool call may run. Wait in the background
(run_in_background) and carry on, or check now and then:
```bash
herdr agent wait "$NAME" --timeout 1800000     # returns on done, idle or blocked
```
- `blocked`: the reviewer is asking something (usually permission). Tell the owner to answer
  it in that pane; do not answer approvals for it.
- No file at `$OUT` after it finished: read its screen,
  `herdr agent read "$NAME" --source recent --lines 200`.

## 4. Use the findings

1. Read `$OUT`.
2. Check every finding against the code yourself. Reviewers are often right and sometimes
   wrong; say which findings you accept, which you reject, and why.
3. Show the owner the list. Fix only what the owner's rules allow without asking.
4. Leave the reviewer pane open: the owner may want to read it or ask it more
   (`ctrl+b x` in that pane closes it). Close it yourself only when the owner says:
   `herdr pane close "$P"`.
5. Delete `$OUT` once used.

For a second round after fixes, prompt the same agent again (`herdr agent prompt "$NAME" ...`):
it still has the first round in mind.
