# Third shift (techno)

Hypnotic, rolling techno in F minor at 130: a kick on every beat, a reese bass rolling in the three sixteenths after each kick, sixteenth hats with accents, a ride, a clave whose figure is three steps long so it slides against the bar for four bars, and one dub chord stab drowned in the echo, its filter opening and closing over the loop. Made by pressing the studio's instruments only; the presses are in `presses.json`, the game's song in `song.json`.

**Verdict: waiting for the user.**

## The plan (written before pressing)

The formula (`../../knowledge.md`): kick the loudest thing, a bass rolling between the kicks and ducked, sixteenth hats with accents and an offbeat open hat or ride, a percussion figure of an odd length with echo, one stab with delay whose filter moves, and something never quite the same twice. Strand: hypnotic Berlin with a dub techno stab.

How to get each piece out of the studio:

| Piece | Instrument | How |
|---|---|---|
| Key and tempo | laptop, drum machine | Laptop: SCALE once (minor), KEY + five times (C to F). The progression stays one bar of chord 1 (Fm): techno sits on one chord. Tempo on the drum machine's TEMPO knob, 100 to 130 in one turn of the wheel. |
| Drums | drum machine | The Bop Pot has no techno style (its books are lo-fi, house, boom bap, breaks), so the beat is programmed on the drum machine, one bar first and copied to four with LENGTH, then the bars that differ. Kit: Warehouse (big clap, hard hats); the cymbal changed to House ride and the percussion to Clave on their SOUND knobs; the kick tuned down two notches, near F1, so kick and bass agree. |
| Kick | | Every beat, plain. |
| Hats | | Closed hat on twelve sixteenths (the offbeats left to the open hat, which the closed hat then chokes a sixteenth later): the "a" plain, the beat softer, the "e" softest and at 50 % chance, so the hats never play the same bar twice. |
| Open hat | | Every offbeat. |
| Ride | | Eighths: offbeats plain, beats softer. |
| Clap | | Two and four, with a little reverb. |
| Clave | | Every third sixteenth from step 3 across the four bars (3, 6, 9 ... 63): 3 against 4, so its accent walks round the bar and lines up again only at the loop. Echo on it (the engine's echo is three sixteenths on the left and six on the right: the repeats land on its own grid). |
| Fill | | Bar 4's last beat: a snare roll rising, the last two hits doubled (REPEAT x2). A low tom answering in bars 2 and 3. |
| Bass | keyboard, bass track | Rolling reese (a reese with its filter moving once a bar). F1 on the three sixteenths after each kick, the middle one harder; written by steps in bar 1, copied with LENGTH; the last beat of bar 2 drops to Ab1 and bar 4's last beat walks Eb2 C2 Ab1. Ducked hard by the kick. |
| Stab | keyboard, keys track | Dub chord: Fm9 without its root (Ab3 C4 Eb4 G4), one stab on the "a" of beat one each bar, a second one in bars 2 and 4. Its echo send is high in the sound already. The filter's LFO locked to four bars and turned up, so the stab opens and closes over the loop: the dub techno movement. |
| Atmosphere | keyboard, lead track | Drift pad, F4 and C5 held through all four bars, quiet and ducked: a drone behind it. |
| Mix | drum machine, keyboard | Levels by ear numbers against the shipped techno song: kick loudest (about -33 dBA), clap and bass a few dB under, hats and ride far under (-44 to -50), stab and drone under the bass. |

What the loop should do over four bars: the clave and the hat chances make each bar different, the stab's filter breathes over the four, the bass turns at the end of bars 2 and 4, the snare roll brings it round. It should play for ever without a seam.

## What was pressed

300 presses at four instruments, from the studio's empty song, 46 seconds scripted (`auditions/2026-11-27-factory-house-techno/sessions.py`, `third_shift`; every press as data in `presses.json`, the command that plays it in `presses.input.txt`). Steps counted from 1 here.

1. Laptop: SCALE once (C minor), KEY + five times (F minor). The progression stays one bar of chord 1, Fm.
2. Drum machine: KIT two clicks back (Warehouse), TEMPO up 30 clicks (130).
3. Bar 1 (the pattern is one bar): KICK on every beat. CLAP on two and four. OPEN HAT on every offbeat. HAT on the other twelve sixteenths: the "a" of each beat plain, the beat four clicks softer (68), the "e" seven clicks softer (44). RIDE on the eighths: the offbeats plain, the beats five clicks softer (60). Then in the CHANCE view the four "e" hats pressed twice each (50 %).
4. LENGTH, BAR 4: four bars, each a copy of bar 1.
5. PERC (the clave) on every third sixteenth across the four bars: bar 1 steps 4 7 10 13 16, bar 2 steps 3 6 9 12 15, bar 3 steps 2 5 8 11 14, bar 4 steps 1 4 7 10 13 16.
6. Bar 4: SNARE on the last four sixteenths, rising (52, 68, 84, plain), the last two pressed once in the REPEAT view (x2). TOM on the last eighth of bar 2 and the "a" of beat three in bar 3 (76).
7. CYMBAL's SOUND one on (House ride), PERC's SOUND one back (Clave), KICK's TUNE two back (about 43 Hz, near F1).
8. PERC's mix page: ECHO up 15 clicks, PAN 8 right.
9. LEVEL knobs: PERC down 12 clicks, CLAP down 5, CYMBAL down 3, TOM up 15, SNARE up 9, OPEN HAT up 8.
10. Keyboard, BASS: SOUND on 18 times (Rolling reese). By steps in bar 1: F1 on the "and" of every beat at velocity 100, then VELOCITY down four clicks (84) and F1 on the "e" and the "a" of every beat.
11. KEYS: SOUND on 17 times (Dub chord). Step 4 of bar 1: VELOCITY up to 100 and the keys Ab3 C4 Eb4 G4 (Fm9 without its root).
12. LENGTH, BAR 4: the bass and the stab copied into four bars.
13. Variations by steps. BASS: the last beat of bar 2 from F1 to Ab1; bar 4's last beat Eb2, C2, Ab1. KEYS: a second stab at 84 on step 11 of bar 2, two more on steps 12 and 15 of bar 4.
14. LEAD: SOUND back 28 times (Drift pad). Step 1 of bar 1: VELOCITY 72, LENGTH 64, the keys F4 and C5: a drone through all four bars.
15. The knobs (KNOBS < > to the page): KEYS' LFO SYNC one on (4 bars), its LFO FILTER up 12 clicks (about 1.9 octaves), its CUTOFF down 2: the stab opens and closes over the loop. BASS: LEVEL up 6, DUCK up 15 (0.7). KEYS: DUCK up 10. LEAD: LEVEL down 13, DUCK up 20.
16. PLAY.

## How it was judged

Rendered eight bars after each round with `tools/render.sh` and read as numbers (each track's level to the ear, the bands) and spectrograms, against the shipped techno song (`songs/techno.json`). Sounds were first browsed offline (six basses, six stabs, five pads in the same pattern, like flicking through presets), then everything was pressed.

- **Round 1**: the clave was -32.1 dBA and the clap -32.4, both louder to the ear than the kick (-34.0); the ride -39.4, far over a ride's place. The bass's one-bar filter LFO showed in the waveform as a swell in the middle of every bar, and its dips under each kick: kept. Shorter bass notes were tried (sustain 0.4, decay 0.15, by render override): 5 dB quieter and no more room for the kick, so the rolling sustain stays: it is the rumble.
- **Round 2**: the levels above (clave down 12 clicks, clap 5, ride 3; tom and snare up so the fills are heard).
- **Round 3**: the open hat up 8 clicks: at -47.7 dBA it was under the closed hat and the offbeat lost its drive.

| To the ear, dBA (8 bars) | Kick | Clap | Hats, open | Ride | Clave | Bass | Stab | Drone | Mix (peak) |
|---|---|---|---|---|---|---|---|---|---|
| Third shift | -34.0 | -35.4 | -45.3, -44.2 | -43.5 | -42.1 | -36.4 | -36.1 | -38.8 | -28.5 (0.79) |
| Shipped techno song | -32.8 | -35.7 | -49.3, -45.7 | (crash) | -38.0 | -40.9 | -33.8 | -36.7 (lead) | -27.9 (0.75) |

Nothing clips. Like the shipped song it is dark and heavy (74 % of the energy under 60 Hz, against 63 %: the kick is tuned down to F1 and the reese is mostly sub; under 1 % above 1 kHz). The stab's filter is seen opening over bars 1 and 2 and closing over 3 and 4, its echoes cascading on the three-sixteenth grid.

**A second take on the page** (A): the same song with a dub master the studio cannot set (echo feedback 0.62 instead of 0.45, reverb 3.2 s instead of 1.8 and darker), within 0.1 dB to the ear: what the stab would gain from a studio master.

## Honest view

The strongest of the three on paper: every element of the formula is there and each has a job, the hats' chance and the clave's polymeter make each bar different, and the stab breathes. What could be weak: the low end is a near-continuous wall of sub (the reese sustains between the kicks); on a big system that is the rumble, on small speakers the bass may vanish (its A-weighted level is fine, but 82 % of it is under 60 Hz). The drone may be too quiet to notice. Nobody has heard it.
