#!/usr/bin/env python3
"""Sounds made with the synth's new filters and drive (iteration 16, package
A), for the listening page: a pad thinned by a high pass, a lead band-passed
like a telephone, a choir and a lead on the vowel filter, a bass that talks,
a vowel arpeggio, and drive on a reese, an acid line, a growl and a sub.

It keeps to the first batches' ways (auditions/2026-11-27-wavetables/make.py,
which this borrows its helpers from, written out again here): each sound is a
game patch with changes, played in a phrase alone for two bars and then from
the top with a quiet band of the game's own sounds; and beside each, as the
"now" side (A on the page), the nearest sound the game has, on the same
phrase, at the same loudness to the ear. This script writes, next to it:

    patches/synth/<name>.json    each new sound, in the game's patch format
    songs/<id>.json              the phrase that shows a proposal off
    songs/<id>.now.json          the same phrase on the game's sound
    batch.json                   the batch, for the listening page

and the audio is made from the songs with

    auditions/2026-11-29-filters/make.py
    tools/audition.sh --render 2026-11-29-filters

House and its kin, in A minor over Top four (Am9 | Fmaj9 | Dm9 | G6/9) at
122, the house master, the Deep kit. Nothing here touches the game: a kept
proposal is copied into patches/ by whoever picks it up.

Where the vowel filter's cutoff is: the knob goes A E I O U evenly along its
travel, 30 Hz to 18 kHz, a vowel every 2.3 octaves: A 30 Hz, E 148, I 735,
O 3640, U 18000 (`VOWEL` below); its envelope and LFO move it in octaves.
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
CHOICES = {
    "osc1_shape": ["sine", "triangle", "saw", "square", "wavetable"],
    "osc2_shape": ["sine", "triangle", "saw", "square", "wavetable"],
    "lfo_shape": ["sine", "triangle", "saw", "square", "random"],
    "lfo_sync": ["off", "4 bars", "2 bars", "1 bar", "1/2", "1/4", "1/4T", "1/8", "1/8T", "1/16", "1/16T", "1/32"],
    "filter_type": ["low pass", "high pass", "band pass", "notch", "vowel"],
    "filter_slope": ["12 dB", "24 dB"],
    "drive_shape": ["soft", "hard", "fold"],
    "drive_place": ["before filter", "after filter"],
}
# The vowel filter's cutoff for each vowel, and how far apart two are.
VOWEL = {"A": 30.0, "E": 148.0, "I": 735.0, "O": 3640.0, "U": 18000.0}
VOWEL_STEP = 2.31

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


def note(step: int, name: str, velocity: int, length: int, chance: int = 100) -> list[list[int]]:
    return [[step, pitch(name), velocity, length] + ([chance] if chance != 100 else [])]


def chord(step: int, names: str, velocity: int, length: int, top: int = 0, chance: int = 100) -> list[list[int]]:
    named = names.split()
    found = []
    for index, name in enumerate(named):
        loud = velocity + (top if index == len(named) - 1 else 0)
        found += note(step, name, max(1, min(127, loud)), length, chance)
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


def phrase(name: str, lead: dict[str, dict], band: dict[str, dict], tempo: float = HOUSE_TEMPO, alone: int = 2, tail: float = 2.5) -> dict:
    """A song that shows `lead` off: alone for `alone` bars, then from the
    top again for four with `band` joining in."""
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
    song["sections"] = [{"bars": alone}, {"bars": 4, "tracks": [track_entry(track, entry) for track, entry in band.items()]}]
    song["tracks"] = tracks
    return song


# --- the batch ----------------------------------------------------------------------

ITEMS: list[dict] = []
SONGS: dict[str, dict] = {}


def propose(item_id: str, group: str, title: str, about: str, tags: list[str], track: str, patch: dict, notes: list, mix: dict, band: dict, now_patch: dict, now_mix: dict | None = None, tempo: float = HOUSE_TEMPO, alone: int = 2, tail: float = 2.5, layer: dict | None = None) -> None:
    """A proposal and its "now" side: the same phrase on the game's nearest
    sound (A on the page). `layer` is tracks that play with the proposal
    from its first bar (a clean sub under a vowel bass), not with the "now"
    side, which has its own."""
    assert item_id not in SONGS, f"two proposals are called {item_id}"
    SONGS[item_id] = phrase(title, {track: part(patch, notes, **mix), **(layer or {})}, band, tempo, alone, tail)
    SONGS[f"{item_id}.now"] = phrase(title, {track: part(now_patch, notes, **(now_mix if now_mix is not None else mix))}, band, tempo, alone, tail)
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
            "tags": ["filters", *tags],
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
TOP_FOUR_ROOTS = ["A1", "F1", "D2", "G1"]
TOP_FOUR_TONES = [["A4", "C5", "E5", "G5"], ["A4", "C5", "E5", "F5"], ["A4", "C5", "D5", "F5"], ["B4", "D5", "E5", "G5"]]
TOP_FOUR_HOOK = [
    *bar(0, note(0, "E5", 96, 2), note(3, "G5", 86, 2), note(6, "A5", 92, 3), note(10, "G5", 80, 2), note(12, "E5", 88, 3)),
    *bar(1, note(0, "C5", 92, 2), note(3, "E5", 84, 2), note(6, "G5", 90, 3), note(10, "E5", 78, 2), note(14, "D5", 80, 2)),
    *bar(2, note(0, "D5", 96, 2), note(3, "F5", 86, 2), note(6, "A5", 92, 3), note(10, "F5", 80, 2), note(12, "E5", 88, 3)),
    *bar(3, note(0, "D5", 92, 2), note(3, "E5", 84, 2), note(6, "B4", 90, 3), note(10, "D5", 78, 2), note(14, "B4", 80, 2)),
]


def house_rhodes(voicings=TOP_FOUR) -> list[list[int]]:
    hits_ = [(0, 86, 3, 100), (3, 64, 2, 70), (6, 80, 3, 100), (10, 84, 2, 100), (13, 66, 2, 80)]
    return each_bar(voicings, lambda names: [i for step, v, length, chance in hits_ for i in chord(step, names, v, length, top=4, chance=chance)])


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

PADS = "Pads and choirs"
LEADS = "Leads"
BASSES = "Basses"

# --- a pad thinned -----------------------------------------------------------------------

propose(
    "thin-pad", PADS, "Thin pad",
    "Warm pad with its low end taken away by a high pass of 24 dB at 420 Hz, a little resonance on the edge: the "
    "chords float over the bass instead of sitting on it, the way a producer thins a pad in a busy mix. Listen to "
    "the bass coming through clearer under it when the band comes in. A is Warm pad as the game has it.",
    ["pad", "high pass"],
    "keys",
    sound("Thin pad", "Warm pad", filter_type="high pass", filter_slope="24 dB", cutoff=420, resonance=0.25, filter_env=0, filter_key=0, lfo_filter=0, level=0.27),
    held(TOP_FOUR_WIDE), {"duck": 0.3},
    UNDER_KEYS,
    now_patch=game("synth", "Warm pad"), now_mix={"duck": 0.3}, tail=3.5,
)

# --- a choir on the vowel filter ------------------------------------------------------------

propose(
    "vowel-choir", PADS, "Choir on A",
    "A choir singing ah: two saws a few cents apart through the vowel filter on A, its formants where a man's voice "
    "has them whatever chord is sung, a slow vibrato, wide. Every two bars the vowel leans towards eh and back. "
    "Listen for whether it is a choir of people now, against Alien choir (A), the game's choir, whose vowels move "
    "with the notes and sound small.",
    ["pad", "choir", "vowel"],
    "keys",
    sound(
        "Choir on A", "Warm pad",
        osc1_shape="saw", osc1_level=0.8, osc2_shape="saw", osc2_level=0.8, osc2_detune=11, filter_type="vowel",
        cutoff=VOWEL["A"] * 2 ** 0.3, resonance=0.15, filter_env=0, filter_key=0, attack=0.45, decay=2.0, sustain=0.9,
        release=1.6, lfo_shape="triangle", lfo_sync="2 bars", lfo_filter=0.9, lfo_pitch=0, chorus=0.5, spread=0.9,
        reverb=0.6, level=0.17,
    ),
    held(TOP_FOUR, velocity=80), {"duck": 0.3},
    UNDER_KEYS,
    now_patch=game("synth", "Alien choir"), now_mix={"duck": 0.3}, tail=4.0,
)

# --- leads ---------------------------------------------------------------------------------

propose(
    "phone-lead", LEADS, "Telephone lead",
    "A saw lead through a narrow band pass of 24 dB round 1.4 kHz, roughed up after it by a little hard drive: the "
    "hook as if played down a telephone line, or out of a cheap radio in the next room. Against Soft lead (A).",
    ["lead", "band pass", "drive"],
    "lead",
    sound(
        "Telephone lead", "Soft lead",
        osc1_shape="saw", osc2_shape="square", osc2_level=0.3, osc2_detune=6, filter_type="band pass",
        filter_slope="24 dB", cutoff=1400, resonance=0.45, filter_env=0, filter_key=0.3, drive=0.35,
        drive_shape="hard", drive_place="after filter", level=0.28,
    ),
    TOP_FOUR_HOOK, {"duck": 0.3, "pan": 0.1},
    UNDER_LEAD,
    now_patch=game("synth", "Soft lead"), now_mix={"duck": 0.3, "pan": 0.1},
)

propose(
    "ya-lead", LEADS, "Ya lead",
    "A lead that sings: each note starts on ee and opens to ah, a little \"ya\", because the vowel filter's envelope "
    "throws it two vowels up at the start of each note and lets it fall back; a vibrato on the held ones. The "
    "formants stay put as the tune goes up and down, so it stays a voice. Against Vowel lead (A), the game's, "
    "whose vowel moves with the note.",
    ["lead", "vowel", "voice"],
    "lead",
    sound(
        "Ya lead", "Vowel lead",
        osc1_shape="saw", osc1_level=0.9, osc2_shape="square", osc2_level=0.25, osc2_detune=5, filter_type="vowel",
        cutoff=VOWEL["A"], resonance=0.25, filter_env=2 * VOWEL_STEP, filter_attack=0.001, filter_decay=0.22,
        filter_sustain=0.0, filter_key=0, vel_tone=0, lfo_shape="sine", lfo_rate=5.5, lfo_sync="off", lfo_pitch=0.18,
        level=0.14,
    ),
    octave(TOP_FOUR_HOOK, -1), {"duck": 0.3, "pan": 0.1},
    UNDER_LEAD,
    now_patch=game("synth", "Vowel lead"), now_mix={"duck": 0.3, "pan": 0.1},
)

propose(
    "vowel-arp", LEADS, "Talking arp",
    "Sixteenths up and down each chord, every note on a vowel of its own: the vowel filter's LFO jumps to a new "
    "place at random eight times a second, so the arpeggio chatters ah, ee, oh as it climbs. Against Vowel pluck "
    "(A), the game's plucked vowel.",
    ["pluck", "arp", "vowel"],
    "lead",
    sound(
        "Talking arp", "Vowel pluck",
        osc1_shape="saw", osc2_shape="square", osc2_level=0.4, osc2_semi=12, filter_type="vowel",
        cutoff=VOWEL["I"], resonance=0.3, filter_env=0, filter_key=0, lfo_shape="random", lfo_sync="off",
        lfo_rate=HOUSE_TEMPO / 60 * 4, lfo_filter=1.6 * VOWEL_STEP, attack=0.002, decay=0.25, sustain=0.25,
        release=0.12, level=0.3,
    ),
    each_bar(TOP_FOUR_TONES, lambda t: [i for step in range(16) for i in note(step, t[[0, 1, 2, 3, 2, 1][step % 6]], 96 if step % 4 == 0 else 72, 1)]),
    {"duck": 0.3, "pan": 0.1},
    UNDER_LEAD,
    now_patch=game("synth", "Vowel pluck"), now_mix={"duck": 0.3, "pan": 0.1},
)

# --- basses ----------------------------------------------------------------------------------

propose(
    "wah-bass", BASSES, "Wah bass",
    "A bass that talks: every note says \"wow\", the vowel filter's envelope throwing it from near U up to A and "
    "back as the note dies, the long notes saying it slower. A vowel filter takes the sub away with the rest of "
    "what is under the first formant, so the low end is a clean sine on another track, as producers layer one "
    "(the lead's track here, Sub bass playing the same line). Against Talking bass (A), the game's, whose talk "
    "is a wavetable's and moves with the note, and which has its sine inside it.",
    ["bass", "vowel", "talk"],
    "bass",
    sound(
        "Wah bass", "Talking bass",
        osc1_shape="saw", osc1_level=0.9, osc2_shape="square", osc2_level=0.35, osc2_semi=12, filter_type="vowel",
        cutoff=VOWEL["A"], resonance=0.2, filter_env=3.4 * VOWEL_STEP, filter_attack=0.04, filter_decay=0.35,
        filter_sustain=0.0, filter_key=0, vel_tone=0, glide=0.04, level=0.3,
    ),
    house_bass(), {"duck": 0.5},
    UNDER_BASS,
    now_patch=game("synth", "Talking bass"), now_mix={"duck": 0.5},
    layer={"lead": part(game("synth", "Sub bass"), house_bass(), level=0.3, duck=0.5)},
)

propose(
    "driven-reese", BASSES, "Driven reese",
    "Reese bass, the game's two beating saws, with the filter opened a little and the voice driven hard after it: "
    "the beating gets teeth, and a grind on top that a phone's speaker will carry. Its level brought back to the "
    "reese's. Against Reese bass (A).",
    ["bass", "reese", "drive"],
    "bass",
    sound("Driven reese", "Reese bass", cutoff=700, resonance=0.2, drive=0.55, drive_shape="hard", drive_place="after filter", level=0.33),
    house_bass(), {"duck": 0.5},
    UNDER_BASS,
    now_patch=game("synth", "Reese bass"), now_mix={"duck": 0.5},
)


def acid_bar(last: str) -> list[list[int]]:
    return line(
        (0, "A1", 120, 1), (1, "A1", 70, 1), (2, "A2", 96, 1, "slide"), (3, "A1", 70, 1), (4, "C2", 116, 2),
        (6, "A1", 74, 1), (7, "E2", 118, 1, "slide"), (8, "G2", 80, 1), (9, "G2", 104, 2), (11, "A1", 70, 1),
        (12, "C3", 122, 1, "slide"), (13, "A2", 80, 1), (14, last, 112, 2),
    )


propose(
    "dirty-acid", BASSES, "Dirty acid",
    "The acid line through a 24 dB low pass close to whistling, and the squelch driven into a soft clip after it, "
    "as acid records ran their 303 into a distortion pedal: the resonance screams instead of whistling. Accents "
    "and slides as written. Against Acid line (A), the game's clean one.",
    ["bass", "acid", "drive"],
    "bass",
    sound("Dirty acid", "Acid line", filter_slope="24 dB", resonance=0.9, drive=0.7, drive_shape="soft", drive_place="after filter", level=0.32),
    octave(each_bar(["G2", "B2", "E2", "D2"], acid_bar), 0), {"duck": 0.4},
    house_drums(0.9),
    now_patch=game("synth", "Acid line"), now_mix={"duck": 0.4},
)

propose(
    "fold-growl", BASSES, "Fold growl",
    "A growl for bass music: a saw and a square an octave down through a low pass that wobbles on the eighths, then "
    "folded back on itself after the filter, so each wobble opens into a metallic snarl as it gets louder. Against "
    "Growl wobble (A), the game's wavetable growl.",
    ["bass", "wobble", "fold", "drive"],
    "bass",
    sound(
        "Fold growl", "Wobble bass",
        osc1_shape="saw", osc1_level=0.8, osc2_shape="square", osc2_level=0.6, osc2_semi=-12, filter_type="low pass",
        filter_slope="24 dB", cutoff=420, resonance=0.35, filter_env=0, lfo_shape="sine", lfo_sync="1/8", lfo_filter=2.2,
        drive=0.85, drive_shape="fold", drive_place="after filter", level=0.25,
    ),
    house_bass(), {"duck": 0.4},
    UNDER_BASS,
    now_patch=game("synth", "Growl wobble"), now_mix={"duck": 0.4},
)

propose(
    "sub-drive", BASSES, "Sub you can hear",
    "Sub bass with a soft drive after its filter: the same deep sine, rounded over into odd harmonics, so that the "
    "line is heard on a phone or a laptop's speakers, which cannot play the sub itself, and still sits round on big "
    "ones. Listen to both on the phone's speaker, then on headphones. Against Sub bass (A).",
    ["bass", "sub", "drive"],
    "bass",
    sound("Sub you can hear", "Sub bass", drive=0.5, drive_shape="soft", drive_place="after filter", level=0.44),
    house_bass(), {"duck": 0.6},
    UNDER_BASS,
    now_patch=game("synth", "Sub bass"), now_mix={"duck": 0.6},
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
        "title": "Filters and drive",
        "made_by": "iteration 16, package A",
        "date": "2026-11-29",
        "about": (
            "Sounds made with the synth's new filters and drive: a pad thinned by a high pass, a lead band-passed "
            "like a telephone, a choir, a lead, an arpeggio and a bass on the vowel filter (whose formants stay where "
            "a voice's are, whatever note is played), and drive on a reese, an acid line, a growl and a sub. Each has "
            "the nearest sound the game has now as A, on the same phrase, at the same loudness to the ear."
        ),
        "items": ITEMS,
    }
    (HERE / "batch.json").write_text(json.dumps(batch, indent=2, ensure_ascii=False) + "\n")
    print(f"wrote {len(ITEMS)} proposals: {len(NEW_PATCHES)} patches, {len(SONGS)} songs")


if __name__ == "__main__":
    write()
