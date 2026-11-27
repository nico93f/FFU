"""Pot jungle, 170, the full song: every press that makes it from the loop,
sitting by sitting. Played by `auditions/2026-11-28-full-synthwave-dnb/make.py
--play pot-jungle-170`; the plan is `structure.md`, what came of it
`notes.md`.

The first sitting loads the loop from the game's list of songs and builds the
jungle form with its new material (the edit's break on the Bop Pot, the
breakdown's chords, the build's roll on the clap); the second loads what the
first saved and sets the mutes and the laptop's effects on the ARRANGE page,
reading its grid as it shows. It stays the easy instruments' song: nothing
tonal is written by hand.
"""

from presses import (DRUMS, block, chords, clear_voice, every_section, go, key, keys, laptop, length_to, pick, roll,
                     say, shot, tap, typed, wheel)

TITLE = "Pot jungle, 170"
GENRE = "drum and bass"
REPLACES = None
ABOUT = (
    "The factory's jungle sketch in A minor at 170 (the Bop Pot's Amen, the Lug's sub on each chord, the Chord "
    "Bar's open pad, the Crank climbing each chord) made into an atmospheric jungle track: an intro of the pad, "
    "then the break through a small speaker, then full, a silent bar and the sub on the one; an edit on another "
    "break (the pot's Funky drummer) twice in the track; a breakdown on new chords (Fmaj7, G, Em7, Am) that the "
    "sub, the pad and the lead all follow; the Amen back in the build with a roll on the clap and a riser; a long "
    "second drop and 32 bars out."
)


def part1(ctx) -> list:
    lines = []
    lines += say("Sitting 1. The list of songs (the key left of 1): Pot jungle, 170, the loop. Laptop: THE SCREEN "
                 "to ARRANGE, PLAY to stop, FROM A LOOP (GENRE guessed from the name: DRUM AND BASS): INTRO 16, "
                 "DROP 32, BREAK 16, DROP again, OUTRO 16.")
    lines += pick(ctx.loop_title)
    lines += go("laptop", 1.4)
    lines += key("A", 0.6)
    lines += key("Space", 0.4)
    lines += key("L", 0.5)
    lines += shot(0.4)

    lines += say("The edit. Laptop: the DROP block, COPY, TYPE the name EDIT, the wheel over its length down to 16. "
                 "Bop Pot: STYLE BREAKS, FEEL STRAIGHT, BUSY 5 for every blob (Funky drummer: sixteenth hats, "
                 "ghosts between, the kick stepping), written into the edit only. The style brings its kit again "
                 "(the Break kit, as in the loop's own session), so on the drum machine the HAT's LEVEL goes up 9 "
                 "again, as the loop had it.")
    lines += block(1) + key("C", 0.3)
    lines += key("T", 0.3) + typed("EDIT") + key("Enter", 0.2)
    lines += length_to(32, 16)
    lines += go("pot", 0.4)
    lines += tap("pot/style:3", 0.6) + tap("pot/feel:0", 0.4) + key("5", 0.4)
    lines += shot(0.5)
    lines += go("drums", 0.4)
    lines += tap(f"{DRUMS}/voice:3", 0.5) + wheel(f"{DRUMS}/knob:1", 9, 0.3)

    lines += say("The breakdown. Laptop: the BREAK block, 8 bars longer (24); chords page, bar 1, chords typed "
                 "6 7 5 1 (Fmaj7, G, Em7, Am: the sub, the pad and the lead follow).")
    lines += go("laptop", 0.4)
    lines += block(3) + laptop("long:8", 0.3)
    lines += chords(6, 7, 5, 1)

    lines += say("The build. Laptop: the DROP block, COPY, named BUILD (4), the wheel over its length down to 8, "
                 "LATER twice (after the breakdown). Drum machine: LENGTH, BAR 4 (the two-bar Amen made four), "
                 "CLAP, CLEAR twice (its two ghosts), and the roll on it: GHOST quarters in bar 1 and eighths in "
                 "bar 2, sixteenths in bar 3, ACCENT sixteenths in bar 4, the second half of bar 4 struck twice a "
                 "step (REPEAT view, a tap on each).")
    lines += block(1) + key("C", 0.3) + key("4", 0.3) + length_to(32, 8)
    lines += keys("BracketRight", "BracketRight", wait=0.3)
    lines += go("drums", 0.4)
    lines += tap(f"{DRUMS}/length", 0.4) + tap(f"{DRUMS}/bar:3", 0.3)
    lines += clear_voice(2)
    lines += roll(2)
    lines += shot(0.3)

    lines += say("The long second drop and the order. Laptop: the second DROP block, COPY (DROP 2), the old block "
                 "chosen and REMOVE, the wheel over DROP 2's length up to 48; the EDIT block, AGAIN, LATER three "
                 "times (after the second drop); the INTRO and the OUTRO blocks each tapped to 32 bars. Now: INTRO "
                 "32, DROP 32, EDIT 16, BREAK 24, BUILD 8, DROP 2 48, EDIT, OUTRO 32.")
    lines += go("laptop", 0.4)
    lines += block(5) + key("C", 0.3) + block(5) + key("X", 0.3) + length_to(32, 48)
    lines += block(2) + key("R", 0.3) + keys("BracketRight", "BracketRight", "BracketRight", wait=0.3)
    lines += block(0) + laptop("length", 0.3)
    lines += block(7) + laptop("length", 0.3)
    lines += block(0)
    lines += shot(0.5)
    return lines


DRUMS_WITH_NOTES = ["kick", "snare", "clap", "hat", "open_hat", "perc"]


def every_drum(bars: str, but: tuple = ()) -> dict:
    return {drum: bars for drum in DRUMS_WITH_NOTES if drum not in but}


MUTES = {
    "INTRO": {**every_drum("1-8,32"), "lead": "1-24,32", "bass": "1-32"},
    "EDIT": {"lead": "1-8"},
    "BREAK": {**every_drum("1-24", but=("hat",)), "hat": "1-16", "bass": "1-16"},
    "BUILD": {"bass": "1-8", "clap": "1-4"},
    "DROP 2": {"lead": "33-48"},
    "OUTRO": {**every_drum("25-32"), "keys": "1-24", "lead": "1-32", "bass": "17-32"},
}
LANES = {
    "INTRO": [("LOWS", 1, 8, "OUT"), ("HIGHS", 9, 16, "ON")],
    "BREAK": [("ECHO", 24, 24, "LAST")],
    "BUILD": [("HIGHS", 5, 8, "IN")],
    "OUTRO": [("LOWS", 25, 32, "IN")],
}
ENTRIES = ["INTRO", "DROP", "EDIT", "BREAK", "BUILD", "DROP 2", "EDIT", "OUTRO"]


def part2(ctx) -> list:
    lines = []
    lines += say("Sitting 2. The list of songs: Pot jungle, 170, as sitting 1 left it. Laptop, ARRANGE, PLAY to "
                 "stop. The intro: the sub out all through; bars 1 to 8 the pad alone, LOWS going OUT; bars 9 to "
                 "16 the break under HIGHS held ON (a small speaker); bars 17 to 24 the break full; bars 25 to 31 "
                 "the lead too; bar 32 the pad alone. The edit: the lead from bar 9. The breakdown: no drums or "
                 "sub for 16 bars, then the hats and the sub back, the echo thrown on its last beat. The build: no "
                 "sub, the clap's roll in bars 5 to 8, HIGHS IN over them. The second drop: the lead out for its "
                 "last 16. The outro: the break and the sub, the break alone, then the pad alone under LOWS coming "
                 "IN.")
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
