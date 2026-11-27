#!/usr/bin/env python3
"""Makes the batch of instrument designs (package N5 of the night's work).

    python3 auditions/2026-11-27-instruments/make.py            the sheets, designs.md, batch.json
    python3 auditions/2026-11-27-instruments/make.py --sounds   also the song files and the MP3s
    python3 auditions/2026-11-27-instruments/make.py --png DIR  also a PNG of every picture, into DIR

Pictures (SVG) and the song files the sounds are rendered from are written
into this folder and committed. The sounds are rendered with the game's
engine (tools/render.sh) and go to .shots/auditions/2026-11-27-instruments/
as MP3s, which are not committed: this script makes them again.
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import faceplates  # noqa: E402
import faceplates_deep  # noqa: E402
import room  # noqa: E402
import sheets  # noqa: E402
import sounds  # noqa: E402
import svgkit  # noqa: E402
from designs import COMMON, DESIGNS  # noqa: E402

BATCH = "2026-11-27-instruments"
PLATES = {
    "chord-bar": faceplates.chord_bar,
    "lug": faceplates.lug,
    "bop-pot": faceplates.bop_pot,
    "plonk-bars": faceplates.plonk_bars,
    "wobble-stick": faceplates_deep.wobble_stick,
    "tank": faceplates_deep.tank,
    "squelch-16": faceplates_deep.squelch_16,
    "mouth-choir": faceplates_deep.mouth_choir,
    "grab-loop": faceplates_deep.grab_loop,
    "crank": faceplates_deep.crank,
}


def write(path: str, content: str) -> None:
    with open(path, "w", encoding="utf-8") as f:
        f.write(content)


def pictures(png_dir: str | None) -> None:
    for index, d in enumerate(DESIGNS, 1):
        d.clips = [stem for stem, _ in sounds.CLIPS.get(d.id, [])]
        made = {}
        svgkit.reset()
        made["sheet"] = sheets.sheet(d, PLATES[d.id](), index)
        svgkit.reset()
        made["room"] = sheets.room(d, PLATES[d.id](), index, room.scene)
        svgkit.reset()
        made["card"] = sheets.card(d, index)
        for kind, svg in made.items():
            path = os.path.join(HERE, f"{d.id}.{kind}.svg")
            write(path, svg)
            if png_dir:
                os.makedirs(png_dir, exist_ok=True)
                png = os.path.join(png_dir, f"{index:02d}-{d.id}.{kind}.png")
                subprocess.run(["rsvg-convert", "-o", png, path], check=True)
                print(png)


def batch_json() -> None:
    items = []
    for d in DESIGNS:
        clips = sounds.CLIPS.get(d.id, [])
        about = d.tagline + " " + d.listen
        items.append(
            {
                "id": d.id,
                "kind": "instrument",
                "title": d.name.title() if d.name.isupper() else d.name,
                "about": about,
                "audio": [stem + ".mp3" for stem, _ in clips],
                "pictures": [f"{d.id}.sheet.svg", f"{d.id}.room.svg", f"{d.id}.card.svg"],
                "source": f"make.py (designs.py, the sheet in faceplates*.py; sounds: sounds.py and songs/{d.id}-*.json)"
                if clips
                else "make.py (designs.py, the sheet in faceplates*.py; no sound yet)",
                "replaces": None,
                "tags": d.tags,
            }
        )
    batch = {
        "title": "Instrument designs, on paper",
        "made_by": "package N5 (an agent, overnight)",
        "date": "2026-11-27",
        "about": (
            "Ten instruments for the party, each different in kind: five simple ones you cannot make sound bad "
            "(Chord Bar, Lug, Bop Pot, Plonk Bars, Wobble Stick), two in between (Mouth Choir, Crank) and three deep "
            "ones (Tank, the wavetable synth; Squelch 16; Grab-Loop). Each has three pictures: the faceplate with what "
            "every control does, the instrument on the DJ stand, and the design in words (who it is for, how it plays "
            "in the room, cartridges, what the engine has and lacks). The sounds are phrases rendered with today's "
            "engine where it can make them (the Tank's and the Wobble Stick's with N3's wavetables, made by package N6); "
            "the Mouth Choir and the Grab-Loop have none yet. Remake the "
            "sounds with: python3 auditions/2026-11-27-instruments/make.py --sounds"
        ),
        "items": items,
    }
    write(os.path.join(HERE, "batch.json"), json.dumps(batch, indent=2, ensure_ascii=False) + "\n")


def designs_md() -> None:
    lines = [
        "# Instrument designs, on paper (package N5)",
        "",
        "Made by `make.py` from `designs.py`; edit there, not here. The pictures are the `.svg` files beside this one: "
        "`<id>.sheet.svg` (the faceplate, every control numbered), `<id>.room.svg` (on the DJ stand) and `<id>.card.svg` "
        "(this text). The sounds are rendered from `songs/` into `.shots/auditions/2026-11-27-instruments/` by "
        "`make.py --sounds`.",
        "",
        "## For all of them",
        "",
    ]
    lines += COMMON.strip().split("\n")
    lines += ["", "## What the wavetable ones need from N3", ""]
    lines += sounds.N3_NEEDS.strip().split("\n")
    for index, d in enumerate(DESIGNS, 1):
        depth = {"simple": "simple", "between": "in between", "deep": "deep"}[d.depth]
        lines += ["", f"## {index}. {d.name} ({depth}, plays {d.part})", "", d.tagline, "", "| Control | What it does |", "|---|---|"]
        for name, what in d.controls:
            lines.append(f"| {name} | {what} |")
        for title, key in sheets.SECTIONS:
            lines += ["", f"**{title.capitalize()}.** {getattr(d, key)}"]
        clips = sounds.CLIPS.get(d.id, [])
        if clips:
            lines += ["", "Sounds:"]
            for stem, what in clips:
                lines.append(f"- `{stem}.mp3` ({stem}.json): {what}")
    write(os.path.join(HERE, "designs.md"), "\n".join(lines) + "\n")


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--sounds", action="store_true", help="write the song files and render the MP3s")
    ap.add_argument("--png", metavar="DIR", help="also write a PNG of every picture into DIR")
    ap.add_argument("--only", metavar="ID", help="with --sounds, only the clips of this design")
    args = ap.parse_args()
    os.chdir(os.path.dirname(os.path.dirname(HERE)))  # the project's root, for tools/render.sh
    pictures(args.png)
    batch_json()
    designs_md()
    sounds.write_songs(os.path.join(HERE, "songs"))
    if args.sounds:
        sounds.render_all(os.path.join(HERE, "songs"), os.path.join(".shots", "auditions", BATCH), args.only)


if __name__ == "__main__":
    main()
