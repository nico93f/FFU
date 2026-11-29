"""Page helpers and the parts every easy input shares, drawn as SVG strings.

Built on the instrument sheets' kit (`../2026-11-27-instruments/svgkit.py`):
the same dark plastic, chunky buttons, cream knobs and the player's orange
noodle hands. What is new here is the plug: the parts that say an easy
machine is an input wired into a real instrument (the lit name of what it
is plugged into, the jack and the cable, the three lamps that say whether
the instrument still plays what was sent).
"""

from __future__ import annotations

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "2026-11-27-instruments"))

import svgkit as sk  # noqa: E402
from svgkit import D, circle, darken, ellipse, lighten, line, mix, path, rect, text  # noqa: E402,F401

# What each instrument is lit in: its track's colour, as on the gear.
SYNTH_1 = sk.TRACK["bass"]
SYNTH_2 = sk.TRACK["keys"]
SYNTH_3 = sk.TRACK["lead"]
DRUMS = "#ff6a4d"
# Notes over chords that have changed since they were sent.
OLD = "#ffd84a"
# Notes changed by hand on the instrument: the player's hands' own orange.
HAND = "#ff9d45"
PAPER = "#121018"
INK = sk.INK
DIM = sk.DIM
TEAL = sk.TEAL

CHORD = {
    "Am": "#ffcf5a",
    "F": "#6aa8ff",
    "C": "#b99cff",
    "G": "#f06bd8",
    "Dm": "#7fe07a",
    "E": "#ff7a3d",
    "Em": "#ff9e7a",
}

WIDE = 0.6  # a bold capital's width, as a share of the font size


def fits(s: str, size: float, ratio: float = WIDE) -> float:
    return len(s) * size * ratio


def wrap(s: str, size: float, width: float, ratio: float = 0.53) -> list[str]:
    limit = max(6, int(width / (size * ratio)))
    lines: list[str] = []
    for para in s.split("\n"):
        cur = ""
        for word in para.split():
            if not cur:
                cur = word
            elif len(cur) + 1 + len(word) <= limit:
                cur += " " + word
            else:
                lines.append(cur)
                cur = word
        lines.append(cur)
    return lines


def para(x, y, s, size=30, width=900, fill=INK, weight=500, leading=1.36, anchor="start", ratio=0.53) -> tuple[str, float]:
    """Wrapped text; the SVG and the y under its last line."""
    out = []
    lines = wrap(s, size, width, ratio)
    for i, ln in enumerate(lines):
        out.append(text(x, y + i * size * leading, ln, size, fill, weight, anchor, spacing=0))
    return "".join(out), y + (len(lines) - 1) * size * leading + size * 0.45


def label(x, y, s, size=20, fill=INK, anchor="middle", weight=800, spacing=1.0, opacity=None) -> str:
    return text(x, y, s, size, fill, weight, anchor, spacing=spacing, opacity=opacity)


def num(x, y, n, r=25) -> str:
    """A numbered callout on a drawing."""
    return (
        circle(x + 2, y + 3, r, fill="#000", opacity=0.55)
        + circle(x, y, r, fill=sk.BADGE, stroke="#1a1720", sw=3)
        + text(x, y + r * 0.42, str(n), r * 1.18, "#1a1720", 900, spacing=0)
    )


def page(width: int, height: int, body: str) -> str:
    return sk.document(width, height, body, background="#121018")


def header(title: str, sub: str, colour: str, w: int = 1080) -> str:
    out = rect(0, 0, w, 8, 0, fill=colour)
    out += text(44, 84, title, 58, INK, 900, "start", spacing=1.5)
    out += text(44, 132, sub, 32, colour, 800, "start", spacing=0.5)
    return out


def image(x, y, w, h, href, r=18) -> str:
    """A picture from the batch folder, with rounded corners."""
    cid = f"clip{abs(hash((x, y, w, h, href))) % 100000}"
    return (
        f'<clipPath id="{cid}"><rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}"/></clipPath>'
        f'<image href="{href}" x="{x}" y="{y}" width="{w}" height="{h}" preserveAspectRatio="xMidYMid slice" clip-path="url(#{cid})"/>'
        + rect(x, y, w, h, r, fill="none", stroke="#3c3842", sw=3)
    )


def tag(x, y, s, colour, size=24, dark="#15131a") -> str:
    w = fits(s, size, 0.66) + size * 1.2
    return rect(x, y, w, size * 1.6, size * 0.5, fill=colour) + text(x + w / 2, y + size * 1.12, s, size, dark, 900, spacing=1.2)


def today_and_idea(y: float, href: str, img_w: int, img_h: int, idea: str, colour: str) -> tuple[str, float]:
    """The machine as it is in the game today, beside the one idea that changed."""
    out = image(40, y, img_w, img_h, href)
    out += tag(54, y + 14, "TODAY", "#f3eff8", 22)
    x = 40 + img_w + 30
    w = 1080 - x - 40
    out += text(x, y + 30, "THE ONE IDEA", 24, colour, 900, "start", spacing=1.5)
    body, bottom = para(x, y + 74, idea, 29, w, INK, 600, 1.3)
    out += body
    return out, max(y + img_h, bottom)


def runs(name: str, what: str, size: float, width: float) -> list[list[tuple[str, bool]]]:
    """A bold name and plain words after it, broken into lines that fit:
    each line a list of (words, bold)."""
    words = [(w, True) for w in name.split()] + [(w, False) for w in what.split()]
    lines: list[list[tuple[str, bool]]] = []
    cur: list[tuple[str, bool]] = []
    used = 0.0

    def width_of(word: str, bold: bool) -> float:
        total = 0.0
        for ch in word:
            if ch.isupper() or ch.isdigit():
                total += 0.72 if bold else 0.66
            elif ch in "il.,:;'!":
                total += 0.3
            else:
                total += 0.56
        return total * size

    for word, bold in words:
        ww = width_of(word, bold)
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


def legend(y: float, items: list[tuple[str, str]], colour: str, w: int = 1080, size: float = 27) -> tuple[str, float]:
    """The numbered controls, under the drawing: the name in bold, what it does after it."""
    out = rect(24, y - 10, w - 48, 4, 2, fill=colour, opacity=0.5)
    y += 44
    lead = size * 1.3
    for i, (name, what) in enumerate(items, 1):
        out += num(62, y - size * 0.36, i, 23)
        for k, ln in enumerate(runs(name + ".", what, size, w - 146)):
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
        y += len(runs(name + ".", what, size, w - 146)) * lead + 16
    return out, y


# The plug: the parts every easy input shares ----------------------------------


def cable(d: str, colour: str, lit: bool = True, w: float = 16, pulses: list[tuple[float, float]] | None = None) -> str:
    """A fat rubber cable along a path, glowing in the colour of what it feeds."""
    out = path(d, stroke="#000", sw=w + 8, opacity=0.45, filter_=D.blur(4, keep=False))
    out += path(d, stroke=darken(colour, 0.55) if lit else "#2b2830", sw=w + 4)
    out += path(d, stroke=colour if lit else "#4a4552", sw=w)
    out += path(d, stroke="#ffffff", sw=w * 0.22, opacity=0.35 if lit else 0.12)
    if lit:
        out += path(d, stroke=colour, sw=w * 2.2, opacity=0.18, filter_=D.blur(6, keep=False))
    for px, py in pulses or []:
        out += circle(px, py, w * 1.3, fill=lighten(colour, 0.5), opacity=0.55, filter_=D.blur(5, keep=False))
        out += circle(px, py, w * 0.55, fill="#ffffff")
    return out


def jack(cx, cy, colour, r=30, lit=True) -> str:
    """The socket on the machine with the cable's chunky plug in it, seen from above."""
    out = circle(cx + 2, cy + 5, r * 1.25, fill="#000", opacity=0.5, filter_=D.blur(4, keep=False))
    out += circle(cx, cy, r * 1.25, fill="#16141a", stroke="#4b4652", sw=3)
    if lit:
        out += circle(cx, cy, r * 1.25, fill="none", stroke=colour, sw=4, opacity=0.9, filter_=D.blur(2.5))
    out += circle(cx, cy, r, fill=D.radial([(0, "#d8d4de", 1), (1, "#6e6878", 1)], cx=0.4, cy=0.35))
    out += circle(cx, cy, r * 0.62, fill=darken(colour, 0.15) if lit else "#55505e", stroke="#1a1720", sw=2)
    out += circle(cx - r * 0.2, cy - r * 0.22, r * 0.16, fill="#ffffff", opacity=0.5)
    return out


def plate(x, y, w, h, into: str, colour: str, word: str = "INTO", sending: bool = True, big: float = 46, light: str = "SEND") -> str:
    """The lit name of what the machine is plugged into, with its SEND light."""
    out = rect(x + 2, y + 6, w, h, 16, fill="#000", opacity=0.5, filter_=D.blur(5, keep=False))
    out += rect(x - 6, y - 6, w + 12, h + 12, 20, fill=colour, opacity=0.35, filter_=D.blur(10, keep=False))
    out += rect(x, y, w, h, 16, fill="#0d0c10", stroke=colour, sw=4)
    out += text(x + 20, y + 32, word, 22, lighten(colour, 0.3), 900, "start", spacing=2)
    size = min(big, (w - 40) / (len(into) * 0.76))
    out += text(x + 20, y + h - 20, into, size, lighten(colour, 0.35), 900, "start", spacing=1)
    lx, ly = x + w - 26, y + 26
    if sending:
        out += circle(lx, ly, 15, fill=colour, opacity=0.6, filter_=D.blur(5, keep=False))
        out += circle(lx, ly, 8, fill=lighten(colour, 0.6))
    else:
        out += circle(lx, ly, 8, fill="#2a2730", stroke="#45404c", sw=1)
    out += text(lx - 18, ly + 6, light, 15, DIM, 800, "end", spacing=1)
    return out


def lamps(x, y, w, into: str, lit: int, colour: str, chords: bool = True, size: float = 19, gap: float = 10, across: bool = False) -> tuple[str, float]:
    """The three lamps: AS SENT, OLD CHORDS, CHANGED ON <instrument>. One is lit.
    Stacked, each `w` wide; or `across`, side by side in `w`."""
    names = [("AS SENT", colour)]
    if chords:
        names.append(("OLD CHORDS", OLD))
    names.append((f"CHANGED ON {into}", HAND))
    out = ""
    h = size * 2.0
    each = (w - gap * (len(names) - 1)) / len(names) if across else w
    longest = max(len(n) for n, _ in names)
    size = min(size, (each - h - 18) / (longest * 0.7))
    for i, (name, c) in enumerate(names):
        xx = x + i * (each + gap) if across else x
        yy = y if across else y + i * (h + gap)
        out += _lamp(xx, yy, each, h, name, c, i == lit, size)
    return out, (y + h) if across else y + len(names) * (h + gap) - gap


def _lamp(x, y, w, h, name, c, on, size) -> str:
    out = rect(x, y, w, h, h / 2, fill="#0d0c10", stroke=c if on else "#3a3542", sw=2.5)
    if on:
        out += rect(x - 4, y - 4, w + 8, h + 8, h / 2 + 4, fill=c, opacity=0.25, filter_=D.blur(7, keep=False))
    out += circle(x + h / 2 + 2, y + h / 2, h * 0.24, fill=c if on else "#2c2932", stroke=None if on else "#4a4452", sw=1)
    out += text(x + h + 8, y + h / 2 + size * 0.36, name, size, lighten(c, 0.2) if on else "#6d6778", 900, "start", spacing=0.6)
    return out


def eyes(cx, cy, r, open_: bool, look=(0.0, 0.0)) -> str:
    """A blob's two eyes: open and looking, or shut."""
    out = ""
    for side in (-1, 1):
        ex = cx + side * r * 0.36
        ey = cy - r * 0.18
        if open_:
            out += ellipse(ex, ey, r * 0.2, r * 0.25, fill="#ffffff", stroke="#1a1720", sw=2)
            out += circle(ex + look[0] * r * 0.08, ey + look[1] * r * 0.1, r * 0.1, fill="#1a1720")
            out += circle(ex + look[0] * r * 0.08 - r * 0.04, ey + look[1] * r * 0.1 - r * 0.05, r * 0.035, fill="#ffffff")
        else:
            out += path(f"M{ex - r * 0.17},{ey} Q{ex},{ey + r * 0.12} {ex + r * 0.17},{ey}", stroke="#1a1720", sw=max(2, r * 0.06), opacity=0.7)
    return out


def keyboard(x, y, w, h, low: int, count: int, lit: dict[int, str], names: bool = False, name_size: float = 14) -> str:
    """A little piano keyboard from MIDI pitch `low` (a C or an F), `count` white keys,
    the pitches in `lit` coloured."""
    whites = []
    p = low
    while len(whites) < count:
        if p % 12 in (0, 2, 4, 5, 7, 9, 11):
            whites.append(p)
        p += 1
    kw = w / count
    out = rect(x - 2, y - 2, w + 4, h + 4, 3, fill="#0a090c")
    for i, wp in enumerate(whites):
        c = lit.get(wp)
        out += rect(x + i * kw + 0.6, y, kw - 1.2, h, 2, fill=c if c else "#9a95a6")
        if c:
            out += rect(x + i * kw - 1, y - 1, kw + 2, h + 2, 3, fill=c, opacity=0.5, filter_=D.blur(3, keep=False))
            out += rect(x + i * kw + 0.6, y, kw - 1.2, h, 2, fill=lighten(c, 0.15))
            out += circle(x + (i + 0.5) * kw, y + h * 0.8, min(kw * 0.26, h * 0.12), fill="#15131a")
    for i, wp in enumerate(whites):
        bp = wp + 1
        if bp % 12 in (1, 3, 6, 8, 10) and i < count - 1:
            c = lit.get(bp)
            bx = x + (i + 1) * kw - kw * 0.32
            out += rect(bx, y, kw * 0.64, h * 0.6, 1.5, fill=c if c else "#1d1b22", stroke="#0a090c", sw=1)
            if c:
                out += circle(bx + kw * 0.32, y + h * 0.45, kw * 0.17, fill="#15131a")
    if names:
        spelled = []
        for p in sorted(lit):
            spelled.append(NOTE_NAMES[p % 12])
        out += text(x + w / 2, y + h + name_size + 4, " ".join(spelled), name_size, INK, 800, spacing=0.5)
    return out


NOTE_NAMES = ["C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]
