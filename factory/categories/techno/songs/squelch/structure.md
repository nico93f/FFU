# Squelch: the full song

**A plan, not a song yet** (iteration 7, package F0, 2026-11-27): for package F to press. Nothing in it has been pressed or heard. The loop is `song.json` beside this file and stays as it is. How to read it: `factory/README.md`, "Reading a structure.md"; the genre: `../../knowledge.md`, Part 3 ("Acid").

| | |
|---|---|
| The loop | E minor, 133 BPM, straight, four bars (7.2 s), one chord (Em) |
| Target | **192 bars, 5:46**: acid techno |
| Shape | INTRO, LINE, ACID, BREAK, BUILD, ACID 2, OUTRO |
| New material | the BUILD's snare roll (one four-bar pattern) and ACID 2's line (a second two-bar line, 25 notes). The rest is the loop with mutes and the hand on the filter: the line's cutoff and resonance swept through every section. |

## The loop, as the sections find it

- **Drums, by hand**: the Club kit, the kick on every beat, the clap on two and four with a pickup at the end of bar 4, the closed hat on the "e" (soft, 75 % chance) and the "a" of every beat, the open hat on every offbeat, a crash on bar 1. The snare track is empty.
- **Bass, follows**: the Lug's HOLD at SUB, an octave down: E1 held, ducked under every kick (its own length is one bar).
- **Lead, by hand**: the Acid line, two bars repeated (accents, two slides a bar), CUTOFF 600 Hz, RESONANCE 0.82, its filter's LFO a sine over four bars (2 octaves).
- **Keys**: empty.

The loop's crash is on bar 1: below, the cymbal track is muted in every bar but those named.

## The arrangement

| # | Section | Bars | Song bars | At | What it is | Material |
|---|---|---|---|---|---|---|
| 1 | INTRO | 32 | 1-32 | 0:00 | the DJ's: the beat, the sub and the line closed in its last 8 | loop |
| 2 | LINE | 32 | 33-64 | 0:58 | the line opening slowly | loop |
| 3 | ACID | 32 | 65-96 | 1:55 | the filter wide open and back, the resonance climbing | loop |
| 4 | BREAK | 16 | 97-112 | 2:53 | no kick, no sub: the line alone, screaming in the echo | loop |
| 5 | BUILD | 8 | 113-120 | 3:22 | a snare roll, the line opening, thinning | **new** |
| 6 | ACID 2 | 40 | 121-160 | 3:37 | a second line, the filter moving twice | **new** |
| 7 | OUTRO | 32 | 161-192 | 4:49 | the line closing down and gone, the DJ's last 16 | loop |

## The sections

**1. INTRO, 32 bars (loop).** The crash on bar 1. Bars 1 to 8 muted: clap, open hat, bass, lead (the kick and the closed hat). Bars 9 to 16 muted: clap, bass, lead. Bars 17 to 24 muted: bass, lead (+ the clap). Bars 25 to 32: everything, the line closed: its CUTOFF from 120 to 250 Hz and its RESONANCE at 0.6 over bars 25 to 32.

**2. LINE, 32 (loop).** The crash on bar 1. Nothing muted. The line's CUTOFF from 250 to 600 Hz over bars 1 to 32; RESONANCE from 0.6 to 0.82 over the same.

**3. ACID, 32 (loop).** The crash on bars 1 and 17. The line's CUTOFF from 600 Hz to 2.5 kHz over bars 1 to 16, back to 500 Hz over 17 to 32; RESONANCE from 0.82 to 0.9 over bars 1 to 16, held; the line's ECHO send from 0 to 0.3 over bars 17 to 32.

**4. BREAK, 16 (loop).** The cymbal muted. Muted: kick, bass (all sixteen); clap in bars 1 to 12. The hats, the open hat and the line alone. RESONANCE at 0.93 (screaming); the line's CUTOFF from 400 Hz to 1.5 kHz over bars 1 to 16; its ECHO at 0.3; `echo_feedback` from the song's 0.45 to 0.65 over bars 1 to 12, back to 0.45 over 13 to 16.

**5. BUILD, 8 (new).** The cymbal muted. The new roll (below) on the snare track. Muted: kick, bass (all eight); snare in bars 1 to 4 (the roll in 5 to 8). The line's CUTOFF from 1.5 to 3 kHz over bars 1 to 8; HIGHS from 0 to 0.5 over bars 5 to 8, let go on the next one.

**6. ACID 2, 40 (new).** The crash on bars 1, 17 and 33. The line plays ACID 2's line (below). The line's CUTOFF from 3 kHz down to 800 Hz over bars 1 to 8, up to 2.5 kHz over 9 to 24, down to 400 Hz over 25 to 40; RESONANCE at 0.85; its LFO FILTER from 2 to 3 octaves at the section's start (the four-bar sweep under the hand's, wider).

**7. OUTRO, 32 (loop).** The crash on bar 1. The loop's line. Bars 1 to 16: everything, the line's CUTOFF from 2 kHz down to 120 Hz. Bars 17 to 24 muted: lead (drums and sub). Bars 25 to 32 muted: clap, open hat, bass, lead (the kick and the closed hat).

## New material, to press

**a. The build's roll**, on the drum machine, SNARE (the Club kit's), with section 5 chosen:

| Bar | Hits |
|---|---|
| 1 | quarters: 0, 4, 8, 12 at 60, 66, 72, 78 |
| 2 | eighths: 0, 2 ... 14, from 72 rising to 92 |
| 3 | sixteenths: every step, from 80 rising to 108 |
| 4 | sixteenths: every step, from 100 rising to 127, steps 8 to 15 at x2 in the REPEAT view |

**b. ACID 2's line**, on the studio keyboard (LEAD, Acid line, OCTAVE down as when it was written), with section 6 chosen, the loop's line taken off: two bars, then LENGTH 4. Written as the loop's was (`notes.md`): `!` an accent (velocity 124 against 84), `~` a slide into the next note (the note held two steps), `-` a rest, `|` half a bar. More syncopated than the loop's, the flat seventh pulling, a high slide in its answer:

- Bar 1: `E2 - E3! E2 E2 - D3~ E3 | E2 E2 - G2! A2 - B2~ D3`
- Bar 2: `E2 - E3! E2 E2 - D3~ E3 | G3! E3 D3~ B2 A2 G2! - E2`

## Why this structure

Acid is the hand on the filter: the arrangement is the cutoff and the resonance moving all the time, the line alone in the break with the resonance up, and a roll and a wide-open filter into the peak (`../../knowledge.md`, Part 3). Squelch had only a sine LFO turning the same way every four bars (its notes said so); here every section turns the cutoff its own way, on top of the LFO, so no 32 bars sound like the last. One new line for the peak gives the track its second half; the DJ's 32 bars at each end let it be mixed.

## What the game lacks for it

- The sweeps are straight lines written in advance; a real acid track is a hand that never moves the same way twice (record a knob's movement into a section: still wall 1's wish).
- The accent's extra snap of the filter envelope (wall 7).
- In `../../walls.md`, under iteration 7.
