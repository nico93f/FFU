#!/usr/bin/env python3
"""The song factory's validation run for synthwave and drum and bass: songs made
in the studio with nothing but its instruments, pressed in the real game, and
put on the listening page.

    auditions/2026-11-27-factory-synthwave-dnb/make.py --play neon-coast --shots
                    play that song's session in a hidden game window (real
                    time, about a minute), keep the loop it left in its folder
                    (factory/categories/<category>/songs/<song>/loop.json);
                    --shots keeps pictures in .shots/factory/<song>/
    auditions/2026-11-27-factory-synthwave-dnb/make.py
                    the rest, from what is kept: each song's loop-presses.json,
                    loop-presses.input.txt and about.json (from its session.py),
                    and the batch's songs/<id>.json and batch.json

Since iteration 7's package F these loops are kept as `loop.json` (with
`loop-presses.json`): each folder's `song.json` is now the full song made from
the loop (`auditions/2026-11-28-full-synthwave-dnb/make.py`), so this batch
reads and writes the loop files only.
    tools/audition.sh --render 2026-11-27-factory-synthwave-dnb

Each song lives in its category's folder (docs/song-factory.md, "a folder per
category"): `session.py` there is the list of presses (package H's form, see
`auditions/2026-11-27-studio-loops/sessions.py`), `plan.md` and `notes.md` say
why. The session is played by package H's way: `dev/chords.tscn` in real time,
`chords-go` to walk up to a piece of gear, `chords-save` to write the studio's
song at the end. Nothing in a song is set by hand: every note, sound and level
is a press. The only thing added to the batch's copy of a song is `"audition"`
(how many bars to render), which the renderer never sees; a take labelled as
made outside the studio adds master settings the studio cannot press, and says so.
"""

import argparse
import importlib.util
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

sys.dont_write_bytecode = True  # no __pycache__ beside the sessions, or in package H's folder
HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
FACTORY = ROOT / "factory" / "categories"
OUT = ROOT / ".shots" / "factory"
H = ROOT / "auditions" / "2026-11-27-studio-loops"
sys.path.insert(0, str(H))
from session import FPS, frames_of  # noqa: E402  (package H's, used as it is)
from sessions import recipe, timeline  # noqa: E402

BATCH = HERE.name
# Every song of the batch: its category and its folder there.
SONGS = {
    "neon-coast": "synthwave",
    "night-bus-174": "drum-and-bass",
    "pot-jungle-170": "drum-and-bass",
}
# What the studio's gear is called: by `Studio`'s variables (`go NAME`), and by
# the tools (`tap=NAME/...`).
GEAR = {
    "pot": "pot", "laptop": "studio_laptop", "lug": "lug", "chord_bar": "chord_bar",
    "crank": "crank", "keyboard": "studio_keyboard", "drums": "studio_drums",
}


def folder(name: str) -> Path:
    return FACTORY / SONGS[name] / "songs" / name


def load(name: str):
    spec = importlib.util.spec_from_file_location(f"session_{name.replace('-', '_')}", folder(name) / "session.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


# --- playing a session ------------------------------------------------------------------


def play(name: str, with_shots: bool) -> Path:
    module = load(name)
    session = timeline(module.LINES)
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
        "--arg", f"chords-save={save_at}:res://.shots/factory/{name}.json",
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


def song_text(song: dict) -> str:
    # A note to a line, as the game writes songs.
    return re.sub(r"\[[-\d.,\s]+\]", lambda match: json.dumps(json.loads(match[0])), json.dumps(song, indent=1)) + "\n"


def presses(name: str) -> list[dict]:
    """Every press of a session, as data (package H's form): `at` in seconds
    from the start and `frame` at 60 a second, the gear the player is at, and
    the action."""
    found = []
    gear = None
    for at, what in timeline(load(name).LINES):
        entry: dict = {"at": at, "frame": max(1, round(at * FPS))}
        if what == "shot":
            continue
        if what.startswith("go "):
            gear = GEAR[what[3:]]
            entry.update({"gear": gear, "action": "walk up"})
        elif what.startswith("key="):
            key = what[4:]
            how = {"+": "hold", "-": "let go"}.get(key[-1], "tap") if len(key) > 1 else "tap"
            entry.update({"gear": gear, "action": "key", "key": key.rstrip("+-") if how != "tap" else key, "how": how})
        elif what.startswith("tap="):
            target = what[4:]
            how = {"+": "hold", "-": "let go"}.get(target[-1], "tap")
            target = target.rstrip("+-") if how != "tap" else target
            entry.update({"gear": target.split("/")[0], "action": "click", "part": target.split("/", 1)[1], "how": how})
        elif what.startswith("move="):
            target = what[5:]
            entry.update({"gear": target.split("/")[0], "action": "drag to", "part": target.split("/", 1)[1]})
        elif what.startswith("wheel="):
            target, clicks = what[6:].split("*")
            entry.update({"gear": target.split("/")[0], "action": "wheel", "part": target.split("/", 1)[1], "clicks": int(clicks)})
        else:
            raise ValueError(f"{name}: what is {what!r}?")
        found.append(entry)
    return found


def command(name: str) -> str:
    inputs, goes, _shots, last = frames_of(timeline(load(name).LINES))
    return (
        "tools/shot.sh --realtime --frames {end} \\\n  --input {inputs} \\\n  --arg chords-bench=none \\\n"
        "  --arg chords-go={goes} \\\n  --arg chords-save={save}:res://.shots/factory/{name}.json \\\n"
        "  --arg alien-seed=3 res://dev/chords.tscn\n"
    ).format(end=last + 40, inputs=",".join(inputs), goes=",".join(goes), save=last + 30, name=name)


def keep(name: str) -> None:
    """The song a session wrote, kept in its folder."""
    song = json.loads((OUT / f"{name}.json").read_text())
    (folder(name) / "loop.json").write_text(song_text(song))


def write_presses(name: str) -> None:
    """The presses of a session as data, the command that plays them, and
    about.json, in the song's folder: all from `session.py`."""
    module = load(name)
    here = folder(name)
    data = {
        "song": "loop.json",
        "about": (
            "Every press that made this song, in order, from the studio's empty song. `at` is seconds from the start "
            "of the session (`frame` at 60 a second); `gear` is the instrument the player is at, by the tools' name; "
            "`walk up` is walking up to it and focusing on it. A `click` is on one of its parts by id (`how`: a tap, "
            "or held and let go), a `key` on the computer keyboard (the instrument's own keys: see its 'As built' in "
            "docs/specs/08-easy-instruments.md and docs/specs/03-gear-in-the-world.md), `wheel` turns the mouse wheel "
            "over a part that many clicks (down if negative). Nothing waits for the music but the crank: it is held "
            "(key C) with REC on for the whole loop and a bar more."
        ),
        "recipe": recipe(module.LINES),
        "presses": presses(name),
    }
    (here / "loop-presses.json").write_text(json.dumps(data, indent=1) + "\n")
    (here / "loop-presses.input.txt").write_text(command(name))
    about_path = here / "about.json"
    about = json.loads(about_path.read_text()) if about_path.exists() else {}
    about.update({"title": module.TITLE, "category": module.CATEGORY, "made": "2026-11-27"})
    about.setdefault("verdict", "waiting")
    about_path.write_text(json.dumps(about, indent=1) + "\n")


# --- the page ----------------------------------------------------------------------------

# How long each song is rendered: four-bar loops twice round at 104, four times
# round at 170-plus (8 bars of drum and bass is 11 seconds).
AUDITION = {
    "neon-coast": {"bars": 8, "tail": 3.0},
    "night-bus-174": {"bars": 16, "tail": 2.0},
    "pot-jungle-170": {"bars": 16, "tail": 2.0},
}
# The shipped synthwave song's master (songs/synthwave.json) but its volume:
# what the studio cannot set. Read from the song, so it stays the game's.
SYNTHWAVE_MASTER = {
    name: value for name, value in json.loads((ROOT / "songs" / "synthwave.json").read_text())["params"].items()
    if name != "volume"
}


def recipe_text(name: str) -> str:
    return " ".join(f"{number}. {line}" for number, line in enumerate(recipe(load(name).LINES), 1))


def items() -> list[dict]:
    return [
        {
            "id": "neon-coast",
            "kind": "song",
            "title": "Neon coast (synthwave), made in the studio",
            "about": (
                "Outrun synthwave in A minor at 104, four bars of Am F C G (i VI III VII), made with nothing but the "
                "studio's instruments, pressed as you would press them (a script did the pressing, in the real game). "
                "Listen for: the octave-pumping bass in eighths ducking under the kick; the snare with a clap that "
                "stands in for a gated reverb (six bursts 40 ms apart and then nothing: a burst that stops dead, "
                "since the engine has no gate); sixteenth hats; a supersaw pad that swells into each bar; a bright "
                "sixteenth arpeggio with echo; a crash on bar 1 and toms at the end of bar 4. A has the shipped "
                "synthwave song's master on it (a 2.6 s reverb, brighter), which only the booth in the party can "
                "set: that take could not be made in the studio. What was pressed: " + recipe_text("neon-coast")
            ),
            "audio": ["neon-coast.mp3", "neon-coast-master.mp3"],
            "pictures": [],
            "source": "songs/neon-coast.json",
            "replaces": None,
            "tags": ["synthwave", "factory", "studio", "loop"],
            "group": "Synthwave",
        },
        {
            "id": "night-bus-174",
            "kind": "song",
            "title": "Night bus, 174 (liquid drum and bass), made in the studio",
            "about": (
                "A liquid roller in G minor at 174, four bars of Gm Cm F Bb (i iv VII III, the laptop's NIGHT BUS "
                "moved to G). Listen for the drums first: the two-step on the drum machine (kick on 1 and the and of "
                "3, snare on 2 and 4, ghost snares round them), two bars, the second with a double kick into the "
                "snare and a thirty-second hat into the loop; a rolling reese with a sub under it on beat 1 and the "
                "and of 3, locked to the kick; a pad of minor ninths; a quiet glass bell going up and down each "
                "chord. Four bars at 174 come round every 5.5 seconds: this plays them four times. What was "
                "pressed: " + recipe_text("night-bus-174")
            ),
            "audio": ["night-bus-174.mp3"],
            "pictures": [],
            "source": "songs/night-bus-174.json",
            "replaces": None,
            "tags": ["drum-and-bass", "liquid", "factory", "studio", "loop"],
            "group": "Drum and bass",
        },
        {
            "id": "pot-jungle-170",
            "kind": "song",
            "title": "Pot jungle, 170 (jungle), made with the easy instruments",
            "about": (
                "Atmospheric jungle in A minor at 170, Am Dm Am F, made with the easy instruments only: the Bop Pot's "
                "BREAKS at BUSY 4 (its hand-written Amen) sped up to 170, the Lug's sub holding each chord, the "
                "Chord Bar's open pad, the Crank climbing each chord in quarter notes. Listen for whether the pot's "
                "Amen, written at 100, works as jungle at 170, and for the sub, which breathes out for the last "
                "sixteenth of every bar (the Lug's HOLD is fifteen steps). What was pressed: "
                + recipe_text("pot-jungle-170")
            ),
            "audio": ["pot-jungle-170.mp3"],
            "pictures": [],
            "source": "songs/pot-jungle-170.json",
            "replaces": None,
            "tags": ["drum-and-bass", "jungle", "factory", "studio", "loop"],
            "group": "Drum and bass",
        },
    ]


def write() -> None:
    songs = HERE / "songs"
    songs.mkdir(exist_ok=True)
    for name in SONGS:
        write_presses(name)
        song = json.loads((folder(name) / "loop.json").read_text())
        song["audition"] = AUDITION[name]
        (songs / f"{name}.json").write_text(song_text(song))
    master = json.loads((songs / "neon-coast.json").read_text())
    master["params"] = {**master["params"], **SYNTHWAVE_MASTER}
    (songs / "neon-coast-master.json").write_text(song_text(master))
    batch = {
        "title": "The song factory: synthwave and drum and bass",
        "made_by": "the song factory's validation run (a genre agent)",
        "date": "2026-11-27",
        "about": (
            "Songs made in the studio with nothing but its instruments, pressed in the real game, to prove the game "
            "can make these genres and to find what it lacks: one synthwave loop and two drum and bass loops (a "
            "liquid one programmed on the drum machine and the keyboard, a jungle one from the easy instruments "
            "only). Each says what was pressed, so you can make it yourself. What each genre taught and what the "
            "game lacked is in factory/categories/synthwave/ and factory/categories/drum-and-bass/."
        ),
        "items": items(),
    }
    (HERE / "batch.json").write_text(json.dumps(batch, indent=2, ensure_ascii=False) + "\n")
    print(f"wrote {len(batch['items'])} proposals")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--play", nargs="*", help="play these songs' sessions again in the game first")
    parser.add_argument("--shots", action="store_true", help="with --play: take the pictures too")
    args = parser.parse_args()
    for name in args.play or []:
        play(name, args.shots)
        keep(name)
    write()


if __name__ == "__main__":
    main()
