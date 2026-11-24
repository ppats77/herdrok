#!/usr/bin/python3 -I
"""Draws docs/img/herdrok-{dark,light}.svg: a Herdr window as herdrok sets it up (made-up names).
Run: python3 -I docs/img/make-hero.py docs/img   (preview: open the .svg in a browser)"""
import sys
from xml.sax.saxutils import escape

OUT = sys.argv[1]
THEMES = {
    "dark": dict(  # Catppuccin Mocha
        page="#11111b", crust="#11111b", mantle="#181825", base="#1e1e2e", s0="#313244", s1="#45475a",
        ov="#6c7086", sub="#a6adc8", text="#cdd6f4", mauve="#cba6f7", green="#a6e3a1", yellow="#f9e2af",
        red="#f38ba8", peach="#fab387", blue="#89b4fa", teal="#94e2d5", shadow="#000000", shadow_op="0.55"),
    "light": dict(  # Catppuccin Latte
        page="#dce0e8", crust="#dce0e8", mantle="#e6e9ef", base="#eff1f5", s0="#ccd0da", s1="#bcc0cc",
        ov="#9ca0b0", sub="#6c6f85", text="#4c4f69", mauve="#8839ef", green="#40a02b", yellow="#df8e1d",
        red="#d20f39", peach="#fe640b", blue="#1e66f5", teal="#179299", shadow="#4c4f69", shadow_op="0.25"),
}
W, H = 1280, 690
FONT = "ui-monospace, 'SF Mono', SFMono-Regular, Menlo, Monaco, Consolas, monospace"
CW = 8.4  # width of one character at 14px

def build(c):
    o = []
    add = o.append
    def t(x, y, s, fill, size=14, weight=None, anchor=None, op=None):
        a = f' font-weight="{weight}"' if weight else ""
        a += f' text-anchor="{anchor}"' if anchor else ""
        a += f' opacity="{op}"' if op else ""
        add(f'<text x="{x}" y="{y}" fill="{fill}" font-size="{size}"{a}>{escape(s)}</text>')
    def spans(x, y, parts, size=14, anchor=None):  # one line; the browser lays out the pieces
        a = f' text-anchor="{anchor}"' if anchor else ""
        inner = "".join(f'<tspan fill="{col}"' + (' font-weight="700"' if b and b[0] else "") + f'>{escape(s)}</tspan>'
                        for s, col, *b in parts)
        add(f'<text x="{x}" y="{y}" font-size="{size}" xml:space="preserve"{a}>{inner}</text>')
    def rect(x, y, w, h, fill, r=0, stroke=None, sw=1, op=None):
        a = f' rx="{r}"' if r else ""
        a += f' stroke="{stroke}" stroke-width="{sw}"' if stroke else ""
        a += f' opacity="{op}"' if op else ""
        add(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{fill}"{a}/>')

    add(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}" '
        f'role="img" aria-label="A herdrok session in Herdr: spaces and agents in the sidebar, Claude working, '
        f'codex and grok reviewing beside it, plan usage in the tab bar">')
    add(f'<defs><filter id="sh" x="-10%" y="-10%" width="120%" height="130%">'
        f'<feDropShadow dx="0" dy="18" stdDeviation="22" flood-color="{c["shadow"]}" flood-opacity="{c["shadow_op"]}"/></filter>'
        f'<clipPath id="win"><rect x="40" y="30" width="{W-80}" height="{H-70}" rx="14"/></clipPath></defs>')
    add(f'<g font-family="{FONT}">')
    # window
    X, Y, WW, WH = 40, 30, W - 80, H - 70
    rect(X, Y, WW, WH, c["base"], 14, filter_ := None)
    o[-1] = o[-1].replace("/>", ' filter="url(#sh)"/>')
    add('<g clip-path="url(#win)">')
    # iTerm2 title + tab strip
    rect(X, Y, WW, 46, c["crust"])
    for i, col in enumerate(["#ff5f57", "#febc2e", "#28c840"]):
        add(f'<circle cx="{X+22+i*20}" cy="{Y+23}" r="6.5" fill="{col}"/>')
    tabs = [("WORK", True), ("BLOG", False), ("INFRA", False)]
    tx, tw = X + 100, 190
    for name, active in tabs:
        if active:
            rect(tx, Y + 9, tw, 30, c["base"], 7, c["mauve"], 1.5)
        else:
            rect(tx, Y + 9, tw, 30, c["mantle"], 7)
        t(tx + tw / 2, Y + 29, name, c["text"] if active else c["ov"], 12.5, "700" if active else None, "middle")
        tx += tw + 8
    t(X + WW - 24, Y + 29, "hs work  →  tab named WORK", c["ov"], 12, None, "end")

    top = Y + 46
    SB = 330  # sidebar width
    # sidebar
    rect(X, top, SB, WH - 46, c["mantle"])
    add(f'<line x1="{X+SB}" y1="{top}" x2="{X+SB}" y2="{Y+WH}" stroke="{c["s0"]}" stroke-width="1.5"/>')
    sx, sy = X + 22, top + 36
    t(sx, sy, "spaces", c["ov"], 13, "700")
    t(X + SB - 22, sy, "work", c["mauve"], 13, "700", "end")
    rows = [
        ("●", c["yellow"], "api-refactor", "working", c["yellow"], "main"),
        ("▲", c["red"], "fix-login", "needs you", c["red"], "fix/login"),
        ("✓", c["green"], "docs", "done", c["green"], "docs/update"),
        ("○", c["ov"], "spike", "idle", c["ov"], "main"),
    ]
    y = sy + 34
    for i, (ic, icc, name, st, stc, br) in enumerate(rows):
        if i == 0:
            rect(X + 10, y - 22, SB - 20, 50, c["s0"], 8, op="0.75")
        t(sx, y, ic, icc, 14)
        t(sx + 22, y, name, c["text"], 14, "700" if i == 0 else None)
        t(X + SB - 24, y, st, stc, 12.5, None, "end")
        t(sx + 22, y + 19, br, c["ov"], 12.5)
        y += 56
    y += 10
    t(sx, y, "agents", c["ov"], 13, "700")
    y += 30
    agents = [("●", c["yellow"], "claude", "working", c["yellow"], 0, c["text"]),
              ("↳", c["ov"], "codex review", "working", c["yellow"], 22, c["sub"]),
              ("↳", c["ov"], "grok review", "done", c["green"], 22, c["sub"]),
              ("▲", c["red"], "claude", "needs you", c["red"], 0, c["text"])]
    for ic, icc, name, st, stc, ind, nc in agents:
        t(sx + ind, y, ic, icc, 14)
        t(sx + ind + 20, y, name, nc, 13.5)
        t(X + SB - 24, y, st, stc, 12.5, None, "end")
        y += 28
    t(sx, Y + WH - 22, "ctrl+b  i  sheet · shift+i  keys", c["ov"], 12)

    # tab bar (Herdr): space tabs left, plan usage right
    MX = X + SB
    rect(MX, top, WW - SB, 36, c["crust"])
    rect(MX + 14, top + 6, 74, 24, c["peach"], 5)
    t(MX + 51, top + 23, "1 main", c["crust"], 12.5, "700", "middle")
    t(MX + 104, top + 23, "2 tests", c["sub"], 12.5)
    t(MX + 172, top + 23, "+", c["ov"], 14)
    spans(X + WW - 20, top + 23, [("Claude wk 8% · 5h 3%", c["sub"]), ("  │  ", c["s1"]), ("Codex wk 1%", c["sub"]),
                                  ("  │  ", c["s1"]), ("Grok 23%", c["sub"])], 12.5, "end")

    # panes
    PT = top + 36
    PH_TOP = 300
    def pane(x, y, w, h, title, tcol, focused=False):
        rect(x + 8, y + 8, w - 16, h - 16, c["base"], 8, c["mauve"] if focused else c["s0"], 1.5 if focused else 1)
        rect(x + 9, y + 9, w - 18, 30, c["mantle"], 7)
        rect(x + 9, y + 30, w - 18, 9, c["mantle"])
        t(x + 22, y + 29, title, tcol, 12.5, "700")
    pane(MX, PT, WW - SB, PH_TOP, "claude  ·  ~/code/work", c["mauve"], True)
    px, py = MX + 26, PT + 72
    spans(px, py, [("> ", c["mauve"], True), ("add rate limiting to the login API", c["text"])])
    py += 30
    spans(px, py, [("⏺ ", c["text"]), ("I'll add a token bucket in ", c["text"]), ("src/auth/limit.ts", c["blue"])])
    py += 24
    spans(px, py, [("  ⎿ ", c["ov"]), ("Edited src/auth/limit.ts  ", c["sub"]), ("+42", c["green"]), ("  ", c["sub"]), ("−3", c["red"])])
    py += 30
    spans(px, py, [("⏺ ", c["text"]), ("Bash(npm test)", c["text"], True)])
    py += 24
    spans(px, py, [("  ⎿ ", c["ov"]), ("✓ 128 passed", c["green"]), ("  (4.1s)", c["ov"])])
    py += 30
    spans(px, py, [("⏺ ", c["text"]), ("Asking codex and grok to review it beside me…", c["text"])])
    py += 30
    spans(px, py, [("✻ ", c["peach"]), ("Waiting for the reviews…", c["peach"]), ("  (esc to interrupt)", c["ov"])])

    BY = PT + PH_TOP
    BH = Y + WH - BY
    half = (WW - SB) // 2
    pane(MX, BY, half, BH, "↳ codex review", c["blue"])
    qx, qy = MX + 26, BY + 72
    spans(qx, qy, [("• ", c["ov"]), ("Reviewing 3 changed files…", c["text"])])
    qy += 30
    spans(qx, qy, [("! ", c["peach"], True), ("src/auth/limit.ts:41", c["blue"])])
    qy += 22
    spans(qx, qy, [("  the window resets one tick early", c["sub"])])
    qy += 30
    spans(qx, qy, [("• ", c["ov"]), ("Checking the tests…", c["text"])])
    qy += 30
    spans(qx, qy, [("◐ ", c["yellow"]), ("working", c["yellow"])])

    pane(MX + half, BY, WW - SB - half, BH, "↳ grok review", c["teal"])
    gx, gy = MX + half + 26, BY + 72
    spans(gx, gy, [("Read 3 files, ran the tests.", c["text"])])
    gy += 30
    spans(gx, gy, [("✓ ", c["green"], True), ("No blocking findings.", c["text"])])
    gy += 30
    spans(gx, gy, [("· ", c["ov"]), ("nit: name the 429 message", c["sub"])])
    gy += 22
    spans(gx, gy, [("  constant in limit.ts", c["sub"])])
    gy += 30
    spans(gx, gy, [("✓ ", c["green"]), ("done", c["green"])])

    add("</g></g></svg>")
    return "\n".join(o)

for name, c in THEMES.items():
    with open(f"{OUT}/herdrok-{name}.svg", "w") as f:
        f.write(build(c) + "\n")
    print("wrote", f"{OUT}/herdrok-{name}.svg")
