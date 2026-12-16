#!/usr/bin/env python3
"""Generates docs/roadmap.svg (run: python3 docs/make_roadmap_svg.py docs/roadmap.svg): a self-contained roadmap card (own background, so it reads in GitHub light and dark)."""
import sys
from html import escape

OUT = sys.argv[1]
W, H = 1200, 640
PAD, GAP = 48, 24
COLW = (W - 2 * PAD - 3 * GAP) / 4
CARD_H, CARD_GAP, CARD_Y0 = 80, 14, 196
TL_Y = 150

COLS = [
    ("DONE", "#34d399", "done", [
        ("✓", "Linux launcher", "installer + menu entry"),
        ("1", "Windows, tested", "install.ps1 + Start menu"),
        ("3", "Any number of accounts", "--name 3, --name work"),
        ("4", "Shared tools", "same skills, own logins"),
        ("8", "CI checks", "Linux + Windows jobs"),
    ]),
    ("NEXT", "#fbbf24", "next", [
        ("2", "macOS, tested", "Dock app + uninstall"),
        ("9", "Windows: the rest", "real-PC -Name, sign-in"),
    ]),
    ("LATER", "#60a5fa", "later", [
        ("5", "Which account am I on?", "status line + doctor"),
        ("6", "Tell accounts apart", "colored icons done"),
        ("7", "Switch at usage limit", "opt-in handoff note"),
    ]),
    ("NOT PLANNED", "#94a3b8", "nope", [
        ("×", "Sharing logins", "each signs in on its own"),
        ("×", "Patching the app", "launchers only, no mods"),
    ]),
]

# Tall enough for the longest column.
H = CARD_Y0 + max(len(c[3]) for c in COLS) * (CARD_H + CARD_GAP) - CARD_GAP + 76

FONT = "Inter, -apple-system, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif"
o = []
a = o.append
a(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}" font-family="{FONT}" role="img" aria-labelledby="t d">')
a('<title id="t">claude-two-accounts roadmap</title>')
a('<desc id="d">Done: Linux launcher, 1 Windows tested, 3 any number of accounts, 4 shared tools between accounts, 8 CI checks. '
  'Next: 2 macOS tested, 9 Windows: the rest. Later: 5 which account am I on, 6 tell accounts apart, '
  '7 switch at usage limit. Not planned: sharing logins, patching the app.</desc>')
a('<defs>'
  '<linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#0b1220"/><stop offset="1" stop-color="#141b2d"/></linearGradient>'
  '<radialGradient id="glow1" cx="0.12" cy="0.05" r="0.6"><stop offset="0" stop-color="#34d399" stop-opacity="0.16"/><stop offset="1" stop-color="#34d399" stop-opacity="0"/></radialGradient>'
  '<radialGradient id="glow2" cx="0.95" cy="1" r="0.6"><stop offset="0" stop-color="#60a5fa" stop-opacity="0.12"/><stop offset="1" stop-color="#60a5fa" stop-opacity="0"/></radialGradient>'
    '<filter id="soft" x="-10%" y="-10%" width="120%" height="140%"><feDropShadow dx="0" dy="6" stdDeviation="8" flood-color="#000" flood-opacity="0.35"/></filter>'
  '</defs>')
a(f'<rect width="{W}" height="{H}" rx="24" fill="url(#bg)"/>')
a(f'<rect width="{W}" height="{H}" rx="24" fill="url(#glow1)"/>')
a(f'<rect width="{W}" height="{H}" rx="24" fill="url(#glow2)"/>')
a(f'<rect x="0.5" y="0.5" width="{W-1}" height="{H-1}" rx="24" fill="none" stroke="#ffffff" stroke-opacity="0.08"/>')

# Header
a(f'<text x="{PAD}" y="72" fill="#f8fafc" font-size="30" font-weight="700" letter-spacing="-0.5">Roadmap</text>')
a(f'<text x="{PAD}" y="100" fill="#94a3b8" font-size="15">Two Claude accounts on one computer · where it\'s going</text>')
# Legend pill on the right
a(f'<g transform="translate({W-PAD-250},58)">'
  f'<rect width="250" height="32" rx="16" fill="#ffffff" fill-opacity="0.05" stroke="#ffffff" stroke-opacity="0.08"/>'
  f'<circle cx="20" cy="16" r="5" fill="#34d399"/><text x="31" y="21" fill="#cbd5e1" font-size="13">done</text>'
  f'<circle cx="84" cy="16" r="5" fill="#fbbf24"/><text x="95" y="21" fill="#cbd5e1" font-size="13">next</text>'
  f'<circle cx="144" cy="16" r="5" fill="#60a5fa"/><text x="155" y="21" fill="#cbd5e1" font-size="13">later</text>'
  f'<circle cx="208" cy="16" r="5" fill="none" stroke="#94a3b8" stroke-width="2"/><text x="219" y="21" fill="#cbd5e1" font-size="13">no</text>'
  f'</g>')

xs = [PAD + i * (COLW + GAP) for i in range(4)]
nx = [x + 14 for x in xs]
# Timeline: each segment runs from the end of a stage's label to the next node
LBLW = {"DONE": 46, "NEXT": 46, "LATER": 57}
seg = lambda i: (nx[i] + 26 + LBLW[COLS[i][0]] + 14, nx[i+1] - 24)
x1, x2 = seg(0)
a(f'<defs><linearGradient id="prog" gradientUnits="userSpaceOnUse" x1="{x1}" y1="0" x2="{x2}" y2="0"><stop offset="0" stop-color="#34d399"/><stop offset="1" stop-color="#fbbf24"/></linearGradient></defs>')
a(f'<line x1="{x1}" y1="{TL_Y}" x2="{x2}" y2="{TL_Y}" stroke="url(#prog)" stroke-width="3" stroke-linecap="round"/>')
x1, x2 = seg(1)
a(f'<line x1="{x1}" y1="{TL_Y}" x2="{x2}" y2="{TL_Y}" stroke="#fbbf24" stroke-opacity="0.5" stroke-width="3" stroke-dasharray="2 8" stroke-linecap="round"/>')
x1, x2 = seg(2)
a(f'<line x1="{x1}" y1="{TL_Y}" x2="{x2}" y2="{TL_Y}" stroke="#94a3b8" stroke-opacity="0.3" stroke-width="2" stroke-dasharray="1 9" stroke-linecap="round"/>')

for i, (label, color, kind, items) in enumerate(COLS):
    x, cx = xs[i], nx[i]
    # timeline node
    if kind == "done":
        a(f'<circle cx="{cx}" cy="{TL_Y}" r="13" fill="{color}"/>'
          f'<path d="M{cx-5.5} {TL_Y} l3.8 3.8 l7 -7.5" fill="none" stroke="#0b1220" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/>')
    elif kind == "next":
        a(f'<circle cx="{cx}" cy="{TL_Y}" r="19" fill="{color}" fill-opacity="0.15"/>'
          f'<circle cx="{cx}" cy="{TL_Y}" r="12" fill="#0b1220" stroke="{color}" stroke-width="3"/>'
          f'<circle cx="{cx}" cy="{TL_Y}" r="5" fill="{color}"/>')
    elif kind == "later":
        a(f'<circle cx="{cx}" cy="{TL_Y}" r="11" fill="#0b1220" stroke="{color}" stroke-width="3"/>')
    else:
        a(f'<circle cx="{cx}" cy="{TL_Y}" r="10" fill="#0b1220" stroke="{color}" stroke-width="2" stroke-dasharray="3 3"/>')
    a(f'<text x="{cx+26}" y="{TL_Y+5}" fill="{color}" font-size="13" font-weight="700" letter-spacing="2">{label}</text>')

    for j, (badge, title, sub) in enumerate(items):
        y = CARD_Y0 + j * (CARD_H + CARD_GAP)
        nope = kind == "nope"
        dash = ' stroke-dasharray="5 5"' if nope else ''
        op = ' opacity="0.7"' if nope else ''
        a(f'<g{op}>')
        if nope:
            a(f'<rect x="{x}" y="{y}" width="{COLW}" height="{CARD_H}" rx="14" fill="#ffffff" fill-opacity="0.02" stroke="#94a3b8" stroke-opacity="0.45"{dash}/>')
        else:
            a(f'<rect x="{x}" y="{y}" width="{COLW}" height="{CARD_H}" rx="14" fill="#ffffff" fill-opacity="0.045" stroke="#ffffff" stroke-opacity="0.09" filter="url(#soft)"/>')
            a(f'<rect x="{x}" y="{y+18}" width="4" height="{CARD_H-36}" rx="2" fill="{color}"/>')
        bx, by = x + 34, y + CARD_H / 2
        if kind == "done":
            a(f'<circle cx="{bx}" cy="{by}" r="15" fill="{color}" fill-opacity="0.16"/>')
        else:
            a(f'<circle cx="{bx}" cy="{by}" r="15" fill="none" stroke="{color}" stroke-opacity="0.7" stroke-width="1.5"/>')
        a(f'<text x="{bx}" y="{by+5}" fill="{color}" font-size="14" font-weight="700" text-anchor="middle">{escape(badge)}</text>')
        tcol = "#cbd5e1" if nope else "#f1f5f9"
        a(f'<text x="{x+60}" y="{y+35}" fill="{tcol}" font-size="15" font-weight="600">{escape(title)}</text>')
        a(f'<text x="{x+60}" y="{y+57}" fill="#94a3b8" font-size="13">{escape(sub)}</text>')
        a('</g>')

a(f'<text x="{PAD}" y="{H-30}" fill="#64748b" font-size="13">Numbers match the sections in ROADMAP.md · ideas and pull requests welcome</text>')
a('</svg>')
open(OUT, "w").write("\n".join(o) + "\n")
print("wrote", OUT)
