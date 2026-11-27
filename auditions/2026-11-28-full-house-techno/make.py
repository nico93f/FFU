#!/usr/bin/env python3
"""The song factory's full house and techno songs (iteration 7, package F):
each loop made into a whole song in the studio by pressing its instruments
and the laptop's ARRANGE page (`sessions.py`, played by `play.py`), kept in
its category's folder and put on the listening page.

    auditions/2026-11-28-full-house-techno/make.py --play          play every session again (hidden
                                                                    window, real time, under a minute
                                                                    each) and keep the songs
    auditions/2026-11-28-full-house-techno/make.py --play squelch  just that one
    auditions/2026-11-28-full-house-techno/make.py                 the rest, from what is kept
    tools/audition.sh --render 2026-11-28-full-house-techno

writes, for each song's folder in `factory/categories/<category>/songs/`:

    loop.json                 the loop the full song was made from, as it was (the factory's own songs:
                              their old song.json; once only)
    loop.presses.json         the presses that made the loop (their old presses.json; once only)
    loop.presses.input.txt
    song.json                 the full song, as the game saved it: the game's list plays it
    about.json                verdict "waiting" and the song's length
    presses.json              every press that made the full song, from the loop, as data
    presses.input.txt         the `tools/shot.sh` command that presses them

and here `songs/<name>.json` (the same songs, for the page) and `batch.json`.
The songs are not edited: everything in them was put there by a press.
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
from play import OUT, frames_of, run  # noqa: E402
from sessions import SESSIONS  # noqa: E402
from studio import GEAR  # noqa: E402

BATCH = HERE.name
MADE = "2026-11-28"
# Each session: its category, the title on the page, and whether its loop
# is a factory song of its own (its folder holds it) or a shipped one.
SONGS = {
    "back-room-piano": ("house", "Back room piano, full", True),
    "house-full": ("house", "House, full", False),
    "third-shift": ("techno", "Third shift, full", True),
    "squelch": ("techno", "Squelch, full", True),
    "techno-full": ("techno", "Techno, full", False),
}


def folder(name: str) -> Path:
    return ROOT / SESSIONS[name]().folder


def length_of(song: dict) -> tuple[int, str]:
    """Bars and m:ss of a song of sections, from its top to its end."""
    bars = {section["name"]: section.get("bars", 0) or 4 for section in song["sections"]}
    total = sum(bars[name] for name in song["arrangement"])
    seconds = round(total * 4 * 60 / song["tempo"])
    return total, f"{seconds // 60}:{seconds % 60:02d}"


# --- the presses, as data ----------------------------------------------------------------


def presses(name: str) -> list[dict]:
    """Every press of a session: `frame` (at 60 a second) and `at` (seconds
    from the start), the gear the player is at, and the action."""
    found = []
    # Before the first walk the keys go to the list of songs.
    gear = "songs"
    for frame, what in SESSIONS[name]().moments():
        entry: dict = {"frame": frame, "at": round(frame / 60, 3)}
        if what == "shot":
            continue
        if what.startswith("go "):
            gear = GEAR[what[3:]]
            entry.update({"gear": gear, "action": "walk up"})
        elif what.startswith("key="):
            key = what[4:]
            how = {"+": "hold", "-": "let go"}.get(key[-1], "tap") if len(key) > 1 else "tap"
            entry.update({"gear": gear, "action": "key", "key": key.rstrip("+-") if how != "tap" else key, "how": how})
        elif what.startswith(("tap=", "move=")):
            target = what.split("=", 1)[1]
            how = {"+": "hold", "-": "let go"}.get(target[-1], "tap")
            target = target.rstrip("+-") if how != "tap" else target
            if what.startswith("move="):
                how = "drag onto"
            part_gear, _, part = target.partition("/")
            entry.update({"gear": part_gear if part else "songs", "action": "click", "part": part or target, "how": how})
        elif what.startswith("wheel="):
            target, clicks = what[6:].split("*")
            entry.update({"gear": target.split("/")[0], "action": "wheel", "part": target.split("/", 1)[1],
                          "clicks": int(clicks)})
        else:
            raise ValueError(f"{name}: what is {what!r}?")
        found.append(entry)
    return found


def command(name: str) -> str:
    inputs, goes, _shots, last = frames_of(SESSIONS[name]().moments())
    return (
        "tools/shot.sh --realtime --frames {end} \\\n  --input {inputs} \\\n  --arg chords-bench=none \\\n"
        "  --arg chords-go={goes} \\\n  --arg chords-save={save}:res://.shots/full-house-techno/{name}.json \\\n"
        "  --arg alien-seed=3 res://dev/chords.tscn\n"
    ).format(end=last + 40, inputs=",".join(inputs), goes=",".join(goes), save=last + 30, name=name)


# --- the songs -------------------------------------------------------------------------------


def song_text(song: dict) -> str:
    # A note to a line, as the game writes songs.
    return re.sub(r"\[[-\d.,\s]+\]", lambda match: json.dumps(json.loads(match[0])), json.dumps(song, indent=1)) + "\n"


def keep(name: str) -> None:
    """The song a session wrote, kept in its folder as the game wrote it; a
    factory song's loop (and its presses) kept beside it the first time."""
    place = folder(name)
    place.mkdir(parents=True, exist_ok=True)
    if SONGS[name][2]:
        for old, new in (("song.json", "loop.json"), ("presses.json", "loop.presses.json"),
                         ("presses.input.txt", "loop.presses.input.txt")):
            if (place / old).is_file() and not (place / new).is_file():
                shutil.copyfile(place / old, place / new)
    (place / "song.json").write_text((OUT / f"{name}.json").read_text())


def for_the_page(name: str) -> None:
    song = json.loads((folder(name) / "song.json").read_text())
    song["audition"] = {"tail": 4.0}
    (HERE / "songs").mkdir(exist_ok=True)
    (HERE / "songs" / f"{name}.json").write_text(song_text(song))


# --- the page ----------------------------------------------------------------------------------


def recipe_text(name: str) -> str:
    return " ".join(f"{number}. {line}" for number, line in enumerate(SESSIONS[name]().recipe(), 1))


# The structure in plain words, for the page: what each section is.
ABOUT = {
    "back-room-piano": (
        "Back room piano, the classic piano house loop (G dorian, 123), made into a club mix of 184 bars. INTRO 16: "
        "the DJ's, drums only, a layer every 8 (kick, hat and shaker; the clap and the open hat; the bongos). "
        "GROOVE 16: the organ bass in, a throw at the end. PIANO 16: the comp in. FULL 16: the pad, a crash. BREAK "
        "16: no kick, no bass, the piano comping on four new chords descending through the mode (Fmaj9, Bbmaj9, "
        "Am9, Dm9) under the pad, the clap, hats and percussion coming back halfway. BUILD 8: the loop's chords "
        "back, a snare roll getting faster over the last four bars and the highs thinning (the riser). DROP 32: "
        "everything on the one with a crash, and a snare under the clap. DROP DOWN 16: the groove alone, the piano "
        "teasing back. FULL 16 again. OUTRO 32: the intro in reverse. "
    ),
    "house-full": (
        "The shipped house song (A minor, 124) made into a DJ tool of 192 bars with one long breakdown. INTRO 32: "
        "kick and hats, the clap and open hat at 9 and 17, the bass for the last 8, the roll only at 16 and 32. "
        "MAIN 32: the stabs, the hook from bar 17, the crash on 1 and 17, the roll every 8. BREAK 16: no kick, new "
        "chords (Fmaj7, G, Am7, Am7: VI VII i) as stabs over one pluck bass root a bar, the hook over them, the "
        "hats back at 9, the filter closing over the last 4. BUILD 8: the filter opening from shut, a snare roll "
        "and the highs thinning into the drop. DROP 32. DROP DOWN 8: kick, hats, clap and bass, the roll thrown "
        "into the echo. DROP 32 again. OUTRO 32: the hook out, the stabs, the bass, down to kick and hat. "
    ),
    "third-shift": (
        "Third shift, the hypnotic techno loop (F minor, 130), made into 216 bars (6:39) where the kick almost "
        "never stops. INTRO 32: kick and hats, the open hat at 9, the clave at 17, the clap and the ride at 25, a "
        "throw into the groove. GROOVE 32: the rolling reese in, the toms at 17. MAIN 32: the dub stab, the drone "
        "at 17. BREAK 16: the kick and the clap out, the stab, drone, hats and clave going down into a closed "
        "filter for 8 bars and coming back up for 8 with the reese rolling again under it, the ride back for the "
        "last 4, the roll thrown into the echo. DROP 32: the kick back. DIP 8: the "
        "kick and bass out for 4 bars. PEAK 32: the drone moves (F minor turns into D flat over F), two stabs a "
        "bar, the whole room chopped by the gate for its last 2 bars. OUTRO 32: out a layer every 8. "
    ),
    "squelch": (
        "Squelch, the acid techno loop (E minor, 133), made into 192 bars (5:46). INTRO 32: kick and hats, the clap "
        "at 17, the sub and the acid line at 25. LINE 32: the line turning its own four-bar sweep, the highs "
        "thinning its last 4 bars. ACID 32: a "
        "second acid voice, a wavetable one, an octave over the first, crashes on 1 and 17, the filter closing "
        "into the break. BREAK 16: no kick, no sub, the line and the hats alone with the filter opening over 12 "
        "bars like a hand on the line's cutoff, then held into the echo. BUILD 8: a snare roll and the highs "
        "thinning. ACID 2 40: a new acid line, more syncopated, the flat seventh pulling, on both voices; a filter "
        "dip and a crash at 17, crashes at 1 and 33, a throw at the end. OUTRO 32: the loop's line, closing down "
        "and gone at 17, down to kick and hats. "
    ),
    "techno-full": (
        "The shipped techno song (G minor, 132) made into peak-time techno of 224 bars (6:47) with a Detroit turn "
        "in the break. INTRO 32: kick and hats, the open hat, clave, clap and toms coming in, the roll at 32 and a "
        "throw. GROOVE 32: the rolling sub, the stab at 17. MAIN 32: the three-against-four pluck, a crash, a "
        "throw into the break. BREAK 16: no kick, the stab on new chords (E flat, F, then G minor: VI VII i) with "
        "the hats and the clave, washed into the echo at bar 7, the pluck and the clap back at 9. BUILD 8: the "
        "filter opening, "
        "a snare roll, the highs thinning. DROP 32: crashes at 1 and 17. DIP 8: the kick and sub out for 4 bars, "
        "a throw. PEAK 32: the toms in every bar, the gate over the last 2. OUTRO 32: down to kick and hats. "
    ),
}


def items() -> list[dict]:
    found = []
    for name, (category, title, _own) in SONGS.items():
        song = json.loads((folder(name) / "song.json").read_text())
        bars, minutes = length_of(song)
        found.append({
            "id": name,
            "kind": "song",
            "title": f"{title} ({category}, {minutes})",
            "about": (
                ABOUT[name] + f"{bars} bars, {minutes}. Made by pressing in the studio: the loop loaded off the "
                "game's list, its sections on the laptop's ARRANGE page, the new material on the instruments. What "
                "was pressed: " + recipe_text(name)
            ),
            "audio": [f"{name}.mp3"],
            "pictures": [],
            "source": f"songs/{name}.json",
            "replaces": None,
            "tags": [category, "factory", "studio", "full song", minutes],
            "group": "House" if category == "house" else "Techno",
        })
    return found


def write() -> None:
    for name, (category, title, _own) in SONGS.items():
        place = folder(name)
        if not (place / "song.json").is_file():
            print(f"{name}: no song yet (make.py --play {name})")
            continue
        song = json.loads((place / "song.json").read_text())
        _bars, minutes = length_of(song)
        about = json.loads((place / "about.json").read_text()) if (place / "about.json").is_file() else {}
        if SONGS[name][2]:
            # The loop was the user's to judge, and was kept.
            about.setdefault("loop_verdict", about.get("verdict", "kept") if about.get("verdict") != "waiting" else "kept")
        about.update({"category": category, "verdict": "waiting", "length": minutes})
        about.setdefault("title", title.replace(", full", ""))
        about.setdefault("made", MADE)
        about.pop("note", None)
        about["full"] = (
            f"The full song (iteration 7, package F, {MADE}), pressed in the studio from the loop; batch {BATCH}."
            + (" The loop is loop.json." if SONGS[name][2] else f" The loop is {about.get('extends')}.")
        )
        (place / "about.json").write_text(json.dumps(about, indent=2) + "\n")
        data = {
            "song": "song.json",
            "loop": "loop.json" if SONGS[name][2] else about.get("extends"),
            "about": (
                "Every press that made the full song, in order, from the loop loaded off the game's list. `frame` "
                "is when, at 60 a second from the start of the session (`at` in seconds); `gear` is the instrument "
                "the player is at, by the tools' name; `walk up` is walking up to it and focusing on it. A `click` "
                "is on one of its parts by id (`how`: a tap, held, dragged onto, let go: a drag along a row of the "
                "ARRANGE page's grid or a lane), a `key` on the computer keyboard (`songs` is the list of songs), "
                "`wheel` turns the mouse wheel over a part that many clicks (down if negative). The laptop's "
                "ARRANGE page and its ids are in docs/specs/11-song-structure.md, 'As built by package B'. Nothing "
                "waits for the music: everything is written while the studio's song is stopped."
            ),
            "recipe": SESSIONS[name]().recipe(),
            "presses": presses(name),
        }
        (place / "presses.json").write_text(json.dumps(data, indent=1) + "\n")
        (place / "presses.input.txt").write_text(command(name))
        for_the_page(name)
    batch = {
        "title": "Song factory: house and techno, full songs",
        "made_by": "the song factory, iteration 7 package F (house and techno)",
        "date": MADE,
        "about": (
            "The house and techno songs of the game's list made into whole songs, 5:46 to 6:47 long, with the "
            "club's structure: the DJ's 32 bars of drums at each end, layers in and out every 8 or 16 bars, a break "
            "around a third of the way in with new chords or a filter moving, builds with a snare roll and the "
            "highs thinning, drops with a crash, a dip of the kick later on. Each was made in the studio by "
            "pressing: the loop loaded off the list, its sections, lengths, names, mutes and lanes on the laptop's "
            "ARRANGE page, and the new material (a break's chords and parts, rolls, crashes, a peak's drone, a "
            "second acid line) on the laptop's chords page, the keyboard and the drum machine. Each says its "
            "structure and what was pressed. The plans (structure.md), every press as data (presses.json), the "
            "loops (loop.json) and what the game lacked (walls.md) are in factory/categories/house and techno."
        ),
        "items": items(),
    }
    (HERE / "batch.json").write_text(json.dumps(batch, indent=2, ensure_ascii=False) + "\n")
    print(f"wrote {len(SONGS)} songs' presses and the batch")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--play", nargs="*", metavar="NAME", help="play these sessions again (all if none named)")
    parser.add_argument("--shots", action="store_true", help="with --play: take the pictures too")
    parser.add_argument("--keep", nargs="*", metavar="NAME",
                        help="keep the songs the sessions wrote last (in .shots/full-house-techno/) without playing")
    args = parser.parse_args()
    if args.play is not None:
        for name in args.play or list(SONGS):
            run(name, args.shots)
            keep(name)
    if args.keep is not None:
        for name in args.keep or list(SONGS):
            keep(name)
    write()


if __name__ == "__main__":
    main()
