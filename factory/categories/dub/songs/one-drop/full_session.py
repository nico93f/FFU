"""One drop made a full song (a dub version with a steppers switch), by
pressing the studio's drum machine and the laptop's ARRANGE page (iteration
7, package F). The plan is `structure.md`; what came of it is at its end.
Played by `auditions/2026-11-28-full-lofi-boombap-dub/play.py dub/one-drop`.

Counted as the loop is: a game bar of 16 steps is two riddim bars. The loop
(`loop.json`) is loaded from the game's list of songs, so the run that makes
the song needs the loop there: it was made while `song.json` was still the
loop."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[4] / "auditions" / "2026-11-28-full-lofi-boombap-dub"))
from studio import Session  # noqa: E402

DRUMS = ["kick", "snare", "hat", "open_hat", "tom", "perc"]


def session() -> Session:
    s = Session()
    s.load("One drop", "factory/categories/dub/songs/one-drop/song.json")
    s.say("Laptop: PLAY, so the song is the studio's own and stopped; then ARRANGE.")
    s.stop_here()
    s.sections([("INTRO", 4), ("RIDDIM", 8), ("MELODY", 8), ("DUB", 8), ("STEPPERS", 8), ("OUTRO", 8)])

    s.say("STEPPERS chosen, the drum machine: the kick on every riddim beat (every second step), the drop still the "
          "hardest, the six new hits three notches softer, in all four bars.")
    s.choose_section("STEPPERS")
    s.go("drums")
    steppers = {0: 76, 2: 76, 6: 76, 8: 76, 10: 76, 14: 76}
    for bar in range(4):
        s.hits("kick", steppers, bar)
    s.say("Back at the laptop: COPY of the steppers, named STEPPERS DUB; then the melody and the dub again after it.")
    s.laptop("arrange")
    s.choose_section("STEPPERS")
    s.copy()
    s.name("STEPPERS DUB")
    s.repeat("MELODY", 6)
    s.repeat("DUB", 7)

    s.say("INTRO: the bass and the melodica muted, the skank in bars 1 and 2: the drums alone, then the skank; "
          "the echo thrown on the last beat (the tom pickup into the riddim).")
    s.choose_section("INTRO")
    s.mute(["bass", "lead"])
    s.mute("keys", [1, 2])
    s.throw(4)
    s.say("RIDDIM: the melodica muted. MELODY: everything, its last beat thrown.")
    s.choose_section("RIDDIM")
    s.mute("lead")
    s.choose_section("MELODY")
    s.throw(8)
    s.say("DUB: bars 1 and 2 drum and bass; bars 3 and 4 the bass alone with the rim, held in the echo (ECHO "
          "dragged ON over them: a wash); bars 5 and 6 everything but the bass, the last beat thrown; the bass "
          "drops back in on bar 7.")
    s.choose_section("DUB")
    s.mute(["keys", "lead"], range(1, 5))
    s.mute(["kick", "hat", "open_hat", "tom", "perc"], [3, 4])
    s.mute("bass", [5, 6])
    s.lane("ECHO", 3, 4)
    s.throw(6)
    s.say("STEPPERS: the melodica muted.")
    s.choose_section("STEPPERS")
    s.mute("lead")
    s.say("STEPPERS DUB: HIGHS coming IN over bars 1 to 4 (the bass and the kick swept away) and let go on bar 5, "
          "where the drums play alone for two bars; the last beats of bars 4 and 6 thrown.")
    s.choose_section("STEPPERS DUB")
    s.mute("lead")
    s.lane("HIGHS", 1, 4, "IN")
    s.mute(["bass", "keys"], [5, 6])
    s.throw(4)
    s.throw(6)
    s.say("OUTRO: drum and bass for four bars, the drums alone for two, then nothing: the echo held from the last "
          "beat of bar 6 to the end (thrown, then dragged ON over 7 and 8), the tails ringing out alone.")
    s.choose_section("OUTRO")
    s.mute(["keys", "lead"])
    s.mute("bass", [5, 6])
    s.mute_bars([7, 8])
    s.throw(6)
    s.lane("ECHO", 7, 8)
    s.shot()
    s.choose_section("DUB")
    s.shot()
    s.choose(0)
    return s
