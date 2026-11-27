#!/usr/bin/env python3
"""Wavetable sounds for the listening page (package N6 of the night's work):
basses, keys, pads, leads and plucks made with the wavetable oscillator that
package N3 put in the synth, mostly for lo-fi and house, with some beyond.

It is the second batch of sounds and keeps to the first one's ways
(auditions/2026-11-27-sounds/make.py): the same changes, tunes, beats and
masters, the same phrase (the sound alone first, then from the top with a
quiet band of the game's own sounds), and a "now" side where a proposal does
the job of a sound the game has. This script writes, next to it:

    patches/synth/<name>.json    each new sound, in the game's patch format
    songs/<id>.json              the phrase that shows a proposal off
    songs/<id>.now.json          the same phrase on the game's sound
    batch.json                   the batch, for the listening page

and the audio is made from the songs with

    auditions/2026-11-27-wavetables/make.py
    tools/audition.sh --render 2026-11-27-wavetables

A wavetable sound moves: its wave changes while it plays. What moves it here
is named in every proposal (the position's envelope, its LFO locked to the
song, the velocity, unison), and what to listen for in each says where to
hear it. Nothing here touches the game: a kept proposal is copied into
patches/ by whoever picks it up.
"""

import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from make_songs import kits, patches, pitch  # noqa: E402

BATCH = HERE.name
LIBRARY = patches()
# This batch's own sounds, by name: whatever it proposed under them.
ADOPTED = {json.loads(path.read_text())["name"] for path in (HERE / "patches").glob("*/*.json")}
KITS = kits()
DRUMS = ["kick", "snare", "clap", "hat", "open_hat", "tom", "perc", "cymbal"]
STEPS = 16
SONG_OWNED = {"pan": 0, "duck": 0, "mute": 0, "swing": 0, "offset": 0}
VELOCITY = {"1": 22, "2": 34, "3": 46, "4": 58, "5": 70, "6": 82, "7": 94, "8": 106, "9": 118, "X": 127}

# The engine's choices, by name (tools/render.sh --describe), so a patch below
# can say wave_table="fold" and wave_lfo_sync="1/8".
CHOICES = {
    "wave_table": ["basic", "pulse", "sync", "bend", "reso", "fold", "fm", "growl", "vowels", "organ", "chip", "crush", "comb", "drift"],
    "osc1_shape": ["sine", "triangle", "saw", "square", "wavetable"],
    "osc2_shape": ["sine", "triangle", "saw", "square", "wavetable"],
    "lfo_shape": ["sine", "triangle", "saw", "square", "random"],
    "wave_lfo_shape": ["sine", "triangle", "saw", "square", "random"],
    "lfo_sync": ["off", "4 bars", "2 bars", "1 bar", "1/2", "1/4", "1/4T", "1/8", "1/8T", "1/16", "1/16T", "1/32"],
    "wave_lfo_sync": ["off", "4 bars", "2 bars", "1 bar", "1/2", "1/4", "1/4T", "1/8", "1/8T", "1/16", "1/16T", "1/32"],
}

# The masters of the first batch (the game's lo-fi and house songs).
LOFI_MASTER = {
    "volume": 1.0, "cutoff": 6500, "resonance": 0.1, "reverb_time": 1.6, "reverb_damp": 0.6,
    "reverb_level": 0.7, "echo_time": 3, "echo_feedback": 0.35, "tape_wow": 0.35,
    "tape_flutter": 0.2, "tape_drive": 0.3, "tape_hiss": 0.3, "tape_crackle": 0.3,
}
HOUSE_MASTER = {
    "volume": 0.8, "reverb_time": 1.4, "reverb_damp": 0.5, "reverb_level": 0.6, "echo_time": 3,
    "echo_feedback": 0.4,
}
CLEAN_MASTER = {"volume": 0.8, "reverb_time": 1.2, "reverb_damp": 0.5, "reverb_level": 0.5, "echo_time": 3, "echo_feedback": 0.35}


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
    # The kept ones went into the game under these names (package A of
    # iteration 6), so a name may be the game's now: it was this one first.
    assert ("synth", name) not in LIBRARY or name in ADOPTED, f"{name} is already the name of one of the game's sounds"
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
    for bar, text in enumerate(bars):
        text = text.replace(" ", "")
        assert len(text) == STEPS, f"a bar has 16 steps: {text!r}"
        for step, mark in enumerate(text):
            if mark != ".":
                found[bar * STEPS + step] = VELOCITY[mark]
    return found


def hits(steps: dict[int, int], chance=None, nudge=None, repeat=None) -> list[list[int]]:
    notes = []
    for step, velocity in sorted(steps.items()):
        extra = [(chance or {}).get(step, 100), (nudge or {}).get(step, 0), (repeat or {}).get(step, 1)]
        while extra and extra[-1] == [100, 0, 1][len(extra) - 1]:
            extra.pop()
        notes.append([step, 60, velocity, 1, *extra])
    return notes


def note(step: int, name: str, velocity: int, length: int, chance: int = 100, nudge: int = 0, repeat: int = 1) -> list[list[int]]:
    extra = [chance, nudge, repeat]
    while extra and extra[-1] == [100, 0, 1][len(extra) - 1]:
        extra.pop()
    return [[step, pitch(name), velocity, length, *extra]]


def chord(step: int, names: str, velocity: int, length: int, strum: int = 0, top: int = 0, chance: int = 100) -> list[list[int]]:
    """A chord, lowest note first; `strum` rolls it upwards by that many
    hundredths of a step a note, `top` makes the top note that much louder."""
    named = names.split()
    found = []
    for index, name in enumerate(named):
        loud = velocity + (top if index == len(named) - 1 else 0)
        found += note(step, name, max(1, min(127, loud)), length, chance, min(index * strum, 50))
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
        if isinstance(value, str):
            value = CHOICES[param].index(value)
        params[param] = value
    return {"patch": patch["name"], "params": params, "notes": sorted(notes)}


def drum_parts(kit_: dict, notes: dict[str, list], mix: dict[str, dict] | None = None) -> dict[str, dict]:
    return {drum: part(kit_["patches"][drum], notes[drum], **(mix or {}).get(drum, {})) for drum in DRUMS if drum in notes}


def track_entry(track: str, entry: dict, muted: bool = False) -> dict:
    params = dict(entry["params"])
    if muted:
        params["mute"] = 1
    return {"id": track, "patch": entry["patch"], "params": params, "notes": entry["notes"]}


def phrase(
    name: str,
    tempo: float,
    swing: float,
    bars: int,
    master: dict,
    lead: dict[str, dict],
    band: dict[str, dict] | None = None,
    alone: int = 2,
    together: int | None = None,
    tail: float = 2.5,
    seed: int = 7,
    key: dict | None = None,
    turns: list[tuple[int, dict[str, dict]]] | None = None,
) -> dict:
    """A song that shows `lead` off: alone for `alone` bars, then from the
    top again for `together` bars (four at least) with `band` joining in.
    `turns` are changes to the lead on later bar lines of the together part,
    without starting again: (bars, {track: entry}), the last ones at the end."""
    band = band or {}
    together = together if together is not None else max(4, bars)
    song = {
        "format": 1,
        "name": name,
        "tempo": tempo,
        "swing": swing,
        "length": bars * STEPS,
        "key": key or {"root": 0, "scale": "major"},
        "params": dict(master),
        "audition": {"tail": tail, "seed": seed},
    }
    tracks = [track_entry(track, entry) for track, entry in lead.items()]
    turns = turns or []
    later = sum(length for length, _ in turns)
    if band and alone:
        tracks += [track_entry(track, entry, muted=True) for track, entry in band.items()]
        song["sections"] = [{"bars": alone}, {"bars": together - later, "tracks": [track_entry(track, entry) for track, entry in band.items()]}]
    else:
        tracks += [track_entry(track, entry) for track, entry in band.items()]
        song["sections"] = [{"bars": together - later}]
    for length, changed in turns:
        song["sections"].append({"bars": length, "restart": False, "tracks": [track_entry(track, entry) for track, entry in changed.items()]})
    song["tracks"] = tracks
    return song


# --- the batch ----------------------------------------------------------------------

ITEMS: list[dict] = []
SONGS: dict[str, dict] = {}


def propose(
    item_id: str,
    group: str,
    title: str,
    about: str,
    tags: list[str],
    song: dict,
    now: dict | None = None,
    source: str | None = None,
    replaces: str | None = None,
) -> None:
    assert item_id not in SONGS, f"two proposals are called {item_id}"
    SONGS[item_id] = song
    audio = [f"{item_id}.mp3"]
    if now is not None:
        SONGS[f"{item_id}.now"] = now
        audio.append(f"{item_id}.now.mp3")
    ITEMS.append(
        {
            "id": item_id,
            "kind": "sound",
            "title": title,
            "about": about,
            "audio": audio,
            "pictures": [],
            "source": source or f"songs/{item_id}.json",
            "replaces": replaces,
            "tags": ["wavetable", *tags],
            "group": group,
        }
    )


# ======================================================================================
# Lo-fi, in C major over the game's boot song changes: Dm9 | G13 | Cmaj9 | Am9
# ======================================================================================

LOFI_TEMPO, LOFI_SWING = 80, 0.5
DUSTY = game_kit("Dusty")

LOFI_BEAT = {
    "kick": hits(grid("9......5..8.....", "9.6.......8..4..", "9......5..8.....", "9.6.......8.6.5."), chance={29: 60}),
    "snare": hits(grid("....8.......8...", "....8.......8..2", "....8.......8...", "....8.......8.2."), chance={31: 50}),
    "hat": hits(grid("6.4.7.426.4.7.4.", "6.4.7.4.6.427.4.", "6.4.7.426.4.7.4.", "6.4.7.4.6.4.7.43"), chance={7: 60, 39: 60}),
    "open_hat": hits(grid("................", "................", "................", "..............6.")),
}
LOFI_BEAT_MIX = {"kick": {"level": 0.62}, "snare": {"offset": 0.06, "level": 0.5}, "hat": {"pan": 0.25, "level": 0.6}, "open_hat": {"pan": 0.25, "level": 0.4}}


def lofi_drums(level: float = 1.0) -> dict:
    mix = {drum: dict(values) for drum, values in LOFI_BEAT_MIX.items()}
    for values in mix.values():
        values["level"] = round(values["level"] * level, 3)
    return drum_parts(DUSTY, LOFI_BEAT, mix)


# Rootless voicings round middle C, each moving as little as it can.
SUNDAY = ["F3 A3 C4 E4", "F3 A3 B3 E4", "E3 G3 B3 D4", "E3 G3 B3 C4"]
SUNDAY_WIDE = ["F3 C4 E4 A4", "F3 B3 E4 A4", "E3 B3 D4 G4", "E3 G3 C4 E4"]


def sunday_comp(voicings=SUNDAY, velocity: int = 86, strum: int = 5) -> list[list[int]]:
    """The chords in a lazy comp: on the one, a soft touch on the and of two,
    again on three and a half."""
    return each_bar(
        voicings,
        lambda names: chord(0, names, velocity, 6, strum=strum, top=4)
        + chord(6, names, velocity - 30, 2, strum=strum, chance=80)
        + chord(10, names, velocity - 8, 5, strum=strum, top=4),
    )


def sunday_held(voicings=SUNDAY, velocity: int = 80, length: int = 16) -> list[list[int]]:
    return each_bar(voicings, lambda names: chord(0, names, velocity, length, strum=8, top=4))


def sunday_bass(velocity: int = 100) -> list[list[int]]:
    """Roots, a fifth below on the and of two, and a step into the next chord."""
    lines = [("D2", "A1", "C2"), ("G1", "D2", "B1"), ("C2", "G1", "G#1"), ("A1", "E2", "C#2")]
    return each_bar(
        lines,
        lambda names: note(0, names[0], velocity, 5) + note(6, names[1], velocity - 28, 2) + note(10, names[0], velocity - 10, 3) + note(14, names[2], velocity - 18, 2),
    )


SLEEPY_TUNE = [
    *bar(0, note(4, "A4", 78, 2), note(6, "C5", 84, 2), note(8, "E5", 92, 6), note(14, "D5", 80, 2)),
    *bar(1, note(0, "B4", 88, 7), note(8, "A4", 76, 2), note(10, "G4", 78, 2), note(12, "F4", 84, 4)),
    *bar(2, note(0, "E4", 86, 5), note(6, "G4", 80, 2), note(8, "B4", 88, 4), note(12, "D5", 90, 4)),
    *bar(3, note(0, "C5", 92, 9), note(10, "B4", 74, 2), note(12, "A4", 78, 2), note(14, "G4", 74, 2)),
]
SUNDAY_ARP = [["A4", "C5", "D5", "E5", "F5"], ["G4", "B4", "D5", "E5", "F5"], ["G4", "B4", "C5", "D5", "E5"], ["A4", "B4", "C5", "E5", "G5"]]
ARP_SHAPE = [(0, 0, 92), (2, 2, 78), (4, 4, 86), (6, 3, 70), (8, 1, 84), (10, 3, 72), (12, 2, 80), (14, 4, 68)]


def sunday_arp(chance: int = 88, length: int = 2) -> list[list[int]]:
    return each_bar(
        SUNDAY_ARP,
        lambda tones: [item for step, which, velocity in ARP_SHAPE for item in note(step, tones[which], velocity, length, 100 if step % 4 == 0 else chance)],
    )


def lofi_keys_band(level: float = 0.2) -> dict:
    return {"keys": part(game("synth", "Dusty keys"), sunday_comp(velocity=80), level=level, duck=0.2)}


def lofi_bass_band(level: float = 0.26) -> dict:
    return {"bass": part(game("synth", "Mellow bass"), sunday_bass(92), level=level, duck=0.3)}


def lofi(name, lead, band, alone=2, together=None, tail=2.5):
    return phrase(name, LOFI_TEMPO, LOFI_SWING, 4, LOFI_MASTER, lead, band, alone, together, tail)


def lofi_item(item_id, group, title, about, track, patch, notes, mix, band, now_patch=None, now_mix=None, replaces=None, tags=(), alone=2, tail=3.0):
    song = lofi(title, {track: part(patch, notes, **mix)}, band, alone=alone, tail=tail)
    now = lofi(title, {track: part(now_patch, notes, **(now_mix or mix))}, band, alone=alone, tail=tail) if now_patch else None
    propose(item_id, group, title, about, ["lofi", *tags], song, now, source=patch["file"], replaces=replaces)


LOFI_KEYS = "Lo-fi · keys and pads"
LOFI_BASS = "Lo-fi · bass"
LOFI_LEADS = "Lo-fi · leads and plucks"
LOFI_UNDER_KEYS = {**lofi_drums(level=0.8), **lofi_bass_band()}
LOFI_UNDER_BASS = {**lofi_drums(level=0.8), **lofi_keys_band(0.17)}
LOFI_UNDER_LEAD = {**lofi_drums(level=0.75), **lofi_keys_band(0.15), **lofi_bass_band(0.22)}

# --- lo-fi keys and pads ----------------------------------------------------------------

lofi_item(
    "bent-keys", LOFI_KEYS, "Bent keys",
    "An electric piano made by bending a sine (phase distortion, as on the old Casio synths): each chord is struck "
    "with a bend towards a saw that relaxes back to round as it rings, and harder notes bend further. Listen to the "
    "soft touch on the and of two against the full chords. A is Dusty keys, the game's lo-fi electric piano.",
    "keys",
    sound(
        "Bent keys", "Dusty keys",
        osc1_shape="wavetable", wave_table="bend", wave_position=0.12, wave_env=0.55, wave_decay=2.2, wave_vel=0.3,
        osc2_shape="sine", osc2_level=0.35, osc2_detune=4, fm=0, fm_env=0, tine=0.22, tine_semi=24, tine_decay=0.4,
        cutoff=5000, filter_key=0.35, vel_tone=0.5, decay=3.2, sustain=0.2, release=0.4, lfo_pan=0.25, chorus=0.4,
        spread=0.7, level=0.3,
    ),
    sunday_comp(), {"duck": 0.2},
    LOFI_UNDER_KEYS,
    now_patch=game("synth", "Dusty keys"), tags=["keys", "electric piano", "bend"],
)

lofi_item(
    "glass-keys", LOFI_KEYS, "Glass keys",
    "Keys made of glass: a sine folded back on itself, a little more at the strike, so each chord rings bright and "
    "hollow and settles; two copies a few cents apart shimmer against each other. Slow chords, a soft one on three. "
    "Listen to the ring after each strike: does it read as glass, or as a toy?",
    "keys",
    sound(
        "Glass keys", "Felt keys",
        osc1_shape="wavetable", wave_table="fold", wave_position=0.1, wave_env=0.3, wave_decay=1.0, wave_vel=0.25,
        wave_unison=2, wave_detune=7, wave_width=0.5, fm=0, fm_env=0, tine=0.15, tine_semi=24, tine_decay=0.3,
        cutoff=7000, filter_key=0.2, vel_tone=0.4, decay=2.6, sustain=0.12, release=0.5, lfo_amp=0.08, lfo_pan=0.3,
        chorus=0.25, spread=0.7, reverb=0.5, echo=0.12, level=0.22,
    ),
    each_bar(SUNDAY_WIDE, lambda names: chord(0, names, 84, 8, strum=10, top=6) + chord(8, names, 64, 7, strum=6, chance=75)),
    {"duck": 0.15},
    LOFI_UNDER_KEYS,
    tags=["keys", "glass", "fold"],
)

lofi_item(
    "drawbar-swell", LOFI_KEYS, "Drawbar swell",
    "An organ whose drawbars pull themselves out while a chord is held: each chord starts as a soft flute and "
    "opens over a second and a half into a full, bright organ, then closes again in the breath before the next. "
    "A slow wobble in pitch and place, as a rotating speaker would give it. Listen to the swell inside each chord.",
    "keys",
    sound(
        "Drawbar swell", "House organ",
        osc1_shape="wavetable", wave_table="organ", wave_position=0.0, wave_env=0.75, wave_attack=1.6, wave_decay=10,
        wave_sustain=1.0, wave_release=0.4, osc1_level=1.0, osc2_level=0, fm=0, fm_env=0, tine=0.12, tine_decay=0.04,
        cutoff=5000, filter_env=0, filter_key=0.3, attack=0.008, decay=0.3, sustain=1.0, release=0.4, vel_tone=0.1,
        lfo_rate=5.8, lfo_pitch=0.05, lfo_pan=0.3, chorus=0.55, chorus_rate=0.9, spread=0.5, reverb=0.35, level=0.15,
    ),
    # A breath between chords, so each one swells from the flute again.
    sunday_held(length=14), {"duck": 0.2},
    LOFI_UNDER_KEYS,
    tags=["organ", "pad"], tail=3.0,
)

lofi_item(
    "drift-pad", LOFI_KEYS, "Drift pad",
    "A pad whose voice drifts with the song: the position sweeps the whole of a table of eight made-up voices, up "
    "and back once every four bars, locked to the bar, so the same chord changes colour as it is held. Three "
    "detuned copies, wide. Four bars alone, then with the band. Against Warm pad, the game's pad (A).",
    "keys",
    sound(
        "Drift pad", "Warm pad",
        osc1_shape="wavetable", wave_table="drift", wave_position=0.0, wave_lfo=1.0, wave_lfo_shape="triangle",
        wave_lfo_sync="4 bars", wave_unison=3, wave_detune=12, wave_width=0.8, osc1_level=0.8, osc2_level=0,
        cutoff=2200, resonance=0.1, filter_env=0.6, filter_attack=1.0, filter_decay=3.0, filter_sustain=0.6,
        attack=0.9, decay=2.0, sustain=0.85, release=2.0, lfo_filter=0.2, chorus=0.35, spread=0.8, reverb=0.55,
        level=0.38,
    ),
    sunday_held(), {"duck": 0.3, "level": 0.23},
    LOFI_UNDER_KEYS,
    now_patch=game("synth", "Warm pad"), now_mix={"duck": 0.3, "level": 0.28}, tags=["pad", "drift"], alone=4, tail=4.0,
)

lofi_item(
    "hum-pad", LOFI_KEYS, "Hum pad",
    "A pad that hums: a voice-like wave going from oo to oh to ah and back every two bars, locked to the song, with "
    "a gentle vibrato and three voices a little apart. A first taste of what the Mouth Choir would sing. Listen for "
    "the vowel opening to ah in the first bar of each two and closing to oo in the second.",
    "keys",
    sound(
        "Hum pad", "Warm pad",
        osc1_shape="wavetable", wave_table="vowels", wave_position=0.02, wave_lfo=0.5, wave_lfo_shape="sine",
        wave_lfo_sync="2 bars", wave_unison=3, wave_detune=9, wave_width=0.7, osc1_level=0.9, osc2_level=0,
        cutoff=2400, resonance=0.05, filter_env=0, filter_key=0.2, attack=0.6, decay=2.0, sustain=0.9, release=1.8,
        lfo_rate=4.6, lfo_pitch=0.08, lfo_filter=0, chorus=0.3, spread=0.8, reverb=0.6, level=0.22,
    ),
    sunday_held(), {"duck": 0.3},
    LOFI_UNDER_KEYS,
    tags=["pad", "vowels", "choir"], tail=4.0,
)

# --- lo-fi bass -----------------------------------------------------------------------------

lofi_item(
    "warm-wave-bass", LOFI_BASS, "Warm wave bass",
    "A warm, round bass: a sine bent part of the way towards a saw, bent further for an instant at the start of each "
    "note (the thumb), more on the louder notes, over a plain sine for weight. Darker than Mellow bass, the game's "
    "lo-fi bass now (A); the walking line of the boot song.",
    "bass",
    sound(
        "Warm wave bass", "Mellow bass",
        osc1_shape="wavetable", wave_table="bend", wave_position=0.42, wave_env=0.35, wave_decay=0.4, wave_vel=0.3,
        osc1_level=0.8, osc2_shape="sine", osc2_level=0.35, fm=0, fm_env=0, cutoff=1500, filter_env=0.6,
        filter_decay=0.2, filter_key=0.3, attack=0.004, decay=1.0, sustain=0.45, release=0.12, vel_tone=0.35,
        level=0.4,
    ),
    sunday_bass(), {"duck": 0.3},
    LOFI_UNDER_BASS,
    now_patch=game("synth", "Mellow bass"), now_mix={"duck": 0.3}, replaces="patches/synth/mellow-bass.json", tags=["bass", "bend"],
)

lofi_item(
    "crushed-bass", LOFI_BASS, "Crushed bass",
    "A bass from an old sampler: a sine cut into a few steps, in loudness and in time, so it buzzes like a sound with "
    "too few bits. The harder notes are crunchier and the ghost notes cleaner, with a clean sine under it all. A funky "
    "line with octave jumps. Listen for whether the grit sits well under the keys.",
    "bass",
    sound(
        "Crushed bass", "Mellow bass",
        osc1_shape="wavetable", wave_table="crush", wave_position=0.75, wave_vel=0.35, wave_env=0.15, wave_decay=0.2,
        osc1_level=0.75, osc2_shape="sine", osc2_level=0.35, fm=0, fm_env=0, cutoff=4000, resonance=0.1,
        filter_env=0.8, filter_decay=0.25, filter_key=0.2, attack=0.003, decay=0.8, sustain=0.5, release=0.1,
        vel_tone=0.2, level=0.36,
    ),
    [
        *bar(0, line((0, "D2", 110, 3), (3, "D3", 64, 1), (6, "A1", 96, 2), (8, "C2", 84, 2), (10, "D2", 104, 3), (14, "F2", 80, 2))),
        *bar(1, line((0, "G1", 110, 3), (3, "G2", 64, 1), (6, "D2", 96, 2), (8, "F2", 84, 2), (10, "G1", 104, 3), (14, "B1", 84, 2))),
        *bar(2, line((0, "C2", 110, 3), (3, "C3", 64, 1), (6, "G1", 96, 2), (8, "B1", 84, 2), (10, "C2", 104, 3), (13, "E2", 78, 3))),
        *bar(3, line((0, "A1", 110, 3), (3, "A2", 64, 1), (6, "E2", 96, 2), (8, "G2", 84, 2), (10, "A1", 104, 2), (12, "C2", 80, 2), (14, "C#2", 90, 2))),
    ],
    {"duck": 0.3},
    LOFI_UNDER_BASS,
    tags=["bass", "crush", "grit"],
)

# --- lo-fi leads and plucks -----------------------------------------------------------------

lofi_item(
    "wooden-pluck", LOFI_LEADS, "Wooden pluck",
    "A mallet on wood: a ringing inside the wave that starts high and drops to the note in a few hundredths of a "
    "second, so each note knocks and then sounds. Somewhere between a kalimba and a log drum. The arpeggio over "
    "the changes.",
    "lead",
    sound(
        "Wooden pluck", "Kalimba",
        osc1_shape="wavetable", wave_table="reso", wave_position=0.18, wave_env=0.4, wave_decay=0.12, wave_vel=0.2,
        osc2_level=0, fm=0, fm_env=0, tine=0.25, tine_semi=31, tine_decay=0.05, cutoff=5000, filter_key=0.2,
        attack=0.001, decay=0.9, sustain=0, release=0.4, vel_tone=0.4, reverb=0.35, echo=0.2, level=0.24,
    ),
    sunday_arp(), {"duck": 0.2, "pan": 0.2},
    LOFI_UNDER_LEAD,
    tags=["lead", "pluck", "mallet", "reso"],
)

lofi_item(
    "vowel-lead", LOFI_LEADS, "Vowel lead",
    "A lead that sings: every note opens from oh past ah and settles on ah, with a vibrato in pitch and a little in "
    "the vowel. The sleepy tune of the first batch, an octave down, where the vowels sound most like a voice. "
    "Listen to the vowel opening on the long notes.",
    "lead",
    sound(
        "Vowel lead", "Soft lead",
        osc1_shape="wavetable", wave_table="vowels", wave_position=0.3, wave_env=0.35, wave_attack=0.12,
        wave_decay=1.5, wave_sustain=0.4, wave_vel=0.2, wave_lfo=0.06, wave_lfo_rate=5.0, osc2_shape="sine",
        osc2_level=0.1, cutoff=3200, filter_key=0.4, attack=0.03, decay=1.2, sustain=0.7, release=0.3,
        lfo_pitch=0.16, lfo_rate=5.2, glide=0.05, chorus=0.2, echo=0.25, reverb=0.4, level=0.2,
    ),
    octave(SLEEPY_TUNE, -1), {"duck": 0.15, "pan": -0.1},
    LOFI_UNDER_LEAD,
    tags=["lead", "vowels", "voice"],
)

lofi_item(
    "hollow-lead", LOFI_LEADS, "Hollow lead",
    "A soft saw lead through a comb that drifts slowly by itself, so the tone hollows and fills like a flute "
    "heard through a phaser. Vibrato and a hair of glide. The sleepy tune.",
    "lead",
    sound(
        "Hollow lead", "Soft lead",
        osc1_shape="wavetable", wave_table="comb", wave_position=0.45, wave_lfo=0.25, wave_lfo_shape="triangle",
        wave_lfo_rate=0.3, osc2_shape="sine", osc2_level=0.12, cutoff=2400, resonance=0.1, filter_key=0.5,
        attack=0.02, decay=1.0, sustain=0.65, release=0.3, lfo_pitch=0.12, lfo_rate=5.0, glide=0.04, chorus=0.3,
        echo=0.3, reverb=0.4, level=0.16,
    ),
    SLEEPY_TUNE, {"duck": 0.15, "pan": -0.1},
    LOFI_UNDER_LEAD,
    tags=["lead", "comb"],
)


# ======================================================================================
# House and deep house, in A minor: Am9 | Fmaj9 | Dm9 | G6/9
# ======================================================================================

HOUSE_TEMPO = 122
DEEP = game_kit("Deep")
HOUSE_KEY = {"root": 9, "scale": "minor"}

HOUSE_BEAT = {
    "kick": hits(grid(*["9...9...9...9..."] * 4)),
    "clap": hits(grid(*["....8.......8..."] * 4)),
    "hat": hits(grid(*["5.4.5.4.5.4.5.4."] * 3, "5.4.5.4.5.4.5.45")),
    "open_hat": hits(grid(*["..7...7...7...7."] * 4)),
    "perc": hits(grid(*["3232323232323232"] * 4)),
}
HOUSE_BEAT_MIX = {"kick": {"level": 0.75}, "clap": {"level": 0.28}, "hat": {"pan": 0.2, "level": 0.5}, "open_hat": {"pan": 0.2, "level": 0.24}, "perc": {"pan": -0.3, "level": 0.3}}


def house_drums(kit_: dict = DEEP, level: float = 1.0, beat=None, mix=None) -> dict:
    mix = {drum: dict(values) for drum, values in (mix or HOUSE_BEAT_MIX).items()}
    for values in mix.values():
        values["level"] = round(values["level"] * level, 3)
    return drum_parts(kit_, beat or HOUSE_BEAT, mix)


TOP_FOUR = ["G3 B3 C4 E4", "G3 A3 C4 E4", "F3 A3 C4 E4", "E3 A3 B3 D4"]
TOP_FOUR_WIDE = ["A3 C4 E4 G4 B4", "F3 C4 E4 G4 A4", "D3 A3 C4 E4 F4", "G3 B3 D4 E4 A4"]
TOP_FOUR_ROOTS = ["A1", "F1", "D2", "G1"]
TOP_FOUR_TONES = [["A4", "C5", "E5", "G5"], ["A4", "C5", "E5", "F5"], ["A4", "C5", "D5", "F5"], ["B4", "D5", "E5", "G5"]]


def house_rhodes(voicings=TOP_FOUR) -> list[list[int]]:
    return each_bar(voicings, lambda names: [i for step, v, length, chance in [(0, 86, 3, 100), (3, 64, 2, 70), (6, 80, 3, 100), (10, 84, 2, 100), (13, 66, 2, 80)] for i in chord(step, names, v, length, strum=2, top=4, chance=chance)])


def house_bass(velocity: int = 100) -> list[list[int]]:
    """Long round roots under the kick, a step into each next one."""
    steps = [("A1", "E1"), ("F1", "C2"), ("D2", "A1"), ("G1", "G#1")]
    return each_bar(steps, lambda names: note(0, names[0], velocity, 6) + note(8, names[0], velocity - 8, 5) + note(14, names[1], velocity - 16, 2))


def house_offbeat_bass(velocity: int = 104) -> list[list[int]]:
    return each_bar(TOP_FOUR_ROOTS, lambda root: [i for step in (2, 6, 10, 14) for i in note(step, root, velocity - (8 if step in (6, 14) else 0), 2)])


TOP_FOUR_HOOK = [
    *bar(0, note(0, "E5", 96, 2), note(3, "G5", 86, 2), note(6, "A5", 92, 3), note(10, "G5", 80, 2), note(12, "E5", 88, 3)),
    *bar(1, note(0, "C5", 92, 2), note(3, "E5", 84, 2), note(6, "G5", 90, 3), note(10, "E5", 78, 2), note(14, "D5", 80, 2)),
    *bar(2, note(0, "D5", 96, 2), note(3, "F5", 86, 2), note(6, "A5", 92, 3), note(10, "F5", 80, 2), note(12, "E5", 88, 3)),
    *bar(3, note(0, "D5", 92, 2), note(3, "E5", 84, 2), note(6, "B4", 90, 3), note(10, "D5", 78, 2), note(14, "B4", 80, 2)),
]


def six_step_arp(tones=TOP_FOUR_TONES) -> list[list[int]]:
    """Sixteenths up and down each chord in a six-step cycle, against the bar."""
    return each_bar(tones, lambda t: [i for step in range(16) for i in note(step, t[[0, 1, 2, 3, 2, 1][step % 6]], 96 if step % 4 == 0 else 72, 1)])


def house_keys_band(level: float = 0.11) -> dict:
    return {"keys": part(game("synth", "Velvet keys"), house_rhodes(), level=level, duck=0.3, pan=-0.1)}


def house_bass_band(level: float = 0.3) -> dict:
    return {"bass": part(game("synth", "Sub bass"), house_bass(), level=level, duck=0.6)}


def house(name, lead, band, alone=2, together=None, tail=2.5, tempo=HOUSE_TEMPO, swing=0.0, master=HOUSE_MASTER, key=HOUSE_KEY, turns=None):
    return phrase(name, tempo, swing, 4, master, lead, band, alone, together, tail, key=key, turns=turns)


def house_item(item_id, group, title, about, track, patch, notes, mix, band, now_patch=None, now_mix=None, replaces=None, tags=(), alone=2, tail=2.5):
    song = house(title, {track: part(patch, notes, **mix)}, band, alone=alone, tail=tail)
    now = house(title, {track: part(now_patch, notes, **(now_mix or mix))}, band, alone=alone, tail=tail) if now_patch else None
    propose(item_id, group, title, about, ["house", *tags], song, now, source=patch["file"], replaces=replaces)


HOUSE_BASS = "House · bass"
HOUSE_KEYS = "House · keys and pads"
HOUSE_LEADS = "House · leads and plucks"
HOUSE_UNDER_BASS = {**house_drums(level=0.9), **house_keys_band()}
HOUSE_UNDER_KEYS = {**house_drums(level=0.85), **house_bass_band()}
HOUSE_UNDER_LEAD = {**house_drums(level=0.8), **house_bass_band(0.26), **house_keys_band(0.09)}

# --- house bass ---------------------------------------------------------------------------------

house_item(
    "sub-grit", HOUSE_BASS, "Sub with grit",
    "A deep house sub with grit on top: a pure sine carries the low end, and over it a wave bent by its own "
    "harmonics, a little all the time and hard at the start of each note, so every note growls for an instant and "
    "the line is heard on small speakers. The accented notes growl more. A is Sub bass, the game's house sub now.",
    "bass",
    sound(
        "Sub with grit", "Sub bass",
        osc1_shape="wavetable", wave_table="growl", wave_position=0.3, wave_env=0.4, wave_decay=0.4, wave_vel=0.3,
        osc1_level=0.6, osc2_shape="sine", osc2_level=0.85, osc2_semi=0, fm=0, cutoff=1800, filter_env=0.5,
        filter_decay=0.2, filter_key=0, attack=0.004, decay=0.3, sustain=0.85, release=0.08, vel_tone=0.2, level=0.28,
    ),
    each_bar(
        [("A1", "E1"), ("F1", "C2"), ("D2", "A1"), ("G1", "G#1")],
        lambda names: line((0, names[0], 110, 6), (7, names[0], 80, 1), (8, names[0], 100, 5), (14, names[1], 90, 2)),
    ),
    {"duck": 0.6},
    HOUSE_UNDER_BASS,
    now_patch=game("synth", "Sub bass"), now_mix={"duck": 0.6, "level": 0.34}, replaces="patches/synth/sub-bass.json",
    tags=["bass", "sub", "growl"],
)

ORGAN_LINE = each_bar(
    TOP_FOUR_ROOTS,
    lambda root: [
        i
        for step, up, velocity, length in [(0, 0, 112, 2), (3, 0, 86, 1), (4, 12, 100, 1), (6, 0, 96, 2), (8, 12, 104, 1), (10, 0, 92, 1), (11, 12, 88, 1), (13, 0, 96, 1), (14, 12, 100, 2)]
        for i in [[step, pitch(root) + up, velocity, length]]
    ],
)

house_item(
    "drawbar-organ-bass", HOUSE_BASS, "Drawbar organ bass",
    "The early nineties house organ bass with real drawbars: the note, its octave and its twelfth over a sine for "
    "weight, every drawbar thrown in for the click of each attack. A bouncy line in octaves. Against Organ bass, the game's now (A).",
    "bass",
    sound(
        "Drawbar organ bass", "Organ bass",
        osc1_shape="wavetable", wave_table="organ", wave_position=0.25, wave_env=0.5, wave_decay=0.15, osc2_shape="sine",
        osc2_level=0.4, osc2_semi=0, fm=0, fm_env=0, tine=0.2, cutoff=2000, filter_env=0.5, filter_decay=0.1, filter_key=0.5, decay=0.35,
        sustain=0.6, release=0.06, level=0.38,
    ),
    ORGAN_LINE, {"duck": 0.5},
    HOUSE_UNDER_BASS,
    now_patch=game("synth", "Organ bass"), now_mix={"duck": 0.5}, replaces="patches/synth/organ-bass.json",
    tags=["bass", "organ"],
)

house_item(
    "deep-reese", HOUSE_BASS, "Deep reese",
    "A reese for deep house: three saws a few cents apart beating slowly against each other over a sine, the wave "
    "itself hollowing towards a square and back every two bars, and the filter breathing with it. Long notes, so "
    "the movement is heard. Against Reese bass, the game's now (A).",
    "bass",
    sound(
        "Deep reese", "Reese bass",
        osc1_shape="wavetable", wave_table="basic", wave_position=0.667, wave_lfo=0.2, wave_lfo_shape="sine",
        wave_lfo_sync="2 bars", wave_unison=3, wave_detune=16, wave_width=0.25, osc1_level=0.7, osc2_shape="sine",
        osc2_level=0.5, osc2_semi=0, osc2_detune=0, cutoff=520, level=0.49,
    ),
    house_bass(), {"duck": 0.5},
    HOUSE_UNDER_BASS,
    now_patch=game("synth", "Reese bass"), now_mix={"duck": 0.5}, replaces="patches/synth/reese-bass.json",
    tags=["bass", "reese", "unison"],
)


def acid_bar(last: str) -> list[list[int]]:
    return line(
        (0, "A1", 120, 1), (1, "A1", 70, 1), (2, "A2", 96, 1, "slide"), (3, "A1", 70, 1), (4, "C2", 116, 2),
        (6, "A1", 74, 1), (7, "E2", 118, 1, "slide"), (8, "G2", 80, 1), (9, "G2", 104, 2), (11, "A1", 70, 1),
        (12, "C3", 122, 1, "slide"), (13, "A2", 80, 1), (14, last, 112, 2),
    )


house_item(
    "reso-acid", HOUSE_BASS, "Acid in the wave",
    "An acid line with no squelching filter: the ringing is in the wave, which starts each note ringing high and "
    "falls to the note, further on the accents, and slides on the tied notes. Over four bars the ringing drifts "
    "higher and back. Listen for whether it still feels like acid without the filter.",
    "bass",
    sound(
        "Acid in the wave", "Pluck bass",
        osc1_shape="wavetable", wave_table="reso", wave_position=0.2, wave_env=0.72, wave_decay=0.35, wave_vel=0.35,
        wave_lfo=0.2, wave_lfo_shape="triangle", wave_lfo_sync="4 bars", osc1_level=1, osc2_level=0, cutoff=3500,
        resonance=0.2, filter_env=0, filter_key=0.3, attack=0.002, decay=0.4, sustain=0.6, release=0.05,
        vel_tone=0.3, glide=0.06, level=0.3,
    ),
    octave(each_bar(["G2", "B2", "E2", "D2"], acid_bar), 1), {"duck": 0.4},
    house_drums(level=0.9),
    tags=["bass", "acid", "reso"],
)

house_item(
    "talking-bass", HOUSE_BASS, "Talking bass",
    "A bass that says wow: every note opens from oo to ah and closes again, quicker on the short notes, wider on "
    "the loud ones, with a sine under it. A funky line round the kick. Listen to the ghost notes against the "
    "accents.",
    "bass",
    sound(
        "Talking bass", "Round bass",
        osc1_shape="wavetable", wave_table="vowels", wave_position=0.05, wave_env=0.55, wave_attack=0.03,
        wave_decay=0.5, wave_sustain=0.1, wave_vel=0.3, osc1_level=0.9, osc2_shape="sine", osc2_level=0.4,
        osc2_semi=0, cutoff=2600, filter_env=0, filter_key=0.2, attack=0.004, decay=0.6, sustain=0.6, release=0.1,
        glide=0.05, level=0.34,
    ),
    each_bar(
        [("A1", "A2", "G2", "E2"), ("F1", "F2", "E2", "C2"), ("D2", "D3", "C3", "A2"), ("G1", "G2", "F2", "D2")],
        lambda n: note(0, n[0], 112, 2) + note(3, n[1], 72, 1) + note(6, n[0], 100, 2) + note(9, n[2], 70, 1) + note(10, n[1], 92, 1) + note(12, n[3], 104, 2) + note(14, n[0], 84, 2),
    ),
    {"duck": 0.5},
    HOUSE_UNDER_BASS,
    tags=["bass", "vowels", "funk"],
)

# --- house keys and pads -----------------------------------------------------------------------------

MEMORY = ["C4 E4 G4 B4", "C4 E4 G4 A4", "C4 D4 F4 A4", "B3 D4 E4 A4"]

house_item(
    "wave-stab", HOUSE_KEYS, "Wave stab",
    "A deep house chord stab whose bite is the wave, not only the filter: each chord is struck bent close to a saw "
    "and falls back to round within a beat, two copies a little apart, into an echo. Harder stabs bite more. "
    "Against Deep stab, the game's now (A).",
    "keys",
    sound(
        "Wave stab", "Deep stab",
        osc1_shape="wavetable", wave_table="bend", wave_position=0.15, wave_env=0.75, wave_decay=0.45, wave_vel=0.3,
        wave_unison=2, wave_detune=9, wave_width=0.6, osc1_level=0.8, osc2_level=0, cutoff=1400, resonance=0.2,
        filter_env=1.6, filter_decay=0.25, filter_sustain=0.1, decay=0.6, sustain=0.15, release=0.35, chorus=0.45,
        spread=0.5, echo=0.3, reverb=0.35, level=0.26,
    ),
    each_bar(MEMORY, lambda names: [i for step, v in [(3, 100), (6, 84), (10, 94), (13, 78)] for i in chord(step, names, v, 1, top=4)]),
    {"duck": 0.4, "pan": -0.1},
    HOUSE_UNDER_KEYS,
    now_patch=game("synth", "Deep stab"), now_mix={"duck": 0.4, "pan": -0.1}, replaces="patches/synth/deep-stab.json",
    tags=["keys", "stab", "bend"],
)

house_item(
    "drawbar-organ", HOUSE_KEYS, "Drawbar organ",
    "A house organ with drawbars: a bright mix of pipes, and every pipe pulled out for the click at the start of "
    "each chord, so the offbeats pop. Against House organ, the game's now (A).",
    "keys",
    sound(
        "Drawbar organ", "House organ",
        osc1_shape="wavetable", wave_table="organ", wave_position=0.75, wave_env=0.25, wave_decay=0.12, osc2_level=0,
        fm=0, fm_env=0, tine=0.25, cutoff=4500, filter_env=0.5, filter_decay=0.1, decay=0.4, sustain=0.4,
        release=0.1, vel_tone=0.3, chorus=0.4, spread=0.6, level=0.4,
    ),
    each_bar(["C4 E4 G4 B4", "C4 E4 G4 A4", "C4 E4 F4 A4", "B3 D4 E4 A4"], lambda names: [i for step, v in [(2, 96), (6, 84), (10, 92), (14, 80)] for i in chord(step, names, v, 1, top=2)]),
    {"duck": 0.45, "pan": -0.1},
    HOUSE_UNDER_KEYS,
    now_patch=game("synth", "House organ"), now_mix={"duck": 0.45, "pan": -0.1}, replaces="patches/synth/house-organ.json",
    tags=["keys", "organ"],
)

house_item(
    "pulse-pad", HOUSE_KEYS, "Pulse pad",
    "A pulse-width pad: a square that narrows to a thin pulse and widens again every two bars, locked to the song, "
    "three copies a little apart, the filter opening slowly. The classic moving pad of the old analogue polys. "
    "Against Warm pad, the game's now (A).",
    "keys",
    sound(
        "Pulse pad", "Warm pad",
        osc1_shape="wavetable", wave_table="pulse", wave_position=0.1, wave_lfo=0.6, wave_lfo_shape="triangle",
        wave_lfo_sync="2 bars", wave_unison=3, wave_detune=10, wave_width=0.8, osc1_level=0.8, osc2_level=0,
        cutoff=1600, filter_env=0.8, filter_attack=0.8, filter_decay=2.5, filter_sustain=0.6, attack=0.7,
        sustain=0.85, release=1.8, lfo_filter=0.2, chorus=0.4, reverb=0.5, level=0.36,
    ),
    each_bar(TOP_FOUR_WIDE, lambda names: chord(0, names, 84, 16, strum=6)),
    {"duck": 0.35, "level": 0.12},
    HOUSE_UNDER_KEYS,
    now_patch=game("synth", "Warm pad"), now_mix={"duck": 0.35, "level": 0.17}, replaces="patches/synth/warm-pad.json",
    tags=["pad", "pulse"], tail=4.0,
)

house_item(
    "jet-pad", HOUSE_KEYS, "Jet pad",
    "A pad with a jet plane in it: a saw through a comb that sweeps down and up once every four bars, locked to the "
    "bar, so the chords swoosh like a flanger on a long build. Four bars alone, then with the band.",
    "keys",
    sound(
        "Jet pad", "Warm pad",
        osc1_shape="wavetable", wave_table="comb", wave_position=0.05, wave_lfo=0.75, wave_lfo_shape="sine",
        wave_lfo_sync="4 bars", wave_unison=2, wave_detune=8, wave_width=0.7, osc1_level=0.8, osc2_level=0,
        cutoff=3000, filter_env=0, filter_key=0.2, attack=0.5, sustain=0.85, release=2.0, lfo_filter=0, chorus=0.3,
        reverb=0.5, level=0.3,
    ),
    each_bar(TOP_FOUR_WIDE, lambda names: chord(0, names, 84, 16, strum=6)),
    {"duck": 0.35, "level": 0.16},
    HOUSE_UNDER_KEYS,
    tags=["pad", "comb", "flanger"], alone=4, tail=4.0,
)

house_item(
    "supersaw-chords", HOUSE_KEYS, "Supersaw chords",
    "The big chord of piano and progressive house: seven saws spread from left to right, a few cents apart, struck "
    "on a pushing rhythm with a short filter snap. Listen to how wide it is, and whether it swamps the band.",
    "keys",
    sound(
        "Supersaw chords", "Chord stab",
        osc1_shape="wavetable", wave_table="basic", wave_position=0.667, wave_unison=7, wave_detune=28,
        wave_width=1.0, osc1_level=1, osc2_level=0, cutoff=2600, resonance=0.1, filter_env=1.5, filter_decay=0.25,
        filter_sustain=0.2, filter_key=0.3, decay=0.5, sustain=0.3, release=0.3, chorus=0.2, spread=0.4, echo=0.2,
        reverb=0.4, level=0.2,
    ),
    each_bar(["A3 C4 E4 G4", "A3 C4 E4 F4", "A3 D4 F4", "B3 D4 G4"], lambda names: [i for step, v, length in [(0, 100, 2), (3, 84, 1), (6, 96, 2), (10, 92, 2), (14, 86, 2)] for i in chord(step, names, v, length, top=4)]),
    {"duck": 0.4},
    {**house_drums(level=0.85), **house_bass_band()},
    tags=["keys", "supersaw", "unison"],
)

# --- house leads and plucks --------------------------------------------------------------------------

house_item(
    "vowel-pluck", HOUSE_LEADS, "Vowel pluck",
    "A pluck that talks: every note starts on ee and falls through ah to oo as it fades, so a fast arpeggio "
    "chatters like a voice. Played an octave down, where the vowels are clearest. Listen to the accents, which "
    "open wider.",
    "lead",
    sound(
        "Vowel pluck", "Short pluck",
        osc1_shape="wavetable", wave_table="vowels", wave_position=0.0, wave_env=0.9, wave_decay=0.5,
        wave_sustain=0.1, wave_vel=0.3, osc1_level=1, osc2_level=0, cutoff=5000, resonance=0, filter_env=0,
        filter_key=0.2, attack=0.002, decay=0.9, sustain=0, release=0.3, vel_tone=0.3, chorus=0.25, echo=0.3,
        reverb=0.25, level=0.3,
    ),
    octave(six_step_arp(), -1), {"duck": 0.35, "pan": 0.2},
    HOUSE_UNDER_LEAD,
    tags=["lead", "pluck", "vowels", "arp"],
)

house_item(
    "folded-pluck", HOUSE_LEADS, "Folded pluck",
    "A glassy pluck: a sine folded hard at the strike, the folds smoothing out as it fades, two copies a little "
    "apart for width, into an echo. The six-step arpeggio of the first batch. Against Short pluck, the game's now (A).",
    "lead",
    sound(
        "Folded pluck", "Short pluck",
        osc1_shape="wavetable", wave_table="fold", wave_position=0.04, wave_env=0.6, wave_decay=0.35, wave_vel=0.25,
        wave_unison=2, wave_detune=10, wave_width=0.7, osc1_level=1, osc2_level=0, cutoff=6000, resonance=0.1,
        filter_env=1.0, filter_decay=0.18, filter_key=0.4, decay=0.45, sustain=0, release=0.3, chorus=0.25,
        echo=0.3, reverb=0.2, level=0.135,
    ),
    six_step_arp(), {"duck": 0.35, "pan": 0.2},
    HOUSE_UNDER_LEAD,
    now_patch=game("synth", "Short pluck"), now_mix={"duck": 0.35, "pan": 0.2}, replaces="patches/synth/short-pluck.json",
    tags=["lead", "pluck", "fold", "arp"],
)

house_item(
    "sync-lead", HOUSE_LEADS, "Sync lead",
    "The tearing lead of a synced oscillator: each note starts high in the sync and sweeps down in a second to a "
    "plainer saw, which is the neeow, with vibrato and a short glide. The hook of Top four. Listen to the long "
    "notes, where the sweep is heard whole.",
    "lead",
    sound(
        "Sync lead", "Soft lead",
        osc1_shape="wavetable", wave_table="sync", wave_position=0.1, wave_env=0.75, wave_decay=1.2,
        wave_sustain=0.25, wave_vel=0.2, wave_unison=2, wave_detune=8, wave_width=0.5, osc1_level=0.9,
        osc2_shape="sine", osc2_level=0.15, osc2_semi=0, cutoff=5500, resonance=0.05, filter_key=0.3, attack=0.004,
        decay=1.2, sustain=0.6, release=0.25, lfo_pitch=0.15, lfo_rate=5.5, glide=0.04, chorus=0.2, echo=0.3,
        reverb=0.3, level=0.3,
    ),
    TOP_FOUR_HOOK, {"duck": 0.3, "pan": 0.15},
    HOUSE_UNDER_LEAD,
    tags=["lead", "sync"],
)


# ======================================================================================
# Beyond: bass music, drum and bass, trance, a game console, and a few wild ones
# ======================================================================================

BEYOND_BASS = "Beyond · bass"
BEYOND_WILD = "Beyond · leads and wild ones"
PUNCHY = game_kit("Punchy")
CLUB = game_kit("Club")
BREAK = game_kit("Break")

HALFTIME = {
    "kick": hits(grid("9.........7.....", "9.....6...7.....", "9.........7.....", "9.....6...7...7.")),
    "snare": hits(grid("........9.......", "........9.......", "........9.......", "........9.....4.")),
    "hat": hits(grid(*["6.4.6.4.6.4.6.4."] * 3, "6.4.6.4.6.4.6545")),
}
HALFTIME_MIX = {"kick": {"level": 0.8}, "snare": {"level": 0.55}, "hat": {"pan": 0.2, "level": 0.6}}
WOBBLE_RIFF = [*note(0, "A2", 110, 12), *note(12, "C3", 100, 4), *note(16, "F2", 110, 16), *note(32, "D2", 110, 12), *note(44, "C2", 100, 4), *note(48, "E2", 110, 16)]


WOBBLE = sound(
    "Growl wobble", "Reese bass",
    osc1_shape="wavetable", wave_table="growl", wave_position=0.05, wave_lfo=0.85, wave_lfo_shape="sine",
    wave_lfo_sync="1/8", osc1_level=0.8, osc2_shape="sine", osc2_level=0.5, osc2_semi=-12, osc2_detune=0,
    cutoff=3000, resonance=0.1, filter_env=0, lfo_sync=0, lfo_filter=0, attack=0.005, decay=0.5, sustain=1.0,
    release=0.1, level=0.27,
)


def wobble(rate: str) -> dict:
    return part(WOBBLE, WOBBLE_RIFF, duck=0.3, wave_lfo_sync=rate)


propose(
    "growl-wobble", BEYOND_BASS, "Growl wobble",
    "A wobble made by the wave, not the filter: a sine bent and driven into a snarl and back on every eighth, "
    "locked to the song, with a sine an octave down. At 140, half time; with the beat it goes to sixteenths for a "
    "bar and to triplets for the last. Listen for whether the growl is nasty enough.",
    ["bass", "wobble", "growl", "dubstep"],
    phrase(
        "Growl wobble", 140, 0.0, 4, CLEAN_MASTER, {"bass": wobble("1/8")},
        drum_parts(PUNCHY, HALFTIME, HALFTIME_MIX), alone=2, key=HOUSE_KEY,
        turns=[(1, {"bass": wobble("1/16")}), (1, {"bass": wobble("1/8T")})],
    ),
    source=WOBBLE["file"],
)

YOI = sound(
    "Yoi bass", "Reese bass",
    osc1_shape="wavetable", wave_table="vowels", wave_position=0.0, wave_lfo=0.95, wave_lfo_shape="saw",
    wave_lfo_sync="1/4", wave_unison=2, wave_detune=12, wave_width=0.3, osc1_level=0.9, osc2_shape="sine",
    osc2_level=0.5, osc2_semi=-12, osc2_detune=0, cutoff=3500, resonance=0.1, filter_env=0, lfo_sync=0, lfo_filter=0,
    attack=0.005, decay=0.5, sustain=1.0, release=0.1, glide=0.06, level=0.3,
)
propose(
    "yoi-bass", BEYOND_BASS, "Yoi bass",
    "A bass that sings yoi on every beat: the wave falls from ee through ah to oo once a beat, locked to the song, "
    "two copies apart and a sine an octave down. A slow riff at 140 that slides between its notes. Listen for the "
    "vowel, and for a click at the start of each yoi.",
    ["bass", "vowels", "dubstep"],
    phrase(
        "Yoi bass", 140, 0.0, 4, CLEAN_MASTER,
        {"bass": part(YOI, [*note(0, "A2", 110, 8), *note(8, "G2", 100, 9), *note(16, "F2", 110, 12), *note(28, "E2", 96, 4), *note(32, "D2", 110, 8), *note(40, "F2", 100, 9), *note(48, "E2", 110, 16)], duck=0.3)},
        drum_parts(PUNCHY, HALFTIME, HALFTIME_MIX), alone=2, key=HOUSE_KEY,
    ),
    source=YOI["file"],
)

SNARL = sound(
    "Snarl bass", "Reese bass",
    osc1_shape="wavetable", wave_table="growl", wave_position=0.1, wave_env=0.7, wave_attack=0.04, wave_decay=0.45,
    wave_sustain=0.2, wave_vel=0.4, wave_unison=2, wave_detune=10, wave_width=0.2, osc1_level=0.8,
    osc2_shape="sine", osc2_level=0.5, osc2_semi=0, osc2_detune=0, cutoff=2200, resonance=0.15, filter_env=1.0,
    filter_decay=0.3, filter_sustain=0.3, lfo_sync=0, lfo_filter=0, attack=0.003, decay=0.4, sustain=0.7,
    release=0.08, glide=0.03, level=0.32,
)
TWO_STEP = {
    "kick": hits(grid("9.........8.....", "9.......8.......", "9.........8.....", "9.......8.....6.")),
    "snare": hits(grid("....8.......8...", "....8.......8...", "....8.......8...", "....8.......8.5.")),
    "hat": hits(grid(*["..7...7...7...7."] * 4)),
    "perc": hits(grid(*["5.3.5.3.5.3.5.35"] * 4)),
}
propose(
    "snarl-bass", BEYOND_BASS, "Snarl bass",
    "A bassline for UK garage and bassline house: each note snarls open in a few hundredths of a second and closes "
    "again, harder notes snarling wider, two copies a little apart. A bouncy line at 132 on a two-step beat. "
    "Listen to the accents.",
    ["bass", "growl", "garage"],
    phrase(
        "Snarl bass", 132, 0.15, 4, CLEAN_MASTER,
        {"bass": part(SNARL, each_bar(
            [("A1", "C2", "E2"), ("F1", "A1", "C2"), ("D2", "F2", "A2"), ("E2", "G#1", "B1")],
            lambda n: line((0, n[0], 120, 2), (3, n[0], 80, 1), (4, n[0], 110, 1), (6, n[1], 96, 2, "slide"), (8, n[2], 104, 2), (11, n[0], 88, 1), (12, n[0], 116, 2), (14, n[1], 92, 2)),
        ), duck=0.4)},
        drum_parts(CLUB, TWO_STEP, {"kick": {"level": 0.75}, "snare": {"level": 0.42}, "hat": {"pan": 0.2, "level": 0.55}, "perc": {"pan": -0.3, "level": 0.3}}),
        alone=2, key=HOUSE_KEY,
    ),
    source=SNARL["file"],
)

DNB_HAT = "8.X.7.X.8.X.7.X."
DNB_BEAT = {
    "kick": hits(grid("9.........8.....", "9.........8.....", "9.........8.....", "9......6..8.....")),
    "snare": hits(grid("....9....3..9...", "....9..3.3..9..4", "....9....3..9...", "....9....3..9.79"), chance={23: 70, 31: 60}),
    "hat": hits(grid(DNB_HAT, DNB_HAT, DNB_HAT, DNB_HAT)),
}
DNB_KEY = {"root": 5, "scale": "minor"}
# The bass line of the game's drum and bass song (tools/make_songs.py).
DNB_LINE = [
    *bar(0, note(0, "F1", 104, 9), note(10, "F1", 96, 6)),
    *bar(1, note(0, "F1", 104, 9), note(10, "F1", 96, 3), note(13, "Ab1", 92, 3)),
    *bar(2, note(0, "Db2", 104, 9), note(10, "Db2", 96, 6)),
    *bar(3, note(0, "Eb2", 104, 9), note(10, "Eb2", 96, 3), note(13, "C2", 92, 3)),
]
ROLLING = sound(
    "Rolling reese", "Reese bass",
    osc1_shape="wavetable", wave_table="comb", wave_position=0.25, wave_lfo=0.35, wave_lfo_shape="sine",
    wave_lfo_sync="2 bars", wave_unison=4, wave_detune=22, wave_width=0.35, osc1_level=0.8, osc2_shape="sine",
    osc2_level=0.55, osc2_semi=0, osc2_detune=0, cutoff=900, resonance=0.2, lfo_sync="1 bar", lfo_filter=0.8,
    level=0.47,
)
DNB_BAND = drum_parts(BREAK, DNB_BEAT, {"kick": {"level": 0.75}, "snare": {"level": 0.5}, "hat": {"pan": 0.25, "level": 0.5}})
propose(
    "rolling-reese", BEYOND_BASS, "Rolling reese",
    "A reese for drum and bass: four saws through a comb that slides slowly, locked to two bars, so the bass rolls "
    "and phases as it is held, and a sine under it. The bass line of the game's drum and bass song at 174. Against "
    "Reese bass, the game's now (A), which that song plays.",
    ["bass", "reese", "unison", "drum and bass"],
    phrase("Rolling reese", 174, 0.0, 4, CLEAN_MASTER, {"bass": part(ROLLING, DNB_LINE, duck=0.4)}, DNB_BAND, alone=2, key=DNB_KEY),
    now=phrase("Rolling reese", 174, 0.0, 4, CLEAN_MASTER, {"bass": part(game("synth", "Reese bass"), DNB_LINE, duck=0.4)}, DNB_BAND, alone=2, key=DNB_KEY),
    source=ROLLING["file"],
)

# --- leads and wild ones ------------------------------------------------------------------------------

TRANCE_LEAD = sound(
    "Supersaw lead", "Bright pluck",
    osc1_shape="wavetable", wave_table="basic", wave_position=0.667, wave_unison=8, wave_detune=35, wave_width=1.0,
    osc1_level=1, osc2_level=0, cutoff=4500, resonance=0.1, filter_env=1.2, filter_decay=0.4, filter_sustain=0.5,
    filter_key=0.3, attack=0.005, decay=0.8, sustain=0.75, release=0.35, glide=0.03, echo=0.3, reverb=0.45, level=0.2,
)
TRANCE_TUNE = [
    *bar(0, line((0, "E5", 110, 3), (3, "A5", 100, 3), (6, "C6", 108, 4), (10, "B5", 96, 2), (12, "A5", 100, 4))),
    *bar(1, line((0, "F5", 110, 3), (3, "A5", 100, 3), (6, "C6", 108, 4), (10, "D6", 96, 2, "slide"), (12, "C6", 100, 4))),
    *bar(2, line((0, "G5", 110, 3), (3, "C6", 100, 3), (6, "E6", 108, 4), (10, "D6", 96, 2), (12, "C6", 100, 4))),
    *bar(3, line((0, "B5", 110, 6), (6, "G5", 100, 2), (8, "B5", 104, 4, "slide"), (12, "D6", 100, 4))),
]
TRANCE_BEAT = {
    "kick": hits(grid(*["9...9...9...9..."] * 4)),
    "clap": hits(grid(*["....8.......8..."] * 4)),
    "open_hat": hits(grid(*["..8...8...8...8."] * 4)),
    "hat": hits(grid(*["5555555555555555"] * 4)),
}
propose(
    "supersaw-lead", BEYOND_WILD, "Supersaw lead",
    "The trance lead: eight saws spread wide and far apart in pitch, a filter that opens on each note, slides on the "
    "tied notes. A tune at 138 over A minor, F, C and G with a rolling bass. Listen to the width alone, then in the mix.",
    ["lead", "supersaw", "unison", "trance"],
    phrase(
        "Supersaw lead", 138, 0.0, 4, CLEAN_MASTER, {"lead": part(TRANCE_LEAD, TRANCE_TUNE, duck=0.3)},
        {
            **drum_parts(CLUB, TRANCE_BEAT, {"kick": {"level": 0.75}, "clap": {"level": 0.28}, "open_hat": {"pan": 0.2, "level": 0.25}, "hat": {"pan": -0.2, "level": 0.35}}),
            "bass": part(game("synth", "Sub bass"), each_bar(["A1", "F1", "C2", "G1"], lambda r: [i for step in (2, 6, 10, 14) for i in note(step, r, 104, 2)]), level=0.3, duck=0.6),
        },
        alone=2, key=HOUSE_KEY,
    ),
    source=TRANCE_LEAD["file"],
)

CHIP_TEMPO = 150
CHIP_KEY = {"root": 9, "scale": "harmonic_minor"}
CHIP_BEAT = {
    "kick": hits(grid("9.....9...9.....", "9.....9...9...9.", "9.....9...9.....", "9.....9...9.9.9.")),
    "snare": hits(grid("....9.......9...", "....9.......9...", "....9.......9...", "....9.......9.99")),
    "hat": hits(grid(*["7.7.7.7.7.7.7.7."] * 4)),
}
CHIP_BAND_DRUMS = drum_parts(PUNCHY, CHIP_BEAT, {"kick": {"level": 0.6}, "snare": {"level": 0.36}, "hat": {"pan": 0.2, "level": 0.5}})


def octave_bounce(root: str) -> list[list[int]]:
    """A bar of sixteenths jumping between a note and its octave, the way a
    game console's bass line does it."""
    up = root[:-1] + str(int(root[-1]) + 1)
    return [i for step in range(16) for i in note(step, root if step % 2 == 0 else up, 100 if step % 4 == 0 else 86, 1)]


CHIP_LINE = each_bar(["A1", "F1", "G1", "E1"], octave_bounce)
CHIP_TUNE = [
    *bar(0, note(0, "A4", 100, 2), note(2, "C5", 100, 2), note(4, "E5", 100, 2), note(6, "A5", 100, 3), note(10, "G5", 100, 2), note(12, "E5", 100, 4)),
    *bar(1, note(0, "F5", 100, 2), note(2, "E5", 100, 2), note(4, "C5", 100, 2), note(6, "A4", 100, 6), note(14, "C5", 100, 2)),
    *bar(2, note(0, "D5", 100, 2), note(2, "E5", 100, 2), note(4, "G5", 100, 2), note(6, "B5", 100, 3), note(10, "A5", 100, 2), note(12, "G5", 100, 4)),
    *bar(3, note(0, "E5", 100, 3), note(4, "G#5", 100, 3), note(8, "B5", 100, 3), note(12, "E6", 100, 4)),
]
CHIP_BASS = sound(
    "Chip bass, stepped", "Pluck bass",
    osc1_shape="wavetable", wave_table="chip", wave_position=0.0, osc1_level=1, osc2_level=0, cutoff=18000,
    resonance=0, filter_env=0, filter_key=0, attack=0.001, decay=0.2, sustain=0.9, release=0.02, vel_tone=0,
    vel_amp=0.3, level=0.42,
)
CHIP_LEAD = sound(
    "Chip lead, duty flip", "Soft lead",
    osc1_shape="wavetable", wave_table="chip", wave_position=0.5, wave_env=0.5, wave_decay=0.18, osc1_level=1,
    osc2_level=0, cutoff=18000, resonance=0, filter_key=0, attack=0.001, decay=0.1, sustain=0.75, release=0.04,
    vel_tone=0, lfo_rate=6, lfo_pitch=0.2, chorus=0, glide=0.02, echo=0.15, reverb=0.15, level=0.12,
)
propose(
    "chip-bass", BEYOND_WILD, "Chip bass, stepped",
    "The triangle bass of an old game console as it really was: a triangle built of sixteen steps, which is what "
    "gives it its buzz. Octaves bouncing in sixteenths at 150. Compare it with the plain triangle of the first "
    "batch's NES bass.",
    ["bass", "chiptune", "chip"],
    phrase("Chip bass, stepped", CHIP_TEMPO, 0.0, 4, CLEAN_MASTER, {"bass": part(CHIP_BASS, CHIP_LINE)}, CHIP_BAND_DRUMS, alone=2, tail=1.5, key=CHIP_KEY),
    source=CHIP_BASS["file"],
)
propose(
    "chip-lead", BEYOND_WILD, "Chip lead, duty flip",
    "A console lead that flips its pulse on every note: each note starts as a thin eighth pulse, goes through a "
    "quarter and lands on a square in about a tenth of a second, the way the old sound chips gave a note its blip. "
    "Vibrato on the long notes. With the stepped bass and a beat.",
    ["lead", "chiptune", "chip"],
    phrase(
        "Chip lead, duty flip", CHIP_TEMPO, 0.0, 4, CLEAN_MASTER, {"lead": part(CHIP_LEAD, CHIP_TUNE)},
        {**CHIP_BAND_DRUMS, "bass": part(CHIP_BASS, CHIP_LINE, level=0.34)}, alone=2, tail=1.5, key=CHIP_KEY,
    ),
    source=CHIP_LEAD["file"],
)

CHOIR = sound(
    "Alien choir", "Warm pad",
    osc1_shape="wavetable", wave_table="vowels", wave_position=0.1, wave_lfo=0.8, wave_lfo_shape="triangle",
    wave_lfo_sync="2 bars", wave_unison=5, wave_detune=16, wave_width=1.0, osc1_level=0.9, osc2_level=0, cutoff=3500,
    filter_env=0, filter_key=0.2, attack=0.35, decay=1.5, sustain=0.9, release=1.5, lfo_pitch=0.15, lfo_rate=5.0,
    lfo_filter=0, chorus=0.4, spread=0.9, reverb=0.6, level=0.22,
)
propose(
    "alien-choir", BEYOND_WILD, "Alien choir",
    "A choir of five voices on every note of the chord, singing every vowel from oo to ee and back every two bars, locked to the song, "
    "with a vibrato: a first try at what N5's Mouth Choir would sing. The vowels sit higher than a person's, so it "
    "sounds small and strange. Over Top four at 122.",
    ["pad", "choir", "vowels", "alien", "house"],
    house("Alien choir", {"keys": part(CHOIR, each_bar(TOP_FOUR, lambda names: chord(0, names, 88, 16, strum=10)), duck=0.3)}, house_drums(level=0.8), tail=4.0),
    source=CHOIR["file"],
)

DROPS = sound(
    "Drops", "Kalimba",
    osc1_shape="wavetable", wave_table="reso", wave_position=0.6, wave_env=-0.6, wave_decay=0.15, wave_vel=0.2,
    osc2_level=0, fm=0, fm_env=0, tine=0, cutoff=9000, filter_key=0, attack=0.001, decay=0.35, sustain=0,
    release=0.3, vel_tone=0.2, echo=0.45, reverb=0.5, level=0.42,
)
DROP_NOTES = ["A4", "C5", "D5", "E5", "G5", "A5", "C6", "D6", "E6"]
propose(
    "drops", BEYOND_WILD, "Drops",
    "Water dripping in a cave: a ringing in the wave that starts on the note and rises a couple of octaves in a "
    "tenth of a second, the way a drop's bubble does, so each note goes bloop. A scatter of notes from the A minor "
    "pentatonic into a long echo, at 110.",
    ["lead", "pluck", "reso", "wild"],
    phrase(
        "Drops", 110, 0.0, 4, CLEAN_MASTER,
        {"lead": part(DROPS, [i for step, which, velocity in [(0, 5, 110), (3, 7, 90), (6, 4, 100), (11, 8, 84), (16, 6, 110), (19, 3, 86), (22, 5, 96), (26, 2, 80), (32, 7, 110), (35, 5, 88), (38, 8, 100), (43, 6, 84), (48, 4, 108), (50, 6, 90), (54, 3, 96), (58, 1, 86), (61, 0, 80)] for i in note(step, DROP_NOTES[which], velocity, 1)], pan=0.1)},
        {**house_drums(game_kit("Deep"), level=0.7, beat={"kick": hits(grid(*["9.......9......."] * 4)), "hat": hits(grid(*["..5...5...5...5."] * 4))}, mix={"kick": {"level": 0.75}, "hat": {"pan": 0.2, "level": 0.5}}), "keys": part(game("synth", "Warm pad"), each_bar(["A3 C4 E4", "F3 A3 C4", "C4 E4 G4", "G3 B3 D4"], lambda n: chord(0, n, 70, 16)), level=0.14)},
        alone=2, tail=4.0, key=HOUSE_KEY,
    ),
    source=DROPS["file"],
)

CRUMBLE = sound(
    "Crumbling arp", "Short pluck",
    osc1_shape="wavetable", wave_table="crush", wave_position=1.0, wave_lfo=-1.0, wave_lfo_shape="saw",
    wave_lfo_sync="1 bar", osc1_level=1, osc2_level=0, cutoff=7000, resonance=0.1, filter_env=1.0,
    filter_decay=0.15, filter_key=0.3, decay=0.35, sustain=0, release=0.2, chorus=0, echo=0.25, reverb=0.2, level=0.22,
)
propose(
    "crumbling-arp", BEYOND_WILD, "Crumbling arp",
    "An arpeggio that falls apart every bar: each bar starts as a clean sine and is ground down, note by note, into "
    "a few coarse steps by the end, locked to the bar, then starts clean again. Sixteenths over Top four at 128.",
    ["lead", "arp", "crush", "wild"],
    house("Crumbling arp", {"lead": part(CRUMBLE, six_step_arp(), duck=0.3, pan=0.1)}, {**house_drums(CLUB, level=0.8), **house_bass_band(0.26)}, tempo=128),
    source=CRUMBLE["file"],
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
        "title": "Wavetable sounds",
        "made_by": "package N6",
        "date": "2026-11-27",
        "about": (
            "Sounds made with the wavetable oscillator of package N3: basses, keys, pads, leads and plucks for lo-fi "
            "and house, and some beyond (bass music, drum and bass, trance, a game console, a few wild ones). What "
            "makes a wavetable come alive is its wave moving while it plays, so each says what moves it and where to "
            "hear it. Where a proposal does the job of a sound the game has, A switches to that sound on the same "
            "phrase, at the same loudness to the ear. Kept ones go into patches/ later."
        ),
        "items": ITEMS,
    }
    (HERE / "batch.json").write_text(json.dumps(batch, indent=2, ensure_ascii=False) + "\n")
    print(f"wrote {len(ITEMS)} proposals: {len(NEW_PATCHES)} patches, {len(SONGS)} songs")


if __name__ == "__main__":
    write()
