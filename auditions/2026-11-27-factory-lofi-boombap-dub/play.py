#!/usr/bin/env python3
"""Play a song factory session in the studio: walk up to the studio's
instruments and press their parts, as the player would, in a hidden game
window, in real time, and keep the song that comes out.

    auditions/2026-11-27-factory-lofi-boombap-dub/play.py lofi/late-train
    auditions/2026-11-27-factory-lofi-boombap-dub/play.py dub/one-drop --shots

A song is a folder `factory/categories/<category>/songs/<song>/`; its
`session.py` holds `LINES`, the session as package H wrote its own
(`auditions/2026-11-27-studio-loops/sessions.py`): `(seconds after the line
before, what)`, where `what` is `go NAME` (walk up to the studio's gear of
that name), `say TEXT` (the recipe in plain words, for people), `shot` (a
picture, with --shots) or an entry of `tools/shot.sh --input`. Package H's
`frames_of`, `timeline` and `recipe` are used as they are.

The song the studio holds at the end is written to
`.shots/factory-lofi-boombap-dub/<category>-<song>.json`; `make.py --play`
copies it into the song's folder as `song.json`.
"""

import argparse
import importlib.util
import shutil
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
CATEGORIES = ROOT / "factory" / "categories"
OUT = ROOT / ".shots" / "factory-lofi-boombap-dub"
H = ROOT / "auditions" / "2026-11-27-studio-loops"
FPS = 60

sys.path.insert(0, str(H))
from session import frames_of  # noqa: E402  (package H's, unchanged)
from sessions import recipe, timeline  # noqa: E402


def load(song: str):
    """A song's session module, by `<category>/<song>`."""
    path = CATEGORIES / song.split("/")[0] / "songs" / song.split("/")[1] / "session.py"
    spec = importlib.util.spec_from_file_location("session_" + song.replace("/", "_").replace("-", "_"), path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def moments(song: str) -> list:
    return timeline(load(song).LINES)


def words(song: str) -> list[str]:
    return recipe(load(song).LINES)


def run(song: str, with_shots: bool, realtime: bool = True) -> Path:
    session = moments(song)
    inputs, goes, shots, last = frames_of(session)
    OUT.mkdir(parents=True, exist_ok=True)
    name = song.replace("/", "-")
    saved = OUT / f"{name}.json"
    if saved.exists():
        saved.unlink()
    save_at = last + 30
    frames = sorted(set((shots if with_shots else []) + [save_at + 10]))
    pictures = OUT / name
    if pictures.exists():
        shutil.rmtree(pictures)
    pictures.mkdir(parents=True)
    command = [
        str(ROOT / "tools" / "shot.sh"), *(["--realtime"] if realtime else []), "--out", str(pictures),
        "--frames", ",".join(str(frame) for frame in frames),
        "--input", ",".join(inputs),
        "--arg", "chords-bench=none",
        "--arg", "chords-go=" + ",".join(goes),
        "--arg", f"chords-save={save_at}:res://.shots/factory-lofi-boombap-dub/{name}.json",
        "--arg", "alien-seed=3",
        "res://dev/chords.tscn",
    ]
    print(f"{song}: {len(inputs)} presses, {len(goes)} walks, {last / FPS:.0f} s", flush=True)
    done = subprocess.run(command, cwd=ROOT, capture_output=True, text=True)
    sys.stdout.write(done.stdout[-3000:])
    sys.stderr.write(done.stderr[-3000:])
    if not saved.exists():
        raise SystemExit(f"{song}: the session wrote no song")
    if not with_shots:
        shutil.rmtree(pictures)
    return saved


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("songs", nargs="+", help="<category>/<song>")
    parser.add_argument("--shots", action="store_true", help="take the pictures too")
    parser.add_argument("--fast", action="store_true", help="not in real time (for looking, not for keeping)")
    args = parser.parse_args()
    for song in args.songs:
        print(f"wrote {run(song, args.shots, not args.fast).relative_to(ROOT)}")


if __name__ == "__main__":
    main()
