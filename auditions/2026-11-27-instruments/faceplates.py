"""The faceplates: each instrument drawn from above, in its own coordinates.

Every function returns (svg, width, height, callouts, hands): the drawing
without any numbers on it, its size, where each numbered callout of the
design goes [(number, x, y)], and the player's hands as a separate layer, so
the sheet can draw them over the instrument and the room picture can too.
"""

from __future__ import annotations

import math
import random

from svgkit import (
    BADGE,
    D,
    DIM,
    INK,
    KEY,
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
    group,
    hand,
    mallet,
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
    muted,
    pad,
    path,
    poly,
    polar,
    polyline_d,
    rect,
    screen,
    slot,
    text,
    wave_points,
    wipe,
)

MOODS = [
    ("HOME", "#ffcf5a"),
    ("SOFT", "#ff9e7a"),
    ("DREAMY", "#b99cff"),
    ("HOPEFUL", "#7fe07a"),
    ("TENSE", "#ff7a3d"),
    ("SAD", "#6aa8ff"),
    ("STRANGE", "#f06bd8"),
]


def transport(x, y, rec=False, play=True) -> str:
    return (
        keyhint(x + 31, y - 7, "SPACE")
        + button(x, y, 62, 40, "PLAY", "#7be08f", lit=play, size=12)
        + keyhint(x + 103, y - 7, "R")
        + button(x + 72, y, 62, 40, "REC", "#e0525c", lit=rec, size=12)
    )


def bars(x, y, on=0, count=4, length_lit=False) -> str:
    out = keyhint(x + 4 * 46 / 2 + 20, y - 7, "BAR   LEFT RIGHT", 11)
    for i in range(4):
        out += button(x + i * 46, y, 40, 40, str(i + 1), "#3fb7a6", lit=i == on, size=14) if i < count else button(
            x + i * 46, y, 40, 40, str(i + 1), "#2b2930", size=14
        )
    out += keyhint(x + 4 * 46 + 42, y - 7, "B")
    out += button(x + 4 * 46 + 6, y, 74, 40, "LENGTH", "#d0679c", lit=length_lit, size=11)
    return out


# 1. Chord Bar ---------------------------------------------------------------


def chord_bar():
    W, H = 1150, 500
    c = TRACK["keys"]
    out = body(0, 0, W, H, 30, top="#2b2d33", bottom="#1f2026", lip="#7d8a86")
    out += lamp(W / 2, 220, 580, 300)
    # Top row: name, the progression, height, sounds, the slot.
    out += logo(34, 62, "CHORD BAR", "SEVEN GOOD CHORDS", c, 32)
    sx, sy, sw, sh = 318, 24, 420, 100
    out += screen(sx, sy, sw, sh)
    out += text(sx + 14, sy + 22, "LUSH", 15, TEAL, 800, "start") + text(sx + 70, sy + 22, "HOLD", 15, "#9fe9d9", 700, "start")
    out += text(sx + sw - 14, sy + 22, "C MAJOR   BAR 1/4", 13, "#9fe9d9", 700, "end")
    prog = [(1, "Dm9"), (4, "G9"), (0, "Cmaj9"), (5, "Am9")]
    for i, (deg, name) in enumerate(prog):
        bx = sx + 14 + i * 100
        col = MOODS[deg][1]
        playing = i == 0
        out += rect(bx, sy + 34, 92, 40, 6, fill=col if playing else darken(col, 0.45), opacity=1)
        if playing:
            out += rect(bx - 3, sy + 31, 98, 46, 8, fill="none", stroke="#ffffff", sw=2)
        out += text(bx + 24, sy + 63, str(deg + 1), 24, "#15131a", 900)
        out += text(bx + 62, sy + 60, name, 13, "#15131a", 800)
        for k in range(4):
            out += rect(bx + 4 + k * 22, sy + 82, 19, 5, 2, fill=TEAL, opacity=0.9 if playing else 0.4)
    out += line(sx + 40, sy + 30, sx + 40, sy + 92, "#ffffff", 2)
    out += glass(sx, sy, sw, sh)
    out += knob(800, 80, 30, "HIGH / LOW", 0.45, c)
    # Sounds: a flip of four.
    for i, name in enumerate(["FELT", "DUSTY", "VELVET", "PAD"]):
        out += button(862 + (i % 2) * 78, 32 + (i // 2) * 48, 70, 38, name, "#8b86a0", lit=i == 0, size=11)
    out += label(940, 22, "SOUND", 11) + keyhint(990, 22, "[ ]", 11)
    out += slot(1040, 64, c, "SUNDAY\nMORNING", w=86)
    # The seven chords, the colour lever, the lands-on switch.
    out += lever(118, 180, 96, ["PLAIN", "WARM", "LUSH", "FLOATY"], 2, c, label_side="left")
    out += label(84, 158, "COLOUR", 11) + keyhint(84, 296, "Q  W", 11)
    bx0, bw, gap = 152, 106, 12
    lush = ["Cmaj9", "Dm9", "Em7", "Fmaj9", "G9", "Am9", "Bm7b5"]
    for i in range(7):
        x = bx0 + i * (bw + gap)
        mood, col = MOODS[i]
        lit = i == 1
        ink = darken(col, 0.75) if lit else "#ffffff"
        out += keyhint(x + bw / 2, 148, str(i + 1), 13)
        out += text(x + bw / 2, 162, lush[i], 11, DIM, 700)
        out += button(x, 170, bw, 104, "", col, lit=lit, glow=1.3)
        out += text(x + bw / 2, 230, str(i + 1), 46, ink, 900, opacity=0.95)
        out += text(x + bw / 2, 262, mood, 12, ink, 800, spacing=1.2, opacity=0.9)
    out += lever(1062, 190, 84, ["BAR", "HALF", "BEAT"], 0, "#ffd166", label_side="right", size=10)
    out += label(1078, 168, "LANDS ON", 10)
    # The strum strip, a chord running along it.
    sy2 = 300
    sw2 = 7 * bw + 6 * gap
    out += rect(bx0 - 6, sy2 - 4, sw2 + 12, 30, 15, fill="#101015", stroke="#3a3542", sw=1.5)
    out += rect(bx0, sy2 + 2, sw2, 18, 9, fill=D.linear([(0, c, 0.08), (0.3, c, 0.55), (0.42, "#ffffff", 0.9), (0.55, c, 0.55), (1, c, 0.08)], 0, 0, 1, 0), filter_=D.blur(3))
    for px in [300, 352, 418, 470, 548]:
        out += circle(px, sy2 + 11, 5, fill="#ffffff", opacity=0.95, filter_=D.blur(2.5))
    out += label(bx0 + sw2, sy2 + 46, "STRUM: SWIPE IT", 11, anchor="end")
    # Rhythm buttons.
    ry = 362
    out += label(bx0 + 5 * 94 / 2 - 4, ry - 10, "RHYTHM", 11) + keyhint(bx0 + 5 * 94 + 4, ry + 26, "Z X C V B", 11, "start")
    for i, name in enumerate(["HOLD", "PULSE", "STABS", "LAZY TWO", "ROLL"]):
        out += button(bx0 + i * 94, ry, 86, 42, name, "#e7a14d", lit=i == 0, size=11)
    # Bottom row: transport, bars, wipe.
    out += transport(34, 436)
    out += bars(720, 436, on=0)
    out += wipe(1046, 432, "WIPE\nKEYS", w=78, h=44)

    callouts = [
        (1, bx0 - 4, 180),
        (2, 28, 152),
        (3, bx0 - 24, ry + 21),
        (4, bx0 - 22, sy2 + 11),
        (5, 842, 116),
        (6, 1024, 34),
        (7, sx - 2, sy - 2),
        (8, 26, 428),
        (9, 1034, 238),
        (10, 1138, 72),
    ]
    hands = hand(410, 560, [(bx0 + 118 + 53, 222)], palm=40, rest=3)
    hands += hand(118, 565, [(118, 244)], palm=38, rest=2, bend=-0.04)
    return out, W, H, callouts, hands, W / 1.3


def strip_line(x, y, w, h, notes, color, playing=0) -> str:
    """A little screen with a line of notes drawn as light."""
    out = screen(x, y, w, h, 8)
    step = (w - 20) / len(notes)
    for i, n in enumerate(notes):
        if n is None:
            continue
        nx = x + 10 + i * step
        ny = y + h - 12 - n * (h - 24) / 12
        on = i == playing
        out += rect(nx, ny - 3, step * 0.8, 6, 3, fill=lighten(color, 0.4) if on else color, opacity=1 if on else 0.7, filter_=D.blur(2) if on else None)
    return out + glass(x, y, w, h, 8)


def arm(x0, y0, x1, y1, w=54) -> str:
    """A forearm from the edge of the picture to a hand that is not at the edge."""
    d = f"M{f(x0)},{f(y0)} C{f(x0 + 10)},{f((y0 + y1) / 2)} {f(x1 - 20)},{f((y0 + y1) / 2 + 40)} {f(x1)},{f(y1)}"
    return path(d, stroke="#e0742a", sw=w + 6) + path(d, stroke="#ff9d45", sw=w)


# 2. Lug ---------------------------------------------------------------------


def lug():
    W, H = 900, 600
    c = TRACK["bass"]
    out = rect(-22, -22, W + 44, H + 44, 84, fill=D.linear([(0, lighten(c, 0.1), 1), (1, darken(c, 0.45), 1)]), filter_=D.shadow(10, 10, 0.6))
    out += rect(-12, -12, W + 24, H + 24, 76, fill="none", stroke=lighten(c, 0.35), sw=2, opacity=0.6)
    out += body(0, 0, W, H, 64, top="#272c3b", bottom="#1a1d28", lip="#2c3550")
    out += lamp(W / 2, 260, 480, 320)
    out += logo(46, 74, "LUG", "ONE-KNOB BASS", c, 44)
    out += strip_line(250, 30, 380, 62, [0, None, 12, 0, None, 7, 12, None, 5, None, 12, 5, None, 3, 7, None], c, 2)
    out += text(262, 116, "Dm9   BOUNCE   OCTAVE 2", 13, TEAL, 800, "start")
    out += slot(770, 56, c, "WALKING\nHOME", w=86)
    # The knob, the size of a dinner plate.
    kx, ky, kr = 240, 326, 128
    out += circle(kx, ky, kr * 1.5, fill=D.radial([(0, c, 0.35), (1, c, 0)]))
    out += knob(kx, ky, kr, "", 0.62, c)
    for i, word in enumerate(["SUB", "ROUND", "PLUCK", "RUBBER", "GROWL"]):
        a = -135 + i * 67.5
        tx, ty = polar(kx, ky, kr * 1.5, a)
        on = i == 2 or i == 3
        out += text(tx, ty + 6, word, 17, lighten(c, 0.55) if on else DIM, 900, spacing=1.5)
        mx, my = polar(kx, ky, kr * 1.3, a)
        mx2, my2 = polar(kx, ky, kr * 1.36, a)
        out += line(mx, my, mx2, my2, INK, 3)
    # The groove buttons.
    gx, gy = 500, 160
    out += label(gx + 170, gy - 12, "GROOVE", 12) + keyhint(gx + 300, gy - 12, "1 2 3 4", 11)
    for i, name in enumerate(["HOLD", "BOUNCE", "WALK", "OFFBEAT"]):
        out += button(gx + (i % 2) * 176, gy + (i // 2) * 56, 164, 46, name, "#e7a14d", lit=i == 1, size=14)
    # The note pads.
    py0 = 300
    out += label(gx + 170, py0 - 12, "NOTES OF THE CHORD", 12)
    roles = ["HOME", "", "", "", "HOME", "", "NEXT", "NEXT"]
    levels = [1.0, 0.55, 0.55, 0.55, 0.9, 0.55, 0.25, 0.25]
    keys = "ASDFGHJK"
    for i in range(8):
        x = gx + (i % 4) * 88
        y = py0 + (i // 4) * 92
        col = c if roles[i] != "NEXT" else "#ffb347"
        out += pad(x, y, 78, 74, col, levels[i], r=10, flash=i == 0)
        out += text(x + 39, y + 46, str(i + 1), 22, "#ffffff", 900, opacity=0.9)
        if roles[i]:
            out += text(x + 39, y + 66, roles[i], 10, "#ffffff", 800, spacing=1, opacity=0.85)
        out += keyhint(x + 70, y + 16, keys[i], 11)
    # The bottom row.
    by = 532
    out += transport(46, by)
    out += label(260, by - 8, "OCTAVE", 11) + keyhint(306, by - 8, "Z X", 11, "start")
    out += button(214, by, 44, 40, "-", "#8b86a0", size=18) + button(264, by, 44, 40, "+", "#8b86a0", size=18)
    out += keyhint(375, by - 8, "P", 11) + button(334, by, 84, 40, "PUMP", "#ff73bf", lit=True, size=13)
    out += wipe(780, by - 2, "WIPE\nBASS", w=80, h=44)
    out += light(440, by + 20, "#ff5c4d", on=True, r=6) + text(440, by + 50, "KICK", 9, DIM, 800)

    callouts = [(1, kx - 136, ky - 140), (2, gx - 22, py0 + 8), (3, gx - 22, gy + 8), (4, 334, by + 54), (5, 200, by + 54), (6, 238, 26), (7, 24, by + 54)]
    hands = hand(kx + 6, ky + 8, [(kx + 70, ky - 86), (kx + 100, ky - 36), (kx - 36, ky - 100)], palm=54, rest=0, grip=True, bend=0.3, arm_angle=-8)
    hands += hand(gx + 200, H + 50, [(gx + 88 + 39, py0 + 92 + 37)], palm=40, rest=3)
    return out, W, H, callouts, hands, W / 0.8


# 3. Bop Pot -----------------------------------------------------------------

BOP_VOICES = [
    ("BOOM", TRACK["kick"], [0, 6, 8, 10]),
    ("TAK", TRACK["snare"], [4, 12]),
    ("TSS", TRACK["hat"], [0, 2, 4, 6, 8, 10, 12, 14, 15]),
    ("SHAKE", TRACK["perc"], [3, 7, 11, 13]),
]


def bop_pot():
    W, H = 1080, 1010
    cx, cy, R = 540, 470, 400
    out = ellipse(cx, cy + 30, R + 20, R + 10, fill="#000", opacity=0.6, filter_=D.blur(20, keep=False))
    # The pot: a glossy rim and a dark inside.
    out += circle(cx, cy, R + 18, fill=D.radial([(0, "#ff8fb0", 1), (0.85, "#d2386e", 1), (1, "#8a1d45", 1)], cx=0.42, cy=0.32, r=0.7))
    out += circle(cx, cy, R - 6, fill=D.radial([(0, "#2c2633", 1), (1, "#18151d", 1)], cx=0.5, cy=0.4))
    out += circle(cx, cy, R - 6, fill="none", stroke="#ffffff", sw=2, opacity=0.12)
    out += lamp(cx, cy - 40, R * 1.05, R * 0.95)
    # The ring of the bar: 16 lights going round, and four rings of where each blob plays.
    for k in range(16):
        a = k * 360 / 16
        lx, ly = polar(cx, cy, R - 26, a)
        out += light(lx, ly, "#ffffff", on=k == 3, r=7)
        if k % 4 == 0:
            tx, ty = polar(cx, cy, R + 40, a)
            out += text(tx, ty + 6, str(k // 4 + 1), 16, "#ffd6e4", 900)
    for v, (name, col, steps) in enumerate(BOP_VOICES):
        rr = R - 60 - v * 17
        out += circle(cx, cy, rr, fill="none", stroke=col, sw=1.2, opacity=0.25)
        for k in range(16):
            a = k * 360 / 16
            lx, ly = polar(cx, cy, rr, a)
            on = k in steps
            out += circle(lx, ly, 5.5 if on else 3, fill=col if on else "#3a3540", opacity=1 if on else 0.8, filter_=D.blur(1.5) if on and k == 3 else None)
    # The blobs: jelly domes, BOOM nearest the player.
    places = [(0, 180), (1, 270), (2, 0), (3, 90)]
    for v, a in places:
        name, col, _ = BOP_VOICES[v]
        bx, by = polar(cx, cy, 175, a)
        squash = v == 0
        rx, ry = (92, 78) if squash else (82, 82)
        out += ellipse(bx + 4, by + 10, rx, ry, fill="#000", opacity=0.5, filter_=D.blur(6, keep=False))
        if squash:
            out += ellipse(bx, by, rx + 16, ry + 16, fill=col, opacity=0.55, filter_=D.blur(14, keep=False))
        out += ellipse(bx, by, rx, ry, fill=D.radial([(0, lighten(col, 0.65), 1), (0.55, col, 1), (1, darken(col, 0.35), 1)], cx=0.38, cy=0.3, r=0.75))
        out += ellipse(bx - rx * 0.3, by - ry * 0.38, rx * 0.36, ry * 0.2, fill="#ffffff", opacity=0.55)
        out += text(bx, by + 10, name, 26, darken(col, 0.7), 900, spacing=2)
    out += keyhint(cx, cy + 175 + 98, "A", 14) + keyhint(cx - 175 - 100, cy + 5, "S", 14) + keyhint(cx, cy - 175 - 92, "D", 14) + keyhint(cx + 175 + 100, cy + 5, "F", 14)
    # BUSY in the middle.
    out += knob(cx, cy, 44, "", 0.5, "#ffd166", show_ring=False)
    for i in range(5):
        a = -120 + i * 60
        tx, ty = polar(cx, cy, 70, a)
        out += text(tx, ty + 6, str(i + 1), 17, "#ffd166" if i == 2 else DIM, 900)
    out += text(cx, cy + 74, "BUSY", 13, "#ffd166", 900, spacing=2)
    # The ears: FEEL on the left, STYLE and KIT on the right.
    for ex in (0, W - 120):
        out += rect(ex, cy - 190, 120, 380, 30, fill=D.linear([(0, "#e0507f", 1), (1, "#9c2552", 1)]), filter_=D.shadow(6, 6, 0.5))
        out += rect(ex + 10, cy - 180, 100, 360, 24, fill="#221d27")
    out += label(60, cy - 150, "FEEL", 12) + keyhint(60, cy + 178, "Z", 11)
    out += lever(38, cy - 120, 260, ["STRAIGHT", "BOUNCY", "LAZY"], 1, "#ffd166", size=10)
    rx0 = W - 108
    out += label(rx0 + 48, cy - 156, "STYLE", 11)
    for i, name in enumerate(["LO-FI", "HOUSE", "BOOM BAP", "BREAKS"]):
        out += button(rx0 + 4, cy - 144 + i * 38, 88, 30, name, "#9fd0ff", lit=i == 0, size=10)
    out += label(rx0 + 48, cy + 18, "KIT", 11)
    for i, name in enumerate(["DUSTY", "TAPE", "CLUB", "DEEP"]):
        out += button(rx0 + 4, cy + 30 + i * 38, 88, 30, name, "#c7b08a", lit=i == 0, size=10)
    # The front: FILL and PLAY; the back: the slot.
    out += circle(cx, cy + R + 66, 52, fill="#000", opacity=0.5, filter_=D.blur(5, keep=False))
    out += circle(cx, cy + R + 60, 50, fill=D.radial([(0, "#ffb36b", 1), (1, "#d2561c", 1)], cx=0.4, cy=0.3))
    for k in range(7):
        sx2, sy2 = polar(cx, cy + R + 60, 28, k * 51)
        out += circle(sx2, sy2, 6, fill="#fff2d8", opacity=0.85)
    out += text(cx, cy + R + 132, "HOLD: FILL", 13, INK, 900, spacing=1.5) + keyhint(cx + 78, cy + R + 50, "ENTER", 11, "start")
    out += button(cx - 250, cy + R + 40, 80, 40, "PLAY", "#7be08f", lit=True, size=13) + keyhint(cx - 210, cy + R + 32, "SPACE", 11)
    out += wipe(cx + 170, cy + R + 36, "WIPE\nDRUMS", w=80, h=44)
    out += slot(cx - 43, 14, TRACK["kick"], "SUNDAY\nBREAKS", w=86, write=True)
    out += logo(56, 74, "BOP POT", "SLAP IT", "#ff8fb0", 36)

    callouts = [(1, cx - 110, cy + 118), (2, cx + 52, cy - 44), (3, cx + R - 50, cy - R + 70), (4, 26, cy - 172), (5, W - 136, cy - 172), (6, W - 136, cy + 10), (7, cx - 70, cy + R + 30), (8, cx - 290, cy + R + 30)]
    hands = hand(cx - 14, cy + 196, [], palm=62, rest=4)
    hands += hand(cx + 330, cy + R + 150, [(cx + 6, cy + 30)], palm=44, rest=3)
    return out, W, H, callouts, hands, (2 * R) / 0.95


# 4. Plonk Bars --------------------------------------------------------------


def plonk_bars():
    W, H = 1240, 640
    c = TRACK["lead"]
    wood_top, wood_bot = "#7a4a2b", "#4e2d18"
    out = rect(0, 10, W, H, 40, fill="#000", opacity=0.55, filter_=D.blur(14, keep=False))
    out += path(f"M40,0 L{W - 40},0 Q{W},0 {W},40 L{W},{H - 40} Q{W},{H} {W - 40},{H} L40,{H} Q0,{H} 0,{H - 40} L0,40 Q0,0 40,0 Z", fill=D.linear([(0, wood_top, 1), (1, wood_bot, 1)]), stroke="#2c180b", sw=3)
    rnd = random.Random(4)
    for k in range(26):
        y = rnd.uniform(10, H - 10)
        out += path(f"M10,{y:.0f} C{W * 0.3:.0f},{y + rnd.uniform(-12, 12):.0f} {W * 0.6:.0f},{y + rnd.uniform(-12, 12):.0f} {W - 10},{y + rnd.uniform(-8, 8):.0f}", stroke="#2c180b", sw=1.2, opacity=0.25)
    # The bed the bars lie on, dark felt.
    out += path(f"M120,100 L{W - 60},170 L{W - 60},450 L120,520 Z", fill="#1c1418", opacity=0.9)
    out += lamp(W / 2, 300, 640, 300, alpha=0.2)
    # The bars: two octaves and a bit of the key, low on the left.
    names = ["C", "D", "E", "F", "G", "A", "B"] * 3
    keys = "ZXCVBNMASDFGHJK"
    n = 15
    x0, step, bw = 132, 70, 58
    ringing = {7: 1.0, 9: 0.6, 11: 0.35}
    for i in range(n):
        ln = 400 - i * 13.5
        x = x0 + i * step
        yc = 312
        y = yc - ln / 2
        home = i % 7 == 0
        glow = ringing.get(i, 0)
        out += rect(x + 10, y - 26, bw - 20, ln + 52, 18, fill=mix("#2a1d30", c, 0.25 + 0.75 * glow), opacity=0.9)
        if glow:
            out += rect(x + 4, y - 30, bw - 8, ln + 60, 22, fill=c, opacity=0.6 * glow, filter_=D.blur(12, keep=False))
        top = "#d79a62" if not home else lighten(c, 0.25)
        bot = "#a86a3a" if not home else darken(c, 0.2)
        dy = 3 if i == 7 else 0
        out += rect(x + 2, y + 6, bw, ln, 10, fill="#000", opacity=0.5, filter_=D.blur(3, keep=False))
        out += rect(x, y + dy, bw, ln, 10, fill=D.linear([(0, top, 1), (0.5, lighten(top, 0.12), 1), (1, bot, 1)], 0, 0, 1, 0), stroke=darken(bot, 0.45), sw=2)
        for k in range(5):
            gx = x + 8 + k * 10
            out += line(gx, y + 16 + dy, gx + rnd.uniform(-3, 3), y + ln - 16 + dy, darken(top, 0.25), 1, opacity=0.35)
        for t in (0.22, 0.78):
            out += circle(x + bw / 2, y + ln * t + dy, 5, fill="#3a2a20", stroke="#b8b0a0", sw=1.5)
        out += text(x + bw / 2, y + 34 + dy, names[i], 15, "#2a1a10" if not home else "#ffffff", 900)
        if home:
            out += text(x + bw / 2, y + ln - 22 + dy, "HOME", 11, "#ffffff", 900, spacing=1)
        out += keyhint(x + bw / 2, yc + 226 - i * 2, keys[i], 14)
    # The mallet holder, left, with its two mallets gone (they are in the hands).
    out += rect(18, 150, 86, 320, 18, fill="#2a1a10", stroke="#120a05", sw=2)
    for k in range(2):
        out += rect(36 + k * 28, 170, 20, 280, 10, fill="#120a05")
    out += text(61, 140, "MALLETS", 11, INK, 900, spacing=1)
    # The far rail: name, sounds, knobs, slot.
    out += logo(40, 62, "PLONK BARS", "ONLY THE SONG'S NOTES", "#ffd9a8", 30)
    for i, name in enumerate(["MARIMBA", "KALIMBA", "VIBES", "BELL"]):
        out += button(420 + i * 100, 26, 92, 40, name, "#c58bff", lit=i == 0, size=12)
    out += label(570, 18, "SOUND", 11) + keyhint(640, 18, "[ ]", 11)
    out += knob(860, 52, 26, "POND", 0.55, "#5fc8ff", label_size=11)
    out += knob(950, 52, 26, "MOTOR", 0.2, "#c58bff", label_size=11)
    out += slot(1110, 48, c, "KALIMBA\nDROPS", w=86)
    # The near rail.
    by = 580
    out += transport(40, by - 6)
    out += button(200, by - 6, 140, 40, "TWO MALLETS", "#ffd166", lit=True, size=12) + keyhint(270, by - 14, "Q", 11)
    out += button(350, by - 6, 80, 40, "ROLL", "#ff8c33", size=12) + keyhint(390, by - 14, "SHIFT", 11)
    out += bars(560, by - 6, on=0)
    out += wipe(1120, by - 10, "WIPE\nLEAD", w=80, h=44)

    callouts = [(1, x0 - 6, 140), (2, 40, 176), (3, 410, 20), (4, 196, by + 44), (5, 350, by + 44), (6, 826, 74), (7, 984, 74), (8, 26, by - 26)]
    hands = mallet(470, 700, x0 + 7 * step + bw / 2, 330, "#c58bff")
    hands += hand(470, 710, [], palm=46, rest=3, grip=True)
    hands += mallet(980, 700, x0 + 11 * step + bw / 2, 360, "#c58bff")
    hands += hand(980, 710, [], palm=46, rest=3, grip=True)
    return out, W, H, callouts, hands, W / 1.4
