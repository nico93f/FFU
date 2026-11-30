"""Page helpers and the parts of a readable face, drawn as SVG strings.

Built on the instrument sheets' kit (`../2026-11-27-instruments/svgkit.py`):
the same dark plastic, chunky buttons and cream knobs as the gear in the
game. What is new here are the parts every readable face shares: a section
plate with its name on a strip of its colour, a knob with a lit strip over it
(its name and its value), a button with its key on a little green cap, the
info strip that says what the pointer is on, the SIMPLE / FULL switch, and the
pointer itself.
"""

from __future__ import annotations

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "2026-11-27-instruments"))

import svgkit as sk  # noqa: E402
from svgkit import D, arc, circle, darken, ellipse, lighten, line, mix, path, poly, polar, rect, text  # noqa: E402,F401

INK = sk.INK
DIM = sk.DIM
KEY = sk.KEY
BADGE = sk.BADGE

# What each instrument is lit in: its track's colour, as on the gear.
SYNTH_1 = sk.TRACK["bass"]
SYNTH_2 = sk.TRACK["keys"]
DRUMS = "#ff6a4d"
RED = "#ff4a43"
GOOD = "#7fe07a"
COSTS = "#ffb347"

# The sections' colours, the same on a face and on the big screen.
SEC = {
    "osc1": "#56c8ff",
    "osc2": "#7aa8ff",
    "fm": "#c58bff",
    "wave": "#9aa2ff",
    "filter": "#ffa24d",
    "drive": "#ff6b5e",
    "fenv": "#ffd84a",
    "amp": "#7fe07a",
    "lfo": "#ff6fc8",
    "wlfo": "#b98cff",
    "wenv": "#6fe0c8",
    "fx": "#5fb4ff",
    "loop": "#9de0ff",
    "sound": "#f0c8ff",
    "play": "#4de6bf",
    "track": "#ffd23f",
    "cart": "#e9a06b",
    "steps": "#c7c2d2",
    "kit": "#ffcf7a",
    "perform": "#ff9de0",
    "view": "#b4a7ff",
}

DRUM_COLOURS = [
    ("KICK", sk.TRACK["kick"]),
    ("SNARE", sk.TRACK["snare"]),
    ("CLAP", sk.TRACK["clap"]),
    ("HAT", sk.TRACK["hat"]),
    ("OPEN HAT", sk.TRACK["open_hat"]),
    ("TOM", sk.TRACK["tom"]),
    ("PERC", sk.TRACK["perc"]),
    ("CYMBAL", sk.TRACK["cymbal"]),
]


# Words on a page ---------------------------------------------------------------


def width_of(s: str, size: float, bold: bool = True) -> float:
    """A guess at how wide a line of the font is."""
    total = 0.0
    for ch in s:
        if ch == " ":
            total += 0.3
        elif ch.isupper() or ch.isdigit():
            total += 0.72 if bold else 0.64
        elif ch in "il.,:;'!|":
            total += 0.3
        elif ch in "mw":
            total += 0.86
        else:
            total += 0.56
    return total * size


def fit(s: str, size: float, width: float, bold: bool = True) -> float:
    """The size, no bigger than `size`, at which `s` fits `width`."""
    w = width_of(s, size, bold)
    return size if w <= width else size * width / w


def wrap(s: str, size: float, width: float, bold: bool = False) -> list[str]:
    lines: list[str] = []
    for para in s.split("\n"):
        cur = ""
        for word in para.split():
            trial = word if not cur else cur + " " + word
            if cur and width_of(trial, size, bold) > width:
                lines.append(cur)
                cur = word
            else:
                cur = trial
        lines.append(cur)
    return lines


def para(x, y, s, size=29, width=1000, fill=INK, weight=500, leading=1.36, anchor="start") -> tuple[str, float]:
    """Wrapped text; the SVG and the y under its last line."""
    out = []
    lines = wrap(s, size, width, weight >= 700)
    for i, ln in enumerate(lines):
        out.append(text(x, y + i * size * leading, ln, size, fill, weight, anchor, spacing=0))
    return "".join(out), y + (len(lines) - 1) * size * leading + size * 0.45


def num(x, y, n, r=22) -> str:
    """A numbered callout on a drawing."""
    return (
        circle(x + 2, y + 3, r, fill="#000", opacity=0.55)
        + circle(x, y, r, fill=BADGE, stroke="#1a1720", sw=3)
        + text(x, y + r * 0.42, str(n), r * 1.18, "#1a1720", 900, spacing=0)
    )


def page(width: int, height: int, body: str) -> str:
    return sk.document(width, height, body, background="#121018")


def header(title: str, sub: str, colour: str, w: int = 1080) -> str:
    out = rect(0, 0, w, 8, 0, fill=colour)
    out += text(44, 84, title, fit(title, 58, w - 88), INK, 900, "start", spacing=1.5)
    out += text(44, 132, sub, fit(sub, 32, w - 88), colour, 800, "start", spacing=0.5)
    return out


def image(x, y, w, h, href, r=18) -> str:
    """A picture from the batch folder, with rounded corners."""
    cid = f"clip{abs(hash((x, y, w, h, href))) % 1000000}"
    return (
        f'<clipPath id="{cid}"><rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}"/></clipPath>'
        f'<image href="{href}" x="{x}" y="{y}" width="{w}" height="{h}" preserveAspectRatio="xMidYMid slice" clip-path="url(#{cid})"/>'
        + rect(x, y, w, h, r, fill="none", stroke="#3c3842", sw=3)
    )


def tag(x, y, s, colour, size=24, dark="#15131a") -> str:
    w = width_of(s, size) * 1.04 + len(s) * 1.2 + size * 1.3
    return rect(x, y, w, size * 1.6, size * 0.5, fill=colour) + text(x + w / 2, y + size * 1.12, s, size, dark, 900, spacing=1.2)


def runs(name: str, what: str, size: float, width: float) -> list[list[tuple[str, bool]]]:
    """A bold name and plain words after it, broken into lines that fit."""
    words = [(w, True) for w in name.split()] + [(w, False) for w in what.split()]
    lines: list[list[tuple[str, bool]]] = []
    cur: list[tuple[str, bool]] = []
    used = 0.0
    for word, bold in words:
        ww = width_of(word, size, bold)
        space = size * 0.28
        if cur and used + space + ww > width:
            lines.append(cur)
            cur, used = [], 0.0
        if cur:
            used += space
        cur.append((word, bold))
        used += ww
    if cur:
        lines.append(cur)
    return lines


def legend(y: float, items: list[tuple[str, str]], colour: str, w: int = 1080, size: float = 27, first: int = 1) -> tuple[str, float]:
    """The numbered parts under a drawing: the name in bold, what it does after it."""
    out = rect(24, y - 10, w - 48, 4, 2, fill=colour, opacity=0.5)
    y += 44
    lead = size * 1.3
    for i, (name, what) in enumerate(items, first):
        out += num(62, y - size * 0.36, i, 22)
        lines = runs(name + ".", what, size, w - 146)
        for k, ln in enumerate(lines):
            spans = []
            for bold in (True, False):
                words = [word for word, b in ln if b == bold]
                if not words:
                    continue
                phrase = sk.escape(" ".join(words) + (" " if bold else ""))
                if bold:
                    spans.append(f'<tspan font-weight="900" fill="{INK}" letter-spacing="0.5">{phrase}</tspan>')
                else:
                    spans.append(f'<tspan font-weight="500" fill="#d2ccdc">{phrase}</tspan>')
            out += f'<text xml:space="preserve" x="102" y="{y + k * lead:.1f}" font-size="{size}">{"".join(spans)}</text>'
        y += len(lines) * lead + 16
    return out, y


def bullets(x, y, items: list[str], colour: str, size: float = 27, width: float = 960) -> tuple[str, float]:
    out = ""
    for s in items:
        out += circle(x + 8, y - size * 0.32, 7, fill=colour)
        body, bottom = para(x + 30, y, s, size, width - 30, "#d2ccdc", 500, 1.3)
        out += body
        y = bottom + size * 1.05
    return out, y


def good_costs(y: float, good: str, costs: str, x: float = 44, w: float = 1000) -> tuple[str, float]:
    out = text(x, y, "GOOD", 25, GOOD, 900, "start", spacing=2)
    body, bottom = para(x + 128, y, good, 28, w - 128, INK, 500, 1.3)
    out += body
    y = bottom + 46
    out += text(x, y, "COSTS", 25, COSTS, 900, "start", spacing=2)
    body, bottom = para(x + 128, y, costs, 28, w - 128, INK, 500, 1.3)
    out += body
    return out, bottom


# The parts of a readable face --------------------------------------------------


def face(w, h, rim, r=28) -> str:
    """An instrument's face seen square on: dark plastic, a rim lit in its colour."""
    out = rect(6, 14, w, h, r, fill="#000", opacity=0.55, filter_=D.blur(12, keep=False))
    out += rect(-7, -7, w + 14, h + 14, r + 7, fill=rim, opacity=0.5, filter_=D.blur(5))
    out += rect(-4, -4, w + 8, h + 8, r + 4, fill=darken(rim, 0.35))
    out += rect(0, 0, w, h, r, fill=D.linear([(0, "#2c2931", 1), (1, "#1d1b21", 1)]), stroke="#46404e", sw=2)
    out += rect(10, 5, w - 20, 3, 2, fill="#ffffff", opacity=0.07)
    return out


def plate(x, y, w, h, title, colour, size=17) -> tuple[str, float]:
    """A section: an inset panel, its name on a strip of its colour. Returns the
    SVG and the y under the strip."""
    hh = round(size * 1.8)
    out = rect(x, y, w, h, 13, fill="#141217", stroke=mix(colour, "#141217", 0.5), sw=2)
    out += f'<path d="M{x},{y + hh} L{x},{y + 13} Q{x},{y} {x + 13},{y} L{x + w - 13},{y} Q{x + w},{y} {x + w},{y + 13} L{x + w},{y + hh} Z" fill="{colour}"/>'
    s = fit(title, size, w - 24)
    out += text(x + 12, y + hh * 0.5 + s * 0.36, title, s, darken(colour, 0.82), 900, "start", spacing=1.0)
    return out, y + hh


def strip(x, y, w, h, name, value, colour, lit=False, name_size=15, value_size=18, dim=False) -> str:
    """A knob's lit strip: a little screen with its name and its value."""
    out = rect(x, y, w, h, 7, fill="#06070a", stroke=lighten(colour, 0.2) if lit else "#3a3642", sw=3 if lit else 1.5)
    if lit:
        out += rect(x - 4, y - 4, w + 8, h + 8, 10, fill=colour, opacity=0.3, filter_=D.blur(6, keep=False))
    ns = fit(name, name_size, w - 10)
    vs = fit(value, value_size, w - 10, False)
    nc = "#6d6778" if dim else (lighten(colour, 0.25) if not lit else lighten(colour, 0.45))
    out += text(x + w / 2, y + h * 0.42, name, ns, nc, 900, spacing=0.5)
    out += text(x + w / 2, y + h * 0.42 + vs * 1.08, value, vs, "#6d6778" if dim else INK, 700, spacing=0.2)
    return out


def sknob(cx, top, w, name, value, colour, frac=0.5, r=22, lit=False, name_size=15, value_size=18, sh=46, sub=None, dim=False) -> tuple[str, float]:
    """A knob with its strip over it. Returns the SVG and the y under it."""
    out = strip(cx - w / 2, top, w, sh, name, value, colour, lit, name_size, value_size, dim)
    kcy = top + sh + 10 + r * 1.25
    if lit:
        out += circle(cx, kcy, r * 1.55, fill="none", stroke="#ffffff", sw=3, opacity=0.9)
        out += circle(cx, kcy, r * 1.6, fill="#ffffff", opacity=0.12, filter_=D.blur(5, keep=False))
    out += sk.knob(cx, kcy, r, value=frac, color=colour if not dim else "#55505e")
    bottom = kcy + r * 1.3
    if sub:
        sy = kcy + r * 1.62 + 13
        out += text(cx, sy, sub, fit(sub, 14, w), DIM, 800, spacing=0.8)
        bottom = sy + 4
    return out, bottom


def hknob(x, y, w, h, name, value, colour, frac=0.5, r=17) -> str:
    """A knob with its strip beside it, for a row of parts."""
    out = strip(x, y, w - 2 * r - 22, h, name, value, colour, name_size=14, value_size=16)
    out += sk.knob(x + w - r - 6, y + h / 2, r, value=frac, color=colour)
    return out


def keycap(x, y, k, size=13) -> str:
    """The computer's key for a part, on a little green cap at its corner."""
    w = max(22, width_of(k, size) + 12)
    return rect(x - w / 2, y - 11, w, 22, 5, fill="#0d1a0f", stroke=darken(KEY, 0.2), sw=1.5) + text(x, y + size * 0.36, k, size, KEY, 800, spacing=0.4)


def btn(x, y, w, h, label, colour, lit=False, size=17, key=None, hover=False) -> str:
    """A button, its key on a cap at its top right corner."""
    out = ""
    if hover:
        out += rect(x - 6, y - 6, w + 12, h + 12, 14, fill="none", stroke="#ffffff", sw=3)
    s = size
    longest = max(label.split("\n"), key=len) if label else ""
    if longest:
        s = fit(longest, size, w - 10)
    out += sk.button(x, y, w, h, label, colour, lit=lit, size=s, r=9)
    if key:
        out += keycap(x + w - 8, y - 2, key)
    return out


def light(cx, cy, colour, on=True, r=6) -> str:
    return sk.light(cx, cy, colour, on, r)


def glass(x, y, w, h, r=10, tint="#0b1115") -> str:
    return sk.screen(x, y, w, h, r, tint)


def keys(x, y, w, h, whites=17, first_letter=7, lit: set[int] | None = None, colour=SYNTH_2, letter_size=17) -> str:
    """Piano keys seen square on, from a C, the computer's letters printed on
    them as in the game: A is the C at white key `first_letter` (a C too)."""
    lit = lit or set()
    kw = w / whites
    out = rect(x - 4, y - 4, w + 8, h + 8, 6, fill="#08070a")
    white_letters = "ASDFGHJKL"
    # The black key after white key k (counted from the lettered C), and its letter.
    black_letters = {0: "W", 1: "E", 3: "T", 4: "Y", 5: "U", 7: "O", 8: "P"}
    has_black = [True, True, False, True, True, True, False]
    for i in range(whites):
        fill = lighten(colour, 0.35) if i in lit else "#cdc8d8"
        out += rect(x + i * kw + 1, y, kw - 2, h, 4, fill=fill)
        out += rect(x + i * kw + 1, y + h - 10, kw - 2, 10, 4, fill="#000", opacity=0.12)
        k = i - first_letter
        if 0 <= k < len(white_letters):
            out += text(x + (i + 0.5) * kw, y + h - 20, white_letters[k], letter_size, "#3a3542", 800, spacing=0)
    for i in range(whites - 1):
        if not has_black[i % 7]:
            continue
        bx = x + (i + 1) * kw - kw * 0.3
        out += rect(bx, y, kw * 0.6, h * 0.6, 3, fill="#1a1820", stroke="#000", sw=1)
        k = i - first_letter
        if k in black_letters:
            out += text(bx + kw * 0.3, y + h * 0.6 - 12, black_letters[k], letter_size - 1, INK, 800, spacing=0)
    return out


def pads(x, y, w, h, n=16, on=(), colour="#c7c2d2", playhead=None, gap_every=4, level=None) -> str:
    """A row of step pads in beats of four."""
    gap = 8
    groups = n // gap_every
    pw = (w - gap * (groups - 1)) / n
    out = ""
    for i in range(n):
        px = x + i * pw + (i // gap_every) * gap
        lv = 0.0
        if i in on:
            lv = 1.0 if level is None else level.get(i, 1.0)
        out += sk.pad(px + 2, y, pw - 4, h, colour, level=lv, r=5, flash=(playhead == i and i in on))
        if playhead == i:
            out += rect(px + 2, y + h + 5, pw - 4, 4, 2, fill="#ffffff", opacity=0.85)
    return out


def face_switch(x, y, w, h, full=True, colour="#ffffff", key=None) -> str:
    """The SIMPLE / FULL switch: a rocker, the face it is on lit."""
    out = rect(x, y, w, h, h / 2, fill="#0b0a0d", stroke="#4a4552", sw=2)
    half = w / 2
    lx = x + (half if full else 0)
    out += rect(lx + 4, y + 4, half - 8, h - 8, (h - 8) / 2, fill=colour, opacity=0.35, filter_=D.blur(6, keep=False))
    out += rect(lx + 4, y + 4, half - 8, h - 8, (h - 8) / 2, fill=lighten(colour, 0.15))
    size = fit("SIMPLE", h * 0.42, half - 18)
    out += text(x + half / 2, y + h / 2 + size * 0.36, "SIMPLE", size, "#17151b" if not full else "#8b8496", 900, spacing=1)
    out += text(x + half * 1.5, y + h / 2 + size * 0.36, "FULL", size, "#17151b" if full else "#8b8496", 900, spacing=1)
    if key:
        out += keycap(x + w - 10, y - 2, key)
    return out


def pointer(x, y, s=1.0) -> str:
    """The mouse pointer, its tip at (x, y)."""
    pts = [(0, 0), (0, 30), (8, 23), (13, 35), (19, 32), (14, 21), (24, 21)]
    p = [(x + px * s, y + py * s) for px, py in pts]
    return poly([(a + 2, b + 3) for a, b in p], fill="#000", opacity=0.5) + poly(p, fill="#ffffff", stroke="#111", sw=2 * s)


def hover_ring(cx, cy, r) -> str:
    return circle(cx, cy, r, fill="none", stroke="#ffffff", sw=3, opacity=0.95) + circle(cx, cy, r + 3, fill="none", stroke="#ffffff", sw=6, opacity=0.18)


def info_strip(x, y, w, h, name, value, line_, colour, picture: str = "", how: str = "", pic_w: float = 150) -> str:
    """The info strip: the name and value of what the pointer is on, one line of
    what it does, and a little picture of its effect."""
    out = rect(x, y, w, h, 10, fill="#07080b", stroke=colour, sw=2.5)
    out += rect(x - 4, y - 4, w + 8, h + 8, 13, fill=colour, opacity=0.18, filter_=D.blur(7, keep=False))
    tx = x + 16
    out += text(tx, y + 30, name, 22, lighten(colour, 0.3), 900, "start", spacing=0.8)
    nw = width_of(name, 22)
    out += text(tx + nw + 14, y + 30, value, 22, INK, 800, "start", spacing=0.3)
    avail = w - 32 - (pic_w + 12 if picture else 0)
    lines = wrap(line_, 18, avail)
    if len(lines) > 1 and h < 110:
        raise ValueError(f"the info strip's line does not fit one line: {line_!r}")
    for i, ln in enumerate(lines[:2]):
        out += text(tx, y + 56 + i * 23, ln, 18, "#d9d3e3", 600, "start", spacing=0)
    if how:
        out += text(tx, y + h - 12, how, 13, KEY, 800, "start", spacing=0.6)
    if picture:
        out += picture
    return out


# Little pictures of a knob's effect ------------------------------------------


def filter_pic(x, y, w, h, colour, cut=0.45, res=0.3, mark=True) -> str:
    """A low pass's curve: flat, a bump at the cutoff, then down."""
    out = rect(x, y, w, h, 6, fill="#0d0c11", stroke="#2c2832", sw=1)
    pts = []
    n = 60
    cx = x + w * cut
    for i in range(n + 1):
        px = x + 6 + (w - 12) * i / n
        t = (px - cx) / w
        if t < 0:
            v = 0.62 + res * 0.35 * max(0.0, 1 - abs(t) * 9)
        else:
            v = 0.62 + res * 0.35 * max(0.0, 1 - t * 14) - t * 3.2
        v = max(0.04, min(0.96, v))
        pts.append((px, y + h - v * h))
    d = "M" + " L".join(f"{a:.1f},{b:.1f}" for a, b in pts)
    out += path(d + f" L{x + w - 6},{y + h - 2} L{x + 6},{y + h - 2} Z", fill=colour, opacity=0.18)
    out += path(d, stroke=colour, sw=3)
    if mark:
        out += line(cx, y + 6, cx, y + h - 4, "#ffffff", 2, opacity=0.8, dash="4 4")
    return out


def env_pic(x, y, w, h, colour, a=0.12, d=0.25, s=0.45, r=0.3, lit=None) -> str:
    """An envelope's shape; `lit` names the stage to light (a, d, s, r)."""
    out = rect(x, y, w, h, 6, fill="#0d0c11", stroke="#2c2832", sw=1)
    x0, y0 = x + 6, y + h - 6
    top = y + 8
    span = w - 12
    total = a + d + 0.25 + r
    xa = x0 + span * a / total
    xd = xa + span * d / total
    xs = xd + span * 0.25 / total
    xr = x0 + span
    ys = y0 - (y0 - top) * s
    stages = {"a": (x0, y0, xa, top), "d": (xa, top, xd, ys), "s": (xd, ys, xs, ys), "r": (xs, ys, xr, y0)}
    d_ = f"M{x0},{y0} L{xa},{top} L{xd},{ys} L{xs},{ys} L{xr},{y0}"
    out += path(d_ + " Z", fill=colour, opacity=0.15)
    out += path(d_, stroke=colour, sw=3)
    if lit in stages:
        a1, b1, a2, b2 = stages[lit]
        out += line(a1, b1, a2, b2, "#ffffff", 5)
    return out


def drive_pic(x, y, w, h, colour, amount=0.6) -> str:
    out = rect(x, y, w, h, 6, fill="#0d0c11", stroke="#2c2832", sw=1)
    import math

    pts = []
    for i in range(41):
        t = -1 + 2 * i / 40
        g = 1 + amount * 6
        v = (g * t) / math.sqrt(1 + (g * t) ** 2)
        pts.append((x + 6 + (w - 12) * i / 40, y + h / 2 - v * (h / 2 - 8)))
    out += line(x + 6, y + h - 6, x + w - 6, y + 6, "#3a3642", 1.5, dash="3 4")
    out += path("M" + " L".join(f"{a:.1f},{b:.1f}" for a, b in pts), stroke=colour, sw=3)
    return out


def echo_pic(x, y, w, h, colour, n=4) -> str:
    out = rect(x, y, w, h, 6, fill="#0d0c11", stroke="#2c2832", sw=1)
    for i in range(n):
        bx = x + 14 + i * (w - 28) / n
        bh = (h - 16) * (0.85 ** (i * 2))
        out += rect(bx, y + h - 8 - bh, 10, bh, 3, fill=colour, opacity=1 - i * 0.2)
    return out


def space_pic(x, y, w, h, colour) -> str:
    out = rect(x, y, w, h, 6, fill="#0d0c11", stroke="#2c2832", sw=1)
    cx, cy = x + w * 0.3, y + h / 2
    for i in range(4):
        out += path(arc(cx, cy, 10 + i * 13, 40, 140), stroke=colour, sw=3, opacity=1 - i * 0.22)
    out += circle(cx, cy, 6, fill=colour)
    return out


def wave_pic(x, y, w, h, colour, kind="saw", cycles=2) -> str:
    out = rect(x, y, w, h, 6, fill="#0d0c11", stroke="#2c2832", sw=1)
    import math

    pts = []
    n = 120
    for i in range(n + 1):
        ph = (i / n * cycles) % 1.0
        if kind == "saw":
            v = 1 - 2 * ph
        elif kind == "square":
            v = 1 if ph < 0.5 else -1
        else:
            v = math.sin(ph * 2 * math.pi)
        pts.append((x + 8 + (w - 16) * i / n, y + h / 2 - v * (h / 2 - 9)))
    out += path("M" + " L".join(f"{a:.1f},{b:.1f}" for a, b in pts), stroke=colour, sw=2.5)
    return out


def bars_pic(x, y, w, h, colour, values) -> str:
    out = rect(x, y, w, h, 6, fill="#0d0c11", stroke="#2c2832", sw=1)
    bw = (w - 16) / len(values)
    for i, v in enumerate(values):
        out += rect(x + 8 + i * bw + 1, y + h - 10, bw - 2, 4, 1, fill="#3a3642")
        if v > 0:
            out += rect(x + 8 + i * bw + 1, y + h - 6 - (h - 14) * v, bw - 2, (h - 14) * v, 2, fill=colour)
    return out
