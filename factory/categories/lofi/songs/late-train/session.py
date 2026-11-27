"""Late train: a lo-fi loop made in the studio by pressing its instruments.

`LINES` is the session, in package H's form (see
`auditions/2026-11-27-studio-loops/sessions.py`): `(seconds after the line
before, what)`. `go NAME` walks up to the studio's gear of that name, `say`
is the recipe in plain words, `shot` a picture, anything else an entry of
`tools/shot.sh --input`. Played by
`auditions/2026-11-27-factory-lofi-boombap-dub/play.py lofi/late-train`.

The lead's keys: the studio keyboard's lead starts with C3 on its lowest key,
so `key:N` is MIDI pitch 48 + N: key:21 A4, key:22 Bb4, key:24 C5, key:26 D5,
key:27 Eb5, key:29 F5, key:31 G5.
"""

TITLE = "Late train"

# One lead note on the chosen step: the step of the bar on show, then the key.
def note(step: int, key: int) -> list:
    return [(0.25, f"tap=studio_keyboard/step:{step}"), (0.25, f"tap=studio_keyboard/key:{key}")]


LINES = [
    # --- the beat: the pot's lo-fi groove, then made my own on the drum machine
    (0.4, "go pot"),
    (0.0, "say Bop Pot: BUSY 2 (LO-FI is where it starts: Lean back, which brings the Dusty kit, 84 BPM and "
     "BOUNCY), KIT once (Tape: a brushed snare), FEEL LAZY (the snare a tenth of a step late)."),
    (0.6, "key=2"),
    (0.4, "tap=pot/kit"),
    (0.3, "tap=pot/feel:2"),
    (0.6, "shot"),
    (0.3, "go drums"),
    (0.0, "say Drum machine: GHOST on; hold bar 1: a ghost snare on the last sixteenth before four (a notch "
     "softer) and ghost hats on the last sixteenth of two and of four; hold bar 2: the same two ghost hats; "
     "GHOST off. LENGTH and bar 4 (four bars, the two the pot wrote twice). Hold bar 4: an open hat on its last "
     "and (two notches softer), the snare's last sixteenth taken off and put back plain and six notches softer "
     "(a sure pickup into the top instead of a maybe), the last ghost hat taken off (so the open hat rings into "
     "the top). On HAT: its SWING three notches up (the sixteenth ghosts swing harder than the kick) and the "
     "sound one back ([: Soft hat). On KICK: the sound two back ([ [: Dusty kick). On SNARE: LEVEL up to the top. "
     "Then the knobs' next page (MIX/SEND): HAT's PAN 8 notches right, PERC's (the shaker) 6 left."),
    (0.5, "tap=studio_drums/ghost"),
    (0.3, "tap=studio_drums/bar:0"),
    (0.3, "tap=studio_drums/step:1:11"),
    (0.3, "wheel=studio_drums/step:1:11*-1"),
    (0.3, "tap=studio_drums/step:3:7"),
    (0.3, "tap=studio_drums/step:3:15"),
    (0.3, "tap=studio_drums/bar:1"),
    (0.3, "tap=studio_drums/step:3:7"),
    (0.3, "tap=studio_drums/step:3:15"),
    (0.3, "tap=studio_drums/ghost"),
    (0.3, "tap=studio_drums/length"),
    (0.3, "tap=studio_drums/bar:3"),
    (0.3, "tap=studio_drums/bar:3"),
    (0.3, "tap=studio_drums/step:4:14"),
    (0.3, "wheel=studio_drums/step:4:14*-2"),
    (0.3, "tap=studio_drums/step:1:15"),
    (0.3, "tap=studio_drums/step:1:15"),
    (0.3, "wheel=studio_drums/step:1:15*-6"),
    (0.3, "tap=studio_drums/step:3:15"),
    (0.3, "tap=studio_drums/voice:3"),
    (0.3, "wheel=studio_drums/knob:6*3"),
    (0.3, "key=BracketLeft"),
    (0.3, "tap=studio_drums/voice:0"),
    (0.3, "key=BracketLeft"),
    (0.3, "key=BracketLeft"),
    (0.3, "tap=studio_drums/voice:1"),
    (0.3, "wheel=studio_drums/knob:1*13"),
    (0.3, "tap=studio_drums/voice:3"),
    (0.3, "tap=studio_drums/page:1"),
    (0.3, "wheel=studio_drums/knob:1*8"),
    (0.3, "tap=studio_drums/voice:6"),
    (0.3, "wheel=studio_drums/knob:1*-6"),
    (0.6, "shot"),
    # --- the chords: the laptop
    (0.3, "go laptop"),
    (0.0, "say Laptop: LATE TRAIN (E: IV V iii vi), KEY - twice (C major to B flat major: Eb F Dm Gm), the "
     "trackpad's wheel eight notches down (84 to 76 BPM)."),
    (0.5, "key=E"),
    (0.3, "key=Z"),
    (0.3, "key=Z"),
    (0.3, "wheel=studio_laptop/pad*-8"),
    (0.6, "shot"),
    # --- the bass: the Lug walks
    (0.3, "go lug"),
    (0.0, "say Lug: WALK (quarter notes: the root, its octave, the fifth, a half step into the next chord), "
     "the knob two notches towards SUB."),
    (0.5, "tap=lug/groove:2"),
    (0.4, "wheel=lug/knob*-2"),
    (0.6, "shot"),
    # --- the chords' rhythm: the Chord Bar
    (0.3, "go chord_bar"),
    (0.0, "say Chord Bar: FELT, LAZY TWO (the one, and a push on the and of two), COLOUR up one (LUSH: ninths), "
     "a slow swipe along the STRUM strip (a lazy roll)."),
    (0.5, "tap=chord_bar/sound:0"),
    (0.4, "tap=chord_bar/rhythm:3"),
    (0.3, "key=W"),
    (0.3, "tap=chord_bar/strum:1+"),
    (0.2, "move=chord_bar/strum:4"),
    (0.2, "move=chord_bar/strum:8"),
    (0.2, "move=chord_bar/strum:12"),
    (0.2, "move=chord_bar/strum:14"),
    (0.1, "tap=chord_bar/strum:14-"),
    (0.6, "shot"),
    # --- the tune: written a step at a time on the studio keyboard
    (0.3, "go keyboard"),
    (0.0, "say Studio keyboard: on BASS, SOUND on eight times (Thumb upright: the Lug's walk on an upright) and "
     "LEVEL up 4 notches; on KEYS, SOUND once on (Felt piano), LEVEL up 5 and PAN 4 left. On LEAD, SOUND once "
     "back (Flute, with breath), LEVEL down 2 and PAN 5 right, then the tune written a step at a time (a step pad, then a key; the LENGTH "
     "knob for how long, the BAR buttons for the bar), the two pickups at velocity 80 (C twice) and the rest at "
     "100 (V twice): bar 1 Bb4 D5 F5 Eb5 D5 from the last sixteenth of one, bar 2 C5 held, A4, C5; bar 3 as "
     "bar 1 ending G5 F5; bar 4 D5 held, Bb4, C5. Enter to finish."),
    (0.5, "tap=studio_keyboard/track:0"),
    *[(0.25, "tap=studio_keyboard/sound:1") for _ in range(8)],
    (0.3, "wheel=studio_keyboard/knob:0*4"),
    (0.3, "tap=studio_keyboard/track:1"),
    (0.3, "tap=studio_keyboard/sound:1"),
    (0.3, "wheel=studio_keyboard/knob:0*5"),
    (0.3, "wheel=studio_keyboard/knob:1*-4"),
    (0.3, "tap=studio_keyboard/track:2"),
    (0.3, "tap=studio_keyboard/sound:-1"),
    (0.3, "wheel=studio_keyboard/knob:0*-2"),
    (0.3, "wheel=studio_keyboard/knob:1*5"),
    (0.25, "key=C"),
    (0.25, "key=C"),
    # The LENGTH knob changes the notes on the chosen step as well, so it is
    # turned only with an empty step chosen; and the chosen step's pad is
    # never tapped again (that lets go of it). A BAR button moves the chosen
    # step to the same step of that bar.
    # Length 1: the two pickups.
    *note(3, 22),
    (0.25, "tap=studio_keyboard/bar:2"),
    (0.25, "tap=studio_keyboard/key:22"),
    # Length 2.
    (0.25, "tap=studio_keyboard/bar:0"),
    (0.25, "tap=studio_keyboard/step:4"),
    (0.25, "key=V"),
    (0.25, "key=V"),
    (0.25, "wheel=studio_keyboard/note:1*1"),
    (0.25, "tap=studio_keyboard/key:26"),
    *note(12, 27), *note(14, 26),
    (0.25, "tap=studio_keyboard/bar:1"),
    *note(8, 21),
    (0.25, "tap=studio_keyboard/bar:2"),
    *note(4, 26), *note(12, 31), *note(14, 29),
    (0.25, "tap=studio_keyboard/bar:3"),
    *note(10, 22),
    # Length 3.
    (0.25, "tap=studio_keyboard/step:12"),
    (0.25, "wheel=studio_keyboard/note:1*1"),
    (0.25, "tap=studio_keyboard/key:24"),
    # Length 4.
    (0.25, "tap=studio_keyboard/bar:0"),
    (0.25, "tap=studio_keyboard/step:6"),
    (0.25, "wheel=studio_keyboard/note:1*1"),
    (0.25, "tap=studio_keyboard/key:29"),
    (0.25, "tap=studio_keyboard/bar:1"),
    *note(10, 24),
    (0.25, "tap=studio_keyboard/bar:2"),
    *note(6, 29),
    # Length 6.
    (0.25, "tap=studio_keyboard/bar:1"),
    (0.25, "tap=studio_keyboard/step:0"),
    (0.25, "wheel=studio_keyboard/note:1*2"),
    (0.25, "tap=studio_keyboard/key:24"),
    # Length 8.
    (0.25, "tap=studio_keyboard/bar:3"),
    (0.25, "wheel=studio_keyboard/note:1*2"),
    (0.25, "tap=studio_keyboard/key:26"),
    (0.3, "key=Enter"),
    (0.6, "shot"),
    # --- play
    (0.3, "go laptop"),
    (0.0, "say Laptop: PLAY."),
    (0.5, "key=Space"),
    (4.0, "shot"),
]
