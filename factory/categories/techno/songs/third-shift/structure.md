# Third shift: the full song

**The plan** (iteration 7, package F0, 2026-11-27), **made** by package F (2026-11-28): the full song is `song.json` beside this file, the loop it was made from `loop.json`, every press `presses.json`; what changed from the plan while pressing is under "As made" at the end. How to read it: `factory/README.md`, "Reading a structure.md"; the genre: `../../knowledge.md`, Part 3.

| | |
|---|---|
| The loop | F minor, 130 BPM, straight, four bars (7.4 s), one chord (Fm) |
| Target | **216 bars, 6:39**: hypnotic techno |
| Shape | INTRO, GROOVE, MAIN, BREAK, DROP, DIP, PEAK, OUTRO |
| New material | the PEAK's drone moved to two other notes (2 notes). Everything else is the loop with mutes and sweeps: this is the genre where the arrangement is the knobs. |

## The loop, as the sections find it

Everything is **by hand**, on one chord.

- **Drums**: the Warehouse kit, the kick on every beat, the big clap on two and four, closed hats in sixteenths with accents and chance, the open hat on every offbeat, the House ride on the eighths, a clave every third sixteenth across the four bars (into the echo), a low tom answering in bars 2 and 3, and a snare roll at the end of bar 4 (the snare track carries nothing else).
- **Bass**: Rolling reese on the three sixteenths after each kick, its own one-bar filter LFO (its CUTOFF 900 Hz).
- **Keys**: Dub chord, Fm9 without its root, one stab a bar on an off-sixteenth and a second in bars 2 and 4, its filter's LFO locked to four bars (CUTOFF 350 Hz, ECHO 0.65).
- **Lead**: Drift pad, F4 and C5 held through the four bars, quiet: a drone.

The roll is in every fourth bar in the loop; below, the snare track is muted in every bar but the last of a 16 (it says where), so the roll marks a block.

## The arrangement

| # | Section | Bars | Song bars | At | What it is | Material |
|---|---|---|---|---|---|---|
| 1 | INTRO | 32 | 1-32 | 0:00 | the DJ's: kick and hats, a layer every 8 | loop |
| 2 | GROOVE | 32 | 33-64 | 0:59 | the reese rolls in, its filter opening | loop |
| 3 | MAIN | 32 | 65-96 | 1:58 | the stab, then the drone; the stab slowly brightening | loop |
| 4 | BREAK | 16 | 97-112 | 2:57 | no kick, no bass: the stab and the drone in the echo | loop |
| 5 | DROP | 32 | 113-144 | 3:27 | everything back on the one | loop |
| 6 | DIP | 8 | 145-152 | 4:26 | the kick and the bass out for four bars, a throw | loop |
| 7 | PEAK | 32 | 153-184 | 4:41 | the drone moves up: Fm turns into Db over F | **new** |
| 8 | OUTRO | 32 | 185-216 | 5:40 | the DJ's: out a layer every 8 | loop |

## The sections

**1. INTRO, 32 bars (loop).** The snare (the roll) only in bar 32. Muted throughout: tom, bass, keys, lead. Bars 1 to 8 also muted: clap, open hat, perc, cymbal (the kick and the closed hat). Bars 9 to 16: clap, perc, cymbal (+ the open hat). Bars 17 to 24: clap, cymbal (+ the clave). Bars 25 to 32: nothing more (+ the clap and the ride).

**2. GROOVE, 32 (loop).** The roll in bars 16 and 32. Muted: keys, lead (all 32); tom in bars 1 to 16. The bass's CUTOFF from 300 Hz up to its own 900 Hz over bars 1 to 16 (the reese opening), if a section's changes reach a track's knobs; if not, the bass comes in plain.

**3. MAIN, 32 (loop).** The roll in bars 16 and 32. Muted: lead in bars 1 to 16 (the drone joins at 17). The stab's CUTOFF from its own 350 Hz up to 700 Hz over bars 1 to 32 (its four-bar LFO keeps breathing on top: the stab slowly brightening). `echo_feedback` from the song's 0.45 to 0.6 over bars 17 to 32.

**4. BREAK, 16 (loop).** The roll in bar 16 only (into the drop). Muted: kick, clap, tom, bass (all sixteen); cymbal in bars 1 to 12 (the ride back for the last four). The hats, the open hat, the clave, the stab and the drone. `echo_feedback` from 0.6 to 0.75 over bars 1 to 12, then down to 0.5 over 13 to 16; `reverb_level` from 0.7 to 0.9 over bars 1 to 8 and back over 13 to 16, if the master is reached.

**5. DROP, 32 (loop).** The roll in bars 16 and 32. Nothing else muted. `echo_feedback` back to 0.45 on the one. The stab's CUTOFF held at 700 Hz.

**6. DIP, 8 (loop).** The roll in bar 8 only. Bars 1 to 4 muted: kick, bass, tom (the floor drops away: hats, ride, clave, clap, stab, drone). ECHO held over the last beat of bar 4. Bars 5 to 8: everything.

**7. PEAK, 32 (new).** The drone plays Db4 and Ab4 (below) instead of F4 and C5: over the reese's F the chord turns from F minor into D flat major over F, the one harmonic move in the song. The roll in bars 16 and 32. The stab's CUTOFF from 700 Hz to 1.4 kHz over bars 1 to 16 and back to 350 Hz over 17 to 32.

**8. OUTRO, 32 (loop).** The roll in bar 16 only. Bars 1 to 8 muted: lead (the drone gone; the stab on). Bars 9 to 16 muted: keys, lead (drums and bass). Bars 17 to 24 muted: bass, keys, lead, perc (the drums without the clave). Bars 25 to 32 muted: clap, open hat, tom, perc, cymbal, bass, keys, lead (the kick and the closed hat, as it began). The stab's CUTOFF from 700 Hz down to 300 Hz over bars 1 to 8, if reached.

## New material, to press

**The peak's drone**, on the studio keyboard (LEAD, Drift pad), with section 7 chosen: the loop's F4 and C5 taken off, then Db4 and Ab4 on step 0 of bar 1, velocity 72, LENGTH 64 (all four bars).

## Why this structure

Hypnotic techno runs seven minutes on one loop, and what moves it is layers every 8 or 16 bars and knobs turned over 32 (`../../knowledge.md`, Part 3). Third shift already had every part a long track needs (a clave sliding against the bar, chances on the hats, a stab breathing); what it could not do was change over time (wall 1, wall 2). Here the reese opens as it comes in, the stab brightens across the main section and peaks, the echo piles up in the break, the kick leaves for a dip, and the only new notes in seven minutes are two: the drone moving up a third for the peak, which a techno ear hears as the whole room lifting.

## What the game lacks for it

- Every sweep is a straight line written in advance; a hand on the knob would drift (ask package A for curves).
- The kick out for a single beat (a hiccup before the drop) needs a track's level set at a beat.
- In `../../walls.md`, under iteration 7.

## As made (package F, 2026-11-28)

Pressed in the studio from the loop loaded off the game's list (`auditions/2026-11-28-full-house-techno/sessions.py`, `third_shift`; about 420 presses in 19 seconds). The shape, the lengths, the times and the layers are the plan's: 216 bars, 6:39, the break at 2:57, the dip at 4:26, the peak at 4:41. The plan's movement is not: the reese's and the stab's CUTOFF, the master's echo feedback and reverb have no press on the ARRANGE page (walls, package F, 1 and 2). What carries the song instead:

- **INTRO and MAIN** throw their last beat into the echo.
- **The BREAK**: the FILTER closes over bars 1 to 8 and opens over 9 to 16 (the stab, the drone, the hats and the clave going down into the dark and coming back), and **the reese comes back at bar 9**, without its kick, under the opening filter: with the bass out all through the break was -26.5 LUFS, 13 LU under the drop; now -19.0, and it builds by itself into the drop. The roll's last beat is thrown.
- **The PEAK**: the drone moved to Db4 and Ab4, as planned (a major third below F4 and C5, though the plan's "Why" says up; over the reese's F it is the same chord either way), two more stabs (on the "and" of three in bars 1 and 3, so every bar has two), and the GATE over its last two bars, into the outro.
- The OUTRO is the plan's, without the stab's closing filter.
- Loudness per section (LUFS): INTRO -15.7, GROOVE -13.7, MAIN -13.4, BREAK -19.0, DROP -13.4, DIP -15.1, PEAK -13.5, OUTRO -14.4; the master peaks at 0.84.
