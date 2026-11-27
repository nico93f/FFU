#!/usr/bin/env python3
"""How loud each entry of a song of sections is, from a render: the
integrated loudness (LUFS, ffmpeg's EBU R128 meter, close to what the ear
takes in) and the true peak of each entry's stretch of the WAV, to see that
the builds build, the drops hit and the breaks breathe without dropping out.

    auditions/2026-11-28-full-house-techno/loudness.py SONG.json SONG.wav
"""

import json
import re
import subprocess
import sys


def entries(song: dict) -> list[tuple[str, float, float]]:
    """(name, start, length) in seconds, for every entry of the arrangement."""
    bar = 4 * 60 / song["tempo"]
    bars = {section["name"]: section.get("bars", 0) or 4 for section in song["sections"]}
    found, at = [], 0.0
    for name in song["arrangement"]:
        found.append((name, at, bars[name] * bar))
        at += bars[name] * bar
    return found


def measure(wav: str, start: float, length: float) -> tuple[float, float]:
    run = subprocess.run(
        ["ffmpeg", "-hide_banner", "-nostats", "-ss", f"{start:.3f}", "-t", f"{length:.3f}", "-i", wav,
         "-af", "ebur128=peak=true", "-f", "null", "-"],
        capture_output=True, text=True,
    )
    summary = run.stderr[run.stderr.rfind("Summary:"):]
    loud = re.search(r"I:\s+(-?[\d.]+) LUFS", summary)
    peak = re.search(r"Peak:\s+(-?[\d.]+|-inf) dBFS", summary)
    return (float(loud[1]) if loud else float("nan"),
            float(peak[1]) if peak and peak[1] != "-inf" else float("-inf"))


def main(song_path: str, wav: str) -> None:
    song = json.loads(open(song_path).read())
    for name, start, length in entries(song):
        loud, peak = measure(wav, start, length)
        minutes = f"{int(start // 60)}:{start % 60:04.1f}"
        print(f"  {name:12s} at {minutes:>6s}  {loud:6.1f} LUFS  peak {peak:5.1f} dBFS")
    loud, peak = measure(wav, 0, 1e9)
    print(f"  {'whole':12s}            {loud:6.1f} LUFS  peak {peak:5.1f} dBFS")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
