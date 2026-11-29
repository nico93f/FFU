#!/usr/bin/env python3
"""Rebuild the song templates in songs/ from the patches in patches/.

A song file carries its own parameter values and does not depend on patch
files (see docs/specs/02-notes-and-lofi.md). This script is where the shipped
templates are written down in a readable form: which kit the drums use and
which patch each other track uses, what the song changes on top of that, and
the notes by name. Run it after changing a patch, a kit or a song below; it
overwrites every song in SONGS (songs/empty.json, songs/starter.json,
songs/lofi.json and one starting point for each of a few genres), so edit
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


def every_bar(steps: dict[int, int], count: int = 4) -> dict[int, int]:
    """The same {step: velocity} in every bar."""
    return bars(*[steps] * count)


def every_beat(steps: dict[int, int]) -> dict[int, int]:
    """One bar of the same {step: velocity} on each of its four beats."""
    return {beat * 4 + step: velocity for beat in range(4) for step, velocity in steps.items()}


def in_bar(bar: int, *notes: list[int]) -> list[list[int]]:
    """Notes written with the steps of one bar (0 to 15), moved to that bar
    (0 is the first)."""
    return [[note[0] + bar * 16, *note[1:]] for note in notes]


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
        # The keys at the Chord Bar's level for Dusty keys (8 dB under the
        # sound's own): held chords on the studio's keys came in 10 dB over
        # the mix (iteration 14, package A; src/gear/chord_bar/chord_bar.gd).
        "keys": {"patch": "Dusty keys", "params": {"duck": 0.2, "level": 0.12}},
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

# --- one starting point per genre --------------------------------------------
#
# Each is four bars of the textbook version of its genre: the drum pattern
# the genre is known by, a bass, chords and a short line on top, with the
# last bar varied a little. Plain on purpose, so that there is room to add.

# A minor: Am7, Am7, Dm7, Em7. Four on the floor, the hat opening on every
# offbeat, a clap on two and four, the bass on the offbeats and ducked under
# the kick.
HOUSE_BASS = [(2, 0, 100), (6, 0, 96), (10, 0, 100), (13, 12, 80), (14, 0, 100)]
HOUSE_ROOTS = ["A1", "A1", "D2", "E2"]
HOUSE_CHORDS = ["G3 C4 E4", "G3 C4 E4", "A3 C4 F4", "G3 B3 D4"]
HOUSE = {
    "file": "house.json",
    "name": "House",
    "tempo": 124,
    "swing": 0.0,
    "length": 64,
    "key": {"root": 9, "scale": "minor"},
    "params": {
        "reverb_time": 1.4,
        "reverb_damp": 0.5,
        "reverb_level": 0.6,
        "echo_time": 3,
        "echo_feedback": 0.4,
    },
    "kit": "Club",
    "tracks": {
        "kick": {"notes": hits(every_bar(every_beat({0: 112})))},
        # A short roll into the turnaround.
        "snare": {"notes": hits({61: 56, 62: 72, 63: 92}, repeats={63: 2})},
        "clap": {"notes": hits(every_bar({4: 100, 12: 104}))},
        # The closed hat plays round the open one, and shuts it a sixteenth
        # after it opens.
        "hat": {
            "params": {"pan": 0.2, "swing": 0.15},
            "notes": hits(every_bar(every_beat({0: 64, 1: 40, 3: 52}))),
        },
        "open_hat": {
            "params": {"pan": 0.2},
            "notes": hits(every_bar(every_beat({2: 100}))),
        },
        "cymbal": {"notes": hits({0: 92})},
        "bass": {
            "patch": "Pluck bass",
            "params": {"duck": 0.6},
            "notes": [
                [bar * 16 + step, pitch(root) + up, velocity, 2]
                for bar, root in enumerate(HOUSE_ROOTS)
                for step, up, velocity in HOUSE_BASS
            ],
        },
        "keys": {
            "patch": "Chord stab",
            "params": {"duck": 0.3, "pan": -0.15},
            "notes": [
                note
                for bar, names in enumerate(HOUSE_CHORDS)
                for step, velocity in [(3, 96), (6, 88), (11, 96), (14, 84)]
                for note in in_bar(bar, *chord(step, names, velocity, 1))
            ],
        },
        "lead": {
            "patch": "Bright pluck",
            "params": {"duck": 0.3, "pan": 0.2},
            "notes": [
                *in_bar(1, line(8, "E5", 96, 2), line(11, "D5", 84, 1), line(12, "C5", 92, 2), line(14, "A4", 88, 2)),
                *in_bar(3, line(8, "E5", 96, 2), line(11, "G5", 84, 1), line(12, "E5", 92, 2), line(14, "D5", 88, 2)),
            ],
        },
    },
}

# G minor, on one chord. A hard kick on every beat with a low bass rolling
# in the gaps between, hats, a clave with echo, and a snare roll at the end.
TECHNO_STAB = "Bb3 D4 F4"
TECHNO_CLAVE = {3: 84, 6: 70, 11: 84}
TECHNO = {
    "file": "techno.json",
    "name": "Techno",
    "tempo": 132,
    "swing": 0.0,
    "length": 64,
    "key": {"root": 7, "scale": "minor"},
    "params": {
        "reverb_time": 2.2,
        "reverb_damp": 0.5,
        "reverb_level": 0.6,
        "echo_time": 3,
        "echo_feedback": 0.5,
    },
    "kit": "Club",
    "tracks": {
        "kick": {"notes": hits(every_bar(every_beat({0: 116})))},
        "snare": {
            "params": {"level": 0.45},
            "notes": hits({60: 50, 61: 62, 62: 76, 63: 92}, repeats={62: 2, 63: 2}),
        },
        "clap": {"notes": hits(every_bar({4: 84, 12: 88}))},
        "hat": {
            "params": {"pan": 0.2},
            "notes": hits(every_bar(every_beat({0: 52, 1: 36, 3: 44}))),
        },
        "open_hat": {"params": {"pan": 0.2}, "notes": hits(every_bar(every_beat({2: 92})))},
        "tom": {
            "params": {"pan": -0.25, "level": 0.5},
            "notes": hits(bars({}, {7: 76, 13: 84}, {}, {7: 76, 10: 70, 13: 88})),
        },
        "perc": {
            "patch": "Clave",
            "params": {"pan": 0.3, "echo": 0.3},
            "notes": hits(
                bars(TECHNO_CLAVE, {**TECHNO_CLAVE, 14: 76}, TECHNO_CLAVE, {**TECHNO_CLAVE, 14: 76}),
                chances={30: 60, 62: 60},
            ),
        },
        "cymbal": {"notes": hits({0: 84})},
        # Three sixteenths after every kick, pushed down by it. The last
        # beat of the second and the fourth bar moves off the root.
        "bass": {
            "patch": "Sub bass",
            "params": {"duck": 0.7},
            "notes": [
                line(bar * 16 + beat * 4 + step, {(1, 3): "Bb1", (3, 3): "D2"}.get((bar, beat), "G1"), velocity, 1)
                for bar in range(4)
                for beat in range(4)
                for step, velocity in [(1, 80), (2, 100), (3, 88)]
            ],
        },
        "keys": {
            "patch": "Chord stab",
            "params": {"duck": 0.3, "pan": -0.2, "echo": 0.4},
            "notes": [
                *in_bar(0, *chord(3, TECHNO_STAB, 96, 1), *chord(11, TECHNO_STAB, 88, 1)),
                *in_bar(1, *chord(3, TECHNO_STAB, 96, 1), *chord(9, TECHNO_STAB, 84, 1), *chord(14, TECHNO_STAB, 92, 1)),
                *in_bar(2, *chord(3, TECHNO_STAB, 96, 1), *chord(11, TECHNO_STAB, 88, 1)),
                *in_bar(3, *chord(3, TECHNO_STAB, 96, 1), *chord(9, TECHNO_STAB, 84, 1), *chord(14, "C4 Eb4 G4", 92, 1)),
            ],
        },
        # A figure three steps long against the four of the beat.
        "lead": {
            "patch": "Short pluck",
            "params": {"duck": 0.3, "pan": 0.2, "level": 0.42},
            "notes": [
                note
                for bar in range(4)
                for note in in_bar(
                    bar,
                    line(0, "G4", 92, 1),
                    line(3, "G4", 80, 1),
                    line(6, "Bb4", 92, 1),
                    line(9, "G4", 80, 1),
                    line(12, "D5", 96, 1),
                    [*line(15, "C5" if bar % 2 == 0 else "F4", 84, 1), 70],
                )
            ],
        },
    },
}

# F minor: Fm9 for two bars, Dbmaj7, Eb. The two-step: kick on one and on
# the "and" of three, snare on two and four, with ghost notes between.
DNB_HAT = {0: 80, 2: 100, 4: 70, 6: 100, 8: 80, 10: 100, 12: 70, 14: 100}
DRUM_AND_BASS = {
    "file": "drum-and-bass.json",
    "name": "Drum and bass",
    "tempo": 174,
    "swing": 0.0,
    "length": 64,
    "key": {"root": 5, "scale": "minor"},
    "params": {
        "reverb_time": 2.4,
        "reverb_damp": 0.5,
        "reverb_level": 0.6,
        "echo_time": 3,
        "echo_feedback": 0.45,
    },
    "kit": "Break",
    "tracks": {
        "kick": {
            "notes": hits(
                bars(
                    {0: 112, 10: 104},
                    {0: 112, 10: 104},
                    {0: 112, 10: 104},
                    {0: 112, 7: 76, 10: 104},
                )
            ),
        },
        "snare": {
            "notes": hits(
                bars(
                    {4: 108, 9: 38, 12: 108},
                    {4: 108, 7: 40, 9: 38, 12: 108, 15: 44},
                    {4: 108, 9: 38, 12: 108},
                    {4: 108, 9: 38, 12: 108, 14: 56, 15: 80},
                ),
                chances={23: 70, 31: 60},
                repeats={63: 2},
            ),
        },
        "hat": {
            "params": {"pan": 0.25},
            "notes": hits(
                bars(
                    {**DNB_HAT, 3: 48},
                    {**DNB_HAT, 11: 48},
                    {**DNB_HAT, 3: 48},
                    {**DNB_HAT, 11: 48, 13: 44},
                ),
                chances={61: 60},
            ),
        },
        "cymbal": {"notes": hits({0: 92})},
        # The bass holds under the kicks and moves at the end of every
        # other bar.
        "bass": {
            "patch": "Reese bass",
            "params": {"duck": 0.4},
            "notes": [
                *in_bar(0, line(0, "F1", 104, 9), line(10, "F1", 96, 6)),
                *in_bar(1, line(0, "F1", 104, 9), line(10, "F1", 96, 3), line(13, "Ab1", 92, 3)),
                *in_bar(2, line(0, "Db2", 104, 9), line(10, "Db2", 96, 6)),
                *in_bar(3, line(0, "Eb2", 104, 9), line(10, "Eb2", 96, 3), line(13, "C2", 92, 3)),
            ],
        },
        "keys": {
            "patch": "Warm pad",
            "params": {"duck": 0.2, "pan": -0.1, "level": 0.24},
            "notes": [
                *chord(0, "Ab3 C4 Eb4 G4", 88, 31),
                *chord(32, "Ab3 C4 F4", 88, 15),
                *chord(48, "G3 Bb3 Eb4", 88, 15),
            ],
        },
        "lead": {
            "patch": "Bright pluck",
            "params": {"duck": 0.2, "pan": 0.2, "level": 0.3},
            "notes": [
                *in_bar(0, line(3, "C5", 92, 2), line(6, "Eb5", 96, 2), line(10, "C5", 88, 3)),
                *in_bar(1, line(6, "Bb4", 92, 6)),
                *in_bar(2, line(3, "Ab4", 92, 2), line(6, "C5", 96, 2), line(10, "Ab4", 88, 3)),
                *in_bar(3, line(6, "G4", 92, 6)),
            ],
        },
    },
}

# C dorian, two chords: Cm9 and F13. Swung, the snare a little late, quiet
# ghost notes on the snare and the hat that drag behind the beat.
BOOM_BAP_HAT = {0: 92, 2: 70, 4: 92, 6: 70, 8: 92, 10: 70, 12: 92, 14: 70}
BOOM_BAP = {
    "file": "boom-bap.json",
    "name": "Boom bap",
    "tempo": 90,
    "swing": 0.4,
    "length": 64,
    "key": {"root": 0, "scale": "dorian"},
    "params": {
        "cutoff": 9000,
        "reverb_time": 1.2,
        "reverb_damp": 0.6,
        "reverb_level": 0.6,
        "echo_time": 3,
        "echo_feedback": 0.3,
        "tape_drive": 0.25,
    },
    "kit": "Break",
    "tracks": {
        "kick": {
            "params": {"level": 1.0},
            "notes": hits(
                bars(
                    {0: 114, 6: 84, 10: 106},
                    {0: 114, 7: 72, 8: 108, 14: 80},
                    {0: 114, 6: 84, 10: 106},
                    {0: 114, 7: 72, 8: 108},
                )
            ),
        },
        "snare": {
            "params": {"offset": 0.0625, "level": 0.7},
            "notes": hits(
                bars(
                    {4: 104, 9: 38, 12: 108},
                    {4: 104, 12: 108, 15: 42},
                    {4: 104, 9: 38, 12: 108},
                    {4: 104, 12: 108, 14: 50, 15: 66},
                ),
                chances={31: 70},
                nudges={9: 12, 31: 10, 41: 12, 62: 8},
                repeats={63: 2},
            ),
        },
        "hat": {
            "params": {"pan": 0.3, "swing": 0.1, "level": 0.45},
            "notes": hits(
                bars(
                    {**BOOM_BAP_HAT, 3: 44, 11: 40},
                    {**BOOM_BAP_HAT, 3: 44, 13: 40},
                    {**BOOM_BAP_HAT, 3: 44, 11: 40},
                    {**BOOM_BAP_HAT, 5: 40, 11: 44},
                ),
                chances={29: 60, 53: 60},
                nudges={3: 10, 11: 10, 19: 10, 29: 10, 35: 10, 43: 10, 53: 10, 59: 10},
            ),
        },
        "open_hat": {"params": {"pan": 0.3, "level": 0.45}, "notes": hits({26: 84, 58: 88})},
        "bass": {
            "patch": "Round bass",
            "params": {"duck": 0.45, "level": 0.44},
            "notes": [
                *in_bar(0, line(0, "C2", 104, 5), line(6, "C2", 80, 2), line(10, "Eb2", 96, 4)),
                *in_bar(1, line(0, "F2", 104, 6), line(7, "F2", 76, 1), line(8, "F2", 100, 4), line(14, "A2", 84, 2)),
                *in_bar(2, line(0, "C2", 104, 5), line(6, "C2", 80, 2), line(10, "Bb1", 96, 4)),
                *in_bar(3, line(0, "F2", 104, 6), line(7, "F2", 76, 1), line(8, "F2", 100, 5), line(14, "Bb1", 88, 2)),
            ],
        },
        "keys": {
            "patch": "Dusty keys",
            "params": {"duck": 0.25, "pan": -0.15, "level": 0.26},
            "notes": [
                *in_bar(0, *chord(0, "Eb3 G3 Bb3 D4", 92, 6), *chord(10, "Eb3 G3 Bb3 D4", 76, 4)),
                *in_bar(1, *chord(0, "Eb3 G3 A3 D4", 92, 6), *chord(8, "Eb3 G3 A3 D4", 76, 4)),
                *in_bar(2, *chord(0, "Eb3 G3 Bb3 D4", 92, 6), *chord(10, "Eb3 G3 Bb3 D4", 76, 4)),
                *in_bar(3, *chord(0, "Eb3 G3 A3 D4", 92, 6), *chord(8, "Eb3 G3 A3 D4", 76, 5)),
            ],
        },
        "lead": {
            "patch": "Soft lead",
            "params": {"duck": 0.2, "pan": 0.25},
            "notes": [
                *in_bar(1, line(6, "G4", 88, 2), line(8, "Bb4", 92, 3), line(12, "G4", 84, 3)),
                *in_bar(3, line(2, "Eb5", 92, 2), line(4, "D5", 84, 2), line(6, "C5", 88, 2), line(10, "Bb4", 92, 4)),
            ],
        },
    },
}

# D minor: Dm, Bb, F, C. A kick on every beat under a big snare, the bass
# jumping between octaves in eighths, a pad, and the chord broken up in
# sixteenths on top. Each chord is its bass note, the pad's notes and the
# notes of the arpeggio.
SYNTHWAVE_CHORDS = [
    ("D2", "F3 A3 D4", "D4 F4 A4 D5"),
    ("Bb1", "F3 Bb3 D4", "D4 F4 Bb4 D5"),
    ("F2", "F3 A3 C4", "C4 F4 A4 C5"),
    ("C2", "E3 G3 C4", "C4 E4 G4 C5"),
]
SYNTHWAVE = {
    "file": "synthwave.json",
    "name": "Synthwave",
    "tempo": 110,
    "swing": 0.0,
    "length": 64,
    "key": {"root": 2, "scale": "minor"},
    "params": {
        "volume": 0.8,
        "reverb_time": 2.6,
        "reverb_damp": 0.4,
        "reverb_level": 0.7,
        "echo_time": 3,
        "echo_feedback": 0.4,
    },
    "kit": "Punchy",
    "tracks": {
        "kick": {"params": {"level": 0.8}, "notes": hits(every_bar(every_beat({0: 110})))},
        "snare": {"params": {"reverb": 0.35, "level": 0.44}, "notes": hits(every_bar({4: 108, 12: 108}))},
        "clap": {"params": {"level": 0.24}, "notes": hits(every_bar({4: 80, 12: 80}))},
        "hat": {
            "params": {"pan": 0.2},
            "notes": hits(every_bar(every_beat({0: 84, 1: 52, 2: 96, 3: 52}))),
        },
        "open_hat": {"params": {"pan": 0.2}, "notes": hits({30: 88, 62: 92})},
        # Two toms either side of the last snare.
        "tom": {
            "params": {"pan": -0.2, "reverb": 0.2, "level": 0.5},
            "notes": hits({58: 92, 59: 100, 62: 96, 63: 108}),
        },
        "cymbal": {"notes": hits({0: 92})},
        "bass": {
            "patch": "Pluck bass",
            "params": {"duck": 0.6, "level": 0.36},
            "notes": [
                [bar * 16 + step, pitch(root) + (12 if step % 4 == 2 else 0), 88 if step % 4 == 2 else 104, 2]
                for bar, (root, _, _) in enumerate(SYNTHWAVE_CHORDS)
                for step in range(0, 16, 2)
            ],
        },
        "keys": {
            "patch": "Warm pad",
            "params": {"duck": 0.2, "pan": -0.1, "level": 0.3},
            "notes": [
                note
                for bar, (_, names, _) in enumerate(SYNTHWAVE_CHORDS)
                for note in in_bar(bar, *chord(0, names, 88, 15))
            ],
        },
        "lead": {
            "patch": "Short pluck",
            "params": {"duck": 0.2, "pan": 0.15},
            "notes": [
                line(bar * 16 + step, names.split()[step % 4], 96 if step % 4 == 0 else 80, 1)
                for bar, (_, _, names) in enumerate(SYNTHWAVE_CHORDS)
                for step in range(16)
            ],
        },
    },
}

# B minor: two bars of Bm, two of Em. The one drop: nothing on the first
# beat, the kick and a rim on two and four, chords on every offbeat, a bass
# that leaves gaps, and echo on whatever is played sparsely.
DUB_KICK = {4: 108, 12: 108}
DUB_HAT = {0: 72, 1: 40, 2: 92, 3: 44, 4: 72, 6: 92, 7: 44, 8: 72, 9: 40, 10: 92, 12: 72, 14: 92, 15: 44}
DUB = {
    "file": "dub.json",
    "name": "Dub",
    "tempo": 70,
    "swing": 0.3,
    "length": 64,
    "key": {"root": 11, "scale": "minor"},
    "params": {
        "cutoff": 8000,
        "reverb_time": 2.8,
        "reverb_damp": 0.6,
        "reverb_level": 0.7,
        "echo_time": 3,
        "echo_feedback": 0.55,
        "tape_wow": 0.2,
        "tape_drive": 0.3,
        "tape_hiss": 0.15,
        "tape_crackle": 0.1,
    },
    "kit": "Dusty",
    "tracks": {
        "kick": {
            "params": {"level": 0.95},
            "notes": hits(bars(DUB_KICK, DUB_KICK, DUB_KICK, {**DUB_KICK, 15: 72})),
        },
        "snare": {
            "patch": "Rim",
            "params": {"echo": 0.35, "reverb": 0.3, "level": 0.6},
            "notes": hits(
                bars({4: 100, 12: 100}, {4: 100, 7: 60, 12: 100}, {4: 100, 12: 100}, {4: 100, 7: 60, 12: 100, 15: 72}),
                chances={23: 70},
            ),
        },
        "hat": {"params": {"pan": 0.3}, "notes": hits(every_bar(DUB_HAT))},
        "open_hat": {"params": {"pan": 0.3, "level": 0.75}, "notes": hits({14: 92, 46: 96})},
        "tom": {"params": {"pan": -0.2, "reverb": 0.3}, "notes": hits({62: 80, 63: 96})},
        "perc": {
            "patch": "Conga",
            "params": {"pan": -0.3, "echo": 0.3, "reverb": 0.2},
            "notes": hits(bars({}, {9: 64, 11: 80}, {}, {9: 64, 11: 80, 14: 70})),
        },
        "bass": {
            "patch": "Sub bass",
            "params": {"duck": 0.3, "level": 0.5},
            "notes": [
                *in_bar(
                    0,
                    line(0, "B1", 104, 3),
                    line(3, "B1", 80, 1),
                    line(6, "D2", 96, 2),
                    line(8, "F#2", 100, 3),
                    line(12, "E2", 96, 2),
                    line(14, "D2", 92, 2),
                ),
                *in_bar(1, line(0, "B1", 104, 4), line(6, "A1", 88, 2), line(8, "B1", 100, 6)),
                *in_bar(
                    2,
                    line(0, "E2", 104, 3),
                    line(3, "E2", 80, 1),
                    line(6, "G2", 96, 2),
                    line(8, "B2", 100, 3),
                    line(12, "A2", 96, 2),
                    line(14, "G2", 92, 2),
                ),
                *in_bar(3, line(0, "E2", 104, 4), line(6, "D2", 88, 2), line(8, "E2", 100, 4), line(12, "F#2", 96, 3)),
            ],
        },
        "keys": {
            "patch": "Dusty keys",
            "params": {"duck": 0.2, "pan": -0.15, "echo": 0.15, "level": 0.22},
            "notes": [
                note
                for bar, names in enumerate(["B3 D4 F#4", "B3 D4 F#4", "B3 E4 G4", "B3 E4 G4"])
                for step, velocity in [(2, 92), (6, 80), (10, 92), (14, 80)]
                for note in in_bar(bar, *chord(step, names, velocity, 1))
            ],
        },
        "lead": {
            "patch": "Soft lead",
            "params": {"duck": 0.2, "pan": 0.2, "echo": 0.5, "level": 0.26},
            "notes": [
                *in_bar(1, line(8, "D5", 92, 2), line(11, "C#5", 80, 1), line(12, "B4", 92, 4)),
                *in_bar(3, line(8, "G4", 92, 2), line(11, "F#4", 80, 1), line(12, "E4", 92, 4)),
            ],
        },
    },
}

SONGS = [EMPTY, STARTER, LOFI, HOUSE, TECHNO, DRUM_AND_BASS, BOOM_BAP, SYNTHWAVE, DUB]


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
