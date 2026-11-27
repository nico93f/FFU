"""The lo-fi loop with tape made a full song, a record from the needle to the
run-out groove, by pressing the Bop Pot and the studio laptop (its chords and
its ARRANGE page) (iteration 7, package F). The plan is `structure.md`; what
came of it is at its end. Played by
`auditions/2026-11-28-full-lofi-boombap-dub/play.py studio-loops/lofi-loop-tape`.

The loop (`loop.json`) is loaded from the game's list of songs, so the run
that makes the song needs the loop there: it was made while `song.json` was
still the loop."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[4] / "auditions" / "2026-11-28-full-lofi-boombap-dub"))
from studio import Session  # noqa: E402

DRUMS = ["kick", "snare", "hat", "open_hat", "perc"]


def session() -> Session:
    s = Session()
    s.load("Lo-fi loop, with tape", "factory/categories/studio-loops/songs/lofi-loop-tape/song.json")
    s.say("Laptop: PLAY, so the song is the studio's own and stopped; then ARRANGE.")
    s.stop_here()
    s.sections([("NEEDLE", 1), ("INTRO", 4), ("VERSE", 8), ("CHORUS", 8), ("BRIDGE", 8), ("WARP", 4),
                ("OUTRO", 8)])
    s.say("The chorus and the bridge again after the warp.")
    s.repeat("CHORUS", 6)
    s.repeat("BRIDGE", 7)

    s.say("NEEDLE: its one bar muted (a tap on the bar's number): the needle on the record, the tape's hiss and "
          "crackle alone.")
    s.choose_section("NEEDLE")
    s.mute_bars([1])
    s.say("INTRO: the Rhodes alone, LOWS going OUT over its four bars: from the next room.")
    s.choose_section("INTRO")
    s.mute(DRUMS + ["bass", "lead"])
    s.lane("LOWS", 1, 4, "OUT")
    s.say("VERSE: the kalimba muted.")
    s.choose_section("VERSE")
    s.mute("lead")
    s.say("WARP: every drum muted, the bass in bars 1 and 2; LOWS coming IN over bars 1 to 3 and going OUT over "
          "bar 4 (the record warps and straightens), the echo thrown on its last beat.")
    s.choose_section("WARP")
    s.mute(DRUMS)
    s.mute("bass", [1, 2])
    s.lane("LOWS", 1, 3, "IN")
    s.lane("LOWS", 4, 4, "OUT")
    s.throw(4)
    s.say("OUTRO: two bars of everything, two without the drums, three of the Rhodes alone with LOWS coming IN "
          "over them, and the last bar all muted: the run-out groove.")
    s.choose_section("OUTRO")
    s.mute(DRUMS, range(3, 8))
    s.mute(["bass", "lead"], [5, 6, 7])
    s.mute_bars([8])
    s.lane("LOWS", 5, 7, "IN")

    s.say("BRIDGE chosen, the chords page: COFFEE RINGS (R), Fmaj9 Dm9 Gm9 C9 (I vi ii V: it starts on home, "
          "where the loop never does). The bass, the Rhodes and the kalimba follow by themselves.")
    s.choose_section("BRIDGE")
    s.chords("R")
    s.say("The Bop Pot, on the bridge: BUSY 2 (Lean back: the kick pushes, the shaker comes in).")
    s.go("pot")
    s.key("2", 0.3)
    s.pause(0.5)
    s.laptop("arrange")
    s.choose_section("BRIDGE")
    s.shot()
    s.choose(0)
    s.shot()
    return s
