# Changelog

Every release: a new `VERSION`, an entry here, and a tag `vX.Y.Z` on main.
`herdrok update` shows the entries added since your version.

## 1.2.1 (2026-12-19)
- Sidebar: a Codex or Grok agent now shows its space name ("My space codex"), so a space run by Codex alone is no longer just "codex" in the agents list.

## 1.2.0 (2026-12-12)
- opencode: `install.sh` installs Herdr's opencode integration when opencode is installed, so the sidebar shows whether it is working, blocked or done.
- `herdr-review`: opencode can be the reviewer ("have opencode review this in herdr").

## 1.1.0 (2026-11-28)
- `herdr-move`: reorder the spaces in Herdr's sidebar (Herdr has no command or key for it; this uses its socket API). Documented in AGENTS.md and the cheat sheet.
- AGENTS.md: the `herdr` CLI inside a pane always targets that pane's own server, so never test with a throwaway session from a pane.

## 1.0.1 (2026-11-23)
- README: a real picture of a herdrok session (light and dark), drawn by `docs/img/make-hero.py`.

## 1.0.0 (2026-11-23)
- First public release.
- `hs`: one command for Herdr sessions (open, new, close), each starting in its project folder; names the iTerm2 tab after the session, in capitals (Herdr's own window title is off).
- Your own files (`sessions.txt`, `workflow.md`) live in `~/.config/herdrok`, optionally a private repo of your own; a fresh install starts with only the `default` session.
- `install.sh`: links, login items for `yes` sessions, Herdr integrations for Claude, Codex and Grok, Vibe hooks, pinned plugins, ClaudeMeter.
- `herdr-upgrade`: fix: a running server could look stopped at random, so a restart left the session down.
- Plan usage for Claude, Codex and Grok in the tab bar; reviews you can watch; `herdr-jev` (trial).
- `herdrok version` / `herdrok update [--check]`: versions and updates.
