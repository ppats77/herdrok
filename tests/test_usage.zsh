#!/bin/zsh
# Tests bin/claude-statusline and bin/herdr-usage against a fake $HOME. Nothing real is touched.
set -u
REPO=${0:A:h:h}
fails=0
pass(){ print -- "PASS $1"; }
fail(){ print -- "FAIL $1"; fails=$((fails+1)); }
check(){ local name=$1; shift; if "$@"; then pass "$name"; else fail "$name"; fi; }

now=$(date +%s); later=$((now + 86400)); earlier=$((now - 3600))
newhome(){ T=$(mktemp -d); H=$T/home; mkdir -p $H $T/state; : > $T/log; }
sl(){ print -r -- "$1" | env -i HOME=$H PATH=/usr/bin:/bin $REPO/bin/claude-statusline 2>$T/err; }
usage(){ env -i HOME=$H PATH=/usr/bin:/bin HERDR_USAGE_CURL=$REPO/tests/stubs-usage/curl STUB_LOG=$T/log \
  STUB_STATE=$T/state ${=GROK_ENV:-} $REPO/bin/herdr-usage 2>$T/err; }
grokauth(){ mkdir -p $H/.grok; print -r -- '{"https://auth.x.ai::supergrok":{"key":"SECRET-TOKEN-123","expires_at":"'${1:-2099-01-01T00:00:00Z}'"}}' > $H/.grok/auth.json; }
codexlog(){ # codexlog <day dir> <file> <used_percent> <resets_at> [window_minutes]
  mkdir -p $H/.codex/sessions/$1
  print -r -- '{"type":"event_msg","payload":{"type":"token_count","rate_limits":{"limit_id":"codex","primary":{"used_percent":'$3',"window_minutes":'${5:-10080}',"resets_at":'$4'},"secondary":null,"plan_type":"prolite"}}}' >> $H/.codex/sessions/$1/$2
}
CL='{"model":{"display_name":"Opus 5.5"},"rate_limits":{"five_hour":{"used_percentage":8,"resets_at":'$later'},"seven_day":{"used_percentage":23.4,"resets_at":'$later'}}}'

# --- Claude status line: shows usage, saves it for Herdr ---
newhome; out=$(sl "$CL")
check "statusline: shows the model" test "${out#*Opus 5.5}" != "$out"
check "statusline: shows 5h usage" test "${out#*5h 8%}" != "$out"
check "statusline: shows weekly usage" test "${out#*wk 23%}" != "$out"
check "statusline: saves the numbers" test -s $H/.cache/herdrok/claude-usage.json
check "statusline: no errors" test ! -s $T/err
newhome; out=$(sl '{"model":{"display_name":"Opus 5.5"}}')
check "statusline without rate_limits (API key): model only" test "$out" = "Opus 5.5"
check "statusline without rate_limits: saves nothing" test ! -e $H/.cache/herdrok/claude-usage.json
newhome; out=$(sl 'not json'); rc=$?
check "statusline: bad input never fails" test $rc -eq 0
newhome; out=$(sl '{"model":{"display_name":"Opus 5.5"},"rate_limits":{"seven_day":{"used_percentage":40,"resets_at":"2099-01-01T00:00:00Z"}}}')
check "statusline: ISO reset times work" test "${out#*wk 40%}" != "$out"

# --- herdr-usage: one line for Herdr's tab bar ---
newhome; sl "$CL" >/dev/null; codexlog 2026/11/20 old.jsonl 50 $later; touch -t 202611200000 $H/.codex/sessions/2026/11/20/old.jsonl
codexlog 2026/11/22 new.jsonl 2.0 $later; codexlog 2026/11/22 new.jsonl 12.6 $later
out=$(usage); rc=$?
check "usage: claude weekly and 5h, then codex (got: $out)" test "$out" = "Claude wk 23% · 5h 8%  │  Codex wk 13%"
check "usage: exit 0" test $rc -eq 0
check "usage: no errors" test ! -s $T/err

newhome; codexlog 2026/11/22 a.jsonl 70 $earlier
check "usage: a passed reset counts as 0% (got: $(usage))" test "$(usage)" = "Codex wk 0%"
newhome; codexlog 2026/11/22 a.jsonl 30 $later 300
check "usage: a 5-hour codex window is labelled 5h (got: $(usage))" test "$(usage)" = "Codex 5h 30%"

newhome; mkdir -p $H/.cache/herdrok
print -r -- '{"saved_at":'$((now - 2*86400))',"rate_limits":{"seven_day":{"used_percentage":23,"resets_at":'$later'}}}' > $H/.cache/herdrok/claude-usage.json
check "usage: old Claude numbers show their age (got: $(usage))" test "$(usage)" = "Claude wk 23% (2d)"

newhome
check "usage: nothing known -> empty line" test -z "$(usage)"
check "usage: nothing known -> exit 0" usage

newhome; mkdir -p $H/.cache/herdrok; print 'garbage' > $H/.cache/herdrok/claude-usage.json; codexlog 2026/11/22 a.jsonl 5 $later
check "usage: broken Claude file is skipped (got: $(usage))" test "$(usage)" = "Codex wk 5%"

# --- Grok: billing server, asked with the saved login (method from speardragon/herdr-status-ui-bar) ---
newhome; grokauth; out=$(usage)
check "grok: credit usage shown (got: $out)" test "$out" = "Grok 8%"
check "grok: asks Grok's billing server" grep -q 'cli-chat-proxy.grok.com/v1/billing' $T/state/curl-stdin
check "grok: token never on the command line" test -z "$(grep SECRET-TOKEN $T/log)"
check "grok: token sent in the config on stdin" grep -q 'Authorization: Bearer SECRET-TOKEN-123' $T/state/curl-stdin
check "grok: token not stored in the cache" test -z "$(grep -r SECRET-TOKEN $H/.cache 2>/dev/null)"
check "grok: cache is private (600)" test "$(stat -f %Lp $H/.cache/herdrok/grok-usage.json)" = 600
: > $T/log; out=$(usage)
check "grok: asked at most every 5 minutes" test -z "$(grep '^curl' $T/log)"
check "grok: fresh cache still shown (got: $out)" test "$out" = "Grok 8%"
newhome; grokauth; GROK_ENV="STUB_GROK_BODY={\"onDemandUsed\":{\"val\":5},\"onDemandCap\":{\"val\":20}}" usage >/dev/null
check "grok: used/cap form understood (got: $(GROK_ENV= usage))" test "$(usage)" = "Grok 25%"
newhome; grokauth; GROK_ENV="STUB_GROK_FAIL=1" usage >/dev/null
check "grok: unreachable and nothing cached -> nothing shown" test -z "$(GROK_ENV=STUB_GROK_FAIL=1 usage)"
newhome; grokauth; mkdir -p $H/.cache/herdrok
print -r -- '{"fetched_at":'$((now - 3*86400))',"attempted_at":'$((now - 3600))',"used_percent":40}' > $H/.cache/herdrok/grok-usage.json
check "grok: unreachable -> last value with its age (got: $(GROK_ENV=STUB_GROK_FAIL=1 usage))" test "$(GROK_ENV=STUB_GROK_FAIL=1 usage)" = "Grok 40% (3d)"
newhome; grokauth 2020-01-01T00:00:00Z; out=$(usage)
check "grok: expired login -> no request, nothing shown" test -z "$out" -a -z "$(grep '^curl' $T/log)"
newhome; out=$(usage)
check "grok: not logged in -> no request" test -z "$(grep '^curl' $T/log)"
newhome; sl "$CL" >/dev/null; codexlog 2026/11/22 a.jsonl 1 $later; grokauth
check "all three in order (got: $(usage))" test "$(usage)" = "Claude wk 23% · 5h 8%  │  Codex wk 1%  │  Grok 8%"

print -- "---"
(( fails == 0 )) && { print "test_usage: all passed"; exit 0; } || { print "test_usage: $fails failed"; exit 1; }
