# AGENTS.md: herdrok, for an AI agent working on this repo

You are probably here because something in the owner's Herdr setup isn't working on this
Mac, or because the owner wants to change it. This file explains the whole setup so you
can debug or change it without guessing. Read it fully before changing anything.

"The owner" is the person whose Mac this is. Answer first, in short, plain sentences.
Explain what you found and what you will change, in plain words, before you change it.

## 1. What this is

- **Herdr** (https://herdr.dev, Homebrew formula `herdr`, tested with 0.9.5) is a terminal
  multiplexer for AI coding agents, similar to tmux. It runs a background **server** that
  owns the terminals; the `herdr` command is a **client** that attaches to it. Closing the
  terminal window does not stop anything.
- **herdrok** (this repo) holds a Herdr config, helper commands, a shortcuts cheat sheet,
  and an installer. It lives at **`~/code/herdrok` on every Mac**. The installed files are
  **symlinks into this repo**, so editing an installed file edits the repo.
- **This repo is public and holds nothing personal.** The owner's own session list and
  sheets live outside it, in `~/.config/herdrok/` (section 4). Keep it that way.
- The same repo works for any macOS user, also on several Macs with different usernames.
  Nothing in the repo may contain a username: always use `$HOME`.
- Herdr's own docs for agents: `https://herdr.dev/llms.txt` (debugging) and
  `herdr --skill` (controlling panes, agents and workspaces from the CLI). `herdr --help`
  points to both.

## 2. Vocabulary

| Word | Meaning |
|---|---|
| session | One Herdr server with its own sidebar. Every session is a line in `~/.config/herdrok/sessions.txt`. A fresh install has one, `default` (home folder, starts at login); the owner adds more with `hs <name>`. |
| space (workspace) | An entry in the sidebar. One space per task works well. |
| tab / pane | Tabs inside a space; panes are splits inside a tab. |
| prefix | `ctrl+b`. Herdr keys are "press ctrl+b, let go, press the key". |
| agent | A recognised AI CLI (Claude Code, Codex, Grok) running in a pane; Herdr shows its state (working / needs you / idle). |
| config folder | `$HERDROK_CONFIG`, default `~/.config/herdrok/`: the owner's own files (section 4). |

## 3. File map

| Repo path | Installed as | Notes |
|---|---|---|
| `bin/hs` | `~/.local/bin/hs` and `~/.local/bin/herdr-session` (symlinks) | session menu (open, new, close); `hs help`, `hs keys` (section 5) |
| `bin/herdr-upgrade` | `~/.local/bin/herdr-upgrade` (symlink) | brew upgrade + restart the login-item sessions |
| `bin/herdrok` | `~/.local/bin/herdrok` (symlink) | `herdrok version`, `herdrok update [--check]`: updates this clone from GitHub (section 5a) |
| `VERSION`, `CHANGELOG.md` | not installed | the release number and what changed in each release (section 5a) |
| `bin/herdr-sidebar` | `~/.local/bin/herdr-sidebar` (symlink) | agents list: each space's first agent shows the space, later agents sit under it as `↳ <name>` (section 6) |
| `bin/herdr-move` | `~/.local/bin/herdr-move` (symlink) | reorder spaces in the sidebar through Herdr's socket API (section 6f) |
| `bin/herdr-usage` | `~/.local/bin/herdr-usage` (symlink) | plan usage line for Herdr's tab bar (section 6d) |
| `bin/herdr-jev` | `~/.local/bin/herdr-jev` (symlink) | trial: Jev answers routine Codex command approvals (section 6e) |
| `bin/claude-statusline` | `~/.local/bin/claude-statusline` (symlink) + `statusLine` in `~/.claude/settings.json` | Claude's status line; saves Claude's plan usage (section 6d) |
| `bin/herdr-vibe-hook` | `~/.local/bin/herdr-vibe-hook` (symlink) | Vibe hooks → Herdr state (section 6a) |
| `vibe/herdr-hooks.toml` | a marked block in `~/.vibe/hooks.toml` | the 5 Vibe hooks (section 6a) |
| `herdr/config.toml` | `~/.config/herdr/config.toml` (symlink) | shared by all sessions |
| `launchd/herdr-session.plist.in` | one generated file per login item in `~/Library/LaunchAgents/` | generated, NOT symlinks |
| `launchd/herdrok-sidebar.plist.in` | `~/Library/LaunchAgents/dev.herdrok.sidebar.plist` (generated) | login item that keeps `herdr-sidebar` running (section 6) |
| `cheatsheets/shortcuts.md` | read in place | `hs keys`, popup `ctrl+b shift+i`; also `hs help` when there is no `workflow.md` |
| `sessions.example.txt` | copied once to `~/.config/herdrok/sessions.txt` | the starting list: only `default ~ yes` (section 4) |
| `plugins.txt` | read by install.sh | Herdr plugins, pinned to commits (section 6b) |
| `claude/skills/herdr-review/` | `~/.claude/skills/herdr-review` (symlink) | Claude starts a codex/grok/opencode reviewer in a pane beside it (section 6c) |
| (generated) | `~/.claude/skills/herdr/SKILL.md` | written by install.sh from `herdr --skill` (section 6c) |
| `install.sh` | run in place | idempotent installer |
| `tests/` | not installed | `test_files.zsh`, `test_install.zsh`, `test_upgrade.zsh`, `test_vibe_hook.zsh`, `test_hs.zsh`, `test_usage.zsh`, `test_jev.zsh`, `test_update.zsh`, `test_move.zsh`, `test_sidebar.zsh`, `stubs/`, `stubs-usage/`, `stubs-jev/`, `fixtures/` |

The owner's files, outside the repo (section 4):

| Path | Read by | Notes |
|---|---|---|
| `~/.config/herdrok/sessions.txt` | `hs`, `install.sh`, `herdr-upgrade`, `herdr-jev` | required; every session: name, start folder, start at login yes/no |
| `~/.config/herdrok/workflow.md` | `hs help`, popup `ctrl+b i` | optional; the owner's own workflow sheet |
| `~/.config/herdrok/private-words.txt` | `tests/test_files.zsh` | optional; words that must never be committed to this repo |

Files Herdr itself owns (never put them in the repo, never copy them between Macs):

- `~/.config/herdr/herdr.sock`, `herdr.log`, `herdr-server.log`, `herdr-client.log`, `session.json`: the default session.
- `~/.config/herdr/sessions/<name>/`: the same files for every other session.
- `~/.claude/hooks/herdr-agent-state.sh` plus a `SessionStart` entry in `~/.claude/settings.json`:
  written by `herdr integration install claude`. `~/.codex/herdr-agent-state.sh`: by
  `herdr integration install codex`.

## 4. The owner's files, sessions and login items

### Where personal files live

Everything personal sits in the config folder, `$HERDROK_CONFIG`, default
`~/.config/herdrok/`. The repo never holds a session list, project names or private notes.

- **`sessions.txt`** (required). `install.sh` creates it once from the repo's
  `sessions.example.txt` (only `default ~ yes`) if it is missing, and never overwrites it.
  `hs <name>` appends new sessions to it.
- **`workflow.md`** (optional). The owner's own cheat sheet. `hs help` and the `ctrl+b i`
  popup show it; without it they show the repo's `cheatsheets/shortcuts.md`.
- **`private-words.txt`** (optional). One word per line; lines starting with `#` are skipped.
  `tests/test_files.zsh` fails if any tracked file of this repo contains one of them
  (case-insensitive). It is a guard so private project names never get committed here.

### A private companion repo

To keep these files in sync between Macs, privately, keep them in a private git repo next to
this one, for example `~/code/herdrok-private`. If `~/.config/herdrok` does not exist yet and
a sibling folder `<repo>-private` exists (`~/code/herdrok-private`), `install.sh` links
`~/.config/herdrok` → that folder. Then a new session made with `hs` lands in the private repo:
commit and push it there, and `git pull` on the other Mac. If `~/.config/herdrok` already
exists, `install.sh` leaves it alone.

### A fresh install

With no config folder and no private repo, the owner gets a clean config: only the `default`
session (home folder, starts at login). New sessions come from `hs <name>` (current folder)
or the `hs` menu's "+ new session…" (picks a folder). They start when `hs` opens them. To
start one at login, change its third column to `yes` and rerun `install.sh`.

### sessions.txt and login items

**`sessions.txt` is the one list of sessions.** Each line: `<name> <start folder, ~ allowed>
<yes|no>`. `#` lines and empty lines are skipped. Folders can't contain spaces. Example:

```
default   ~                   yes
work      ~/code/work         yes
home      ~/Projects/home     no
```

- `install.sh` makes a login item for every `yes` line, and only for those (no session name
  is built into the code): default → `dev.herdr.server`, others → `dev.herdr.session.<name>`.
- `hs` uses the folder for opening the session and for its first space.
- `herdr-upgrade` restarts every listed session that has a login item. With no
  `sessions.txt` it falls back to `default` only.
- `hs` appends a line (`no`) for a new session, so it remembers its folder.

| Session | launchd label | Server command | WorkingDirectory | Log |
|---|---|---|---|---|
| default | `dev.herdr.server` | `herdr server` | its folder (usually `$HOME`) | `~/Library/Logs/herdr-launchd.log` |
| `<name>` | `dev.herdr.session.<name>` | `herdr --session <name> server` | its folder | `~/Library/Logs/herdr-<name>-launchd.log` |

Sessions marked `no` have no login item. `hs <name>` starts their server (`nohup herdr server`
from the start folder, in the owner's GUI login, so the Keychain works) and makes the first
space there; after a reboot they stay off until opened. `herdr-upgrade` does not restart them:
it names any that run an old version and says `hs close <s>`, then `hs <s>`.

One session per project works well: each one's Claude starts in the project folder and finds
that project's memory (section 5, `hs`).

Every login item has: `RunAtLoad`; `KeepAlive` with `SuccessfulExit=false` (restart only
after a crash, so `herdr server stop` really stops it); `ThrottleInterval 30`;
`LimitLoadToSessionType Aqua`; `ProcessType Interactive`; and
`PATH=$HOME/.local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin`.

Why each matters:

- **Aqua** = the logged-in desktop session. A server started from SSH or a background
  context cannot reach the macOS **Keychain**, and Claude Code keeps its login there.
  Symptom: Claude in a pane says it is not logged in. Check from inside a pane with
  `launchctl managername` (must print `Aqua`) and `claude auth status`.
- **PATH** is inherited by everything the server starts, including popup commands. The
  popups run `hs help` / `hs keys` by name, so `~/.local/bin` must be on it.
- **WorkingDirectory** must exist or launchd will not start the job. `install.sh` falls
  back to `$HOME` with a warning if a project folder is missing.

Talking to a session from the CLI: the default session needs no flag. For the others use
`herdr --session <name> ...` or `HERDR_SESSION=<name> herdr ...`. **Never set
`HERDR_SESSION` to an empty string**: herdr errors with "session name cannot be empty".
Unset it instead.

## 5. How each command works

### `hs` (also installed as `herdr-session`)

One command for **sessions only** (open, new, close); spaces are made, renamed and closed
inside Herdr. It replaced the older `nb`, `hn` and `hf` commands (`install.sh` removes their
dangling links).

- `hs`: a full-screen fzf menu (no `--height`; Catppuccin colours, light/dark from macOS,
  preview pane listing each session's spaces with status icons ● working ▲ needs you ✓ done
  ○ idle). Enter on a session opens it. "+ new session…" asks a name, then a folder;
  "✕ close a session…" lists running sessions. `esc` in those lists (or an empty answer)
  goes back to the session list; `esc` there quits. The menu is a loop in `menu()`;
  `esc_word` sets the header text. Without fzf or a terminal it falls back to a numbered
  menu read from stdin (that is what the tests drive).
- `hs <session>`: opens it (`herdr --session <s>`; `default` = plain `herdr`, never
  `--session default`, which would be a different session). Unknown names make a new session
  (server started with `HERDR_SESSION=<s> herdr server` in the background).
- `hs <session> <space>` is refused with a pointer to the Herdr keys (it used to make spaces).
- `hs close [session] [-y]`: `herdr server stop` for that session, after a `[y/N]` question
  (unless `-y`/`--yes`; the global `yes` must stay initialised to 0, or the menu path skips the
  question under `set -u`). Warns when agents are `working` or `blocked`, and when run from
  inside that same session. Herdr saves the spaces; launchd does not restart a clean stop
  (`KeepAlive SuccessfulExit=false`), so it stays closed until `hs <session>` or next login.
- **Starting a stopped session**: if its login item is loaded, `hs` runs
  `launchctl kickstart gui/<uid>/<label>` so launchd keeps managing it; only sessions without
  one are started with `nohup herdr server`.
- **Start folders come from `~/.config/herdrok/sessions.txt`** (section 4). `hs <new name>`
  saves the current folder there; the menu's "+ new session…" asks for one (current folder,
  `~/code/*`, `~/Projects/*`, or a typed path). If a start folder is missing, `hs` stops with
  a message.
- **A session with no spaces gets its first space from `hs`**:
  `herdr workspace create --label <session> --cwd <start folder>` before attaching. Herdr
  itself puts it in `$HOME`, whatever the client's or server's folder:
  `new_cwd = "follow"` has nothing to follow then. Every later space follows the active one.
  (`hs` also `cd -P`s to the folder before attaching; that alone does not help.)
- Why the start folder matters: Claude Code keeps memory per start folder, in
  `~/.claude/projects/<path-with-slashes-as-dashes>/memory/`. A Claude started in another
  folder does not see that project's notes. Do not "fix" a session by changing its folder
  without telling the owner this.
- Inside a Herdr pane (`HERDR_ENV=1`) it never attaches (Herdr refuses nested clients): it
  tells the owner to detach (`ctrl+b q`) and run `hs <s>`.
- In iTerm2 (`TERM_PROGRAM=iTerm.app`) it names the tab and window after the session, in
  capitals, before attaching (OSC 1 = tab, OSC 2 = window). For that to stick, Herdr's own title
  is off: `window_title = ""` in config.toml (its default `{hostname}: {workspace}` overwrote the
  tab, and Herdr has no session token). A tab renamed by hand in iTerm2 keeps its own name.
- Names: letters, digits, `.`, `_`, `-` only.
- `hs help` / `hs keys`: `hs help` shows `~/.config/herdrok/workflow.md`, or the repo's
  `cheatsheets/shortcuts.md` if there is none; `hs keys` shows `cheatsheets/shortcuts.md`
  (the repo is found with `${0:A:h:h}`). Both go through `glow`, run **detached from the
  terminal** (a `python3` `os.setsid()` wrapper) and piped into `less -R`, because glow hangs
  when it queries a terminal that doesn't answer. `HS_VIEWER=<cmd>` replaces the viewer
  (tests use `HS_VIEWER=echo`). `hs --help` prints usage.
- zsh trap hit while building it: a bare `local x` inside a loop **prints** `x=''` on the
  second pass; declare locals once, outside loops.
- Tests: `tests/test_hs.zsh` (stub herdr with fake sessions/spaces: `STUB_HS=1`).

### `herdr-upgrade`

`brew update`, `brew upgrade herdr`, then for each session in `sessions.txt` whose login item
is loaded, compares the **running server's version** (`herdr status server` → `version:`)
with `herdr --version`. Sessions that are stale or not running are the ones it (re)starts, so
running it again later finishes a restart that was skipped. It counts agents in those
sessions (a stopped session counts as 0, never an error), asks (or `-y`), then per session:
`herdr server stop`, waits up to `HERDR_UPGRADE_WAIT` seconds (default 15) for the launchd
job to have no pid, `launchctl kickstart` (or `kickstart -k` if the old process won't exit:
a plain kickstart does nothing while the job still runs, and with `SuccessfulExit=false` a
cleanly stopped job is never restarted by launchd on its own), then waits for the new
version and exits 1 if any session didn't come back on it. A running server keeps the old
binary until it is restarted. `herdr update` (Herdr's self-updater) is not for Homebrew
installs. Sessions without a login item (started by `hs`) are never stopped here: if one runs
an old version it prints `hs close <s>, then hs <s>` for the owner to do when its agents are
idle. With no `sessions.txt` it only looks at `default`. Tested in `tests/test_upgrade.zsh`
(case F covers the on-demand sessions).

### `install.sh`

In order: check `Darwin arm64`, the repo is at `~/code/herdrok`, Homebrew exists →
`brew install` herdr/glow/lazygit/fzf if missing, and the ClaudeMeter cask
(`eddmann/tap/claudemeter`, menu bar plan usage; a failure is only a warning) → create folders → set up the config folder
(link `~/.config/herdrok` → `~/code/herdrok-private` if that exists and the config folder
does not; then create `sessions.txt` from `sessions.example.txt` if it is missing) → link
files (back up anything else at the target to `<path>.bak-<YYYYmmdd-HHMMSS>`) → render the
login item for each `yes` line to a temp file and compare with the installed one: identical
and loaded → leave it running; otherwise bootout (if loaded), write, bootstrap (retries 5x) →
`herdr integration install` for claude/codex/grok/opencode if that CLI exists and the integration isn't
`current` → Claude skills and status line (sections 6c, 6d) → plugins (6b) → Vibe hooks (6a)
→ check every `yes` session answers `status: running` (waits up to 10 s each), the config
reloads with `"diagnostics":[]`, and `~/.local/bin` is on PATH → print manual steps.

**Rerunning restarts only sessions whose login item changed. A restart ends every program
running in that session**, Claude sessions included. They are resumed, but anything they
were in the middle of is cut off.

## 5a. Versions and updates (`bin/herdrok`)

A release is a commit on `main` that bumps `VERSION` (semver: patch = fixes, minor = new
behaviour, major = something users must act on), adds an entry at the top of `CHANGELOG.md`,
and is tagged `vX.Y.Z`:

```sh
print 1.1.0 > VERSION   # and a "## 1.1.0 (date)" entry in CHANGELOG.md
git commit -am "herdrok 1.1.0" && git tag v1.1.0 && git push && git push --tags
```

Installed copies are git clones, so an update is a fast-forward:

- `herdrok version` prints `VERSION`.
- `herdrok update --check` fetches `origin main` and tags. Exit 0 = up to date (origin/main is
  already in HEAD), 10 = a newer version is out (prints both numbers), 1 = GitHub unreachable.
- `herdrok update` additionally refuses, changing nothing, when the clone is not on `main`,
  has uncommitted changes (it lists them and suggests `git stash`), or has local commits that
  are not on GitHub (`--ff-only` fails). Otherwise it fast-forwards, prints the CHANGELOG lines
  added since the old version, and reruns `install.sh` (which restarts only login items whose
  plist changed; check for working agents first, section 8 rule 1).
- `install.sh` prints the installed version at the end.
- Tests: `tests/test_update.zsh` (real git against a bare repo in a temp folder; the installer
  is swapped through `HERDROK_INSTALL`).

## 6. Config (`herdr/config.toml`)

It is Herdr's full default config (from `herdr --default-config`) with these changes:

- `onboarding = false`
- `[theme] auto_switch = true`: follow the terminal's light/dark mode
- `[ui.toast] delivery = "terminal"`: desktop notifications through iTerm2
- `[ui] agent_panel_sort = "spaces"`: agents grouped under their space, so reviewers labelled
  `↳ codex review` sit under the Claude they work for (section 6c). The alternative is
  `"priority"` (blocked, done, working first); the space list's dots still show what needs you
- `[ui.sidebar.agents.rows_by_agent]`: one line per agent. claude = `state_icon machine $space tab`
  + `$sub` in dark yellow (`#b58900`); codex, grok and opencode = `state_icon` + `$space` + `agent`
  in dark yellow. Herdr's rows can't tell a space's main agent from a helper, so
  `bin/herdr-sidebar` (login item `dev.herdrok.sidebar`, log `~/Library/Logs/herdrok-sidebar.log`)
  does it: every 3 s, over each running session's socket. Herdr lists a space's agents in pane
  order; the first is the main agent and gets the pane token `$space` = the space's name (whatever
  its kind: a space can be run by codex with Claude and grok as its sub-agents). Every later agent
  is a sub-agent labelled `⠀⠀↳ <name>` (the review skill's name, else its agent name such as
  `codex-745` or `tukomo-fable`, else its kind; the indent is two blank Braille cells because Herdr
  strips ordinary spaces from labels): a Claude gets it as the pane token `$sub` (its row has no
  agent label), any other agent as its display label. Source `herdrok.sidebar`; the last report
  wins, so it overrides the skill's unindented label. It never sets a Claude's display label. If
  the login item is not running, Claude rows show only their state icon (the space name comes
  from `$space`): check `launchctl print gui/$(id -u)/dev.herdrok.sidebar`. Debug:
  `herdr-sidebar --once` (prints what it changed), `herdr pane get <pane>`. Tests:
  `tests/test_sidebar.zsh` (fake sockets)
- `prefix+y` popup: `cd "${HERDR_ACTIVE_PANE_CWD:-.}" && exec lazygit` (90% × 85%). Herdr sets
  `HERDR_ACTIVE_PANE_CWD` for custom commands; lazygit comes from Homebrew via `install.sh`
- Two `[[keys.command]]` popups at the end: `prefix+i` → `hs help`,
  `prefix+shift+i` → `hs keys` (85% × 85%)
- `[ui.sidebar.spaces] rows = [["state_icon", "workspace"], ["$work_branch"]]`: the second
  sidebar line shows the branch a space reports, not the checkout's branch (useful when every
  space starts in the same checkout, where the built-in row only ever says `main`). Report it
  with `herdr workspace report-metadata <workspace-id> --source <any name> --token
  "work_branch=<branch>"`; spaces that report nothing show an empty line. For Herdr's own
  branch row, put back `["branch", "git_status"]`.

Edit it in the repo, then `herdr server reload-config` in each running session (the loop in
README "Keeping Macs in sync" goes through `sessions.txt`; section 4 for how to address a
session). Reload output `"diagnostics":[]` means no problems. Invalid values fall back to
defaults with a warning in the server log. `herdr config reset-keys` backs up the config and
removes custom keys if bindings get badly broken.

## 6a. Agents Herdr tracks

| Agent | How Herdr knows its state | Set up by |
|---|---|---|
| Claude Code | built-in screen detection + `herdr integration install claude` (session resume hook) | `install.sh` |
| Codex | built-in + `herdr integration install codex` | `install.sh` |
| Grok | built-in + `herdr integration install grok` | `install.sh` |
| opencode | built-in + `herdr integration install opencode` (plugins in `~/.config/opencode`) | `install.sh` |
| Mistral Vibe | **not built into Herdr 0.9.5**: Vibe's own hooks call `herdr pane report-agent` | `install.sh` (when `vibe` exists) |

**opencode in detail.** Herdr 0.9.5 ships integration v13, which covers opencode 2 (its TUIs share
one background server, so a TUI plugin reports for its own pane): `plugins/herdr-agent-state.js`,
`herdr-tui-session.js`, `herdr-opencode/tui.js`, plus entries in `tui.jsonc` and `cli.json`, all in
`~/.config/opencode`. herdr writes them; they are not in this repo. A running opencode (and its
background server, `opencode service`) loads them only after a restart. Not part of the opencode
support: a plan usage entry in the tab bar (opencode has no single plan) and `herdr-jev`.
Reviews by opencode: section 6c. Remove with `herdr integration uninstall opencode`.

**Vibe in detail.** Herdr's agent list is compiled in (`src/detect/mod.rs`), so a detection
manifest for an unknown agent is ignored; upstream declined native Vibe support (herdr issue
#6017, closed 2026-11-15). Instead:

- `vibe/herdr-hooks.toml` is kept as one marked block (`# >>> herdrok: Herdr status for Mistral
  Vibe` … `# <<< …`) in `~/.vibe/hooks.toml`. The owner's own hooks outside the block are kept;
  the file is backed up before any change; an edited block is replaced by the repo version.
- Every hook runs `bin/herdr-vibe-hook` (linked to `~/.local/bin`), which reads Vibe's JSON
  payload from stdin and reports with `--source herdrok.vibe --agent vibe` and a microsecond
  `--seq`: `session_start` → idle + `--agent-session-id <id>` + resume `vibe --resume <id>`;
  `pre_agent` → working; `notification` approval_requested/question_asked → blocked;
  turn_completed/turn_failed and `post_agent` (`match = "main"`) → idle (Herdr shows "done"
  until the pane is seen); `session_end` → `pane release-agent`.
- The hook **never prints to stdout and always exits 0**: in Vibe that means "pass through",
  so it can't block or alter a turn. It ignores subagents (`parent_session_id` set) and does
  nothing outside a Herdr pane (`HERDR_ENV`/`HERDR_PANE_ID` unset).
- Verified: Vibe's own loader accepts the 5 hooks with no issues; against real Herdr a pane
  went idle → working → blocked → done. Herdr drops reported state when the pane sits at a
  bare shell prompt, so test with a foreground process (`herdr pane run <pane> 'sleep 90'`).
- Not verified yet: a full live Vibe turn (needs a real prompt), and `vibe --resume <full id>`.
- Known Herdr gap: `herdr agent prompt` / `send-keys` don't work for report-only agents (#4732).
- Debug: `herdr agent list`, `herdr agent explain <pane>`, then run the hook by hand:
  `echo '{"hook_event_name":"pre_agent","session_id":"x","parent_session_id":null}' | HERDR_ENV=1 HERDR_PANE_ID=<pane> herdr-vibe-hook`.
  Validate the hooks file with Vibe:
  `~/.local/share/uv/tools/mistral-vibe/bin/python -I -c "from pathlib import Path; from vibe.core.hooks.config import load_hooks_file; print(load_hooks_file(Path.home()/'.vibe/hooks.toml').issues)"`.

## 6b. Plugins

`plugins.txt` lists them, one per line: `<plugin id> <owner/repo> <full commit SHA>`.

| Plugin id | Repo | Keys (in `herdr/config.toml`) | Notes |
|---|---|---|---|
| `persiyanov.reviewr` | `persiyanov/herdr-reviewr` (v0.52.2) | `prefix+d` → `persiyanov.reviewr.toggle` | Diff review pane; build downloads its release binary, verifies the checksum, links `~/.local/bin/herdr-reviewr`. Auto-opens only in workspaces made by Herdr's own worktree command (`auto_open`, in `~/.config/herdr/plugins/config/persiyanov.reviewr/config.toml`). |
| `herdr-file-viewer` | `smarzban/herdr-file-viewer` (v1.18.0) | `prefix+f` → `herdr-file-viewer.open-file-viewer`, `prefix+shift+f` → `…open-file-viewer-at` | Read-only viewer, no event hooks; build downloads a checksum-verified binary, falls back to `cargo build` (needs Rust). |

Facts about Herdr plugins that matter here:

- **Not sandboxed.** Build steps and actions run as the user with the user's environment and
  can drive the whole Herdr CLI. Installed plugins are global: all sessions share them.
- The marketplace (https://herdr.dev/plugins/) is an automatic index of GitHub repos tagged
  `herdr-plugin`, not a reviewed catalogue. There is no install counter; stars are the only signal.
- `install.sh` installs missing plugins **only in an interactive terminal and never with
  `--yes`**, so Herdr's trust preview is shown and the owner confirms. Without a terminal it
  prints the exact `herdr plugin install <repo> --ref <sha>` commands. An AI agent must not
  install plugins with `--yes` on the owner's behalf; hand the command to the owner.
- Pins are full commit SHAs (tags can move). Herdr accepts a SHA for `--ref` (verified: the
  trust preview showed `ref` and `commit` equal to the pin). Installed copies live in
  `~/.config/herdr/plugins/github-installations/`; per-plugin config in
  `~/.config/herdr/plugins/config/<id>/`.
- Verified: both plugins install through `install.sh` in a terminal, binaries build, and all
  three bound actions resolve in every running session.
- `herdr plugin action list` JSON contains backslashes (the file viewer's Windows commands):
  pipe it with `print -r --`, not zsh `echo`, which rewrites escapes and breaks the JSON.
- Key bindings use `type = "plugin_action"` and `command = "<plugin id>.<action id>"`; the
  trailing `# plugin_action` comment lets `tests/test_files.zsh` check each key points at a
  plugin in `plugins.txt`. Herdr accepts the bindings even before the plugin is installed.

Adding or bumping a plugin: read its `herdr-plugin.toml` and every build/action script at the
new commit (`gh api repos/<repo>/contents/<path>?ref=<sha>`); check for `[[events]]` hooks,
network calls, credential use, and shell piping; then update `plugins.txt`, keys, the
shortcuts sheet and this table; run the tests; the owner runs `install.sh` in a terminal to
confirm. Plugins considered and rejected: phone/remote relays (ovis, collie, herdr-remote:
network control of agents), anything touching Claude logins (clauth, account-switch,
agent-usage), traffic proxies (llmtrim-herdr), config rewriters (herdr-radar), popup plugin
managers, auto-title plugins (rename hand-named spaces). Held back:
`yankewei/herdr-focus-notify` (needs Rust and a third-party Homebrew tap) and
`wyattjoh/herdr-plugin-gh-pr` (runs `gh` with the owner's GitHub login on every pane focus,
no licence, stale).

Diagnose a plugin: `herdr plugin list --json`, `herdr plugin action list`, `herdr plugin log`,
`herdr plugin config-dir <id>`. Disable one with `herdr plugin disable <id>`.

## 6c. Reviews by another agent in a pane (Claude skills)

When a Claude wants a review from codex, grok or opencode, the reviewer runs in a Herdr pane beside it,
so the owner can watch it and talk to it.

- `~/.claude/skills/herdr-review` → repo `claude/skills/herdr-review/SKILL.md`: the procedure.
  `herdr pane split --current --direction right --ratio 0.65 --cwd <worktree>` (the ratio is
  the share the ORIGINAL pane keeps, tested: 0.65 → main 78 cols, reviewer 42 of 120) →
  `herdr agent start <name> --kind codex|grok|opencode --pane <p>` (codex gets `-- -p review` when
  `~/.codex/review.config.toml` exists: a Codex profile with no permission questions, for
  example `approval_policy = "never"`; without it codex asks in the pane, shown as "needs
  you") →
  `herdr pane report-metadata <p> --source herdrok.review --display-agent "↳ codex review"`
  (the sidebar shows the reviewer as the main agent's helper; Herdr has no real parent/child
  agents) → `sleep 5` →
  `herdr agent prompt <name> "<job; write findings to /tmp/herdr-review-<name>.md>"` →
  `herdr agent wait <name>` (in the background: reviews take minutes) → Claude checks each
  finding against the code before acting. The pane stays open until the owner says.
- `~/.claude/skills/herdr/SKILL.md`: Herdr's own agent guide, written by install.sh from
  `herdr --skill` (backed up and rewritten when it changes; rerun install.sh after a herdr
  upgrade). Not in the repo because it belongs to the herdr version.
- **Tested live** on a scratch repo with a planted bug: codex found it in 16 s, grok in 2 min;
  neither touched the code. **A prompt sent right after `agent start` is lost** (both agents
  still draw their start screen; codex answers `done` at once, grok `agent_prompt_stalled`):
  the skill waits 5 s, checks for `working`, and resends once.
- **opencode tested live** (2.5.1, a 35B self-hosted model): started, took the job, showed working
  then done, wrote its findings file without a permission question and edited nothing. Its
  findings on a small script were weak (false positives): quality follows the configured model.
- Not a replacement for a project's own review gate.
- Claude asks permission for each `herdr` command unless the owner allows them in Claude's
  settings; nothing is pre-allowed.

## 6d. Plan usage in the tab bar (Claude, Codex, Grok)

`[ui] tab_bar_right` runs `$HOME/.local/bin/herdr-usage` every 60 s (timeout 6 s); Herdr shows
its last output line at the right of the tab bar, e.g. `Claude wk 8%  │  Codex wk 1%  │  Grok 23%`.

| Part | Source | Network / credentials |
|---|---|---|
| Claude | `~/.cache/herdrok/claude-usage.json`, written by `bin/claude-statusline` from the `rate_limits` Claude Code passes to its status line (`five_hour`, `seven_day`: `used_percentage`, `resets_at`) | none |
| Codex | last `rate_limits` in the newest `~/.codex/sessions/YYYY/MM/DD/*.jsonl` (`primary`/`secondary`: `used_percent`, `window_minutes` 300 = 5h, 10080 = wk) | none |
| Grok | `https://cli-chat-proxy.grok.com/v1/billing?format=credits` with the token from `~/.grok/auth.json`, at most every 5 min; `creditUsagePercent` (or `onDemandUsed/onDemandCap`) | **yes**: Grok's own login, sent only to Grok's server, passed to curl on stdin (`-K -`), never stored. Cache `~/.cache/herdrok/grok-usage.json` (600) holds only the percent |

- Why Grok works this way: `grok usage` says it "can't show your plan's usage here yet".
  The method comes from `speardragon/herdr-status-ui-bar` (MIT), reviewed line by line at
  `34b509d`: clean; the plugin itself is not installed because it rewrites `tab_bar_right`
  and wraps Claude's status line on its own.
- Resets passed → 0%. Older than 6 h → age suffix `(5h)` / `(2d)` (numbers only refresh while
  that tool is used). Unknown parts are left out; nothing known → empty line (Herdr hides it).
- A window the plan doesn't report is left out: some Claude plans report only `seven_day`
  (no 5-hour window) and some Codex plans only the weekly window, so those show `wk` only.
- `install.sh` sets Claude's `statusLine` only when there is none (backs up settings.json
  first) and never replaces the owner's own: then it warns; to keep both, have the own status
  line also pipe its stdin to `claude-statusline` (or save `rate_limits` to the cache file).
- Tests: `tests/test_usage.zsh` (fake HOME, `tests/stubs-usage/curl` as Grok's server).
- Debug: `herdr-usage` prints the line; `cat ~/.cache/herdrok/*.json`.

## 6e. herdr-jev: Jev answers routine Codex approvals (trial)

The owner runs it by hand in a pane (`herdr-jev work`); there is no login item. **Default is
watch mode**: it logs and shows a Herdr notification ("Jev would approve") but presses
nothing. `--act` presses `y` ("1. Yes, proceed"); never option 2, so it adds no "don't ask
again" rules.

**Tip: turn on Codex's own auto-reviewer first.** In `~/.codex/config.toml` (not in this
repo), set `approval_policy = "on-request"`, `sandbox_mode = "workspace-write"` and
`approvals_reviewer = "auto_review"` at the top level. Without that, a folder Codex has not
trusted runs **read-only** and asks before every file write. With it, every Codex writes
freely in its folder (network on), and an out-of-sandbox request goes to Codex's reviewer
model instead of a prompt; what it rejects is reported to the owner. Profiles still win (a
profile with `approval_policy = "never"` never asks). Check what a folder gets with
`codex exec --skip-git-repo-check "Reply OK"` there: its header prints `approval:` and
`sandbox:` (`codex sandbox` ignores the config file, so it is no test). A running Codex keeps
its old settings until it is quit and resumed. herdr-jev is for prompts that still reach the
owner.

- Polls `herdr agent list` every 3 s in the named sessions (none named = every running session
  in `~/.config/herdrok/sessions.txt`). Only `agent == codex`, `agent_status == blocked`. Reads
  the pane with `--source recent-unwrapped` (no wrapped lines) and only accepts a "Would you
  like to run the following command?" box that ends the screen with option 1
  `Yes, proceed (y)`.
- Order: fixed deny list (regexes at the top of the file: rm, sudo, ssh, kubectl, git
  push/reset/clean, publish, deploy, curl/wget, secrets words, `../`, redirects outside temp)
  → one Jev request (`jev-latest`, state `{project_folder, command, agent_reason}`, two Nouls
  `routine` and `risky`) → approve only if routine >= 0.9 and risky <= 0.1. Everything else
  (`deny_list`, `unsure`, `jev_error`, `changed`) stays with the owner, unchanged.
- In act mode it re-reads the screen first (same command still asked?), presses `y`, waits
  `HERDR_JEV_SETTLE` s (default 1), and checks the box is gone; if not: "Jev could not answer".
- One prompt is handled once per pane (`~/.cache/herdrok/jev-state.json`), until the pane stops
  being blocked. Every decision: a JSON line in `~/.cache/herdrok/jev-log.jsonl` (mode 600).
- Key: `$TYPESAFE_API_KEY`, else Keychain item `typesafe-api-key` (the owner adds it:
  `security add-generic-password -a "$USER" -s typesafe-api-key -w`). Passed to curl in a
  config on stdin; the request body goes in a temp file (mode 600, deleted). Never logged.
- Tests: `tests/test_jev.zsh` (stubs in `tests/stubs-jev/`, live screen in
  `tests/fixtures/codex-approval-live.txt`). `HERDR_JEV_CURL` / `HERDR_JEV_SECURITY` swap the tools.

## 6f. Reordering spaces (`bin/herdr-move`)

Herdr 0.9.5 (API protocol 22) can reorder the spaces (workspaces) in the sidebar, but only
through its socket API. The CLI has no `workspace move` command, herdr.dev does not mention it,
and `config.toml` has `move_tab_previous`/`move_tab_next` for tabs only. It was found with
`strings` on the herdr binary and `herdr api schema --output file.json` (plain `herdr api schema`
prints only a summary). Undocumented upstream: it may change between Herdr versions, so recheck
after a Herdr upgrade. Whether dragging a space in the sidebar works is not verified.

- `workspace.move {workspace_id, insert_index}`: `insert_index` 0 = top of the list. Replies with the new order. Tested.
- `workspace.move_block {workspace_ids[], before_workspace_id | null}`: several spaces at once; `null` = to the end. Tested through `herdr-move --block`.
- Events `workspace.moved` and `workspace.reordered`.
- Transport: one JSON line per request on the session's Unix socket (default session
  `$HOME/.config/herdr/herdr.sock`, a named one `$HOME/.config/herdr/sessions/<name>/herdr.sock`):
  `{"id":"x","method":"workspace.move","params":{"workspace_id":"w3","insert_index":0}}`; the reply is
  `{"id":"x","result":{"type":"workspace_list","workspaces":[...]}}` in the new order.

`herdr-move` wraps both calls: `herdr-move` lists the spaces, `herdr-move <space> <index>` moves one,
`herdr-move --block <space>... [--before <space>]` moves several; a space is an id or a label;
`--session <name>` (first argument) or `$HERDR_SESSION` picks the session. Tests: `tests/test_move.zsh`
(a fake socket server).

Never reorder by editing `session.json` or by stopping the server: that kills every agent.

## 7. Diagnosing problems

Start here, then go to the matching recipe:

```sh
cfg=${HERDROK_CONFIG:-$HOME/.config/herdrok}
ls -l $cfg; cat $cfg/sessions.txt                   # the owner's sessions (a link if it is a private repo)
herdr session list                                  # every "yes" session should say running
herdr status server | head -1                       # default
for s in $(awk '!/^[[:space:]]*(#|$)/ && $1 != "default" {print $1}' $cfg/sessions.txt); do
  print -n "$s: "; HERDR_SESSION=$s herdr status server 2>&1 | head -1; done
for p in ~/Library/LaunchAgents/dev.herdr.*.plist(N); do
  print ${p:t:r}; launchctl print gui/$(id -u)/${p:t:r} | grep -E '^\s*(state|pid|last exit code) ='; done
tail -50 ~/Library/Logs/herdr-*launchd.log
tail -50 ~/.config/herdr/herdr-server.log ~/.config/herdr/sessions/*/herdr-server.log
ls -l ~/.local/bin/{hs,herdr-session,herdr-upgrade,herdr-usage,herdr-jev,herdrok,herdr-move,claude-statusline,herdr-vibe-hook} ~/.config/herdr/config.toml   # should all be -> ~/code/herdrok/...
herdr integration status                            # claude, codex, grok and opencode should be "current"
cd ~/code/herdrok && for t in tests/test_*.zsh; do zsh $t || break; done
```

### Recipes

- **Inside a Herdr pane, the `herdr` CLI talks to that pane's own server, whatever `HERDR_SESSION`
  says.** `export HERDR_SESSION=scratch; herdr server stop` from a pane stops the session you are
  working in, with every agent in it. A script or test that starts, creates in or stops another
  session must run outside Herdr, or pass the explicit `--session <name>` flag. Do not try
  throwaway sessions from a pane; test against spaces you create and close yourself, with `--session`,
  and never run `herdr server stop`.
- **A session is not running.** `launchctl kickstart gui/$(id -u)/<label>`. If it exits
  again, read its launchd log. A missing WorkingDirectory folder is the usual cause: clone
  the project there, or rerun `install.sh`, which falls back to `$HOME`.
- **A session check says "not running", but it is.** The check must capture
  output first and then match (`st=$(herdr status server); [[ $st == *"status: running"* ]]`).
  Piping into `grep -q` under `set -o pipefail` fails at random: grep exits early, herdr
  gets SIGPIPE, the pipeline fails. Do not reintroduce that pattern anywhere.
- **Only `default` is listed, the owner's sessions are gone.** `~/.config/herdrok` is a fresh
  config, not their own. If they keep a private repo, check `ls -l ~/.config/herdrok`: it
  should link to `~/code/herdrok-private`. If it is a plain folder made before the private repo
  was cloned, move it aside (`mv ~/.config/herdrok ~/.config/herdrok.bak`) and rerun
  `install.sh`, which then links it.
- **`ctrl+b i` popup is empty or shows "command not found".** The server's PATH lacks
  `~/.local/bin`. Check the plist's `EnvironmentVariables`, rerun `install.sh`, which
  restarts the changed sessions.
- **`hs help` shows the shortcuts, not the owner's workflow sheet.** There is no
  `~/.config/herdrok/workflow.md`. That is the intended fallback.
- **`hs help` hangs.** glow is probing the terminal. Make sure the detached-glow wrapper in
  `bin/hs` is intact; test with `HS_VIEWER=cat hs help`.
- **Claude in a pane is "not logged in" or can't reach the Keychain.** The server was
  started outside the desktop session (e.g. by `herdr server` over SSH). Stop it and let
  launchd start it: `HERDR_SESSION=<s> herdr server stop; launchctl kickstart gui/$(id -u)/dev.herdr.session.<s>`;
  for the default session run plain `herdr server stop` with **no** `HERDR_SESSION`
  (`HERDR_SESSION=default` would address a separate session named "default"), then kickstart
  `dev.herdr.server`. A session with no login item: `hs close <s>`, then `hs <s>` from the
  desktop.
- **Claude isn't shown as an agent, or isn't resumed after a restart.**
  `herdr integration status`; reinstall with `herdr integration install claude`. Herdr
  detects agents from the screen; the hook only reports the session ID for resuming.
- **Option+arrow prints `;3D` / alt shortcuts don't work.** iTerm2 → Profiles → Keys →
  Left Option key → Esc+.
- **Claude Code's `ctrl+b` (send a command to the background) does nothing.** Inside Herdr,
  `ctrl+b` is Herdr's prefix. Use Claude's other binding, `ctrl+x ctrl+b`.
- **Cmd-click on a link doesn't open it.** Herdr captures the mouse
  (`ui.mouse_capture = true`); use Ctrl-click.
- **After `brew upgrade herdr`, still the old version.** Running servers keep the old
  binary: `herdr-upgrade` restarts them.
- **The installer stops with "run me from ~/code/herdrok".** The repo was cloned elsewhere.
  Move it there (`mv <where> ~/code/herdrok`) and rerun. Links must point at a fixed path.
- **`test_files.zsh` fails on a private word.** A tracked file contains a word from
  `~/.config/herdrok/private-words.txt`. Take the personal part out of the repo (into the
  config folder), don't remove the word from the list.
- **Something got replaced and the owner wants the old file back.** The installer never
  deletes: look for `<path>.bak-<date-time>` next to it.
- **Login items are in a weird state.** Reset them:
  `for p in ~/Library/LaunchAgents/dev.herdr{,ok}.*.plist(N); do launchctl bootout gui/$(id -u)/${p:t:r}; rm -f $p; done; ~/code/herdrok/install.sh`
  (this ends everything running in Herdr, so check section 8 first).

## 8. Rules for changing things

1. **Check for working agents before anything that restarts a session** (rerunning
   `install.sh` after a template change, `herdr-upgrade`, `herdr server stop`, bootout):
   `herdr agent list`, and `HERDR_SESSION=<s> herdr agent list` for every other running
   session (`herdr session list`). If any agent's `agent_status` is `working`, stop and ask
   the owner.
2. Edit files **in the repo**. Installed copies are links, so edits are live at once
   (config needs a reload, login items need `install.sh`).
3. **Nothing personal in the repo.** Session lists, project names, private sheets and notes
   go in `~/.config/herdrok/`. No usernames, no absolute home paths, no `-Users-<name>-` folder
   names in tracked files. `tests/test_files.zsh` checks this, plus every word in
   `~/.config/herdrok/private-words.txt`. Tests use made-up sessions (`studio`, `hobby`).
4. Run all ten tests after every change; add a test for any new behaviour of `install.sh`
   (stubs record calls in `$STUB_LOG`; `tests/stubs/launchctl` keeps "loaded" markers in
   `$STUB_STATE`).
5. Never copy Herdr's hook scripts or state between Macs; reinstall them.
6. No secrets in this repo. It has none; keep it that way.
7. Commit with a clear message. Don't force-push.
8. Shell gotchas already hit here: `cmd | grep -q` under `pipefail` (section 7);
   `HERDR_SESSION=""` is an error; on macOS `mktemp -d` paths live under `/var`, which
   resolves to `/private/var`, so compare resolved paths (`${path:A}`) in tests.
9. **Don't run `claude -p` under launchd.** It is known to deadlock there; launchd starts
   Herdr, and Claude runs interactively inside Herdr's panes.

## 9. After a fix: verify

```sh
herdr session list                                       # every "yes" session running (+ any opened with hs)
herdr server reload-config                               # "diagnostics":[]
HS_VIEWER=echo hs help; HS_VIEWER=echo hs keys           # workflow.md in ~/.config/herdrok (or shortcuts.md), shortcuts.md in ~/code/herdrok/cheatsheets
hs default x; echo $?                                    # 1: hs refuses spaces
echo n | hs close default                                # "kept default running"
cd ~/code/herdrok && for t in tests/test_*.zsh; do zsh $t || break; done
```

Then tell the owner what was wrong, what you changed, and what you verified, in plain
words.
