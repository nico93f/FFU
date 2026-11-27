"""Neon coast, the full song: every press that makes it from the loop, sitting
by sitting. Played by `auditions/2026-11-28-full-synthwave-dnb/make.py --play
neon-coast`; the plan is `structure.md`, what came of it `notes.md`.

Each sitting is a function giving lines of `(seconds after the one before,
what)` (the helpers are in the batch's `presses.py`). The first loads the
loop from the game's list of songs and builds the song's sections and new
material; the second loads what the first saved and sets the mutes and the
laptop's effects on the ARRANGE page, reading its grid as it shows.
"""

from presses import (DRUMS, KEYBOARD, block, chords, every_section, go, hits, key, keys, lanes, laptop, length_to,
                     mutes, notes_by_steps, pick, say, shot, tap, typed, wheel)

TITLE = "Neon coast"
GENRE = "synthwave"
REPLACES = None
ABOUT = (
    "Outrun synthwave in A minor at 104, the factory's Neon coast loop (the gated clap, the octave-pumping bass, "
    "the supersaw pad and the Folded pluck arpeggio) made into a pop song without a singer, the song the game "
    "boots into. The verses hold back (the bass in half notes, the arpeggio and the gated clap coming in halfway), "
    "a pre-chorus climbs to two bars of the VII with the snare doubling up and a riser, the chorus is the loop "
    "whole, a bridge on new chords drops the drums and brings them back a layer at a time, and the last chorus "
    "goes four on the floor."
)

# The studio keyboard's keys for the bass, from its lowest (C0).
NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def low(name: str) -> int:
    """A note's key on the keyboard showing the bass: A1 is 21."""
    return NOTE[name[0]] + 12 * int(name[1:])


def halves(*roots: str) -> list:
    """The bass in half notes (the note LENGTH at 8 steps): each bar's root on
    the one at the keyboard's VELOCITY, then three notches softer on three."""
    lines = notes_by_steps([(bar, 0, low(root)) for bar, root in enumerate(roots)])
    lines += wheel(f"{KEYBOARD}/note:0", -3)
    lines += notes_by_steps([(bar, 8, low(root)) for bar, root in enumerate(roots)])
    return lines + wheel(f"{KEYBOARD}/note:0", 3)


def new_bass(*roots: str) -> list:
    """The bass of the section shown: the loop's taken off (CLEAR twice), and
    half notes on these roots written by steps."""
    return tap(f"{KEYBOARD}/track:0", 0.4) + tap(f"{KEYBOARD}/clear", 0.3) + tap(f"{KEYBOARD}/clear", 0.25) + halves(
        *roots)


def part1(ctx) -> list:
    lines = []
    lines += say("Sitting 1. The list of songs (the key left of 1): Neon coast, the loop. Laptop: THE SCREEN to "
                 "ARRANGE, PLAY to stop it, FROM A LOOP (GENRE guessed: SYNTHWAVE): INTRO 8, VERSE 16, CHORUS 16, "
                 "BREAK 8, CHORUS again, OUTRO 8, made of the loop by mutes and effects.")
    lines += pick(ctx.loop_title)
    lines += go("laptop", 1.4)
    lines += key("A", 0.6)
    lines += shot(0.3)
    lines += key("Space", 0.4)
    lines += key("L", 0.5)
    lines += shot(0.4)

    lines += say("The verse's bass. Laptop: the VERSE block. Studio keyboard: BASS, CLEAR twice (the pump goes "
                 "from the verse only), the note LENGTH up 7 (8 steps); by steps, the root on the one of each bar "
                 "(A1, F1, C2, G1), VELOCITY down three notches, the same roots on three, VELOCITY back up.")
    lines += block(1)
    lines += go("keyboard", 0.4)
    lines += tap(f"{KEYBOARD}/track:0", 0.5) + tap(f"{KEYBOARD}/clear", 0.3) + tap(f"{KEYBOARD}/clear", 0.25)
    lines += wheel(f"{KEYBOARD}/note:1", 7, 0.3)
    lines += halves("A1", "F1", "C2", "G1")
    lines += shot(0.3)

    lines += say("The pre-chorus. Laptop: COPY the verse, TYPE the name PRE, the wheel over its length down two "
                 "clicks (8 bars); on the chords page, bar 1 and the chords typed 4 6 7 7 (Dm, F, G, G: the pad and "
                 "the arpeggio follow). Studio keyboard: CLEAR the bass twice, half notes on D2, F1, G1, G1.")
    lines += go("laptop", 0.4)
    lines += key("C", 0.4)
    lines += key("T", 0.3) + typed("PRE") + key("Enter", 0.2)
    lines += length_to(16, 8)
    lines += chords(4, 6, 7, 7)
    lines += shot(0.3)
    lines += go("keyboard", 0.4)
    lines += new_bass("D2", "F1", "G1", "G1")

    lines += say("The pre-chorus's snare climb. Drum machine: SNARE, BAR 4 on the pads; GHOST on, hits on the one "
                 "and its and; GHOST off, hits on the and of two and on three; ACCENT on, hits on the and of three "
                 "and of four; ACCENT off (with the snare already on two and four: eighths all through the bar, "
                 "rising).")
    lines += go("drums", 0.4)
    lines += tap(f"{DRUMS}/voice:1", 0.5)
    lines += tap(f"{DRUMS}/ghost", 0.3) + hits(1, {3: [0, 2]}) + tap(f"{DRUMS}/ghost", 0.2)
    lines += hits(1, {3: [6, 8]})
    lines += tap(f"{DRUMS}/accent", 0.2) + hits(1, {3: [10, 14]}) + tap(f"{DRUMS}/accent", 0.2)
    lines += shot(0.3)

    lines += say("The order. Laptop: the VERSE block, COPY (VERSE 2), its length down to 8, LATER twice (after the "
                 "first chorus); the PRE block, AGAIN, LATER twice; the first CHORUS block, AGAIN, LATER twice. Now: "
                 "INTRO, VERSE, PRE, CHORUS, VERSE 2, PRE, CHORUS, BREAK, CHORUS, OUTRO.")
    lines += go("laptop", 0.4)
    lines += block(1) + key("C", 0.3) + length_to(16, 8) + keys("BracketRight", "BracketRight", wait=0.3)
    lines += block(2) + key("R", 0.3) + keys("BracketRight", "BracketRight", wait=0.3)
    lines += block(3) + key("R", 0.3) + keys("BracketRight", "BracketRight", wait=0.3)
    lines += shot(0.3)

    lines += say("The bridge. Laptop: the BREAK block, named BRIDGE (7), its length tapped to 16; chords typed "
                 "6 7 5 1 (F, G, Em, Am). Studio keyboard: CLEAR the bass twice, half notes on F1, G1, E2, A1.")
    lines += block(7) + key("7", 0.3) + laptop("length", 0.3)
    lines += chords(6, 7, 5, 1)
    lines += go("keyboard", 0.4)
    lines += new_bass("F1", "G1", "E2", "A1")

    lines += say("The last chorus, bigger. Laptop: the last CHORUS block, COPY (CHORUS 2), then the old block "
                 "chosen and REMOVE. Drum machine: KICK, on two and four of every bar (four on the floor, with "
                 "the loop's push on the and of three).")
    lines += go("laptop", 0.4)
    lines += block(8) + key("C", 0.3) + block(8) + key("X", 0.3)
    lines += go("drums", 0.4)
    lines += tap(f"{DRUMS}/voice:0", 0.5)
    lines += hits(0, {0: [4, 12], 1: [4, 12], 2: [4, 12], 3: [4, 12]})
    lines += shot(0.3)
    lines += go("laptop", 0.4)
    lines += block(0)
    lines += shot(0.5)
    return lines


# Sitting 2: what each section mutes (bars from 1), and its lanes. A track
# with notes that is not named plays all through.
MUTES = {
    "VERSE": {"lead": "1-8", "clap": "1-8", "cymbal": "1-16", "tom": "1-15"},
    "PRE": {"cymbal": "1-8", "tom": "1-7"},
    "VERSE 2": {"lead": "1-4", "clap": "1-4", "cymbal": "1-8", "tom": "1-7"},
    "BRIDGE": {"kick": "1-8", "snare": "1-12", "clap": "1-12", "hat": "1-8", "tom": "1-15", "cymbal": "1-16",
               "bass": "1-12"},
}
LANES = {
    "PRE": [("HIGHS", 7, 8, "IN")],
    "BRIDGE": [("ECHO", 8, 8, "LAST"), ("HIGHS", 15, 16, "IN")],
}
ENTRIES = ["INTRO", "VERSE", "PRE", "CHORUS", "VERSE 2", "PRE", "CHORUS", "BRIDGE", "CHORUS 2", "OUTRO"]


def part2(ctx) -> list:
    lines = []
    lines += say("Sitting 2. The list of songs: Neon coast, as sitting 1 left it. Laptop, ARRANGE, PLAY to stop "
                 "it. The verse: the arpeggio and the gated clap muted in bars 1 to 8 (dragged along their rows), "
                 "the crash all through, the toms but in bar 16. The pre-chorus: the arpeggio and the clap all "
                 "through, the toms in bar 8 only, HIGHS dragged IN over bars 7 and 8 (the riser). Verse 2: the "
                 "arpeggio and the clap from bar 5, the toms in bar 8. The bridge: bars 1 to 8 the pad and the "
                 "arpeggio alone on the new chords, the echo thrown on bar 8's last beat; bars 9 to 12 the kick "
                 "and the hats back; bars 13 to 16 everything, the toms in bar 16, HIGHS dragged IN over bars 15 "
                 "and 16 into the last chorus.")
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
