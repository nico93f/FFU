"""Lo-fi starter, full: the shipped lo-fi song (`songs/lofi.json`) made a
full song by pressing the studio's instruments and the laptop's ARRANGE page
(iteration 7, package F). The plan is `structure.md`; what came of it is at
its end. Played by `auditions/2026-11-28-full-lofi-boombap-dub/play.py
lofi/lofi-full`."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[4] / "auditions" / "2026-11-28-full-lofi-boombap-dub"))
from studio import Session  # noqa: E402

DRUMS = ["kick", "snare", "hat", "open_hat"]

# The bridge's bass over Fmaj7 | Em7 | Am7 | G7, in the loop's own rhythm.
BASS = [
    [(0, "F2", 6, 104), (7, "F2", 2, 76), (10, "F2", 4, 96)],
    [(0, "E2", 6, 104), (7, "E2", 2, 76), (10, "E2", 3, 96), (14, "G2", 2, 84)],
    [(0, "A2", 6, 104), (7, "A2", 2, 76), (10, "A2", 4, 96)],
    [(0, "G2", 6, 104), (7, "G2", 2, 76), (10, "G2", 3, 96), (14, "E2", 2, 84)],
]
# Its tune: a climb up the Fmaj7 answered by a fall down the Em7, the same on
# Am7, an open end on G7's fifth.
TUNE = [
    [(4, "A4", 2, 88), (6, "C5", 2, 88), (8, "E5", 6, 92)],
    [(4, "D5", 2, 88), (6, "B4", 2, 84), (8, "G4", 4, 88)],
    [(2, "C5", 2, 88), (4, "E5", 4, 92), (10, "D5", 2, 84), (12, "C5", 4, 88)],
    [(4, "B4", 4, 88), (8, "D5", 6, 92)],
]


def session() -> Session:
    s = Session()
    s.load("Lo-fi starter", "songs/lofi.json")
    s.say("Laptop: PLAY, so the song is the studio's own and stopped.")
    s.stop_here()
    s.say("The chords page: SUNDAY MORNING (Q), Dm G C Am: what the loop's notes already play, so the laptop and "
          "the screens agree with them before a section gets chords of its own.")
    s.chords("Q")
    s.laptop("arrange")
    s.sections([("INTRO", 4), ("VERSE", 8), ("CHORUS", 8), ("BRIDGE", 8), ("BREAK", 4), ("OUTRO", 8)])
    s.say("The bridge after the first chorus again, and the chorus before the break (AGAIN, moved with ]).")
    s.repeat("CHORUS", 4)
    s.repeat("BRIDGE", 6)

    s.say("INTRO: the bass and the tune muted, the keys in bars 1 and 2: the beat alone, the keys joining; "
          "LOWS going OUT over the four bars.")
    s.choose_section("INTRO")
    s.mute(["bass", "lead"])
    s.mute("keys", [1, 2])
    s.lane("LOWS", 1, 4, "OUT")
    s.say("VERSE: the tune muted.")
    s.choose_section("VERSE")
    s.mute("lead")
    s.say("BREAK: every drum muted and the bass in bars 1 and 2: the keys and the tune alone; LOWS coming IN "
          "over bars 1 to 3 and going OUT over bar 4 (the record warping), the echo thrown on its last beat.")
    s.choose_section("BREAK")
    s.mute(DRUMS)
    s.mute("bass", [1, 2])
    s.lane("LOWS", 1, 3, "IN")
    s.lane("LOWS", 4, 4, "OUT")
    s.throw(4)
    s.say("OUTRO: bars 5 and 6 without kick, snare and tune; bars 7 and 8 the keys alone; LOWS coming IN over "
          "bars 5 to 8.")
    s.choose_section("OUTRO")
    s.mute(["kick", "snare", "lead"], [5, 6])
    s.mute(DRUMS + ["bass", "lead"], [7, 8])
    s.lane("LOWS", 5, 8, "IN")

    s.say("BRIDGE chosen, the chords page: TWO CUPS (W), Fmaj7 Em7 Am7 G7 (IV iii vi V).")
    s.choose_section("BRIDGE")
    s.chords("W")
    s.laptop("arrange")
    s.say("Chord Bar, on the bridge: its red button twice (the bridge's keys go), LUSH, HOLD and a slow swipe "
          "along the STRUM strip: a rolled ninth a bar, following the bridge's chords.")
    s.chord_bar(rhythm=0, colour=2, strum=True)
    s.say("The Lug's and the Crank's red buttons, twice each: the bridge's bass and tune go. Then the studio "
          "keyboard: BASS, the bridge's bass in the loop's rhythm; LEAD, its tune.")
    s.wipe("lug")
    s.wipe("crank")
    s.go("keyboard")
    s.kb_track("bass")
    s.kb_line(BASS)
    s.kb_track("lead")
    s.kb_line(TUNE)
    s.say("Back at the laptop: the bridge's hats muted in its first four bars.")
    s.laptop("arrange")
    s.choose_section("BRIDGE")
    s.mute(["hat", "open_hat"], [1, 2, 3, 4])
    s.shot()
    s.choose(0)
    s.shot()
    return s
