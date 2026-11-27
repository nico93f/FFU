"""Night bus, 174: every press that makes it, from the studio's empty song.

Each line is `(seconds after the one before, what)`, in the form of package H's
sessions (`auditions/2026-11-27-studio-loops/sessions.py`): `go NAME` walks up
to the studio's gear of that name and focuses on it, `say TEXT` is the recipe in
plain words for what follows, `shot` takes a picture, anything else is an entry
of `tools/shot.sh --input`. Played by
`auditions/2026-11-27-factory-synthwave-dnb/make.py --play night-bus-174`.
"""

TITLE = "Night bus, 174"
CATEGORY = "drum-and-bass"

TAP = 0.15


def taps(*ids: str, gap: float = TAP) -> list:
    return [(gap, f"tap={i}") for i in ids]


def drums(voice: int, *columns: int) -> list:
    return taps(*(f"studio_drums/step:{voice}:{c}" for c in columns))


# The keyboard's keys for the bass, from its lowest (C0): G1 C2 F1 Bb1.
ROOTS = (19, 24, 17, 22)


def bass_pass(step: int) -> list:
    # Bar 1 on the pads, the step chosen, its key; then each next bar button
    # carries the chosen step into that bar, and only the key is pressed.
    lines = [(0.2, "tap=studio_keyboard/bar:0"), (TAP, f"tap=studio_keyboard/step:{step}"),
             (TAP, f"tap=studio_keyboard/key:{ROOTS[0]}")]
    for bar in range(1, 4):
        lines += [(0.2, f"tap=studio_keyboard/bar:{bar}"), (TAP, f"tap=studio_keyboard/key:{ROOTS[bar]}")]
    return lines + [(0.3, "key=Enter")]


LINES = [
    (0.4, "go laptop"),
    (0.0, "say Laptop: NIGHT BUS (T: i iv VII III in C minor), KEY - five times (G minor: Gm Cm F Bb), the wheel "
     "over the trackpad 74 notches (174 BPM)."),
    (0.5, "key=T"),
    (0.3, "key=Z"), (0.2, "key=Z"), (0.2, "key=Z"), (0.2, "key=Z"), (0.2, "key=Z"),
    (0.3, "wheel=studio_laptop/pad*74"),
    (0.6, "shot"),

    (0.3, "go drums"),
    (0.0, "say Drum machine: KIT back one (Break). Bar 1 on the pads: KICK on 1 and on the and of 3; ACCENT on, "
     "SNARE on 2 and 4, ACCENT off; GHOST on, SNARE on the a of 2 and the e of 3, HAT on every beat, GHOST off, "
     "HAT on every and. LENGTH, BAR 2 (two bars, the second a copy). BAR 2: KICK on the a of 3 (into the snare), "
     "the SNARE ghost on the e of 3 taken off; GHOST on, SNARE and HAT on the last sixteenth, GHOST off; REPEAT "
     "view, that hat pressed once (x2, two thirty-seconds), REPEAT view off."),
    (0.5, "wheel=studio_drums/kit*-1"),
    (0.3, "tap=studio_drums/step:0:0"),
    *drums(0, 10),
    (0.2, "tap=studio_drums/accent"),
    *drums(1, 4, 12),
    (0.2, "tap=studio_drums/accent"),
    (0.2, "tap=studio_drums/ghost"),
    *drums(1, 7, 9),
    *drums(3, 0, 4, 8, 12),
    (0.2, "tap=studio_drums/ghost"),
    *drums(3, 2, 6, 10, 14),
    (0.3, "tap=studio_drums/length"),
    (0.3, "tap=studio_drums/bar:1"),
    (0.3, "tap=studio_drums/bar:1"),
    *drums(0, 11),
    *drums(1, 9),
    (0.2, "tap=studio_drums/ghost"),
    *drums(1, 15),
    *drums(3, 15),
    (0.2, "tap=studio_drums/ghost"),
    (0.3, "tap=studio_drums/mode:2"),
    *drums(3, 15),
    (0.3, "tap=studio_drums/mode:2"),
    (0.0, "say Drum machine, the levels: KICK chosen, LEVEL up 8 (all the way); HAT chosen, LEVEL up 6. PLAY."),
    (0.3, "tap=studio_drums/voice:0"),
    (0.3, "wheel=studio_drums/knob:1*8"),
    (0.3, "tap=studio_drums/voice:3"),
    (0.3, "wheel=studio_drums/knob:1*6"),
    (0.3, "key=Space"),
    (0.8, "shot"),

    (0.3, "go keyboard"),
    (0.0, "say Studio keyboard: BASS, SOUND forward 18 times (Rolling reese), the note LENGTH knob up 9 (ten steps). "
     "By steps: BAR 1, step 1, G1; BAR 2 (the chosen step goes with it), C2; BAR 3, F1; BAR 4, Bb1; Enter. LENGTH "
     "down 4 (six steps); BAR 1, the and of 3 (step 11), G1; BAR 2, C2; BAR 3, F1; BAR 4, Bb1; Enter."),
    (0.5, "tap=studio_keyboard/track:0"),
    *[(0.2, "tap=studio_keyboard/sound:1")] * 18,
    (0.3, "wheel=studio_keyboard/note:1*9"),
    *bass_pass(0),
    (0.3, "wheel=studio_keyboard/note:1*-4"),
    *bass_pass(10),
    (0.0, "say Studio keyboard, the reese: KNOBS > four times (WAVE), POSITION up 25 (further into the comb table: "
     "the mids that roll); KNOBS > twice (FILTER), CUTOFF up 5; KNOBS < six times; LEVEL down 7."),
    *[(0.2, "tap=studio_keyboard/page:1")] * 4,
    (0.2, "wheel=studio_keyboard/knob:1*25"),
    *[(0.2, "tap=studio_keyboard/page:1")] * 2,
    (0.2, "wheel=studio_keyboard/knob:0*5"),
    *[(0.2, "tap=studio_keyboard/page:-1")] * 6,
    (0.2, "wheel=studio_keyboard/knob:0*-7"),
    (0.8, "shot"),

    (0.3, "go chord_bar"),
    (0.0, "say Chord Bar: PAD (Warm pad), HOLD, COLOUR up one (LUSH: rootless ninths over the root), HIGH / LOW up "
     "one (HIGHER)."),
    (0.5, "tap=chord_bar/sound:3"),
    (0.4, "tap=chord_bar/rhythm:0"),
    (0.3, "key=W"),
    (0.3, "key=S"),
    (0.8, "shot"),

    (0.3, "go crank"),
    (0.0, "say Crank: GLASS (Glass bell), UP-DOWN, 1/8, RANGE 1, REC, turned for five bars, REC off."),
    (0.5, "tap=crank/sound:2"),
    (0.3, "tap=crank/shape:2"),
    (0.3, "tap=crank/rate:1"),
    (0.3, "key=1"),
    (0.3, "key=R"),
    (0.3, "key=C+"),
    (3.0, "shot"),
    (4.6, "key=C-"),
    (0.5, "key=R"),
    (1.0, "shot"),

    (0.3, "go keyboard"),
    (0.0, "say Studio keyboard, the mix: KEYS, LEVEL down 13; LEAD, LEVEL down 7 (the Glass bell comes in nine "
     "decibels over everything else)."),
    (0.5, "tap=studio_keyboard/track:1"),
    (0.3, "wheel=studio_keyboard/knob:0*-13"),
    (0.3, "tap=studio_keyboard/track:2"),
    (0.3, "wheel=studio_keyboard/knob:0*-7"),
    (1.0, "shot"),
]
