"""The song factory's sessions for the full house and techno songs
(iteration 7, package F): what was pressed, and when, written as music (see
`studio.py`). Read by `play.py` (which plays them in the game) and `make.py`
(which writes the presses and the recipes from the same lines).

Steps are sixteenths of a bar from 0; bars from 0 in the code. Every `say`
line is the recipe in plain words for the presses after it, bars counted
from 1 as the plans count them. Each song's plan is `structure.md` in its
folder; where the session differs, `notes.md` there says why.
"""

import json
from pathlib import Path

from studio import ECHO, FILTER, GATE, HIGHS, LOWS, TRACKS, Session

ROOT = Path(__file__).resolve().parent.parent.parent


def loop_rows(path: str) -> set[int]:
    """The tracks with notes in a loop: the rows its sections start with."""
    song = json.loads((ROOT / path).read_text())
    return {TRACKS.index(entry["id"]) for entry in song["tracks"] if entry.get("notes")}


def start(title: str, folder: str, listed: str, sections: list[tuple[str, int]], chords: str = "") -> Session:
    """A session that loads the loop off the game's list, stops the studio's
    song at its laptop, opens the ARRANGE page and makes the sections: the
    loop copied once for each, then each named and given its length, in
    order. `listed` is the loop's file as the list reads it. `chords`, if
    any, are typed into the loop on the chords page first, so that every
    copy has them."""
    from play import index_of

    loop = folder + "/loop.json" if (ROOT / folder / "loop.json").is_file() else listed
    s = Session(title, loop_rows(loop))
    s.folder = folder
    s.loop = loop
    s.load(index_of(listed), title)
    s.go("laptop")
    s.say("Laptop: PLAY, to stop the song in the studio (it becomes the studio's own).")
    s.tap("play")
    if chords:
        s.say(
            f"The chord keys {' '.join(chords)}: the loop's chords, which its notes play but its file never "
            "said (for the screens; nothing in it follows them)."
        )
        s.chords(chords)
    s.say("A: the ARRANGE page.")
    s.arrange()
    s.say(
        f"COPY (C) {len(sections) - 1} times: {len(sections)} copies of the loop in a row. Then each block in "
        "turn, named (its number key for a name on the list, or T and the name typed) and made as long as it "
        "is (the wheel over the length, four bars a click): "
        + ", ".join(f"{name} {bars}" for name, bars in sections) + "."
    )
    for _ in range(len(sections) - 1):
        s.copy()
    for entry, (name, bars) in enumerate(sections):
        s.choose(entry)
        s.name(name)
        s.length(bars)
    return s


def every(first: int, step: int, last: int) -> list[int]:
    return list(range(first, last + 1, step))


def roll(s: Session, existing: dict[int, int] | None = None, repeated: tuple[int, ...] = ()) -> None:
    """The snare roll that builds, on the drum machine, over the four bars of
    the section's loop: quarters, eighths, sixteenths, then sixteenths
    doubled. `existing` is the loop's own hits in bar 4 (step -> velocity),
    turned up with the wheel instead of tapped (a tap would take them away);
    `repeated` the ones already doubled."""
    existing = existing or {}
    s.hits("snare", {0: 60, 4: 68, 8: 76, 12: 84}, bar=0)
    s.hits("snare", {0: 68, 2: 68, 4: 76, 6: 76, 8: 84, 10: 84, 12: 92, 14: 92}, bar=1)
    rising = [76, 76, 76, 76, 84, 84, 84, 84, 92, 92, 92, 92, 100, 100, 100, 100]
    s.hits("snare", {step: rising[step] for step in range(16)}, bar=2)
    last = {step: (100 if step < 8 else 127) for step in range(16)}
    s.hits("snare", {step: velocity for step, velocity in last.items() if step not in existing}, bar=3)
    for step, velocity in existing.items():
        s.wheel(f"step:1:{step}", (127 - velocity + 7) // 8)
    s.view_taps(2, "snare", {step: 1 for step in range(8, 16) if step not in repeated})


# --- Back room piano: classic piano house, G dorian, 123 -----------------------------------

BRP = "factory/categories/house/songs/back-room-piano"


def back_room_piano() -> Session:
    s = start("Back room piano", BRP, BRP + "/song.json", [
        ("INTRO", 16), ("GROOVE", 16), ("PIANO", 16), ("FULL", 16), ("BREAK", 16), ("BUILD", 8), ("DROP", 32),
        ("DROP DOWN", 16), ("OUTRO", 32),
    ])

    # The new material first: the mutes come after, once every track that
    # plays in a section has its row.
    s.say("Block 5, BREAK: on the chords page (A) the chord keys 7 3 2 5 (Fmaj7, Bbmaj7, Am7, Dm7), then A back.")
    s.choose(4)
    s.chords("7325")
    s.arrange()
    s.go("keyboard")
    s.say(
        "Keyboard, with BREAK chosen: the red button twice (the section's bass, piano and pad emptied). KEYS (Piano "
        "house): the loop's comp on the new chords, harder than the loop's (the piano carries the break alone), "
        "each bar's chord on the 'a' of one (108, two steps), the 'and' of two (124, three steps) and the 'and' of "
        "three (108, two), and the next bar's chord pushed onto the 'and' of four (124, four steps): Fmaj9 A3 C4 E4 "
        "G4, Bbmaj9 A3 C4 D4 F4, Am9 G3 B3 C4 E4, Dm9 A3 C4 E4 F4. LEAD (Silk pad), VELOCITY 124, LENGTH 16, a chord "
        "held each bar: C5 E5 A5, D5 F5 A5, C5 E5 G5, D5 F5 A5."
    )
    s.kb_reset()
    s.kb_wipe()
    s.kb_track("keys")
    piano = [["A3", "C4", "E4", "G4"], ["A3", "C4", "D4", "F4"], ["G3", "B3", "C4", "E4"], ["A3", "C4", "E4", "F4"]]
    for velocity, length, steps, ahead in ((108, 2, (3, 10), 0), (124, 3, (6,), 0), (124, 4, (14,), 1)):
        for bar in range(4):
            for step in steps:
                s.kb_notes(bar, step, piano[(bar + ahead) % 4], velocity=velocity, length=length)
    s.kb_track("lead")
    pad = [["C5", "E5", "A5"], ["D5", "F5", "A5"], ["C5", "E5", "G5"], ["D5", "F5", "A5"]]
    for bar, chord in enumerate(pad):
        s.kb_notes(bar, 0, chord, velocity=124, length=16)
    s.kb_live()

    s.go("laptop")
    s.say("Laptop: block 6, BUILD.")
    s.choose(5)
    s.go("drums")
    s.say(
        "Drum machine, with BUILD chosen: SNARE, a roll over the four bars getting faster and louder: quarters "
        "(60 to 84), eighths (68 to 92), sixteenths (76 to 100), then sixteenths with the last eight accented "
        "(Shift) and doubled in the REPEAT view."
    )
    s.drum_reset()
    roll(s)

    s.say(
        "Laptop: block 4, FULL; drum machine: CYMBAL (the crash) on the one of bar 1, a click softer (92). The same "
        "for block 7, DROP, and there a SNARE under the clap on two and four of every bar, three clicks softer (76): "
        "the drop hits harder than FULL."
    )
    for entry in (3, 6):
        s.go("laptop")
        s.choose(entry)
        s.go("drums")
        s.drum_reset()
        s.hits("cymbal", {0: 92})
    for bar in range(4):
        s.hits("snare", {4: 76, 12: 76}, bar=bar)

    s.go("laptop")
    s.say(
        "The mutes, block by block (a tap on a bar's cell, a drag along a row for several, a tap on a track's name "
        "for all of them), and the lanes under them."
    )
    s.choose(0)
    s.say("INTRO: BASS, KEYS, LEAD all through; CLAP and OPEN HAT bars 1 to 8; TOM (the bongos) bars 1 to 12.")
    for name in ("bass", "keys", "lead"):
        s.mute(name, "all")
    s.mute("clap", every(0, 1, 7))
    s.mute("open_hat", every(0, 1, 7))
    s.mute("tom", every(0, 1, 11))
    s.choose(1)
    s.say("GROOVE: KEYS and LEAD all through; ECHO thrown on the last beat of bar 16.")
    s.mute("keys", "all")
    s.mute("lead", "all")
    s.lane(ECHO, 15)
    s.choose(2)
    s.say("PIANO: LEAD all through.")
    s.mute("lead", "all")
    s.choose(3)
    s.say("FULL: CYMBAL on bars 5, 9 and 13 (the crash on the one only).")
    s.mute("cymbal", [4, 8, 12])
    s.choose(4)
    s.say(
        "BREAK: every drum on bars 1 to 8 (the piano and the pad alone); KICK and OPEN HAT on 9 to 16 (the clap, "
        "the hat, the shaker and the bongos come back, the groove without its floor); ECHO thrown on the last beat "
        "of bar 16."
    )
    for name in ("kick", "open_hat"):
        s.mute(name, "all")
    for name in ("clap", "hat", "tom", "perc"):
        s.mute(name, every(0, 1, 7))
    s.lane(ECHO, 15)
    s.choose(5)
    s.say(
        "BUILD: KICK and BASS all through; CLAP and SNARE bars 1 to 4 (the roll plays in 5 to 8). HIGHS dragged over "
        "bars 5 to 8: IN (the riser), let go on the drop's one."
    )
    s.mute("kick", "all")
    s.mute("bass", "all")
    s.mute("clap", every(0, 1, 3))
    s.mute("snare", every(0, 1, 3))
    s.lane(HIGHS, 4, 7, "IN")
    s.choose(6)
    s.say("DROP: CYMBAL on bars 5, 9, 13, 21, 25 and 29 (the crash on bars 1 and 17); ECHO thrown on the last beat of bar 32.")
    s.mute("cymbal", [4, 8, 12, 20, 24, 28])
    s.lane(ECHO, 31)
    s.choose(7)
    s.say("DROP DOWN: LEAD all through, KEYS bars 1 to 12 (the piano teasing back for the last four).")
    s.mute("lead", "all")
    s.mute("keys", every(0, 1, 11))
    s.choose(8)
    s.say(
        "OUTRO: LEAD all through; KEYS from bar 9; BASS from 17; CLAP, OPEN HAT and TOM from 25 (the kick, the hat "
        "and the shaker, as it began)."
    )
    s.mute("lead", "all")
    s.mute("keys", every(8, 1, 31))
    s.mute("bass", every(16, 1, 31))
    for name in ("clap", "open_hat", "tom"):
        s.mute(name, every(24, 1, 31))
    s.say("Block 4, FULL, AGAIN (R): once more after itself; then ] four times, to after DROP DOWN.")
    s.choose(3)
    s.again()
    s.move(4)
    s.shot()
    return s


# --- House, full: the shipped house song, A minor, 124 ---------------------------------------

HOUSE = "factory/categories/house/songs/house-full"


def house_full() -> Session:
    # The shipped song has no progression: its chords (Am, Am, Dm, Em) are
    # typed into the loop for the screens (its parts are by hand). Its key,
    # A minor, is in the file already.
    s = start("House", HOUSE, "songs/house.json", [
        ("INTRO", 32), ("MAIN", 32), ("BREAK", 16), ("BUILD", 8), ("DROP", 32), ("DROP DOWN", 8), ("OUTRO", 32),
    ], chords="1145")
    s.say("Block 3, BREAK, on the chords page (A): the chord keys 6 7 1 1 (Fmaj7, G, Am7, Am7), then A back.")
    s.choose(2)
    s.chords("6711")
    s.arrange()

    s.go("keyboard")
    s.say(
        "Keyboard, with BREAK chosen: the red button twice. KEYS (Chord stab), the loop's four stabs a bar on steps "
        "4, 7, 12 and 15 (velocities 96, 88, 96, 84, one step): A3 C4 E4 (Fmaj7) in bar 1, G3 B3 D4 (G) in bar 2, "
        "G3 C4 E4 (Am7) in bars 3 and 4. BASS (Pluck bass): one root on the one of each bar, LENGTH 14, VELOCITY 96: "
        "F2, G2, A1, A1. LEAD (Bright pluck): the loop's hook again in bars 2 and 4."
    )
    s.kb_reset()
    s.kb_wipe()
    s.kb_track("keys")
    stabs = [["A3", "C4", "E4"], ["G3", "B3", "D4"], ["G3", "C4", "E4"], ["G3", "C4", "E4"]]
    for velocity, steps in ((96, (3, 11)), (88, (6,)), (84, (14,))):
        for bar, chord in enumerate(stabs):
            for step in steps:
                s.kb_notes(bar, step, chord, velocity=velocity, length=1)
    s.kb_track("bass")
    for bar, root in enumerate(["F2", "G2", "A1", "A1"]):
        s.kb_notes(bar, 0, [root], velocity=96, length=14)
    s.kb_track("lead")
    hook = [
        (1, 8, "E5", 96, 2), (1, 12, "C5", 92, 2), (1, 14, "A4", 88, 2), (1, 11, "D5", 84, 1),
        (3, 8, "E5", 96, 2), (3, 12, "E5", 92, 2), (3, 14, "D5", 88, 2), (3, 11, "G5", 84, 1),
    ]
    for bar, step, note, velocity, length in hook:
        s.kb_notes(bar, step, [note], velocity=velocity, length=length)
    s.kb_live()

    s.go("laptop")
    s.say("Laptop: block 4, BUILD. Drum machine: the roll over its four bars (the loop's three hits at the end of bar 4 turned up with the wheel).")
    s.choose(3)
    s.go("drums")
    s.drum_reset()
    roll(s, existing={13: 56, 14: 72, 15: 92}, repeated=(15,))

    s.go("laptop")
    s.say("The mutes and the lanes, block by block.")
    s.choose(0)
    s.say(
        "INTRO: KEYS and LEAD all through; BASS bars 1 to 24 (in for the last 8); CLAP bars 1 to 16, OPEN HAT 1 to "
        "8; CYMBAL on 5, 9 ... 29 (the crash on the one only); SNARE on 4, 8, 12, 20, 24 and 28 (the roll in bars "
        "16 and 32 only)."
    )
    s.mute("keys", "all")
    s.mute("lead", "all")
    s.mute("bass", every(0, 1, 23))
    s.mute("clap", every(0, 1, 15))
    s.mute("open_hat", every(0, 1, 7))
    s.mute("cymbal", every(4, 4, 28))
    s.mute("snare", [3, 7, 11, 19, 23, 27])
    s.choose(1)
    s.say("MAIN: LEAD bars 1 to 16 (the hook in at 17); CYMBAL but on bars 1 and 17; SNARE on 4, 12, 20 and 28 (the roll every 8 bars).")
    s.mute("lead", every(0, 1, 15))
    s.mute("cymbal", [4, 8, 12, 20, 24, 28])
    s.mute("snare", [3, 11, 19, 27])
    s.choose(2)
    s.say(
        "BREAK: CYMBAL and SNARE all through; KICK, CLAP and OPEN HAT all through; HAT bars 1 to 8 (back for the "
        "second half). FILTER dragged over bars 13 to 16 and tapped once: CLOSES (into the build, which opens it "
        "again)."
    )
    for name in ("cymbal", "snare", "kick", "clap", "open_hat"):
        s.mute(name, "all")
    s.mute("hat", every(0, 1, 7))
    s.lane(FILTER, 12, 15, "CLOSES")
    s.choose(3)
    s.say(
        "BUILD: KICK, BASS, LEAD and CYMBAL all through; SNARE bars 1 to 4 (the roll in 5 to 8). FILTER dragged over "
        "bars 1 to 4 (OPENS), HIGHS over 5 to 8 (IN)."
    )
    for name in ("kick", "bass", "lead", "cymbal"):
        s.mute(name, "all")
    s.mute("snare", every(0, 1, 3))
    s.lane(FILTER, 0, 3, "OPENS")
    s.lane(HIGHS, 4, 7, "IN")
    s.choose(4)
    s.say("DROP: CYMBAL but on bars 1 and 17; SNARE on 4, 12, 20 and 28.")
    s.mute("cymbal", [4, 8, 12, 20, 24, 28])
    s.mute("snare", [3, 11, 19, 27])
    s.choose(5)
    s.say("DROP DOWN: KEYS, LEAD and CYMBAL all through; SNARE on bar 4 (the roll in bar 8 only); ECHO thrown on the last beat of bar 8.")
    for name in ("keys", "lead", "cymbal"):
        s.mute(name, "all")
    s.mute("snare", [3])
    s.lane(ECHO, 7)
    s.choose(6)
    s.say(
        "OUTRO: CYMBAL and LEAD all through; KEYS from bar 9; BASS from 17; CLAP and OPEN HAT from 25; SNARE on 4, "
        "12, 20, 24, 28 and 32 (the roll in bars 8 and 16 only)."
    )
    s.mute("cymbal", "all")
    s.mute("lead", "all")
    s.mute("keys", every(8, 1, 31))
    s.mute("bass", every(16, 1, 31))
    s.mute("clap", every(24, 1, 31))
    s.mute("open_hat", every(24, 1, 31))
    s.mute("snare", [3, 11, 19, 23, 27, 31])
    s.say("Block 5, DROP, AGAIN (R), then ] once: the drop again after DROP DOWN.")
    s.choose(4)
    s.again()
    s.move(1)
    s.shot()
    return s


# --- Third shift: hypnotic techno, F minor, 130 ------------------------------------------------

THIRD = "factory/categories/techno/songs/third-shift"
FM9 = ["Ab3", "C4", "Eb4", "G4"]


def third_shift() -> Session:
    s = start("Third shift", THIRD, THIRD + "/song.json", [
        ("INTRO", 32), ("GROOVE", 32), ("MAIN", 32), ("BREAK", 16), ("DROP", 32), ("DIP", 8), ("PEAK", 32),
        ("OUTRO", 32),
    ])
    s.say("Block 7, PEAK.")
    s.choose(6)
    s.go("keyboard")
    s.say(
        "Keyboard, with PEAK chosen: LEAD, the drone's F4 and C5 on the first step pressed again (taken off), then "
        "VELOCITY 72, LENGTH 64 and Db4, Ab4: over the reese's F the chord turns from F minor to D flat over F. "
        "KEYS: two more stabs (Ab3 C4 Eb4 G4, 84, one step) on the 'and' of three in bars 1 and 3, so every bar has "
        "two."
    )
    s.kb_reset()
    s.kb_track("lead")
    s.kb_swap(0, 0, ["F4", "C5"], ["Db4", "Ab4"], velocity=72, length=64)
    s.kb_track("keys")
    for bar in (0, 2):
        s.kb_notes(bar, 10, FM9, velocity=84, length=1)
    s.kb_live()

    s.go("laptop")
    s.say("The mutes and the lanes, block by block. The SNARE carries only the loop's roll (bar 4): muted where the roll should not be, so it marks the end of a 16.")
    s.choose(0)
    s.say(
        "INTRO: TOM, BASS, KEYS and LEAD all through; CLAP and CYMBAL (the ride) bars 1 to 24; PERC (the clave) 1 "
        "to 16; OPEN HAT 1 to 8; SNARE but on bar 32. ECHO thrown on the last beat of bar 32."
    )
    for name in ("tom", "bass", "keys", "lead"):
        s.mute(name, "all")
    s.mute("clap", every(0, 1, 23))
    s.mute("cymbal", every(0, 1, 23))
    s.mute("perc", every(0, 1, 15))
    s.mute("open_hat", every(0, 1, 7))
    s.mute("snare", every(3, 4, 27))
    s.lane(ECHO, 31)
    s.choose(1)
    s.say("GROOVE (the reese rolls in): KEYS and LEAD all through; TOM bars 1 to 16; SNARE but on bars 16 and 32.")
    s.mute("keys", "all")
    s.mute("lead", "all")
    s.mute("tom", every(0, 1, 15))
    s.mute("snare", [3, 7, 11, 19, 23, 27])
    s.choose(2)
    s.say("MAIN (the stab, then the drone): LEAD bars 1 to 16; SNARE but on 16 and 32; ECHO thrown on the last beat of bar 32.")
    s.mute("lead", every(0, 1, 15))
    s.mute("snare", [3, 7, 11, 19, 23, 27])
    s.lane(ECHO, 31)
    s.choose(3)
    s.say(
        "BREAK: KICK, CLAP and TOM all through; BASS bars 1 to 8 (the reese rolls back in for the second half, "
        "without its kick); CYMBAL bars 1 to 12; SNARE but on bar 16. FILTER dragged over bars 1 to 8 and tapped "
        "once (CLOSES), dragged over 9 to 16 (OPENS): the hats, the clave, the stab and the drone going down into "
        "the dark and coming back up with the reese. ECHO thrown on the last beat of bar 16, the roll's."
    )
    for name in ("kick", "clap", "tom"):
        s.mute(name, "all")
    s.mute("bass", every(0, 1, 7))
    s.mute("cymbal", every(0, 1, 11))
    s.mute("snare", [3, 7, 11])
    s.lane(FILTER, 0, 7, "CLOSES")
    s.lane(FILTER, 8, 15, "OPENS")
    s.lane(ECHO, 15)
    s.choose(4)
    s.say("DROP: SNARE but on 16 and 32.")
    s.mute("snare", [3, 7, 11, 19, 23, 27])
    s.choose(5)
    s.say("DIP: KICK, BASS and TOM bars 1 to 4 (the floor drops away); SNARE but on bar 8; ECHO thrown on the last beat of bar 4.")
    for name in ("kick", "bass", "tom"):
        s.mute(name, every(0, 1, 3))
    s.mute("snare", [3])
    s.lane(ECHO, 3)
    s.choose(6)
    s.say("PEAK: SNARE but on 16 and 32; GATE dragged over bars 31 and 32 (the whole room chopped in time, into the outro).")
    s.mute("snare", [3, 7, 11, 19, 23, 27])
    s.lane(GATE, 30, 31)
    s.choose(7)
    s.say(
        "OUTRO: LEAD all through (the drone gone); KEYS from bar 9; BASS and PERC from 17; CLAP, OPEN HAT, TOM and "
        "CYMBAL from 25 (the kick and the hats, as it began); SNARE but on bar 16."
    )
    s.mute("lead", "all")
    s.mute("keys", every(8, 1, 31))
    s.mute("bass", every(16, 1, 31))
    s.mute("perc", every(16, 1, 31))
    for name in ("clap", "open_hat", "tom", "cymbal"):
        s.mute(name, every(24, 1, 31))
    s.mute("snare", [3, 7, 11, 19, 23, 27, 31])
    s.shot()
    return s


# --- Techno, full: the shipped techno song, G minor, 132 --------------------------------------

TECHNO = "factory/categories/techno/songs/techno-full"


def techno_full() -> Session:
    s = start("Techno", TECHNO, "songs/techno.json", [
        ("INTRO", 32), ("GROOVE", 32), ("MAIN", 32), ("BREAK", 16), ("BUILD", 8), ("DROP", 32), ("DIP", 8),
        ("PEAK", 32), ("OUTRO", 32),
    ])
    s.say("Block 4, BREAK, on the chords page (A): the chord keys 6 7 1 1 (Eb, F, Gm, Gm: for the screens), then A back.")
    s.choose(3)
    s.chords("6711")
    s.arrange()
    s.go("keyboard")
    s.say(
        "Keyboard, with BREAK chosen: KEYS, the loop's stabs in bars 1 and 2 pressed again (taken off) and put back "
        "on the same steps at the same velocities on new notes: Eb (Bb3 Eb4 G4) on steps 4 and 12 of bar 1, F (C4 "
        "F4 A4) on steps 4, 10 and 15 of bar 2. With the sub muted the stabs alone say the chords: VI, VII, i."
    )
    s.kb_reset()
    s.kb_track("keys")
    gm = ["Bb3", "D4", "F4"]
    for bar, step, velocity, chord in [
        (0, 3, 96, ["Bb3", "Eb4", "G4"]), (0, 11, 88, ["Bb3", "Eb4", "G4"]),
        (1, 3, 96, ["C4", "F4", "A4"]), (1, 9, 84, ["C4", "F4", "A4"]), (1, 14, 92, ["C4", "F4", "A4"]),
    ]:
        s.kb_swap(bar, step, gm, chord, velocity=velocity, length=1)
    s.kb_live()

    s.go("laptop")
    s.say("Laptop: block 5, BUILD. Drum machine: the roll over its four bars (the loop's four hits at the end of bar 4 turned up with the wheel).")
    s.choose(4)
    s.go("drums")
    s.drum_reset()
    roll(s, existing={12: 50, 13: 62, 14: 76, 15: 92}, repeated=(14, 15))
    s.go("laptop")
    s.say("Laptop: block 8, PEAK. Drum machine: TOM in bars 1 and 3 as in 2 (76 on the 'a' of two, 84 on the 'e' of four): the toms in every bar, for the peak.")
    s.choose(7)
    s.go("drums")
    s.drum_reset()
    for bar in (0, 2):
        s.hits("tom", {7: 76, 13: 84}, bar=bar)

    s.go("laptop")
    s.say("The mutes and the lanes, block by block. The CYMBAL is the loop's crash (bar 1) and the SNARE its roll (bar 4): each muted where it should not be.")
    s.choose(0)
    s.say(
        "INTRO: BASS, KEYS and LEAD all through; CLAP and TOM bars 1 to 24; PERC (the clave) 1 to 16; OPEN HAT 1 to "
        "8; CYMBAL but on bar 1; SNARE but on bar 32. ECHO thrown on the last beat of bar 32."
    )
    for name in ("bass", "keys", "lead"):
        s.mute(name, "all")
    s.mute("clap", every(0, 1, 23))
    s.mute("tom", every(0, 1, 23))
    s.mute("perc", every(0, 1, 15))
    s.mute("open_hat", every(0, 1, 7))
    s.mute("cymbal", every(4, 4, 28))
    s.mute("snare", every(3, 4, 27))
    s.lane(ECHO, 31)
    s.choose(1)
    s.say("GROOVE (the sub, then the stab): LEAD and CYMBAL all through; KEYS bars 1 to 16; SNARE but on 16 and 32.")
    s.mute("lead", "all")
    s.mute("cymbal", "all")
    s.mute("keys", every(0, 1, 15))
    s.mute("snare", [3, 7, 11, 19, 23, 27])
    s.choose(2)
    s.say("MAIN (the three-step pluck): CYMBAL but on bar 1; SNARE but on 16 and 32; ECHO thrown on the last beat of bar 32.")
    s.mute("cymbal", every(4, 4, 28))
    s.mute("snare", [3, 7, 11, 19, 23, 27])
    s.lane(ECHO, 31)
    s.choose(3)
    s.say(
        "BREAK: KICK, TOM, BASS, CYMBAL and SNARE all through; LEAD and CLAP bars 1 to 8 (the stabs, the hats and "
        "the clave; the pluck and the clap back for 9 to 16). ECHO dragged over bars 7 and 8 (held: the chords "
        "washed into the echo), and thrown on the last beat of bar 16."
    )
    for name in ("kick", "tom", "bass", "cymbal", "snare"):
        s.mute(name, "all")
    s.mute("lead", every(0, 1, 7))
    s.mute("clap", every(0, 1, 7))
    s.lane(ECHO, 6, 7)
    s.lane(ECHO, 15)
    s.choose(4)
    s.say(
        "BUILD: KICK, BASS and CYMBAL all through; SNARE bars 1 to 4 (the roll in 5 to 8). FILTER dragged over bars 1 "
        "to 4 (OPENS), HIGHS over 5 to 8 (IN)."
    )
    for name in ("kick", "bass", "cymbal"):
        s.mute(name, "all")
    s.mute("snare", every(0, 1, 3))
    s.lane(FILTER, 0, 3, "OPENS")
    s.lane(HIGHS, 4, 7, "IN")
    s.choose(5)
    s.say("DROP: CYMBAL but on bars 1 and 17; SNARE but on 16 and 32.")
    s.mute("cymbal", [4, 8, 12, 20, 24, 28])
    s.mute("snare", [3, 7, 11, 19, 23, 27])
    s.choose(6)
    s.say("DIP: KICK, BASS and TOM bars 1 to 4; CYMBAL all through; SNARE but on bar 8; ECHO thrown on the last beat of bar 4.")
    for name in ("kick", "bass", "tom"):
        s.mute(name, every(0, 1, 3))
    s.mute("cymbal", "all")
    s.mute("snare", [3])
    s.lane(ECHO, 3)
    s.choose(7)
    s.say("PEAK: CYMBAL but on bar 1; SNARE but on 16 and 32; GATE dragged over bars 31 and 32.")
    s.mute("cymbal", every(4, 4, 28))
    s.mute("snare", [3, 7, 11, 19, 23, 27])
    s.lane(GATE, 30, 31)
    s.choose(8)
    s.say(
        "OUTRO: CYMBAL and LEAD all through; KEYS from bar 9; BASS from 17; CLAP, OPEN HAT, TOM and PERC from 25; "
        "SNARE but on bar 16."
    )
    s.mute("cymbal", "all")
    s.mute("lead", "all")
    s.mute("keys", every(8, 1, 31))
    s.mute("bass", every(16, 1, 31))
    for name in ("clap", "open_hat", "tom", "perc"):
        s.mute(name, every(24, 1, 31))
    s.mute("snare", [3, 7, 11, 19, 23, 27, 31])
    s.shot()
    return s


# --- Squelch: acid techno, E minor, 133 --------------------------------------------------------

SQUELCH = "factory/categories/techno/songs/squelch"
ACCENT, PLAIN_NOTE = 124, 84


def acid_notes(path: str) -> list[tuple[int, int, str, int, int]]:
    """The loop's acid line, as (bar, step, note, velocity, length)."""
    from studio import note_name

    song = json.loads((ROOT / path).read_text())
    lead = next(entry for entry in song["tracks"] if entry["id"] == "lead")
    return [(n[0] // 16, n[0] % 16, note_name(n[1]), n[2], n[3]) for n in lead["notes"]]


def parse_line(bars: list[str]) -> list[tuple[int, int, str, int, int]]:
    """A line written as the plans write it, a word a step: a note, `!` an
    accent, `~` a slide (held into the next), `-` a rest, `|` half a bar."""
    found = []
    for bar, text in enumerate(bars):
        words = [word for word in text.split() if word != "|"]
        assert len(words) == 16, text
        for step, word in enumerate(words):
            if word == "-":
                continue
            accent, slide = "!" in word, "~" in word
            found.append((bar, step, word.strip("!~"), ACCENT if accent else PLAIN_NOTE, 2 if slide else 1))
    return found


def write_line(s: Session, notes: list[tuple[int, int, str, int, int]], octave: int = 0) -> None:
    """Notes written by steps, the plain ones first, then the long, the
    accents: the sticky knobs turned as few times as can be. `octave` moves
    them up that many octaves."""
    from studio import note_name, pitch

    for velocity, length in ((PLAIN_NOTE, 1), (PLAIN_NOTE, 2), (ACCENT, 1), (ACCENT, 2)):
        for bar, step, note, v, n in notes:
            if (v, n) == (velocity, length):
                s.kb_notes(bar, step, [note_name(pitch(note) + 12 * octave)], velocity=velocity, length=length)


def sub_again(s: Session) -> None:
    """After LENGTH made the synth tracks two bars, the Lug's one-bar sub is
    notes by hand in the first bar only: its E1 again in the second (108, 15
    steps), as the Lug held it."""
    s.kb_track("bass")
    s.kb_notes(1, 0, ["E1"], velocity=108, length=15)


# ACID 2's line (structure.md, "New material"), two bars.
ACID_TWO = parse_line([
    "E2 - E3! E2 E2 - D3~ E3 | E2 E2 - G2! A2 - B2~ D3",
    "E2 - E3! E2 E2 - D3~ E3 | G3! E3 D3~ B2 A2 G2! - E2",
])


def squelch() -> Session:
    s = start("Squelch", SQUELCH, SQUELCH + "/song.json", [
        ("INTRO", 32), ("LINE", 32), ("ACID", 32), ("BREAK", 16), ("BUILD", 8), ("ACID 2", 40), ("OUTRO", 32),
    ])
    loop_line = acid_notes(s.loop)
    s.say("Block 3, ACID.")
    s.choose(2)
    s.go("keyboard")
    s.say(
        "Keyboard, with ACID chosen: LENGTH, BAR 2 (the empty keys track was one bar long, the length of the loop's "
        "chords, and the loop's line is two bars written out twice; the Lug's one-bar sub becomes notes by hand in the first "
        "bar only, so BASS gets its E1 again on the first step of bar 2, VELOCITY 108, LENGTH 15). "
        f"KEYS, SOUND back ten times (Dusty keys to Acid in the wave, a wavetable acid), LEVEL down "
        f"{SQUELCH_KEYS_LEVEL} clicks; then the loop's acid line on it an octave up, note for note (the plain notes, "
        "the slides held two steps, the accents at 124): a second acid voice over the first, the filter one below "
        "and the wavetable one above."
    )
    s.kb_reset()
    s.kb_track("keys")
    s.kb_length(2)
    sub_again(s)
    s.kb_track("keys")
    s.kb_sound(-10)
    s.kb_param("level", -SQUELCH_KEYS_LEVEL)
    loop_line = [note for note in loop_line if note[0] < 2]
    write_line(s, loop_line, octave=1)
    s.kb_live()

    s.go("laptop")
    s.say("Laptop: block 6, ACID 2.")
    s.choose(5)
    s.go("keyboard")
    s.say(
        "Keyboard, with ACID 2 chosen: LENGTH, BAR 2, and BASS's E1 again in bar 2. LEAD, OCTAVE down once; the "
        "loop's line taken off, step by "
        "step (each note's key pressed again on its step); then ACID 2's line (structure.md): E2 - E3! E2 E2 - D3~ "
        "E3 | E2 E2 - G2! A2 - B2~ D3, then E2 - E3! E2 E2 - D3~ E3 | G3! E3 D3~ B2 A2 G2! - E2. KEYS: the same line "
        "an octave up."
    )
    s.kb_reset()
    s.kb_length(2)
    sub_again(s)
    s.kb_track("lead")
    s.kb_octave(-1)
    for bar, step, note, _velocity, _length in loop_line:
        s.kb_swap(bar, step, [note], [])
    write_line(s, ACID_TWO)
    s.kb_track("keys")
    write_line(s, ACID_TWO, octave=1)
    s.kb_live()

    s.go("laptop")
    s.say("Laptop: block 5, BUILD. Drum machine: SNARE, the roll over its four bars.")
    s.choose(4)
    s.go("drums")
    s.drum_reset()
    roll(s)

    s.go("laptop")
    s.say("The mutes and the lanes, block by block. The CYMBAL is the loop's crash on bar 1: muted where it should not be.")
    s.choose(0)
    s.say("INTRO: BASS and LEAD bars 1 to 24 (the sub and the line in for the last 8); CLAP 1 to 16; OPEN HAT 1 to 8; CYMBAL but on bar 1.")
    s.mute("bass", every(0, 1, 23))
    s.mute("lead", every(0, 1, 23))
    s.mute("clap", every(0, 1, 15))
    s.mute("open_hat", every(0, 1, 7))
    s.mute("cymbal", every(4, 4, 28))
    s.choose(1)
    s.say("LINE: CYMBAL but on bar 1. HIGHS dragged over bars 29 to 32 (IN): thinning into ACID.")
    s.mute("cymbal", every(4, 4, 28))
    s.lane(HIGHS, 28, 31, "IN")
    s.choose(2)
    s.say("ACID: CYMBAL but on bars 1 and 17. FILTER dragged over bars 29 to 32 and tapped once: CLOSES, into the break.")
    s.mute("cymbal", [4, 8, 12, 20, 24, 28])
    s.lane(FILTER, 28, 31, "CLOSES")
    s.choose(3)
    s.say(
        "BREAK: KICK, BASS and CYMBAL all through; CLAP bars 1 to 12. FILTER dragged over bars 1 to 12 (OPENS: the "
        "hand on the line's filter, the line alone with the hats); ECHO dragged over 13 to 16 (held: the line "
        "piling up in the echo)."
    )
    for name in ("kick", "bass", "cymbal"):
        s.mute(name, "all")
    s.mute("clap", every(0, 1, 11))
    s.lane(FILTER, 0, 11, "OPENS")
    s.lane(ECHO, 12, 15)
    s.choose(4)
    s.say("BUILD: KICK, BASS and CYMBAL all through; SNARE bars 1 to 4 (the roll in 5 to 8). HIGHS dragged over 5 to 8 (IN).")
    for name in ("kick", "bass", "cymbal"):
        s.mute(name, "all")
    s.mute("snare", every(0, 1, 3))
    s.lane(HIGHS, 4, 7, "IN")
    s.choose(5)
    s.say(
        "ACID 2: CYMBAL but on bars 1, 17 and 33. FILTER dragged over bars 13 to 16 and tapped once (CLOSES), let go "
        "on 17 with the crash; ECHO thrown on the last beat of bar 40."
    )
    s.mute("cymbal", [4, 8, 12, 20, 24, 28, 36])
    s.lane(FILTER, 12, 15, "CLOSES")
    s.lane(ECHO, 39)
    s.choose(6)
    s.say(
        "OUTRO: CYMBAL but on bar 1; LEAD from bar 17; CLAP, OPEN HAT and BASS from 25 (the kick and the hats). "
        "FILTER dragged over bars 13 to 16 and tapped once: CLOSES (the line closing down and gone)."
    )
    s.mute("cymbal", every(4, 4, 28))
    s.mute("lead", every(16, 1, 31))
    for name in ("clap", "open_hat", "bass"):
        s.mute(name, every(24, 1, 31))
    s.lane(FILTER, 12, 15, "CLOSES")
    s.shot()
    return s


# How many clicks the second acid voice's LEVEL comes down (0.02 a click).
SQUELCH_KEYS_LEVEL = 5

SESSIONS = {
    "back-room-piano": back_room_piano, "house-full": house_full, "third-shift": third_shift,
    "techno-full": techno_full, "squelch": squelch,
}
