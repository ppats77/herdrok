#!/bin/zsh
# Tests bin/herdrok (version / update) with real git against a local "origin" (a bare repo in a
# temp folder). install.sh is replaced by a stub through HERDROK_INSTALL. Nothing real is touched.
set -u
REPO=${0:A:h:h}
fails=0
pass(){ print -- "PASS $1"; }
fail(){ print -- "FAIL $1"; fails=$((fails+1)); }
check(){ local name=$1; shift; if "$@"; then pass "$name"; else fail "$name"; fi; }

g(){ git -c user.name=t -c user.email=t@users.noreply.github.com -c init.defaultBranch=main "$@" >/dev/null 2>&1; }
setup(){ # origin (bare) with v1.0.0, a clone of it as the installed copy, a stub installer
  T=$(mktemp -d); W=$T/work; mkdir -p $W/bin
  cp $REPO/bin/herdrok $W/bin/; print 1.0.0 > $W/VERSION
  print "# Changelog\n\n## 1.0.0\n- first release" > $W/CHANGELOG.md
  g -C $W init; g -C $W add -A; g -C $W commit -m v1.0.0; g -C $W tag v1.0.0
  g clone --bare $W $T/origin.git; g clone $T/origin.git $T/installed
  print '#!/bin/zsh\nprint "install ran" >> '$T'/install.log' > $T/install; chmod +x $T/install
}
release(){ # release <version> <changelog line>: publish a new version on origin
  print $1 > $W/VERSION
  print -r -- "$(<$W/CHANGELOG.md)" | awk -v v=$1 -v l="$2" 'NR==2{print; print "## " v; print "- " l; next} {print}' > $W/CHANGELOG.md.new
  mv $W/CHANGELOG.md.new $W/CHANGELOG.md
  g -C $W commit -am v$1; g -C $W tag v$1; g -C $W push $T/origin.git main --tags
}
hk(){ (cd /tmp && env -i HOME=$T PATH=/usr/bin:/bin:/opt/homebrew/bin HERDROK_INSTALL=$T/install /bin/zsh $T/installed/bin/herdrok "$@" > $T/out 2>&1); rc=$?; }

setup; hk version
check "version: prints VERSION" grep -qx 'herdrok 1.0.0' $T/out

setup; hk update --check
check "check, up to date: exit 0" test $rc -eq 0
check "check, up to date: says so" grep -qi 'up to date' $T/out

setup; release 1.1.0 "hs names iTerm tabs"; hk update --check
check "check, newer: exit 10" test $rc -eq 10
check "check, newer: names both versions" grep -q '1.0.0.*1.1.0' $T/out
check "check, newer: changes nothing" test "$(<$T/installed/VERSION)" = 1.0.0

hk update
check "update: exit 0" test $rc -eq 0
check "update: now on the new version" test "$(<$T/installed/VERSION)" = 1.1.0
check "update: shows what changed" grep -q 'hs names iTerm tabs' $T/out
check "update: does not repeat old entries" test -z "$(grep 'first release' $T/out)"
check "update: reruns install.sh" grep -qx 'install ran' $T/install.log
hk update
check "update again: up to date, install not rerun" test $rc -eq 0 -a "$(grep -c 'install ran' $T/install.log)" -eq 1

setup; release 1.1.0 "x"; print "my edit" >> $T/installed/CHANGELOG.md; hk update
check "local edits: refused" test $rc -ne 0
check "local edits: kept" grep -q 'my edit' $T/installed/CHANGELOG.md
check "local edits: says what to do" grep -qi 'git -C .* stash\|commit' $T/out
check "local edits: install not run" test ! -e $T/install.log

setup; release 1.1.0 "x"; g -C $T/installed -c user.name=t -c user.email=t@x commit --allow-empty -m mine; hk update
check "diverged: refused, nothing lost" test $rc -ne 0 -a "$(git -C $T/installed log -1 --format=%s)" = mine
check "diverged: install not run" test ! -e $T/install.log

setup; g -C $T/installed checkout -b feature; release 1.1.0 "x"; hk update
check "not on main: refused" test $rc -ne 0
check "not on main: says so" grep -q 'main' $T/out

setup; g -C $T/installed remote set-url origin $T/missing.git; hk update --check
check "offline: exit 1, clear message" test $rc -eq 1 -a -n "$(grep -i 'could not reach' $T/out)"

print -- "---"
(( fails == 0 )) && { print "test_update: all passed"; exit 0; } || { print "test_update: $fails failed"; exit 1; }
