#!/usr/bin/env python3
"""The full songs of synthwave and drum and bass (iteration 7, package F):
each song's loop made into a song of sections by pressing the studio's
instruments and the laptop's ARRANGE page in the real game, then put on the
listening page.

    auditions/2026-11-28-full-synthwave-dnb/make.py --play neon-coast [--part 2] [--shots]
                    play that song's session in a hidden game window, part
                    by part from the one named (real time, a minute or so
                    each), and keep what each part saved as the song in its
                    folder (factory/categories/<category>/songs/<song>/song.json)
    auditions/2026-11-28-full-synthwave-dnb/make.py
                    the rest, from what is kept: each song's presses.json,
                    presses.input.txt and about.json, and the batch's
                    songs/<id>.json and batch.json
    tools/audition.sh --render 2026-11-28-full-synthwave-dnb

A song's session is `full_session.py` in its folder: `PARTS`, a list of
functions, each giving the lines of one sitting in the studio (package H's
form, with the helpers in `presses.py` here). A sitting starts by loading the
song from the game's list of songs (the loop for the first; what the sitting
before saved for the others, kept in the folder as the song, so the list has
it) and ends with the tools' cue that writes the studio's song
(`chords-save` in `dev/chords.gd`). A sitting may read the song it starts
from to plan its presses (the ARRANGE page's grid as it shows), never to set
anything: every note, mute, stretch, name and length is a press.
"""

import argparse
import importlib.util
import json
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
FACTORY = ROOT / "factory" / "categories"
OUT = ROOT / ".shots" / "full"
H = ROOT / "auditions" / "2026-11-27-studio-loops"
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(H))
from session import FPS, frames_of  # noqa: E402  (package H's, used as it is)
from sessions import recipe, timeline  # noqa: E402

import presses  # noqa: E402

BATCH = HERE.name
# Every song: its category, its folder there, the song its first sitting
# loads (a title on the game's list) and the file that holds that loop.
SONGS = {
    "neon-coast": {"category": "synthwave", "loop": "Neon coast", "loop_file": "loop.json"},
    "synthwave-full": {"category": "synthwave", "loop": "Synthwave", "loop_file": "../../../../../songs/synthwave.json"},
    "night-bus-174": {"category": "drum-and-bass", "loop": "Night bus, 174", "loop_file": "loop.json"},
    "pot-jungle-170": {"category": "drum-and-bass", "loop": "Pot jungle, 170", "loop_file": "loop.json"},
    "drum-and-bass-full": {"category": "drum-and-bass", "loop": "Drum and bass",
                           "loop_file": "../../../../../songs/drum-and-bass.json"},
}


def folder(name: str) -> Path:
    return FACTORY / SONGS[name]["category"] / "songs" / name


def loop_path(name: str) -> Path:
    return (folder(name) / SONGS[name]["loop_file"]).resolve()


def load(name: str):
    spec = importlib.util.spec_from_file_location(f"full_{name.replace('-', '_')}", folder(name) / "full_session.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def song_text(song: dict) -> str:
    # A note to a line, as the game writes songs.
    return re.sub(r"\[[-\d.,\s]+\]", lambda match: json.dumps(json.loads(match[0])), json.dumps(song, indent=1)) + "\n"


# --- playing a session ------------------------------------------------------------------


class Context:
    """What a sitting knows as it starts: the song it is about to load (as the
    pages will show it), and the titles on the list."""

    def __init__(self, name: str, part: int, song: dict):
        self.name = name
        self.part = part
        self.song = song
        self.title = json.loads((folder(name) / "about.json").read_text())["title"]
        self.loop_title = SONGS[name]["loop"]


def starting_song(name: str, part: int) -> dict:
    if part == 1:
        return json.loads(loop_path(name).read_text())
    return json.loads((OUT / name / f"part{part - 1}.json").read_text())


def prepare(name: str, part: int) -> None:
    """The list holds what this sitting loads: the loop (a factory loop's file
    is its folder's song until the first sitting saves), or the song as the
    sitting before left it."""
    here = folder(name)
    if part == 1:
        if SONGS[name]["loop_file"] == "loop.json":
            shutil.copyfile(here / "loop.json", here / "song.json")
        elif (here / "song.json").exists():
            (here / "song.json").unlink()
    else:
        (here / "song.json").write_text(song_text(starting_song(name, part)))


def play(name: str, part: int, with_shots: bool) -> Path:
    module = load(name)
    context = Context(name, part, starting_song(name, part))
    prepare(name, part)
    lines = module.PARTS[part - 1](context)
    session = timeline(lines)
    inputs, goes, shots, last = frames_of(session)
    out = OUT / name
    out.mkdir(parents=True, exist_ok=True)
    song = out / f"part{part}.json"
    if song.exists():
        song.unlink()
    save_at = last + 30
    frames = sorted(set((shots if with_shots else []) + [save_at + 10]))
    pictures = out / f"part{part}"
    if pictures.exists():
        shutil.rmtree(pictures)
    pictures.mkdir(parents=True)
    command = [
        str(ROOT / "tools" / "shot.sh"), "--realtime", "--out", str(pictures),
        "--frames", ",".join(str(frame) for frame in frames),
        "--input", ",".join(inputs),
        "--arg", "chords-bench=none",
        "--arg", "chords-go=" + ",".join(goes),
        "--arg", f"chords-save={save_at}:res://.shots/full/{name}/part{part}.json",
        "--arg", "alien-seed=3",
        "res://dev/chords.tscn",
    ]
    print(f"{name} part {part}: {len(inputs)} presses, {len(goes)} walks, {last / FPS:.0f} s", flush=True)
    started = time.monotonic()
    done = subprocess.run(command, cwd=ROOT, capture_output=True, text=True)
    print(f"  took {time.monotonic() - started:.0f} s", flush=True)
    errors = [line for line in (done.stdout + done.stderr).splitlines() if "ERROR" in line or "error" in line.lower()]
    for line in errors[:20]:
        print("  " + line)
    if not song.exists():
        sys.stdout.write(done.stdout[-3000:])
        sys.stderr.write(done.stderr[-3000:])
        raise SystemExit(f"{name}: part {part} wrote no song")
    (out / f"part{part}.lines.json").write_text(json.dumps(lines, indent=0) + "\n")
    (out / f"part{part}.command.txt").write_text(" ".join(command) + "\n")
    (folder(name) / "song.json").write_text(song_text(json.loads(song.read_text())))
    if not with_shots:
        shutil.rmtree(pictures)
    return song


# --- what is kept -------------------------------------------------------------------------


def seconds_of(song: dict) -> float:
    bars = {section["name"]: section.get("bars") or 4 for section in song["sections"]}
    order = song.get("arrangement") or list(bars)
    names = [song["sections"][entry]["name"] if isinstance(entry, int) else entry for entry in order]
    return sum(bars[name] for name in names) * 4 * 60.0 / song["tempo"]


def clock(seconds: float) -> str:
    whole = round(seconds)
    return f"{whole // 60}:{whole % 60:02d}"


def structure_of(song: dict) -> str:
    bars = {section["name"]: section.get("bars") or 4 for section in song["sections"]}
    order = song.get("arrangement") or list(bars)
    names = [song["sections"][entry]["name"] if isinstance(entry, int) else entry for entry in order]
    return ", ".join(f"{name} {bars[name]}" for name in names)


def press_entries(lines: list, part: int, start: float) -> list[dict]:
    """Every press of a sitting as data: `at` in seconds from the start of the
    sitting and `frame` at 60 a second, the gear the player is at, and the
    action."""
    found = []
    gear = None
    for at, what in timeline(lines):
        entry: dict = {"sitting": part, "at": round(at, 3), "frame": max(1, round(at * FPS))}
        if what == "shot":
            continue
        if what.startswith("go "):
            gear = {"laptop": "studio_laptop", "keyboard": "studio_keyboard", "drums": "studio_drums"}.get(
                what[3:], what[3:])
            entry.update({"gear": gear, "action": "walk up"})
        elif what.startswith("key="):
            name = what[4:]
            how = {"+": "hold", "-": "let go"}.get(name[-1], "tap") if len(name) > 1 else "tap"
            entry.update({"gear": gear, "action": "key", "key": name.rstrip("+-") if how != "tap" else name,
                          "how": how})
        elif what.startswith(("tap=", "move=", "wheel=", "hover=")):
            kind, target = what.split("=", 1)
            clicks = None
            if kind == "wheel":
                target, clicks = target.split("*")
            how = {"+": "hold", "-": "let go"}.get(target[-1], "tap") if kind == "tap" else None
            if how in ("hold", "let go"):
                target = target[:-1]
            owner, part_id = target.split("/", 1)
            action = {"tap": "click", "move": "drag to", "wheel": "wheel", "hover": "point at"}[kind]
            entry.update({"gear": owner, "action": action, "part": part_id})
            if how:
                entry["how"] = how
            if clicks is not None:
                entry["clicks"] = int(clicks)
        else:
            raise ValueError(f"what is {what!r}?")
        found.append(entry)
    return found


def write_kept(name: str) -> dict:
    """The presses of every sitting as data, the commands that play them, and
    about.json, in the song's folder."""
    module = load(name)
    here = folder(name)
    song = json.loads((here / "song.json").read_text())
    all_presses: list[dict] = []
    words: list[str] = []
    commands: list[str] = []
    for part in range(1, len(module.PARTS) + 1):
        lines_file = OUT / name / f"part{part}.lines.json"
        if not lines_file.exists():
            raise SystemExit(f"{name}: part {part} has not been played (make.py --play {name} --part {part})")
        lines = [tuple(line) for line in json.loads(lines_file.read_text())]
        all_presses += press_entries(lines, part, 0.0)
        words += recipe(lines)
        command_text = (OUT / name / f"part{part}.command.txt").read_text()
        commands.append(f"# sitting {part}\n" + command_text.replace(str(ROOT) + "/", ""))
    data = {
        "song": "song.json",
        "about": (
            "Every press that made the full song, in order, sitting by sitting (`sitting`): each sitting loads the song "
            "from the game's list of songs (the loop first, then what the sitting before saved) and ends by "
            "writing the studio's song. `at` is seconds from the start of the sitting (`frame` at 60 a second); "
            "`gear` is what the player is at, by the tools' name; `walk up` is walking up to it and focusing on it "
            "(the walk skipped). A `click` is on one of its parts by id (`how`: a tap, or held and let go; `drag "
            "to` slides a held press onto another part), a `key` on the computer keyboard, `wheel` turns the mouse "
            "wheel over a part that many clicks (down if negative), `point at` moves the pointer onto a part. The "
            "ARRANGE page's ids are in docs/specs/11-song-structure.md, \"As built by package B\"; `songs/row:N` is "
            "the Nth song (from 0) of the list over the game (the key left of 1), where it was when the sitting "
            "was played."
        ),
        "recipe": words,
        "presses": all_presses,
    }
    (here / "presses.json").write_text(json.dumps(data, indent=1) + "\n")
    (here / "presses.input.txt").write_text("\n".join(commands))
    about_path = here / "about.json"
    about = json.loads(about_path.read_text())
    about.update({"verdict": "waiting", "length": clock(seconds_of(song))})
    about.pop("note", None)
    about_path.write_text(json.dumps(about, indent=1) + "\n")
    return {"song": song, "about": about, "recipe": words, "module": module}


def write() -> None:
    songs = HERE / "songs"
    songs.mkdir(exist_ok=True)
    items = []
    for name in SONGS:
        if not (OUT / name / "part1.lines.json").exists():
            print(f"{name}: not played yet, left out")
            continue
        kept = write_kept(name)
        song = dict(kept["song"])
        song["audition"] = {"tail": 4.0}
        (songs / f"{name}.json").write_text(song_text(song))
        module = kept["module"]
        length = kept["about"]["length"]
        items.append({
            "id": name,
            "kind": "song",
            "title": f"{kept['about']['title']} ({module.GENRE}), the full song, {length}",
            "about": (
                f"{module.ABOUT} Its structure: {structure_of(kept['song'])} ({length}). What was pressed: "
                + " ".join(f"{number}. {line}" for number, line in enumerate(kept["recipe"], 1))
            ),
            "audio": [f"{name}.mp3"],
            "pictures": [],
            "source": f"factory/categories/{SONGS[name]['category']}/songs/{name}/song.json",
            "replaces": module.REPLACES,
            "tags": [SONGS[name]["category"], "factory", "full song", "studio", "sections"],
            "group": module.GENRE.capitalize(),
            "genre": module.GENRE,
            "length": length,
        })
    batch = {
        "title": "Full songs: synthwave and drum and bass",
        "made_by": "the song factory, iteration 7's package F (a genre agent)",
        "date": "2026-11-28",
        "about": (
            "The loops of synthwave and drum and bass made into whole songs with real structure, by pressing the "
            "studio's instruments and the laptop's ARRANGE page in the real game: new sections with their own "
            "chords, bass lines, drums and builds where the plan asked, mutes and laptop effects for the rest. "
            "Neon coast is the song the game boots into. Each says its structure in plain words and what was "
            "pressed. The plans are each song's structure.md in factory/categories/synthwave/ and "
            "factory/categories/drum-and-bass/, with what the game lacked in walls.md."
        ),
        "items": items,
    }
    (HERE / "batch.json").write_text(json.dumps(batch, indent=2, ensure_ascii=False) + "\n")
    print(f"wrote {len(items)} proposals")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--play", nargs="*", help="play these songs' sessions in the game first")
    parser.add_argument("--part", type=int, default=1, help="with --play: from this sitting on")
    parser.add_argument("--only", action="store_true", help="with --play and --part: that sitting alone")
    parser.add_argument("--shots", action="store_true", help="with --play: take the pictures too")
    args = parser.parse_args()
    for name in args.play or []:
        parts = len(load(name).PARTS)
        last = args.part if args.only else parts
        for part in range(args.part, last + 1):
            play(name, part, args.shots)
    if not args.play:
        write()


if __name__ == "__main__":
    main()
