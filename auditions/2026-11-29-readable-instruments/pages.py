"""The pages, in the order to show them. Each is a function that returns the
SVG of one phone-sized picture."""

from __future__ import annotations

import faces
import kit
import pictures
import screens
import words
from kit import INK, rect, text

PAGE_W = 1080


def today_block(y, href, caption, colour, w=1000, h=563) -> tuple[str, float]:
    out = kit.image(40, y, w, h, href)
    out += kit.tag(54, y + 14, "TODAY", "#f3eff8", 22)
    body, bottom = kit.para(44, y + h + 44, caption, 25, 992, "#cfc9d9", 500, 1.32)
    return out + body, bottom + 10


def drawing(y, draw, label, colour) -> tuple[str, float]:
    out = kit.tag(40, y, label, colour, 22)
    y += 62
    svg, dw, dh, callouts = draw()
    scale = 1000 / dw
    out += kit.sk.group(svg, transform=f"translate(40 {y}) scale({scale:.4f})")
    for n, cx, cy in callouts:
        out += kit.num(40 + cx * scale, y + cy * scale, n)
    return out, y + dh * scale + 30


def instrument_page(title, sub, colour, today, caption, draw, label, items, idea=None) -> str:
    body = kit.header(title, sub, colour)
    y = 168
    if idea:
        part, y = kit.para(44, y + 20, idea, 29, 992, INK, 600, 1.3)
        body += part
        y += 34
    if today:
        part, y = today_block(y, today, caption, colour)
        body += part
        y += 26
    part, y = drawing(y, draw, label, colour)
    body += part
    part, y = kit.legend(y, items, colour)
    body += part
    return kit.page(PAGE_W, int(y + 20), body)


def synth_full() -> str:
    return instrument_page(
        "SYNTHESIZER",
        "THE FULL FACE, SQUARE ON",
        kit.SYNTH_2,
        "today/synth.jpg",
        words.SYNTH_TODAY,
        faces.synth_full,
        "PROPOSED: THE FULL FACE",
        words.SYNTH_FULL_ITEMS,
    )


def synth_simple() -> str:
    return instrument_page(
        "SYNTHESIZER",
        "THE SIMPLE FACE",
        kit.SYNTH_2,
        None,
        "",
        faces.synth_simple,
        "PROPOSED: THE SIMPLE FACE",
        words.SYNTH_SIMPLE_ITEMS,
        idea=words.SYNTH_SIMPLE_IDEA,
    )


def shape_page() -> str:
    body = kit.header("THE SHAPE PAGE", "THE SYNTHESIZER'S BIG SCREEN", kit.SYNTH_2)
    part, y = today_block(168, "today/shape.jpg", words.SHAPE_TODAY, kit.SYNTH_2)
    body += part
    part, y = drawing(y + 26, screens.shape_full, "PROPOSED: FULL, BY THE SOUND'S PATH", kit.SYNTH_2)
    body += part
    part, y = kit.legend(y, words.SHAPE_FULL_ITEMS, kit.SYNTH_2)
    body += part
    part, y = drawing(y + 20, screens.shape_simple, "PROPOSED: SIMPLE", kit.SYNTH_2)
    body += part
    part, y = kit.legend(y, words.SHAPE_SIMPLE_ITEMS, kit.SYNTH_2, first=5)
    body += part
    return kit.page(PAGE_W, int(y + 20), body)


def drums_full() -> str:
    return instrument_page(
        "DRUM MACHINE",
        "THE FULL FACE, SQUARE ON",
        kit.DRUMS,
        "today/drums.jpg",
        words.DRUMS_TODAY,
        faces.drums_full,
        "PROPOSED: THE FULL FACE",
        words.DRUMS_FULL_ITEMS,
    )


def drums_simple() -> str:
    return instrument_page(
        "DRUM MACHINE",
        "THE SIMPLE FACE",
        kit.DRUMS,
        None,
        "",
        faces.drums_simple,
        "PROPOSED: THE SIMPLE FACE",
        words.DRUMS_SIMPLE_ITEMS,
        idea=words.DRUMS_SIMPLE_IDEA,
    )


def place(svg_w_h, x, y, width) -> tuple[str, float]:
    """A drawing (svg, w, h, callouts) put at (x, y), scaled to `width`."""
    svg, dw, dh, callouts = svg_w_h
    scale = width / dw
    out = kit.sk.group(svg, transform=f"translate({x} {y}) scale({scale:.4f})")
    for n, cx, cy in callouts:
        out += kit.num(x + cx * scale, y + cy * scale, n)
    return out, y + dh * scale


def cover() -> str:
    body = kit.header("INSTRUMENTS ANYONE CAN READ", "THE PROPOSAL IN ONE PAGE", "#ffffff")
    part, y = kit.para(44, 196, words.USER_WORDS, 27, 992, "#cfc9d9", 500, 1.32)
    body += part
    y += 56
    pics = [
        lambda: pictures.side_view(False),
        lambda: _cover_labels(),
        lambda: _cover_pointer(),
        lambda: _cover_switch(),
    ]
    for i, ((title, what), pic) in enumerate(zip(words.COVER_BLOCKS, pics), 1):
        part, bottom_pic = place(pic(), 40, y, 330)
        body += part
        body += kit.num(400, y + 22, i, 24)
        body += text(440, y + 33, title, 30, INK, 900, "start", spacing=1)
        part, bottom = kit.para(400, y + 82, what, 26, 640, "#d2ccdc", 500, 1.3)
        body += part
        y = max(bottom_pic, bottom) + 50
    body += rect(24, y - 10, 1032, 4, 2, fill="#ffffff", opacity=0.35)
    y += 46
    body += text(44, y, "THREE CHOICES FOR YOU", 30, INK, 900, "start", spacing=1.2)
    y += 56
    for letter, what, page in words.COVER_CHOICES:
        body += rect(40, y - 34, 52, 46, 12, fill=kit.BADGE)
        body += text(66, y - 1, letter, 30, "#1a1720", 900, spacing=0)
        part, bottom = kit.para(112, y - 2, what, 27, 800, INK, 600, 1.3)
        body += part
        body += text(1040, y - 2, f"PAGE {page}", 22, kit.DIM, 900, "end", spacing=1)
        y = bottom + 42
    y += 10
    body += text(44, y, "THE PAGES", 24, kit.DIM, 900, "start", spacing=1.5)
    part, y = kit.para(44, y + 42, words.COVER_PAGES, 26, 992, "#cfc9d9", 500, 1.32)
    body += part
    return kit.page(PAGE_W, int(y + 40), body)


def _cover_labels():
    w, h = 470, 300
    out = rect(0, 0, w, h, 18, fill="#1d1b21", stroke="#3a3642", sw=2)
    p, top = kit.plate(16, 16, w - 32, h - 32, "KNOBS: FILTER", kit.SEC["filter"], size=22)
    out += p
    for i, (n, v, f) in enumerate((("CUTOFF", "520 Hz", 0.42), ("RESONANCE", "32%", 0.32))):
        part, _ = kit.sknob(16 + (w - 32) * (i + 0.5) / 2, top + 16, 196, n, v, kit.SEC["filter"], f, r=40, sh=70, name_size=24, value_size=27)
        out += part
    return out, w, h, []


def _cover_pointer():
    w, h = 470, 300
    out = rect(0, 0, w, h, 18, fill="#1d1b21", stroke="#3a3642", sw=2)
    out += rect(16, 16, w - 32, 92, 10, fill="#07080b", stroke=kit.SEC["filter"], sw=3)
    out += text(34, 56, "CUTOFF", 30, kit.lighten(kit.SEC["filter"], 0.3), 900, "start", spacing=1)
    out += text(176, 56, "520 Hz", 30, INK, 800, "start", spacing=0.5)
    out += text(34, 92, "How bright the sound is.", 21, "#d9d3e3", 600, "start", spacing=0)
    out += kit.filter_pic(w - 16 - 120, 140, 104, 130, kit.SEC["filter"], cut=0.42, res=0.32)
    part, _ = kit.sknob(140, 124, 190, "CUTOFF", "520 Hz", kit.SEC["filter"], 0.42, r=34, sh=56, name_size=22, value_size=24, lit=True)
    out += part
    out += kit.pointer(146, 124 + 56 + 10 + 43 + 4, 1.3)
    return out, w, h, []


def _cover_switch():
    w, h = 470, 300
    out = rect(0, 0, w, h, 18, fill="#1d1b21", stroke="#3a3642", sw=2)
    out += kit.face_switch(65, 24, 340, 64, False, "#ffffff")
    out += pictures.mini_face(16, 112, 210, 170, "SIMPLE", kit.SYNTH_2, False, switch=False)
    out += pictures.mini_face(244, 112, 210, 170, "FULL", kit.SYNTH_2, True, switch=False)
    return out, w, h, []


def camera() -> str:
    body = kit.header("THE CAMERA", "SQUARE ON, THE FACE FILLING THE SCREEN", "#ffffff")
    y = 168
    part, y = today_block(y, "today/synth-wide.jpg", words.CAMERA_TODAY_SYNTH, "#ffffff", h=419)
    body += part
    part, y = today_block(y + 20, "today/drums-wide.jpg", words.CAMERA_TODAY_DRUMS, "#ffffff", h=419)
    body += part
    y += 30
    body += kit.tag(40, y, "FROM THE SIDE", "#ffffff", 22)
    y += 62
    part, b1 = place(pictures.side_view(True), 40, y, 485)
    body += part
    part, b2 = place(pictures.side_view(False), 555, y, 485)
    body += part
    y = max(b1, b2) + 40
    part, y = drawing(y, pictures.frames, "PROPOSED: THE FACE FILLS THE SCREEN", kit.SYNTH_2)
    body += part
    part, y = drawing(y, pictures.zoomed, "PROPOSED: ZOOM ON A SECTION", kit.SEC["filter"])
    body += part
    part, y = kit.legend(y, words.CAMERA_ITEMS, "#ffffff")
    body += part
    return kit.page(PAGE_W, int(y + 20), body)


def pointer() -> str:
    body = kit.header("WHAT THE POINTER SHOWS", "ON EVERY PART OF EVERY INSTRUMENT", "#ffffff")
    part, y = kit.para(44, 196, words.POINTER_IDEA, 29, 992, INK, 600, 1.3)
    body += part
    y += 40
    part, y = drawing(y, pictures.anatomy, "THE POINTER ON CUTOFF", kit.SEC["filter"])
    body += part
    part, y = kit.legend(y, words.POINTER_ITEMS, kit.SEC["filter"])
    body += part
    y += 20
    body += kit.tag(40, y, "FOUR MORE", "#ffffff", 22)
    y += 62
    for ex in pictures.EXAMPLES:
        part, y = place(pictures.example(*ex), 40, y, 1000)
        body += part
        y += 18
    return kit.page(PAGE_W, int(y + 30), body)


def choice(letter: str, draws) -> str:
    c = words.CHOICES[letter]
    body = kit.header(f"CHOICE {letter}", c["sub"], kit.BADGE)
    part, y = kit.para(44, 196, c["intro"], 29, 992, "#cfc9d9", 500, 1.3)
    body += part
    y += 50
    for i, ((name, good, costs), draw) in enumerate(zip(c["ways"], draws), 1):
        body += kit.num(66, y, i, 26)
        body += text(108, y + 12, name, 34, INK, 900, "start", spacing=1)
        if i == c["pick"]:
            body += kit.tag(1040 - kit.width_of("MY PICK", 20) - 24, y - 18, "MY PICK", kit.GOOD, 20)
        y += 50
        part, y = place(draw(), 40, y, 1000)
        body += part
        y += 50
        part, y = kit.good_costs(y, good, costs)
        body += part
        y += 70
    body += rect(24, y - 30, 1032, 4, 2, fill=kit.GOOD, opacity=0.5)
    body += text(44, y + 14, "MY PICK", 25, kit.GOOD, 900, "start", spacing=2)
    part, y = kit.para(196, y + 14, c["why"], 28, 840, INK, 600, 1.3)
    body += part
    return kit.page(PAGE_W, int(y + 50), body)


def choice_a() -> str:
    return choice("A", [lambda: pictures.choice_switches(False), lambda: pictures.choice_switches(True)])


def choice_b() -> str:
    return choice("B", [lambda: pictures.choice_words(True), lambda: pictures.choice_words(False)])


def choice_c() -> str:
    return choice("C", [lambda: pictures.choice_knobs(False), lambda: pictures.choice_knobs(True)])


def lug_page() -> str:
    return instrument_page(
        "LUG",
        "AN EASY MACHINE, SET OUT BY THE SAME RULES",
        kit.SYNTH_1,
        "today/lug.jpg",
        words.LUG_TODAY,
        faces.lug,
        "PROPOSED: ONE FACE, SQUARE ON",
        words.LUG_ITEMS,
        idea=words.LUG_IDEA,
    )


PAGES = [
    ("01-the-proposal-in-one-page", cover),
    ("02-camera-square-on", camera),
    ("03-synth-today-and-full-face", synth_full),
    ("04-synth-simple-face", synth_simple),
    ("05-synth-shape-page", shape_page),
    ("06-drum-machine-today-and-full-face", drums_full),
    ("07-drum-machine-simple-face", drums_simple),
    ("08-lug-one-face", lug_page),
    ("09-what-the-pointer-shows", pointer),
    ("10-choice-a-one-switch-or-one-each", choice_a),
    ("11-choice-b-words-on-the-instrument-or-by-the-pointer", choice_b),
    ("12-choice-c-real-knobs-or-macros", choice_c),
]
