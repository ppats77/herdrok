#!/bin/zsh
# Feeds Vibe hook payloads to bin/herdr-vibe-hook with a stub herdr. Nothing real is touched.
set -u
REPO=${0:A:h:h}
HOOK=$REPO/bin/herdr-vibe-hook
fails=0
pass(){ print -- "PASS $1"; }
fail(){ print -- "FAIL $1"; fails=$((fails+1)); }
check(){ local name=$1; shift; if "$@"; then pass "$name"; else fail "$name"; fi; }
T=$(mktemp -d); export STUB_LOG=$T/log STUB_STATE=$T

# run <payload json> [env...]: runs the hook inside a fake Herdr pane, captures stdout and exit code
run(){ local p=$1; shift; : > $STUB_LOG
  print -r -- "$p" | env -i PATH=$REPO/tests/stubs:/usr/bin:/bin STUB_LOG=$STUB_LOG STUB_STATE=$STUB_STATE \
    HERDR_ENV=1 HERDR_PANE_ID=w1:p2 "$@" $HOOK > $T/stdout 2> $T/stderr; rc=$?; }
last(){ grep '^herdr' $STUB_LOG | tail -1; }
quiet(){ test ! -s $T/stdout; }
base='"session_id":"sess-123","parent_session_id":null,"cwd":"/tmp","transcript_path":"/tmp/t.jsonl"'

run "{\"hook_event_name\":\"session_start\",$base,\"source\":\"startup\"}"
check "session_start: exit 0, no stdout" test $rc -eq 0 -a ! -s $T/stdout
check "session_start: idle + session id + resume command" \
  grep -qE '^herdr\[default\] pane report-agent --source herdrok\.vibe --agent vibe --state idle --seq [0-9]+ --agent-session-id sess-123 w1:p2 -- vibe --resume sess-123$' $STUB_LOG

run "{\"hook_event_name\":\"pre_agent\",$base,\"prompt\":\"hi\"}"
check "pre_agent: working" grep -qE 'report-agent .* --state working .* w1:p2$' $STUB_LOG
check "pre_agent: no stdout (cannot change the prompt)" quiet

run "{\"hook_event_name\":\"notification\",$base,\"notification_type\":\"approval_requested\",\"message\":\"Vibe needs your approval to run file_system.bash\"}"
check "approval: blocked with message" grep -qE 'report-agent .* --state blocked .*--message Vibe needs your approval to run file_system\.bash' $STUB_LOG
run "{\"hook_event_name\":\"notification\",$base,\"notification_type\":\"question_asked\",\"message\":\"Which file?\"}"
check "question: blocked" grep -qE 'report-agent .* --state blocked ' $STUB_LOG
run "{\"hook_event_name\":\"notification\",$base,\"notification_type\":\"turn_completed\"}"
check "turn_completed: idle" grep -qE 'report-agent .* --state idle ' $STUB_LOG
run "{\"hook_event_name\":\"notification\",$base,\"notification_type\":\"turn_failed\"}"
check "turn_failed: idle" grep -qE 'report-agent .* --state idle ' $STUB_LOG
run "{\"hook_event_name\":\"post_agent\",$base,\"agent_name\":\"accept-edits\"}"
check "post_agent: idle" grep -qE 'report-agent .* --state idle ' $STUB_LOG

run "{\"hook_event_name\":\"session_end\",$base,\"reason\":\"exit\"}"
check "session_end: release" grep -qE '^herdr\[default\] pane release-agent --source herdrok\.vibe --agent vibe --seq [0-9]+ w1:p2$' $STUB_LOG

run '{"hook_event_name":"pre_agent","session_id":"sub-1","parent_session_id":"sess-123","cwd":"/tmp"}'
check "subagent: ignored" test -z "$(last)"

: > $STUB_LOG; print -r -- "{\"hook_event_name\":\"pre_agent\",$base}" | env -i PATH=$REPO/tests/stubs:/usr/bin:/bin STUB_LOG=$STUB_LOG $HOOK > $T/stdout; rc=$?
check "outside Herdr: no call, exit 0" test $rc -eq 0 -a -z "$(last)"

run 'this is not json'
check "garbage input: exit 0, no stdout, no call" test $rc -eq 0 -a ! -s $T/stdout -a -z "$(last)"
run "{\"hook_event_name\":\"pre_tool\",$base,\"tool_name\":\"file_system.bash\"}"
check "unrelated event: no call" test -z "$(last)"

run "{\"hook_event_name\":\"pre_agent\",$base}" HERDR_FAIL=1
check "herdr failing: still exit 0, no stdout" test $rc -eq 0 -a ! -s $T/stdout

# seq must increase so Herdr orders reports that race (notification hooks run in the background)
run "{\"hook_event_name\":\"pre_agent\",$base}"; s1=$(sed -n 's/.*--seq \([0-9]*\).*/\1/p' $STUB_LOG)
run "{\"hook_event_name\":\"post_agent\",$base}"; s2=$(sed -n 's/.*--seq \([0-9]*\).*/\1/p' $STUB_LOG)
check "seq increases ($s1 < $s2)" test "${s1:-0}" -lt "${s2:-0}"

rm -rf $T
print -- "---"
(( fails == 0 )) && { print "test_vibe_hook: all passed"; exit 0; } || { print "test_vibe_hook: $fails failed"; exit 1; }
