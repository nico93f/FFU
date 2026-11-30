#!/usr/bin/env python3
"""Make every found cartridge in cartridges/ from the notes written here.

A cartridge is a loop for one instrument (the drum machine, or one synth
part: bass, keys, lead) with every knob of its tracks; see "As built by
package B" in docs/specs/05-cartridges.md. This script is where the found
ones are written down in a readable form, the way tools/make_songs.py writes
the songs: which sound each track starts from, what the cartridge changes on
top of that, and the notes, by name in the key each genre is written in. It
overwrites every file under cartridges/, so edit them here, not there.

    tools/make_cartridges.py            write cartridges/ and the previews
    tools/make_cartridges.py --render   ...and render every preview song

It also writes preview songs made only of cartridges to .shots/cartridges/
(never to songs/): for each genre a few songs that put a drum loop, a bass
line, chords and a lead together, so they can be heard with tools/render.sh.

How the parts know the chords: every melodic cartridge of a genre is written
in that genre's key over one of the genre's progressions, and says which in
"changes" (in degrees of its key, a bar at a time). Random finds give the
bass, the chords and the lead the same changes. The house progressions share
their first two bars and are written so that a bass line for one also sits
under the other.
"""

import json
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from make_songs import DRUMS, ROOT, kits, patches, pitch  # noqa: E402

FORMAT = 1
OUT = ROOT / "cartridges"
PREVIEWS = ROOT / ".shots" / "cartridges"
# The parameters every track has that say where it sits in the mix and in
# time rather than what it sounds like. A patch leaves them out; a cartridge
# holds them too.
SONG_OWNED = {"pan": 0, "duck": 0, "mute": 0, "swing": 0, "offset": 0}
# Every track starts with these, in this order, as the engine describes them
# and as the game writes a cartridge it captured.
MIX = ["level", "pan", "echo", "reverb", "duck", "vel_amp", "mute", "swing", "offset"]
SCALES = {
    "major": [0, 2, 4, 5, 7, 9, 11],
    "minor": [0, 2, 3, 5, 7, 8, 10],
    "dorian": [0, 2, 3, 5, 7, 9, 10],
}
STEPS = 16
# A drum grid's characters: a rest, or how hard. "1" is a ghost, "9" an
# accent, "X" as hard as it goes.
VELOCITY = {"1": 22, "2": 34, "3": 46, "4": 58, "5": 70, "6": 82, "7": 94, "8": 106, "9": 118, "X": 127}


# --- writing notes down ------------------------------------------------------


def grid(*bars: str) -> dict[int, int]:
    """Drum hits as {step: velocity} from one string per bar, a character a
    step: "9...5...9...5..." is hits on the beats. Spaces are ignored."""
    found = {}
    for bar, text in enumerate(bars):
        text = text.replace(" ", "")
        assert len(text) == STEPS, f"a bar has 16 steps: {text!r}"
        for step, mark in enumerate(text):
            if mark != ".":
                found[bar * STEPS + step] = VELOCITY[mark]
    return found


def hits(
    steps: dict[int, int],
    chance: dict[int, int] | None = None,
    nudge: dict[int, int] | None = None,
    repeat: dict[int, int] | None = None,
) -> list[tuple]:
    """Drum hits from a grid, each with its chance, nudge and repeats:
    (step, velocity, chance, nudge, repeat)."""
    return [
        (step, velocity, (chance or {}).get(step, 100), (nudge or {}).get(step, 0), (repeat or {}).get(step, 1))
        for step, velocity in sorted(steps.items())
    ]


def note(step: int, name: str, velocity: int, length: int, chance: int = 100, nudge: int = 0, repeat: int = 1):
    """One melodic note: (step, pitch, velocity, length, chance, nudge, repeat)."""
    return [(step, pitch(name), velocity, length, chance, nudge, repeat)]


def chord(
    step: int, names: str, velocity: int, length: int, strum: int = 0, top: int = 0, chance: int = 100
) -> list[tuple]:
    """A chord, lowest note first. `strum` spreads it upwards: each note that
    many hundredths of a step after the one below, as a hand rolls a chord.
    `top` is how much harder (or softer) the top note is than the others,
    which is what makes a melody of the top notes."""
    found = []
    named = names.split()
    for index, name in enumerate(named):
        loud = velocity + (top if index == len(named) - 1 else 0)
        found.append((step, pitch(name), loud, length, chance, min(index * strum, 50), 1))
    return found


def bar(number: int, *groups: list[tuple]) -> list[tuple]:
    """Notes written with the steps of one bar (0 to 15), moved to that bar
    (0 is the first)."""
    return [(step + number * STEPS, *rest) for group in groups for (step, *rest) in group]


# --- the key --------------------------------------------------------------


def as_degree(midi: int, root: int, scale: str) -> tuple[int, int, int]:
    """A pitch as (degree, octave, offset) in a key, as the game reads it: the
    scale note at or below it, the octave of the scale's root it counts from,
    and how far above that note it is."""
    above = midi - 12 - root
    octave = above // 12
    within = above - octave * 12
    intervals = SCALES[scale]
    degree = max(index for index, interval in enumerate(intervals) if interval <= within)
    return degree, octave, within - intervals[degree]


# --- sounds ----------------------------------------------------------------

LIBRARY = patches()
KITS = kits()
# The drum machine's drums: the songs' eight and the second cymbal
# (iteration 16, package D), a cymbal of its own.
CARTRIDGE_DRUMS = [*DRUMS, "cymbal_b"]
DRUM_KINDS = {"cymbal_b": "cymbal"}


def sound(kind: str, name: str, changes: dict | None = None) -> dict:
    """Every parameter of a track, in the engine's order: the patch's, where
    the track sits in the mix (the patch leaves that out), and over both what
    the cartridge changes."""
    patch = LIBRARY[(kind, name)]["params"]
    every = {**SONG_OWNED, **patch}
    for param, value in (changes or {}).items():
        assert param in every, f"{name}: no parameter {param}"
        every[param] = value
    # The mix first, then the sound as the patch has it.
    ordered = {param: every[param] for param in MIX}
    ordered.update({param: every[param] for param in patch if param not in MIX})
    return ordered


# --- cartridges ------------------------------------------------------------


def drums(
    file: str,
    name: str,
    genre: str,
    bars: int,
    tempo: float,
    swing: float,
    kit: str,
    tracks: dict[str, dict],
    fill_length: int = 8,
    roll_rate: int = 3,
) -> dict:
    """A drum cartridge: every one of the nine drums (the second cymbal since
    iteration 16's package D), each with its kit's sound unless it says
    another ("patch"), what it changes ("params") and its hits ("hits")."""
    for drum in tracks:
        assert drum in CARTRIDGE_DRUMS, f"{name}: no drum {drum}"
    parts = {}
    for drum in CARTRIDGE_DRUMS:
        entry = tracks.get(drum, {})
        patch = entry.get("patch", KITS[kit][drum])
        parts[drum] = {
            "patch": patch,
            "params": sound(DRUM_KINDS.get(drum, drum), patch, entry.get("params")),
            "notes": entry.get("hits", []),
        }
    return {
        "file": file,
        "for": "drums",
        "name": name,
        "genre": genre,
        "bars": bars,
        "kit": kit,
        "params": {"tempo": tempo, "swing": swing, "fill_length": fill_length, "roll_rate": roll_rate},
        "parts": parts,
    }


def synth(
    file: str,
    kind: str,
    name: str,
    genre: str,
    bars: int,
    key: tuple[int, str],
    changes: str,
    patch: str,
    params: dict,
    notes: list[tuple],
) -> dict:
    """A synth part for the bass, the keys or the lead."""
    assert kind in ("bass", "keys", "lead")
    return {
        "file": file,
        "for": kind,
        "name": name,
        "genre": genre,
        "bars": bars,
        "key": key,
        "changes": changes,
        "parts": {kind: {"patch": patch, "params": sound("synth", patch, params), "notes": notes}},
    }


def number(value: float) -> str:
    """A number as the game writes it: a whole number without ".0"."""
    if float(value).is_integer():
        return str(int(value))
    return json.dumps(float(value))


def params_text(values: dict, indent: str) -> str:
    if not values:
        return "{}"
    if not indent:
        return "{" + ", ".join(f"{json.dumps(k)}: {number(v)}" for k, v in values.items()) + "}"
    inner = "\n" + indent + "  "
    lines = ("," + inner).join(f"{json.dumps(k)}: {number(v)}" for k, v in values.items())
    return "{" + inner + lines + "\n" + indent + "}"


def note_fields(cartridge: dict, item: tuple) -> list[int]:
    """A note as the file has it: a drum hit [step, velocity], a melodic note
    [step, degree, octave, offset, velocity, length], each going on with the
    chance, nudge and repeats as far as the last that is not its default."""
    if cartridge["for"] == "drums":
        step, velocity, chance, nudge, repeat = item
        fields = [step, velocity]
    else:
        step, midi, velocity, length, chance, nudge, repeat = item
        root, scale = cartridge["key"]
        fields = [step, *as_degree(midi, root, scale), velocity, length]
    extra = [chance, nudge, repeat]
    while extra and extra[-1] == [100, 0, 1][len(extra) - 1]:
        extra.pop()
    return fields + extra


def check(cartridge: dict) -> None:
    """What the game would put right or leave out, refused here instead."""
    name = cartridge["name"]
    assert 1 <= cartridge["bars"] <= 4, name
    for track, part in cartridge["parts"].items():
        seen = {}
        for item in part["notes"]:
            step, velocity = item[0], item[1] if cartridge["for"] == "drums" else item[2]
            assert 0 <= step < cartridge["bars"] * STEPS, f"{name} {track}: step {step} is outside its bars"
            assert 1 <= velocity <= 127, f"{name} {track}: velocity {velocity}"
            assert -50 <= item[-2] <= 50 and 1 <= item[-1] <= 8 and 1 <= item[-3] <= 100, f"{name}: {item}"
            if cartridge["for"] == "drums":
                assert step not in seen, f"{name} {track}: two hits on step {step}"
            else:
                assert 1 <= item[3] <= 64, f"{name} {track}: length {item[3]}"
                assert (step, item[1]) not in seen, f"{name} {track}: the same note twice on step {step}"
                assert sum(1 for other in seen if other[0] == step) < 6, f"{name}: more than six on step {step}"
            seen[step if cartridge["for"] == "drums" else (step, item[1])] = True


def cartridge_text(cartridge: dict) -> str:
    lines = ["{", f'  "format": {FORMAT},', f'  "for": {json.dumps(cartridge["for"])},']
    lines.append(f'  "name": {json.dumps(cartridge["name"])},')
    lines.append('  "author": "found",')
    lines.append(f'  "genre": {json.dumps(cartridge["genre"])},')
    lines.append(f'  "bars": {cartridge["bars"]},')
    if cartridge["for"] == "drums":
        lines.append(f'  "kit": {json.dumps(cartridge["kit"])},')
        lines.append(f'  "params": {params_text(cartridge["params"], "")},')
    else:
        root, scale = cartridge["key"]
        lines.append(f'  "key": {{"root": {root}, "scale": {json.dumps(scale)}}},')
        lines.append(f'  "changes": {json.dumps(cartridge["changes"])},')
    parts = []
    for track, part in cartridge["parts"].items():
        # The game keeps notes by step and then by pitch.
        ordered = sorted(part["notes"], key=lambda item: (item[0], item[1] if cartridge["for"] != "drums" else 0))
        notes = ", ".join(json.dumps(note_fields(cartridge, item)) for item in ordered)
        parts.append(
            f"    {json.dumps(track)}: {{\n"
            f'      "patch": {json.dumps(part["patch"])},\n'
            f'      "params": {params_text(part["params"], "      ")},\n'
            f'      "notes": [{notes}]\n'
            "    }"
        )
    lines.append('  "tracks": {')
    lines.append(",\n".join(parts))
    lines.append("  }")
    lines.append("}")
    return "\n".join(lines) + "\n"


# --- preview songs -----------------------------------------------------------


def preview(name: str, key: tuple[int, str], master: dict, cartridges: list[dict]) -> dict:
    """A song made only of cartridges, in the key they were written in, so
    nothing is moved: what the game makes when they are poured into a song in
    that key. Shorter ones repeat to fill the longest, as in the game."""
    length = max(cartridge["bars"] for cartridge in cartridges) * STEPS
    tempo, swing, song_params = 90, 0, {}
    tracks = {}
    for cartridge in cartridges:
        loop = cartridge["bars"] * STEPS
        if cartridge["for"] == "drums":
            tempo = cartridge["params"]["tempo"]
            swing = cartridge["params"]["swing"]
            song_params = {key: cartridge["params"][key] for key in ("fill_length", "roll_rate")}
        for track, part in cartridge["parts"].items():
            notes = []
            for start in range(0, length, loop):
                for item in part["notes"]:
                    if start + item[0] >= length:
                        continue
                    if cartridge["for"] == "drums":
                        step, velocity, chance, nudge, repeat = item
                        notes.append([start + step, 60, velocity, 1, chance, nudge, repeat])
                    else:
                        step, midi, velocity, held, chance, nudge, repeat = item
                        notes.append([start + step, midi, velocity, held, chance, nudge, repeat])
            tracks[track] = {"id": track, "patch": part["patch"], "params": part["params"], "notes": sorted(notes)}
    return {
        "format": 1,
        "name": name,
        "tempo": tempo,
        "swing": swing,
        "length": length,
        "key": {"root": key[0], "scale": key[1]},
        "params": {**master, **song_params},
        "tracks": list(tracks.values()),
    }


# --- the cartridges ----------------------------------------------------------
#
# Written in two genres, each in one key, over two progressions.

LOFI_KEY = (0, "major")
HOUSE_KEY = (9, "minor")

CARTRIDGES: list[dict] = []
PREVIEW_SONGS: list[dict] = []

# ============================================================================
# Chill lo-fi, in C major (A minor's notes), 72 to 88 BPM, swung.
#
# Two progressions, four bars each:
#   "Sunday" changes:   Dm9 | G13 | Cmaj9 | Am9            (ii-V-I-vi)
#   "Two cups" changes: Fmaj9 | E7#9b13 | Am9 | Gm9 C13    (IV-III7-vi-v I7)
# ============================================================================

LOFI = "lofi"
SUNDAY = "ii9 | V13 | Imaj9 | vi9"
TWO_CUPS = "IVmaj9 | III7 | vi9 | v9 I13"


def lofi_drums(file, name, bars, tempo, swing, kit, tracks, **extra):
    CARTRIDGES.append(drums(file, name, LOFI, bars, tempo, swing, kit, tracks, **extra))


def lofi_synth(file, kind, name, bars, changes, patch, params, notes):
    CARTRIDGES.append(synth(file, kind, name, LOFI, bars, LOFI_KEY, changes, patch, params, notes))


# --- lo-fi drums ---------------------------------------------------------------

# The boom bap at the heart of it: a kick that skips, a lazy snare, hats
# that lean on the offbeats with ghosts between that come and go.
lofi_drums(
    "drums-dusty-sunday.json", "Dusty Sunday breaks", 2, 82, 0.55, "Dusty",
    {
        "kick": {"hits": hits(grid("9......5..8.....", "9.6.......8..4.."), chance={29: 60})},
        "snare": {
            "params": {"offset": 0.06},
            "hits": hits(grid("....8.......8...", "....8.......8..2"), chance={31: 50}),
        },
        "hat": {
            "params": {"pan": 0.25, "level": 1.0},
            "hits": hits(
                grid("6.4.7.426.4.7.4.", "6.4.7.4.6.427.4."),
                chance={7: 60, 27: 60},
                nudge={7: 8, 27: 8},
            ),
        },
        "open_hat": {"params": {"pan": 0.25, "level": 0.7}, "hits": hits(grid("................", "..............6."))},
    },
)

# Slow and soft: a rim on the backbeat, a shaker shuffling underneath, the
# kick only where it must be.
lofi_drums(
    "drums-rainy-sidestick.json", "Rainy sidestick", 2, 74, 0.6, "Dusty",
    {
        "kick": {"hits": hits(grid("9.........7.....", "9......5..7..4.."), chance={29: 70})},
        "snare": {
            "patch": "Rim",
            "params": {"offset": 0.08, "level": 0.8, "reverb": 0.15},
            "hits": hits(grid("....7.......7...", "....7.......7.2."), chance={30: 40}),
        },
        "hat": {"params": {"pan": 0.2, "level": 0.9}, "hits": hits(grid("6.4.6.4.6.4.6.4.", "6.4.6.4.6.4.6.4."))},
        "perc": {
            "params": {"pan": -0.35, "level": 0.7},
            "hits": hits(grid("3121312131213121", "3121312131213121"), chance={5: 70, 13: 70, 21: 70, 29: 70}),
        },
    },
)

# Four bars with somewhere to go: busier kicks, ghost snares, a hat that
# rolls now and then, a drag into the turnaround.
lofi_drums(
    "drums-late-bus-home.json", "Late bus home", 4, 86, 0.45, "Tape",
    {
        "kick": {
            "hits": hits(
                grid("9.....6...8.....", "9..5......8..6..", "9.....6...8.....", "9.....6...8.7.5."),
                chance={19: 70, 29: 60, 61: 60},
            )
        },
        "snare": {
            "params": {"offset": 0.05},
            "hits": hits(
                grid("....9.......9...", "....9..2....9...", "....9.......9..2", "....9..2....9.67"),
                chance={23: 60, 47: 50, 55: 60},
                repeat={63: 2},
            ),
        },
        "clap": {"params": {"level": 0.18, "pan": -0.1}, "hits": hits(grid(*["....7.......7..."] * 4))},
        "hat": {
            "params": {"pan": 0.25},
            "hits": hits(
                grid("7353735373537353", "73537353735373.7", "7353735373537353", "7353735373537.7."),
                chance={3: 70, 11: 70, 35: 70, 43: 70},
                repeat={30: 3, 61: 2},
            ),
        },
        "open_hat": {"params": {"pan": 0.25, "level": 0.6}, "hits": hits(grid("................", "................", "................", "..............6."))},
    },
)

# Jazz on a record: a ride that swings its eighths, a cross-stick on two
# and four, the hat's foot on the backbeat and a kick that feathers.
lofi_drums(
    "drums-coffee-shop-ride.json", "Coffee shop ride", 2, 78, 0.6, "Dusty",
    {
        "kick": {"hits": hits(grid("7...2.....5.2...", "7...2.....5...4."), chance={4: 70, 12: 60, 20: 70, 30: 60})},
        "snare": {
            "patch": "Rim",
            "params": {"level": 0.7, "offset": 0.04},
            "hits": hits(grid("....7.......7...", "....7.......7..."), nudge={}),
        },
        "hat": {"params": {"pan": 0.15, "level": 0.9}, "hits": hits(grid("....6.......6...", "....6.......6..."))},
        "cymbal": {
            "params": {"pan": -0.2, "level": 0.5},
            # The skip notes on the last triplet of two and four.
            "hits": hits(
                grid("7...6..47...6..4", "7...6..47...6..4"),
                nudge={7: -40, 15: -40, 23: -40, 31: -40},
                chance={15: 80, 31: 80},
            ),
        },
    },
)

# One bar to build on: kick, snare, hats, nothing in the way.
lofi_drums(
    "drums-tape-loop.json", "Tape loop no. 1", 1, 88, 0.5, "Tape",
    {
        "kick": {"hits": hits(grid("9.....5...8....."))},
        "snare": {"params": {"offset": 0.05}, "hits": hits(grid("....8.......8..."))},
        "hat": {"params": {"pan": 0.2}, "hits": hits(grid("6.4.6.4.6.4.6.43"), chance={15: 60})},
    },
)

# --- lo-fi chords --------------------------------------------------------------

# The Sunday changes as a hand finds them: rootless voicings close around
# middle C, each moving as little as it can to the next.
SUNDAY_CLOSE = ["F3 A3 C4 E4", "F3 A3 B3 E4", "E3 G3 B3 D4", "E3 G3 B3 C4"]


def comp(voicings: list[str], events: list[tuple]) -> list[tuple]:
    """Chords by number into `voicings`: (step, which, velocity, length,
    strum, chance)."""
    found = []
    for step, which, velocity, length, strum, chance in events:
        found += chord(step, voicings[which], velocity, length, strum=strum, top=4, chance=chance)
    return found


# Each chord pushed in an eighth early, then touched again on the way.
lofi_synth(
    "keys-sunday-morning.json", "keys", "Sunday morning Rhodes", 4, SUNDAY, "Dusty keys",
    {"level": 0.18, "pan": -0.1, "duck": 0.2},
    comp(
        SUNDAY_CLOSE,
        [
            (62, 0, 88, 8, 3, 100),
            (6, 0, 62, 2, 0, 75),
            (10, 0, 72, 4, 2, 100),
            (14, 1, 86, 8, 3, 100),
            (22, 1, 60, 2, 0, 70),
            (26, 1, 70, 4, 2, 100),
            (30, 2, 88, 12, 4, 100),
            (42, 2, 66, 4, 2, 80),
            (46, 3, 84, 8, 3, 100),
            (54, 3, 60, 2, 0, 75),
            (58, 3, 72, 4, 2, 100),
        ],
    ),
)

# Wide five-note voicings stacked in fourths, rolled slowly and left to
# ring on a darker piano.
SUNDAY_WIDE = ["E3 A3 D4 G4 C5", "F3 B3 E4 A4 D5", "E3 A3 D4 G4 B4", "G3 C4 D4 E4 A4"]
lofi_synth(
    "keys-rainy-window.json", "keys", "Rainy window", 4, SUNDAY, "Felt keys",
    {"level": 0.15, "pan": -0.05, "duck": 0.15},
    comp(
        SUNDAY_WIDE,
        [
            (0, 0, 82, 15, 9, 100),
            (16, 1, 80, 9, 9, 100),
            (26, 1, 58, 6, 6, 60),
            (32, 2, 84, 15, 9, 100),
            (48, 3, 80, 9, 9, 100),
            (58, 3, 58, 6, 6, 60),
        ],
    ),
)

# Short and bouncy: a Charleston of stabs, voiced a little higher.
SUNDAY_HIGH = ["C4 E4 F4 A4", "B3 E4 F4 A4", "B3 D4 E4 G4", "C4 E4 G4 B4"]
lofi_synth(
    "keys-lazy-comp.json", "keys", "Lazy Charleston comp", 4, SUNDAY, "Dusty keys",
    {"level": 0.17, "pan": -0.15, "duck": 0.25, "decay": 1.6, "sustain": 0.1},
    comp(
        SUNDAY_HIGH,
        [
            (bar * 16 + step, bar, velocity, length, 2, chance)
            for bar in range(4)
            for step, velocity, length, chance in [(0, 86, 3, 100), (6, 76, 2, 100), (11, 52, 1, 55), (14, 70, 2, 70)]
        ],
    ),
)

# The Two cups changes, the top note held on G through the first three.
TWO_CUPS_CLOSE = ["A3 C4 E4 G4", "G#3 C4 D4 G4", "C4 E4 G4 B4", "Bb3 D4 F4 A4", "Bb3 D4 E4 A4"]
lofi_synth(
    "keys-two-cups.json", "keys", "Two cups of tea", 4, TWO_CUPS, "Dusty keys",
    {"level": 0.15, "pan": -0.1, "duck": 0.2},
    comp(
        TWO_CUPS_CLOSE,
        [
            (0, 0, 88, 6, 3, 100),
            (6, 0, 70, 5, 2, 100),
            (14, 1, 84, 8, 3, 100),
            (22, 1, 62, 4, 2, 70),
            (32, 2, 88, 6, 3, 100),
            (38, 2, 70, 6, 2, 100),
            (48, 3, 86, 6, 3, 100),
            (54, 3, 64, 2, 0, 70),
            (56, 4, 84, 6, 3, 100),
            (62, 4, 58, 2, 0, 60),
        ],
    ),
)

# The same changes as a warm pad that breathes in slowly.
TWO_CUPS_PAD = ["C4 E4 G4 A4", "B3 D4 G#4 C5", "C4 E4 G4 B4", "Bb3 D4 F4 A4", "Bb3 D4 E4 A4"]
lofi_synth(
    "keys-velvet-two-cups.json", "keys", "Velvet two cups pad", 4, TWO_CUPS, "Warm pad",
    {"level": 0.14, "pan": 0, "duck": 0.15, "attack": 0.35, "release": 1.0},
    comp(TWO_CUPS_PAD, [(0, 0, 80, 16, 0, 100), (16, 1, 80, 16, 0, 100), (32, 2, 80, 16, 0, 100), (48, 3, 80, 8, 0, 100), (56, 4, 80, 8, 0, 100)]),
)

# --- lo-fi bass ----------------------------------------------------------------

# Roots on the one, a ghost before the third beat, and a chromatic step
# into every next chord.
lofi_synth(
    "bass-walking-home.json", "bass", "Walking home bass", 4, SUNDAY, "Mellow bass",
    {"duck": 0.35},
    [
        *bar(0, note(0, "D2", 104, 5), note(7, "D2", 64, 1, chance=80), note(10, "C2", 90, 2), note(12, "A1", 84, 2), note(14, "G#1", 80, 2)),
        *bar(1, note(0, "G1", 104, 5), note(7, "G1", 64, 1, chance=80), note(10, "B1", 88, 2), note(12, "D2", 84, 2), note(14, "B1", 78, 2)),
        *bar(2, note(0, "C2", 104, 5), note(7, "C2", 64, 1, chance=80), note(10, "E2", 90, 2), note(12, "B1", 80, 2), note(14, "Bb1", 78, 2)),
        *bar(3, note(0, "A1", 104, 5), note(7, "A1", 64, 1, chance=80), note(10, "C2", 88, 2), note(12, "E2", 82, 2), note(14, "C#2", 80, 2)),
    ],
)

# Few notes, held, with room to breathe between.
lofi_synth(
    "bass-deep-sigh.json", "bass", "Deep sigh", 4, SUNDAY, "Mellow bass",
    {"duck": 0.3, "attack": 0.012, "sustain": 0.7, "cutoff": 600},
    [
        *bar(0, note(0, "D2", 100, 8), note(10, "A1", 82, 4), note(14, "C2", 72, 2)),
        *bar(1, note(0, "G1", 100, 8), note(10, "D2", 82, 3), note(13, "F2", 74, 3)),
        *bar(2, note(0, "C2", 100, 8), note(10, "G1", 82, 4), note(14, "B1", 72, 2)),
        *bar(3, note(0, "A1", 100, 8), note(10, "E2", 80, 3), note(13, "G1", 72, 3)),
    ],
)

# The Two cups changes with a funky lean: an octave pop, the third of each
# chord on the way, and a slide into the turnaround.
lofi_synth(
    "bass-two-cups.json", "bass", "Two cups bass", 4, TWO_CUPS, "Mellow bass",
    {"duck": 0.35, "glide": 0.06},
    [
        *bar(0, note(0, "F1", 104, 6), note(7, "C2", 78, 2), note(10, "F2", 88, 2), note(13, "E2", 84, 6)),
        *bar(1, note(4, "B1", 82, 2), note(7, "D2", 70, 1, chance=70), note(10, "G#1", 90, 3), note(14, "B1", 78, 2)),
        *bar(2, note(0, "A1", 104, 6), note(7, "E2", 78, 2), note(10, "A2", 86, 5), note(14, "G2", 80, 2)),
        *bar(3, note(0, "G1", 100, 4), note(6, "Bb1", 84, 3), note(8, "C2", 100, 5), note(14, "E1", 84, 2)),
    ],
)

# The same changes, low and long, for under a busy top.
lofi_synth(
    "bass-two-cups-low.json", "bass", "Two cups, low and slow", 4, TWO_CUPS, "Mellow bass",
    {"duck": 0.3, "level": 0.22, "attack": 0.02, "release": 0.2, "cutoff": 600, "sustain": 0.8},
    [
        *note(0, "F1", 100, 14),
        *note(16, "E1", 100, 12),
        *note(29, "B1", 76, 3),
        *note(32, "A1", 100, 14),
        *note(48, "G1", 100, 7),
        *note(56, "C2", 100, 7),
    ],
)

# --- lo-fi leads and arpeggios -------------------------------------------------

# A thumb piano picking out each chord in eighths, a few notes left to
# chance so that no two times round are the same.
SUNDAY_ARP = [["A4", "C5", "D5", "E5", "F5"], ["G4", "B4", "D5", "E5", "F5"], ["G4", "B4", "C5", "D5", "E5"], ["A4", "B4", "C5", "E5", "G5"]]
ARP_SHAPE = [(0, 0, 92), (2, 2, 78), (4, 4, 86), (6, 3, 70), (8, 1, 84), (10, 3, 72), (12, 2, 80), (14, 4, 68)]
lofi_synth(
    "lead-kalimba-drops.json", "lead", "Kalimba drops", 4, SUNDAY, "Kalimba",
    {"pan": 0.2, "duck": 0.2},
    [
        item
        for number, tones in enumerate(SUNDAY_ARP)
        for step, which, velocity in ARP_SHAPE
        for item in bar(number, note(step, tones[which], velocity, 2, chance=100 if step % 4 == 0 else 85))
    ],
)

# A sleepy tune on the flute: up to the ninth, down to the seventh, and the
# seventh falling onto the third of the next chord.
lofi_synth(
    "lead-sleepy-flute.json", "lead", "Sleepy flute", 4, SUNDAY, "Breathy flute",
    {"pan": 0.15, "duck": 0.15, "level": 0.13},
    [
        *bar(0, note(4, "A4", 78, 2), note(6, "C5", 84, 2), note(8, "E5", 92, 7), note(14, "D5", 80, 3)),
        *bar(1, note(0, "B4", 88, 7), note(8, "A4", 76, 2), note(10, "G4", 78, 2), note(12, "F4", 84, 4)),
        *bar(2, note(0, "E4", 86, 5), note(6, "G4", 80, 2), note(8, "B4", 88, 5), note(12, "D5", 90, 4)),
        *bar(3, note(0, "C5", 92, 9), note(10, "B4", 74, 2), note(12, "A4", 78, 2), note(14, "G4", 74, 2)),
    ],
)

# The Two cups chords broken up in sixteenths, shimmering on the vibes.
TWO_CUPS_ARP = [["A4", "C5", "E5", "G5"], ["G#4", "C5", "D5", "G5"], ["A4", "C5", "E5", "G5"], ["Bb4", "D5", "F5", "A5"], ["Bb4", "D5", "E5", "A5"]]
lofi_synth(
    "lead-two-cups-vibes.json", "lead", "Two cups on the vibes", 4, TWO_CUPS, "Late vibes",
    {"pan": 0.2, "duck": 0.15, "level": 0.15},
    [
        *[
            item
            for number, which in [(0, 0), (1, 1), (2, 2)]
            for step, index, velocity in [(0, 0, 88), (3, 1, 70), (6, 2, 80), (8, 3, 86), (11, 2, 66), (14, 1, 74)]
            for item in bar(number, note(step, TWO_CUPS_ARP[which][index], velocity, 3, chance=100 if step in (0, 8) else 80))
        ],
        *bar(3, note(0, "Bb4", 88, 3), note(3, "D5", 70, 3), note(6, "F5", 80, 2), note(8, "E5", 86, 3), note(11, "D5", 66, 3), note(14, "Bb4", 74, 2)),
    ],
)

# A slow tune over Two cups, sitting on the sharp ninth over the E.
lofi_synth(
    "lead-two-cups-tune.json", "lead", "Little two cups tune", 4, TWO_CUPS, "Soft lead",
    {"pan": 0.15, "duck": 0.15, "level": 0.13},
    [
        *bar(0, note(2, "E5", 84, 2), note(4, "G5", 90, 4), note(10, "E5", 80, 2), note(12, "C5", 84, 4)),
        *bar(1, note(0, "B4", 80, 2), note(2, "D5", 86, 2), note(4, "G5", 92, 8), note(14, "F5", 72, 2)),
        *bar(2, note(0, "E5", 88, 6), note(8, "C5", 80, 2), note(10, "B4", 78, 2), note(12, "A4", 84, 4)),
        *bar(3, note(0, "Bb4", 82, 4), note(4, "D5", 86, 4), note(8, "E5", 88, 6), note(14, "G5", 76, 2)),
    ],
)


# ============================================================================
# House and deep house, in A minor, 118 to 124 BPM.
#
# Two progressions that share their first two bars:
#   "Deep two" changes:  Am9 | Fmaj9                  (i-VI, two bars)
#   "Top four" changes:  Am9 | Fmaj9 | Dm9 | G6/9     (i-VI-iv-VII, four bars)
# A bass line for one sits under the other too: over the A and the F of
# Deep two, the D and the G of Top four sound as Dm11 and Fmaj13#11, and the
# other way round as Dm9/A and Fmaj9/G.
# ============================================================================

HOUSE = "house"
DEEP_TWO = "i9 | VImaj9"
TOP_FOUR = "i9 | VImaj9 | iv9 | VII6/9"


def house_drums(file, name, bars, tempo, swing, kit, tracks, **extra):
    CARTRIDGES.append(drums(file, name, HOUSE, bars, tempo, swing, kit, tracks, **extra))


def house_synth(file, kind, name, bars, changes, patch, params, notes):
    CARTRIDGES.append(synth(file, kind, name, HOUSE, bars, HOUSE_KEY, changes, patch, params, notes))


# --- house drums ---------------------------------------------------------------

# The plain truth: a kick on every beat, claps on two and four, the hat
# opening on every offbeat and a shaker shuffling underneath.
house_drums(
    "drums-four-to-the-floor.json", "Four to the floor", 1, 122, 0.0, "Club",
    {
        "kick": {"params": {"level": 0.78}, "hits": hits(grid("9...9...9...9..."))},
        "clap": {"hits": hits(grid("....8.......8..."))},
        "hat": {"params": {"pan": 0.15, "level": 0.45}, "hits": hits(grid("6...6...6...6..."))},
        "open_hat": {"params": {"pan": 0.15, "level": 0.36}, "hits": hits(grid("..8...8...8...8."))},
        "perc": {"params": {"pan": -0.3, "level": 0.45}, "hits": hits(grid("3242324232423242"))},
    },
)

# Deep and swung: a rim instead of a snare, a conga answering it, hats
# that shuffle, an open hat on the offbeats.
house_drums(
    "drums-deep-shuffle.json", "Deep shuffle", 2, 120, 0.25, "Deep",
    {
        "kick": {"hits": hits(grid("9...9...9...9...", "9...9...9...9..."))},
        "snare": {"params": {"level": 0.5, "pan": 0.1}, "hits": hits(grid("....7.......7...", "....7..4..5.7..."), chance={23: 70, 26: 60})},
        "clap": {"params": {"level": 0.3}, "hits": hits(grid("............7...", "............8..."))},
        "hat": {"params": {"pan": 0.2}, "hits": hits(grid("6.4.6.4.6.4.6.4.", "6.4.6.4.6.426.4."), chance={27: 50})},
        "open_hat": {"params": {"pan": 0.2, "level": 0.3}, "hits": hits(grid("..7...7...7...7.", "..7...7...7...8."))},
        "perc": {
            "patch": "Conga",
            "params": {"pan": -0.35, "level": 0.32, "reverb": 0.15},
            "hits": hits(grid("......6..5....4.", "...5..6.......6."), chance={14: 70, 19: 60}),
        },
    },
)

# A kick that skips at the end of the second bar, claps with a ghost, hats
# on the eighths and a crisp sixteenth before every clap.
house_drums(
    "drums-garage-skip.json", "Garage skip", 2, 124, 0.15, "Deep",
    {
        "kick": {"hits": hits(grid("9...9...9...9...", "9...9...9...9.6."))},
        "clap": {"hits": hits(grid("....8.......8...", "....8.......8..3"), chance={31: 60})},
        "hat": {"params": {"pan": 0.15}, "hits": hits(grid("6.4.6.456.4.6.45", "6.4.6.456.4.6.4."))},
        "open_hat": {"params": {"pan": 0.15, "level": 0.28}, "hits": hits(grid("..6.......6.....", "..6.......6...6."))},
        "perc": {"params": {"pan": -0.3, "level": 0.45}, "hits": hits(grid("..5...5...5...5.", "..5...5...5...5."))},
    },
)

# Four bars on the ride: it rides the offbeats, the clap holds two and
# four, and a snare roll climbs into the top of the loop.
house_drums(
    "drums-ride-the-night.json", "Ride the night", 4, 123, 0.0, "Deep",
    {
        "kick": {"hits": hits(grid(*["9...9...9...9..."] * 4))},
        "clap": {"hits": hits(grid(*["....8.......8..."] * 4))},
        "snare": {
            "patch": "Snappy snare",
            "params": {"level": 0.36, "pan": -0.1, "reverb": 0.2},
            "hits": hits(grid("................", "................", "................", "........34455678"), repeat={62: 2, 63: 2}),
        },
        "hat": {"params": {"pan": 0.2}, "hits": hits(grid(*["5.4.5.4.5.4.5.4."] * 4))},
        "cymbal": {"params": {"pan": -0.25, "level": 0.26}, "hits": hits(grid(*["..7...7...7...7."] * 4))},
        "perc": {"params": {"pan": 0.3, "level": 0.3}, "hits": hits(grid(*["3232323232323232"] * 4))},
    },
)

# Dry and minimal: a soft kick, a rim that plays off the beat, ticking hats.
house_drums(
    "drums-minimal-tick.json", "Minimal tick", 1, 118, 0.1, "Deep",
    {
        "kick": {"params": {"level": 0.85}, "hits": hits(grid("8...8...8...8..."))},
        "snare": {"params": {"level": 0.5, "pan": 0.15, "echo": 0.15}, "hits": hits(grid("...6..5...6...5."))},
        "hat": {"params": {"pan": -0.15}, "hits": hits(grid("..6...6...6...6."))},
        "perc": {"params": {"pan": 0.3, "level": 0.3}, "hits": hits(grid("2323232323232323"))},
    },
)

# --- house chords --------------------------------------------------------------

# Voiced close around middle C, so that from chord to chord only a note or
# two moves: Am9 to Fmaj9 is the B falling to an A.
HOUSE_CLOSE = ["G3 B3 C4 E4", "G3 A3 C4 E4", "F3 A3 C4 E4", "E3 A3 B3 D4"]

# Stabs off the beat, left to echo: the chord memory of deep house.
house_synth(
    "keys-memory-stabs.json", "keys", "Chord memory stabs", 2, DEEP_TWO, "Deep stab",
    {"duck": 0.4, "pan": -0.1, "level": 0.24},
    [
        *bar(0, *[chord(step, "C4 E4 G4 B4", velocity, 1, top=4) for step, velocity in [(3, 96), (6, 84), (10, 92), (13, 80)]]),
        *bar(1, *[chord(step, "C4 E4 G4 A4", velocity, 1, top=4) for step, velocity in [(3, 96), (6, 84), (10, 92), (12, 76), (14, 88)]]),
    ],
)

# The two chords held as a pad, the top note falling from B to A.
house_synth(
    "keys-midnight-pads.json", "keys", "Midnight pads", 2, DEEP_TWO, "Warm pad",
    {"duck": 0.35, "level": 0.17, "attack": 0.6, "release": 1.2},
    [*chord(0, "A3 C4 E4 G4 B4", 84, 16), *chord(16, "F3 C4 E4 G4 A4", 84, 16)],
)

# An electric piano that plays round the kick, pushing into each chord.
house_synth(
    "keys-night-drive.json", "keys", "Night drive Rhodes", 4, TOP_FOUR, "Velvet keys",
    {"duck": 0.3, "pan": -0.1, "level": 0.13},
    [
        item
        for number in range(4)
        for step, velocity, length, chance in [(0, 86, 3, 100), (3, 64, 2, 70), (6, 80, 3, 100), (10, 84, 2, 100), (13, 66, 2, 80)]
        for item in bar(number, chord(step, HOUSE_CLOSE[number], velocity, length, strum=2, top=4, chance=chance))
    ],
)

# The organ on every offbeat, as in the clubs of the early nineties.
house_synth(
    "keys-organ-stabs.json", "keys", "Offbeat organ", 4, TOP_FOUR, "House organ",
    {"duck": 0.45, "pan": -0.1, "level": 0.16},
    [
        item
        for number, voicing in enumerate(["C4 E4 G4 B4", "C4 E4 G4 A4", "C4 E4 F4 A4", "B3 D4 E4 A4"])
        for step, velocity in [(2, 96), (6, 84), (10, 92), (14, 80)]
        for item in bar(number, chord(step, voicing, velocity, 1, top=2))
    ],
)

# Long stabs in threes against the four of the beat, the filter opening and
# closing over the four bars.
house_synth(
    "keys-filter-sweep.json", "keys", "Filter sweep memory", 4, TOP_FOUR, "Deep stab",
    {"duck": 0.4, "pan": 0.05, "level": 0.24, "lfo_shape": 1, "lfo_sync": 1, "lfo_filter": 1.6, "cutoff": 500, "decay": 0.9, "sustain": 0.3},
    [
        item
        for number in range(4)
        for step, velocity in [(0, 92), (3, 78), (6, 88), (9, 76), (12, 86), (14, 72)]
        for item in bar(number, chord(step, HOUSE_CLOSE[number], velocity, 2, top=4))
    ],
)

# --- house bass ----------------------------------------------------------------

# An organ bass that never sits still: the root, its octave, and a run up
# to the next chord.
house_synth(
    "bass-organ-donor.json", "bass", "Organ donor", 2, DEEP_TWO, "Organ bass",
    {"duck": 0.5},
    [
        *bar(0, note(0, "A1", 112, 2), note(3, "A2", 84, 1), note(6, "A1", 100, 2), note(9, "G2", 80, 1), note(10, "A2", 90, 1), note(12, "E2", 96, 2), note(14, "G2", 84, 2)),
        *bar(1, note(0, "F1", 112, 2), note(3, "F2", 84, 1), note(6, "F1", 100, 2), note(9, "E2", 80, 1), note(10, "F2", 90, 1), note(12, "C2", 96, 2), note(14, "E2", 84, 1), note(15, "G2", 72, 1)),
    ],
)

# The bass on every offbeat, pushed down by every kick.
house_synth(
    "bass-offbeat-sub.json", "bass", "Offbeat sub", 2, DEEP_TWO, "Sub bass",
    {"duck": 0.65, "level": 0.34, "osc2_level": 0.65, "cutoff": 600},
    [
        *bar(0, *[note(step, "A1", velocity, 2) for step, velocity in [(2, 104), (6, 96), (10, 104), (14, 92)]]),
        *bar(1, *[note(step, "F1", velocity, 2) for step, velocity in [(2, 104), (6, 96), (10, 104)]], note(14, "G1", 92, 2)),
    ],
)

# Funky and elastic: octave pops, and a tie at the end of each beat that
# slides into the next note.
house_synth(
    "bass-rubber-band.json", "bass", "Rubber band bass", 4, TOP_FOUR, "Pluck bass",
    {"duck": 0.5, "glide": 0.05, "cutoff": 220, "filter_env": 2.8},
    [
        *bar(0, note(0, "A1", 110, 2), note(3, "A1", 70, 1), note(6, "A2", 100, 3), note(8, "G2", 90, 2), note(10, "E2", 94, 2), note(13, "A1", 76, 1), note(14, "C2", 88, 2)),
        *bar(1, note(0, "F1", 110, 2), note(3, "F1", 70, 1), note(6, "F2", 100, 3), note(8, "E2", 90, 2), note(10, "C2", 94, 2), note(13, "F1", 76, 1), note(14, "A1", 88, 2)),
        *bar(2, note(0, "D2", 110, 2), note(3, "D2", 70, 1), note(6, "D3", 100, 3), note(8, "C3", 90, 2), note(10, "A2", 94, 2), note(13, "D2", 76, 1), note(14, "F2", 88, 2)),
        *bar(3, note(0, "G1", 110, 2), note(3, "G1", 70, 1), note(6, "G2", 100, 3), note(8, "F2", 90, 2), note(10, "D2", 94, 2), note(12, "B1", 84, 2), note(14, "G#1", 88, 2)),
    ],
)

# Galloping pairs on the offbeats, deep and round.
house_synth(
    "bass-deep-walker.json", "bass", "Deep gallop", 4, TOP_FOUR, "Organ bass",
    {"duck": 0.55, "level": 0.38, "cutoff": 900, "tine": 0.12},
    [
        item
        for number, (root, fifth) in enumerate([("A1", "E2"), ("F1", "C2"), ("D2", "A2"), ("G1", "D2")])
        for step, name, velocity in [(2, root, 104), (3, root, 64), (6, root, 98), (7, fifth, 66), (10, root, 104), (11, root, 64), (14, fifth, 92), (15, root, 70)]
        for item in bar(number, note(step, name, velocity, 1))
    ],
)

# Long round roots under the kick, with a step up into each next one.
house_synth(
    "bass-sunday-sub.json", "bass", "Sunday sub", 4, TOP_FOUR, "Sub bass",
    {"duck": 0.6, "level": 0.34},
    [
        *bar(0, note(0, "A1", 100, 6), note(8, "A1", 92, 5), note(14, "E1", 84, 2)),
        *bar(1, note(0, "F1", 100, 6), note(8, "F1", 92, 5), note(14, "C2", 84, 2)),
        *bar(2, note(0, "D2", 100, 6), note(8, "D2", 92, 5), note(14, "A1", 84, 2)),
        *bar(3, note(0, "G1", 100, 6), note(8, "G1", 92, 5), note(14, "G#1", 84, 2)),
    ],
)

# --- house leads and arpeggios -------------------------------------------------

# A marimba in dotted eighths, three against the four of the kick.
house_synth(
    "lead-marimba-steps.json", "lead", "Marimba steps", 2, DEEP_TWO, "Marimba",
    {"pan": 0.2, "duck": 0.3, "level": 0.25},
    [
        item
        for number, tones in enumerate([["A4", "C5", "E5", "G5", "B5"], ["A4", "C5", "E5", "F5", "G5"]])
        for step, which, velocity in [(0, 4, 96), (3, 2, 80), (6, 3, 90), (9, 1, 76), (12, 2, 86), (14, 0, 70)]
        for item in bar(number, note(step, tones[which], velocity, 2))
    ],
)

# A few bell notes from the minor pentatonic, left to echo. They sit over
# either progression, so it is written over none.
house_synth(
    "lead-dub-bell.json", "lead", "Dub bell", 4, "", "Dub bell",
    {"pan": 0.25, "duck": 0.2},
    [
        *bar(0, note(2, "E5", 96, 2), note(11, "C5", 78, 2)),
        *bar(1, note(6, "D5", 84, 2), note(14, "E5", 70, 2, chance=60)),
        *bar(2, note(2, "G5", 92, 2), note(11, "E5", 78, 2)),
        *bar(3, note(6, "A4", 86, 3), note(10, "C5", 70, 2, chance=60)),
    ],
)

# Sixteenths up and down each chord, accented on the beat, with an echo.
NIGHT_ARP = [["A4", "C5", "E5", "G5"], ["A4", "C5", "E5", "F5"], ["A4", "C5", "D5", "F5"], ["B4", "D5", "E5", "G5"]]
house_synth(
    "lead-night-arp.json", "lead", "Night bus arp", 4, TOP_FOUR, "Short pluck",
    {"pan": 0.2, "duck": 0.35, "level": 0.26},
    [
        item
        for number, tones in enumerate(NIGHT_ARP)
        for step in range(16)
        for item in bar(number, note(step, tones[[0, 1, 2, 3, 2, 1][step % 6]], 96 if step % 4 == 0 else 72, 1))
    ],
)

# A hook to hum: the same rhythm each bar, climbing through the chords.
house_synth(
    "lead-top-four-hook.json", "lead", "Top four hook", 4, TOP_FOUR, "Bright pluck",
    {"pan": 0.15, "duck": 0.3, "level": 0.24},
    [
        *bar(0, note(0, "E5", 96, 2), note(3, "G5", 86, 2), note(6, "A5", 92, 3), note(10, "G5", 80, 2), note(12, "E5", 88, 3)),
        *bar(1, note(0, "C5", 92, 2), note(3, "E5", 84, 2), note(6, "G5", 90, 3), note(10, "E5", 78, 2), note(14, "D5", 80, 2)),
        *bar(2, note(0, "D5", 96, 2), note(3, "F5", 86, 2), note(6, "A5", 92, 3), note(10, "F5", 80, 2), note(12, "E5", 88, 3)),
        *bar(3, note(0, "D5", 92, 2), note(3, "E5", 84, 2), note(6, "B4", 90, 3), note(10, "D5", 78, 2), note(14, "B4", 80, 2)),
    ],
)

# ============================================================================
# Preview songs: each a drum loop, a bass line, chords and a lead, poured
# into a song in the genre's key, with the master section of the shipped
# song of that genre. Between them every cartridge is heard.
# ============================================================================

LOFI_MASTER = {
    "volume": 1.0, "cutoff": 6500, "resonance": 0.1, "reverb_time": 1.6, "reverb_damp": 0.6,
    "reverb_level": 0.7, "echo_time": 3, "echo_feedback": 0.35, "tape_wow": 0.35,
    "tape_flutter": 0.2, "tape_drive": 0.3, "tape_hiss": 0.3, "tape_crackle": 0.3,
}
HOUSE_MASTER = {
    "volume": 0.8, "reverb_time": 1.4, "reverb_damp": 0.5, "reverb_level": 0.6, "echo_time": 3,
    "echo_feedback": 0.4,
}


def named(name: str) -> dict:
    found = [cartridge for cartridge in CARTRIDGES if cartridge["name"] == name]
    assert len(found) == 1, f"no single cartridge called {name}"
    return found[0]


def add_preview(file: str, key: tuple[int, str], master: dict, names: list[str]) -> None:
    PREVIEW_SONGS.append({"file": file, "song": preview(file, key, master, [named(name) for name in names])})


add_preview("lofi-1", LOFI_KEY, LOFI_MASTER, ["Dusty Sunday breaks", "Walking home bass", "Sunday morning Rhodes", "Sleepy flute"])
add_preview("lofi-2", LOFI_KEY, LOFI_MASTER, ["Rainy sidestick", "Deep sigh", "Rainy window", "Kalimba drops"])
add_preview("lofi-3", LOFI_KEY, LOFI_MASTER, ["Late bus home", "Two cups bass", "Two cups of tea", "Little two cups tune"])
add_preview("lofi-4", LOFI_KEY, LOFI_MASTER, ["Coffee shop ride", "Two cups, low and slow", "Velvet two cups pad", "Two cups on the vibes"])
add_preview("lofi-5", LOFI_KEY, LOFI_MASTER, ["Tape loop no. 1", "Deep sigh", "Lazy Charleston comp", "Sleepy flute"])
add_preview("house-1", HOUSE_KEY, HOUSE_MASTER, ["Four to the floor", "Organ donor", "Chord memory stabs", "Marimba steps"])
add_preview("house-2", HOUSE_KEY, HOUSE_MASTER, ["Deep shuffle", "Offbeat sub", "Midnight pads", "Dub bell"])
add_preview("house-3", HOUSE_KEY, HOUSE_MASTER, ["Garage skip", "Rubber band bass", "Night drive Rhodes", "Top four hook"])
add_preview("house-4", HOUSE_KEY, HOUSE_MASTER, ["Ride the night", "Deep gallop", "Offbeat organ", "Night bus arp"])
add_preview("house-5", HOUSE_KEY, HOUSE_MASTER, ["Minimal tick", "Sunday sub", "Filter sweep memory", "Dub bell"])
# A bass line written over Deep two, under chords written over Top four.
add_preview("house-cross-1", HOUSE_KEY, HOUSE_MASTER, ["Four to the floor", "Offbeat sub", "Offbeat organ", "Night bus arp"])
add_preview("house-cross-2", HOUSE_KEY, HOUSE_MASTER, ["Ride the night", "Organ donor", "Night drive Rhodes", "Dub bell"])


def write() -> list[Path]:
    written = []
    for path in OUT.glob("*/*.json"):
        path.unlink()
    for cartridge in CARTRIDGES:
        check(cartridge)
        folder = OUT / cartridge["genre"]
        folder.mkdir(parents=True, exist_ok=True)
        path = folder / cartridge["file"]
        assert path not in written, f"two cartridges are called {path.name}"
        text = cartridge_text(cartridge)
        json.loads(text)
        path.write_text(text)
        written.append(path)
    PREVIEWS.mkdir(parents=True, exist_ok=True)
    for song in PREVIEW_SONGS:
        (PREVIEWS / f"{song['file']}.json").write_text(json.dumps(song["song"], indent=1) + "\n")
    return written


def render_previews() -> None:
    for song in PREVIEW_SONGS:
        path = PREVIEWS / f"{song['file']}.json"
        subprocess.run(
            [str(ROOT / "tools" / "render.sh"), "--song", str(path), "--name", f"cartridges/{song['file']}"],
            check=True,
        )


def main() -> int:
    written = write()
    print(f"wrote {len(written)} cartridges to cartridges/ and {len(PREVIEW_SONGS)} previews to .shots/cartridges/")
    if "--render" in sys.argv:
        render_previews()
    return 0


if __name__ == "__main__":
    sys.exit(main())
