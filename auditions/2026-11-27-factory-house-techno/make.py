#!/usr/bin/env python3
"""The song factory's validation run for house and techno: songs made in the
studio by pressing its instruments (`sessions.py`, played by `play.py`), kept
in their categories' folders and put on the listening page.

    auditions/2026-11-27-factory-house-techno/make.py --play    play every session
                                                                again (hidden window,
                                                                real time, about a
                                                                minute each) and keep
                                                                the songs they wrote
    auditions/2026-11-27-factory-house-techno/make.py           the rest, from what is kept
    tools/audition.sh --render 2026-11-27-factory-house-techno

writes:

    factory/categories/<category>/songs/<song>/song.json         the song the session left, as
                                                                  the game saved it (loadable)
    factory/categories/<category>/songs/<song>/about.json        title, category, verdict, date
    factory/categories/<category>/songs/<song>/presses.json      every press, as data
    factory/categories/<category>/songs/<song>/presses.input.txt the `tools/shot.sh` command
    songs/<song>.json        the same song, plus how long to render it, for the page
    songs/third-shift-dub-master.json   Third shift with a dub master the studio cannot set
                                        (more echo feedback, a longer, darker reverb)
    batch.json               the batch, for the listening page

The songs are not edited: every note, sound and level in them was put there by
a press. The batch's copies add only `"audition"` (how many bars to render),
which the renderer never sees.
"""

import argparse
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
CATEGORIES = ROOT / "factory" / "categories"
sys.path.insert(0, str(HERE))
from play import FPS, OUT, frames_of, run  # noqa: E402
from sessions import SESSIONS  # noqa: E402
from studio import GEAR  # noqa: E402

BATCH = HERE.name
MADE = "2026-11-27"
# Each session's song: its category and its title.
SONGS = {
    "back-room-piano": ("house", "Back room piano"),
    "third-shift": ("techno", "Third shift"),
    "squelch": ("techno", "Squelch"),
}
# What the studio cannot set, for the second take of Third shift: dub techno's
# master (the echo's repeats and a longer, darker room).
DUB_MASTER = {"echo_feedback": 0.62, "reverb_time": 3.2, "reverb_damp": 0.7}


def folder(name: str) -> Path:
    category, _title = SONGS[name]
    return CATEGORIES / category / "songs" / name


# --- the presses, as data ----------------------------------------------------------------


def presses(name: str) -> list[dict]:
    """Every press of a session: `at` (seconds from the start) and `frame`
    (at 60 a second), the gear the player is at, and the action."""
    found = []
    gear = None
    for at, what in SESSIONS[name].moments():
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
        elif what.startswith("wheel="):
            target, clicks = what[6:].split("*")
            entry.update({"gear": target.split("/")[0], "action": "wheel", "part": target.split("/", 1)[1],
                          "clicks": int(clicks)})
        else:
            raise ValueError(f"{name}: what is {what!r}?")
        found.append(entry)
    return found


def command(name: str) -> str:
    inputs, goes, _shots, last = frames_of(SESSIONS[name].moments())
    return (
        "tools/shot.sh --realtime --frames {end} \\\n  --input {inputs} \\\n  --arg chords-bench=none \\\n"
        "  --arg chords-go={goes} \\\n  --arg chords-save={save}:res://.shots/factory-house-techno/{name}.json \\\n"
        "  --arg alien-seed=3 res://dev/chords.tscn\n"
    ).format(end=last + 40, inputs=",".join(inputs), goes=",".join(goes), save=last + 30, name=name)


# --- the songs -------------------------------------------------------------------------------


def song_text(song: dict) -> str:
    # A note to a line, as the game writes songs.
    return re.sub(r"\[[-\d.,\s]+\]", lambda match: json.dumps(json.loads(match[0])), json.dumps(song, indent=1)) + "\n"


def keep(name: str) -> None:
    """The song a session wrote, kept in its category, as the game wrote it."""
    text = (OUT / f"{name}.json").read_text()
    folder(name).mkdir(parents=True, exist_ok=True)
    (folder(name) / "song.json").write_text(text)


def for_the_page(name: str, extra_params: dict | None = None, suffix: str = "") -> None:
    song = json.loads((folder(name) / "song.json").read_text())
    if extra_params:
        song["params"] = {**song["params"], **extra_params}
    song["audition"] = {"bars": 8, "tail": 3.0}
    (HERE / "songs").mkdir(exist_ok=True)
    (HERE / "songs" / f"{name}{suffix}.json").write_text(song_text(song))


# --- the page ----------------------------------------------------------------------------------


def recipe_text(name: str) -> str:
    return " ".join(f"{number}. {line}" for number, line in enumerate(SESSIONS[name].recipe(), 1))


ABOUT = {
    "back-room-piano": (
        "Classic piano house in G dorian at 123, the early 90s New York and Chicago kind: four on the floor, an organ "
        "bass jumping octaves between the kicks and never on a beat, a piano comping on the offbeats and pushing "
        "each chord a sixteenth early over the bar line (Gm9 to C9, the dorian 'house change'), a swung shaker, "
        "bongos, a quiet string pad. Listen for the groove first: the swing on the shaker and the hats, the bongos "
        "answering, the claps and the ghost kick pushing into the top of the loop. Made by pressing (a script did "
        "the pressing, in the real game), on the Bop Pot's skeleton, the laptop's chords, the drum machine and the "
        "keyboard. What was pressed: "
    ),
    "third-shift": (
        "Hypnotic techno in F minor at 130: a reese bass rolling in the three sixteenths after every kick, ducked; "
        "sixteenth hats (the soft ones at 50 % chance, so no two bars are alike), an offbeat open hat and a ride; a "
        "clave every third sixteenth, sliding against the bar and lining up again only after four; one Fm9 dub "
        "stab drowned in the echo, its filter opening and closing over the loop; a drone. A plays it with a dub "
        "master the studio cannot set (more echo repeats, a longer, darker reverb). Made by pressing the drum "
        "machine, the keyboard and the laptop. What was pressed: "
    ),
    "squelch": (
        "Acid techno in E minor at 133: a 909-style beat, the Lug's sub holding the root and pumping under the "
        "kick, and an acid line written note by note on the keyboard, with accents and slides, its resonant filter "
        "sweeping open and shut over four bars while the notes repeat every two. Listen for the line's 'talk' on the "
        "accents and the glides out of the long notes. Made by pressing the drum machine, the keyboard, the Lug and "
        "the laptop. What was pressed: "
    ),
}


def items() -> list[dict]:
    found = []
    for name, (category, title) in SONGS.items():
        audio = [f"{name}.mp3"]
        if name == "third-shift":
            audio.append(f"{name}-dub-master.mp3")
        found.append({
            "id": name,
            "kind": "song",
            "title": f"{title} ({category})",
            "about": ABOUT[name] + recipe_text(name),
            "audio": audio,
            "pictures": [],
            "source": f"songs/{name}.json",
            "replaces": None,
            "tags": [category, "factory", "studio", "loop"],
            "group": "House" if category == "house" else "Techno",
        })
    return found


def write() -> None:
    for name, (category, title) in SONGS.items():
        place = folder(name)
        place.mkdir(parents=True, exist_ok=True)
        about = {"title": title, "category": category, "verdict": "waiting", "made": MADE}
        (place / "about.json").write_text(json.dumps(about, indent=2) + "\n")
        data = {
            "song": "song.json",
            "about": (
                "Every press that made this song, in order, from the studio's empty song. `at` is seconds from the "
                "start of the session (`frame` at 60 a second); `gear` is the instrument the player is at, by the "
                "tools' name; `walk up` is walking up to it and focusing on it. A `click` is on one of its parts by "
                "id (`how`: a tap, or held and let go), a `key` on the computer keyboard (the instrument's own keys: "
                "see its 'As built' in docs/specs/03-gear-in-the-world.md and 08-easy-instruments.md), `wheel` turns "
                "the mouse wheel over a part that many clicks (down if negative). Nothing waits for the music: "
                "everything is written while the loop is stopped, and PLAY comes last."
            ),
            "recipe": SESSIONS[name].recipe(),
            "presses": presses(name),
        }
        (place / "presses.json").write_text(json.dumps(data, indent=1) + "\n")
        (place / "presses.input.txt").write_text(command(name))
        if (place / "song.json").exists():
            for_the_page(name)
    if (folder("third-shift") / "song.json").exists():
        for_the_page("third-shift", DUB_MASTER, "-dub-master")
    batch = {
        "title": "Song factory: house and techno, made in the studio",
        "made_by": "the song factory's validation run (house and techno)",
        "date": MADE,
        "about": (
            "The song factory's first songs in two genres, each made in the studio by pressing its instruments (the "
            "laptop, the Bop Pot, the drum machine, the keyboard, the Lug) from an empty song, after researching how "
            "the genre is made: one house song and two techno songs. Each is a four-bar loop that plays for ever. "
            "Each says what was pressed, so you can make the same thing yourself. The research, the plans, every "
            "press as data (presses.json in each song's folder) and what the game lacked are in "
            "factory/categories/house and factory/categories/techno."
        ),
        "items": items(),
    }
    (HERE / "batch.json").write_text(json.dumps(batch, indent=2, ensure_ascii=False) + "\n")
    print(f"wrote {len(SONGS)} songs' presses and the batch")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--play", nargs="*", metavar="NAME", help="play these sessions again (all if none named)")
    parser.add_argument("--shots", action="store_true", help="with --play: take the pictures too")
    args = parser.parse_args()
    if args.play is not None:
        for name in args.play or list(SONGS):
            run(name, args.shots)
            keep(name)
    write()


if __name__ == "__main__":
    main()
