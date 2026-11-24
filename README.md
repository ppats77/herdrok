<div align="center">

# 🐑 herdrok

**A ready-made [Herdr](https://herdr.dev) setup for macOS.**
**Herd Claude, Codex, Grok and Vibe from one terminal, one session per project.**

[![macOS](https://img.shields.io/badge/macOS-Apple%20silicon-000000?logo=apple&logoColor=white)](#-quick-start)
[![Herdr](https://img.shields.io/badge/Herdr-0.9%2B-8839ef)](https://herdr.dev)
[![Shell](https://img.shields.io/badge/zsh%20%2B%20python3-no%20dependencies-4EAA25?logo=gnubash&logoColor=white)](#-under-the-hood)
[![Tests](https://img.shields.io/badge/tests-8%20suites%20·%20stubbed-40a02b)](#-tests)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

[Quick start](#-quick-start) · [What you get](#-what-you-get) · [Daily use](#-daily-use) · [Your own files](#-your-own-files-stay-yours) · [Under the hood](#-under-the-hood) · [AGENTS.md](AGENTS.md)

</div>

---

```text
┌─ work ───────────────────┬──────────────────────────────────────────────────────────────────┐
│ ● api-refactor           │  claude  ·  ~/code/work                                          │
│   main                   │                                                                  │
│ ▲ fix-login   needs you  │  ✻ Running the test suite…                                       │
│   fix/login              │                                                                  │
│ ✓ docs        done       │                                                                  │
│                          ├──────────────────────────────┬───────────────────────────────────┤
│ agents                   │  ↳ codex review              │  ↳ grok review                    │
│  ● claude    working     │  Reviewing 3 changed files…  │  No blocking findings.            │
│    ↳ codex   working     │                              │                                   │
│    ↳ grok    done        │                              │                                   │
├──────────────────────────┴──────────────────────────────┴───────────────────────────────────┤
│ 1 main  2 tests              Claude wk 8% · 5h 3%  │  Codex wk 1%  │  Grok 23%              │
└─────────────────────────────────────────────────────────────────────────────────────────────┘
```

<sub>A sketch of a session: spaces in the sidebar, agents waiting for you marked ▲, reviewers grouped under the Claude they work for, and every plan's usage in the tab bar.</sub>

## ✨ What you get

| | |
|---|---|
| 🗂️ **One session per project** | `hs work` opens (or makes) a Herdr session that starts in its project folder, so each project's Claude finds its own memory. A full-screen menu for everything else. |
| 🚀 **Sessions that start at login** | Mark a session `yes` and it becomes a macOS login item that launchd keeps alive. |
| 📊 **Plan usage at a glance** | Claude, Codex and Grok usage in Herdr's tab bar, refreshed every minute. Claude's also shows in Claude's own status line, and [ClaudeMeter](https://github.com/eddmann/ClaudeMeter) puts it in the menu bar. |
| 👀 **Reviews you can watch** | Tell Claude *"have codex review this in herdr"*: the reviewer opens in a pane beside it, where you can watch it and talk to it. |
| 🤖 **Fewer "may I run this?" prompts** | A tip to let Codex's own reviewer handle routine approvals, plus `herdr-jev`, an optional watcher that lets TypeSafe's Jev answer the routine ones, behind a fixed deny list. |
| 🌀 **Mistral Vibe support** | Hooks that report Vibe's state to Herdr, which has no built-in Vibe support. |
| 🔌 **Curated plugins** | [reviewr](https://github.com/persiyanov/herdr-reviewr) for diffs and [file-viewer](https://github.com/smarzban/herdr-file-viewer) for files, each pinned to a reviewed commit, plus [lazygit](https://github.com/jesseduffield/lazygit) in a popup. |
| ⬆️ **Safe upgrades** | `herdr-upgrade` updates Herdr and restarts only the sessions still running the old binary, after telling you which agents would be interrupted. `herdrok update` brings herdrok itself to the newest release and shows what changed. |
| 🔒 **Nothing personal in the repo** | Your session list lives in `~/.config/herdrok`, ideally in a private repo of your own. A test makes sure your private words never get committed here. |

## 🚀 Quick start

You need an Apple silicon Mac, [Homebrew](https://brew.sh), iTerm2 and the GitHub CLI.

```sh
gh repo clone ppats77/herdrok ~/code/herdrok     # must be exactly this folder
~/code/herdrok/install.sh
```

Then, once per Mac:

1. iTerm2 → Settings → Profiles → Keys → **Left Option key: Esc+** (Herdr's and Claude's `alt` shortcuts need it).
2. `claude auth login`, if Claude Code isn't logged in yet.
3. If the installer says `~/.local/bin` is not on your PATH, add `export PATH="$HOME/.local/bin:$PATH"` to `~/.zprofile` and open a new terminal.

<details>
<summary><b>What the installer does</b> (safe to run again at any time)</summary>

- `brew install` herdr, glow, lazygit and fzf if they are missing, plus the ClaudeMeter menu bar app (cask `eddmann/tap/claudemeter`).
- Links the repo's commands and Herdr config into place (`~/.local/bin`, `~/.config/herdr`). Anything it replaces is backed up as `*.bak-<date-time>`.
- Creates your own config folder, `~/.config/herdrok`, if it is missing (see [below](#-your-own-files-stay-yours)).
- Creates and starts a login item for each session marked `yes`. Rerunning restarts only the login items that changed.
- Installs Herdr's Claude, Codex and Grok integrations, Claude's herdr skills and a Claude status line (it never replaces a status line you already have).
- Adds Herdr status hooks to Mistral Vibe, keeping any hooks of your own.
- Installs the plugins only in a real terminal, where Herdr shows its trust preview and you confirm. It never passes `--yes`.
- Checks that every login session runs and that the config loads with no warnings.

</details>

A fresh install is a blank slate: one session, `default` (your home folder, starts at login). You add your own as you go.

## ⌨️ Daily use

```sh
hs                 # full-screen menu: open, make or close a session (esc goes back)
hs work            # open the work session; a new name makes a new session in this folder
hs close work      # stop it (asks first); its spaces come back next time
hs help            # your workflow sheet       · in Herdr: ctrl+b i
hs keys            # the shortcuts cheat sheet · in Herdr: ctrl+b shift+i
herdr-upgrade      # update Herdr, restart sessions still on the old version (asks first)
herdrok update     # update herdrok itself to the newest release (--check only looks)
```

Spaces are handled inside Herdr: `ctrl+b shift+n` makes one, `shift+w` renames it, `shift+d` closes it. In iTerm2, the tab is named after the session, in capitals (`hs work` → **WORK**).

| Key | Does |
|---|---|
| `ctrl+b` `i` / `shift+i` | Workflow sheet / shortcuts sheet, in a popup |
| `ctrl+b` `d` | reviewr: review an agent's diff, send line comments back |
| `ctrl+b` `f` / `shift+f` | File viewer: read-only and git-aware, in a split or a tab |
| `ctrl+b` `y` | lazygit in the active pane's folder |

## 🔒 Your own files stay yours

Nothing personal lives in this repo. Your files live in `~/.config/herdrok/` (or wherever `$HERDROK_CONFIG` points):

| File | What it is |
|---|---|
| `sessions.txt` | Every session: name, start folder, start at login. Required; made from [sessions.example.txt](sessions.example.txt) on first install and never overwritten. |
| `workflow.md` | Your own cheat sheet for `hs help` and `ctrl+b i`. Optional; without it you get the shortcuts sheet. |
| `private-words.txt` | One word per line (`#` lines skipped). `tests/test_files.zsh` fails if any file in this repo contains one. Optional, but a good guard. |

```text
# name    start folder        start at login
default   ~                   yes
work      ~/code/work         yes
blog      ~/Projects/blog     no
```

**Sync your files between Macs with a private repo.** Keep it beside this one at `~/code/herdrok-private`. If `~/.config/herdrok` doesn't exist yet, `install.sh` links it to that folder. On each Mac: clone both repos, then run `install.sh`.

```mermaid
flowchart LR
  subgraph pub["~/code/herdrok · this public repo"]
    bin["bin/hs, herdr-upgrade,<br/>herdr-usage, herdr-jev…"]
    cfg["herdr/config.toml"]
    inst["install.sh"]
  end
  subgraph priv["~/code/herdrok-private · your private repo"]
    sess["sessions.txt"]
    wf["workflow.md"]
  end
  inst -- links --> lb["~/.local/bin"]
  inst -- links --> hc["~/.config/herdr/config.toml"]
  inst -- links --> mine["~/.config/herdrok"]
  mine -.-> priv
  inst -- "one login item per 'yes'" --> la["~/Library/LaunchAgents"]
  la --> herdr(("Herdr sessions"))
  sess -. "read by hs" .-> herdr
```

## 🧠 Under the hood

<details>
<summary><b>📊 Plan usage in the tab bar</b></summary>

`herdr-usage` prints one line, `Claude wk 8% · 5h 3%  │  Codex wk 1%  │  Grok 23%`, which Herdr runs every minute.

- **Claude:** from Claude Code itself. The installer's `claude-statusline` saves what Claude passes to its status line. Local only.
- **Codex:** the newest `rate_limits` entry in Codex's own session logs. Local only.
- **Grok:** Grok's CLI can't report usage to scripts yet, so it asks Grok's billing server with the login Grok saved, at most every 5 minutes. The token goes to curl on stdin, never on a command line, and is never stored. Only the percentage is cached.

A value whose reset time has passed shows 0%, and stale values show their age.
</details>

<details>
<summary><b>👀 Reviews you can watch</b></summary>

Say *"have codex review this in herdr"* (or grok, or both) to a Claude running in Herdr. The `herdr-review` skill opens a narrower pane beside it and starts the reviewer there, shown as `↳ codex review`. Claude waits for the reviewer and checks its findings, and you can watch and talk to the reviewer the whole time. If `~/.codex/review.config.toml` exists, codex starts with that profile (`-p review`). Make it a profile with no permission questions, so the review runs on its own.
</details>

<details>
<summary><b>🤖 Fewer approval prompts in Codex</b></summary>

**Start with Codex's own reviewer.** Put this at the top level of `~/.codex/config.toml`:

```toml
approval_policy    = "on-request"
sandbox_mode       = "workspace-write"
approvals_reviewer = "auto_review"
```

Every Codex then writes freely inside its folder and sends out-of-sandbox requests to Codex's auto-reviewer instead of asking you.

**`herdr-jev` handles what still reaches you (a trial).** `herdr-jev work` watches a session. When Codex stops with *"Would you like to run the following command?"*, a fixed deny list in code runs first: `rm`, `sudo`, `git push`, deploys, `curl`, secrets and more always stay with you. Then [Jev](https://docs.typesafe.ai) judges whether the command is routine and whether it is risky. It starts in watch mode: it only tells you what it would do. With `--act`, it presses "Yes, proceed" only when Jev is very sure. Every decision is logged in `~/.cache/herdrok/jev-log.jsonl`. Your key is read from the Keychain, never from a file:

```sh
security add-generic-password -a "$USER" -s typesafe-api-key -w
```
</details>

<details>
<summary><b>⬆️ Upgrading Herdr</b></summary>

`herdr-upgrade` runs `brew upgrade herdr`, then restarts every login session whose server still runs an old binary. It also catches sessions a previous run missed. It counts the agents that would be interrupted and asks first (`-y` doesn't ask). A restart keeps spaces, tabs and folders, and Claude sessions resume. Sessions you started with `hs` are never restarted behind your back; it tells you how to restart them yourself. Afterwards, rerun `install.sh` once to refresh Claude's herdr skill.
</details>

<details>
<summary><b>📦 Updating herdrok</b></summary>

herdrok has releases: a [`VERSION`](VERSION), a [`CHANGELOG.md`](CHANGELOG.md) and a tag `vX.Y.Z` for each one.

```sh
herdrok version          # what you have
herdrok update --check   # is there something newer? (exit 10 if so; handy in scripts)
herdrok update           # get it: shows what changed, then reruns install.sh
```

The update never overwrites your edits. If your clone has local changes, local commits or another branch checked out, it stops, changes nothing and tells you what to do.
</details>

<details>
<summary><b>🔄 Keeping Macs in sync</b></summary>

The installed files are links into the repos:

```sh
herdrok update                       # this setup
git -C ~/code/herdrok-private pull   # your own sessions and sheets
```

After a change to `herdr/config.toml`, reload every running session:

```sh
for s in $(awk '!/^[[:space:]]*(#|$)/ {print $1}' ${HERDROK_CONFIG:-$HOME/.config/herdrok}/sessions.txt); do
  if [[ $s == default ]]; then herdr server reload-config; else HERDR_SESSION=$s herdr server reload-config; fi
done 2>/dev/null
```

After a change to `install.sh`, the login item template or a `yes`/`no` in `sessions.txt`, rerun `install.sh`. It restarts only the login items that changed.
</details>

<details>
<summary><b>🗑️ Removing it</b></summary>

```sh
for p in ~/Library/LaunchAgents/dev.herdr.*.plist(N); do
  launchctl bootout gui/$(id -u)/${p:t:r}; rm $p
done
rm ~/.local/bin/{hs,herdr-session,herdr-upgrade,herdr-usage,herdr-jev,herdrok,claude-statusline,herdr-vibe-hook}
rm ~/.config/herdr/config.toml ~/.claude/skills/herdr-review
ls ~/.local/bin/*.bak-* ~/.config/herdr/*.bak-*   # restore any of these with mv
```

If you want, also run `herdr integration uninstall claude` / `codex`, `brew uninstall herdr glow`, remove the `statusLine` from `~/.claude/settings.json`, and remove the herdrok block from `~/.vibe/hooks.toml`. `~/.config/herdrok` is yours and is left alone.
</details>

## 🧪 Tests

Every script is tested against stubs: `brew`, `herdr`, `launchctl`, `curl`, the Keychain, `claude` and `codex` are all fake, so nothing on your Mac is touched.

```sh
for t in tests/test_*.zsh; do zsh $t | tail -1; done
```

| Suite | Covers |
|---|---|
| `test_files` | No usernames or private words in the repo, scripts parse, keys don't clash |
| `test_hs` | Menus, open/new/close, folders, iTerm tab names, cheat sheets |
| `test_install` | A full install in a fake home, reruns, backups, login items, plugins, Vibe hooks |
| `test_upgrade` | Slow and stuck servers, sessions that are down, sessions started on demand |
| `test_usage` | Usage line and status line, fake Grok server |
| `test_vibe_hook` | Vibe hook payloads → Herdr state |
| `test_jev` | Deny list, Jev answers and failures, the key never on a command line |
| `test_update` | Versions and updates against a local git origin, refusing to overwrite local work |

## 🤝 For AI agents

Working on this setup as an agent, or fixing a broken install? Read **[AGENTS.md](AGENTS.md)** first. It maps every file, explains every design decision and lists the known gotchas.

## 🙏 Credits

[Herdr](https://herdr.dev) does the real work. Thanks also to [herdr-reviewr](https://github.com/persiyanov/herdr-reviewr), [herdr-file-viewer](https://github.com/smarzban/herdr-file-viewer), [ClaudeMeter](https://github.com/eddmann/ClaudeMeter), [glow](https://github.com/charmbracelet/glow), [lazygit](https://github.com/jesseduffield/lazygit) and [fzf](https://github.com/junegunn/fzf). The Grok usage method comes from [herdr-status-ui-bar](https://github.com/speardragon/herdr-status-ui-bar) (MIT).

## 📄 License

[MIT](LICENSE)
