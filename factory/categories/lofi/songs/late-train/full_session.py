"""Late train made a full song, by pressing the studio's instruments and the
laptop's ARRANGE page (iteration 7, package F). The plan is `structure.md`;
what came of it is at its end. Played by
`auditions/2026-11-28-full-lofi-boombap-dub/play.py lofi/late-train`.

The loop (`loop.json`) is loaded from the game's list of songs, so the run
that makes the song needs the loop there: it was made while `song.json` was
still the loop."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[4] / "auditions" / "2026-11-28-full-lofi-boombap-dub"))
from studio import GHOST, Session  # noqa: E402

DRUMS = ["kick", "snare", "hat", "open_hat", "perc"]

# The bridge's flute, over Cm9 | F9 | Bbmaj9 | Gm9: (step, note, length[, velocity]).
FLUTE = [
    [(4, "Eb5", 2), (6, "D5", 2), (8, "C5", 6)],
    [(2, "A4", 2, 80), (4, "C5", 4), (10, "Eb5", 4)],
    [(0, "D5", 6), (8, "F5", 2), (10, "D5", 4)],
    [(0, "Bb4", 8), (12, "A4", 2, 80), (14, "C5", 2, 80)],
]


def session() -> Session:
    s = Session()
    s.load("Late train", "factory/categories/lofi/songs/late-train/song.json")
    s.say("Laptop: PLAY, so the song is the studio's own and stopped; then the screen's ARRANGE page (A).")
    s.stop_here()
    s.sections([("INTRO", 4), ("VERSE", 8), ("CHORUS", 8), ("BRIDGE", 8), ("BREAK", 4), ("OUTRO", 4)])
    s.say("The chorus and the bridge again (AGAIN, then moved later with ]): after the break.")
    s.repeat("CHORUS", 5)
    s.repeat("BRIDGE", 6)

    s.say("INTRO: every drum but the shaker, the bass and the flute muted; LOWS dragged over its four bars and "
          "tapped to OUT: the piano from the next room, the door opening.")
    s.choose_section("INTRO")
    s.mute(["kick", "snare", "hat", "open_hat", "bass", "lead"])
    s.lane("LOWS", 1, 4, "OUT")
    s.say("VERSE: the flute muted.")
    s.choose_section("VERSE")
    s.mute("lead")
    s.say("BREAK: every drum and the flute muted (the walk and the piano alone), the echo thrown on its last beat.")
    s.choose_section("BREAK")
    s.mute(DRUMS + ["lead"])
    s.throw(4)
    s.say("OUTRO: bars 3 and 4 without the beat and the flute, LOWS coming IN over them.")
    s.choose_section("OUTRO")
    s.mute(["kick", "snare", "hat", "open_hat", "lead"], [3, 4])
    s.lane("LOWS", 3, 4, "IN")

    s.say("BRIDGE chosen, the chords page: SUNDAY MORNING (Q): Cm9 F9 Bbmaj9 Gm9, ii V I vi, the song's one "
          "landing on home. The walk and the piano follow by themselves.")
    s.choose_section("BRIDGE")
    s.chords("Q")
    s.laptop("arrange")
    s.say("Drum machine, on the bridge: a ride on the cymbal, the quarters plain and the ands ghosted, in all four "
          "bars; its LEVEL down two notches, to sit where the hats sat.")
    s.go("drums")
    ride = {0: 100, 4: 100, 8: 100, 12: 100, 2: GHOST, 6: GHOST, 10: GHOST, 14: GHOST}
    for bar in range(4):
        s.hits("cymbal", ride, bar)
    s.voice_knob("cymbal", "level", -2)
    s.say("The Crank's red button, twice: the bridge's flute goes (the bridge only). Then the studio keyboard, "
          "LEAD, the new flute line a step at a time: a fall over Cm9 and F9, a rise and rest over Bbmaj9 and Gm9.")
    s.wipe("crank")
    s.go("keyboard")
    s.kb_track("lead")
    s.kb_line(FLUTE)
    s.say("Back at the laptop: the bridge's hats muted (the ride instead).")
    s.laptop("arrange")
    s.choose_section("BRIDGE")
    s.notes_in("cymbal")
    s.mute(["hat", "open_hat"])
    s.shot()
    s.choose(0)
    s.shot()
    return s
