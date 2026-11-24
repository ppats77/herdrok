#!/bin/zsh
# Runs bin/herdr-upgrade -y with stub brew/herdr/launchctl. Nothing real is touched.
set -u
REPO=${0:A:h:h}
STUBS=$REPO/tests/stubs
fails=0
pass(){ print -- "PASS $1"; }
fail(){ print -- "FAIL $1"; fails=$((fails+1)); }
check(){ local name=$1; shift; if "$@"; then pass "$name"; else fail "$name"; fi; }
labels=(dev.herdr.server dev.herdr.session.studio dev.herdr.session.hobby)

# setup <installed version> <running versions for default studio hobby, "-" = not running>
setup(){
  T=$(mktemp -d); mkdir -p $T/home $T/state
  mkdir -p $T/home/.config/herdrok   # the owner's session list (not in the repo)
  print "default ~ yes\nstudio ~/code/studioco/studio-main yes\nhobby ~/Projects/HobbyNet yes\napp ~/code/app no" > $T/home/.config/herdrok/sessions.txt
  export STUB_LOG=$T/log STUB_STATE=$T/state; : > $STUB_LOG
  for l in $labels; do : > $STUB_STATE/$l; done
  print $1 > $STUB_STATE/installed-version; shift
  local s
  for s in default studio hobby; do [[ $1 != - ]] && print $1 > $STUB_STATE/running-$s; shift; done
}
runup(){ env -i HOME=$T/home PATH=$STUBS:/usr/bin:/bin STUB_LOG=$STUB_LOG STUB_STATE=$STUB_STATE STUB_UPGRADE=1 \
  STUB_BREW_NEW=${BREW_NEW:-} STUB_STOP_POLLS=${STOP_POLLS:-0} HERDR_UPGRADE_WAIT=2 /bin/zsh $REPO/bin/herdr-upgrade -y > $T/out 2>&1; }
allon(){ local s; for s in default studio hobby; do [[ "$(cat $STUB_STATE/running-$s 2>/dev/null)" == $1 ]] || return 1; done; }

# A (review #1): a session is down while counting agents -> no silent death, all end on the new version
setup 0.9.5 0.9.5 0.9.5 -; BREW_NEW=0.9.6 runup; rc=$?
check "A: exits 0 with a session down (got $rc)" test $rc -eq 0
check "A: all three sessions run 0.9.6" allon 0.9.6

# B (review #2): brew changed nothing but servers still run the old binary -> restart anyway
setup 0.9.6 0.9.5 0.9.5 0.9.5; BREW_NEW= runup; rc=$?
check "B: exits 0" test $rc -eq 0
check "B: stale servers restarted onto 0.9.6" allon 0.9.6

# C: everything already current -> nothing restarted
setup 0.9.6 0.9.6 0.9.6 0.9.6; BREW_NEW= runup; rc=$?
check "C: exits 0" test $rc -eq 0
check "C: no server stop" test -z "$(grep 'server stop' $STUB_LOG)"
check "C: no kickstart" test -z "$(grep '^launchctl kickstart' $STUB_LOG)"
check "C: says up to date" grep -qi 'up to date' $T/out

# D (review #3a): slow shutdown -> waits for the old process, then starts the new one
setup 0.9.5 0.9.5 0.9.5 0.9.5; BREW_NEW=0.9.6 STOP_POLLS=3 runup; rc=$?
check "D: exits 0" test $rc -eq 0
check "D: no session left down after a slow stop" allon 0.9.6

# E (review #3b): old process never exits -> forced restart with kickstart -k, still ends current
setup 0.9.5 0.9.5 0.9.5 0.9.5; BREW_NEW=0.9.6 STOP_POLLS=100000 runup; rc=$?
check "E: uses kickstart -k when the old server will not stop" grep -q '^launchctl kickstart -k' $STUB_LOG
check "E: all three sessions run 0.9.6" allon 0.9.6

# G: no sessions.txt at all -> only the default session is looked after
setup 0.9.5 0.9.5 0.9.5 0.9.5; rm $T/home/.config/herdrok/sessions.txt; BREW_NEW=0.9.6 runup; rc=$?
check "G: exits 0" test $rc -eq 0
check "G: default restarted onto 0.9.6" test "$(cat $STUB_STATE/running-default)" = 0.9.6
check "G: no other session touched" test "$(cat $STUB_STATE/running-studio)" = 0.9.5

# F: a session without a login item (started on demand by hs) is never restarted, only named
setup 0.9.6 0.9.6 0.9.6 0.9.6; print 0.9.5 > $STUB_STATE/running-app; BREW_NEW= runup; rc=$?
check "F: exits 0" test $rc -eq 0
check "F: on-demand session not stopped" test -e $STUB_STATE/running-app
check "F: tells how to restart it" grep -q 'hs close app' $T/out

print -- "---"
(( fails == 0 )) && { print "test_upgrade: all passed"; exit 0; } || { print "test_upgrade: $fails failed"; exit 1; }
