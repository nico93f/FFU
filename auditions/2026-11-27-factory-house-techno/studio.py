"""Writing a studio session as music, and getting presses out of it.

A `Session` is what `play.py` plays: lines of (seconds after the one before,
what), as in package H's `sessions.py`. Its helpers say what a producer would
do ("put these hats on the drum machine, these velocities") and add the
presses a player would make for it, part by part, so the session reads as a
recipe and plays as one. Nothing here touches the song: every line is a
`tools/shot.sh --input` entry (or `go NAME`, `shot`, `say TEXT`).

What the helpers know about the instruments (all from their "As built"
sections, `docs/specs/03-gear-in-the-world.md` and
`docs/specs/08-easy-instruments.md`):

- The drum machine (`studio_drums`): `step:V:C` puts a hit at velocity 100
  (127 with Shift held), the wheel over a hit moves its velocity by 8 a click
  (a scripted wheel is never fine), `bar:B` holds the bar the pads show,
  `length` then `bar:B` sets how many bars the drums have, `voice:V` chooses a
  voice, `knob:0` to `knob:7` its first page (sound, level, tune, decay,
  character, reverb, swing, feel), `page:1` from the first page is the
  engine's mix page (level, pan, duck, vel>amp, mute, echo, reverb).
- The keyboard (`studio_keyboard`): `track:0` to `track:2` (bass, keys,
  lead), `step:S` chooses a step of the bar on the pads and a key then writes
  a note there (several keys, a chord), `note:0` velocity (4 a click),
  `note:1` length (1 a click), `note:2` chance (5 a click), `key:K` the K-th
  key from the lowest: the track's home C less an octave (bass C0, keys C2,
  lead C3) unless OCTAVE moved it.
"""

from __future__ import annotations

GEAR = {
    "pot": "pot", "laptop": "studio_laptop", "lug": "lug", "chord_bar": "chord_bar",
    "crank": "crank", "keyboard": "studio_keyboard", "drums": "studio_drums",
}
VOICES = ["kick", "snare", "clap", "hat", "open_hat", "tom", "perc", "cymbal"]
SYNTHS = ["bass", "keys", "lead"]
# The lowest key of the studio keyboard for each synth track, OCTAVE at 0.
KEY_BASE = {"bass": 12, "keys": 36, "lead": 48}
KEY_COUNT = 37
NOTE_NAMES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
# A synth track's pages of knobs on the keyboard, as `DialBank.build` lays
# them out from the engine's description (the mix page first). Checked
# against `tools/render.sh --describe-json`.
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


class Session:
    def __init__(self) -> None:
        self.lines: list[tuple[float, str]] = []
        self.gear: str | None = None
        # The drum machine: which bar the pads show, how many bars.
        self._drum_bar = 0
        # The keyboard: the track, the chosen step (bar, step) or None, the
        # bar on the pads, the sticky note values, the page per track.
        self._kb_track = "bass"
        self._kb_chosen: tuple[int, int] | None = None
        self._kb_bar = 0
        self._kb_velocity = PLAIN
        self._kb_length = 1
        self._kb_chance = 100
        self._kb_pages = {name: 0 for name in SYNTHS}
        self._kb_octave = {name: 0 for name in SYNTHS}

    # --- plain lines ---------------------------------------------------------------

    def say(self, text: str) -> None:
        """A line of the recipe in plain words, for what follows."""
        self.lines.append((0.0, "say " + text))

    def go(self, name: str, wait: float = 0.4) -> None:
        self.lines.append((wait, "go " + name))
        self.gear = name
        self.lines.append((0.5, "pause"))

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

    # --- the drum machine ------------------------------------------------------------

    def drum_bar(self, bar: int) -> None:
        """The pads show that bar (held)."""
        assert self.gear == "drums"
        self.tap(f"bar:{bar}")
        self._drum_bar = bar

    def drum_length(self, bars: int) -> None:
        """The drums that many bars long: LENGTH, then the bar button. New
        empty bars are filled with a copy of what was there."""
        assert self.gear == "drums"
        self.tap("length")
        self.tap(f"bar:{bars - 1}")

    def hits(self, voice: str, pattern: dict[int, int], bar: int | None = None) -> None:
        """Hits on one voice, step -> velocity, in the bar on the pads (or
        `bar`). 100 is a plain tap, 127 a tap with Shift held, anything else
        a tap and the wheel over the hit, 8 a click (the velocity lands on
        100 plus a multiple of 8)."""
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

    def unhit(self, voice: str, steps: list[int], bar: int | None = None) -> None:
        """Take hits away (a tap on a pad that has one)."""
        if bar is not None and bar != self._drum_bar:
            self.drum_bar(bar)
        for step in steps:
            self.tap(f"step:{VOICES.index(voice)}:{step}")

    def retouch(self, voice: str, pattern: dict[int, int], bar: int | None = None) -> None:
        """Change how hard existing hits are: clicks of the wheel, by how
        far from where they are (`pattern` is step -> clicks)."""
        if bar is not None and bar != self._drum_bar:
            self.drum_bar(bar)
        for step, clicks in sorted(pattern.items()):
            self.wheel(f"step:{VOICES.index(voice)}:{step}", clicks)

    def view_taps(self, view: int, voice: str, taps: dict[int, int], bar: int | None = None) -> None:
        """In a view of the pads (1 chance, 2 repeat, 3 nudge), press hits
        that many times each: a press steps chance through 100 75 50 25 %,
        repeat through x1 x2 x3 x4, nudge through 0, 20 late, 20 early. The
        view's button again goes back to the hits."""
        if bar is not None and bar != self._drum_bar:
            self.drum_bar(bar)
        self.tap(f"mode:{view}")
        for step, count in sorted(taps.items()):
            for _ in range(count):
                self.tap(f"step:{VOICES.index(voice)}:{step}")
        self.tap(f"mode:{view}")

    def voice_knob(self, voice: str, knob: str, clicks: int) -> None:
        """A knob of the voice's first page (sound, level, tune, decay,
        character, reverb, swing, feel): choose the voice by its pad, turn."""
        self.tap(f"voice:{VOICES.index(voice)}")
        self.wheel(f"knob:{DRUM_FIRST.index(knob)}", clicks)

    def voice_mix(self, voice: str, settings: dict[str, int]) -> None:
        """Knobs of the voice's mix page (pan, duck, echo...): choose the
        voice, the next page, turn, and back to the first page."""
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

    def kb_length(self, bars: int) -> None:
        """LENGTH, then a bar button: the three synth tracks that long."""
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
        """The note knobs, sticky: what the next notes get. Turned with an
        empty step chosen (or none), so they rewrite nothing."""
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
        """Write notes (names: "A1", "C4") on a step of a bar: the bar on
        the pads, the step chosen, the note knobs set, a key each."""
        self.kb_bar(bar)
        if self._kb_chosen != (bar, step):
            self.tap(f"step:{step}")
            self._kb_chosen = (bar, step)
        self.kb_values(velocity, length, chance)
        for name in notes:
            self.tap(self.kb_key_of(pitch(name)))

    def kb_swap(self, bar: int, step: int, old: list[str], new: list[str], velocity: int | None = None,
                length: int | None = None) -> None:
        """Replace notes on a step: the old keys pressed again take them off
        (the step is then empty, so the note knobs rewrite nothing), the new
        ones go on."""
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
        """OCTAVE - or + on the track being played: its keys move by octaves."""
        self.kb_live()
        for _ in range(abs(by)):
            self.tap("octave:1" if by > 0 else "octave:-1")
        self._kb_octave[self._kb_track] += by

    def kb_sound(self, clicks: int) -> None:
        """SOUND < or > that many times: the next sound in the library."""
        for _ in range(abs(clicks)):
            self.tap("sound:1" if clicks > 0 else "sound:-1")

    def kb_param(self, name: str, clicks: int) -> None:
        """Turn one of the track's engine knobs: KNOBS < > to its page (the
        shorter way round), then the wheel over its knob."""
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
