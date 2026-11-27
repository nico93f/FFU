#!/usr/bin/env python3
"""Play a studio session: walk up to the studio's instruments and press their
parts, as the player would, in a hidden game window, and write the song that
comes out (package H of iteration 6, docs/specs/08-easy-instruments.md).

    auditions/2026-11-27-studio-loops/session.py house
    auditions/2026-11-27-studio-loops/session.py lofi --shots

A session is a list of moments, in seconds from the start: `go NAME` walks up
to the studio's gear of that name and focuses on it (`chords-go` in
`dev/chords.gd`: the walk itself is skipped), anything else is an entry of
`tools/shot.sh --input` (`tap=pot/style:1`, `key=Space`, `wheel=lug/knob*6`).
It runs in real time (`--realtime`), so the music is where it would be.
Nothing sets the song by hand: every change is a part pressed or a key.

The song is written to `.shots/studio-loops/<name>.json` at the end, and with
`--shots` a picture is taken at each `shot` moment (into
`.shots/studio-loops/<name>/`).
"""

import argparse
import json
import shutil
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
OUT = ROOT / ".shots" / "studio-loops"
FPS = 60

sys.path.insert(0, str(HERE))
from sessions import SESSIONS  # noqa: E402


def frames_of(session: list) -> tuple[list[str], list[str], list[int], int]:
    """The `--input` entries, the `chords-go` cues, the frames to take
    pictures at, and the last frame."""
    inputs: list[str] = []
    goes: list[str] = []
    shots: list[int] = []
    last = 0
    for at, what in session:
        frame = max(1, round(at * FPS))
        last = max(last, frame)
        if what.startswith("go "):
            goes.append(f"{frame}:{what[3:]}")
        elif what == "shot":
            shots.append(frame)
        else:
            inputs.append(f"{frame}:{what}")
    return inputs, goes, shots, last


def run(name: str, with_shots: bool) -> Path:
    session = SESSIONS[name]
    inputs, goes, shots, last = frames_of(session)
    OUT.mkdir(parents=True, exist_ok=True)
    song = OUT / f"{name}.json"
    if song.exists():
        song.unlink()
    save_at = last + 30
    frames = sorted(set((shots if with_shots else []) + [save_at + 10]))
    pictures = OUT / name
    if pictures.exists():
        shutil.rmtree(pictures)
    pictures.mkdir(parents=True)
    command = [
        str(ROOT / "tools" / "shot.sh"), "--realtime", "--out", str(pictures),
        "--frames", ",".join(str(frame) for frame in frames),
        "--input", ",".join(inputs),
        "--arg", "chords-bench=none",
        "--arg", "chords-go=" + ",".join(goes),
        "--arg", f"chords-save={save_at}:res://.shots/studio-loops/{name}.json",
        "--arg", "alien-seed=3",
        "res://dev/chords.tscn",
    ]
    print(f"{name}: {len(inputs)} presses, {len(goes)} walks, {last / FPS:.0f} s", flush=True)
    done = subprocess.run(command, cwd=ROOT, capture_output=True, text=True)
    sys.stdout.write(done.stdout[-3000:])
    sys.stderr.write(done.stderr[-3000:])
    if not song.exists():
        raise SystemExit(f"{name}: the session wrote no song")
    if not with_shots:
        shutil.rmtree(pictures)
    return song


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("names", nargs="*", default=list(SESSIONS))
    parser.add_argument("--shots", action="store_true", help="take the pictures too")
    args = parser.parse_args()
    for name in args.names:
        song = run(name, args.shots)
        print(f"wrote {song.relative_to(ROOT)}: {json.loads(song.read_text())['tempo']} BPM")


if __name__ == "__main__":
    main()
