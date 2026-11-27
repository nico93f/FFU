#!/usr/bin/env python3
"""Play a studio session of the song factory's full songs: load a song from
the game's list, walk up to the studio's instruments and its laptop and
press their parts, as the player would, in a hidden game window, and write
the song that comes out.

    auditions/2026-11-28-full-house-techno/play.py back-room-piano
    auditions/2026-11-28-full-house-techno/play.py back-room-piano --shots

A session (`sessions.py`) is a list of moments in frames: `go NAME` walks up
to the studio's gear of that name and focuses on it (`chords-go` in
`dev/chords.tscn`: the walk itself is skipped), `shot` takes a picture,
anything else is an entry of `tools/shot.sh --input`. It runs in real time
(`--realtime`). Nothing sets the song by hand: every change is a part
pressed or a key, from the song loaded off the list.

A song of the factory whose folder holds its loop as `loop.json` and its
full song as `song.json` has the loop put back as `song.json` for the run
(the list reads only `song.json`), and the full song after it.

The song is written to `.shots/full-house-techno/<name>.json` at the end;
with `--shots` a picture is taken at each `shot` moment (into
`.shots/full-house-techno/<name>/`).
"""

import argparse
import json
import shutil
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
OUT = ROOT / ".shots" / "full-house-techno"
FACTORY = ROOT / "factory" / "categories"
# shot.sh stops a run after 120 s; a session must fit with the start-up.
MOST_FRAMES = 6200

sys.path.insert(0, str(HERE))
from sessions import SESSIONS  # noqa: E402


def song_list() -> list[tuple[str, str]]:
    """The game's list of songs as `SongList` orders it (the shipped songs
    by file name, then the factory's by category, made and title), as
    (title, path) pairs. The player's own come after and are not needed."""
    found = [(path.stem, f"songs/{path.name}") for path in sorted((ROOT / "songs").glob("*.json"))]
    for category in sorted(path.name for path in FACTORY.iterdir() if path.is_dir()):
        songs = FACTORY / category / "songs"
        if not songs.is_dir():
            continue
        made = []
        for folder in songs.iterdir():
            if not (folder / "song.json").is_file():
                continue
            about = {}
            if (folder / "about.json").is_file():
                about = json.loads((folder / "about.json").read_text())
            if about.get("verdict", "waiting") == "thrown":
                continue
            title = about.get("title") or folder.name.replace("-", " ").capitalize()
            made.append((str(about.get("made", "")), title, str((folder / "song.json").relative_to(ROOT))))
        made.sort()
        found += [(title, path) for _made, title, path in made]
    return found


def index_of(path: str) -> int:
    for index, (_title, entry) in enumerate(song_list()):
        if entry == path:
            return index
    raise SystemExit(f"{path} is not on the game's list")


def frames_of(moments: list) -> tuple[list[str], list[str], list[int], int]:
    inputs: list[str] = []
    goes: list[str] = []
    shots: list[int] = []
    last = 0
    for frame, what in moments:
        last = max(last, frame)
        if what.startswith("go "):
            goes.append(f"{frame}:{what[3:]}")
        elif what == "shot":
            shots.append(frame)
        else:
            inputs.append(f"{frame}:{what}")
    return inputs, goes, shots, last


def command(name: str, out: Path, with_shots: bool) -> tuple[list[str], int]:
    session = SESSIONS[name]()
    inputs, goes, shots, last = frames_of(session.moments())
    if last + 40 > MOST_FRAMES:
        raise SystemExit(f"{name}: {last} frames is more than a run can take ({MOST_FRAMES})")
    save_at = last + 30
    frames = sorted(set((shots if with_shots else []) + [save_at + 10]))
    return [
        str(ROOT / "tools" / "shot.sh"), "--realtime", "--out", str(out),
        "--frames", ",".join(str(frame) for frame in frames),
        "--input", ",".join(inputs),
        "--arg", "chords-bench=none",
        "--arg", "chords-go=" + ",".join(goes),
        "--arg", f"chords-save={save_at}:res://.shots/full-house-techno/{name}.json",
        "--arg", "alien-seed=3",
        "res://dev/chords.tscn",
    ], last


def run(name: str, with_shots: bool) -> Path:
    session = SESSIONS[name]()
    folder = ROOT / session.folder
    loop, full, kept = folder / "loop.json", folder / "song.json", None
    if loop.is_file() and full.is_file() and loop.read_bytes() != full.read_bytes():
        kept = full.read_bytes()
        full.write_bytes(loop.read_bytes())
    try:
        OUT.mkdir(parents=True, exist_ok=True)
        song = OUT / f"{name}.json"
        song.unlink(missing_ok=True)
        pictures = OUT / name
        if pictures.exists():
            shutil.rmtree(pictures)
        pictures.mkdir(parents=True)
        line, last = command(name, pictures, with_shots)
        presses = sum(1 for _frame, what in session.moments() if not what.startswith("go "))
        print(f"{name}: {presses} presses, {last} frames ({last / 60:.0f} s)", flush=True)
        done = subprocess.run(line, cwd=ROOT, capture_output=True, text=True)
        sys.stdout.write(done.stdout[-2000:])
        sys.stderr.write(done.stderr[-4000:])
        if not song.exists():
            raise SystemExit(f"{name}: the session wrote no song")
        if not with_shots:
            shutil.rmtree(pictures)
        return song
    finally:
        if kept is not None:
            full.write_bytes(kept)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("names", nargs="*", default=list(SESSIONS))
    parser.add_argument("--shots", action="store_true", help="take the pictures too")
    args = parser.parse_args()
    for name in args.names:
        song = run(name, args.shots)
        data = json.loads(song.read_text())
        print(f"wrote {song.relative_to(ROOT)}: {data.get('name')}, {len(data.get('arrangement', []))} entries")


if __name__ == "__main__":
    main()
