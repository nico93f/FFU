"""Boom bap, full: the shipped boom bap song (`songs/boom-bap.json`) made a
full song by pressing the studio's instruments and the laptop's ARRANGE page
(iteration 7, package F). The plan is `structure.md`; what came of it is at
its end. Played by `auditions/2026-11-28-full-lofi-boombap-dub/play.py
boom-bap/boom-bap-full`."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[4] / "auditions" / "2026-11-28-full-lofi-boombap-dub"))
from studio import Session  # noqa: E402

DRUMS = ["kick", "snare", "hat", "open_hat"]

# The hook phrase over Cm9 | F13 | Cm9 | F13: the call twice, an answer
# falling home.
CALL = [(0, "G4", 2, 92), (3, "Bb4", 1, 84), (4, "C5", 4, 92), (10, "Bb4", 2, 88), (12, "G4", 4, 92)]
HOOK = [
    CALL,
    [(0, "A4", 3, 92), (4, "C5", 2, 88), (6, "D5", 4, 92), (12, "C5", 2, 88), (14, "A4", 2, 84)],
    CALL,
    [(0, "Eb5", 2, 92), (2, "D5", 2, 88), (4, "C5", 2, 88), (6, "Bb4", 2, 88), (8, "G4", 6, 92)],
]
# The bridge's bass over Ebmaj7 Ebmaj7 Dm7 Gm7, in the loop's rhythm.
BASS = [
    [(0, "Eb2", 5, 104), (6, "Eb2", 2, 80), (10, "G2", 4, 96)],
    [(0, "Eb2", 6, 104), (7, "Eb2", 1, 76), (8, "Eb2", 4, 100), (14, "D2", 2, 84)],
    [(0, "D2", 5, 104), (6, "D2", 2, 80), (10, "F2", 4, 96)],
    [(0, "G1", 6, 104), (7, "G1", 1, 76), (8, "G1", 4, 100), (14, "Bb1", 2, 88)],
]


def session() -> Session:
    s = Session()
    s.load("Boom bap", "songs/boom-bap.json")
    s.say("Laptop: PLAY, so the song is the studio's own and stopped.")
    s.stop_here()
    s.say("The chords page: 1 4 1 4, Cm9 F13 Cm9 F13 in C dorian: what the loop's notes already play.")
    s.chords("1 4 1 4")
    s.laptop("arrange")
    s.sections([("INTRO", 8), ("VERSE", 16), ("HOOK", 8), ("BRIDGE", 8), ("OUTRO", 8)])
    s.say("A verse and a hook again after the first hook, and the hook once more after the bridge.")
    s.repeat("VERSE", 3)
    s.repeat("HOOK", 4)
    s.repeat("HOOK", 6)

    s.say("INTRO: bars 1 to 4 the keys alone with HIGHS held ON (the record through a small speaker); bars 5 to 8 "
          "the kick and the snare under it.")
    s.choose_section("INTRO")
    s.mute(["hat", "open_hat", "bass", "lead"])
    s.mute(["kick", "snare"], [1, 2, 3, 4])
    s.lane("HIGHS", 1, 4, "ON")
    s.say("VERSE: the answers only in its second half; bar 8 without kick and bass; bar 16 the drums out (the "
          "record and the bass alone into the hook).")
    s.choose_section("VERSE")
    s.mute("lead", range(1, 9))
    s.mute(["kick", "bass"], [8])
    s.mute(DRUMS, [16])
    s.say("OUTRO: the drums out in bars 5 and 6, the bass too in 7 and 8, HIGHS coming IN over bars 5 to 8.")
    s.choose_section("OUTRO")
    s.mute(DRUMS, range(5, 9))
    s.mute("bass", [7, 8])
    s.lane("HIGHS", 5, 8, "IN")

    s.say("HOOK chosen: the Crank's red button, twice (the hook's answers go); the drum machine: OPEN HAT on the "
          "and of three in bars 1 and 3 (it opens every bar); the studio keyboard, LEAD: the hook phrase.")
    s.choose_section("HOOK")
    s.wipe("crank")
    s.go("drums")
    s.hits("open_hat", {10: 84}, 0)
    s.hits("open_hat", {10: 84}, 2)
    s.go("keyboard")
    s.kb_track("lead")
    s.kb_line(HOOK)

    s.say("BRIDGE chosen, the chords page: 3 3 2 5, Ebmaj7 Ebmaj7 Dm7 Gm7 (the record's other side).")
    s.laptop("arrange")
    s.choose_section("BRIDGE")
    s.chords("3 3 2 5")
    s.laptop("arrange")
    s.say("Chord Bar, on the bridge: its red button twice, WARM, LAZY TWO: a stab on the one and the and of two, "
          "following the bridge's chords. The Lug's red button twice, and the bridge's bass on the keyboard.")
    s.chord_bar(rhythm=3, colour=1)
    s.wipe("lug")
    s.go("keyboard")
    s.kb_track("bass")
    s.kb_line(BASS)
    s.say("Back at the laptop: the bridge's hats muted, and its answers in bars 1 to 4.")
    s.laptop("arrange")
    s.choose_section("BRIDGE")
    s.mute(["hat", "open_hat"])
    s.mute("lead", [1, 2, 3, 4])
    s.shot()
    s.choose_section("HOOK")
    s.shot()
    s.choose(0)
    return s
