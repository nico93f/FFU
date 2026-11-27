# Squelch (acid techno)

Acid techno in E minor at 133: a 909-style beat, a sub holding the root under everything, and a resonant acid line written note by note with accents and slides, its filter sweeping open and shut over the four bars. A clearly different take from `third-shift` (no stab, no drone, no polymeter: the line is the whole track). Made by pressing the studio's instruments only; the presses are in `presses.json`, the game's song in `song.json`.

**Verdict: waiting for the user.**

## The plan (written before pressing)

The formula (`../../knowledge.md`, "Acid"): a sixteenth line on a resonant filter with slides (a note held into the next) and accents, rests that make the rhythm, the root, octave, minor third, fifth and flat seventh; the filter turned all the time. Under it a plain beat and a sub, so the line has the middle to itself.

| Piece | Instrument | How |
|---|---|---|
| Key and tempo | laptop, drum machine | Laptop: SCALE once (minor), KEY + four times (C to E). One bar of chord 1 (Em). TEMPO on the drum machine, up 33 (133). |
| Beat | drum machine | KIT to Club (the 909-ish one). Bar 1: kick on every beat, clap on two and four, open hat on every offbeat, closed hat on the 'e' (soft) and the 'a' (plain) of every beat: the gallop round the open hat. LENGTH 4, then a crash on the very first step and a clap pick-up at the end of bar 4. |
| The line | keyboard, lead track | Acid line (a resonant saw with a short filter envelope, glide, and its filter's LFO already locked to four bars). On the lead track, an octave down (OCTAVE -), so that E2 is under the hands. Two bars by steps: sixteenths on E2 with E3 and the minor third, fourth, fifth and seventh around it, rests on the 'e' of two and of three, accents (velocity 124, against 84) on syncopated sixteenths, and slides: a note two steps long runs into the next, which glides. Bar 2 answers bar 1 in its second half. Written with LENGTH 2, then LENGTH 4. |
| Sub | Lug | HOLD (the root held the whole bar), OCTAVE down (E1), the knob all the way to SUB, PUMP on: the sub ducks under every kick. Pressed after the keyboard's LENGTH, which sets all three synth tracks and would turn the Lug's part into notes by hand. |
| Mix | keyboard, drum machine | The line about level with the kick to the ear, the sub felt more than heard, hats under. |

What should make it play for ever: the line's filter opening and closing over four bars while the notes repeat every two, so each pass sounds different until the sweep comes round.

## What was pressed

156 presses at four instruments, from the studio's empty song, 31 seconds scripted (`auditions/2026-11-27-factory-house-techno/sessions.py`, `squelch`; every press in `presses.json`).

1. Laptop: SCALE once (C minor), KEY + four times (E minor). One bar of chord 1, Em.
2. Drum machine: KIT six clicks back (Club), TEMPO up 33 (133). Bar 1: KICK on every beat, CLAP on two and four, OPEN HAT on every offbeat, HAT on the "e" of every beat five clicks soft (60) and on the "a" plain.
3. In the CHANCE view the four soft hats pressed once each (75 %).
4. LENGTH, BAR 4. Then CYMBAL (the Crash) on the first step of bar 1, and bar 4's CLAP on its last two sixteenths (76, plain).
5. Keyboard, LEAD: SOUND on 19 times (Acid line), OCTAVE down once, LENGTH, BAR 2. By steps, two bars of sixteenths round E2 (velocity 84, one step), the accents at 124, and the slides (a note held two steps, so the next glides out of it). In the notation `!` is an accent, `~` a slide into the next note, `-` a rest, `|` half a bar:
   - Bar 1: `E2 E2 E3! E2 - E2 G2~ A2 | E2 - E3! D3~ B2 G2! E2 E3`
   - Bar 2: `E2 E2 E3! E2 - E2 G2~ A2 | G2 G2! - A2~ B2 D3!~ E3 D3`
   - Then LENGTH, BAR 4.
6. Lug: HOLD (the root, the whole bar), OCTAVE down (E1), THE KNOB forty clicks towards SUB (all the way), PUMP twice (lit at the empty song's 0.4: off, then on at its own 0.6).
7. Keyboard, the line: on LEAD, CUTOFF up 5 clicks (about 600 Hz), LFO FILTER up 5 (2 octaves: the sweep over four bars opens wider), LEVEL down 3. BASS (the Lug's sub): LEVEL down 15.
8. Drum machine: CLAP's LEVEL down 3. PLAY.

The order matters: the keyboard's LENGTH sets all three synth tracks, and a length set by hand turns a part that follows the chords into notes by hand. So the line was written (and its length set) before the Lug wrote its sub.

## How it was judged

- **Round 1**: the line at -32.0 dBA was louder to the ear than the kick (-33.9) and dark: its resonance peaked between 200 and 500 Hz nearly all the time (the Acid line sound's cutoff is 320 Hz, its four-bar LFO only 1.2 octaves). The Lug's held sub carried the most energy of every track (rms -12.4 dB, 99 % under 60 Hz): a solid wall under 120 Hz in the spectrogram.
- **Round 2** (tried first by render overrides, then pressed): the line's cutoff to about 600 Hz and its LFO to 2 octaves: the resonant peaks now reach 1 to 3 kHz while the sweep is open (bars 1 and 2 of every four) and close down after, the squelch. The line down 3 clicks, the sub down 15 clicks (-50 dBA to the ear: felt, not heard) and its duck up to 0.6 with PUMP, the clap down 3.
- **Round 3**: the soft hats at 75 % chance.

| To the ear, dBA (8 bars) | Kick | Clap | Hats, open | Sub | Line | Mix (peak) |
|---|---|---|---|---|---|---|
| Squelch | -33.9 | -35.3 | -43.5, -44.4 | -50.0 | -33.0 | -29.2 (0.76) |

Nothing clips; 69 % of the energy under 60 Hz (the sub and the kick), the line 73 % between 60 and 250 Hz.

## Honest view

The weakest of the three, probably. An acid track lives on a hand turning the cutoff, resonance and envelope while the line repeats; here the only movement is a sine LFO over four bars, the same every pass, and an accent is only a louder, brighter note (no extra snap of the filter envelope as on the real box). The line itself is idiomatic (root pedal, octave jumps, accents on off-sixteenths, two slides a bar) but it is the only voice over the beat. If it works it is because the sweep and the line's two-bar answer keep it moving. Nobody has heard it.
