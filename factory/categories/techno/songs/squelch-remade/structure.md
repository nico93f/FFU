# Squelch, remade: the full song with a hand on the filter

**Made** by iteration 14's package F (2026-11-30): the full song Squelch (`../squelch/`, pressed in the studio on 2026-11-28) made again with what the game learned in iterations 14 to 16. The song file is `song.json` beside this file, written by `auditions/2026-11-30-remade/make.py` from `../squelch/song.json`; on the listening page as `auditions/2026-11-30-remade/`, with the old full song as its A side. How to read it: `factory/README.md`, "Reading a structure.md"; the genre: `../../knowledge.md`, Part 3 ("Acid").

| | |
|---|---|
| The loop | E minor, 133 BPM, straight, four bars, one chord (Em): the same as the full song's |
| Length | **192 bars, 5:46**, as before |
| Shape | INTRO 32, LINE 32, ACID 32, BREAK 16, BUILD 8, ACID 2 40, OUTRO 32, as before |
| What is new | the acid line's cutoff and resonance turned by hand through every section (recorded, 9 takes), the 303's accent and a drive on the line, tuned toms, a clave on a loop of its own, a ride on the second cymbal for the peak, the techno master, a riser and a beat of silence into ACID 2, the kick out for a beat, the crashes said once |

## How it was made, and why that way

Written by a script from the old full song's file, every change one that a press or a take in the studio makes (`auditions/2026-11-30-remade/remake.py` names the press for each helper). The old file was the game's own: every note in it was pressed in the studio on 2026-11-28, and the remake keeps every one of them where it is, except where a line below says otherwise. What is new is knobs, lanes, a section's rules and three short drum patterns.

Why not pressed again in a hidden window as the old sessions were: the heart of this remake is a knob turned by hand with REC on while the section loops (iteration 16, package E), and a take is turned in real time, with the pointer held and dragged, for as long as its section plays (a minute for 32 bars); the old sessions' tools press and tap, they do not drag a knob along a curve in time with the music. The take is written as the game writes it: the hand's path noted four times a step and fitted to a line within 1 % of the knob's travel (`KnobTakes.fitted`, Douglas and Peucker), widened by doubling until it fits (here 1 % or 2 %), each piece a sweep in the section's changes. So the file is what a person's takes would leave, made from a path drawn by code: a planned arc with a slow drift and now and then a quick twist and back, never the same twice. And a script let the song be made, rendered and measured a dozen times in the time one pressed session takes. Nobody has pressed it.

Proved in the game: `tests/test_old_songs.gd` reads the file through the game's reader (`Song.from_json`, every note as the file has it) and writes it back as the game writes songs; that file renders to the same bytes as this one (`cmp` of the two WAVs). `tests/test_shared_loops.gd` reads its 47 shared loops as shared.

## The sounds

| Track | Sound | What changed, and where it is pressed |
|---|---|---|
| lead | Acid line | ACCENT 1.0, ACCENT AT 118 (SHAPE, FILTER): the loop's accents at 124 throw the filter's envelope three octaves further and fall four times as fast, the 303's bark; VEL TO TONE 0.25 (the accent does the brightening now); DRIVE 0.3, SOFT, AFTER the filter (SHAPE, DRIVE): the 303 into a pedal; LFO 1's FILTER depth 2 octaves to 0.5 (SHAPE, LFO 1): the four-bar sine that was the line's only movement is a breath under the hand now; LEVEL 0.2 to 0.22 |
| keys | Acid in the wave (the second voice, an octave up) | LEVEL 0.2 to 0.14: the line is bright by itself now, and the second voice plays only in ACID 2's second half |
| tom | Punchy tom | LEVEL 0.14, PAN 0.15, ECHO 0.12, REVERB 0.08 |
| perc | Clave (SOUND, in the Shaker's place: the track was empty) | LEVEL 0.1, PAN 0.32, ECHO 0.3 |
| cymbal_b | House ride (the Club kit's second cymbal, CYMBAL B) | LEVEL 0.085, PAN -0.25 |
| the master | TECHNO (STARTING POINTS) | the long dark room (3.2 s, dark 0.7, level 0.8), echo repeats 0.62, tape drive 0.3; VOLUME 0.85 (the engine's own) |

The kick, the clap, the hats, the crash, the snare's roll and the Lug's sub are as they were.

## New patterns

- **The toms** (the drum machine, TOM, a four-bar loop), each hit tuned on the TUNE pads: Punchy tom is A2 as it is; the low tom on E3 (7 up), answered on B3 (14 up), G3 (10), A3 (12) and a C4 (15) at the end of the fourth bar, all off the kick's beats. In ACID's second half and all of ACID 2.

  | Bar | Hits (step: note, velocity) |
  |---|---|
  | 1 | 2: E3 94, 6: B3 82, 10: E3 94, 13: G3 82 |
  | 2 | 2: E3 94, 6: B3 82, 10: E3 94, 13: A3 106, 14: B3 82 |
  | 3 | as bar 1 |
  | 4 | 2: E3 94, 5: G3 82, 6: B3 82, 9: E3 94, 11: B3 82, 13: A3 106, 15: C4 118 |

- **The clave** (PERC, LENGTH then the sixth pad of its row: a loop of six steps of its own): 0 at 100, 3 at 70. Every third sixteenth, loud and soft by turns, running free against the bar (in step with the kick again only every three bars) from LINE's bar 17 to the OUTRO's bar 24.
- **The ride** (CYMBAL B, one bar): the eighths, 70 on the beats and 106 on the offbeats. ACID 2's bars 17 to 40.

## The arrangement, and what each new tool did in it

Bars count from 1 inside a section. A hand is a take with REC on (SHAPE's CUTOFF or RESO turned while the section loops); a lane is a line drawn on ARRANGE.

| # | Section | Bars | At | What is new |
|---|---|---|---|---|
| 1 | INTRO | 32 | 0:00 | The crash said once (CYMBAL, FIRST BAR: the mutes on 5, 9 ... 29 gone). The line comes in at 25 closed, a hand easing its CUTOFF from 115 to 270 Hz (5 sweeps), RESO held at 0.62. The kick out on the last beat (BEATS: a hiccup into LINE). |
| 2 | LINE | 32 | 0:58 | A hand on the CUTOFF opening from 270 to 700 Hz with its drift and twists (28 sweeps, within 1 %), a hand on RESO from 0.62 to 0.82 (8). The clave in at bar 17. HIGHS over the last 4 bars, to 0.5 (0.7 before). |
| 3 | ACID | 32 | 1:55 | The filter wide open and back by hand: the CUTOFF from 700 Hz up to 3.4 kHz by bar 15, easing in, then down to 520 Hz by the end (21 sweeps, within 2 %); RESO from 0.82 to 0.9 (2). The line's ECHO send drawn from 0 to 0.3 over bars 17 to 32. The crash on 1 and 17 said once (FIRST OF EVERY 16). The tuned toms in at 17. The second acid voice and the master FILTER closing into the break, the old stand-ins for a hand, gone. |
| 4 | BREAK | 16 | 2:53 | No kick, no sub, the line alone with the hats and the clave, screaming: RESO held at 0.93, its CUTOFF by hand from 380 Hz (talking) up to 2.2 kHz at bar 12 and back to 1.4 kHz (16 sweeps); its ECHO send at 0.3; the master's ECHO REPEATS drawn from 0.62 to 0.8 over 12 bars (the echo piling up) and back over the last 4, with the ECHO thrown at bar 13 as before. The old master FILTER sweep, the stand-in, gone. |
| 5 | BUILD | 8 | 3:22 | The snare roll as before; the line's CUTOFF by hand from 1.4 to 4.2 kHz, easing in; RESO 0.93 to 0.9 and its ECHO from 0.3 down to 0.08 (lanes); the **RISER** over bars 5 to 8 and HIGHS to 0.35 (0.7 before, when HIGHS was the riser's stand-in); the **whole song silent on the last beat** (BEATS, a tap on bar 8's number). |
| 6 | ACID 2 | 40 | 3:37 | The second line, as before. A hand on the CUTOFF: from 3.2 kHz down to 850 Hz by bar 8, up to 3 kHz by bar 24 easing in, down to 430 Hz by the end (28 sweeps, within 2 %); RESO 0.86; LFO 1's FILTER depth to 1.5 for the section (the plan's "wider"); the ECHO send from 0 to 0.25 over the last 8. The crash on 1, 17 and 33 said once. The ride and the second acid voice in at 17. The tuned toms all through. The old FILTER dip over 13 to 16 and the throw on the last beat kept. |
| 7 | OUTRO | 32 | 4:49 | The line closing by hand from 2.1 kHz to 110 Hz over 16 bars (13 sweeps), then gone as before; the clave out at 25 with the clap, the open hat and the sub; the crash said once. The old master FILTER close, a stand-in, gone. |

**Shared loops** (SHARE, iteration 15's package G): every section's kick, clap, hats, crash and sub are INTRO's loop, the acid line is INTRO's in LINE, ACID, BREAK, BUILD and OUTRO, the clave LINE's, the toms ACID's: 47 loops shared, so an edit of the line in any of them is an edit of it everywhere (the file says `"shares"`, the notes written in full as well). ACID's line and sub, which the old LENGTH presses had made two-bar and one-bar copies, are the loop's again.

## The numbers, old and new

Rendered whole with `tools/render.sh` (a 4 s tail); per section `auditions/2026-11-30-remade/measure.py` (EBU loudness and true peak of each section's stretch, ffmpeg; the share of energy in six bands, cut with four-pole filters: rougher than the renderer's own, the same for both).

| Section | Old LUFS | New LUFS | Old peak | New peak | New bands: sub / bass / low mid / mid / high / air (%) |
|---|---|---|---|---|---|
| INTRO | -14.9 | -15.0 | -2.4 | -4.4 | 53 / 44 / 1.9 / 0.2 / 0.1 / 0.5 |
| LINE | -14.0 | -14.0 | -1.6 | -1.9 | 61 / 36 / 2.5 / 0.4 / 0.1 / 0.4 |
| ACID | -13.7 | -13.9 | -2.5 | -2.3 | 62 / 35 / 2.7 / 0.6 / 0.1 / 0.3 |
| BREAK | -22.1 | -20.5 | -6.7 | -6.0 | 1.6 / 58 / 27 / 8.8 / 0.9 / 3.7 (old 1.9 / 71 / 21 / 4.0 / 0.5 / 1.6) |
| BUILD | -17.9 | -15.2 | -4.1 | -2.8 | 0.7 / 33 / 14 / 17 / 15 / 20 (old 0.8 / 41 / 23 / 9.7 / 7.0 / 18) |
| ACID 2 | -13.8 | -13.9 | -2.4 | -2.4 | 62 / 34 / 2.8 / 0.7 / 0.1 / 0.3 |
| OUTRO | -14.3 | -14.4 | -1.7 | -2.2 | 60 / 37 / 1.9 / 0.4 / 0.1 / 0.3 |
| Whole | -14.5 | -14.5 | -1.6 | -1.9 | 59 / 36 / 2.8 / 0.8 / 0.3 / 0.6 (old 56 / 40 / 3.2 / 0.7 / 0.1 / 0.5) |

The renderer's own numbers for the whole: old peak 0.830, -29.3 dBA, crest 12.5 dB, 66.9 % under 60 Hz; new peak 0.799, -29.3 dBA, crest 12.1 dB, 69.8 % under 60 Hz. The genre's references (`../../knowledge.md`): drops -12.5 to -13.7 LUFS, intros -14 to -15.7, breaks -19 to -24, builds -18; the mix about -28.5 dBA, 69 to 74 % under 60 Hz. The remake sits there: its break 1.6 LU fuller (the line's resonance and the echo, the clave), its build 2.7 LU louder (the riser).

**The parts to the ear** (each alone, `tools/render.sh` on a copy without the riser; a part that plays in only some sections is given over the bars it plays): the kick -34.4 dBA, the clap -35.2, the acid line -34.3 (old -34.2), the hats -42.8 and -43.9, the clave -42.2, the toms -40.3, the ride -43.2, the second acid voice -35.3 (old -33). The genre's: the kick about -34, the acid line -33 to -37, clave, ride and hats -42 to -47.

**The hand, bar by bar.** The acid line rendered alone (`--solo lead`), its share of energy over 1 kHz each bar (`auditions/2026-11-30-remade/bars.py`). The old line was one pass of its four-bar LFO from bar 25 to bar 176, 38 times the same: 4.9, 4.0, 0.9, 0.7 % and round again (the break's master filter aside). The remake's moves with the sections:

| Where | Old | New |
|---|---|---|
| INTRO, bars 25 to 32 (the line in) | 4.9 / 4.0 / 0.9 / 0.7, twice | 0.2 to 0.3 (closed) |
| LINE, bars 1, 16, 32 | the cycle | 0.5, 0.7, 1.5 |
| ACID, bars 1, 13, 16, 24, 32 | the cycle | 2.2, 5.8, 6.0, 4.2, 1.0 |
| BREAK, bars 1, 8, 13, 16 | 0.1 to 5.2, the master filter | 1.3, 2.1, 7.7, 6.3 |
| BUILD, bars 1 to 8 | the cycle | 5.2 to 8.1 |
| ACID 2, bars 8, 26, 40 | the cycle | 1.5, 5.1, 0.5 |
| OUTRO, bars 1, 8, 16 | the cycle | 3.7, 0.7, 0.2 |

The line's own level to the ear, alone over the whole song: -34.2 dBA old, -34.3 new.

## What the game still could not do for it

In `../../walls.md`, "Iteration 14, package F: remaking Squelch". The biggest: a mouse is one hand, and the 303 is played with two on four knobs at once; and a section holds 64 changes, which a hand over 40 bars fills by half.
