#!/usr/bin/env python3
"""Drums that play a tune, a ride beside a crash, a tambourine and a drum on a
loop of its own (iteration 16, package D), for the listening page.

Each proposal is a drum loop that could not be written before, and beside it,
as the "now" side (A on the page), the nearest the game could make before:
the same loop with every hit at one pitch, a ride without its crash, a shaker
where the tambourine is, a clave written out on the bar. Each plays alone for
two bars and then from the top with a quiet band (a bass and keys in A minor
over Top four at 122, house; or the techno bass at 130). This script writes,
next to it:

    songs/<id>.json              the loop that shows a proposal off
    songs/<id>.now.json          the same loop as the game could have it
    batch.json                   the batch, for the listening page

and the audio is made from the songs with

    python3 auditions/2026-11-30-drums/make.py
    tools/audition.sh --render 2026-11-30-drums

A drum hit's tune is its pitch: 60 is the drum as its knobs have it, each
step above or below a semitone (`[step, 67, 100, 1]` is up a fifth). A track
entry's "length" is its own loop in steps; one that is not whole bars runs
free against the bar. Nothing here touches the game: the sounds are the
game's own patches and kits.
"""

import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from make_songs import kits, patches, pitch  # noqa: E402

LIBRARY = patches()
KITS = kits()
DRUMS = ["kick", "snare", "clap", "hat", "open_hat", "tom", "perc", "cymbal", "cymbal_b"]
KINDS = {"cymbal_b": "cymbal"}
STEPS = 16
SONG_OWNED = {"pan": 0, "duck": 0, "mute": 0, "swing": 0, "offset": 0}
VELOCITY = {"1": 22, "2": 34, "3": 46, "4": 58, "5": 70, "6": 82, "7": 94, "8": 106, "9": 118, "X": 127}
DRUM_PITCH = 60

HOUSE_MASTER = {
    "volume": 0.8, "reverb_time": 1.4, "reverb_damp": 0.5, "reverb_level": 0.6, "echo_time": 3,
    "echo_feedback": 0.4,
}
HOUSE_KEY = {"root": 9, "scale": "minor"}


# --- sounds ------------------------------------------------------------------------


def game(kind: str, name: str) -> dict:
    """One of the game's own patches, as it is."""
    found = LIBRARY[(kind, name)]
    return {"name": found["name"], "for": kind, "params": dict(found["params"])}


def kit(name: str) -> dict[str, dict]:
    return {drum: game(KINDS.get(drum, drum), KITS[name][drum]) for drum in DRUMS}


# --- writing hits down ---------------------------------------------------------------


def grid(*bars: str, tunes: str = "") -> list[list[int]]:
    """Drum hits from a character a step ("9...5..."), and if `tunes` is
    given a character a step of it too: "." as tuned, "a" to "o" up 1 to 15
    semitones, "A" to "O" down as many. Bars and their tunes go round to the
    longest of the two."""
    found = []
    joined = "".join(text.replace(" ", "") for text in bars)
    turned = tunes.replace(" ", "")
    assert len(joined) % STEPS == 0, f"a bar has 16 steps: {bars!r}"
    for step, mark in enumerate(joined):
        if mark == ".":
            continue
        tune = 0
        if turned:
            letter = turned[step % len(turned)]
            if letter.islower():
                tune = ord(letter) - ord("a") + 1
            elif letter.isupper():
                tune = -(ord(letter) - ord("A") + 1)
        found.append([step, DRUM_PITCH + tune, VELOCITY[mark], 1])
    return found


def note(step: int, name: str, velocity: int, length: int) -> list[list[int]]:
    return [[step, pitch(name), velocity, length]]


def chord(step: int, names: str, velocity: int, length: int) -> list[list[int]]:
    return [item for name in names.split() for item in note(step, name, velocity, length)]


def bar(number: int, *groups: list[list[int]]) -> list[list[int]]:
    return [[item[0] + number * STEPS, *item[1:]] for group in groups for item in group]


def each_bar(per_bar: list, make) -> list[list[int]]:
    return [item for number, thing in enumerate(per_bar) for item in bar(number, make(thing))]


# --- songs ------------------------------------------------------------------------


def part(patch: dict, notes: list, length: int = 0, **mix) -> dict:
    """A track: a sound, where it sits in the mix, its notes, and a loop of its
    own if `length` is given."""
    params = {**SONG_OWNED, **patch["params"]}
    for param, value in mix.items():
        assert param in params, f"{patch['name']}: no parameter {param}"
        params[param] = value
    made = {"patch": patch["name"], "params": params, "notes": sorted(notes)}
    if length:
        made["length"] = length
    return made


def track_entry(track: str, entry: dict, muted: bool = False) -> dict:
    params = dict(entry["params"])
    if muted:
        params["mute"] = 1
    made = {"id": track}
    if "length" in entry:
        made["length"] = entry["length"]
    made.update({"patch": entry["patch"], "params": params, "notes": entry["notes"]})
    return made


def phrase(name: str, drums: dict[str, dict], band: dict[str, dict], tempo: float, alone: int = 2, bars: int = 4) -> dict:
    """A loop of four bars that shows the drums off: alone for `alone` bars,
    then from the top again for `bars` with `band` joining in."""
    song = {
        "format": 1,
        "name": name,
        "tempo": tempo,
        "swing": 0.0,
        "length": 4 * STEPS,
        "key": HOUSE_KEY,
        "params": dict(HOUSE_MASTER),
        "audition": {"tail": 2.5, "seed": 7},
    }
    tracks = [track_entry(track, entry) for track, entry in drums.items()]
    tracks += [track_entry(track, entry, muted=True) for track, entry in band.items()]
    song["sections"] = [{"bars": alone}, {"bars": bars, "tracks": [track_entry(track, entry) for track, entry in band.items()]}]
    song["tracks"] = tracks
    return song


# --- the batch ----------------------------------------------------------------------

ITEMS: list[dict] = []
SONGS: dict[str, dict] = {}


def propose(item_id: str, group: str, title: str, about: str, tags: list[str], drums: dict, now_drums: dict, band: dict, tempo: float) -> None:
    """A proposal and its "now" side: the nearest loop the game could make
    before (A on the page)."""
    assert item_id not in SONGS, f"two proposals are called {item_id}"
    SONGS[item_id] = phrase(title, drums, band, tempo)
    SONGS[f"{item_id}.now"] = phrase(title, now_drums, band, tempo)
    ITEMS.append(
        {
            "id": item_id,
            "kind": "song",
            "title": title,
            "about": about,
            "audio": [f"{item_id}.mp3", f"{item_id}.now.mp3"],
            "pictures": [],
            "source": f"songs/{item_id}.json",
            "replaces": None,
            "tags": ["drums", *tags],
            "group": group,
        }
    )


def flat(entry: dict) -> dict:
    """The same track with every hit at the drum's own tune."""
    return {**entry, "notes": [[step, DRUM_PITCH, *rest] for step, _, *rest in entry["notes"]]}


# ======================================================================================
# The band: Top four in A minor at 122 (house), a held bass at 130 (techno)
# ======================================================================================

TOP_FOUR = ["G3 B3 C4 E4", "G3 A3 C4 E4", "F3 A3 C4 E4", "E3 A3 B3 D4"]


def house_band() -> dict:
    keys = each_bar(TOP_FOUR, lambda names: chord(0, names, 70, 3) + chord(6, names, 62, 2) + chord(10, names, 66, 3))
    bass = each_bar(["A1", "F1", "D2", "G1"], lambda root: note(0, root, 100, 6) + note(8, root, 92, 5))
    return {
        "bass": part(game("synth", "Sub bass"), bass, level=0.26, duck=0.6),
        "keys": part(game("synth", "Velvet keys"), keys, level=0.08, duck=0.3, pan=-0.1),
    }


def techno_band() -> dict:
    bass = each_bar(["A1", "A1", "A1", "C2"], lambda root: [i for step in (2, 6, 10, 14) for i in note(step, root, 100, 2)])
    return {"bass": part(game("synth", "Sub bass"), bass, level=0.24, duck=0.7)}


HOUSE = 122
TECHNO = 130
HAND = kit("Hand percussion")
WAREHOUSE = kit("Warehouse")
CLUB = kit("Club")
DISCO = kit("Disco")

FOUR = grid(*["9...9...9...9..."] * 4)
CLAP = grid(*["....8.......8..."] * 4)
HATS = grid(*["5.4.5.4.5.4.5.4."] * 4)
OFF_HATS = grid(*["..7...7...7...7."] * 4)

HAND_DRUMS = "Hand drums and toms"
CYMBALS = "Cymbals and shakers"
LOOPS = "Loops of their own"

# --- a conga line that plays its tune --------------------------------------------------

# Low, high and the slap a fifth up: the tumbao's open tones answering, a
# bongo's martillo over it a fourth apart.
CONGAS = grid(
    "..6.7..8..6.7.5.", "..6.7..8..6.75..", "..6.7..8..6.7.5.", "..6.7..8.76.7.5.",
    tunes="....e..g....e.g.",
)
BONGOS = grid(*["7.4.6.4.7.4.6.4."] * 4, tunes="e...e...e...e...")
HAND_KICK = grid(*["8.......8......."] * 4)
congas = {
    "kick": part(HAND["kick"], HAND_KICK, level=0.7),
    "hat": part(HAND["hat"], HATS, level=0.4, pan=0.2),
    "tom": part(HAND["tom"], BONGOS, level=0.36, pan=0.35),
    "perc": part(HAND["perc"], CONGAS, level=0.5, pan=-0.25),
}
flat_congas = {track: flat(entry) for track, entry in congas.items()}
# Tuned up, the congas ring brighter and 1.8 dB louder to the ear: brought
# back to the one-pitch side's loudness.
congas["perc"] = part(HAND["perc"], CONGAS, level=0.34, pan=-0.25)
propose(
    "conga-tune", HAND_DRUMS, "Congas that play their tune",
    "The Hand percussion kit's warm conga playing a tumbao on three drums: the low one, the open tone a fourth up "
    "and the slap a fifth up, each hit tuned on the drum machine's TUNE pads; the bongos over it a fourth up on "
    "every beat. Before, a conga line was one pitch: A is the same rhythm with every hit at the drum's own tune.",
    ["congas", "bongos", "tune"],
    congas, flat_congas, house_band(), HOUSE,
)

# --- two toms answering low and high ---------------------------------------------------

# Tribal techno: a low tom, a high one answering a fifth and an octave up.
TOMS = grid(
    "..7...6...7.6...", "..7...6...7..86.", "..7...6...7.6...", "..7.6.6.7.6.8.9.",
    tunes="..A...g...A.l...",
)
toms = {
    "kick": part(WAREHOUSE["kick"], grid(*["9...9...9...9..."] * 4), level=0.85),
    "hat": part(WAREHOUSE["hat"], grid(*["4434443444344434"] * 4), level=0.32, pan=0.25),
    "open_hat": part(WAREHOUSE["open_hat"], OFF_HATS, level=0.22, pan=0.25),
    "tom": part(WAREHOUSE["tom"], TOMS, level=0.5),
}
propose(
    "toms-answer", HAND_DRUMS, "Toms that answer each other",
    "A tribal techno tom figure on the Warehouse kit's tom: a low tom (a semitone under the tom's own pitch) "
    "answered by a high one a fifth over it, and an octave over it at the end of each bar, each tom ringing on "
    "under the next (a tom has two voices now, one for each tune ringing). A is the same figure on one tom at one "
    "pitch, each hit cutting the last.",
    ["toms", "techno", "tune"],
    toms, {track: flat(entry) for track, entry in toms.items()}, techno_band(), TECHNO,
)

# --- a ride and a crash together --------------------------------------------------------

RIDE = grid(*["8.5.8.5.8.5.8.5."] * 4)
CRASH = grid("X...............", "................", "................", "............9...")
cymbals = {
    "kick": part(CLUB["kick"], FOUR, level=0.85),
    "clap": part(CLUB["clap"], CLAP, level=0.3),
    "open_hat": part(CLUB["open_hat"], OFF_HATS, level=0.18, pan=0.2),
    "cymbal": part(CLUB["cymbal"], CRASH, level=0.26),
    "cymbal_b": part(CLUB["cymbal_b"], RIDE, level=0.3, pan=-0.2),
}
ride_alone = {track: entry for track, entry in cymbals.items() if track != "cymbal_b"}
ride_alone["cymbal"] = part(CLUB["cymbal_b"], RIDE, level=0.3, pan=-0.2)
propose(
    "ride-and-crash", CYMBALS, "A ride and a crash in one loop",
    "A house loop on the Club kit with its crash on the one (and on the last bar's fourth beat into the next) and "
    "the House ride on the eighths, together: the second cymbal is a drum of its own now, a ninth row of pads. "
    "Before, the one cymbal was a ride or a crash: A is the same loop with the ride alone.",
    ["ride", "crash", "cymbal"],
    cymbals, ride_alone, house_band(), HOUSE,
)

# --- a tambourine in a house loop ------------------------------------------------------------

TAMBOURINE = grid(*["4.8.4.8.4.8.4.8."] * 3, "4.8.4.8.4.8.4X8.")
tambourine = {
    "kick": part(DISCO["kick"], FOUR, level=0.85),
    "clap": part(DISCO["clap"], CLAP, level=0.28),
    "hat": part(DISCO["hat"], HATS, level=0.32, pan=0.2),
    "perc": part(DISCO["perc"], TAMBOURINE, pan=-0.2),
}
shaker = dict(tambourine)
shaker["perc"] = part(game("perc", "Shaker"), TAMBOURINE, pan=-0.2)
propose(
    "tambourine-house", CYMBALS, "A tambourine in a house loop",
    "The new Tambourine (a percussion sound whose noise is jingles: the frame and two sizes of jingle rung each "
    "time they clash, clashing on for a moment after the hit, after Cook's shaker models) on the off-beats and the "
    "sixteenths, in the new Disco kit. A is the same loop with the Shaker, the nearest the game had.",
    ["tambourine", "house", "jingles"],
    tambourine, shaker, house_band(), HOUSE,
)

# --- a clave every three sixteenths, running free ----------------------------------------------

clave = {
    "kick": part(WAREHOUSE["kick"], grid(*["9...9...9...9..."] * 4), level=0.85),
    "hat": part(WAREHOUSE["hat"], grid(*["..6...6...6...6."] * 4), level=0.3, pan=0.25),
    "perc": part(game("perc", "Clave"), [[0, DRUM_PITCH, 100, 1]], length=3, level=0.32, pan=-0.2),
}
written = dict(clave)
written["perc"] = part(game("perc", "Clave"), grid(*["9..9..9..9..9..9"] * 4), level=0.32, pan=-0.2)
propose(
    "clave-three", LOOPS, "A clave every three sixteenths, running free",
    "The hypnotic techno staple: a clave on a loop of three sixteenths of its own (LENGTH, then the third pad of "
    "its row), so it runs free against the four-on-the-floor and lines up with the bar again only every three "
    "bars. Before, every drum looped the same bars: A is the clave written every third step in the bar, which "
    "starts again on every bar line (two hits back to back where the bar goes round).",
    ["clave", "techno", "polymeter"],
    clave, written, techno_band(), TECHNO,
)


# --- writing it all --------------------------------------------------------------------------------


def write() -> None:
    songs = HERE / "songs"
    for old in songs.glob("*.json") if songs.exists() else []:
        old.unlink()
    songs.mkdir(exist_ok=True)
    for name, song in SONGS.items():
        # A note to a line, as the game writes songs.
        text = re.sub(r"\[[-\d.,\s]+\]", lambda match: json.dumps(json.loads(match[0])), json.dumps(song, indent=1))
        (songs / f"{name}.json").write_text(text + "\n")
    batch = {
        "title": "Drums",
        "made_by": "iteration 16, package D",
        "date": "2026-11-30",
        "about": (
            "Drum loops the drum machine could not make before: hits tuned one by one (congas that play their tune, "
            "toms that answer each other, both ringing), a second cymbal (a ride and a crash in one loop), a "
            "tambourine among the percussion, and a drum on a loop of its own length (a clave every three "
            "sixteenths running free). Each has as A the nearest loop the game could make before."
        ),
        "items": ITEMS,
    }
    (HERE / "batch.json").write_text(json.dumps(batch, indent=2, ensure_ascii=False) + "\n")
    print(f"wrote {len(ITEMS)} proposals: {len(SONGS)} songs")


if __name__ == "__main__":
    write()
