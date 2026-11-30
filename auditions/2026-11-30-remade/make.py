#!/usr/bin/env python3
"""Two of the song factory's full songs remade with what the game learned in
iterations 14 to 16 (iteration 14, package F): Back room piano (house) and
Squelch (acid techno), each beside its old version on the listening page.

    auditions/2026-11-30-remade/make.py
    tools/audition.sh --render 2026-11-30-remade

Each remake starts from the old full song's file, as the game saved it when
it was pressed in the studio (iteration 7, package F), and changes it only in
ways a press in the game makes (`remake.py`, a helper a press): the studio
master's starting point, a sound's knobs on a synthesizer's SHAPE page or a
drum voice's, a sound taken on SOUNDS, a drum hit's TUNE, a drum's own
LENGTH, LENGTH of eight bars, a line on an ARRANGE lane, a knob turned by
hand with REC on, a track's FIRST or LAST bar, a beat muted, a beat of
silence, the RISER lane, a second cymbal, SYNTH 4, loops shared between
sections. Nothing else of the old songs is touched: every note the old
presses made is where they put it unless a line below says otherwise.

Writes, for each song:

    factory/categories/<genre>/songs/<name>-remade/song.json   the remake: the game's list plays it
    factory/categories/<genre>/songs/<name>-remade/about.json  verdict "waiting"
    songs/<name>-remade.json         the remake, for the page
    songs/<name>-remade.now.json     the old full song as the game has it (A on the page)
    batch.json
"""

import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
sys.path.insert(0, str(HERE))
from remake import (  # noqa: E402
    TAKES, beat_out, bent, clear_changes, count_changes, entry, grid, hand, hit, lane, length, lengthen, load, master,
    mute, notes_of, only, put_patch, riser, section, set_notes, share_loops, silence, sound, text, tidy,
)

BATCH = HERE.name
MADE = "2026-11-30"
FACTORY = ROOT / "factory" / "categories"
# The page's copies ring out this long after the last bar.
TAIL = 4.0


# =========================================================================================
# Squelch, remade (acid techno, E minor, 133)
# =========================================================================================

# The toms' figure, tuned on the drum machine's TUNE pads: Punchy tom is A2 as
# it is; the hits go up to E3 (g: 7 up), G3 (j), A3 (l), B3 (n) and C4 (o): a
# low tom on the key's root answered by higher ones on its third and fifth,
# off the kick's beats, out of the sub's and the kick's way.
TOMS = grid(
    "..7...6...7..6..", "..7...6...7..86.", "..7...6...7..6..", "..7..66..7.6.8.9",
    tunes="..g...n...g..j.." "..g...n...g..ln." "..g...n...g..j.." "..g..jn..g.n.l.o",
)
# A clave on a loop of six steps of its own (LENGTH, then the sixth pad of its
# row): every third sixteenth, loud and soft by turns, running free against
# the bar.
CLAVE = [hit(0, 100), hit(3, 70)]
# The ride on the second cymbal: the eighths, the offbeats harder.
RIDE = grid("5.8.5.8.5.8.5.8.")


def squelch() -> dict:
    song = load(FACTORY / "techno" / "songs" / "squelch" / "song.json")
    song["name"] = "Squelch, remade"
    master(song, "TECHNO", volume=0.85)

    # --- the sounds (SHAPE, SOUNDS, the drum voices) ------------------------------------
    # The Acid line with the 303's accent (a note at 118 or harder throws its
    # filter's envelope three octaves further and shortens it: the loop's
    # accents are at 124), driven softly after its filter, and its own
    # four-bar LFO turned down to a breath: the hand on the cutoff is the
    # movement now.
    sound(song, "lead", accent=1.0, accent_from=118, vel_tone=0.25, drive=0.3, drive_shape="soft",
          drive_place="after filter", lfo_filter=0.5, level=0.22)
    # The toms (the Club kit's Punchy tom), a little room and echo.
    sound(song, "tom", level=0.14, pan=0.15, echo=0.12, reverb=0.08)
    # The clave on the perc track, the shaker's place (SOUND on the perc voice).
    put_patch(song, "perc", "Clave", level=0.1, pan=0.32, echo=0.3)
    # The second cymbal: the Club kit's House ride.
    put_patch(song, "cymbal_b", "House ride", after="cymbal", level=0.085, pan=-0.25)
    # The second acid voice (Acid in the wave, an octave over the line) a step
    # back: the line is bright by itself now.
    sound(song, "keys", level=0.14)

    loop_line = notes_of(section(song, "INTRO"), "lead")
    loop_sub = notes_of(section(song, "INTRO"), "bass")

    # --- INTRO, 32: the DJ's ----------------------------------------------------------------
    intro = section(song, "INTRO")
    only(intro, "cymbal", "first")
    # The line comes in closed at bar 25, a hand easing it up.
    hand(intro, "cutoff", [(24, 115), (32, 270)], track="lead", seed=11, drift=0.03, most=10)
    lane(intro, "resonance", 0.62, bar=24, track="lead")
    # A hiccup: the kick out on the phrase's last beat.
    beat_out(intro, "kick", [127])

    # --- LINE, 32: the line opening ----------------------------------------------------------
    line = section(song, "LINE")
    only(line, "cymbal", "first")
    hand(line, "cutoff", [(0, 270), (14, 480), (32, 700)], track="lead", seed=12, drift=0.025, twists=0.03, most=30)
    hand(line, "resonance", [(0, 0.62), (32, 0.82)], track="lead", seed=13, drift=0.02, most=8)
    set_notes(line, "perc", CLAVE, length=6)
    mute(line, "perc", list(range(1, 17)))
    clear_changes(line, "highs")
    lane(line, "highs", frm=0, to=0.5, bar=28, bars=4)

    # --- ACID, 32: the filter wide open and back -----------------------------------------
    acid = section(song, "ACID")
    only(acid, "cymbal", "first 16")
    # The hand does what the second voice stood in for: the second voice goes.
    set_notes(acid, "keys", [], length=16)
    set_notes(acid, "lead", loop_line, length=64)
    set_notes(acid, "bass", loop_sub, length=16)
    acid["length"] = 64
    clear_changes(acid)
    hand(acid, "cutoff", [(0, 700), (15, 3400, "in"), (17, 3000), (30, 600), (32, 520)], track="lead",
         seed=14, drift=0.025, twists=0.035, most=34)
    hand(acid, "resonance", [(0, 0.82), (16, 0.9), (32, 0.88)], track="lead", seed=15, drift=0.015, most=6)
    lane(acid, "echo", frm=0, to=0.3, bar=16, bars=16, track="lead")
    set_notes(acid, "perc", CLAVE, length=6)
    set_notes(acid, "tom", TOMS, length=64)
    mute(acid, "tom", list(range(1, 17)))

    # --- BREAK, 16: the line alone, screaming ----------------------------------------------
    brk = section(song, "BREAK")
    clear_changes(brk)
    hand(brk, "cutoff", [(0, 380), (12, 2200, "in"), (16, 1400)], track="lead", seed=16, drift=0.025, twists=0.035,
         most=24)
    lane(brk, "resonance", 0.93, bar=0, track="lead")
    lane(brk, "echo", 0.3, bar=0, track="lead")
    lane(brk, "echo_feedback", frm=0.62, to=0.8, bar=0, bars=12)
    lane(brk, "echo_feedback", frm=0.8, to=0.62, bar=12, bars=4)
    lane(brk, "throw", 1, bar=12)
    set_notes(brk, "perc", CLAVE, length=6)

    # --- BUILD, 8: the roll, the line opening, a riser, a beat of silence ---------------
    build = section(song, "BUILD")
    clear_changes(build)
    hand(build, "cutoff", [(0, 1400), (8, 4200, "in")], track="lead", seed=17, drift=0.03, most=14)
    lane(build, "resonance", frm=0.93, to=0.9, bar=0, bars=8, track="lead")
    lane(build, "echo", frm=0.3, to=0.08, bar=0, bars=8, track="lead")
    lane(build, "highs", frm=0, to=0.35, bar=4, bars=4)
    riser(build, 4, 4)
    silence(build, [31])
    set_notes(build, "perc", CLAVE, length=6)

    # --- ACID 2, 40: the second line, the peak ------------------------------------------------
    acid2 = section(song, "ACID 2")
    only(acid2, "cymbal", "first 16")
    set_notes(acid2, "bass", loop_sub, length=16)
    keep = [change for change in acid2.get("changes", []) if change["param"] in ("cutoff", "throw")]
    acid2["changes"] = keep
    hand(acid2, "cutoff", [(0, 3200), (8, 850), (24, 3000, "in"), (26, 2600), (40, 430)],
         track="lead", seed=18, drift=0.025, twists=0.035, most=34)
    lane(acid2, "resonance", 0.86, bar=0, track="lead")
    lane(acid2, "lfo_filter", 1.5, bar=0, track="lead")
    lane(acid2, "echo", frm=0, to=0.25, bar=32, bars=8, track="lead")
    # The second acid voice (Acid in the wave, an octave up) from the second crash.
    mute(acid2, "keys", list(range(1, 17)))
    set_notes(acid2, "perc", CLAVE, length=6)
    set_notes(acid2, "tom", TOMS, length=64)
    set_notes(acid2, "cymbal_b", RIDE, length=16)
    mute(acid2, "cymbal_b", list(range(1, 17)))

    # --- OUTRO, 32: the line closing down and gone -------------------------------------------
    outro = section(song, "OUTRO")
    only(outro, "cymbal", "first")
    clear_changes(outro)
    hand(outro, "cutoff", [(0, 2100), (16, 110)], track="lead", seed=19, drift=0.02, twists=0.025, most=24)
    set_notes(outro, "perc", CLAVE, length=6)
    mute(outro, "perc", list(range(25, 33)))

    share_loops(song)
    tidy(song)
    return song


# =========================================================================================
# Back room piano, remade (classic piano house, G dorian, 123)
# =========================================================================================

# The bongos' tunes (TUNE on each hit): Bongo is near D4 as it is; the low
# drum stays there, the high one a fourth up (G), the slap a fifth (A).
BONGO_TUNES = {3: 0, 10: 5, 14: 5, 19: 0, 23: 0, 26: 5, 27: 7, 30: 5}


def eight_bar_drums(sect: dict) -> None:
    """The kick and the clap as a loop of eight bars (LENGTH 8 on the drum
    machine, the new bars copies), the fill taken off bar 4 and left on bar 8:
    the turnaround every eight bars instead of four."""
    lengthen(sect, 128)
    kick = [note for note in notes_of(sect, "kick") if note[0] != 63]
    set_notes(sect, "kick", kick + [[step + 64, *rest] for step, *rest in kick] + [hit(127, 60)], length=128)
    clap = [note for note in notes_of(sect, "clap") if note[0] not in (62, 63)]
    set_notes(sect, "clap", clap + [[step + 64, *rest] for step, *rest in clap] + [hit(126, 68), hit(127, 84)],
              length=128)


def back_room_piano() -> dict:
    song = load(FACTORY / "house" / "songs" / "back-room-piano" / "song.json")
    song["name"] = "Back room piano, remade"
    master(song, "HOUSE", volume=0.85)

    # --- the sounds ---------------------------------------------------------------------------
    # The Tambourine (the Disco kit's) in the Shaker's place, its jingles cut
    # shorter for sixteenths.
    put_patch(song, "perc", "Tambourine", level=0.6, noise_decay=0.2, shake=0.07, pan=-0.15)
    # The bongos tuned (below) ring brighter: a step back to where they were.
    sound(song, "tom", level=0.18)
    # The second cymbal, the Club kit's House ride, for the drop.
    put_patch(song, "cymbal_b", "House ride", after="cymbal", level=0.095, pan=0.25)
    # Silk pad as strings: OSC 1's saw a stack of three, and its filter's LFO
    # locked to sixteen bars, a slow breath under the piano.
    sound(song, "lead", wave_unison=3, wave_detune=14, wave_width=0.8, lfo_sync="16 bars", lfo_filter=0.9)

    for sect in song["sections"]:
        if notes_of(sect, "kick"):
            eight_bar_drums(sect)
        tom = entry(sect, "tom")
        tom["notes"] = [[step, 60 + BONGO_TUNES.get(step % 32, 0), *rest] for step, _pitch, *rest in tom["notes"]]

    # --- GROOVE: the organ bass in, its filter opening ----------------------------------------
    groove = section(song, "GROOVE")
    bent(groove, "cutoff", 420, 1400, 0, 8, track="bass")

    # --- PIANO: the comp in, opening ----------------------------------------------------------------
    piano = section(song, "PIANO")
    bent(piano, "cutoff", 1300, 6000, 0, 8, track="keys")

    # --- FULL: the crash on its top -------------------------------------------------------------------
    full = section(song, "FULL")
    only(full, "cymbal", "first 16")

    # --- BREAK: the piano and the pad brought up, the room growing ---------------------------
    brk = section(song, "BREAK")
    lane(brk, "level", 0.105, bar=0, track="keys")
    lane(brk, "reverb", frm=0.3, to=0.55, bar=0, bars=4, track="keys")
    lane(brk, "level", 0.11, bar=0, track="lead")
    lane(brk, "reverb_level", frm=0.6, to=0.78, bar=0, bars=8)
    lane(brk, "reverb_level", frm=0.78, to=0.6, bar=12, bars=4)

    # --- BUILD: the riser and a beat of silence -------------------------------------------------
    build = section(song, "BUILD")
    clear_changes(build, "highs")
    lane(build, "highs", frm=0, to=0.45, bar=4, bars=4)
    bent(build, "cutoff", 1100, 6000, 0, 8, track="keys")
    riser(build, 4, 4)
    silence(build, [31])

    # --- DROP: the crash on 1 and 17, the ride -------------------------------------------------------
    drop = section(song, "DROP")
    only(drop, "cymbal", "first 16")
    set_notes(drop, "cymbal_b", grid("4.7.4.7.4.7.4.7."), length=16)

    # --- DROP DOWN: the piano teasing back, the kick out for the last beat ------------------------
    down = section(song, "DROP DOWN")
    bent(down, "cutoff", 900, 6000, 12, 4, track="keys")
    beat_out(down, "kick", [63])

    share_loops(song)
    tidy(song)
    return song


# =========================================================================================
# Writing it all
# =========================================================================================

SONGS = {
    "squelch-remade": ("techno", "squelch", "Squelch, remade", squelch),
    "back-room-piano-remade": ("house", "back-room-piano", "Back room piano, remade", back_room_piano),
}

ABOUT = {
    "squelch-remade": (
        "Squelch remade: the acid line's filter in a hand at last. The same 192 bars as the full song of 2026-11-28 "
        "(INTRO 32, LINE 32, ACID 32, BREAK 16, BUILD 8, ACID 2 40, OUTRO 32), but the Acid line has the 303's "
        "accent and a soft drive, and its cutoff and resonance are turned by hand through every section (recorded "
        "with REC: never a straight line, never the same pass twice): closed in the intro, opening over LINE, wide "
        "open and back in ACID, screaming alone in the BREAK with the echo piling up, opening into a riser and a beat "
        "of silence in the BUILD, moving twice in ACID 2, closing to nothing in the OUTRO. Tuned toms (the key's "
        "root, third and fifth, low and high) in ACID and ACID 2, a clave on a loop of its own running free against "
        "the bar, a ride on the second cymbal for the peak, the techno master. A is the full song as it was."
    ),
    "back-room-piano-remade": (
        "Back room piano remade: the same 184 bars of classic piano house as the full song of 2026-11-28 (INTRO, "
        "GROOVE, PIANO, FULL, BREAK, BUILD, DROP, DROP DOWN, FULL, OUTRO), with the drums a loop of eight bars (the "
        "turnaround every eight, not every four), a tambourine in the shaker's place, the bongos playing their tune "
        "(low, high a fourth up, a slap), the organ bass's and the piano's filters opening as each comes in, the "
        "piano and the strings brought up in the BREAK with the room growing, a riser and a beat of silence into the "
        "DROP, the crash on each section's top, a ride over the drop, the strings a stack of saws breathing over "
        "sixteen bars, the house master. A is the full song as it was."
    ),
}


def for_the_page(song: dict) -> dict:
    return {**song, "audition": {"tail": TAIL}}


def write() -> None:
    (HERE / "songs").mkdir(exist_ok=True)
    items = []
    for name, (category, old, title, make) in SONGS.items():
        song = make()
        place = FACTORY / category / "songs" / name
        place.mkdir(parents=True, exist_ok=True)
        (place / "song.json").write_text(text(song))
        bars, minutes = length(song)
        about = {
            "title": title,
            "category": category,
            "verdict": "waiting",
            "made": MADE,
            "length": minutes,
            "remakes": old,
            "full": (
                f"The full song {old} remade with iterations 14 to 16's tools (iteration 14, package F, {MADE}): "
                f"written from {old}'s song.json by auditions/{BATCH}/make.py, every change one a press makes. "
                "See structure.md."
            ),
        }
        (place / "about.json").write_text(json.dumps(about, indent=2) + "\n")
        (HERE / "songs" / f"{name}.json").write_text(text(for_the_page(song)))
        # For `tools/render.sh`'s numbers track by track: the riser is the
        # engine's own and sounds in every track's solo, and a solo silences
        # the other tracks by their level, which a level lane brings back; so a
        # copy without either.
        quiet = json.loads(json.dumps(song))
        for sect in quiet["sections"]:
            sect["changes"] = [change for change in sect.get("changes", []) if change["param"] not in ("riser", "level")]
        (ROOT / ".shots" / "remade").mkdir(parents=True, exist_ok=True)
        (ROOT / ".shots" / "remade" / f"{name}-for-stats.json").write_text(text(quiet))
        old_song = json.loads((FACTORY / category / "songs" / old / "song.json").read_text())
        (HERE / "songs" / f"{name}.now.json").write_text(json.dumps(for_the_page(old_song), indent=1) + "\n")
        changes = count_changes(song)
        print(f"{name}: {bars} bars, {minutes}; changes a section: {changes}")
        for take in TAKES:
            print(f"  hand on {take['knob']} in {take['section']}, bars {take['bars'][0] + 1:g} to {take['bars'][1]:g}: "
                  f"{take['pieces']} sweeps, within {take['within'] * 100:g} % of its travel")
        TAKES.clear()
        items.append({
            "id": name,
            "kind": "song",
            "title": f"{title} ({category}, {minutes})",
            "about": ABOUT[name] + f" {bars} bars, {minutes}.",
            "audio": [f"{name}.mp3", f"{name}.now.mp3"],
            "pictures": [],
            "source": f"factory/categories/{category}/songs/{name}/song.json",
            "replaces": f"factory/categories/{category}/songs/{old}/song.json",
            "tags": [category, "factory", "full song", "remade", minutes],
            "group": "House" if category == "house" else "Techno",
        })
    batch = {
        "title": "Song factory: two full songs, remade",
        "made_by": "the song factory, iteration 14 package F",
        "date": MADE,
        "about": (
            "Two of the factory's full songs made again with what the game learned since they were pressed "
            "(iterations 14 to 16): the studio's master, a knob's line on ARRANGE and a knob turned by hand recorded "
            "into a section, a track only on a section's first bar, a beat muted, a beat of silence and a riser before "
            "a drop, loops of eight bars and loops shared between sections, the filters, the drive, the 303's accent, "
            "unison and slow LFOs on the synthesizers, drums tuned hit by hit, a second cymbal, a tambourine, a drum on "
            "a loop of its own. Each is the remake, with the old full song as A, matched in loudness to the ear. Both "
            "are in the game's list of songs, marked NEW; the old ones stay."
        ),
        "items": items,
    }
    (HERE / "batch.json").write_text(json.dumps(batch, indent=2, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    write()
