#!/usr/bin/env python3
"""The Mouth Choir's sounds (iteration 16, package G), for the listening page:
the three choir sounds the machine puts on the synthesizer it is plugged into
(Mouth choir, Ya choir, Giant choir), each singing what the machine writes,
beside Alien choir, the game's choir until now.

The three sounds are the game's own (the Mouth Choir's SOUND buttons take
them), so this script writes them where the game reads them, and the batch
names them as its sources:

    patches/synth/mouth-choir.json   (and ya-choir, giant-choir)
    songs/<id>.json                  the phrase that shows a proposal off
    songs/<id>.now.json              the same phrase on Alien choir
    batch.json                       the batch, for the listening page

and the audio is made from the songs with

    python3 auditions/2026-11-30-mouth-choir/make.py
    tools/audition.sh --render 2026-11-30-mouth-choir

What the machine writes, and so what each phrase plays: a chord a bar of the
song's chords, five voices, one a head: the chord's root low (at the span's
foot less an octave, or the first above), and over it the chord as a seventh
(root, third, fifth, seventh) voiced as a keyboard player leads it from the
chord before, within the span its SIZE gives (`voiced`, the game's
`Chord.voiced` written out again here, every bar led from the one before and
the first from the last). Its rhythms are hits a bar; within a hit the root
is 8 under the hit's velocity, the inner voices 10 and the top voice 2.

Each sound's `level` is for one note, as the game's other pads are (a held
note as loud to the ear as Alien choir's); the choir plays it `CHOIR_DB`
under that, so that its five voices held over four on the floor sit where the
Chord Bar's held chords do, about -35 dBA to the ear (measured by
`.shots/choir/levels.py` in the package's worktree; `MouthChoir.SOUNDS` in the
game has the same numbers). Each phrase plays its sound at the level the
choir plays it, and Alien choir (A on the page) at the level that matches it
to the ear.

House in A minor over Top four (Am7 | Fmaj7 | Dm7 | G7) at 122, the house
master, the Deep kit and a sub bass under it.

The vowel filter's cutoff is the vowel: A at its foot (30 Hz) to U at its top
(18 kHz), evenly along the knob, a vowel every 2.31 octaves (`VOWEL`); its
envelope moves it in octaves.
"""

import itertools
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

LFO_SHAPES = ["sine", "triangle", "saw", "square", "random", "smooth random"]
LFO_SYNCS = [
    "off", "4 bars", "2 bars", "1 bar", "1/2", "1/4", "1/4T", "1/8", "1/8T", "1/16", "1/16T", "1/32",
    "8 bars", "16 bars", "32 bars",
]
WAVES = ["sine", "triangle", "saw", "square", "wavetable"]
CHOICES = {
    "osc1_shape": WAVES,
    "osc2_shape": WAVES,
    "sub_octave": ["1 down", "2 down"],
    "sub_shape": ["sine", "square"],
    "lfo_shape": LFO_SHAPES,
    "lfo_sync": LFO_SYNCS,
    "lfo_trigger": ["free", "each note"],
    "filter_type": ["low pass", "high pass", "band pass", "notch", "vowel"],
    "filter_slope": ["12 dB", "24 dB"],
    "drive_shape": ["soft", "hard", "fold"],
    "drive_place": ["before filter", "after filter"],
}

# The vowel filter's cutoff for each vowel, and the octaves between two.
VOWEL = {"A": 30.0, "E": 148.0, "I": 735.0, "O": 3640.0, "U": 18000.0}
VOWEL_STEP = 2.31

HOUSE_MASTER = {
    "volume": 0.8, "reverb_time": 1.4, "reverb_damp": 0.5, "reverb_level": 0.6, "echo_time": 3,
    "echo_feedback": 0.4,
}
HOUSE_TEMPO = 122
HOUSE_KEY = {"root": 9, "scale": "minor"}
SCALES = {"minor": [0, 2, 3, 5, 7, 8, 10], "major": [0, 2, 4, 5, 7, 9, 11]}
TOP_FOUR = [0, 5, 3, 6]

# --- the machine's ways (as `ChoirStyle` writes them) ------------------------------------

# Where the voices go for each SIZE: their lowest and highest pitch.
SIZES = {"TINY": (64, 84), "SMALL": (60, 79), "MIDDLE": (55, 74), "BIG": (50, 69), "GIANT": (45, 64)}
# The hits of a bar of each rhythm: step, steps held, velocity.
RHYTHMS = {
    "HOLD": [(0, 16, 84)],
    "PULSE": [(0, 3, 92), (4, 3, 74), (8, 3, 86), (12, 3, 74)],
    "STABS": [(2, 1, 100), (6, 1, 86), (10, 1, 96), (14, 1, 86)],
    "CHOP": [(0, 2, 100), (3, 2, 84), (6, 2, 94), (10, 1, 86), (12, 2, 96)],
}
ROOT_SOFTER = 8
INNER_SOFTER = 10
TOP_SOFTER = 2

# How many dB under each sound's own level the choir plays it (its five voices):
# measured by `.shots/choir/levels.py` (`MouthChoir.SOUNDS`). Five voices held
# (HOLD, MIDDLE) over Top four come to -35 dBA to the ear there, as the Chord
# Bar's held chords do (Warm pad at its -8 dB measures -35.0 the same way);
# Giant choir's for GIANT size, its own, where the low voices lose more to the
# formants (at MIDDLE it is 1.5 dB over).
CHOIR_DB = {"Mouth choir": -8.5, "Ya choir": -8.0, "Giant choir": -7.0}


def chord_step(intervals: list[int], degree: int, steps: int) -> int:
    target = degree + steps
    octaves = target // len(intervals)
    within = target - octaves * len(intervals)
    return intervals[within] + 12 * octaves - intervals[degree]


def seventh(degree: int) -> tuple[int, list[int]]:
    """A chord of the key as a seventh: its root's pitch class, and its notes'
    pitch classes, root first."""
    intervals = SCALES[HOUSE_KEY["scale"]]
    root = (HOUSE_KEY["root"] + intervals[degree]) % 12
    return root, [(root + chord_step(intervals, degree, steps)) % 12 for steps in (0, 2, 4, 6)]


def candidates(classes: list[int], low: int, high: int) -> list[list[int]]:
    found = []
    count = len(classes)
    for inversion in range(count):
        for bottom in range(low, high + 1):
            if bottom % 12 != classes[inversion]:
                continue
            stack = [bottom]
            for following in range(1, count):
                at = stack[-1] + 1
                while at % 12 != classes[(inversion + following) % count]:
                    at += 1
                stack.append(at)
            if stack[-1] <= high:
                found.append(stack)
            if count >= 4:
                dropped = list(stack)
                dropped[count - 2] -= 12
                dropped.sort()
                if dropped[0] >= low and dropped[-1] <= high:
                    found.append(dropped)
    return found


def movement(before: list[int], after: list[int]) -> int:
    if not before or not after:
        return 0
    if len(before) != len(after) or len(before) > 5:
        both = sum(min(abs(p - q) for q in before) for p in after)
        both += sum(min(abs(p - q) for q in after) for p in before)
        return both // 2
    return min(sum(abs(before[i] - after[order[i]]) for i in range(len(before))) for order in itertools.permutations(range(len(before))))


def cost(voicing: list[int], previous: list[int], middle: float) -> float:
    spent = 0.0
    mean = sum(voicing) / len(voicing)
    if not previous:
        spent += abs(mean - middle) * 2.0
    else:
        spent += movement(previous, voicing)
        spent += abs(voicing[-1] - previous[-1])
        spent += abs(mean - middle) * 0.35
    for index in range(1, len(voicing)):
        gap = voicing[index] - voicing[index - 1]
        under = voicing[index - 1]
        if (gap == 1 and under < 55) or (gap == 2 and under < 52):
            spent += 6.0
        elif gap == 1:
            spent += 1.0
    return spent + voicing[-1] * 0.001


def voiced(classes: list[int], previous: list[int], low: int, high: int) -> list[int]:
    best, best_cost = [], float("inf")
    for candidate in candidates(classes, low, high):
        spent = cost(candidate, previous, (low + high) / 2.0)
        if spent < best_cost - 0.0001:
            best, best_cost = candidate, spent
    return best


def choir_notes(degrees: list[int], rhythm: str, size: str = "MIDDLE", mouths: int = 5) -> list[list[int]]:
    """What the Mouth Choir writes over these chords: a bar each."""
    low, high = SIZES[size]
    root_low = low - 12
    chords = [seventh(degree) for degree in degrees]
    voicings: list[list[int]] = [[] for _ in chords]
    previous: list[int] = []
    for _lap in range(2):
        for index, (_root, classes) in enumerate(chords):
            voicings[index] = voiced(classes, previous, low, high)
            previous = voicings[index]
    found = []
    for bar_number, (root, _classes) in enumerate(chords):
        root_pitch = root_low + (root - root_low) % 12
        voices = [root_pitch, *voicings[bar_number]]
        kept = voices[len(voices) - mouths :]
        for step, held, hard in RHYTHMS[rhythm]:
            for index, at in enumerate(voices):
                if at not in kept:
                    continue
                if index == 0:
                    velocity = hard - ROOT_SOFTER
                elif index == len(voices) - 1:
                    velocity = hard - TOP_SOFTER
                else:
                    velocity = hard - INNER_SOFTER
                found.append([bar_number * STEPS + step, at, velocity, held])
    return sorted(found)


# --- sounds ------------------------------------------------------------------------

OURS = ("Mouth choir", "Ya choir", "Giant choir")
GAME_PATCHES: dict[str, dict] = {}


def slug(name: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-")


def sound(name: str, base: str, rarity: str, **changes) -> dict:
    """One of the game's new synth patches: the game's patch `base`, with
    changes. A choice may be given by its name."""
    assert base not in OURS, f"{name}: built on another of these"
    params = dict(LIBRARY[("synth", base)]["params"])
    for param, value in changes.items():
        assert param in params, f"{name}: a synth has no parameter {param}"
        if isinstance(value, str):
            value = CHOICES[param].index(value)
        params[param] = round(value, 4) if isinstance(value, float) else value
    patch = {
        "name": name, "for": "synth", "group": "choir", "rarity": rarity, "params": params,
        "file": f"patches/synth/{slug(name)}.json",
    }
    GAME_PATCHES[name] = patch
    return patch


def game(kind: str, name: str) -> dict:
    found = LIBRARY[(kind, name)]
    return {"name": found["name"], "for": kind, "params": dict(found["params"]), "file": None}


def game_kit(name: str) -> dict:
    return {"name": name, "patches": {drum: game(drum, KITS[name][drum]) for drum in DRUMS}, "file": None}


def db(value: float) -> float:
    return 10.0 ** (value / 20.0)


# A warm choir singing ah: two saws, the first stacked three times, through
# the vowel filter on A with its formants a little narrower than the
# filter's default; a vibrato that comes in on each note after a moment (LFO
# 1 started with each note, a delay and a fade); a breath of noise through
# the same formants; wide.
MOUTH_CHOIR = sound(
    "Mouth choir", "Warm pad", "uncommon",
    osc1_shape="saw", osc1_level=0.75, wave_unison=3, wave_detune=14, wave_width=0.8,
    osc2_shape="saw", osc2_level=0.55, osc2_detune=7, noise=0.05,
    filter_type="vowel", cutoff=VOWEL["A"], resonance=0.3, filter_env=0.0, filter_key=0.0, vel_tone=0.0,
    attack=0.22, decay=1.5, sustain=0.9, release=0.9,
    lfo_shape="sine", lfo_rate=5.3, lfo_sync="off", lfo_pitch=0.22, lfo_filter=0.0, lfo_trigger="each note",
    lfo_delay=0.3, lfo_fade=0.7,
    chorus=0.35, spread=0.9, reverb=0.45, level=0.22,
)

# Short, for stabs and chops: each note starts on I and falls back to the
# vowel the slider is on, a "ya" (the filter's envelope throwing it two
# vowels up and letting it fall in a fifth of a second), a little soft drive
# after the filter for punch.
YA_CHOIR = sound(
    "Ya choir", "Warm pad", "uncommon",
    osc1_shape="saw", osc1_level=0.8, wave_unison=2, wave_detune=10, wave_width=0.7,
    osc2_shape="square", osc2_level=0.35, osc2_detune=6, noise=0.03,
    filter_type="vowel", cutoff=VOWEL["A"], resonance=0.3, filter_env=2 * VOWEL_STEP, filter_attack=0.001,
    filter_decay=0.18, filter_sustain=0.0, filter_release=0.2, filter_key=0.0, vel_tone=0.0,
    drive=0.25, drive_shape="soft", drive_place="after filter",
    attack=0.004, decay=0.35, sustain=0.45, release=0.2,
    lfo_shape="sine", lfo_rate=5.5, lfo_sync="off", lfo_pitch=0.0, lfo_filter=0.0,
    chorus=0.3, spread=0.7, reverb=0.35, echo=0.12, level=0.378,
)

# A cathedral: both saws stacked wide (seven and three), the second an octave
# under the note, which fills the formants with twice as many harmonics (a
# sub under it would not help: the vowel filter takes everything under its
# first formant away, a sine an octave down with it); narrower formants on
# O; a slow attack and a long release, a slower vibrato that comes in later,
# and a lot of reverb.
GIANT_CHOIR = sound(
    "Giant choir", "Warm pad", "rare",
    osc1_shape="saw", osc1_level=0.7, wave_unison=7, wave_detune=22, wave_width=1.0,
    osc2_shape="saw", osc2_level=0.45, osc2_semi=-12, osc2_detune=0, osc2_unison=3, osc2_unison_detune=18,
    osc2_unison_width=1.0, sub_level=0.0, noise=0.04,
    filter_type="vowel", cutoff=VOWEL["O"], resonance=0.55, filter_env=0.0, filter_key=0.0, vel_tone=0.0,
    attack=0.6, decay=2.0, sustain=0.95, release=2.4,
    lfo_shape="sine", lfo_rate=4.6, lfo_sync="off", lfo_pitch=0.15, lfo_filter=0.0, lfo_trigger="each note",
    lfo_delay=0.5, lfo_fade=1.2,
    chorus=0.45, spread=1.0, reverb=0.85, level=0.318,
)

# The levels each sound is played at here are the choir's (its own times
# `CHOIR_DB`), and Alien choir's (A) the one that matches it to the ear, by
# `.shots/choir/levels.py`.
NOW_LEVEL = {"mouth-choir": 0.0983, "vowel-sweep": 0.0896, "ya-chop": 0.1115, "giant": 0.1168}


def choir_level(patch: dict) -> float:
    return round(patch["params"]["level"] * db(CHOIR_DB[patch["name"]]), 4)


# --- songs ------------------------------------------------------------------------


def grid(*bars: str) -> dict[int, int]:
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


def each_bar(per_bar: list, make) -> list[list[int]]:
    return [[item[0] + number * STEPS, *item[1:]] for number, thing in enumerate(per_bar) for item in make(thing)]


def part(patch: dict, notes: list, **mix) -> dict:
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


def phrase(name: str, lead: dict[str, dict], band: dict[str, dict], alone: int = 2, bars: int = 4, tail: float = 3.0) -> dict:
    """A song that shows `lead` off: alone for `alone` bars, then from the
    top again for `bars` with `band` joining in."""
    song = {
        "format": 1, "name": name, "tempo": HOUSE_TEMPO, "swing": 0.0, "length": 4 * STEPS, "key": HOUSE_KEY,
        "params": dict(HOUSE_MASTER), "audition": {"tail": tail, "seed": 7},
    }
    tracks = [track_entry(track, entry) for track, entry in lead.items()]
    tracks += [track_entry(track, entry, muted=True) for track, entry in band.items()]
    song["sections"] = [{"bars": alone}, {"bars": bars, "tracks": [track_entry(track, entry) for track, entry in band.items()]}]
    song["tracks"] = tracks
    return song


def swept(name: str, lead_track: str, lead: dict, band: dict[str, dict], param: str, low: float, high: float, tail: float = 3.0) -> dict:
    """A song of sections (the game's format 2): the lead alone for two bars,
    then eight bars with the band, `param` of the lead's track swept from
    `low` to `high` over four bars and back over four."""
    tracks = [{"id": lead_track, "patch": lead["patch"], "params": dict(lead["params"])}]
    tracks += [{"id": track, "patch": entry["patch"], "params": dict(entry["params"])} for track, entry in band.items()]
    alone = {"name": "ALONE", "bars": 2, "length": 4 * STEPS, "tracks": [{"id": lead_track, "notes": lead["notes"]}]}
    together = {
        "name": "SWEPT", "bars": 8, "length": 4 * STEPS,
        "tracks": [{"id": lead_track, "notes": lead["notes"]}] + [{"id": track, "notes": entry["notes"]} for track, entry in band.items()],
        "changes": [
            {"track": lead_track, "param": param, "from": low, "to": high, "bar": 0, "bars": 4},
            {"track": lead_track, "param": param, "from": high, "to": low, "bar": 4, "bars": 4},
        ],
    }
    return {
        "format": 2, "name": name, "tempo": HOUSE_TEMPO, "swing": 0.0, "key": HOUSE_KEY, "params": dict(HOUSE_MASTER),
        "audition": {"tail": tail, "seed": 7}, "sections": [alone, together], "arrangement": ["ALONE", "SWEPT"],
        "tracks": tracks,
    }


# --- the band: four on the floor and a sub bass ------------------------------------------------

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


def house_bass(velocity: int = 100) -> list[list[int]]:
    steps = [("A1", "E1"), ("F1", "C2"), ("D2", "A1"), ("G1", "G#1")]
    return each_bar(steps, lambda names: note(0, names[0], velocity, 6) + note(8, names[0], velocity - 8, 5) + note(14, names[1], velocity - 16, 2))


BAND = {**house_drums(0.85), "bass": part(game("synth", "Sub bass"), house_bass(), level=0.3, duck=0.6)}

# --- the batch ----------------------------------------------------------------------

ITEMS: list[dict] = []
SONGS: dict[str, dict] = {}
ALIEN_CHOIR = game("synth", "Alien choir")
CHOIRS = "The Mouth Choir"


def item(item_id: str, title: str, about: str, tags: list[str], source: str) -> None:
    ITEMS.append(
        {
            "id": item_id, "kind": "sound", "title": title, "about": about,
            "audio": [f"{item_id}.mp3", f"{item_id}.now.mp3"], "pictures": [], "source": source, "replaces": None,
            "tags": ["mouth choir", *tags], "group": CHOIRS,
        }
    )


def propose(item_id: str, title: str, about: str, tags: list[str], patch: dict, notes: list, tail: float = 3.0) -> None:
    SONGS[item_id] = phrase(title, {"keys": part(patch, notes, level=choir_level(patch), duck=0.3)}, BAND, tail=tail)
    SONGS[f"{item_id}.now"] = phrase(title, {"keys": part(ALIEN_CHOIR, notes, level=NOW_LEVEL[item_id], duck=0.3)}, BAND, tail=tail)
    item(item_id, title, about, tags, patch["file"])


propose(
    "mouth-choir", "Mouth choir, held",
    "The Mouth Choir's own sound, as it sings when you press HOLD: five heads, five voices, a chord a bar of Top "
    "four in A minor (the root low under a seventh voiced from the chord before), every voice through the vowel "
    "filter on A, so the chord says ah whatever notes it has; a vibrato that comes into each voice after a moment, "
    "a breath of air. A is Alien choir, the game's choir until now, on the same notes.",
    ["choir", "vowel", "hold"],
    MOUTH_CHOIR, choir_notes(TOP_FOUR, "HOLD"),
)

SWEPT_NOTES = choir_notes(TOP_FOUR, "HOLD")
SONGS["vowel-sweep"] = swept(
    "Mouth choir, the vowel swept", "keys", part(MOUTH_CHOIR, SWEPT_NOTES, level=choir_level(MOUTH_CHOIR), duck=0.3),
    BAND, "cutoff", VOWEL["A"], VOWEL["U"],
)
SONGS["vowel-sweep.now"] = swept(
    "Mouth choir, the vowel swept", "keys", part(ALIEN_CHOIR, SWEPT_NOTES, level=NOW_LEVEL["vowel-sweep"], duck=0.3),
    BAND, "wave_position", 0.0, 1.0,
)
item(
    "vowel-sweep", "Mouth choir, the VOWEL slider swept",
    "The same choir held, and the VOWEL slider pushed slowly from one end to the other and back over eight bars: "
    "ah, eh, ee, oh, oo, and back down. Two bars alone first. Listen for each vowel as it passes. A is Alien choir "
    "with its vowel table swept the same way, the nearest the game could do.",
    ["choir", "vowel", "sweep"], MOUTH_CHOIR["file"],
)

propose(
    "ya-chop", "Ya choir, chopped",
    "The choir's short sound on CHOP, the house vocal chop: every hit says \"ya\" (its vowel thrown up to ee and "
    "falling back to ah in a fifth of a second), roughed up a little after the filter so the chops punch through "
    "the kick. A is Alien choir on the same chops.",
    ["choir", "vowel", "chop", "stab"],
    YA_CHOIR, choir_notes(TOP_FOUR, "CHOP"), tail=2.0,
)

propose(
    "giant", "Giant choir, GIANT size",
    "The cathedral: the choir with SIZE turned to GIANT (the five voices an octave and a half down, the root deep "
    "under them), every voice seven saws wide over three an octave down and a sine under that, narrow formants on "
    "oh, a slow swell, a long release into a lot of reverb. A is Alien choir on the same low notes.",
    ["choir", "vowel", "giant", "sub"],
    GIANT_CHOIR, choir_notes(TOP_FOUR, "HOLD", "GIANT"), tail=4.0,
)


# --- writing it all --------------------------------------------------------------------------------


def patch_text(patch: dict) -> str:
    lines = ",\n".join(f"    {json.dumps(name)}: {json.dumps(value)}" for name, value in patch["params"].items())
    head = f'  "name": {json.dumps(patch["name"])},\n  "for": "synth",\n'
    head += f'  "group": {json.dumps(patch["group"])},\n  "rarity": {json.dumps(patch["rarity"])},\n'
    # New in iteration 16 (package F): the SOUNDS page marks them NEW until
    # the user's verdict on the listening page.
    head += '  "tags": ["new"],\n'
    return f'{{\n{head}  "params": {{\n{lines}\n  }}\n}}\n'


def write() -> None:
    for patch in GAME_PATCHES.values():
        (ROOT / patch["file"]).write_text(patch_text(patch))
    songs = HERE / "songs"
    songs.mkdir(exist_ok=True)
    for old in songs.glob("*.json"):
        old.unlink()
    for name, song in SONGS.items():
        text = re.sub(r"\[[-\d.,\s]+\]", lambda match: json.dumps(json.loads(match[0])), json.dumps(song, indent=1))
        (songs / f"{name}.json").write_text(text + "\n")
    batch = {
        "title": "The Mouth Choir",
        "made_by": "iteration 16, package G",
        "date": "2026-11-30",
        "about": (
            "The Mouth Choir's three sounds, which it puts on the synthesizer it is plugged into: Mouth choir (a "
            "choir singing ah, its vowel the machine's VOWEL slider), Ya choir (short, every hit a \"ya\", for STABS "
            "and CHOP) and Giant choir (a cathedral, for GIANT size), each singing what the machine writes over Top "
            "four, five voices a chord. Each has Alien choir, the game's choir until now, as A, on the same notes, at "
            "the same loudness to the ear."
        ),
        "items": ITEMS,
    }
    (HERE / "batch.json").write_text(json.dumps(batch, indent=2, ensure_ascii=False) + "\n")
    print(f"wrote {len(ITEMS)} proposals: {len(GAME_PATCHES)} game patches, {len(SONGS)} songs")


if __name__ == "__main__":
    write()
