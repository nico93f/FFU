"""The proposed faces, square on: the synthesizer and the drum machine, each
full and simple, and the synthesizer's SHAPE page.

Every function returns (svg, width, height, callouts): the drawing in its own
space, and where its numbered callouts go. Every real instrument has the same
places for the same things: the info strip along the top, the cartridge at the
top left, the face switch at the top right, the loop at the bottom left and the
track's own buttons at the bottom right.
"""

from __future__ import annotations

import kit
from kit import INK, SEC, D, circle, darken, lighten, line, mix, rect, text

W = 1000

FILTER_LINE = "How bright the sound is. Lower: darker, rounder. Higher: brighter, more buzz."
HOW_KNOB = "DRAG UP OR DOWN, OR THE WHEEL.  SHIFT: FINE.  DOUBLE CLICK: BACK TO WHERE IT STARTS."


def corner(x, y, w, n):
    """A callout at the right end of a plate's name strip."""
    return (n, x + w - 26, y - 2)


# Parts every real instrument shares ------------------------------------------


def info_cutoff(y=16, name="CUTOFF", value="520 Hz", line_=FILTER_LINE, colour=SEC["filter"]) -> str:
    pic = kit.filter_pic(W - 16 - 150 - 12, y + 12, 150, 66, colour, cut=0.42, res=0.32)
    return kit.info_strip(16, y, W - 32, 92, name, value, line_, colour, pic, HOW_KNOB)


def cartridge(x, y, w, h, colour, name="Chord memory") -> str:
    out, top = kit.plate(x, y, w, h, "CARTRIDGE", SEC["cart"])
    # The slot's mouth, a cartridge standing in it.
    mx = x + 14
    mw = w - 28
    cy = top + 12
    out += rect(mx + 12, cy, mw - 24, 44, 6, fill=D.linear([(0, lighten(colour, 0.15), 1), (1, darken(colour, 0.3), 1)]), stroke=darken(colour, 0.5), sw=1.5)
    out += rect(mx + 18, cy + 6, mw - 36, 24, 3, fill="#f4f1ea")
    out += text(x + w / 2, cy + 23, name, kit.fit(name, 12, mw - 44), "#2a2630", 800, spacing=0.1)
    out += rect(mx, cy + 40, mw, 16, 6, fill="#0b0a0d", stroke="#3d3844", sw=1.5)
    out += rect(mx + 8, cy + 45, mw - 16, 6, 3, fill=colour, opacity=0.9, filter_=D.blur(3))
    out += kit.btn(x + 14, y + h - 46, w - 28, 34, "WRITE", "#c4505c", size=17)
    return out


def face_plate(x, y, w, h, full: bool, colour, extra: str = "") -> str:
    out, top = kit.plate(x, y, w, h, "FACE", "#ffffff")
    out += kit.face_switch(x + 12, top + 14, w - 24, 44, full, colour)
    if extra:
        out += text(x + w / 2, top + 84, extra, kit.fit(extra, 15, w - 20), kit.DIM, 800, spacing=0.8)
    return out


def track_plate(x, y, w, h, what: str) -> str:
    out, top = kit.plate(x, y, w, h, "THIS TRACK", SEC["track"])
    bw = (w - 36) / 2
    out += kit.btn(x + 12, top + 12, bw, 28, "MUTE", "#c44d4d", size=14)
    out += kit.btn(x + 24 + bw, top + 12, bw, 28, "SOLO", "#b8952e", size=14)
    wy = top + 12 + 28 + 14
    out += kit.btn(x + 12, wy, w - 24, y + h - 12 - wy, what, kit.RED, lit=True, size=15, key="0")
    return out


def bar_buttons(x, y, w, h, count=8, lit=2, length=4, colour="#4de6bf", rows=2) -> str:
    per = count // rows
    bw = (w - (per - 1) * 6) / per
    bh = (h - (rows - 1) * 6) / rows
    out = ""
    for i in range(count):
        r, c = divmod(i, per)
        bx = x + c * (bw + 6)
        by = y + r * (bh + 6)
        inside = i < length
        out += kit.btn(bx, by, bw, bh, str(i + 1), colour if inside else "#4a4652", lit=(i == lit), size=16)
    return out


def loop_plate(x, y, w, h, length=4, lit=2, colour="#4de6bf", bars=False) -> str:
    """PLAY, REC and LENGTH, the same on every real instrument; on a simple face
    the bars beside them in one row."""
    out, top = kit.plate(x, y, w, h, f"LOOP: {length} BARS", SEC["loop"])
    bx = x + 12
    by = top + 18
    bh = h - (top - y) - 30
    out += kit.btn(bx, by, 80, bh, "PLAY", "#3fbf6a", lit=True, size=18, key="SPACE")
    bx += 90
    out += kit.btn(bx, by, 72, bh, "REC", "#d94a55", size=18, key="R")
    bx += 82
    out += kit.btn(bx, by, 92, bh, "LENGTH", "#b04aa8", size=17, key="B")
    bx += 104
    if bars:
        out += text(bx, top + 14, f"PLAYING BAR {lit + 1}", 13, kit.DIM, 900, "start", spacing=0.8)
        out += bar_buttons(bx, by + 4, x + w - 12 - bx, bh - 8, 8, lit, length, colour, rows=1)
    return out


def bars_row(x, y, w, h, length, lit, shown, colour, extra: list[tuple[str, str, str, bool]]) -> str:
    """Which bar the pads show: eight bar buttons, then CLEAR, FOLLOW..."""
    ew = 0
    for label, _, _, _ in extra:
        ew += 78 if len(label) > 5 else 66
    out = bar_buttons(x, y, w - ew - 10, h, 8, shown, length, colour, rows=1)
    ex = x + w - ew
    for label, c, k, on in extra:
        bw = 70 if len(label) > 5 else 58
        out += kit.btn(ex, y, bw, h, label, c, lit=on, size=14, key=k)
        ex += bw + 8
    return out


def synth_screen(x, y, w, h, big=False) -> str:
    out = kit.glass(x, y, w, h, 10)
    chip = "SYNTH 2"
    cs = 24 if big else 20
    cw = kit.width_of(chip, cs) + 20
    out += rect(x + 12, y + 12, cw, cs * 1.45, 7, fill=kit.SYNTH_2)
    out += text(x + 12 + cw / 2, y + 12 + cs * 1.06, chip, cs, "#0d2a24", 900, spacing=0.8)
    sound = "Chord memory, warmer"
    ss = kit.fit(sound, 24 if big else 21, w - cw - 40, False)
    out += text(x + cw + 26, y + 12 + cs * 1.06, sound, ss, lighten(kit.SYNTH_2, 0.3), 700, "start", spacing=0)
    out += text(x + 14, y + 12 + cs * 1.45 + 30, "SECTION LOOP", 17, INK, 900, "start", spacing=0.8)
    out += text(x + w - 14, y + 12 + cs * 1.45 + 30, "BAR 3 OF 4", 17, INK, 900, "end", spacing=0.8)
    out += text(x + w / 2, y + 12 + cs * 1.45 + 30, "A MINOR", 17, kit.DIM, 800, spacing=0.8)
    # The loop's notes: four bars of chords.
    gy = y + 12 + cs * 1.45 + 44
    gh = y + h - 12 - gy
    if gh > 18:
        bw = (w - 28) / 4
        chords = [(0.7, 0.45, 0.2), (0.6, 0.4, 0.15), (0.55, 0.35, 0.1), (0.65, 0.5, 0.25)]
        for b, notes in enumerate(chords):
            bx = x + 14 + b * bw
            out += rect(bx + 2, gy, bw - 4, gh, 3, fill="#0e171a" if b != 2 else "#173029")
            for k in range(2):
                for v in notes:
                    ny = gy + gh * (1 - v) - 3
                    out += rect(bx + 6 + k * (bw - 8) / 2, ny, (bw - 8) / 2 - 6, 5, 2, fill=kit.SYNTH_2, opacity=0.9)
        out += line(x + 14 + 2.4 * bw, gy - 2, x + 14 + 2.4 * bw, gy + gh + 2, "#ffffff", 2)
    return out


def big_screen_plate(x, y, w, h) -> str:
    out, top = kit.plate(x, y, w, h, "BIG SCREEN", kit.SYNTH_2)
    bh = (y + h - top - 12 - 2 * 8) / 3
    for i, (name, k) in enumerate((("NOTES", "N"), ("SOUNDS", "M"), ("SHAPE", "I"))):
        out += kit.btn(x + 12, top + 8 + i * (bh + 8), w - 24, bh - 2, name, kit.SYNTH_2, size=16, key=k)
    return out


# The synthesizer --------------------------------------------------------------


def synth_full():
    h = 898
    out = kit.face(W, h, kit.SYNTH_2)
    out += info_cutoff()
    # The top row.
    y1, h1 = 120, 150
    out += cartridge(16, y1, 150, h1, kit.SYNTH_2)
    out += synth_screen(184, y1 + 6, 432, h1 - 12)
    out += big_screen_plate(634, y1, 166, h1)
    out += face_plate(812, y1, 172, h1, True, "#ffffff", "KEYS TRACK")
    # The middle row: the sound, the knobs, playing the keys.
    y2, h2 = 284, 300
    p, top = kit.plate(16, y2, 162, h2, "SOUND", SEC["sound"])
    out += p
    out += kit.strip(28, top + 12, 138, 62, "CHORDS", "Chord memory", SEC["sound"], name_size=14, value_size=17)
    out += kit.btn(28, top + 90, 64, 38, "BACK", "#6b6478", size=15, key="[")
    out += kit.btn(102, top + 90, 64, 38, "NEXT", "#6b6478", size=15, key="]")
    out += text(97, top + 160, "OCTAVE", 15, kit.DIM, 900, spacing=1)
    out += kit.btn(28, top + 172, 64, 38, "DOWN", "#6b6478", size=15, key="Z")
    out += kit.btn(102, top + 172, 64, 38, "UP", "#6b6478", size=15, key="X")
    # The eight knobs, paged: the page's name is the plate's.
    kx, kw = 190, 522
    p, top = kit.plate(kx, y2, kw, h2, "KNOBS: FILTER, PAGE 1 OF 11", SEC["filter"])
    out += p
    out += kit.btn(kx + kw - 128, y2 + 4, 56, 24, "BACK", "#6b6478", size=13, key=",")
    out += kit.btn(kx + kw - 66, y2 + 4, 56, 24, "NEXT", "#6b6478", size=13, key=".")
    knobs = [
        ("CUTOFF", "520 Hz", 0.42, True),
        ("RESONANCE", "32%", 0.32, False),
        ("TYPE", "LOW PASS", 0.0, False),
        ("SLOPE", "12 dB", 0.0, False),
        ("ENVELOPE", "+2.8 oct", 0.7, False),
        ("KEY TRACK", "50%", 0.5, False),
        ("", "", 0.0, False),
        ("", "", 0.0, False),
    ]
    pitch = kw / 4
    for i, (name, value, frac, lit) in enumerate(knobs):
        r, c = divmod(i, 4)
        cx = kx + pitch * (c + 0.5)
        ty = top + 12 + r * 128
        part, _ = kit.sknob(cx, ty, pitch - 14, name, value, SEC["filter"], frac, r=22, lit=lit, dim=not name)
        out += part
    cutoff = (kx + pitch * 0.5, top + 12 + 46 + 10 + 22 * 1.25)
    # Playing the keys.
    px, pw = 724, 260
    p, top = kit.plate(px, y2, pw, h2, "PLAYING THE KEYS", SEC["play"])
    out += p
    out += text(px + 14, top + 26, "CHORD", 15, kit.DIM, 900, "start", spacing=1)
    out += kit.keycap(px + 92, top + 21, "Q")
    cw = (pw - 24 - 16) / 3
    for i, name in enumerate(("TRIAD", "7TH", "9TH")):
        out += kit.btn(px + 12 + i * (cw + 8), top + 40, cw, 38, name, SEC["play"], lit=(i == 0), size=16)
    pitch = (pw - 12) / 3
    for i, (name, value, frac) in enumerate((("VELOCITY", "100", 0.78), ("HOLD", "1 STEP", 0.1), ("CHANCE", "100%", 1.0))):
        cx = px + 6 + pitch * (i + 0.5)
        part, _ = kit.sknob(cx, top + 100, pitch - 8, name, value, SEC["play"], frac, r=22, name_size=15, value_size=16)
        out += part
    # The bottom row: the loop, the steps and which bar they show, the track.
    y3, h3 = 598, 132
    out += loop_plate(16, y3, 290, h3)
    sx, sw = 318, 518
    p, top = kit.plate(sx, y3, sw, h3, "STEPS OF BAR 3", SEC["steps"])
    out += p
    out += bars_row(sx + 12, top + 8, sw - 24, 28, 4, 2, 2, kit.SYNTH_2, [("CLEAR", "#b8763c", "BKSP", False)])
    out += kit.pads(sx + 12, top + 50, sw - 24, 40, 16, on={0, 3, 6, 8, 11, 14}, colour=kit.SYNTH_2, playhead=6)
    out += track_plate(848, y3, 136, h3, "WIPE\nSYNTH 2")
    # The keys.
    out += kit.keys(24, 744, W - 48, 140, whites=19, first_letter=7, lit={9, 11})
    # The pointer on CUTOFF.
    out += kit.pointer(cutoff[0] + 4, cutoff[1] + 2)
    callouts = [
        (1, W - 22, 22),
        corner(16, 284, 162, 2),
        (3, kx + kw - 160, y2 + 16),
        corner(812, y1, 172, 4),
        corner(16, y3, 290, 5),
        corner(634, y1, 166, 6),
    ]
    return out, W, h, callouts


def synth_simple():
    h = 826
    out = kit.face(W, h, kit.SYNTH_2)
    out += kit.info_strip(
        16,
        16,
        W - 32,
        92,
        "BRIGHT",
        "520 Hz",
        "How bright the sound is. On the full face it is the filter's CUTOFF.",
        SEC["filter"],
        kit.filter_pic(W - 16 - 150 - 12, 28, 150, 66, SEC["filter"], cut=0.42, res=0.32),
        HOW_KNOB,
    )
    y1, h1 = 120, 150
    out += cartridge(16, y1, 150, h1, kit.SYNTH_2)
    out += synth_screen(184, y1 + 6, 432, h1 - 12, big=True)
    out += big_screen_plate(634, y1, 166, h1)
    out += face_plate(812, y1, 172, h1, False, "#ffffff")
    # The sound, and six big knobs.
    y2, h2 = 284, 268
    p, top = kit.plate(16, y2, 210, h2, "SOUND", SEC["sound"])
    out += p
    out += kit.strip(28, top + 12, 186, 92, "CHORDS", "Chord memory", SEC["sound"], name_size=17, value_size=22)
    out += kit.btn(28, top + 122, 88, 52, "BACK", "#6b6478", size=19, key="[")
    out += kit.btn(126, top + 122, 88, 52, "NEXT", "#6b6478", size=19, key="]")
    kx, kw = 238, 746
    p, top = kit.plate(kx, y2, kw, h2, "THE SOUND: SIX KNOBS", "#ffffff")
    out += p
    six = [
        ("BRIGHT", "520 Hz", 0.42, "filter", "FILTER CUTOFF", True),
        ("FADE IN", "3 ms", 0.05, "amp", "AMP ATTACK", False),
        ("TAIL", "300 ms", 0.35, "amp", "AMP RELEASE", False),
        ("GRIT", "0%", 0.0, "drive", "DRIVE", False),
        ("ECHO", "30%", 0.3, "fx", "ECHO", False),
        ("SPACE", "40%", 0.4, "fx", "REVERB", False),
    ]
    pitch = kw / 6
    for i, (name, value, frac, sec, sub, lit) in enumerate(six):
        cx = kx + pitch * (i + 0.5)
        part, _ = kit.sknob(cx, top + 16, pitch - 12, name, value, SEC[sec], frac, r=34, lit=lit, name_size=20, value_size=20, sh=58, sub=sub)
        out += part
    bright = (kx + pitch * 0.5, top + 16 + 58 + 10 + 34 * 1.25)
    # The loop and the track.
    y3, h3 = 566, 132
    out += loop_plate(16, y3, 818, h3, bars=True)
    out += track_plate(848, y3, 136, h3, "WIPE\nSYNTH 2")
    out += kit.keys(24, 712, W - 48, 100, whites=19, first_letter=7, lit={9, 11})
    out += kit.pointer(bright[0] + 6, bright[1] + 4)
    callouts = [(1, W - 22, 22), corner(812, y1, 172, 2), corner(kx, y2, kw, 3), corner(16, y2, 210, 4), corner(634, y1, 166, 5), corner(16, y3, 818, 6)]
    return out, W, h, callouts


# The drum machine ------------------------------------------------------------


def drum_screen(x, y, w, h) -> str:
    out = kit.glass(x, y, w, h, 10)
    kick = kit.DRUM_COLOURS[0][1]
    cw = kit.width_of("KICK", 22) + 22
    out += rect(x + 12, y + 12, cw, 32, 7, fill=kick)
    out += text(x + 12 + cw / 2, y + 35, "KICK", 22, "#2a0d08", 900, spacing=0.8)
    out += text(x + cw + 26, y + 35, "Club kick", 22, lighten(kick, 0.3), 700, "start", spacing=0)
    out += text(x + w - 14, y + 35, "124 BPM", 20, INK, 900, "end", spacing=0.5)
    out += text(x + 14, y + 70, "SECTION LOOP", 17, INK, 900, "start", spacing=0.8)
    out += text(x + w / 2, y + 70, "KIT: CLUB", 17, kit.DIM, 800, spacing=0.8)
    out += text(x + w - 14, y + 70, "BAR 1 OF 2", 17, INK, 900, "end", spacing=0.8)
    # The loop's two bars, a row a drum.
    gy = y + 84
    gh = y + h - 12 - gy
    if gh > 20:
        rows = 8
        rh = gh / rows
        for r in range(rows):
            name, c = kit.DRUM_COLOURS[7 - r]
            for s in range(32):
                hit = _beat(7 - r, s % 16)
                if hit:
                    out += rect(x + 14 + s * (w - 28) / 32 + 1, gy + r * rh + 1, (w - 28) / 32 - 2, rh - 2, 1, fill=c, opacity=0.95 if s < 16 else 0.45)
        out += line(x + 14 + (w - 28) * 0.18, gy - 2, x + 14 + (w - 28) * 0.18, gy + gh + 2, "#ffffff", 2)
    return out


def _beat(drum: int, step: int) -> float:
    """The house loop's beat, as the drum machine shows it today."""
    if drum == 0:
        return 1.0 if step % 4 == 0 else 0.0
    if drum == 2:
        return 1.0 if step in (4, 12) else 0.0
    if drum == 3:
        return 0.8 if step % 4 == 2 else 0.0
    if drum == 4:
        return 0.7 if step in (2, 10) else 0.0
    if drum == 6:
        return 0.6 if step % 2 == 1 and step not in (7, 15) else 0.0
    return 0.0


def drum_grid(x, y, w, rh, names_w=132, ms=True, hover=None, label_size=17) -> tuple[str, float]:
    """The eight rows: a drum's name (its pad, its key), M and S, sixteen steps."""
    out = ""
    keys = "ASDFGHJK"
    gx = x + names_w + (2 * 40 + 10 if ms else 0)
    for i in range(8):
        r = 7 - i  # the kick nearest the player, at the foot
        name, c = kit.DRUM_COLOURS[r]
        ry = y + i * rh
        out += kit.btn(x, ry + 3, names_w - 8, rh - 8, name, c, lit=(r == 0), size=label_size, key=keys[r])
        if ms:
            out += kit.btn(x + names_w, ry + 3, 36, rh - 8, "M", "#6b6478", size=15)
            out += kit.btn(x + names_w + 42, ry + 3, 36, rh - 8, "S", "#6b6478", size=15)
        on = {s for s in range(16) if _beat(r, s) > 0}
        level = {s: _beat(r, s) for s in on}
        out += kit.pads(gx, ry + 3, x + w - gx, rh - 8, 16, on, c, playhead=None, level=level)
    if hover is not None:
        hr, hs = hover
        i = 7 - hr
        gap = 8
        pw = (x + w - gx - gap * 3) / 16
        px = gx + hs * pw + (hs // 4) * gap
        out += rect(px - 2, y + i * rh - 1, pw + 4, rh, 8, fill="none", stroke="#ffffff", sw=3)
    return out, gx


def drums_full():
    h = 1126
    out = kit.face(W, h, kit.DRUMS)
    clap = kit.DRUM_COLOURS[2][1]
    out += kit.info_strip(
        16,
        16,
        W - 32,
        92,
        "CLAP, STEP 5",
        "a hit, 100",
        "Click: take it away. Drag up or down: louder or softer.",
        clap,
        kit.bars_pic(W - 16 - 150 - 12, 28, 150, 66, clap, [0, 0, 0, 0, 1.0, 0, 0, 0, 0, 0, 0, 0, 1.0, 0, 0, 0]),
        "CLICK, DRAG OR THE WHEEL.  SHIFT: ACCENT.  CTRL: GHOST.",
    )
    y1, h1 = 120, 172
    out += cartridge(16, y1, 150, h1, kit.DRUMS, "House drums")
    out += drum_screen(184, y1 + 6, 478, h1 - 12)
    out += face_plate(678, y1, 306, h1, True, "#ffffff", "DRUM MACHINE")
    # The drum chosen, the kit, playing live.
    y2, h2 = 306, 300
    dx, dw = 16, 560
    p, top = kit.plate(dx, y2, dw, h2, "THE DRUM: KICK, PAGE 1 OF 3", kit.DRUM_COLOURS[0][1])
    out += p
    out += kit.btn(dx + dw - 128, y2 + 4, 56, 24, "BACK", "#6b6478", size=13, key=",")
    out += kit.btn(dx + dw - 66, y2 + 4, 56, 24, "NEXT", "#6b6478", size=13, key=".")
    knobs = [
        ("SOUND", "Club kick", 0.3),
        ("LEVEL", "90%", 0.9),
        ("TUNE", "50 Hz", 0.35),
        ("DECAY", "450 ms", 0.45),
        ("DRIVE", "35%", 0.35),
        ("REVERB", "0%", 0.0),
        ("SWING", "0%", 0.0),
        ("FEEL", "ON BEAT", 0.5),
    ]
    pitch = dw / 4
    kick = kit.DRUM_COLOURS[0][1]
    for i, (name, value, frac) in enumerate(knobs):
        r, c = divmod(i, 4)
        part, _ = kit.sknob(dx + pitch * (c + 0.5), top + 12 + r * 128, pitch - 14, name, value, kick, frac, r=22)
        out += part
    kx, kw2 = 588, 396
    p, top = kit.plate(kx, y2, kw2, 140, "THE WHOLE KIT", SEC["kit"])
    out += p
    pitch = kw2 / 3
    for i, (name, value, frac) in enumerate((("KIT", "Club", 0.3), ("TEMPO", "124 BPM", 0.55), ("SWING", "0%", 0.0))):
        part, _ = kit.sknob(kx + pitch * (i + 0.5), top + 8, pitch - 12, name, value, SEC["kit"], frac, r=20, sh=42)
        out += part
    p, top = kit.plate(kx, y2 + 152, kw2, 148, "PLAYING LIVE", SEC["perform"])
    out += p
    out += kit.btn(kx + 12, top + 14, 96, 44, "ROLL", "#2f9a8a", size=18, key="Q")
    out += kit.hknob(kx + 122, top + 12, kw2 - 134, 48, "ROLL SPEED", "1/16", SEC["perform"], 0.5)
    out += kit.btn(kx + 12, top + 68, 96, 44, "FILL", "#d47a2a", size=18, key="ENTER")
    out += kit.hknob(kx + 122, top + 66, kw2 - 134, 48, "FILL LENGTH", "1 BEAT", SEC["perform"], 0.25)
    # The beat.
    y3 = 620
    p, top = kit.plate(16, y3, 768, 344, "THE BEAT: BAR 1 OF 2", SEC["steps"])
    out += p
    grid, gx = drum_grid(28, top + 10, 744, 37, names_w=118, hover=(2, 4))
    out += grid
    sx, sw = 796, 188
    p, top2 = kit.plate(sx, y3, sw, 222, "PADS SHOW", SEC["view"])
    out += p
    for i, (name, c) in enumerate((("VELOCITY", "#c46a32"), ("CHANCE", "#7a4ac4"), ("REPEAT", "#2f9a5a"), ("NUDGE", "#2f6ac4"))):
        out += kit.btn(sx + 12, top2 + 10 + i * 46, sw - 24, 38, name, c, size=16, key=str(i + 1))
    p, top3 = kit.plate(sx, y3 + 234, sw, 110, "HOW HARD", "#c7c2d2")
    out += p
    out += kit.btn(sx + 12, top3 + 18, 76, 38, "GHOST", "#3a5aa8", size=15, key="CTRL")
    out += kit.btn(sx + 100, top3 + 18, 76, 38, "ACCENT", "#8a8796", size=14, key="SHIFT")
    # The loop, which bar the pads show, the track.
    y4, h4 = 978, 132
    out += loop_plate(16, y4, 290, h4, length=2, lit=0, colour=kit.DRUMS)
    p, top4 = kit.plate(318, y4, 466, h4, "THE PADS SHOW BAR 1", SEC["steps"])
    out += p
    out += bars_row(330, top4 + 26, 442, 44, 2, 0, 0, kit.DRUMS, [("FOLLOW", "#3fae7a", "P", True), ("CLEAR", "#b8763c", "BKSP", False)])
    out += track_plate(796, y4, 188, h4, "WIPE DRUMS")
    # The pointer on the clap's fifth step.
    gap = 8
    pw = (28 + 744 - gx - gap * 3) / 16
    out += kit.pointer(gx + 4 * pw + pw * 0.55, top + 10 + 5 * 37 + 22)
    callouts = [(1, W - 22, 22), corner(678, y1, 306, 2), (3, dx + dw - 160, y2 + 16), corner(16, y3, 768, 4), corner(sx, y3, sw, 5), corner(16, y4, 290, 6)]
    return out, W, h, callouts


CHORD_COLOURS = [("Am", "#ffcf5a"), ("F", "#6aa8ff"), ("C", "#b99cff"), ("G", "#f06bd8")]
BOUNCE = [(0, 2), (3, 1), (4, 2), (8, 2), (10, 1), (12, 2), (15, 1)]
GROOVES = [
    ("HOLD", [(0, 15)]),
    ("BOUNCE", BOUNCE),
    ("WALK", [(0, 3), (4, 3), (8, 3), (12, 3)]),
    ("OFFBEAT", [(2, 2), (6, 2), (10, 2), (14, 2)]),
]


def notes_lane(x, y, w, h, colour) -> str:
    """SYNTH 1's bass line under the song's chords: four bars of BOUNCE, one
    note moved by hand (orange), the dashed box of what the next groove writes."""
    out = ""
    bw = w / 4
    for b, (name, c) in enumerate(CHORD_COLOURS):
        out += rect(x + b * bw + 2, y, bw - 4, 26, 5, fill=c)
        out += text(x + b * bw + bw / 2, y + 19, name, 17, "#1a1720", 900, spacing=0)
    ly = y + 34
    lh = h - 34 - 26
    roots = [0.55, 0.3, 0.75, 0.45]
    for b in range(4):
        out += line(x + b * bw, ly, x + b * bw, ly + lh, "#2a3036", 1.5)
        for step, length in BOUNCE:
            px = x + b * bw + 6 + step * (bw - 12) / 16
            octave = 0.0 if step in (0, 4, 8, 12) else 0.28
            py = ly + lh * (1 - min(0.92, roots[b] * 0.6 + octave))
            hand = b == 1 and step == 3
            out += rect(px, py, max(6, length * (bw - 12) / 16 - 3), 8, 3, fill="#ff9d45" if hand else colour)
    out += rect(x - 4, ly - 4, w + 8, lh + 8, 6, fill="none", stroke="#ffffff", sw=2, extra='stroke-dasharray="9 7"')
    out += text(x + w / 2, y + h - 6, "THE NEXT GROOVE WRITES ALL 4 BARS", 15, INK, 900, spacing=0.8)
    return out


def groove_card(x, y, w, h, name, hits, lit, hover=False) -> str:
    c = "#e7a14d"
    out = ""
    if hover:
        out += rect(x - 6, y - 6, w + 12, h + 12, 14, fill="none", stroke="#ffffff", sw=3)
    out += kit.sk.button(x, y, w, h, "", c, lit=lit, r=10)
    out += text(x + w / 2, y + 30, name, 20, "#3a2410" if lit else "#ffffff", 900, spacing=1)
    sw = (w - 28) / 16
    for step, length in hits:
        out += rect(x + 14 + step * sw, y + h - 20, max(6, length * sw - 3), 7, 3, fill="#3a2410" if lit else "#fff3df", opacity=0.9)
    return out


def lug():
    h = 916
    colour = kit.SYNTH_1
    out = kit.face(W, h, colour)
    out += kit.info_strip(
        16,
        16,
        W - 32,
        92,
        "BOUNCE",
        "a groove",
        "Sends a bouncing bass line into SYNTH 1, every bar, over what it had.",
        "#e7a14d",
        kit.bars_pic(W - 16 - 150 - 12, 28, 150, 66, "#e7a14d", [1, 0, 0, 0.6, 1, 0, 0, 0, 1, 0, 0.6, 0, 1, 0, 0, 0.6]),
        "CLICK: SEND IT.  TAKE BACK: PUTS BACK WHAT IT WROTE OVER.",
    )
    # SYNTH 1's notes, and what the Lug is plugged into.
    y1, h1 = 120, 250
    p, top = kit.plate(16, y1, 600, h1, "SYNTH 1'S NOTES", colour)
    out += p
    out += kit.glass(30, top + 12, 572, h1 - (top - y1) - 26, 8)
    out += notes_lane(44, top + 24, 544, h1 - (top - y1) - 48, colour)
    px, pw = 628, 356
    p, top = kit.plate(px, y1, pw, h1, "PLUGGED INTO", colour)
    out += p
    out += rect(px + 14, top + 12, pw - 28, 86, 12, fill="#0d0c10", stroke=colour, sw=3)
    out += rect(px + 8, top + 6, pw - 16, 98, 16, fill=colour, opacity=0.25, filter_=kit.D.blur(8, keep=False))
    out += text(px + 30, top + 40, "INTO", 19, lighten(colour, 0.3), 900, "start", spacing=2)
    out += text(px + 30, top + 84, "SYNTH 1", 40, lighten(colour, 0.35), 900, "start", spacing=1)
    out += kit.light(px + pw - 44, top + 34, colour, True, 8)
    out += text(px + pw - 62, top + 40, "SEND", 14, kit.DIM, 800, "end", spacing=1)
    for i, (name, c, on) in enumerate((("AS SENT", colour, False), ("OLD CHORDS", "#ffd84a", False), ("CHANGED ON SYNTH 1", "#ff9d45", True))):
        ly = top + 110 + i * 33
        out += rect(px + 14, ly, pw - 28, 28, 14, fill="#0d0c10", stroke=c if on else "#3a3542", sw=2.5)
        out += circle(px + 30, ly + 14, 6, fill=c if on else "#2c2932")
        out += text(px + 44, ly + 20, name, 16, lighten(c, 0.2) if on else "#6d6778", 900, "start", spacing=0.6)
    # The cable, out of the plate's top and off the face.
    cable = f"M{px + pw},{y1 + 78} C{W + 24},{y1 + 78} {W + 20},{y1 + 30} {W + 44},{y1 + 4}"
    out += kit.path(cable, stroke="#0b0a0d", sw=18)
    out += kit.path(cable, stroke=colour, sw=12, opacity=0.9)
    # SYNTH 1's sound: the big knob.
    y2, h2 = 384, 372
    p, top = kit.plate(16, y2, 420, h2, "SYNTH 1'S SOUND", colour)
    out += p
    kx, ky, kr = 226, top + 186, 96
    out += kit.sk.knob(kx, ky, kr, "", 0.55, colour)
    for i, word in enumerate(["SUB", "ROUND", "PLUCK", "RUBBER", "GROWL"]):
        tx, ty = kit.polar(kx, ky, kr * 1.55, -135 + i * 67.5)
        out += text(tx, ty + 8, word, 22, lighten(colour, 0.5) if i == 2 else kit.DIM, 900, spacing=1.2)
    # The grooves and TAKE BACK; the chord's notes.
    gx, gw = 448, 536
    p, top = kit.plate(gx, y2, gw, 196, "GROOVE: A CLICK SENDS IT", "#e7a14d")
    out += p
    groove_top = top
    cw = (gw - 36) / 2
    for i, (name, hits) in enumerate(GROOVES):
        out += groove_card(gx + 12 + (i % 2) * (cw + 12), top + 12 + (i // 2) * 72, cw, 60, name, hits, lit=(i == 1), hover=(i == 1))
    p, top2 = kit.plate(gx, y2 + 208, gw, h2 - 208, "NOTES OF THE CHORD", colour)
    out += p
    names = ["A", "C", "E", "G", "A", "C", "G#", "B"]
    pw2 = (gw - 24 - 3 * 10) / 4
    ph = (y2 + h2 - top2 - 12 - 10 - 10) / 2
    for i in range(8):
        x = gx + 12 + (i % 4) * (pw2 + 10)
        y = top2 + 10 + (i // 4) * (ph + 10)
        c = colour if i < 6 else "#ffb347"
        out += kit.sk.pad(x, y, pw2, ph, c, 1.0 if i in (0, 4) else 0.55, r=8)
        out += text(x + pw2 / 2, y + ph / 2 + 9, names[i], 25, "#ffffff", 900, opacity=0.95)
        out += kit.keycap(x + pw2 - 8, y - 2, "ASDFGHJK"[i])
    # The bottom row: the loop, the rest, this track.
    y3, h3 = 768, 132
    p, top = kit.plate(16, y3, 290, h3, "LOOP", SEC["loop"])
    out += p
    bh = h3 - (top - y3) - 30
    out += kit.btn(28, top + 18, 110, bh, "PLAY", "#3fbf6a", lit=True, size=18, key="SPACE")
    out += kit.btn(150, top + 18, 144, bh, "SYNTH 1 REC", "#d94a55", size=16, key="R")
    p, top = kit.plate(318, y3, 466, h3, "MORE", "#c7c2d2")
    out += p
    out += kit.btn(330, top + 18, 130, bh, "TAKE BACK", "#8f7ad8", size=16, key="CTRL Z")
    out += kit.btn(470, top + 18, 84, bh, "OCTAVE\nDOWN", "#6b6478", size=14, key="Z")
    out += kit.btn(564, top + 18, 84, bh, "OCTAVE\nUP", "#6b6478", size=14, key="X")
    out += kit.btn(658, top + 18, 114, bh, "PUMP", "#ff73bf", lit=True, size=17, key="P")
    out += track_plate(796, y3, 188, h3, "WIPE SYNTH 1")
    out += kit.pointer(gx + 12 + cw + 12 + cw * 0.62, groove_top + 12 + 22)
    callouts = [(1, W - 22, 22), corner(px, y1, pw, 2), corner(16, y1, 600, 3), corner(gx, y2, gw, 4), corner(16, y3, 290, 5), corner(318, y3, 466, 6)]
    return out, W, h, callouts


def drums_simple():
    h = 1104
    out = kit.face(W, h, kit.DRUMS)
    kick = kit.DRUM_COLOURS[0][1]
    out += kit.info_strip(
        16,
        16,
        W - 32,
        92,
        "TAIL",
        "450 ms",
        "How long the kick rings. On the full face it is the drum's DECAY.",
        kick,
        kit.env_pic(W - 16 - 150 - 12, 28, 150, 66, kick, a=0.02, d=0.5, s=0.0, r=0.1, lit="d"),
        HOW_KNOB,
    )
    y1, h1 = 120, 172
    out += cartridge(16, y1, 150, h1, kit.DRUMS, "House drums")
    out += drum_screen(184, y1 + 6, 478, h1 - 12)
    out += face_plate(678, y1, 306, h1, False, "#ffffff", "DRUM MACHINE")
    y2, h2 = 306, 218
    dx, dw = 16, 600
    p, top = kit.plate(dx, y2, dw, h2, "THE DRUM: KICK", kick)
    out += p
    top_knobs = top
    four = [("SOUND", "Club kick", 0.3, "SOUND", False), ("LOUD", "90%", 0.9, "LEVEL", False), ("PITCH", "50 Hz", 0.35, "TUNE", False), ("TAIL", "450 ms", 0.45, "DECAY", True)]
    pitch = dw / 4
    for i, (name, value, frac, sub, lit) in enumerate(four):
        part, _ = kit.sknob(dx + pitch * (i + 0.5), top + 10, pitch - 16, name, value, kick, frac, r=28, lit=lit, name_size=19, value_size=19, sh=52, sub=sub)
        out += part
    kx, kw2 = 628, 356
    p, top = kit.plate(kx, y2, kw2, h2, "THE WHOLE KIT", SEC["kit"])
    out += p
    pitch = kw2 / 3
    for i, (name, value, frac) in enumerate((("KIT", "Club", 0.3), ("TEMPO", "124 BPM", 0.55), ("SWING", "0%", 0.0))):
        part, _ = kit.sknob(kx + pitch * (i + 0.5), top + 10, pitch - 12, name, value, SEC["kit"], frac, r=28, sh=52, name_size=18, value_size=17)
        out += part
    y3 = 538
    p, top = kit.plate(16, y3, W - 32, 31 + 22 + 8 * 44, "THE BEAT: BAR 1 OF 2", SEC["steps"])
    out += p
    grid, gx = drum_grid(28, top + 10, W - 56, 44, names_w=160, label_size=21)
    out += grid
    y4 = y3 + 31 + 22 + 8 * 44 + 12
    out += loop_plate(16, y4, 818, 132, length=2, lit=0, colour=kit.DRUMS, bars=True)
    out += track_plate(848, y4, 136, 132, "WIPE\nDRUMS")
    out += kit.pointer(dx + 3.5 * 150 + 4, top_knobs + 10 + 52 + 10 + 28 * 1.25 + 4)
    callouts = [(1, W - 22, 22), corner(678, y1, 306, 2), corner(dx, y2, dw, 3), corner(kx, y2, kw2, 4), corner(16, y3, W - 32, 5), corner(16, y4, 818, 6)]
    return out, W, h, callouts
