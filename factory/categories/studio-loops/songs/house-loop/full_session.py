"""The house loop made a full song in the deep house shape (the DJ's intro, a
layer in every sixteen, a breakdown on other chords, a build with a snare
roll, the drop, the DJ's outro), by pressing the drum machine and the studio
laptop (its chords and its ARRANGE page) (iteration 7, package F). The plan
is `structure.md`; what came of it is at its end. Played by
`auditions/2026-11-28-full-lofi-boombap-dub/play.py studio-loops/house-loop`.

The loop (`loop.json`) is loaded from the game's list of songs, so the run
that makes the song needs the loop there: it was made while `song.json` was
still the loop."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[4] / "auditions" / "2026-11-28-full-lofi-boombap-dub"))
from studio import ACCENT, Session  # noqa: E402

# The build's snare roll, a bar at a time: quarters, eighths, sixteenths, and
# sixteenths again with the last half doubled (REPEAT x2), rising.
ROLL = [
    {0: 60, 4: 68, 8: 68, 12: 76},
    {0: 76, 2: 76, 4: 84, 6: 84, 8: 84, 10: 92, 12: 92, 14: 92},
    {**{step: 84 for step in range(8)}, **{step: 100 for step in range(8, 16)}},
    {**{step: 108 for step in range(8)}, **{step: ACCENT for step in range(8, 16)}},
]


def session() -> Session:
    s = Session()
    s.load("House loop", "factory/categories/studio-loops/songs/house-loop/song.json")
    s.say("Laptop: PLAY, so the song is the studio's own and stopped; then ARRANGE.")
    s.stop_here()
    s.sections([("INTRO", 16), ("GROOVE", 16), ("CHORDS", 16), ("FULL", 16), ("BREAK", 16), ("BUILD", 8),
                ("DROP", 32), ("DROP DOWN", 8), ("FULL", 8), ("OUTRO", 24)])

    s.say("INTRO: bars 1 to 8 the kick, the closed hat and the shaker; the clap and the open hat from bar 9; no "
          "bass, keys or arpeggio.")
    s.choose_section("INTRO")
    s.mute(["bass", "keys", "lead"])
    s.mute(["clap", "open_hat"], range(1, 9))
    s.say("GROOVE: the bass comes in; no keys, no arpeggio.")
    s.choose_section("GROOVE")
    s.mute(["keys", "lead"])
    s.say("CHORDS: the chords come in, LOWS going OUT over their first eight bars; no arpeggio yet.")
    s.choose_section("CHORDS")
    s.mute("lead")
    s.lane("LOWS", 1, 8, "OUT")
    s.say("DROP DOWN: the keys and the arpeggio out, the echo thrown on its last beat.")
    s.choose_section("DROP DOWN")
    s.mute(["keys", "lead"])
    s.throw(8)
    s.say("OUTRO: the arpeggio out; the keys out from bar 9; from bar 17 the kick, the closed hat and the shaker "
          "alone, as the intro began.")
    s.choose_section("OUTRO")
    s.mute("lead")
    s.mute("keys", range(9, 25))
    s.mute(["bass", "clap", "open_hat"], range(17, 25))

    s.say("BREAK chosen, the chords page: UP ALL NIGHT (U), Am G F G. The keys and the arpeggio follow.")
    s.choose_section("BREAK")
    s.chords("U")
    s.laptop("arrange")
    s.say("BREAK: no kick, clap, open hat or bass; the closed hat and the shaker back for its second half.")
    s.mute(["kick", "clap", "open_hat", "bass"])
    s.mute(["hat", "perc"], range(1, 9))

    s.say("BUILD chosen, the drum machine: LENGTH and bar 4 (the pot's two bars made four), then a snare roll: "
          "quarters, eighths, sixteenths, rising; the last half bar doubled in the REPEAT view.")
    s.choose_section("BUILD")
    s.go("drums")
    s.drum_length(4)
    for bar, hits in enumerate(ROLL):
        s.hits("snare", hits, bar)
    s.repeats("snare", list(range(8, 16)), 3)
    s.say("FULL and DROP chosen in turn: a crash on the one of bar 1, at 92.")
    s.laptop("arrange")
    s.choose_section("FULL")
    s.go("drums")
    s.hits("cymbal", {0: 92}, 0)
    s.laptop("arrange")
    s.choose_section("DROP")
    s.go("drums")
    s.hits("cymbal", {0: 92}, 0)

    s.say("Back at the laptop. BUILD: no kick or bass, the roll muted in its first four bars (heard in the last "
          "four); LOWS going OUT over bars 1 to 6, HIGHS coming IN over 7 and 8, let go on the drop's one.")
    s.laptop("arrange")
    s.choose_section("BUILD")
    s.notes_in("snare")
    s.mute(["kick", "bass"])
    s.mute("snare", [1, 2, 3, 4])
    s.lane("LOWS", 1, 6, "OUT")
    s.lane("HIGHS", 7, 8, "IN")
    s.say("FULL: the crash on bar 1 only (its row muted, bar 1 let play). DROP: the crash on bars 1 and 17.")
    s.choose_section("FULL")
    s.notes_in("cymbal")
    s.only_on("cymbal", [1])
    s.choose_section("DROP")
    s.notes_in("cymbal")
    s.only_on("cymbal", [1, 17])
    s.shot()
    s.choose_section("BUILD")
    s.shot()
    s.choose(0)
    return s
