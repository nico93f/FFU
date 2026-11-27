"""The three pictures of a design: the sheet (faceplate and controls), the
card (the words) and the room (the instrument on the DJ stand)."""

from __future__ import annotations

import svgkit as K
from designs import Design
from svgkit import DIM, INK, TEAL, TRACK, badge, circle, group, paragraph, rect, text

W, H = 1600, 1000

DEPTH = {
    "simple": ("SIMPLE", "#9be564"),
    "between": ("IN BETWEEN", "#ffd166"),
    "deep": ("DEEP", "#c58bff"),
}


def part_color(part: str) -> str:
    if part == "drums":
        return TRACK["kick"]
    return TRACK.get(part, "#ffb347")


def chip(x, y, s, color, dark=True) -> tuple[str, float]:
    w = len(s) * 9.6 + 26
    out = rect(x, y, w, 30, 15, fill=color if dark else "none", stroke=color, sw=2)
    out += text(x + w / 2, y + 20.5, s, 14, "#15131a" if dark else color, 900, spacing=1.2)
    return out, x + w + 10


def backdrop() -> str:
    out = ""
    for x in range(0, W, 40):
        out += K.line(x, 0, x, H, "#1a1722", 1)
    for y in range(0, H, 40):
        out += K.line(0, y, W, y, "#1a1722", 1)
    return out


def header(d: Design, subtitle: str) -> str:
    out = text(56, 74, d.name, 48, INK, 900, "start", spacing=3)
    x = 56 + len(d.name) * 36 + 40
    label_, col = DEPTH[d.depth]
    c1, x = chip(x, 44, label_, col)
    c2, x = chip(x, 44, "PLAYS " + d.part.upper(), part_color(d.part), dark=False)
    out += c1 + c2
    out += text(W - 56, 66, subtitle, 15, DIM, 800, "end", spacing=2)
    t, _ = paragraph(58, 110, d.tagline, 20, 1460, TEAL, 600)
    return out + t


def footer(index: int) -> str:
    return text(56, H - 22, f"N5 instrument designs  {index:02d}/10   2026-11-27   a proposal on paper: nothing of it is built", 13, "#6f6880", 700, "start", spacing=1)


def sheet(d: Design, plate, index: int) -> str:
    """The faceplate, scaled to fit, with numbered callouts and their meanings.
    K.reset() comes before the plate is drawn: the plate's gradients are in it."""
    svg, pw, ph, callouts, hands, ppm = plate[:6]
    if len(plate) > 6:
        svg += plate[6][0]
    area_x, area_y, area_w, area_h = 30, 150, 1060, 800
    # Room under the plate for the hands, which reach in from the near edge.
    s = min(area_w / pw, area_h / (ph * 1.14))
    ox = area_x + (area_w - pw * s) / 2
    oy = area_y + (area_h - ph * s * 1.14) / 2 + 6
    out = backdrop() + header(d, "THE FACEPLATE")
    spot = K.D.radial([(0, "#3a3346", 0.85), (1, "#3a3346", 0)])
    out += K.ellipse(ox + pw * s / 2, oy + ph * s / 2, pw * s * 0.62, ph * s * 0.68, fill=spot)
    out += group(svg + hands, transform=f"translate({ox:.1f},{oy:.1f}) scale({s:.4f})")
    for n, x, y in callouts:
        out += badge(ox + x * s, oy + y * s, n)
    # The legend, as big as fits.
    lx, ly = 1122, 172
    out += rect(lx - 18, ly - 32, W - lx - 4, H - ly - 4, 16, fill="#17141e", stroke="#2b2635", sw=1.5)
    out += text(lx, ly, "WHAT EACH CONTROL DOES", 14, DIM, 900, "start", spacing=2)
    bottom = H - 96
    size = 16.0
    while size > 12:
        y = ly + 34
        for name, what in d.controls:
            y += size * 1.45 + len(K.wrap(what, size, W - lx - 62)) * size * 1.32 + 8
        if y <= bottom:
            break
        size -= 0.5
    y = ly + 34
    for i, (name, what) in enumerate(d.controls, 1):
        out += badge(lx + 12, y - 5, i)
        out += text(lx + 34, y, name, size + 1, INK, 800, "start", spacing=0.6)
        para, y = paragraph(lx + 34, y + size * 1.45, what, size, W - lx - 62, DIM, 500, 1.32)
        out += para
        y += 8
    # Scale: a metre, or a part of one, at the drawing's scale.
    for metres, name in ((1.0, "1 m"), (0.5, "50 cm"), (0.25, "25 cm")):
        if ppm * s * metres <= 340:
            break
    out += K.scale_bar(lx + 6, H - 50, ppm * s * metres, name)
    out += text(lx + 6 + ppm * s * metres + 14, H - 46, "SCALE", 11, DIM, 800, "start", spacing=1.5)
    return K.document(W, H, out + footer(index))


SECTIONS = [
    ("WHO IT IS FOR", "who"),
    ("IN THE ROOM: WALK UP, FOCUS, THE HANDS", "room"),
    ("CARTRIDGES", "cartridges"),
    ("BESIDE TODAY'S GEAR", "beside"),
    ("THE ENGINE ALREADY HAS", "has"),
    ("WHAT IS MISSING", "missing"),
    ("ITS SOUNDS", "sounds"),
]


def card(d: Design, index: int) -> str:
    """The words: two columns of sections."""
    out = backdrop() + header(d, "THE DESIGN IN WORDS")
    cols = [(56, 170), (820, 170)]
    split = {"who": 0, "room": 0, "cartridges": 0, "beside": 0, "has": 1, "missing": 1, "sounds": 1}
    width = 700
    size = 21.0
    while size > 14:
        ys = [170.0, 170.0]
        for _, key in SECTIONS:
            ys[split[key]] += 30 + len(K.wrap(getattr(d, key), size, width - 16)) * size * 1.42 + 26
        if max(ys) < 930:
            break
        size -= 0.5
    ys = [170.0, 170.0]
    for title, key in SECTIONS:
        col = split[key]
        x = cols[col][0]
        y = ys[col]
        colour = {"has": "#7be08f", "missing": "#ff8a7a", "sounds": "#ffd166"}.get(key, TEAL)
        out += rect(x, y - 16, 6, 22, 3, fill=colour)
        out += text(x + 16, y, title, 15, colour, 900, "start", spacing=1.6)
        para, y2 = paragraph(x + 16, y + 30, getattr(d, key), size, width - 16, INK if key != "beside" else DIM, 500, 1.42)
        out += para
        ys[col] = y2 + 26
    if d.clips:
        y = ys[1] + 4
        out += text(836, y, "ON THE PAGE: " + ", ".join(c + ".mp3" for c in d.clips), 13, DIM, 700, "start", spacing=0.5)
    return K.document(W, H, out + footer(index))


def room(d: Design, plate, index: int, scene) -> str:
    """The instrument on the DJ stand, seen over it from behind the player."""
    svg, pw, ph, _callouts, hands, ppm = plate[:6]
    upright = plate[6] if len(plate) > 6 else None
    body = scene(svg, pw, ph, hands, ppm, part_color(d.part), upright=upright)
    out = body
    # A small label over the picture.
    out += rect(36, 28, 520, 74, 14, fill="#000", opacity=0.45)
    out += text(56, 66, d.name, 30, INK, 900, "start", spacing=2)
    out += text(58, 90, "ON THE DJ STAND, FROM BEHIND THE PLAYER", 13, TEAL, 800, "start", spacing=1.6)
    _ = (circle, index)
    return K.document(1600, 900, out, background="#0b0912")
