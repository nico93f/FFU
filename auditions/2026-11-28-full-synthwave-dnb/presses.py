"""Helpers for writing a studio session as presses, for the full songs of
synthwave and drum and bass (iteration 7, package F).

A session is lines of `(seconds after the one before, what)`, in the form of
package H's sessions (`auditions/2026-11-27-studio-loops/sessions.py`): `go
NAME` walks up to the studio's gear of that name and focuses on it (the walk
skipped: `chords-go` in `dev/chords.gd`), `say TEXT` is the recipe in plain
words for what follows, `shot` takes a picture, anything else is an entry of
`tools/shot.sh --input`: a key, or a part of the gear the player is at, by its
id. Nothing here sets the song: these only make presses.

The ARRANGE page's helpers plan their presses from what the page shows: the
song as it was saved at the end of the part before (the mutes on its grid, the
stretches on its lanes), the way a person reads the grid before tapping it.
"""

import json
from pathlib import Path

FRAME = 1.0 / 60.0
LAPTOP = "studio_laptop"
DRUMS = "studio_drums"
KEYBOARD = "studio_keyboard"
ROOT = Path(__file__).resolve().parent.parent.parent

# The engine's tracks, in order (`tools/render.sh --describe`).
TRACKS = ["kick", "snare", "clap", "hat", "open_hat", "tom", "perc", "cymbal", "bass", "keys", "lead"]
DRUM_TRACKS = TRACKS[:8]
# The ARRANGE page's lanes and their parameters (`SectionLanes`).
LANES = {"FILTER": 0, "LOWS": 1, "HIGHS": 2, "ECHO": 3, "GATE": 4}
LANE_PARAMS = ["cutoff", "lows", "highs", "throw", "gate"]
# A stretch's shapes, as words: the filter OPENS/CLOSES/SHUT, LOWS and HIGHS
# IN/OUT/ON, the echo and the gate ON, the echo's LAST BEAT.
SHAPES = {"IN": 0, "OPENS": 0, "OUT": 1, "CLOSES": 1, "ON": 2, "SHUT": 2, "LAST": 3}
NAMES = ["INTRO", "VERSE", "CHORUS", "BUILD", "DROP", "BREAK", "BRIDGE", "OUTRO"]


def go(name: str, wait: float = 0.3) -> list:
    return [(wait, f"go {name}")]


def say(text: str) -> list:
    return [(0.0, f"say {text}")]


def tap(part: str, wait: float = 0.2) -> list:
    return [(wait, f"tap={part}")]


def key(name: str, wait: float = 0.2) -> list:
    return [(wait, f"key={name}")]


def keys(*names: str, wait: float = 0.2) -> list:
    return [(wait, f"key={name}") for name in names]


def wheel(part: str, clicks: int, wait: float = 0.2) -> list:
    return [(wait, f"wheel={part}*{clicks}")] if clicks else []


def shot(wait: float = 0.4) -> list:
    return [(wait, "shot")]


def typed(text: str) -> list:
    """A name typed on the computer keyboard (the page's TYPE, a slot's name)."""
    names = {" ": "Space", "-": "Minus"}
    return [(0.12, f"key={names.get(letter, letter.upper())}") for letter in text]


# --- the song list ---------------------------------------------------------------------------


def song_list() -> list[tuple[str, str]]:
    """The game's list of songs as `SongList.entries()` reads it now, as
    (title, file): the shipped songs by file name, then the factory's by
    category and when made (the player's own come after, and are left out)."""
    found = []
    for file in sorted((ROOT / "songs").glob("*.json")):
        data = json.loads(file.read_text())
        found.append((data.get("name") or file.stem, str(file.relative_to(ROOT))))
    categories = ROOT / "factory" / "categories"
    for category in sorted(path.name for path in categories.iterdir() if path.is_dir()):
        made = []
        songs = categories / category / "songs"
        if not songs.is_dir():
            continue
        for folder in songs.iterdir():
            if not (folder / "song.json").exists():
                continue
            about = {}
            if (folder / "about.json").exists():
                about = json.loads((folder / "about.json").read_text())
            if about.get("verdict", "waiting") == "thrown":
                continue
            title = about.get("title") or ""
            if not title:
                words = folder.name.replace("-", " ").replace("_", " ")
                title = words[:1].upper() + words[1:]
            made.append((str(about.get("made", "")), title, str((folder / "song.json").relative_to(ROOT))))
        made.sort(key=lambda item: (item[0], item[1]))
        found += [(title, file) for _made, title, file in made]
    return found


def pick(title: str) -> list:
    """The list of songs over the game (the key left of 1), the pointer on a
    song and Enter: it loads into the party and the studio."""
    titles = [entry[0] for entry in song_list()]
    if title not in titles:
        raise SystemExit(f"{title!r} is not on the song list: {titles}")
    return [(0.3, "key=QuoteLeft"), (0.5, f"hover=songs/row:{titles.index(title)}"), (0.3, "key=Enter")]


# --- the ARRANGE page ------------------------------------------------------------------------


def laptop(part: str, wait: float = 0.2) -> list:
    return tap(f"{LAPTOP}/{part}", wait)


def block(entry: int) -> list:
    return laptop(f"block:{entry}", 0.25)


def length_to(now: int, bars: int) -> list:
    """The chosen section made `bars` long by the wheel over its length (4
    bars a click, 1 with Shift)."""
    lines = []
    fours, ones = divmod(bars - now, 4)
    if fours < 0 and ones:
        fours, ones = fours + 1, ones - 4
    lines += wheel(f"{LAPTOP}/length", fours, 0.25)
    if ones:
        lines += [(0.15, "key=Shift+")] + wheel(f"{LAPTOP}/length", ones, 0.1) + [(0.1, "key=Shift-")]
    return lines


def _runs(changing: list[int], passable: set[int]) -> list[list[int]]:
    """Runs of bars to drag along: each starts on a bar that changes, and may
    pass over bars already as wanted."""
    runs: list[list[int]] = []
    for bar in sorted(changing):
        if runs and all(b in passable for b in range(runs[-1][-1] + 1, bar)):
            runs[-1] += list(range(runs[-1][-1] + 1, bar + 1))
        else:
            runs.append([bar])
    return runs


def drag(kind: str, row: int, bars: list[int]) -> list:
    """A press on the first cell, a slide along the row over the others, a
    release on the last; one cell is a tap."""
    if len(bars) == 1:
        return laptop(f"{kind}:{row}:{bars[0]}", 0.2)
    lines = [(0.2, f"tap={LAPTOP}/{kind}:{row}:{bars[0]}+")]
    for bar in bars[1:]:
        lines.append((2 * FRAME, f"move={LAPTOP}/{kind}:{row}:{bar}"))
    lines.append((2 * FRAME, f"tap={LAPTOP}/{kind}:{row}:{bars[-1]}-"))
    return lines


def bars_of(spec) -> set[int]:
    """Bars from 1 as the plans write them ("1-8", "4,8", 3, [1, 9]), as bars
    from 0."""
    if spec is None or spec == "":
        return set()
    if isinstance(spec, int):
        return {spec - 1}
    if isinstance(spec, (list, tuple, set)):
        found = set()
        for item in spec:
            found |= bars_of(item)
        return found
    found = set()
    for piece in str(spec).split(","):
        piece = piece.strip()
        if "-" in piece:
            low, high = piece.split("-")
            found |= set(range(int(low) - 1, int(high)))
        elif piece:
            found.add(int(piece) - 1)
    return found


def section_of(song: dict, name: str) -> dict:
    for section in song["sections"]:
        if section["name"] == name:
            return section
    raise SystemExit(f"no section {name!r} in {[s['name'] for s in song['sections']]}")


def rows_of(section: dict) -> list[str]:
    """The tracks with a row on the grid: notes in the section, or a mute."""
    with_notes = {track["id"] for track in section.get("tracks", []) if track.get("notes")}
    muted = {name for name, bars in (section.get("mutes") or {}).items() if bars}
    return [name for name in TRACKS if name in with_notes or name in muted]


def mutes(song: dict, name: str, wanted: dict) -> list:
    """The presses on the grid that make section `name`'s mutes `wanted`
    ({track: bars from 1}), for every track with notes there: a track not
    named plays all through. Read from the song as the page shows it."""
    section = section_of(song, name)
    bars = section.get("bars") or 4
    now = {track: set(found) for track, found in (section.get("mutes") or {}).items()}
    with_notes = {track["id"] for track in section.get("tracks", []) if track.get("notes")}
    lines = []
    for track in TRACKS:
        if track not in with_notes:
            continue
        row = TRACKS.index(track)
        current = {bar for bar in now.get(track, set()) if bar < bars}
        target = {bar for bar in bars_of(wanted.get(track)) if bar < bars}
        to_mute = sorted(target - current)
        to_play = sorted(current - target)
        for run in _runs(to_mute, target):
            lines += drag("mute", row, run)
        everything = set(range(bars))
        for run in _runs(to_play, everything - target):
            lines += drag("mute", row, run)
    return lines


def tidy(song: dict, name: str) -> list:
    """Rows of tracks with no notes in section `name` that are there only for
    mutes left on them (FROM A LOOP mutes whole groups): a tap on the row's
    name mutes it all through, a second lets it all play, and the row goes."""
    section = section_of(song, name)
    length = section.get("bars") or 4
    with_notes = {track["id"] for track in section.get("tracks", []) if track.get("notes")}
    lines = []
    for track, bars in (section.get("mutes") or {}).items():
        if bars and track not in with_notes:
            row = TRACKS.index(track)
            # Muted all through already: one tap lets it play (and the row
            # goes, so a second would land on whatever is there then).
            whole = set(range(length)) <= set(bars)
            lines += laptop(f"row:{row}", 0.2) * (1 if whole else 2)
    return lines


def lanes(song: dict, name: str, wanted: list | None) -> list:
    """The presses on the lanes that give section `name` the stretches
    `wanted` ([(lane, from bar, to bar (from 1, both counted), shape)]): a
    lane that changes is cleared (a tap on its name) and drawn again. None
    leaves the section's lanes as they are."""
    if wanted is None:
        return []
    section = section_of(song, name)
    have = {LANE_PARAMS.index(change["param"]) for change in section.get("changes") or []
            if change.get("track") is None and change["param"] in LANE_PARAMS}
    by_lane: dict[int, list] = {}
    for lane, first, last, shape in wanted:
        by_lane.setdefault(LANES[lane], []).append((first - 1, last - 1, SHAPES[shape]))
    lines = []
    for lane in sorted(have | set(by_lane)):
        if lane in have:
            lines += laptop(f"lane:{lane}", 0.25)
        for first, last, shape in by_lane.get(lane, []):
            if shape == SHAPES["LAST"] or first == last:
                lines += laptop(f"fx:{lane}:{first}", 0.25)
            else:
                lines += [(0.25, f"tap={LAPTOP}/fx:{lane}:{first}+"),
                          (3 * FRAME, f"move={LAPTOP}/fx:{lane}:{last}"),
                          (3 * FRAME, f"tap={LAPTOP}/fx:{lane}:{last}-")]
            first_shape = 2 if lane in (3, 4) else 0
            if shape != SHAPES["LAST"]:
                for _ in range(shape - first_shape):
                    lines += laptop(f"fx:{lane}:{first}", 0.25)
    return lines


def every_section(song: dict, entries: list[str], wanted_mutes: dict, wanted_lanes: dict) -> list:
    """Each section of the song in turn, by its first block: the mutes it is
    to have (where named), its rows of empty tracks tidied away, and its lanes
    (where named), with a picture after each."""
    lines = []
    for name in dict.fromkeys(entries):
        section_lines = []
        if name in wanted_mutes:
            section_lines += mutes(song, name, wanted_mutes[name])
        section_lines += tidy(song, name)
        section_lines += lanes(song, name, wanted_lanes.get(name))
        if section_lines:
            lines += block(entries.index(name)) + section_lines + shot(0.3)
    return lines


# --- the instruments -------------------------------------------------------------------------

NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def low(name: str) -> int:
    """A note's key on the studio keyboard showing the bass, counted from its
    lowest (C0): "A1" is 21, "Bb1" 22, "F#2" 30."""
    pitch = NOTE[name[0]]
    rest = name[1:]
    while rest and rest[0] in "#b":
        pitch += 1 if rest[0] == "#" else -1
        rest = rest[1:]
    return pitch + 12 * int(rest)


def clear_track(track: int) -> list:
    """The studio keyboard's track (0 bass, 1 keys, 2 lead) emptied in the
    section shown: CLEAR twice, with no step chosen."""
    return tap(f"{KEYBOARD}/track:{track}", 0.4) + tap(f"{KEYBOARD}/clear", 0.3) + tap(f"{KEYBOARD}/clear", 0.25)


def note_length(now: int, steps: int) -> list:
    """The keyboard's note LENGTH knob from `now` to `steps` (a step a click)."""
    return wheel(f"{KEYBOARD}/note:1", steps - now, 0.25)


def velocity_by(notches: int) -> list:
    """The keyboard's VELOCITY knob, 4 a click (with no step chosen)."""
    return wheel(f"{KEYBOARD}/note:0", notches, 0.25)


def chords(*degrees: int) -> list:
    """On the laptop's chords page (from ARRANGE and back): bar 1 chosen, the
    chords typed from there, one a bar (1 is the key's first chord)."""
    lines = key("A", 0.3) + laptop("bar:0", 0.3)
    for degree in degrees:
        lines += key(str(degree), 0.2)
    return lines + key("A", 0.3)


def notes_by_steps(notes: list[tuple[int, int, int]]) -> list:
    """Notes written by steps on the studio keyboard, on the track it shows:
    (bar, step, key) each, key counted from the keyboard's lowest; then Enter
    (back to playing live). The keyboard's note knobs say how long and hard."""
    lines = []
    shown_bar = None
    chosen = None
    for bar, step, which in notes:
        if bar != shown_bar:
            lines += tap(f"{KEYBOARD}/bar:{bar}", 0.2)
            shown_bar = bar
            if chosen is not None:
                chosen = (bar, chosen[1])
        if chosen != (bar, step):
            lines += tap(f"{KEYBOARD}/step:{step}", 0.15)
            chosen = (bar, step)
        lines += tap(f"{KEYBOARD}/key:{which}", 0.15)
    return lines + key("Enter", 0.2)


def hits(voice: int, steps_by_bar: dict[int, list[int]], gap: float = 0.15) -> list:
    """Hits tapped on the drum machine's step pads, a bar at a time (a tap on
    an empty pad puts a hit, on a hit takes it away)."""
    lines = []
    for bar, steps in steps_by_bar.items():
        lines += tap(f"{DRUMS}/bar:{bar}", 0.2)
        for step in steps:
            lines += tap(f"{DRUMS}/step:{voice}:{step}", gap)
    return lines


def clear_voice(voice: int) -> list:
    """A drum voice chosen (its pad played) and every hit of it taken away
    in the section shown: CLEAR twice."""
    return tap(f"{DRUMS}/voice:{voice}", 0.4) + tap(f"{DRUMS}/clear", 0.3) + tap(f"{DRUMS}/clear", 0.25)


def roll(voice: int) -> list:
    """A four-bar roll on a drum voice that has been cleared, written on the
    step pads: GHOST quarters in bar 1 and eighths in bar 2, plain sixteenths
    in bar 3, ACCENT sixteenths in bar 4, whose second half is struck twice a
    step (the REPEAT view, a tap on each: x2)."""
    lines = tap(f"{DRUMS}/ghost", 0.3)
    lines += hits(voice, {0: [0, 4, 8, 12], 1: [0, 2, 4, 6, 8, 10, 12, 14]}, 0.12)
    lines += tap(f"{DRUMS}/ghost", 0.2)
    lines += hits(voice, {2: list(range(16))}, 0.1)
    lines += tap(f"{DRUMS}/accent", 0.2)
    lines += hits(voice, {3: list(range(16))}, 0.1)
    lines += tap(f"{DRUMS}/accent", 0.2)
    lines += tap(f"{DRUMS}/mode:2", 0.3)
    for step in range(8, 16):
        lines += tap(f"{DRUMS}/step:{voice}:{step}", 0.12)
    return lines + tap(f"{DRUMS}/mode:2", 0.3)
