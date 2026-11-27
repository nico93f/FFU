"""The two studio sessions of package H, as moments: what was pressed, and
when. Read by `session.py` (which plays them) and `make.py` (which writes the
recipes on the listening page from the same lines).

Each line is `(seconds after the one before, what)`: `go NAME` walks up to the
studio's gear of that name (a variable of `Studio`), `shot` takes a picture,
`say TEXT` is the recipe in plain words for what follows (only for the page),
anything else is an entry of `tools/shot.sh --input` (a key, or a part of the
instrument the player is at, by its id).
"""


def timeline(lines: list) -> list:
    """Absolute moments from lines of (wait, what); the words dropped."""
    at = 0.0
    found = []
    for wait, what in lines:
        at += wait
        if not what.startswith("say "):
            found.append((round(at, 3), what))
    return found


def recipe(lines: list) -> list[str]:
    """The recipe in plain words, a line a stop."""
    return [what[4:] for _wait, what in lines if what.startswith("say ")]


HOUSE = [
    (0.4, "go pot"),
    (0.0, "say Bop Pot: HOUSE (it brings the Club kit and 122), BUSY 3 for every blob, then BOOM held with 4 (the "
     "kick skips into the second bar), PLAY."),
    (0.6, "tap=pot/style:1"),
    (0.4, "key=3"),
    (0.3, "key=A+"),
    (0.1, "key=4"),
    (0.1, "key=A-"),
    (0.4, "key=Space"),
    (1.0, "shot"),
    (0.3, "go laptop"),
    (0.0, "say Laptop: TOP FOUR (Y), KEY - three times (C minor to A minor: Am F Dm G), FASTER twice (124)."),
    (0.5, "key=Y"),
    (0.3, "key=Z"),
    (0.2, "key=Z"),
    (0.2, "key=Z"),
    (0.2, "key=Period"),
    (0.2, "key=Period"),
    (0.8, "shot"),
    (0.3, "go lug"),
    (0.0, "say Lug: OFFBEAT, the knob six notches towards GROWL (between ROUND and PLUCK); PUMP was already on."),
    (0.5, "tap=lug/groove:3"),
    (0.5, "wheel=lug/knob*6"),
    (0.8, "shot"),
    (0.3, "go chord_bar"),
    (0.0, "say Chord Bar: STAB, LAZY TWO, COLOUR up one (LUSH: rootless ninths)."),
    (0.5, "tap=chord_bar/sound:4"),
    (0.4, "tap=chord_bar/rhythm:3"),
    (0.3, "key=W"),
    (0.8, "shot"),
    (0.3, "go crank"),
    (0.0, "say Crank: GLASS twice (Glass pluck), UP-DOWN, 1/16, RANGE 1, REC, turned for five bars, REC off."),
    (0.5, "tap=crank/sound:2"),
    (0.3, "tap=crank/sound:2"),
    (0.3, "tap=crank/shape:2"),
    (0.3, "tap=crank/rate:3"),
    (0.3, "key=1"),
    (0.3, "key=R"),
    (0.3, "key=C+"),
    (4.0, "shot"),
    (6.0, "key=C-"),
    (0.5, "key=R"),
    (1.0, "shot"),
    (0.3, "go keyboard"),
    (0.0, "say Studio keyboard (the mix): on KEYS, SOUND back twice (Chord memory, warmer); LEVEL of BASS up 7 "
     "notches, KEYS up 2, LEAD down 4; PAN of KEYS 4 to the left, LEAD 5 to the right."),
    (0.5, "tap=studio_keyboard/track:1"),
    (0.3, "tap=studio_keyboard/sound:-1"),
    (0.3, "tap=studio_keyboard/sound:-1"),
    (0.3, "wheel=studio_keyboard/knob:0*2"),
    (0.3, "wheel=studio_keyboard/knob:1*-4"),
    (0.3, "tap=studio_keyboard/track:0"),
    (0.3, "wheel=studio_keyboard/knob:0*7"),
    (0.3, "tap=studio_keyboard/track:2"),
    (0.3, "wheel=studio_keyboard/knob:0*-4"),
    (0.3, "wheel=studio_keyboard/knob:1*5"),
    (0.5, "shot"),
    (0.3, "go drums"),
    (0.0, "say Drum machine (the mix): HAT's LEVEL up 9 notches, OPEN HAT's up 7."),
    (0.5, "tap=studio_drums/voice:3"),
    (0.3, "wheel=studio_drums/knob:1*9"),
    (0.3, "tap=studio_drums/voice:4"),
    (0.3, "wheel=studio_drums/knob:1*7"),
    (0.5, "shot"),
]

LOFI = [
    (0.4, "go pot"),
    (0.0, "say Bop Pot: BUSY 3 (LO-FI is where it starts), FEEL LAZY, KIT three times (Vinyl), PLAY."),
    (0.6, "key=3"),
    (0.4, "tap=pot/feel:2"),
    (0.3, "tap=pot/kit"),
    (0.3, "tap=pot/kit"),
    (0.3, "tap=pot/kit"),
    (0.4, "key=Space"),
    (1.0, "shot"),
    (0.3, "go laptop"),
    (0.0, "say Laptop: SUNDAY MORNING (Q), KEY + five times (C major to F major: Gm C F Dm), SLOWER four times (80)."),
    (0.5, "key=Q"),
    (0.3, "key=X"),
    (0.2, "key=X"),
    (0.2, "key=X"),
    (0.2, "key=X"),
    (0.2, "key=X"),
    (0.2, "key=Comma"),
    (0.2, "key=Comma"),
    (0.2, "key=Comma"),
    (0.2, "key=Comma"),
    (0.8, "shot"),
    (0.3, "go lug"),
    (0.0, "say Lug: BOUNCE, the knob four notches towards SUB, OCTAVE down."),
    (0.5, "tap=lug/groove:1"),
    (0.5, "wheel=lug/knob*-4"),
    (0.3, "key=Z"),
    (0.8, "shot"),
    (0.3, "go chord_bar"),
    (0.0, "say Chord Bar: FELT, HOLD, COLOUR up one (LUSH), a slow swipe along the STRUM strip (a strum)."),
    (0.5, "tap=chord_bar/sound:0"),
    (0.4, "tap=chord_bar/rhythm:0"),
    (0.3, "key=W"),
    (0.3, "tap=chord_bar/strum:1+"),
    (0.2, "move=chord_bar/strum:4"),
    (0.2, "move=chord_bar/strum:8"),
    (0.2, "move=chord_bar/strum:12"),
    (0.2, "move=chord_bar/strum:14"),
    (0.1, "tap=chord_bar/strum:14-"),
    (0.8, "shot"),
    (0.3, "go crank"),
    (0.0, "say Crank: MUSIC BOX three times (Kalimba, again), UP at 1/4 on RANGE 2, then PINS: the four pins of UP "
     "taken out and five put in, a little falling tune of chord notes (the octave on the one, the seventh, the fifth, "
     "the third, the fifth), RATE 1/8 (each note two steps long), REC, turned for five bars, REC off."),
    (0.5, "tap=crank/sound:0"),
    (0.3, "tap=crank/sound:0"),
    (0.3, "tap=crank/sound:0"),
    (0.3, "tap=crank/shape:0"),
    (0.3, "tap=crank/rate:0"),
    (0.3, "key=2"),
    (0.3, "tap=crank/shape:5"),
    (0.4, "tap=crank/pin:0:0"),
    (0.3, "tap=crank/pin:1:4"),
    (0.3, "tap=crank/pin:2:8"),
    (0.3, "tap=crank/pin:3:12"),
    (0.3, "tap=crank/pin:4:0"),
    (0.3, "tap=crank/pin:3:3"),
    (0.3, "tap=crank/pin:2:6"),
    (0.3, "tap=crank/pin:1:10"),
    (0.3, "tap=crank/pin:2:12"),
    (0.3, "tap=crank/rate:1"),
    (0.5, "shot"),
    (0.3, "key=R"),
    (0.3, "key=C+"),
    (5.0, "shot"),
    (11.0, "key=C-"),
    (0.5, "key=R"),
    (1.0, "shot"),
    (0.3, "go keyboard"),
    (0.0, "say Studio keyboard (the mix): on KEYS, SOUND on three times (Suitcase Rhodes), its LEVEL down 3 notches "
     "and PAN 4 to the left; BASS's LEVEL up 4; LEAD's PAN 5 to the right."),
    (0.5, "tap=studio_keyboard/track:1"),
    (0.3, "tap=studio_keyboard/sound:1"),
    (0.3, "tap=studio_keyboard/sound:1"),
    (0.3, "tap=studio_keyboard/sound:1"),
    (0.3, "wheel=studio_keyboard/knob:0*-3"),
    (0.3, "wheel=studio_keyboard/knob:1*-4"),
    (0.3, "tap=studio_keyboard/track:0"),
    (0.3, "wheel=studio_keyboard/knob:0*4"),
    (0.3, "tap=studio_keyboard/track:2"),
    (0.3, "wheel=studio_keyboard/knob:1*5"),
    (0.5, "shot"),
]

SESSIONS = {"house": timeline(HOUSE), "lofi": timeline(LOFI)}
RECIPES = {"house": recipe(HOUSE), "lofi": recipe(LOFI)}
