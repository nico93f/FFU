#!/usr/bin/env python3
"""Sounds made with the synth's modulation (iteration 16, package B), for the
listening page: a wobble that starts the same on every note, a pad whose
filter breathes over sixteen bars, a lead whose vibrato comes in, an acid line
whose accents talk, a pluck whose brightness follows how hard it is played,
a second LFO on the vowel filter, a texture that drifts at random, and a pad
whose wavetable moves on the second envelope.

It keeps to the batches before it (auditions/2026-11-29-filters/make.py,
whose helpers it writes out again): each sound is a game patch with changes,
played in a phrase alone for two bars and then from the top with a quiet band
of the game's own sounds; and beside each, as the "now" side (A on the page),
the nearest sound the game has, on the same phrase, at the same loudness to
the ear (each proposal's `level` set from `.shots/modulation/levels.py`'s
numbers). This script writes, next to it:

    patches/synth/<name>.json    each new sound, in the game's patch format
    songs/<id>.json              the phrase that shows a proposal off
    songs/<id>.now.json          the same phrase on the game's sound
    batch.json                   the batch, for the listening page

and the audio is made from the songs with

    auditions/2026-11-29-modulation/make.py
    tools/audition.sh --render 2026-11-29-modulation

House and its kin, in A minor over Top four (Am9 | Fmaj9 | Dm9 | G6/9) at
122, the house master, the Deep kit. Nothing here touches the game: a kept
proposal is copied into patches/ by whoever picks it up.

The matrix's amounts are shares of a target's span (`MOD_SPANS` in
audio/core/src/params.rs): the pitch 24 semitones, the cutoff 8 octaves, the
resonance, the level, the pan and the wavetable's position their whole
range. Its sources and targets are named here as the engine names them.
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
CHOICES = {
    "osc1_shape": ["sine", "triangle", "saw", "square", "wavetable"],
    "osc2_shape": ["sine", "triangle", "saw", "square", "wavetable"],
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
        "pitch", "osc 2 pitch", "cutoff", "resonance", "level", "pan", "wave position", "lfo 1 depth"
    ]
# The vowel filter's cutoff for each vowel, and how far apart two are.
VOWEL = {"A": 30.0, "E": 148.0, "I": 735.0, "O": 3640.0, "U": 18000.0}
VOWEL_STEP = 2.31
# The matrix's span of the cutoff, in octaves.
CUTOFF_SPAN = 8.0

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
            "tags": ["modulation", *tags],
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
TOP_FOUR_TONES = [["A4", "C5", "E5", "G5"], ["A4", "C5", "E5", "F5"], ["A4", "C5", "D5", "F5"], ["B4", "D5", "E5", "G5"]]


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

PADS = "Pads and textures"
LEADS = "Leads and plucks"
BASSES = "Basses"

# --- a wobble that starts the same on every note ----------------------------------------------


def wobble_bar(names: tuple[str, str, str]) -> list[list[int]]:
    """Notes off the beat and of every length, so that a wobble locked to the
    bars meets each one at another place in its cycle."""
    root, high, fifth = names
    return line((0, root, 112, 3), (3, root, 100, 2), (6, high, 106, 4), (11, root, 100, 3), (14, fifth, 96, 2))


propose(
    "key-wobble", BASSES, "Wobble on every note",
    "Wobble bass with its LFO started again by each note, at the top of its wave: every note opens with the same "
    "\"wow\" and wobbles on the eighths from there, however far off the beat it starts. A is Wobble bass as the "
    "game has it, its LFO locked to the bars, so a note on the 'e' or the 'a' starts closed, or half way, and no two "
    "notes start alike. Listen to the notes on steps 4 and 12 of each bar.",
    ["bass", "wobble", "key sync"],
    "bass",
    sound("Wobble on every note", "Wobble bass", lfo_trigger="each note", lfo_phase=90, lfo_sync="1/8", level=0.293),
    each_bar([("A1", "A2", "E2"), ("F1", "F2", "C2"), ("D2", "D3", "A1"), ("G1", "G2", "D2")], wobble_bar),
    {"duck": 0.4},
    UNDER_BASS,
    now_patch=game("synth", "Wobble bass"), now_mix={"duck": 0.4},
)

# --- a pad that breathes over 16 bars ---------------------------------------------------------

propose(
    "breathing-pad", PADS, "Pad that breathes over 16 bars",
    "Warm pad with its LFO locked to sixteen bars on the filter, two octaves either way, starting at the bottom of "
    "its wave: the chords open over eight bars and close over the next eight, the slow breath of a techno pad that "
    "a hand on the cutoff would make. Eighteen bars, two alone and sixteen with the band: the filter is shut on the "
    "first bar, wide open on the ninth of the band, shut again at the end. A is Warm pad as it is, its own slow "
    "LFO only stirring it.",
    ["pad", "lfo", "16 bars"],
    "keys",
    sound(
        "Pad that breathes", "Warm pad", cutoff=650, lfo_shape="sine", lfo_sync="16 bars", lfo_phase=270, lfo_filter=2.2,
        level=0.446,
    ),
    held(TOP_FOUR_WIDE), {"duck": 0.3},
    UNDER_KEYS,
    now_patch=game("synth", "Warm pad"), now_mix={"duck": 0.3}, bars=16, tail=3.5,
)

# --- a vibrato that comes in ----------------------------------------------------------------

SINGING = [
    *bar(0, note(0, "E5", 96, 6), note(6, "G5", 90, 2), note(8, "A5", 100, 8)),
    *bar(1, note(0, "G5", 94, 4), note(4, "E5", 88, 4), note(8, "C5", 96, 8)),
    *bar(2, note(0, "D5", 96, 6), note(6, "F5", 90, 2), note(8, "A5", 100, 8)),
    *bar(3, note(0, "G5", 94, 3), note(3, "E5", 88, 3), note(6, "D5", 92, 10)),
]

propose(
    "vibrato-lead", LEADS, "Vibrato that comes in",
    "Soft lead with its vibrato waiting a third of a second after each note and then coming in over half a second, "
    "wider than the game's: a held note starts dead straight and begins to sing, as a singer or a violinist does it; "
    "the short notes stay straight. A is Soft lead, whose small vibrato is there from the first instant of every "
    "note.",
    ["lead", "vibrato", "lfo delay"],
    "lead",
    sound(
        "Vibrato that comes in", "Soft lead", lfo_trigger="each note", lfo_rate=5.6, lfo_pitch=0.45, lfo_delay=0.32,
        lfo_fade=0.55, level=0.223,
    ),
    SINGING, {"duck": 0.3, "pan": 0.1},
    UNDER_LEAD,
    now_patch=game("synth", "Soft lead"), now_mix={"duck": 0.3, "pan": 0.1},
)

# --- an acid line whose accents talk --------------------------------------------------------


def acid_bar(last: str) -> list[list[int]]:
    """A 303 line: accents (velocity 120 and over) on three notes a bar, the
    rest even, two slides."""
    return line(
        (0, "A1", 122, 1), (1, "A1", 84, 1), (2, "A2", 84, 1, "slide"), (3, "A1", 84, 1), (4, "C2", 120, 2),
        (6, "A1", 84, 1), (7, "E2", 84, 1, "slide"), (8, "G2", 84, 1), (9, "G2", 84, 2), (11, "A1", 84, 1),
        (12, "C3", 124, 1), (13, "A2", 84, 1), (14, last, 84, 2),
    )


propose(
    "talking-acid", BASSES, "Acid whose accents talk",
    "The acid line with the 303's accent: a note played at 120 or harder throws the filter's envelope three octaves "
    "further and lets it fall four times as fast, the bark of acid, while the other notes stay level. Three accents "
    "a bar. A is Acid line as the game has it, on the same notes: there an accent is only a louder, brighter note "
    "with the same envelope.",
    ["bass", "acid", "accent"],
    "bass",
    sound("Acid whose accents talk", "Acid line", accent=1.0, accent_from=118, vel_tone=0.25, level=0.243),
    each_bar(["G2", "B2", "E2", "D2"], acid_bar), {"duck": 0.4},
    house_drums(0.9),
    now_patch=game("synth", "Acid line"), now_mix={"duck": 0.4},
)

# --- a pluck whose brightness follows velocity ------------------------------------------------

DYNAMIC = each_bar(
    TOP_FOUR_TONES,
    lambda t: [i for step in range(0, 16, 2) for i in note(step, t[[0, 1, 2, 3, 2, 1, 3, 2][step // 2]], [36, 50, 64, 80, 96, 110, 124, 70][step // 2], 2)],
)

propose(
    "velocity-pluck", LEADS, "Pluck that follows your touch",
    "Bright pluck whose filter envelope reaches as far as the note is hard (VEL TO ENV all the way) and whose "
    "cutoff the velocity moves an octave besides: each bar climbs from a ghost of a note to a hard one, dull and "
    "soft at the bottom, snapping bright at the top, as a real string or a Rhodes does. A is Bright pluck, where "
    "velocity mostly changes the loudness.",
    ["pluck", "velocity"],
    "lead",
    sound(
        "Pluck that follows your touch", "Bright pluck", filter_vel=1.0, filter_env=4.0, vel_tone=0.0,
        **route(1, "velocity", "cutoff", 1.0 / CUTOFF_SPAN), level=0.325,
    ),
    DYNAMIC, {"duck": 0.3, "pan": 0.1},
    UNDER_LEAD,
    now_patch=game("synth", "Bright pluck"), now_mix={"duck": 0.3, "pan": 0.1},
)

# --- the second LFO on the vowel filter -------------------------------------------------------

propose(
    "vowel-lfo2", LEADS, "Lead that says ee-ah",
    "A saw lead through the vowel filter on E, the second LFO started by each note sweeping it a vowel either way "
    "every half note (ee, ah, ee...), while the first LFO keeps a vibrato coming in: two LFOs on one sound, one on "
    "the vowel, one on the pitch. A is Vowel lead, the game's, a wavetable of vowels without the movement.",
    ["lead", "vowel", "lfo 2"],
    "lead",
    sound(
        "Lead that says ee-ah", "Soft lead", osc1_shape="saw", osc2_shape="square", osc2_level=0.3, osc2_detune=6,
        filter_type="vowel", cutoff=VOWEL["E"], resonance=0.25, filter_env=0, filter_key=0, vel_tone=0,
        lfo_trigger="each note", lfo_rate=5.5, lfo_pitch=0.3, lfo_delay=0.25, lfo_fade=0.4,
        lfo2_shape="triangle", lfo2_sync="1/2", lfo2_trigger="each note", lfo2_phase=90,
        **route(1, "lfo 2", "cutoff", VOWEL_STEP / CUTOFF_SPAN), level=0.148,
    ),
    octave(SINGING, -1), {"duck": 0.3, "pan": 0.1},
    UNDER_LEAD,
    now_patch=game("synth", "Vowel lead"), now_mix={"duck": 0.3, "pan": 0.1},
)

# --- a texture that drifts at random ----------------------------------------------------------

propose(
    "drift-texture", PADS, "Texture that drifts",
    "Drift pad with two smooth random LFOs, gliding from one random place to the next instead of stepping: the "
    "second wandering the filter two octaves either way about once a second and a half, the first bending the "
    "pitch by a hair, slower; each note set at a random place left to right. Nothing in it repeats. A is Drift "
    "pad as it is.",
    ["pad", "texture", "random"],
    "keys",
    sound(
        "Texture that drifts", "Drift pad", lfo_shape="smooth random", lfo_rate=0.45, lfo_sync="off", lfo_pitch=0.12,
        lfo_filter=0, lfo2_shape="smooth random", lfo2_rate=0.7, **route(1, "lfo 2", "cutoff", 2.0 / CUTOFF_SPAN),
        **route(2, "random", "pan", 0.7), level=0.352,
    ),
    held(TOP_FOUR_WIDE, velocity=80), {"duck": 0.3},
    UNDER_KEYS,
    now_patch=game("synth", "Drift pad"), now_mix={"duck": 0.3}, tail=3.5,
)

# --- a pad whose wavetable moves on the second envelope ------------------------------------------

propose(
    "wave-env2-pad", PADS, "Pad that opens through its table",
    "Pulse pad whose wavetable the second envelope moves: each chord starts on the narrow pulse, waits, then sweeps "
    "through the table over two seconds, holds there, and settles part of the way back, a pad that opens and turns "
    "as it is held. A is Pulse pad as it is, its table standing still.",
    ["pad", "wavetable", "env 2"],
    "keys",
    sound(
        "Pad that opens through its table", "Pulse pad", wave_position=0.05, env2_delay=0.3, env2_attack=2.0,
        env2_hold=0.6, env2_decay=2.5, env2_sustain=0.35, env2_release=1.5,
        **route(1, "env 2", "wave position", 0.85), level=0.564,
    ),
    held(TOP_FOUR_WIDE), {"duck": 0.3},
    UNDER_KEYS,
    now_patch=game("synth", "Pulse pad"), now_mix={"duck": 0.3}, tail=3.5,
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
        "title": "Sounds that move",
        "made_by": "iteration 16, package B",
        "date": "2026-11-29",
        "about": (
            "Sounds made with the synth's new modulation: an LFO that starts again with every note (a wobble the "
            "same on each), an LFO locked to sixteen bars (a pad that breathes), a vibrato that waits and comes in, "
            "the 303's accent (an acid line that talks), the filter's envelope by velocity (a pluck that follows "
            "your touch), a second LFO on the vowel filter, smooth random LFOs (a texture that drifts), and the "
            "second envelope moving a wavetable. Each has the nearest sound the game has now as A, on the same "
            "phrase, at the same loudness to the ear."
        ),
        "items": ITEMS,
    }
    (HERE / "batch.json").write_text(json.dumps(batch, indent=2, ensure_ascii=False) + "\n")
    print(f"wrote {len(ITEMS)} proposals: {len(NEW_PATCHES)} patches, {len(SONGS)} songs")


if __name__ == "__main__":
    write()
