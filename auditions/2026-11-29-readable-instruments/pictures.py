"""The drawings that are not a whole face: the camera seen from the side, the
frames at two screen shapes, a section zoomed in on, the pointer's examples,
the small faces of the choices. Each returns (svg, width, height, callouts)."""

from __future__ import annotations

import math

import faces
import kit
from kit import INK, SEC, circle, darken, lighten, line, path, poly, rect, text

W = 1000


# The camera, from the side ----------------------------------------------------


def camera_icon(x, y, angle, s=1.0, colour="#ffffff") -> str:
    """A little camera at (x, y) looking along `angle` (degrees, 0 to the right)."""
    body = rect(-22 * s, -14 * s, 30 * s, 28 * s, 5 * s, fill="#2a2730", stroke=colour, sw=2.5)
    lens = poly([(8 * s, -8 * s), (24 * s, -14 * s), (24 * s, 14 * s), (8 * s, 8 * s)], fill="#2a2730", stroke=colour, sw=2.5)
    return kit.sk.group(body + lens, transform=f"translate({x:.1f} {y:.1f}) rotate({angle:.1f})")


def side_view(today: bool):
    """The instrument on its table seen from the side, the player, the camera
    and what it sees."""
    w, h = 470, 390
    out = rect(0, 0, w, h, 18, fill="#17151c", stroke="#2c2832", sw=2)
    floor = 280
    out += line(16, floor, w - 16, floor, "#3a3642", 3)
    # The table and the instrument's face, leaning towards the player at 15 degrees.
    tx = 300
    out += rect(tx - 10, floor - 70, 20, 70, 3, fill="#2c2832")
    out += rect(tx - 110, floor - 80, 220, 12, 4, fill="#3a3642")
    a = math.radians(-15)
    fx0, fy0 = tx - 100, floor - 90
    fx1, fy1 = fx0 + 200 * math.cos(a), fy0 + 200 * math.sin(a)
    colour = kit.SYNTH_2
    out += line(fx0, fy0, fx1, fy1, colour, 12)
    out += text(fx1 - 10, fy1 + 34, "THE FACE", 16, colour, 900, "end", spacing=1)
    mx, my = (fx0 + fx1) / 2, (fy0 + fy1) / 2
    # The face's normal: square to it, up and towards the player.
    nx, ny = math.sin(a), -math.cos(a)
    if today:
        # The player's head, the camera just above it looking down.
        out += circle(110, floor - 150, 24, fill="#ff9d45", opacity=0.85)
        out += rect(92, floor - 126, 36, 126, 12, fill="#ff9d45", opacity=0.6)
        cx, cy = 120, floor - 196
        look = math.degrees(math.atan2(my - cy, mx - cx))
        out += path(f"M{cx},{cy} L{fx0 - 4},{fy0 + 2} L{fx1 + 4},{fy1 + 4} Z", fill="#ffffff", opacity=0.08)
        out += line(cx, cy, fx0, fy0, "#ffffff", 1.5, opacity=0.6, dash="5 5")
        out += line(cx, cy, fx1, fy1, "#ffffff", 1.5, opacity=0.6, dash="5 5")
        out += camera_icon(cx, cy, look)
        out += text(24, floor + 40, "TODAY", 22, INK, 900, "start", spacing=1.5)
        out += text(24, floor + 68, "Over the head, looking down: the", 18, kit.DIM, 700, "start", spacing=0)
        out += text(24, floor + 92, "far end smaller, leaning away", 18, kit.DIM, 700, "start", spacing=0)
    else:
        dist = 140
        cx, cy = mx + nx * dist, my + ny * dist
        look = math.degrees(math.atan2(my - cy, mx - cx))
        out += path(f"M{cx},{cy} L{fx0 - 2},{fy0} L{fx1 + 2},{fy1} Z", fill=colour, opacity=0.12)
        out += line(cx, cy, fx0, fy0, colour, 1.5, opacity=0.8, dash="5 5")
        out += line(cx, cy, fx1, fy1, colour, 1.5, opacity=0.8, dash="5 5")
        out += line(cx, cy, mx, my, "#ffffff", 2, opacity=0.9)
        # The right angle where the line of sight meets the face.
        ux, uy = math.cos(a), math.sin(a)
        p1 = (mx + ux * 14, my + uy * 14)
        p2 = (p1[0] + nx * 14, p1[1] + ny * 14)
        p3 = (mx + nx * 14, my + ny * 14)
        out += path(f"M{p1[0]:.1f},{p1[1]:.1f} L{p2[0]:.1f},{p2[1]:.1f} L{p3[0]:.1f},{p3[1]:.1f}", stroke="#ffffff", sw=2)
        out += camera_icon(cx, cy, look, colour=colour)
        out += text(24, floor + 40, "PROPOSED", 22, colour, 900, "start", spacing=1.5)
        out += text(24, floor + 68, "Square to the face: every part", 18, kit.DIM, 700, "start", spacing=0)
        out += text(24, floor + 92, "the same size, nothing leaning", 18, kit.DIM, 700, "start", spacing=0)
    return out, w, h, []


def schematic_synth(w: float) -> str:
    """A wide synthesizer's face, square on, at any width (its height is half
    of it): the plates of the full face, small."""
    h = w * 0.5
    s = w / 1000
    out = kit.face(w, h, kit.SYNTH_2, r=20 * s)

    def plate(x, y, pw, ph, name, colour):
        p, top = kit.plate(x * s, y * s, pw * s, ph * s, name, colour, size=max(8, 15 * s))
        return p, top / s

    out += rect(10 * s, 10 * s, 980 * s, 50 * s, 8 * s, fill="#07080b", stroke=SEC["filter"], sw=2)
    out += text(26 * s, 42 * s, "CUTOFF  520 Hz", 20 * s, SEC["filter"], 900, "start", spacing=0.5)
    # The top row.
    p, top = plate(10, 70, 120, 110, "CARTRIDGE", SEC["cart"])
    out += p
    out += kit.glass(142 * s, 74 * s, 420 * s, 102 * s, 8 * s)
    out += text(160 * s, 108 * s, "SYNTH 2   Chord memory, warmer", 18 * s, lighten(kit.SYNTH_2, 0.3), 800, "start", spacing=0)
    p, top = plate(576, 70, 190, 110, "BIG SCREEN", kit.SYNTH_2)
    out += p
    p, top = plate(778, 70, 212, 110, "FACE", "#ffffff")
    out += p
    out += kit.face_switch(792 * s, (top + 16) * s, 184 * s, 34 * s, True, "#ffffff")
    # The middle row: eight knobs in one row.
    p, top = plate(10, 192, 130, 150, "SOUND", SEC["sound"])
    out += p
    p, top = plate(152, 192, 610, 150, "KNOBS: FILTER, PAGE 1 OF 11", SEC["filter"])
    out += p
    names = [("CUTOFF", "520 Hz"), ("RESONANCE", "32%"), ("TYPE", "LOW PASS"), ("SLOPE", "12 dB"), ("ENVELOPE", "+2.8 oct"), ("KEY TRACK", "50%"), ("", ""), ("", "")]
    pitch = 610 / 8
    for i, (n, v) in enumerate(names):
        part, _ = kit.sknob((152 + pitch * (i + 0.5)) * s, (top + 8) * s, (pitch - 8) * s, n, v, SEC["filter"], 0.4, r=16 * s, sh=34 * s, name_size=12 * s, value_size=14 * s, lit=(i == 0), dim=not n)
        out += part
    p, top = plate(774, 192, 216, 150, "PLAYING THE KEYS", SEC["play"])
    out += p
    # The bottom row.
    p, top = plate(10, 354, 220, 70, "LOOP", SEC["loop"])
    out += p
    p, top = plate(242, 354, 620, 70, "STEPS OF BAR 3", SEC["steps"])
    out += p
    out += kit.pads(254 * s, (top + 6) * s, 596 * s, 26 * s, 16, on={0, 3, 6, 8, 11, 14}, colour=kit.SYNTH_2)
    p, top = plate(874, 354, 116, 70, "THIS TRACK", SEC["track"])
    out += p
    out += kit.keys(14 * s, 432 * s, 972 * s, 60 * s, whites=36, first_letter=99)
    return out


def frame(w, h, label_, body: str, colour="#ffffff") -> str:
    out = rect(0, 0, w, h, 6, fill="#07060a")
    out += body
    out += rect(0, 0, w, h, 6, fill="none", stroke="#5a5466", sw=3)
    out += kit.tag(10, h + 12, label_, colour, 18)
    return out


def frames():
    """The face filling a 21:9 screen and a 16:9 one."""
    out = ""
    # 21:9, the user's 3440 by 1440: the face fits the height.
    fw, fh = 1000, 1000 * 1440 / 3440
    fsw = fh / 0.5 * 0.96
    body = kit.sk.group(schematic_synth(fsw), transform=f"translate({(fw - fsw) / 2:.1f} {fh * 0.02:.1f})")
    out += frame(fw, fh, "3440 BY 1440: THE FACE FITS THE HEIGHT", body)
    y = fh + 70
    # 16:9, 1280 by 720: the face fits the width.
    gw, gh = 1000, 1000 * 9 / 16
    gsw = gw * 0.96
    body = kit.sk.group(schematic_synth(gsw), transform=f"translate({gw * 0.02:.1f} {(gh - gsw * 0.5) / 2:.1f})")
    out += kit.sk.group(frame(gw, gh, "1280 BY 720: THE FACE FITS THE WIDTH", body), transform=f"translate(0 {y:.1f})")
    return out, W, y + gh + 50, []


def zoomed():
    """A click on KNOBS: the camera moves in on that section, square on."""
    fw, fh = 1000, 563
    body, top = kit.plate(14, 14, fw - 28, fh - 28, "KNOBS: FILTER, PAGE 1 OF 11", SEC["filter"], size=30)
    body += kit.btn(fw - 260, 20, 110, 40, "BACK", "#6b6478", size=20, key=",")
    body += kit.btn(fw - 140, 20, 110, 40, "NEXT", "#6b6478", size=20, key=".")
    names = [("CUTOFF", "520 Hz", 0.42), ("RESONANCE", "32%", 0.32), ("TYPE", "LOW PASS", 0.0), ("SLOPE", "12 dB", 0.0), ("ENVELOPE", "+2.8 oct", 0.7), ("KEY TRACK", "50%", 0.5), ("", "", 0.0), ("", "", 0.0)]
    pitch = (fw - 28) / 4
    for i, (n, v, f) in enumerate(names):
        r, c = divmod(i, 4)
        part, _ = kit.sknob(14 + pitch * (c + 0.5), top + 16 + r * 236, pitch - 30, n, v, SEC["filter"], f, r=46, sh=84, name_size=28, value_size=32, lit=(i == 0), dim=not n)
        body += part
    out = frame(fw, fh, "A CLICK ON A SECTION'S NAME: THE CAMERA MOVES IN ON IT", body, SEC["filter"])
    return out, W, fh + 50, []


# What the pointer shows -----------------------------------------------------------


def anatomy():
    """The pointer on CUTOFF, every part of what it shows numbered."""
    w, h = 1000, 312
    out = rect(0, 0, w, h, 18, fill="#1d1b21", stroke="#3a3642", sw=2)
    y0 = 92
    part, _ = kit.sknob(150, y0, 200, "CUTOFF", "520 Hz", SEC["filter"], 0.42, r=46, sh=78, name_size=26, value_size=30, lit=True)
    out += part
    out += kit.pointer(158, y0 + 78 + 10 + 57 + 6, 1.4)
    sx = 330
    pic = kit.filter_pic(w - 16 - 210 - 16, y0 + 18, 210, 150, SEC["filter"], cut=0.42, res=0.32)
    out += rect(sx, y0, w - sx - 16, 190, 12, fill="#07080b", stroke=SEC["filter"], sw=3)
    out += text(sx + 22, y0 + 46, "CUTOFF", 34, lighten(SEC["filter"], 0.3), 900, "start", spacing=1)
    out += text(sx + 182, y0 + 46, "520 Hz, DARK", 30, INK, 800, "start", spacing=0.5)
    out += text(sx + 22, y0 + 88, "How bright the sound is.", 22, "#d9d3e3", 600, "start", spacing=0)
    out += text(sx + 22, y0 + 116, "Lower: darker, rounder.", 22, "#d9d3e3", 600, "start", spacing=0)
    out += text(sx + 22, y0 + 144, "Higher: brighter, more buzz.", 22, "#d9d3e3", 600, "start", spacing=0)
    out += text(sx + 22, y0 + 176, "DRAG UP OR DOWN, OR THE WHEEL.", 15, kit.KEY, 800, "start", spacing=0.6)
    out += pic
    out += text(24, 44, "ON THE INSTRUMENT", 20, kit.DIM, 900, "start", spacing=1.5)
    out += text(sx, 72, "THE INFO STRIP, ALONG ITS TOP", 20, kit.DIM, 900, "start", spacing=1.5)
    callouts = [(1, 60, y0 + 160), (2, 60, y0 + 6), (3, sx - 30, y0 + 34), (4, sx - 30, y0 + 112), (5, w - 52, y0 + 6), (6, sx - 30, y0 + 170)]
    return out, w, h, callouts


EXAMPLES = [
    (
        "button",
        "REC",
        "off",
        "Records what you play on the keys into SYNTH 2's loop.",
        "CLICK, OR R.",
        "#d94a55",
    ),
    (
        "pad",
        "CLAP, STEP 5",
        "a hit, 100",
        "Click: take it away. Drag up or down: louder or softer.",
        "SHIFT: ACCENT.  CTRL: GHOST.",
        kit.DRUM_COLOURS[2][1],
    ),
    (
        "feel",
        "FEEL",
        "LAZY 12",
        "Plays the drum a little after the beat, or before it: rushed.",
        "DRAG UP OR DOWN.  DOUBLE CLICK: ON BEAT.",
        kit.DRUM_COLOURS[0][1],
    ),
    (
        "switch",
        "FACE",
        "FULL",
        "SIMPLE puts away all but the parts most used, and makes them big.",
        "CLICK.",
        "#ffffff",
    ),
]


def example(kind, name, value, line_, how, colour):
    w, h = 1000, 168
    out = rect(0, 0, w, h, 16, fill="#1d1b21", stroke="#3a3642", sw=2)
    cx, cy = 110, h / 2
    if kind == "button":
        out += kit.btn(cx - 70, cy - 32, 140, 64, "REC", colour, size=26, key="R", hover=True)
        out += kit.pointer(cx + 20, cy + 8, 1.2)
        pic = ""
    elif kind == "pad":
        out += kit.sk.pad(cx - 40, cy - 40, 80, 80, colour, level=1.0, r=10)
        out += rect(cx - 47, cy - 47, 94, 94, 14, fill="none", stroke="#ffffff", sw=3)
        out += kit.pointer(cx + 8, cy + 4, 1.2)
        pic = kit.bars_pic(w - 16 - 150 - 16, 26, 150, 116, colour, [0, 0, 0, 0, 1.0, 0, 0, 0, 0, 0, 0, 0, 1.0, 0, 0, 0])
    elif kind == "feel":
        out += kit.hover_ring(cx, cy + 4, 50)
        out += kit.sk.knob(cx, cy + 4, 38, value=0.38, color=colour)
        out += kit.pointer(cx + 10, cy + 12, 1.2)
        px0 = w - 16 - 150 - 16
        pic = rect(px0, 26, 150, 116, 6, fill="#0d0c11", stroke="#2c2832", sw=1)
        pic += text(px0 + 10, 46, "THE BEATS, AND THE HITS", 11, kit.DIM, 900, "start", spacing=0.5)
        for i in range(4):
            bx = px0 + 18 + i * 36
            pic += line(bx, 56, bx, 132, "#ffffff", 2, opacity=0.5)
            pic += rect(bx + 6, 76, 12, 44, 3, fill=colour)
    else:
        out += kit.face_switch(cx - 90, cy - 26, 180, 52, True, "#ffffff")
        out += rect(cx - 96, cy - 32, 192, 64, 32, fill="none", stroke="#ffffff", sw=3)
        out += kit.pointer(cx + 40, cy + 6, 1.2)
        pic = ""
    out += text(240, 50, name, 26, lighten(colour, 0.25), 900, "start", spacing=0.8)
    out += text(240 + kit.width_of(name, 26) + 16, 50, value, 26, INK, 800, "start", spacing=0.3)
    avail = w - 260 - (180 if pic else 20)
    lines = kit.wrap(line_, 21, avail)
    for i, ln in enumerate(lines[:2]):
        out += text(240, 84 + i * 26, ln, 21, "#d9d3e3", 600, "start", spacing=0)
    out += text(240, h - 18, how, 15, kit.KEY, 800, "start", spacing=0.6)
    out += pic
    return out, w, h, []


# Small faces, for the choices ------------------------------------------------------


def mini_face(x, y, w, h, name, colour, full: bool, switch: bool = True) -> str:
    """An instrument's face, small: its plates, its switch at the top right."""
    out = kit.sk.group(kit.face(w, h, colour, r=16), transform=f"translate({x} {y})")
    out += text(x + 14, y + 28, name, 18, lighten(colour, 0.3), 900, "start", spacing=1)
    if switch:
        out += kit.face_switch(x + w - 126, y + 10, 114, 28, full, "#ffffff")
    gy = y + 50
    gh = h - 62
    if full:
        cols, rows = 6, 4
        for r in range(rows):
            for c in range(cols):
                bw = (w - 24 - (cols - 1) * 6) / cols
                bh = (gh - (rows - 1) * 6) / rows
                bx = x + 12 + c * (bw + 6)
                by = gy + r * (bh + 6)
                cc = list(SEC.values())[(r * cols + c) % len(SEC)]
                out += rect(bx, by, bw, bh, 5, fill="#141217", stroke=kit.mix(cc, "#141217", 0.4), sw=1.5)
                out += rect(bx, by, bw, 7, 3, fill=cc)
                out += circle(bx + bw / 2, by + bh * 0.62, min(bw, bh) * 0.2, fill="#d8ccb6")
    else:
        cols = 3
        for c in range(cols):
            bw = (w - 24 - (cols - 1) * 8) / cols
            bx = x + 12 + c * (bw + 8)
            cc = [SEC["filter"], SEC["amp"], SEC["fx"]][c]
            out += rect(bx, gy, bw, gh, 8, fill="#141217", stroke=kit.mix(cc, "#141217", 0.4), sw=2)
            out += rect(bx, gy, bw, 12, 5, fill=cc)
            out += circle(bx + bw / 2, gy + gh * 0.58, min(bw, gh) * 0.28, fill="#e8dcc6")
    return out


def choice_switches(one_each: bool):
    w, h = 1000, 330 if one_each else 420
    out = ""
    y = 0
    if not one_each:
        out += rect(240, 0, 520, 92, 14, fill="#f3eff8")
        out += text(266, 38, "SETTINGS", 18, "#5a5466", 900, "start", spacing=1.5)
        out += text(266, 72, "INSTRUMENTS", 24, "#1a1720", 900, "start", spacing=1)
        out += kit.face_switch(520, 44, 220, 40, False, "#4a4552")
        y = 120
    gear = [("SYNTH 1", kit.SYNTH_1, False), ("SYNTH 2", kit.SYNTH_2, False), ("DRUMS", kit.DRUMS, one_each)]
    fw = (w - 2 * 24) / 3
    for i, (name, c, full) in enumerate(gear):
        mx = i * (fw + 24)
        out += mini_face(mx, y + 10, fw, 260, name, c, full, switch=one_each)
    return out, w, y + 290, []


def choice_words(on_instrument: bool):
    w, h = 1000, 366 if on_instrument else 326
    out = kit.sk.group(kit.face(w, h, kit.SYNTH_2, r=22), transform="translate(0 0)")
    top_y = 16
    if on_instrument:
        out += kit.info_strip(16, 16, w - 32, 92, "CUTOFF", "520 Hz", faces.FILTER_LINE, SEC["filter"], kit.filter_pic(w - 16 - 150 - 12, 28, 150, 66, SEC["filter"], cut=0.42, res=0.32), "DRAG UP OR DOWN, OR THE WHEEL.")
        top_y = 120
    p, top = kit.plate(16, top_y, w - 32, h - top_y - 16, "KNOBS: FILTER, PAGE 1 OF 11", SEC["filter"])
    out += p
    names = [("CUTOFF", "520 Hz", 0.42), ("RESONANCE", "32%", 0.32), ("TYPE", "LOW PASS", 0.0), ("SLOPE", "12 dB", 0.0)]
    pitch = (w - 32) / 4
    for i, (n, v, f) in enumerate(names):
        part, _ = kit.sknob(16 + pitch * (i + 0.5), top + 20, pitch - 30, n, v, SEC["filter"], f, r=34, sh=60, name_size=20, value_size=22, lit=(i == 0))
        out += part
    kcx, kcy = 16 + pitch * 0.5, top + 20 + 60 + 10 + 34 * 1.25
    out += kit.pointer(kcx + 6, kcy + 4, 1.2)
    if not on_instrument:
        # A tag that follows the pointer.
        tx, ty, tw, th = kcx + 44, kcy - 30, 520, 150
        out += rect(tx + 4, ty + 8, tw, th, 14, fill="#000", opacity=0.55, filter_=kit.D.blur(8, keep=False))
        out += rect(tx, ty, tw, th, 14, fill="#f3eff8", stroke="#ffffff", sw=2)
        out += poly([(tx, ty + 30), (tx - 18, ty + 40), (tx, ty + 50)], fill="#f3eff8")
        out += text(tx + 18, ty + 38, "CUTOFF", 24, darken(SEC["filter"], 0.3), 900, "start", spacing=0.8)
        out += text(tx + 136, ty + 38, "520 Hz", 24, "#1a1720", 800, "start", spacing=0.3)
        out += text(tx + 18, ty + 70, "How bright the sound is.", 19, "#2a2630", 600, "start", spacing=0)
        out += text(tx + 18, ty + 96, "Lower: darker. Higher: more buzz.", 19, "#2a2630", 600, "start", spacing=0)
        out += text(tx + 18, ty + 130, "DRAG UP OR DOWN, OR THE WHEEL.", 14, "#2f7a2a", 800, "start", spacing=0.6)
        pic = kit.filter_pic(tx + tw - 150, ty + 50, 134, 86, darken(SEC["filter"], 0.1), cut=0.42, res=0.32)
        out += pic
    return out, w, h, []


def choice_knobs(macro: bool):
    w, h = 1000, 470
    out = rect(0, 0, w, h, 18, fill="#17151c", stroke="#2c2832", sw=2)
    # The simple face's BRIGHT, big, at the left.
    p, top = kit.plate(16, 16, 300, h - 32, "SIMPLE: BRIGHT", "#ffffff")
    out += p
    part, _ = kit.sknob(166, top + 40, 240, "BRIGHT", "520 Hz" if not macro else "40%", SEC["filter"], 0.42, r=62, sh=72, name_size=28, value_size=26, lit=True)
    out += part
    bx, by = 166, top + 40 + 72 + 10 + 62 * 1.25
    out += kit.pointer(bx + 10, by + 6, 1.3)
    # The full face's knobs at the right.
    p, top = kit.plate(380, 16, w - 396, h - 32, "FULL: THE SAME SOUND", "#c7c2d2")
    out += p
    if macro:
        knobs = [("CUTOFF", "520 Hz", 0.42, "filter"), ("RESONANCE", "22%", 0.22, "filter"), ("DRIVE", "12%", 0.12, "drive"), ("ATTACK", "3 ms", 0.05, "amp")]
    else:
        knobs = [("CUTOFF", "520 Hz", 0.42, "filter"), ("RESONANCE", "32%", 0.32, "filter"), ("DRIVE", "0%", 0.0, "drive"), ("ATTACK", "3 ms", 0.05, "amp")]
    moved = {"CUTOFF"} if not macro else {"CUTOFF", "RESONANCE", "DRIVE"}
    pitch = (w - 396) / 2
    ends = []
    for i, (n, v, f, sec) in enumerate(knobs):
        r, c = divmod(i, 2)
        cx = 380 + pitch * (c + 0.5)
        ty = top + 16 + r * 196
        part, _ = kit.sknob(cx, ty, pitch - 40, n, v, SEC[sec], f, r=36, sh=60, name_size=20, value_size=22, lit=n in moved)
        out += part
        if n in moved:
            ends.append((cx - pitch / 2 + 14, ty + 30))
    for ex, ey in ends:
        d = f"M{bx + 72},{by} C{bx + 170},{by} {ex - 90},{ey} {ex},{ey}"
        out += path(d, stroke="#ffffff", sw=3, opacity=0.85, extra='stroke-dasharray="8 6"')
        out += circle(ex, ey, 6, fill="#ffffff")
    return out, w, h, []
