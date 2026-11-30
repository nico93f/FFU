# Back room piano, remade: the full song, finished

**Made** by iteration 14's package F (2026-11-30): the full song Back room piano (`../back-room-piano/`, pressed in the studio on 2026-11-28) made again with what the game learned in iterations 14 to 16. The song file is `song.json` beside this file, written by `auditions/2026-11-30-remade/make.py` from `../back-room-piano/song.json`; on the listening page as `auditions/2026-11-30-remade/`, with the old full song as its A side. How to read it: `factory/README.md`, "Reading a structure.md"; the genre: `../../knowledge.md`, Part 3.

| | |
|---|---|
| The loop | G dorian, 123 BPM, swing 0.25, Gm and C (the house change): the same as the full song's |
| Length | **184 bars, 5:59**, as before |
| Shape | INTRO 16, GROOVE 16, PIANO 16, FULL 16, BREAK 16, BUILD 8, DROP 32, DROP DOWN 16, FULL 16, OUTRO 32, as before |
| What is new | the drums a loop of eight bars (the turnaround every eight, not every four), a tambourine, the bongos playing their tune, a ride over the drop, the organ bass's and the piano's filters opening as they come in, the piano and the strings brought up in the break with the room growing, a riser and a beat of silence into the drop, the kick out for a beat into the last FULL, the strings a stack of saws breathing over sixteen bars, the house master |

## How it was made, and why that way

Written by a script from the old full song's file, every change one that a press makes in the studio (`auditions/2026-11-30-remade/remake.py` names the press for each helper). The old file was the game's own: every note in it was pressed in the studio on 2026-11-28, and the remake keeps every one of them, except where a line below says otherwise. Why not pressed again in a hidden window: the old sessions' tools (`auditions/2026-11-28-full-house-techno/`) know the instruments as they were before iterations 15 to 17 (one keyboard on three tracks, no SHAPE page, ARRANGE without lanes of a track's knobs, rules or beats, hands at the instruments), and teaching them the new ids is a package of its own; a script from the game's file gives the same song, and let it be made, rendered and measured a dozen times. Nobody has pressed it.

Proved in the game: `tests/test_old_songs.gd` reads the file through the game's reader (every note as the file has it) and writes it back as the game writes songs; that file renders to the same bytes as this one (`cmp` of the two WAVs). `tests/test_shared_loops.gd` reads its 70 shared loops as shared.

## The sounds

| Track | Sound | What changed, and where it is pressed |
|---|---|---|
| perc | Tambourine (the Disco kit's; SOUND on the perc voice, in the Shaker's place) | the jingles shorter for sixteenths: NOISE DECAY 0.4 to 0.2 s, SHAKE 0.14 to 0.07 s; LEVEL 0.6, PAN -0.15. Same notes and velocities as the shaker's (the "and" 100, the "a" 76, the beat 60, the "e" 44) |
| tom | Bongo | every hit tuned (TUNE): the low drum as it is (near D4), the high one a fourth up (G), a slap a fifth up (A) once every two bars: steps 3, 19 and 23 low, 10, 14, 26 and 30 high, 27 the slap. LEVEL 0.22 to 0.18 (tuned up, they rang brighter) |
| cymbal_b | House ride (the Club kit's second cymbal, CYMBAL B) | LEVEL 0.095, PAN 0.25 |
| lead | Silk pad, the strings | OSC 1's saw a stack of three (UNISON 3, DETUNE 14, WIDTH 0.8: iteration 16's package C stacks a plain wave), its filter's LFO locked to 16 bars (SYNC 16 BARS, FILTER depth 0.4 to 0.9: package B): a slow breath under the piano |
| the master | HOUSE (STARTING POINTS) | the short room (1.4 s, dark 0.5, level 0.6), echo repeats 0.4, tape drive 0.2; VOLUME 0.85 (the engine's own) |

The kick, the clap, the hats, the crash, the snare, the organ bass and the piano are as they were.

## New patterns

- **The kick and the clap a loop of eight bars** (the drum machine, LENGTH 8: the new bars copies; then the fill taken off bar 4): the ghost kick on bar 8's last step and the clap's two-hit pickup on bar 8's last two (68, 84), so the turnaround comes every eight bars (iteration 15's package A); the other drums and the synthesizers stay four-bar loops. In every section.
- **The ride** (CYMBAL B, one bar): the eighths, 58 on the beats, 94 on the offbeats. The DROP's 32 bars.

## The arrangement, and what each new tool did in it

Bars count from 1 inside a section; a lane is a line drawn on ARRANGE, "bent" with the wheel to ease in (four sweeps along its curve, as the page writes a bent line).

| # | Section | Bars | At | What is new |
|---|---|---|---|---|
| 1 | INTRO | 16 | 0:00 | the turnaround on bar 8 and 16 only (the eight-bar loop); the tambourine in the shaker's place; the bongos tuned at 13 |
| 2 | GROOVE | 16 | 0:31 | the organ bass's CUTOFF drawn from 420 Hz up to its own 1.4 kHz over bars 1 to 8, bent: the bass opens as it comes in (iteration 14's package B) |
| 3 | PIANO | 16 | 1:02 | the piano's CUTOFF drawn from 1.3 kHz up to its own 6 kHz over bars 1 to 8, bent: the comp comes in muffled and opens |
| 4 | FULL | 16 | 1:34 | the crash said once (CYMBAL, FIRST OF EVERY 16: the mutes on 5, 9 and 13 gone; iteration 14's package C) |
| 5 | BREAK | 16 | 2:05 | the piano's LEVEL drawn at 0.105 for the section (0.07 in the song: a section can make a part louder now), its REVERB send from 0.3 to 0.55 over bars 1 to 4 (the plan's "the piano's reverb up in the break", which had no press in 2026-11-28); the strings' LEVEL at 0.11 (0.08); the master's REVERB LEVEL from 0.6 to 0.78 over bars 1 to 8, back over 13 to 16 (the room growing, then giving way to the build); the tambourine and the tuned bongos back at 9 |
| 6 | BUILD | 8 | 2:36 | the snare roll as before; the piano's CUTOFF from 1.1 kHz up to 6 kHz over the eight bars, bent; the **RISER** over bars 5 to 8, HIGHS to 0.45 over the same four (0.7 before, when HIGHS was the riser's stand-in); the **whole song silent on the last beat** (BEATS, a tap on bar 8's number), the roll's last thirty-seconds with it |
| 7 | DROP | 32 | 2:52 | everything on the one; the crash on 1 and 17 said once; the ride all through |
| 8 | DROP DOWN | 16 | 3:54 | the piano teasing back at 13 with its CUTOFF from 900 Hz up to 6 kHz over the last 4 bars, bent; the kick out on the last beat (BEATS: the hiccup before the last FULL) |
| 9 | FULL | 16 | 4:25 | section 4 again |
| 10 | OUTRO | 32 | 4:57 | as before, with the eight-bar turnaround |

**Shared loops** (SHARE, iteration 15's package G): every section's drums are INTRO's loops (the eight-bar kick and clap, the hats, the tambourine, the bongos), the organ bass and the piano's comp are INTRO's wherever they play the loop's chords, the strings the same, the crash FULL's in DROP: 70 loops shared. The BREAK's piano and strings (its own chords) and the BUILD's and DROP's snare are their sections' own.

## The numbers, old and new

Rendered whole with `tools/render.sh` (a 4 s tail); per section `auditions/2026-11-30-remade/measure.py` (EBU loudness and true peak of each section's stretch, ffmpeg; the share of energy in six bands, cut with four-pole filters: rougher than the renderer's own, the same for both).

| Section | Old LUFS | New LUFS | Old peak | New peak | New bands: sub / bass / low mid / mid / high / air (%) |
|---|---|---|---|---|---|
| INTRO | -14.3 | -14.5 | -2.0 | -3.4 | 47 / 50 / 2.3 / 0.3 / 0.1 / 0.2 |
| GROOVE | -12.8 | -13.0 | -1.3 | -1.6 | 45 / 52 / 2.6 / 0.4 / 0.1 / 0.2 |
| PIANO | -12.7 | -12.8 | -2.1 | -2.2 | 44 / 52 / 3.6 / 0.5 / 0.1 / 0.2 |
| FULL | -12.6 | -12.8 | -2.2 | -3.1 | 43 / 52 / 3.8 / 0.6 / 0.1 / 0.2 |
| BREAK | -23.2 | -20.3 | -8.9 | -7.3 | 0.0 / 17 / 61 / 21 / 1.0 / 0.8 (old 0.1 / 15 / 58 / 23 / 1.6 / 1.9) |
| BUILD | -18.8 | -14.6 | -3.3 | -2.1 | 0.0 / 11 / 23 / 19 / 20 / 27 (old 0.0 / 15 / 36 / 15 / 11 / 25) |
| DROP | -12.6 | -12.7 | -1.2 | -1.2 | 44 / 51 / 3.9 / 0.6 / 0.2 / 0.3 |
| DROP DOWN | -12.7 | -12.9 | -1.9 | -2.2 | 44 / 53 / 2.9 / 0.4 / 0.1 / 0.2 |
| FULL | -12.7 | -12.8 | -1.9 | -3.2 | 44 / 52 / 3.7 / 0.6 / 0.1 / 0.2 |
| OUTRO | -13.4 | -13.6 | -2.2 | -3.0 | 45 / 51 / 2.9 / 0.4 / 0.1 / 0.2 |
| Whole | -13.2 | -13.4 | -1.2 | -1.2 | 44 / 51 / 4.0 / 0.8 / 0.3 / 0.4 (old 43 / 52 / 3.7 / 0.7 / 0.2 / 0.4) |

The renderer's own numbers for the whole: old peak 0.865, -28.6 dBA, 58.1 % under 60 Hz; new peak 0.871, -28.3 dBA, 59.0 % under 60 Hz. The genre's references (`../../knowledge.md`): the drop about -12.6 LUFS, the intro's drums alone -14, breaks 8 to 10 LU under the drop, builds -18 to -19; the mix about -28 dBA, peaks at 0.8. The break is now 7.6 LU under the drop (10.6 before: it fell out of the song); the build 1.9 LU under it (6.2 before), the riser carrying it into the silence.

**The parts to the ear** (each alone over the whole song, `tools/render.sh` on a copy without the riser and the break's level lanes; old in brackets): the kick -33.6 dBA (-33.5), the clap -34.0 (-34.1), the organ bass -38.0 (-38.2), the piano -36.9 (-37.1), the strings -39.8 (-40.2: the stack), the bongos -41.8 (-42.1), the tambourine -43.1 (the shaker -42.5), the hats -46.9 and -46.1, the ride -44.2 over the drop it plays in. The genre's: the kick about -33, the clap -33.5 to -34.5, chords -35 to -36, bass -36 to -37, a pad -39, hand drums and shaker -41 to -43, hats -45 to -48.

## What the game still could not do for it

In `../../walls.md`, "Iteration 14, package F: remaking Back room piano". The biggest is still the first of 2026-11-27: no voice and no hook (the Mouth Choir, iteration 16's package G, reached the game as this was finished: a sung hook on SYNTH 4 is the next thing to try).
