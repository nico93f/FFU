"""The other six faceplates: Wobble Stick, Tank, Squelch 16, Mouth Choir,
Grab-Loop and Crank. Same conventions as faceplates.py."""

from __future__ import annotations

import math
import random

from faceplates import arm, bars, transport
from svgkit import (
    D,
    DIM,
    INK,
    TEAL,
    TRACK,
    body,
    button,
    circle,
    darken,
    ellipse,
    f,
    fader,
    glass,
    hand,
    keyhint,
    knob,
    label,
    lamp,
    lever,
    light,
    lighten,
    line,
    logo,
    mix,
    pad,
    path,
    polar,
    polyline_d,
    rect,
    screen,
    slot,
    text,
    wave_points,
    wipe,
)

LIME = "#b6ff3b"


def morph(phase: float, t: float) -> float:
    """A family of single-cycle waves for drawing: a sine that bends into a
    bright, buzzy shape with a ripple of formant on top as t goes 0 to 1."""
    p = 2 * math.pi * phase
    v = math.sin(p + t * 2.6 * math.sin(p))
    v += 0.28 * t * t * math.sin(7 * p) * math.sin(p * 0.5)
    return max(-1.0, min(1.0, v * 0.92))


def vowelish(phase: float, t: float) -> float:
    p = 2 * math.pi * phase
    a = 0.5 + 0.5 * math.cos(math.pi * t)
    return 0.8 * (math.sin(p) * a + (1 - a) * (0.6 * math.sin(3 * p) + 0.4 * math.sin(5 * p + 0.6))) * (0.6 + 0.4 * math.sin(p * 0.5))


# 5. Wobble Stick ------------------------------------------------------------


def wobble_stick():
    W, H = 940, 660
    c = TRACK["bass"]
    out = body(0, 0, W, H, 34, top="#28242f", bottom="#1b1921", lip="#6d8a3a")
    out += lamp(W / 2, 300, 520, 340)
    out += logo(40, 62, "WOBBLE STICK", "THE EASY WAVETABLE", LIME, 30)
    out += label(640, 22, "TABLE", 11) + keyhint(700, 22, "[ ]", 11)
    for i, name in enumerate(["GLASS", "VOWEL", "GRIT", "HOLLOW"]):
        out += button(470 + i * 84, 32, 76, 38, name, "#9be564", lit=i == 0, size=11)
    out += slot(830, 62, c, "GROWL\nNO. 3", w=86)
    # The porthole.
    px, py, pr = 196, 318, 132
    out += circle(px, py, pr + 18, fill=D.radial([(0, "#d9d9e2", 1), (0.8, "#8a8a98", 1), (1, "#3a3a44", 1)], cx=0.4, cy=0.3, r=0.7))
    out += circle(px, py, pr, fill=D.radial([(0, "#14261a", 1), (1, "#070d09", 1)]))
    for k in range(-3, 4):
        out += line(px - pr + 20, py + k * 36, px + pr - 20, py + k * 36, LIME, 1, opacity=0.08)
        out += line(px + k * 36, py - pr + 20, px + k * 36, py + pr - 20, LIME, 1, opacity=0.08)
    for k, t in enumerate([0.2, 0.32, 0.44, 0.68, 0.8]):
        pts = wave_points(lambda ph, t=t: morph(ph, t), px - 100, py, 200, 140, 80)
        out += path(polyline_d(pts), stroke=LIME, sw=2, opacity=0.18 + 0.05 * k)
    pts = wave_points(lambda ph: morph(ph, 0.56), px - 100, py, 200, 140, 120)
    out += path(polyline_d(pts), stroke=LIME, sw=5, filter_=D.blur(3))
    out += text(px, py + pr - 34, "GLASS   41/64", 14, LIME, 800, spacing=1)
    out += circle(px - 40, py - 70, 60, fill="#ffffff", opacity=0.05)
    # The stick.
    sx, sy = 580, 312
    out += rect(sx - 130, sy - 130, 260, 260, 36, fill=D.linear([(0, "#4a4652", 1), (1, "#2a2730", 1)]), stroke="#15131a", sw=3)
    for r, op in ((100, 0.9), (84, 0.9), (68, 0.9), (52, 0.9)):
        out += circle(sx, sy, r, fill="#17151b", stroke="#3c3843", sw=3, opacity=op)
    for name, (tx, ty), anchor in (("SMOOTH", (sx - 140, sy + 5), "end"), ("GNARLY", (sx + 140, sy + 5), "start"), ("BRIGHT", (sx, sy - 142), "middle"), ("DARK", (sx, sy + 156), "middle")):
        out += text(tx, ty, name, 14, LIME if name in ("GNARLY", "BRIGHT") else DIM, 900, anchor, spacing=1.5)
    for a in (0, 90, 180, 270):
        x1, y1 = polar(sx, sy, 112, a)
        x2, y2 = polar(sx, sy, 122, a - 6)
        x3, y3 = polar(sx, sy, 122, a + 6)
        out += path(f"M{f(x1)},{f(y1)} L{f(x2)},{f(y2)} L{f(x3)},{f(y3)} Z", fill=DIM)
    bx, by = sx + 34, sy - 30
    out += line(sx, sy, bx, by, "#0c0b0f", 22) + line(sx, sy, bx, by, "#6d6a74", 14)
    out += circle(bx, by, 74, fill=LIME, opacity=0.35, filter_=D.blur(16, keep=False))
    out += circle(bx + 4, by + 8, 52, fill="#000", opacity=0.5, filter_=D.blur(5, keep=False))
    out += circle(bx, by, 52, fill=D.radial([(0, "#f4ffd8", 1), (0.5, LIME, 1), (1, "#4f8a12", 1)], cx=0.36, cy=0.3, r=0.75))
    out += ellipse(bx - 16, by - 20, 18, 10, fill="#ffffff", opacity=0.7)
    # WOMP.
    wx, wy = 866, 300
    out += circle(wx, wy, 76, fill="#ff4fd8", opacity=0.35, filter_=D.blur(16, keep=False))
    out += circle(wx + 2, wy + 6, 56, fill="#000", opacity=0.5, filter_=D.blur(4, keep=False))
    out += circle(wx, wy, 56, fill=D.radial([(0, "#ffc6f2", 1), (1, "#d22aa8", 1)], cx=0.4, cy=0.3))
    out += text(wx, wy + 8, "WOMP", 22, "#4a0838", 900, spacing=1.5)
    out += text(wx, wy + 84, "HOLD", 12, INK, 900, spacing=2) + keyhint(wx, wy - 66, "Q", 12)
    # Rate, notes, transport.
    ry = 512
    out += label(60, ry - 12, "RATE", 11, anchor="start") + keyhint(110, ry - 12, "Z X C V B", 11, "start")
    for i, name in enumerate(["OFF", "1/4", "1/8", "1/16", "1/8T"]):
        out += button(56 + i * 70, ry, 62, 40, name, "#ff4fd8", lit=i == 2, size=13)
    out += transport(56, 590)
    out += wipe(270, 586, "WIPE\nBASS", w=80, h=44)
    out += label(668, 494, "NOTES OF THE CHORD", 11)
    for i in range(8):
        x = 506 + (i % 4) * 84
        y = 506 + (i // 4) * 70
        lv = [1, 0.5, 0.5, 0.5, 0.9, 0.5, 0.25, 0.25][i]
        out += pad(x, y, 74, 58, c if i < 6 else "#ffb347", lv, r=9)
        out += text(x + 37, y + 37, str(i + 1), 18, "#ffffff", 900, opacity=0.9)
        out += keyhint(x + 64, y + 14, "ASDFGHJK"[i], 10)
    callouts = [(1, sx - 128, sy - 150), (2, px - 132, py - 132), (3, wx - 60, wy - 70), (4, 36, ry + 20), (5, 488, 506), (6, 456, 30), (7, 36, 610)]
    hands = hand(bx + 10, by + 18, [(bx - 40, by - 30), (bx + 6, by - 52), (bx + 44, by - 34)], palm=46, rest=0, grip=True, bend=0.35, arm_angle=-40)
    hands += hand(420, H + 60, [(543, 535)], palm=40, rest=3)
    return out, W, H, callouts, hands, W / 0.8


# 6. Tank ---------------------------------------------------------------------

A_COL, B_COL = "#63e6ff", "#ffa1e6"
JACKS = [("ENV 2", "#ffd23f"), ("ENV 3", "#ff8c33"), ("LFO 1", "#ff5fa2"), ("LFO 2", "#5fd0ff"), ("VELO", "#7be08f"), ("STRIP", "#f0f0f0")]


def panel(x, y, w, h, title, color) -> str:
    return (
        rect(x, y, w, h, 16, fill="#1d1b22", stroke="#34303b", sw=1.5)
        + rect(x + 14, y + 12, 5, 16, 2.5, fill=color)
        + text(x + 26, y + 26, title, 13, color, 900, "start", spacing=1.6)
    )


def terrain(x, y, w, h, pos=0.58, frames=32, fn=morph) -> str:
    """The tank: a wavetable drawn as a landscape of its frames, one behind
    the other, the frame playing lit."""
    out = rect(x, y, w, h, 14, fill=D.linear([(0, "#0a1a2a", 1), (1, "#050a12", 1)]))
    rnd = random.Random(7)
    for _ in range(26):
        bx, by, br = rnd.uniform(x + 20, x + w - 20), rnd.uniform(y + 20, y + h - 20), rnd.uniform(1.5, 5)
        out += circle(bx, by, br, fill="none", stroke="#9fe6ff", sw=1, opacity=0.18)
    w0, amp = 340, 54
    dx, dy = 7.2, -5.6
    x0, base0 = x + 40, y + h - 62
    current = round(pos * (frames - 1))
    for i in reversed(range(frames)):
        t = i / (frames - 1)
        ox, oy = x0 + i * dx, base0 + i * dy
        pts = wave_points(lambda ph, t=t: fn(ph, t), ox, oy, w0, amp * 2, 72)
        poly_d = polyline_d(pts) + f" L{f(ox + w0)},{f(oy + amp + 6)} L{f(ox)},{f(oy + amp + 6)} Z"
        out += path(poly_d, fill="#061019", opacity=0.92)
        col = mix("#2a4fd8", "#c77dff", t)
        if i == current:
            for u in (-2, -1, 1, 2):
                upts = [(px + u * 1.8, py + u * 1.2) for px, py in pts]
                out += path(polyline_d(upts), stroke=A_COL, sw=1.2, opacity=0.5)
            out += path(polyline_d(pts), stroke="#e9fbff", sw=3.5, filter_=D.blur(4))
            out += path(polyline_d(pts), stroke=A_COL, sw=1.5)
        else:
            out += path(polyline_d(pts), stroke=col, sw=1.4, opacity=0.35 + 0.45 * (1 - abs(i - current) / frames))
    # Where in the table, along the side.
    out += line(x + w - 26, y + 30, x + w - 26, y + h - 30, "#2a3a4a", 6)
    py = y + h - 30 - (h - 60) * pos
    out += circle(x + w - 26, py, 8, fill=A_COL, filter_=D.blur(3))
    out += text(x + 18, y + 28, "OSC A   GLASS HARP   37/64", 15, A_COL, 800, "start", spacing=1)
    out += text(x + 18, y + 50, "WARP  BEND 22%    UNISON 5", 13, "#9fdcef", 700, "start", spacing=0.8)
    out += text(x + w - 44, y + 28, "B: VOWEL  12/64", 13, B_COL, 800, "end", spacing=0.8)
    out += rect(x - 1, y - 1, w + 2, h + 2, 14, fill="none", stroke="#7fd8ff", sw=2, opacity=0.35)
    out += glass(x, y, w, h, 14)
    return out


def osc_panel(x, y, name, color, table, pos, mod=None) -> str:
    out = panel(x, y, 356, 330, name, color)
    out += screen(x + 18, y + 48, 222, 40, 6)
    out += text(x + 30, y + 74, table, 15, color, 800, "start", spacing=1)
    out += button(x + 256, y + 48, 40, 40, "<", "#8b86a0", size=16) + button(x + 302, y + 48, 40, 40, ">", "#8b86a0", size=16)
    out += knob(x + 92, y + 190, 54, "POSITION", pos, color, label_size=13, mod=mod)
    out += button(x + 40, y + 276, 104, 34, "BEND", color, lit=True, size=12, sub=None)
    out += text(x + 92, y + 270, "WARP MODE", 10, DIM, 800, spacing=1)
    for i, (nm, v) in enumerate([("WARP", 0.22), ("UNISON", 0.66), ("DETUNE", 0.3), ("SPREAD", 0.7), ("OCTAVE", 0.5), ("LEVEL", 0.8)]):
        kx = x + 214 + (i % 2) * 86
        ky = y + 150 + (i // 2) * 74
        out += knob(kx, ky, 20, nm, v, color, label_size=10)
    return out


def noodle(x0, y0, x1, y1, color, sag=120) -> str:
    """A patch cable: the player's own stretchy noodle, left behind by a finger."""
    mx = (x0 + x1) / 2
    d = f"M{f(x0)},{f(y0)} C{f(x0 + (mx - x0) * 0.3)},{f(y0 + sag)} {f(x1 - (x1 - mx) * 0.3)},{f(y1 + sag)} {f(x1)},{f(y1)}"
    return (
        path(d, stroke="#000", sw=15, opacity=0.4, filter_=D.blur(4, keep=False))
        + path(d, stroke=darken(color, 0.4), sw=13)
        + path(d, stroke=color, sw=9)
        + path(d, stroke="#ffffff", sw=2.5, opacity=0.4)
        + circle(x0, y0, 13, fill=darken(color, 0.2), stroke="#111", sw=2)
        + circle(x1, y1, 9, fill=color, stroke="#111", sw=2)
    )


def tank():
    W, H = 1440, 944
    out = body(0, 0, W, H, 30, top="#28252f", bottom="#18161d", lip="#8a7fa8")
    out += lamp(W / 2, 380, 760, 470, alpha=0.12)
    # Top band.
    out += osc_panel(24, 24, "OSC A", A_COL, "GLASS HARP", 0.58, mod=("#ff5fa2", 0.5))
    out += osc_panel(W - 380, 24, "OSC B", B_COL, "VOWEL", 0.19, mod=("#7be08f", 0.35))
    # The tank stands up at the back: in the room it is drawn upright.
    upright = rect(394, 16, 652, 346, 20, fill="#0b0a0e", stroke="#55506a", sw=2) + terrain(400, 22, 640, 334)
    # Middle band: filter, envelopes, LFOs, sub, noise and FX.
    my = 404
    out += panel(24, my, 356, 228, "FILTER", "#ffd166")
    out += knob(108, my + 120, 48, "CUTOFF", 0.46, "#ffd166", label_size=12, mod=("#ffd23f", 0.45))
    for i, (nm, v) in enumerate([("RESO", 0.35), ("DRIVE", 0.25), ("ENV", 0.6), ("KEY", 0.4)]):
        out += knob(222 + (i % 2) * 86, my + 82 + (i // 2) * 70, 20, nm, v, "#ffd166", label_size=10)
    for i, nm in enumerate(["LOW", "BAND", "HIGH"]):
        out += button(44 + i * 70, my + 186, 62, 30, nm, "#ffd166", lit=i == 0, size=11)
    out += panel(398, my, 372, 228, "ENVELOPES", "#ffd23f")
    for i, (nm, col) in enumerate([("ENV 1", "#f2f2f2"), ("ENV 2", "#ffd23f"), ("ENV 3", "#ff8c33")]):
        out += button(530 + i * 78, my + 10, 70, 30, nm, col, lit=i == 1, size=11)
    out += screen(416, my + 56, 190, 150, 8)
    for k, (col, a, d_, s_, r_) in enumerate([("#f2f2f2", 0.05, 0.3, 0.7, 0.3), ("#ffd23f", 0.02, 0.45, 0.25, 0.4), ("#ff8c33", 0.35, 0.25, 0.5, 0.2)]):
        x0, y0, ww, hh = 426, my + 196, 170, 120
        pts = [(x0, y0), (x0 + ww * a, y0 - hh), (x0 + ww * (a + d_), y0 - hh * s_), (x0 + ww * (1 - r_), y0 - hh * s_), (x0 + ww, y0)]
        out += path(polyline_d(pts), stroke=col, sw=3 if k == 1 else 1.6, opacity=1 if k == 1 else 0.6, filter_=D.blur(1.5) if k == 1 else None)
    for i, (nm, v) in enumerate([("A", 0.1), ("D", 0.5), ("S", 0.3), ("R", 0.45)]):
        out += fader(636 + i * 36, my + 62, 124, v, "#ffd23f", w=12, cap_w=26, cap_h=16)
        out += text(636 + i * 36, my + 208, nm, 12, INK, 900)
    out += panel(788, my, 256, 228, "LFOs", "#ff5fa2")
    out += button(900, my + 10, 60, 30, "LFO 1", "#ff5fa2", lit=True, size=11) + button(966, my + 10, 60, 30, "LFO 2", "#5fd0ff", size=11)
    out += screen(806, my + 56, 130, 90, 8)
    lpts = [(816 + i * 110 / 63, my + 101 - 30 * (2 * abs(2 * (i / 63 * 2 % 1) - 1) - 1)) for i in range(64)]
    out += path(polyline_d(lpts), stroke="#ff5fa2", sw=2.5, filter_=D.blur(1.5))
    out += button(806, my + 158, 60, 30, "<", "#8b86a0", size=14) + button(876, my + 158, 60, 30, ">", "#8b86a0", size=14)
    out += text(871, my + 214, "SHAPE", 10, DIM, 800, spacing=1)
    out += knob(992, my + 104, 26, "RATE", 0.5, "#ff5fa2", label_size=10)
    out += button(958, my + 160, 70, 30, "SYNC", "#ff5fa2", lit=True, size=11)
    out += panel(W - 380, my, 356, 228, "SUB  NOISE  FX", "#9be564")
    for i, (nm, v) in enumerate([("SUB", 0.4), ("NOISE", 0.1), ("DRIVE", 0.3), ("CHORUS", 0.25), ("ECHO", 0.35), ("REVERB", 0.45)]):
        out += knob(W - 380 + 64 + (i % 3) * 112, my + 92 + (i // 3) * 84, 24, nm, v, "#9be564", label_size=10)
    # Bottom band: jacks, pads and strip, steps and the rest.
    by = 656
    out += panel(24, by, 356, 266, "NOODLE JACKS", "#ff5fa2")
    jacks = {}
    for i, (nm, col) in enumerate(JACKS):
        jx = 84 + (i % 3) * 118
        jy = by + 100 + (i // 3) * 100
        jacks[nm] = (jx, jy)
        out += circle(jx, jy, 30, fill="#111015", stroke=col, sw=5, filter_=D.blur(1.5))
        out += circle(jx, jy, 12, fill="#000", stroke="#55505e", sw=2)
        out += text(jx, jy + 50, nm, 12, col, 900, spacing=1)
    out += panel(398, by, 616, 266, "PADS", TRACK["lead"])
    for r in range(4):
        for k in range(8):
            px = 416 + k * 66
            py = by + 44 + (3 - r) * 54
            note = r * 3 + k  # a row up is three notes of the scale up
            home = note % 7 == 0
            out += pad(px, py, 58, 46, TRACK["lead"], 0.9 if home else 0.32, r=7, flash=(r == 1 and k == 2))
            if home:
                out += text(px + 29, py + 29, "HOME", 9, "#ffffff", 900, spacing=0.8)
    out += rect(956, by + 44, 40, 208, 20, fill="#0c0b0f", stroke="#3a3542", sw=1.5)
    out += rect(962, by + 120, 28, 60, 14, fill="#ffffff", opacity=0.6, filter_=D.blur(5))
    out += text(976, by + 32, "STRIP", 10, DIM, 900, spacing=1)
    out += panel(1032, by, 384, 266, "STEPS", TEAL)
    for k in range(16):
        sx = 1048 + (k % 8) * 44
        sy = by + 44 + (k // 8) * 48
        out += pad(sx, sy, 38, 38, TRACK["lead"], 0.8 if k in (0, 3, 6, 8, 11, 14) else 0.15, r=6, flash=k == 3)
    out += bars(1048, by + 162, on=0)
    out += transport(1048, by + 216)
    out += wipe(1196, by + 212, "WIPE", w=70, h=40)
    out += slot(1296, by + 212, TRACK["lead"], "NIGHT\nGLASS", w=86)
    # The noodles: an LFO on OSC A's position, ENV 2 on the cutoff, velocity on OSC B's position.
    out += noodle(*jacks["LFO 1"], 24 + 92, 24 + 190 + 60, "#ff5fa2", sag=-80)
    out += noodle(*jacks["ENV 2"], 108, my + 120 + 52, "#ffd23f", sag=-40)
    out += noodle(*jacks["VELO"], W - 380 + 92, 24 + 190 + 60, "#7be08f", sag=210)
    out += text(1040, 392, "TANK", 26, "#c9b8ff", 900, "end", spacing=6)
    out += text(1040 - 116, 391, "WAVE ENGINE 64", 11, "#8e83b8", 800, "end", spacing=2.5)

    callouts = [
        (1, 400, 14),
        (2, 16, 16),
        (3, W - 380 + 26, my + 92),
        (4, 16, my - 6),
        (5, 390, my - 6),
        (6, 780, my - 6),
        (7, 16, by - 6),
        (8, 390, by - 6),
        (9, 1024, by - 6),
        (10, W - 40, my + 20),
        (11, 1036, by + 236),
    ]
    hands = hand(640, H + 50, [(416 + 2 * 66 + 29, by + 44 + 2 * 54 + 23)], palm=42, rest=3)
    hands += hand(330, H + 60, [(*jacks["LFO 2"],)], palm=40, rest=2, bend=-0.1)
    return out, W, H, callouts, hands, W / 1.6, (upright, 362)


# 7. Squelch 16 ----------------------------------------------------------------

DARK_INK = "#2b1408"
ACID_LINE = [0, None, 0, 4, None, 0, 6, 7, 0, None, 3, 0, 4, 5, None, 2]
SLIDES = {2, 6, 13}
ACCENTS = {0, 4, 8, 12}
UPS = {7}


def squelch_16():
    W, H = 1260, 680
    c = TRACK["bass"]
    out = body(0, 0, W, H, 40, top="#f08646", bottom="#c95b26", rim="#a84a1c", lip="#7a3410")
    out += rect(10, 10, W - 20, 40, 20, fill="#ffffff", opacity=0.08)
    out += lamp(W / 2, 300, 700, 360, alpha=0.18)
    # The five, TUNE and WAVE, the slot, the screen.
    for i, (nm, v) in enumerate([("CUTOFF", 0.38), ("RESO", 0.72), ("ENV", 0.6), ("DECAY", 0.35), ("ACCENT", 0.55)]):
        kx = 100 + i * 130
        out += knob(kx, 110, 44, "", v, c, cap="dark")
        out += text(kx, 46, nm, 15, DARK_INK, 900, spacing=1.5)
    out += knob(760, 96, 24, "", 0.5, c, cap="dark") + text(760, 54, "TUNE", 12, DARK_INK, 900, spacing=1)
    out += text(760, 146, "WAVE", 11, DARK_INK, 900, spacing=1)
    out += button(712, 154, 46, 28, "SAW", "#3b2a22", lit=True, size=10, text_color="#ffe0c8") + button(764, 154, 56, 28, "SQUARE", "#3b2a22", size=10)
    out += slot(856, 74, c, "ACID\nRAIN", w=86)
    sx, sy, sw, sh = 980, 26, 250, 150
    out += screen(sx, sy, sw, sh, 10)
    out += text(sx + 12, sy + 22, "A MINOR  124", 13, TEAL, 800, "start", spacing=0.8) + text(sx + sw - 12, sy + 22, "BAR 1/1", 13, TEAL, 800, "end")
    pts = []
    for k, n in enumerate(ACID_LINE):
        if n is None:
            continue
        x = sx + 14 + k * (sw - 28) / 16
        y = sy + sh - 18 - (n + (7 if k in UPS else 0)) * 7
        pts.append((k, x, y))
    for (k, x, y), (k2, x2, y2) in zip(pts, pts[1:]):
        if k in SLIDES:
            out += line(x + 10, y, x2, y2, "#5fe3c8", 2.5)
        out += line(x, y, x + 10, y, TRACK["bass"], 4)
    out += line(pts[-1][1], pts[-1][2], pts[-1][1] + 10, pts[-1][2], TRACK["bass"], 4)
    out += circle(sx + 14 + 2 * (sw - 28) / 16 + 5, pts[1][2], 6, fill="#ffffff", filter_=D.blur(2))
    out += glass(sx, sy, sw, sh, 10)
    # The sliders: the line, drawn.
    x0, pitch, top, length = 128, 68, 214, 210
    out += rect(x0 - 36, top - 16, 16 * pitch + 30, length + 32, 16, fill="#000", opacity=0.18)
    for lvl in range(8):
        yy = top + length - lvl * length / 7
        name = "HOME" if lvl in (0, 7) else str(lvl + 1)
        out += text(x0 - 46, yy + 4, name, 10, DARK_INK, 900, "end", spacing=0.6)
    for k, n in enumerate(ACID_LINE):
        x = x0 + k * pitch
        playing = k == 2
        out += rect(x - 9, top, 18, length, 9, fill="#2a1208", stroke="#5a2a12", sw=1.5)
        for lvl in range(8):
            out += line(x - 14, top + length - lvl * length / 7, x - 10, top + length - lvl * length / 7, DARK_INK, 2, opacity=0.6)
        if n is None:
            cy_ = top + length + 2
            out += rect(x - 20, cy_ - 10, 40, 20, 6, fill="#5a463c", stroke="#2a1208", sw=1.5)
            out += text(x, cy_ + 4, "REST", 8, "#d8c8b8", 900, spacing=0.5)
            continue
        cy_ = top + length - n * length / 7
        col = lighten(c, 0.35) if playing else c
        out += rect(x - 5, cy_, 10, top + length - cy_, 5, fill=col, opacity=0.95, filter_=D.blur(3))
        if playing:
            out += rect(x - 12, cy_ - 6, 24, top + length - cy_ + 12, 10, fill=c, opacity=0.4, filter_=D.blur(8, keep=False))
        out += rect(x - 22, cy_ - 12, 44, 24, 7, fill=D.linear([(0, "#f7efe4", 1), (1, "#bfae98", 1)]), filter_=D.shadow(3, 2, 0.6))
        out += rect(x - 16, cy_ - 1.5, 32, 3, 1.5, fill=col)
        out += light(x, top - 22, "#ffffff", on=playing, r=5)
    # S A U.
    rows = [("SLIDE", SLIDES, "#5fe3c8"), ("ACCENT", ACCENTS, "#ffd166"), ("UP", UPS, "#d966ff")]
    for r, (nm, on, col) in enumerate(rows):
        yy = 458 + r * 30
        out += text(x0 - 34, yy + 16, nm, 10, DARK_INK, 900, "end", spacing=0.8)
        for k in range(16):
            out += button(x0 + k * pitch - 15, yy, 30, 22, nm[0], col, lit=k in on, size=10, r=6)
    for k in range(16):
        out += text(x0 + k * pitch, 568, str(k + 1), 12, DARK_INK, 900)
    # Bottom row.
    by = 604
    out += transport(40, by)
    out += keyhint(270, by - 7, "D", 11) + button(214, by - 4, 112, 48, "DICE", "#ffd166", lit=True, size=16)
    out += button(334, by, 70, 40, "LOCK", "#8b86a0", size=12)
    out += label(470, by - 8, "SHIFT", 11, fill=DARK_INK) + button(424, by, 44, 40, "<", "#8b86a0", size=16) + button(474, by, 44, 40, ">", "#8b86a0", size=16)
    out += bars(560, by, on=0)
    out += wipe(860, by - 4, "WIPE\nBASS", w=80, h=44)
    out += text(W - 40, H - 34, "SQUELCH 16", 34, DARK_INK, 900, "end", spacing=3)
    out += text(W - 42, H - 16, "RUBBER BASS LINE", 11, "#5a2a12", 900, "end", spacing=3)

    callouts = [(1, 30, top + 100), (2, x0 - 110, 450), (3, 24, 34), (4, 704, 34), (5, 200, by + 54), (6, 420, by + 54), (7, sx - 4, sy - 4), (8, 24, by + 20)]
    hands = hand(x0 + 6 * pitch + 30, H + 54, [(x0 + 6 * pitch, top + length - 6 * length / 7)], palm=42, rest=3)
    hands += hand(140, H + 70, [(100, 120)], palm=40, rest=2, bend=-0.05)
    return out, W, H, callouts, hands, W / 1.2


# 8. Mouth Choir -------------------------------------------------------------

HEADS = [
    ("#a6e05a", "blob", 2, "D"),
    ("#ff6fb5", "pill", 1, "F"),
    ("#5fd6e6", "box", 3, "A"),
    ("#ffa24a", "wide", 2, "C"),
    ("#b483ff", "pear", 1, "E"),
]


def head(cx, base, color, shape, eyes, note, open_=1.0) -> str:
    out = ""
    if shape == "blob":
        w, h = 150, 170
        d = f"M{cx - 70},{base} C{cx - 90},{base - 120} {cx - 40},{base - h} {cx},{base - h} C{cx + 40},{base - h} {cx + 90},{base - 120} {cx + 70},{base} Z"
    elif shape == "pill":
        w, h = 120, 200
        d = f"M{cx - 56},{base} L{cx - 56},{base - h + 56} A56,56 0 0 1 {cx + 56},{base - h + 56} L{cx + 56},{base} Z"
    elif shape == "box":
        w, h = 160, 150
        d = f"M{cx - 76},{base} L{cx - 80},{base - h + 30} Q{cx - 80},{base - h} {cx - 50},{base - h} L{cx + 50},{base - h} Q{cx + 80},{base - h} {cx + 80},{base - h + 30} L{cx + 76},{base} Z"
    elif shape == "wide":
        w, h = 190, 130
        d = f"M{cx - 92},{base} C{cx - 100},{base - 90} {cx - 60},{base - h} {cx},{base - h} C{cx + 60},{base - h} {cx + 100},{base - 90} {cx + 92},{base} Z"
    else:
        w, h = 140, 190
        d = f"M{cx - 66},{base} C{cx - 80},{base - 70} {cx - 30},{base - 100} {cx - 30},{base - 140} C{cx - 30},{base - h} {cx + 30},{base - h} {cx + 30},{base - 140} C{cx + 30},{base - 100} {cx + 80},{base - 70} {cx + 66},{base} Z"
    out += path(d, fill="#000", opacity=0.4, filter_=D.blur(8, keep=False))
    out += path(d, fill=D.radial([(0, lighten(color, 0.4), 1), (0.6, color, 1), (1, darken(color, 0.35), 1)], cx=0.35, cy=0.3, r=0.8), stroke=darken(color, 0.5), sw=2.5)
    # Eyes, some on stalks.
    ey = base - h * 0.68
    spots = {1: [0], 2: [-1, 1], 3: [-1, 0, 1]}[eyes]
    for k in spots:
        ex = cx + k * w * 0.22
        if eyes == 3 and k == 0:
            out += line(ex, base - h + 4, ex, base - h - 34, darken(color, 0.3), 7)
            out += circle(ex, base - h - 42, 15, fill="#ffffff", stroke="#222", sw=2) + circle(ex + 3, base - h - 40, 6.5, fill="#1a1720")
            continue
        out += ellipse(ex, ey, 16, 14, fill="#ffffff", stroke="#222", sw=2)
        out += path(f"M{ex - 16},{ey - 2} Q{ex},{ey - 16} {ex + 16},{ey - 2}", fill=darken(color, 0.2))
        out += circle(ex + 2, ey + 3, 6, fill="#1a1720")
    # The mouth, singing AH.
    my = base - h * 0.3
    mw, mh = w * 0.2, h * 0.17 * open_
    out += ellipse(cx, my, mw + 10, mh + 10, fill=TEAL, opacity=0.4, filter_=D.blur(8, keep=False))
    out += ellipse(cx, my, mw, mh, fill="#3a0f1e", stroke=darken(color, 0.55), sw=3)
    out += ellipse(cx, my + mh * 0.5, mw * 0.6, mh * 0.35, fill="#ff7b9c")
    out += rect(cx - 16, base + 6, 32, 22, 5, fill="#1a1720", stroke="#4a4452", sw=1.5) + text(cx, base + 22, note, 13, TEAL, 900)
    return out


def mouth_choir():
    W, H = 1260, 820
    c = TRACK["keys"]
    # The box the heads stand on, then the panel.
    out = rect(30, 300, W - 60, 60, 20, fill=D.linear([(0, "#4a3f56", 1), (1, "#2a2431", 1)]))
    # The heads stand up behind the panel: in the room they are drawn upright.
    upright = ellipse(W / 2, 220, 620, 160, fill=D.radial([(0, TEAL, 0.25), (1, TEAL, 0)]))
    for i, (col, shape, eyes, note) in enumerate(HEADS):
        upright += head(170 + i * 230, 318, col, shape, eyes, note, open_=[0.9, 1.0, 0.8, 1.1, 0.7][i])
    out += body(0, 360, W, H - 360, 32, top="#2d2836", bottom="#1d1a23", lip="#6b5a7c")
    out += lamp(W / 2, 520, 640, 220, alpha=0.12)
    # VOWEL.
    vx, vy, vl = 140, 440, 600
    out += label(vx - 10, vy - 46, "VOWEL", 12, anchor="start") + keyhint(vx + 70, vy - 46, "LEFT RIGHT", 11, "start")
    shapes = [(0.35, 0.35), (0.45, 0.6), (0.6, 1.0), (0.85, 0.6), (1.0, 0.3)]
    for i, nm in enumerate(["OO", "OH", "AH", "EH", "EE"]):
        x = vx + vl * i / 4
        sw_, sh_ = shapes[i]
        on = i == 2
        out += ellipse(x, vy - 22 + 52, 0, 0)
        out += ellipse(x + 40 if False else x, vy + 46, 14 * sw_, 11 * sh_, fill="#3a0f1e", stroke=TEAL if on else DIM, sw=2)
    out += lever(vx, vy, vl, ["OO", "OH", "AH", "EH", "EE"], 2, TEAL, vertical=False, size=13)
    # SING pads.
    out += label(vx - 10, 516, "SING", 12, anchor="start") + keyhint(vx + 44, 516, "1 2 3 4", 11, "start")
    for i, nm in enumerate(["HOLD", "STAB", "CHOP", "OOH-AAH"]):
        x = vx + i * 150
        out += pad(x, 530, 138, 74, "#ff8ad8", 1.0 if i == 0 else 0.3, r=12)
        out += text(x + 69, 574, nm, 16, "#ffffff", 900, spacing=1.2)
    # MELODY pads.
    out += label(vx - 10, 642, "MELODY", 12, anchor="start") + keyhint(vx + 70, 642, "A S D F G H J K", 11, "start")
    for i in range(8):
        x = vx + i * 75
        home = i in (0, 7)
        out += pad(x, 656, 66, 52, c, 0.85 if home else 0.3, r=9)
        out += text(x + 33, 688, "HOME" if home else str(i + 1), 11 if home else 16, "#ffffff", 900)
    # Knobs.
    kx0 = 860
    for i, (nm, v, col) in enumerate([("MOUTHS", 0.8, TEAL), ("SIZE", 0.5, "#ffd166"), ("BREATH", 0.3, "#9fd0ff"), ("WOBBLE", 0.25, "#ff8ad8"), ("ROOM", 0.55, "#c58bff")]):
        kx = kx0 + (i % 3) * 124 if i < 3 else kx0 + 62 + (i - 3) * 124
        ky = 442 if i < 3 else 586
        out += knob(kx, ky, 34, nm, v, col, label_size=12)
    out += text(kx0, 442 + 66, "1 TO 5", 10, DIM, 800, spacing=1) + text(kx0 + 124, 442 + 66, "TINY  GIANT", 10, DIM, 800, spacing=1)
    by = 700
    out += transport(860, by)
    out += slot(1010, by + 4, c, "MIDNIGHT\nPADS", w=86, write=True)
    out += wipe(1140, by, "WIPE\nKEYS", w=78, h=44)
    out += text(W - 40, H - 22, "MOUTH CHOIR", 30, "#ff9fd8", 900, "end", spacing=3)

    callouts = [(1, 40, 250), (2, vx - 40, vy - 4), (3, vx - 40, 566), (4, kx0 - 62, 400), (5, kx0 + 70, 400), (6, kx0 + 300, 400), (7, vx - 40, 682), (8, 832, by + 20)]
    hands = hand(vx + 300 + 70, H + 60, [(vx + vl / 2, vy)], palm=42, rest=3)
    hands += hand(vx + 40, H + 70, [(vx + 69, 567)], palm=40, rest=3, bend=-0.08)
    return out, W, H, callouts, hands, W / 1.35, (upright, 340)


# 9. Grab-Loop -----------------------------------------------------------------

AMBER = "#ffb347"


def reel(cx, cy, r, spin=0.0) -> str:
    out = circle(cx + 4, cy + 8, r, fill="#000", opacity=0.5, filter_=D.blur(8, keep=False))
    out += circle(cx, cy, r, fill=D.radial([(0, "#d8d8e0", 1), (1, "#7a7a86", 1)], cx=0.4, cy=0.35), stroke="#2a2a30", sw=3)
    out += circle(cx, cy, r * 0.86, fill=D.radial([(0, "#6a4a32", 1), (0.6, "#4a3020", 1), (1, "#2a1a10", 1)]))
    for k in range(10):
        out += circle(cx, cy, r * (0.42 + k * 0.042), fill="none", stroke="#000", sw=0.8, opacity=0.25)
    out += circle(cx, cy, r * 0.4, fill="#c9c9d2", stroke="#3a3a42", sw=2)
    for k in range(3):
        a = spin + k * 120
        hx, hy = polar(cx, cy, r * 0.24, a)
        out += circle(hx, hy, r * 0.09, fill="#2a2a30")
    out += circle(cx, cy, r * 0.07, fill="#55555f")
    return out


def grab_loop():
    W, H = 1260, 820
    out = body(0, 0, W, H, 30, top="#3a3a42", bottom="#24242a", rim="#5a5a64", lip="#b9b9c4")
    for k in range(40):
        out += line(10, 12 + k * 20, W - 10, 12 + k * 20, "#ffffff", 1, opacity=0.025)
    out += lamp(W / 2, 330, 700, 420, alpha=0.12)
    out += reel(160, 160, 128, 20) + reel(W - 160, 160, 128, 70)
    # The tape, from reel to reel past the head under the screen.
    out += path(f"M{160 - 2},{160 + 120} C{240},{300} {420},{288} {630},{288} C{840},{288} {1020},{300} {W - 160 + 2},{160 + 120}", stroke="#3a2416", sw=6)
    out += rect(600, 276, 60, 26, 6, fill="#8a8a96", stroke="#2a2a30", sw=2)
    sx, sy, sw, sh = 310, 30, 640, 226
    out += screen(sx, sy, sw, sh, 12)
    out += text(sx + 16, sy + 26, "GRABBED: ALL   1 BAR   124 BPM", 14, AMBER, 800, "start", spacing=1)
    out += text(sx + sw - 16, sy + 26, "SLICE 6/16", 14, AMBER, 800, "end", spacing=1)
    rnd = random.Random(11)
    mid = sy + 130
    n = 320
    for i in range(n):
        t = i / n
        beat = (t * 4) % 1
        env = math.exp(-beat * 9) * (1.0 if int(t * 4) % 2 == 0 else 0.8)
        hat = math.exp(-((t * 8) % 1) * 22) * 0.35
        amp = 0.12 + 0.75 * env + hat + rnd.uniform(-0.04, 0.04)
        x = sx + 16 + (sw - 32) * t
        slice_ = int(t * 16)
        col = AMBER if slice_ == 5 else "#8fb8c8"
        out += line(x, mid - amp * 80, x, mid + amp * 80, col, 1.4, opacity=0.95 if slice_ == 5 else 0.7)
    for k in range(17):
        x = sx + 16 + (sw - 32) * k / 16
        out += line(x, sy + 40, x, sy + sh - 22, "#ffffff", 1, opacity=0.3)
        if k < 16:
            out += text(x + (sw - 32) / 32, sy + sh - 8, str(k + 1), 10, AMBER if k == 5 else DIM, 800)
    x5 = sx + 16 + (sw - 32) * 5 / 16
    out += rect(x5, sy + 40, (sw - 32) / 16, sh - 62, 3, fill=AMBER, opacity=0.14)
    out += glass(sx, sy, sw, sh, 12)
    # GRAB.
    gx, gy = 160, 410
    out += circle(gx, gy, 92, fill="#ff3b30", opacity=0.4, filter_=D.blur(18, keep=False))
    out += circle(gx + 3, gy + 8, 70, fill="#000", opacity=0.6, filter_=D.blur(5, keep=False))
    out += circle(gx, gy, 76, fill="#5a0e0a")
    out += circle(gx, gy, 66, fill=D.radial([(0, "#ff9a8a", 1), (0.6, "#ff3b30", 1), (1, "#9a1410", 1)], cx=0.4, cy=0.32))
    out += text(gx, gy + 6, "GRAB", 26, "#3a0806", 900, spacing=2) + text(gx, gy + 28, "LAST BAR", 11, "#3a0806", 900, spacing=1.5)
    out += keyhint(gx, gy - 86, "G", 13)
    out += label(gx, gy + 98, "BARS", 11)
    for i, nm in enumerate(["1", "2", "4"]):
        out += button(gx - 76 + i * 52, gy + 108, 46, 36, nm, "#8b86a0", lit=i == 0, size=14)
    # SOURCE, SLICES.
    out += label(310, 336, "SOURCE", 11, anchor="start")
    for i, nm in enumerate(["ALL", "DRUMS", "BASS", "KEYS", "LEAD"]):
        col = [AMBER, TRACK["kick"], TRACK["bass"], TRACK["keys"], TRACK["lead"]][i]
        out += button(310 + i * 92, 346, 84, 40, nm, col, lit=i == 0, size=12)
    out += label(800, 336, "SLICES", 11, anchor="start")
    for i, nm in enumerate(["4", "8", "16"]):
        out += button(800 + i * 56, 346, 48, 40, nm, AMBER, lit=i == 2, size=14)
    # Knobs.
    for i, (nm, v) in enumerate([("START", 0.0), ("GATE", 0.8), ("PITCH", 0.5), ("SPEED", 0.5), ("FILTER", 0.9), ("CRUNCH", 0.15), ("LEVEL", 0.75)]):
        out += knob(350 + i * 106, 470, 28, nm, v, AMBER, label_size=11)
    out += button(1100, 340, 120, 40, "REVERSE", "#9fd0ff", size=12)
    out += button(1100, 392, 120, 40, "HOLD", "#ff8ad8", size=12) + text(1160, 448, "1/4 TO 1/32", 10, DIM, 800, spacing=1)
    # Slice pads.
    for i in range(16):
        x = 310 + (i % 8) * 92
        y = 548 + (i // 8) * 78
        out += pad(x, y, 82, 66, AMBER, 1.0 if i == 5 else 0.35, r=9, flash=i == 5)
        out += text(x + 41, y + 42, str(i + 1), 20, "#ffffff", 900, opacity=0.9)
    out += transport(40, 610)
    out += bars(310, 734, on=0)
    out += slot(1100, 560, AMBER, "SUNDAY\nCHOPS", w=86)
    out += wipe(1110, 720, "WIPE", w=72, h=40)
    out += text(44, H - 70, "GRAB-LOOP", 30, "#e6e6ee", 900, "start", spacing=3)
    out += text(46, H - 48, "TAPE CHOPPER", 11, "#a9a9b6", 900, "start", spacing=3)

    callouts = [(1, gx - 92, gy - 70), (2, 290, 360), (3, sx - 6, sy - 6), (4, 290, 566), (5, 972, 366), (6, 562, 520), (7, 350, 520), (8, 1088, 400), (9, 24, 630)]
    hands = hand(gx + 44, gy - 26, [], palm=44, rest=4, arm_angle=-35)
    hands += hand(690, H + 56, [(310 + 5 * 92 + 41, 548 + 33), (310 + 3 * 92 + 41, 548 + 78 + 33)], palm=42, rest=2)
    return out, W, H, callouts, hands, W / 1.35


# 10. Crank ---------------------------------------------------------------------

BRASS = "#d4ac52"


def crank():
    W, H = 1140, 680
    BW = 980
    out = rect(0, 10, BW, H, 30, fill="#000", opacity=0.55, filter_=D.blur(14, keep=False))
    out += rect(-6, -6, BW + 12, H + 12, 34, fill=D.linear([(0, lighten(BRASS, 0.2), 1), (1, darken(BRASS, 0.4), 1)]))
    out += rect(0, 0, BW, H, 30, fill=D.linear([(0, "#8a5530", 1), (1, "#5e3519", 1)]), stroke="#2c1608", sw=2)
    rnd = random.Random(9)
    for k in range(30):
        y = rnd.uniform(10, H - 10)
        out += path(f"M8,{y:.0f} C{BW * 0.3:.0f},{y + rnd.uniform(-10, 10):.0f} {BW * 0.7:.0f},{y + rnd.uniform(-10, 10):.0f} {BW - 8},{y + rnd.uniform(-6, 6):.0f}", stroke="#2c1608", sw=1.1, opacity=0.25)
    for cx_, cy_ in ((26, 26), (BW - 26, 26), (26, H - 26), (BW - 26, H - 26)):
        out += circle(cx_, cy_, 12, fill=D.radial([(0, lighten(BRASS, 0.5), 1), (1, darken(BRASS, 0.3), 1)], cx=0.4, cy=0.35), stroke="#3a2808", sw=1.5)
    out += lamp(BW / 2, 240, 560, 300, alpha=0.16)
    # The name, on a brass plate.
    out += rect(30, 24, 220, 70, 10, fill=D.linear([(0, lighten(BRASS, 0.35), 1), (1, darken(BRASS, 0.25), 1)]), stroke="#5a4012", sw=2)
    out += text(140, 66, "CRANK", 34, "#3a2808", 900, spacing=6) + text(140, 86, "ARP MILL", 10, "#5a4012", 900, spacing=3)
    # The pin drum under glass.
    gx, gy, gw, gh = 300, 30, 540, 300
    out += rect(gx - 12, gy - 12, gw + 24, gh + 24, 16, fill=D.linear([(0, lighten(BRASS, 0.2), 1), (1, darken(BRASS, 0.35), 1)]))
    out += rect(gx, gy, gw, gh, 10, fill="#120c08")
    out += rect(gx + 60, gy + 14, gw - 80, gh - 28, 8, fill=D.linear([(0, "#3a2a14", 1), (0.3, "#b08a3a", 1), (0.5, "#e6c878", 1), (0.7, "#b08a3a", 1), (1, "#3a2a14", 1)]))
    # The comb, its teeth reaching to the drum's rows.
    for r in range(8):
        yy = gy + 30 + r * (gh - 60) / 7
        out += rect(gx + 8, yy - 5, 62 - r * 3, 10, 3, fill=D.linear([(0, "#e8e8f0", 1), (1, "#8a8a96", 1)], 0, 0, 1, 0))
    pattern = [0, 2, 4, 7, 4, 2, 0, 2, 1, 3, 5, 7, 5, 3, 1, 3]
    playing = 5
    for k in range(16):
        x = gx + 84 + k * (gw - 120) / 15
        if k == playing:
            out += rect(x - 12, gy + 14, 24, gh - 28, 8, fill="#fff3c8", opacity=0.35, filter_=D.blur(6, keep=False))
        for r in range(8):
            yy = gy + 30 + (7 - r) * (gh - 60) / 7
            if pattern[k] == r:
                lit = k == playing
                out += circle(x, yy, 8 if lit else 6, fill="#fff6d8" if lit else "#4a3410", stroke="#2a1a06", sw=1.5, filter_=D.blur(3) if lit else None)
            else:
                out += circle(x, yy, 1.6, fill="#2a1a06", opacity=0.4)
    out += rect(gx, gy, gw, gh, 10, fill="#ffffff", opacity=0.05)
    out += path(f"M{gx + 20},{gy} L{gx + 160},{gy} L{gx + 60},{gy + gh} L{gx + 10},{gy + gh} Z", fill="#ffffff", opacity=0.06)
    # The crank, out on the right.
    ax, ay = gx + gw + 12, gy + gh / 2
    pv = ax + 118
    out += rect(ax, ay - 14, 118, 28, 8, fill=D.linear([(0, lighten(BRASS, 0.3), 1), (1, darken(BRASS, 0.4), 1)]), stroke="#3a2808", sw=2)
    out += circle(pv, ay, 24, fill=D.radial([(0, lighten(BRASS, 0.4), 1), (1, darken(BRASS, 0.3), 1)]), stroke="#3a2808", sw=2)
    hx, hy = pv + 70, ay + 132
    out += line(pv, ay, hx, hy, "#3a2808", 34) + line(pv, ay, hx, hy, BRASS, 26)
    out += circle(hx, hy, 44, fill="#000", opacity=0.45, filter_=D.blur(6, keep=False))
    out += circle(hx, hy, 38, fill=D.radial([(0, "#c88a5a", 1), (1, "#6a3a1a", 1)], cx=0.4, cy=0.35), stroke="#2c1608", sw=2)
    from svgkit import arc as _arc
    out += path(_arc(pv, ay, 150, 20, 250), stroke="#ffe7a8", sw=3, opacity=0.45, extra='stroke-dasharray="10 12"')
    ex, ey = polar(pv, ay, 150, 250)
    out += path(f"M{f(ex - 4)},{f(ey - 14)} L{f(ex - 18)},{f(ey + 2)} L{f(ex + 4)},{f(ey + 10)} Z", fill="#ffe7a8", opacity=0.6)
    out += text(pv + 86, ay - 150, "TURN IT", 14, "#ffe7a8", 900, spacing=2)
    # Levers and buttons.
    out += label(84, 128, "SHAPE", 12, fill="#ffe7a8") + keyhint(150, 128, "Q W", 11)
    out += lever(64, 150, 220, ["UP", "DOWN", "UP-DOWN", "BOUNCE", "DICE", "PINS"], 0, "#ffe7a8", size=11)
    out += label(gx, 372, "RATE", 12, fill="#ffe7a8", anchor="start") + keyhint(gx + 52, 372, "Z X", 11, "start")
    out += lever(gx + 20, 398, 360, ["1/4", "1/8", "1/8T", "1/16", "1/16T"], 1, "#ffe7a8", vertical=False, size=12)
    out += label(756, 372, "RANGE", 12, fill="#ffe7a8")
    for i in range(3):
        out += button(700 + i * 50, 384, 44, 38, str(i + 1), "#d4ac52", lit=i == 0, size=14)
    out += button(860, 380, 96, 44, "FOLLOW", "#7be08f", lit=True, size=13) + keyhint(908, 372, "F", 11)
    out += knob(84, 478, 30, "GATE", 0.35, "#ffe7a8", label_size=11) + knob(190, 478, 30, "SWING", 0.5, "#ffe7a8", label_size=11)
    out += label(gx, 470, "CHORD", 12, fill="#ffe7a8", anchor="start")
    for i in range(4):
        out += pad(gx + i * 92, 482, 82, 56, TRACK["lead"], 0.18, r=9)
        out += text(gx + i * 92 + 41, 516, str(i + 1), 18, "#ffffff", 900, opacity=0.5)
    out += label(820, 470, "SOUND", 12, fill="#ffe7a8")
    for i, nm in enumerate(["MUSIC BOX", "PLUCK", "GLASS", "SYNTH"]):
        out += button(700 + (i % 2) * 128, 482 + (i // 2) * 40, 120, 34, nm, "#c58bff", lit=i == 0, size=11)
    by = 600
    out += transport(40, by)
    out += bars(gx, by, on=0)
    out += slot(860, by + 10, TRACK["lead"], "NIGHT BUS\nARP", w=86, write=False)
    out += wipe(gx + 290, by - 2, "WIPE\nLEAD", w=78, h=44)

    callouts = [(1, hx + 46, hy - 66), (2, gx - 20, gy - 18), (3, 24, 124), (4, gx - 26, 398), (5, 680, 372), (6, 966, 380), (7, 28, 490), (8, 680, 494), (9, 24, by + 20)]
    hands = hand(hx + 6, hy + 4, [], palm=48, rest=4, grip=True, arm_angle=18)
    hands += hand(40, H + 60, [(64, 150)], palm=40, rest=2, bend=-0.05)
    return out, W, H, callouts, hands, BW / 0.95
