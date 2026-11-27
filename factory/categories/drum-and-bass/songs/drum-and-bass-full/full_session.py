"""Drum and bass, full: every press that makes the full song from the shipped
drum and bass loop (`songs/drum-and-bass.json`), sitting by sitting. Played by
`auditions/2026-11-28-full-synthwave-dnb/make.py --play drum-and-bass-full`;
the plan is `structure.md`, what came of it `notes.md`.

The first sitting loads the shipped loop from the game's list of songs, gives
it its chords, builds the DJ's form and presses the new material (the
breakdown's chords, pad and held bass, the build's roll, the half time's
kick and snare); the second loads what the first saved and sets the mutes and
the laptop's effects, reading the ARRANGE page's grid as it shows.
"""

from presses import (DRUMS, block, chords, clear_track, clear_voice, every_section, go, hits, key, keys, laptop,
                     length_to, low, note_length, notes_by_steps, pick, roll, say, shot, tap, typed, velocity_by)

TITLE = "Drum and bass, full"
GENRE = "drum and bass"
REPLACES = None
ABOUT = (
    "The shipped drum and bass loop (F minor at 174: the two-step with a drag into the loop's end, a reese under "
    "the kicks, Fm9 to Dbmaj7 and Eb on a warm pad, a short plucked motif) made into a DJ's track: 32 bars of "
    "intro with no bass, a layer every eight and a silent bar, a long first drop with a crash every sixteen, a "
    "breakdown on new chords (Bbm7, Db, Eb, Fm) with a held bass, a build with a snare roll and a riser, the drop, "
    "sixteen bars of half time (the snare on three only, the hats still racing), the drop again at full speed, "
    "and 32 bars out."
)


def part1(ctx) -> list:
    lines = []
    lines += say("Sitting 1. The list of songs (the key left of 1): Drum and bass, the shipped loop. Laptop, chords "
                 "page: bar 1 and the loop's own chords typed 1 1 6 7 (Fm, Fm, Db, Eb: what its notes play). THE "
                 "SCREEN to ARRANGE, PLAY to stop, FROM A LOOP (GENRE guessed: DRUM AND BASS): INTRO 16, DROP 32, "
                 "BREAK 16, DROP again, OUTRO 16.")
    lines += pick(ctx.loop_title)
    lines += go("laptop", 1.4)
    lines += laptop("bar:0", 0.6) + keys("1", "1", "6", "7", wait=0.25)
    lines += key("A", 0.4)
    lines += key("Space", 0.4)
    lines += key("L", 0.5)
    lines += shot(0.4)

    lines += say("Two drops. Laptop: the second DROP block, COPY (DROP 2), the old block chosen and REMOVE; the "
                 "first DROP block, the wheel over its length up to 48.")
    lines += block(3) + key("C", 0.3) + block(3) + key("X", 0.3)
    lines += block(1) + length_to(32, 48)

    lines += say("The breakdown. Laptop: the BREAK block, 8 bars longer (24); chords page, bar 1, chords typed "
                 "4 6 7 1 (Bbm, Db, Eb, Fm). Studio keyboard: KEYS, CLEAR twice; BASS, CLEAR twice, the note "
                 "LENGTH up 13 (14 steps), VELOCITY down a notch, a held root on the one of each bar by steps "
                 "(Bb1, Db2, Eb2, F1), VELOCITY back up. Chord Bar: HOLD, COLOUR to LUSH: its part goes on the "
                 "empty keys and follows the breakdown's chords, in the song's own Warm pad.")
    lines += block(2) + laptop("long:8", 0.3)
    lines += chords(4, 6, 7, 1)
    lines += go("keyboard", 0.4)
    lines += clear_track(1)
    lines += clear_track(0)
    lines += note_length(1, 14) + velocity_by(-1)
    lines += notes_by_steps([(0, 0, low("Bb1")), (1, 0, low("Db2")), (2, 0, low("Eb2")), (3, 0, low("F1"))])
    lines += velocity_by(1)
    lines += go("chord_bar", 0.4)
    lines += tap("chord_bar/rhythm:0", 0.5)
    lines += tap("chord_bar/colour:2", 0.4)
    lines += shot(0.4)

    lines += say("The build. Laptop: the first DROP block, COPY, named BUILD (4), the wheel over its length down "
                 "to 8, LATER once (after the breakdown). Drum machine: SNARE, CLEAR twice, and the roll: GHOST "
                 "quarters in bar 1 and eighths in bar 2, sixteenths in bar 3, ACCENT sixteenths in bar 4, the "
                 "second half of bar 4 struck twice a step (REPEAT view, a tap on each).")
    lines += go("laptop", 0.4)
    lines += block(1) + key("C", 0.3) + key("4", 0.3) + length_to(48, 8) + key("BracketRight", 0.3)
    lines += go("drums", 0.4)
    lines += clear_voice(1)
    lines += roll(1)
    lines += shot(0.3)

    lines += say("The half time. Laptop: the DROP 2 block, COPY, TYPE the name HALF TIME, the wheel over its length "
                 "down to 16. Drum machine: KICK, CLEAR twice, the kick on the one of each bar and on the and of "
                 "two in bar 2; SNARE, CLEAR twice; ACCENT on, the snare on three of each bar; GHOST on, ghosts on "
                 "the a of four (the e of four in bar 2); GHOST off, a last snare on the very end.")
    lines += go("laptop", 0.4)
    lines += block(4) + key("C", 0.3)
    lines += key("T", 0.3) + typed("HALF TIME") + key("Enter", 0.2)
    lines += length_to(32, 16)
    lines += go("drums", 0.4)
    lines += clear_voice(0)
    lines += hits(0, {0: [0], 1: [0, 6], 2: [0], 3: [0]})
    lines += clear_voice(1)
    lines += tap(f"{DRUMS}/accent", 0.3) + hits(1, {0: [8], 1: [8], 2: [8], 3: [8]}) + tap(f"{DRUMS}/accent", 0.2)
    lines += tap(f"{DRUMS}/ghost", 0.3) + hits(1, {0: [14], 1: [11], 2: [14], 3: [14]}) + tap(f"{DRUMS}/ghost", 0.2)
    lines += hits(1, {3: [15]})
    lines += shot(0.3)

    lines += say("The order and the DJ's ends. Laptop: the DROP 2 block, AGAIN, LATER once (after the half time); "
                 "the INTRO and the OUTRO blocks each tapped to 32 bars. Now: INTRO 32, DROP 48, BREAK 24, BUILD "
                 "8, DROP 2 32, HALF TIME 16, DROP 2, OUTRO 32.")
    lines += go("laptop", 0.4)
    lines += block(4) + key("R", 0.3) + key("BracketRight", 0.3)
    lines += block(0) + laptop("length", 0.3)
    lines += block(7) + laptop("length", 0.3)
    lines += block(0)
    lines += shot(0.5)
    return lines


MUTES = {
    "INTRO": {"kick": "1-24,32", "snare": "1-16,32", "hat": "1-8,32", "cymbal": "1-32", "bass": "1-32",
              "lead": "1-8,32"},
    "DROP": {"cymbal": "2-16,18-32,34-48", "lead": "17-24"},
    "BREAK": {"kick": "1-24", "snare": "1-24", "cymbal": "1-24", "lead": "1-24", "hat": "1-16", "bass": "1-16"},
    "BUILD": {"kick": "1-8", "bass": "1-8", "cymbal": "1-8", "snare": "1-4"},
    "DROP 2": {"cymbal": "2-16,18-32"},
    "HALF TIME": {"cymbal": "2-16"},
    "OUTRO": {"cymbal": "1-32", "keys": "1-24", "lead": "1-32", "bass": "17-32", "kick": "25-32", "snare": "25-32",
              "hat": "32"},
}
LANES = {
    "INTRO": [("LOWS", 1, 8, "OUT"), ("HIGHS", 25, 31, "IN")],
    "BREAK": [("ECHO", 24, 24, "LAST")],
    "BUILD": [("HIGHS", 5, 8, "IN")],
    "OUTRO": [("LOWS", 25, 32, "IN")],
}
ENTRIES = ["INTRO", "DROP", "BREAK", "BUILD", "DROP 2", "HALF TIME", "DROP 2", "OUTRO"]


def part2(ctx) -> list:
    lines = []
    lines += say("Sitting 2. The list of songs: Drum and bass, full, as sitting 1 left it. Laptop, ARRANGE, PLAY "
                 "to stop. The intro: the reese and the crash out all through; bars 1 to 8 the pad alone, LOWS "
                 "going OUT; bars 9 to 16 the hats and the motif; bars 17 to 24 the snare too; bars 25 to 31 the "
                 "kick too, HIGHS coming IN; bar 32 the pad alone. The first drop: the crash on bars 1, 17 and 33 "
                 "only, the motif out in bars 17 to 24. The breakdown: no drums but the hats, no motif; the pad "
                 "alone for 16 bars, then the held bass and the hats, the echo thrown on its last beat. The build: "
                 "no kick, reese or crash, the roll in bars 5 to 8, HIGHS IN over them. Drop 2: the crash on bars "
                 "1 and 17. The half time: the crash on bar 1. The outro: drums and reese, the drums alone, the "
                 "hats and the pad under LOWS coming IN, the pad alone at the end.")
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
