#!/usr/bin/env python3
"""A render bar by bar: how loud each bar is (RMS, dB) and how much of it is
over a frequency (`--over`, 1 kHz unless told), the brightness a hand on a
filter moves. For a part rendered alone (`tools/render.sh --solo lead`).

    auditions/2026-11-30-remade/bars.py WAV TEMPO [--over 1000] [--from BAR] [--to BAR]
"""

import argparse
import re
import subprocess

RATE = 48000


def per_bar(wav: str, samples: int, chain: str) -> list[float]:
    run = subprocess.run(
        ["ffmpeg", "-hide_banner", "-nostats", "-i", wav, "-af",
         f"{chain}asetnsamples=n={samples}:p=0,astats=metadata=1:reset=1,"
         "ametadata=print:key=lavfi.astats.Overall.RMS_level:file=-",
         "-f", "null", "-"],
        capture_output=True, text=True,
    )
    found = []
    for value in re.findall(r"lavfi\.astats\.Overall\.RMS_level=(-?[\d.]+|-inf)", run.stdout):
        found.append(float(value) if value != "-inf" else -120.0)
    return found


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("wav")
    parser.add_argument("tempo", type=float)
    parser.add_argument("--over", type=float, default=1000.0)
    parser.add_argument("--from", dest="first", type=int, default=1)
    parser.add_argument("--to", dest="last", type=int, default=10_000)
    args = parser.parse_args()
    samples = round(RATE * 4 * 60 / args.tempo)
    whole = per_bar(args.wav, samples, "")
    over = per_bar(args.wav, samples, f"highpass=f={args.over}:poles=2,highpass=f={args.over}:poles=2,")
    print(f"  bar   RMS dB   over {args.over:.0f} Hz   share over")
    for index, (all_db, top_db) in enumerate(zip(whole, over), start=1):
        if index < args.first or index > args.last:
            continue
        share = 100 * 10 ** ((top_db - all_db) / 10) if all_db > -119 else 0.0
        print(f"  {index:3d}   {all_db:6.1f}   {top_db:6.1f}        {share:5.1f}%")


if __name__ == "__main__":
    main()
