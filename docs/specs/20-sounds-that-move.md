# Iteration 16: sounds that move

A draft, written 2026-11-29 for the user to read before it starts. Iteration 15 made the synthesizer a real instrument (a piano roll, SOUNDS and SHAPE pages, sounds of one's own); this one grows what the engine can make, so the SHAPE pages and the sounds have more to give, and so loops stop playing the same way every time.

## What the user said

The focus (2026-11-29): "I want to make better sounds, better instruments, and while doing that, we can make better tutorials." The real side of the instruments: "like synthesizers with a bunch of presets and ways to make sounds, so you can make a bass, you can make keys, you can make trumpets, whatever, like a real producer just using Serum and the Ableton piano roll", "and maybe one or two more instruments like the wavetable". On the Mouth Choir design (2026-11-27): "I love it".

## Where the list comes from

What every round of sound work found the engine could not do: N4 and N6 (`docs/specs/07-night-work.md`, "What the engine could not do" and "What the engine lacked"), iteration 15's package D ("What the engine lacked" in `docs/specs/19-real-instruments-easy-inputs.md`), and the factory's walls (`factory/categories/*/walls.md`: techno's "nothing moves", the acid's accent, hand drums of one pitch, one cymbal).

## Packages

Engine packages (A to D) touch `audio/core` one after another; E is game-side and can run beside them. Each shows on the synthesizer's SHAPE page as it lands, and ends with MP3s for the user's phone.

### A. Filters and drive

- [x] Per track: the low-pass joined by a high-pass, a band-pass and a formant filter (vowels A E I O U along one knob, the formants kept where they are as the pitch moves: choirs, vowel leads, talking basses); drive on a track, before or after the filter (growls, reeses, a dirty 303).

#### As built by package A

**At a synthesizer's SHAPE page (I), the FILTER section has a row of buttons over its curve, LOW HIGH BAND NOTCH VOWEL: a click and the sound goes through that filter at once, its curve drawn as the engine works it out. On VOWEL the cutoff's knob is called VOWEL and says which (A, A E, E ...), and dragging it, or the curve across, the voice says ah, eh, ee, oh, oo whatever note is played. DRIVE is a section beside it: SOFT HARD FOLD over a picture of the curve, a DRIVE knob that makes a bass growl without its level jumping, and WHERE, before or after the filter.**

**The parameters** (every synth track; `audio/core/src/params.rs`, read by `synth.rs`):

| Name | Values | What it does |
|---|---|---|
| `filter_type` TYPE | low pass (default), high pass, band pass, notch, vowel | The kind of filter. The low pass at 12 dB is the synth as it always was, to the bit. |
| `filter_slope` SLOPE | 12 dB (default), 24 dB | How steep the low, high and band pass and the notch are. The vowel filter has none. |
| `drive` DRIVE | 0 (default) to 1 | How hard each voice is pushed into a curve: 0 leaves it alone (the drive is not run at all); above, a gain into the curve from -12 dB (all but clean) to +30 dB (+22 for the fold), evenly in dB along the knob, the level brought back after it. |
| `drive_shape` SHAPE | soft (default), hard, fold | The curve: x / sqrt(1 + x^2), a smooth saturation; clipped at 1, buzzier; sin x, the wave folded back over the top (once from about the middle of the knob on a sine of 0.7, five times at its top). |
| `drive_place` WHERE | before filter, after filter (default) | Before the filter the filter tames the drive's harmonics (warmer, thicker); after it the drive adds them over the filtered sound (growl, grit, a resonance that screams). |

On the **vowel filter** the knobs mean: `cutoff` is the vowel, A at its foot (30 Hz) to U at its top (18 kHz), evenly along the knob's travel, a vowel every 2.31 octaves (A 30 Hz, E 148, I 735, O 3640, U 18000 as numbers in a song file); the filter's envelope, the LFO's TO FILTER and VEL TO TONE move the vowel by their octaves as they move a cutoff (a "ya" is an envelope of two vowels; a talking bass an envelope of three or four); `resonance` makes the formants narrower (their widths times 4 to the power of 0.4 less the resonance: at the default 0.1 half as wide again as a man's, at 0.4 a man's, at 1 under half), louder in the middle; `filter_key` moves the formants with the note (at 0, the default, they stay where a voice's are whatever note is played: that is what keeps a vowel a vowel; at 1 they go up an octave with the note, like a sampled voice played higher).

**The DSP, and where each piece came from** (no code taken from anywhere; every source a textbook or a published paper):
- Every filter is the state variable filter the synth already had (`filter.rs`: Zavalishin's trapezoidal form, "The Art of VA Filter Design"). 12 dB: one, its low, high or band output, or the input less the band (the notch). 24 dB: two in a row, for the low and high pass a fourth-order Butterworth split into its two second-order halves (Q 0.54 and 1.31, the textbook pole pairs), the second half carrying the resonance (to Q 10, +15 dB at the cutoff at full resonance, against +20 for the 12 dB one); for the band pass and the notch the same filter twice. `voice_filter.rs`.
- The vowel filter is four band passes side by side, one a formant, each as loud as the vowel has it, their signs by turns as in Klatt's parallel synthesizer (D. H. Klatt, JASA 1980), so that neighbours add between their peaks and fall away under the first and over the last as a throat does (all of one sign cut deep notches between them, which a voice has not got). The formants and their levels are Peterson and Barney's men's averages (JASA 1952): A their /ɑ/ (730, 1090, 2440 Hz), I their /i/ (270, 2290, 3010), U their /u/ (300, 870, 2240); E and O, which English says only as glides, halfway between their /ɛ/ and /ɪ/ and their /ɔ/ and /ʊ/ (460, 1915, 2515 and 505, 930, 2325). Their levels are a voice's, whose source falls 6 dB an octave out of the mouth as a saw does, so the gains are their levels with that fall taken back out: a saw through the filter comes out about as a voice's spectrum. A fourth formant (3300 to 3550 Hz, 3 dB under the third) and the widths (80, 90, 120, 180 Hz) are typical values put in by hand. Between two vowels every formant's place, width and level go the share of the way.
- Drive is per voice (a chord stays clean: no note distorts another), after the oscillators and before the amp envelope (a note keeps its grit as it fades). It runs at twice the sample rate: each sample goes up through a half-band low pass (the ideal half-band, a sinc, cut to 35 taps by a Kaiser window of beta 6.76, 70 dB down, textbook), is bent, and comes back down through the same filter; every other tap of a half-band filter is zero, so nine multiplications each way. The curve is bent by its antiderivative: the output is the curve's average between one input and the next, (F(b) - F(a)) / (b - a), first-order antiderivative anti-aliasing (Parker, Zavalishin and Le Bivic, "Reducing the aliasing of nonlinear waveshaping using continuous-time convolution", DAFx 2016), in double precision. The level is brought back by the curve's RMS on a sine of 0.7, added up over a quarter cycle for each setting (24 points, once a block). The gains glide over 10 ms as the knob turns. `drive.rs`.

**Measured** (`audio/core/tests/filters.rs`, through the engine and the response a screen draws):
- A high pass with no resonance at its cutoff: 12 dB -5.9 dB (two poles together: -6), 24 dB -2.9 (a Butterworth: -3); two octaves under it -24.5 and -48.2 dB. The band pass at its cutoff 0.0 dB, two octaves away -11.3 (12 dB) and -22.7 (24 dB); the notch at its cutoff -115 dB. What the SHAPE page draws is what is heard, within 0.3 dB, for every type and slope at three settings.
- The vowel filter's response peaks within 5% of the first two formants of A, I and U; a saw at C2, C3 and C4 through A, I and U has its loudest harmonic by the vowel's first or second formant every time (never the note's own, a saw's loudest); with full key tracking the same harmonic stays the loudest an octave up. A saw through the vowels is from 9.9 dB under (C2 on A) to 6.4 dB over (C5 on O) a low pass at 1.5 kHz by its RMS (low notes quieter, the formants taking their low harmonics away; high notes louder).
- Drive keeps the level: a saw bass (A1) through a low pass at 600 Hz, at drive 0.25 to 1, every shape, before and after: -1.6 to +0.1 dB RMS against no drive; the harmonics over 2 kHz come back 22 dB. Its aliases, a sine of 0.7 driven all the way: under 16 kHz, soft -88 dB at A4 (-51 bent plainly at the sample rate), -71 at C6 (-31), -55 at C7 (-23); hard -72 at A4 (-42), -64 at C6 (-27), -51 at C7 (-20); the fold -89 to -90 (a sine of a sine has few harmonics). Over 16 kHz what is left lands in the top octave, -36 to -45 dB in all for C6 and C7 (the half-band filter's slope). The batch's driven sounds on a linear spectrogram at a low master volume show no line going the wrong way. A quiet sine through the drive at its foot comes out as it went in, 17.25 samples late.
- Every old song, patch and cartridge is the same to the byte: every song file in `songs/`, `factory/`, `tests/data/` and the auditions' songs, and every synth patch on the keys and on the bass, 398 renders, before (the base commit's renderer and patches) and after (`.shots/same/render_all.sh` and `compare.sh` in this worktree); the synth's fingerprints hold; the cartridges remade (`tools/make_cartridges.py`, `tools/make_song_cartridges.py`) differ only by the five new knobs at their defaults.
- Nothing allocates (`the_filters_and_drive_do_not_allocate` in `tests/realtime_safety.rs`: every type, slope, shape and place, turned every block); the output does not depend on how it is chopped into blocks; a driven voice through any filter ends in exact silence.

**What it costs** (a voice, by `cost_per_voice` in `tests/filters.rs`, twelve voices of a saw held through a cutoff of 2 kHz, the quickest of seven rounds, on a machine shared with other agents' work):

| A voice | ns a sample | % of a core |
|---|---|---|
| low pass, 12 dB (as always) | 35 | 0.17 |
| high pass, 12 dB | 36 | 0.17 |
| low pass, 24 dB | 39 | 0.19 |
| band pass, 24 dB | 39 | 0.19 |
| vowel | 52 | 0.25 |
| drive, soft | 65 | 0.31 |
| drive, hard | 64 | 0.31 |
| drive, fold | 88 | 0.42 |
| vowel and drive | 78 | 0.38 |

So a 24 dB filter adds about a tenth to a voice, the vowel filter half, drive (soft or hard) about four fifths, the fold one and a half times (its sine); a chord of twelve driven voices is about 4 % of a core. A sound with nothing new turned on costs what it did: N3's `cost_per_voice` (the plain saw, the keys' default, the wavetable, unison 4 and 8) is within the machine's noise of the base checkout's, run one after the other (unison 8: 108 ns against 107, the plain saw 36 against 34). The first way of building it, one loop over the voices for both, made unison 8 a fifth slower with nothing new on (a gotcha in `audio/CLAUDE.md`). Memory: the drives' state, about 800 bytes a voice, 10 KB a synth track.

**The SHAPE page** (`src/gear/keyboard/`): FILTER has six knobs (CUTOFF, RESONANCE, TYPE, ENVELOPE, KEY TRACK, SLOPE; the cutoff still the panel's first knob) and its row of five buttons (`choose:filter_type:0` ... `:4`); DRIVE is a section of its own beside it (DRIVE, SHAPE, WHERE, and SOFT HARD FOLD over its picture, `choose:drive_shape:N`), its picture the engine's curve (`SongPlayer.drive_curve`). The curves on SHAPE and on the SOUNDS page are worked out by the engine (`SongPlayer.filter_curve`, from `voice_filter::response`), no longer a likeness of the low pass in GDScript, with the vowel's formant peaks marked; drawn at 240 points. On the vowel filter the cutoff's knob is VOWEL and says the vowel, SLOPE is dimmed and says NONE, the curve's caption says the vowel, and the line over the page says what each knob does there. To make room the second row is the way the sound goes (FILTER, DRIVE, FILTER ENVELOPE, AMP ENVELOPE, their pictures narrower) and WAVE ENVELOPE went down to the third, the track's VOLUME into EFFECTS, OUT with its meter as a narrow picture (OUT is gone as a section). The panel's pages: FILTER (six), FILTER ENVELOPE/DRIVE (seven), AMP ENVELOPE, OSC 1/OSC 2, FM, TINE, NOISE, WAVETABLE, WAVE ENVELOPE/WAVE LFO, LFO, EFFECTS, OUT, MIX.

**Decisions the user might overturn:**
- **A notch too**, which iteration 15's package D found missing: free with the same filter.
- **The type and the slope as two knobs** (five types, two slopes), not ten types; the type also as a row of buttons.
- **The vowel's place is the cutoff's knob**, not a knob of its own: so the envelope, the LFO, the velocity and a drag on the curve move it for nothing, and the panel's first knob is the vowel. The knob says the vowel on SHAPE; the panel's small screen still says it in Hz.
- **A E I O U in that order along the knob**, as the spec says; the way through goes ah, eh, ee, oh, oo, and ee to oh is a jump of the second formant (a "yo"). U O A E I (oo, oh, ah, eh, ee: back of the mouth to front) would be a smoother path.
- **A man's formants**: a high note sings falsetto rather than as a woman. **Four formants**, by turns in sign.
- **Key tracking moves the formants on the vowel filter** (rather than the vowel).
- **Drive per voice, before the amp envelope**, at twice the sample rate with the curve's integral; **after the filter by default**; three shapes; the gain ranges; **the level brought back by RMS** on a sine of 0.7 (so a driven sub keeps its loudness to the ear and loses 3 dB of its RMS to its new harmonics).
- **The vowel filter's loudness**: as a low pass at 1.5 kHz, from 10 dB under to 6 over by note.
- **No drums**: they have no filter of a kind to share (each generator its own tone filters, the kick its drive already), and a knob on them would go into every drum patch and kit. Not nearly free, so not done.
- **A patch file without the new knobs plays them at their defaults** (`Patch.ADDED_LATER`): a sound the player saved before this package, taken over a vowel or a drive, does not keep it. The Lug's path sets them too (`LugPath.FIXED`).
- **The SHAPE page's layout** (above): WAVE ENVELOPE down a row, OUT folded into EFFECTS, OUT.

**For the user's phone.** The listening page's batch `auditions/2026-11-29-filters/`, "Filters and drive" (made by its `make.py`, rendered by `tools/audition.sh --render 2026-11-29-filters`): ten sounds, each with the game's nearest as A on the same phrase (house in A minor over Top four at 122), the sound's own track matched to its A within 0.3 dB to the ear (`.shots/filters/levels.py` in the worktree; by RMS the driven and filtered ones sit 1 to 4 dB under, their energy moved up where the ear hears it), MP3s in `.shots/auditions/2026-11-29-filters/`: Thin pad (Warm pad through a 24 dB high pass), Choir on A (A: Alien choir), Telephone lead (a 24 dB band pass and a little hard drive; A: Soft lead), Ya lead (the vowel's envelope; A: Vowel lead), Talking arp (a random vowel a sixteenth; A: Vowel pluck), Wah bass (a "wow" a note, over a clean sub on another track: the vowel filter takes the sub away with the rest; A: Talking bass), Driven reese (A: Reese bass), Dirty acid (24 dB, resonance 0.9, soft drive after; A: Acid line), Fold growl (a 24 dB low pass wobbling on the eighths, folded after; A: Growl wobble), Sub you can hear (Sub bass with soft drive, for a phone's speaker; A: Sub bass).

**What could not be verified.** Nobody has heard any of it: whether the vowels read as vowels and the choir as people, whether "ya" and "wow" are heard, whether the drive's level holds to the ear as it does by numbers, whether the fold is a growl or a buzz, all judged from spectrograms and numbers. The SHAPE page was seen in stills and pressed by the tests, never by a hand. A drive turned up from 0 while a note holds starts from silence (17 samples): a click at most, not measured. The costs were measured on a shared machine. The aliasing was measured on sines and seen on the batch's spectrograms, not on every sound.

**Edits outside `audio/`:** `src/music/music.gd` (`filter_curve`, `drive_curve`), `src/music/patch.gd` (`ADDED_LATER`), `src/gear/keyboard/` (`synth_sections.gd`, `shape_layout.gd`, `shape_screen.gd`, `shape_overlay.gd`, `synth_shape.gd`, `synth_pictures.gd`, `sounds_screen.gd`), `src/gear/lug/lug_path.gd` (the five knobs in `FIXED`), `patches/synth/` (every patch, the five knobs at their defaults), `cartridges/` (remade), `tests/test_filters_and_drive.gd` (new), `tests/test_synth_sounds.gd` (the panel's first page is FILTER), `auditions/2026-11-29-filters/` (new). Docs: this section and the Status line, `docs/roadmap.md`, `audio/CLAUDE.md`, `src/music/CLAUDE.md`, `src/gear/CLAUDE.md`, `src/gear/lug/CLAUDE.md`.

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
- 2026-11-29: package A (filters and drive) done on its branch: a synth track's filter of five types (low, high, band, notch, vowel) at 12 or 24 dB, the vowel's formants fixed whatever the note, drive soft, hard or fold before or after the filter, level kept and aliasing kept down; on the SHAPE page as buttons, knobs and the engine's own curves; every old sound the same to the byte; ten sounds on the listening page against the game's nearest. Nobody has heard them. See "As built by package A".
