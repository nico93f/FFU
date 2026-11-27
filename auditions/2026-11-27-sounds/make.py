#!/usr/bin/env python3
"""The first batch of sounds for the listening page: proposals for lo-fi and
house (basses, keys, chords, leads, pads, plucks, drum kits), better takes on
what package B of iteration 5 found weakest, and a few wild ones. Each is
played in a short phrase that fits it.

This script writes everything the batch is made from, next to it:

    patches/<kind>/<name>.json   each new sound, in the game's patch format
    kits/<name>.json             each new kit, in the game's kit format
    songs/<id>.json              the phrase that shows a proposal off
    songs/<id>.now.json          the same phrase with what the game has now
    batch.json                   the batch, for the listening page

and the audio is made from the songs with

    auditions/2026-11-27-sounds/make.py
    tools/audition.sh --render 2026-11-27-sounds

A patch here starts from the game's closest sound ("base") and says what it
changes, so what is new is easy to see. A phrase is usually the proposal on
its own for a bar or two, then the same from the top with a quiet band of
the game's own sounds (the drums, the chords or the bass), so it is heard
both bare and in a mix. Nothing here touches the game: a kept proposal is
copied into patches/ or kits/ by whoever picks it up.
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

# The master sections of the game's lo-fi and house songs (tools/make_cartridges.py).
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
NEW_KITS: dict[str, dict] = {}


def slug(name: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-")


def sound(kind: str, name: str, base: str, **changes) -> dict:
    """A new patch: the game's patch `base` of the same kind, with changes."""
    params = dict(LIBRARY[(kind, base)]["params"])
    for param, value in changes.items():
        assert param in params, f"{name}: {kind} has no parameter {param}"
        params[param] = value
    patch = {"name": name, "for": kind, "params": params, "base": base, "file": f"patches/{kind}/{slug(name)}.json"}
    # The kept ones went into the game under these names (package A of
    # iteration 6), so a name may be the game's now: it was this one first.
    assert (kind, name) not in LIBRARY or name in ADOPTED, f"{name} is already the name of one of the game's sounds"
    NEW_PATCHES[(kind, name)] = patch
    return patch


def game(kind: str, name: str) -> dict:
    """One of the game's own patches, as it is."""
    found = LIBRARY[(kind, name)]
    return {"name": found["name"], "for": kind, "params": dict(found["params"]), "file": None}


def kit(name: str, patches_by_drum: dict[str, dict], base: str) -> dict:
    """A new kit: the game's kit `base`, with some drums changed."""
    every = {drum: game(drum, KITS[base][drum]) for drum in DRUMS}
    every.update(patches_by_drum)
    made = {"name": name, "patches": every, "file": f"kits/{slug(name)}.json", "base": base}
    NEW_KITS[name] = made
    return made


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
    """make(bar, thing) for each bar's thing, moved into that bar."""
    return [item for number, thing in enumerate(per_bar) for item in bar(number, make(thing))]


def octave(notes: list[list[int]], by: int) -> list[list[int]]:
    return [[item[0], item[1] + 12 * by, *item[2:]] for item in notes]


def tied(notes: list[list[int]]) -> list[list[int]]:
    """A line of single notes played legato: a note that ends where the next
    begins is held one step into it, which is what makes a synth with glide
    slide from one to the other instead of starting the next afresh. Not
    across a bar line: the first note of a bar is struck again, or a whole
    loop would be one long note sliding about."""
    line = sorted(notes)
    out = []
    for index, item in enumerate(line):
        item = list(item)
        follows = index + 1 < len(line) and item[0] + item[3] == line[index + 1][0]
        if follows and line[index + 1][0] % STEPS != 0:
            item[3] += 1
        out.append(item)
    return out


# --- songs ------------------------------------------------------------------------


def part(patch: dict, notes: list, **mix) -> dict:
    """A track: a sound, where it sits in the mix, and its notes."""
    params = {**SONG_OWNED, **patch["params"]}
    for param, value in mix.items():
        assert param in params, f"{patch['name']}: no parameter {param}"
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
    extra: dict | None = None,
) -> dict:
    """A song that shows `lead` off: alone for `alone` bars, then from the
    top again for `together` bars (twice the phrase, or four bars at least)
    with `band` joining in."""
    band = band or {}
    together = together if together is not None else max(4, bars)
    song = {
        "format": 1,
        "name": name,
        "tempo": tempo,
        "swing": swing,
        "length": bars * STEPS,
        "key": {"root": 0, "scale": "major"},
        "params": {**master, **(extra or {})},
        "audition": {"tail": tail, "seed": seed},
    }
    tracks = [track_entry(track, entry) for track, entry in lead.items()]
    if band and alone:
        tracks += [track_entry(track, entry, muted=True) for track, entry in band.items()]
        song["sections"] = [{"bars": alone}, {"bars": together, "tracks": [track_entry(track, entry) for track, entry in band.items()]}]
    else:
        tracks += [track_entry(track, entry) for track, entry in band.items()]
        song["audition"]["bars"] = together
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
    kind: str = "sound",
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
            "kind": kind,
            "title": title,
            "about": about,
            "audio": audio,
            "pictures": [],
            "source": source or f"songs/{item_id}.json",
            "replaces": replaces,
            "tags": tags,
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


def lofi_drums(kit_: dict = DUSTY, level: float = 1.0, beat: dict | None = None, mix: dict | None = None) -> dict:
    mix = {drum: dict(values) for drum, values in (mix or LOFI_BEAT_MIX).items()}
    for drum, values in mix.items():
        if "level" in values:
            values["level"] = round(values["level"] * level, 3)
    return drum_parts(kit_, beat or LOFI_BEAT, mix)


# Rootless voicings round middle C, each moving as little as it can.
SUNDAY = ["F3 A3 C4 E4", "F3 A3 B3 E4", "E3 G3 B3 D4", "E3 G3 B3 C4"]
SUNDAY_WIDE = ["F3 C4 E4 A4", "F3 B3 E4 A4", "E3 B3 D4 G4", "E3 G3 C4 E4"]
SUNDAY_ROOTS = ["D2", "G1", "C2", "A1"]


def sunday_comp(voicings=SUNDAY, velocity: int = 86, strum: int = 5) -> list[list[int]]:
    """The chords in a lazy comp: on the one, a soft touch on the and of two,
    again on three and a half."""
    return each_bar(
        voicings,
        lambda names: chord(0, names, velocity, 6, strum=strum, top=4)
        + chord(6, names, velocity - 30, 2, strum=strum, chance=80)
        + chord(10, names, velocity - 8, 5, strum=strum, top=4),
    )


def sunday_held(voicings=SUNDAY, velocity: int = 80) -> list[list[int]]:
    return each_bar(voicings, lambda names: chord(0, names, velocity, 16, strum=8, top=4))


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


def lofi(name, lead, band, bars=4, alone=2, together=None, tail=2.5, extra=None, tempo=LOFI_TEMPO, swing=LOFI_SWING):
    return phrase(name, tempo, swing, bars, LOFI_MASTER, lead, band, alone, together, tail, extra=extra)


def lofi_keys_item(item_id, title, about, patch, notes, mix, now_patch=None, replaces=None, tags=(), tail=3.0):
    band = {**lofi_drums(level=0.8), **lofi_bass_band()}
    song = lofi(title, {"keys": part(patch, notes, **mix)}, band, tail=tail)
    now = lofi(title, {"keys": part(now_patch, notes, **mix)}, band, tail=tail) if now_patch else None
    propose(item_id, "Lo-fi · keys and pads", title, about, ["lofi", "keys", *tags], song, now, source=patch["file"], replaces=replaces)


def lofi_bass_item(item_id, title, about, patch, notes, mix, now_patch=None, replaces=None, tags=()):
    band = {**lofi_drums(level=0.8), **lofi_keys_band(0.17)}
    song = lofi(title, {"bass": part(patch, notes, **mix)}, band)
    now = lofi(title, {"bass": part(now_patch, notes, **{**mix, "level": now_patch["params"]["level"]})}, band) if now_patch else None
    propose(item_id, "Lo-fi · bass", title, about, ["lofi", "bass", *tags], song, now, source=patch["file"], replaces=replaces)


def lofi_lead_item(item_id, title, about, patch, notes, mix, now_patch=None, now_mix=None, replaces=None, tags=(), alone=2, tail=3.0):
    band = {**lofi_drums(level=0.75), **lofi_keys_band(0.15), **lofi_bass_band(0.22)}
    song = lofi(title, {"lead": part(patch, notes, **mix)}, band, alone=alone, tail=tail)
    now = lofi(title, {"lead": part(now_patch, notes, **(now_mix or mix))}, band, alone=alone, tail=tail) if now_patch else None
    propose(item_id, "Lo-fi · leads", title, about, ["lofi", "lead", *tags], song, now, source=patch["file"], replaces=replaces)


# --- lo-fi keys and pads ----------------------------------------------------------------

lofi_keys_item(
    "suitcase-rhodes", "Suitcase Rhodes",
    "An electric piano that pans from side to side as the old suitcase amps did, mellow when touched and barking a "
    "little when hit. Listen to the soft restrikes against the full chords, and whether the movement is too much. "
    "A plays Dusty keys, the game's lo-fi electric piano, on the same chords.",
    sound(
        "synth", "Suitcase Rhodes", "Dusty keys",
        fm=1.8, fm_env=0.8, fm_decay=1.1, tine=0.32, tine_semi=31, tine_decay=0.35, cutoff=3400, filter_key=0.5,
        vel_tone=0.8, decay=4.0, sustain=0.2, release=0.5, lfo_rate=4.2, lfo_pan=0.55, lfo_amp=0.1, spread=0.5,
        chorus=0.2, level=0.3,
    ),
    sunday_comp(), {"duck": 0.2},
    now_patch=game("synth", "Dusty keys"), tags=["rhodes", "electric piano"],
)

lofi_keys_item(
    "felt-piano", "Felt piano",
    "A soft upright with felt on the hammers: a dull thump at the front, the strings beating a little, nothing "
    "bright. For slow chords. Does it read as a piano, or as a synth trying to be one?",
    sound(
        "synth", "Felt piano", "Felt keys",
        osc1_shape=1, osc1_level=0.85, osc2_shape=2, osc2_level=0.22, osc2_semi=0, osc2_detune=4, fm=0.4, fm_env=1,
        fm_decay=0.15, noise=0.025, tine=0.18, tine_semi=12, tine_decay=0.4, cutoff=520, resonance=0.05,
        filter_env=2.4, filter_attack=0.001, filter_decay=0.3, filter_sustain=0.15, filter_release=0.4,
        filter_key=0.8, attack=0.004, decay=3.6, sustain=0.0, release=0.35, vel_tone=0.7, lfo_amp=0, lfo_pan=0.1,
        spread=0.6, chorus=0.15, level=0.3, reverb=0.5,
    ),
    each_bar(SUNDAY_WIDE, lambda names: chord(0, names, 84, 8, strum=10, top=6) + chord(8, names, 64, 7, strum=6, chance=75)),
    {"duck": 0.15},
    tags=["piano"],
)

lofi_keys_item(
    "wurly", "Wurly",
    "A Wurlitzer-like electric piano: reedy and nasal, a bark on the hard notes and the amp's tremolo wobbling the "
    "level. Rawer than the Rhodes sounds.",
    sound(
        "synth", "Wurly", "Felt keys",
        osc1_shape=1, osc1_level=1, osc2_shape=0, osc2_level=0, osc2_semi=0, osc2_detune=0, fm=2.2, fm_env=0.6,
        fm_decay=0.5, tine=0.15, tine_semi=24, tine_decay=0.2, cutoff=2400, filter_key=0.5, vel_tone=0.75,
        decay=2.2, sustain=0.15, release=0.3, lfo_rate=5.6, lfo_amp=0.3, lfo_pan=0, spread=0.4, chorus=0.0,
        level=0.24,
    ),
    sunday_comp(velocity=92, strum=3), {"duck": 0.2},
    tags=["electric piano"],
)

lofi_keys_item(
    "tape-organ", "Tape organ",
    "A small drawbar organ: the note, its octave and a click of the third harmonic on every key, a slow wobble in "
    "pitch and place. Held chords, as on an old soul record.",
    sound(
        "synth", "Tape organ", "House organ",
        osc1_level=0.85, osc2_level=0.45, osc2_semi=12, fm=0.3, fm_env=0, fm_decay=1, tine=0.28, tine_semi=19,
        tine_decay=0.25, cutoff=2300, filter_env=0, filter_key=0.5, attack=0.006, decay=0.3, sustain=0.85,
        release=0.09, vel_tone=0.2, lfo_shape=0, lfo_rate=6.2, lfo_pitch=0.09, lfo_pan=0.3, spread=0.5,
        chorus=0.5, chorus_rate=0.8, level=0.13, reverb=0.35,
    ),
    each_bar(SUNDAY, lambda names: chord(0, names, 84, 7, strum=4) + chord(8, names, 76, 7, strum=4)),
    {"duck": 0.2},
    tags=["organ"],
)

lofi_keys_item(
    "dusk-pad", "Dusk pad",
    "A slow, warm pad: two waves a little out of tune, a filter that opens over a second and breathes over four "
    "bars, wide chorus. Something to sit under a lo-fi loop. Listen for whether it is too dark. A is Warm pad, "
    "the game's pad, at the same level.",
    sound(
        "synth", "Dusk pad", "Warm pad",
        osc1_shape=1, osc1_level=0.7, osc2_shape=2, osc2_level=0.32, osc2_semi=0, osc2_detune=14, cutoff=650,
        resonance=0.12, filter_env=1.4, filter_attack=1.4, filter_decay=3.0, filter_sustain=0.45,
        filter_release=2.0, filter_key=0.3, attack=0.9, decay=2.0, sustain=0.85, release=2.2, lfo_shape=1,
        lfo_sync=1, lfo_filter=0.5, chorus=0.7, chorus_rate=0.35, spread=0.9, level=0.42, reverb=0.6,
    ),
    sunday_held(), {"duck": 0.3, "level": 0.28},
    now_patch=game("synth", "Warm pad"), tags=["pad"], tail=4.0,
)

lofi_keys_item(
    "soft-pluck", "Soft pluck",
    "A picked string, warm and short, for broken chords: closer to a nylon guitar than to a synth pluck, though "
    "not quite either. Played as an arpeggio over the changes.",
    sound(
        "synth", "Soft pluck", "Short pluck",
        osc1_shape=2, osc1_level=0.6, osc2_shape=1, osc2_level=0.3, osc2_semi=12, osc2_detune=0, cutoff=380,
        resonance=0.1, filter_env=3.2, filter_decay=0.12, filter_sustain=0.1, filter_release=0.3, filter_key=0.7,
        tine=0.15, tine_semi=12, tine_decay=0.05, attack=0.002, decay=1.1, sustain=0.0, release=0.35, vel_tone=0.6,
        chorus=0.2, level=0.42, reverb=0.3,
    ),
    octave(sunday_arp(chance=90, length=3), -1), {"duck": 0.2, "pan": -0.1},
    tags=["pluck", "guitar"],
)

lofi_keys_item(
    "music-box", "Music box",
    "A music box for intros and breaks: a high, glassy tine, a metal strike at the front, a long ring. Played up "
    "high, the chords broken into a little tune.",
    sound(
        "synth", "Music box", "Kalimba",
        osc1_shape=0, osc2_shape=0, osc2_level=0, osc2_semi=22, osc2_detune=-31, fm=1.2, fm_env=1, fm_decay=0.08,
        tine=0.55, tine_semi=24, tine_decay=1.4, cutoff=9000, filter_key=0.2, attack=0.001, decay=2.2, sustain=0,
        release=0.9, vel_tone=0.5, chorus=0.1, level=0.15, reverb=0.5, echo=0.2,
    ),
    octave(sunday_arp(chance=80, length=3), 1), {"duck": 0.1, "pan": 0.1},
    tags=["bell"],
)

# --- lo-fi bass -----------------------------------------------------------------------------

WALKING = sunday_bass()

lofi_bass_item(
    "thumb-upright", "Thumb upright",
    "A round upright-ish bass: a soft thump and growl at the start of each note that fades into a plain round tone. "
    "Compare it with Mellow bass, the game's lo-fi bass now (A).",
    sound(
        "synth", "Thumb upright", "Mellow bass",
        osc1_shape=0, osc1_level=1, osc2_shape=1, osc2_level=0.45, osc2_semi=12, osc2_detune=0, fm=1.2, fm_env=1,
        fm_decay=0.12, cutoff=900, resonance=0.05, filter_env=1.5, filter_decay=0.15, filter_key=0.3,
        attack=0.006, decay=1.1, sustain=0.25, release=0.15, vel_tone=0.5, level=0.38,
    ),
    WALKING, {"duck": 0.3},
    now_patch=game("synth", "Mellow bass"), replaces="patches/synth/mellow-bass.json", tags=["upright"],
)

lofi_bass_item(
    "felt-sub", "Felt sub",
    "A deep round bass for long notes, with a little of its own overtones mixed in so it is still heard on small "
    "speakers. For the slow lines (Deep sigh).",
    sound(
        "synth", "Felt sub", "Sub bass",
        osc1_shape=0, osc2_shape=0, osc2_level=0.18, osc2_semi=12, fm=0.9, fm_env=0.3, fm_decay=0.4, cutoff=650,
        filter_env=0.4, attack=0.012, decay=0.9, sustain=0.7, release=0.14, level=0.34,
    ),
    each_bar(
        [("D2", "A1", "C2"), ("G1", "D2", "F2"), ("C2", "G1", "B1"), ("A1", "E2", "G1")],
        lambda names: note(0, names[0], 100, 8) + note(10, names[1], 82, 3) + note(13, names[2], 74, 3),
    ),
    {"duck": 0.3},
    tags=["sub"],
)

lofi_bass_item(
    "fingered-bass", "Fingered electric bass",
    "An electric bass played with the fingers: a short bright pluck that settles quickly, and slides on the tied "
    "notes. A funkier line over the same changes.",
    sound(
        "synth", "Fingered electric bass", "Mellow bass",
        osc1_shape=2, osc1_level=0.7, osc2_shape=0, osc2_level=0.6, osc2_semi=0, fm=0, fm_env=0, cutoff=380,
        resonance=0.15, filter_env=2.0, filter_decay=0.18, filter_sustain=0.25, filter_key=0.2, attack=0.003,
        decay=0.7, sustain=0.5, release=0.1, vel_tone=0.6, glide=0.04, level=0.3,
    ),
    tied([
        *bar(0, note(0, "D2", 104, 3), note(3, "D3", 70, 1), note(6, "A1", 90, 2), note(8, "C2", 84, 2), note(10, "D2", 96, 3), note(14, "F2", 80, 2)),
        *bar(1, note(0, "G1", 104, 3), note(3, "G2", 70, 1), note(6, "D2", 90, 2), note(8, "F2", 84, 2), note(10, "G1", 96, 3), note(14, "B1", 84, 2)),
        *bar(2, note(0, "C2", 104, 3), note(3, "C3", 70, 1), note(6, "G1", 90, 2), note(8, "B1", 84, 2), note(10, "C2", 96, 3), note(13, "E2", 78, 3)),
        *bar(3, note(0, "A1", 104, 3), note(3, "A2", 70, 1), note(6, "E2", 90, 2), note(8, "G2", 84, 2), note(10, "A1", 96, 2), note(12, "C2", 80, 2), note(14, "C#2", 86, 2)),
    ]),
    {"duck": 0.3},
    tags=["electric bass", "glide"],
)

lofi_bass_item(
    "sliding-808", "Sliding 808",
    "A long, dark 808 bass that slides down into the next note, as in lo-fi hip hop: one held note per chord, "
    "tied into the next so it glides. Gritty but round.",
    sound(
        "synth", "Sliding 808", "Sub bass",
        osc1_shape=0, osc2_shape=0, osc2_level=0.0, osc2_semi=0, fm=0.8, fm_env=0.6, fm_decay=0.15, cutoff=900,
        filter_env=0, attack=0.004, decay=3.5, sustain=0.0, release=0.25, glide=0.1, level=0.55,
    ),
    # Each held note overlaps the next by a step, so it slides there while
    # it is still loud; the rest are struck again.
    [
        *note(0, "D2", 110, 7), *note(6, "A1", 96, 3), *note(10, "D2", 100, 5),
        *note(16, "G1", 110, 7), *note(22, "G2", 92, 3), *note(26, "G1", 100, 5),
        *note(32, "C2", 110, 7), *note(38, "G1", 96, 3), *note(42, "C2", 100, 5),
        *note(48, "A1", 110, 7), *note(54, "E2", 92, 3), *note(58, "A1", 100, 3), *note(61, "C2", 90, 3),
    ],
    {"duck": 0.2},
    tags=["808", "glide"],
)

# --- lo-fi leads -----------------------------------------------------------------------------

lofi_lead_item(
    "kalimba", "Kalimba, again",
    "The thumb piano B guessed at, made again: the metal overtone that rings above the note now lasts long enough "
    "to be heard, and a short tick of high partials marks the thumb. Press A to hear the one the game has now.",
    sound(
        "synth", "Kalimba, again", "Kalimba",
        osc2_semi=41, osc2_detune=0, fm=1.5, fm_env=1, fm_decay=0.012, tine=0.45, tine_semi=29, tine_decay=0.18,
        cutoff=7000, decay=1.6, release=0.8, vel_tone=0.5, chorus=0.1, level=0.18,
    ),
    sunday_arp(), {"duck": 0.2, "pan": 0.2},
    now_patch=game("synth", "Kalimba"), now_mix={"duck": 0.2, "pan": 0.2}, replaces="patches/synth/kalimba.json",
    tags=["kalimba"],
)

lofi_lead_item(
    "vibes", "Motor vibes",
    "A vibraphone with its motor on: the bar's bright partial two octaves up, a soft mallet tick, a long ring and "
    "a deep tremolo that also moves a little across the stereo field. Against Late vibes, the game's now (A).",
    sound(
        "synth", "Motor vibes", "Late vibes",
        osc2_level=0, osc2_semi=40, fm=0.6, fm_env=1, fm_decay=0.03, tine=0.6, tine_semi=24, tine_decay=0.6,
        decay=4.0, release=1.5, vel_tone=0.55, lfo_rate=5.2, lfo_amp=0.45, lfo_pan=0.15, spread=0.4, level=0.2,
    ),
    each_bar(
        [["A4", "C5", "E5", "F5"], ["G4", "B4", "E5", "F5"], ["G4", "B4", "D5", "E5"], ["A4", "C5", "E5", "G5"]],
        lambda tones: [i for step, which, vel in [(0, 0, 88), (3, 1, 70), (6, 2, 80), (8, 3, 86), (11, 2, 66), (14, 1, 74)] for i in note(step, tones[which], vel, 3, 100 if step in (0, 8) else 85)],
    ),
    {"duck": 0.15, "pan": 0.15},
    now_patch=game("synth", "Late vibes"), replaces="patches/synth/late-vibes.json", tags=["vibraphone"],
)

lofi_lead_item(
    "flute", "Flute, with breath",
    "A flute made again: almost a pure tone, a breath that follows the note through a resonant filter, a little "
    "chiff at the start and a vibrato in both pitch and level. Against Breathy flute, the game's now (A).",
    sound(
        "synth", "Flute, with breath", "Breathy flute",
        osc1_shape=0, osc2_shape=0, osc2_level=0.1, osc2_semi=12, fm=0.25, fm_env=0, noise=0.22, cutoff=1800,
        resonance=0.35, filter_env=1.0, filter_decay=0.08, filter_key=1.0, attack=0.07, decay=0.5, sustain=0.85,
        release=0.18, vel_tone=0.3, lfo_rate=5.2, lfo_pitch=0.18, lfo_amp=0.08, glide=0.05, level=0.115,
        reverb=0.45,
    ),
    SLEEPY_TUNE, {"duck": 0.15, "pan": 0.1},
    now_patch=game("synth", "Breathy flute"), now_mix={"duck": 0.15, "pan": 0.1},
    replaces="patches/synth/breathy-flute.json", tags=["flute"],
)

lofi_lead_item(
    "warped-lead", "Warped cassette lead",
    "A soft square lead whose pitch wanders as if the tape were stretched: a random, slow drift rather than a "
    "vibrato. A lo-fi lead with character, for a short tune.",
    sound(
        "synth", "Warped cassette lead", "Soft lead",
        osc1_shape=3, osc1_level=0.6, osc2_shape=1, osc2_level=0.4, osc2_semi=0, cutoff=1500, resonance=0.1,
        filter_key=0.5, attack=0.015, decay=0.8, sustain=0.7, release=0.3, lfo_shape=4, lfo_rate=2.6,
        lfo_pitch=0.22, chorus=0.3, glide=0.03, level=0.14, reverb=0.4, echo=0.25,
    ),
    SLEEPY_TUNE, {"duck": 0.15, "pan": -0.1},
    tags=["square"],
)

# --- lo-fi drums ------------------------------------------------------------------------------

LOFI_RIDE = sound("cymbal", "Lo-fi ride", "Dusty ride", decay=2.4, tone=3400, high_cut=7500, metal=0.9, level=0.27, vel_amp=0.8)
VINYL = kit(
    "Vinyl",
    {
        "kick": sound("kick", "Vinyl kick", "Dusty kick", pitch=62, sweep=16, sweep_time=0.12, attack=0.004, decay=0.36, drive=0.5, click=0.15, tone=1900, level=0.95),
        "snare": sound("snare", "Vinyl snare", "Dusty snare", pitch=180, sweep=5, sweep_time=0.05, body=0.42, body_decay=0.14, noise=0.95, noise_decay=0.26, noise_low=900, noise_high=6200, reverb=0.25, level=0.9),
        "hat": sound("hat", "Vinyl hat", "Soft hat", decay=0.09, tone=4200, high_cut=6800, metal=0.2, level=0.9),
        "open_hat": sound("open_hat", "Vinyl open hat", "Dusty open hat", decay=0.45, tone=4200, high_cut=7000, metal=0.2),
        "perc": sound("perc", "Dark shaker", "Shaker", noise_low=3000, noise_high=7000, noise_decay=0.09),
        "cymbal": LOFI_RIDE,
    },
    "Dusty",
)

VINYL_BEAT = {
    **LOFI_BEAT,
    "perc": hits(grid(*["3121312131213121"] * 4), chance={5: 70, 13: 70, 21: 70, 29: 70, 37: 70, 45: 70, 53: 70, 61: 70}),
}
VINYL_MIX = {**LOFI_BEAT_MIX, "kick": {"level": 0.8}, "snare": {"offset": 0.06, "level": 0.7}, "hat": {"pan": 0.25, "level": 0.8}, "perc": {"pan": -0.35, "level": 0.5}}
propose(
    "vinyl-kit", "Lo-fi · drums", "Vinyl kit",
    "A darker, dustier lo-fi kit: a kick that thuds rather than clicks, a papery snare, soft ticking hats and a "
    "shaker. The same beat on the game's Dusty kit is the other side (A).",
    ["lofi", "drums", "kit"],
    lofi("Vinyl kit", drum_parts(VINYL, VINYL_BEAT, VINYL_MIX), None, alone=0, together=4),
    now=lofi("Vinyl kit", drum_parts(DUSTY, VINYL_BEAT, VINYL_MIX), None, alone=0, together=4),
    kind="kit", source=VINYL["file"],
)

BRUSHES = kit(
    "Brushes",
    {
        "kick": sound("kick", "Feather kick", "Dusty kick", pitch=64, sweep=10, sweep_time=0.04, attack=0.006, decay=0.32, drive=0.3, click=0.08, tone=1500, level=1.0),
        "snare": sound("snare", "Brush swish", "Brushed snare", pitch=220, body=0.15, body_decay=0.08, noise=1, noise_decay=0.45, noise_low=1500, noise_high=6000, level=0.75, vel_amp=0.9),
        "clap": sound("clap", "Brush slap", "Dusty clap", tone=1500, sharp=0.2, bursts=2, spread=0.006, decay=0.12, level=0.3),
        "hat": sound("hat", "Hat foot", "Soft hat", decay=0.05, tone=3000, high_cut=6000, metal=0.4, level=0.7),
        "cymbal": sound("cymbal", "Jazz ride", "Ride", decay=2.8, tone=3800, high_cut=9000, metal=0.95, level=0.36, vel_amp=0.85),
    },
    "Tape",
)
BRUSH_BEAT = {
    "kick": hits(grid(*["5.........4....."] * 3, "5.........4...3."), chance={10: 70, 26: 70, 42: 70}),
    # The swish on every beat, the slap on two and four.
    "snare": hits(grid(*["5...5...5...5..."] * 4), nudge={}),
    "clap": hits(grid(*["....7.......7..."] * 4)),
    "hat": hits(grid(*["....5.......5..."] * 4)),
    "cymbal": hits(grid(*["7...6..47...6..4"] * 4), nudge={step: -40 for step in range(64) if step % 8 == 7}, chance={15: 85, 47: 85}),
}
propose(
    "brush-kit", "Lo-fi · drums", "Brushes",
    "Jazz brushes for the slow tunes: a long swish on every beat, a slap on two and four, the hat's foot and a "
    "dark ride with the skip note on the triplet. Against the Tape kit on the same beat (A).",
    ["lofi", "drums", "kit", "jazz"],
    phrase("Brushes", 88, 0.62, 4, LOFI_MASTER, drum_parts(BRUSHES, BRUSH_BEAT, {"snare": {"pan": -0.1}, "cymbal": {"pan": 0.2}, "hat": {"pan": 0.15}}), None, alone=0, together=4),
    now=phrase("Brushes", 88, 0.62, 4, LOFI_MASTER, drum_parts(game_kit("Tape"), BRUSH_BEAT, {"snare": {"pan": -0.1}, "cymbal": {"pan": 0.2}, "hat": {"pan": 0.15}}), None, alone=0, together=4),
    kind="kit", source=BRUSHES["file"],
)

LOFI_RIDE_BEAT = {
    "kick": hits(grid("7...2.....5.2...", "7...2.....5...4.", "7...2.....5.2...", "7...2.....5...4."), chance={4: 70, 12: 60, 36: 70}),
    "snare": hits(grid(*["....7.......7..."] * 4)),
    "hat": hits(grid(*["....6.......6..."] * 4)),
    "cymbal": hits(grid(*["7...6..47...6..4"] * 4), nudge={step: -40 for step in range(64) if step % 8 == 7}, chance={15: 80, 31: 80, 47: 80}),
}
LOFI_RIDE_MIX = {"kick": {"level": 0.7}, "snare": {"level": 0.7, "offset": 0.04}, "hat": {"pan": 0.15, "level": 0.9}, "cymbal": {"pan": -0.2}}
DUSTY_RIDE_KIT = {"name": "Dusty with the rim", "patches": {**DUSTY["patches"], "snare": game("snare", "Rim")}}
propose(
    "lofi-ride", "Lo-fi · drums", "Lo-fi ride",
    "The ride, made again for lo-fi: darker and longer, more metal than hiss, softer on the skip notes. A coffee "
    "shop beat with a cross-stick. Against the Dusty ride on the same beat (A).",
    ["lofi", "drums", "ride"],
    lofi("Lo-fi ride", drum_parts({"patches": {**DUSTY_RIDE_KIT["patches"], "cymbal": LOFI_RIDE}}, LOFI_RIDE_BEAT, LOFI_RIDE_MIX), None, alone=0, together=4, tempo=78, swing=0.6),
    now=lofi("Lo-fi ride", drum_parts(DUSTY_RIDE_KIT, LOFI_RIDE_BEAT, LOFI_RIDE_MIX), None, alone=0, together=4, tempo=78, swing=0.6),
    kind="kit", source=LOFI_RIDE["file"], replaces="patches/cymbal/dusty-ride.json",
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
    for drum, values in mix.items():
        values["level"] = round(values["level"] * level, 3)
    return drum_parts(kit_, beat or HOUSE_BEAT, mix)


TOP_FOUR = ["G3 B3 C4 E4", "G3 A3 C4 E4", "F3 A3 C4 E4", "E3 A3 B3 D4"]
TOP_FOUR_ROOTS = ["A1", "F1", "D2", "G1"]


def house_offbeat_chords(voicings=TOP_FOUR, velocity: int = 92) -> list[list[int]]:
    return each_bar(voicings, lambda names: [i for step, v in [(2, velocity), (6, velocity - 10), (10, velocity - 4), (14, velocity - 14)] for i in chord(step, names, v, 1, top=3)])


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


def house_keys_band(level: float = 0.11) -> dict:
    return {"keys": part(game("synth", "Velvet keys"), house_rhodes(), level=level, duck=0.3, pan=-0.1)}


def house_bass_band(level: float = 0.3) -> dict:
    return {"bass": part(game("synth", "Sub bass"), house_bass(), level=level, duck=0.6)}


def house(name, lead, band, bars=4, alone=2, together=None, tail=2.5, extra=None, tempo=HOUSE_TEMPO, swing=0.0, master=HOUSE_MASTER):
    song = phrase(name, tempo, swing, bars, master, lead, band, alone, together, tail, extra=extra)
    song["key"] = HOUSE_KEY
    return song


def house_item(item_id, group, title, about, track, patch, notes, mix, band, now_patch=None, now_mix=None, replaces=None, tags=(), alone=2, tail=2.5, extra=None):
    song = house(title, {track: part(patch, notes, **mix)}, band, alone=alone, tail=tail, extra=extra)
    now = house(title, {track: part(now_patch, notes, **(now_mix or mix))}, band, alone=alone, tail=tail, extra=extra) if now_patch else None
    propose(item_id, group, title, about, ["house", *tags], song, now, source=patch["file"], replaces=replaces)


# --- the house low end ---------------------------------------------------------------------

LIGHT_KICK = sound("kick", "Deep kick, lighter", "Deep kick", pitch=58, sweep=22, sweep_time=0.035, decay=0.26, drive=0.35, click=0.3, tone=6000)
LIGHT_SUB = sound(
    "synth", "Round sub, lighter", "Sub bass",
    osc1_level=0.6, osc2_shape=1, osc2_level=0.7, osc2_semi=12, fm=1.1, cutoff=700, level=0.34,
)
LIGHT_DEEP = kit("Deep, lighter", {"kick": LIGHT_KICK}, "Deep")

propose(
    "house-low-end", "House · the low end", "The low end, lighter",
    "Package B wondered whether the house low end is too heavy: more than half of it was under 60 Hz. Here the "
    "kick is shorter and a little higher, and the sub bass leans on its octave, so the bottom is tighter and the "
    "bass line is heard on small speakers. A plays the game's Deep kick and Sub bass on the same groove.",
    ["house", "drums", "bass", "kick", "sub"],
    house("The low end, lighter", {**house_drums(LIGHT_DEEP), "bass": part(LIGHT_SUB, house_bass(), duck=0.6)}, house_keys_band(), alone=0, together=4),
    now=house("The low end, lighter", {**house_drums(DEEP), "bass": part(game("synth", "Sub bass"), house_bass(), duck=0.6, level=0.3)}, house_keys_band(), alone=0, together=4),
    kind="kit", source=LIGHT_DEEP["file"], replaces="kits/deep.json",
)

propose(
    "light-kick", "House · the low end", "Deep kick, lighter",
    "The kick alone from the item before, on the game's Deep kit otherwise, under the game's Sub bass: shorter, "
    "a little higher, less boom. A is the Deep kick as it is.",
    ["house", "drums", "kick"],
    house("Deep kick, lighter", house_drums(LIGHT_DEEP), house_bass_band(), alone=2, together=4),
    now=house("Deep kick, lighter", house_drums(DEEP), house_bass_band(), alone=2, together=4),
    kind="sound", source=LIGHT_KICK["file"], replaces="patches/kick/deep-kick.json",
)

house_item(
    "light-sub", "House · the low end", "Round sub, lighter",
    "The sub bass alone from the low end item: the octave above the note carries the line, the root stays "
    "underneath. On the offbeats, ducked by the game's Deep kick. A is the game's Sub bass.",
    "bass", LIGHT_SUB, house_offbeat_bass(), {"duck": 0.65},
    {**house_drums(level=0.9), **house_keys_band()},
    now_patch=game("synth", "Sub bass"), now_mix={"duck": 0.65, "level": 0.34},
    replaces="patches/synth/sub-bass.json", tags=["bass", "sub"],
)

# --- house bass ---------------------------------------------------------------------------------

house_item(
    "velvet-fm-bass", "House · bass", "Velvet FM bass",
    "A soft FM bass for deep house: a round note with a short, woody bite at the start, like the digital basses "
    "of the early nineties. A rolling line round the kick.",
    "bass",
    sound(
        "synth", "Velvet FM bass", "Sub bass",
        osc1_shape=0, osc2_shape=0, osc2_level=0, osc2_semi=0, fm=3.0, fm_env=0.75, fm_decay=0.25, cutoff=1400,
        filter_env=0, filter_key=0.3, attack=0.003, decay=0.6, sustain=0.45, release=0.08, vel_tone=0.6,
        level=0.36,
    ),
    each_bar(
        [("A1", "A2", "G2", "E2"), ("F1", "F2", "E2", "C2"), ("D2", "D3", "C3", "A2"), ("G1", "G2", "F2", "D2")],
        lambda n: note(0, n[0], 108, 2) + note(3, n[1], 78, 1) + note(6, n[0], 98, 2) + note(9, n[2], 76, 1) + note(10, n[1], 88, 1) + note(12, n[3], 94, 2) + note(14, n[0], 80, 2),
    ),
    {"duck": 0.5},
    {**house_drums(level=0.9), **house_keys_band()},
    tags=["bass", "fm"],
)

house_item(
    "acid-line", "House \u00b7 bass", "Acid line",
    "A squelchy acid bass: a saw through a filter on the edge of whistling, the accented notes opening it wide, "
    "slides on the tied notes, and the filter drifting open over the four bars. Sixteenths in A minor.",
    "bass",
    sound(
        "synth", "Acid line", "Pluck bass",
        osc1_shape=2, osc1_level=1, osc2_level=0, cutoff=320, resonance=0.82, filter_env=3.5, filter_decay=0.18,
        filter_sustain=0.0, filter_key=0.3, attack=0.002, decay=0.4, sustain=0.6, release=0.05, vel_tone=0.9,
        glide=0.06, lfo_shape=1, lfo_sync=1, lfo_filter=1.2, level=0.26,
    ),
    each_bar(
        [0, 1, 2, 3],
        lambda number: [
            i
            for step, name, vel, length in [
                (0, "A1", 120, 1), (1, "A1", 70, 1), (2, "A2", 96, 1), (3, "A1", 70, 1), (4, "C2", 110, 2), (6, "A1", 74, 1),
                (7, "E2", 118, 1), (8, "A1", 72, 1), (9, "G2", 100, 2), (11, "A1", 70, 1), (12, "C3", 120, 1), (13, "A2", 78, 1),
                (14, ["G2", "B2", "E2", "D2"][number], 110, 2),
            ]
            for i in note(step, name, vel, length)
        ],
    ),
    {"duck": 0.4},
    house_drums(level=0.9),
    tags=["bass", "acid", "wild"], alone=2,
)

# --- house keys -----------------------------------------------------------------------------------

HOUSE_KEYS_BAND = {**house_drums(level=0.85), **house_bass_band()}

house_item(
    "memory-stab", "House · keys and pads", "Chord memory, warmer",
    "The deep house stab made again: a saw and a square a little apart, a filter that snaps shut, a touch of "
    "resonance and an echo. Against Deep stab, the game's now (A).",
    "keys",
    sound(
        "synth", "Chord memory, warmer", "Deep stab",
        osc1_level=0.5, osc2_shape=3, osc2_level=0.4, osc2_detune=9, cutoff=520, resonance=0.32, filter_env=2.8,
        filter_decay=0.2, filter_sustain=0.05, filter_key=0.5, decay=0.45, sustain=0.08, release=0.3, chorus=0.45,
        spread=0.6, echo=0.3, reverb=0.4,
    ),
    each_bar(["C4 E4 G4 B4", "C4 E4 G4 A4", "C4 D4 F4 A4", "B3 D4 E4 A4"], lambda names: [i for step, v in [(3, 96), (6, 84), (10, 92), (13, 80)] for i in chord(step, names, v, 1, top=4)]),
    {"duck": 0.4, "pan": -0.1, "level": 0.22},
    HOUSE_KEYS_BAND,
    now_patch=game("synth", "Deep stab"), now_mix={"duck": 0.4, "pan": -0.1, "level": 0.24},
    replaces="patches/synth/deep-stab.json", tags=["keys", "stab"],
)

house_item(
    "house-organ", "House · keys and pads", "Club organ",
    "The early nineties house organ made again: hollower, with the key click two octaves up and a quicker decay to "
    "a lower hold, so the offbeats bounce. Against House organ, the game's now (A).",
    "keys",
    sound(
        "synth", "Club organ", "House organ",
        osc1_level=0.9, osc2_level=0.35, osc2_semi=12, fm=1.4, fm_env=0.3, fm_decay=0.2, tine=0.35, tine_semi=24,
        tine_decay=0.06, cutoff=4000, filter_env=0.5, filter_decay=0.08, decay=0.25, sustain=0.5, release=0.08,
        vel_tone=0.3,
    ),
    each_bar(["C4 E4 G4 B4", "C4 E4 G4 A4", "C4 E4 F4 A4", "B3 D4 E4 A4"], lambda names: [i for step, v in [(2, 96), (6, 84), (10, 92), (14, 80)] for i in chord(step, names, v, 1, top=2)]),
    {"duck": 0.45, "pan": -0.1, "level": 0.16},
    HOUSE_KEYS_BAND,
    now_patch=game("synth", "House organ"), replaces="patches/synth/house-organ.json", tags=["keys", "organ"],
)

house_item(
    "piano-house", "House · keys and pads", "Piano house",
    "A bright piano for the stabs of piano house: hard and percussive, a ring two octaves up, chords hammered on "
    "the offbeats with a push into each bar.",
    "keys",
    sound(
        "synth", "Piano house", "Velvet keys",
        fm=2.5, fm_env=0.9, fm_decay=0.5, osc2_level=0.12, osc2_semi=12, tine=0.4, tine_semi=36, tine_decay=0.15,
        cutoff=6000, filter_key=0.4, vel_tone=0.6, decay=1.8, sustain=0.1, release=0.25, lfo_amp=0, lfo_pan=0,
        spread=0.5, chorus=0.25, level=0.13, reverb=0.3,
    ),
    each_bar(["A3 C4 E4 G4", "A3 C4 E4 F4", "A3 D4 F4", "B3 D4 G4"], lambda names: [i for step, v, length in [(0, 100, 2), (3, 84, 1), (6, 96, 2), (10, 92, 2), (14, 86, 2)] for i in chord(step, names, v, length, top=4)]),
    {"duck": 0.4, "pan": 0.05},
    HOUSE_KEYS_BAND,
    tags=["keys", "piano"],
)

house_item(
    "deep-rhodes", "House · keys and pads", "Deep Rhodes",
    "A rounder electric piano for deep house: less bell, more body, a slow stereo tremolo. Against Velvet keys, "
    "the game's now (A), on the same comp.",
    "keys",
    sound(
        "synth", "Deep Rhodes", "Velvet keys",
        fm=1.6, fm_env=0.75, fm_decay=1.4, tine=0.35, tine_semi=24, tine_decay=0.4, cutoff=4200, vel_tone=0.7,
        decay=3.4, sustain=0.3, release=0.5, lfo_rate=3.2, lfo_amp=0.12, lfo_pan=0.45, chorus=0.35, level=0.3,
    ),
    house_rhodes(),
    {"duck": 0.3, "pan": -0.1, "level": 0.14},
    HOUSE_KEYS_BAND,
    now_patch=game("synth", "Velvet keys"), now_mix={"duck": 0.3, "pan": -0.1, "level": 0.13}, replaces="patches/synth/velvet-keys.json", tags=["keys", "rhodes"],
)

house_item(
    "silk-pad", "House · keys and pads", "Silk pad",
    "A wide, airy pad for the long chords of deep house: an octave of shimmer above, a filter that opens slowly "
    "and breathes over two bars. Against Warm pad, the game's now (A).",
    "keys",
    sound(
        "synth", "Silk pad", "Warm pad",
        osc1_level=0.5, osc2_shape=2, osc2_level=0.3, osc2_semi=12, osc2_detune=16, cutoff=1100, resonance=0.15,
        filter_env=1.5, filter_attack=1.0, filter_decay=2.5, filter_sustain=0.5, attack=0.8, decay=2.0,
        sustain=0.85, release=2.0, lfo_sync=2, lfo_filter=0.4, lfo_pan=0.25, chorus=0.65, chorus_rate=0.45,
        spread=0.9, reverb=0.55,
    ),
    each_bar(["A3 C4 E4 G4 B4", "F3 C4 E4 G4 A4", "D3 A3 C4 E4 F4", "G3 B3 D4 E4 A4"], lambda names: chord(0, names, 84, 16, strum=6)),
    {"duck": 0.35, "level": 0.18},
    HOUSE_KEYS_BAND,
    now_patch=game("synth", "Warm pad"), now_mix={"duck": 0.35, "level": 0.17}, replaces="patches/synth/warm-pad.json", tags=["pad"], tail=4.0,
)

house_item(
    "dub-chord", "House · keys and pads", "Dub chord",
    "A dub techno chord: one dark minor seventh, struck short, that lives in its echo and reverb. Hear how the "
    "repeats fill the bar.",
    "keys",
    sound(
        "synth", "Dub chord", "Deep stab",
        osc1_level=0.6, osc2_level=0.5, osc2_detune=10, cutoff=450, resonance=0.25, filter_env=1.8,
        filter_decay=0.3, filter_sustain=0.0, decay=0.35, sustain=0.0, release=0.2, chorus=0.3, echo=0.65,
        reverb=0.5, level=0.3,
    ),
    each_bar(["A3 C4 E4 G4"] * 4, lambda names: chord(3, names, 96, 1, top=2) + chord(10, names, 76, 1, chance=60)),
    {"duck": 0.3},
    {**house_drums(level=0.8), "bass": part(game("synth", "Sub bass"), each_bar(["A1"] * 4, lambda r: note(0, r, 100, 3) + note(8, r, 90, 3)), level=0.28, duck=0.6)},
    tags=["keys", "dub", "chord"], tail=4.0, extra={"echo_feedback": 0.6},
)

# --- house leads --------------------------------------------------------------------------------------

HOUSE_LEAD_BAND = {**house_drums(level=0.8), **house_bass_band(0.26), **house_keys_band(0.09)}

house_item(
    "marimba", "House · leads", "Marimba, again",
    "The marimba made again: the wooden bar's partial two octaves up rings a little longer, and a mallet click of "
    "higher partials sits on the front. Dotted eighths over the chords. A is the game's Marimba.",
    "lead",
    sound(
        "synth", "Marimba, again", "Marimba",
        osc2_semi=40, osc2_detune=-14, fm=1.0, fm_env=1, fm_decay=0.01, tine=0.55, tine_semi=24, tine_decay=0.12,
        cutoff=4500, filter_key=0.4, decay=0.7, release=0.25, vel_tone=0.6, reverb=0.3,
    ),
    each_bar(
        [["A4", "C5", "E5", "G5", "B5"], ["A4", "C5", "E5", "F5", "G5"], ["A4", "C5", "D5", "F5", "A5"], ["B4", "D5", "E5", "G5", "A5"]],
        lambda tones: [i for step, which, vel in [(0, 4, 96), (3, 2, 80), (6, 3, 90), (9, 1, 76), (12, 2, 86), (14, 0, 70)] for i in note(step, tones[which], vel, 2)],
    ),
    {"duck": 0.3, "pan": 0.2, "level": 0.21},
    HOUSE_LEAD_BAND,
    now_patch=game("synth", "Marimba"), now_mix={"duck": 0.3, "pan": 0.2, "level": 0.25},
    replaces="patches/synth/marimba.json", tags=["lead", "marimba"],
)

DUB_BELL_NOTES = [
    *bar(0, note(2, "E5", 96, 2), note(11, "C5", 78, 2)),
    *bar(1, note(6, "D5", 84, 2), note(14, "E5", 70, 2)),
    *bar(2, note(2, "G5", 92, 2), note(11, "E5", 78, 2)),
    *bar(3, note(6, "A4", 86, 3), note(10, "C5", 70, 2)),
]

house_item(
    "glass-bell", "House · leads", "Glass bell",
    "The dub bell made again, as a bell should be: partials that are not quite in tune with the note, fading "
    "slower than its bright strike. Few notes, left to echo. A is the game's Dub bell.",
    "lead",
    sound(
        "synth", "Glass bell", "Dub bell",
        osc2_semi=22, osc2_detune=-31, fm=3.5, fm_env=0.9, fm_decay=1.6, tine=0.2, tine_semi=27, tine_decay=0.8,
        decay=2.6, release=1.5, cutoff=9000, level=0.19,
    ),
    DUB_BELL_NOTES,
    {"duck": 0.2, "pan": 0.25},
    HOUSE_LEAD_BAND,
    now_patch=game("synth", "Dub bell"), replaces="patches/synth/dub-bell.json", tags=["lead", "bell"], tail=4.0,
)

house_item(
    "soft-bell", "House · leads", "Soft bell",
    "Another way to the dub bell: a rounder, softer one, its partials closer to the note, more a mallet on metal "
    "than glass. Same notes. A is the game's Dub bell.",
    "lead",
    sound(
        "synth", "Soft bell", "Dub bell",
        osc2_semi=6, osc2_detune=-17, fm=2.2, fm_env=0.85, fm_decay=1.0, tine=0.25, tine_semi=24, tine_decay=0.5,
        decay=2.2, release=1.2, cutoff=6000,
    ),
    DUB_BELL_NOTES,
    {"duck": 0.2, "pan": 0.25},
    HOUSE_LEAD_BAND,
    now_patch=game("synth", "Dub bell"), replaces="patches/synth/dub-bell.json", tags=["lead", "bell"], tail=4.0,
)

house_item(
    "glass-pluck", "House · leads", "Glass pluck",
    "A crisper pluck for arpeggios: the filter closes faster and a touch of resonance gives it a glassy edge. "
    "Sixteenths up and down each chord in a six-step cycle. Against Short pluck, the game's now (A).",
    "lead",
    sound(
        "synth", "Glass pluck", "Short pluck",
        cutoff=700, resonance=0.35, filter_env=3.6, filter_decay=0.14, filter_key=0.6, decay=0.35, release=0.25,
        chorus=0.35, echo=0.3,
    ),
    each_bar(
        [["A4", "C5", "E5", "G5"], ["A4", "C5", "E5", "F5"], ["A4", "C5", "D5", "F5"], ["B4", "D5", "E5", "G5"]],
        lambda tones: [i for step in range(16) for i in note(step, tones[[0, 1, 2, 3, 2, 1][step % 6]], 96 if step % 4 == 0 else 72, 1)],
    ),
    {"duck": 0.35, "pan": 0.2, "level": 0.26},
    HOUSE_LEAD_BAND,
    now_patch=game("synth", "Short pluck"), replaces="patches/synth/short-pluck.json", tags=["lead", "pluck", "arp"],
)

house_item(
    "steel-pan", "House · leads", "Steel pan",
    "A steel drum for a sunny deep house hook: a bright, ringing strike with an octave in it that mellows as it "
    "fades. Plays the hook of Top four.",
    "lead",
    sound(
        "synth", "Steel pan", "Marimba",
        osc2_shape=0, osc2_level=0, osc2_semi=12, osc2_detune=0, fm=2.0, fm_env=0.75, fm_decay=0.35, tine=0.3,
        tine_semi=31, tine_decay=0.2, cutoff=6000, attack=0.003, decay=1.4, sustain=0, release=0.5, vel_tone=0.5,
        level=0.22, reverb=0.35, echo=0.2,
    ),
    TOP_FOUR_HOOK,
    {"duck": 0.3, "pan": 0.15},
    HOUSE_LEAD_BAND,
    tags=["lead", "steel drum"],
)

# --- house drums -------------------------------------------------------------------------------------

HOUSE_RIDE = sound("cymbal", "House ride", "Ride", decay=1.6, tone=3000, high_cut=13000, metal=1.0, level=0.16)
RIDE_BEAT = {
    "kick": hits(grid(*["9...9...9...9..."] * 4)),
    "clap": hits(grid(*["....8.......8..."] * 4)),
    "hat": hits(grid(*["5.4.5.4.5.4.5.4."] * 4)),
    "cymbal": hits(grid(*["..7...7...7...7."] * 4)),
    "perc": hits(grid(*["3232323232323232"] * 4)),
}
RIDE_MIX = {"kick": {"level": 0.75}, "clap": {"level": 0.28}, "hat": {"pan": 0.2, "level": 0.45}, "cymbal": {"pan": -0.25}, "perc": {"pan": 0.3, "level": 0.3}}
propose(
    "house-ride", "House · drums", "House ride",
    "The ride, made again for house: bright and metallic, a shorter wash so the offbeats stay clear. Ride the "
    "night's beat. Against the game's Ride (A).",
    ["house", "drums", "ride"],
    house("House ride", drum_parts({"patches": {**DEEP["patches"], "cymbal": HOUSE_RIDE}}, RIDE_BEAT, RIDE_MIX), None, alone=0, together=4),
    now=house("House ride", drum_parts(DEEP, RIDE_BEAT, RIDE_MIX), None, alone=0, together=4),
    kind="kit", source=HOUSE_RIDE["file"], replaces="patches/cymbal/ride.json",
)

WAREHOUSE = kit(
    "Warehouse",
    {
        "kick": sound("kick", "Warehouse kick", "Club kick", pitch=48, sweep=30, sweep_time=0.05, decay=0.4, drive=0.55, click=0.35, tone=8000, level=0.9),
        "clap": sound("clap", "Big clap", "Tight clap", tone=1300, sharp=0.55, bursts=5, spread=0.009, decay=0.4, reverb=0.25, level=0.34),
        "snare": sound("snare", "Warehouse snare", "Snappy snare", pitch=200, body=0.45, body_decay=0.12, noise=0.9, noise_decay=0.25, noise_low=2200, noise_high=14000, level=0.42),
        "hat": sound("hat", "Warehouse hat", "Metal hat", decay=0.08, tone=8000, high_cut=17000, metal=0.6, level=0.85),
        "open_hat": sound("open_hat", "Warehouse open hat", "Open hat", decay=0.32, tone=7500, metal=0.55, level=0.32),
        "perc": sound("perc", "Wood block", "Clave", pitch=1100, sweep=3, body=0.9, body_decay=0.05, noise=0.1, level=0.3),
    },
    "Club",
)
WAREHOUSE_BEAT = {
    "kick": hits(grid(*["9...9...9...9..."] * 4)),
    "clap": hits(grid(*["....8.......8..."] * 4)),
    "snare": hits(grid("................", "................", "................", "........34455678"), repeat={62: 2, 63: 2}),
    "hat": hits(grid(*["7.5.7.5.7.5.7.55"] * 4)),
    "open_hat": hits(grid(*["..8...8...8...8."] * 4)),
    "perc": hits(grid("...6.....6....5.", "...6.....6......", "...6.....6....5.", "...6..6..6......")),
}
WAREHOUSE_MIX = {"kick": {"level": 0.8}, "clap": {}, "snare": {"pan": -0.1}, "hat": {"pan": 0.2}, "open_hat": {"pan": 0.2}, "perc": {"pan": -0.3, "echo": 0.2}}
propose(
    "warehouse-kit", "House · drums", "Warehouse kit",
    "A harder kit for the peak of the night, after the drum machines of Chicago: a driven kick with a long sweep, "
    "a big clap, metal hats and a wood block. Against the game's Club kit on the same beat (A).",
    ["house", "drums", "kit"],
    house("Warehouse kit", drum_parts(WAREHOUSE, WAREHOUSE_BEAT, WAREHOUSE_MIX), None, alone=0, together=4, tempo=124),
    now=house("Warehouse kit", drum_parts(game_kit("Club"), WAREHOUSE_BEAT, WAREHOUSE_MIX), None, alone=0, together=4, tempo=124),
    kind="kit", source=WAREHOUSE["file"],
)

HANDS = kit(
    "Hand percussion",
    {
        "perc": sound("perc", "Warm conga", "Conga", pitch=260, sweep=5, sweep_time=0.025, body=1.0, body_decay=0.28, noise=0.08, noise_decay=0.03, noise_low=1200, noise_high=6000, level=0.45),
        "tom": sound("tom", "Bongo", "Punchy tom", pitch=300, sweep=7, sweep_time=0.02, decay=0.18, drive=0.15, click=0.25, tone=5000, level=0.4),
        "hat": sound("hat", "Soft shaker", "Crisp hat", decay=0.07, tone=6000, high_cut=11000, metal=0.0, level=0.45),
        "snare": sound("snare", "Rim, wooden", "Rim", pitch=620, body=0.9, body_decay=0.04, noise=0.2, noise_decay=0.02, level=0.35),
    },
    "Deep",
)
HANDS_BEAT = {
    "kick": hits(grid(*["9...9...9...9..."] * 4)),
    "clap": hits(grid(*["....8.......8..."] * 4)),
    "hat": hits(grid(*["5342534253425342"] * 4)),
    "perc": hits(grid("......6..5....4.", "...5..6.......6.", "......6..5....4.", "...5..6...5.4.6."), chance={14: 70, 46: 70}),
    "tom": hits(grid("..5.......6.....", "..5...4...6.....", "..5.......6.....", "..5...4...6...5.")),
    "snare": hits(grid("...6..5....6..5.", "...6..5....6....", "...6..5....6..5.", "...6..5....6..4.")),
}
HANDS_MIX = {"kick": {"level": 0.72}, "clap": {"level": 0.26}, "hat": {"pan": 0.3}, "perc": {"pan": -0.35, "reverb": 0.15}, "tom": {"pan": 0.25, "reverb": 0.1}, "snare": {"pan": 0.1}}
propose(
    "hand-percussion", "House · drums", "Hand percussion",
    "A warmer conga, a bongo on the tom, a softer shaker and a wooden rim, for deep house grooves with hands in "
    "them. Against the Deep kit's own percussion on the same beat (A).",
    ["house", "drums", "percussion"],
    house("Hand percussion", drum_parts(HANDS, HANDS_BEAT, HANDS_MIX), None, alone=0, together=4, tempo=120, swing=0.2),
    now=house("Hand percussion", drum_parts(DEEP, HANDS_BEAT, HANDS_MIX), None, alone=0, together=4, tempo=120, swing=0.2),
    kind="kit", source=HANDS["file"],
)


# ======================================================================================
# Wild ones
# ======================================================================================

WILD = "Wild ones"
CHIP = kit(
    "Chip",
    {
        "kick": sound("kick", "Chip kick", "Punchy kick", pitch=60, sweep=36, sweep_time=0.02, attack=0, decay=0.15, drive=0.8, click=0, tone=8000, level=0.8),
        "snare": sound("snare", "Chip snare", "Snappy snare", pitch=260, sweep=20, sweep_time=0.02, body=0.4, body_decay=0.05, noise=1, noise_decay=0.12, noise_low=1500, noise_high=12000, level=0.4),
        "hat": sound("hat", "Chip hat", "Closed hat", decay=0.03, tone=9000, high_cut=18000, metal=0, level=0.3),
        "open_hat": sound("open_hat", "Chip open hat", "Open hat", decay=0.2, tone=8000, metal=0, level=0.25),
        "tom": sound("tom", "Laser tom", "Punchy tom", pitch=140, sweep=24, sweep_time=0.04, decay=0.2, drive=0.6, click=0, tone=9000, level=0.45),
        "perc": sound("perc", "Blip", "Clave", pitch=1200, sweep=0, body=1, body_decay=0.03, noise=0, level=0.25),
    },
    "Punchy",
)
CHIP_TEMPO = 150
CHIP_BEAT = {
    "kick": hits(grid("9.....9...9.....", "9.....9...9...9.", "9.....9...9.....", "9.....9...9.9.9.")),
    "snare": hits(grid("....9.......9...", "....9.......9...", "....9.......9...", "....9.......9.99")),
    "hat": hits(grid(*["7.7.7.7.7.7.7.7."] * 4)),
    "tom": hits(grid("................", "................", "................", "........9.8.7.6.")),
}
CHIP_MIX = {"kick": {"level": 0.6}, "snare": {"level": 0.36}, "hat": {"pan": 0.2}, "tom": {"pan": -0.2}}

NES_BASS = sound(
    "synth", "NES bass", "Pluck bass",
    osc1_shape=1, osc1_level=1, osc2_shape=3, osc2_level=0.06, osc2_semi=0, cutoff=18000, resonance=0,
    filter_env=0, filter_key=0, attack=0.001, decay=0.2, sustain=0.9, release=0.02, vel_tone=0, vel_amp=0.3,
    level=0.4,
)


def octave_bounce(root: str) -> list[list[int]]:
    """A bar of sixteenths jumping between a note and its octave, the way a
    game console's bass line does it."""
    up = root[:-1] + str(int(root[-1]) + 1)
    return [i for step in range(16) for i in note(step, root if step % 2 == 0 else up, 100 if step % 4 == 0 else 86, 1)]


NES_LINE = each_bar(["A1", "F1", "G1", "E1"], octave_bounce)
CHIP_LEAD = sound(
    "synth", "Chip lead", "Soft lead",
    osc1_shape=3, osc1_level=0.7, osc2_shape=3, osc2_level=0.35, osc2_semi=12, osc2_detune=0, cutoff=18000,
    resonance=0, filter_key=0, attack=0.001, decay=0.1, sustain=0.75, release=0.04, vel_tone=0, lfo_rate=6,
    lfo_pitch=0.25, chorus=0, glide=0.02, level=0.12, reverb=0.15, echo=0.15,
)
CHIP_TUNE = [
    *bar(0, note(0, "A4", 100, 2), note(2, "C5", 100, 2), note(4, "E5", 100, 2), note(6, "A5", 100, 3), note(10, "G5", 100, 2), note(12, "E5", 100, 4)),
    *bar(1, note(0, "F5", 100, 2), note(2, "E5", 100, 2), note(4, "C5", 100, 2), note(6, "A4", 100, 6), note(14, "C5", 100, 2)),
    *bar(2, note(0, "D5", 100, 2), note(2, "E5", 100, 2), note(4, "G5", 100, 2), note(6, "B5", 100, 3), note(10, "A5", 100, 2), note(12, "G5", 100, 4)),
    *bar(3, note(0, "E5", 100, 3), note(4, "G#5", 100, 3), note(8, "B5", 100, 3), note(12, "E6", 100, 4)),
]
CHIP_KEY = {"root": 9, "scale": "harmonic_minor"}


def chip(name, lead, band, alone=2):
    song = phrase(name, CHIP_TEMPO, 0.0, 4, CLEAN_MASTER, lead, band, alone=alone, together=4, tail=1.5)
    song["key"] = CHIP_KEY
    return song


propose(
    "nes-bass", WILD, "NES bass",
    "A bass from an old game console: a bare triangle wave, no filter, octaves bouncing in sixteenths at 150, "
    "with a trace of square wave for grit. Alone, then with the chip kit.",
    ["wild", "bass", "chiptune"],
    chip("NES bass", {"bass": part(NES_BASS, NES_LINE)}, drum_parts(CHIP, CHIP_BEAT, CHIP_MIX)),
    source=NES_BASS["file"],
)
propose(
    "chip-lead", WILD, "Chip lead",
    "The square wave lead to go with it: two squares an octave apart for the hollow pulse sound of a console, a "
    "quick vibrato, a hair of glide. Alone, then with the NES bass and the chip kit.",
    ["wild", "lead", "chiptune"],
    chip("Chip lead", {"lead": part(CHIP_LEAD, CHIP_TUNE)}, {**drum_parts(CHIP, CHIP_BEAT, CHIP_MIX), "bass": part(NES_BASS, NES_LINE, level=0.34)}),
    source=CHIP_LEAD["file"],
)
propose(
    "chip-kit", WILD, "Chip kit",
    "Drums to match: a zappy kick, a noise snare, ticking noise hats, a laser tom fill. The chip kit alone, then "
    "with the bass and the lead: the whole little console band.",
    ["wild", "drums", "kit", "chiptune"],
    chip("Chip kit", drum_parts(CHIP, CHIP_BEAT, CHIP_MIX), {"bass": part(NES_BASS, NES_LINE, level=0.34), "lead": part(CHIP_LEAD, CHIP_TUNE)}),
    kind="kit", source=CHIP["file"],
)

WILD_TEMPO = 128
WILD_BAND = house_drums(game_kit("Club"), level=0.85)


def wild(name, lead, band, bars=4, alone=2, tail=2.5, extra=None, tempo=WILD_TEMPO):
    song = phrase(name, tempo, 0.0, bars, CLEAN_MASTER, lead, band, alone=alone, together=4, tail=tail, extra=extra)
    song["key"] = HOUSE_KEY
    return song


HOOVER = sound(
    "synth", "Hoover", "Reese bass",
    osc1_shape=2, osc1_level=0.6, osc2_shape=2, osc2_level=0.6, osc2_semi=-12, osc2_detune=25, fm=0.6, fm_env=0,
    cutoff=2500, resonance=0.1, filter_env=0, filter_key=0.3, attack=0.01, decay=0.5, sustain=0.9, release=0.3,
    lfo_shape=0, lfo_rate=6, lfo_sync=0, lfo_pitch=0.35, lfo_filter=0, chorus=0.9, chorus_rate=1.2, glide=0.12,
    level=0.2,
)
propose(
    "hoover", WILD, "Hoover",
    "The rave hoover: detuned saws an octave apart, a wide warbling chorus and big slides between tied notes, "
    "diving down into each bar. Loud and silly on purpose.",
    ["wild", "lead", "rave"],
    wild(
        "Hoover",
        {
            "lead": part(
                HOOVER,
                tied([
                    *note(0, "A4", 110, 3), *note(3, "E4", 100, 3), *note(6, "A3", 100, 8), *note(14, "C4", 90, 2),
                    *note(16, "F4", 110, 3), *note(19, "C4", 100, 3), *note(22, "F3", 100, 8), *note(30, "A3", 90, 2),
                    *note(32, "D4", 110, 3), *note(35, "A3", 100, 3), *note(38, "D3", 100, 8), *note(46, "F3", 90, 2),
                    *note(48, "G4", 110, 3), *note(51, "D4", 100, 3), *note(54, "G3", 100, 6), *note(60, "B3", 90, 2), *note(62, "E4", 96, 2),
                ]),
                duck=0.4,
            )
        },
        WILD_BAND,
    ),
    source=HOOVER["file"],
)

CRAZY = sound(
    "synth", "Crazy lead", "Bright pluck",
    osc1_shape=3, osc1_level=0.5, osc2_shape=2, osc2_level=0.4, osc2_semi=19, osc2_detune=0, fm=3.2, fm_env=0.5,
    fm_decay=0.4, cutoff=2400, resonance=0.6, filter_env=2.0, filter_decay=0.2, filter_sustain=0.3,
    filter_key=0.5, attack=0.003, decay=0.4, sustain=0.7, release=0.15, vel_tone=0.6, lfo_shape=0, lfo_rate=7,
    lfo_pitch=0.4, chorus=0.5, glide=0.07, level=0.14, echo=0.25,
)
propose(
    "crazy-lead", WILD, "Crazy lead",
    "A screaming lead: a square bent by a saw an octave and a fifth up, a resonant filter that barks on every "
    "note, a fast vibrato and slides. A quick run that climbs and falls.",
    ["wild", "lead"],
    wild(
        "Crazy lead",
        {
            "lead": part(
                CRAZY,
                each_bar(
                    [["A4", "C5", "E5", "G5", "A5"], ["F4", "A4", "C5", "E5", "F5"], ["D5", "F5", "A5", "C6", "D6"], ["E5", "G#5", "B5", "D6", "E6"]],
                    lambda t: [i for step, which, vel, length in [(0, 0, 110, 1), (1, 1, 90, 1), (2, 2, 100, 1), (3, 3, 90, 1), (4, 4, 120, 3), (7, 3, 96, 1), (8, 2, 104, 2), (10, 1, 90, 1), (11, 2, 100, 3), (14, 4, 116, 2)] for i in note(step, t[which], vel, length)],
                ),
                duck=0.3,
            ),
            "bass": part(game("synth", "Sub bass"), each_bar(["A1", "F1", "D2", "E1"], lambda r: [i for step in (0, 3, 6, 8, 11, 14) for i in note(step, r, 100, 2)]), level=0.3, duck=0.6),
        },
        WILD_BAND,
    ),
    source=CRAZY["file"],
)

WOBBLE = sound(
    "synth", "Wobble bass", "Reese bass",
    osc1_shape=2, osc1_level=0.7, osc2_shape=3, osc2_level=0.5, osc2_semi=0, osc2_detune=7, cutoff=200,
    resonance=0.6, filter_env=0.5, filter_decay=0.2, lfo_shape=1, lfo_sync=7, lfo_filter=3.2, lfo_pitch=0,
    attack=0.005, decay=0.5, sustain=1.0, release=0.1, level=0.3,
)
propose(
    "wobble-bass", WILD, "Wobble bass",
    "A wobble bass: a saw over a square sub, through a resonant filter that a synced LFO swings open and shut on "
    "every eighth. Long notes, so the wobble does the work.",
    ["wild", "bass"],
    wild(
        "Wobble bass",
        {"bass": part(WOBBLE, [*note(0, "A2", 110, 12), *note(12, "C3", 100, 4), *note(16, "F2", 110, 16), *note(32, "D2", 110, 12), *note(44, "C2", 100, 4), *note(48, "E2", 110, 16)], duck=0.3)},
        WILD_BAND, tempo=140,
    ),
    source=WOBBLE["file"],
)

CHATTER = sound(
    "synth", "Alien chatter", "Warm pad",
    osc1_shape=2, osc1_level=0.45, osc2_shape=3, osc2_level=0.28, osc2_semi=7, osc2_detune=8, cutoff=1500,
    resonance=0.7, filter_env=0, lfo_shape=4, lfo_sync=9, lfo_filter=1.4, lfo_pan=0, attack=0.3, decay=1.0,
    sustain=0.9, release=1.2, chorus=0.6, spread=0.8, level=0.2, reverb=0.5,
)
propose(
    "alien-chatter", WILD, "Alien chatter",
    "A pad that talks: each note with a fifth stacked on it, through a resonant filter that jumps to a new "
    "random place every sixteenth, so the chords bubble and chatter. A party of aliens, as a sound.",
    ["wild", "pad", "alien"],
    wild("Alien chatter", {"keys": part(CHATTER, each_bar(["A3 C4 E4", "F3 A3 C4", "D3 F3 A3", "E3 G#3 B3"], lambda names: chord(0, names, 90, 16)), duck=0.3)}, WILD_BAND, tail=3.0),
    source=CHATTER["file"],
)

THEREMIN = sound(
    "synth", "Theremin", "Soft lead",
    osc1_shape=0, osc1_level=1, osc2_shape=0, osc2_level=0.1, osc2_semi=12, cutoff=18000, resonance=0,
    filter_key=0, attack=0.12, decay=1.0, sustain=1.0, release=0.4, lfo_rate=6.2, lfo_pitch=0.3, glide=0.25,
    chorus=0.1, level=0.13, reverb=0.5, echo=0.2,
)
propose(
    "theremin", WILD, "Theremin",
    "A theremin for the alien party: a pure, singing tone that slides between every note and never stops "
    "wavering. A slow, spooky tune over the drums.",
    ["wild", "lead", "alien"],
    wild(
        "Theremin",
        {"lead": part(THEREMIN, tied([*note(0, "E5", 96, 6), *note(6, "A5", 100, 10), *note(16, "G5", 96, 4), *note(20, "F5", 92, 4), *note(24, "C5", 96, 8), *note(32, "D5", 96, 6), *note(38, "F5", 100, 6), *note(44, "A5", 100, 4), *note(48, "G#5", 100, 8), *note(56, "E5", 92, 7)]), duck=0.2)},
        WILD_BAND, tempo=110, tail=3.0,
    ),
    source=THEREMIN["file"],
)


# --- writing it all --------------------------------------------------------------------------------


def patch_text(patch: dict) -> str:
    lines = ",\n".join(f"    {json.dumps(name)}: {json.dumps(value)}" for name, value in patch["params"].items())
    return f'{{\n  "name": {json.dumps(patch["name"])},\n  "for": {json.dumps(patch["for"])},\n  "params": {{\n{lines}\n  }}\n}}\n'


def write() -> None:
    for folder in ("patches", "kits", "songs"):
        for old in (HERE / folder).rglob("*.json") if (HERE / folder).exists() else []:
            old.unlink()
    for patch in NEW_PATCHES.values():
        path = HERE / patch["file"]
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(patch_text(patch))
    for made in NEW_KITS.values():
        path = HERE / made["file"]
        path.parent.mkdir(parents=True, exist_ok=True)
        names = {drum: made["patches"][drum]["name"] for drum in DRUMS}
        path.write_text(json.dumps({"name": made["name"], "patches": names}, indent=2) + "\n")
    songs = HERE / "songs"
    songs.mkdir(exist_ok=True)
    for name, song in SONGS.items():
        # A note to a line, as the game writes songs.
        text = re.sub(r"\[[-\d.,\s]+\]", lambda match: json.dumps(json.loads(match[0])), json.dumps(song, indent=1))
        (songs / f"{name}.json").write_text(text + "\n")
    batch = {
        "title": "Sounds, first batch",
        "made_by": "package N4",
        "date": "2026-11-27",
        "about": (
            "Sounds for lo-fi and house from today's engine, better takes on the guesses package B was least sure "
            "of, and a few wild ones. Where a proposal would replace a sound the game has, A switches to that "
            "sound on the same phrase. Kept ones go into patches/ and kits/ later."
        ),
        "items": ITEMS,
    }
    (HERE / "batch.json").write_text(json.dumps(batch, indent=2, ensure_ascii=False) + "\n")
    print(f"wrote {len(ITEMS)} proposals: {len(NEW_PATCHES)} patches, {len(NEW_KITS)} kits, {len(SONGS)} songs")


if __name__ == "__main__":
    write()
