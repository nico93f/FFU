"""Crate dust made a full song, by pressing the studio's instruments and the
laptop's ARRANGE page (iteration 7, package F). The plan is `structure.md`;
what came of it is at its end. Played by
`auditions/2026-11-28-full-lofi-boombap-dub/play.py boom-bap/crate-dust`.

The loop (`loop.json`) is loaded from the game's list of songs, so the run
that makes the song needs the loop there: it was made while `song.json` was
still the loop."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[4] / "auditions" / "2026-11-28-full-lofi-boombap-dub"))
from studio import Session  # noqa: E402

DRUMS = ["kick", "snare", "clap", "hat", "open_hat", "perc"]

# The hook's bass on the loop's kicks, over Fmaj7 Fmaj7 Em7 Em7.
BASS = [
    [(0, "F2", 5), (6, "F2", 2), (8, "A2", 2), (10, "F2", 4)],
    [(0, "F2", 2), (2, "F2", 2), (8, "C2", 2), (10, "E2", 3), (14, "F2", 2)],
    [(0, "E2", 5), (6, "E2", 2), (8, "G2", 2), (10, "E2", 4)],
    [(0, "E2", 2), (2, "E2", 2), (8, "G2", 2), (10, "B1", 3), (14, "G1", 2)],
]


def session() -> Session:
    s = Session()
    s.load("Crate dust", "factory/categories/boom-bap/songs/crate-dust/song.json")
    s.say("Laptop: PLAY, so the song is the studio's own and stopped; then ARRANGE.")
    s.stop_here()
    s.sections([("INTRO", 4), ("VERSE", 16), ("HOOK", 8), ("BREAK", 8), ("OUTRO", 8)])
    s.say("A verse and a hook again after the first hook, and the hook once more after the break.")
    s.repeat("VERSE", 3)
    s.repeat("HOOK", 4)
    s.repeat("HOOK", 6)

    s.say("INTRO: every drum, the bass and the vibes muted: the record alone, HIGHS held ON (dragged, tapped twice) "
          "as if through a small speaker, let go where the beat drops.")
    s.choose_section("INTRO")
    s.mute(DRUMS + ["bass", "lead"])
    s.lane("HIGHS", 1, 4, "ON")
    s.say("VERSE: the vibes muted all through (they are the hook's); bar 8 without kick and bass; bar 16 the "
          "record alone.")
    s.choose_section("VERSE")
    s.mute("lead")
    s.mute(["kick", "bass"], [8])
    s.mute_bars([16], keep="keys")
    s.say("BREAK: bars 1 to 4 the drums alone, 5 to 7 drums and bass, bar 8 the record alone.")
    s.choose_section("BREAK")
    s.mute("lead")
    s.mute("keys", range(1, 8))
    s.mute("bass", [1, 2, 3, 4])
    s.mute_bars([8], keep="keys")
    s.say("OUTRO: the drums out in bars 5 and 6, the bass too in 7 and 8: the keys and the vibes alone, HIGHS "
          "coming IN over bars 5 to 8: the record thinning as it goes.")
    s.choose_section("OUTRO")
    s.mute(DRUMS, range(5, 9))
    s.mute("bass", [7, 8])
    s.lane("HIGHS", 5, 8, "IN")

    s.say("HOOK chosen, the chords page: 6 6 5 5, Fmaj7 Fmaj7 Em7 Em7 (the record's other bar: VI and v). The "
          "Chord Bar's keys follow by themselves; the vibes' answers already fit.")
    s.choose_section("HOOK")
    s.chords("6 6 5 5")
    s.laptop("arrange")
    s.say("Drum machine, on the hook: OPEN HAT on the last and of bars 1 and 3, a notch softer: it opens every bar.")
    s.go("drums")
    s.hits("open_hat", {14: 92}, 0)
    s.hits("open_hat", {14: 92}, 2)
    s.say("The Lug's red button, twice: the hook's bass goes. Studio keyboard, BASS: the hook's bass on the kicks.")
    s.wipe("lug")
    s.go("keyboard")
    s.kb_track("bass")
    s.kb_line(BASS)
    s.laptop("arrange")
    s.choose_section("HOOK")
    s.shot()
    s.choose(0)
    s.shot()
    return s
