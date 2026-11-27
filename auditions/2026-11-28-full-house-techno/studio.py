"""Writing a studio session as music, and getting presses out of it: the
validation run's `Session` (`../2026-11-27-factory-house-techno/studio.py`)
with the studio laptop's ARRANGE page added (iteration 7, package B), timed
in frames instead of seconds.

A `Session` is what `play.py` plays: lines of (frames after the one before,
what). Its helpers say what a producer would do ("this section is sixteen
bars, the bass muted all through, the filter opening over its last eight")
and add the presses a player would make for it, part by part. Nothing here
touches the song: every line is a `tools/shot.sh --input` entry (or `go
NAME`, `shot`, `say TEXT`, `load TITLE`).

What the helpers know about the instruments (from their "As built"
sections, `docs/specs/03-gear-in-the-world.md`, `docs/specs/08-easy-instruments.md`
and `docs/specs/11-song-structure.md`, package B):

- The drum machine (`studio_drums`): `step:V:C` puts a hit at velocity 100
  (127 with Shift held), the wheel over a hit moves its velocity by 8 a click,
  `bar:B` holds the bar the pads show, `voice:V` chooses a voice, `knob:0`
  to `knob:7` its first page, `mode:V` a view of the pads (1 chance, 2
  repeat).
- The keyboard (`studio_keyboard`): `track:0` to `track:2` (bass, keys,
  lead), `step:S` chooses a step of the bar on the pads and a key then writes
  a note there, `note:0` velocity (4 a click), `note:1` length (1 a click),
  `note:2` chance (5 a click), `key:K` the K-th key from the lowest: the
  track's home C less an octave (bass C0, keys C2, lead C3) unless OCTAVE
  moved it. `wipe` twice: the red button, which empties the three synth
  tracks of the section the keyboard is on.
- The laptop (`studio_laptop`): on its chords page `play`, the chord keys 1
  to 7; A flips to ARRANGE, whose spots are `block:E`, `length` (the wheel:
  4 bars a click), `row:T`, `mute:T:B`, `fx:L:B`, and keys C (copy), R
  (again), [ and ] (move), 1 to 8 (a name from the list), T (type a name).
  A spot is there only while the page shows it (a row only for a track with
  notes in the section, or a mute; a cell only for a bar of the section), so
  the helpers keep a model of the page and refuse to press what is not on it.

Tracks are by the engine's index: 0 kick, 1 snare, 2 clap, 3 hat, 4 open
hat, 5 tom, 6 perc, 7 cymbal, 8 bass, 9 keys, 10 lead. Lanes: 0 FILTER, 1
LOWS, 2 HIGHS, 3 ECHO, 4 GATE. Bars and steps count from 0 in the code; the
`say` lines count bars from 1, as the plans do.
"""

from __future__ import annotations

GEAR = {
    "pot": "pot", "laptop": "studio_laptop", "lug": "lug", "chord_bar": "chord_bar",
    "crank": "crank", "keyboard": "studio_keyboard", "drums": "studio_drums",
}
VOICES = ["kick", "snare", "clap", "hat", "open_hat", "tom", "perc", "cymbal"]
SYNTHS = ["bass", "keys", "lead"]
TRACKS = VOICES + SYNTHS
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
SECTION_NAMES = ["INTRO", "VERSE", "CHORUS", "BUILD", "DROP", "BREAK", "BRIDGE", "OUTRO"]
LANES = ["FILTER", "LOWS", "HIGHS", "ECHO", "GATE"]
FILTER, LOWS, HIGHS, ECHO, GATE = range(5)
# The shapes a stretch drawn along a lane goes through when tapped.
SHAPES = {FILTER: ["OPENS", "CLOSES", "SHUT"], LOWS: ["IN", "OUT", "ON"], HIGHS: ["IN", "OUT", "ON"],
          ECHO: ["ON"], GATE: ["ON"]}

# Frames between presses (at 60 a second). A tap is down one frame and up
# the next.
TAP = 4
MOVE = 1
WALK = 30
PLAIN = 100
NOTCH = 8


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


def track(name: str) -> int:
    return TRACKS.index(name)


def runs(bars: list[int]) -> list[tuple[int, int]]:
    """Consecutive bars as (first, last) runs."""
    found: list[tuple[int, int]] = []
    for bar in sorted(set(bars)):
        if found and bar == found[-1][1] + 1:
            found[-1] = (found[-1][0], bar)
        else:
            found.append((bar, bar))
    return found


class Section:
    """What the page shows of one section: its name, bars, the tracks with a
    row, the mutes."""

    def __init__(self, name: str, bars: int, rows: set[int]) -> None:
        self.name = name
        self.bars = bars
        self.rows = set(rows)
        self.mutes: dict[int, set[int]] = {}

    def copy(self) -> "Section":
        made = Section(self.name, self.bars, self.rows)
        made.mutes = {key: set(value) for key, value in self.mutes.items()}
        return made

    def has_row(self, index: int) -> bool:
        return index in self.rows or bool(self.mutes.get(index))


class Session:
    def __init__(self, title: str, loop_rows: set[int], loop_bars: int = 4) -> None:
        self.lines: list[tuple[int, str]] = []
        self.gear: str | None = None
        self.title = title
        # The drum machine: which bar the pads show.
        self._drum_bar = 0
        # The keyboard.
        self._kb_track = "bass"
        self._kb_chosen: tuple[int, int] | None = None
        self._kb_bar = 0
        self._kb_velocity = PLAIN
        self._kb_length = 1
        self._kb_chance = 100
        self._kb_pages = {name: 0 for name in SYNTHS}
        self._kb_octave = {name: 0 for name in SYNTHS}
        # The ARRANGE page: the sections by index, the arrangement, the entry
        # chosen, the page showing.
        self.sections: list[Section] = [Section("LOOP", loop_bars, loop_rows)]
        self.order: list[int] = [0]
        self.chosen = 0
        self.arranging = False

    # --- plain lines ---------------------------------------------------------------

    def say(self, text: str) -> None:
        """A line of the recipe in plain words, for what follows."""
        self.lines.append((0, "say " + text))

    def go(self, name: str) -> None:
        """Walk up to the studio's gear of that name and focus on it (the
        laptop's page stays as it was left)."""
        self.lines.append((12, "go " + name))
        self.gear = name
        self.lines.append((WALK, "pause"))

    def shot(self, wait: int = 20) -> None:
        self.lines.append((wait, "shot"))

    def pause(self, frames: int) -> None:
        self.lines.append((frames, "pause"))

    def press(self, what: str, wait: int = TAP) -> None:
        self.lines.append((wait, what))

    def tap(self, part: str, wait: int = TAP) -> None:
        self.press(f"tap={GEAR[self.gear]}/{part}", wait)

    def key(self, name: str, wait: int = TAP) -> None:
        self.press(f"key={name}", wait)

    def wheel(self, part: str, clicks: int, wait: int = TAP) -> None:
        if clicks:
            self.press(f"wheel={GEAR[self.gear]}/{part}*{clicks}", wait)

    def load(self, index: int, title: str) -> None:
        """The list of songs (the key left of 1), Home, Down to the song,
        Enter: it loads into both rooms. `index` is its place on the list."""
        self.say(f"The list of songs (the key left of 1): {title}, loaded into the party and the studio.")
        self.key("QuoteLeft", 10)
        self.key("Home", 10)
        for _ in range(index):
            self.key("Down", 3)
        self.key("Enter", 6)
        self.pause(20)

    # --- the drum machine ------------------------------------------------------------

    def drum_reset(self) -> None:
        """The pads back on bar 1 (another section is shown)."""
        assert self.gear == "drums"
        self.tap("bar:0")
        self._drum_bar = 0

    def drum_bar(self, bar: int) -> None:
        assert self.gear == "drums"
        self.tap(f"bar:{bar}")
        self._drum_bar = bar

    def hits(self, voice: str, pattern: dict[int, int], bar: int | None = None) -> None:
        """Hits on one voice, step -> velocity, in the bar on the pads (or
        `bar`). 100 is a plain tap, 127 a tap with Shift held, anything else
        a tap and the wheel over the hit, 8 a click."""
        assert self.gear == "drums"
        if bar is not None and bar != self._drum_bar:
            self.drum_bar(bar)
        row = VOICES.index(voice)
        for step, velocity in sorted(pattern.items()):
            part = f"step:{row}:{step}"
            if velocity >= 120:
                self.key("Shift+")
                self.tap(part)
                self.key("Shift-")
            else:
                self.tap(part)
                self.wheel(part, round((velocity - PLAIN) / NOTCH))
        self._note_row(track(voice))

    def view_taps(self, view: int, voice: str, taps: dict[int, int], bar: int | None = None) -> None:
        """In a view of the pads (1 chance, 2 repeat, 3 nudge), press hits
        that many times each, then back to the hits."""
        if bar is not None and bar != self._drum_bar:
            self.drum_bar(bar)
        self.tap(f"mode:{view}")
        for step, count in sorted(taps.items()):
            for _ in range(count):
                self.tap(f"step:{VOICES.index(voice)}:{step}")
        self.tap(f"mode:{view}")

    # --- the keyboard ------------------------------------------------------------------

    def kb_reset(self) -> None:
        """Back to live and bar 1 on the pads (another section is shown)."""
        assert self.gear == "keyboard"
        self.kb_live()
        self.tap("bar:0")
        self._kb_bar = 0

    def kb_track(self, name: str) -> None:
        assert self.gear == "keyboard"
        self.kb_live()
        self.tap(f"track:{SYNTHS.index(name)}")
        self._kb_track = name
        self._kb_chosen = None

    def kb_live(self) -> None:
        if self._kb_chosen is not None:
            self.tap(f"step:{self._kb_chosen[1]}")
            self._kb_chosen = None

    def kb_length(self, bars: int) -> None:
        """LENGTH, then a bar button: the three synth tracks of the section
        that many bars long (a part that follows the chords becomes notes by
        hand)."""
        self.kb_live()
        self.tap("length")
        self.tap(f"bar:{bars - 1}")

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
        self.kb_bar(bar)
        if self._kb_chosen != (bar, step):
            self.tap(f"step:{step}")
            self._kb_chosen = (bar, step)
        self.kb_values(velocity, length, chance)
        for name in notes:
            self.tap(self.kb_key_of(pitch(name)))
        self._note_row(track(self._kb_track))

    def kb_swap(self, bar: int, step: int, old: list[str], new: list[str], velocity: int | None = None,
                length: int | None = None) -> None:
        self.kb_bar(bar)
        if self._kb_chosen != (bar, step):
            self.tap(f"step:{step}")
            self._kb_chosen = (bar, step)
        for name in old:
            self.tap(self.kb_key_of(pitch(name)))
        self.kb_values(velocity, length)
        for name in new:
            self.tap(self.kb_key_of(pitch(name)))

    def kb_octave(self, by: int) -> None:
        self.kb_live()
        for _ in range(abs(by)):
            self.tap("octave:1" if by > 0 else "octave:-1")
        self._kb_octave[self._kb_track] += by

    def kb_sound(self, clicks: int) -> None:
        for _ in range(abs(clicks)):
            self.tap("sound:1" if clicks > 0 else "sound:-1")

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

    def kb_wipe(self) -> None:
        """The red button twice: the section's bass, keys and lead emptied."""
        assert self.gear == "keyboard"
        self.kb_live()
        self.tap("wipe")
        self.tap("wipe")
        here = self.here()
        for name in SYNTHS:
            here.rows.discard(track(name))

    # --- the laptop's chords page --------------------------------------------------------

    def chords(self, keys: str) -> None:
        """On the chords page (the section chosen on ARRANGE), the chord keys
        typed in order: bar 1, 2... of the section's progression."""
        assert self.gear == "laptop"
        if self.arranging:
            self.key("A")
            self.arranging = False
        for chord in keys:
            self.key(chord, 6)

    # --- the ARRANGE page ----------------------------------------------------------------

    def arrange(self) -> None:
        """The screen's page flipped to ARRANGE (A)."""
        assert self.gear == "laptop"
        if not self.arranging:
            self.key("A", 10)
            self.arranging = True

    def here(self) -> Section:
        return self.sections[self.order[self.chosen]]

    def _note_row(self, index: int) -> None:
        self.here().rows.add(index)

    def _arr_tap(self, part: str, wait: int = TAP) -> None:
        assert self.gear == "laptop" and self.arranging
        self.tap(part, wait)

    def choose(self, entry: int) -> None:
        """A block chosen: the instruments then edit its section."""
        assert 0 <= entry < len(self.order)
        self._arr_tap(f"block:{entry}")
        self.chosen = entry

    def copy(self) -> None:
        """COPY (C): a copy of the chosen section after it, chosen."""
        assert self.arranging
        self.key("C")
        made = self.here().copy()
        self.sections.append(made)
        self.order.insert(self.chosen + 1, len(self.sections) - 1)
        self.chosen += 1

    def again(self) -> None:
        """AGAIN (R): the same section once more after itself, chosen."""
        assert self.arranging
        self.key("R")
        self.order.insert(self.chosen + 1, self.order[self.chosen])
        self.chosen += 1

    def move(self, by: int) -> None:
        """The chosen block moved earlier or later ([ and ]), one at a time."""
        assert self.arranging
        step = 1 if by > 0 else -1
        for _ in range(abs(by)):
            self.key("BracketRight" if step > 0 else "BracketLeft")
            to = self.chosen + step
            self.order[self.chosen], self.order[to] = self.order[to], self.order[self.chosen]
            self.chosen = to

    def name(self, name: str) -> None:
        """A name from the list (its number key), or typed (T, the letters,
        Enter)."""
        assert self.arranging
        if name in SECTION_NAMES:
            self.key(str(SECTION_NAMES.index(name) + 1))
        else:
            self.key("T")
            for letter in name:
                self.key("Space" if letter == " " else ("Minus" if letter == "-" else letter.upper()), 3)
            self.key("Enter")
        self.here().name = name

    def length(self, bars: int) -> None:
        """The chosen section's length: the wheel over the length, 4 bars a
        click (from a multiple of 4)."""
        here = self.here()
        assert self.arranging and bars % 4 == 0 and here.bars % 4 == 0
        self.wheel("length", (bars - here.bars) // 4)
        here.bars = bars

    def mute(self, name: str, bars: list[int] | str) -> None:
        """A track muted on bars of the chosen section (from 0): a tap for a
        bar on its own, a drag along the row for a run of them, a tap on the
        track's name for all of them ("all")."""
        here = self.here()
        index = track(name)
        assert here.has_row(index), f"{name} has no row in {here.name}"
        muted = here.mutes.setdefault(index, set())
        if bars == "all":
            assert not muted
            self._arr_tap(f"row:{index}")
            muted.update(range(here.bars))
            return
        for first, last in runs([bar for bar in bars if bar not in muted]):
            assert 0 <= first and last < here.bars, f"bar {last + 1} is past the end of {here.name}"
            if first == last:
                self._arr_tap(f"mute:{index}:{first}")
            else:
                self.press(f"tap={GEAR['laptop']}/mute:{index}:{first}+", TAP)
                for bar in range(first + 1, last + 1):
                    self.press(f"move={GEAR['laptop']}/mute:{index}:{bar}", MOVE)
                self.press(f"tap={GEAR['laptop']}/mute:{index}:{last}-", MOVE)
            muted.update(range(first, last + 1))

    def lane(self, lane: int, first: int, last: int | None = None, shape: str | None = None) -> None:
        """A stretch along a lane over bars `first` to `last` (from 0), in a
        shape: dragged (its first shape), then tapped round to the shape.
        The echo with no `last`: thrown on the bar's last beat (a tap)."""
        here = self.here()
        assert 0 <= first < here.bars and (last is None or last < here.bars)
        if last is None:
            assert lane == ECHO
            self._arr_tap(f"fx:{lane}:{first}")
            return
        if last == first:
            # A tap on an empty bar makes a stretch of that bar.
            self._arr_tap(f"fx:{lane}:{first}")
        else:
            self.press(f"tap={GEAR['laptop']}/fx:{lane}:{first}+", TAP)
            self.press(f"move={GEAR['laptop']}/fx:{lane}:{last}", MOVE)
            self.press(f"tap={GEAR['laptop']}/fx:{lane}:{last}-", MOVE)
        shapes = SHAPES[lane]
        for _ in range(shapes.index(shape or shapes[0])):
            self._arr_tap(f"fx:{lane}:{first}")

    # --- out ---------------------------------------------------------------------------

    def moments(self) -> list[tuple[int, str]]:
        """Absolute frames (from 1), the words and pauses dropped."""
        at = 0
        found = []
        for wait, what in self.lines:
            at += wait
            if not what.startswith("say ") and what != "pause":
                found.append((max(1, at), what))
        return found

    def recipe(self) -> list[str]:
        return [what[4:] for _wait, what in self.lines if what.startswith("say ")]

    def frames(self) -> int:
        return sum(wait for wait, _what in self.lines)

    def arrangement(self) -> list[str]:
        """The song as the page has it: each entry's name and bars."""
        return [f"{self.sections[index].name} {self.sections[index].bars}" for index in self.order]
