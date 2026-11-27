"""Crate dust: a boom bap loop made in the studio by pressing its instruments.

`LINES` is the session, in package H's form (see
`auditions/2026-11-27-studio-loops/sessions.py`): `(seconds after the line
before, what)`. `go NAME` walks up to the studio's gear of that name, `say`
is the recipe in plain words, `shot` a picture, anything else an entry of
`tools/shot.sh --input`. Played by
`auditions/2026-11-27-factory-lofi-boombap-dub/play.py boom-bap/crate-dust`.

The studio keyboard's keys: on BASS the lowest key is C0, so `key:N` is MIDI
pitch 12 + N (key:19 G1, key:21 A1, key:23 B1, key:24 C2, key:26 D2, key:28
E2, key:29 F2, key:31 G2); on LEAD it is C3, so 48 + N (key:19 G4, key:21 A4,
key:23 B4, key:24 C5, key:26 D5).
"""

TITLE = "Crate dust"


def note(step: int, key: int) -> list:
    """One note on the chosen step: the step of the bar on show, then the key."""
    return [(0.25, f"tap=studio_keyboard/step:{step}"), (0.25, f"tap=studio_keyboard/key:{key}")]


def first(step: int, key: int, notches: int) -> list:
    """The first note of a new length: choose its (empty) step, turn LENGTH,
    then the key. The LENGTH knob changes the notes on the chosen step too,
    so it is only turned with an empty step chosen."""
    return [
        (0.25, f"tap=studio_keyboard/step:{step}"),
        (0.25, f"wheel=studio_keyboard/note:1*{notches}"),
        (0.25, f"tap=studio_keyboard/key:{key}"),
    ]


def bar(index: int) -> tuple:
    """A BAR button: with a step chosen, the same step of that bar is chosen."""
    return (0.25, f"tap=studio_keyboard/bar:{index}")


LINES = [
    # --- the beat
    (0.4, "go pot"),
    (0.0, "say Bop Pot: BOOM BAP (it brings the Punchy kit, 90 BPM and BOUNCY), BUSY 3 (Ghost in the crate), "
     "KIT one back with the wheel (Break: a break's kick and snare), FEEL LAZY (the snare a hair late)."),
    (0.6, "tap=pot/style:2"),
    (0.4, "key=3"),
    (0.4, "wheel=pot/kit*-1"),
    (0.3, "tap=pot/feel:2"),
    (0.6, "shot"),
    (0.3, "go drums"),
    (0.0, "say Drum machine: SWING up five notches (MPC 57 %). A clap under the snare on two and four in bars 1 "
     "and 2. LENGTH and bar 4 (four bars). Hold bar 4: the kick on its last and taken off and one put on the last "
     "sixteenth of three, three notches softer (boom, ba-boom); the snare's last sixteenth taken off and put back "
     "plain, five notches softer (a sure pickup). Then the sounds: KICK's sound four on (] four times: Dusty "
     "kick, which knocks) and its LEVEL up to the top; SNARE's LEVEL up 10 notches, CLAP's down 8 (a layer "
     "under it); HAT's LEVEL up to the top. On the knobs' next page (MIX/SEND) HAT's PAN 8 right; two pages on "
     "(TONE) HAT's and OPEN HAT's HIGH CUT down 18 notches (to about 8 kHz: the sampler's dull top); back on "
     "MIX/SEND, OPEN HAT's PAN 8 right and PERC's (the conga) 8 left; back on the first page OPEN HAT's LEVEL up "
     "15."),
    (0.5, "wheel=studio_drums/swing*5"),
    (0.3, "tap=studio_drums/bar:0"),
    (0.3, "tap=studio_drums/step:2:4"),
    (0.3, "tap=studio_drums/step:2:12"),
    (0.3, "tap=studio_drums/bar:1"),
    (0.3, "tap=studio_drums/step:2:4"),
    (0.3, "tap=studio_drums/step:2:12"),
    (0.3, "tap=studio_drums/length"),
    (0.3, "tap=studio_drums/bar:3"),
    (0.3, "tap=studio_drums/bar:3"),
    (0.3, "tap=studio_drums/step:0:14"),
    (0.3, "tap=studio_drums/step:0:11"),
    (0.3, "wheel=studio_drums/step:0:11*-3"),
    (0.3, "tap=studio_drums/step:1:15"),
    (0.3, "tap=studio_drums/step:1:15"),
    (0.3, "wheel=studio_drums/step:1:15*-5"),
    # The sounds and the balance: the drums lead in boom bap.
    (0.3, "tap=studio_drums/voice:0"),
    (0.3, "key=BracketRight"),
    (0.3, "key=BracketRight"),
    (0.3, "key=BracketRight"),
    (0.3, "key=BracketRight"),
    (0.3, "wheel=studio_drums/knob:1*8"),
    (0.3, "tap=studio_drums/voice:1"),
    (0.3, "wheel=studio_drums/knob:1*10"),
    (0.3, "tap=studio_drums/voice:2"),
    (0.3, "wheel=studio_drums/knob:1*-8"),
    (0.3, "tap=studio_drums/voice:3"),
    (0.3, "wheel=studio_drums/knob:1*35"),
    (0.3, "tap=studio_drums/page:1"),
    (0.3, "wheel=studio_drums/knob:1*8"),
    (0.3, "tap=studio_drums/page:1"),
    (0.3, "tap=studio_drums/page:1"),
    (0.3, "wheel=studio_drums/knob:1*-18"),
    # Past the first page each voice keeps its own page: the open hat starts
    # on MIX/SEND, so two on to TONE, and back.
    (0.3, "tap=studio_drums/voice:4"),
    (0.3, "tap=studio_drums/page:1"),
    (0.3, "tap=studio_drums/page:1"),
    (0.3, "wheel=studio_drums/knob:1*-18"),
    (0.3, "tap=studio_drums/page:-1"),
    (0.3, "tap=studio_drums/page:-1"),
    (0.3, "wheel=studio_drums/knob:1*8"),
    (0.3, "tap=studio_drums/voice:6"),
    (0.3, "wheel=studio_drums/knob:1*-8"),
    (0.3, "tap=studio_drums/page:-1"),
    (0.3, "tap=studio_drums/voice:4"),
    (0.3, "wheel=studio_drums/knob:1*15"),
    (0.6, "shot"),
    # --- the chords
    (0.3, "go laptop"),
    (0.0, "say Laptop: SCALE once (minor), KEY - three times (C minor to A minor), then the chords typed: 1 1 4 5 "
     "(Am Am Dm Em, a bar each)."),
    (0.5, "key=C"),
    (0.3, "key=Z"),
    (0.3, "key=Z"),
    (0.3, "key=Z"),
    (0.3, "key=1"),
    (0.3, "key=1"),
    (0.3, "key=4"),
    (0.3, "key=5"),
    (0.6, "shot"),
    (0.3, "go chord_bar"),
    (0.0, "say Chord Bar: DUSTY, LAZY TWO (a stab on the one and on the and of two, where the kick is)."),
    (0.5, "tap=chord_bar/sound:1"),
    (0.4, "tap=chord_bar/rhythm:3"),
    (0.6, "shot"),
    # --- the bass and the vibes, written a step at a time
    (0.3, "go keyboard"),
    (0.0, "say Studio keyboard: on BASS, the bass written a step at a time on the kick's hits (a step pad, the "
     "LENGTH knob, a key; BAR for the bar): bar 1 A1 A1 C2 A1 on one, the and of two, three and its and; bar 2 "
     "A1 A1 E2 G2 C2 on one, its and, three, its and and the last and; bar 3 as bar 1 on D2 F2; bar 4 as bar 2 "
     "on E2 E2 G2 B1 G1. On LEAD, SOUND back eight times (Motor vibes), and two answers: bar 2 C5 A4 G4, "
     "bar 4 D5 B4 G4. Enter to finish. The mix: BASS's LEVEL up 4 notches, KEYS's down 7 and PAN 4 left, "
     "LEAD's PAN 5 right."),
    (0.5, "tap=studio_keyboard/track:0"),
    (0.3, "wheel=studio_keyboard/knob:0*4"),
    # Length 2.
    *first(6, 21, 1),
    *note(8, 24),
    bar(1), *note(0, 21), *note(2, 21), *note(8, 28), *note(14, 24),
    bar(2), *note(6, 26), *note(8, 29),
    bar(3), *note(0, 28), *note(2, 28), *note(8, 31), *note(14, 19),
    # Length 3.
    *first(10, 23, 1),
    bar(1), (0.25, "tap=studio_keyboard/key:31"),
    # Length 4.
    bar(0), (0.25, "tap=studio_keyboard/step:12"), (0.25, "wheel=studio_keyboard/note:1*1"),
    (0.25, "tap=studio_keyboard/step:10"), (0.25, "tap=studio_keyboard/key:21"),
    bar(2), (0.25, "tap=studio_keyboard/key:26"),
    # Length 5.
    *first(0, 26, 1),
    bar(0), (0.25, "tap=studio_keyboard/key:21"),
    (0.3, "key=Enter"),
    (0.3, "tap=studio_keyboard/track:2"),
    *[(0.25, "tap=studio_keyboard/sound:-1") for _ in range(8)],
    bar(1),
    # The LENGTH knob still says 5; the vibes go 2, then 4, then 3.
    (0.25, "tap=studio_keyboard/step:6"), (0.25, "wheel=studio_keyboard/note:1*-3"),
    (0.25, "tap=studio_keyboard/key:24"),
    *note(14, 19),
    bar(3), *note(6, 26),
    (0.25, "tap=studio_keyboard/step:12"), (0.25, "wheel=studio_keyboard/note:1*2"),
    (0.25, "tap=studio_keyboard/key:19"),
    bar(1), *note(8, 21),
    bar(3), (0.25, "tap=studio_keyboard/step:9"), (0.25, "wheel=studio_keyboard/note:1*-1"),
    (0.25, "tap=studio_keyboard/step:8"), (0.25, "tap=studio_keyboard/key:23"),
    (0.3, "key=Enter"),
    (0.3, "wheel=studio_keyboard/knob:1*5"),
    (0.3, "tap=studio_keyboard/track:1"),
    (0.3, "wheel=studio_keyboard/knob:0*-7"),
    (0.3, "wheel=studio_keyboard/knob:1*-4"),
    (0.6, "shot"),
    (0.3, "go laptop"),
    (0.0, "say Laptop: PLAY."),
    (0.5, "key=Space"),
    (4.0, "shot"),
]
