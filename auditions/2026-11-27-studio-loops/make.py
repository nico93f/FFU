#!/usr/bin/env python3
"""Two loops made in the studio with nothing but its instruments (package H of
iteration 6, docs/specs/08-easy-instruments.md): a house loop and a lo-fi
loop, each a session of presses played in the real game (`sessions.py`), the
song it left written out and put on the listening page.

    auditions/2026-11-27-studio-loops/make.py --play    play both sessions again
                                                        (hidden window, real time,
                                                        about a minute each) and
                                                        keep the songs they wrote
    auditions/2026-11-27-studio-loops/make.py           the rest, from what is kept
    tools/audition.sh --render 2026-11-27-studio-loops

writes, next to it:

    songs/<id>.json             the song the session left, as the game saved it
                                (plus how long to render it)
    songs/lofi-loop-tape.json   the lo-fi loop with the lo-fi song's tape and
                                filter on the master, which the studio cannot set
    presses/<name>.json         every press of the session, as data: when, at
                                which instrument, what (a part by its id or a
                                key), and how (a tap, held, let go, the wheel)
    presses/<name>.input.txt    the `tools/shot.sh` command that plays it
    batch.json                  the batch, for the listening page

The songs are not edited: every note, sound and level in them was put there by
a press. The one thing added to a song file is `"audition"` (how many bars to
render), which the renderer never sees.
"""

import argparse
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
sys.path.insert(0, str(HERE))
from session import FPS, OUT, frames_of, run  # noqa: E402
from sessions import RECIPES, SESSIONS  # noqa: E402

BATCH = HERE.name
# The song file each session's song is kept as.
IDS = {"house": "house-loop", "lofi": "lofi-loop"}
# What the studio's gear is called: by `Studio`'s variables (`go NAME`), and
# by the tools (`tap=NAME/...`).
GEAR = {
    "pot": "pot", "laptop": "studio_laptop", "lug": "lug", "chord_bar": "chord_bar",
    "crank": "crank", "keyboard": "studio_keyboard", "drums": "studio_drums",
}
# The lo-fi song's master (songs/lofi.json) but its volume: what the studio's
# song lacks. Read from the song, so it stays the game's.
LOFI_MASTER = {
    name: value for name, value in json.loads((ROOT / "songs" / "lofi.json").read_text())["params"].items()
    if name != "volume"
}


# --- the presses, as data --------------------------------------------------------------


def presses(name: str) -> list[dict]:
    """Every press of a session: `at` (seconds from the start) and `frame`
    (at 60 a second), the gear the player is at, and the action."""
    found = []
    gear = None
    for at, what in SESSIONS[name]:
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
    inputs, goes, _shots, last = frames_of(SESSIONS[name])
    return (
        "tools/shot.sh --realtime --frames {end} \\\n  --input {inputs} \\\n  --arg chords-bench=none \\\n"
        "  --arg chords-go={goes} \\\n  --arg chords-save={save}:res://.shots/studio-loops/{name}.json \\\n"
        "  --arg alien-seed=3 res://dev/chords.tscn\n"
    ).format(end=last + 40, inputs=",".join(inputs), goes=",".join(goes), save=last + 30, name=name)


# --- the songs -------------------------------------------------------------------------


def song_text(song: dict) -> str:
    # A note to a line, as the game writes songs.
    return re.sub(r"\[[-\d.,\s]+\]", lambda match: json.dumps(json.loads(match[0])), json.dumps(song, indent=1)) + "\n"


def keep(name: str) -> None:
    """The song a session wrote, kept in the batch."""
    song = json.loads((OUT / f"{name}.json").read_text())
    song["audition"] = {"bars": 8, "tail": 3.0}
    (HERE / "songs").mkdir(exist_ok=True)
    (HERE / "songs" / f"{IDS[name]}.json").write_text(song_text(song))


def with_tape() -> None:
    song = json.loads((HERE / "songs" / "lofi-loop.json").read_text())
    song["params"] = {**song["params"], **LOFI_MASTER}
    (HERE / "songs" / "lofi-loop-tape.json").write_text(song_text(song))


# --- the page ----------------------------------------------------------------------------


def recipe_text(name: str) -> str:
    return " ".join(f"{number}. {line}" for number, line in enumerate(RECIPES[name], 1))


ITEMS = [
    {
        "id": "house-loop",
        "kind": "song",
        "title": "A house loop, made in the studio",
        "about": (
            "Four bars of deep house in A minor at 124, made with nothing but the studio's instruments, pressed as "
            "you would press them (a script did the pressing, in the real game). The Bop Pot's house shuffle, the "
            "Lug's offbeat bass pumping under the kick, the Chord Bar's ninths on the one and the and of two, the "
            "Crank's glass pluck going up and down in sixteenths, over Top four (Am F Dm G). Twice round. What was "
            "pressed: " + recipe_text("house")
        ),
        "audio": ["house-loop.mp3"],
        "pictures": [],
        "source": "songs/house-loop.json",
        "replaces": None,
        "tags": ["house", "studio", "loop"],
        "group": "Made in the studio",
    },
    {
        "id": "lofi-loop",
        "kind": "song",
        "title": "A lo-fi loop, made in the studio",
        "about": (
            "Four bars of lo-fi in F major at 80, made the same way: the Bop Pot's ghost notes on the Vinyl kit, "
            "lazy, the Lug bouncing low, the Chord Bar's strummed ninths held through each bar (on Suitcase Rhodes, "
            "chosen on the studio keyboard: the Chord Bar's own six sounds do not include it), and a little falling "
            "tune pinned on the Crank's drum for the kalimba, over Sunday morning (Gm C F Dm). A plays it with the "
            "lo-fi song's tape and filter on the master (hiss, crackle, wow): the studio cannot set the master, so "
            "that take could not be made there. What was pressed: " + recipe_text("lofi")
        ),
        "audio": ["lofi-loop.mp3", "lofi-loop-tape.mp3"],
        "pictures": [],
        "source": "songs/lofi-loop.json",
        "replaces": None,
        "tags": ["lofi", "studio", "loop"],
        "group": "Made in the studio",
    },
]


def write() -> None:
    folder = HERE / "presses"
    folder.mkdir(exist_ok=True)
    for name in SESSIONS:
        data = {
            "song": f"songs/{IDS[name]}.json",
            "about": (
                "Every press that made this song, in order, from an empty studio song. `at` is seconds from the start "
                "of the session (`frame` at 60 a second); `gear` is the instrument the player is at, by the tools' "
                "name; `walk up` is walking up to it and focusing on it. A `click` is on one of its parts by id "
                "(`how`: a tap, or held and let go), a `key` on the computer keyboard (the instrument's own keys: "
                "see its 'As built' in docs/specs/08-easy-instruments.md), `wheel` turns the mouse wheel over a part "
                "that many clicks (down if negative), `drag to` moves the held pointer onto a part. Nothing waits "
                "for the music but the crank: it is held (key C) with REC on for at least the whole loop and a step, "
                "and every other change is heard at once."
            ),
            "presses": presses(name),
        }
        (folder / f"{name}.json").write_text(json.dumps(data, indent=1) + "\n")
        (folder / f"{name}.input.txt").write_text(command(name))
    with_tape()
    batch = {
        "title": "Made in the studio: a house loop and a lo-fi loop",
        "made_by": "package H of iteration 6",
        "date": "2026-11-27",
        "about": (
            "The test of iteration 6: a loop of each style made in the studio with nothing but its instruments (the "
            "laptop's chords, the Bop Pot, the Lug, the Chord Bar, the Crank, and the studio keyboard and drum machine "
            "for the mix), pressed in the real game. Each says exactly what was pressed, so you can make the same "
            "thing yourself."
        ),
        "items": ITEMS,
    }
    (HERE / "batch.json").write_text(json.dumps(batch, indent=2, ensure_ascii=False) + "\n")
    print(f"wrote {len(ITEMS)} proposals and the presses of {len(SESSIONS)} sessions")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--play", action="store_true", help="play the sessions again in the game first")
    parser.add_argument("--shots", action="store_true", help="with --play: take the pictures too")
    args = parser.parse_args()
    if args.play:
        for name in SESSIONS:
            run(name, args.shots)
            keep(name)
    write()


if __name__ == "__main__":
    main()
