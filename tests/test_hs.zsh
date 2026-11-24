#!/bin/zsh
# Tests bin/hs against a stub herdr (fake sessions and spaces). Nothing real is touched.
# hs handles sessions only: open, new, close. Spaces are made and closed inside Herdr.
set -u
REPO=${0:A:h:h}
STUBS=$REPO/tests/stubs
fails=0
pass(){ print -- "PASS $1"; }
fail(){ print -- "FAIL $1"; fails=$((fails+1)); }
check(){ local name=$1; shift; if "$@"; then pass "$name"; else fail "$name"; fi; }

setup(){ # fake home with project folders, three running sessions, studio has a "home" space
  T=$(mktemp -d); H=$T/home; mkdir -p $H/code/studioco/studio-main $H/Projects/HobbyNet $H/work $T/state
  export STUB_LOG=$T/log STUB_STATE=$T/state; : > $STUB_LOG
  print "default running\nhobby running\nstudio running" > $STUB_STATE/sessions
  print "w2 home done" > $STUB_STATE/spaces-studio
  print "w1 notes idle" > $STUB_STATE/spaces-default
  print "w1 vpn idle" > $STUB_STATE/spaces-hobby
  R=$T/repo; mkdir -p $R; rsync -a --exclude .git --exclude .superpowers "$REPO/" $R/
  C=$T/config; mkdir -p $C; print -r -- "$SESS" > $C/sessions.txt   # the owner's files ($HERDROK_CONFIG)
}
SESS=$'default ~ yes\nstudio ~/code/studioco/studio-main yes\nhobby ~/Projects/HobbyNet yes'
# hs <args...>: run from ~/work, outside Herdr, without fzf on PATH (numbered menu)
hs(){ (cd $H/work && env -i HOME=$H PATH="$STUBS:/usr/bin:/bin" STUB_LOG=$STUB_LOG STUB_STATE=$STUB_STATE STUB_HS=1 HERDROK_CONFIG=$C \
  ${=HS_ENV:-} /bin/zsh $R/bin/hs "$@" < ${HS_IN:-/dev/null} > $T/out 2>&1); rc=$?; }
log(){ grep -F -- "$1" $STUB_LOG >/dev/null; }
attached(){ grep -qx "herdr\[$1\] " $STUB_LOG; }
none(){ test -z "$(grep -F -- "$1" $STUB_LOG)"; }

# --- open a session ---
setup; hs studio
check "hs studio: attaches studio" attached studio
check "hs studio: touches no spaces" none 'workspace create'
setup; hs default
check "hs default: plain herdr, no --session" attached default
check "hs default: never --session default" test -z "$(grep -- '--session default' $STUB_LOG)"

# --- spaces are not hs's business ---
setup; hs studio 479-fix "a prompt"
check "hs <session> <space>: refused" test $rc -eq 1
check "hs <session> <space>: says to use Herdr" grep -q 'ctrl+b' $T/out
check "hs <session> <space>: nothing created or opened" test ! -s $STUB_LOG -o -z "$(grep -E 'workspace create|pane run|^herdr\[studio\] $' $STUB_LOG)"

# --- folders: a session with no spaces gets its first one in its own folder (Herdr would use ~) ---
setup; : > $STUB_STATE/spaces-hobby; hs hobby
check "empty session: first space made in its folder" log "herdr[hobby] workspace create --label hobby --cwd $H/Projects/HobbyNet"
check "empty session: then attaches" attached hobby
check "empty session: no Claude started" none 'pane run'
setup; hs hobby
check "session with spaces: none added" none 'workspace create'
setup; rm -f $STUB_STATE/spaces-default; hs default
check "empty default: first space in home" log "herdr[default] workspace create --label default --cwd $H "
check "open: attaches from the session folder" grep -qx "attach-cwd\[default\] ${H:A}" $STUB_LOG

# --- new sessions: server started in the folder, folder remembered in sessions.txt ---
setup; hs scratch
check "new session: server started" log "herdr[scratch] server"
check "new session: first space in the current folder" log "herdr[scratch] workspace create --label scratch --cwd ${H:A}/work"
check "new session: attaches" attached scratch
check "new session: saved to sessions.txt" grep -qE '^scratch +~/work +no$' $C/sessions.txt
check "new session: says where it was saved" grep -q 'sessions.txt' $T/out
setup; print -r -- "$SESS"$'\nlab ~/work no' > $C/sessions.txt; hs lab
check "sessions.txt: listed session isn't added again" test "$(grep -c '^lab ' $C/sessions.txt)" -eq 1
check "sessions.txt: listed session's folder used" log "herdr[lab] workspace create --label lab --cwd $H/work"

# --- inside Herdr: no nested attach ---
setup; HS_ENV="HERDR_ENV=1" hs hobby
check "inside Herdr: no attach" test -z "$(grep -x 'herdr\[hobby\] ' $STUB_LOG)"
check "inside Herdr: tells how to detach" grep -q 'ctrl+b' $T/out

# --- menu (numbered fallback): 1 default 2 hobby 3 studio 4 + new session 5 close a session ---
setup; print "3" > $T/in; HS_IN=$T/in hs
check "menu: lists sessions with spaces" grep -q 'studio.*1 space' $T/out
check "menu: offers a new session" grep -q 'new session' $T/out
check "menu: offers closing a session" grep -q 'close a session' $T/out
check "menu: picking a session opens it at once" attached studio
check "menu: no space menu" test -z "$(grep 'new space' $T/out)"
setup; print "4\nmenusess\n2" > $T/in; mkdir -p $H/code/alpha $H/Projects/beta; HS_IN=$T/in hs
check "menu new session: saved with the picked folder" grep -qE '^menusess +~/code/alpha +no$' $C/sessions.txt
check "menu new session: opened from that folder" grep -qx "attach-cwd\[menusess\] ${H:A}/code/alpha" $STUB_LOG
setup; print "5\n2\ny" > $T/in; HS_IN=$T/in hs
check "menu close: stops the picked session" log "herdr[hobby] server stop"
setup; print "5\n2\nn" > $T/in; HS_IN=$T/in hs
check "menu close: asks first ('n' keeps it)" none 'server stop'
check "menu close: no shell error" test -z "$(grep 'parameter not set' $T/out)"

# --- esc (an empty answer in the numbered menu) goes back to the session list ---
setup; print "5\n\n3" > $T/in; HS_IN=$T/in hs
check "back from close list: nothing closed" none 'server stop'
check "back from close list: session list again, then open" attached studio
setup; print "4\n\n3" > $T/in; HS_IN=$T/in hs
check "back from new-session name: then open" attached studio
setup; print "4\nnewx\n\n3" > $T/in; mkdir -p $H/code/alpha; HS_IN=$T/in hs
check "back from folder list: session not made" test -z "$(grep '^newx' $C/sessions.txt)"
check "back from folder list: then open" attached studio
setup; print "5\n2\ny\n3" > $T/in; HS_IN=$T/in hs
check "after closing: back to the list" attached studio
check "after closing: hobby was closed" log "herdr[hobby] server stop"
setup; print "" > $T/in; HS_IN=$T/in hs
check "esc on the session list: quits" test $rc -eq 0 -a -z "$(grep -E '^herdr\[[a-z]+\] $' $STUB_LOG)"

# --- arrow-key menu: in a real terminal hs must use fzf, even though the menu runs inside $(...) ---
setup; FZFDIR=$T/fzfbin; mkdir -p $FZFDIR; cp $STUBS/fzf $FZFDIR/
(cd $H/work && script -q /dev/null env -i HOME=$H PATH="$FZFDIR:$STUBS:/usr/bin:/bin" STUB_LOG=$STUB_LOG \
  STUB_STATE=$STUB_STATE STUB_HS=1 HERDROK_CONFIG=$C STUB_FZF_PICKS="3" TERM=xterm-256color /bin/zsh $REPO/bin/hs > $T/out 2>&1 < /dev/null)
check "terminal: arrow-key menu (fzf) used" grep -q '^fzf ' $STUB_LOG
check "terminal: no numbered fallback" test -z "$(grep -a 'session ›' $T/out)"
check "terminal: fzf menu picks studio and opens it" attached studio
check "terminal: session menu has a preview" grep -q '^fzf .*--preview' $STUB_LOG
check "terminal: menu fills the screen (no --height)" test -z "$(grep '^fzf .*--height' $STUB_LOG)"
check "terminal: top list says esc quits" grep -q '^fzf .*esc quit' $STUB_LOG
setup; FZFDIR=$T/fzfbin; mkdir -p $FZFDIR; cp $STUBS/fzf $FZFDIR/
(cd $H/work && script -q /dev/null env -i HOME=$H PATH="$FZFDIR:$STUBS:/usr/bin:/bin" STUB_LOG=$STUB_LOG \
  STUB_STATE=$STUB_STATE STUB_HS=1 HERDROK_CONFIG=$C STUB_FZF_PICKS="5 0 3" TERM=xterm-256color /bin/zsh $REPO/bin/hs > $T/out 2>&1 < /dev/null)
check "terminal: esc in the close list goes back, then opens" attached studio
check "terminal: sub-list says esc back" grep -q '^fzf .*esc back' $STUB_LOG
check "terminal: esc closed nothing" none 'server stop'

# --- hs close: stop a session (its spaces are saved and come back when it is opened again) ---
setup; print y > $T/in; HS_IN=$T/in hs close studio
check "close: asks, then stops the session" log "herdr[studio] server stop"
check "close: never closes spaces" none 'workspace close'
check "close: no attach" test -z "$(grep -x 'herdr\[studio\] ' $STUB_LOG)"
check "close: says how to get it back" grep -q 'hs studio' $T/out
setup; print n > $T/in; HS_IN=$T/in hs close studio
check "close: 'n' keeps it running" none 'server stop'
check "close: says it kept it" grep -qi 'kept' $T/out
setup; hs close studio -y
check "close -y: no question" log "herdr[studio] server stop"
setup; print "w2 home working\nw3 fix blocked" > $STUB_STATE/spaces-studio; hs close studio -y
check "close: warns about a working agent" grep -q 'working' $T/out
check "close: warns about an agent waiting for you" grep -q 'needs you\|waiting' $T/out
setup; hs close default -y
check "close default: no --session, no HERDR_SESSION" log "herdr[default] server stop"
setup; hs close ghost -y; check "close: unknown session -> exit 1" test $rc -eq 1
setup; sed -i '' 's/^hobby running/hobby stopped/' $STUB_STATE/sessions; hs close hobby -y
check "close: stopped session -> nothing to do" none 'server stop'
setup; print "2\ny" > $T/in; HS_IN=$T/in hs close
check "close: pick the session from a list" log "herdr[hobby] server stop"
setup; HS_ENV="HERDR_ENV=1 HERDR_SESSION=studio" hs close studio -y
check "close from inside that session: warns it ends this window" grep -qi 'you are in' $T/out

# --- reopening a closed session goes through its login item, so launchd keeps managing it ---
setup; : > $STUB_STATE/dev.herdr.session.hobby; sed -i '' 's/^hobby running/hobby stopped/' $STUB_STATE/sessions
hs hobby
check "reopen with login item: launchctl kickstart" log "launchctl kickstart gui/"
check "reopen with login item: kickstarts hobby's job" grep -q 'kickstart .*dev.herdr.session.hobby$' $STUB_LOG
check "reopen with login item: no stray server" none 'herdr[hobby] server'
check "reopen with login item: attaches" attached hobby
setup; : > $STUB_STATE/dev.herdr.server; sed -i '' 's/^default running/default stopped/' $STUB_STATE/sessions; hs default
check "reopen default: kickstarts dev.herdr.server" grep -q 'kickstart .*dev.herdr.server$' $STUB_LOG

# --- bad names ---
setup; hs 'bad name'; check "bad session name: exit 1" test $rc -eq 1
check "bad names: nothing created" none 'workspace create'

# --- the owner's files live outside the repo ($HERDROK_CONFIG, default ~/.config/herdrok) ---
setup; rm -rf $C; hs scratch
check "no config folder yet: new session still saved" grep -qE '^scratch +~/work +no$' $C/sessions.txt
setup; rm -rf $C; (cd $H/work && env -i HOME=$H PATH="$STUBS:/usr/bin:/bin" STUB_LOG=$STUB_LOG STUB_STATE=$STUB_STATE STUB_HS=1 /bin/zsh $R/bin/hs scratch > $T/out 2>&1)
check "default config folder is ~/.config/herdrok" grep -qE '^scratch +~/work +no$' $H/.config/herdrok/sessions.txt
check "repo gets no sessions.txt" test ! -e $R/sessions.txt

# --- iTerm2: the tab is named after the session ---
setup; HS_ENV="TERM_PROGRAM=iTerm.app" hs studio
check "iTerm: tab title = the session name in capitals" grep -qF $'\e]1;STUDIO\a' $T/out
check "iTerm: window title set to the session too" grep -qF $'\e]2;STUDIO\a' $T/out
check "iTerm: then attaches" attached studio
setup; hs studio
check "other terminals: no title escape" test -z "$(grep -F $'\e]1;' $T/out)"
setup; HS_ENV="TERM_PROGRAM=iTerm.app HERDR_ENV=1" hs studio
check "iTerm inside Herdr: title left alone" test -z "$(grep -F $'\e]1;' $T/out)"

# --- cheat sheets: hs help = the owner's workflow.md if there is one, else the shortcuts ---
setup; out=$(cd /tmp && env -i HOME=$H PATH=/usr/bin:/bin HERDROK_CONFIG=$C HS_VIEWER=echo /bin/zsh $REPO/bin/hs help)
check "hs help, no workflow.md -> shortcuts sheet" test "${out:t}" = shortcuts.md
print "# my workflow" > $C/workflow.md
out=$(cd /tmp && env -i HOME=$H PATH=/usr/bin:/bin HERDROK_CONFIG=$C HS_VIEWER=echo /bin/zsh $REPO/bin/hs help)
check "hs help -> the owner's workflow.md" test "$out" = $C/workflow.md
out=$(cd /tmp && env -i HOME=$H PATH=/usr/bin:/bin HERDROK_CONFIG=$C HS_VIEWER=echo /bin/zsh $REPO/bin/hs keys)
check "hs keys -> shortcuts sheet" test "${out:t}" = shortcuts.md

print -- "---"
(( fails == 0 )) && { print "test_hs: all passed"; exit 0; } || { print "test_hs: $fails failed"; exit 1; }
