#!/bin/zsh
# Runs install.sh against a fake $HOME with stub brew/herdr/launchctl/claude/codex/grok/opencode.
# Nothing on the real Mac is touched.
set -u
REPO=${0:A:h:h}
STUBS=$REPO/tests/stubs
fails=0
pass(){ print -- "PASS $1"; }
fail(){ print -- "FAIL $1"; fails=$((fails+1)); }
check(){ local name=$1; shift; if "$@"; then pass "$name"; else fail "$name"; fi; }

# make a fresh fake home with the repo at ~/code/herdrok and both project folders
newhome(){
  T=$(mktemp -d); H=$T/home
  mkdir -p $H/code/studioco/studio-main $H/Projects/HobbyNet $T/state
  rsync -a --exclude .git --exclude .superpowers "$REPO/" $H/code/herdrok/
  mkdir -p $H/code/herdrok-private; print "default   ~                                yes\nstudio    ~/code/studioco/studio-main      yes\nhobby     ~/Projects/HobbyNet          yes" > $H/code/herdrok-private/sessions.txt   # the owner's private files
  export STUB_LOG=$T/log STUB_STATE=$T/state; : > $STUB_LOG
}
# run the installer as the fake user; extra args: env assignments
runinstall(){
  env -i HOME=$H PATH="${TEST_PATH:-$STUBS:/usr/bin:/bin}" STUB_LOG=$STUB_LOG STUB_STATE=$STUB_STATE STUB_CASKS=${STUB_CASKS:-} \
    /bin/zsh "${INSTALL:-$H/code/herdrok/install.sh}" > $T/out 2>&1
}
plists=(dev.herdr.server dev.herdr.session.studio dev.herdr.session.hobby)

# ---------- fresh install ----------
newhome
mkdir -p $H/.config/herdr && print "old config" > $H/.config/herdr/config.toml
runinstall; rc=$?
WANT_PATH="$H/.local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin"
check "fresh install exits 0 (got $rc)" test $rc -eq 0
for b in hs herdr-upgrade; do
  check "link ~/.local/bin/$b -> repo" test "${$(readlink $H/.local/bin/$b):A}" = "${H:A}/code/herdrok/bin/$b"
done
check "link ~/.local/bin/herdr-session -> repo hs" test "${$(readlink $H/.local/bin/herdr-session):A}" = "${H:A}/code/herdrok/bin/hs"
check "link config.toml -> repo" test "${$(readlink $H/.config/herdr/config.toml):A}" = "${H:A}/code/herdrok/herdr/config.toml"
bak=($H/.config/herdr/config.toml.bak-*(N))
check "old config backed up" test ${#bak} -eq 1
check "backup keeps old content" test "$(cat ${bak[1]:-/dev/null})" = "old config"
for p in $plists; do
  f=$H/Library/LaunchAgents/$p.plist
  check "$p.plist exists" test -f $f
  check "$p.plist lints" plutil -lint -s $f
  check "$p.plist has user's HOME" grep -q "$H/Library/Logs" $f
  check "$p.plist has PATH" grep -q "<string>$WANT_PATH</string>" $f
  check "$p.plist has no placeholders" test -z "$(grep -o '@[A-Z_]*@' $f)"
done
check "studio WorkingDirectory" grep -q "<string>$H/code/studioco/studio-main</string>" $H/Library/LaunchAgents/dev.herdr.session.studio.plist
check "studio runs --session studio" grep -q "<string>--session</string>" $H/Library/LaunchAgents/dev.herdr.session.studio.plist
check "default has no --session" test -z "$(grep -- '--session' $H/Library/LaunchAgents/dev.herdr.server.plist)"
check "brew installs herdr" grep -qE '^brew install .*herdr' $STUB_LOG
check "brew installs glow" grep -qE '^brew install .*glow' $STUB_LOG
check "brew installs lazygit" grep -qE '^brew install .*lazygit' $STUB_LOG
check "brew installs fzf" grep -qE '^brew install .*fzf' $STUB_LOG
check "brew installs the ClaudeMeter menu bar app" grep -qx 'brew install --cask eddmann/tap/claudemeter' $STUB_LOG
check "four bootstraps (three sessions + the sidebar helper)" test "$(grep -c '^launchctl bootstrap' $STUB_LOG)" -eq 4
sb=$H/Library/LaunchAgents/dev.herdrok.sidebar.plist
check "sidebar login item exists and lints" plutil -lint -s $sb
check "sidebar login item runs ~/.local/bin/herdr-sidebar" grep -q "<string>$H/.local/bin/herdr-sidebar</string>" $sb
check "sidebar login item keeps running" grep -q '<key>KeepAlive</key><true/>' $sb
check "sidebar login item has no placeholders" test -z "$(grep -o '@[A-Z_]*@' $sb)"
check "link ~/.local/bin/herdr-sidebar -> repo" test "${$(readlink $H/.local/bin/herdr-sidebar):A}" = "${H:A}/code/herdrok/bin/herdr-sidebar"
check "claude integration installed" grep -q 'integration install claude' $STUB_LOG
check "codex integration installed" grep -q 'integration install codex' $STUB_LOG
check "grok integration installed" grep -q 'integration install grok' $STUB_LOG
check "opencode integration installed" grep -q 'integration install opencode' $STUB_LOG
check "opencode config folder made (herdr needs it before installing)" test -d $H/.config/opencode
check "reports iTerm2 manual step" grep -q 'Esc+' $T/out
check "says which version it installed" grep -qE "herdrok [0-9]+\.[0-9]+\.[0-9]+" $T/out

# ---------- Review Focus 1: second run changes nothing ----------
: > $STUB_LOG; runinstall; rc=$?
bak=($H/.config/herdr/config.toml.bak-*(N) $H/.local/bin/*.bak-*(N))
check "second run exits 0" test $rc -eq 0
check "second run makes no new backups" test ${#bak} -eq 1
check "second run: no bootout" test -z "$(grep '^launchctl bootout' $STUB_LOG)"
check "second run: no bootstrap" test -z "$(grep '^launchctl bootstrap' $STUB_LOG)"
STUB_CASKS=claudemeter; export STUB_CASKS; : > $STUB_LOG; runinstall; unset STUB_CASKS
check "ClaudeMeter installed: not installed again" test -z "$(grep 'claudemeter' $STUB_LOG | grep install)"

# ---------- Claude skills: herdr-review linked from the repo, herdr written from `herdr --skill` ----------
newhome; runinstall
check "skill herdr-review -> repo" test "${$(readlink $H/.claude/skills/herdr-review):A}" = "${H:A}/code/herdrok/claude/skills/herdr-review"
check "skill herdr written from herdr --skill" grep -qx 'stub herdr skill' $H/.claude/skills/herdr/SKILL.md
runinstall
check "skills: second run leaves them alone" grep -q 'herdr skill for Claude current' $T/out
check "skills: second run makes no skill backup" test -z "$(ls $H/.claude/skills/herdr/ | grep bak)"
env -i HOME=$H PATH="$STUBS:/usr/bin:/bin" STUB_LOG=$STUB_LOG STUB_STATE=$STUB_STATE STUB_SKILL="newer skill" /bin/zsh $H/code/herdrok/install.sh > $T/out 2>&1
check "skills: newer herdr skill replaces the old one" grep -qx 'newer skill' $H/.claude/skills/herdr/SKILL.md
check "skills: old one backed up" test -n "$(ls $H/.claude/skills/herdr/ | grep bak)"

# ---------- usage display: scripts linked, Claude status line set only when there is none ----------
newhome; runinstall
for b in herdr-usage claude-statusline herdr-jev herdrok herdr-move; do
  check "link ~/.local/bin/$b -> repo" test "${$(readlink $H/.local/bin/$b):A}" = "${H:A}/code/herdrok/bin/$b"
done
sl=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("statusLine",{}).get("command",""))' $H/.claude/settings.json 2>/dev/null)
check "claude statusLine set to claude-statusline (got: $sl)" test "$sl" = "$H/.local/bin/claude-statusline"
runinstall
check "statusLine: second run says current" grep -q 'Claude status line current' $T/out
check "statusLine: second run makes no settings backup" test -z "$(ls $H/.claude | grep 'settings.json.bak')"
newhome; mkdir -p $H/.claude; print -r -- '{"model":"opus","statusLine":{"type":"command","command":"my-own-line"}}' > $H/.claude/settings.json
runinstall
sl=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["statusLine"]["command"])' $H/.claude/settings.json)
check "statusLine: the owner's own status line is kept" test "$sl" = "my-own-line"
check "statusLine: says how to add usage to it" grep -q 'claude-statusline' $T/out
newhome; mkdir -p $H/.claude; print -r -- '{"model":"opus","permissions":{"allow":["Bash(ls:*)"]}}' > $H/.claude/settings.json
runinstall
check "statusLine: other settings kept" test "$(python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d["model"], d["permissions"]["allow"][0])' $H/.claude/settings.json)" = "opus Bash(ls:*)"
check "statusLine: settings backed up before the change" test -n "$(ls $H/.claude | grep 'settings.json.bak')"

# ---------- hs replaced nb/hn/hf: their old links into the repo are removed ----------
for old in nb hn hf; do ln -s ${H:A}/code/herdrok/bin/$old $H/.local/bin/$old; done
ln -s /usr/bin/true $H/.local/bin/mytool           # not ours: must be left alone
runinstall
check "old nb/hn/hf links removed" test ! -L $H/.local/bin/nb -a ! -L $H/.local/bin/hn -a ! -L $H/.local/bin/hf
check "unrelated link kept" test -L $H/.local/bin/mytool
check "removal reported" grep -q 'removed old link .*nb' $T/out
rm $H/.local/bin/mytool

# ---------- final review #4: a changed login item is restarted, and only that one ----------
print "<!-- edited -->" >> $H/Library/LaunchAgents/dev.herdr.session.hobby.plist
: > $STUB_LOG; runinstall
check "changed plist: exactly one bootout" test "$(grep -c '^launchctl bootout' $STUB_LOG)" -eq 1
check "changed plist: bootout is hobby" grep -q '^launchctl bootout .*dev.herdr.session.hobby' $STUB_LOG
check "changed plist: exactly one bootstrap" test "$(grep -c '^launchctl bootstrap' $STUB_LOG)" -eq 1
check "changed plist: regenerated" test -z "$(grep 'edited' $H/Library/LaunchAgents/dev.herdr.session.hobby.plist)"

# ---------- final review minor #3 (regraded): claude only in ~/.local/bin, not on PATH ----------
NOAGENT=$T/noagent; mkdir -p $NOAGENT; cp $STUBS/{brew,herdr,launchctl} $NOAGENT/
mv $H/.local/bin/hs $H/.local/bin/hs.keep    # keep the bin dir realistic; claude lives next to the links
print '#!/bin/zsh\nprint -r -- "claude $*" >> "$STUB_LOG"' > $H/.local/bin/claude; chmod +x $H/.local/bin/claude
mv $H/.local/bin/hs.keep $H/.local/bin/hs
: > $STUB_LOG; TEST_PATH="$NOAGENT:/usr/bin:/bin" runinstall
check "claude in ~/.local/bin only: integration still installed" grep -q 'integration install claude' $STUB_LOG
check "codex absent: its integration skipped" test -z "$(grep 'integration install codex' $STUB_LOG)"
check "opencode absent: its integration skipped" test -z "$(grep 'integration install opencode' $STUB_LOG)"
rm $H/.local/bin/claude

# ---------- Review Focus 3: broken symlink gets backed up and relinked ----------
rm $H/.local/bin/hs && ln -s /nonexistent/hs $H/.local/bin/hs
runinstall
check "broken link relinked" test "${$(readlink $H/.local/bin/hs):A}" = "${H:A}/code/herdrok/bin/hs"
check "broken link backed up" test -n "$(print $H/.local/bin/hs.bak-*(N@))"

# ---------- Review Focus 4: PATH hint ----------
check "PATH hint when ~/.local/bin missing" grep -qF 'export PATH="$HOME/.local/bin:$PATH"' $T/out
TEST_PATH="$H/.local/bin:$STUBS:/usr/bin:/bin" runinstall
check "no PATH hint when ~/.local/bin present" test -z "$(grep -F 'export PATH="$HOME/.local/bin' $T/out)"

# ---------- PATH: added to ~/.zprofile once, unless a zsh startup file already has it ----------
newhome; print -n 'export MINE=1' > $H/.zprofile     # no newline at the end
runinstall
check "PATH: added to .zprofile" grep -qxF 'export PATH="$HOME/.local/bin:$PATH"' $H/.zprofile
check "PATH: own .zprofile line kept" grep -qx 'export MINE=1' $H/.zprofile
check "PATH: a new terminal finds hs" test "$(env -i HOME=$H PATH=/usr/bin:/bin /bin/zsh -lc 'whence -p hs')" = "$H/.local/bin/hs"
check "PATH: ends with what to do in this terminal" test "$(tail -1 $T/out)" = '  export PATH="$HOME/.local/bin:$PATH"'
runinstall
check "PATH: second run does not add it again" test "$(grep -c 'local/bin:' $H/.zprofile)" -eq 1
newhome; print 'export PATH="$HOME/.local/bin:$PATH"' > $H/.zshrc; runinstall
check "PATH: already in .zshrc: .zprofile not made" test ! -e $H/.zprofile
check "PATH: already in .zshrc: still says what to do here" grep -q "can't find hs yet" $T/out
newhome; print '# export PATH="$HOME/.local/bin:$PATH"' > $H/.zshrc; runinstall
check "PATH: a commented line does not count" test -f $H/.zprofile
newhome; mkdir $H/.zprofile; runinstall; rc=$?
check "PATH: .zprofile not writable: exits 0 (got $rc)" test $rc -eq 0
check "PATH: .zprofile not writable: says to add it yourself" grep -q 'Add this line to it yourself' $T/out
newhome; TEST_PATH="$H/.local/bin:$STUBS:/usr/bin:/bin" runinstall
check "PATH: already on PATH: startup files left alone" test ! -e $H/.zprofile

# ---------- small fix 1: a login item that fails to load is not reported as loaded ----------
newhome
env -i HOME=$H PATH="$STUBS:/usr/bin:/bin" STUB_LOG=$STUB_LOG STUB_STATE=$STUB_STATE STUB_BOOTSTRAP_FAIL=1 \
  /bin/zsh $H/code/herdrok/install.sh > $T/out 2>&1
check "failed load: warns could not load" grep -q 'could not load dev.herdr.session.studio' $T/out
check "failed load: never says loaded" test -z "$(grep 'dev.herdr.session.studio loaded' $T/out)"

# ---------- small fix 2: ~/code is itself a symlink ----------
newhome; mv $H/code $H/realcode; ln -s $H/realcode $H/code
runinstall; rc=$?
check "~/code symlink: install accepted (got $rc)" test $rc -eq 0
check "~/code symlink: hs linked" test -L $H/.local/bin/hs

# ---------- small fix 4: values with & are escaped for sed and XML ----------
T=$(mktemp -d); H="$T/a&b/home"
mkdir -p "$H/code/studioco/studio-main" "$H/Projects/HobbyNet" $T/state
rsync -a --exclude .git --exclude .superpowers "$REPO/" "$H/code/herdrok/"
mkdir -p "$H/code/herdrok-private"; print "default   ~                                yes\nstudio    ~/code/studioco/studio-main      yes\nhobby     ~/Projects/HobbyNet          yes" > "$H/code/herdrok-private/sessions.txt"
export STUB_LOG=$T/log STUB_STATE=$T/state; : > $STUB_LOG
env -i HOME="$H" PATH="$STUBS:/usr/bin:/bin" STUB_LOG=$STUB_LOG STUB_STATE=$STUB_STATE /bin/zsh "$H/code/herdrok/install.sh" > $T/out 2>&1
f="$H/Library/LaunchAgents/dev.herdr.session.studio.plist"
check "ampersand home: plist lints" plutil -lint -s "$f"
check "ampersand home: path kept intact" test "$(plutil -extract WorkingDirectory raw "$f" 2>/dev/null)" = "$H/code/studioco/studio-main"

# ---------- plugins: never --yes; install only in a terminal; skip what is installed ----------
newhome; runinstall
check "plugins, no terminal: nothing installed" test -z "$(grep 'plugin install' $STUB_LOG)"
check "plugins, no terminal: tells how to install reviewr" grep -q 'herdr plugin install persiyanov/herdr-reviewr --ref' $T/out
check "plugins, no terminal: tells how to install file-viewer" grep -q 'herdr plugin install smarzban/herdr-file-viewer --ref' $T/out
: > $STUB_LOG
script -q /dev/null env -i HOME=$H PATH="$STUBS:/usr/bin:/bin" STUB_LOG=$STUB_LOG STUB_STATE=$STUB_STATE \
  /bin/zsh $H/code/herdrok/install.sh < /dev/null > $T/out 2>&1
check "plugins, terminal: installs reviewr pinned" grep -qE '^herdr\[default\] plugin install persiyanov/herdr-reviewr --ref [0-9a-f]{40}$' $STUB_LOG
check "plugins, terminal: installs file-viewer pinned" grep -qE '^herdr\[default\] plugin install smarzban/herdr-file-viewer --ref [0-9a-f]{40}$' $STUB_LOG
check "plugins: never --yes" test -z "$(grep -- 'plugin install.*--yes\|plugin install.* -y' $STUB_LOG)"
print "persiyanov.reviewr\nherdr-file-viewer" > $STUB_STATE/plugins; : > $STUB_LOG; runinstall
check "plugins installed: skipped" test -z "$(grep 'plugin install' $STUB_LOG)"
check "plugins installed: reported" grep -q 'persiyanov.reviewr installed' $T/out

# ---------- Mistral Vibe: hooks block in ~/.vibe/hooks.toml, user hooks kept ----------
newhome
mkdir -p $H/.vibe && print '[[hooks]]\nname = "my-own"\ntype = "post_agent"\ncommand = "true"' > $H/.vibe/hooks.toml
runinstall
VH=$H/.vibe/hooks.toml
check "vibe: hook script linked" test -L $H/.local/bin/herdr-vibe-hook
check "vibe: herdrok block added" grep -q '^# >>> herdrok: Herdr status for Mistral Vibe' $VH
check "vibe: all five events hooked" test "$(sed -n '/^# >>> herdrok/,/^# <<< herdrok/p' $VH | grep -cE '^type = "(session_start|pre_agent|notification|post_agent|session_end)"$')" -eq 5
check "vibe: user's own hook kept" grep -q '^name = "my-own"$' $VH
check "vibe: old file backed up" test -n "$(print $H/.vibe/hooks.toml.bak-*(N))"
nb=$(print $H/.vibe/hooks.toml.bak-*(N) | wc -w)
runinstall
check "vibe: second run leaves it alone" test "$(print $H/.vibe/hooks.toml.bak-*(N) | wc -w)" -eq $nb
check "vibe: block not duplicated" test "$(grep -c '^# >>> herdrok: Herdr status for Mistral Vibe' $VH)" -eq 1
sed -i '' 's/timeout = 5.0/timeout = 9.0/' $VH; runinstall
check "vibe: edited block restored" test -z "$(grep 'timeout = 9.0' $VH)"
check "vibe: user's hook still kept after restore" grep -q '^name = "my-own"$' $VH
newhome; NOVIBE=$T/novibe; mkdir -p $NOVIBE; cp $STUBS/{brew,herdr,launchctl} $NOVIBE/
TEST_PATH="$NOVIBE:/usr/bin:/bin" runinstall
check "no vibe: no hooks file created" test ! -e $H/.vibe/hooks.toml

# ---------- login items come from sessions.txt ----------
newhome; mkdir -p $H/Projects/LoRa $H/Projects/Scratch
print 'lora      ~/Projects/LoRa      yes\nscratch   ~/Projects/Scratch   no' >> $H/code/herdrok-private/sessions.txt
runinstall
check "sessions.txt yes: login item made" test -f $H/Library/LaunchAgents/dev.herdr.session.lora.plist
check "sessions.txt yes: starts in its folder" grep -q "<string>$H/Projects/LoRa</string>" $H/Library/LaunchAgents/dev.herdr.session.lora.plist
check "sessions.txt yes: runs --session lora" grep -q '<string>lora</string>' $H/Library/LaunchAgents/dev.herdr.session.lora.plist
check "sessions.txt no: no login item" test ! -e $H/Library/LaunchAgents/dev.herdr.session.scratch.plist
check "sessions.txt: four login items loaded (+ sidebar helper)" test "$(grep -c '^launchctl bootstrap' $STUB_LOG)" -eq 5

# ---------- Review Focus 2: missing project folder ----------
newhome; rm -rf $H/Projects/HobbyNet
runinstall; rc=$?
check "missing project: still exits 0" test $rc -eq 0
check "missing project: WorkingDirectory falls back to HOME" grep -q "<string>$H</string>" $H/Library/LaunchAgents/dev.herdr.session.hobby.plist
check "missing project: warning names it" grep -q 'HobbyNet.*missing\|missing.*HobbyNet' $T/out

# ---------- the owner's files: ~/.config/herdrok, linked to a private repo beside this one ----------
newhome; runinstall
check "private repo beside: ~/.config/herdrok links to it" test "${$(readlink $H/.config/herdrok):A}" = "${H:A}/code/herdrok-private"
check "private repo beside: its sessions make the login items" test -f $H/Library/LaunchAgents/dev.herdr.session.studio.plist
check "checks follow sessions.txt: studio checked" grep -q 'studio session running' $T/out
newhome; rm -rf $H/code/herdrok-private; runinstall; rc=$?
check "fresh install: exits 0 (got $rc)" test $rc -eq 0
check "fresh install: sessions.txt made from the example" cmp -s $H/.config/herdrok/sessions.txt $H/code/herdrok/sessions.example.txt
check "fresh install: only the default login item (+ sidebar helper)" test "$(grep -c '^launchctl bootstrap' $STUB_LOG)" -eq 2
check "fresh install: checks only default" test -z "$(grep -E 'studio|hobby' $T/out)"
print "mine ~ no" >> $H/.config/herdrok/sessions.txt; runinstall
check "own sessions.txt never overwritten" grep -q '^mine ~ no$' $H/.config/herdrok/sessions.txt
check "repo has no sessions.txt" test ! -e $H/code/herdrok/sessions.txt

# ---------- Review Focus 5: repo in the wrong place ----------
newhome; mv $H/code/herdrok $H/elsewhere-herdrok
INSTALL=$H/elsewhere-herdrok/install.sh runinstall; rc=$?
check "wrong place: exits 1 (got $rc)" test $rc -eq 1
check "wrong place: names ~/code/herdrok" grep -q '~/code/herdrok' $T/out
check "wrong place: links nothing" test ! -e $H/.local/bin/hs

print -- "---"
(( fails == 0 )) && { print "test_install: all passed"; exit 0; } || { print "test_install: $fails failed"; exit 1; }
