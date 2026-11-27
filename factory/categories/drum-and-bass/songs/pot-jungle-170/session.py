"""Pot jungle, 170: every press that makes it, from the studio's empty song.

Each line is `(seconds after the one before, what)`, in the form of package H's
sessions (`auditions/2026-11-27-studio-loops/sessions.py`): `go NAME` walks up
to the studio's gear of that name and focuses on it, `say TEXT` is the recipe in
plain words for what follows, `shot` takes a picture, anything else is an entry
of `tools/shot.sh --input`. Played by
`auditions/2026-11-27-factory-synthwave-dnb/make.py --play pot-jungle-170`.
"""

TITLE = "Pot jungle, 170"
CATEGORY = "drum-and-bass"

LINES = [
    (0.4, "go pot"),
    (0.0, "say Bop Pot: STYLE BREAKS, BUSY 4 for every blob (the Amen; the first groove brings the Break kit and "
     "100 BPM), FEEL STRAIGHT (the pot was still on LO-FI's BOUNCY), PLAY."),
    (0.6, "tap=pot/style:3"),
    (0.4, "key=4"),
    (0.4, "tap=pot/feel:0"),
    (0.4, "key=Space"),
    (1.0, "shot"),

    (0.3, "go laptop"),
    (0.0, "say Laptop: DEEP END (I: i iv, two bars, C minor), KEY - three times (A minor: Am Dm), BARS + twice "
     "(Am Dm Am Dm), bar 4 clicked and chord 6 typed (F), the wheel over the trackpad 70 notches (170 BPM)."),
    (0.5, "key=I"),
    (0.3, "key=Z"), (0.2, "key=Z"), (0.2, "key=Z"),
    (0.3, "key=Equal"), (0.2, "key=Equal"),
    (0.3, "tap=studio_laptop/bar:3"),
    (0.3, "key=6"),
    (0.3, "wheel=studio_laptop/pad*70"),
    (0.8, "shot"),

    (0.3, "go lug"),
    (0.0, "say Lug: HOLD, the knob twelve notches back (all the way to SUB)."),
    (0.5, "tap=lug/groove:0"),
    (0.4, "wheel=lug/knob*-12"),
    (0.8, "shot"),

    (0.3, "go chord_bar"),
    (0.0, "say Chord Bar: PAD (Warm pad), HOLD, COLOUR up two (FLOATY: open chords, no thirds)."),
    (0.5, "tap=chord_bar/sound:3"),
    (0.4, "tap=chord_bar/rhythm:0"),
    (0.3, "key=W"),
    (0.3, "key=W"),
    (0.8, "shot"),

    (0.3, "go crank"),
    (0.0, "say Crank: SYNTH (the lead's Soft lead is in that family already, so the press goes on to Hollow lead), "
     "UP, 1/4, RANGE 2, REC, turned for five bars, REC off."),
    (0.5, "tap=crank/sound:3"),
    (0.3, "tap=crank/shape:0"),
    (0.3, "tap=crank/rate:0"),
    (0.3, "key=2"),
    (0.3, "key=R"),
    (0.3, "key=C+"),
    (3.0, "shot"),
    (5.0, "key=C-"),
    (0.5, "key=R"),
    (1.0, "shot"),

    (0.3, "go keyboard"),
    (0.0, "say Studio keyboard, the mix: KEYS, LEVEL down 13; LEAD, LEVEL down 2."),
    (0.5, "tap=studio_keyboard/track:1"),
    (0.3, "wheel=studio_keyboard/knob:0*-13"),
    (0.3, "tap=studio_keyboard/track:2"),
    (0.3, "wheel=studio_keyboard/knob:0*-2"),
    (0.8, "shot"),

    (0.3, "go drums"),
    (0.0, "say Drum machine, the mix: HAT chosen, LEVEL up 9 (the pot's hats are quiet at this speed)."),
    (0.5, "tap=studio_drums/voice:3"),
    (0.3, "wheel=studio_drums/knob:1*9"),
    (1.0, "shot"),
]
