"""Dub, full: the shipped dub song (`songs/dub.json`) made a full song, a
shortened discomix (the song, its dub, the song again, the dub out), by
pressing the studio's instruments and the laptop's ARRANGE page (iteration
7, package F). The plan is `structure.md`; what came of it is at its end.
Played by `auditions/2026-11-28-full-lofi-boombap-dub/play.py dub/dub-full`.

A game bar of 16 steps is two riddim bars."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[4] / "auditions" / "2026-11-28-full-lofi-boombap-dub"))
from studio import Session  # noqa: E402

# The vocal line over Bm Bm Em Em: a phrase every two riddim bars, each ending
# long for the echo to catch.
VOCAL = [
    [(2, "F#4", 2, 88), (4, "A4", 2, 88), (6, "B4", 4, 92), (12, "A4", 2, 84), (14, "F#4", 2, 84)],
    [(0, "D5", 4, 92), (6, "C#5", 2, 84), (8, "B4", 6, 92)],
    [(2, "G4", 2, 88), (4, "B4", 2, 88), (6, "D5", 4, 92), (12, "B4", 2, 84), (14, "A4", 2, 84)],
    [(0, "G4", 4, 92), (6, "F#4", 2, 84), (8, "E4", 6, 92)],
]
# The chorus's bass over G A Bm Bm, in the loop's riff's shape.
BASS = [
    [(0, "G1", 3, 104), (3, "G1", 1, 80), (6, "B1", 2, 96), (8, "D2", 3, 100), (12, "B1", 2, 96), (14, "A1", 2, 92)],
    [(0, "A1", 3, 104), (3, "A1", 1, 80), (6, "C#2", 2, 96), (8, "E2", 3, 100), (12, "C#2", 2, 96),
     (14, "A1", 2, 92)],
    [(0, "B1", 3, 104), (3, "B1", 1, 80), (6, "D2", 2, 96), (8, "F#2", 3, 100), (12, "E2", 2, 96), (14, "D2", 2, 92)],
    [(0, "B1", 4, 104), (6, "A1", 2, 88), (8, "B1", 6, 100)],
]
# The chorus's phrase: long notes for the echo.
PHRASE = [
    [(0, "B4", 6, 92), (8, "D5", 6, 92)],
    [(0, "C#5", 6, 92), (8, "E5", 4, 92), (12, "C#5", 2, 84)],
    [(0, "D5", 8, 92), (8, "B4", 2, 88), (10, "A4", 2, 84), (12, "F#4", 4, 88)],
    [(0, "B4", 12, 92)],
]
BEAT = ["kick", "hat", "open_hat", "tom", "perc"]


def session() -> Session:
    s = Session()
    s.load("Dub", "songs/dub.json")
    s.say("Laptop: PLAY, so the song is the studio's own and stopped.")
    s.stop_here()
    s.say("The chords page: 1 1 4 4, Bm Bm Em Em: what the loop's notes already play.")
    s.chords("1 1 4 4")
    s.laptop("arrange")
    s.sections([("INTRO", 4), ("RIDDIM", 8), ("VOCAL", 8), ("CHORUS", 8), ("VERSION", 8), ("VERSION DEEP", 8),
                ("DUB OUT", 8)])
    s.say("The vocal and the chorus again after the dub (AGAIN, moved with ]).")
    s.repeat("VOCAL", 6)
    s.repeat("CHORUS", 7)

    s.say("INTRO: the bass and the lead muted, the skank in bars 1 and 2: the drums, then the skank; the last beat "
          "thrown into the echo.")
    s.choose_section("INTRO")
    s.mute(["bass", "lead"])
    s.mute("keys", [1, 2])
    s.throw(4)
    s.say("RIDDIM: the lead muted.")
    s.choose_section("RIDDIM")
    s.mute("lead")
    s.say("VERSION: bars 1 and 2 drum and bass; 3 and 4 the bass alone with the rim, held in the echo (a wash); "
          "5 and 6 the drums and the skank, the last beat thrown; the bass drops back in on bar 7.")
    s.choose_section("VERSION")
    s.mute("lead")
    s.mute("keys", range(1, 5))
    s.mute(BEAT, [3, 4])
    s.mute("bass", [5, 6])
    s.lane("ECHO", 3, 4)
    s.throw(6)
    s.say("VERSION DEEP: LOWS coming IN over bars 1 to 4 and held ON over 5 and 6 (underwater), where the rim and "
          "the skank ring alone, the last beat thrown; everything back on bar 7, the bass first.")
    s.choose_section("VERSION DEEP")
    s.mute("lead")
    s.mute(BEAT + ["bass"], [5, 6])
    s.lane("LOWS", 1, 4, "IN")
    s.lane("LOWS", 5, 6, "ON")
    s.throw(6)
    s.say("DUB OUT: drum and bass for four bars; the rim, the hats and the bass for two; then nothing: the echo "
          "held from the last beat of bar 6 to the end, the tails ringing out alone.")
    s.choose_section("DUB OUT")
    s.mute(["keys", "lead"])
    s.mute(["kick", "tom", "perc"], [5, 6])
    s.mute_bars([7, 8])
    s.throw(6)
    s.lane("ECHO", 7, 8)

    s.say("VOCAL chosen: the Crank's red button twice (its lead goes), the studio keyboard, LEAD: the vocal line. "
          "Its last beat thrown.")
    s.choose_section("VOCAL")
    s.throw(8)
    s.wipe("crank")
    s.go("keyboard")
    s.kb_track("lead")
    s.kb_line(VOCAL)

    s.say("CHORUS chosen, the chords page: 6 7 1 1, G A Bm Bm (VI VII i: the lift of a reggae chorus).")
    s.laptop("arrange")
    s.choose_section("CHORUS")
    s.chords("6 7 1 1")
    s.laptop("arrange")
    s.say("Chord Bar, on the chorus: its red button twice, PLAIN, STABS: the skank on every and, following G A Bm. "
          "The Lug's and the Crank's red buttons twice each; the keyboard: BASS, the chorus's riff; LEAD, its phrase.")
    s.chord_bar(rhythm=2, colour=0)
    s.wipe("lug")
    s.wipe("crank")
    s.go("keyboard")
    s.kb_track("bass")
    s.kb_line(BASS)
    s.kb_track("lead")
    s.kb_line(PHRASE)
    s.laptop("arrange")
    s.choose_section("CHORUS")
    s.shot()
    s.choose_section("VERSION DEEP")
    s.shot()
    s.choose(0)
    return s
