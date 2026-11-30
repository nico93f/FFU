#!/usr/bin/env python3
"""How loud each entry of a song of sections is in a render, and where its
energy sits: the integrated loudness (LUFS) and true peak of each entry's
stretch of the WAV (ffmpeg's EBU R128 meter), and the share of its energy in
the renderer's six bands (sub under 60 Hz, bass 60 to 250, low mid 250 to 1k,
mid 1k to 4k, high 4k to 8k, air over 8k), each band cut out of the stretch
with two of ffmpeg's two-pole filters a side and measured by its mean power.

    auditions/2026-11-30-remade/measure.py SONG.json SONG.wav [--json OUT]

The bands here are rougher than the renderer's own (four poles, not a
brick wall): compare a song with another measured the same way.
"""

import argparse
import json
import re
import subprocess
from pathlib import Path

BANDS = [("sub", None, 60), ("bass", 60, 250), ("low mid", 250, 1000), ("mid", 1000, 4000), ("high", 4000, 8000),
         ("air", 8000, None)]


def entries(song: dict) -> list[tuple[str, float, float]]:
    bar = 4 * 60 / song["tempo"]
    bars = {section["name"]: section.get("bars", 0) or 4 for section in song["sections"]}
    found, at = [], 0.0
    for name in song["arrangement"]:
        found.append((name, at, bars[name] * bar))
        at += bars[name] * bar
    return found


def ffmpeg(wav: str, start: float, length: float, chain: str) -> str:
    run = subprocess.run(
        ["ffmpeg", "-hide_banner", "-nostats", "-ss", f"{start:.3f}", "-t", f"{length:.3f}", "-i", wav, "-af", chain,
         "-f", "null", "-"],
        capture_output=True, text=True,
    )
    return run.stderr


def loudness(wav: str, start: float, length: float) -> tuple[float, float]:
    out = ffmpeg(wav, start, length, "ebur128=peak=true")
    summary = out[out.rfind("Summary:"):]
    loud = re.search(r"I:\s+(-?[\d.]+) LUFS", summary)
    peak = re.search(r"Peak:\s+(-?[\d.]+|-inf) dBFS", summary)
    return (float(loud[1]) if loud else float("nan"),
            float(peak[1]) if peak and peak[1] != "-inf" else float("-inf"))


def bands(wav: str, start: float, length: float) -> list[float]:
    powers = []
    for _name, low, high in BANDS:
        chain = []
        if low:
            chain += [f"highpass=f={low}:poles=2"] * 2
        if high:
            chain += [f"lowpass=f={high}:poles=2"] * 2
        out = ffmpeg(wav, start, length, ",".join(chain + ["volumedetect"]))
        mean = re.search(r"mean_volume:\s+(-?[\d.]+|-inf) dB", out)
        powers.append(10 ** (float(mean[1]) / 10) if mean and mean[1] != "-inf" else 0.0)
    total = sum(powers) or 1.0
    return [100 * power / total for power in powers]


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("song")
    parser.add_argument("wav")
    parser.add_argument("--json", help="write the numbers here too")
    args = parser.parse_args()
    song = json.loads(open(args.song).read())
    rows = []
    print(f"  {'entry':12s} {'at':>6s}  {'LUFS':>6s}  {'peak':>6s}   " + "  ".join(f"{name:>7s}" for name, _, _ in BANDS))
    stretches = entries(song) + [("whole", 0.0, 1e9)]
    for name, start, length in stretches:
        loud, peak = loudness(args.wav, start, length)
        shares = bands(args.wav, start, length)
        rows.append({"entry": name, "at": round(start, 2), "lufs": loud, "peak": peak,
                     "bands": {band: round(share, 1) for (band, _, _), share in zip(BANDS, shares)}})
        minutes = f"{int(start // 60)}:{start % 60:04.1f}" if name != "whole" else ""
        print(f"  {name:12s} {minutes:>6s}  {loud:6.1f}  {peak:6.1f}   " + "  ".join(f"{share:6.1f}%" for share in shares))
    if args.json:
        Path(args.json).parent.mkdir(parents=True, exist_ok=True)
        with open(args.json, "w") as out:
            json.dump(rows, out, indent=1)


if __name__ == "__main__":
    main()
