#!/usr/bin/env python3
"""Play a full-song session in the studio: load the loop from the game's list
of songs, then walk up to the studio's instruments and the laptop and press
their parts, as the player would, in a hidden game window, in real time, and
keep the song that comes out.

    auditions/2026-11-28-full-lofi-boombap-dub/play.py lofi/late-train
    auditions/2026-11-28-full-lofi-boombap-dub/play.py dub/one-drop --shots

A song is a folder `factory/categories/<category>/songs/<song>/`; its
`full_session.py` has `session()`, which returns a `studio.Session`. `go
NAME` walks up to the studio's gear of that name (`chords-go` in
`dev/chords.gd`: the walk itself is skipped), `shot` takes a picture (with
--shots), anything else is an entry of `tools/shot.sh --input`.

The song the studio holds at the end is written to
`.shots/full-lofi-boombap-dub/<category>-<song>.json`; `make.py --keep` puts
it in the song's folder. The hidden run has two minutes: a session must end
within about 100 seconds.
"""

import argparse
import importlib.util
import shutil
import subprocess
import sys
from contextlib import contextmanager
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
CATEGORIES = ROOT / "factory" / "categories"
OUT = ROOT / ".shots" / "full-lofi-boombap-dub"
FPS = 60
LONGEST = 104.0

sys.path.insert(0, str(HERE))
from studio import Session  # noqa: E402


def folder(song: str) -> Path:
    category, name = song.split("/")
    return CATEGORIES / category / "songs" / name


def session_of(song: str) -> Session:
    path = folder(song) / "full_session.py"
    spec = importlib.util.spec_from_file_location("full_" + song.replace("/", "_").replace("-", "_"), path)
    module = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = module
    spec.loader.exec_module(module)
    return module.session()


def frames_of(moments: list) -> tuple[list[str], list[str], list[int], int]:
    """The `--input` entries, the `chords-go` cues, the frames to take
    pictures at, and the last frame."""
    inputs: list[str] = []
    goes: list[str] = []
    shots: list[int] = []
    last = 0
    for at, what in moments:
        frame = max(1, round(at * FPS))
        last = max(last, frame)
        if what.startswith("go "):
            goes.append(f"{frame}:{what[3:]}")
        elif what == "shot":
            shots.append(frame)
        else:
            inputs.append(f"{frame}:{what}")
    return inputs, goes, shots, last


def command(song: str, made: Session, with_shots: bool) -> tuple[list[str], Path, Path]:
    inputs, goes, shots, last = frames_of(made.moments())
    name = song.replace("/", "-")
    saved = OUT / f"{name}.json"
    save_at = last + 30
    frames = sorted(set((shots if with_shots else []) + [save_at + 10]))
    pictures = OUT / name
    return [
        str(ROOT / "tools" / "shot.sh"), "--realtime", "--out", str(pictures),
        "--frames", ",".join(str(frame) for frame in frames),
        "--input", ",".join(inputs),
        "--arg", "chords-bench=none",
        "--arg", "chords-go=" + ",".join(goes),
        "--arg", f"chords-save={save_at}:res://.shots/full-lofi-boombap-dub/{name}.json",
        "--arg", "alien-seed=3",
        "res://dev/chords.tscn",
    ], saved, pictures


@contextmanager
def loop_on_list(song: str):
    """The game's list reads a factory song's `song.json` only. Once the full
    song is kept there, its loop is `loop.json`: for a session that starts
    from the loop, the loop is put back on the list (as `song.json`) while the
    session runs, and the full song after."""
    here = folder(song)
    loop = here / "loop.json"
    current = here / "song.json"
    if not loop.exists() or not current.exists():
        yield
        return
    full = current.read_bytes()
    shutil.copyfile(loop, current)
    try:
        yield
    finally:
        current.write_bytes(full)


def run(song: str, with_shots: bool) -> Path:
    made = session_of(song)
    if made.seconds() > LONGEST:
        raise SystemExit(f"{song}: the session is {made.seconds():.0f} s; the hidden run gives about {LONGEST:.0f}")
    OUT.mkdir(parents=True, exist_ok=True)
    line, saved, pictures = command(song, made, with_shots)
    if saved.exists():
        saved.unlink()
    if pictures.exists():
        shutil.rmtree(pictures)
    pictures.mkdir(parents=True)
    presses = len(made.moments())
    print(f"{song}: {presses} presses, {made.seconds():.0f} s; {' | '.join(made.plan())}", flush=True)
    with loop_on_list(song):
        done = subprocess.run(line, cwd=ROOT, capture_output=True, text=True)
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
    parser.add_argument("--dry", action="store_true", help="print the plan and the presses, run nothing")
    args = parser.parse_args()
    for song in args.songs:
        if args.dry:
            made = session_of(song)
            for at, what in made.moments():
                print(f"{at:7.2f}  {what}")
            print(f"{len(made.moments())} presses, {made.seconds():.0f} s: {' | '.join(made.plan())}"
                  f" = {made.song.bars()} bars")
            continue
        print(f"wrote {run(song, args.shots).relative_to(ROOT)}")


if __name__ == "__main__":
    main()
