"""Neon coast: every press that makes it, from the studio's empty song.

Each line is `(seconds after the one before, what)`, in the form of package H's
sessions (`auditions/2026-11-27-studio-loops/sessions.py`): `go NAME` walks up
to the studio's gear of that name and focuses on it, `say TEXT` is the recipe in
plain words for what follows (for the listening page and the presses file),
`shot` takes a picture, anything else is an entry of `tools/shot.sh --input`.
Played by `auditions/2026-11-27-factory-synthwave-dnb/make.py --play`.
"""

TITLE = "Neon coast"
CATEGORY = "synthwave"

TAP = 0.15  # between two taps of a run of step pads


def taps(*ids: str, gap: float = TAP) -> list:
    return [(gap, f"tap={i}") for i in ids]


def drums(voice: int, *columns: int) -> list:
    return taps(*(f"studio_drums/step:{voice}:{c}" for c in columns))


def bass_bar(bar: int, key: int, columns: tuple) -> list:
    # The bar on the keyboard's pads, then for each step: choose it, play the key.
    lines = [(0.2, f"tap=studio_keyboard/bar:{bar}")]
    for c in columns:
        lines += [(TAP, f"tap=studio_keyboard/step:{c}"), (TAP, f"tap=studio_keyboard/key:{key}")]
    return lines


BEATS = (0, 4, 8, 12)
ANDS = (2, 6, 10, 14)
# The keyboard's keys for the bass, from its lowest (C0): A1 F1 C2 G1, and an octave up.
ROOTS = (21, 17, 24, 19)

LINES = [
    (0.4, "go laptop"),
    (0.0, "say Laptop: SCALE once (C minor), KEY - three times (A minor), the chords typed 1 6 3 7 (Am F C G: "
     "i VI III VII), FASTER four times (104)."),
    (0.5, "key=C"),
    (0.3, "key=Z"), (0.2, "key=Z"), (0.2, "key=Z"),
    (0.3, "key=1"), (0.2, "key=6"), (0.2, "key=3"), (0.2, "key=7"),
    (0.3, "key=Period"), (0.2, "key=Period"), (0.2, "key=Period"), (0.2, "key=Period"),
    (0.6, "shot"),

    (0.3, "go drums"),
    (0.0, "say Drum machine, bar 1 on the pads: KICK on 1 and 3, SNARE and CLAP on 2 and 4, HAT on every eighth; "
     "GHOST on, HAT on every sixteenth between, GHOST off. LENGTH, BAR 4 (the bar copied to all four). Then BAR 1: "
     "CYMBAL (the crash) on 1; BAR 2 and BAR 4: KICK on the and of 3; BAR 4: TOM on the last three sixteenths."),
    (0.5, "tap=studio_drums/step:0:0"),
    *drums(0, 8),
    *drums(1, 4, 12),
    *drums(2, 4, 12),
    *drums(3, 0, 2, 4, 6, 8, 10, 12, 14),
    (0.2, "tap=studio_drums/ghost"),
    *drums(3, 1, 3, 5, 7, 9, 11, 13, 15),
    (0.2, "tap=studio_drums/ghost"),
    (0.3, "tap=studio_drums/length"),
    (0.3, "tap=studio_drums/bar:3"),
    (0.3, "tap=studio_drums/bar:0"),
    *drums(7, 0),
    (0.2, "tap=studio_drums/bar:1"),
    *drums(0, 10),
    (0.2, "tap=studio_drums/bar:3"),
    *drums(0, 10),
    *drums(5, 13, 14, 15),
    (0.0, "say Drum machine, the sounds: SNARE: REVERB up 10, DECAY down 6. CLAP (the gate: six bursts 40 ms apart "
     "and a short tail, a plateau that stops dead): TUNE up 4, DECAY down 16, SHARP down 15, REVERB up 7; KNOBS > "
     "three times (the AMP page), BURSTS up 2, SPREAD up 26 (all the way); KNOBS < three times. KICK: LEVEL up 5 (all the "
     "way), DECAY down 8, DRIVE up 16; KNOBS > three times, CLICK up 15; back. HAT: LEVEL up 4; KNOBS >, PAN up 5; back. PLAY."),
    (0.3, "tap=studio_drums/voice:1"),
    (0.3, "wheel=studio_drums/knob:5*10"),
    (0.2, "wheel=studio_drums/knob:3*-6"),
    (0.3, "tap=studio_drums/voice:2"),
    (0.3, "wheel=studio_drums/knob:2*4"),
    (0.2, "wheel=studio_drums/knob:3*-16"),
    (0.2, "wheel=studio_drums/knob:4*-15"),
    (0.2, "wheel=studio_drums/knob:5*7"),
    (0.2, "tap=studio_drums/page:1"), (0.2, "tap=studio_drums/page:1"), (0.2, "tap=studio_drums/page:1"),
    (0.2, "wheel=studio_drums/knob:0*2"),
    (0.2, "wheel=studio_drums/knob:1*26"),
    (0.2, "tap=studio_drums/page:-1"), (0.2, "tap=studio_drums/page:-1"), (0.2, "tap=studio_drums/page:-1"),
    (0.3, "tap=studio_drums/voice:0"),
    (0.3, "wheel=studio_drums/knob:1*5"),
    (0.2, "wheel=studio_drums/knob:3*-8"),
    (0.2, "wheel=studio_drums/knob:4*16"),
    (0.2, "tap=studio_drums/page:1"), (0.2, "tap=studio_drums/page:1"), (0.2, "tap=studio_drums/page:1"),
    (0.2, "wheel=studio_drums/knob:3*15"),
    (0.2, "tap=studio_drums/page:-1"), (0.2, "tap=studio_drums/page:-1"), (0.2, "tap=studio_drums/page:-1"),
    (0.3, "tap=studio_drums/voice:3"),
    (0.3, "wheel=studio_drums/knob:1*4"),
    (0.2, "tap=studio_drums/page:1"),
    (0.2, "wheel=studio_drums/knob:1*5"),
    (0.2, "tap=studio_drums/page:-1"),
    (0.3, "key=Space"),
    (0.8, "shot"),

    (0.3, "go keyboard"),
    (0.0, "say Studio keyboard: BASS, SOUND back twice (Pluck bass), the note LENGTH knob up one (two steps). Then by "
     "steps, a bar at a time (BAR 1 to 4 on the pads, a step pad, then a key): the root on every beat, A1, F1, C2, "
     "G1; Enter, VELOCITY down three notches; the octave over it on every and, A2, F2, C3, G2; Enter. Its DUCK up "
     "10 notches (the pump), LEVEL down 5; KNOBS > six times (FILTER), CUTOFF up 5, RESO up 8 (a little bite); "
     "KNOBS < six times."),
    (0.5, "tap=studio_keyboard/track:0"),
    (0.3, "tap=studio_keyboard/sound:-1"),
    (0.3, "tap=studio_keyboard/sound:-1"),
    (0.3, "wheel=studio_keyboard/note:1*1"),
    *[line for bar, key in enumerate(ROOTS) for line in bass_bar(bar, key, BEATS)],
    (0.3, "key=Enter"),
    (0.3, "wheel=studio_keyboard/note:0*-3"),
    *[line for bar, key in enumerate(ROOTS) for line in bass_bar(bar, key + 12, ANDS)],
    (0.3, "key=Enter"),
    (0.3, "wheel=studio_keyboard/knob:2*10"),
    (0.2, "wheel=studio_keyboard/knob:0*-5"),
    *[(0.2, "tap=studio_keyboard/page:1")] * 6,
    (0.2, "wheel=studio_keyboard/knob:0*5"),
    (0.2, "wheel=studio_keyboard/knob:1*8"),
    *[(0.2, "tap=studio_keyboard/page:-1")] * 6,
    (0.8, "shot"),

    (0.3, "go chord_bar"),
    (0.0, "say Chord Bar: PAD (Warm pad), HOLD, COLOUR down one (PLAIN: triads)."),
    (0.5, "tap=chord_bar/sound:3"),
    (0.4, "tap=chord_bar/rhythm:0"),
    (0.3, "key=Q"),
    (0.8, "shot"),

    (0.3, "go crank"),
    (0.0, "say Crank: PLUCK five times (Folded pluck), UP, 1/16, RANGE 1, REC, turned for five bars, REC off."),
    (0.5, "tap=crank/sound:1"),
    (0.3, "tap=crank/sound:1"),
    (0.3, "tap=crank/sound:1"),
    (0.3, "tap=crank/sound:1"),
    (0.3, "tap=crank/sound:1"),
    (0.3, "tap=crank/shape:0"),
    (0.3, "tap=crank/rate:3"),
    (0.3, "key=1"),
    (0.3, "key=R"),
    (0.3, "key=C+"),
    (4.0, "shot"),
    (8.8, "key=C-"),
    (0.5, "key=R"),
    (1.0, "shot"),

    (0.3, "go keyboard"),
    (0.0, "say Studio keyboard, the pad: KEYS, SOUND back four times (Supersaw chords: seven detuned saws, a stab), "
     "its LEVEL down 5 and DUCK up 10 (the pad pumps too); KNOBS > six times (FILTER), F SUSTAIN up 15; KNOBS > "
     "once (AMP), ATTACK up 28, SUSTAIN up 25, RELEASE up 7: the stab becomes a pad that swells in; KNOBS < seven "
     "times."),
    (0.5, "tap=studio_keyboard/track:1"),
    *[(0.3, "tap=studio_keyboard/sound:-1")] * 4,
    (0.3, "wheel=studio_keyboard/knob:0*-5"),
    (0.2, "wheel=studio_keyboard/knob:2*10"),
    *[(0.2, "tap=studio_keyboard/page:1")] * 6,
    (0.2, "wheel=studio_keyboard/knob:5*15"),
    (0.2, "tap=studio_keyboard/page:1"),
    (0.2, "wheel=studio_keyboard/knob:0*28"),
    (0.2, "wheel=studio_keyboard/knob:2*25"),
    (0.2, "wheel=studio_keyboard/knob:3*7"),
    *[(0.2, "tap=studio_keyboard/page:-1")] * 7,
    (1.5, "shot"),
]
