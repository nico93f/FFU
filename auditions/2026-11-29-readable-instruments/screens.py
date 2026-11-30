"""The synthesizer's big screen, SHAPE page, as proposed: full (the sound's
path down the left, two sections open on the right, large) and simple (the six
knobs of the simple face, each with its picture). Each function returns
(svg, width, height, callouts)."""

from __future__ import annotations

import kit
from kit import INK, SEC, circle, darken, lighten, line, rect, text

W = 1000
TEAL = kit.SYNTH_2


def tabs_row(y, simple: bool) -> str:
    """The row along the top of every page: the synthesizer, the pages, the
    face switch, the sound, BACK TO KEYS."""
    out = rect(14, y, 118, 40, 9, fill=TEAL)
    out += text(73, y + 27, "SYNTH 2", 19, "#0d2a24", 900, spacing=0.8)
    x = 144
    for name, k, on in (("NOTES", "N", False), ("SOUNDS", "M", False), ("SHAPE", "I", True)):
        out += kit.btn(x, y + 2, 96, 36, name, TEAL, lit=on, size=16, key=k)
        x += 106
    out += kit.face_switch(x + 8, y + 2, 170, 36, not simple, "#ffffff")
    x += 196
    sound = "Chord memory, warmer"
    out += text(x, y + 27, sound, kit.fit(sound, 19, W - 166 - x, False), lighten(TEAL, 0.3), 700, "start", spacing=0)
    out += kit.btn(W - 150, y + 2, 136, 36, "BACK TO KEYS", "#6b6478", size=14, key="ESC")
    return out


def screen_frame(h) -> str:
    out = rect(-10, -10, W + 20, h + 20, 22, fill="#0b0a0e", stroke="#3c3842", sw=3)
    out += rect(0, 0, W, h, 14, fill=kit.D.linear([(0, "#0f1418", 1), (1, "#0a0d10", 1)]))
    out += rect(-14, -14, W + 28, 6, 3, fill=TEAL, opacity=0.8)
    return out


PATH = [
    ("MAKE THE SOUND", [("OSC 1", "osc1", "SAW", True), ("OSC 2", "osc2", "SQUARE", True), ("FM, TINE, NOISE", "fm", "A LITTLE", True), ("WAVETABLE", "wave", "OFF", False)]),
    ("SHAPE IT", [("FILTER", "filter", "LOW 520 Hz", True), ("DRIVE", "drive", "OFF", False), ("AMP", "amp", "3 ms TO 300", True)]),
    ("MOVE IT", [("FILTER ENVELOPE", "fenv", "+2.8 oct", True), ("LFO", "lfo", "OFF", False), ("WAVE LFO", "wlfo", "OFF", False), ("WAVE ENVELOPE", "wenv", "OFF", False)]),
    ("FINISH IT", [("EFFECTS", "fx", "ECHO, SPACE", True)]),
]


def path_column(x, y, w, open_: set[str]) -> tuple[str, float]:
    """The sound's path: every section a tile in the order the sound goes
    through them, its name, what it does now, lit while it does something."""
    out = ""
    th = 31
    for group, tiles in PATH:
        out += text(x + 2, y + 14, group, 13, kit.DIM, 900, "start", spacing=1.2)
        y += 21
        for name, sec, value, on in tiles:
            c = SEC[sec]
            is_open = name in open_
            out += rect(x, y, w, th, 8, fill=kit.mix(c, "#0b0a0e", 0.72) if is_open else "#121117", stroke=c if is_open else ("#3a3642" if on else "#26232c"), sw=2.5 if is_open else 1.5)
            out += rect(x, y, 8, th, 4, fill=c if on else "#3a3642")
            ns = kit.fit(name, 15, w * 0.56)
            out += text(x + 16, y + 21, name, ns, INK if on else "#6d6778", 900, "start", spacing=0.4)
            vs = kit.fit(value, 13, w * 0.36, False)
            out += text(x + w - 10, y + 21, value, vs, lighten(c, 0.3) if on else "#55505e", 800, "end", spacing=0.3)
            y += th + 5
        y += 3
    return out, y


def open_section(x, y, w, h, title, sec, knobs, picture: str, buttons=None, hover=None) -> str:
    """A section open, large: its picture and its knobs, each with its strip."""
    c = SEC[sec]
    out, top = kit.plate(x, y, w, h, title, c, size=18)
    pic_w = w * 0.42
    out += picture
    bx = x + 14
    if buttons:
        bw = (pic_w - 4 * 6) / len(buttons)
        for i, (name, on) in enumerate(buttons):
            out += kit.btn(bx + i * (bw + 6), top + 12, bw, 30, name, c, lit=on, size=13)
    kx = x + 14 + pic_w + 16
    kw = x + w - 12 - kx
    per = 3 if len(knobs) > 4 else len(knobs)
    pitch = kw / per
    rows = (len(knobs) + per - 1) // per
    rh = (h - (top - y) - 12) / rows
    for i, (name, value, frac) in enumerate(knobs):
        r, cc = divmod(i, per)
        cx = kx + pitch * (cc + 0.5)
        part, _ = kit.sknob(cx, top + 10 + r * rh, pitch - 10, name, value, c, frac, r=20, sh=44, lit=(name == hover), name_size=15, value_size=17)
        out += part
    return out


def shape_full():
    h = 708
    out = screen_frame(h)
    out += tabs_row(12, simple=False)
    out += kit.info_strip(14, 62, W - 28, 92, "CUTOFF", "520 Hz", "How bright the sound is. Lower: darker, rounder. Higher: brighter, more buzz.", SEC["filter"], "", "DRAG UP OR DOWN, OR THE WHEEL.  SHIFT: FINE.  DOUBLE CLICK: BACK TO WHERE IT STARTS.")
    col, bottom = path_column(14, 166, 236, {"FILTER", "FILTER ENVELOPE"})
    out += col
    assert bottom < h, f"the path runs off the screen: {bottom}"
    x = 264
    w = W - 14 - x
    fh = 300
    pic = kit.filter_pic(x + 14, 166 + 32 + 54, w * 0.42, 190, SEC["filter"], cut=0.42, res=0.32)
    out += open_section(
        x,
        166,
        w,
        fh,
        "FILTER",
        "filter",
        [("CUTOFF", "520 Hz", 0.42), ("RESONANCE", "32%", 0.32), ("TYPE", "LOW PASS", 0.0), ("ENVELOPE", "+2.8 oct", 0.7), ("KEY TRACK", "50%", 0.5), ("SLOPE", "12 dB", 0.0)],
        pic,
        [("LOW", True), ("HIGH", False), ("BAND", False), ("NOTCH", False), ("VOWEL", False)],
        hover="CUTOFF",
    )
    ey = 166 + fh + 12
    eh = h - 14 - ey
    pic = kit.env_pic(x + 14, ey + 32 + 12, w * 0.42, eh - 32 - 26, SEC["fenv"], a=0.02, d=0.3, s=0.05, r=0.3)
    out += open_section(x, ey, w, eh, "FILTER ENVELOPE", "fenv", [("ATTACK", "1 ms", 0.02), ("DECAY", "200 ms", 0.3), ("SUSTAIN", "5%", 0.05), ("RELEASE", "300 ms", 0.3)], pic)
    # The pointer on CUTOFF.
    kx = x + 14 + w * 0.42 + 16
    pitch = (x + w - 12 - kx) / 3
    out += kit.pointer(kx + pitch * 0.5 + 4, 166 + 32 + 10 + 44 + 10 + 25 + 2)
    callouts = [(1, W - 24, 70), (2, 257, 262), (3, x + w - 26, 162), (4, 652, 4)]
    return out, W, h, callouts


def shape_simple():
    h = 660
    out = screen_frame(h)
    out += tabs_row(12, simple=True)
    out += kit.info_strip(14, 62, W - 28, 92, "TAIL", "300 ms", "How long a note goes on after the key is let go. On the full face: AMP RELEASE.", SEC["amp"], "", "DRAG UP OR DOWN, OR THE WHEEL.  SHIFT: FINE.  DOUBLE CLICK: BACK TO WHERE IT STARTS.")
    six = [
        ("BRIGHT", "520 Hz", "FILTER CUTOFF", "filter", 0.42, lambda x, y, w, hh, c: kit.filter_pic(x, y, w, hh, c, cut=0.42, res=0.32)),
        ("FADE IN", "3 ms", "AMP ATTACK", "amp", 0.05, lambda x, y, w, hh, c: kit.env_pic(x, y, w, hh, c, a=0.05, d=0.3, s=0.55, r=0.3, lit="a")),
        ("TAIL", "300 ms", "AMP RELEASE", "amp", 0.35, lambda x, y, w, hh, c: kit.env_pic(x, y, w, hh, c, a=0.05, d=0.3, s=0.55, r=0.3, lit="r")),
        ("GRIT", "0%", "DRIVE", "drive", 0.0, lambda x, y, w, hh, c: kit.drive_pic(x, y, w, hh, c, amount=0.0)),
        ("ECHO", "30%", "ECHO", "fx", 0.3, lambda x, y, w, hh, c: kit.echo_pic(x, y, w, hh, c)),
        ("SPACE", "40%", "REVERB", "fx", 0.4, lambda x, y, w, hh, c: kit.space_pic(x, y, w, hh, c)),
    ]
    tw = (W - 28 - 2 * 12) / 3
    th = (h - 168 - 14 - 12) / 2
    for i, (name, value, sub, sec, frac, pic) in enumerate(six):
        r, cc = divmod(i, 3)
        x = 14 + cc * (tw + 12)
        y = 168 + r * (th + 12)
        c = SEC[sec]
        p, top = kit.plate(x, y, tw, th, name, c, size=22)
        out += p
        out += pic(x + 12, top + 12, tw * 0.52, th - (top - y) - 24, c)
        kcx = x + tw * 0.52 + 12 + (tw * 0.48 - 24) / 2 + 6
        out += kit.strip(kcx - 58, top + 10, 116, 40, sub, value, c, lit=(name == "TAIL"), name_size=12, value_size=19)
        if name == "TAIL":
            out += kit.hover_ring(kcx, top + 104, 44)
        out += kit.sk.knob(kcx, top + 104, 32, value=frac, color=c)
    out += kit.pointer(14 + 2 * (tw + 12) + tw * 0.52 + 12 + (tw * 0.48 - 24) / 2 + 12, 168 + 44 + 104 + 4)
    callouts = [(1, W - 24, 70), (2, 652, 4), (3, 14 + tw - 26, 166)]
    return out, W, h, callouts
