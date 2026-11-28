# Shortcuts

Open this sheet: `hs keys` in any terminal, or `ctrl+b` then `shift+i` inside Herdr.
Your own workflow sheet: `hs help`, or `ctrl+b` then `i` (it is `~/.config/herdrok/workflow.md`;
without one, `hs help` shows this sheet).

## Opening projects

| Command | Opens |
|---|---|
| `hs` | Full-screen session menu: open, new, close (`esc` back / quit) |
| `hs myproject` | Open a session (any name; unknown names make a new one in the current folder) |
| `hs close myproject` | Close a session (asks; spaces are kept for next time) |
| `herdr-session` | Same as `hs` |

## Herdr

Press `ctrl+b`, let go, then the key. `ctrl+b` `?` shows every binding.

### Spaces (one per task)

| Key | Does |
|---|---|
| `w` | Switch space (picker) |
| `g` | Go to anything: spaces, tabs, agents |
| `shift+n` | New space |
| `shift+w` | Rename space |
| `shift+d` | Close space |
| `shift+g` | New git worktree as a space |
| `b` | Hide or show the sidebar |
| `o` | Jump to the space that just notified you |

### Tabs

| Key | Does |
|---|---|
| `c` | New tab |
| `n` / `p` | Next / previous tab |
| `1` .. `9` | Go to tab 1 to 9 |
| `shift+t` | Rename tab |
| `shift+x` | Close tab |

### Panes

| Key | Does |
|---|---|
| `v` | Split side by side |
| `-` | Split top and bottom |
| `h` `j` `k` `l` | Move left, down, up, right |
| `tab` / `shift+tab` | Next / previous pane |
| `shift+h` `shift+j` `shift+k` `shift+l` | Swap pane left, down, up, right |
| `z` | Zoom pane (again to unzoom) |
| `r` | Resize mode (arrows, then `esc`) |
| `shift+p` | Rename pane |
| `x` | Close pane |

### Plugins and tools

| Key | Does |
|---|---|
| `y` | lazygit: git status, stage, commit, branches, for the active pane's folder (`q` closes) |
| `d` | reviewr: review the agent's diff, add line comments that go back to the agent (again to close) |
| `f` | File viewer beside the work (read-only, git-aware) |
| `shift+f` | File viewer at a folder you pick |

Inside lazygit, reviewr and the file viewer, `?` lists their own keys.

### Scrolling and copying

| Key | Does |
|---|---|
| `[` | Copy mode: `h` `j` `k` `l` to move, `v` or `space` to select, `y` or `enter` to copy, `q` to leave |
| `e` | Open the pane's scrollback in your editor |

### Session

| Key | Does |
|---|---|
| `q` | Detach. Everything keeps running; `herdr` to come back |
| `s` | Settings |
| `shift+r` | Reload config |
| `i` | Workflow cheat sheet |
| `shift+i` | This shortcuts sheet |
| `?` | All bindings |

Mouse: click a space or tab to switch, drag a border to resize.

Reorder spaces (Herdr has no key for it; this uses its socket API and may change between versions):

```
herdr-move                          # list the spaces: index, id, label
herdr-move api 0                    # move the space "api" (or its id, w3) to the top
herdr-move --block docs api --before spike    # several at once, in front of "spike"
```

## Claude Code

### Every day

| Key | Does |
|---|---|
| `esc` | Stop Claude mid-answer |
| `esc` `esc` | Go back to an earlier message (rewind) |
| `shift+tab` | Cycle mode: normal, auto-accept edits, plan |
| `ctrl+c` | Cancel; twice to quit |
| `ctrl+d` | Quit |
| `up` / `down` | Previous / next prompt you typed |
| `ctrl+r` | Search prompt history |

### Typing

| Key | Does |
|---|---|
| `ctrl+j` | New line without sending |
| `ctrl+g` | Write the prompt in your editor |
| `ctrl+_` | Undo typing |
| `ctrl+s` | Stash the prompt, bring it back later |
| `ctrl+l` | Clear the prompt |
| `ctrl+v` | Paste an image |
| `!` at start | Run a shell command |
| `@` | Mention a file |
| `/` | Slash commands |

### Seeing more

| Key | Does |
|---|---|
| `ctrl+o` | Full transcript (`q` to leave) |
| `ctrl+t` | Task list |
| `ctrl+]` | Reopen the last artifact |

### Model and effort

| Key | Does |
|---|---|
| `alt+p` | Pick model |
| `shift+up` / `shift+down` | More / less effort |
| `alt+t` | Thinking on or off |
| `alt+o` | Fast mode |

### Running work

| Key | Does |
|---|---|
| `ctrl+x ctrl+b` | Send a running command to the background. Use this inside Herdr: plain `ctrl+b` is Herdr's key |
| `ctrl+x ctrl+k` | Stop all background agents |
| `ctrl+enter` | Send now, while Claude is working |

`alt` shortcuts need iTerm2's Option key set to Esc+:
Settings > Profiles > Keys > Left Option key > Esc+.

## This viewer

| Key | Does |
|---|---|
| `space` / `b` | Page down / up |
| `/` | Search, `n` for next match |
| `q` | Close |
