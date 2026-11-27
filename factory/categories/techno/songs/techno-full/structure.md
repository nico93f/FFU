# Techno, full: the full song

**The plan** (iteration 7, package F0, 2026-11-27), **made** by package F (2026-11-28). It extends the shipped `songs/techno.json` (made by `tools/make_songs.py`), which stays as it is; the full song is `song.json` here, every press `presses.json`, and what changed from the plan while pressing is under "As made" at the end. How to read it: `factory/README.md`, "Reading a structure.md"; the genre: `../../knowledge.md`, Part 3.

| | |
|---|---|
| The loop | G minor, 132 BPM, straight, four bars (7.3 s), one chord (Gm). The master: echo feedback 0.5, a 2.2 s reverb. |
| Target | **224 bars, 6:47**: peak-time techno with a Detroit turn in the break |
| Shape | INTRO, GROOVE, MAIN, BREAK, BUILD, DROP, DIP, PEAK, OUTRO |
| New material | the BREAK's stabs on two new chords (5 stabs, by hand) and the BUILD's snare roll (one four-bar pattern). The rest is the loop with mutes and sweeps. |

## The loop, as the sections find it

Everything is **by hand**, on one chord; the song file has no progression (the laptop shows one bar of chord 1; set KEY to G and SCALE to minor if it shows C major, so its screens agree).

- **Drums**: the Club kit, the kick on every beat, the clap on two and four, closed hats in sixteenths (soft), the open hat on every offbeat, toms answering in bars 2 and 4, a clave figure with echo (and chance), a crash on bar 1, a snare roll over bar 4's last beat (the snare track carries nothing else).
- **Bass**: Sub bass rolling in the three sixteenths after each kick, moving off G at the end of bars 2 and 4 (CUTOFF 400 Hz).
- **Keys**: Chord stab, Bb3 D4 F4 (Gm7 without its root), on off-sixteenths, two or three a bar, a turn to C minor at the end of bar 4; into the echo (0.4); CUTOFF 900 Hz.
- **Lead**: Short pluck, a figure every three sixteenths against the four of the beat (CUTOFF 1.2 kHz).

Below, the cymbal track (the crash) is muted in every bar but those named, and the snare track (the roll) in every bar but those named.

## The arrangement

| # | Section | Bars | Song bars | At | What it is | Material |
|---|---|---|---|---|---|---|
| 1 | INTRO | 32 | 1-32 | 0:00 | the DJ's: kick and hats, a layer every 8 | loop |
| 2 | GROOVE | 32 | 33-64 | 0:58 | the sub, then the stab opening | loop |
| 3 | MAIN | 32 | 65-96 | 1:56 | the three-step pluck; the echo rising | loop |
| 4 | BREAK | 16 | 97-112 | 2:55 | no kick: the stab on Eb and F, the reverb up | **new** |
| 5 | BUILD | 8 | 113-120 | 3:24 | a roll, the highs thinning | **new** |
| 6 | DROP | 32 | 121-152 | 3:38 | everything, a crash | loop |
| 7 | DIP | 8 | 153-160 | 4:36 | the kick and the sub out for four bars, a throw | loop |
| 8 | PEAK | 32 | 161-192 | 4:51 | everything, the pluck opening and closing | loop |
| 9 | OUTRO | 32 | 193-224 | 5:49 | the DJ's: the mirror of the intro | loop |

## The sections

**1. INTRO, 32 bars (loop).** The crash on bar 1; the roll in bar 32. Muted throughout: bass, keys, lead. Bars 1 to 8 also muted: clap, open hat, tom, perc (the kick and the closed hat). Bars 9 to 16: clap, tom, perc (+ the open hat). Bars 17 to 24: clap, tom (+ the clave). Bars 25 to 32: nothing more (+ the clap and the toms).

**2. GROOVE, 32 (loop).** The roll in bars 16 and 32; the crash muted. Muted: lead (all 32); keys in bars 1 to 16. The stab's CUTOFF from 450 Hz up to its own 900 Hz over bars 17 to 32, if a section's changes reach a track's knobs.

**3. MAIN, 32 (loop).** The crash on bar 1; the roll in bars 16 and 32. Nothing muted. The pluck's CUTOFF from 600 Hz up to its own 1.2 kHz over bars 1 to 16; `echo_feedback` from 0.5 to 0.6 over bars 17 to 32.

**4. BREAK, 16 (new).** The crash and the roll muted. Bars 1 and 2 of the stab's pattern on new chords (below): Eb, then F, then the loop's Gm for bars 3 and 4. Muted: kick, clap, tom, bass (all sixteen); lead in bars 1 to 8 (the stab, the hats and the clave alone, the pluck back over 9 to 16, its G figure against the Eb and the F). `reverb_level` from 0.6 to 0.85 over bars 1 to 8, back over 13 to 16; `echo_feedback` from 0.6 to 0.7 over bars 1 to 12, back to 0.5 over 13 to 16; the stab's ECHO send from 0.4 to 0.6 at the section's start.

**5. BUILD, 8 (new).** The crash muted. The loop's stab (Gm) and pluck; the new roll (below) on the snare track. Muted: kick, bass (all eight); snare in bars 1 to 4 (the roll in 5 to 8). The pluck's CUTOFF from 1.2 to 2.4 kHz over bars 1 to 8; HIGHS from 0 to 0.5 over bars 5 to 8, let go on the drop's one.

**6. DROP, 32 (loop).** The crash on bars 1 and 17; the roll in bars 16 and 32. Nothing else muted. `echo_feedback` at 0.5.

**7. DIP, 8 (loop).** The crash muted; the roll in bar 8. Bars 1 to 4 muted: kick, bass, tom (the hats, the clap, the clave, the stab and the pluck). ECHO held over the last beat of bar 4. Bars 5 to 8: everything.

**8. PEAK, 32 (loop).** The crash on bar 1; the roll in bars 16 and 32. Nothing muted. The pluck's CUTOFF from 1.2 to 3 kHz over bars 1 to 16 and back to 1.2 kHz over 17 to 32; the stab's ECHO send from 0.4 to 0.6 over bars 1 to 16, back over 17 to 32.

**9. OUTRO, 32 (loop).** The crash and the roll muted but the roll in bar 16. Bars 1 to 8 muted: lead. Bars 9 to 16 muted: keys, lead (drums and sub). Bars 17 to 24 muted: bass, keys, lead (all the drums). Bars 25 to 32 muted: clap, open hat, tom, perc, bass, keys, lead (the kick and the closed hat).

## New material, to press

**a. The break's stabs**, on the studio keyboard (KEYS, Chord stab), with section 4 chosen: the loop's stabs in bars 1 and 2 taken off and put back on the same steps, at the same velocities, one step long, on new notes; bars 3 and 4 stay as the loop's (Gm, and the turn to C minor).

| Bar | Steps (as the loop's) | Chord | Notes |
|---|---|---|---|
| 1 | 3, 11 | Eb | Bb3 Eb4 G4 |
| 2 | 3, 9, 14 | F | C4 F4 A4 |

With the sub muted, the stabs alone say the chords: Eb major, F major, then G minor, VI VII i, the Detroit move (sad and rising at once). If the laptop is to show them, type 6 7 1 1 into the section's progression too (degrees 5 6 0 0 in G minor); nothing follows it, so this is only for the screens.

**b. The build's roll**, on the drum machine, SNARE (the Club kit's), with section 5 chosen, the loop's bar-4 roll replaced:

| Bar | Hits |
|---|---|
| 1 | quarters: 0, 4, 8, 12 at 60, 66, 72, 78 |
| 2 | eighths: 0, 2 ... 14, from 72 rising to 92 |
| 3 | sixteenths: every step, from 80 rising to 108 |
| 4 | sixteenths: every step, from 100 rising to 127, steps 8 to 15 at x2 in the REPEAT view |

## Why this structure

The shipped loop is peak-time techno in four bars: a kick, a rolling sub, a stab, a three-against-four pluck. Seven minutes of it want the DJ's 32 bars at each end, a part in every 8 or 16, the filters opening over 32 and turning round, one break and one build into the drop, a dip of four bars later on (`../../knowledge.md`, Part 3). The break is the only new harmony: two stabs a bar re-voiced to Eb and F, so the loop's G minor coming back in the build is felt as an arrival. The roll and the crash move from every four bars to the ends and tops of blocks.

## What the game lacks for it

- The stabs are by hand, so the break's chords are written into them (15 key presses) rather than following a progression.
- No riser (HIGHS stands in); the sweeps are straight lines.
- In `../../walls.md`, under iteration 7.

## As made (package F, 2026-11-28)

Pressed in the studio from the shipped song loaded off the game's list (`auditions/2026-11-28-full-house-techno/sessions.py`, `techno_full`; about 540 presses in 31 seconds). The shape, the lengths, the times and the layers are the plan's: 224 bars, 6:47, the break at 2:55, the build at 3:24, the dip at 4:36, the peak at 4:51. The pluck's CUTOFF, the stab's ECHO, the master's reverb and echo feedback have no press on the ARRANGE page (walls, package F, 1 and 2). Instead:

- **INTRO and MAIN** throw their last beat into the echo.
- **The BREAK**: the new stabs on E flat and F as planned (the loop's taken off and put back on the same steps), 6 7 1 1 typed for the screens; the ECHO held over bars 7 and 8 (the chords washed out) and thrown on 16; the clap back at 9 with the pluck. -23.3 LUFS.
- **The BUILD**: the FILTER opening over bars 1 to 4 (new), then HIGHS over 5 to 8 with the roll (the loop's four hits at the end of bar 4 turned up with the wheel). -18.2 LUFS.
- **The PEAK** differs from the DROP by the toms in every bar (4 new hits in bars 1 and 3) and the GATE over its last two bars.
- Loudness per section (LUFS): INTRO -14.2, GROOVE -12.6, MAIN -12.5, BREAK -23.3, BUILD -18.2, DROP -12.5, DIP -14.5, PEAK -12.5, OUTRO -13.3; the master peaks at 0.87.
