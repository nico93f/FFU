#!/usr/bin/env python3
"""The song factory's validation run for lo-fi, boom bap and dub: a loop of
each, made in the studio by pressing its instruments in the real game, kept
in the factory's category folders and put on the listening page.

    auditions/2026-11-27-factory-lofi-boombap-dub/make.py --play   play every session again
                                                                   (hidden window, real time,
                                                                   one after the other) and
                                                                   keep the songs they wrote
    auditions/2026-11-27-factory-lofi-boombap-dub/make.py          the rest, from what is kept
    tools/audition.sh --render 2026-11-27-factory-lofi-boombap-dub

A song lives in `factory/categories/<category>/songs/<song>/`:

    session.py          the session: every press, in order, with the recipe in words
                        (written by hand; `play.py` plays it)
    song.json           the song the session left, exactly as the game saved it
                        (`chords-save`): loadable by the game
    about.json          {"title", "category", "verdict", "made"} for the game's song list
    presses.json        every press as data (when, at which instrument, what, how)
    presses.input.txt   the `tools/shot.sh` command that plays the session
    notes.md            the plan, the rounds, the numbers (written by hand)

and this batch takes them from there:

    songs/<id>.json         the song as kept, plus how long to render it
    songs/<id>-master.json  the same song with the master set (tape, filter, echo,
                            reverb) from the game's shipped song of the genre: the
                            studio cannot set the master, so that take could not be
                            made there
    batch.json              the batch, for the listening page

Nothing in a song is edited: every note, sound and level was put there by a
press. The master take adds the shipped song's master knobs and nothing else.
"""

import argparse
import json
import re
import shutil
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
sys.path.insert(0, str(HERE))
from play import CATEGORIES, FPS, OUT, frames_of, moments, run, words  # noqa: E402

BATCH = HERE.name
MADE = "2026-11-27"
# The tools' names of the studio's gear, by `Studio`'s variables (`go NAME`).
GEAR = {
    "pot": "pot", "laptop": "studio_laptop", "lug": "lug", "chord_bar": "chord_bar",
    "crank": "crank", "keyboard": "studio_keyboard", "drums": "studio_drums",
}


def shipped_master(song_file: str, extra: dict | None = None) -> dict:
    """The master knobs of a shipped song (but its volume): what the studio
    cannot set. Read from the song, so it stays the game's."""
    params = json.loads((ROOT / "songs" / song_file).read_text())["params"]
    return {**{name: value for name, value in params.items() if name != "volume"}, **(extra or {})}


SONGS = [
    {
        "song": "lofi/late-train",
        "title": "Late train (lo-fi)",
        "group": "Lo-fi",
        "tags": ["lofi", "factory", "studio", "loop"],
        "audition": {"bars": 8, "tail": 3.0},
        "master": ("songs/lofi.json", shipped_master("lofi.json")),
        "about": (
            "Four bars of lo-fi in B flat major at 76, made in the studio by pressing its instruments (a script "
            "pressed them, in the real game). The royal road progression (Ebmaj9 F9 Dm7 Gm9: IV V iii vi, never "
            "landing home, so it floats), the Bop Pot's lean-back groove made my own on the drum machine (ghost "
            "hats that swing harder than the kick, a ghost snare, a pickup and an open hat into the top of bar 4), "
            "the Lug walking in quarter notes on an upright, Felt piano rolled lazily on the one and the and of "
            "two, and a flute tune that asks in bars 1 and 2 and answers in 3 and 4. Listen for the walk and the "
            "flute. A is the same song with the shipped lo-fi song's tape and 6.5 kHz filter on the master, which "
            "the studio cannot set."
        ),
    },
    {
        "song": "boom-bap/crate-dust",
        "title": "Crate dust (boom bap)",
        "group": "Boom bap",
        "tags": ["boom-bap", "hiphop", "factory", "studio", "loop"],
        "audition": {"bars": 8, "tail": 3.0},
        "master": ("songs/boom-bap.json", shipped_master("boom-bap.json", {"tape_crackle": 0.2})),
        "about": (
            "Four bars of boom bap in A minor at 90, MPC-style swing (57 %), made in the studio by pressing its "
            "instruments. The Bop Pot's boom bap groove on a knocking kick and a break's cracking snare with a "
            "clap under it, hats dulled to 8 kHz like a sampler, a conga; a round bass written by hand on every "
            "kick (boom, boom-boom); Dusty keys stabbing on the one and the and of two like a chopped record "
            "over Am7 Am7 Dm7 Em7; two vibraphone answers. The drums lead: kick and snare are the loudest things "
            "in it. A adds the shipped boom bap song's master (tape drive, a 9 kHz filter) and a little crackle."
        ),
    },
    {
        "song": "dub/one-drop",
        "title": "One drop (dub)",
        "group": "Dub",
        "tags": ["dub", "reggae", "factory", "studio", "loop"],
        "audition": {"bars": 8, "tail": 5.0},
        "master": ("songs/dub.json", shipped_master("dub.json")),
        "about": (
            "A dub riddim in G minor at 72 (each bar is two bars of reggae), Gm and F, made in the studio by "
            "pressing its instruments. A one drop programmed by hand on the drum machine (kick and rim together "
            "on the drop and nothing on the one, swung hats, a ghost rim, a conga and a tom pickup, the rim and "
            "conga sent to the echo); a sub bass riff written a step at a time, with holes; the Chord Bar's STABS "
            "as an organ skank on every and, into the echo; a hollow lead for a melodica, twice, drowned in echo. "
            "A is the same song with the shipped dub song's master: tape, a longer reverb, the echo feeding back "
            "harder (0.55 against 0.45). Dub's real tricks, throwing single hits into the echo and dropping parts "
            "in and out, cannot be made in a loop here: see the walls."
        ),
    },
]


def song_id(entry: dict) -> str:
    return entry["song"].split("/")[1]


def folder(entry: dict) -> Path:
    category, song = entry["song"].split("/")
    return CATEGORIES / category / "songs" / song


# --- the presses, as data --------------------------------------------------------------


def presses(song: str) -> list[dict]:
    """Every press of a session: `at` (seconds from the start) and `frame`
    (at 60 a second), the gear the player is at, and the action."""
    found = []
    gear = None
    for at, what in moments(song):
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
            raise ValueError(f"{song}: what is {what!r}?")
        found.append(entry)
    return found


def command(song: str) -> str:
    inputs, goes, _shots, last = frames_of(moments(song))
    name = song.replace("/", "-")
    return (
        "tools/shot.sh --realtime --frames {end} \\\n  --input {inputs} \\\n  --arg chords-bench=none \\\n"
        "  --arg chords-go={goes} \\\n  --arg chords-save={save}:res://.shots/factory-lofi-boombap-dub/{name}.json \\\n"
        "  --arg alien-seed=3 res://dev/chords.tscn\n"
    ).format(end=last + 40, inputs=",".join(inputs), goes=",".join(goes), save=last + 30, name=name)


# --- the songs -------------------------------------------------------------------------


def song_text(song: dict) -> str:
    # A note to a line, as the game writes songs.
    return re.sub(r"\[[-\d.,\s]+\]", lambda match: json.dumps(json.loads(match[0])), json.dumps(song, indent=1)) + "\n"


def keep(entry: dict) -> None:
    """The song a session wrote, kept in its folder exactly as saved."""
    saved = OUT / (entry["song"].replace("/", "-") + ".json")
    shutil.copyfile(saved, folder(entry) / "song.json")


def batch_songs(entry: dict) -> None:
    song = json.loads((folder(entry) / "song.json").read_text())
    song["audition"] = entry["audition"]
    (HERE / "songs").mkdir(exist_ok=True)
    (HERE / "songs" / f"{song_id(entry)}.json").write_text(song_text(song))
    song["params"] = {**song["params"], **entry["master"][1]}
    (HERE / "songs" / f"{song_id(entry)}-master.json").write_text(song_text(song))


def recipe_text(song: str) -> str:
    return " ".join(f"{number}. {line}" for number, line in enumerate(words(song), 1))


def write() -> None:
    items = []
    for entry in SONGS:
        here = folder(entry)
        category = entry["song"].split("/")[0]
        about = {"title": entry["title"].split(" (")[0], "category": category, "verdict": "waiting", "made": MADE}
        (here / "about.json").write_text(json.dumps(about, indent=2) + "\n")
        data = {
            "song": "song.json",
            "about": (
                "Every press that made this song, in order, from an empty studio song. `at` is seconds from the "
                "start of the session (`frame` at 60 a second); `gear` is the instrument the player is at, by the "
                "tools' name; `walk up` is walking up to it and focusing on it. A `click` is on one of its parts "
                "by id (`how`: a tap, or held and let go), a `key` on the computer keyboard (the instrument's own "
                "keys), `wheel` turns the mouse wheel over a part that many clicks (down if negative), `drag to` "
                "moves the held pointer onto a part. Nothing waits for the music: everything is pressed while the "
                "song is stopped, and PLAY comes last."
            ),
            "recipe": words(entry["song"]),
            "presses": presses(entry["song"]),
        }
        (here / "presses.json").write_text(json.dumps(data, indent=1) + "\n")
        (here / "presses.input.txt").write_text(command(entry["song"]))
        batch_songs(entry)
        items.append({
            "id": song_id(entry),
            "kind": "song",
            "title": entry["title"],
            "about": (
                entry["about"] + " What was pressed: " + recipe_text(entry["song"])
                + f" The song, its presses and notes: {folder(entry).relative_to(ROOT)}/."
            ),
            "audio": [f"{song_id(entry)}.mp3", f"{song_id(entry)}-master.mp3"],
            "pictures": [],
            "source": str((folder(entry) / "song.json").relative_to(ROOT)),
            "replaces": None,
            "tags": entry["tags"],
            "group": entry["group"],
        })
    batch = {
        "title": "Song factory: lo-fi, boom bap and dub, made in the studio",
        "made_by": "the song factory's validation run (lo-fi, boom bap and dub agent)",
        "date": MADE,
        "about": (
            "The factory's first try at three genres: a loop each, researched, planned and then made in the "
            "studio with nothing but its instruments, pressed in the real game (the Bop Pot, the drum machine, "
            "the laptop, the Lug, the Chord Bar and the studio keyboard). Each says what was pressed, so you can "
            "make it yourself. Each has a second take (A) with the master the studio cannot set (tape, filter, "
            "echo), borrowed from the game's shipped song of the genre. The songs, their presses and the notes "
            "are in factory/categories/<genre>/songs/."
        ),
        "items": items,
    }
    (HERE / "batch.json").write_text(json.dumps(batch, indent=2, ensure_ascii=False) + "\n")
    print(f"wrote {len(items)} proposals and their songs' folders")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--play", nargs="*", metavar="CATEGORY/SONG",
                        help="play these sessions again in the game first (all if none is named)")
    parser.add_argument("--shots", action="store_true", help="with --play: take the pictures too")
    args = parser.parse_args()
    if args.play is not None:
        for entry in SONGS:
            if not args.play or entry["song"] in args.play:
                run(entry["song"], args.shots)
                keep(entry)
    write()


if __name__ == "__main__":
    main()
