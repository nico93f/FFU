# Neon coast: the plan

Written before anything was pressed (2026-11-27). The formula is in `../../knowledge.md`.

## The song

Outrun at **104 BPM, straight, A minor, four bars: Am | F | C | G** (i - VI - III - VII, the genre's own progression). Kick and a big snare, sixteenth hats; the octave-pump bass; a held pad; a sixteenth arpeggio with echo. A crash on bar 1 and a tom fill at the end of bar 4 to turn the loop round.

The shipped synthwave song (`songs/synthwave.json`) is the same recipe in D minor at 110, made in code. It is very dark (centre 160 Hz, 0.5 % of its energy from 1 to 4 kHz): this one should have more air on top (the snare's tail, the hats, the arp).

## How, with the studio's instruments

| Part | Instrument | What to press | Why |
|---|---|---|---|
| Key, chords, tempo | Laptop | SCALE once (C major to C minor), KEY - three times (A minor), type the chords 1 6 3 7 (i VI III VII), FASTER four times (104) | The progression lives on the laptop; every part that follows it moves with it. Typing makes the progression four bars long and gives the empty synth tracks four bars. |
| Drums | Drum machine | Bar 1 by pads: kick on 1 and 3, snare and clap on 2 and 4, closed hat on every eighth, GHOST on and hat on every sixteenth between. LENGTH 4 (the bar is copied to all four). Then a crash on bar 1, a kick on the "and" of 3 in bars 2 and 4, toms on the last three sixteenths of bar 4. The snare's reverb send turned up. | The Bop Pot has no synthwave style, and its grooves swing or break; the drum machine writes exactly the machine beat the genre wants. |
| Bass | Studio keyboard | BASS, SOUND back to Pluck bass, note LENGTH 2, then step by step: the root on every beat of each bar (A1, F1, C2, G1), VELOCITY down three notches, the octave on every "and" (A2, F2, C3, G2). DUCK up for the pump. | The Lug has no groove of straight eighths (HOLD, BOUNCE, WALK, OFFBEAT), and recording its pads in time is a gamble at 104. The keyboard's step writing is exact. It will not follow the chords (notes by hand). |
| Pad | Chord Bar | PAD (Warm pad), HOLD, COLOUR down to PLAIN (triads) | One chord a bar, held, following the laptop. |
| Arpeggio | Crank | PLUCK until Short pluck, UP, 1/16, RANGE 1, REC, turn for five bars, REC off | The genre's sixteenth arpeggio up the chord, played on the song's grid. The Crank's chords are sevenths (R 3 5 7): Am7 Fmaj7 Cmaj7 G7, a dreamier arp than the genre's R 3 5 8; to be judged. |
| Mix | Studio keyboard, drum machine | Levels and pans after the first render | As H found, the easy instruments have no mixer. |

## What I expect to hit

- No gated reverb: the engine has one reverb for the song, its time set only at the booth; no gate on it. I will try what the drum machine's knobs allow (the reverb send, the clap's bursts and spread) and say what is missing.
- No master in the studio: the reverb's time, the echo's time and the volume stay at the empty song's.
- Toms all at one pitch: a drum's notes ignore pitch, so the fill cannot go down the toms.
- The octave-pump bass is 32 presses of step writing on the keyboard.
