#!/usr/bin/env python3
"""Rebuild the song templates in songs/ from the patches in patches/.

A song file carries its own parameter values and does not depend on patch
files (see docs/specs/02-notes-and-lofi.md). This script is where the shipped
templates are written down in a readable form: which kit the drums use and
which patch each other track uses, what the song changes on top of that, and
the notes by name. Run it after changing a patch, a kit or a song below; it
overwrites songs/empty.json, songs/starter.json and songs/lofi.json, so edit
those songs here, not there.

    tools/make_songs.py

Then look at the result with tools/render.sh --song songs/lofi.json.
"""

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DRUMS = ["kick", "snare", "clap", "hat", "open_hat", "tom", "perc", "cymbal"]
SYNTHS = ["bass", "keys", "lead"]
TRACKS = DRUMS + SYNTHS
# Every drum is a kind of its own; the three synths share one.
KINDS = {**{track: track for track in DRUMS}, **{track: "synth" for track in SYNTHS}}
NOTE_NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def pitch(name: str) -> int:
    """'C4' is 60, 'F#2' is 42, 'Bb3' is 58."""
    letter, rest = name[0], name[1:]
    semitone = NOTE_NAMES[letter]
    while rest[0] in "#b":
        semitone += 1 if rest[0] == "#" else -1
        rest = rest[1:]
    return 12 * (int(rest) + 1) + semitone


def patches() -> dict[str, dict]:
    found = {}
    for path in sorted((ROOT / "patches").glob("*/*.json")):
        patch = json.loads(path.read_text())
        found[(patch["for"], patch["name"])] = patch
    return found


def kits() -> dict[str, dict[str, str]]:
    """Each kit's patch names by drum track, by the kit's name."""
    found = {}
    for path in sorted((ROOT / "kits").glob("*.json")):
        kit = json.loads(path.read_text())
        found[kit["name"]] = kit["patches"]
    return found


def hits(
    steps_and_velocities: dict[int, int],
    chances: dict[int, int] | None = None,
    nudges: dict[int, int] | None = None,
    repeats: dict[int, int] | None = None,
) -> list[list[int]]:
    """Drum hits: {step: velocity}, and optionally {step: chance in percent},
    {step: nudge in hundredths of a step, negative is early} and {step: how
    many times it is hit inside the step}. A note is written only as long as
    it needs to be: [step, pitch, velocity, length, chance, nudge, repeat]."""
    notes = []
    for step, velocity in sorted(steps_and_velocities.items()):
        extra = [(chances or {}).get(step, 100), (nudges or {}).get(step, 0), (repeats or {}).get(step, 1)]
        while extra and extra[-1] == [100, 0, 1][len(extra) - 1]:
            extra.pop()
        notes.append([step, 60, velocity, 1, *extra])
    return notes


def line(step: int, name: str, velocity: int, length: int) -> list[int]:
    return [step, pitch(name), velocity, length]


def chord(step: int, names: str, velocity: int, length: int) -> list[list[int]]:
    """A chord, lowest note first. The top notes are played a little softer
    than the bottom one, the way a hand does."""
    notes = names.split()
    return [line(step, name, velocity - 4 * index, length) for index, name in enumerate(notes)]


def bars(*per_bar: dict[int, int]) -> dict[int, int]:
    """Joins one {step: velocity} per bar into one pattern."""
    joined = {}
    for bar, steps in enumerate(per_bar):
        for step, velocity in steps.items():
            joined[bar * 16 + step] = velocity
    return joined


# --- the songs -------------------------------------------------------------

EMPTY = {
    "file": "empty.json",
    "name": "Empty",
    "tempo": 100,
    "swing": 0.0,
    "length": 16,
    "key": {"root": 0, "scale": "major"},
    "params": {},
    "kit": "Punchy",
    "tracks": {
        "bass": {"patch": "Round bass", "params": {"duck": 0.4}},
        "keys": {"patch": "Dusty keys", "params": {"duck": 0.2}},
        "lead": {"patch": "Soft lead", "params": {"duck": 0.2}},
    },
}

# The first prototype's loop, in A minor pentatonic.
STARTER = {
    "file": "starter.json",
    "name": "Starter",
    "tempo": 118,
    "swing": 0.0,
    "length": 16,
    "key": {"root": 9, "scale": "minor_pentatonic"},
    "params": {},
    "kit": "Punchy",
    "tracks": {
        "kick": {"notes": hits({0: 100, 4: 100, 8: 100, 12: 100})},
        "snare": {"notes": hits({4: 100, 12: 100})},
        "hat": {"notes": hits({2: 100, 6: 100, 10: 100, 14: 100})},
        "bass": {
            "patch": "Pluck bass",
            "params": {"duck": 0.5},
            "notes": [
                line(0, "A1", 100, 1),
                line(3, "A1", 100, 1),
                line(6, "D2", 100, 1),
                line(8, "A1", 100, 1),
                line(11, "A1", 100, 1),
                line(14, "E2", 100, 1),
            ],
        },
        "keys": {"patch": "Dusty keys", "params": {"duck": 0.2}},
        "lead": {
            "patch": "Bright pluck",
            "params": {"duck": 0.5},
            "notes": [
                line(0, "E4", 100, 1),
                line(2, "A4", 100, 1),
                line(5, "G4", 100, 1),
                line(8, "E4", 100, 1),
                line(10, "C5", 100, 1),
                line(13, "A4", 100, 1),
            ],
        },
    },
}

# Four bars in C major: Dm9, G13, Cmaj9, Am9. The keys play the upper notes
# of each chord and leave the root to the bass.
LOFI = {
    "file": "lofi.json",
    "name": "Lo-fi starter",
    "tempo": 78,
    "swing": 0.5,
    "length": 64,
    "key": {"root": 0, "scale": "major"},
    "params": {
        "volume": 1.0,
        "cutoff": 6500,
        "resonance": 0.1,
        "reverb_time": 1.6,
        "reverb_damp": 0.6,
        "reverb_level": 0.7,
        "echo_time": 3,
        "echo_feedback": 0.35,
        "tape_wow": 0.35,
        "tape_flutter": 0.2,
        "tape_drive": 0.3,
        "tape_hiss": 0.3,
        "tape_crackle": 0.3,
    },
    "kit": "Dusty",
    "tracks": {
        "kick": {
            "notes": hits(
                bars(
                    {0: 110, 7: 70, 10: 100},
                    {0: 110, 10: 96, 15: 64},
                    {0: 110, 7: 70, 10: 100},
                    {0: 110, 9: 60, 10: 100},
                ),
                chances={15: 60, 57: 50},
            ),
        },
        "snare": {
            "notes": hits(
                bars(
                    {4: 96, 12: 100},
                    {4: 96, 12: 100},
                    {4: 96, 12: 100},
                    {4: 96, 12: 100, 15: 48},
                )
            ),
        },
        "hat": {
            "params": {"pan": 0.35},
            "notes": hits(
                bars(
                    {0: 70, 2: 100, 4: 64, 6: 96, 7: 50, 8: 70, 10: 100, 12: 64, 14: 96},
                    {0: 70, 2: 100, 4: 64, 6: 96, 8: 70, 10: 100, 11: 46, 12: 64, 14: 96, 15: 54},
                    {0: 70, 2: 100, 4: 64, 6: 96, 7: 50, 8: 70, 10: 100, 12: 64, 14: 96},
                    {0: 70, 2: 100, 3: 46, 4: 64, 6: 96, 8: 70, 10: 100, 12: 64, 13: 50, 14: 96, 15: 60},
                ),
                chances={27: 50, 51: 50},
            ),
        },
        # The hat opens on the last "and" of the second and fourth bars. The
        # closed hat a sixteenth later shuts it again.
        "open_hat": {
            "params": {"pan": 0.35},
            "notes": hits({30: 84, 62: 92}),
        },
        "bass": {
            "patch": "Round bass",
            "params": {"duck": 0.45},
            "notes": [
                line(0, "D2", 104, 6),
                line(7, "D2", 76, 2),
                line(10, "D2", 96, 4),
                line(16, "G2", 104, 6),
                line(23, "G2", 76, 2),
                line(26, "G2", 96, 3),
                line(30, "B2", 84, 2),
                line(32, "C2", 104, 6),
                line(39, "C2", 76, 2),
                line(42, "C2", 96, 4),
                line(48, "A2", 104, 6),
                line(55, "A2", 76, 2),
                line(58, "A2", 96, 3),
                line(62, "C2", 84, 2),
            ],
        },
        "keys": {
            "patch": "Dusty keys",
            "params": {"duck": 0.25, "pan": -0.15, "level": 0.21},
            "notes": [
                *chord(0, "F3 A3 C4 E4", 92, 14),
                *chord(16, "F3 A3 B3 E4", 88, 9),
                *chord(26, "F3 A3 B3 E4", 72, 5),
                *chord(32, "E3 G3 B3 D4", 92, 14),
                *chord(48, "G3 B3 C4 E4", 88, 9),
                *chord(58, "G3 B3 C4 E4", 72, 5),
            ],
        },
        "lead": {
            "patch": "Soft lead",
            "params": {"duck": 0.2, "pan": 0.25, "level": 0.17},
            "notes": [
                line(6, "E5", 92, 3),
                line(10, "D5", 84, 2),
                line(12, "A4", 88, 4),
                line(22, "B4", 90, 3),
                line(27, "A4", 76, 2),
                line(30, "G4", 84, 2),
                line(34, "G4", 86, 2),
                line(38, "B4", 92, 3),
                line(42, "D5", 96, 5),
                line(52, "C5", 90, 3),
                line(58, "A4", 80, 2),
                line(60, "G4", 88, 4),
            ],
        },
    },
}

SONGS = [EMPTY, STARTER, LOFI]


def build(song: dict, library: dict, kit_library: dict) -> str:
    tracks = []
    kit = kit_library[song["kit"]]
    for track_id in TRACKS:
        # A drum the song says nothing about still gets its kit's sound.
        entry = song["tracks"].get(track_id, {})
        entry = {"patch": kit.get(track_id), **entry}
        patch = library[(KINDS[track_id], entry["patch"])]
        params = dict(patch["params"])
        params.update(entry.get("params", {}))
        notes = sorted(entry.get("notes", []))
        params_text = ",\n".join(f"        {json.dumps(key)}: {json.dumps(value)}" for key, value in params.items())
        notes_text = ", ".join(json.dumps(note) for note in notes)
        tracks.append(
            "    {\n"
            f'      "id": {json.dumps(track_id)},\n'
            f'      "patch": {json.dumps(entry["patch"])},\n'
            f'      "params": {{\n{params_text}\n      }},\n'
            f'      "notes": [{notes_text}]\n'
            "    }"
        )
    globals_text = ", ".join(f"{json.dumps(key)}: {json.dumps(value)}" for key, value in song["params"].items())
    return (
        "{\n"
        '  "format": 1,\n'
        f'  "name": {json.dumps(song["name"])},\n'
        f'  "kit": {json.dumps(song["kit"])},\n'
        f'  "tempo": {json.dumps(song["tempo"])},\n'
        f'  "swing": {json.dumps(song["swing"])},\n'
        f'  "length": {json.dumps(song["length"])},\n'
        f'  "key": {json.dumps(song["key"])},\n'
        f'  "params": {{{globals_text}}},\n'
        '  "tracks": [\n' + ",\n".join(tracks) + "\n  ]\n"
        "}\n"
    )


def main() -> int:
    library = patches()
    kit_library = kits()
    out_dir = ROOT / "songs"
    out_dir.mkdir(exist_ok=True)
    for song in SONGS:
        text = build(song, library, kit_library)
        json.loads(text)
        (out_dir / song["file"]).write_text(text)
        print(f"wrote songs/{song['file']}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
