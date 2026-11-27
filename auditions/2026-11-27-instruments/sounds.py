"""The sounds of the designs: short phrases written as song files and
rendered with the game's engine (tools/render.sh), the way each instrument
would play them. What an instrument decides for the player (the voicing of a
chord, a groove for BUSY, the path of the Lug's knob, an arpeggio, a roll of
the DICE) is worked out here, in plain Python, as the game would.

Song files go to songs/ in this folder (committed); the MP3s and their
spectrograms to .shots/auditions/2026-11-27-instruments/ (not committed).
"""

from __future__ import annotations

import glob
import json
import math
import os
import random
import shutil
import subprocess

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

# What each design sounds like: (file stem, what it is), in the order the page plays them.
CLIPS = {
    "chord-bar": [
        ("chord-bar-lofi", "Buttons 2, 5, 1, 6 in C major at 78: four bars WARM on HOLD, four bars LUSH, strummed, on Felt keys. A quiet beat under it."),
        ("chord-bar-house", "Buttons 1, 6, 3, 7 in A minor at 122: four bars WARM as STABS, four bars LUSH as LAZY TWO, on the deep stab, over a four-to-the-floor beat."),
    ],
    "lug": [
        ("lug-knob", "The same BOUNCE line on the lo-fi changes with the knob at SUB, ROUND, PLUCK, RUBBER and GROWL, two bars each. A beat under it."),
        ("lug-house", "A house line in A minor at 122: OFFBEAT with the knob at ROUND, then WALK with it at RUBBER, four bars each."),
    ],
    "bop-pot": [
        ("bop-pot-lofi", "LO-FI turned from BUSY 1 to 5, two bars each, FEEL on BOUNCY, the Dusty kit."),
        ("bop-pot-house", "HOUSE at BUSY 3 with FEEL going STRAIGHT, BOUNCY, LAZY, four bars each, the Club kit."),
    ],
    "plonk-bars": [
        ("plonk-bars-flip", "One tune on MARIMBA, KALIMBA, VIBES and BELL, two bars each; TWO MALLETS on for VIBES and BELL. Soft chords and a quiet beat under it."),
    ],
    "wobble-stick": [
        ("wobble-stick-womp", "WOMP held at 1/4, 1/8, 1/16 and 1/8T, two bars each, on the GRITTY table: one riff at 140, the wave itself wobbling (no filter), a sine an octave under it. A half-time beat."),
        ("wobble-stick-tables", "The same riff with WOMP at 1/8 on each of the four tables, two bars each: GLASSY, VOWEL, GRITTY, HOLLOW."),
        ("wobble-stick-push", "No WOMP: a hand rocking the stick, the wave from SMOOTH to GNARLY and back every two bars, the filter from DARK to BRIGHT and back every four, on the GRITTY table."),
    ],
    "tank": [
        ("tank-glass-keys", "Glassy lo-fi keys: the FOLD table, ENV 2 and VELO patched to the position, so each chord rings brighter at the strike. Four bars with the big POSITION knob low, four with it turned up to glass. In C major at 78."),
        ("tank-moving-bass", "A house bass whose wave moves with every note: the FM table, ENV 2 and VELO patched to the position, so every note starts brassy and rounds off, the accents more. Then LFO 2, random on sixteenths, patched in too: each note lands somewhere else. In A minor at 122."),
        ("tank-table-sweep", "A pad that sweeps the whole FOLD table, from a glassy fold down to a sine over four bars and back up over four: LFO 2 on the position, locked to the song. Three voices a note, wide."),
        ("tank-unison-lead", "A wide unison lead: six copies of a pulse, detuned and spread across the stereo field, LFO 2 narrowing and widening the pulse every half bar, a short glide. A hook in A minor at 122."),
    ],
    "squelch-16": [
        ("squelch-16-acid", "A sixteen-step line in A minor at 124 with slides and accents, the cutoff turned up every two bars over eight."),
        ("squelch-16-dice", "Three rolls of the DICE, each one bar played twice, at 124."),
    ],
    "crank": [
        ("crank-lofi", "The 'Two cups' changes cranked UP 1/8, UP-DOWN 1/16, BOUNCE 1/8T and DICE 1/16, two bars each, on the music box. Soft chords and a beat under it."),
        ("crank-house", "The house 'Top four' changes on GLASS at 1/16, UP over one octave then two, four bars each."),
    ],
}

N3_NEEDS = """\
What the Tank, the Wobble Stick and the Mouth Choir need from the wavetable engine (package N3), in order:

1. A wavetable oscillator in the synth tracks, chosen per oscillator like today's shapes, so a patch that does not use it sounds as before and a wavetable patch is a synth patch (one kind of cartridge per part).
2. Tables of our own, named, as data the engine is handed. The designs ask for at least: a glassy one, a vowel one (frames that are vowels, OO to EE: the Mouth Choir's VOWEL and the Wobble Stick's VOWEL table), a gritty one, a hollow one, and plain morphs between the basic shapes.
3. POSITION as a parameter that can be turned live and moved by modulation without clicks (morphing smoothly between frames), band-limited so high notes do not alias.
4. The position moved by an envelope and by the LFO, the LFO synced to the song (the Wobble Stick's WOMP is the LFO on the position, as deep as the stick is pushed).
5. Unison: 1 to 7 voices, detune and stereo spread.
6. For the screens: the frames of a table, once (64 frames of 128 points draws well), and each oscillator's position per sounding voice, every frame (the tank draws a line of light per voice; the porthole one). Through get_state() or a call on the binding.

Beyond N3, for the Tank later: a second wavetable oscillator per voice, a sub oscillator, warp modes (bend, sync, mirror), a third envelope and a second LFO, band and high-pass filters with drive, a modulation matrix (six sources to any knob with a depth each: the noodles), and a value per step for any knob. For the Mouth Choir: formants that move apart from the pitch (SIZE), or a formant filter.
"""

# Keys and chords --------------------------------------------------------------

MAJOR = [0, 2, 4, 5, 7, 9, 11]
MINOR = [0, 2, 3, 5, 7, 8, 10]


def scale_pitch(root: int, scale: list[int], degree: int, octave: int) -> int:
    """The pitch of a degree of the scale (0 the root, past 6 into the next octave)."""
    o, d = divmod(degree, 7)
    return 12 * (octave + 1) + root + scale[d] + 12 * o


def chord_tones(root: int, scale: list[int], degree: int, size: int) -> list[int]:
    """Pitch classes stacked in thirds from a degree: root, third, fifth, seventh, ninth."""
    return [(root + scale[(degree + 2 * k) % 7]) % 12 for k in range(size)]


def voicings(pcs: list[int], low: int, high: int) -> list[list[int]]:
    """Every close stack of these pitch classes, each inversion at each octave, inside the range."""
    out = []
    n = len(pcs)
    for inv in range(n):
        order = pcs[inv:] + pcs[:inv]
        for base in range(low - 12, high + 1):
            if base % 12 != order[0]:
                continue
            stack = [base]
            for pc in order[1:]:
                p = stack[-1] + 1
                while p % 12 != pc:
                    p += 1
                stack.append(p)
            if stack[0] >= low and stack[-1] <= high:
                out.append(stack)
    return out


def lead_voices(prev: list[int] | None, pcs: list[int], low: int, high: int) -> list[int]:
    """The Chord Bar's voice leading: the stack whose notes move least from the last chord."""
    options = voicings(pcs, low, high)
    if prev is None or len(prev) != len(pcs):
        centre = (low + high) / 2
        return min(options, key=lambda v: abs(sum(v) / len(v) - centre))
    return min(options, key=lambda v: sum(abs(a - b) for a, b in zip(sorted(v), sorted(prev))))


def colour_tones(root: int, scale: list[int], degree: int, colour: str) -> tuple[int, list[int]]:
    """(the root's pitch class, the upper structure) for a colour of the Chord Bar."""
    tones = chord_tones(root, scale, degree, 5)
    if colour == "plain":
        upper = tones[:3]
    elif colour == "warm":
        upper = tones[:4]
    elif colour == "lush":
        upper = [tones[1], tones[2], tones[3], tones[4]]  # rootless: the bass has the root
    else:  # floaty: root, ninth, fifth
        upper = [tones[0], tones[4], tones[2]]
    return tones[0], upper


# Files ------------------------------------------------------------------------

_PATCHES: dict[tuple[str, str], dict] = {}


def patch(kind: str, name: str) -> dict:
    """A patch's parameters by its name, from the game's patches/ folder."""
    key = (kind, name)
    if key not in _PATCHES:
        for path in glob.glob(os.path.join(ROOT, "patches", kind, "*.json")):
            with open(path) as f:
                data = json.load(f)
            _PATCHES[(kind, data["name"])] = data["params"]
    return dict(_PATCHES[key])


def kit(name: str) -> dict[str, tuple[str, dict]]:
    with open(os.path.join(ROOT, "kits", name.lower() + ".json")) as f:
        data = json.load(f)
    return {drum: (p, patch(drum, p)) for drum, p in data["patches"].items()}


def track(id_: str, notes, params: dict, label: str = "", length: int | None = None) -> dict:
    t = {"id": id_, "patch": label, "params": params, "notes": [list(n) for n in sorted(notes)]}
    if length:
        t["length"] = length
    return t


def drums(kit_name: str, hits: dict[str, list], levels: dict[str, float] | None = None, length: int = 16, extra: dict | None = None) -> list[dict]:
    """The drum tracks of a kit with these hits: {drum: [(step, velocity, ...), ...]}."""
    k = kit(kit_name)
    out = []
    for drum, (label, params) in k.items():
        params = dict(params)
        if levels and drum in levels:
            params["level"] = round(params["level"] * levels[drum], 3)
        if extra and drum in extra:
            params.update(extra[drum])
        notes = []
        for h in hits.get(drum, []):
            step, vel, *more = h
            notes.append([step, 60, vel, 1, *more])
        out.append(track(drum, notes, params, label, length))
    return out


def song(name: str, tempo: float, key: tuple[int, str], tracks: list[dict], swing: float = 0.0, params: dict | None = None, sections=None, length: int = 64) -> dict:
    s = {
        "format": 1,
        "name": name,
        "tempo": tempo,
        "swing": swing,
        "length": length,
        "key": {"root": key[0], "scale": key[1]},
        "params": params or {},
        "tracks": tracks,
    }
    if sections:
        s["sections"] = sections
    return s


LOFI_MASTER = {"reverb_time": 1.6, "reverb_damp": 0.6, "reverb_level": 0.6, "echo_time": 3, "echo_feedback": 0.35, "tape_wow": 0.2, "tape_flutter": 0.12, "tape_drive": 0.25, "tape_hiss": 0.08, "tape_crackle": 0.08, "cutoff": 9000}
HOUSE_MASTER = {"reverb_time": 1.4, "reverb_damp": 0.5, "reverb_level": 0.6, "echo_time": 3, "echo_feedback": 0.4}


def lofi_beat(level: float = 0.6) -> list[dict]:
    hits = {
        "kick": [(0, 110), (7, 80), (10, 100)],
        "snare": [(4, 100), (12, 104)],
        "hat": [(0, 80), (2, 50), (4, 76), (6, 48), (8, 80), (10, 50), (12, 76), (14, 56)],
    }
    return drums("Dusty", hits, {d: level for d in ("kick", "snare", "hat")})


def house_beat(level: float = 0.75, kit_name: str = "Club") -> list[dict]:
    hits = {
        "kick": [(s, 118) for s in (0, 4, 8, 12)],
        "clap": [(4, 105), (12, 105)],
        "hat": [(s, 70 if s % 4 == 2 else 40) for s in range(16)],
        "open_hat": [(s, 80) for s in (2, 6, 10, 14)],
    }
    return drums(kit_name, hits, {"kick": level, "clap": level, "hat": level * 1.6, "open_hat": level * 1.5})


def synth(name: str, **over) -> dict:
    p = patch("synth", name)
    p.update(over)
    return p


# 1. Chord Bar -----------------------------------------------------------------


def chord_part(root, scale, degrees, colour, rhythm, octave_low=52, high=76, strum=0, vel=82):
    """The notes the Chord Bar writes: a bar a chord, the root low, the upper
    voices led from chord to chord, in one of its rhythms."""
    notes = []
    prev = None
    for bar, deg in enumerate(degrees):
        rpc, upper = colour_tones(root, scale, deg, colour)
        voice = lead_voices(prev, upper, octave_low, high)
        prev = voice
        bass = 36 + (rpc - 36) % 12
        if bass < 40:
            bass += 12
        s0 = bar * 16
        hits = {
            "hold": [(0, 16)],
            "pulse": [(0, 3), (4, 3), (8, 3), (12, 3)],
            "stabs": [(2, 1), (6, 1), (10, 1), (14, 1)],
            "lazy two": [(0, 3), (6, 4)],
            "roll": [(0, 16)],
        }[rhythm]
        for i, (st, ln) in enumerate(hits):
            v = vel if i == 0 else vel - 12
            if rhythm != "stabs":
                notes.append([s0 + st, bass, v, ln])
            for k, p in enumerate(voice):
                nudge = min(50, k * strum)
                notes.append([s0 + st, p, v - 6 - 2 * k, max(1, ln - 1), 100, nudge] if nudge else [s0 + st, p, v - 6 - 2 * k, max(1, ln - 1)])
    return notes


def chord_bar_songs() -> dict[str, dict]:
    out = {}
    c_major = (0, MAJOR)
    sunday = [1, 4, 0, 5]
    felt = synth("Felt keys", level=0.3)
    warm = chord_part(*c_major, sunday, "warm", "hold", strum=8)
    lush = chord_part(*c_major, sunday, "lush", "hold", strum=16)
    out["chord-bar-lofi"] = song(
        "Chord Bar, lo-fi",
        78,
        (0, "major"),
        lofi_beat(0.55) + [track("keys", warm, felt, "Felt keys")],
        swing=0.3,
        params=LOFI_MASTER,
        sections=[{"bars": 4}, {"bars": 4, "tracks": [track("keys", lush, felt, "Felt keys")]}],
    )
    a_minor = (9, MINOR)
    top = [0, 5, 2, 6]
    stab = synth("Deep stab", level=0.34)
    stabs = chord_part(*a_minor, top, "warm", "stabs", octave_low=55, high=79, vel=96)
    lazy = chord_part(*a_minor, top, "lush", "lazy two", octave_low=55, high=79, vel=92)
    bass_notes = []
    for bar, deg in enumerate(top):
        p = scale_pitch(9, MINOR, deg, 1)
        bass_notes += [[bar * 16 + s, p, 100, 2] for s in (0, 3, 6, 10)]
    bass = synth("Round bass", level=0.3, duck=0.5)
    out["chord-bar-house"] = song(
        "Chord Bar, house",
        122,
        (9, "minor"),
        house_beat(0.7) + [track("keys", stabs, stab, "Deep stab"), track("bass", bass_notes, bass, "Round bass")],
        params=HOUSE_MASTER,
        sections=[{"bars": 4}, {"bars": 4, "tracks": [track("keys", lazy, stab, "Deep stab")]}],
    )
    return out


# 2. Lug -----------------------------------------------------------------------

HZ = {"cutoff", "lfo_rate", "chorus_rate"}
STEPPED = {"osc1_shape", "osc2_shape", "osc2_semi", "lfo_shape", "lfo_sync"}


def lug_anchors() -> list[dict]:
    sub = synth("Sub bass")
    round_ = synth("Round bass")
    pluck = synth("Pluck bass", sustain=0.15, decay=0.5, release=0.2, level=0.46)
    rubber = synth("Pluck bass", osc1_shape=2, osc2_shape=3, osc2_level=0.5, osc2_semi=0, osc2_detune=6, cutoff=420, resonance=0.58, filter_env=3.4, filter_decay=0.24, decay=0.4, sustain=0.3, release=0.12, glide=0.05, level=0.38)
    growl = synth("Reese bass", osc2_detune=26, cutoff=520, resonance=0.42, filter_env=1.6, filter_decay=0.35, fm=0.8, lfo_shape=0, lfo_sync=7, lfo_filter=0.6, level=0.36)
    return [sub, round_, pluck, rubber, growl]


def lug_knob(t: float) -> dict:
    """The Lug's one knob: every parameter of the bass moved along a path
    through five sounds. Frequencies move on a log scale, choices switch
    halfway between two points."""
    anchors = lug_anchors()
    keys = set().union(*anchors)
    pos = t * (len(anchors) - 1)
    i = min(len(anchors) - 2, int(pos))
    u = pos - i
    a, b = anchors[i], anchors[i + 1]
    out = {}
    for k in sorted(keys):
        va = a.get(k, b.get(k))
        vb = b.get(k, va)
        if k in STEPPED:
            out[k] = va if u < 0.5 else vb
        elif k in HZ and va > 0 and vb > 0:
            out[k] = round(math.exp(math.log(va) + (math.log(vb) - math.log(va)) * u), 3)
        else:
            out[k] = round(va + (vb - va) * u, 4)
    out["duck"] = 0.45
    return out


def bounce_line(root, scale, degrees, octave=1):
    """BOUNCE: eighths that jump octaves, and a step into the next chord."""
    notes = []
    for bar, deg in enumerate(degrees):
        r = scale_pitch(root, scale, deg, octave)
        nxt = scale_pitch(root, scale, degrees[(bar + 1) % len(degrees)], octave)
        fifth = scale_pitch(root, scale, deg + 4, octave)
        lead_in = nxt - 1 if nxt - 1 not in (r,) else nxt + 2
        s0 = bar * 16
        notes += [[s0, r, 110, 3], [s0 + 3, r + 12, 82, 1], [s0 + 6, r, 96, 2], [s0 + 8, fifth, 92, 2], [s0 + 11, r + 12, 80, 1], [s0 + 12, r, 100, 2], [s0 + 14, lead_in, 88, 2]]
    return notes


def lug_songs() -> dict[str, dict]:
    out = {}
    sunday = [1, 4, 0, 5]
    line = bounce_line(0, MAJOR, sunday, 2)
    keys = chord_part(0, MAJOR, sunday, "lush", "hold", octave_low=57, high=79, strum=10, vel=66)
    felt = synth("Felt keys", level=0.13)
    stops = [0.0, 0.25, 0.5, 0.75, 1.0]
    sections = [{"bars": 2, "restart": i == 0, "tracks": [track("bass", line, lug_knob(t), f"Lug at {t}")]} for i, t in enumerate(stops)]
    out["lug-knob"] = song(
        "Lug, the knob",
        82,
        (0, "major"),
        lofi_beat(0.5) + [track("keys", keys, felt, "Felt keys"), track("bass", line, lug_knob(0.0), "Lug")],
        swing=0.3,
        params=LOFI_MASTER,
        sections=sections,
    )
    top = [0, 5, 3, 6]
    offbeat, walk = [], []
    for bar, deg in enumerate(top):
        r = scale_pitch(9, MINOR, deg, 1)
        nxt = scale_pitch(9, MINOR, top[(bar + 1) % 4], 1)
        s0 = bar * 16
        offbeat += [[s0 + s, r, 104 if s == 2 else 92, 2] for s in (2, 6, 10, 14)]
        walk += [[s0, r, 110, 3], [s0 + 4, r + 12, 90, 3], [s0 + 8, scale_pitch(9, MINOR, deg + 4, 1), 96, 3], [s0 + 12, nxt + (2 if nxt < r else -1), 92, 3]]
    stab = synth("Deep stab", level=0.24)
    chords = chord_part(9, MINOR, top, "lush", "stabs", octave_low=55, high=79, vel=84)
    out["lug-house"] = song(
        "Lug, house",
        122,
        (9, "minor"),
        house_beat(0.7) + [track("keys", chords, stab, "Deep stab"), track("bass", offbeat, lug_knob(0.3), "Lug at 0.3")],
        params=HOUSE_MASTER,
        sections=[{"bars": 4}, {"bars": 4, "tracks": [track("bass", walk, lug_knob(0.7), "Lug at 0.7")]}],
    )
    return out


# 3. Bop Pot -------------------------------------------------------------------

# The book of grooves: the voices are BOOM (kick), TAK (snare, clap), TSS (hats), SHAKE (perc).
LOFI_BUSY = [
    {"kick": [(0, 112), (10, 100)], "snare": [(4, 104), (12, 106)], "hat": [(0, 76), (4, 70), (8, 76), (12, 70)]},
    {"kick": [(0, 112), (7, 82), (10, 100)], "snare": [(4, 104), (12, 106)], "hat": [(s, 80 if s % 4 == 0 else 52) for s in range(0, 16, 2)]},
    {
        "kick": [(0, 112), (7, 82), (10, 100)],
        "snare": [(4, 104), (12, 106), (15, 40)],
        "hat": [(s, 80 if s % 4 == 0 else 52) for s in range(0, 16, 2)] + [(11, 40), (15, 44)],
        "perc": [(s, 60) for s in (2, 6, 10, 14)],
    },
    {
        "kick": [(0, 112), (3, 70), (7, 84), (10, 100)],
        "snare": [(4, 104), (7, 36), (12, 106), (15, 42)],
        "hat": [(s, 82 if s % 4 == 0 else (58 if s % 2 == 0 else 38)) for s in range(16)],
        "open_hat": [(14, 70)],
        "perc": [(s, 58 if s % 2 else 44) for s in range(16)],
    },
    {
        "kick": [(0, 114), (3, 72), (7, 86), (10, 102), (13, 70)],
        "snare": [(4, 106), (6, 34), (9, 38), (12, 108), (15, 46)],
        "clap": [(12, 70)],
        "hat": [(s, 84 if s % 4 == 0 else (60 if s % 2 == 0 else 40)) for s in range(14)] + [(14, 70, 100, 0, 2)],
        "open_hat": [(6, 64)],
        "perc": [(s, 58 if s % 2 else 44) for s in range(16)],
        "tom": [(13, 74), (15, 80)],
    },
]

HOUSE_3 = {
    "kick": [(s, 118) for s in (0, 4, 8, 12)],
    "clap": [(4, 106), (12, 106)],
    "hat": [(s, 72 if s % 4 == 2 else 42) for s in range(16)],
    "open_hat": [(s, 82) for s in (2, 6, 10, 14)],
    "perc": [(s, 60 if s % 2 else 46) for s in range(16)],
}


def bop_pot_songs() -> dict[str, dict]:
    out = {}
    levels = {"kick": 0.9, "snare": 0.9, "clap": 0.8, "hat": 0.9, "open_hat": 0.8, "perc": 0.7, "tom": 0.8}
    louder = {k: v * 1.25 for k, v in levels.items()}  # drums alone: as loud to the ear as the other phrases
    sections = [{"bars": 2, "tracks": drums("Dusty", g, louder)} for g in LOFI_BUSY]
    out["bop-pot-lofi"] = song("Bop Pot, lo-fi", 84, (0, "major"), drums("Dusty", LOFI_BUSY[0], louder), swing=0.32, params=LOFI_MASTER, sections=sections, length=16)
    straight = drums("Club", HOUSE_3, levels)
    lazy_extra = {"clap": {"offset": -0.14}, "snare": {"offset": -0.14}, "open_hat": {"offset": -0.06}}
    out["bop-pot-house"] = song(
        "Bop Pot, house feel",
        122,
        (9, "minor"),
        straight,
        params=HOUSE_MASTER,
        length=16,
        sections=[
            {"bars": 4, "swing": 0.0},
            {"bars": 4, "swing": 0.33, "tracks": drums("Club", HOUSE_3, levels)},
            {"bars": 4, "swing": 0.33, "tracks": drums("Club", HOUSE_3, levels, extra=lazy_extra)},
        ],
    )
    return out


# 4. Plonk Bars ----------------------------------------------------------------

TUNE = [(0, 2, 2), (3, 4, 1), (6, 5, 2), (8, 4, 2), (10, 2, 2), (12, 1, 3), (16, 0, 2), (18, 1, 1), (20, 2, 2), (23, 4, 1), (24, 5, 3), (28, 7, 2), (30, 5, 2)]


def plonk_part(two_mallets: bool) -> list:
    notes = []
    for step, deg, ln in TUNE:
        p = scale_pitch(0, MAJOR, deg, 5)
        notes.append([step, p, 100 if step % 4 == 0 else 88, ln])
        if two_mallets:
            notes.append([step, scale_pitch(0, MAJOR, deg - 2, 5) if deg >= 2 else scale_pitch(0, MAJOR, deg + 5, 4), 80, ln])
    return notes


def plonk_songs() -> dict[str, dict]:
    sounds_ = [("Marimba", 0.26), ("Kalimba", 0.22), ("Late vibes", 0.22), ("Dub bell", 0.2)]
    pad_notes = []
    for bar, (deg, colour) in enumerate([(0, "warm"), (3, "warm")]):
        rpc, upper = colour_tones(0, MAJOR, deg, colour)
        for p in lead_voices(None, upper, 52, 67):
            pad_notes.append([bar * 16, p, 70, 16])
        pad_notes.append([bar * 16, 36 + rpc, 76, 16])
    pad = synth("Warm pad", level=0.2)
    sections = []
    for i, (name, lvl) in enumerate(sounds_):
        sections.append({"bars": 2, "tracks": [track("lead", plonk_part(i >= 2), synth(name, level=lvl), name, 32)]})
    beat = drums("Dusty", {"kick": [(0, 100), (10, 86)], "snare": [(4, 80), (12, 84)], "hat": [(s, 60 if s % 4 == 0 else 40) for s in range(0, 16, 2)]}, {"kick": 0.45, "snare": 0.4, "hat": 0.45}, length=16)
    return {
        "plonk-bars-flip": song(
            "Plonk Bars, four sounds",
            84,
            (0, "major"),
            beat + [track("keys", pad_notes, pad, "Warm pad", 32), track("lead", plonk_part(False), synth("Marimba", level=0.26), "Marimba", 32)],
            swing=0.22,
            params=LOFI_MASTER,
            length=32,
            sections=sections,
        )
    }


# 5. Wobble Stick ------------------------------------------------------------------
# Rendered with package N3's wavetable oscillator (the sounds by package N6).
# The stick left to right is the wavetable's position, down to up the
# filter's cutoff; WOMP is the position's LFO, locked to the song, as deep as
# the stick is pushed; RATE is that LFO's sync. Table and sync numbers are
# the engine's choices (tools/render.sh --describe).

WAVE = 4  # osc1_shape: the wavetable
WOBBLE_TABLES = [("GLASSY", 5, 0.05), ("VOWEL", 8, 0.0), ("GRITTY", 7, 0.05), ("HOLLOW", 12, 0.1)]  # fold, vowels, growl, comb
WOMP_RATES = [("1/4", 5), ("1/8", 7), ("1/16", 9), ("1/8T", 8)]  # in wave_lfo_sync's list


def wobble_patch(table: int, middle: float, rate: int, depth: float = 0.85, **over) -> dict:
    """The Wobble Stick on the bass: a table, the stick's middle, and WOMP."""
    p = synth(
        "Reese bass",
        osc1_shape=WAVE,
        osc1_level=0.8,
        wave_table=table,
        wave_position=middle,
        wave_lfo=depth,
        wave_lfo_shape=0,
        wave_lfo_sync=rate,
        osc2_shape=0,
        osc2_level=0.5,
        osc2_semi=-12,
        osc2_detune=0,
        cutoff=3000,
        resonance=0.1,
        filter_env=0,
        lfo_sync=0,
        lfo_filter=0,
        attack=0.005,
        decay=0.5,
        sustain=1.0,
        release=0.1,
        level=0.27,
        duck=0.3,
    )
    p.update(over)
    return p


def wobble_songs() -> dict[str, dict]:
    riff = [[0, 45, 110, 12], [12, 48, 100, 4], [16, 41, 110, 8], [24, 43, 104, 8]]  # A2 C3 F2 G2, the sine an octave under
    beat = drums(
        "Punchy",
        {"kick": [(0, 120), (19, 96)], "snare": [(8, 116), (24, 116)], "hat": [(s, 64 if s % 4 == 0 else 40) for s in range(0, 32, 2)]},
        {"kick": 0.85, "snare": 0.75, "hat": 0.7},
        length=32,
    )
    _, gritty, gritty_middle = WOBBLE_TABLES[2]
    womp = [{"bars": 2, "tracks": [track("bass", riff, wobble_patch(gritty, gritty_middle, rate), f"WOMP {name}", 32)]} for name, rate in WOMP_RATES]
    tables = [{"bars": 2, "tracks": [track("bass", riff, wobble_patch(table, middle, 7), f"{name}, WOMP 1/8", 32)]} for name, table, middle in WOBBLE_TABLES]
    # A hand on the stick: left and right every two bars, down and up every four.
    hand = wobble_patch(gritty, 0.05, 2, depth=0.9, wave_lfo_shape=1, cutoff=1400, lfo_shape=0, lfo_sync=1, lfo_filter=1.6)
    return {
        "wobble-stick-womp": song("Wobble Stick, WOMP", 140, (9, "minor"), beat + womp[0]["tracks"], params=HOUSE_MASTER, sections=womp, length=32),
        "wobble-stick-tables": song("Wobble Stick, four tables", 140, (9, "minor"), beat + tables[0]["tracks"], params=HOUSE_MASTER, sections=tables, length=32),
        "wobble-stick-push": song("Wobble Stick, by hand", 140, (9, "minor"), beat + [track("bass", riff, hand, "The stick by hand", 32)], params=HOUSE_MASTER, length=32, sections=[{"bars": 8}]),
    }


# 6. Tank ------------------------------------------------------------------------
# A Tank sound is a synth patch with the wavetable's knobs set: ENV 2 is the
# position's envelope (wave_env and its times), LFO 2 the position's LFO,
# VELO to the position is wave_vel, OSC A's UNISON, DETUNE and SPREAD are
# wave_unison, wave_detune and wave_width. Rendered with package N3's engine
# (the sounds by package N6).


def tank_songs() -> dict[str, dict]:
    out = {}
    sunday = [1, 4, 0, 5]

    def glass(position: float) -> dict:
        return synth(
            "Felt keys", osc1_shape=WAVE, wave_table=5, wave_position=position, wave_env=0.3, wave_decay=1.0,
            wave_vel=0.25, wave_unison=2, wave_detune=7, wave_width=0.5, fm=0, fm_env=0, tine=0.15, tine_semi=24,
            tine_decay=0.3, cutoff=7000, filter_key=0.2, vel_tone=0.4, decay=2.6, sustain=0.12, release=0.5,
            lfo_amp=0.08, lfo_pan=0.3, chorus=0.25, reverb=0.5, echo=0.12, level=0.2,
        )

    keys = chord_part(0, MAJOR, sunday, "warm", "lazy two", strum=8, vel=84)
    out["tank-glass-keys"] = song(
        "Tank, glass keys",
        78,
        (0, "major"),
        lofi_beat(0.5) + [track("keys", keys, glass(0.04), "Tank: glass, POSITION low")],
        swing=0.3,
        params=LOFI_MASTER,
        sections=[{"bars": 4}, {"bars": 4, "tracks": [track("keys", keys, glass(0.32), "Tank: glass, POSITION up")]}],
    )

    top = [0, 5, 3, 6]
    line = []
    for bar, deg in enumerate(top):
        r = scale_pitch(9, MINOR, deg, 1)
        nxt = scale_pitch(9, MINOR, top[(bar + 1) % 4], 1)
        s0 = bar * 16
        line += [[s0, r, 118, 2], [s0 + 3, r + 12, 78, 1], [s0 + 4, r, 100, 2], [s0 + 7, r + 12, 74, 1], [s0 + 8, r + 7, 112, 2], [s0 + 10, r, 84, 1], [s0 + 11, r + 12, 96, 1], [s0 + 12, r, 104, 2], [s0 + 14, nxt + (2 if nxt < r else -1), 90, 2]]
    moving = synth(
        "Round bass", osc1_shape=WAVE, osc1_level=0.85, wave_table=6, wave_position=0.08, wave_env=0.6, wave_decay=0.35,
        wave_vel=0.5, osc2_shape=0, osc2_level=0.45, osc2_semi=0, cutoff=2500, filter_env=0, filter_key=0.2,
        attack=0.003, decay=0.5, sustain=0.6, release=0.08, level=0.34, duck=0.45,
    )
    every_note = dict(moving, wave_lfo=0.35, wave_lfo_shape=4, wave_lfo_sync=9)
    stabs = chord_part(9, MINOR, top, "lush", "stabs", octave_low=55, high=79, vel=84)
    out["tank-moving-bass"] = song(
        "Tank, a bass that moves",
        122,
        (9, "minor"),
        house_beat(0.7) + [track("keys", stabs, synth("Deep stab", level=0.2), "Deep stab"), track("bass", line, moving, "Tank: FM table, ENV 2 and VELO")],
        params=HOUSE_MASTER,
        sections=[{"bars": 4}, {"bars": 4, "tracks": [track("bass", line, every_note, "Tank: and LFO 2, random")]}],
    )

    pad = synth(
        "Warm pad", osc1_shape=WAVE, osc1_level=0.8, wave_table=5, wave_position=0.0, wave_lfo=1.0, wave_lfo_shape=2,
        wave_lfo_sync=1, wave_unison=3, wave_detune=12, wave_width=0.9, osc2_level=0, cutoff=5000, filter_env=0,
        filter_key=0.2, attack=0.6, sustain=0.9, release=2.0, lfo_filter=0, chorus=0.35, reverb=0.5, level=0.12,
    )
    # The saw falls, so the first four bars go from the glassy end down to
    # the sine, and these four back up: the song ends at the glassy end, and
    # the LFO starting its next cycle in the tail takes it soft, not bright.
    back_up = dict(pad, wave_position=1.0, wave_lfo=-1.0)
    held = chord_part(9, MINOR, [0, 5, 2, 6], "lush", "hold", octave_low=55, high=79, vel=80)
    roots = [[bar * 16 + s, scale_pitch(9, MINOR, deg, 1), 100, 6] for bar, deg in enumerate([0, 5, 2, 6]) for s in (0, 8)]
    out["tank-table-sweep"] = song(
        "Tank, the whole table",
        122,
        (9, "minor"),
        house_beat(0.55) + [track("bass", roots, synth("Sub bass", level=0.3, duck=0.5), "Sub bass"), track("keys", held, pad, "Tank: FOLD swept down")],
        params=HOUSE_MASTER,
        sections=[{"bars": 4}, {"bars": 4, "restart": False, "tracks": [track("keys", held, back_up, "Tank: FOLD swept up")]}],
    )

    lead = synth(
        "Soft lead", osc1_shape=WAVE, osc1_level=1.0, wave_table=1, wave_position=0.25, wave_lfo=0.45, wave_lfo_shape=1,
        wave_lfo_sync=4, wave_unison=6, wave_detune=22, wave_width=1.0, osc2_shape=0, osc2_level=0.1, cutoff=4500,
        filter_env=1.0, filter_decay=0.3, filter_key=0.3, attack=0.01, decay=1.0, sustain=0.7, release=0.3,
        lfo_pitch=0.12, lfo_rate=5.5, glide=0.05, chorus=0, echo=0.3, reverb=0.35, level=0.18, duck=0.3,
    )
    hook = [
        [0, 76, 104, 3], [3, 79, 90, 2], [6, 81, 100, 4], [10, 79, 86, 2], [12, 76, 96, 4],
        [16, 77, 104, 3], [19, 76, 88, 2], [22, 72, 98, 4], [26, 74, 86, 2], [28, 76, 96, 4],
        [32, 74, 104, 3], [35, 77, 90, 2], [38, 81, 100, 4], [42, 79, 86, 2], [44, 77, 96, 4],
        [48, 76, 104, 6], [54, 74, 88, 2], [56, 71, 100, 7],
    ]
    pad_notes = []
    for bar, deg in enumerate(top):
        rpc, upper = colour_tones(9, MINOR, deg, "warm")
        pad_notes += [[bar * 16, p, 70, 16] for p in lead_voices(None, upper, 52, 67)]
    roots = [[bar * 16 + s, scale_pitch(9, MINOR, deg, 1), 100, 3] for bar, deg in enumerate(top) for s in (2, 6, 10, 14)]
    out["tank-unison-lead"] = song(
        "Tank, wide lead",
        122,
        (9, "minor"),
        house_beat(0.65)
        + [track("keys", pad_notes, synth("Warm pad", level=0.14), "Warm pad"), track("bass", roots, synth("Sub bass", level=0.3, duck=0.5), "Sub bass"), track("lead", hook, lead, "Tank: six pulses wide")],
        params=HOUSE_MASTER,
        sections=[{"bars": 4}, {"bars": 4}],
    )
    return out


# 7. Squelch 16 ------------------------------------------------------------------


def acid_notes(line, slides, accents, ups, root=9, scale=MINOR, octave=2):
    notes = []
    steps = [k for k, n in enumerate(line) if n is not None]
    for i, k in enumerate(steps):
        deg = line[k]
        p = scale_pitch(root, scale, deg, octave) + (12 if k in ups else 0)
        nxt = steps[i + 1] if i + 1 < len(steps) else steps[0] + 16
        ln = (nxt - k + 1) if k in slides else 1
        notes.append([k, p, 127 if k in accents else 88, ln])
    return notes


ACID_LINE = [0, None, 0, 4, None, 0, 6, 7, 0, None, 3, 0, 4, 5, None, 2]


def acid_patch(cutoff: float) -> dict:
    return synth(
        "Pluck bass",
        osc1_shape=2,
        osc1_level=1.0,
        osc2_level=0.0,
        cutoff=cutoff,
        resonance=0.8,
        filter_env=3.2,
        filter_attack=0.001,
        filter_decay=0.2,
        filter_sustain=0.0,
        filter_release=0.08,
        attack=0.002,
        decay=0.35,
        sustain=0.55,
        release=0.06,
        glide=0.07,
        vel_tone=0.75,
        vel_amp=0.55,
        level=0.34,
        duck=0.25,
        echo=0.12,
    )


def dice_line(rnd: random.Random):
    """The DICE: a line in key that grooves, by rules."""
    line = [None] * 16
    line[0] = 0
    for k in range(1, 16):
        if rnd.random() < (0.75 if k % 2 == 0 else 0.5):
            line[k] = rnd.choice([0, 0, 0, 2, 3, 4, 4, 6, 7])
    notes = [k for k in range(16) if line[k] is not None]
    slides = set(rnd.sample([k for k in notes if k < 15], 2))
    accents = {0} | set(rnd.sample([k for k in notes if k % 4 in (0, 3)], min(3, len([k for k in notes if k % 4 in (0, 3)]))))
    ups = set(rnd.sample(notes[1:], 1))
    return line, slides, accents, ups


def squelch_songs() -> dict[str, dict]:
    beat = drums("Club", {"kick": [(s, 118) for s in (0, 4, 8, 12)], "clap": [(4, 100), (12, 100)], "hat": [(s, 76) for s in (2, 6, 10, 14)]}, {"kick": 0.8, "clap": 0.7, "hat": 0.75})
    acid = acid_notes(ACID_LINE, {2, 6, 13}, {0, 4, 8, 12}, {7})
    cutoffs = [220, 420, 800, 1500]
    sections = [{"bars": 2, "tracks": [track("bass", acid, acid_patch(c), f"Squelch, cutoff {c}", 16)]} for c in cutoffs]
    out = {"squelch-16-acid": song("Squelch 16, acid", 124, (9, "minor"), beat + sections[0]["tracks"], params=HOUSE_MASTER, sections=sections, length=16)}
    rnd = random.Random(16)
    rolls = []
    for _ in range(3):
        line, slides, accents, ups = dice_line(rnd)
        rolls.append({"bars": 2, "tracks": [track("bass", acid_notes(line, slides, accents, ups), acid_patch(600), "Squelch, a roll of the dice", 16)]})
    out["squelch-16-dice"] = song("Squelch 16, dice", 124, (9, "minor"), beat + rolls[0]["tracks"], params=HOUSE_MASTER, sections=rolls, length=16)
    return out


# 10. Crank ----------------------------------------------------------------------

TWO_CUPS = [  # (bar, beat it starts, pitch classes low to high)
    (0, 0, [5, 9, 0, 4, 7]),  # Fmaj9
    (1, 0, [4, 8, 2, 7, 0]),  # E7#9b13
    (2, 0, [9, 0, 4, 7, 11]),  # Am9
    (3, 0, [7, 10, 2, 5, 9]),  # Gm9
    (3, 8, [0, 4, 10, 2, 9]),  # C13
]
TOP_FOUR = [(0, 0, [9, 0, 4, 7, 11]), (1, 0, [5, 9, 0, 4, 7]), (2, 0, [2, 5, 9, 0, 4]), (3, 0, [7, 11, 2, 4, 9])]


def arp(changes, shape, rate_steps, octaves, low, rnd=None, notes_per_chord=4):
    """The Crank: the chord of the moment broken into a line, in a shape, at a rate."""
    out = []
    spans = []
    for i, (bar, start, pcs) in enumerate(changes):
        s0 = bar * 16 + start
        s1 = changes[i + 1][0] * 16 + changes[i + 1][1] if i + 1 < len(changes) else 64
        spans.append((s0, s1, pcs))
    for s0, s1, pcs in spans:
        base = []
        p = low
        for pc in pcs[:notes_per_chord]:
            while p % 12 != pc:
                p += 1
            base.append(p)
            p += 1
        tones = [t + 12 * o for o in range(octaves) for t in base]
        if shape == "up":
            order = tones
        elif shape == "down":
            order = list(reversed(tones))
        elif shape == "updown":
            order = tones + list(reversed(tones[1:-1]))
        elif shape == "bounce":
            order = [x for pair in zip([tones[0]] * len(tones), tones[1:]) for x in pair]
        else:
            order = tones[:]
        k = 0
        pos = float(s0)
        while pos < s1 - 0.01:
            if shape == "dice" and k % len(order) == 0:
                rnd.shuffle(order)
            step = int(round(pos))
            nudge = int(round((pos - step) * 100))
            vel = 96 if k % 4 == 0 else 78
            n = [step, order[k % len(order)], vel, max(1, int(rate_steps * 0.9))]
            if nudge:
                n += [100, max(-50, min(50, nudge))]
            out.append(n)
            k += 1
            pos += rate_steps
    return out


def crank_songs() -> dict[str, dict]:
    rnd = random.Random(5)
    music_box = synth("Kalimba", osc2_level=0.0, fm=0.5, tine=0.7, tine_semi=24, tine_decay=0.35, decay=0.8, sustain=0.0, release=0.5, cutoff=7000, echo=0.18, reverb=0.35, level=0.24)
    shapes = [("up", 2), ("updown", 1), ("bounce", 4 / 3), ("dice", 1)]
    parts = [arp(TWO_CUPS, s, r, 2, 69, rnd) for s, r in shapes]
    chords = []
    for bar, start, pcs in TWO_CUPS:
        ln = 8 if bar == 3 else 16
        p = 52
        for pc in pcs[1:]:
            while p % 12 != pc:
                p += 1
            chords.append([bar * 16 + start, p, 64, ln])
            p += 1
        chords.append([bar * 16 + start, 36 + (pcs[0] - 36) % 12 + (12 if pcs[0] < 4 else 0), 72, ln])
    felt = synth("Felt keys", level=0.2)
    sections = [{"bars": 2, "restart": i == 0, "tracks": [track("lead", parts[i], music_box, f"Crank {s}")]} for i, (s, _) in enumerate(shapes)]
    out = {
        "crank-lofi": song(
            "Crank, lo-fi",
            80,
            (0, "major"),
            lofi_beat(0.45) + [track("keys", chords, felt, "Felt keys"), track("lead", parts[0], music_box, "Crank")],
            swing=0.25,
            params=LOFI_MASTER,
            sections=sections,
        )
    }
    glass = synth("Bright pluck", cutoff=1400, filter_env=2.4, filter_decay=0.3, decay=0.4, release=0.3, echo=0.3, reverb=0.25, level=0.24, duck=0.4)
    one = arp(TOP_FOUR, "up", 1, 1, 64)
    two = arp(TOP_FOUR, "up", 1, 2, 64)
    pad = synth("Warm pad", level=0.16)
    pad_notes = []
    for bar, _, pcs in TOP_FOUR:
        p = 50
        for pc in pcs[1:4]:
            while p % 12 != pc:
                p += 1
            pad_notes.append([bar * 16, p, 70, 16])
            p += 1
    out["crank-house"] = song(
        "Crank, house",
        122,
        (9, "minor"),
        house_beat(0.65) + [track("keys", pad_notes, pad, "Warm pad"), track("lead", one, glass, "Crank, glass")],
        params=HOUSE_MASTER,
        sections=[{"bars": 4}, {"bars": 4, "tracks": [track("lead", two, glass, "Crank, glass")]}],
    )
    return out


# Making them --------------------------------------------------------------------


def all_songs() -> dict[str, dict]:
    out = {}
    for make in (chord_bar_songs, lug_songs, bop_pot_songs, plonk_songs, wobble_songs, tank_songs, squelch_songs, crank_songs):
        out.update(make())
    return out


def write_songs(folder: str) -> None:
    os.makedirs(folder, exist_ok=True)
    for stem, data in all_songs().items():
        with open(os.path.join(folder, stem + ".json"), "w") as f:
            json.dump(data, f, indent=1)
            f.write("\n")


def render_all(songs_dir: str, out_dir: str, only: str | None = None) -> None:
    """Renders every clip with tools/render.sh and turns it into an MP3, with
    its spectrogram beside it. Prints the renderer's numbers for each."""
    os.makedirs(out_dir, exist_ok=True)
    for design, clips in CLIPS.items():
        if only and design != only:
            continue
        for stem, _ in clips:
            name = "n5-" + stem
            cmd = ["tools/render.sh", "--song", os.path.join(songs_dir, stem + ".json"), "--name", name, "--tail", "2"]
            print("==", stem, flush=True)
            subprocess.run(cmd, check=True)
            wav = os.path.join(".shots", "audio", name + ".wav")
            mp3 = os.path.join(out_dir, stem + ".mp3")
            subprocess.run(["lame", "--quiet", "-V", "2", wav, mp3], check=True)
            for extra in ("spectrogram", "waveform"):
                src = os.path.join(".shots", "audio", f"{name}.{extra}.png")
                if os.path.exists(src):
                    shutil.copy(src, os.path.join(out_dir, f"{stem}.{extra}.png"))
            print("mp3:", mp3, flush=True)
