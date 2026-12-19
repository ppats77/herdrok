#!/bin/zsh
# Tests bin/herdr-sidebar against fake Herdr sockets (a small Python server in a temp $HOME).
# No real Herdr is touched.
set -u
REPO=${0:A:h:h}
fails=0
pass(){ print -- "PASS $1"; }
fail(){ print -- "FAIL $1"; fails=$((fails+1)); }
check(){ local name=$1; shift; if "$@"; then pass "$name"; else fail "$name"; fi; }

H=$(mktemp -d /tmp/hsb.XXXXXX)   # short path: unix sockets are limited to ~100 characters
mkdir -p $H/.config/herdr/sessions/work $H/.config/herdr/sessions/gone
python3 -I -c 'import socket,sys; s=socket.socket(socket.AF_UNIX); s.bind(sys.argv[1]); s.close()' $H/.config/herdr/sessions/gone/herdr.sock   # a stopped session leaves its socket behind
trap 'kill $srv 2>/dev/null; rm -rf "$H"' EXIT
cat > $H/fake.py <<'PY'
import json, socketserver, sys
path, state_file, log = sys.argv[1:4]
class H(socketserver.StreamRequestHandler):
    def handle(self):
        st = json.load(open(state_file))
        req = json.loads(self.rfile.readline()); m, p = req["method"], req["params"]
        open(log, "a").write(json.dumps([m, p], ensure_ascii=False) + "\n")
        if m == "pane.list": res = {"panes": st["panes"]}
        elif m == "workspace.list": res = {"workspaces": st["workspaces"]}
        elif m == "agent.list": res = {"agents": st["agents"]}
        elif m == "pane.report_metadata":
            for q in st["panes"]:
                if q["pane_id"] == p["pane_id"]:
                    if "display_agent" in p: q["display_agent"] = p["display_agent"]
                    if p.get("clear_display_agent"): q["display_agent"] = None
                    for k, v in p.get("tokens", {}).items():
                        q.setdefault("tokens", {})[k] = v
            json.dump(st, open(state_file, "w"), ensure_ascii=False); res = {}
        out = {"id": req["id"], "result": res}
        self.wfile.write((json.dumps(out, ensure_ascii=False) + "\n").encode())
socketserver.UnixStreamServer(path, H).serve_forever()
PY
S=$H/state.json; L=$H/log
cat > $S <<'JSON'
{"workspaces": [{"workspace_id": "w1", "label": "API menu"}, {"workspace_id": "w2", "label": "ØRG Intranet"}],
 "agents": [{"pane_id": "w1:p3", "name": "codex-745"}],
 "panes": [
  {"pane_id": "w1:p1", "workspace_id": "w1", "agent": "claude", "display_agent": null},
  {"pane_id": "w1:p2", "workspace_id": "w1", "agent": "codex", "display_agent": "↳ codex review"},
  {"pane_id": "w1:p3", "workspace_id": "w1", "agent": "codex", "display_agent": null},
  {"pane_id": "w1:p4", "workspace_id": "w1", "agent": "grok", "display_agent": null},
  {"pane_id": "w2:p1", "workspace_id": "w2", "agent": "codex", "display_agent": null},
  {"pane_id": "w2:p2", "workspace_id": "w2", "agent": null, "display_agent": null}]}
JSON
python3 -I $H/fake.py $H/.config/herdr/sessions/work/herdr.sock $S $L & srv=$!
for i in {1..20}; do [[ -S $H/.config/herdr/sessions/work/herdr.sock ]] && break; sleep 0.2; done
sb(){ env -i HOME=$H PATH=/usr/bin:/bin /usr/bin/env python3 -I $REPO/bin/herdr-sidebar "$@" 2>$H/err; }
pane(){ python3 -I -c 'import json,sys
for p in json.load(open(sys.argv[1]))["panes"]:
  if p["pane_id"]==sys.argv[2]: print(p.get(sys.argv[3]) if sys.argv[3]!="space" else (p.get("tokens") or {}).get("space"))' $S $1 $2; }
B=$'⠀⠀'

sb --once; rc=$?
check "one pass exits 0 (a dead socket file is skipped)" test $rc -eq 0
check "no errors printed" test ! -s $H/err
check "reviewer label indented under its Claude" test "$(pane w1:p2 display_agent)" = "${B}↳ codex review"
check "named worker gets an arrow and its name" test "$(pane w1:p3 display_agent)" = "${B}↳ codex-745"
check "unnamed helper gets an arrow and its kind" test "$(pane w1:p4 display_agent)" = "${B}↳ grok"
check "lone codex gets its space name" test "$(pane w2:p1 space)" = "ØRG Intranet"
check "lone codex keeps no arrow" test "$(pane w2:p1 display_agent)" = "None"
check "Claude untouched" test -z "$(grep '"w1:p1"' $L | grep report_metadata)"
check "pane without agent untouched" test -z "$(grep '"w2:p2"' $L | grep report_metadata)"
check "reports under source herdrok.sidebar" test -z "$(grep report_metadata $L | grep -v '"source": "herdrok.sidebar"')"

: > $L; sb --once
check "second pass changes nothing" test -z "$(grep report_metadata $L)"

# a space renamed: the lone agent follows
python3 -I -c 'import json,sys; s=json.load(open(sys.argv[1])); s["workspaces"][1]["label"]="ØRG Intranet 2"; json.dump(s,open(sys.argv[1],"w"))' $S
sb --once
check "rename followed" test "$(pane w2:p1 space)" = "ØRG Intranet 2"

# the Claude leaves: its helpers run the space alone now
python3 -I -c 'import json,sys; s=json.load(open(sys.argv[1])); s["panes"]=[p for p in s["panes"] if p["pane_id"]!="w1:p1"]; json.dump(s,open(sys.argv[1],"w"))' $S
sb --once
check "helper without Claude: arrow label cleared" test "$(pane w1:p3 display_agent)" = "None"
check "helper without Claude: space name shown" test "$(pane w1:p3 space)" = "API menu"

# a Claude arrives in the lone agent's space
python3 -I -c 'import json,sys; s=json.load(open(sys.argv[1])); s["panes"].append({"pane_id":"w2:p3","workspace_id":"w2","agent":"claude","display_agent":None}); json.dump(s,open(sys.argv[1],"w"))' $S
sb --once
check "Claude joins: space token cleared" test "$(pane w2:p1 space)" = "None"
check "Claude joins: arrow label set" test "$(pane w2:p1 display_agent)" = "${B}↳ codex"

sb --help >/dev/null; check "--help exits 0" test $? -eq 0
sb --bogus >/dev/null; check "unknown option exits 2" test $? -eq 2

print -- "---"
(( fails == 0 )) && { print "test_sidebar: all passed"; exit 0; } || { print "test_sidebar: $fails failed"; exit 1; }
