"""The four easy machines redesigned as inputs, each drawn from above in its
own coordinates.

Every function returns (svg, width, height, callouts): the drawing, its size,
and where each numbered callout goes [(number, x, y)]. The numbers are the
same on every machine for the parts they share: 1 the lit name of what it is
plugged into, 2 the jack and the cable, 3 the lamps.
"""

from __future__ import annotations

import math

import kit
from kit import (
    CHORD,
    D,
    DIM,
    DRUMS,
    HAND,
    INK,
    SYNTH_1,
    SYNTH_2,
    SYNTH_3,
    circle,
    darken,
    ellipse,
    label,
    lighten,
    line,
    mix,
    path,
    rect,
    sk,
    text,
)

BUTTON = "#8b86a0"
GROOVE = "#e7a14d"
DASH = 'stroke-dasharray="10 8"'


def small_button(x, y, w, h, s, colour=BUTTON, lit=False, size=17) -> str:
    return sk.button(x, y, w, h, s, colour, lit=lit, size=size, r=8)


# 1. The Bop Pot -------------------------------------------------------------

BLOBS = [
    # name, colour, the drum machine's rows it writes, where it sits (angle), its hits
    ("BOOM", sk.TRACK["kick"], "KICK", 180, [0, 4, 8, 12]),
    ("TAK", sk.TRACK["snare"], "SNARE, CLAP", 270, [4, 12]),
    ("TSS", sk.TRACK["hat"], "HATS, CYMBAL", 0, [0, 2, 4, 6, 8, 10, 12, 14]),
    ("SHAKE", sk.TRACK["perc"], "PERC, TOM", 90, [3, 7, 11, 15]),
]


def _blob(bx, by, r, name, colour, drums, awake, halo, look) -> str:
    out = ellipse(bx + 4, by + 9, r, r * 0.95, fill="#000", opacity=0.5, filter_=D.blur(6, keep=False))
    if halo:
        out += circle(bx, by, r + 24, fill="#ffffff", opacity=0.25, filter_=D.blur(10, keep=False))
        out += circle(bx, by, r + 15, fill="none", stroke="#ffffff", sw=7)
    body = colour if awake else mix(colour, "#55505e", 0.78)
    out += ellipse(bx, by, r, r * 0.97, fill=D.radial([(0, lighten(body, 0.6), 1), (0.55, body, 1), (1, darken(body, 0.35), 1)], cx=0.38, cy=0.3, r=0.75))
    out += ellipse(bx - r * 0.32, by - r * 0.45, r * 0.3, r * 0.15, fill="#ffffff", opacity=0.45 if awake else 0.2)
    out += kit.eyes(bx, by, r, awake, look)
    ink = darken(colour, 0.72) if awake else "#2a2730"
    out += text(bx, by + r * 0.34, name, r * 0.36, ink, 900, spacing=1.5)
    out += text(bx, by + r * 0.66, drums, 13, ink, 900, spacing=0.3, opacity=0.9)
    return out


def _pot_floor(cx, cy, R, held: int | None, hand_hit: tuple[int, int] | None, step: int) -> str:
    """The pot's inside: the bar going round, and a ring of the drum machine's hits for each blob."""
    out = ""
    for k in range(16):
        lx, ly = sk.polar(cx, cy, R * 0.9, k * 22.5)
        out += sk.light(lx, ly, "#ffffff", on=k == step, r=6)
    for v, (_, colour, _, _, hits) in enumerate(BLOBS):
        rr = R * (0.835 - v * 0.058)
        target = held is None or held == v
        if held == v:
            out += circle(cx, cy, rr, fill="none", stroke="#ffffff", sw=18, opacity=0.13)
            for edge in (9, -9):
                out += path(sk.arc(cx, cy, rr + edge, 0, 359.9), stroke="#ffffff", sw=2.5, opacity=0.95, cap="butt", extra=DASH)
        out += circle(cx, cy, rr, fill="none", stroke=colour, sw=1.3, opacity=0.3 if target else 0.12)
        for k in range(16):
            lx, ly = sk.polar(cx, cy, rr, k * 22.5)
            by_hand = hand_hit == (v, k)
            if k in hits or by_hand:
                if by_hand:
                    out += circle(lx, ly, 14, fill=HAND, opacity=0.55, filter_=D.blur(4, keep=False))
                out += circle(lx, ly, 6.5, fill=HAND if by_hand else colour, opacity=1 if (target or by_hand) else 0.3)
            else:
                out += circle(lx, ly, 2.6, fill="#3a3540", opacity=0.9)
    return out


def mini_pot(mx, my, mr, held: int | None) -> str:
    """A little pot from above: which blobs are awake."""
    out = circle(mx, my, mr + 8, fill=D.radial([(0, "#ff8fb0", 1), (1, "#a8295a", 1)], cx=0.42, cy=0.32))
    out += circle(mx, my, mr - 2, fill="#1d1922")
    for v, (_, colour, _, angle, _) in enumerate(BLOBS):
        bx, by = sk.polar(mx, my, mr * 0.52, angle)
        awake = held is None or held == v
        r = mr * 0.23
        if awake:
            out += circle(bx, by, r + 5, fill="none", stroke="#ffffff", sw=3.5)
        out += circle(bx, by, r, fill=colour if awake else mix(colour, "#55505e", 0.78))
        out += kit.eyes(bx, by, r, awake, (0, 0))
    out += circle(mx, my, mr * 0.12, fill="#f4ead8")
    return out


def bop_pot():
    W, H = 1000, 980
    cx, cy, R = 500, 532, 336
    held = 1  # TAK is held
    out = ""
    # The plug, along the top: the name, the lamps, the jack and its cable.
    out += kit.cable("M 812 82 C 900 82 930 30 1010 18", DRUMS, pulses=[(926, 44)])
    out += kit.plate(8, 22, 376, 116, "DRUM MACHINE", DRUMS)
    lamps_svg, _ = kit.lamps(408, 34, 330, "DRUM MACHINE", 1, DRUMS, chords=False, size=17)
    out += lamps_svg
    out += kit.jack(812, 82, DRUMS, 28)
    # The pot: a glossy candy rim and a dark floor.
    out += ellipse(cx, cy + 34, R + 30, R + 16, fill="#000", opacity=0.6, filter_=D.blur(20, keep=False))
    out += circle(cx, cy, R + 22, fill=D.radial([(0, "#ff8fb0", 1), (0.85, "#d2386e", 1), (1, "#8a1d45", 1)], cx=0.42, cy=0.32, r=0.7))
    out += circle(cx, cy, R, fill=D.radial([(0, "#2c2633", 1), (1, "#17141c", 1)], cx=0.5, cy=0.42))
    out += sk.lamp(cx, cy - 40, R * 1.02, R * 0.92)
    out += _pot_floor(cx, cy, R, held, (0, 14), 5)
    # The blobs: the held one awake and ringed, the others asleep.
    places = []
    for v, (name, colour, drums, angle, _) in enumerate(BLOBS):
        bx, by = sk.polar(cx, cy, 142, angle)
        dx, dy = cx - bx, cy - by
        n = math.hypot(dx, dy) or 1
        out += _blob(bx, by, 64, name, colour, drums, v == held, v == held, (dx / n, dy / n))
        places.append((bx, by))
    # The kick changed by hand on the drum machine: its blob says so.
    bx, by = places[0]
    out += kit.tag(bx - 58, by + 70, "BY HAND", HAND, 15)
    # BUSY in the middle, showing the held blob's.
    out += sk.knob(cx, cy, 40, "", 0.5, "#ffd166", show_ring=False)
    for i in range(5):
        tx, ty = sk.polar(cx, cy, 58, -120 + i * 60)
        out += text(tx, ty + 6, str(i + 1), 17, "#ffd166" if i == 2 else DIM, 900)
    # The lip screen: what the next turn writes.
    lx, ly, lw, lh = 270, 842, 460, 100
    out += sk.screen(lx, ly, lw, lh, 14, tint="#0b1115")
    out += text(cx, ly + 40, "NEXT TURN OF BUSY WRITES", 22, kit.TEAL, 900, spacing=1)
    out += text(cx, ly + 80, "TAK: SNARE AND CLAP", 30, "#ffffff", 900, spacing=1)
    out += sk.glass(lx, ly, lw, lh, 14)
    # The FILL mushroom.
    fx, fy = 890, 900
    out += circle(fx, fy + 6, 44, fill="#000", opacity=0.45, filter_=D.blur(5, keep=False))
    out += circle(fx, fy, 42, fill=D.radial([(0, "#ffb36b", 1), (1, "#d2561c", 1)], cx=0.4, cy=0.3))
    for k in range(7):
        sx2, sy2 = sk.polar(fx, fy, 24, k * 51)
        out += circle(sx2, sy2, 5.5, fill="#fff2d8", opacity=0.85)
    out += text(fx, fy + 70, "FILL", 18, INK, 900, spacing=1.5)
    # The wings.
    wy = 350
    for ex in (0, W - 130):
        out += rect(ex, wy, 130, 400, 28, fill=D.linear([(0, "#e0507f", 1), (1, "#9c2552", 1)]), filter_=D.shadow(6, 6, 0.5))
        out += rect(ex + 9, wy + 9, 112, 382, 22, fill="#221d27")
    out += label(65, wy + 40, "FEEL", 15)
    for i, name in enumerate(["STRAIGHT", "BOUNCY", "LAZY"]):
        out += small_button(14, wy + 52 + i * 42, 102, 34, name, "#ffd166", lit=i == 0, size=13)
    out += label(65, wy + 200, "CHANGES", 13)
    out += small_button(14, wy + 210, 49, 30, "NOW", "#9fe9d9", lit=True, size=12) + small_button(67, wy + 210, 49, 30, "BAR", "#9fe9d9", size=12)
    out += small_button(14, wy + 290, 102, 52, "PLAY", "#7be08f", lit=True, size=17)
    rx0 = W - 120
    out += label(rx0 + 55, wy + 40, "STYLE", 15)
    for i, name in enumerate(["LO-FI", "HOUSE", "BOOM BAP", "BREAKS"]):
        out += small_button(rx0 + 4, wy + 52 + i * 40, 102, 32, name, "#9fd0ff", lit=i == 1, size=12)
    out += small_button(rx0 + 4, wy + 220, 102, 34, "KIT: CLUB", "#c7b08a", size=12)
    out += sk.button(rx0 + 12, wy + 292, 86, 52, "WIPE\nDRUMS", sk.WIPE_RED, lit=True, size=13, glow=0.6)
    # The hands: one flat on TAK, holding it; a fingertip on BUSY.
    tx, ty = places[1]
    out += sk.hand(tx - 94, ty + 36, [], palm=29, rest=4, arm_angle=14)
    out += sk.hand(770, 770, [(cx + 30, cy + 28)], palm=30, rest=3, bend=0.18)
    # A little pot with hands off: every blob awake, all eight drums.
    mx, my = 128, 896
    out += text(mx, 790, "HANDS OFF", 20, INK, 900, spacing=1.2)
    out += text(mx, 814, "WRITES ALL 8 DRUMS", 15, kit.TEAL, 900, spacing=0.6)
    out += mini_pot(mx, my, 74, None)

    ring = sk.polar(cx, cy, R * 0.835, 14 * 22.5)
    callouts = [
        (1, 4, 18),
        (2, 852, 124),
        (3, 744, 30),
        (4, tx - 70, ty - 72),
        (5, cx + 72, cy - 62),
        (6, 714, 458),
        (7, ring[0] - 38, ring[1] - 14),
        (8, 65, wy - 12),
    ]
    return out, W, H, callouts + [(5, lx + 4, ly + 4), (8, W - 65, wy - 12)]


BOP_POT_ITEMS = [
    ("INTO DRUM MACHINE", "What the pot is plugged into, lit in its colour. SEND flashes each time the pot writes."),
    ("THE CABLE", "To the drum machine by the sofa. Plug it into another one and the name changes with it."),
    ("TWO LAMPS", "AS SENT, or CHANGED ON DRUM MACHINE once a hit was changed there by hand."),
    ("AWAKE MEANS WRITTEN", "Hands off, all four blobs are awake: BUSY writes all 8 drums. Hold one and only it stays awake, ringed in white."),
    ("BUSY", "Turn it to write. The lip screen says what the turn writes: ALL 8 DRUMS, or TAK: SNARE AND CLAP."),
    ("A SLAP", "Mutes a blob's drums on the drum machine, or brings them back. It writes nothing."),
    ("THE RINGS", "The drum machine's own hits, read live, a ring a blob. A hit added there by hand is orange, and its blob says BY HAND."),
    ("THE WINGS", "STYLE, KIT, FEEL, PLAY as today: KIT and FEEL set the drum machine's. WIPE empties it."),
]


# 2. The Lug ---------------------------------------------------------------

# A BOUNCE line: (step, semitones over the bar's root, length in steps).
BOUNCE = [(0, 0, 2), (3, 12, 1), (4, 0, 2), (8, 7, 2), (10, 12, 1), (12, 0, 2), (15, -1, 1)]
LUG_BARS = [("Am", 45), ("F", 41), ("C", 48), ("G", 43)]


def bass_lane(x, y, w, h, colour, pattern=BOUNCE, bars=LUG_BARS, hand=(1, 2), outline=True, ghost=False, step=5, outline_label="NEXT GROOVE WRITES ALL 4 BARS", solid=True) -> str:
    """SYNTH 1's bass line as dashes of light, a bar a block, the song's chord over each.
    `ghost` draws a line not sent yet as outlines; `solid` False leaves what is in SYNTH 1 out."""
    out = ""
    bw = w / len(bars)
    low, high = 38, 62
    ruler = 34
    span = h - ruler - 26
    for b, (name, root) in enumerate(bars):
        bx = x + b * bw
        out += rect(bx + 3, y, bw - 6, ruler, 7, fill=CHORD[name])
        out += text(bx + bw / 2, y + ruler * 0.74, name, ruler * 0.62, "#15131a", 900)
        if b:
            out += line(bx, y + ruler + 4, bx, y + h, "#ffffff", 1, opacity=0.14)
        for k, (st, iv, ln) in enumerate(pattern):
            p = root + iv
            nx = bx + 5 + st * (bw - 10) / 16
            ny = y + h - 12 - (p - low) * span / (high - low)
            nw = max(8, ln * (bw - 10) / 16 - 2)
            by_hand = hand is not None and (b, k) == hand and not ghost
            c = HAND if by_hand else colour
            if by_hand:
                ny -= 2 * span / (high - low)
            if ghost:
                out += rect(nx - 2, ny - 8, nw + 4, 16, 8, fill="#ffffff", opacity=0.3)
                out += rect(nx - 2, ny - 8, nw + 4, 16, 8, fill="none", stroke="#ffffff", sw=3)
            elif solid:
                playing = b == 0 and st <= step < st + ln
                if by_hand:
                    out += rect(nx - 4, ny - 10, nw + 8, 20, 10, fill=HAND, opacity=0.5, filter_=D.blur(4, keep=False))
                out += rect(nx, ny - 6, nw, 12, 6, fill=lighten(c, 0.5) if playing else c)
    px = x + 5 + step * (bw - 10) / 16
    out += line(px, y + ruler + 4, px, y + h, "#ffffff", 2, opacity=0.55)
    if outline:
        out += rect(x - 5, y + ruler + 3, w + 10, h - ruler + 4, 8, fill="none", stroke="#ffffff", sw=2.5, opacity=0.9, extra=DASH)
        if outline_label:
            out += rect(x + w / 2 - 200, y + h - 9, 400, 30, 8, fill="#0b1115")
            out += text(x + w / 2, y + h + 13, outline_label, 18, "#ffffff", 900, spacing=0.8)
    return out


def groove_card(x, y, w, h, name, hits, lit, colour=GROOVE) -> str:
    """A GROOVE button that shows the rhythm it sends."""
    out = sk.button(x, y, w, h, "", colour, lit=lit, r=12)
    ink = darken(colour, 0.75) if lit else "#ffffff"
    out += text(x + w / 2, y + 30, name, 22, ink, 900, spacing=1)
    lane_y = y + h - 22
    for st, ln in hits:
        hx = x + 14 + st * (w - 28) / 16
        out += rect(hx, lane_y, max(6, ln * (w - 28) / 16 - 2), 9, 4.5, fill=ink, opacity=0.85)
    return out


GROOVES = [
    ("HOLD", [(0, 15)]),
    ("BOUNCE", [(0, 2), (3, 1), (4, 2), (8, 2), (10, 1), (12, 2), (15, 1)]),
    ("WALK", [(0, 3), (4, 3), (8, 3), (12, 3)]),
    ("OFFBEAT", [(2, 2), (6, 2), (10, 2), (14, 2)]),
]


def lug_body(W, H, colour) -> str:
    out = rect(-18, 22, W + 36, H - 4, 80, fill=D.linear([(0, lighten(colour, 0.1), 1), (1, darken(colour, 0.45), 1)]), filter_=D.shadow(10, 10, 0.6))
    out += rect(-18, 22, W + 36, H - 4, 80, fill=colour, opacity=0.25, filter_=D.blur(16, keep=False))
    out += sk.body(0, 40, W, H - 40, 62, top="#272c3b", bottom="#1a1d28", lip="#2c3550")
    return out


def lug_screen(sx, sy, sw, sh, colour, into, **lane) -> str:
    out = sk.screen(sx, sy, sw, sh, 12, tint="#0b1115")
    out += text(sx + 18, sy + 34, into, 24, lighten(colour, 0.3), 900, "start", spacing=1)
    out += text(sx + sw - 18, sy + 34, "BASS TRACK   LOOP   4 BARS", 18, kit.TEAL, 800, "end", spacing=0.8)
    out += bass_lane(sx + 22, sy + 52, sw - 44, sh - 86, colour, **lane)
    return out + sk.glass(sx, sy, sw, sh, 12)


def lug_grooves(gx, gy, lit=1, title="GROOVE: PRESS TO SEND") -> str:
    out = label(gx + 240, gy - 12, title, 18)
    for i, (name, hits) in enumerate(GROOVES):
        out += groove_card(gx + (i % 2) * 248, gy + (i // 2) * 92, 236, 80, name, hits, lit=i == lit)
    return out


def lug_plug(colour, into, lamp, x=674, y=76, sending=True) -> str:
    out = kit.plate(x, y, 288, 118, into, colour, sending=sending)
    lamps_svg, _ = kit.lamps(x, y + 140, 288, into, lamp, colour, size=18)
    return out + lamps_svg


def lug(plug_colour=SYNTH_1, into="SYNTH 1", lamp=2):
    W, H = 1000, 930
    out = ""
    out += kit.cable("M 905 60 C 905 10 960 -10 1010 -30", plug_colour, pulses=[(951, -8)])
    out += lug_body(W, H, plug_colour)
    out += sk.lamp(W / 2, 400, 520, 360)
    out += lug_screen(46, 86, 600, 290, plug_colour, into)
    out += lug_plug(plug_colour, into, lamp)
    out += kit.jack(905, 60, plug_colour, 26)
    # The big knob: SYNTH 1's sound.
    kx, ky, kr = 236, 600, 116
    out += circle(kx, ky, kr * 1.5, fill=D.radial([(0, plug_colour, 0.32), (1, plug_colour, 0)]))
    out += sk.knob(kx, ky, kr, "", 0.55, plug_colour)
    for i, word in enumerate(["SUB", "ROUND", "PLUCK", "RUBBER", "GROWL"]):
        tx, ty = sk.polar(kx, ky, kr * 1.5, -135 + i * 67.5)
        out += text(tx, ty + 7, word, 21, lighten(plug_colour, 0.5) if i == 2 else DIM, 900, spacing=1.2)
    out += text(kx, ky + kr * 1.5 + 22, f"{into}'S SOUND", 19, INK, 900, spacing=1)
    # GROOVE cards and the note pads.
    gx = 478
    out += lug_grooves(gx, 418)
    py0 = 624
    out += label(gx + 240, py0 - 12, "NOTES OF THE CHORD", 18)
    names = ["A", "C", "E", "G", "A", "C", "G#", "B"]
    for i in range(8):
        x = gx + (i % 4) * 124
        y = py0 + (i // 4) * 84
        c = plug_colour if i < 6 else "#ffb347"
        out += sk.pad(x, y, 112, 72, c, 1.0 if i in (0, 4) else 0.55, r=10)
        out += text(x + 56, y + 46, names[i], 26, "#ffffff", 900, opacity=0.92)
    # The bottom row.
    by = 830
    out += small_button(46, by, 92, 50, "PLAY", "#7be08f", lit=True, size=16)
    out += small_button(148, by, 92, 50, "REC", "#e0525c", size=16)
    out += small_button(262, by, 50, 50, "-", BUTTON, size=24) + small_button(318, by, 50, 50, "+", BUTTON, size=24)
    out += text(315, by + 70, "OCTAVE", 13, DIM, 800, spacing=0.8)
    out += small_button(390, by, 96, 50, "PUMP", "#ff73bf", lit=True, size=16)
    out += sk.logo(560, by + 38, "LUG", "", plug_colour, 40)
    out += small_button(724, by, 76, 23, "MUTE", "#c45a6a", size=12) + small_button(724, by + 27, 76, 23, "SOLO", "#b9a24a", size=12)
    out += sk.button(812, by - 3, 124, 56, f"WIPE\n{into}", sk.WIPE_RED, lit=True, size=14, glow=0.6)
    callouts = [(1, 662, 70), (2, 858, 34), (3, 662, 236), (4, 34, 80), (5, 466, 410), (6, 96, 462), (7, 466, 618), (8, 34, 826)]
    return out, W, H, callouts


LUG_ITEMS = [
    ("INTO SYNTH 1", "What the Lug is plugged into, in SYNTH 1's blue; its bumper glows the same blue. SEND flashes on every write."),
    ("THE CABLE", "To SYNTH 1 at the window. Plug it into SYNTH 3 and the name and the bumper turn SYNTH 3's violet."),
    ("THREE LAMPS", "AS SENT. OLD CHORDS: the song's chords changed since. CHANGED ON SYNTH 1: you edited it there."),
    ("THE SCREEN", "SYNTH 1's notes, bar by bar, the song's chord over each bar. A note moved by hand on SYNTH 1 is orange. The dashed box is what the next press writes over."),
    ("GROOVE CARDS", "Each shows the rhythm it sends. Press one: that line goes into SYNTH 1, every bar, over what was there."),
    ("THE BIG KNOB", "SYNTH 1's sound, from SUB to GROWL. The notes stay as they are."),
    ("NOTE PADS", "The chord's notes. With REC (SYNTH 1's own, lit on both) a tap writes that one step."),
    ("THE BOTTOM ROW", "OCTAVE sends the line again an octave away; PUMP ducks SYNTH 1 under the kick; WIPE empties SYNTH 1."),
]


# 3. The Chord Bar ----------------------------------------------------------

# The seven chords in A minor, WARM (sevenths), and the voicing each would play now.
CHORD_BAR_CHORDS = [
    ("Am7", "HOME", "#ffcf5a", [45, 55, 60, 64, 67]),
    ("Bm7b5", "STRANGE", "#4de6bf", [47, 57, 62, 65, 69]),
    ("Cmaj7", "BRIGHT", "#b99cff", [48, 59, 64, 67, 71]),
    ("Dm7", "SAD", "#7fe07a", [50, 57, 60, 65, 69]),
    ("Em7", "DREAMY", "#ff7a3d", [52, 59, 62, 67, 71]),
    ("Fmaj7", "HOPEFUL", "#6aa8ff", [53, 57, 60, 64, 69]),
    ("G7", "RISING", "#f06bd8", [55, 59, 62, 65, 71]),
]


def spell(pitches: list[int]) -> str:
    return " ".join(kit.NOTE_NAMES[p % 12] for p in pitches)


def chord_cap(x, y, w, h, name, mood, number, colour, pitches, lit) -> str:
    """A chord button whose cap is a little screen: its name and its notes on keys."""
    out = sk.button(x, y, w, h, "", colour, lit=lit, r=14, glow=1.3)
    cx0, cy0, cw, ch = x + 7, y + 7, w - 14, 122
    out += rect(cx0, cy0, cw, ch, 8, fill="#0b1115", stroke="#000", sw=1.5)
    out += text(cx0 + cw / 2, cy0 + 27, name, 24, lighten(colour, 0.25), 900, spacing=0.5)
    out += kit.keyboard(cx0 + 5, cy0 + 38, cw - 10, 46, 53, 10, {p: colour for p in pitches if p >= 53})
    out += text(cx0 + cw / 2, cy0 + ch - 10, spell(pitches), 17, INK, 900, spacing=0.2)
    ink = darken(colour, 0.75) if lit else "#ffffff"
    out += text(x + w / 2, y + h - 30, str(number), 36, ink, 900, opacity=0.95)
    out += text(x + w / 2, y + h - 9, mood, 13, ink, 900, spacing=1, opacity=0.9)
    return out


def chord_column(x, y, w, h, name, colour, pitches, rhythm, hand=None, frame=False, playing=False) -> str:
    """A bar of SYNTH 2's chord part: the chord, its keys, its rhythm."""
    out = ""
    if frame:
        out += rect(x - 3, y - 3, w + 6, h + 6, 8, fill="none", stroke="#ffffff", sw=2.5, opacity=0.9)
    out += rect(x, y, w, 32, 6, fill=colour)
    out += text(x + w / 2, y + 24, name, 22, "#15131a", 900)
    lit = {p: colour for p in pitches}
    if hand is not None:
        lit[hand] = HAND
    out += kit.keyboard(x + 4, y + 44, w - 8, 92, 48, 15, lit)
    out += text(x + w / 2, y + 166, spell(pitches), 19, INK, 900, spacing=0.2)
    if hand is not None:
        out += text(x + w / 2, y + 190, f"+ {kit.NOTE_NAMES[hand % 12]} BY HAND", 15, HAND, 900, spacing=0.3)
    for st, ln in rhythm:
        rx = x + 4 + st * (w - 8) / 16
        out += rect(rx, y + h - 14, max(5, ln * (w - 8) / 16 - 2), 10, 5, fill=lighten(colour, 0.2) if playing else colour)
    return out


def chord_bar(lamp=2):
    W, H = 1000, 900
    c = SYNTH_2
    out = kit.cable("M 905 46 C 905 0 960 -14 1010 -34", c, pulses=[(953, -14)])
    out += sk.body(0, 40, W, H - 40, 30, top="#2b2d33", bottom="#1f2026", lip="#7d8a86")
    out += sk.lamp(W / 2, 360, 560, 340)
    # The screen: SYNTH 2's chord part, a bar a column.
    sx, sy, sw, sh = 26, 66, 640, 292
    out += sk.screen(sx, sy, sw, sh, 12, tint="#0b1115")
    out += text(sx + 16, sy + 30, "SYNTH 2", 22, lighten(c, 0.3), 900, "start", spacing=1)
    out += text(sx + sw - 16, sy + 30, "KEYS TRACK   LOOP   4 BARS   A MINOR", 16, kit.TEAL, 800, "end", spacing=0.6)
    lazy = [(0, 4), (6, 6)]
    bars = [
        ("Am7", CHORD["Am"], [57, 60, 64, 67], None),
        ("Fmaj7", CHORD["F"], [57, 60, 64, 65], 72),
        ("Cmaj7", CHORD["C"], [55, 59, 60, 64], None),
        ("G7", CHORD["G"], [55, 59, 62, 65], None),
    ]
    colw = (sw - 40) / 4
    for i, (name, col, pitches, hand) in enumerate(bars):
        cx0 = sx + 14 + i * (colw + 4)
        out += chord_column(cx0, sy + 46, colw - 4, sh - 58, name, col, pitches, lazy, hand, frame=i == 0, playing=i == 0)
    # REC: where the next chord struck goes.
    rx = sx + 14 + 2 * (colw + 4)
    out += rect(rx - 6, sy + 41, colw + 4, sh - 48, 9, fill="none", stroke="#ff5a64", sw=3.5, extra=DASH)
    out += rect(rx + 4, sy + sh - 62, colw - 16, 26, 6, fill="#3a0f14")
    out += text(rx + colw / 2 - 4, sy + sh - 43, "REC: NEXT CHORD", 14, "#ff9aa0", 900, spacing=0.3)
    out += sk.glass(sx, sy, sw, sh, 12)
    # The plug.
    out += kit.plate(686, 60, 290, 118, "SYNTH 2", c)
    lamps_svg, _ = kit.lamps(686, 200, 290, "SYNTH 2", lamp, c, size=18)
    out += lamps_svg
    out += kit.jack(905, 46, c, 26)
    # The seven chord buttons.
    bx0, bw, gap, by0, bh = 22, 128, 9.33, 384, 214
    for i, (name, mood, col, pitches) in enumerate(CHORD_BAR_CHORDS):
        out += chord_cap(bx0 + i * (bw + gap), by0, bw, bh, name, mood, i + 1, col, pitches, lit=i == 3)
    # The strum strip.
    sy2 = 622
    sw2 = W - 44
    out += rect(16, sy2 - 4, sw2 + 12, 30, 15, fill="#101015", stroke="#3a3542", sw=1.5)
    out += rect(22, sy2 + 2, sw2, 18, 9, fill=D.linear([(0, c, 0.08), (0.3, c, 0.5), (0.42, "#ffffff", 0.85), (0.55, c, 0.5), (1, c, 0.08)], 0, 0, 1, 0), filter_=D.blur(3))
    out += text(26, sy2 + 46, "STRUM: SWIPE", 14, INK, 900, "start", spacing=1)
    # RHYTHM, COLOUR, HIGH / LOW.
    ry = 700
    out += label(285, ry - 10, "RHYTHM", 15)
    for i, name in enumerate(["HOLD", "PULSE", "STABS", "LAZY TWO", "ROLL"]):
        out += small_button(22 + i * 106, ry, 98, 46, name, "#e7a14d", lit=i == 3, size=14)
    out += label(712, ry - 10, "COLOUR", 15)
    for i, name in enumerate(["PLAIN", "WARM", "LUSH", "FLOATY"]):
        out += small_button(566 + i * 74, ry, 68, 46, name, c, lit=i == 1, size=12)
    out += sk.knob(930, ry + 24, 24, "", 0.5, c)
    out += text(930, ry - 10, "HIGH / LOW", 13, INK, 900, spacing=0.4)
    # SOUND, PLAY, REC, the red button.
    by = 806
    out += label(190, by - 10, "SOUND ON SYNTH 2", 14)
    for i, name in enumerate(["FELT", "DUSTY", "VELVET", "PAD", "STAB", "ORGAN"]):
        out += small_button(22 + i * 64, by, 58, 40, name, BUTTON, lit=i == 1, size=11)
    out += small_button(420, by - 4, 92, 50, "PLAY", "#7be08f", lit=True, size=16)
    out += small_button(522, by - 4, 92, 50, "REC", "#e0525c", lit=True, size=16)
    out += sk.logo(636, by + 32, "CHORD BAR", "", c, 30)
    out += small_button(842, by - 4, 46, 23, "M", "#c45a6a", size=12) + small_button(842, by + 23, 46, 23, "S", "#b9a24a", size=12)
    out += sk.button(894, by - 6, 90, 54, "WIPE\nSYNTH 2", sk.WIPE_RED, lit=True, size=12, glow=0.6)
    # A hand slapping chord 4.
    out += sk.hand(bx0 + 3 * (bw + gap) + bw / 2, by0 + bh - 26, [], palm=36, rest=4)
    callouts = [(1, 674, 54), (2, 858, 22), (3, 674, 220), (4, 16, 380), (5, 14, 62), (6, 600, 776), (7, 16, 694), (8, 16, 800)]
    return out, W, H, callouts + [(6, rx + colw, sy + 214)]


CHORD_BAR_ITEMS = [
    ("INTO SYNTH 2", "What the Chord Bar is plugged into, in SYNTH 2's teal. SEND flashes on every write."),
    ("THE CABLE", "To SYNTH 2 at the window."),
    ("THREE LAMPS", "AS SENT, OLD CHORDS, or CHANGED ON SYNTH 2."),
    ("CHORD BUTTONS WITH KEYS", "Each cap is a little screen: the chord's name, and the very notes it will play lit on keys and spelled, voiced from the chord before. A slap plays it on SYNTH 2."),
    ("THE SCREEN", "SYNTH 2's chord part, a bar a column: the chord, its keys, its notes, its rhythm. A note added by hand on SYNTH 2 is orange."),
    ("REC", "Strike a chord: it becomes that bar's chord of the song and that bar of SYNTH 2. The red dashed bar is where the next one goes."),
    ("RHYTHM, COLOUR, HIGH / LOW, STRUM", "Each sends the whole chord part again in the new style, every bar, over what was there."),
    ("SOUND, PLAY, WIPE", "SOUND is SYNTH 2's sound. WIPE empties SYNTH 2."),
]


# 4. The Crank --------------------------------------------------------------

ROWS = 8  # R 3 5 7, two octaves
# What SYNTH 3 had before (a slower line, step and row), and what the punch writes (UP 1/8).
OLD_LINE = [(0, 5), (2, 3), (4, 6), (8, 7), (10, 4), (12, 6)]
NEW_LINE = [(s, (s // 2) % ROWS) for s in range(0, 16, 2)]


def paper_roll(x, y, w, h, colour, punch_at=1.55, hand=((3, 4), (3, 10)), punch_down=True) -> str:
    """SYNTH 3's loop as a paper roll going round two rollers: holes are notes."""
    out = ""
    bars = [("Am", CHORD["Am"]), ("F", CHORD["F"]), ("C", CHORD["C"]), ("G", CHORD["G"])]
    for rx in (x - 18, x + w + 18):
        out += rect(rx - 16, y - 12, 32, h + 24, 14, fill=D.linear([(0, "#c9a36b", 1), (0.5, "#f1d9a8", 1), (1, "#8a6436", 1)], 0, 0, 1, 0), stroke="#5b3a1e", sw=2)
    out += rect(x - 4, y + 6, w + 8, h, 4, fill="#000", opacity=0.35, filter_=D.blur(4, keep=False))
    out += rect(x - 4, y, w + 8, h, 4, fill="#f1e7cf", stroke="#b9a37a", sw=1.5)
    bw = w / 4
    top = 32
    for b, (name, col) in enumerate(bars):
        bx = x + b * bw
        out += rect(bx + 4, y + 5, bw - 8, top - 8, 5, fill=col)
        out += text(bx + bw / 2, y + 23, name, 17, "#15131a", 900)
        if b:
            out += line(bx, y + 4, bx, y + h - 4, "#a08a60", 1.5)
    rh = (h - top - 10) / ROWS
    cw = bw / 16
    for r in range(ROWS):
        ry = y + h - 8 - (r + 0.5) * rh
        out += line(x, ry, x + w, ry, "#ddd0b0", 1)
    for b in range(4):
        for s in range(16):
            fresh = b + s / 16 < punch_at
            for st, r in NEW_LINE if fresh else OLD_LINE:
                if st != s:
                    continue
                hx = x + b * bw + (s + 0.5) * cw
                hy = y + h - 8 - (r + 0.5) * rh
                by_hand = (b, s) in hand and not fresh
                c = HAND if by_hand else colour
                if fresh or by_hand:
                    out += rect(hx - cw * 0.8, hy - rh * 0.55, cw * 1.6, rh * 1.1, 6, fill=c, opacity=0.55, filter_=D.blur(3, keep=False))
                    out += rect(hx - cw * 0.55, hy - rh * 0.42, cw * 1.1, rh * 0.84, 4, fill=darken(c, 0.15), stroke="#2a1f17", sw=1.5)
                else:
                    out += rect(hx - cw * 0.55, hy - rh * 0.42, cw * 1.1, rh * 0.84, 4, fill="#6b5a44", stroke="#2a1f17", sw=1.5)
    # The punch: a brass head over the paper at the beat being turned.
    px = x + punch_at * bw
    if punch_down:
        out += rect(px - 7, y - 2, 14, h + 4, 6, fill=colour, opacity=0.35, filter_=D.blur(5, keep=False))
        out += rect(px - 2, y + top, 4, h - top, 2, fill="#ffffff", opacity=0.9)
    head_y = y - (36 if punch_down else 70)
    out += rect(px - 4, head_y - 30, 8, 34, 3, fill="#8a6436")
    out += rect(px - 40, head_y, 80, 40, 9, fill=D.linear([(0, "#ffe3a1", 1), (1, "#b78a3b", 1)]), stroke="#5b3a1e", sw=2.5, filter_=D.shadow(4, 3, 0.6))
    out += text(px, head_y + 26, "PUNCH", 15, "#3b2410", 900, spacing=0.8)
    return out


def crank(lamp=2):
    W, H = 1000, 900
    c = SYNTH_3
    out = kit.cable("M 700 72 C 700 10 760 -10 800 -40", c, pulses=[(722, 12)])
    # The box, its brass corners.
    wood = D.linear([(0, "#8a5a32", 1), (1, "#5a3519", 1)])
    out += rect(14, 50, 740, 840, 22, fill="#000", opacity=0.5, filter_=D.blur(12, keep=False))
    out += rect(10, 40, 740, 840, 22, fill=wood, stroke="#3d2410", sw=3)
    out += rect(26, 56, 708, 808, 16, fill=D.linear([(0, "#6e4626", 1), (1, "#4a2c14", 1)]))
    for qx, qy in [(10, 40), (710, 40), (10, 840), (710, 840)]:
        out += rect(qx, qy, 40, 40, 8, fill="#d9b36a", opacity=0.9)
    out += sk.lamp(380, 380, 440, 380)
    out += kit.jack(700, 72, c, 22)
    # The paper roll along the top, and the lamps under it.
    out += paper_roll(76, 126, 600, 214, c)
    lamps_svg, _ = kit.lamps(40, 366, 680, "SYNTH 3", lamp, c, size=16, gap=10, across=True)
    out += lamps_svg
    # The pin drum under glass, smaller now.
    gx, gy, gw, gh = 44, 432, 380, 120
    out += rect(gx, gy, gw, gh, 12, fill="#2a1a10", stroke="#d9b36a", sw=3)
    out += rect(gx + 26, gy + 22, gw - 52, gh - 44, 18, fill=D.linear([(0, "#e0a86a", 1), (0.5, "#f7d29a", 1), (1, "#a8692f", 1)]))
    for k in range(12):
        out += line(gx + 36 + k * 27, gy + 26, gx + 36 + k * 27, gy + gh - 26, "#8a5a2a", 1.5, opacity=0.6)
    for k in range(8):
        out += circle(gx + 56 + k * 38, gy + 36 + (k * 17) % 48, 5, fill=lighten(c, 0.3))
    out += rect(gx, gy, gw, gh, 12, fill="#ffffff", opacity=0.08)
    out += text(gx + gw / 2, gy + gh + 22, "PIN DRUM: WHAT TURNING PLAYS", 14, "#f1e7cf", 800, spacing=0.6)
    # RANGE and SOUND beside it.
    out += text(590, 436, "RANGE", 15, "#f1e7cf", 900, spacing=1)
    for i in range(3):
        out += small_button(474 + i * 82, 448, 72, 38, str(i + 1), "#d9b36a", lit=i == 1, size=16)
    out += text(590, 512, "SOUND ON SYNTH 3", 14, "#f1e7cf", 900, spacing=0.6)
    for i, name in enumerate(["MUSIC BOX", "PLUCK", "GLASS", "SYNTH"]):
        out += small_button(474 + (i % 2) * 124, 524 + (i // 2) * 44, 116, 38, name, BUTTON, lit=i == 2, size=13)
    # SHAPE, RATE, GATE, SWING, PLAY, REC, the card, the red button.
    out += text(106, 600, "SHAPE", 15, "#f1e7cf", 900, spacing=1)
    for i, name in enumerate(["UP", "DOWN", "UP-DOWN", "BOUNCE", "DICE", "PINS"]):
        out += small_button(42, 612 + i * 38, 128, 32, name, "#d9b36a", lit=i == 0, size=13)
    out += text(400, 630, "RATE", 15, "#f1e7cf", 900, spacing=1)
    for i, name in enumerate(["1/4", "1/8", "1/8T", "1/16", "1/16T"]):
        out += small_button(196 + i * 84, 642, 76, 38, name, "#d9b36a", lit=i == 1, size=14)
    out += sk.knob(240, 742, 26, "GATE", 0.4, c, cap="dark", label_size=13)
    out += sk.knob(330, 742, 26, "SWING", 0.2, c, cap="dark", label_size=13)
    out += small_button(400, 718, 100, 50, "PLAY", "#7be08f", lit=True, size=16)
    out += small_button(512, 718, 100, 50, "REC", "#e0525c", lit=True, size=16)
    out += text(562, 788, "SYNTH 3's REC: PUNCH DOWN", 12, "#ffb3b8", 900, spacing=0.3)
    out += rect(196, 802, 420, 52, 10, fill="#d9b36a")
    out += rect(204, 808, 404, 40, 6, fill="#f6ecd2")
    out += text(406, 835, "GLASS PLUCK   UP   1/8   2 OCT", 16, "#3b2410", 900, spacing=0.6)
    out += sk.button(630, 800, 104, 56, "WIPE\nSYNTH 3", sk.WIPE_RED, lit=True, size=13, glow=0.6)
    out += small_button(630, 732, 50, 26, "M", "#c45a6a", size=11) + small_button(684, 732, 50, 26, "S", "#b9a24a", size=11)
    # The plug's name, beside the box.
    out += kit.plate(770, 40, 226, 116, "SYNTH 3", c)
    # The crank on its round table, a hand turning it.
    tx, ty = 880, 560
    out += circle(tx + 3, ty + 8, 104, fill="#000", opacity=0.5, filter_=D.blur(8, keep=False))
    out += circle(tx, ty, 100, fill=D.radial([(0, "#e8c27a", 1), (1, "#9a6a2a", 1)], cx=0.4, cy=0.35), stroke="#5b3a1e", sw=3)
    out += circle(tx, ty, 74, fill="none", stroke="#5b3a1e", sw=2, opacity=0.6)
    hx, hy = sk.polar(tx, ty, 74, 50)
    out += line(tx, ty, hx, hy, "#5b3a1e", 18) + line(tx, ty, hx, hy, "#d9b36a", 12)
    out += circle(tx, ty, 16, fill="#d9b36a", stroke="#5b3a1e", sw=2)
    out += circle(hx, hy, 18, fill=D.radial([(0, "#c07a3a", 1), (1, "#6a3a12", 1)], cx=0.4, cy=0.35), stroke="#3d2410", sw=2)
    out += sk.hand(hx + 6, hy + 40, [(hx, hy)], palm=32, rest=3, bend=0.1)
    out += text(tx, ty - 120, "TURN", 20, INK, 900, spacing=2)
    px = 76 + 1.55 * 150
    callouts = [(1, 770, 158), (2, 736, 104), (3, 30, 360), (4, 790, 466), (5, 44, 120), (6, px + 60, 82), (7, 30, 600), (8, 466, 508)]
    return out, W, H, callouts


CRANK_ITEMS = [
    ("INTO SYNTH 3", "What the Crank is plugged into, in SYNTH 3's violet. SEND flashes as each beat is punched."),
    ("THE CABLE", "To SYNTH 3 at the window."),
    ("THREE LAMPS", "AS SENT, OLD CHORDS, or CHANGED ON SYNTH 3."),
    ("THE CRANK", "Turn it: the arpeggio plays on SYNTH 3, in place of its notes, while you turn."),
    ("THE PAPER ROLL", "SYNTH 3's loop going round, the song's chord over each bar. Holes lit violet were just punched, dark ones SYNTH 3 had, orange ones were changed there by hand."),
    ("THE PUNCH", "REC (SYNTH 3's own) drops it onto the paper: each beat you turn through is punched in, over what was there. Up, nothing is written."),
    ("SHAPE, RATE, RANGE, GATE, SWING, PINS", "What turning plays, as today."),
    ("SOUND, PLAY, WIPE", "SOUND is SYNTH 3's sound. WIPE empties SYNTH 3."),
]
