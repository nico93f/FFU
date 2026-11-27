"""Writing a studio session that makes a full song, and getting presses out
of it (iteration 7, package F: lo-fi, boom bap, dub and the studio loops).

A `Session` is what `play.py` plays: lines of (seconds after the one before,
what), as in package H's `sessions.py`. Its helpers say what a producer would
do ("this section eight bars, the kick muted on its last bar, the echo thrown
on its last beat") and add the presses a player would make for it, so the
session reads as a recipe and plays as one. Nothing here touches the song:
every line is a `tools/shot.sh --input` entry (or `go NAME`, `shot`, `say
TEXT`).

The drum machine's and the keyboard's helpers are the house and techno
agent's (`auditions/2026-11-27-factory-house-techno/studio.py`), copied as
they are. New here:

- `load(title)`: the song list over the game (the key left of 1), the song
  of that title chosen with the arrow keys and Enter: it loads into the party
  and the studio, which shares it until the first change in the studio.
- The studio laptop's two pages, and the ARRANGE page (docs/specs/
  11-song-structure.md, "As built by package B"): blocks chosen with the
  arrow keys, NEW, COPY, AGAIN, REMOVE and MOVE by their keys, names from the
  list (1 to 8) or typed, lengths by the wheel over the length readout, mutes
  by a track's row, a bar's column or a cell, and the five lanes dragged and
  tapped. The page's state is kept here as a model (`Arrangement`), so that a
  press is only ever made on a spot the page shows.
- `wipe(gear)`: an instrument's red button, twice (the Lug's takes the bass
  of the section shown, the Chord Bar's the keys, the Crank's the lead).
"""

from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent

GEAR = {
    "pot": "pot", "laptop": "studio_laptop", "lug": "lug", "chord_bar": "chord_bar",
    "crank": "crank", "keyboard": "studio_keyboard", "drums": "studio_drums",
}
VOICES = ["kick", "snare", "clap", "hat", "open_hat", "tom", "perc", "cymbal"]
SYNTHS = ["bass", "keys", "lead"]
TRACKS = VOICES + SYNTHS
# The lowest key of the studio keyboard for each synth track, OCTAVE at 0.
KEY_BASE = {"bass": 12, "keys": 36, "lead": 48}
KEY_COUNT = 37
NOTE_NAMES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
SYNTH_PAGES = [
    ["level", "pan", "duck", "vel_amp", "mute", "echo", "reverb"],
    ["swing", "offset"],
    ["osc1_shape", "osc1_level", "osc2_shape", "osc2_level", "osc2_semi", "osc2_detune", "fm"],
    ["fm_env", "fm_decay", "noise", "tine", "tine_semi", "tine_decay", "glide"],
    ["wave_table", "wave_position", "wave_vel", "wave_env", "wave_lfo", "wave_unison", "wave_detune", "wave_width"],
    ["wave_attack", "wave_decay", "wave_sustain", "wave_release", "wave_lfo_shape", "wave_lfo_rate", "wave_lfo_sync"],
    ["cutoff", "resonance", "filter_env", "filter_attack", "filter_decay", "filter_sustain", "filter_release",
     "filter_key"],
    ["attack", "decay", "sustain", "release", "vel_tone"],
    ["lfo_shape", "lfo_rate", "lfo_sync", "lfo_pitch", "lfo_filter", "lfo_amp", "lfo_pan"],
    ["spread", "chorus", "chorus_rate"],
]
DRUM_FIRST = ["sound", "level", "tune", "decay", "character", "reverb", "swing", "feel"]
DRUM_MIX = ["level", "pan", "duck", "vel_amp", "mute", "echo", "reverb"]

TAP = 0.12
PLAIN = 100
ACCENT = 127
GHOST = 45
NOTCH = 8

# The ARRANGE page's names (`Section.NAMES`), on the keys 1 to 8.
NAMES = ["INTRO", "VERSE", "CHORUS", "BUILD", "DROP", "BREAK", "BRIDGE", "OUTRO"]
# Its lanes, and the shapes a stretch takes as it is tapped (the first is
# what a drag makes).
LANES = ["FILTER", "LOWS", "HIGHS", "ECHO", "GATE"]
SHAPES = {
    "FILTER": ["OPENS", "CLOSES", "SHUT"],
    "LOWS": ["IN", "OUT", "ON"],
    "HIGHS": ["IN", "OUT", "ON"],
    "ECHO": ["ON"],
    "GATE": ["ON"],
}
# The letters a typed name may have, by the key that types them.
TYPED_KEYS = {" ": "Space", "-": "Minus"}


def pitch(name: str) -> int:
    """MIDI pitch of a note name: "A1" is 33, "F#3" is 54, "Bb2" is 46."""
    letter = name[0].upper()
    rest = name[1:]
    shift = 0
    while rest and rest[0] in "#b":
        shift += 1 if rest[0] == "#" else -1
        rest = rest[1:]
    return (int(rest) + 1) * 12 + NOTE_NAMES.index(letter) + shift


def note_name(value: int) -> str:
    return f"{NOTE_NAMES[value % 12]}{value // 12 - 1}"


# --- the song list, as the game reads it (`SongList.entries`) ----------------------------


def song_list() -> list[tuple[str, str]]:
    """(title, file) of every song on the game's list, in its order: the
    shipped songs by file name, then the factory's by category and by when
    they were made and their title. The player's own come after these and
    are left out (nothing here needs them)."""
    found: list[tuple[str, str]] = []
    for file in sorted((ROOT / "songs").glob("*.json")):
        data = json.loads(file.read_text())
        found.append((data.get("name") or file.stem, str(file.relative_to(ROOT))))
    factory = ROOT / "factory" / "categories"
    for category in sorted(path.name for path in factory.iterdir() if path.is_dir()):
        songs = factory / category / "songs"
        if not songs.is_dir():
            continue
        made = []
        for folder in songs.iterdir():
            song = folder / "song.json"
            if not folder.is_dir() or not song.exists():
                continue
            about_file = folder / "about.json"
            about = json.loads(about_file.read_text()) if about_file.exists() else {}
            if str(about.get("verdict", "waiting")) == "thrown":
                continue
            title = about.get("title") or (folder.name.replace("-", " ").replace("_", " ").capitalize())
            made.append((str(about.get("made", "")), title, str(song.relative_to(ROOT))))
        made.sort(key=lambda item: (item[0], item[1]))
        found.extend((title, path) for _made, title, path in made)
    return found


def list_index(title: str) -> int:
    titles = [entry[0] for entry in song_list()]
    if title not in titles:
        raise SystemExit(f"{title!r} is not on the game's list of songs: {titles}")
    return titles.index(title)


# --- the ARRANGE page's state, as a model -----------------------------------------------


class Section:
    def __init__(self, name: str, bars: int, notes: set[int]) -> None:
        self.name = name
        self.bars = bars
        # The tracks with notes in it (each has a row on the page).
        self.notes = set(notes)
        # The bars muted, by track.
        self.mutes: dict[int, set[int]] = {}

    def copy(self) -> "Section":
        made = Section(self.name, self.bars, self.notes)
        made.mutes = {track: set(bars) for track, bars in self.mutes.items()}
        return made

    def rows(self) -> set[int]:
        return self.notes | {track for track, bars in self.mutes.items() if bars}

    def muted(self, track: int, bar: int) -> bool:
        return bar in self.mutes.get(track, set())


class Arrangement:
    """The song as blocks, as the page has it: `entries` are indices into
    `sections`; `chosen` the block chosen."""

    def __init__(self, loop: Section) -> None:
        self.sections: list[Section] = [loop]
        self.entries: list[int] = [0]
        self.chosen = 0

    def section(self) -> Section:
        return self.sections[self.entries[self.chosen]]

    def unique(self, name: str, keep: int = -1) -> str:
        """The name a section gets: a second DROP is DROP 2 (`Song.unique_name`)."""
        taken = {section.name for index, section in enumerate(self.sections) if index != keep}
        if name not in taken:
            return name
        number = 2
        while f"{name} {number}" in taken:
            number += 1
        return f"{name} {number}"

    def bars(self) -> int:
        return sum(self.sections[index].bars for index in self.entries)


# --- the session ---------------------------------------------------------------------------


class Session:
    def __init__(self) -> None:
        self.lines: list[tuple[float, str]] = []
        self.gear: str | None = None
        self._drum_bar = 0
        self._kb_track = "bass"
        self._kb_chosen: tuple[int, int] | None = None
        self._kb_bar = 0
        self._kb_velocity = PLAIN
        self._kb_length = 1
        self._kb_chance = 100
        self._kb_pages = {name: 0 for name in SYNTHS}
        self._kb_octave = {name: 0 for name in SYNTHS}
        # The laptop: its page, and the song's arrangement.
        self._page = "chords"
        self.song: Arrangement | None = None

    # --- plain lines ---------------------------------------------------------------

    def say(self, text: str) -> None:
        """A line of the recipe in plain words, for what follows."""
        self.lines.append((0.0, "say " + text))

    def go(self, name: str, wait: float = 0.4) -> None:
        if self.gear == "keyboard":
            self.kb_live()
        self.lines.append((wait, "go " + name))
        self.gear = name
        self.lines.append((0.5, "pause"))
        # Another section may be shown now: the bar on the pads is pressed
        # again before anything is written.
        if name == "drums":
            self._drum_bar = -1
        if name == "keyboard":
            self._kb_chosen = None
            self._kb_bar = -1

    def shot(self, wait: float = 0.5) -> None:
        self.lines.append((wait, "shot"))

    def pause(self, seconds: float) -> None:
        self.lines.append((seconds, "pause"))

    def press(self, what: str, wait: float = TAP) -> None:
        self.lines.append((wait, what))

    def tap(self, part: str, wait: float = TAP) -> None:
        self.press(f"tap={GEAR[self.gear]}/{part}", wait)

    def key(self, name: str, wait: float = TAP) -> None:
        self.press(f"key={name}", wait)

    def wheel(self, part: str, clicks: int, wait: float = TAP) -> None:
        if clicks:
            self.press(f"wheel={GEAR[self.gear]}/{part}*{clicks}", wait)

    def wipe(self, gear: str) -> None:
        """The instrument's red button, twice: the notes of its own tracks
        in the section shown go."""
        self.go(gear)
        self.key("0", 0.2)
        self.key("0", 0.2)
        self.pause(0.2)

    # --- loading a song from the list ----------------------------------------------

    def load(self, title: str, loop_file: str) -> None:
        """The song list over the game (the key left of 1): Home, Down to the
        song, Enter. It plays in the party and the studio shares it; the
        laptop's PLAY then makes it the studio's own, stopped. `loop_file` is
        read for the tracks that have notes (the rows on the ARRANGE page)."""
        index = list_index(title)
        self.say(f"The song list (the key left of 1): {title}, Enter. It loads into the party and the studio.")
        self.key("QuoteLeft", 0.6)
        self.key("Home", 0.15)
        for _ in range(index):
            self.key("Down", 0.07)
        self.key("Enter", 0.15)
        self.pause(0.6)
        path = ROOT / loop_file
        if path.name == "song.json" and (path.parent / "loop.json").exists():
            # The full song is kept there now: the loop is beside it.
            path = path.parent / "loop.json"
        song = json.loads(path.read_text())
        notes = {TRACKS.index(track["id"]) for track in song["tracks"] if track.get("notes")}
        self.song = Arrangement(Section("LOOP", max(1, song.get("length", 64) // 16), notes))

    # --- the studio laptop ---------------------------------------------------------

    def laptop(self, page: str) -> None:
        """At the laptop, on its CHORDS or ARRANGE page (A switches)."""
        if self.gear != "laptop":
            self.go("laptop")
        if self._page != page:
            self.key("A", 0.25)
            self._page = page
            self.pause(0.3)

    def stop_here(self) -> None:
        """PLAY on the laptop: the shared song becomes the studio's own, and
        stops."""
        self.laptop(self._page)
        self.key("Space", 0.2)
        self.pause(0.4)

    def chords(self, keys: str) -> None:
        """On the chords page, for the section shown: keys of the laptop
        (`1` to `7` a chord into the next bar, `Q`... a named progression)."""
        self.laptop("chords")
        for name in keys.split():
            self.key(name, 0.15)
        self.pause(0.2)

    # --- the ARRANGE page ------------------------------------------------------------

    def _arrange(self) -> Arrangement:
        self.laptop("arrange")
        assert self.song is not None
        return self.song

    def choose(self, entry: int) -> None:
        """The block of that entry chosen (Left and Right)."""
        song = self._arrange()
        entry = max(0, min(entry, len(song.entries) - 1))
        while song.chosen < entry:
            self.key("Right", 0.1)
            song.chosen += 1
        while song.chosen > entry:
            self.key("Left", 0.1)
            song.chosen -= 1

    def choose_section(self, name: str, which: int = 0) -> None:
        """The first (or `which`-th) block of the section called that."""
        song = self._arrange()
        found = [entry for entry, index in enumerate(song.entries) if song.sections[index].name == name]
        self.choose(found[which])

    def copy(self) -> None:
        """COPY: a copy of the chosen section after it, its own, chosen."""
        song = self._arrange()
        here = song.section().copy()
        here.name = song.unique(here.name)
        song.sections.append(here)
        song.entries.insert(song.chosen + 1, len(song.sections) - 1)
        self.key("C", 0.15)
        song.chosen += 1

    def again(self) -> None:
        """AGAIN: the chosen section once more after itself, linked."""
        song = self._arrange()
        song.entries.insert(song.chosen + 1, song.entries[song.chosen])
        self.key("R", 0.15)
        song.chosen += 1

    def move(self, by: int) -> None:
        """The chosen block moved later (or earlier), a neighbour at a time."""
        song = self._arrange()
        step = 1 if by > 0 else -1
        for _ in range(abs(by)):
            to = song.chosen + step
            song.entries[song.chosen], song.entries[to] = song.entries[to], song.entries[song.chosen]
            song.chosen = to
            self.key("BracketRight" if step > 0 else "BracketLeft", 0.12)

    def name(self, title: str) -> None:
        """The chosen section's name: from the list (its number key) or
        typed (T, the letters, Enter)."""
        song = self._arrange()
        index = song.entries[song.chosen]
        if title in NAMES:
            self.key(str(NAMES.index(title) + 1), 0.15)
        else:
            self.key("T", 0.15)
            for letter in title:
                self.key(TYPED_KEYS.get(letter, letter.upper()), 0.08)
            self.key("Enter", 0.15)
        song.sections[index].name = song.unique(title, index)

    def length(self, bars: int) -> None:
        """The chosen section that many bars: the wheel over the length, 4
        bars a notch; 2 bars is 4 shortened (halved); 1 is 2 shortened."""
        song = self._arrange()
        here = song.section()
        if bars < 4:
            if here.bars != 4:
                self.length(4)
            steps = {2: 1, 1: 2}[bars]
            for _ in range(steps):
                self.key("Minus", 0.15)
        else:
            assert bars % 4 == 0, "a length the scripted wheel can reach is a multiple of 4"
            if here.bars < 4:
                # +4 from under four bars goes to four.
                self.key("Equal", 0.15)
                here.bars = 4
            self.wheel("length", (bars - here.bars) // 4, 0.15)
        here.bars = bars

    def mute(self, tracks: list[str] | str, bars: list[int] | range | None = None) -> None:
        """Those tracks muted on those bars (counted from 1) of the chosen
        section; all its bars if none are named. A whole row is one tap on
        the track's name; otherwise a tap a cell."""
        song = self._arrange()
        here = song.section()
        names = [tracks] if isinstance(tracks, str) else tracks
        wanted = set(range(here.bars)) if bars is None else {bar - 1 for bar in bars}
        for track_name in names:
            track = TRACKS.index(track_name)
            if track not in here.rows():
                continue
            have = here.mutes.get(track, set())
            if wanted == set(range(here.bars)) and not have:
                self.tap(f"row:{track}", 0.1)
                here.mutes[track] = set(wanted)
                continue
            for bar in sorted(wanted - have):
                self.tap(f"mute:{track}:{bar}", 0.1)
            here.mutes[track] = have | wanted

    def mute_but(self, keep: list[str] | str, bars: list[int] | range | None = None) -> None:
        """Every track with a row muted on those bars, but these."""
        song = self._arrange()
        kept = [keep] if isinstance(keep, str) else keep
        others = [TRACKS[track] for track in sorted(song.section().rows()) if TRACKS[track] not in kept]
        self.mute(others, bars)

    def only_on(self, track_name: str, bars: list[int]) -> None:
        """A track heard only on those bars (from 1): its row muted with a tap
        on its name, then those bars let play again, a cell each (a crash
        once in sixteen bars)."""
        song = self._arrange()
        here = song.section()
        track = TRACKS.index(track_name)
        assert not here.mutes.get(track)
        self.tap(f"row:{track}", 0.1)
        here.mutes[track] = set(range(here.bars))
        for bar in bars:
            self.tap(f"mute:{track}:{bar - 1}", 0.1)
            here.mutes[track].discard(bar - 1)

    def mute_bars(self, bars: list[int] | range, keep: list[str] | str = ()) -> None:
        """Whole bars muted (counted from 1): a tap on the bar's number mutes
        every track with a row; then the ones to keep are let play again,
        a cell each."""
        song = self._arrange()
        here = song.section()
        kept = {TRACKS.index(name) for name in ([keep] if isinstance(keep, str) else keep)}
        for bar in bars:
            rows = here.rows()
            if not all(here.muted(track, bar - 1) for track in rows):
                self.tap(f"column:{bar - 1}", 0.1)
                for track in rows:
                    here.mutes.setdefault(track, set()).add(bar - 1)
            for track in sorted(kept & rows):
                if here.muted(track, bar - 1):
                    self.tap(f"mute:{track}:{bar - 1}", 0.1)
                    here.mutes[track].discard(bar - 1)

    def lane(self, lane: str, first: int, last: int, shape: str | None = None) -> None:
        """A stretch on a lane over bars `first` to `last` (from 1, both
        counted): dragged along them (its first shape), then tapped on to
        the shape wanted. A stretch of one bar is a tap (not the echo's: a tap
        there throws the last beat)."""
        self._arrange()
        number = LANES.index(lane)
        shapes = SHAPES[lane]
        shape = shape or shapes[0]
        if first == last:
            assert lane != "ECHO", "one bar of echo held: use a drag of two, or `throw`"
            self.tap(f"fx:{number}:{first - 1}", 0.12)
        else:
            self.press(f"tap={GEAR['laptop']}/fx:{number}:{first - 1}+", 0.12)
            self.press(f"move={GEAR['laptop']}/fx:{number}:{last - 1}", 0.06)
            self.press(f"tap={GEAR['laptop']}/fx:{number}:{last - 1}-", 0.06)
        for _ in range(shapes.index(shape)):
            self.tap(f"fx:{number}:{first - 1}", 0.12)

    def throw(self, bar: int) -> None:
        """The echo thrown on the last beat of that bar (from 1)."""
        self._arrange()
        self.tap(f"fx:{LANES.index('ECHO')}:{bar - 1}", 0.12)

    def sections(self, plan: list[tuple[str, int]]) -> None:
        """From the loop alone, the song's sections in order, each a copy
        of the loop (copied before anything in it changes): the loop's own
        section named and sized first, then COPY, a name and a length for
        each of the rest."""
        song = self._arrange()
        assert len(song.entries) == 1
        self.say("ARRANGE: the loop named " + plan[0][0] + ", then COPY for each section after it, named and "
                 "made as long as it plays: " + ", ".join(f"{name} {bars}" for name, bars in plan) + ".")
        for index, (title, bars) in enumerate(plan):
            if index > 0:
                self.copy()
            self.name(title)
            self.length(bars)

    def repeat(self, title: str, at: int) -> None:
        """The section called that once more (AGAIN, linked), moved to
        entry `at`."""
        song = self._arrange()
        self.choose_section(title)
        self.again()
        self.move(at - song.chosen)

    def notes_in(self, track: str, section: str | None = None) -> None:
        """The model learns that a track has notes now in a section (or the
        chosen one): it has a row there."""
        song = self._arrange()
        here = song.section() if section is None else next(s for s in song.sections if s.name == section)
        here.notes.add(TRACKS.index(track))

    def no_notes_in(self, track: str) -> None:
        song = self._arrange()
        song.section().notes.discard(TRACKS.index(track))

    # --- the drum machine ------------------------------------------------------------

    def drum_bar(self, bar: int) -> None:
        """The pads show that bar (held)."""
        assert self.gear == "drums"
        self.tap(f"bar:{bar}")
        self._drum_bar = bar

    def drum_length(self, bars: int) -> None:
        assert self.gear == "drums"
        self.tap("length")
        self.tap(f"bar:{bars - 1}")

    def hits(self, voice: str, pattern: dict[int, int], bar: int | None = None) -> None:
        """Hits on one voice, step -> velocity, in the bar on the pads (or
        `bar`, from 0). 100 is a plain tap, 127 a tap with Shift held, 45 a
        tap with GHOST lit, anything else a tap and the wheel over the hit, 8
        a click."""
        assert self.gear == "drums"
        if bar is not None and bar != self._drum_bar:
            self.drum_bar(bar)
        row = VOICES.index(voice)
        ghosts = [step for step, velocity in pattern.items() if velocity == GHOST]
        accents = [step for step, velocity in pattern.items() if velocity >= 120]
        for step, velocity in sorted(pattern.items()):
            if velocity == GHOST or velocity >= 120:
                continue
            part = f"step:{row}:{step}"
            self.tap(part)
            self.wheel(part, round((velocity - PLAIN) / NOTCH))
        if accents:
            self.key("Shift+")
            for step in sorted(accents):
                self.tap(f"step:{row}:{step}")
            self.key("Shift-")
        if ghosts:
            self.tap("ghost")
            for step in sorted(ghosts):
                self.tap(f"step:{row}:{step}")
            self.tap("ghost")

    def repeats(self, voice: str, steps: list[int], bar: int, times: int = 1) -> None:
        """In the REPEAT view of the pads, these hits pressed `times` times
        each (x2, x3, x4); the view's button again goes back to the hits."""
        if bar != self._drum_bar:
            self.drum_bar(bar)
        self.tap("mode:2")
        for step in steps:
            for _ in range(times):
                self.tap(f"step:{VOICES.index(voice)}:{step}")
        self.tap("mode:2")

    # --- the Chord Bar ---------------------------------------------------------------

    def chord_bar(self, rhythm: int, colour: int, strum: bool = False) -> None:
        """The Chord Bar's part for the section shown: its red button first
        (the keys there go, notes and part), then COLOUR and RHYTHM (which
        write its part, following the section's chords), and a slow swipe
        along the STRUM strip for a lazy roll."""
        self.wipe("chord_bar")
        self.tap(f"colour:{colour}", 0.2)
        self.tap(f"rhythm:{rhythm}", 0.2)
        if strum:
            self.press(f"tap={GEAR['chord_bar']}/strum:1+", 0.2)
            for at in (4, 8, 12, 14):
                self.press(f"move={GEAR['chord_bar']}/strum:{at}", 0.2)
            self.press(f"tap={GEAR['chord_bar']}/strum:14-", 0.1)
        self.pause(0.2)

    def unhit(self, voice: str, steps: list[int], bar: int | None = None) -> None:
        if bar is not None and bar != self._drum_bar:
            self.drum_bar(bar)
        for step in steps:
            self.tap(f"step:{VOICES.index(voice)}:{step}")

    def voice_knob(self, voice: str, knob: str, clicks: int) -> None:
        self.tap(f"voice:{VOICES.index(voice)}")
        self.wheel(f"knob:{DRUM_FIRST.index(knob)}", clicks)

    def voice_mix(self, voice: str, settings: dict[str, int]) -> None:
        self.tap(f"voice:{VOICES.index(voice)}")
        self.tap("page:1")
        for name, clicks in settings.items():
            self.wheel(f"knob:{DRUM_MIX.index(name)}", clicks)
        self.tap("page:-1")

    # --- the keyboard ------------------------------------------------------------------

    def kb_track(self, name: str) -> None:
        assert self.gear == "keyboard"
        self.kb_live()
        self.tap(f"track:{SYNTHS.index(name)}")
        self._kb_track = name
        self._kb_chosen = None

    def kb_live(self) -> None:
        """Back to playing live: the chosen pad again."""
        if self._kb_chosen is not None:
            self.tap(f"step:{self._kb_chosen[1]}")
            self._kb_chosen = None

    def kb_bar(self, bar: int) -> None:
        if bar == self._kb_bar:
            return
        self.tap(f"bar:{bar}")
        self._kb_bar = bar
        if self._kb_chosen is not None:
            self._kb_chosen = (bar, self._kb_chosen[1])

    def kb_values(self, velocity: int | None = None, length: int | None = None, chance: int | None = None) -> None:
        if velocity is not None and velocity != self._kb_velocity:
            clicks = round((velocity - self._kb_velocity) / 4)
            self.wheel("note:0", clicks)
            self._kb_velocity = max(1, min(127, self._kb_velocity + 4 * clicks))
        if length is not None and length != self._kb_length:
            self.wheel("note:1", length - self._kb_length)
            self._kb_length = length
        if chance is not None and chance != self._kb_chance:
            clicks = round((chance - self._kb_chance) / 5)
            self.wheel("note:2", clicks)
            self._kb_chance = max(1, min(100, self._kb_chance + 5 * clicks))

    def kb_key_of(self, value: int) -> str:
        base = KEY_BASE[self._kb_track] + 12 * self._kb_octave[self._kb_track]
        index = value - base
        assert 0 <= index < KEY_COUNT, f"{note_name(value)} is off the keyboard for {self._kb_track}"
        return f"key:{index}"

    def kb_notes(self, bar: int, step: int, notes: list[str], velocity: int | None = None,
                 length: int | None = None, chance: int | None = None) -> None:
        """Notes (names: "A1", "C4") on a step of a bar (from 0): the bar on
        the pads, the step chosen (a fresh, empty one, so that the note knobs
        turned next rewrite nothing), the note knobs, a key each."""
        self.kb_bar(bar)
        if self._kb_chosen != (bar, step):
            self.tap(f"step:{step}")
            self._kb_chosen = (bar, step)
        self.kb_values(velocity, length, chance)
        for name in notes:
            self.tap(self.kb_key_of(pitch(name)))

    def kb_line(self, bars: list[list[tuple]], velocity: int = PLAIN) -> None:
        """A line written a step at a time: for each bar (from 0) its notes as
        (step, name, length) or (step, name, length, velocity)."""
        for bar, notes in enumerate(bars):
            for note in notes:
                step, name, length = note[0], note[1], note[2]
                self.kb_notes(bar, step, [name], velocity=note[3] if len(note) > 3 else velocity, length=length)
        self.kb_live()

    def kb_param(self, name: str, clicks: int) -> None:
        self.kb_live()
        page = next(index for index, names in enumerate(SYNTH_PAGES) if name in names)
        here = self._kb_pages[self._kb_track]
        forward = (page - here) % len(SYNTH_PAGES)
        backward = (here - page) % len(SYNTH_PAGES)
        if forward <= backward:
            for _ in range(forward):
                self.tap("page:1")
        else:
            for _ in range(backward):
                self.tap("page:-1")
        self._kb_pages[self._kb_track] = page
        self.wheel(f"knob:{SYNTH_PAGES[page].index(name)}", clicks)

    # --- out ---------------------------------------------------------------------------

    def moments(self) -> list[tuple[float, str]]:
        """Absolute moments, the words and pauses dropped."""
        at = 0.0
        found = []
        for wait, what in self.lines:
            at += wait
            if not what.startswith("say ") and what != "pause":
                found.append((round(at, 3), what))
        return found

    def recipe(self) -> list[str]:
        return [what[4:] for _wait, what in self.lines if what.startswith("say ")]

    def seconds(self) -> float:
        return sum(wait for wait, _what in self.lines)

    def plan(self) -> list[str]:
        """The arrangement as made: "INTRO 4", "VERSE 8"..."""
        assert self.song is not None
        return [f"{self.song.sections[index].name} {self.song.sections[index].bars}" for index in self.song.entries]
