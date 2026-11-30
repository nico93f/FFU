# Iteration 16: sounds that move

A draft, written 2026-11-29 for the user to read before it starts. Iteration 15 made the synthesizer a real instrument (a piano roll, SOUNDS and SHAPE pages, sounds of one's own); this one grows what the engine can make, so the SHAPE pages and the sounds have more to give, and so loops stop playing the same way every time.

## What the user said

The focus (2026-11-29): "I want to make better sounds, better instruments, and while doing that, we can make better tutorials." The real side of the instruments: "like synthesizers with a bunch of presets and ways to make sounds, so you can make a bass, you can make keys, you can make trumpets, whatever, like a real producer just using Serum and the Ableton piano roll", "and maybe one or two more instruments like the wavetable". On the Mouth Choir design (2026-11-27): "I love it".

## Where the list comes from

What every round of sound work found the engine could not do: N4 and N6 (`docs/specs/07-night-work.md`, "What the engine could not do" and "What the engine lacked"), iteration 15's package D ("What the engine lacked" in `docs/specs/19-real-instruments-easy-inputs.md`), and the factory's walls (`factory/categories/*/walls.md`: techno's "nothing moves", the acid's accent, hand drums of one pitch, one cymbal).

## Packages

Engine packages (A to D) touch `audio/core` one after another; E is game-side and can run beside them. Each shows on the synthesizer's SHAPE page as it lands, and ends with MP3s for the user's phone.

### A. Filters and drive

- [ ] Per track: the low-pass joined by a high-pass, a band-pass and a formant filter (vowels A E I O U along one knob, the formants kept where they are as the pitch moves: choirs, vowel leads, talking basses); drive on a track, before or after the filter (growls, reeses, a dirty 303).

### B. Modulation that moves

- [ ] An LFO that starts again with every note (key sync) and has a start phase; LFOs locked to 8, 16 and 32 bars (slow pads, a filter that opens over a whole section); a vibrato that fades in.
- [ ] A second LFO and a second envelope, and a small matrix: a few sources (the LFOs, the envelopes, velocity, the key) to any knob, each with an amount (the Tank's "noodles").
- [ ] Envelopes with a delay and a hold; the filter envelope's depth by velocity; an accent that hits the filter harder and shorter (the 303's talk).

### C. Oscillators

- [ ] OSC 1's own pitch and detune, unison for the plain waves (not only the wavetable), a sub oscillator, a position that snaps to frames (chip duty flips).

### D. Drums

- [ ] A drum voice tuned per hit (congas, bongos and toms that play a tune), two cymbals at once (a ride and a crash), a tambourine among the percussion sounds.

### E. Record a knob

- [ ] Turn a knob on a synthesizer while the loop plays with REC on, and its movement is written into the section's automation (the lanes of iteration 14's package B), drawn there to edit: the hand on the filter that never moves the same way twice.

### F. A batch of new sounds

- [ ] On the listening page and the user's phone: sounds made with A to D (choirs and vowel leads, a real acid line, drive on reeses and growls, tuned hand drums, pads that move over 16 bars), each beside the nearest sound in the game now; the kept ones into SOUNDS.

### G. The Mouth Choir

- [ ] The design of 2026-11-27 (`auditions/2026-11-27-instruments/`, five alien heads that sing the chords, a VOWEL slider) built as an easy input like the others: plugged into a synthesizer, writing the chord notes and its choir sound (A's formant filter) into it.

### H. The Tank

- [ ] The deep wavetable synthesizer of the paper designs, as the place a sound is made: plugged into a synthesizer, it shapes that synthesizer's sound with big screens (the tables, the noodles of B's matrix). Possibly an iteration of its own: decided after F.

## Open, for the user

- Whether the Mouth Choir (G) and the Tank (H) belong here or in an iteration of their own.
- Whether E (recording a knob) is wanted now; it answers techno's first wall.

## Status

- 2026-11-29: drafted for the user; not started.
- 2026-11-29: the user: "Yes ... It does look good tho", and to decide such things without asking while they are away. The lead's calls on the open points: G (the Mouth Choir) stays here; H (the Tank) is decided after F; E (record a knob) stays. Package A started beside iteration 15's D2, then E and F of iteration 15 (one Opus agent each, territories apart: the engine and the SHAPE page here, the studio and the easy machines there).
