"""Drawing helpers for the instrument sheets: SVG written as strings.

Everything here draws in the idiom of the gear already in the game: dark,
soft plastic bodies, chunky rounded buttons in muted colours that glow when
lit, knobs with cream caps and a ring of light, dark glass screens with teal
lettering, the keys of the computer keyboard printed in green, the player's
orange noodle hands. Our own look throughout.
"""

from __future__ import annotations

import math
from html import escape

FONT = "Open Sans, Noto Sans, DejaVu Sans, Arial, sans-serif"

# The engine's track colours (audio/core/src/params.rs), as on the gear.
TRACK = {
    "kick": "#ff5c4d",
    "snare": "#ffbf40",
    "clap": "#ff73bf",
    "hat": "#f2f299",
    "open_hat": "#b3f259",
    "tom": "#ff8c33",
    "perc": "#59e673",
    "cymbal": "#8cd9ff",
    "bass": "#5999ff",
    "keys": "#4de6bf",
    "lead": "#d966ff",
}

INK = "#f3eff8"  # lettering on the body
DIM = "#a9a3b6"  # quieter lettering
KEY = "#86e07e"  # computer keys, printed in green as on the gear
TEAL = "#5fe3c8"  # screen lettering
BADGE = "#ffd23f"  # callout numbers on the sheets
HAND = "#ff9d45"  # the player's hands
HAND_DARK = "#e0742a"
WIPE_RED = "#ff4a43"


# Colour -------------------------------------------------------------------


def rgb(color: str) -> tuple[float, float, float]:
    c = color.lstrip("#")
    return tuple(int(c[i : i + 2], 16) / 255 for i in (0, 2, 4))  # type: ignore[return-value]


def hexc(r: float, g: float, b: float) -> str:
    def part(v: float) -> str:
        return f"{max(0, min(255, round(v * 255))):02x}"

    return "#" + part(r) + part(g) + part(b)


def mix(a: str, b: str, t: float) -> str:
    ra, ga, ba = rgb(a)
    rb, gb, bb = rgb(b)
    return hexc(ra + (rb - ra) * t, ga + (gb - ga) * t, ba + (bb - ba) * t)


def lighten(c: str, t: float) -> str:
    return mix(c, "#ffffff", t)


def darken(c: str, t: float) -> str:
    return mix(c, "#000000", t)


def muted(c: str, t: float = 0.45) -> str:
    """The colour of a button that is not lit: the hue, dulled towards the body."""
    return mix(c, "#4a4652", t)


# Definitions shared by a document ------------------------------------------


class Defs:
    """Gradients and filters, made once per document and named by content."""

    def __init__(self) -> None:
        self._items: dict[str, str] = {}

    def _add(self, key: str, body: str) -> str:
        if key not in self._items:
            self._items[key] = body.replace("__ID__", f"d{len(self._items)}")
        return "url(#" + self._items[key].split('id="', 1)[1].split('"', 1)[0] + ")"

    def linear(self, stops: list[tuple[float, str, float]], x1=0, y1=0, x2=0, y2=1) -> str:
        key = f"lin{stops}{x1}{y1}{x2}{y2}"
        s = "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops)
        return self._add(key, f'<linearGradient id="__ID__" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">{s}</linearGradient>')

    def radial(self, stops: list[tuple[float, str, float]], cx=0.5, cy=0.5, r=0.5, fx=None, fy=None) -> str:
        fx = cx if fx is None else fx
        fy = cy if fy is None else fy
        key = f"rad{stops}{cx}{cy}{r}{fx}{fy}"
        s = "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops)
        return self._add(
            key, f'<radialGradient id="__ID__" cx="{cx}" cy="{cy}" r="{r}" fx="{fx}" fy="{fy}">{s}</radialGradient>'
        )

    def blur(self, std: float, keep: bool = True) -> str:
        """A glow: the shape blurred, with the shape itself kept on top or not."""
        key = f"blur{std}{keep}"
        merge = '<feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge>' if keep else ""
        return self._add(
            key,
            f'<filter id="__ID__" x="-60%" y="-60%" width="220%" height="220%">'
            f'<feGaussianBlur stdDeviation="{std}" result="b"/>{merge}</filter>',
        )

    def shadow(self, dy: float = 6, std: float = 6, alpha: float = 0.55) -> str:
        key = f"shadow{dy}{std}{alpha}"
        return self._add(
            key,
            f'<filter id="__ID__" x="-20%" y="-20%" width="140%" height="160%">'
            f'<feGaussianBlur in="SourceAlpha" stdDeviation="{std}"/>'
            f'<feOffset dy="{dy}" result="o"/>'
            f'<feComponentTransfer><feFuncA type="linear" slope="{alpha}"/></feComponentTransfer>'
            f'<feMerge><feMergeNode/><feMergeNode in="SourceGraphic"/></feMerge></filter>',
        )

    def render(self) -> str:
        return "<defs>" + "".join(self._items.values()) + "</defs>"

    def clear(self) -> None:
        self._items = {}


D = Defs()


def reset() -> None:
    """Starts a new document's definitions. Call it before drawing anything."""
    D.clear()


def document(width: int, height: int, body: str, background: str = "#121018") -> str:
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}" '
        f'width="{width}" height="{height}" font-family="{FONT}">'
        + D.render()
        + f'<rect width="{width}" height="{height}" fill="{background}"/>'
        + body
        + "</svg>\n"
    )


# Plain shapes -------------------------------------------------------------


def _attrs(**kw) -> str:
    out = []
    for k, v in kw.items():
        if v is None:
            continue
        name = k.rstrip("_").replace("_", "-")
        out.append(f'{name}="{v}"')
    return " ".join(out)


def f(v: float) -> str:
    return f"{v:.1f}".rstrip("0").rstrip(".") if isinstance(v, float) else str(v)


def rect(x, y, w, h, r=0, fill="none", stroke=None, sw=None, opacity=None, filter_=None, extra="") -> str:
    a = _attrs(fill=fill, stroke=stroke, stroke_width=sw, opacity=opacity, filter=filter_)
    return f'<rect x="{f(x)}" y="{f(y)}" width="{f(w)}" height="{f(h)}" rx="{f(r)}" {a} {extra}/>'


def circle(cx, cy, r, fill="none", stroke=None, sw=None, opacity=None, filter_=None) -> str:
    a = _attrs(fill=fill, stroke=stroke, stroke_width=sw, opacity=opacity, filter=filter_)
    return f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(r)}" {a}/>'


def ellipse(cx, cy, rx, ry, fill="none", stroke=None, sw=None, opacity=None, filter_=None) -> str:
    a = _attrs(fill=fill, stroke=stroke, stroke_width=sw, opacity=opacity, filter=filter_)
    return f'<ellipse cx="{f(cx)}" cy="{f(cy)}" rx="{f(rx)}" ry="{f(ry)}" {a}/>'


def path(d, fill="none", stroke=None, sw=None, opacity=None, filter_=None, cap="round", join="round", extra="") -> str:
    a = _attrs(
        fill=fill,
        stroke=stroke,
        stroke_width=sw,
        opacity=opacity,
        filter=filter_,
        stroke_linecap=cap if stroke else None,
        stroke_linejoin=join if stroke else None,
    )
    return f'<path d="{d}" {a} {extra}/>'


def line(x1, y1, x2, y2, stroke, sw=1, opacity=None, dash=None) -> str:
    a = _attrs(stroke=stroke, stroke_width=sw, opacity=opacity, stroke_dasharray=dash, stroke_linecap="round")
    return f'<line x1="{f(x1)}" y1="{f(y1)}" x2="{f(x2)}" y2="{f(y2)}" {a}/>'


def poly(points, fill="none", stroke=None, sw=None, opacity=None, filter_=None, closed=True) -> str:
    pts = " ".join(f"{f(x)},{f(y)}" for x, y in points)
    a = _attrs(fill=fill, stroke=stroke, stroke_width=sw, opacity=opacity, filter=filter_, stroke_linejoin="round")
    tag = "polygon" if closed else "polyline"
    return f'<{tag} points="{pts}" {a}/>'


def group(body: str, transform: str | None = None, opacity=None, filter_=None) -> str:
    a = _attrs(transform=transform, opacity=opacity, filter=filter_)
    return f"<g {a}>{body}</g>"


def text(x, y, s, size=14, fill=INK, weight=700, anchor="middle", spacing=0.4, opacity=None, rotate=None, italic=False) -> str:
    a = _attrs(
        x=f(x),
        y=f(y),
        font_size=size,
        fill=fill,
        font_weight=weight,
        text_anchor=anchor,
        letter_spacing=spacing,
        opacity=opacity,
        transform=f"rotate({rotate} {f(x)} {f(y)})" if rotate is not None else None,
        font_style="italic" if italic else None,
    )
    return f"<text {a}>{escape(str(s))}</text>"


def wrap(s: str, size: float, width: float, ratio: float = 0.54) -> list[str]:
    """Breaks text into lines that fit `width`, guessing a letter's width."""
    limit = max(8, int(width / (size * ratio)))
    lines: list[str] = []
    for para in s.split("\n"):
        words = para.split()
        cur = ""
        for w in words:
            if not cur:
                cur = w
            elif len(cur) + 1 + len(w) <= limit:
                cur += " " + w
            else:
                lines.append(cur)
                cur = w
        lines.append(cur)
    return lines


def paragraph(x, y, s, size=15, width=400, fill=DIM, weight=500, leading=1.42, anchor="start") -> tuple[str, float]:
    """Wrapped text; returns the SVG and the y under its last line."""
    out = []
    lines = wrap(s, size, width)
    for i, ln in enumerate(lines):
        out.append(text(x, y + i * size * leading, ln, size, fill, weight, anchor, spacing=0))
    return "".join(out), y + len(lines) * size * leading


def arc(cx, cy, r, a0, a1) -> str:
    """An arc path from angle a0 to a1 in degrees, 0 pointing up, clockwise."""

    def pt(a):
        rad = math.radians(a - 90)
        return cx + r * math.cos(rad), cy + r * math.sin(rad)

    x0, y0 = pt(a0)
    x1, y1 = pt(a1)
    large = 1 if (a1 - a0) % 360 > 180 else 0
    return f"M{f(x0)},{f(y0)} A{f(r)},{f(r)} 0 {large} 1 {f(x1)},{f(y1)}"


def polar(cx, cy, r, a) -> tuple[float, float]:
    rad = math.radians(a - 90)
    return cx + r * math.cos(rad), cy + r * math.sin(rad)


# Parts of gear ------------------------------------------------------------


def body(x, y, w, h, r=26, top="#2e2a33", bottom="#221f27", rim="#4a4350", lip="#8c7d6c") -> str:
    """The slab of an instrument, seen from above, with its lit top edge."""
    fill = D.linear([(0, top, 1), (1, bottom, 1)])
    return (
        rect(x, y + 10, w, h, r, fill="#000", opacity=0.55, filter_=D.blur(14, keep=False))
        + rect(x - 6, y - 6, w + 12, h + 12, r + 5, fill=D.linear([(0, lighten(lip, 0.25), 1), (1, darken(lip, 0.35), 1)]))
        + rect(x, y, w, h, r, fill=fill, stroke=rim, sw=2)
        + rect(x + 6, y + 4, w - 12, 3, 2, fill="#ffffff", opacity=0.06)
    )


def lamp(cx, cy, rx, ry, color="#ffe9c8", alpha=0.16) -> str:
    """The pool of light from the lamp that hangs over every instrument."""
    g = D.radial([(0, color, alpha), (0.6, color, alpha * 0.35), (1, color, 0)])
    return ellipse(cx, cy, rx, ry, fill=g)


def button(x, y, w, h, label="", color="#7a7484", lit=False, size=14, text_color=None, r=9, glow=1.0, sub=None) -> str:
    """A chunky button cap, its colour muted, or bright and glowing when lit."""
    face = lighten(color, 0.35) if lit else muted(color)
    edge = darken(face, 0.35)
    out = rect(x + 1, y + 5, w, h, r, fill="#000", opacity=0.5, filter_=D.blur(3, keep=False))
    if lit:
        out += rect(x - 4, y - 4, w + 8, h + 8, r + 4, fill=color, opacity=0.55 * glow, filter_=D.blur(9, keep=False))
    out += rect(x, y + 3, w, h, r, fill=edge)
    out += rect(x, y, w, h, r, fill=D.linear([(0, lighten(face, 0.12), 1), (1, face, 1)]))
    out += rect(x + 4, y + 2.5, w - 8, 2.2, 1.1, fill="#ffffff", opacity=0.22 if lit else 0.12)
    if label:
        tc = text_color or ("#ffffff" if not lit else darken(color, 0.72))
        lines = label.split("\n")
        lh = size * 1.05
        y0 = y + h / 2 + size * 0.36 - (len(lines) - 1) * lh / 2
        for i, ln in enumerate(lines):
            out += text(x + w / 2, y0 + i * lh, ln, size, tc, 800, spacing=0.6, opacity=1 if lit else 0.92)
    if sub:
        out += text(x + w / 2, y + h + 15, sub, 10.5, DIM, 700, spacing=0.8)
    return out


def pad(x, y, w, h, color, level=0.0, r=6, flash=False) -> str:
    """A rubber pad, lit from under as far as `level` goes."""
    face = mix("#3a3640", color, 0.22 + 0.78 * level)
    out = rect(x + 1, y + 4, w, h, r, fill="#000", opacity=0.45, filter_=D.blur(2.5, keep=False))
    if level > 0.6 or flash:
        out += rect(x - 3, y - 3, w + 6, h + 6, r + 3, fill=color, opacity=0.5 * level, filter_=D.blur(8, keep=False))
    out += rect(x, y + 2.5, w, h, r, fill=darken(face, 0.4))
    out += rect(x, y, w, h, r, fill=D.linear([(0, lighten(face, 0.18 if level > 0.5 else 0.05), 1), (1, face, 1)]))
    if flash:
        out += rect(x + 3, y + 3, w - 6, h - 6, max(1, r - 2), fill="#ffffff", opacity=0.55)
    return out


def knob(cx, cy, r, label="", value=0.5, color="#5fe3c8", cap="cream", label_size=12, show_ring=True, sub=None, mod=None) -> str:
    """An encoder: a ring of light for its value, a dark skirt, a cap, a pointer.

    `mod` is (colour, depth) for a modulation ring drawn just outside."""
    out = ""
    a0, a1 = -135, 135
    av = a0 + (a1 - a0) * value
    ring_r = r * 1.18
    if show_ring:
        out += path(arc(cx, cy, ring_r, a0, a1), stroke="#141218", sw=r * 0.2)
        if value > 0.01:
            out += path(arc(cx, cy, ring_r, a0, av), stroke=color, sw=r * 0.2, filter_=D.blur(2.2))
    if mod:
        mc, depth = mod
        out += path(arc(cx, cy, ring_r + r * 0.24, av - 70 * depth, av + 70 * depth), stroke=mc, sw=r * 0.12, filter_=D.blur(1.6))
    out += circle(cx + 1, cy + 4, r, fill="#000", opacity=0.55, filter_=D.blur(3, keep=False))
    out += circle(cx, cy, r, fill=D.radial([(0, "#3b3741", 1), (1, "#141217", 1)], cx=0.5, cy=0.35))
    capc = {"cream": ("#f4ead8", "#b8a88f"), "dark": ("#56525c", "#24212a"), "metal": ("#e8e8ee", "#8a8a96")}[cap]
    out += circle(cx, cy, r * 0.74, fill=D.radial([(0, capc[0], 1), (1, capc[1], 1)], cx=0.4, cy=0.3, r=0.75))
    px, py = polar(cx, cy, r * 0.66, av)
    qx, qy = polar(cx, cy, r * 0.18, av)
    out += line(qx, qy, px, py, "#1b1920" if cap != "dark" else "#ffffff", sw=max(2, r * 0.12))
    if label:
        out += text(cx, cy - ring_r - r * 0.32 - 3, label, label_size, INK, 800, spacing=0.6)
    if sub:
        out += text(cx, cy + ring_r + label_size + 4, sub, label_size - 1, DIM, 700, spacing=0.5)
    return out


def screen(x, y, w, h, r=10, tint="#0b1115") -> str:
    """Dark glass in a bezel. What it shows is drawn over it."""
    return (
        rect(x - 7, y - 7, w + 14, h + 14, r + 5, fill="#0e0d11", stroke="#3c3842", sw=1.5)
        + rect(x, y, w, h, r, fill=D.linear([(0, lighten(tint, 0.03), 1), (1, tint, 1)]))
        + rect(x, y, w, h, r, fill="none", stroke="#000", sw=2)
    )


def glass(x, y, w, h, r=10) -> str:
    """A sheen over a screen, drawn last."""
    return path(
        f"M{x + r},{y} L{x + w * 0.55},{y} L{x + w * 0.35},{y + h} L{x + r},{y + h} Q{x},{y + h} {x},{y + h - r} L{x},{y + r} Q{x},{y} {x + r},{y} Z",
        fill="#ffffff",
        opacity=0.035,
    )


def keyhint(x, y, s, size=12, anchor="middle") -> str:
    return text(x, y, s, size, KEY, 800, anchor, spacing=0.8)


def label(x, y, s, size=12, fill=INK, anchor="middle", weight=800, spacing=1.0, opacity=None) -> str:
    return text(x, y, s, size, fill, weight, anchor, spacing=spacing, opacity=opacity)


def logo(x, y, name, sub, color, size=30, anchor="start") -> str:
    return text(x, y, name, size, color, 900, anchor, spacing=1.5) + text(
        x + (0 if anchor == "start" else 0), y + size * 0.62, sub, size * 0.36, mix(color, "#ffffff", 0.3), 800, anchor, spacing=2.2
    )


def wipe(x, y, what="WIPE", w=78, h=46, key="0") -> str:
    return (
        keyhint(x + w / 2, y - 7, key)
        + button(x, y, w, h, what, WIPE_RED, lit=True, size=12, glow=0.7)
        + text(x + w / 2, y + h + 15, "TWICE", 10, DIM, 800, spacing=1)
    )


def slot(x, y, color, name=None, w=86, write=True, cart_color=None) -> str:
    """The cartridge slot: a dark pod with a lit mouth, a cartridge standing in
    it, and WRITE in front."""
    out = rect(x, y, w, 52, 12, fill="#17151b", stroke="#3d3844", sw=2)
    out += rect(x + 10, y + 12, w - 20, 12, 5, fill=color, opacity=0.9, filter_=D.blur(4))
    if name is not None:
        cc = cart_color or color
        out += rect(x + 13, y - 44, w - 26, 62, 6, fill=D.linear([(0, lighten(cc, 0.1), 1), (1, darken(cc, 0.25), 1)]), stroke=darken(cc, 0.5), sw=1.5)
        out += rect(x + 18, y - 38, w - 36, 32, 3, fill="#f4f1ea")
        out += rect(x + 18, y - 38, w - 36, 7, 2, fill=cc)
        for i, ln in enumerate(name.split("\n")[:2]):
            out += text(x + w / 2, y - 21 + i * 9, ln, 7.5, "#2a2630", 800, spacing=0.2)
    if write:
        out += button(x + w / 2 - 30, y + 30, 60, 24, "WRITE", "#c4505c", size=10)
    return out


def lever(x, y, length, options, active, color, vertical=True, size=11, label_side="right") -> str:
    """A slide switch with a detent for each option and a chunky handle."""
    n = len(options)
    out = ""
    if vertical:
        out += rect(x - 7, y - 6, 14, length + 12, 7, fill="#0f0e12", stroke="#3e3946", sw=1.5)
        for i, opt in enumerate(options):
            yy = y + length * i / (n - 1)
            on = i == active
            lx = x + 22 if label_side == "right" else x - 22
            out += circle(x, yy, 2.5, fill="#55505e")
            out += text(lx, yy + size * 0.36, opt, size, color if on else DIM, 800, "start" if label_side == "right" else "end", spacing=0.6)
        hy = y + length * active / (n - 1)
        out += rect(x - 15, hy - 11, 30, 22, 7, fill=D.linear([(0, lighten(color, 0.45), 1), (1, color, 1)]), filter_=D.shadow(3, 2.5, 0.6))
        out += rect(x - 11, hy - 1.5, 22, 3, 1.5, fill=darken(color, 0.45))
    else:
        out += rect(x - 6, y - 7, length + 12, 14, 7, fill="#0f0e12", stroke="#3e3946", sw=1.5)
        for i, opt in enumerate(options):
            xx = x + length * i / (n - 1)
            on = i == active
            out += circle(xx, y, 2.5, fill="#55505e")
            out += text(xx, y + 28, opt, size, color if on else DIM, 800, spacing=0.6)
        hx = x + length * active / (n - 1)
        out += rect(hx - 11, y - 15, 22, 30, 7, fill=D.linear([(0, lighten(color, 0.45), 1), (1, color, 1)]), filter_=D.shadow(3, 2.5, 0.6))
        out += rect(hx - 1.5, y - 11, 3, 22, 1.5, fill=darken(color, 0.45))
    return out


def fader(x, y, length, value, color, w=16, cap_w=34, cap_h=18) -> str:
    """A vertical slider; value 0 at the bottom."""
    out = rect(x - w / 2, y, w, length, w / 2, fill="#0c0b0f", stroke="#3a3542", sw=1.5)
    cy = y + length * (1 - value)
    out += rect(x - 2.5, cy, 5, y + length - cy, 2.5, fill=color, opacity=0.85, filter_=D.blur(2.5))
    out += rect(x - cap_w / 2, cy - cap_h / 2, cap_w, cap_h, 5, fill=D.linear([(0, "#f2eadb", 1), (1, "#b5a690", 1)]), filter_=D.shadow(3, 2, 0.6))
    out += rect(x - cap_w / 2 + 4, cy - 1.2, cap_w - 8, 2.4, 1.2, fill="#4a4250")
    return out


def light(cx, cy, color, on=True, r=5) -> str:
    if on:
        return circle(cx, cy, r * 2.2, fill=color, opacity=0.35, filter_=D.blur(4, keep=False)) + circle(cx, cy, r, fill=lighten(color, 0.4))
    return circle(cx, cy, r, fill="#2a2730", stroke="#45404c", sw=1)


def badge(x, y, n) -> str:
    """A callout number on a sheet."""
    return (
        circle(x + 1, y + 2, 13, fill="#000", opacity=0.5)
        + circle(x, y, 13, fill=BADGE, stroke="#1a1720", sw=2)
        + text(x, y + 5, n, 14, "#1a1720", 900, spacing=0)
    )


def finger(x0, y0, x1, y1, bend=0.25, w=11, color=HAND) -> str:
    """One noodle finger from the palm to what it presses."""
    mx, my = (x0 + x1) / 2, (y0 + y1) / 2
    dx, dy = x1 - x0, y1 - y0
    cx, cy = mx - dy * bend, my + dx * bend
    d = f"M{f(x0)},{f(y0)} Q{f(cx)},{f(cy)} {f(x1)},{f(y1)}"
    return (
        path(d, stroke=HAND_DARK, sw=w + 4)
        + path(d, stroke=color, sw=w)
        + path(d, stroke="#ffffff", sw=w * 0.22, opacity=0.25)
        + circle(x1, y1, w * 0.62, fill=lighten(color, 0.1), stroke=HAND_DARK, sw=2)
        + circle(x1 - w * 0.18, y1 - w * 0.2, w * 0.2, fill="#ffffff", opacity=0.5)
    )


def hand(px, py, targets, rest=None, palm=30, finger_w=None, arm=True, bend=0.12, grip=False, arm_angle=0.0) -> str:
    """The player's hand, waiting at the near edge as in the game: a palm, the
    forearm going off towards the player, stubby fingers at rest and a long
    noodle finger stretched to every target (the hands flying to keys and
    knobs)."""
    fw = finger_w or palm * 0.5
    out = ""
    if arm:
        g = D.linear([(0, HAND, 1), (0.6, HAND, 0.9), (1, HAND, 0)])
        forearm = path(
            f"M{f(px - palm * 0.6)},{f(py)} C{f(px - palm * 0.75)},{f(py + palm * 1.5)} {f(px - palm * 0.6)},{f(py + palm * 2.4)} "
            f"{f(px - palm * 0.55)},{f(py + palm * 3.4)} L{f(px + palm * 0.55)},{f(py + palm * 3.4)} "
            f"C{f(px + palm * 0.6)},{f(py + palm * 2.4)} {f(px + palm * 0.75)},{f(py + palm * 1.5)} {f(px + palm * 0.6)},{f(py)} Z",
            fill=g,
        )
        out += group(forearm, transform=f"rotate({arm_angle:.1f} {f(px)} {f(py)})") if arm_angle else forearm
    if rest is None:
        rest = max(0, 4 - len(targets))
    stubs = []
    for k in range(rest):
        a = -145 + k * (100 / max(1, rest - 1)) if rest > 1 else -95
        stubs.append(a)
    # The thumb, off to the side.
    stubs.append(-10 if px > 0 else -170)
    for a in stubs:
        rad = math.radians(a)
        x0, y0 = px + math.cos(rad) * palm * 0.45, py + math.sin(rad) * palm * 0.45
        ln = 1.25 if a != stubs[-1] else 1.05
        x1, y1 = px + math.cos(rad) * palm * ln, py + math.sin(rad) * palm * ln
        out += line(x0, y0, x1, y1, HAND_DARK, fw + 4) + line(x0, y0, x1, y1, HAND, fw)
        out += circle(x1 - fw * 0.12, y1 - fw * 0.18, fw * 0.18, fill="#ffffff", opacity=0.4)
    for i, (tx, ty) in enumerate(targets):
        ang = math.atan2(ty - py, tx - px)
        bx = px + math.cos(ang) * palm * 0.5
        by = py + math.sin(ang) * palm * 0.5
        out += finger(bx, by, tx, ty, bend * (1 if i % 2 == 0 else -1), fw)
    out += ellipse(px, py, palm * 0.95, palm * 0.85, fill=D.radial([(0, lighten(HAND, 0.15), 1), (1, HAND, 1)], cx=0.4, cy=0.35), stroke=HAND_DARK, sw=2.5)
    out += ellipse(px - palm * 0.3, py - palm * 0.32, palm * 0.36, palm * 0.2, fill="#ffffff", opacity=0.3)
    if grip:
        for k in range(3):
            out += path(arc(px, py, palm * (0.42 + 0.14 * k), 215, 325), stroke=HAND_DARK, sw=2.2, opacity=0.6)
    return out


def mallet(px, py, tx, ty, head="#c58bff") -> str:
    """A mallet held at (px, py) with its head on (tx, ty)."""
    return (
        line(px, py, tx, ty, "#5b3a1e", 9)
        + line(px, py, tx, ty, "#c99a62", 6)
        + circle(tx, ty, 17, fill=D.radial([(0, lighten(head, 0.35), 1), (1, darken(head, 0.25), 1)], cx=0.4, cy=0.35), stroke=darken(head, 0.5), sw=2)
    )


def scale_bar(x, y, px_per_m, label_text="1 m") -> str:
    return (
        line(x, y, x + px_per_m, y, DIM, 2)
        + line(x, y - 6, x, y + 6, DIM, 2)
        + line(x + px_per_m, y - 6, x + px_per_m, y + 6, DIM, 2)
        + text(x + px_per_m / 2, y - 10, label_text, 12, DIM, 700)
    )


def wave_points(fn, x, y, w, h, n=96) -> list[tuple[float, float]]:
    """A single cycle drawn from fn(phase 0..1) -> -1..1."""
    return [(x + w * i / (n - 1), y - h / 2 * fn(i / (n - 1))) for i in range(n)]


def polyline_d(points) -> str:
    return "M" + " L".join(f"{f(px)},{f(py)}" for px, py in points)
