#!/usr/bin/env python3
"""How loud each section of a full song is: renders it whole with
`tools/render.sh --song` (once, without the per-track numbers unless
--stats), reads where each section starts from what the renderer prints,
and measures every section of the WAV with ffmpeg (mean and peak level,
and the A-weighted mean, as `volumedetect` gives them). For reading a song's
shape without ears: an intro under the verse, a break that drops, the
drums coming back.

    auditions/2026-11-28-full-lofi-boombap-dub/measure.py .shots/full-lofi-boombap-dub/lofi-late-train.json
"""

import argparse
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
SECTION = re.compile(r"^\s*(\d+)\.\s+(.+?)\s+bars\s+(\d+) to (\d+)\s+at (\d+):(\d+\.\d+)")
LENGTH = re.compile(r"rendered .* = ([\d.]+) s")


def volume(wav: Path, start: float, seconds: float, weighted: bool) -> tuple[float, float]:
    filters = ("highpass=f=20,lowpass=f=20000," if not weighted else
               # A rough A-weighting: the lows and the very top rolled off.
               "highpass=f=200:poles=2,highpass=f=100,lowpass=f=12000,") + "volumedetect"
    done = subprocess.run(
        ["ffmpeg", "-hide_banner", "-nostats", "-ss", f"{start:.3f}", "-t", f"{seconds:.3f}", "-i", str(wav),
         "-af", filters, "-f", "null", "-"],
        capture_output=True, text=True)
    mean = re.search(r"mean_volume: (-?[\d.]+) dB", done.stderr)
    peak = re.search(r"max_volume: (-?[\d.]+) dB", done.stderr)
    return (float(mean[1]) if mean else -99.0, float(peak[1]) if peak else -99.0)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("song")
    parser.add_argument("--name", default=None)
    parser.add_argument("--stats", action="store_true", help="the renderer's numbers for each track too")
    args = parser.parse_args()
    name = args.name or Path(args.song).stem + "-measured"
    line = [str(ROOT / "tools" / "render.sh"), "--song", args.song, "--name", name]
    if not args.stats:
        line.append("--no-stats")
    done = subprocess.run(line, cwd=ROOT, capture_output=True, text=True)
    print(done.stdout[-6000:] if args.stats else "\n".join(
        text for text in done.stdout.splitlines() if not text.startswith(("audio:", "waveform:"))))
    sections = []
    total = 0.0
    for text in done.stdout.splitlines():
        found = SECTION.match(text)
        if found:
            sections.append((found[2].strip(), int(found[3]), int(found[4]), int(found[5]) * 60 + float(found[6])))
        length = LENGTH.search(text)
        if length:
            total = float(length[1])
    wav = ROOT / ".shots" / "audio" / f"{name}.wav"
    print(f"{'section':14} {'bars':>9} {'at':>8}  {'mean dB':>8} {'peak dB':>8} {'mids dB':>8}")
    for index, (title, first, last, at) in enumerate(sections):
        end = sections[index + 1][3] if index + 1 < len(sections) else total
        mean, peak = volume(wav, at, end - at, False)
        mids, _ = volume(wav, at, end - at, True)
        print(f"{title:14} {first:>4}-{last:<4} {int(at // 60)}:{at % 60:05.2f}  {mean:8.1f} {peak:8.1f} {mids:8.1f}")


if __name__ == "__main__":
    main()
