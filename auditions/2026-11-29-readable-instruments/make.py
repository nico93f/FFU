#!/usr/bin/env python3
"""Pictures for iteration 17's package B, the design pass: instruments anyone
can read (the camera square on, labels that read, what the pointer shows, a
simple face and a full face).

    python3 auditions/2026-11-29-readable-instruments/make.py          the SVGs and PNGs, designs.md, batch.json
    python3 auditions/2026-11-29-readable-instruments/make.py --today  first, the screenshots of today cropped into today/
    python3 auditions/2026-11-29-readable-instruments/make.py --only 03

The screenshots come from tools/shot.sh runs kept in .shots/r-design/ (the
commands are in designs.md). Every picture is written here as an SVG and a PNG
(rsvg-convert), sized for a phone: 1080 pixels wide, portrait.
"""

from __future__ import annotations

import argparse
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import kit  # noqa: E402
import pages  # noqa: E402
import words  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))

# The screenshots of today: the run's folder and frame, how to crop it, and the
# width to keep.
TODAY = {
    "synth": ("synth/frame_0240.png", None, 1000),
    "synth-wide": ("synth-wide/frame_0200.png", None, 1000),
    "shape": ("shape/frame_0200.png", None, 1000),
    "drums": ("drums/frame_0200.png", None, 1000),
    "drums-wide": ("drums-wide/frame_0200.png", None, 1000),
    "lug": ("lug/frame_0200.png", None, 1000),
}


def crop_today() -> None:
    os.makedirs(os.path.join(HERE, "today"), exist_ok=True)
    for name, (shot, geometry, width) in TODAY.items():
        source = os.path.join(ROOT, ".shots", "r-design", shot)
        target = os.path.join(HERE, "today", f"{name}.jpg")
        cmd = ["magick", source]
        if geometry:
            cmd += ["-crop", geometry, "+repage"]
        cmd += ["-resize", f"{width}x", "-quality", "88", target]
        subprocess.run(cmd, check=True)
        print(target)


def write(stem: str, svg: str) -> None:
    path = os.path.join(HERE, stem + ".svg")
    with open(path, "w", encoding="utf-8") as f:
        f.write(svg)
    png = os.path.join(HERE, stem + ".png")
    subprocess.run(["rsvg-convert", "-o", png, path], check=True)
    print(png)


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--today", action="store_true", help="crop the screenshots of today into today/ first")
    ap.add_argument("--only", help="only the pictures whose name has this in it")
    args = ap.parse_args()
    if args.today:
        crop_today()
    for stem, make in pages.PAGES:
        if args.only and args.only not in stem:
            continue
        kit.sk.reset()
        write(stem, make())
    if not args.only:
        words.write_designs(pages.PAGES)
        words.write_batch(pages.PAGES)


if __name__ == "__main__":
    main()
