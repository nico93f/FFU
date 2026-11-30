"""The tools the remakes are written with (iteration 14, package F): a song
file of the game's read, changed only in ways a press in the game makes,
and written back.

Each helper is one kind of press, and says which:

    sound(song, track, **knobs)       a knob of a track's sound, on its synthesizer's
                                      SHAPE page or a drum voice's knob (song-wide)
    put_patch(song, track, name)      a sound taken on the SOUNDS page, or a drum
                                      voice's SOUND (song-wide)
    master(song, start, **knobs)      a starting point on the studio's master, then
                                      its knobs
    lane(section, ...)                a line drawn on an ARRANGE lane: a set, or a
                                      straight sweep over bars
    bent(section, ...)                a line drawn and bent with the wheel to ease in,
                                      four sweeps along its curve as the page writes it
    hand(section, ...)                a knob turned by hand with REC on while the
                                      section loops (iteration 16, package E): what
                                      the game writes is the hand's path fitted to a
                                      line within 1 % of the knob's travel, as
                                      `KnobTakes.fitted` does, widened to fit
    only(section, track, rule)        the button at a track's name on ARRANGE:
                                      FIRST or LAST bar, of the section or of every N
    beat_out(section, track, beats)   BEATS, a tap on a track's beat
    silence(section, beats)           BEATS, a tap on a bar's number: the whole song
                                      silent on that beat
    riser(section, bar, bars)         the RISER lane, dragged over bars
    share_loops(song)                 SHARE: a section's loop that is another's,
                                      said as the game writes it ("shares")

A note is [step, pitch, velocity, length, chance, nudge, repeat] as the game
writes it; a drum hit's pitch is its tune (60 as the drum is).
"""

import json
import math
import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from make_songs import patches, pitch  # noqa: E402,F401

LIBRARY = patches()
STEPS = 16
# The most changes a section holds (the engine's, `Section.MOST_CHANGES`).
MOST_CHANGES = 64
# The engine's choices by name (tools/render.sh --describe).
CHOICES = {
    "filter_type": ["low pass", "high pass", "band pass", "notch", "vowel"],
    "filter_slope": ["12 dB", "24 dB"],
    "drive_shape": ["soft", "hard", "fold"],
    "drive_place": ["before filter", "after filter"],
    "lfo_shape": ["sine", "triangle", "saw", "square", "random", "smooth random"],
    "lfo_sync": [
        "off", "4 bars", "2 bars", "1 bar", "1/2", "1/4", "1/4T", "1/8", "1/8T", "1/16", "1/16T", "1/32",
        "8 bars", "16 bars", "32 bars",
    ],
    "lfo_trigger": ["free", "each note"],
    "sub_octave": ["1 down", "2 down"],
    "sub_shape": ["sine", "square"],
    "osc1_shape": ["sine", "triangle", "saw", "square", "wavetable"],
    "osc2_shape": ["sine", "triangle", "saw", "square", "wavetable"],
}
CHOICES["lfo2_sync"] = CHOICES["lfo_sync"]
CHOICES["lfo2_shape"] = CHOICES["lfo_shape"]
# Each knob a hand or a lane moves: its range and how it turns (a frequency
# evenly in octaves), as `tools/render.sh --describe` has them. A track's
# knobs by kind, then the song's own (the master and the laptop's effects).
TRAVEL = {
    "synth": {
        "cutoff": (30.0, 18000.0, "exp"), "resonance": (0.0, 1.0, "lin"), "level": (0.0, 1.0, "lin"),
        "echo": (0.0, 1.0, "lin"), "reverb": (0.0, 1.0, "lin"), "drive": (0.0, 1.0, "lin"),
        "accent": (0.0, 1.0, "lin"), "lfo_filter": (-4.0, 4.0, "lin"), "wave_position": (0.0, 1.0, "lin"),
        "filter_env": (-4.0, 8.0, "lin"), "pan": (-1.0, 1.0, "lin"),
    },
    "drum": {
        "level": (0.0, 1.0, "lin"), "echo": (0.0, 1.0, "lin"), "reverb": (0.0, 1.0, "lin"),
        "decay": (0.01, 6.0, "exp"), "high_cut": (2000.0, 18000.0, "exp"), "pan": (-1.0, 1.0, "lin"),
    },
    "song": {
        "cutoff": (60.0, 18000.0, "exp"), "echo_feedback": (0.0, 0.9, "lin"), "reverb_level": (0.0, 1.0, "lin"),
        "reverb_time": (0.2, 12.0, "exp"), "highs": (0.0, 1.0, "lin"), "lows": (0.0, 1.0, "lin"),
        "riser": (0.0, 1.0, "lin"), "volume": (0.0, 1.0, "lin"),
    },
}
SYNTH_TRACKS = ("bass", "keys", "lead", "keys_3")
# The studio master's starting points (`MasterBook.VALUES`): every knob but the
# volume, the rest at the engine's own.
MASTER_DEFAULTS = {
    "cutoff": 18000.0, "resonance": 0.2, "echo_time": 3, "echo_feedback": 0.45, "reverb_time": 1.8,
    "reverb_damp": 0.5, "reverb_level": 0.7, "tape_wow": 0.0, "tape_flutter": 0.0, "tape_drive": 0.0,
    "tape_hiss": 0.0, "tape_crackle": 0.0,
}
STARTING_POINTS = {
    "HOUSE": {"reverb_time": 1.4, "reverb_damp": 0.5, "reverb_level": 0.6, "echo_time": 3, "echo_feedback": 0.4,
              "tape_drive": 0.2},
    "TECHNO": {"reverb_time": 3.2, "reverb_damp": 0.7, "reverb_level": 0.8, "echo_time": 3, "echo_feedback": 0.62,
               "tape_drive": 0.3},
}


# --- reading and finding ------------------------------------------------------------------


def load(path: Path) -> dict:
    song = json.loads(path.read_text())
    # A track's old "part" (what an easy machine kept alive before iteration 15's
    # package B) is passed over by the game and never written: so here too.
    for section in song["sections"]:
        for entry in section["tracks"]:
            entry.pop("part", None)
    return song


def section(song: dict, name: str) -> dict:
    for found in song["sections"]:
        if found["name"] == name:
            return found
    raise KeyError(name)


def entry(sect: dict, track: str) -> dict:
    """A section's pattern of a track (made, empty, if it has none)."""
    for found in sect["tracks"]:
        if found["id"] == track:
            return found
    made = {"id": track, "notes": []}
    sect["tracks"].append(made)
    return made


def song_track(song: dict, track: str) -> dict:
    for found in song["tracks"]:
        if found["id"] == track:
            return found
    raise KeyError(track)


def kind(track: str) -> str:
    return "synth" if track in SYNTH_TRACKS else "drum"


# --- the sound (the SHAPE and SOUNDS pages, a drum voice's knobs) -------------------------


def sound(song: dict, track: str, **knobs) -> None:
    """Knobs of a track's sound turned, song-wide; a choice by its name."""
    params = song_track(song, track)["params"]
    for param, value in knobs.items():
        if isinstance(value, str):
            value = CHOICES[param].index(value)
        params[param] = value


def put_patch(song: dict, track: str, name: str, after: str | None = None, **knobs) -> None:
    """A sound taken whole (the SOUNDS page, a drum's SOUND), then knobs. A
    track the song does not list yet (the second cymbal, SYNTH 4's) is put in
    after `after`."""
    found = next(patch for (of, called), patch in LIBRARY.items() if called == name)
    made = {"id": track, "patch": found["name"], "params": dict(found["params"])}
    for index, listed in enumerate(song["tracks"]):
        if listed["id"] == track:
            song["tracks"][index] = made
            break
    else:
        place = next(index for index, listed in enumerate(song["tracks"]) if listed["id"] == after) + 1
        song["tracks"].insert(place, made)
    sound(song, track, **knobs)


def master(song: dict, start: str, **knobs) -> None:
    """A starting point pressed on the studio's master, then its knobs."""
    song["params"] = {**MASTER_DEFAULTS, **STARTING_POINTS[start], **knobs}


# --- notes ----------------------------------------------------------------------------------


def hit(step: int, velocity: int, tune: int = 0, repeat: int = 1) -> list:
    made = [step, 60 + tune, velocity, 1]
    if repeat != 1:
        made += [100, 0, repeat]
    return made


def grid(*bars: str, tunes: str = "") -> list[list]:
    """Drum hits from a character a step ("9...5...": 1 to 9 velocity 22 to 118,
    X 127) and their tunes ("." as tuned, a to o up 1 to 15 semitones, A to O
    down as many), going round to the longer."""
    velocity = {"1": 22, "2": 34, "3": 46, "4": 58, "5": 70, "6": 82, "7": 94, "8": 106, "9": 118, "X": 127}
    joined = "".join(text.replace(" ", "") for text in bars)
    turned = tunes.replace(" ", "")
    found = []
    for step, mark in enumerate(joined):
        if mark == ".":
            continue
        tune = 0
        if turned:
            letter = turned[step % len(turned)]
            if letter.islower():
                tune = ord(letter) - ord("a") + 1
            elif letter.isupper():
                tune = -(ord(letter) - ord("A") + 1)
        found.append(hit(step, velocity[mark], tune))
    return found


def notes_of(sect: dict, track: str) -> list:
    return entry(sect, track)["notes"]


def set_notes(sect: dict, track: str, notes: list, length: int | None = None) -> None:
    made = entry(sect, track)
    made["notes"] = sorted(notes, key=lambda note: (note[0], note[1]))
    if length is not None:
        made["length"] = length
    made.pop("shares", None)


def length_of(sect: dict, track: str) -> int:
    return int(entry(sect, track).get("length", sect.get("length", STEPS)))


def lengthen(sect: dict, steps: int) -> None:
    """The section's loop made `steps` long (LENGTH on the drum machine): every
    track that had the section's length keeps it, by a length of its own."""
    for listed in sect["tracks"]:
        listed.setdefault("length", int(sect.get("length", STEPS)))
    sect["length"] = steps


# --- the arrangement (ARRANGE) ------------------------------------------------------------


def _round(value: float) -> float:
    if abs(value) >= 100:
        return round(value, 1)
    return round(value, 4)


def lane(sect: dict, param: str, value: float | None = None, *, frm: float | None = None, to: float | None = None,
         bar: float = 0.0, bars: float | None = None, track: str | None = None) -> None:
    """A line on a lane: held at `value` from `bar` (counted from 0), or swept
    `frm` to `to` from the start of `bar` over `bars` bars."""
    made: dict = {}
    if track is not None:
        made["track"] = track
    made["param"] = param
    if value is not None:
        made["value"] = _round(value)
    else:
        made.update({"from": _round(frm), "to": _round(to)})
    made["bar"] = round(bar, 6)
    if bars is not None:
        made["bars"] = round(bars, 6)
    sect.setdefault("changes", []).append(made)


def bent(sect: dict, param: str, frm: float, to: float, bar: float, bars: float, track: str | None = None,
         notches: int = 2) -> None:
    """A line drawn on a lane and bent with the wheel (`KnobLanes`): up eases
    in (slow first, then fast, as a build wants), written as the page writes
    a bent line, four sweeps along its curve."""
    info = TRAVEL[kind(track) if track else "song"][param]
    a, b = _travel(info, frm), _travel(info, to)
    power = 1 + notches / 2  # two notches: a square
    pieces = 4
    for index in range(pieces):
        u0, u1 = index / pieces, (index + 1) / pieces
        lane(sect, param, frm=_value(info, a + (b - a) * u0 ** power), to=_value(info, a + (b - a) * u1 ** power),
             bar=bar + bars * u0, bars=bars / pieces, track=track)


def riser(sect: dict, bar: float, bars: float) -> None:
    """The RISER lane dragged over bars: it rises from nothing to all of it."""
    lane(sect, "riser", frm=0, to=1, bar=bar, bars=bars)


def only(sect: dict, track: str, rule: str) -> None:
    """FIRST or LAST, of the section or of every N ("first", "first 16"). The
    mutes the rule makes needless are taken off."""
    sect.setdefault("only", {})[track] = rule
    sect.get("mutes", {}).pop(track, None)


def beat_out(sect: dict, track: str, beats: list[int]) -> None:
    sect.setdefault("beats", {}).setdefault(track, []).extend(beats)


def silence(sect: dict, beats: list[int]) -> None:
    sect.setdefault("silent", []).extend(beats)


def mute(sect: dict, track: str, bars: list[int]) -> None:
    """Bars muted by hand (counted from 1, as the plans count them)."""
    listed = sect.setdefault("mutes", {}).setdefault(track, [])
    listed.extend(bar - 1 for bar in bars if bar - 1 not in listed)
    listed.sort()


def unmute(sect: dict, track: str, bars: list[int] | None = None) -> None:
    listed = sect.get("mutes", {}).get(track)
    if listed is None:
        return
    if bars is None:
        sect["mutes"].pop(track)
        return
    sect["mutes"][track] = [bar for bar in listed if bar + 1 not in bars]
    if not sect["mutes"][track]:
        sect["mutes"].pop(track)


def clear_changes(sect: dict, param: str | None = None, track: str | None = None) -> None:
    """A lane's CLEAR (or every lane's, with no param)."""
    kept = []
    for change in sect.get("changes", []):
        if param is None or (change["param"] == param and change.get("track") == track):
            continue
        kept.append(change)
    sect["changes"] = kept


# --- a hand on a knob ----------------------------------------------------------------------------


def _travel(info: tuple, value: float) -> float:
    low, high, curve = info
    if curve == "exp":
        return math.log(value / low) / math.log(high / low)
    return (value - low) / (high - low)


def _value(info: tuple, place: float) -> float:
    low, high, curve = info
    place = min(1.0, max(0.0, place))
    if curve == "exp":
        return low * (high / low) ** place
    return low + (high - low) * place


def _fitted(points: list[tuple[float, float]], tolerance: float) -> list[tuple[float, float]]:
    """The places a line goes through, thinned within `tolerance` along the
    knob's travel (Douglas and Peucker, as `KnobTakes.fitted`)."""
    if len(points) < 3:
        return list(points)
    keep = [False] * len(points)
    keep[0] = keep[-1] = True
    stack = [(0, len(points) - 1)]
    while stack:
        first, last = stack.pop()
        (x0, y0), (x1, y1) = points[first], points[last]
        worst, at = 0.0, -1
        for index in range(first + 1, last):
            x, y = points[index]
            on = y0 + (y1 - y0) * (x - x0) / (x1 - x0) if x1 != x0 else y0
            if abs(y - on) > worst:
                worst, at = abs(y - on), index
        if worst > tolerance and at > 0:
            keep[at] = True
            stack += [(first, at), (at, last)]
    return [point for point, kept in zip(points, keep) if kept]


def _eased(u: float, how: str) -> float:
    if how == "in":  # slow first, then fast: a build
        return u * u
    if how == "out":
        return 1 - (1 - u) * (1 - u)
    return u * u * (3 - 2 * u)  # a hand easing off at both ends


def hand(sect: dict, param: str, keys: list[tuple], *, track: str | None = None, seed: int = 1,
         drift: float = 0.04, twists: float = 0.0, most: int = 24, ease: str = "both") -> int:
    """A knob turned by hand through the section as it loops, REC on: from key
    to key (bar from 0, value; a third item eases that stretch "in", "out" or
    "both"), never quite straight (a slow drift of `drift` of the knob's
    travel, and now and then a quick twist and back of `twists`), written as
    the game writes a take: the path noted four times a step, fitted to a line
    within 1 % of the travel (doubled until it is `most` pieces or fewer), each
    piece a sweep. Returns the pieces written."""
    info = TRAVEL[kind(track) if track else "song"][param]
    rng = random.Random(seed)
    start, end = keys[0][0], keys[-1][0]
    waves = [(rng.uniform(2.5, 4.5), rng.uniform(0, 2 * math.pi), 0.5),
             (rng.uniform(5.5, 8.5), rng.uniform(0, 2 * math.pi), 0.3),
             (rng.uniform(11.0, 15.0), rng.uniform(0, 2 * math.pi), 0.2)]
    bumps = []
    if twists:
        at = start + rng.uniform(2.0, 4.0)
        while at < end - 1.0:
            bumps.append((at, rng.uniform(0.5, 1.0), twists * rng.choice((-1, 1)) * rng.uniform(0.6, 1.0)))
            at += rng.uniform(3.0, 6.0)

    def base(bar: float) -> float:
        for index in range(len(keys) - 1):
            a, b = keys[index], keys[index + 1]
            if a[0] <= bar <= b[0]:
                u = (bar - a[0]) / (b[0] - a[0]) if b[0] > a[0] else 1.0
                how = b[2] if len(b) > 2 else ease
                pa, pb = _travel(info, a[1]), _travel(info, b[1])
                return pa + (pb - pa) * _eased(u, how)
        return _travel(info, keys[-1][1])

    def place(bar: float) -> float:
        window = min(1.0, (bar - start) / 1.0, (end - bar) / 1.0)
        wander = sum(weight * math.sin(2 * math.pi * bar / period + phase) for period, phase, weight in waves)
        twist = sum(size * math.sin(math.pi * (bar - at) / width) for at, width, size in bumps if at <= bar <= at + width)
        return min(1.0, max(0.0, base(bar) + window * (drift * wander + twist)))

    count = int(round((end - start) * STEPS * 4))
    points = [(start + index / (STEPS * 4), place(start + index / (STEPS * 4))) for index in range(count + 1)]
    tolerance = 0.01
    kept = _fitted(points, tolerance)
    while len(kept) - 1 > most and tolerance < 0.32:
        tolerance *= 2
        kept = _fitted(points, tolerance)
    for (x0, y0), (x1, y1) in zip(kept, kept[1:]):
        if abs(y1 - y0) < 0.002:
            lane(sect, param, _value(info, y0), bar=x0, track=track)
        else:
            lane(sect, param, frm=_value(info, y0), to=_value(info, y1), bar=x0, bars=x1 - x0, track=track)
    TAKES.append({"section": sect["name"], "knob": f"{track}.{param}" if track else param, "bars": [start, end],
                  "pieces": len(kept) - 1, "within": tolerance})
    return len(kept) - 1


# Every hand written: its section, knob, stretch, pieces and how close the
# line keeps to the hand (a share of the knob's travel).
TAKES: list[dict] = []


# --- sharing loops, and the file -------------------------------------------------------------


def share_loops(song: dict) -> int:
    """Every section's loop of a track that plays exactly as an earlier
    section's says "shares" with the first that has it, as the game writes a
    loop shared (SHARE, SHARE WITH). Returns how many."""
    first: dict[tuple, str] = {}
    shared = 0
    for sect in song["sections"]:
        for listed in sect["tracks"]:
            listed.pop("shares", None)
            if not listed.get("notes"):
                continue
            key = (listed["id"], length_of(sect, listed["id"]), json.dumps(sorted(listed["notes"])))
            if key in first:
                listed["shares"] = first[key]
                shared += 1
            else:
                first[key] = sect["name"]
    return shared


def tidy(song: dict) -> None:
    """Each section's changes in the order they start (as the game keeps them),
    its rules' lists in order, and no more changes than a section holds."""
    for sect in song["sections"]:
        if "changes" in sect:
            sect["changes"].sort(key=lambda change: change["bar"])
            if not sect["changes"]:
                sect.pop("changes")
        for track in sect.get("beats", {}):
            sect["beats"][track] = sorted(set(sect["beats"][track]))
        if "silent" in sect:
            sect["silent"] = sorted(set(sect["silent"]))
        assert len(sect.get("changes", [])) <= MOST_CHANGES, (
            f"{song['name']}, {sect['name']}: {len(sect['changes'])} changes, more than a section holds"
        )
        for listed in sect["tracks"]:
            listed["notes"] = sorted(listed.get("notes", []), key=lambda note: (note[0], note[1]))


def text(song: dict) -> str:
    """The song as a file: a track's sound over lines, each section's track and
    change on a line of its own."""
    lines = ["{"]
    head = [key for key in song if key not in ("tracks", "sections", "arrangement")]
    for key in head:
        lines.append(f'  "{key}": {json.dumps(song[key])},')
    lines.append('  "tracks": [')
    tracks = []
    for listed in song["tracks"]:
        params = ",\n".join(f'        "{name}": {json.dumps(value)}' for name, value in listed["params"].items())
        tracks.append(f'    {{\n      "id": "{listed["id"]}",\n      "patch": {json.dumps(listed["patch"])},\n'
                      f'      "params": {{\n{params}\n      }}\n    }}')
    lines.append(",\n".join(tracks))
    lines.append("  ],")
    lines.append('  "sections": [')
    sections = []
    for sect in song["sections"]:
        fields = []
        for key, value in sect.items():
            if key == "tracks":
                rows = ",\n".join("        " + json.dumps(listed) for listed in value)
                fields.append(f'      "tracks": [\n{rows}\n      ]')
            elif key == "changes":
                rows = ",\n".join("        " + json.dumps(change) for change in value)
                fields.append(f'      "changes": [\n{rows}\n      ]')
            else:
                fields.append(f'      "{key}": {json.dumps(value)}')
        sections.append("    {\n" + ",\n".join(fields) + "\n    }")
    lines.append(",\n".join(sections))
    lines.append("  ],")
    lines.append(f'  "arrangement": {json.dumps(song["arrangement"])}')
    lines.append("}")
    return "\n".join(lines) + "\n"


def length(song: dict) -> tuple[int, str]:
    """Bars and m:ss, top to end."""
    bars = {sect["name"]: sect.get("bars", 0) or 4 for sect in song["sections"]}
    total = sum(bars[name] for name in song["arrangement"])
    seconds = round(total * 4 * 60 / song["tempo"])
    return total, f"{seconds // 60}:{seconds % 60:02d}"


def count_changes(song: dict) -> dict[str, int]:
    return {sect["name"]: len(sect.get("changes", [])) for sect in song["sections"]}
