#!/usr/bin/env python3
"""Make found cartridges out of the game's songs: every distinct part of
every section of every song in factory/categories/*/songs/ and songs/.

A song of sections (format 2) has its own patterns for every track in every
section; a song of one loop (format 1) is one section. For each section this
takes what the drum machine plays there (the eight drums together) and what
each synth part plays (bass, keys, lead, and a synth track of another set
the song has notes on: `keys_3`, the studio's SYNTH 4), with the song's sound and every
knob of those tracks, as the game's own cartridges hold them (see "As built
by package B" in docs/specs/05-cartridges.md), and writes it as a cartridge
named by song and section: "Night bus: switch bass".

- A track muted in every bar of a section does not play there, so it is not
  part of that section's drums. Mutes on some bars only are left out: the
  pattern is the same.
- The same part twice (sections that differ only by mutes, a loop and the
  full song made from it, the shipped loop and its full song) is written
  once, under the first name it turns up with; so is one that a cartridge of
  tools/make_cartridges.py already holds.
- Near-empty parts are left out: drums of fewer than four hits, a synth part
  of fewer than two notes.
- Each part is as short as it repeats: a four-bar pattern that is one bar
  four times is a one-bar cartridge.

Written to cartridges/songs/<genre>/ (tools/make_cartridges.py writes the
folders beside it and leaves this one alone). It overwrites that folder, so
run it again whenever the songs change:

    tools/make_song_cartridges.py

The knobs a song file does not list are the engine's defaults, read from
`tools/render.sh --describe-json`, so every cartridge lists every knob.
"""

import json
import math
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "cartridges" / "songs"
FOUND = ROOT / "cartridges"
DRUMS = ["kick", "snare", "clap", "hat", "open_hat", "tom", "perc", "cymbal", "cymbal_b"]
# The sound a drum has in a song that does not list it: the second cymbal
# (iteration 16, package D) is the Ride, which is its engine's default.
UNLISTED = {"cymbal_b": ("Ride", {})}
SYNTHS = ["bass", "keys", "lead"]
# The engine's sets of tracks: a synth track of another set that a song plays
# (`keys_3`, the studio's SYNTH 4: iteration 15, package D2) is a part of its
# own, a cartridge of its twin's kind ("Night bus: keys 3").
SETS = 4
STEPS = 16
MOST_STEPS = 64
NOTES_PER_STEP = 6
SCALES = {
    "major": [0, 2, 4, 5, 7, 9, 11],
    "minor": [0, 2, 3, 5, 7, 8, 10],
    "dorian": [0, 2, 3, 5, 7, 9, 10],
    "phrygian": [0, 1, 3, 5, 7, 8, 10],
    "lydian": [0, 2, 4, 6, 7, 9, 11],
    "mixolydian": [0, 2, 4, 5, 7, 9, 10],
    "harmonic_minor": [0, 2, 3, 5, 7, 8, 11],
    "major_pentatonic": [0, 2, 4, 7, 9],
    "minor_pentatonic": [0, 3, 5, 7, 10],
}
ROMAN = ["I", "II", "III", "IV", "V", "VI", "VII"]
# The genre of a factory category, and of the songs whose category is not
# a genre (the studio's loops).
GENRES = {
    "lofi": "lofi",
    "boom-bap": "boom-bap",
    "dub": "dub",
    "house": "house",
    "techno": "techno",
    "synthwave": "synthwave",
    "drum-and-bass": "drum-and-bass",
}
STUDIO_LOOPS = {"house-loop": "house", "lofi-loop": "lofi", "lofi-loop-tape": "lofi"}
# The shipped songs, by file: their genre. Empty is left out.
SHIPPED = {
    "lofi": "lofi",
    "starter": "lofi",
    "boom-bap": "boom-bap",
    "dub": "dub",
    "house": "house",
    "techno": "techno",
    "synthwave": "synthwave",
    "drum-and-bass": "drum-and-bass",
}
# The least a part must play to be worth carrying.
LEAST_HITS = 4
LEAST_NOTES = 2


def describe() -> dict:
    text = subprocess.run(
        [str(ROOT / "tools" / "render.sh"), "--describe-json"], check=True, capture_output=True, text=True
    ).stdout
    return json.loads(text[text.index("{") :])


DESCRIPTION = describe()
TRACK_PARAMS = {track["id"]: track["params"] for track in DESCRIPTION["tracks"]}
GLOBAL_DEFAULTS = {param["name"]: param["default"] for param in DESCRIPTION["globals"]}


# --- what a song plays ---------------------------------------------------------


def sources() -> list[tuple[Path, str]]:
    """Every song to take parts from, with its genre: the factory's full
    songs, then their loops, then the shipped songs, so that a part is named
    after the full song where it first plays."""
    found = []
    for kind in ["song.json", "loop.json"]:
        for path in sorted((ROOT / "factory" / "categories").glob(f"*/songs/*/{kind}")):
            category, folder = path.parts[-4], path.parts[-2]
            genre = STUDIO_LOOPS.get(folder) if category == "studio-loops" else GENRES.get(category)
            if genre:
                found.append((path, genre))
    for name, genre in SHIPPED.items():
        found.append((ROOT / "songs" / f"{name}.json", genre))
    return found


def sections(song: dict) -> list[dict]:
    """The song's sections in the order they are first heard, each as
    {name, tracks: {id: (length, notes)}, progression}, without the tracks it
    mutes all through."""
    if song.get("format") != 2:
        length = song.get("length", STEPS)
        tracks = {t["id"]: (t.get("length", length), t.get("notes", [])) for t in song["tracks"]}
        return [{"name": "loop", "tracks": tracks, "progression": song.get("progression", [])}]
    found = []
    order = song.get("arrangement") or list(range(len(song["sections"])))
    by_name = {section["name"]: section for section in song["sections"]}
    heard = []
    for entry in order:
        section = song["sections"][entry] if isinstance(entry, int) else by_name[entry]
        if section not in heard:
            heard.append(section)
    for section in heard + [s for s in song["sections"] if s not in heard]:
        length = section.get("length", MOST_STEPS)
        loop_bars = max(1, math.ceil(max([t.get("length", length) for t in section["tracks"]] + [STEPS]) / STEPS))
        bars = section.get("bars") or loop_bars
        muted = {
            track for track, at in section.get("mutes", {}).items() if set(range(int(bars))) <= set(at)
        }
        tracks = {
            t["id"]: (t.get("length", length), t.get("notes", []))
            for t in section["tracks"]
            if t["id"] not in muted
        }
        found.append({"name": section["name"].lower(), "tracks": tracks, "progression": section.get("progression", [])})
    return found


def unrolled(length: int, notes: list, over: int) -> list:
    """A track's notes repeated from its own length to fill `over` steps."""
    found = []
    for start in range(0, over, max(1, length)):
        for item in notes:
            if item[0] < length and start + item[0] < over:
                found.append([start + item[0], *item[1:]])
    return found


def period(length: int, notes: list) -> int:
    """The shortest number of whole bars a track repeats in, within its
    length (its length if no shorter one does)."""
    length = min(max(1, length), MOST_STEPS)
    for bars in (1, 2, 4):
        steps = bars * STEPS
        if steps >= length or length % steps:
            continue
        first = sorted(tuple(n) for n in notes if n[0] < steps)
        whole = sorted(tuple(n) for n in notes if n[0] < length)
        again = sorted(tuple([n[0] % steps, *n[1:]]) for n in whole)
        if sorted(set(again)) == sorted(set(first)) and len(whole) == len(first) * (length // steps):
            return steps
    return length


def loop_steps(lengths: list[int]) -> int:
    """How long tracks of these lengths loop together, in whole bars, at most
    four."""
    together = 1
    for length in lengths:
        together = together * length // math.gcd(together, length)
    return min(MOST_STEPS, max(STEPS, math.ceil(together / STEPS) * STEPS))


# --- as a cartridge ------------------------------------------------------------


def every_knob(track: str, params: dict) -> dict:
    """Every parameter of a track, in the engine's order: what the song sets,
    and the engine's default for the rest."""
    return {info["name"]: params.get(info["name"], info["default"]) for info in TRACK_PARAMS[track]}


def as_degree(midi: int, root: int, scale: str) -> list[int]:
    above = midi - 12 - root
    octave = above // 12
    within = above - octave * 12
    intervals = SCALES[scale]
    degree = max(index for index, interval in enumerate(intervals) if interval <= within)
    return [degree, octave, within - intervals[degree]]


def tail(fields: list[int], extra: list[int]) -> list[int]:
    plain = [100, 0, 1]
    while extra and extra[-1] == plain[len(extra) - 1]:
        extra.pop()
    return fields + extra


def drum_hits(notes: list) -> list[list[int]]:
    hits = {}
    for item in sorted(notes):
        step, _pitch, velocity = item[0], item[1], item[2]
        chance, nudge, repeat = (list(item[4:7]) + [100, 0, 1][len(item[4:7]) :])[:3]
        hits.setdefault(step, tail([step, velocity], [chance, nudge, repeat]))
    return [hits[step] for step in sorted(hits)]


def synth_notes(notes: list, key: dict) -> list[list[int]]:
    taken = {}
    for item in sorted(notes, key=lambda n: (n[0], n[1])):
        step, pitch, velocity = item[0], item[1], item[2]
        length = item[3] if len(item) > 3 else 1
        chance, nudge, repeat = (list(item[4:7]) + [100, 0, 1][len(item[4:7]) :])[:3]
        if (step, pitch) in taken or sum(1 for s, _ in taken if s == step) >= NOTES_PER_STEP:
            continue
        taken[(step, pitch)] = tail([step, *as_degree(pitch, key["root"], key["scale"]), velocity, length], [chance, nudge, repeat])
    return [taken[k] for k in sorted(taken)]


def changes_of(progression: list, scale: str) -> str:
    """The chords a part was written over, a bar at a time, as degrees of its
    key: "I | VI | IV | V". Only a label (random finds give the parts of one
    find the same)."""
    if not progression:
        return ""
    minor = scale in ("minor", "dorian", "phrygian", "harmonic_minor", "minor_pentatonic")
    quality = SCALES["minor" if minor else "major"]
    names = []
    for degree in progression:
        degree = int(degree) % 7
        third = (quality[(degree + 2) % 7] - quality[degree]) % 12
        names.append(ROMAN[degree] if third == 4 else ROMAN[degree].lower())
    return " | ".join(names)


def short_title(song: dict) -> str:
    """The song's name, without the ", full" or ", 174" after it."""
    return song.get("name", "Song").split(",")[0].strip()


def harvest() -> list[dict]:
    cartridges = []
    seen = {}
    names = set()
    for found in sorted(FOUND.glob("*/*.json")):
        data = json.loads(found.read_text())
        seen[identity(data)] = found.name
    for path, genre in sources():
        song = json.loads(path.read_text())
        # A factory loop is often still called after the empty song it was
        # made from: it is named after its full song.
        beside = path.parent / "song.json"
        if path.name == "loop.json" and beside.exists():
            song["name"] = json.loads(beside.read_text()).get("name", song.get("name"))
        key = song.get("key", {"root": 0, "scale": "major"})
        sound = {t["id"]: (t.get("patch", ""), t.get("params", {})) for t in song["tracks"]}
        for section in sections(song):
            for track in ["drums", *synth_tracks(song)]:
                kind = track.split("_")[0]
                made = part(kind, song, section, sound, key, genre, track)
                if made is None:
                    continue
                same = identity(made)
                if same in seen:
                    continue
                # A song of one loop is called by the song alone: "House: bass".
                where = "" if section["name"] == "loop" else section["name"] + " "
                said = track.replace("_", " ")
                title = f"{short_title(song)}: {where}{said}"
                number = 2
                while title in names:
                    title = f"{short_title(song)}: {where}{said} {number}"
                    number += 1
                names.add(title)
                made["name"] = title
                seen[same] = title
                cartridges.append(made)
    return cartridges


def synth_tracks(song: dict) -> list[str]:
    """The synth tracks a song uses, in the engine's order: the first set's
    three, and another set's that has a note in any section (`keys_3`)."""
    found = []
    for number in range(1, SETS + 1):
        for kind in SYNTHS:
            track = kind if number == 1 else f"{kind}_{number}"
            if number == 1 or any(s["tracks"].get(track, (0, []))[1] for s in sections(song)):
                found.append(track)
    return found


def part(
    kind: str, song: dict, section: dict, sound: dict, key: dict, genre: str, source: str = ""
) -> dict | None:
    """What a section plays on the drum machine or one synth track (`source`,
    by default the track of the kind's name), as a cartridge without its
    name; None if it plays too little. A synth part is the kind's in the
    cartridge, whichever track it came from."""
    tracks = DRUMS if kind == "drums" else [source or kind]
    playing = {t: section["tracks"][t] for t in tracks if t in section["tracks"] and section["tracks"][t][1]}
    if kind == "drums":
        if sum(len(notes) for _, notes in playing.values()) < LEAST_HITS:
            return None
    elif sum(len(notes) for _, notes in playing.values()) < LEAST_NOTES:
        return None
    periods = [period(length, notes) for length, notes in playing.values()]
    steps = loop_steps(periods)
    parts = {}
    for track in tracks:
        patch, params = sound.get(track, UNLISTED.get(track, ("", {})))
        length, notes = section["tracks"].get(track, (steps, []))
        if track not in playing:
            notes = []
        every = unrolled(length, notes, steps)
        parts[track if kind == "drums" else kind] = {
            "patch": patch,
            "params": every_knob(track, params),
            "notes": drum_hits(every) if kind == "drums" else synth_notes(every, key),
        }
    made = {"format": 1, "for": kind, "name": "", "author": "found", "genre": genre, "bars": steps // STEPS}
    if kind == "drums":
        values = {**GLOBAL_DEFAULTS, **song.get("params", {})}
        made["kit"] = song.get("kit", "")
        made["params"] = {
            "tempo": song.get("tempo", GLOBAL_DEFAULTS["tempo"]),
            "swing": song.get("swing", GLOBAL_DEFAULTS["swing"]),
            "fill_length": values["fill_length"],
            "roll_rate": values["roll_rate"],
        }
    else:
        made["key"] = {"root": key["root"], "scale": key["scale"]}
        made["changes"] = changes_of(section.get("progression", []), key["scale"])
    made["tracks"] = parts
    return made


def identity(cartridge: dict) -> str:
    """What makes two cartridges the same: everything but the name, the
    genre and the chords they say they were written over."""
    plain = {**cartridge, "name": "", "genre": "", "changes": ""}
    if "author" not in plain:
        plain["author"] = "found"
    # As written, so that 1 and 1.0 are the same number.
    return json.dumps(json.loads(text_of(plain)), sort_keys=True)


# --- the file ------------------------------------------------------------------


def number(value: float) -> str:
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


def text_of(cartridge: dict) -> str:
    lines = ["{", '  "format": 1,', f'  "for": {json.dumps(cartridge["for"])},']
    lines.append(f'  "name": {json.dumps(cartridge["name"])},')
    lines.append('  "author": "found",')
    lines.append(f'  "genre": {json.dumps(cartridge["genre"])},')
    lines.append(f'  "bars": {cartridge["bars"]},')
    if cartridge["for"] == "drums":
        lines.append(f'  "kit": {json.dumps(cartridge["kit"])},')
        lines.append(f'  "params": {params_text(cartridge["params"], "")},')
    else:
        key = cartridge["key"]
        lines.append(f'  "key": {{"root": {key["root"]}, "scale": {json.dumps(key["scale"])}}},')
        lines.append(f'  "changes": {json.dumps(cartridge["changes"])},')
    parts = []
    for track, part_of in cartridge["tracks"].items():
        notes = ", ".join(json.dumps(item) for item in part_of["notes"])
        parts.append(
            f"    {json.dumps(track)}: {{\n"
            f'      "patch": {json.dumps(part_of["patch"])},\n'
            f'      "params": {params_text(part_of["params"], "      ")},\n'
            f'      "notes": [{notes}]\n'
            "    }"
        )
    lines.append('  "tracks": {')
    lines.append(",\n".join(parts))
    lines.append("  }")
    lines.append("}")
    return "\n".join(lines) + "\n"


def file_name(cartridge: dict) -> str:
    slug = re.sub(r"[^a-z0-9]+", "-", cartridge["name"].lower()).strip("-")
    return f"{cartridge['for']}-{slug}.json"


def main() -> int:
    cartridges = harvest()
    for old in OUT.glob("*/*.json"):
        old.unlink()
    counts: dict[str, dict[str, int]] = {}
    written = set()
    for cartridge in cartridges:
        folder = OUT / cartridge["genre"]
        folder.mkdir(parents=True, exist_ok=True)
        path = folder / file_name(cartridge)
        assert path not in written, f"two cartridges are called {path.name}"
        text = text_of(cartridge)
        json.loads(text)
        path.write_text(text)
        written.add(path)
        counts.setdefault(cartridge["genre"], {}).setdefault(cartridge["for"], 0)
        counts[cartridge["genre"]][cartridge["for"]] += 1
    for genre in sorted(counts):
        print(f"{genre:15s}", "  ".join(f"{kind} {counts[genre].get(kind, 0)}" for kind in ["drums", *SYNTHS]))
    print(f"wrote {len(cartridges)} cartridges to {OUT.relative_to(ROOT)}/")
    return 0


if __name__ == "__main__":
    sys.exit(main())
