#!/bin/zsh
# Checks the imported files: no usernames, valid zsh, nb finds its cheat sheets through a symlink.
set -u
REPO=${0:A:h:h}
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
fails=0
pass(){ print -- "PASS $1"; }
fail(){ print -- "FAIL $1"; fails=$((fails+1)); }

# 1. no hardcoded user paths
hits=$(cd "$REPO" && grep -rn '/Users/' bin herdr cheatsheets/*.md 2>/dev/null)
if [[ -d $REPO/bin && -z $hits ]]; then pass "no /Users/ paths"; else fail "no /Users/ paths: ${hits:-bin/ missing}"; fi

# 1b. no username baked into Claude's path-derived folder names either (-Users-<name>-...)
hits=$(cd "$REPO" && grep -rnE -- '-Users-[A-Za-z0-9]' bin herdr cheatsheets 2>/dev/null)
[[ -z $hits ]] && pass "no -Users-<name>- folder names" || fail "no -Users-<name>- folder names: $hits"

# 2. every script parses
for name in hs herdr-upgrade herdrok; do
  f=$REPO/bin/$name
  if [[ -f $f ]] && zsh -n "$f" 2>/dev/null; then pass "zsh -n bin/$name"; else fail "zsh -n bin/$name"; fi
done

# 3. hs resolves the sheets in the repo, even when called through a symlink
ln -s "$REPO/bin/hs" "$TMP/hs" 2>/dev/null
out=$(HERDROK_CONFIG=$TMP/none HS_VIEWER=echo "$TMP/hs" help 2>&1)
[[ $out == *"/cheatsheets/shortcuts.md" && -f $out ]] && pass "hs help (no workflow.md) -> shortcuts sheet" || fail "hs help (no workflow.md) -> shortcuts sheet (got: $out)"
out=$(HS_VIEWER=echo "$TMP/hs" keys 2>&1)
[[ $out == *"/cheatsheets/shortcuts.md" && -f $out ]] && pass "hs keys -> shortcuts sheet" || fail "hs keys -> shortcuts sheet (got: $out)"
check_gone(){ [[ ! -e $REPO/bin/$1 ]] && pass "bin/$1 removed (replaced by hs)" || fail "bin/$1 removed (replaced by hs)"; }
check_gone nb; check_gone hn; check_gone hf

# 3b. hs stops early, with a clear message, when a session's start folder is missing
mkdir -p $TMP/.config/herdrok; print "studio ~/code/studioco/studio-main yes" > $TMP/.config/herdrok/sessions.txt
out=$(env -i HOME=$TMP PATH=/usr/bin:/bin /bin/zsh "$REPO/bin/hs" studio 2>&1); rc=$?
[[ $rc -ne 0 && $out == *studio-main*missing* ]] && pass "hs: missing Studio folder reported" || fail "hs: missing Studio folder reported (rc=$rc, got: $out)"

# 3d. nothing private in the repo: every word in the owner's private-words.txt (if there is one)
pw=${HERDROK_CONFIG:-$HOME/.config/herdrok}/private-words.txt
if [[ -f $pw ]]; then
  words=(${(f)"$(grep -vE '^[[:space:]]*(#|$)' $pw)"}); leaks=""
  files=(${(f)"$(cd $REPO && { git ls-files 2>/dev/null || find . -type f -not -path './.git/*' -not -path './.superpowers/*'; })"})
  for w in $words; do hit=$(cd $REPO && grep -I -i -l -F -- "$w" $files 2>/dev/null | head -3); [[ -n $hit ]] && leaks+="'$w' in ${hit//$'\n'/ }; "; done
  [[ -z $leaks ]] && pass "no private words (${#words} checked)" || fail "private words in the repo: $leaks"
else pass "no private-words.txt here: private-word check skipped"; fi
git -C $REPO log --format='%ae%n%ce' 2>/dev/null | grep -qvE 'users.noreply.github.com$|^$' && fail "commits carry a real email: $(git -C $REPO log --format='%ae' | sort -u | grep -v noreply | head -1)" || pass "commit emails are GitHub noreply"

# 3c. the tab bar shows plan usage through herdr-usage (by $HOME path, no username)
grep -qE '^tab_bar_right = \[\{ type = "command", command = "\$HOME/.local/bin/herdr-usage"' $REPO/herdr/config.toml && pass "config: tab bar runs herdr-usage" || fail "config: tab bar runs herdr-usage"

# 3e. Herdr leaves the terminal title alone, so the iTerm2 tab keeps the session name hs sets
grep -qx 'window_title = ""' $REPO/herdr/config.toml && pass 'config: window_title = "" (tab shows the session)' || fail 'config: window_title = "" (tab shows the session)'

# 4. popups call nb by name
cfg=$REPO/herdr/config.toml
grep -q '^command = "hs help"$' "$cfg" 2>/dev/null && pass 'config: command = "hs help"' || fail 'config: command = "hs help"'
grep -q '^command = "hs keys"$' "$cfg" 2>/dev/null && pass 'config: command = "hs keys"' || fail 'config: command = "hs keys"'

# 5. every plugin key binding points at a plugin listed in plugins.txt, pinned to a full commit
ids=(${(f)"$(grep -vE '^\s*(#|$)' $REPO/plugins.txt 2>/dev/null | awk '{print $1}')"})
bad=$(grep -vE '^\s*(#|$)' $REPO/plugins.txt 2>/dev/null | awk '$3 !~ /^[0-9a-f]{40}$/')
[[ -f $REPO/plugins.txt && ${#ids} -gt 0 && -z $bad ]] && pass "plugins.txt pinned to commits" || fail "plugins.txt pinned to commits ($bad)"
acts=(${(f)"$(sed -n 's/^command = "\([^"]*\)" *# plugin_action$/\1/p' $cfg)"})
(( ${#acts} >= 3 )) && pass "config has plugin keys (${#acts})" || fail "config has plugin keys (${#acts})"
for a in $acts; do
  hit=""; for i in $ids; do [[ $a == $i.* ]] && hit=1; done
  [[ -n $hit ]] && pass "key $a -> listed plugin" || fail "key $a -> listed plugin"
done

# 5b. agent rows: one line; helpers' names in dark yellow after $space (set by herdr-sidebar)
for ag in codex grok opencode; do
  grep -qF "$ag = [[\"state_icon\", \"\$space\", { token = \"agent\", fg = \"#b58900\" }]]" "$cfg" && pass "config: $ag row = \$space + yellow agent" || fail "config: $ag row = \$space + yellow agent"
done
grep -qF 'claude = [["state_icon", "machine", "$space", "tab", { token = "$sub", fg = "#b58900" }]]' "$cfg" && pass "config: claude row = \$space, or a yellow \$sub as a sub-agent (one line)" || fail "config: claude row = \$space / yellow \$sub"

# 6. sidebar puts agents that need you first
grep -q '^agent_panel_sort = "spaces"$' "$cfg" && pass 'config: agent_panel_sort = "spaces" (reviewers under their Claude)' || fail 'config: agent_panel_sort = "spaces"'

# 7. lazygit popup on ctrl+b y, opened in the active pane's folder
awk '/^\[\[keys.command\]\]/{blk=""} {blk=blk $0 "\n"} /^height/ && blk ~ /key = "prefix\+y"/ && blk ~ /type = "popup"/ && blk ~ /lazygit/ && blk ~ /HERDR_ACTIVE_PANE_CWD/ {found=1} END{exit !found}' "$cfg" \
  && pass "config: ctrl+b y opens lazygit popup" || fail "config: ctrl+b y opens lazygit popup"

# 8. custom keys never clash with each other or with Herdr's default prefix bindings
custom=(${(f)"$(sed -n 's/^key = "\(prefix+[^"]*\)".*/\1/p' "$cfg")"})
dupes=$(print -l $custom | sort | uniq -d)
defaults=(${(f)"$(herdr --default-config 2>/dev/null | sed -n 's/^# [a-z_]* = "\(prefix+[^"]*\)".*/\1/p')"})
clash=""; for k in $custom; do (( ${defaults[(Ie)$k]} )) && clash+="$k "; done
[[ -z $dupes && -z $clash ]] && pass "custom keys: no clashes (${#custom} keys, ${#defaults} defaults)" || fail "custom keys clash: dupes=[$dupes] defaults=[$clash]"

print -- "---"
(( fails == 0 )) && { print "test_files: all passed"; exit 0; } || { print "test_files: $fails failed"; exit 1; }
