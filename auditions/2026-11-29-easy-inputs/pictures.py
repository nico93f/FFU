"""The pictures that are not one machine: the studio with a machine cabled
to its synthesizer, and the two choices put to the user."""

from __future__ import annotations

import random

import kit
import machines
from kit import CHORD, D, DIM, DRUMS, HAND, INK, SYNTH_1, SYNTH_2, SYNTH_3, circle, darken, ellipse, lighten, line, mix, path, rect, sk, text

W = 1080

STUDIO_WORDS = (
    "Each easy machine starts cabled to its usual instrument: the Lug into SYNTH 1, the Chord Bar into SYNTH 2, "
    "the Crank into SYNTH 3, the Bop Pot into the drum machine. Light runs down the cable each time it writes. "
    "At the other end the instrument says who wrote into it. Carry the plug to SYNTH 3 and the Lug says "
    "INTO SYNTH 3 and glows violet."
)


# 5. The studio, from above ---------------------------------------------------

PPM = 78  # pixels a metre on the plan


def at(x: float, z: float, top: float) -> tuple[float, float]:
    """A place in the studio (its own space: x across, z from the hall in) on the plan."""
    return W / 2 + x * PPM, top + (z - 13.3) * PPM


def box(x, z, w, d, top, **kw) -> str:
    px, py = at(x - w / 2, z - d / 2, top)
    return rect(px, py, w * PPM, d * PPM, kw.pop("r", 8), **kw)


def plan_cable(points: list[tuple[float, float]], top: float, colour: str, lit: bool, pulses=()) -> str:
    pts = [at(x, z, top) for x, z in points]
    d = f"M {pts[0][0]:.1f} {pts[0][1]:.1f}"
    for i in range(1, len(pts) - 1):
        mx = (pts[i][0] + pts[i + 1][0]) / 2
        my = (pts[i][1] + pts[i + 1][1]) / 2
        d += f" Q {pts[i][0]:.1f} {pts[i][1]:.1f} {mx:.1f} {my:.1f}"
    d += f" L {pts[-1][0]:.1f} {pts[-1][1]:.1f}"
    if lit:
        return kit.cable(d, colour, True, 11, [at(x, z, top) for x, z in pulses])
    return sk.group(kit.cable(d, colour, True, 8), opacity=0.42)


def party_strip(y0: float, h: float) -> str:
    """The party seen through the glass: a band of guests."""
    out = rect(0, y0, W, h, 0, fill="#1b1430")
    rnd = random.Random(7)
    colours = ["#ff73bf", "#59e673", "#8cd9ff", "#ffbf40", "#d966ff", "#ff8c33", "#4de6bf"]
    for k in range(46):
        x = rnd.uniform(10, W - 10)
        y = rnd.uniform(y0 + 18, y0 + h - 14)
        r = rnd.uniform(9, 17)
        c = rnd.choice(colours)
        out += circle(x, y, r, fill=c, opacity=0.85)
        out += circle(x - r * 0.3, y - r * 0.2, r * 0.22, fill="#ffffff")
        out += circle(x + r * 0.3, y - r * 0.2, r * 0.22, fill="#ffffff")
    out += rect(0, y0, W, h, 0, fill=D.linear([(0, "#1b1430", 0.0), (1, "#120e1c", 0.7)]))
    out += rect(W / 2 - 220, y0 + h / 2 - 22, 440, 44, 22, fill="#120e1c", opacity=0.9)
    out += text(W / 2, y0 + h / 2 + 8, "THE PARTY, THROUGH THE GLASS", 20, "#ffffff", 900, spacing=2, opacity=0.85)
    return out


def studio_plan(top: float) -> tuple[str, float]:
    out = ""
    x0, y0 = at(-6.2, 13.3, top)
    x1, y1 = at(6.2, 23.8, top)
    out += rect(x0, y0, x1 - x0, y1 - y0, 10, fill=D.linear([(0, "#5a3a22", 1), (1, "#3e2616", 1)]))
    for k in range(1, 24):
        yy = y0 + k * (y1 - y0) / 24
        out += line(x0 + 4, yy, x1 - 4, yy, "#2a1a0e", 1.2, opacity=0.6)
    out += rect(x0, y0, x1 - x0, y1 - y0, 10, fill="none", stroke="#1a120c", sw=10)
    # The glass and the door along the front.
    for side in (-1, 1):
        ax, _ = at(side * 1.3, 13.3, top)
        bx, _ = at(side * 5.6, 13.3, top)
        out += rect(min(ax, bx), y0 - 6, abs(bx - ax), 12, 4, fill="#9fd8ff", opacity=0.8)
    dx, _ = at(-0.85, 13.3, top)
    out += path(f"M {dx:.1f} {y0:.1f} A {1.7 * PPM:.1f} {1.7 * PPM:.1f} 0 0 1 {dx + 1.2 * PPM:.1f} {y0 + 1.2 * PPM:.1f}", stroke="#c9a36b", sw=3, opacity=0.6)
    # The library along the side walls.
    for side in (-1, 1):
        for k in range(9):
            sx, sy = at(side * 5.95 - 0.15, 14.6 + k * 0.85, top)
            out += rect(sx, sy, 0.3 * PPM, 0.7 * PPM, 3, fill=["#ff73bf", "#59e673", "#8cd9ff", "#ffbf40", "#d966ff"][k % 5], opacity=0.55)
    # The synthesizers along the window.
    for i, (x, c, name) in enumerate([(-3.45, SYNTH_1, "SYNTH 1"), (-1.72, SYNTH_2, "SYNTH 2"), (1.72, SYNTH_3, "SYNTH 3")]):
        out += box(x, 15.2, 1.35, 0.5, top, fill="#17151c", stroke=c, sw=3 if i == 0 else 2)
        kx, ky = at(x - 0.6, 15.25, top)
        for k in range(16):
            out += rect(kx + k * 0.075 * PPM, ky, 0.065 * PPM, 0.18 * PPM, 1, fill="#e9e5ee")
        lx, ly = at(x, 15.75, top)
        out += text(lx, ly + 12, name, 22, lighten(c, 0.3), 900, spacing=1)
    # The drum machine beside the sofa.
    out += box(3.1, 17.5, 1.1, 0.7, top, fill="#17151c", stroke=DRUMS, sw=2)
    gx, gy = at(2.62, 17.25, top)
    for r in range(4):
        for k in range(8):
            out += rect(gx + k * 0.11 * PPM, gy + r * 0.11 * PPM, 0.09 * PPM, 0.09 * PPM, 1.5, fill=DRUMS if (k + r) % 3 == 0 else "#3a3540")
    lx, ly = at(3.1, 18.15, top)
    out += text(lx, ly + 8, "DRUM MACHINE", 17, lighten(DRUMS, 0.3), 900, spacing=0.8)
    # The master's table and the sofa; the book stand; the crate's table.
    out += box(0, 18.38, 1.2, 0.42, top, fill="#2b2833", stroke="#4a4552", sw=2, r=6)
    out += box(0, 19.25, 2.3, 0.85, top, fill="#6a2f5a", stroke="#3d1834", sw=3, r=20)
    sx, sy = at(0, 19.35, top)
    out += text(sx, sy + 7, "SOFA", 16, "#f3d6ea", 900, spacing=2, opacity=0.8)
    out += box(-3.0, 19.0, 0.5, 0.9, top, fill="#7a5532", stroke="#3d2410", sw=2, r=4)
    out += box(2.75, 19.9, 1.4, 0.7, top, fill="#5c3d24", stroke="#3d2410", sw=2, r=4)
    # The back row: the easy machines and the laptop.
    out += box(-4.5, 21.8, 1.06, 0.76, top, fill="#272c3b", stroke=SYNTH_1, sw=6, r=16)
    kx, ky = at(-4.72, 21.85, top)
    out += circle(kx, ky, 0.2 * PPM, fill="#f4ead8")
    out += box(-2.3, 21.8, 1.6, 0.5, top, fill="#2b2d33", stroke="#7d8a86", sw=2, r=6)
    for k in range(7):
        bx, by = at(-2.95 + k * 0.215, 21.85, top)
        out += rect(bx - 6, by - 6, 13, 13, 3, fill=machines.CHORD_BAR_CHORDS[k][2])
    out += box(0, 21.8, 0.9, 0.6, top, fill="#2b2833", stroke="#5a5566", sw=2, r=6)
    out += box(2.3, 21.8, 1.2, 0.8, top, fill="#7a4a24", stroke="#3d2410", sw=2, r=6)
    px, py = at(4.5, 21.8, top)
    out += circle(px, py, 0.6 * PPM, fill="#d2386e", stroke="#8a1d45", sw=3)
    out += circle(px, py, 0.45 * PPM, fill="#221d27")
    for k, (_, c, _, a, _) in enumerate(machines.BLOBS):
        bx, by = sk.polar(px, py, 0.22 * PPM, a)
        out += circle(bx, by, 0.1 * PPM, fill=c)
    for x, name, c in [(-4.5, "LUG", SYNTH_1), (-2.3, "CHORD BAR", INK), (0, "LAPTOP", DIM), (2.3, "CRANK", INK), (4.5, "BOP POT", "#ff8fb0")]:
        lx, ly = at(x, 22.75, top)
        out += text(lx, ly + 8, name, 19, c, 900, spacing=1)
    # The cables: the Lug's lit, the others there but quiet.
    out += plan_cable([(-2.3, 21.45), (-2.0, 20.6), (-1.6, 19.4), (-1.6, 17.6), (-2.1, 16.2), (-2.42, 15.2)], top, SYNTH_2, False)
    out += plan_cable([(2.3, 21.4), (1.95, 20.6), (1.55, 19.4), (1.5, 17.4), (1.1, 16.2), (1.02, 15.2)], top, SYNTH_3, False)
    out += plan_cable([(4.5, 21.15), (4.45, 20.0), (4.1, 18.6), (3.66, 17.6)], top, DRUMS, False)
    out += plan_cable([(-4.2, 21.42), (-4.95, 20.8), (-5.15, 19.0), (-5.0, 17.0), (-4.5, 15.6), (-4.15, 15.2)], top, SYNTH_1, True, pulses=[(-5.12, 19.6), (-4.98, 16.9)])
    for x, z, c in [(-4.15, 15.2, SYNTH_1), (-2.42, 15.2, SYNTH_2), (1.02, 15.2, SYNTH_3), (3.66, 17.6, DRUMS)]:
        jx, jy = at(x, z, top)
        out += circle(jx, jy, 9, fill="#d8d4de", stroke=c, sw=3)
    return out, y1


def callout_label(x, y, tx, ty, s, colour, anchor="start") -> str:
    out = line(x, y, tx, ty, colour, 3)
    out += circle(x, y, 7, fill=colour)
    w = kit.fits(s, 22, 0.7) + 28
    bx = tx if anchor == "start" else tx - w
    out += rect(bx, ty - 20, w, 40, 12, fill="#0d0c10", stroke=colour, sw=3)
    out += text(bx + w / 2, ty + 8, s, 22, lighten(colour, 0.3), 900, spacing=0.8)
    return out


def synth_end(x, y) -> str:
    """The left end of SYNTH 1, from above: its IN jack with the Lug's cable, the name that says where it comes from, and its screen."""
    out = rect(x, y, 470, 340, 22, fill="#17151c", stroke=SYNTH_1, sw=3)
    out += kit.cable(f"M {x - 64} {y + 110} C {x - 20} {y + 110} {x + 10} {y + 74} {x + 50} {y + 74}", SYNTH_1, pulses=[(x - 30, y + 104)])
    out += kit.jack(x + 50, y + 74, SYNTH_1, 22)
    out += kit.plate(x + 100, y + 22, 200, 100, "LUG", SYNTH_1, word="FROM", big=40, light="IN")
    out += text(x + 318, y + 62, "SYNTH 1", 26, lighten(SYNTH_1, 0.3), 900, "start", spacing=1)
    out += text(x + 318, y + 94, "BASS TRACK", 17, kit.TEAL, 800, "start", spacing=0.8)
    out += sk.screen(x + 24, y + 140, 422, 136, 10, tint="#0b1115")
    out += machines.bass_lane(x + 36, y + 150, 398, 118, SYNTH_1, hand=None, outline=False)
    for k in range(20):
        out += rect(x + 24 + k * 21.2, y + 290, 19, 40, 3, fill="#e9e5ee")
    return out


def studio_page() -> str:
    body = kit.header("THE LUG, CABLED TO SYNTH 1", "ONE MACHINE WIRED INTO ITS INSTRUMENT", SYNTH_1)
    y = 160
    body += party_strip(y, 92)
    plan, bottom = studio_plan(y + 100)
    body += plan
    lug_x, lug_y = machines_at(-4.5, 21.8, y + 100)
    syn_x, syn_y = machines_at(-3.45, 15.2, y + 100)
    body += callout_label(lug_x + 40, lug_y - 34, lug_x + 120, lug_y - 92, "LUG: INTO SYNTH 1", SYNTH_1)
    jack_x, jack_y = machines_at(-4.15, 15.2, y + 100)
    body += callout_label(jack_x + 8, jack_y + 8, syn_x - 20, syn_y + 130, "SYNTH 1: FROM LUG", SYNTH_1)
    y = bottom + 40
    body += text(40, y + 30, "AT THE LUG", 26, INK, 900, "start", spacing=1.5)
    body += text(560, y + 30, "AT SYNTH 1", 26, INK, 900, "start", spacing=1.5)
    y += 56
    # The Lug's corner: its plug, scaled down.
    lug_corner = kit.cable("M 300 40 C 300 -10 340 -30 380 -50", SYNTH_1, pulses=[(336, -26)])
    lug_corner += rect(-10, 20, 470, 340, 40, fill=SYNTH_1, opacity=0.9)
    lug_corner += rect(0, 30, 450, 320, 34, fill="#232838")
    lug_corner += kit.plate(30, 70, 288, 118, "SYNTH 1", SYNTH_1)
    lamps_svg, _ = kit.lamps(30, 210, 288, "SYNTH 1", 0, SYNTH_1, size=18)
    lug_corner += lamps_svg
    lug_corner += kit.jack(300, 40, SYNTH_1, 24)
    lug_corner += text(390, 150, "LUG", 34, SYNTH_1, 900, spacing=1.5)
    body += sk.group(lug_corner, transform=f"translate(40 {y + 30}) scale(1.0)")
    body += sk.group(synth_end(0, 0), transform=f"translate(570 {y + 30}) scale(1.0)")
    y += 30 + 360 + 20
    words, y = kit.para(40, y + 20, STUDIO_WORDS, 28, 1000, INK, 600, 1.32)
    body += words
    return kit.page(W, int(y + 40), body)


def machines_at(x, z, top):
    return at(x, z, top)


# 6. Choice A: where you read the notes ------------------------------------------


def lug_top(mirror: str, try_line: bool = False, send_lit: bool = True, lamp: int = 2, hand=(1, 2), outline_label: str = "NEXT GROOVE WRITES ALL 4 BARS") -> str:
    """The top of the Lug: its screen or its strip of lights, the plug, and the grooves."""
    c = SYNTH_1
    out = kit.cable("M 905 60 C 905 10 960 -10 1010 -30", c if send_lit else "#4a4552", lit=send_lit, pulses=[(951, -8)] if send_lit else [])
    out += rect(-18, 22, 1036, 560, 70, fill=D.linear([(0, lighten(c, 0.1), 1), (1, darken(c, 0.45), 1)]))
    out += sk.body(0, 40, 1000, 560, 56, top="#272c3b", bottom="#1a1d28", lip="#2c3550")
    out += sk.lamp(500, 300, 520, 300)
    if mirror == "screen":
        if try_line:
            out += sk.screen(46, 86, 600, 290, 12, tint="#0b1115")
            out += text(64, 120, "SYNTH 1", 24, lighten(c, 0.3), 900, "start", spacing=1)
            out += text(628, 120, "BASS TRACK   LOOP   4 BARS", 18, kit.TEAL, 800, "end", spacing=0.8)
            walk = [(0, 0, 3), (4, 12, 3), (8, 7, 3), (12, -1, 3)]
            out += sk.group(machines.bass_lane(68, 138, 556, 204, c, pattern=walk, hand=None, outline=False), opacity=0.55)
            out += machines.bass_lane(68, 138, 556, 204, c, ghost=True, outline_label="TRYING BOUNCE: HEARD, NOT SENT")
            out += sk.glass(46, 86, 600, 290, 12)
        else:
            out += machines.lug_screen(46, 86, 600, 290, c, "SYNTH 1", hand=hand, outline_label=outline_label)
    else:
        out += strip_of_lights(46, 86, 600, 290, c)
    out += machines.lug_plug(c, "SYNTH 1", lamp, sending=send_lit)
    out += kit.jack(905, 60, c, 26)
    out += machines.lug_grooves(478, 430)
    return out


def strip_of_lights(x, y, w, h, colour) -> str:
    """In place of the screen: the song's chords, a light a step of SYNTH 1's loop, and a line of words."""
    out = rect(x, y, w, h, 14, fill="#20242f", stroke="#363c4c", sw=2)
    steps = {st for st, _, _ in machines.BOUNCE}
    row_h = 46
    lw = (w - 130) / 16
    for b, (name, _) in enumerate(machines.LUG_BARS):
        ry = y + 16 + b * row_h
        out += rect(x + 14, ry + 5, 80, row_h - 10, 8, fill=CHORD[name])
        out += text(x + 54, ry + row_h / 2 + 8, name, 22, "#15131a", 900)
        for s in range(16):
            lx = x + 110 + (s + 0.5) * lw
            ly = ry + row_h / 2
            hand = b == 1 and s == 4
            playing = b == 0 and s == 4
            c = HAND if hand else colour
            out += circle(lx, ly, lw * 0.4, fill="#14161d", stroke="#3a3f50", sw=1.5)
            if s in steps or hand:
                out += circle(lx, ly, lw * 0.55, fill=c, opacity=0.45, filter_=D.blur(4, keep=False))
                out += circle(lx, ly, lw * 0.32, fill=lighten(c, 0.55) if playing else c)
    out += rect(x + 100, y + 12, w - 110, 4 * row_h + 8, 10, fill="none", stroke="#ffffff", sw=2.5, opacity=0.85, extra=machines.DASH)
    out += rect(x + 14, y + h - 74, w - 28, 60, 12, fill="#0b1115", stroke="#000", sw=1.5)
    out += text(x + w / 2, y + h - 33, "BOUNCE   OCTAVE 0", 28, kit.TEAL, 900, spacing=2)
    return out


def option(y: float, n: str, title: str, colour: str, drawing: str, dh: float, good: list[str], costs: list[str], scale: float = 0.9) -> tuple[str, float]:
    out = kit.num(66, y + 20, n, 28)
    out += text(110, y + 33, title, 40, INK, 900, "start", spacing=1)
    y += 76
    out += sk.group(drawing, transform=f"translate({(W - 1000 * scale) / 2} {y}) scale({scale})")
    y += dh * scale + 22
    for head, lines, c in (("GOOD", good, "#7be08f"), ("COSTS", costs, HAND)):
        out += text(44, y + 28, head, 24, c, 900, "start", spacing=2)
        for ln in lines:
            body, y2 = kit.para(170, y + 28, ln, 27, 870, INK, 500, 1.28)
            out += body
            y = y2 + 14
        y += 6
    return out, y


# The two choices put to the user: what each is, and each way's good and cost.
CHOICE_A = {
    "title": "WHERE YOU READ THE NOTES",
    "intro": "The same for all four machines; drawn on the Lug. Pages 1 to 4 are drawn with 1. Either way the Chord Bar keeps keys on its buttons.",
    "ways": [
        ("A SCREEN OF NOTES", "You see exactly what SYNTH 1 plays without walking to it: pitches, chords, what you changed by hand.", "One more screen on a toy. It says what SYNTH 1's piano roll already says."),
        ("LIGHTS, ONE A STEP", "Reads from across the room, stays a toy. A light a step: where SYNTH 1 has a note, orange where you changed it.", "No pitches on the machine: for the notes themselves you look at SYNTH 1."),
    ],
    "after": "",
}
CHOICE_B = {
    "title": "WHEN A PRESS WRITES",
    "intro": "The same for all four machines; drawn on the Lug, BOUNCE just pressed over a WALK line SYNTH 1 already had.",
    "ways": [
        ("EVERY PRESS SENDS", "As built today, and as Ableton's generators do with Auto on. One gesture: press BOUNCE, it is in SYNTH 1.", "A stray press writes over notes you placed by hand on the synthesizer. There is no undo."),
        ("TRY, THEN SEND", "Try freely; what you did by hand on SYNTH 1 is safe until you send. Sending is a moment: the big button, the cable lighting up. Ableton's Generate button.", "One more press. A try never sent is gone when you walk away."),
    ],
    "after": "A middle way: 1, with a TAKE BACK button that puts back what the last press wrote over.",
}


def choice_a() -> str:
    body = kit.header("CHOICE A", CHOICE_A["title"], "#ffd23f")
    y = 170
    part, y = kit.para(40, y + 10, CHOICE_A["intro"], 28, 1000, DIM, 600, 1.3)
    body += part
    y += 34
    for i, (mirror, (name, good, costs)) in enumerate(zip(("screen", "lights"), CHOICE_A["ways"])):
        part, y = option(y, str(i + 1), name, SYNTH_1, lug_top(mirror), 620, [good], [costs])
        body += part
        y += 40
    return kit.page(W, int(y - 10), body)


# 7. Choice B: when a press writes ---------------------------------------------------


def send_button(x, y, lit, r=80) -> str:
    """A big round SEND button: the try goes into the synthesizer."""
    c = SYNTH_1
    out = circle(x + 3, y + 8, r * 1.2, fill="#000", opacity=0.5, filter_=D.blur(8, keep=False))
    if lit:
        out += circle(x, y, r * 1.38, fill=c, opacity=0.4, filter_=D.blur(16, keep=False))
    out += circle(x, y, r * 1.2, fill="#14121a", stroke=c, sw=5)
    out += circle(x, y + 8, r, fill=darken("#ff5a3c", 0.4))
    out += circle(x, y, r, fill=D.radial([(0, "#ffb49a", 1), (0.6, "#ff5a3c", 1), (1, "#c22d14", 1)], cx=0.4, cy=0.35))
    out += text(x, y + r * 0.17, "SEND", r * 0.5, "#3a0c04", 900, spacing=2)
    return out


def choice_b() -> str:
    body = kit.header("CHOICE B", CHOICE_B["title"], "#ffd23f")
    y = 170
    part, y = kit.para(40, y + 10, CHOICE_B["intro"], 28, 1000, DIM, 600, 1.3)
    body += part
    y += 34
    (name1, good1, costs1), (name2, good2, costs2) = CHOICE_B["ways"]
    part, y = option(y, "1", name1, SYNTH_1, lug_top("screen", lamp=0, hand=None, outline_label="BOUNCE, SENT: SYNTH 1 PLAYS IT"), 620, [good1], [costs1])
    body += part
    y += 40
    drawing = lug_top("screen", try_line=True, send_lit=False, lamp=0)
    drawing += send_button(250, 492, True)
    drawing += rect(0, 620, 1000, 130, 30, fill="#1a1d28")
    drawing += text(500, 676, "BOUNCE is heard over SYNTH 1, in white outlines.", 28, INK, 800, spacing=0)
    drawing += text(500, 722, "Nothing is written until SEND.", 30, "#ffffff", 900, spacing=0.5)
    part, y = option(y, "2", name2, SYNTH_1, drawing, 750, [good2], [costs2])
    body += part
    y += 10
    part, y = kit.para(40, y + 20, CHOICE_B["after"], 28, 1000, "#ffd23f", 700, 1.3)
    body += part
    return kit.page(W, int(y + 30), body)


PAGES = [
    ("05-studio-lug-cabled-to-synth-1", studio_page),
    ("06-choice-a-screen-or-lights", choice_a),
    ("07-choice-b-every-press-or-send", choice_b),
]
