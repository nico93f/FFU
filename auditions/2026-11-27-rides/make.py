#!/usr/bin/env python3
"""Made again, after the user's notes on the first two batches (package A of
iteration 6, docs/specs/08-easy-instruments.md):

- the rides: "sound pretty awful specially the ride" (Brushes) and "same as
  brushes, i think it's the ride sounds awful" (Lo-fi ride). The cymbal the
  engine had could not make a ride: six square waves through one band and one
  plain decay, a buzz that never changes while it fades. The cymbal track now
  has six more knobs (the ping of the struck metal, the stick's tick, a swell
  and a darkening wash: `drums::Cymbal`), and these rides use them;
- the brushes around that ride;
- "Hum pad": "sounds pretty much the same as drift pad". The user said similar
  is fine; it is moved a little further away.

It keeps to the first batch's ways (auditions/2026-11-27-sounds/make.py): the
same beats, masters and phrase, the sound alone first and then with its band,
and a patch file per sound in the game's format. Every proposal here was also
put into the game (patches/, kits/), so A plays what you heard before.

    auditions/2026-11-27-rides/make.py
    tools/audition.sh --render 2026-11-27-rides

writes, next to it:

    patches/<kind>/<name>.json   each sound, in the game's patch format
    kits/<name>.json             the kit
    songs/<id>.json              the phrase that shows a proposal off
    songs/<id>.now.json          the same phrase on what the game had
    songs/<id>-first-try.json    the same phrase on the first batch's try
    songs/<id>-drift-pad.json    (the hum pad) on Drift pad, to tell them apart
    batch.json                   the batch, for the listening page
"""

import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from make_songs import pitch  # noqa: E402

BATCH = HERE.name
DRUMS = ["kick", "snare", "clap", "hat", "open_hat", "tom", "perc", "cymbal"]
STEPS = 16
SONG_OWNED = {"pan": 0, "duck": 0, "mute": 0, "swing": 0, "offset": 0}
VELOCITY = {"1": 22, "2": 34, "3": 46, "4": 58, "5": 70, "6": 82, "7": 94, "8": 106, "9": 118, "X": 127}

# The first batch's masters (the game's lo-fi and house songs).
LOFI_MASTER = {
    "volume": 1.0, "cutoff": 6500, "resonance": 0.1, "reverb_time": 1.6, "reverb_damp": 0.6,
    "reverb_level": 0.7, "echo_time": 3, "echo_feedback": 0.35, "tape_wow": 0.35,
    "tape_flutter": 0.2, "tape_drive": 0.3, "tape_hiss": 0.3, "tape_crackle": 0.3,
}


# --- sounds ------------------------------------------------------------------------


def read_patch(path: Path) -> dict:
    found = json.loads(path.read_text())
    return {"name": found["name"], "for": found["for"], "params": dict(found["params"]), "file": None}


def game(kind: str, name: str) -> dict:
    """One of the game's own patches, by name, as it was before this batch:
    from the game's folder, or from the batch it came from."""
    for folder in (ROOT / "patches" / kind,):
        for path in sorted(folder.glob("*.json")):
            found = read_patch(path)
            if found["name"] == name:
                return found
    raise KeyError(f"no {kind} patch called {name}")


def first_try(batch: str, kind: str, name: str) -> dict:
    """A sound as an earlier batch proposed it."""
    for path in sorted((ROOT / "auditions" / batch / "patches" / kind).glob("*.json")):
        found = read_patch(path)
        if found["name"] == name:
            return found
    raise KeyError(f"no {kind} patch called {name} in {batch}")


NEW_PATCHES: dict[tuple[str, str], dict] = {}


def slug(name: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-")


def sound(kind: str, name: str, base: dict, **changes) -> dict:
    """A new patch: `base` (a patch, as read) with changes, every knob
    written out."""
    params = dict(base["params"])
    for param, value in changes.items():
        params[param] = value
    patch = {"name": name, "for": kind, "params": params, "file": f"patches/{kind}/{slug(name)}.json"}
    assert (kind, name) not in NEW_PATCHES, f"two sounds are called {name}"
    NEW_PATCHES[(kind, name)] = patch
    return patch


# Every knob a cymbal has, the six new ones at the values that leave a
# cymbal as it was. A cymbal patch of the game lists them all.
CYMBAL_AT_REST = {"ping": 0, "ping_pitch": 3000, "ping_decay": 3.0, "tick": 0, "swell": 0, "darken": 0}


def ride(name: str, **params) -> dict:
    base = {"params": {"level": 0.3, "echo": 0, "reverb": 0.1, "vel_amp": 0.7, "decay": 2.5, "tone": 4000, "high_cut": 12000, "metal": 0.2, **CYMBAL_AT_REST}}
    return sound("cymbal", name, base, **params)


# The lo-fi ride: a ride off an old jazz record, sampled. A clear ping a little
# under 3 kHz (under the lo-fi master's 6.5 kHz), a soft stick, a wash that
# blooms for a moment and darkens as it goes, shorter than a real one.
LOFI_RIDE = ride(
    "Lo-fi ride",
    level=0.13, reverb=0.15, vel_amp=0.75, decay=2.2, tone=2500, high_cut=9000, metal=0.05,
    ping=0.32, ping_pitch=2800, ping_decay=1.8, tick=0.55, swell=0.0, darken=0.6,
)

# The jazz ride, played with brushes: darker and washier, the ping lower and
# softer, the strike a brush's (a longer, softer tick that swells).
JAZZ_RIDE = ride(
    "Jazz ride",
    level=0.18, reverb=0.12, vel_amp=0.85, decay=3.2, tone=2200, high_cut=10500, metal=0.1,
    ping=0.25, ping_pitch=2600, ping_decay=3.0, tick=0.2, swell=0.02, darken=0.5,
)


# --- writing notes down ---------------------------------------------------------------


def grid(*bars: str) -> dict[int, int]:
    """Drum hits as {step: velocity}, a character a step: "9...5..." ."""
    found = {}
    for number, text in enumerate(bars):
        text = text.replace(" ", "")
        assert len(text) == STEPS, f"a bar has 16 steps: {text!r}"
        for step, mark in enumerate(text):
            if mark != ".":
                found[number * STEPS + step] = VELOCITY[mark]
    return found


def hits(steps: dict[int, int], chance=None, nudge=None, repeat=None) -> list[list[int]]:
    notes = []
    for step, velocity in sorted(steps.items()):
        extra = [(chance or {}).get(step, 100), (nudge or {}).get(step, 0), (repeat or {}).get(step, 1)]
        while extra and extra[-1] == [100, 0, 1][len(extra) - 1]:
            extra.pop()
        notes.append([step, 60, velocity, 1, *extra])
    return notes


def note(step: int, name: str, velocity: int, length: int) -> list[list[int]]:
    return [[step, pitch(name), velocity, length]]


def chord(step: int, names: str, velocity: int, length: int, strum: int = 0, top: int = 0) -> list[list[int]]:
    named = names.split()
    found = []
    for index, name in enumerate(named):
        loud = velocity + (top if index == len(named) - 1 else 0)
        found += [[step, pitch(name), max(1, min(127, loud)), length, 100, min(index * strum, 50)]]
    return found


def bar(number: int, *groups: list[list[int]]) -> list[list[int]]:
    return [[item[0] + number * STEPS, *item[1:]] for group in groups for item in group]


def each_bar(per_bar: list, make) -> list[list[int]]:
    return [item for number, thing in enumerate(per_bar) for item in bar(number, make(thing))]


# --- songs ------------------------------------------------------------------------


def part(patch: dict, notes: list, **mix) -> dict:
    params = {**SONG_OWNED, **patch["params"]}
    params.update(mix)
    return {"patch": patch["name"], "params": params, "notes": sorted(notes)}


def drum_parts(patches: dict[str, dict], notes: dict[str, list], mix: dict[str, dict] | None = None) -> dict[str, dict]:
    return {drum: part(patches[drum], notes[drum], **(mix or {}).get(drum, {})) for drum in DRUMS if drum in notes}


def track_entry(track: str, entry: dict, muted: bool = False) -> dict:
    params = dict(entry["params"])
    if muted:
        params["mute"] = 1
    return {"id": track, "patch": entry["patch"], "params": params, "notes": entry["notes"]}


def phrase(name, tempo, swing, master, lead, band=None, alone=2, together=4, tail=3.0, seed=7) -> dict:
    """`lead` alone for `alone` bars, then from the top for `together` bars
    with `band` joining in (the first batch's phrase)."""
    band = band or {}
    song = {
        "format": 1, "name": name, "tempo": tempo, "swing": swing, "length": 4 * STEPS,
        "key": {"root": 0, "scale": "major"}, "params": dict(master), "audition": {"tail": tail, "seed": seed},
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


def propose(item_id, group, title, about, tags, song, others: dict[str, dict], kind="sound", source=None, replaces=None):
    """`others` are the other takes, by what is added to the item's id:
    ".now" is what the game had, "-first-try" the earlier batch's."""
    SONGS[item_id] = song
    audio = [f"{item_id}.mp3"]
    for suffix, other in others.items():
        SONGS[f"{item_id}{suffix}"] = other
        audio.append(f"{item_id}{suffix}.mp3")
    ITEMS.append({
        "id": item_id, "kind": kind, "title": title, "about": about, "audio": audio, "pictures": [],
        "source": source or f"songs/{item_id}.json", "replaces": replaces, "tags": tags, "group": group,
    })


# ======================================================================================
# The lo-fi ride: the first batch's coffee shop beat, with a cross-stick
# ======================================================================================

DUSTY_KIT = {
    "kick": game("kick", "Dusty kick"), "snare": game("snare", "Rim"), "hat": game("hat", "Soft hat"),
}
COFFEE_SHOP = {
    "kick": hits(grid("7...2.....5.2...", "7...2.....5...4.", "7...2.....5.2...", "7...2.....5...4."), chance={4: 70, 12: 60, 36: 70}),
    "snare": hits(grid(*["....7.......7..."] * 4)),
    "hat": hits(grid(*["....6.......6..."] * 4)),
}
# The ride's own pattern: on every beat, with the skip note before two and
# four played a little early, as a triplet.
RIDE_PATTERN = hits(grid(*["7...6..47...6..4"] * 4), nudge={step: -40 for step in range(64) if step % 8 == 7}, chance={15: 80, 31: 80, 47: 80})
COFFEE_SHOP_MIX = {"kick": {"level": 0.7}, "snare": {"level": 0.7, "offset": 0.04}, "hat": {"pan": 0.15, "level": 0.9}}


def coffee_shop(ride_patch: dict) -> dict:
    return phrase(
        "Lo-fi ride", 78, 0.6, LOFI_MASTER,
        {"cymbal": part(ride_patch, RIDE_PATTERN, pan=-0.2)},
        drum_parts(DUSTY_KIT, COFFEE_SHOP, COFFEE_SHOP_MIX),
    )


propose(
    "lofi-ride", "Rides", "Lo-fi ride, again",
    "The lo-fi ride made again, now that the cymbal can ring like metal: a clear ping a little under 3 kHz, the "
    "stick's tick, a wash that loses its highs as it fades, shorter and darker than a real ride, as if sampled off "
    "an old record. Two bars alone, then the coffee shop beat with a cross-stick. A "
    "plays Dusty ride, the game's lo-fi ride until now, and again the first batch's try.",
    ["lofi", "drums", "ride"],
    coffee_shop(LOFI_RIDE),
    {".now": coffee_shop(game("cymbal", "Dusty ride")), "-first-try": coffee_shop(first_try("2026-11-27-sounds", "cymbal", "Lo-fi ride"))},
    kind="sound", source=LOFI_RIDE["file"], replaces="patches/cymbal/dusty-ride.json",
)


# ======================================================================================
# Brushes
# ======================================================================================

TAPE_KIT = {drum: game(drum, name) for drum, name in {"open_hat": "Dusty open hat", "tom": "Dusty tom", "perc": "Shaker"}.items()}
FIRST_BRUSHES = {
    "kick": first_try("2026-11-27-sounds", "kick", "Feather kick"),
    "snare": first_try("2026-11-27-sounds", "snare", "Brush swish"),
    "clap": first_try("2026-11-27-sounds", "clap", "Brush slap"),
    "hat": first_try("2026-11-27-sounds", "hat", "Hat foot"),
    "cymbal": first_try("2026-11-27-sounds", "cymbal", "Jazz ride"),
    **TAPE_KIT,
}
# The first try's kick was the loudest thing in the kit, nearly all of it
# under 250 Hz: a feathered bass drum is felt more than heard. The swish was a
# snare hit with a long tail; it is softer and darker now and runs into the
# next one, so the swishes on the eighths blur into one sweep. The slap is a
# little brighter (wire, not paper), and the hat's foot can be heard.
BRUSHES = {
    **TAPE_KIT,
    "kick": sound("kick", "Feather kick", FIRST_BRUSHES["kick"], level=0.55, pitch=70, sweep=8, decay=0.3, click=0.05, tone=1200),
    "snare": sound(
        "snare", "Brush swish", FIRST_BRUSHES["snare"],
        level=0.6, body=0.1, body_decay=0.06, noise_decay=0.6, noise_low=1100, noise_high=5000, vel_amp=1.0,
    ),
    "clap": sound("clap", "Brush slap", FIRST_BRUSHES["clap"], level=0.34, tone=2000, sharp=0.15, bursts=3, spread=0.004, decay=0.14),
    "hat": sound("hat", "Hat foot", FIRST_BRUSHES["hat"], level=0.95, decay=0.045, tone=2800, high_cut=7000, metal=0.35),
    "cymbal": JAZZ_RIDE,
}
BRUSH_BEAT = {
    "kick": hits(grid(*["5.........4....."] * 3, "5.........4...3."), chance={10: 70, 26: 70, 42: 70}),
    # The swish on every eighth, leaning on the beat; the slap on two and four.
    "snare": hits(grid(*["5.3.5.3.5.3.5.3."] * 4)),
    "clap": hits(grid(*["....7.......7..."] * 4)),
    "hat": hits(grid(*["....7.......7..."] * 4)),
}
BRUSH_MIX = {"snare": {"pan": -0.1}, "hat": {"pan": 0.15}}
# A jazz record, dusty but not muffled: the lo-fi master opened up.
BRUSH_MASTER = {**LOFI_MASTER, "cutoff": 9000}


def brushes(kit: dict, ride_alone: bool = True) -> dict:
    band = drum_parts(kit, BRUSH_BEAT, BRUSH_MIX)
    lead = {"cymbal": part(kit["cymbal"], RIDE_PATTERN, pan=0.2)}
    if ride_alone:
        return phrase("Brushes", 88, 0.62, BRUSH_MASTER, lead, band)
    return phrase("Brushes", 88, 0.62, BRUSH_MASTER, {**band, **lead}, None, alone=0)


propose(
    "jazz-ride", "Rides", "Jazz ride, with brushes",
    "The brush kit's ride made again: a darker, washier ride with a softer ping, struck with a brush (a longer, "
    "softer tick, the wash swelling after it) and ringing for a few seconds, its highs dying first. Two bars alone, "
    "then the brush beat (the brushes below). A plays the first batch's ride on the same notes and the same brushes.",
    ["lofi", "jazz", "drums", "ride"],
    brushes(BRUSHES),
    {"-first-try": brushes({**BRUSHES, "cymbal": FIRST_BRUSHES["cymbal"]})},
    kind="sound", source=JAZZ_RIDE["file"],
)

BRUSH_KIT = {"name": "Brushes", "patches": BRUSHES, "file": "kits/brushes.json"}
propose(
    "brushes", "Rides", "Brushes, again",
    "The whole brush kit made again around its new ride: the bass drum feathered (it was the loudest thing in the "
    "kit), the swish softer and darker, running from one eighth into the next, a brighter slap on two and four and "
    "the hat's foot clearly there. Jazz brushes for the slow tunes, four bars. A plays the first batch's kit on the "
    "same beat.",
    ["lofi", "jazz", "drums", "kit"],
    brushes(BRUSHES, ride_alone=False),
    {"-first-try": brushes(FIRST_BRUSHES, ride_alone=False)},
    kind="kit", source=BRUSH_KIT["file"],
)


# ======================================================================================
# The hum pad, a little further from the drift pad
# ======================================================================================

# The wavetable batch's lo-fi phrase: the boot song's changes held, over the
# Dusty kit and Mellow bass, at 80.
DUSTY = {drum: game(drum, name) for drum, name in {"kick": "Dusty kick", "snare": "Dusty snare", "hat": "Soft hat", "open_hat": "Dusty open hat"}.items()}
LOFI_BEAT = {
    "kick": hits(grid("9......5..8.....", "9.6.......8..4..", "9......5..8.....", "9.6.......8.6.5."), chance={29: 60}),
    "snare": hits(grid("....8.......8...", "....8.......8..2", "....8.......8...", "....8.......8.2."), chance={31: 50}),
    "hat": hits(grid("6.4.7.426.4.7.4.", "6.4.7.4.6.427.4.", "6.4.7.426.4.7.4.", "6.4.7.4.6.4.7.43"), chance={7: 60, 39: 60}),
    "open_hat": hits(grid("................", "................", "................", "..............6.")),
}
LOFI_BEAT_MIX = {"kick": {"level": 0.5}, "snare": {"offset": 0.06, "level": 0.4}, "hat": {"pan": 0.25, "level": 0.48}, "open_hat": {"pan": 0.25, "level": 0.32}}
SUNDAY = ["F3 A3 C4 E4", "F3 A3 B3 E4", "E3 G3 B3 D4", "E3 G3 B3 C4"]
SUNDAY_HELD = each_bar(SUNDAY, lambda names: chord(0, names, 80, 16, strum=8, top=4))
SUNDAY_BASS = each_bar(
    [("D2", "A1", "C2"), ("G1", "D2", "B1"), ("C2", "G1", "G#1"), ("A1", "E2", "C#2")],
    lambda names: note(0, names[0], 92, 5) + note(6, names[1], 64, 2) + note(10, names[0], 82, 3) + note(14, names[2], 74, 2),
)
UNDER_KEYS = {**drum_parts(DUSTY, LOFI_BEAT, LOFI_BEAT_MIX), "bass": part(game("synth", "Mellow bass"), SUNDAY_BASS, level=0.26, duck=0.3)}
DRIFT_PAD = first_try("2026-11-27-wavetables", "synth", "Drift pad")
FIRST_HUM = first_try("2026-11-27-wavetables", "synth", "Hum pad")

# Both were wide, soft pads of three detuned copies, in the same register,
# about as bright, moving slowly with the song: so they sounded alike. The
# drift pad keeps all of that. The hum pad becomes one voice humming, close
# up: one copy, not three (two beat against each other like a tremolo), a
# touch of chorus, nearly in the middle, darker (its vowel stays between oo
# and oh, and the filter is lower), a singer's vibrato, the vowel opening and
# closing every bar like breathing, and less reverb. The same table and the
# same idea: a nudge, not a new sound.
HUM_PAD = sound(
    "synth", "Hum pad", FIRST_HUM,
    level=0.25, wave_lfo=0.35, wave_lfo_sync=3, wave_unison=1, wave_detune=5, wave_width=0.3, cutoff=1700,
    attack=0.3, release=1.2, lfo_rate=5.2, lfo_pitch=0.13, chorus=0.25, spread=0.4, reverb=0.4,
)


def held(pad: dict, level: float | None = None) -> dict:
    mix = {"duck": 0.3} if level is None else {"duck": 0.3, "level": level}
    return phrase("Hum pad", 80, 0.5, LOFI_MASTER, {"keys": part(pad, SUNDAY_HELD, **mix)}, UNDER_KEYS, tail=4.0)


propose(
    "hum-pad", "Hum pad", "Hum pad, further from the drift pad",
    "The hum pad moved a little away from the drift pad, which it sounded like: both were wide, soft and slow. It is "
    "now one voice humming close up: nearly in the middle, darker (between oo and oh), with a singer's vibrato and "
    "its vowel opening and closing every bar, like breathing. The drift pad stays wide and shimmering. A plays the "
    "first try, then Drift pad, on the same chords.",
    ["lofi", "keys", "pad", "vowels"],
    held(HUM_PAD),
    {"-first-try": held(FIRST_HUM), "-drift-pad": held(DRIFT_PAD, 0.23)},
    source=HUM_PAD["file"],
)


# --- writing it all --------------------------------------------------------------------------------


def patch_text(patch: dict) -> str:
    lines = ",\n".join(f"    {json.dumps(name)}: {json.dumps(value)}" for name, value in patch["params"].items())
    return f'{{\n  "name": {json.dumps(patch["name"])},\n  "for": {json.dumps(patch["for"])},\n  "params": {{\n{lines}\n  }}\n}}\n'


def write() -> None:
    for folder in ("patches", "kits", "songs"):
        for old in (HERE / folder).rglob("*.json") if (HERE / folder).exists() else []:
            old.unlink()
    for made in NEW_PATCHES.values():
        path = HERE / made["file"]
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(patch_text(made))
    path = HERE / BRUSH_KIT["file"]
    path.parent.mkdir(parents=True, exist_ok=True)
    names = {drum: BRUSH_KIT["patches"][drum]["name"] for drum in DRUMS}
    path.write_text(json.dumps({"name": BRUSH_KIT["name"], "patches": names}, indent=2) + "\n")
    songs = HERE / "songs"
    songs.mkdir(exist_ok=True)
    for name, song in SONGS.items():
        # A note to a line, as the game writes songs.
        text = re.sub(r"\[[-\d.,\s]+\]", lambda match: json.dumps(json.loads(match[0])), json.dumps(song, indent=1))
        (songs / f"{name}.json").write_text(text + "\n")
    batch = {
        "title": "Made again: the rides, the brushes, the hum pad",
        "made_by": "package A of iteration 6",
        "date": "2026-11-27",
        "about": (
            "The sounds the user sent back: the lo-fi and brushed rides, which could not sound like a ride before (the "
            "cymbal now rings like struck metal: a ping, a stick, a wash that swells and darkens), the brush kit "
            "around its ride, and the hum pad, moved a little further from the drift pad. All of them are in the game "
            "already; A plays what you heard before."
        ),
        "items": ITEMS,
    }
    (HERE / "batch.json").write_text(json.dumps(batch, indent=2, ensure_ascii=False) + "\n")
    print(f"wrote {len(ITEMS)} proposals: {len(NEW_PATCHES)} patches, {len(SONGS)} songs")


if __name__ == "__main__":
    write()
