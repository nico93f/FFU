# Lo-fi loop, with tape: the full song

**Pressed** (iteration 7, package F, 2026-11-28): the full song is `song.json` beside this file, the session `full_session.py` and its presses `presses.json`; how it came out is under "As pressed" at the end. The plan below is package F0's. The loop is `loop.json` (H's loop presses `loop-presses.json`): package H's lo-fi loop with the shipped lo-fi song's master (tape wow 0.35, flutter 0.2, drive 0.3, hiss 0.3, crackle 0.3; the low-pass at 6.5 kHz; reverb 1.6 s). How to read it: `factory/README.md`, "Reading a structure.md"; the genre: `../../../lofi/knowledge.md`, "Song structure".

| | |
|---|---|
| The loop | F major, 80 BPM, swing 0.45, four bars (12.0 s): Gm9, C9, Fmaj9, Dm9 (ii V I vi) |
| Target | **56 bars, 2:48** |
| Shape | NEEDLE, INTRO, VERSE, VERSE + TUNE, B, WARP, VERSE + TUNE, B, OUTRO |
| New material | the B section: another named progression (one press on the laptop) and the pot's next groove (one press on the pot). Everything else is mutes and changes. |

Where the plain lo-fi loop's plan (`../lofi-loop/structure.md`) is the one-press version, this one is the fuller song, and it leans on what this take has and that one lacks: the tape. Its hiss and crackle sound even with every track muted.

## The loop, as the sections find it

As the lo-fi loop's: the bass (the Lug), the keys (the Chord Bar, Suitcase Rhodes) and the kalimba tune (the Crank) **follow** the chords; the drums are the Bop Pot's LO-FI Ghost notes (BUSY 3), LAZY, on the Vinyl kit.

## The arrangement

| # | Section | Bars | Song bars | At | What it is | Material |
|---|---|---|---|---|---|---|
| 1 | NEEDLE | 2 | 1-2 | 0:00 | the needle on the record: hiss and crackle alone | loop |
| 2 | INTRO | 4 | 3-6 | 0:06 | the Rhodes, from the next room | loop |
| 3 | VERSE | 8 | 7-14 | 0:18 | the beat and the bass; no kalimba | loop |
| 4 | VERSE + TUNE | 8 | 15-22 | 0:42 | the loop whole | loop |
| 5 | B | 8 | 23-30 | 1:06 | I vi ii V, and the pot's Lean back | **new** |
| 6 | WARP | 4 | 31-34 | 1:30 | the record warps, the tape drags | loop |
| 7 | VERSE + TUNE | 8 | 35-42 | 1:42 | section 4 again | loop |
| 8 | B | 8 | 43-50 | 2:06 | section 5 again | new (as 5) |
| 9 | OUTRO | 6 | 51-56 | 2:30 | the beat leaves, the tape winds down, the run-out groove | loop |

## The sections

**1. NEEDLE, 2 bars.** Muted: every track. Only the master's hiss and crackle. If the sections reach the master: `tape_crackle` at 0.6 for these two bars (back to the song's 0.3 at the intro); if not, the two bars are the song's own hiss and crackle at 0.3, quieter but the same idea.

**2. INTRO, 4.** Muted: every drum, bass, lead. The Rhodes alone. LOWS from 0.7 to 0 over bars 1 to 4.

**3. VERSE, 8.** Muted: lead.

**4. VERSE + TUNE, 8.** Nothing muted.

**5. B, 8 (new).** Chords: COFFEE RINGS (R): Fmaj9, Dm9, Gm9, C9 (I vi ii V, in F: the named progression keeps the root and the major scale). The bass, the Rhodes and the kalimba follow by themselves; the kalimba's pinned tune lands on the new chords' notes. Drums: the pot's LO-FI at BUSY 2 (Lean back: the kick pushes, a shaker comes in) for this section, instead of Ghost notes. Nothing muted.

**6. WARP, 4.** Muted: every drum; bass in bars 1 and 2. If the sections reach the master: `tape_wow` from 0.35 to 0.9 over bars 1 to 3, back to 0.35 over bar 4 (the record warps and straightens); if not, LOWS from 0 to 0.4 and back over the same bars. SLOW from 0 to 0.3 over bar 4's last two beats, 0 on the next one.

**7. VERSE + TUNE, 8.** Section 4 again.

**8. B, 8.** Section 5 again.

**9. OUTRO, 6.** Bars 1 and 2: everything. Bars 3 and 4 muted: every drum. Bar 5 muted: every drum, bass, lead (the Rhodes alone); SLOW from 0 to 1 over bar 5 (the tape winding down). Bar 6 muted: every track: the run-out groove, hiss and crackle alone (`tape_crackle` up to 0.6, if the master is reached). The song ends on the bar line.

## New material, to press

**a. The B chords.** On the laptop, with section 5 chosen: R (COFFEE RINGS). Degrees 0 5 1 4 in F major.

**b. The B drums.** On the Bop Pot, with section 5 chosen: BUSY 2 (every blob). If the pot cannot keep a groove for one section only (it writes all eight drum tracks through the handover; whether that lands in the chosen section is package A's), write Lean back's two bars on the drum machine into the section instead: the pot shows it (`grooves/lofi.json`, busy 2).

## Why this structure

The tape take was the one with the game's lo-fi sound on it, and a record is a thing with a start and an end: the needle landing, the warp in the middle, the tape winding down, the run-out groove. The B section is the song's one change of chords: I vi ii V starts on I where the loop never does, so it opens like a window; one press gives the bass, the Rhodes and the kalimba new notes, and the pot's next groove gives the drums a lean. Under three minutes, flat in energy, as lo-fi is (`../../../lofi/knowledge.md`).

## What the game lacks for it

- Whether a section can move the master's tape knobs (wow, crackle) is package A's; the plan works without (LOWS stands in, and the song's own hiss and crackle carry the needle and the run-out).
- Whether the pot writes into one section.
- Both in `../../../lofi/walls.md`, under iteration 7.

## As pressed (package F, 2026-11-28)

**57 bars, 2:51**: NEEDLE 1, INTRO 4, VERSE 8, CHORUS 8, BRIDGE 8, WARP 4, CHORUS 8, BRIDGE 8, OUTRO 8. 158 presses in 23 seconds (`full_session.py`): the loop from the song list, PLAY on the laptop, the seven sections as copies of the untouched loop (NEEDLE and WARP typed), AGAIN and `]` for the repeats, the mutes and lanes, then the bridge chosen, COFFEE RINGS (R) on its chords page (the bass, the Rhodes and the kalimba follow) and BUSY 2 on the Bop Pot, which landed in the bridge only (its kick pushes on the "a" of two, the rest of the song keeps Ghost notes).

What changed from the plan, and why:

- **The needle is one bar, not two.** The tape's hiss and crackle alone measure -53 dB: two bars of it were six seconds that sounded as if nothing had started. One bar (three seconds) is a needle drop. The tape's crackle cannot be turned up for it (no section reaches the master from the studio).
- **The outro is eight bars, not six.** A scripted turn of the length's wheel is four bars a notch (Shift, for one bar a notch, is not in the tools' wheel): two bars of everything, two without drums, three of the Rhodes alone with LOWS coming IN, and one bar all muted, the run-out groove.
- **The warp is LOWS** (in over three bars, out over the fourth) and the echo thrown on its last beat: the tape's wow and SLOW cannot be pressed into a section.
- Names: VERSE + TUNE is CHORUS, B is BRIDGE.

Rendered whole: -28.6 dBA, peak 0.78 (the loop with tape: about the same). By section: NEEDLE -53 dB (hiss alone), INTRO -23, the verses, choruses and bridges -13, WARP -14, OUTRO -16; the spectrogram is the record's shape, the hiss at both ends, the warp's V in the middle.

**My verdict**: the most "record-like" of the batch and a good use of the tape this take has. The bridge is subtle (one press of chords and one of the pot: everything follows, but nothing is new to the ear except the harmony and the kick's push); it would gain from a new kalimba pinned on the Crank for it.
