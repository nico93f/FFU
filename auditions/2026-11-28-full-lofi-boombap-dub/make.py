#!/usr/bin/env python3
"""Iteration 7, package F, for lo-fi, boom bap, dub and the studio loops:
every song made a full song by pressing the studio's instruments and the
laptop's ARRANGE page, kept in its factory folder and put on the listening
page.

    auditions/2026-11-28-full-lofi-boombap-dub/play.py lofi/late-train    play one session (hidden, real time)
    auditions/2026-11-28-full-lofi-boombap-dub/make.py --keep lofi/late-train
                                        keep what that session wrote, in the song's folder
    auditions/2026-11-28-full-lofi-boombap-dub/make.py
                                        the presses, about.json and this batch, from what is kept
    tools/audition.sh --render 2026-11-28-full-lofi-boombap-dub

A song's folder, `factory/categories/<category>/songs/<song>/`, holds:

    song.json           the full song, exactly as the game saved it (`chords-save`):
                        the game's list of songs plays this
    loop.json           the loop it was made from (what `song.json` was before), for a
                        song the factory made; a shipped song's loop stays in `songs/`
    full_session.py     the session: every press, in order, with the recipe in words
    presses.json        every press of that session as data, and the arrangement made
    presses.input.txt   the `tools/shot.sh` command that plays it
    loop-presses.json   the loop's own presses, where there were some (was presses.json)
    structure.md        the plan (package F0) and, at its end, how it was pressed and came out
    about.json          {"title", "category", "verdict", "made", "length"}

Nothing in a song is edited by hand: every note, mute, lane and section was put
there by a press.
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
from play import CATEGORIES, FPS, OUT, folder, frames_of, session_of  # noqa: E402

BATCH = HERE.name
MADE = "2026-11-28"
GEAR_OF = {"pot": "pot", "laptop": "studio_laptop", "lug": "lug", "chord_bar": "chord_bar", "crank": "crank",
           "keyboard": "studio_keyboard", "drums": "studio_drums"}

SONGS = [
    {
        "song": "lofi/late-train",
        "genre": "lo-fi",
        "group": "Lo-fi",
        "about": (
            "Late train as a song: the piano and the shaker from the next room, the walk and the beat dropping in, "
            "the flute every other eight bars, and a bridge on new chords (ii V I vi: the one place the song lands "
            "home) with a ride instead of the hats and a flute line of its own; a break of the walk and the piano "
            "alone thrown into the echo, the bridge again, and the beat leaving as the mix goes muffled."
        ),
    },
    {
        "song": "lofi/lofi-full",
        "genre": "lo-fi",
        "group": "Lo-fi",
        "about": (
            "The shipped lo-fi song (Lo-fi starter) as a song: the beat alone muffled, the keys joining, the tune "
            "every other eight bars, a bridge on IV iii vi V with rolled ninths from the Chord Bar and a bass and "
            "a tune of its own, the hats out for its first half; a warped break of the keys and the tune, the "
            "bridge again, and an outro that drops a layer every two bars as the mix goes muffled."
        ),
    },
    {
        "song": "studio-loops/lofi-loop",
        "genre": "lo-fi",
        "group": "Lo-fi",
        "about": (
            "Package H's lo-fi loop made a song with one press: FROM A LOOP on the studio laptop's ARRANGE page, "
            "lo-fi's shape, as the button makes it (mutes and effects only, nothing new): the Rhodes alone from "
            "the next room, the beat and the bass, the kalimba every other eight, a break, a thin stretch without "
            "kick and bass, the drums leaving."
        ),
    },
    {
        "song": "studio-loops/lofi-loop-tape",
        "genre": "lo-fi",
        "group": "Lo-fi",
        "about": (
            "The lo-fi loop with tape as a record: two bars of the needle (hiss and crackle alone), the Rhodes "
            "from the next room, the verse, the kalimba, a bridge on I vi ii V (one press on the laptop: the bass, "
            "the Rhodes and the kalimba follow) with the Bop Pot's Lean back under it, a warped break, the bridge "
            "again, and the run-out groove."
        ),
    },
    {
        "song": "boom-bap/crate-dust",
        "genre": "boom bap",
        "group": "Boom bap",
        "about": (
            "Crate dust laid out for a rapper: the record alone through a small speaker, sixteen-bar verses with "
            "drop-outs on bars 8 and 16, a hook on the record's other bar (Fmaj7, Em7: the Chord Bar follows, a new "
            "bass on the kicks, the hat opening every bar) where the vibes come in, a break of the drums alone, "
            "then the bass, then the record alone, and the record thinning out at the end."
        ),
    },
    {
        "song": "boom-bap/boom-bap-full",
        "genre": "boom bap",
        "group": "Boom bap",
        "about": (
            "The shipped boom bap song as a song: the record alone, then the kick and snare under it; verses with "
            "the answers only in their second halves and drop-outs on 8 and 16; a hook with a phrase of its own in "
            "every bar and the hat opening every bar; a bridge that flips the record (Ebmaj7, Dm7, Gm7, the Chord "
            "Bar's stabs and a new bass, no hats); the record thinning out."
        ),
    },
    {
        "song": "dub/one-drop",
        "genre": "dub",
        "group": "Dub",
        "about": (
            "One drop as a dub version with a steppers switch: the drums, then the skank, a throw; the riddim; the "
            "melodica; the dub (drum and bass, the bass alone with the rim drowned in the echo, the bass held back "
            "and dropping in); sixteen bars of steppers (the kick on every beat, then swept away by HIGHS); the one "
            "drop coming back like a drop; the dub again; the riddim leaving and the echo ringing out alone."
        ),
    },
    {
        "song": "dub/dub-full",
        "genre": "dub",
        "group": "Dub",
        "about": (
            "The shipped dub song as a shortened discomix: the song first (a vocal line on the lead where the singer "
            "was, a chorus that lifts on G, A, Bm with its own skank, riff and phrase), then its dub (parts out, the "
            "echo washing, the riddim going underwater), the song once more, and the dub out into the echo."
        ),
    },
    {
        "song": "studio-loops/house-loop",
        "genre": "house",
        "group": "House",
        "about": (
            "Package H's house loop as a deep house track for a DJ: the kick, hats and shaker alone, a layer in "
            "every sixteen bars (the clap, the bass, the chords opening up, the arpeggio and a crash), a breakdown "
            "on Am G F G without kick or bass, a build with a snare roll, the filter opening and a riser, a 32-bar "
            "drop, the groove alone, and the DJ's outro back down to the kick and hats."
        ),
    },
]


def song_id(entry: dict) -> str:
    return entry["song"].split("/")[1]


def clock(seconds: float) -> str:
    return f"{int(seconds // 60)}:{int(round(seconds)) % 60:02d}"


def bars_of(song: dict, section: dict) -> int:
    """How long a section plays: its bars, or (none written) its loop's."""
    return section.get("bars") or max(1, section.get("length", song.get("length", 64)) // 16)


def length_of(song: dict) -> tuple[int, float]:
    """Bars and seconds of a song of sections, from its file."""
    sections = {section["name"]: section for section in song["sections"]}
    names = song.get("arrangement") or [section["name"] for section in song["sections"]]
    bars = 0
    for name in names:
        section = sections[name] if isinstance(name, str) else song["sections"][name]
        bars += bars_of(song, section)
    return bars, bars * 4 * 60.0 / song["tempo"]


def shape_of(song: dict) -> str:
    """The structure in plain words: "INTRO 4, VERSE 8, ..."."""
    sections = {section["name"]: section for section in song["sections"]}
    return ", ".join(f"{name} {bars_of(song, sections[name])}" for name in song["arrangement"])


# --- keeping what a session wrote ------------------------------------------------------------


def keep(song: str) -> None:
    """The song a session wrote, into its folder as `song.json`; the loop it
    was made from kept as `loop.json` (once), the loop's presses as
    `loop-presses.json`."""
    here = folder(song)
    saved = OUT / (song.replace("/", "-") + ".json")
    full = json.loads(saved.read_text())
    if full.get("format") != 2:
        raise SystemExit(f"{song}: {saved} is not a song of sections")
    current = here / "song.json"
    if current.exists() and json.loads(current.read_text()).get("format", 1) != 2 and not (here / "loop.json").exists():
        shutil.move(current, here / "loop.json")
    for old, new in (("presses.json", "loop-presses.json"), ("presses.input.txt", "loop-presses.input.txt")):
        if (here / old).exists() and not (here / new).exists():
            data = (here / old).read_text()
            if '"arrangement"' not in data:
                shutil.move(here / old, here / new)
    shutil.copyfile(saved, current)
    print(f"kept {current.relative_to(ROOT)}: {shape_of(full)}")


# --- the presses, as data --------------------------------------------------------------------


def presses(song: str) -> list[dict]:
    found = []
    gear = None
    for at, what in session_of(song).moments():
        entry: dict = {"at": at, "frame": max(1, round(at * FPS))}
        if what == "shot":
            continue
        if what.startswith("go "):
            gear = GEAR_OF[what[3:]]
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
            entry.update({"gear": target.split("/")[0], "action": "wheel", "part": target.split("/", 1)[1],
                          "clicks": int(clicks)})
        else:
            raise ValueError(f"{song}: what is {what!r}?")
        found.append(entry)
    return found


def command(song: str) -> str:
    made = session_of(song)
    inputs, goes, _shots, last = frames_of(made.moments())
    name = song.replace("/", "-")
    return (
        "tools/shot.sh --realtime --frames {end} \\\n  --input {inputs} \\\n  --arg chords-bench=none \\\n"
        "  --arg chords-go={goes} \\\n  --arg chords-save={save}:res://.shots/full-lofi-boombap-dub/{name}.json \\\n"
        "  --arg alien-seed=3 res://dev/chords.tscn\n"
    ).format(end=last + 40, inputs=",".join(inputs), goes=",".join(goes), save=last + 30, name=name)


# --- the batch -----------------------------------------------------------------------------


def song_text(song: dict) -> str:
    # A note to a line, as the game writes songs.
    return re.sub(r"\[[-\d.,\s]+\]", lambda match: json.dumps(json.loads(match[0])), json.dumps(song, indent=1)) + "\n"


def write() -> None:
    items = []
    (HERE / "songs").mkdir(exist_ok=True)
    for entry in SONGS:
        here = folder(entry["song"])
        if not (here / "song.json").exists():
            print(f"{entry['song']}: no full song kept yet, left out")
            continue
        full = json.loads((here / "song.json").read_text())
        if full.get("format") != 2:
            print(f"{entry['song']}: song.json is still the loop, left out")
            continue
        bars, seconds = length_of(full)
        made = session_of(entry["song"])
        about_file = here / "about.json"
        about = json.loads(about_file.read_text()) if about_file.exists() else {}
        about.update({
            "title": about.get("title") or song_id(entry).replace("-", " ").capitalize(),
            "category": entry["song"].split("/")[0],
            "verdict": "waiting",
            "made": about.get("made", MADE),
            "length": clock(seconds),
        })
        if "note" in about:
            about["note"] = (
                "The full song of the shipped song it extends, made by iteration 7's package F by pressing the "
                "studio's instruments and the laptop (structure.md, full_session.py, presses.json). Waiting for the "
                "user's verdict."
            )
        about_file.write_text(json.dumps(about, indent=2) + "\n")
        data = {
            "song": "song.json",
            "loop": "loop.json" if (here / "loop.json").exists() else about.get("extends", ""),
            "arrangement": shape_of(full),
            "bars": bars,
            "length": clock(seconds),
            "about": (
                "Every press that made the full song, in order, from the loop loaded off the game's list of songs. "
                "`at` is seconds from the start of the session (`frame` at 60 a second); `gear` is the instrument "
                "the player is at, by the tools' name; `walk up` is walking up to it and focusing on it. A `click` is "
                "on one of its parts by id (`how`: a tap, or held and let go), a `key` on the computer keyboard (the "
                "instrument's own keys, or the song list's), `wheel` turns the mouse wheel over a part that many "
                "clicks (down if negative), `drag to` moves the held pointer onto a part. Everything is pressed while "
                "the song is stopped."
            ),
            "recipe": made.recipe(),
            "presses": presses(entry["song"]),
        }
        (here / "presses.json").write_text(json.dumps(data, indent=1) + "\n")
        (here / "presses.input.txt").write_text(command(entry["song"]))
        (HERE / "songs" / f"{song_id(entry)}.json").write_text(song_text(full))
        title = about["title"]
        items.append({
            "id": song_id(entry),
            "kind": "song",
            "title": f"{title.removesuffix(', full')}, full ({about['length']})",
            "genre": entry["genre"],
            "length": about["length"],
            "about": (
                f"{entry['about']} {bars} bars, {about['length']}: {shape_of(full)}. "
                f"Made by pressing, in the studio, from the loop: {len(data['presses'])} presses (the recipe, the "
                f"presses and how it came out: {here.relative_to(ROOT)}/)."
            ),
            "audio": [f"{song_id(entry)}.mp3"],
            "pictures": [],
            "source": str((here / "song.json").relative_to(ROOT)),
            "replaces": None,
            "tags": [entry["genre"].replace(" ", "-"), "full-song", "factory", "studio", "sections"],
            "group": entry["group"],
        })
    batch = {
        "title": "Full songs: lo-fi, boom bap, dub and the studio loops",
        "made_by": "iteration 7, package F (the lo-fi, boom bap and dub agent)",
        "date": MADE,
        "about": (
            "Every loop of these categories made into a full song of sections, 2:24 to 5:10, by pressing the studio's "
            "instruments and the laptop's ARRANGE page in the real game (sections, lengths, names, mutes per bar, "
            "the five lanes of effects, each section's chords), with new material where the plan wanted it (a "
            "bridge, a hook, a chorus, a steppers kick, a snare roll). Each says its structure in plain words. These "
            "are what the game's list of songs plays now; the loops are kept beside them (loop.json). The songs, "
            "their sessions and their presses are in factory/categories/<genre>/songs/."
        ),
        "items": items,
    }
    (HERE / "batch.json").write_text(json.dumps(batch, indent=2, ensure_ascii=False) + "\n")
    print(f"wrote {len(items)} proposals")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--keep", nargs="+", metavar="CATEGORY/SONG", help="keep what these sessions wrote")
    args = parser.parse_args()
    if args.keep:
        for song in args.keep:
            keep(song)
    write()


if __name__ == "__main__":
    main()
