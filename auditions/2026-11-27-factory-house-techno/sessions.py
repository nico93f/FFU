"""The song factory's sessions for house and techno: what was pressed, and
when, written as music (see `studio.py`). Read by `play.py` (which plays them
in the game) and `make.py` (which writes the presses and the recipes from the
same lines).

Steps are sixteenths of a bar from 0 (0, 4, 8, 12 the beats); bars from 0.
Every `say` line is the recipe in plain words for the presses after it.
"""

from studio import Session

# --- Third shift: hypnotic techno, F minor, 130 ----------------------------------------

# The clave: every third sixteenth from step 3, across the four bars.
CLAVE = {bar: [step - 16 * bar for step in range(3, 64, 3) if 16 * bar <= step < 16 * (bar + 1)] for bar in range(4)}
FM9 = ["Ab3", "C4", "Eb4", "G4"]


def third_shift() -> Session:
    s = Session()

    s.go("laptop")
    s.say("Laptop: SCALE once (C minor), KEY + five times (F minor). The progression stays one bar of chord 1, Fm.")
    s.key("C")
    for _ in range(5):
        s.key("X")
    s.shot()

    s.go("drums")
    s.say("Drum machine: KIT two clicks back (Warehouse), TEMPO up 30 clicks (130).")
    s.wheel("kit", -2)
    s.wheel("tempo", 30)
    s.say(
        "Bar 1 (the pattern is one bar): KICK on every beat. CLAP on two and four. OPEN HAT on every offbeat "
        "(steps 3, 7, 11, 15 counting from 1). HAT on the other twelve sixteenths: the 'a' of each beat plain, the "
        "beat four clicks softer (68), the 'e' seven clicks softer (44). RIDE on the eighths: the offbeats plain, the "
        "beats five clicks softer (60). Then in the CHANCE view the four 'e' hats pressed twice each (50 %)."
    )
    s.hits("kick", {0: 100, 4: 100, 8: 100, 12: 100})
    s.hits("clap", {4: 100, 12: 100})
    s.hits("open_hat", {2: 100, 6: 100, 10: 100, 14: 100})
    s.hits("hat", {0: 68, 1: 44, 3: 100, 4: 68, 5: 44, 7: 100, 8: 68, 9: 44, 11: 100, 12: 68, 13: 44, 15: 100})
    s.hits("cymbal", {0: 60, 2: 100, 4: 60, 6: 100, 8: 60, 10: 100, 12: 60, 14: 100})
    s.view_taps(1, "hat", {1: 2, 5: 2, 9: 2, 13: 2})
    s.say("LENGTH, BAR 4: four bars, each a copy of bar 1.")
    s.drum_length(4)
    s.say(
        "PERC (the clave) on every third sixteenth across the four bars: bar 1 steps 4 7 10 13 16, bar 2 steps "
        "3 6 9 12 15, bar 3 steps 2 5 8 11 14, bar 4 steps 1 4 7 10 13 16 (counting from 1)."
    )
    for bar in range(4):
        s.hits("perc", {step: 100 for step in CLAVE[bar]}, bar=bar)
    s.say(
        "Bar 4: SNARE on the last four sixteenths, rising (52, 68, 84, plain), the last two pressed once in the "
        "REPEAT view (x2). TOM on the last eighth of bar 2 and the 'a' of beat three in bar 3 (76)."
    )
    s.hits("snare", {12: 52, 13: 68, 14: 84, 15: 100}, bar=3)
    s.view_taps(2, "snare", {14: 1, 15: 1})
    s.hits("tom", {14: 76}, bar=1)
    s.hits("tom", {11: 76}, bar=2)
    s.say(
        "Sounds and mix, on each voice's knobs: CYMBAL's SOUND one on (House ride), PERC's SOUND one back (Clave), "
        "KICK's TUNE two back (about F1)."
    )
    s.voice_knob("cymbal", "sound", 1)
    s.voice_knob("perc", "sound", -1)
    s.voice_knob("kick", "tune", -2)
    s.say("PERC's mix page: ECHO up 15 clicks, PAN 8 right.")
    s.voice_mix("perc", {"echo": 15, "pan": 8})
    s.say("LEVEL knobs: PERC down 12 clicks, CLAP down 5, CYMBAL down 3, TOM up 15, SNARE up 9, OPEN HAT up 8.")
    s.voice_knob("perc", "level", -12)
    s.voice_knob("clap", "level", -5)
    s.voice_knob("cymbal", "level", -3)
    s.voice_knob("tom", "level", 15)
    s.voice_knob("snare", "level", 9)
    s.voice_knob("open_hat", "level", 8)
    s.shot()

    s.go("keyboard")
    s.say(
        "Keyboard, BASS: SOUND on 18 times (Rolling reese). By steps in bar 1: F1 on the 'and' of every beat at "
        "velocity 100, then VELOCITY down four clicks (84) and F1 on the 'e' and the 'a' of every beat."
    )
    s.kb_track("bass")
    s.kb_sound(18)
    for step in (2, 6, 10, 14):
        s.kb_notes(0, step, ["F1"], velocity=100, length=1)
    for step in (1, 3, 5, 7, 9, 11, 13, 15):
        s.kb_notes(0, step, ["F1"], velocity=84)
    s.say(
        "KEYS: SOUND on 17 times (Dub chord). Step 4 of bar 1: VELOCITY up to 100 and the keys Ab3 C4 Eb4 G4 (Fm9 "
        "without its root)."
    )
    s.kb_track("keys")
    s.kb_sound(17)
    s.kb_notes(0, 3, FM9, velocity=100)
    s.say("LENGTH, BAR 4: the bass and the stab copied into four bars.")
    s.kb_length(4)
    s.say(
        "Variations by steps. BASS: the last beat of bar 2 from F1 to Ab1; bar 4's last beat Eb2, C2, Ab1. KEYS: a "
        "second stab at 84 on step 11 of bar 2, two more on steps 12 and 15 of bar 4."
    )
    s.kb_track("bass")
    s.kb_swap(1, 13, ["F1"], ["Ab1"], velocity=84)
    s.kb_swap(1, 14, ["F1"], ["Ab1"], velocity=100)
    s.kb_swap(1, 15, ["F1"], ["Ab1"], velocity=84)
    s.kb_swap(3, 13, ["F1"], ["Eb2"], velocity=84)
    s.kb_swap(3, 14, ["F1"], ["C2"], velocity=100)
    s.kb_swap(3, 15, ["F1"], ["Ab1"], velocity=84)
    s.kb_track("keys")
    s.kb_notes(1, 10, FM9, velocity=84)
    s.kb_notes(3, 11, FM9, velocity=84)
    s.kb_notes(3, 14, FM9, velocity=84)
    s.say(
        "LEAD: SOUND back 28 times (Drift pad). Step 1 of bar 1: VELOCITY 72, LENGTH 64, the keys F4 and C5: a "
        "drone through all four bars."
    )
    s.kb_track("lead")
    s.kb_sound(-28)
    s.kb_notes(0, 0, ["F4", "C5"], velocity=72, length=64)
    s.kb_live()
    s.say(
        "The knobs (KNOBS < > to the page): KEYS' LFO SYNC one on (4 bars), its LFO FILTER up 12 clicks, its CUTOFF "
        "down 2: the stab opens and closes over the loop. BASS: LEVEL up 6, DUCK up 15. KEYS: DUCK up 10. LEAD: "
        "LEVEL down 13, DUCK up 20."
    )
    s.kb_track("keys")
    s.kb_param("lfo_sync", 1)
    s.kb_param("lfo_filter", 12)
    s.kb_param("cutoff", -2)
    s.kb_param("duck", 10)
    s.kb_track("bass")
    s.kb_param("level", 6)
    s.kb_param("duck", 15)
    s.kb_track("lead")
    s.kb_param("level", -13)
    s.kb_param("duck", 20)
    s.say("PLAY.")
    s.tap("play")
    s.shot(2.0)
    s.go("drums")
    s.shot(3.0)
    return s


# --- Back room piano: classic piano house, G dorian, 123 ----------------------------------

GM9 = ["Bb3", "D4", "F4", "A4"]
C9 = ["Bb3", "D4", "E4", "G4"]


def back_room_piano() -> Session:
    s = Session()

    s.go("pot")
    s.say(
        "Bop Pot: HOUSE, then BUSY 2 and back to 1: 'Four on the floor' (kick, clap on two and four, open hat on "
        "every offbeat, two bars). The first groove brings the Club kit, 122 and BOUNCY (swing 0.25)."
    )
    s.tap("style:1")
    s.key("2", 0.3)
    s.key("1", 0.3)
    s.shot()

    s.go("laptop")
    s.say(
        "Laptop: SCALE twice (dorian), KEY + seven times (C to G), the chords typed 1 4 1 4 (Gm, C, Gm, C), FASTER "
        "once (123)."
    )
    s.key("C")
    s.key("C")
    for _ in range(7):
        s.key("X")
    for chord in "1414":
        s.key(chord)
    s.key("Period")
    s.shot()

    s.go("drums")
    s.say(
        "Drum machine, bars 1 and 2 (the pot's two): HAT on the 'a' of every beat, two clicks softer (84): it "
        "chokes the open hat a sixteenth after it opens. PERC (Shaker) on every sixteenth: the offbeat plain, the "
        "'a' three clicks softer (76), the beat five (60), the 'e' seven (44)."
    )
    shaker = {}
    for beat in range(4):
        shaker.update({beat * 4: 60, beat * 4 + 1: 44, beat * 4 + 2: 100, beat * 4 + 3: 76})
    for bar in (0, 1):
        s.hits("hat", {3: 84, 7: 84, 11: 84, 15: 84}, bar=bar)
        s.hits("perc", shaker, bar=bar)
    s.say(
        "TOM's SOUND two on (Bongo), and the bongos: bar 1 on the 'a' of one (84), the 'and' of three (plain) and "
        "the 'and' of four (76); bar 2 the same with two ghosts (68) on the 'a' of two and of three."
    )
    s.voice_knob("tom", "sound", 2)
    s.hits("tom", {3: 84, 10: 100, 14: 76}, bar=0)
    s.hits("tom", {3: 84, 7: 68, 10: 100, 11: 68, 14: 76}, bar=1)
    s.say("LENGTH, BAR 4: bars 3 and 4 copies of 1 and 2.")
    s.drum_length(4)
    s.say("Bar 4: CLAP on the last two sixteenths (68, 84) and a ghost KICK (60) on the very last: the push into the top.")
    s.hits("clap", {14: 68, 15: 84}, bar=3)
    s.hits("kick", {15: 60}, bar=3)
    s.say("LEVEL knobs: TOM (the bongos) down 9 clicks, PERC (the shaker) down 5.")
    s.voice_knob("tom", "level", -9)
    s.voice_knob("perc", "level", -5)
    s.shot()

    s.go("keyboard")
    s.say(
        "Keyboard: LENGTH, BAR 2 (the laptop made the synth tracks four bars; two are written, then copied). BASS: "
        "SOUND back three times (Organ bass). By steps, bar 1 over Gm: G1 on the 'and' of one and two, G2 on the "
        "'a' after each (84), G1 two steps long on the 'and' of three, Bb1 (84) on the 'e' of four and D2 two steps "
        "on its 'and'. Bar 2 over C: the same on C2 and C3, then Bb1 and A1 stepping down to the G."
    )
    s.kb_track("bass")
    s.kb_sound(-3)
    s.kb_length(2)
    for bar, step, note in [(0, 2, "G1"), (0, 6, "G1"), (1, 2, "C2"), (1, 6, "C2")]:
        s.kb_notes(bar, step, [note], velocity=100, length=1)
    for bar, step, note in [(0, 10, "G1"), (0, 14, "D2"), (1, 10, "C2"), (1, 14, "A1")]:
        s.kb_notes(bar, step, [note], velocity=100, length=2)
    for bar, step, note in [(0, 3, "G2"), (0, 7, "G2"), (0, 13, "Bb1"), (1, 3, "C3"), (1, 7, "C3"), (1, 13, "Bb1")]:
        s.kb_notes(bar, step, [note], velocity=84, length=1)
    s.say(
        "KEYS: SOUND on three times (Piano house). Gm9 is the keys Bb3 D4 F4 A4, C9 is Bb3 D4 E4 G4. Bar 1: Gm9 on "
        "the 'a' of one (84, two steps), the 'and' of two (100, three steps) and the 'and' of three (84, two), and "
        "C9 pushed onto the 'and' of four (100, four steps, held over the bar line). Bar 2: C9 the same, a short "
        "ghost C9 on beat four (68, one step), and Gm9 pushed onto its 'and' of four."
    )
    s.kb_track("keys")
    s.kb_sound(3)
    for bar, step, chord in [(0, 3, GM9), (0, 10, GM9), (1, 3, C9), (1, 10, C9)]:
        s.kb_notes(bar, step, chord, velocity=84, length=2)
    for bar, step, chord in [(0, 6, GM9), (1, 6, C9)]:
        s.kb_notes(bar, step, chord, velocity=100, length=3)
    for bar, step, chord in [(0, 14, C9), (1, 14, GM9)]:
        s.kb_notes(bar, step, chord, velocity=100, length=4)
    s.kb_notes(1, 12, C9, velocity=68, length=1)
    s.say("LEAD: SOUND back 30 times (Silk pad). Step 1 of bar 1: D5 F5 A5, of bar 2: D5 E5 G5, velocity 72, a bar long.")
    s.kb_track("lead")
    s.kb_sound(-30)
    s.kb_notes(0, 0, ["D5", "F5", "A5"], velocity=72, length=16)
    s.kb_notes(1, 0, ["D5", "E5", "G5"])
    s.say("LENGTH, BAR 4: bars 3 and 4 copies of 1 and 2.")
    s.kb_length(4)
    s.say("The mix, on each track's first page: BASS LEVEL up 6, DUCK up 5; KEYS LEVEL down 3; LEAD LEVEL down 15.")
    s.kb_track("bass")
    s.kb_param("level", 6)
    s.kb_param("duck", 5)
    s.kb_track("keys")
    s.kb_param("level", -3)
    s.kb_track("lead")
    s.kb_param("level", -15)
    s.say("PLAY.")
    s.tap("play")
    s.shot(2.0)
    s.go("drums")
    s.shot(3.0)
    return s


# --- Squelch: acid techno, E minor, 133 ------------------------------------------------------

# The acid line, two bars: (bar, step, note, velocity, length). 124 is an
# accent, 84 a plain note; a note two steps long is held into the next one,
# which slides from it.
ACID = [
    (0, 0, "E2", 84, 1), (0, 1, "E2", 84, 1), (0, 2, "E3", 124, 1), (0, 3, "E2", 84, 1),
    (0, 5, "E2", 84, 1), (0, 6, "G2", 84, 2), (0, 7, "A2", 84, 1), (0, 8, "E2", 84, 1),
    (0, 10, "E3", 124, 1), (0, 11, "D3", 84, 2), (0, 12, "B2", 84, 1), (0, 13, "G2", 124, 1),
    (0, 14, "E2", 84, 1), (0, 15, "E3", 84, 1),
    (1, 0, "E2", 84, 1), (1, 1, "E2", 84, 1), (1, 2, "E3", 124, 1), (1, 3, "E2", 84, 1),
    (1, 5, "E2", 84, 1), (1, 6, "G2", 84, 2), (1, 7, "A2", 84, 1), (1, 8, "G2", 84, 1),
    (1, 9, "G2", 124, 1), (1, 11, "A2", 84, 2), (1, 12, "B2", 84, 1), (1, 13, "D3", 124, 2),
    (1, 14, "E3", 84, 1), (1, 15, "D3", 84, 1),
]


def squelch() -> Session:
    s = Session()

    s.go("laptop")
    s.say("Laptop: SCALE once (C minor), KEY + four times (E minor). One bar of chord 1, Em.")
    s.key("C")
    for _ in range(4):
        s.key("X")

    s.go("drums")
    s.say(
        "Drum machine: KIT six clicks back (Club), TEMPO up 33 (133). Bar 1: KICK on every beat, CLAP on two and "
        "four, OPEN HAT on every offbeat, HAT on the 'e' of every beat five clicks soft (60) and on the 'a' plain."
    )
    s.wheel("kit", -6)
    s.wheel("tempo", 33)
    s.hits("kick", {0: 100, 4: 100, 8: 100, 12: 100})
    s.hits("clap", {4: 100, 12: 100})
    s.hits("open_hat", {2: 100, 6: 100, 10: 100, 14: 100})
    s.hits("hat", {1: 60, 3: 100, 5: 60, 7: 100, 9: 60, 11: 100, 13: 60, 15: 100})
    s.say("In the CHANCE view the four soft hats pressed once each (75 %).")
    s.view_taps(1, "hat", {1: 1, 5: 1, 9: 1, 13: 1})
    s.say("LENGTH, BAR 4. Then CYMBAL (the Crash) on the first step of bar 1, and bar 4's CLAP on its last two sixteenths (76, plain).")
    s.drum_length(4)
    s.hits("cymbal", {0: 100}, bar=0)
    s.hits("clap", {14: 76, 15: 100}, bar=3)
    s.shot()

    s.go("keyboard")
    s.say(
        "Keyboard, LEAD: SOUND on 19 times (Acid line), OCTAVE down once, LENGTH, BAR 2. By steps, two bars of "
        "sixteenths round E2 (velocity 84, one step), the accents at 124, and the slides: G2 on the 'and' of two and "
        "D3 on the 'a' of three held two steps, so the next note glides out of them. Bar 1: E2 E2 E3! E2 - E2 G2~ "
        "A2 | E2 - E3! D3~ B2 G2! E2 E3. Bar 2: E2 E2 E3! E2 - E2 G2~ A2 | G2 G2! - A2~ B2 D3!~ E3 D3. Then LENGTH, "
        "BAR 4."
    )
    s.kb_track("lead")
    s.kb_sound(19)
    s.kb_octave(-1)
    s.kb_length(2)
    for velocity, length in [(84, 1), (84, 2), (124, 1), (124, 2)]:
        for bar, step, note, v, n in ACID:
            if (v, n) == (velocity, length):
                s.kb_notes(bar, step, [note], velocity=velocity, length=length)
    s.kb_length(4)
    s.shot()

    s.go("lug")
    s.say(
        "Lug: HOLD (the root, the whole bar), OCTAVE down (E1), THE KNOB forty clicks towards SUB (all the way), "
        "PUMP twice (it was lit at the empty song's 0.4: off, then on at its own 0.6)."
    )
    s.tap("groove:0")
    s.key("Z")
    s.wheel("knob", -40)
    s.key("P")
    s.key("P", 0.3)

    s.go("keyboard")
    s.say(
        "Keyboard, the line: on LEAD, CUTOFF up 5 clicks (about 600 Hz), LFO FILTER up 5 (2 octaves: the sweep over "
        "four bars opens wider), LEVEL down 3. BASS (the Lug's sub): LEVEL down 15, felt more than heard."
    )
    s.kb_track("lead")
    s.kb_param("cutoff", 5)
    s.kb_param("lfo_filter", 5)
    s.kb_param("level", -3)
    s.kb_track("bass")
    s.kb_param("level", -15)

    s.go("drums")
    s.say("Drum machine: CLAP's LEVEL down 3. PLAY.")
    s.voice_knob("clap", "level", -3)
    s.tap("play")
    s.shot(2.0)
    s.go("keyboard")
    s.shot(2.5)
    return s


SESSIONS = {"third-shift": third_shift(), "back-room-piano": back_room_piano(), "squelch": squelch()}
