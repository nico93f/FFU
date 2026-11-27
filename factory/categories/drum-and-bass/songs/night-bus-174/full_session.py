"""Night bus, 174, the full song: every press that makes it from the loop,
sitting by sitting. Played by `auditions/2026-11-28-full-synthwave-dnb/make.py
--play night-bus-174`; the plan is `structure.md`, what came of it `notes.md`.

The first sitting loads the loop from the game's list of songs and builds the
DJ's form in 32-bar phrases with its new material (a crash, the switch-up's
reese line, the breakdown's chords, the build's roll); the second loads what
the first saved and sets the mutes and the laptop's effects on the ARRANGE
page, reading its grid as it shows.
"""

from presses import (DRUMS, block, chords, clear_track, clear_voice, every_section, go, hits, key, keys, laptop,
                     length_to, low, note_length, notes_by_steps, pick, roll, say, shot, tap, typed, velocity_by)

TITLE = "Night bus, 174"
GENRE = "drum and bass"
REPLACES = None
ABOUT = (
    "The factory's liquid roller in G minor at 174 (the two-step with ghost snares, a rolling reese, a pad of "
    "minor ninths and a glass bell going up and down each chord) made into a DJ's track in 32-bar phrases: an "
    "intro with no bass that opens up and brings the drums in a layer at a time and holds its breath for a bar, "
    "the drop with the reese and a crash on the one, a switch-up on a busier reese line, a breakdown on new "
    "chords (Ebmaj7, Dm7, Cm7) with the drums gone, an eight-bar build with a snare roll and a riser, both drops "
    "again, and 32 bars out for the next record."
)


def part1(ctx) -> list:
    lines = []
    lines += say("Sitting 1. The list of songs (the key left of 1): Night bus, 174, the loop. Laptop: THE SCREEN "
                 "to ARRANGE, PLAY to stop, FROM A LOOP (GENRE guessed: DRUM AND BASS): INTRO 16, DROP 32, BREAK "
                 "16, DROP again, OUTRO 16.")
    lines += pick(ctx.loop_title)
    lines += go("laptop", 1.4)
    lines += key("A", 0.6)
    lines += key("Space", 0.4)
    lines += key("L", 0.5)
    lines += shot(0.4)

    lines += say("The crash. Laptop: the DROP block. Drum machine: CYMBAL (the Break kit's crash), one hit on the "
                 "one of bar 1.")
    lines += block(1)
    lines += go("drums", 0.4)
    lines += tap(f"{DRUMS}/voice:7", 0.5) + hits(7, {0: [0]})

    lines += say("The switch-up. Laptop: COPY the drop, TYPE the name SWITCH. Studio keyboard: BASS, CLEAR twice, "
                 "then by steps: the root on the one of each bar, 6 steps long (G1, C2, F1, Bb1); on the and of "
                 "three, 4 steps (G2, Eb2, F2, D2); four notches softer and 2 steps long, the root again on the a "
                 "of two (G1, C2, F1, Bb1) and a pickup on the and of four (F2, D2, Eb2, A1).")
    lines += go("laptop", 0.4)
    lines += key("C", 0.4)
    lines += key("T", 0.3) + typed("SWITCH") + key("Enter", 0.2)
    lines += go("keyboard", 0.4)
    lines += clear_track(0)
    lines += note_length(1, 6)
    lines += notes_by_steps([(0, 0, low("G1")), (1, 0, low("C2")), (2, 0, low("F1")), (3, 0, low("Bb1"))])
    lines += note_length(6, 4)
    lines += notes_by_steps([(0, 10, low("G2")), (1, 10, low("Eb2")), (2, 10, low("F2")), (3, 10, low("D2"))])
    lines += note_length(4, 2) + velocity_by(-4)
    lines += notes_by_steps([(0, 7, low("G1")), (0, 14, low("F2")), (1, 7, low("C2")), (1, 14, low("D2")),
                             (2, 7, low("F1")), (2, 14, low("Eb2")), (3, 7, low("Bb1")), (3, 14, low("A1"))])
    lines += velocity_by(4)
    lines += shot(0.3)

    lines += say("The breakdown. Laptop: the BREAK block, 8 bars longer (24); chords page, bar 1, chords typed "
                 "6 5 4 4 (Ebmaj7, Dm7, Cm7, Cm7: the pad and the bells follow).")
    lines += go("laptop", 0.4)
    lines += block(3) + laptop("long:8", 0.3)
    lines += chords(6, 5, 4, 4)

    lines += say("The build. Laptop: the DROP block, COPY, named BUILD (4), the wheel over its length down to 8, "
                 "LATER twice (after the breakdown). Drum machine: LENGTH, BAR 4 (the two-bar drums made four), "
                 "SNARE, CLEAR twice, and the roll: GHOST quarters in bar 1 and eighths in bar 2, sixteenths in "
                 "bar 3, ACCENT sixteenths in bar 4, the second half of bar 4 struck twice a step (REPEAT view, "
                 "a tap on each).")
    lines += block(1) + key("C", 0.3) + key("4", 0.3) + length_to(32, 8)
    lines += keys("BracketRight", "BracketRight", wait=0.3)
    lines += go("drums", 0.4)
    lines += tap(f"{DRUMS}/length", 0.4) + tap(f"{DRUMS}/bar:3", 0.3)
    lines += clear_voice(1)
    lines += roll(1)
    lines += shot(0.3)

    lines += say("The order and the DJ's ends. Laptop: the SWITCH block, AGAIN, LATER three times (after the "
                 "second drop); the INTRO and the OUTRO blocks, each tapped to 32 bars. Now: INTRO 32, DROP 32, "
                 "SWITCH 32, BREAK 24, BUILD 8, DROP, SWITCH, OUTRO 32.")
    lines += go("laptop", 0.4)
    lines += block(2) + key("R", 0.3) + keys("BracketRight", "BracketRight", "BracketRight", wait=0.3)
    lines += block(0) + laptop("length", 0.3)
    lines += block(7) + laptop("length", 0.3)
    lines += block(0)
    lines += shot(0.5)
    return lines


MUTES = {
    "INTRO": {"kick": "1-24,32", "snare": "1-24,32", "hat": "1-16,32", "bass": "1-32", "lead": "32"},
    "DROP": {"cymbal": "2-32", "lead": "25-32"},
    "SWITCH": {"cymbal": "2-32", "lead": "1-8"},
    "BREAK": {"kick": "1-24", "snare": "1-24", "hat": "1-16", "bass": "1-24"},
    "BUILD": {"kick": "1-8", "snare": "1-4", "cymbal": "1-8", "bass": "1-8"},
    "OUTRO": {"keys": "1-24", "lead": "1-32", "bass": "17-32", "kick": "25-32", "snare": "25-32", "hat": "32"},
}
LANES = {
    "INTRO": [("LOWS", 1, 16, "OUT"), ("HIGHS", 25, 31, "IN")],
    "BREAK": [("ECHO", 24, 24, "LAST")],
    "BUILD": [("HIGHS", 5, 8, "IN")],
    "OUTRO": [("LOWS", 25, 32, "IN")],
}
ENTRIES = ["INTRO", "DROP", "SWITCH", "BREAK", "BUILD", "DROP", "SWITCH", "OUTRO"]


def part2(ctx) -> list:
    lines = []
    lines += say("Sitting 2. The list of songs: Night bus, 174, as sitting 1 left it. Laptop, ARRANGE, PLAY to "
                 "stop. The intro: the bass out all through; bars 1 to 16 the pad and the bells alone, LOWS going "
                 "OUT over them; bars 17 to 24 the hats; bars 25 to 31 the kick and the snare too, HIGHS coming IN; "
                 "bar 32 the pad alone. The drop: the crash on bar 1 only, the bells out for the last eight. The "
                 "switch: the crash on bar 1, the bells from bar 9. The breakdown: no kick, snare or reese, the "
                 "hats back for the last eight, the echo thrown on its last beat. The build: no kick or reese, the "
                 "loop's snare out and the roll in bars 5 to 8, HIGHS IN over them. The outro: drums and reese, "
                 "then the drums alone, then the hats and the pad with LOWS coming IN, the pad alone at the end.")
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
