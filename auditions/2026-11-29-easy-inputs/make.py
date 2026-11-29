#!/usr/bin/env python3
"""Pictures for iteration 15's package F, the design pass: the four easy
machines redesigned as inputs plugged into the real instruments.

    python3 auditions/2026-11-29-easy-inputs/make.py          the SVGs and PNGs
    python3 auditions/2026-11-29-easy-inputs/make.py --today  first, the screenshots of today's machines cropped into today/

The screenshots come from tools/shot.sh runs kept in .shots/f-design/ (the
commands are in designs.md). Every picture is written here as an SVG and a
PNG (rsvg-convert), sized for a phone: 1080 pixels wide, portrait.
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import kit  # noqa: E402
import machines  # noqa: E402
import pictures  # noqa: E402
import words  # noqa: E402
from kit import sk  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))

# The machine as it is today: a screenshot from the game and where to crop it.
TODAY = {
    "bop-pot": ("pot", "1000x620+140+100"),
    "lug": ("lug", "740x470+270+150"),
    "chord-bar": ("chord_bar", "1240x560+20+120"),
    "crank": ("crank", "900x500+150+160"),
}

IDEAS = {
    "bop-pot": "The pot always shows its aim: the blobs that are awake, ringed in white, are what your next turn of BUSY writes into the drum machine. Hands off, that is all four.",
    "lug": "The Lug is a remote for SYNTH 1. Its screen is SYNTH 1's bass line as notes, under the song's chords; each GROOVE card shows the line it will send; the big knob turns SYNTH 1's sound.",
    "chord-bar": "Every chord button gets keys of its own, lit with the notes it will play. The big screen is SYNTH 2's chord part, bar by bar, each chord on its keys: you see exactly what is sounding.",
    "crank": "The Crank punches notes into a paper roll you can see: SYNTH 3's loop going round the top of the box. With REC the punch drops and every beat you turn is punched in; without it you only hear.",
}

MACHINES = [
    ("01-bop-pot-today-and-redesign", "bop-pot", "BOP POT", "AN INPUT PLUGGED INTO THE DRUM MACHINE", kit.DRUMS, machines.bop_pot, machines.BOP_POT_ITEMS),
    ("02-lug-today-and-redesign", "lug", "LUG", "AN INPUT PLUGGED INTO SYNTH 1", kit.SYNTH_1, machines.lug, machines.LUG_ITEMS),
    ("03-chord-bar-today-and-redesign", "chord-bar", "CHORD BAR", "AN INPUT PLUGGED INTO SYNTH 2", kit.SYNTH_2, machines.chord_bar, machines.CHORD_BAR_ITEMS),
    ("04-crank-today-and-redesign", "crank", "CRANK", "AN INPUT PLUGGED INTO SYNTH 3", kit.SYNTH_3, machines.crank, machines.CRANK_ITEMS),
]


def crop_today() -> None:
    os.makedirs(os.path.join(HERE, "today"), exist_ok=True)
    for name, (shot, geometry) in TODAY.items():
        source = os.path.join(ROOT, ".shots", "f-design", shot, "frame_0200.png")
        target = os.path.join(HERE, "today", f"{name}.jpg")
        subprocess.run(["magick", source, "-crop", geometry, "+repage", "-resize", "900x", "-quality", "86", target], check=True)
        print(target)


def image_size(name: str) -> tuple[int, int]:
    geometry = TODAY[name][1]
    w, rest = geometry.split("x", 1)
    h = rest.split("+", 1)[0]
    return int(w), int(h)


def machine_page(name, title, sub, colour, draw, items) -> str:
    kit.sk.reset()
    body = kit.header(title, sub, colour)
    w, h = image_size(name)
    img_w = 470
    img_h = round(img_w * h / w)
    part, y = kit.today_and_idea(170, f"today/{name}.jpg", img_w, img_h, IDEAS[name], colour)
    body += part
    y += 26
    body += kit.tag(40, y, "REDESIGNED", colour, 22)
    y += 66
    svg, dw, dh, callouts = draw()
    scale = 1000 / dw
    body += sk.group(svg, transform=f"translate(40 {y}) scale({scale:.4f})")
    for n, cx, cy in callouts:
        body += kit.num(40 + cx * scale, y + cy * scale, n)
    y += dh * scale + 30
    part, y = kit.legend(y, items, colour)
    body += part
    return kit.page(1080, int(y + 10), body)


def designs_md() -> None:
    lines = ["# The easy machines as inputs: a design pass", "", words.INTRO, "", "## What every machine shares: the plug", "", words.SHARED]
    for n, (stem, name, title, sub, _, _, items) in enumerate(MACHINES, 1):
        into = sub.replace("AN INPUT PLUGGED INTO ", "").lower().replace("synth", "SYNTH")
        lines += ["", f"## {n}. {title.title()}, into {into}", "", f"`{stem}.png`", "", IDEAS[name], ""]
        for i, (control, what) in enumerate(items, 1):
            lines.append(f"{i}. **{control}.** {what}")
    lines += ["", "## 5. The studio, cabled", "", "`05-studio-lug-cabled-to-synth-1.png`", "", pictures.STUDIO_WORDS, "", words.STUDIO]
    lines += ["", "## Two choices for you", ""]
    for letter, stem, choice in (("A", "06-choice-a-screen-or-lights", pictures.CHOICE_A), ("B", "07-choice-b-every-press-or-send", pictures.CHOICE_B)):
        lines += [f"**{letter}. {choice['title'].capitalize()}** (`{stem}.png`). {choice['intro']}", ""]
        for i, (way, good, costs) in enumerate(choice["ways"], 1):
            lines.append(f"{i}. **{way}.** Good: {good[0].lower() + good[1:]} Costs: {costs[0].lower() + costs[1:]}")
        if choice["after"]:
            lines += ["", choice["after"]]
        lines.append("")
    lines += ["## Smaller calls you might overturn", "", words.SMALLER, "", "## What we looked at", "", words.LOOKED_AT, "", "## How the pictures are made", "", words.MAKE]
    with open(os.path.join(HERE, "designs.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")


def batch_json() -> None:
    items = []
    for stem, name, title, sub, _, _, _ in MACHINES:
        items.append(
            {
                "id": name,
                "kind": "instrument",
                "title": title.title() + ", as an input",
                "about": IDEAS[name],
                "audio": [],
                "pictures": [f"{stem}.png"],
                "source": "make.py (machines.py)",
                "replaces": None,
                "tags": ["easy-inputs", "design"],
            }
        )
    for stem, title, about in (
        ("05-studio-lug-cabled-to-synth-1", "The Lug, cabled to SYNTH 1", pictures.STUDIO_WORDS),
        ("06-choice-a-screen-or-lights", "Choice A: where you read the notes", pictures.CHOICE_A["intro"]),
        ("07-choice-b-every-press-or-send", "Choice B: when a press writes", pictures.CHOICE_B["intro"]),
    ):
        items.append(
            {
                "id": stem[3:],
                "kind": "instrument",
                "title": title,
                "about": about,
                "audio": [],
                "pictures": [f"{stem}.png"],
                "source": "make.py (pictures.py)",
                "replaces": None,
                "tags": ["easy-inputs", "design"],
            }
        )
    batch = {
        "title": "The easy machines as inputs",
        "made_by": "iteration 15, package F's design pass (an agent)",
        "date": "2026-11-29",
        "about": "The Bop Pot, the Lug, the Chord Bar and the Crank redesigned as inputs plugged into the real instruments, sending them notes: each beside a screenshot of it today, the studio with one cabled, and two choices. Pictures only; the words are in designs.md.",
        "items": items,
    }
    with open(os.path.join(HERE, "batch.json"), "w", encoding="utf-8") as f:
        f.write(json.dumps(batch, indent=2, ensure_ascii=False) + "\n")


def write(stem: str, svg: str) -> None:
    path = os.path.join(HERE, stem + ".svg")
    with open(path, "w", encoding="utf-8") as f:
        f.write(svg)
    png = os.path.join(HERE, stem + ".png")
    subprocess.run(["rsvg-convert", "-o", png, path], check=True)
    print(png)


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--today", action="store_true", help="crop the screenshots of today's machines into today/ first")
    ap.add_argument("--only", help="only the picture whose name has this in it")
    args = ap.parse_args()
    if args.today:
        crop_today()
    for stem, name, title, sub, colour, draw, items in MACHINES:
        if args.only and args.only not in stem:
            continue
        write(stem, machine_page(name, title, sub, colour, draw, items))
    for stem, make in pictures.PAGES:
        if args.only and args.only not in stem:
            continue
        kit.sk.reset()
        write(stem, make())
    designs_md()
    batch_json()


if __name__ == "__main__":
    main()
