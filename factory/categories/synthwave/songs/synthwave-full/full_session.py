"""Synthwave, full: every press that makes the full song from the shipped
synthwave loop (`songs/synthwave.json`), sitting by sitting. Played by
`auditions/2026-11-28-full-synthwave-dnb/make.py --play synthwave-full`; the
plan is `structure.md`, what came of it `notes.md`.

The first sitting loads the shipped loop from the game's list of songs, gives
it its chords, builds the sections and presses the new material (the verse's
rock beat, the break's chords, pad, arpeggio and bass); the second loads what
the first saved and sets the mutes and the laptop's effects, reading the
ARRANGE page's grid as it shows.
"""

from presses import (DRUMS, block, chords, clear_track, every_section, go, hits, key, keys, laptop, low, note_length,
                     notes_by_steps, pick, say, shot, tap, velocity_by)

TITLE = "Synthwave, full"
GENRE = "synthwave"
REPLACES = None
ABOUT = (
    "The shipped synthwave loop (D minor at 110: four on the floor, the octave pump, a warm pad, a plucked "
    "arpeggio) made into a verse-and-chorus song. The verses drop to the rock beat (the kick on one and three) "
    "with the arpeggio held back for eight bars, the choruses are the loop whole with a crash every eight bars "
    "and the toms into each half, and a break on new chords (Gm, Bb, F, C) takes the drums out and brings them "
    "back: its pad from the Chord Bar, its arpeggio turned on the Crank and its bass by hand, all on the break's "
    "chords."
)


def halves(*roots: str) -> list:
    """The bass in half notes: each bar's root on the one, then three notches
    softer on three (the note LENGTH already at 8)."""
    lines = notes_by_steps([(bar, 0, low(root)) for bar, root in enumerate(roots)])
    lines += velocity_by(-3)
    lines += notes_by_steps([(bar, 8, low(root)) for bar, root in enumerate(roots)])
    return lines + velocity_by(3)


def part1(ctx) -> list:
    lines = []
    lines += say("Sitting 1. The list of songs (the key left of 1): Synthwave, the shipped loop. Laptop, chords "
                 "page: bar 1 and the loop's own chords typed 1 6 3 7 (Dm, Bb, F, C: what its notes play; the "
                 "shipped song has none written). THE SCREEN to ARRANGE, PLAY to stop, FROM A LOOP (GENRE guessed: "
                 "SYNTHWAVE): INTRO 8, VERSE 16, CHORUS 16, BREAK 8, CHORUS again, OUTRO 8.")
    lines += pick(ctx.loop_title)
    lines += go("laptop", 1.4)
    lines += laptop("bar:0", 0.6) + keys("1", "6", "3", "7", wait=0.25)
    lines += key("A", 0.4)
    lines += key("Space", 0.4)
    lines += key("L", 0.5)
    lines += shot(0.4)

    lines += say("The verse: the rock beat and a bass that holds back. Laptop: the VERSE block. Drum machine: KICK, "
                 "the hits on two and four taken off in each of the four bars (a tap on each): the kick on one and "
                 "three under the same snare and clap. Studio keyboard: BASS, CLEAR twice (the pump goes from the "
                 "verse only), the note LENGTH up 7 (8 steps), half notes by steps on the loop's roots, D2, Bb1, "
                 "F2, C2 (the root on the one, three notches softer on three): the pump is the chorus's.")
    lines += block(1)
    lines += go("drums", 0.4)
    lines += tap(f"{DRUMS}/voice:0", 0.5)
    lines += hits(0, {0: [4, 12], 1: [4, 12], 2: [4, 12], 3: [4, 12]})
    lines += go("keyboard", 0.4)
    lines += clear_track(0)
    lines += note_length(1, 8)
    lines += halves("D2", "Bb1", "F2", "C2")
    lines += shot(0.3)

    lines += say("The order. Laptop: the VERSE block, AGAIN, LATER once; the first CHORUS block, AGAIN, LATER "
                 "once. Now: INTRO, VERSE, CHORUS, VERSE, CHORUS, BREAK, CHORUS, OUTRO.")
    lines += go("laptop", 0.4)
    lines += block(1) + key("R", 0.3) + key("BracketRight", 0.3)
    lines += block(2) + key("R", 0.3) + key("BracketRight", 0.3)
    lines += shot(0.3)

    lines += say("The break. Laptop: the BREAK block, its length tapped to 16; chords page, bar 1, chords typed "
                 "4 6 3 7 (Gm, Bb, F, C). Studio keyboard: KEYS, CLEAR twice (the loop's chords out of the break "
                 "only); BASS, CLEAR twice, half notes by steps on G1, Bb1, F1, C2. Chord Bar: HOLD, COLOUR to "
                 "PLAIN: its part goes on the empty keys and follows the break's chords, in the song's own Warm "
                 "pad.")
    lines += block(5) + laptop("length", 0.3)
    lines += chords(4, 6, 3, 7)
    lines += go("keyboard", 0.4)
    lines += clear_track(1)
    lines += clear_track(0)
    lines += halves("G1", "Bb1", "F1", "C2")
    lines += go("chord_bar", 0.4)
    lines += tap("chord_bar/rhythm:0", 0.5)
    lines += tap("chord_bar/colour:0", 0.4)
    lines += shot(0.4)

    lines += say("The break's arpeggio. Laptop: LOOP IT (the break goes round, playing). Crank: UP, 1/16, RANGE "
                 "1, REC, turned for five bars, REC off: the lead's notes in the break become the crank's part, "
                 "the chords' notes in sixteenths, in the song's own Short pluck. Laptop: LOOP IT off, PLAY to "
                 "stop.")
    lines += go("laptop", 0.4)
    lines += key("H", 0.4)
    lines += go("crank", 0.6)
    lines += tap("crank/shape:0", 0.5) + tap("crank/rate:3", 0.3) + key("1", 0.3)
    lines += key("R", 0.3)
    lines += key("C+", 0.3)
    lines += shot(4.0)
    lines += key("C-", 7.2)
    lines += key("R", 0.4)
    lines += go("laptop", 0.6)
    lines += key("H", 0.3) + key("Space", 0.3)
    lines += block(0)
    lines += shot(0.5)
    return lines


MUTES = {
    "INTRO": {"kick": "1-8", "snare": "1-8", "clap": "1-8", "open_hat": "1-8", "tom": "1-7", "cymbal": "1-8",
              "bass": "1-8", "hat": "1-4"},
    "BREAK": {"kick": "1-8", "snare": "1-12", "clap": "1-12", "hat": "1-8", "open_hat": "1-12", "tom": "1-15",
              "cymbal": "1-16", "bass": "1-8"},
    "OUTRO": {"kick": "3-8", "snare": "3-8", "clap": "3-8", "open_hat": "3-8", "hat": "5-8", "tom": "3-8",
              "cymbal": "2-8", "bass": "5-8", "lead": "8"},
}
LANES = {
    "BREAK": [("ECHO", 8, 8, "LAST"), ("HIGHS", 15, 16, "IN")],
}
ENTRIES = ["INTRO", "VERSE", "CHORUS", "VERSE", "CHORUS", "BREAK", "CHORUS", "OUTRO"]


def part2(ctx) -> list:
    lines = []
    lines += say("Sitting 2. The list of songs: Synthwave, full, as sitting 1 left it. Laptop, ARRANGE, PLAY to "
                 "stop. The intro: the open hat out all through. The break: bars 1 to 8 the pad and the arpeggio "
                 "alone on the new chords, the echo thrown on bar 8's last beat; bars 9 to 12 the kick, the hats "
                 "and the bass back; bars 13 to 16 everything, the toms in bar 16, HIGHS dragged IN over bars 15 "
                 "and 16. The outro: the hats on until bar 4.")
    lines += pick(ctx.title)
    lines += go("laptop", 1.4)
    lines += key("A", 0.6)
    lines += key("Space", 0.4)
    lines += shot(0.3)
    lines += every_section(ctx.song, ENTRIES, MUTES, LANES)
    lines += block(0)
    lines += shot(0.4)
    return lines


PARTS = [part1, part2]
