#!/bin/zsh
# herdrok installer: links this repo's Herdr setup into place for the current macOS user.
# Safe to run again: anything already right is left alone; anything replaced is backed up.
# Usage: ~/code/herdrok/install.sh
set -euo pipefail

repo=${0:A:h}
uid=$(id -u)
stamp=$(date +%Y%m%d-%H%M%S)
warnings=()
say(){ print -- "==> $*"; }
warn(){ print -- "  ! $*"; warnings+=("$*"); }
die(){ print -- "ERROR: $*" >&2; exit 1; }
xml(){ local v=$1; v=${v//&/&amp;}; v=${v//</&lt;}; v=${v//>/&gt;}; print -r -- "$v"; }

# --- 1. preconditions ----------------------------------------------------------
[[ "$(uname -sm)" == "Darwin arm64" ]] || die "herdrok is for macOS on Apple silicon (this is $(uname -sm))."
[[ "$repo" == "${${:-$HOME/code/herdrok}:A}" ]] || die "run me from ~/code/herdrok (I am in $repo). The links point into the repo, so it must live there: mv it, or clone again with: gh repo clone ppats77/herdrok ~/code/herdrok"
command -v brew >/dev/null || die "Homebrew is missing. Install it from https://brew.sh, then rerun."

# --- 2. packages -----------------------------------------------------------------
missing=()
for pkg in herdr glow lazygit fzf; do brew list --versions $pkg >/dev/null 2>&1 || missing+=$pkg; done
if (( ${#missing} )); then say "brew install ${missing[*]}"; brew install ${missing[@]}; else say "herdr, glow, lazygit and fzf already installed"; fi
# ClaudeMeter: Claude plan usage in the macOS menu bar (cask from eddmann's tap, github.com/eddmann/ClaudeMeter)
if brew list --cask --versions claudemeter >/dev/null 2>&1; then say "ClaudeMeter already installed"
else say "brew install --cask eddmann/tap/claudemeter"; brew install --cask eddmann/tap/claudemeter || warn "ClaudeMeter was not installed"; fi

# --- 3. folders ------------------------------------------------------------------
mkdir -p $HOME/.local/bin $HOME/.config/herdr $HOME/Library/LaunchAgents $HOME/Library/Logs

# --- 3a. your own files: ~/.config/herdrok (sessions.txt, optional workflow.md), never in this repo ---
# A private repo beside this one (~/code/herdrok-private) is linked there, so your session list
# follows you between Macs. Otherwise a fresh sessions.txt with only the default session is made.
conf=${HERDROK_CONFIG:-$HOME/.config/herdrok}
if [[ ! -e $conf && ! -L $conf ]]; then
  mkdir -p ${conf:h}
  if [[ -d $repo-private ]]; then ln -s $repo-private $conf; say "linked $conf -> $repo-private (your private files)"
  else mkdir -p $conf; fi
fi
if [[ ! -f $conf/sessions.txt ]]; then
  cp $repo/sessions.example.txt $conf/sessions.txt
  say "made $conf/sessions.txt: only the default session. Add your own with: hs <name>"
fi

# --- 4. links --------------------------------------------------------------------
backup(){ local t=$1 b="$1.bak-$stamp" n=1; while [[ -e $b || -L $b ]]; do b="$1.bak-$stamp.$n"; n=$((n+1)); done; mv "$t" "$b"; print -- "  backed up $t -> ${b:t}"; }
link(){ # link <repo file> <target>
  local src=$repo/$1 dst=$2
  if [[ -L $dst && "$(readlink "$dst")" == "$src" ]]; then return; fi
  if [[ -e $dst || -L $dst ]]; then backup "$dst"; fi
  ln -s "$src" "$dst"; print -- "  linked $dst"
}
say "linking files into place"
for b in hs herdr-upgrade herdr-vibe-hook herdr-usage claude-statusline herdr-jev herdrok herdr-move herdr-sidebar; do link bin/$b $HOME/.local/bin/$b; done
link bin/hs $HOME/.local/bin/herdr-session        # the same command under its full name
# commands that left the repo (nb, hn, hf were replaced by hs): drop their dangling links
for l in $HOME/.local/bin/*(N@); do
  t=$(readlink "$l")
  if [[ $t == $repo/bin/* && ! -e $t ]]; then rm -f "$l"; print -- "  removed old link $l"; fi
done
link herdr/config.toml $HOME/.config/herdr/config.toml

# --- 5. login items (one per herdr session) ----------------------------------------
# one per sessions.txt line marked "yes": label | session ("" = default) | folder | log file
items=() login_sessions=()
while read -r sname sdir slogin _; do
  [[ -z $sname || $sname == \#* || $slogin != yes ]] && continue
  [[ $sdir == "~" ]] && sdir=$HOME; [[ $sdir == "~/"* ]] && sdir=$HOME/${sdir#\~/}
  login_sessions+=$sname
  if [[ $sname == default ]]; then items+=("dev.herdr.server||$sdir|$HOME/Library/Logs/herdr-launchd.log")
  else items+=("dev.herdr.session.$sname|$sname|$sdir|$HOME/Library/Logs/herdr-$sname-launchd.log"); fi
done < $conf/sessions.txt
# herdr-sidebar: groups helper agents under their Claude in every session (not a herdr session itself)
items+=("dev.herdrok.sidebar||$HOME|$HOME/Library/Logs/herdrok-sidebar.log")
say "login items"
for item in $items; do
  IFS='|' read -r label sess wd log <<< "$item"
  if [[ ! -d $wd ]]; then warn "$wd is missing: the ${sess:-default} session starts in your home folder instead. Clone the project there and rerun."; wd=$HOME; fi
  args=""; [[ -n $sess ]] && args="
    <string>--session</string>
    <string>$sess</string>"
  plist=$HOME/Library/LaunchAgents/$label.plist
  tmp=$(mktemp)
  # fill the template in zsh (no sed: paths may contain & | \), XML-escaping every value
  tpl=herdr-session; [[ $label == dev.herdrok.sidebar ]] && tpl=herdrok-sidebar
  content=$(<$repo/launchd/$tpl.plist.in)
  content=${content//@LABEL@/$(xml $label)}
  content=${content//@HOME@/$(xml $HOME)}
  content=${content//@WORKDIR@/$(xml $wd)}
  content=${content//@LOG@/$(xml $log)}
  content=${content//@SESSION_ARGS@/$args}
  print -r -- "$content" > $tmp
  if [[ -f $plist ]] && cmp -s $tmp $plist && launchctl print gui/$uid/$label >/dev/null 2>&1; then
    rm -f $tmp; print -- "  $label unchanged, left running"; continue
  fi
  if launchctl print gui/$uid/$label >/dev/null 2>&1; then
    print -- "  $label changed: restarting it (programs running in that session end)"
    launchctl bootout gui/$uid/$label 2>/dev/null || true
  fi
  mv $tmp $plist
  ok=""
  for try in 1 2 3 4 5; do  # bootout can still be finishing; retry briefly
    launchctl bootstrap gui/$uid $plist 2>/dev/null && { ok=1; break; }
    sleep 1
  done
  if [[ -n $ok ]]; then print -- "  $label loaded"; else warn "could not load $label; try: launchctl bootstrap gui/$uid $plist"; fi
done

# --- 6. agent integrations (installed by herdr itself, never copied) -----------------
istatus=$(herdr integration status 2>/dev/null || true)
for agent in claude codex grok opencode; do
  # Claude's installer puts claude in ~/.local/bin, which may not be on PATH yet on a fresh Mac
  command -v $agent >/dev/null || [[ -x $HOME/.local/bin/$agent ]] || { print -- "  $agent not installed, skipping its herdr integration"; continue; }
  if [[ "$istatus" == *"$agent: current"* ]]; then print -- "  $agent integration current"; continue; fi
  # herdr refuses opencode until its config folder exists (a fresh opencode may not have made it yet)
  [[ $agent == opencode ]] && mkdir -p ${XDG_CONFIG_HOME:-$HOME/.config}/opencode
  say "herdr integration install $agent"; herdr integration install $agent || warn "herdr integration install $agent failed"
done

# --- 6a. Claude skills ---------------------------------------------------------------
# herdr-review (repo): Claude opens a pane beside itself and has codex, grok or opencode review there.
# herdr: Herdr's own guide to its CLI for agents, written from the installed herdr, so it
# matches that version (rerun install.sh after a herdr upgrade to refresh it).
if command -v claude >/dev/null || [[ -x $HOME/.local/bin/claude ]]; then
  mkdir -p $HOME/.claude/skills
  link claude/skills/herdr-review $HOME/.claude/skills/herdr-review
  hskill=$(herdr --skill 2>/dev/null || true)
  if [[ -n $hskill ]]; then
    f=$HOME/.claude/skills/herdr/SKILL.md; mkdir -p ${f:h}
    if [[ -f $f && "$(<$f)" == "$hskill" ]]; then print -- "  herdr skill for Claude current"
    else [[ -e $f ]] && backup $f; print -r -- "$hskill" > $f; print -- "  wrote $f (from herdr --skill)"; fi
  else
    warn "herdr --skill printed nothing; Claude's herdr skill not written"
  fi
  # Claude status line: plan usage in Claude, saved for herdr-usage (Herdr's tab bar).
  # Set only when there is none; an existing status line of the owner's is never replaced.
  cs=$HOME/.claude/settings.json
  slstate=$(python3 -I -c 'import json,sys
try: d=json.load(open(sys.argv[1]))
except FileNotFoundError: d={}
except ValueError: print("bad"); raise SystemExit
c=(d.get("statusLine") or {}).get("command") if isinstance(d.get("statusLine"),dict) else d.get("statusLine")
print("none" if not c else "ours" if c==sys.argv[2] else "other")' $cs $HOME/.local/bin/claude-statusline 2>/dev/null || echo bad)
  case $slstate in
    ours)  print -- "  Claude status line current" ;;
    none)  if [[ -e $cs ]]; then cp -p $cs $cs.bak-$stamp; print -- "  backed up $cs -> ${cs:t}.bak-$stamp"; fi
           python3 -I -c 'import json,sys,os
p=sys.argv[1]
try: d=json.load(open(p))
except FileNotFoundError: d={}
d["statusLine"]={"type":"command","command":sys.argv[2],"padding":0}
t=p+".tmp"; json.dump(d,open(t,"w"),indent=2); open(t,"a").write("\n"); os.replace(t,p)' $cs $HOME/.local/bin/claude-statusline
           print -- "  Claude status line set: plan usage in Claude and in Herdr's tab bar" ;;
    other) warn "you have your own Claude status line, left as it is. For Claude's numbers in Herdr's tab bar, pipe its input through $HOME/.local/bin/claude-statusline too (see AGENTS.md 6d)" ;;
    *)     warn "$cs is not valid JSON; Claude status line not set" ;;
  esac
fi

# --- 6b. plugins (plugins.txt: id, repo, pinned commit) ------------------------------
# Never --yes: Herdr shows its trust preview and asks you. So plugins are installed only
# when this runs in a real terminal; otherwise the exact commands are printed for you.
# (Loop over an array, not `grep | while read`: that would feed the pipe to Herdr's prompt.)
say "plugins"
installed=$(herdr plugin list --json 2>/dev/null || true)
plugin_lines=(${(f)"$(grep -vE '^[[:space:]]*(#|$)' $repo/plugins.txt)"})
for line in $plugin_lines; do
  read -r pid prepo pref _ <<< "$line"
  if [[ "$installed" == *"\"plugin_id\":\"$pid\""* ]]; then print -- "  $pid installed"; continue; fi
  if [[ -t 0 && -t 1 ]]; then
    say "herdr plugin install $prepo --ref $pref   (Herdr asks you to confirm)"
    herdr plugin install $prepo --ref $pref || warn "plugin $pid was not installed"
  else
    warn "plugin $pid not installed. Run this in a terminal and confirm Herdr's prompt:  herdr plugin install $prepo --ref $pref"
  fi
done

# --- 6c. Mistral Vibe: hooks that report its state to Herdr ----------------------------
# Herdr has no built-in Vibe support. vibe/herdr-hooks.toml is kept as one marked block in
# ~/.vibe/hooks.toml: the user's own hooks around it are left alone; the file is backed up
# before any change; an edited or outdated block is replaced with the repo's version.
if command -v vibe >/dev/null || [[ -x $HOME/.local/bin/vibe ]]; then
  vh=$HOME/.vibe/hooks.toml
  block=$(<$repo/vibe/herdr-hooks.toml)
  begin=${${(f)block}[1]}; end=${${(f)block}[-1]}
  mkdir -p $HOME/.vibe
  if [[ ! -e $vh ]]; then
    print -r -- "$block" > $vh; print -- "  created $vh with the Herdr hooks"
  else
    cur=$(<$vh)
    if [[ $cur == *"$begin"*"$end"* ]]; then
      before=${cur%%"$begin"*}; after=${cur#*"$end"}
      new="${before}${block}${after}"
    else
      new="${cur}"$'\n\n'"${block}"
    fi
    if [[ $new == $cur ]]; then print -- "  Vibe hooks for Herdr unchanged"
    else backup $vh; print -r -- "$new" > $vh; print -- "  updated $vh (Herdr hooks block)"; fi
  fi
else
  print -- "  vibe not installed, skipping its Herdr hooks"
fi

# --- 7. checks -------------------------------------------------------------------
say "checking"
for sess in $login_sessions; do
  ok=""
  for try in 1 2 3 4 5 6 7 8 9 10; do
    if [[ $sess == default ]]; then st=$(herdr status server 2>/dev/null || true); else st=$(HERDR_SESSION=$sess herdr status server 2>/dev/null || true); fi
    [[ "$st" == *"status: running"* ]] && { ok=1; break; }
    sleep 1
  done
  [[ -n $ok ]] && print -- "  $sess session running" || warn "$sess session is not running; see ~/Library/Logs/herdr-*launchd.log"
done
rc=$(herdr server reload-config 2>/dev/null || true)
[[ "$rc" == *'"diagnostics":[]'* ]] && print -- "  config loads with no warnings" || warn "herdr config reload reported: $rc"
# ~/.local/bin on PATH: added to ~/.zprofile unless one of zsh's startup files already does it.
# This terminal keeps its old PATH either way, so the last lines below say what to do.
pathline='export PATH="$HOME/.local/bin:$PATH"' newpath=""
if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
  newpath=1 zd=${ZDOTDIR:-$HOME}
  if grep -qsE '^[^#]*PATH.*\.local/bin' $zd/.zshenv $zd/.zprofile $zd/.zshrc; then
    print -- "  ~/.local/bin is already in your zsh startup files"
  elif { print -r -- $'\n# added by herdrok: its commands (hs, herdrok, ...) are in ~/.local/bin\n'"$pathline" >> $zd/.zprofile } 2>/dev/null; then
    print -- "  added ~/.local/bin to your PATH in $zd/.zprofile"
  else
    warn "could not write $zd/.zprofile. Add this line to it yourself:  $pathline"
  fi
fi

# --- 8. manual steps ------------------------------------------------------------
print -- ""
print -- "Manual steps (once per Mac):"
print -- "  - iTerm2 > Settings > Profiles > Keys > Left Option key: Esc+   (Herdr and Claude alt shortcuts need it)"
print -- "  - claude auth login   (if Claude Code is not logged in yet)"
print -- ""
print -- "herdrok $(<$repo/VERSION) installed. Updates: herdrok update (herdrok update --check only looks)"
if (( ${#warnings} )); then print -- "Done, with ${#warnings} warning(s) above."; else print -- "Done. Run hs (or herdr-session) to pick a session. Cheat sheets: hs help / hs keys"; fi
if [[ -n $newpath ]]; then
  print -- ""
  print -- "This terminal can't find hs yet. Open a new terminal, or run this here first:"
  print -r -- "  $pathline"
fi
