#!/bin/zsh
# Tests bin/herdr-move against a fake Herdr socket (a small Python server in a temp $HOME).
# No real Herdr is touched: the helper talks to $HOME/.config/herdr/[sessions/<name>/]herdr.sock only.
set -u
REPO=${0:A:h:h}
fails=0
pass(){ print -- "PASS $1"; }
fail(){ print -- "FAIL $1"; fails=$((fails+1)); }
check(){ local name=$1; shift; if "$@"; then pass "$name"; else fail "$name"; fi; }

H=$(mktemp -d /tmp/hm.XXXXXX)   # short path: unix sockets are limited to ~100 characters
mkdir -p $H/.config/herdr/sessions/work
trap 'kill $srv1 $srv2 2>/dev/null; rm -rf "$H"' EXIT
fake=$H/fake.py
cat > $fake <<'PY'
import json, os, socketserver, sys
path, log = sys.argv[1], sys.argv[2]
order = [("w1", "alpha"), ("w2", "beta"), ("w3", "gamma")]
class H(socketserver.StreamRequestHandler):
    def handle(self):
        global order
        req = json.loads(self.rfile.readline()); m, p = req["method"], req["params"]
        open(log, "a").write(json.dumps([m, p]) + "\n")
        if m == "workspace.move":
            if p["workspace_id"] not in dict(order): out = {"error": {"message": "no such workspace"}}
            else:
                item = (p["workspace_id"], dict(order)[p["workspace_id"]])
                order = [o for o in order if o[0] != item[0]]; order.insert(p["insert_index"], item); out = None
        elif m == "workspace.move_block":
            ids = p["workspace_ids"]; moved = [o for i in ids for o in order if o[0] == i]
            rest = [o for o in order if o[0] not in ids]
            at = len(rest) if p["before_workspace_id"] is None else [o[0] for o in rest].index(p["before_workspace_id"])
            order = rest[:at] + moved + rest[at:]; out = None
        else: out = None
        if out is None: out = {"result": {"type": "workspace_list", "workspaces": [{"workspace_id": i, "label": l} for i, l in order]}}
        out["id"] = req["id"]; self.wfile.write((json.dumps(out) + "\n").encode())
class S(socketserver.UnixStreamServer): pass
S(path, H).serve_forever()
PY
python3 -I $fake $H/.config/herdr/herdr.sock $H/default.log & srv1=$!
python3 -I $fake $H/.config/herdr/sessions/work/herdr.sock $H/work.log & srv2=$!
for i in {1..20}; do [[ -S $H/.config/herdr/herdr.sock && -S $H/.config/herdr/sessions/work/herdr.sock ]] && break; sleep 0.2; done

SESS=   # the session the helper sees as $HERDR_SESSION (empty = default)
mv_(){ env -i HOME=$H PATH=/usr/bin:/bin HERDR_SESSION=$SESS /usr/bin/env python3 -I $REPO/bin/herdr-move "$@" 2>&1; }

out=$(mv_);                                   check "list shows the order" test "$out" = $'0 w1 alpha\n1 w2 beta\n2 w3 gamma'
out=$(mv_ gamma 0);                           check "move by label: gamma to the top" test "${out%%$'\n'*}" = "0 w3 gamma"
check "move sends workspace.move {id, insert_index}" grep -q '\["workspace.move", {"workspace_id": "w3", "insert_index": 0}\]' $H/default.log
out=$(mv_ w1 2);                              check "move by id: alpha to index 2" test "${out##*$'\n'}" = "2 w1 alpha"
out=$(mv_ --block beta alpha --before gamma); check "block: beta, alpha in front of gamma" test "$out" = $'0 w2 beta\n1 w1 alpha\n2 w3 gamma'
check "block sends before_workspace_id" grep -q '"before_workspace_id": "w3"' $H/default.log
out=$(mv_ --block gamma);                     check "block without --before goes to the end" test "${out##*$'\n'}" = "2 w3 gamma"
check "block without --before sends null" grep -q '"before_workspace_id": null' $H/default.log
out=$(mv_ nope 0); rc=$?;                     check "unknown space: clear error, nothing sent" test $rc -ne 0 -a "$out" = "herdr-move: no space called 'nope'; use the id (herdr-move lists them)"
out=$(mv_ --session work gamma 0);            check "--session picks the named session's socket" grep -q '"workspace_id": "w3"' $H/work.log
SESS=work; out=$(mv_);                        check "HERDR_SESSION picks the named session" grep -q workspace.list $H/work.log; SESS=
out=$(mv_ --session absent 2>&1); rc=$?;     check "no server: says which socket, exits non-zero" test $rc -ne 0 -a -n "$(print -r -- $out | grep 'cannot reach .*/sessions/absent/herdr.sock')"
mv_ --help >/dev/null; check "--help exits 0" test $? -eq 0
out=$(mv_ gamma); rc=$?;                      check "wrong usage: exits 2" test $rc -eq 2

print -- "---"
(( fails == 0 )) && { print "test_move: all passed"; exit 0; } || { print "test_move: $fails failed"; exit 1; }
