#!/usr/bin/env python3
"""Make the Bop Pot's grooves in grooves/ from the beats written here.

The Bop Pot (src/gear/pot/) plays the eight drum tracks from a book of
grooves for each style, five a style, BUSY 1 (a bare beat) to BUSY 5 (a busy
one). Every groove is written here by hand, the way a drummer would play it,
as two bars a voice: the second bar is where the drummer says something
(a pickup, a ghost note, an open hat breathing out, a lick into the top).
The pot plays the parts of a groove by blob, and a blob can be at another
BUSY than the others, so each voice is written to sit with the other voices
of any level of its style: the backbeat never moves.

    tools/make_grooves.py            write grooves/ and the previews
    tools/make_grooves.py --render   ...and render every preview song

Which drums each blob plays: BOOM the kick; TAK the snare and the clap; TSS
the closed hat, the open hat and the cymbal; SHAKE the percussion and the
tom. The closed hat chokes the open hat, so an open hat rings until the next
closed one: every groove leaves the closed hat off the step an open hat is on.

A drum grid is a string a bar, a character a step: "." a rest, "1" (a ghost)
to "9" (an accent) and "X" (as hard as it goes); see VELOCITY. Chances,
nudges and repeats are given by step, counted over both bars (16 is the
first step of the second bar).

The previews (.shots/grooves/, never shipped) are song files of sections:
for each style BUSY 1 to 5, four bars each; FEEL STRAIGHT, BOUNCY and LAZY at
BUSY 3; and the blobs at different levels together. Render them with
--render and read the pictures and numbers (tools/render.sh).
"""

import json
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from make_songs import DRUMS, ROOT, kits, patches  # noqa: E402

FORMAT = 1
OUT = ROOT / "grooves"
PREVIEWS = ROOT / ".shots" / "grooves"
STEPS = 16
BARS = 2
VELOCITY = {"1": 22, "2": 34, "3": 46, "4": 58, "5": 70, "6": 82, "7": 94, "8": 106, "9": 118, "X": 127}
# The blobs, and the drums each one plays, in the order of the pot's blobs.
BLOBS = {"BOOM": ["kick"], "TAK": ["snare", "clap"], "TSS": ["hat", "open_hat", "cymbal"], "SHAKE": ["perc", "tom"]}
FEELS = ["STRAIGHT", "BOUNCY", "LAZY"]

STYLES: list[dict] = []


# --- writing beats down ----------------------------------------------------------


def hits(a: str, b: str | None = None, chance=None, nudge=None, repeat=None) -> list[list[int]]:
    """A voice's two bars: `a`, and `b` (the same as `a` unless given). Each
    hit is [step, velocity], then its chance, nudge and repeats as far as
    the last that is not plain (100, 0, 1)."""
    bars = [a, a if b is None else b]
    found = []
    for bar, text in enumerate(bars):
        text = text.replace(" ", "")
        assert len(text) == STEPS, f"a bar has 16 steps: {text!r}"
        for step, mark in enumerate(text):
            if mark == ".":
                continue
            at = bar * STEPS + step
            extra = [(chance or {}).get(at, 100), (nudge or {}).get(at, 0), (repeat or {}).get(at, 1)]
            while extra and extra[-1] == [100, 0, 1][len(extra) - 1]:
                extra.pop()
            found.append([at, VELOCITY[mark], *extra])
    for table in (chance, nudge, repeat):
        for at in table or {}:
            assert any(hit[0] == at for hit in found), f"step {at} has no hit to change"
    return found


def groove(busy: int, name: str, says: str, **voices: list[list[int]]) -> dict:
    for voice in voices:
        assert voice in DRUMS, f"{name}: no drum {voice}"
    return {"busy": busy, "name": name, "says": says, "bars": BARS, "notes": voices}


def feel(swing: float, late: dict[str, float] | None = None) -> dict:
    """How a FEEL plays: the song's swing, and how many steps late some
    drums are (their `offset`)."""
    return {"swing": swing, "late": late or {}}


def style(key: str, title: str, kit: str, tempo: float, default_feel: int, feels: list[dict], grooves: list[dict]) -> None:
    assert [g["busy"] for g in grooves] == [1, 2, 3, 4, 5], f"{title}: BUSY 1 to 5, in order"
    assert len(feels) == len(FEELS)
    STYLES.append(
        {
            "format": FORMAT,
            "style": key,
            "title": title,
            "kit": kit,
            "tempo": tempo,
            "feel": default_feel,
            "feels": [{"name": name, **values} for name, values in zip(FEELS, feels)],
            "grooves": grooves,
        }
    )


# ============================================================================
# LO-FI: 84 BPM on the Dusty kit, swung. The snare holds two and four at
# every level; what grows is the kick's talk, the ghosts, and the hats from
# eighths to rolling sixteenths.
# ============================================================================

style(
    "lofi", "LO-FI", "Dusty", 84, 1,
    [feel(0.0), feel(0.45), feel(0.45, {"snare": 0.1, "clap": 0.1})],
    [
        # The head nod: the kick on one and the and of three, the snare on
        # two and four, the hat on the eighths. Nothing else.
        groove(
            1, "Head nod", "kick, snare, eighths",
            kick=hits("9.........8....."),
            snare=hits("....8.......8..."),
            hat=hits("6.4.6.4.6.4.6.4."),
        ),
        # The kick leans into three from the last sixteenth of two (the swing
        # drags it later still), and picks up the top of every second bar;
        # the hat leans on one and three; a shaker on the offbeats.
        groove(
            2, "Lean back", "the kick pushes, a shaker comes in",
            kick=hits("9......6..8.....", "9......6..8...5."),
            snare=hits("....8.......8...", "....8.......8..1", chance={31: 60}),
            hat=hits("7.4.6.4.7.4.6.4."),
            perc=hits("..5...5...5...5."),
        ),
        # Ghost notes on the snare that come and go, the hat ticking a
        # sixteenth now and then, the kick skipping another way in the second
        # bar, and an open hat breathing out at the end of it.
        groove(
            3, "Ghost notes", "ghosts, ticks, an open hat",
            kick=hits("9......6..8.....", "9.5.......8..6..", chance={18: 75}),
            snare=hits("....8.......8..2", "....8..2....8...", chance={15: 70, 23: 65}, nudge={15: 6, 23: 6}),
            hat=hits("7.4.6.426.4.6.4.", "7.4.6.4.6.426...", chance={7: 70, 27: 70}),
            open_hat=hits("................", "..............8."),
            perc=hits("..5...5...5...5.", "..5...5...5..35."),
        ),
        # The hat rolls sixteenths, soft between the eighths and some of
        # them only sometimes; the shaker shuffles every sixteenth; kick and
        # snare talk more.
        groove(
            4, "Sixteenths", "the hat and the shaker roll sixteenths",
            kick=hits("9.....6...8.....", "9..5......8..6..", chance={19: 70}),
            snare=hits("....8..2....8..2", "....8.......8.2.", chance={7: 60, 15: 70, 30: 60}, nudge={7: 6, 15: 6, 30: 6}),
            hat=hits("7353735373537353", "73537353735373..", chance={1: 75, 9: 75, 17: 75, 25: 75}),
            open_hat=hits("................", "..............8."),
            perc=hits("5242524252425242"),
        ),
        # The drummer opens up: the kick doubles, ghosts and a drag on the
        # snare, a soft clap under every backbeat, open hats on the and of
        # four in both bars, a hat that triplets, and a tom lick into the top.
        groove(
            5, "Dusty break", "doubles, a drag, open hats, a tom lick",
            kick=hits("9.5...6...8..6..", "9..5..6...8.....", chance={2: 70, 13: 75, 19: 75}),
            snare=hits(
                "....9..2.2..9...", "....9..2....9..2",
                chance={7: 60, 9: 50, 23: 60, 31: 70}, nudge={7: 6, 9: 6, 23: 6}, repeat={31: 2},
            ),
            clap=hits("....3.......3..."),
            hat=hits("73537353735373..", "7353735373537...", chance={1: 75, 9: 75, 17: 75, 25: 75}, repeat={26: 3}),
            open_hat=hits("..............7.", "..............8."),
            perc=hits("5242524252425242"),
            tom=hits("................", ".............6.5"),
        ),
    ],
)

# ============================================================================
# HOUSE: 122 BPM on the Club kit, a little shuffle. Four on the floor and the
# clap on two and four at every level; the open hat on every offbeat from the
# start. What grows is the hats, the shaker and the percussion around them.
# ============================================================================

style(
    "house", "HOUSE", "Club", 122, 1,
    [feel(0.0), feel(0.25), feel(0.25, {"clap": 0.08, "snare": 0.08})],
    [
        # Four on the floor, the clap on two and four, the open hat on every
        # offbeat: the plain truth.
        groove(
            1, "Four on the floor", "kick, clap, open hats",
            kick=hits("9...9...9...9..."),
            clap=hits("....8.......8..."),
            open_hat=hits("..7...7...7...7."),
        ),
        # The closed hat on every beat under the open ones, cutting each one
        # short the way a foot on the pedal does; a shaker on the eighths.
        groove(
            2, "Pedal", "a closed hat on the beat, a shaker",
            kick=hits("9...8...9...8..."),
            clap=hits("....8.......8..."),
            hat=hits("5...4...5...4..."),
            open_hat=hits("..7...7...7...7."),
            perc=hits("3.4.3.4.3.4.3.4."),
        ),
        # The shaker goes to sixteenths, leaning on the offbeats; the hat
        # ticks the last sixteenth of every beat; a ghost clap pushes into
        # the top of every second bar.
        groove(
            3, "Shuffle", "the shaker in sixteenths, a ghost clap",
            kick=hits("9...8...9...8..."),
            clap=hits("....8.......8...", "....8.......8..3", chance={31: 70}),
            hat=hits("5..35..35..35..3"),
            open_hat=hits("..7...7...7...7."),
            perc=hits("3242324232423242"),
        ),
        # A rim answers the clap on the last sixteenth of three, the kick
        # skips into every second bar, a tom calls on the and of two.
        groove(
            4, "Jack", "a rim answers, the kick skips, a tom",
            kick=hits("9...8...9...8...", "9...8...9...8.5."),
            clap=hits("....8.......8...", "....8.......8..3", chance={31: 70}),
            snare=hits("...........4....", "...........4...."),
            hat=hits("5..35..35..35..3"),
            open_hat=hits("..7...7...7...7."),
            perc=hits("3242324232423242"),
            tom=hits("......5.........", "......5.....4..."),
        ),
        # Every sixteenth is busy: the closed hat ticks between the open
        # ones, a snare climbs into the top of every second bar, toms roll
        # with the shaker.
        groove(
            5, "Peak", "hats everywhere, a snare climb, toms",
            kick=hits("9...8...9...8...", "9...8...9...8.5."),
            clap=hits("....8.......8..."),
            snare=hits("...........4....", "........2.3.4567", repeat={30: 2, 31: 2}),
            hat=hits("53.353.353.353.3"),
            open_hat=hits("..8...8...8...8."),
            perc=hits("3242324232423242"),
            tom=hits("...4..5....4..5.", "...4..5....4...."),
        ),
    ],
)

# ============================================================================
# BOOM BAP: 90 BPM on the Punchy kit, swung, everything harder than lo-fi.
# The word itself is the groove: the kick on one ("boom"), the snare on two
# ("bap"), the kick twice round three ("boom boom"), the snare on four. The
# percussion is a conga (a bongo, in the kit), answering the snare.
# ============================================================================

style(
    "boombap", "BOOM BAP", "Punchy", 90, 1,
    [feel(0.0), feel(0.32), feel(0.32, {"snare": 0.07, "clap": 0.07})],
    [
        # Boom, bap, boom boom, bap: kick on one, three and the and of three,
        # a cracking snare on two and four, straight eighths on the hat.
        groove(
            1, "Boom bap", "boom, bap, boom boom, bap",
            kick=hits("9.......9.8....."),
            snare=hits("....X.......X..."),
            hat=hits("6.4.6.4.6.4.6.4."),
        ),
        # The kick jumps the and of two in the second bar, the hat leans on
        # the offbeats (the head nods there), and a bongo answers on the and
        # of four.
        groove(
            2, "Neck snap", "the hat on the offbeats, a bongo answers",
            kick=hits("9.......9.8.....", "9.....7.9.8....."),
            snare=hits("....X.......X..."),
            hat=hits("4.6.4.6.4.6.4.6."),
            perc=hits("..............5."),
        ),
        # Ghost notes before three and at the end of the second bar, the
        # kick skipping on the and of one, an open hat closing the phrase,
        # the bongo talking more.
        groove(
            3, "Ghost in the crate", "ghost snares, an open hat, the bongo talks",
            kick=hits("9.....8.9.8.....", "9.6.....9.8...6."),
            snare=hits("....X..2....X...", "....X......2X..2", chance={7: 70, 27: 60, 31: 60}, nudge={7: 6, 27: 6}),
            hat=hits("4.6.4.6.4.6.4.6.", "4.6.4.6.4.6.4..."),
            open_hat=hits("................", "..............7."),
            perc=hits("......4.......5.", "...3..4.......5."),
        ),
        # Sixteenths on the hat with the offbeats on top, a clap doubling the
        # backbeat, ghosts all over the snare, the bongo playing a pattern.
        groove(
            4, "In the pocket", "sixteenth hats, a clap on the backbeat, ghosts",
            kick=hits("9..6..8.9.8.....", "9.6.....9.8..6..", chance={3: 75}),
            snare=hits("....X..2.2..X...", "....X..2....X..2", chance={7: 70, 9: 55, 23: 70, 31: 60}),
            clap=hits("....5.......5..."),
            hat=hits("5365536553655365", "53655365536553..", chance={1: 80, 9: 80, 17: 80, 25: 80}),
            open_hat=hits("................", "..............7."),
            perc=hits("..3...4...3...5.", "..3...4..3.3..5."),
        ),
        # The digger's favourite: doubled kicks, open hats breathing at the
        # end of both bars, and a tom rolling down into the top of the loop.
        groove(
            5, "Crate digger", "doubled kicks, open hats, a tom roll",
            kick=hits("9.6...8.9.8..6..", "9..6..8.9.8...6.", chance={2: 75, 19: 75}),
            snare=hits("....X..2.2..X...", "....X..2.2..X...", chance={7: 70, 9: 55, 23: 70, 25: 55}),
            clap=hits("....5.......5..."),
            hat=hits("53655365536553..", "536553655365...."),
            open_hat=hits("..............7.", "............7..."),
            perc=hits("..3...4...3...5.", "..3...4..3.3.5.."),
            tom=hits("................", ".............765"),
        ),
    ],
)

# ============================================================================
# BREAKS: 100 BPM on the Break kit, nearly straight. The kick that skips on
# the and of one, the snare on two and four with the ghosts of the old funk
# breaks round it, and at the top the break everybody knows.
# ============================================================================

style(
    "breaks", "BREAKS", "Break", 100, 0,
    [feel(0.0), feel(0.18), feel(0.18, {"snare": 0.06, "clap": 0.06})],
    [
        # The skeleton of every break: the kick on one and its echo on the
        # and of one, the snare on two and four, the kick again on the and
        # of three.
        groove(
            1, "Breakbeat", "one and the and, snare, the and of three",
            kick=hits("9.9.......9....."),
            snare=hits("....9.......9..."),
            hat=hits("6.4.6.4.6.4.6.4."),
        ),
        # The second bar doubles the kick on three, a ghost pushes into the
        # top, a conga on the offbeats of two and four.
        groove(
            2, "Two step", "the kick doubles, a ghost, a conga",
            kick=hits("9.9.......9.....", "9.9.......99...."),
            snare=hits("....9.......9...", "....9.......9..2", chance={31: 65}),
            hat=hits("7.4.6.4.7.4.6.4."),
            perc=hits("......3.......3."),
        ),
        # Ghosts round the backbeat, an open hat at the end of the phrase,
        # the conga moving.
        groove(
            3, "Ghost break", "ghosts round the backbeat, an open hat",
            kick=hits("9.9.......99....", "9.9.......9..6.."),
            snare=hits("....9..2....9..2", "....9..2.2..9...", chance={7: 75, 15: 65, 23: 75, 25: 60}),
            hat=hits("7.4.6.4.7.4.6.4.", "7.4.6.4.7.4.6..."),
            open_hat=hits("................", "..............7."),
            perc=hits("......3...4...3.", "......3...4...3."),
        ),
        # The break: kick on one and the and of one, a snare on two, the
        # last sixteenth of two and the and of three, the kick twice round
        # three, the snare on four and its last sixteenth; eighths over it.
        groove(
            4, "Amen", "the break everybody knows",
            kick=hits("9.9.......99....", "9.9.......9..6.."),
            snare=hits("....9..5.6..9..5", "....9..5.6..9..5"),
            clap=hits("....4.......4..."),
            hat=hits("7.5.7.5.7.5.7.5.", "7.5.7.5.7.5.7..."),
            open_hat=hits("................", "..............8."),
            perc=hits("..3...3...3...3.", "..3...3...3.3.3."),
        ),
        # The funk, at the top: sixteenths on the hat, the snare ghosting
        # between, a clap on the backbeat, the kick stepping on the and of
        # two, the conga and a tom answering.
        groove(
            5, "Funky drummer", "sixteenth hats, ghosts between, the kick steps",
            kick=hits("9.9...6...9..6..", "9.9...6...99...."),
            snare=hits("....9..2.2.29..2", "....9..2.2..9.2.", chance={7: 75, 9: 60, 11: 55, 15: 70, 23: 75, 25: 60, 30: 65}),
            clap=hits("....4.......4..."),
            hat=hits("6363636363636363", "63636363636363.."),
            open_hat=hits("................", "..............7."),
            perc=hits("......3...4...3.", "...3..3...4...3."),
            tom=hits("................", "...........5...."),
        ),
    ],
)


# --- checking ----------------------------------------------------------------


def check(book: dict) -> None:
    """What the pot relies on: two bars, steps in range, one hit a step and
    voice, the backbeat on two and four at every BUSY (so that blobs at
    different BUSYs still play together), every BUSY busier than the one
    before, and no closed hat on a step where the open hat is (it would choke
    it at once)."""
    busier = 0
    for item in book["grooves"]:
        name = f"{book['title']} {item['busy']} {item['name']}"
        for voice, notes in item["notes"].items():
            steps = [note[0] for note in notes]
            assert len(steps) == len(set(steps)), f"{name}: two {voice} hits on one step"
            assert all(0 <= step < BARS * STEPS for step in steps), f"{name}: {voice} out of the bars"
            assert all(1 <= note[1] <= 127 for note in notes), f"{name}: {voice} velocity"
        backbeat = {note[0] for drum in ("snare", "clap") for note in item["notes"].get(drum, [])}
        assert {4, 12, 20, 28} <= backbeat, f"{name}: the backbeat moved"
        count = sum(len(notes) for notes in item["notes"].values())
        assert count > busier, f"{name}: {count} hits is no busier than the BUSY before ({busier})"
        busier = count
        closed = {note[0] for note in item["notes"].get("hat", [])}
        opened = {note[0] for note in item["notes"].get("open_hat", [])}
        assert not closed & opened, f"{name}: the closed hat chokes the open hat on {sorted(closed & opened)}"
    for name, values in zip(FEELS, book["feels"]):
        assert 0.0 <= values["swing"] <= 1.0, f"{book['title']} {name}: swing"


# --- files -------------------------------------------------------------------


def book_text(book: dict) -> str:
    """A style's book as JSON, a groove's voice to a line so a diff reads."""
    lines = ["{"]
    for key in ("format", "style", "title", "kit", "tempo", "feel"):
        lines.append(f"  {json.dumps(key)}: {json.dumps(book[key])},")
    lines.append('  "feels": [')
    feels = [f"    {json.dumps(item)}" for item in book["feels"]]
    lines.append(",\n".join(feels))
    lines.append("  ],")
    lines.append('  "grooves": [')
    grooves = []
    for item in book["grooves"]:
        head = [f"      {json.dumps(key)}: {json.dumps(item[key])}" for key in ("busy", "name", "says", "bars")]
        voices = [f"        {json.dumps(voice)}: {json.dumps(notes)}" for voice, notes in item["notes"].items()]
        body = ",\n".join(head) + ',\n      "notes": {\n' + ",\n".join(voices) + "\n      }"
        grooves.append("    {\n" + body + "\n    }")
    lines.append(",\n".join(grooves))
    lines.append("  ]")
    lines.append("}")
    return "\n".join(lines) + "\n"


# --- previews ----------------------------------------------------------------

LIBRARY = patches()
KITS = kits()
SONG_OWNED = {"pan": 0, "duck": 0, "mute": 0, "swing": 0, "offset": 0}
MASTERS = {
    "lofi": {"reverb_time": 1.6, "reverb_damp": 0.6, "reverb_level": 0.6, "tape_wow": 0.2, "tape_flutter": 0.12, "tape_drive": 0.25, "tape_hiss": 0.08, "tape_crackle": 0.08, "cutoff": 9000},
    "house": {"reverb_time": 1.4, "reverb_damp": 0.5, "reverb_level": 0.6},
    "boombap": {"reverb_time": 1.2, "reverb_damp": 0.6, "reverb_level": 0.5, "tape_drive": 0.2, "tape_hiss": 0.04},
    "breaks": {"reverb_time": 1.2, "reverb_damp": 0.5, "reverb_level": 0.5},
}


def drum_tracks(book: dict, levels: dict[str, int], feel_index: int, bars: int) -> list[dict]:
    """The eight drum tracks as the pot writes them: each blob's voices from
    the groove at that blob's level, over `bars` bars (the two written ones
    repeated), on the style's kit, with the feel's lateness."""
    late = book["feels"][feel_index]["late"]
    tracks = []
    for blob, voices in BLOBS.items():
        item = book["grooves"][levels[blob] - 1]
        for voice in voices:
            patch = KITS[book["kit"]][voice]
            params = {**SONG_OWNED, **LIBRARY[(voice, patch)]["params"], "offset": late.get(voice, 0.0)}
            notes = []
            for start in range(0, bars * STEPS, BARS * STEPS):
                for hit in item["notes"].get(voice, []):
                    step, velocity, *more = hit
                    more = more + [100, 0, 1][len(more):]
                    notes.append([start + step, 60, velocity, 1, *more])
            tracks.append({"id": voice, "patch": patch, "length": bars * STEPS, "params": params, "notes": notes})
    return tracks


def every(level: int) -> dict[str, int]:
    return {blob: level for blob in BLOBS}


def preview_song(book: dict, name: str, sections: list[tuple[dict[str, int], int]], bars: int = 4) -> dict:
    """A song of sections, `bars` bars each: (the blobs' levels, the feel)."""
    first_levels, first_feel = sections[0]
    song = {
        "format": 1,
        "name": name,
        "kit": book["kit"],
        "tempo": book["tempo"],
        "swing": book["feels"][first_feel]["swing"],
        "length": bars * STEPS,
        "key": {"root": 0, "scale": "major"},
        "params": MASTERS[book["style"]],
        "tracks": drum_tracks(book, first_levels, first_feel, bars),
        "sections": [],
    }
    for levels, feel_index in sections:
        song["sections"].append(
            {"bars": bars, "swing": book["feels"][feel_index]["swing"], "tracks": drum_tracks(book, levels, feel_index, bars)}
        )
    return song


def previews(book: dict) -> dict[str, dict]:
    key = book["style"]
    default = book["feel"]
    each = {}
    for level in range(1, 6):
        song = preview_song(book, f"{book['title']} BUSY {level}", [(every(level), default)])
        del song["sections"]
        each[f"{key}-{level}"] = song
    return each | {
        f"{key}-busy": preview_song(book, f"{book['title']} BUSY 1 to 5", [(every(level), default) for level in range(1, 6)]),
        f"{key}-feel": preview_song(book, f"{book['title']} FEEL at BUSY 3", [(every(3), index) for index in range(3)]),
        f"{key}-mix": preview_song(
            book,
            f"{book['title']} blobs apart",
            [
                ({"BOOM": 1, "TAK": 1, "TSS": 5, "SHAKE": 5}, default),
                ({"BOOM": 5, "TAK": 5, "TSS": 1, "SHAKE": 1}, default),
                ({"BOOM": 2, "TAK": 4, "TSS": 3, "SHAKE": 1}, default),
                ({"BOOM": 4, "TAK": 2, "TSS": 5, "SHAKE": 3}, default),
            ],
        ),
    }


# --- main ----------------------------------------------------------------------


def write() -> tuple[list[Path], list[Path]]:
    OUT.mkdir(parents=True, exist_ok=True)
    for old in OUT.glob("*.json"):
        old.unlink()
    PREVIEWS.mkdir(parents=True, exist_ok=True)
    books, songs = [], []
    for book in STYLES:
        check(book)
        text = book_text(book)
        assert json.loads(text) == {key: book[key] for key in json.loads(text)}
        path = OUT / f"{book['style']}.json"
        path.write_text(text)
        books.append(path)
        for name, song in previews(book).items():
            target = PREVIEWS / f"{name}.json"
            target.write_text(json.dumps(song, indent=1) + "\n")
            songs.append(target)
    return books, songs


def render(song: Path) -> str:
    (ROOT / ".shots" / "audio" / "grooves").mkdir(parents=True, exist_ok=True)
    done = subprocess.run(
        [str(ROOT / "tools" / "render.sh"), "--song", str(song), "--name", f"grooves/{song.stem}"],
        check=True, capture_output=True, text=True,
    )
    return done.stdout


def stats(songs: list[Path]) -> None:
    """Each BUSY of each style alone: how loud the whole is to the ear, its
    peak, and each drum's loudness to the ear (dBA), to see that every step
    up is a step and nothing jumps out."""
    voices = ["kick", "snare", "clap", "hat", "open_hat", "perc", "tom"]
    print(f"{'groove':10s} {'peak':>6s} {'dBA':>6s}  " + " ".join(f"{voice:>8s}" for voice in voices))
    for song in songs:
        if not song.stem.split("-")[-1].isdigit():
            continue
        found = {}
        for line in render(song).splitlines():
            words = line.split()
            if line.startswith("master:"):
                found["peak"] = line.split("peak ")[1].split()[0]
                found["dBA"] = line.split("to the ear ")[1].split()[0]
            elif words and words[0] in voices and "silent" not in line:
                found[words[0]] = words[5] if words[1] != "0" else "-"
        row = " ".join(f"{found.get(voice, '-'):>8s}" for voice in voices)
        print(f"{song.stem:10s} {found['peak']:>6s} {found['dBA']:>6s}  {row}")


def main() -> int:
    books, songs = write()
    print(f"wrote {len(books)} books of grooves to grooves/ and {len(songs)} previews to .shots/grooves/")
    if "--render" in sys.argv:
        for song in songs:
            print(render(song).splitlines()[-1])
    if "--stats" in sys.argv:
        stats(songs)
    return 0


if __name__ == "__main__":
    sys.exit(main())
