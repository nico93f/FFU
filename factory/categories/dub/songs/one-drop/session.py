"""One drop: a dub riddim made in the studio by pressing its instruments.

`LINES` is the session, in package H's form (see
`auditions/2026-11-27-studio-loops/sessions.py`): `(seconds after the line
before, what)`. `go NAME` walks up to the studio's gear of that name, `say`
is the recipe in plain words, `shot` a picture, anything else an entry of
`tools/shot.sh --input`. Played by
`auditions/2026-11-27-factory-lofi-boombap-dub/play.py dub/one-drop`.

Counting: 72 BPM, and a 16-step bar is two bars of the riddim (a step is the
riddim's eighth), so the drop is on steps 4 and 12 and the skank on every
"and" (2, 6, 10, 14), which is the Chord Bar's STABS.

The studio keyboard's keys: on BASS the lowest key is C0, so `key:N` is MIDI
pitch 12 + N (key:17 F1, key:19 G1, key:21 A1, key:22 Bb1, key:24 C2, key:26
D2, key:27 Eb2, key:29 F2); on LEAD it is C3, so 48 + N (key:21 A4, key:24 C5,
key:26 D5, key:29 F5).
"""

TITLE = "One drop"


def tap(gear: str, part: str) -> tuple:
    return (0.25, f"tap={gear}/{part}")


def drums(part: str) -> tuple:
    return tap("studio_drums", part)


def keys(part: str) -> tuple:
    return tap("studio_keyboard", part)


def note(step: int, key: int) -> list:
    """One note on the chosen step: the step of the bar on show, then the key."""
    return [keys(f"step:{step}"), keys(f"key:{key}")]


LINES = [
    # --- the song: key, chords, tempo
    (0.4, "go laptop"),
    (0.0, "say Laptop: SCALE once (minor), KEY - five times (C minor to G minor), the chords typed: 1 7 (Gm F, "
     "two bars), the trackpad's wheel 28 notches down (100 to 72 BPM)."),
    (0.5, "key=C"),
    *[(0.25, "key=Z") for _ in range(5)],
    (0.3, "key=1"),
    (0.3, "key=7"),
    (0.3, "wheel=studio_laptop/pad*-28"),
    (0.6, "shot"),
    # --- the riddim's drums, by hand on the drum machine
    (0.3, "go drums"),
    (0.0, "say Drum machine: KIT ten back (Dusty), SWING up 18 notches (0.36). SNARE's sound five on (Rim: the "
     "cross-stick) and its LEVEL up 22; KICK's LEVEL up 8; PERC's sound three on (Warm conga). On the next page "
     "of knobs (MIX/SEND): SNARE's ECHO up 15 and PERC's ECHO up 15 and PAN 8 left, HAT's PAN 8 right. Then the "
     "riddim, bar 1 held: the drop, KICK and SNARE on 4 and 12 (nothing on the one); with GHOST on, soft hats on "
     "0, 3, 4, 7, 8, 11, 12, and with GHOST off loud hats on every and (2, 6, 10, 14). LENGTH and bar 2 (two "
     "bars, the second a copy). Bar 2 held: with GHOST, a ghost rim on 7; GHOST off, the conga on 9 (four notches "
     "softer) and 11 (two softer), the open hat on 14 (two softer) and the closed hat there taken off. LENGTH and "
     "bar 4. Bar 4 held: the conga on 14 too (four softer), and a tom pickup on 14 (three softer) and 15."),
    (0.5, "wheel=studio_drums/kit*-10"),
    (0.3, "wheel=studio_drums/swing*18"),
    drums("voice:1"),
    *[(0.25, "key=BracketRight") for _ in range(5)],
    (0.25, "wheel=studio_drums/knob:1*22"),
    drums("voice:0"),
    (0.25, "wheel=studio_drums/knob:1*8"),
    drums("voice:6"),
    *[(0.25, "key=BracketRight") for _ in range(3)],
    drums("page:1"),
    (0.25, "wheel=studio_drums/knob:5*15"),
    (0.25, "wheel=studio_drums/knob:1*-8"),
    drums("voice:1"),
    (0.25, "wheel=studio_drums/knob:5*15"),
    drums("voice:3"),
    (0.25, "wheel=studio_drums/knob:1*8"),
    drums("page:-1"),
    drums("bar:0"),
    drums("step:0:4"), drums("step:0:12"),
    drums("step:1:4"), drums("step:1:12"),
    drums("ghost"),
    *[drums(f"step:3:{step}") for step in (0, 3, 4, 7, 8, 11, 12)],
    drums("ghost"),
    *[drums(f"step:3:{step}") for step in (2, 6, 10, 14)],
    drums("length"), drums("bar:1"),
    drums("bar:1"),
    drums("ghost"), drums("step:1:7"), drums("ghost"),
    drums("step:6:9"), (0.25, "wheel=studio_drums/step:6:9*-4"),
    drums("step:6:11"), (0.25, "wheel=studio_drums/step:6:11*-2"),
    drums("step:4:14"), (0.25, "wheel=studio_drums/step:4:14*-2"),
    drums("step:3:14"),
    drums("length"), drums("bar:3"),
    drums("bar:3"),
    drums("step:6:14"), (0.25, "wheel=studio_drums/step:6:14*-4"),
    drums("step:5:14"), (0.25, "wheel=studio_drums/step:5:14*-3"),
    drums("step:5:15"),
    (0.6, "shot"),
    # --- the bass line, a step at a time on the studio keyboard
    (0.3, "go keyboard"),
    (0.0, "say Studio keyboard, BASS: SOUND on twice (Sub bass), LEVEL up 12 (dub is the bass's music), DUCK "
     "down to nothing (the bass does not pump under the kick). The riff written a step at a time "
     "(a step pad, then a key; the LENGTH knob for how long, the BAR buttons for the bar): over Gm G1 G1 Bb1 D2 "
     "F2 D2 C2 Bb1, over F the same shape a step down, F1 F1 A1 C2 Eb2 C2 Bb1 A1, on steps 0 3 4 6 8 10 11 12 "
     "(the ones on 0, 4, 8 and 12 two steps long, the rest one), leaving holes. Enter; LENGTH and bar 4 (four "
     "bars, the two copied); bar 4 held, a Bb1 on its last and, one step long, back into the top."),
    (0.5, "tap=studio_keyboard/track:0"),
    keys("sound:1"), keys("sound:1"),
    (0.25, "wheel=studio_keyboard/knob:0*12"),
    (0.25, "wheel=studio_keyboard/knob:2*-20"),
    # Length 1 (where the knob starts).
    *note(3, 19), *note(6, 26), *note(10, 26), *note(11, 24),
    keys("bar:1"), (0.25, "tap=studio_keyboard/key:22"),
    *note(3, 17), *note(6, 24), *note(10, 24),
    # Length 2: turned with an empty step chosen (it changes the notes on the
    # chosen step too).
    keys("step:0"), (0.25, "wheel=studio_keyboard/note:1*1"), (0.25, "tap=studio_keyboard/key:17"),
    *note(4, 21), *note(8, 27), *note(12, 21),
    keys("bar:0"), (0.25, "tap=studio_keyboard/key:22"),
    *note(0, 19), *note(4, 22), *note(8, 29),
    (0.3, "key=Enter"),
    keys("length"), keys("bar:3"),
    keys("bar:3"),
    keys("step:14"), (0.25, "wheel=studio_keyboard/note:1*-1"), (0.25, "tap=studio_keyboard/key:22"),
    (0.3, "key=Enter"),
    (0.6, "shot"),
    # --- the skank
    (0.3, "go chord_bar"),
    (0.0, "say Chord Bar: ORGAN, STABS (a short chord on every and: the skank), COLOUR one down (PLAIN: "
     "triads)."),
    (0.5, "tap=chord_bar/sound:5"),
    (0.4, "tap=chord_bar/rhythm:2"),
    (0.3, "key=Q"),
    (0.6, "shot"),
    # --- the mix of the skank, and the melody
    (0.3, "go keyboard"),
    (0.0, "say Studio keyboard: KEYS's LEVEL up 1, ECHO up 8, PAN 4 left. LEAD: SOUND once on (Hollow lead, "
     "for a melodica), LEVEL up 5, ECHO up 10, PAN 5 right, and two short phrases written a step at a time: "
     "bar 2 C5 D5 C5 A4 on steps 8 10 11 12, bar 4 F5 D5 C5 on 8 10 12. Enter."),
    (0.5, "tap=studio_keyboard/track:1"),
    (0.25, "wheel=studio_keyboard/knob:0*1"),
    (0.25, "wheel=studio_keyboard/knob:5*8"),
    (0.25, "wheel=studio_keyboard/knob:1*-4"),
    keys("track:2"),
    keys("sound:1"),
    (0.25, "wheel=studio_keyboard/knob:0*5"),
    (0.25, "wheel=studio_keyboard/knob:5*10"),
    (0.25, "wheel=studio_keyboard/knob:1*5"),
    keys("bar:1"),
    *note(10, 26), *note(11, 24),
    keys("step:8"), (0.25, "wheel=studio_keyboard/note:1*1"), (0.25, "tap=studio_keyboard/key:24"),
    keys("bar:3"), (0.25, "tap=studio_keyboard/key:29"),
    *note(10, 26),
    keys("step:12"), (0.25, "wheel=studio_keyboard/note:1*2"), (0.25, "tap=studio_keyboard/key:24"),
    keys("bar:1"), (0.25, "tap=studio_keyboard/key:21"),
    (0.3, "key=Enter"),
    (0.6, "shot"),
    (0.3, "go laptop"),
    (0.0, "say Laptop: PLAY."),
    (0.5, "key=Space"),
    (4.0, "shot"),
]
