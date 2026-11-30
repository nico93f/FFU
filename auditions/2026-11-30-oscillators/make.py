#!/usr/bin/env python3
"""Sounds made with the synth's new oscillators (iteration 16, package C), for
the listening page: two stacks of saws an octave apart (unison on both
oscillators, without the wavetable), wide square chords (a square stacked), a
growl with a sub of its own under it (the second oscillator freed for a
detuned layer), a chip lead whose duty truly flips (the wavetable's position
snapped to its frames), a pad whose table follows the key (darker up the
keyboard), a lead of fifths (OSC 1 a fifth above OSC 2, detuned), and a
hoover from stacks of saws.

It keeps to the batches before it (auditions/2026-11-29-modulation/make.py,
whose helpers it writes out again): each sound is a game patch with changes,
played in a phrase alone for two bars and then from the top with a quiet band
of the game's own sounds; and beside each, as the "now" side (A on the page),
the nearest sound the game has, on the same phrase, at the same loudness to
the ear (each proposal's `level` set from `.shots/oscillators/levels.py`'s
numbers in the package's worktree). This script writes, next to it:

    patches/synth/<name>.json    each new sound, in the game's patch format
    songs/<id>.json              the phrase that shows a proposal off
    songs/<id>.now.json          the same phrase on the game's sound
    batch.json                   the batch, for the listening page

and the audio is made from the songs with

    auditions/2026-11-30-oscillators/make.py
    tools/audition.sh --render 2026-11-30-oscillators

House and its kin, in A minor over Top four (Am9 | Fmaj9 | Dm9 | G6/9) at
122, the house master, the Deep kit. Nothing here touches the game: a kept
proposal is copied into patches/ by whoever picks it up.

The first oscillator's stack is `wave_unison`, `wave_detune` and
`wave_width` (the wavetable's, which stack any of its waves since this
package); the second's `osc2_unison`, `osc2_unison_detune` and
`osc2_unison_width`. The matrix's new targets are "osc 1 pitch" (24
semitones), "sub level" (the whole of it) and "unison detune" (50 cents).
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
DRUMS = ["kick", "snare", "clap", "hat", "open_hat", "tom", "perc", "cymbal"]
STEPS = 16
SONG_OWNED = {"pan": 0, "duck": 0, "mute": 0, "swing": 0, "offset": 0}
VELOCITY = {"1": 22, "2": 34, "3": 46, "4": 58, "5": 70, "6": 82, "7": 94, "8": 106, "9": 118, "X": 127}

# The engine's choices, by name (tools/render.sh --describe).
LFO_SHAPES = ["sine", "triangle", "saw", "square", "random", "smooth random"]
LFO_SYNCS = [
    "off", "4 bars", "2 bars", "1 bar", "1/2", "1/4", "1/4T", "1/8", "1/8T", "1/16", "1/16T", "1/32",
    "8 bars", "16 bars", "32 bars",
]
WAVES = ["sine", "triangle", "saw", "square", "wavetable"]
TABLES = [
    "basic", "pulse", "sync", "bend", "reso", "fold", "fm", "growl", "vowels", "organ", "chip", "crush", "comb",
    "drift",
]
CHOICES = {
    "osc1_shape": WAVES,
    "osc2_shape": WAVES,
    "wave_table": TABLES,
    "osc2_table": ["same", *TABLES],
    "sub_octave": ["1 down", "2 down"],
    "sub_shape": ["sine", "square"],
    "wave_snap": ["off", "on"],
    "lfo_shape": LFO_SHAPES,
    "lfo2_shape": LFO_SHAPES,
    "wave_lfo_shape": LFO_SHAPES,
    "lfo_sync": LFO_SYNCS,
    "lfo2_sync": LFO_SYNCS,
    "wave_lfo_sync": LFO_SYNCS,
    "lfo_trigger": ["free", "each note"],
    "lfo2_trigger": ["free", "each note"],
    "filter_type": ["low pass", "high pass", "band pass", "notch", "vowel"],
    "filter_slope": ["12 dB", "24 dB"],
    "drive_shape": ["soft", "hard", "fold"],
    "drive_place": ["before filter", "after filter"],
}
for slot in range(1, 5):
    CHOICES[f"mod{slot}_source"] = ["off", "lfo 1", "lfo 2", "env 2", "filter env", "velocity", "key", "random"]
    CHOICES[f"mod{slot}_target"] = [
        "pitch", "osc 2 pitch", "cutoff", "resonance", "level", "pan", "wave position", "lfo 1 depth",
        "osc 1 pitch", "sub level", "unison detune",
    ]
# The matrix's span of the unisons' detune, in cents.
DETUNE_SPAN = 50.0

HOUSE_MASTER = {
    "volume": 0.8, "reverb_time": 1.4, "reverb_damp": 0.5, "reverb_level": 0.6, "echo_time": 3,
    "echo_feedback": 0.4,
}
HOUSE_TEMPO = 122
HOUSE_KEY = {"root": 9, "scale": "minor"}


# --- sounds ------------------------------------------------------------------------

NEW_PATCHES: dict[tuple[str, str], dict] = {}


def slug(name: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-")


def sound(name: str, base: str, **changes) -> dict:
    """A new synth patch: the game's synth patch `base`, with changes. A
    choice may be given by its name."""
    params = dict(LIBRARY[("synth", base)]["params"])
    for param, value in changes.items():
        assert param in params, f"{name}: a synth has no parameter {param}"
        if isinstance(value, str):
            value = CHOICES[param].index(value)
        params[param] = value
    patch = {"name": name, "for": "synth", "params": params, "base": base, "file": f"patches/synth/{slug(name)}.json"}
    assert ("synth", name) not in LIBRARY, f"{name} is already the name of one of the game's sounds"
    assert ("synth", name) not in NEW_PATCHES, f"two sounds are called {name}"
    NEW_PATCHES[("synth", name)] = patch
    return patch


def route(slot: int, source: str, target: str, amount: float) -> dict:
    """The knobs of one route of the matrix."""
    return {f"mod{slot}_source": source, f"mod{slot}_target": target, f"mod{slot}_amount": amount}


def game(kind: str, name: str) -> dict:
    """One of the game's own patches, as it is."""
    found = LIBRARY[(kind, name)]
    return {"name": found["name"], "for": kind, "params": dict(found["params"]), "file": None}


def game_kit(name: str) -> dict:
    return {"name": name, "patches": {drum: game(drum, KITS[name][drum]) for drum in DRUMS}, "file": None}


# --- writing notes down ---------------------------------------------------------------


def grid(*bars: str) -> dict[int, int]:
    """Drum hits as {step: velocity}, a character a step: "9...5..." ."""
    found = {}
    for bar_number, text in enumerate(bars):
        text = text.replace(" ", "")
        assert len(text) == STEPS, f"a bar has 16 steps: {text!r}"
        for step, mark in enumerate(text):
            if mark != ".":
                found[bar_number * STEPS + step] = VELOCITY[mark]
    return found


def hits(steps: dict[int, int]) -> list[list[int]]:
    return [[step, 60, velocity, 1] for step, velocity in sorted(steps.items())]


def note(step: int, name: str, velocity: int, length: int) -> list[list[int]]:
    return [[step, pitch(name), velocity, length]]


def chord(step: int, names: str, velocity: int, length: int, top: int = 0) -> list[list[int]]:
    named = names.split()
    found = []
    for index, name in enumerate(named):
        loud = velocity + (top if index == len(named) - 1 else 0)
        found += note(step, name, max(1, min(127, loud)), length)
    return found


def bar(number: int, *groups: list[list[int]]) -> list[list[int]]:
    return [[item[0] + number * STEPS, *item[1:]] for group in groups for item in group]


def each_bar(per_bar: list, make) -> list[list[int]]:
    """make(thing) for each bar's thing, moved into that bar."""
    return [item for number, thing in enumerate(per_bar) for item in bar(number, make(thing))]


def octave(notes: list[list[int]], by: int) -> list[list[int]]:
    return [[item[0], item[1] + 12 * by, *item[2:]] for item in notes]


def line(*steps: tuple) -> list[list[int]]:
    """A bar of single notes: (step, name, velocity, length), and a fifth
    item "slide" for a note held one step into the next, so that a synth with
    glide slides there instead of starting it afresh."""
    found = []
    for step, name, velocity, length, *slide in steps:
        found += note(step, name, velocity, length + (1 if slide else 0))
    return found


# --- songs ------------------------------------------------------------------------


def part(patch: dict, notes: list, **mix) -> dict:
    """A track: a sound, where it sits in the mix, and its notes."""
    params = {**SONG_OWNED, **patch["params"]}
    for param, value in mix.items():
        assert param in params, f"{patch['name']}: no parameter {param}"
        params[param] = value
    return {"patch": patch["name"], "params": params, "notes": sorted(notes)}


def drum_parts(kit_: dict, notes: dict[str, list], mix: dict[str, dict]) -> dict[str, dict]:
    return {drum: part(kit_["patches"][drum], notes[drum], **mix.get(drum, {})) for drum in DRUMS if drum in notes}


def track_entry(track: str, entry: dict, muted: bool = False) -> dict:
    params = dict(entry["params"])
    if muted:
        params["mute"] = 1
    return {"id": track, "patch": entry["patch"], "params": params, "notes": entry["notes"]}


def phrase(name: str, lead: dict[str, dict], band: dict[str, dict], tempo: float = HOUSE_TEMPO, alone: int = 2, bars: int = 4, tail: float = 2.5) -> dict:
    """A song that shows `lead` off: alone for `alone` bars, then from the
    top again for `bars` with `band` joining in."""
    song = {
        "format": 1,
        "name": name,
        "tempo": tempo,
        "swing": 0.0,
        "length": 4 * STEPS,
        "key": HOUSE_KEY,
        "params": dict(HOUSE_MASTER),
        "audition": {"tail": tail, "seed": 7},
    }
    tracks = [track_entry(track, entry) for track, entry in lead.items()]
    tracks += [track_entry(track, entry, muted=True) for track, entry in band.items()]
    song["sections"] = [{"bars": alone}, {"bars": bars, "tracks": [track_entry(track, entry) for track, entry in band.items()]}]
    song["tracks"] = tracks
    return song


# --- the batch ----------------------------------------------------------------------

ITEMS: list[dict] = []
SONGS: dict[str, dict] = {}


def propose(item_id: str, group: str, title: str, about: str, tags: list[str], track: str, patch: dict, notes: list, mix: dict, band: dict, now_patch: dict, now_mix: dict | None = None, alone: int = 2, bars: int = 4, tail: float = 2.5) -> None:
    """A proposal and its "now" side: the same phrase on the game's nearest
    sound (A on the page)."""
    assert item_id not in SONGS, f"two proposals are called {item_id}"
    SONGS[item_id] = phrase(title, {track: part(patch, notes, **mix)}, band, HOUSE_TEMPO, alone, bars, tail)
    SONGS[f"{item_id}.now"] = phrase(
        title, {track: part(now_patch, notes, **(now_mix if now_mix is not None else mix))}, band, HOUSE_TEMPO, alone, bars, tail
    )
    ITEMS.append(
        {
            "id": item_id,
            "kind": "sound",
            "title": title,
            "about": about,
            "audio": [f"{item_id}.mp3", f"{item_id}.now.mp3"],
            "pictures": [],
            "source": patch["file"],
            "replaces": None,
            "tags": ["oscillators", *tags],
            "group": group,
        }
    )


# ======================================================================================
# The band: Top four in A minor at 122, the Deep kit
# ======================================================================================

DEEP = game_kit("Deep")
HOUSE_BEAT = {
    "kick": hits(grid(*["9...9...9...9..."] * 4)),
    "clap": hits(grid(*["....8.......8..."] * 4)),
    "hat": hits(grid(*["5.4.5.4.5.4.5.4."] * 3, "5.4.5.4.5.4.5.45")),
    "open_hat": hits(grid(*["..7...7...7...7."] * 4)),
}
HOUSE_BEAT_MIX = {"kick": {"level": 0.75}, "clap": {"level": 0.28}, "hat": {"pan": 0.2, "level": 0.5}, "open_hat": {"pan": 0.2, "level": 0.24}}


def house_drums(level: float = 1.0) -> dict:
    mix = {drum: dict(values) for drum, values in HOUSE_BEAT_MIX.items()}
    for values in mix.values():
        values["level"] = round(values["level"] * level, 3)
    return drum_parts(DEEP, HOUSE_BEAT, mix)


TOP_FOUR = ["G3 B3 C4 E4", "G3 A3 C4 E4", "F3 A3 C4 E4", "E3 A3 B3 D4"]
TOP_FOUR_WIDE = ["A3 C4 E4 G4 B4", "F3 C4 E4 G4 A4", "D3 A3 C4 E4 F4", "G3 B3 D4 E4 A4"]


def house_rhodes(voicings=TOP_FOUR) -> list[list[int]]:
    hits_ = [(0, 86, 3), (3, 64, 2), (6, 80, 3), (10, 84, 2), (13, 66, 2)]
    return each_bar(voicings, lambda names: [i for step, v, length in hits_ for i in chord(step, names, v, length, top=4)])


def house_bass(velocity: int = 100) -> list[list[int]]:
    """Long round roots under the kick, a step into each next one."""
    steps = [("A1", "E1"), ("F1", "C2"), ("D2", "A1"), ("G1", "G#1")]
    return each_bar(steps, lambda names: note(0, names[0], velocity, 6) + note(8, names[0], velocity - 8, 5) + note(14, names[1], velocity - 16, 2))


def held(voicings=TOP_FOUR, velocity: int = 84, length: int = 16) -> list[list[int]]:
    return each_bar(voicings, lambda names: chord(0, names, velocity, length, top=4))


def keys_band(level: float = 0.11) -> dict:
    return {"keys": part(game("synth", "Velvet keys"), house_rhodes(), level=level, duck=0.3, pan=-0.1)}


def bass_band(level: float = 0.3) -> dict:
    return {"bass": part(game("synth", "Sub bass"), house_bass(), level=level, duck=0.6)}


UNDER_BASS = {**house_drums(0.9), **keys_band()}
UNDER_KEYS = {**house_drums(0.85), **bass_band()}
UNDER_LEAD = {**house_drums(0.8), **bass_band(0.26), **keys_band(0.09)}

PADS = "Pads and chords"
LEADS = "Leads"
BASSES = "Basses"

# A lead line over Top four: held notes and quick ones.
SINGING = [
    *bar(0, note(0, "E5", 96, 6), note(6, "G5", 90, 2), note(8, "A5", 100, 8)),
    *bar(1, note(0, "G5", 94, 4), note(4, "E5", 88, 4), note(8, "C5", 96, 8)),
    *bar(2, note(0, "D5", 96, 6), note(6, "F5", 90, 2), note(8, "A5", 100, 8)),
    *bar(3, note(0, "G5", 94, 3), note(3, "E5", 88, 3), note(6, "D5", 92, 10)),
]

# --- two stacks of saws an octave apart -------------------------------------------------------

propose(
    "two-stacks", LEADS, "Two stacks of saws",
    "A trance lead from plain saws: the first oscillator a saw stacked seven times, 30 cents out either way and wide; "
    "the second a saw an octave up, stacked five times of its own; and the second LFO slowly widening and narrowing "
    "both stacks by ten cents, so the lead breathes. Only the first oscillator could be stacked before, and only on "
    "the wavetable. A is Supersaw lead, the game's: the wavetable's saw stacked eight times, nothing an octave up.",
    ["lead", "unison", "supersaw"],
    "lead",
    sound(
        "Two stacks of saws", "Supersaw lead", osc1_shape="saw", wave_unison=7, wave_detune=30, wave_width=0.8,
        osc2_shape="saw", osc2_level=0.45, osc2_semi=12, osc2_detune=0, osc2_unison=5, osc2_unison_detune=22,
        osc2_unison_width=1.0, lfo2_shape="sine", lfo2_rate=0.25, **route(1, "lfo 2", "unison detune", 10 / DETUNE_SPAN),
        level=0.157,
    ),
    SINGING, {"duck": 0.3},
    UNDER_LEAD,
    now_patch=game("synth", "Supersaw lead"), now_mix={"duck": 0.3},
)

# --- wide square chords -----------------------------------------------------------------------

propose(
    "wide-squares", PADS, "Wide square chords",
    "Chords of squares, each note five squares 18 cents apart spread across the stereo field, a square an octave "
    "down under them: hollow and wide where a saw stack is bright, the 90s organ-house stab. A is Supersaw chords, "
    "the widest chords the game has, saws on the wavetable.",
    ["chords", "unison", "square"],
    "keys",
    sound(
        "Wide square chords", "Chord stab", osc1_shape="square", wave_unison=5, wave_detune=18, wave_width=1.0,
        osc2_shape="square", osc2_level=0.3, osc2_semi=-12, osc2_detune=0, chorus=0, level=0.318,
    ),
    house_rhodes(TOP_FOUR_WIDE), {"duck": 0.3},
    UNDER_KEYS,
    now_patch=game("synth", "Supersaw chords"), now_mix={"duck": 0.3},
)

# --- a growl with a sub of its own ------------------------------------------------------------


def wobble_bar(names: tuple[str, str]) -> list[list[int]]:
    root, fifth = names
    return line((0, root, 112, 6), (6, root, 100, 4), (10, fifth, 104, 3), (14, root, 96, 2))


propose(
    "growl-sub", BASSES, "Growl over a sub of its own",
    "Growl wobble with the sub oscillator under it, a sine an octave down, and the second oscillator, which the "
    "game's spends on that sine, freed for a saw detuned against the growl: the wobble grows a reese's churn on top "
    "while the floor stays clean and steady. A is Growl wobble as it is, its sub the second oscillator's sine.",
    ["bass", "sub", "growl"],
    "bass",
    sound(
        "Growl over a sub", "Growl wobble", osc2_shape="saw", osc2_level=0.3, osc2_semi=0, osc2_detune=16,
        sub_level=0.55, sub_shape="sine", sub_octave="1 down", level=0.261,
    ),
    each_bar([("A1", "E2"), ("F1", "C2"), ("D2", "A1"), ("G1", "D2")], wobble_bar), {"duck": 0.4},
    UNDER_BASS,
    now_patch=game("synth", "Growl wobble"), now_mix={"duck": 0.4},
)

# --- a chip lead whose duty truly flips -------------------------------------------------------

CHIP_LINE = each_bar(
    [["A4", "C5", "E5", "A5"], ["A4", "C5", "F5", "A5"], ["A4", "D5", "F5", "A5"], ["B4", "D5", "G5", "B5"]],
    lambda tones: [i for step in range(0, 16, 2) for i in note(step, tones[[0, 1, 2, 3, 2, 1, 3, 2][step // 2]], 100, 2)],
)

propose(
    "chip-flips", LEADS, "Chip lead whose duty flips",
    "Chip lead, duty flip with its position snapped to the chip table's frames: each note starts as a thin pulse of "
    "an eighth, jumps to a quarter and then to a square as its envelope falls, three true widths a console has, "
    "no blends between them. A is the game's Chip lead, duty flip, whose envelope glides through blends of the "
    "widths, softer and a little phasey.",
    ["lead", "chip", "snap"],
    "lead",
    sound("Chip lead whose duty flips", "Chip lead, duty flip", wave_snap="on", level=0.116),
    CHIP_LINE, {"duck": 0.3, "pan": 0.1},
    UNDER_LEAD,
    now_patch=game("synth", "Chip lead, duty flip"), now_mix={"duck": 0.3, "pan": 0.1},
)

# --- a pad whose table follows the key --------------------------------------------------------

CLIMBING = [
    *bar(0, chord(0, "A2 E3 A3 C4", 84, 8), chord(8, "A3 E4 G4 C5", 84, 8)),
    *bar(1, chord(0, "F2 C3 F3 A3", 84, 8), chord(8, "F4 A4 C5 E5", 84, 8)),
    *bar(2, chord(0, "D2 A2 D3 F3", 84, 8), chord(8, "D5 F5 A5 C6", 84, 8)),
    *bar(3, chord(0, "G2 D3 G3 B3", 84, 8), chord(8, "G5 B5 D6 E6", 84, 8)),
]

propose(
    "key-pad", PADS, "Pad that darkens up the keys",
    "Pulse pad opened up (its filter at 3.2 kHz) on a thinner pulse, its wavetable's position following the key the "
    "other way: a chord low down reads the table far in (a thin pulse, bright and buzzy), the same chord three "
    "octaves up reads it near the square, so the top of the keyboard stays hollow and warm instead of turning "
    "shrill. Each bar a chord low and then high. A is Pulse pad as it is, the same frame wherever it is played, "
    "under its own lower filter.",
    ["pad", "wavetable", "key tracking"],
    "keys",
    sound(
        "Pad that darkens up the keys", "Pulse pad", wave_position=0.55, wave_key=-0.6, cutoff=3200, level=0.423
    ),
    CLIMBING, {"duck": 0.3},
    UNDER_KEYS,
    now_patch=game("synth", "Pulse pad"), now_mix={"duck": 0.3}, tail=3.5,
)

# --- a lead of fifths ---------------------------------------------------------------------------

propose(
    "fifths-lead", LEADS, "Lead of fifths",
    "Two saws a fifth apart on one key, the first oscillator up seven semitones and six cents sharp of its own, the "
    "second on the note: an old polysynth's brass lead, every note a power chord that beats a little. The first "
    "oscillator had no pitch of its own before, so a fifth took the second's and left nothing on the note. A is "
    "Soft lead.",
    ["lead", "osc 1 pitch"],
    "lead",
    sound(
        "Lead of fifths", "Soft lead", osc1_shape="saw", osc1_semi=7, osc1_detune=6, osc1_level=0.6,
        osc2_shape="saw", osc2_level=0.6, osc2_semi=0, osc2_detune=0, cutoff=2600, level=0.201,
    ),
    octave(SINGING, -1), {"duck": 0.3, "pan": 0.1},
    UNDER_LEAD,
    now_patch=game("synth", "Soft lead"), now_mix={"duck": 0.3, "pan": 0.1},
)

# --- a hoover from stacks of saws -------------------------------------------------------------------

HOOVER_LINE = [
    *bar(0, note(0, "A3", 110, 6), note(6, "A3", 100, 2), note(8, "C4", 110, 8)),
    *bar(1, note(0, "F3", 110, 6), note(6, "F3", 100, 2), note(8, "A3", 110, 8)),
    *bar(2, note(0, "D3", 110, 6), note(6, "D3", 100, 2), note(8, "F3", 110, 8)),
    *bar(3, note(0, "G3", 110, 6), note(6, "G3", 100, 2), note(8, "B3", 110, 8)),
]

propose(
    "stacked-hoover", LEADS, "Hoover from stacks",
    "Hoover with both oscillators stacked, the first five saws wide apart, the second (an octave down) three, and "
    "each note's pitch dipping in from a little under it on the second envelope: the rave hoover's swarm. A is the "
    "game's Hoover, two single saws.",
    ["lead", "unison", "hoover"],
    "lead",
    sound(
        "Hoover from stacks", "Hoover", wave_unison=5, wave_detune=45, wave_width=0.9, osc2_unison=3,
        osc2_unison_detune=30, osc2_unison_width=0.8, env2_attack=0.001, env2_decay=0.25, env2_sustain=0,
        **route(1, "env 2", "pitch", -1.0 / 24.0), level=0.209,
    ),
    HOOVER_LINE, {"duck": 0.3},
    UNDER_LEAD,
    now_patch=game("synth", "Hoover"), now_mix={"duck": 0.3},
)


# --- writing it all --------------------------------------------------------------------------------


def patch_text(patch: dict) -> str:
    lines = ",\n".join(f"    {json.dumps(name)}: {json.dumps(value)}" for name, value in patch["params"].items())
    return f'{{\n  "name": {json.dumps(patch["name"])},\n  "for": {json.dumps(patch["for"])},\n  "params": {{\n{lines}\n  }}\n}}\n'


def write() -> None:
    for folder in ("patches", "songs"):
        for old in (HERE / folder).rglob("*.json") if (HERE / folder).exists() else []:
            old.unlink()
    for patch in NEW_PATCHES.values():
        path = HERE / patch["file"]
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(patch_text(patch))
    songs = HERE / "songs"
    songs.mkdir(exist_ok=True)
    for name, song in SONGS.items():
        # A note to a line, as the game writes songs.
        text = re.sub(r"\[[-\d.,\s]+\]", lambda match: json.dumps(json.loads(match[0])), json.dumps(song, indent=1))
        (songs / f"{name}.json").write_text(text + "\n")
    batch = {
        "title": "Oscillators",
        "made_by": "iteration 16, package C",
        "date": "2026-11-30",
        "about": (
            "Sounds made with the synth's new oscillators: unison on any wave of either oscillator (two stacks of "
            "saws, wide squares, a stacked hoover), a sub oscillator of its own (a growl over a clean sub), the "
            "wavetable's position snapped to its frames (a chip lead whose duty truly flips) and following the key "
            "(a pad that darkens up the keyboard), and the first oscillator's own pitch (a lead of fifths). Each "
            "has the nearest sound the game has now as A, on the same phrase, at the same loudness to the ear."
        ),
        "items": ITEMS,
    }
    (HERE / "batch.json").write_text(json.dumps(batch, indent=2, ensure_ascii=False) + "\n")
    print(f"wrote {len(ITEMS)} proposals: {len(NEW_PATCHES)} patches, {len(SONGS)} songs")


if __name__ == "__main__":
    write()
