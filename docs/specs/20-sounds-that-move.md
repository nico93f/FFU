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

- [x] An LFO that starts again with every note (key sync) and has a start phase; LFOs locked to 8, 16 and 32 bars (slow pads, a filter that opens over a whole section); a vibrato that fades in.
- [x] A second LFO and a second envelope, and a small matrix: a few sources (the LFOs, the envelopes, velocity, the key) to any knob, each with an amount (the Tank's "noodles").
- [x] Envelopes with a delay and a hold; the filter envelope's depth by velocity; an accent that hits the filter harder and shorter (the 303's talk).

#### As built by package B

**At a synthesizer's SHAPE page (I): LFO 1 has FREE and EACH NOTE over its wave (each note: it starts again, per voice, at its PHASE), a DELAY and a FADE IN that its picture draws as the wave growing in; its SYNC goes to 8, 16 and 32 bars; a SMOOTH RANDOM shape glides where RANDOM steps. The three LFOs share a box by tabs (LFO 1, LFO 2, WAVE LFO), the four envelopes another (AMP, FILTER, ENV 2, WAVE), each envelope with a DELAY and a HOLD. The filter has ACCENT and ACCENT AT; its envelope VEL TO ENV. MODULATION is the matrix: a jack for each source along its top (LFO 1, LFO 2, ENV 2, F ENV, VEL, KEY, RANDOM); drag one onto a knob and a route is made from it to that knob, drawn as a noodle from the jack hanging to the knob and swaying with what it carries, and a ring round the knob in the jack's colour as far as the route reaches, a dot on it where the newest voice has the knob now. Four routes, a row each: FROM and TO clicked to step, AMOUNT dragged up or right (and what it is in the target's units: "+2.0 OCT"), OFF.**

**The parameters** (every synth track; `audio/core/src/params.rs`, read by `synth.rs` and `motion.rs`; every default the synth as it was):

| Name | Values | What it does |
|---|---|---|
| `lfo_trigger` TRIGGER | free (default), each note | Free: one LFO for the track, as always (locked to the song, in step with its bars). Each note: one for every voice, started again with its note (not with a legato slide), at its phase. |
| `lfo_phase` PHASE | 0 (default) to 360 deg | Where the LFO starts: each note's, or (locked to the song) where it is on the bar lines. A sine at 90 starts at its top, 270 at its bottom. |
| `lfo_delay` DELAY, `lfo_fade` FADE IN | 0 (default) to 4 s, 0 to 8 s | After each note starts, how long the LFO moves nothing, and then how long it takes to reach as far as its knobs say, straight along. With either, each voice has its own reach even of a free LFO. |
| `lfo_sync` SYNC | adds 8 bars, 16 bars, 32 bars | After 1/32 on the knob (appended, so a song file's numbers keep their meaning). The wavetable's LFO and LFO 2 have them too. |
| `lfo_shape` WAVE | adds smooth random | Glides from one random value to the next along a smoothstep (3t² - 2t³), a new value a cycle. Locked to the song it takes its values on the song's cycles; the stepped random, locked, still never moves (the old bug, left alone: Alien chatter uses it). |
| `lfo2_shape` ... `lfo2_fade` LFO 2 | as LFO 1's (rate 0.02 to 40 Hz, default 1) | A second LFO, with no route of its own: it moves what the matrix routes it to. |
| `env2_delay`, `env2_attack`, `env2_hold`, `env2_decay`, `env2_sustain`, `env2_release` ENV 2 | 0 to 4 s, 0.001 to 10 s (0.001), 0 to 4 s, 0.005 to 10 s (0.8), 0 to 1 (0), 0.005 to 10 s (0.5) | A second envelope, started by each note, worked out on the slow clock; it moves what the matrix routes it to. |
| `amp_delay`, `amp_hold`; `filter_delay`, `filter_hold`; `wave_delay`, `wave_hold` | 0 (default) to 4 s | Every envelope waits its delay before it rises (holding where it was: a voice struck again does not drop to silence) and holds at its top before it falls. |
| `filter_vel` VEL TO ENV | 0 (default) to 1 | How far the filter's envelope reaches by velocity: its reach times 1 - filter_vel x (1 - velocity). At 1 the hardest note's reaches as far as ENVELOPE says, the softest's hardly at all. |
| `accent` ACCENT, `accent_from` ACCENT AT | 0 (default) to 1; velocity 1 to 127 (100) | A note at least as hard as ACCENT AT is accented: its filter envelope reaches up to three octaves further (ACCENT x 3, beyond ENVELOPE, even at no ENVELOPE) and falls faster, its decay down to a quarter at full (ACCENT x 3/4 of it taken away). The 303's accent; the rest of the velocity's work as it was. |
| `mod1_source` ... `mod4_amount` the matrix, FROM, TO, AMOUNT | source off (default), lfo 1, lfo 2, env 2, filter env, velocity, key, random; target pitch, osc 2 pitch, cutoff (default), resonance, level, pan, wave position, lfo 1 depth; amount -1 to 1 (0) | Four routes. A route with a source and an amount adds amount x source x the target's span to it, voice by voice. The sources: the LFOs -1 to 1 after their delay and fade, the envelopes and the velocity 0 to 1, the key 0 at middle C and 1 four octaves up, a number drawn for each note -1 to 1. The spans (`MOD_SPANS`): the pitch and OSC 2's pitch 24 semitones, the cutoff 8 octaves (the vowel, on the vowel filter), the resonance 1, the level by its share (1 doubles it, -1 silences it), the pan the whole field, the wavetable's position all of it, LFO 1's depth by its share (its four TO knobs; not LFO 1 as a source in the matrix). |

**How it is built.** Everything that moves a voice is worked out on the synth's slow clock (every 8 samples), where its pitch, filter and place always were: per voice (its `VoiceMotion`, kept beside the voices in `Synth.motions`), its LFOs moved on by the exact samples since (`Wobble`, `motion.rs`), its second envelope ticked (let go of on the slow clock after its note is), the accent's faster fall applied to its filter envelope (the same as a shorter decay to the bit of arithmetic, `(d'/d)^8` a tick), then every source read and the routes summed into what they add to each target (`Routes::sum`), which `Voice::control_moved` turns into the pitch, the second oscillator's ratio, the cutoff, the resonance, the place and the wavetable's position. The voices' sample loops are untouched, but for the level: a voice whose level is moved (LFO 1 TO LEVEL each note, or a route to LEVEL) glides to it sample by sample, which the shaped way does (`tick_shaped`: a step of 0 otherwise, which changes nothing), so such a sound leaves the classic way (`Config.classic`). A sound with none of it on (`MotionConfig.on` false) runs `Voice::control` exactly as before. LFO 1's TO LEVEL and TO PAN move each voice instead of the track while LFO 1 is worked out voice by voice (`track_amp`, `track_pan` 0). The engine reports what moves the newest voice of each synth track (`MOTION_VALUES`: the LFOs' phases and reaches, ENV 2, what the matrix adds to each target), the binding as `get_state()["motion"]`, the game as `SongPlayer.motion(track)`; `describe()` has the spans and units (`mod_spans`, `mod_units`).

**The DSP, and where each piece came from** (no code taken from anywhere): the LFO's waves are the engine's own, as before; the smooth random is a sample and hold glided along the textbook smoothstep (cubic Hermite with zero slopes at the ends); the delay and fade a straight ramp of the LFO's depth after a wait, as the "LFO delay" of hardware synthesizers works; delay and hold are the stages of the DAHDSR envelope as synthesizers document it; the accent follows the TB-303's as its descriptions tell it (the accent's signal added to the filter's envelope, which on an accented note decays at its shortest whatever DECAY says), simplified: no accent sweep that builds over accents in a row, and no louder amp (the velocity already does that here).

**Measured** (`audio/core/tests/modulation.rs`, through the engine and what it reports):
- LFO 1 on each note: two notes 0.613 s apart (no whole number of cycles) in one engine have the same tremolo from their start, within 0.01 of RMS in every 5 ms; free, they differ by more than 0.1. At 90, 0 and 180 degrees a 4 Hz sine on the level is quietest at 1/8, 3/16 and 1/16 s into the note, within 8 ms; the engine reports the voice's phase at 270 degrees, moved on exactly by the samples since.
- Locked to 16 bars, the LFO goes round once in 32.0 s at 120 BPM and 25.6 s at 150, within 0.05 s; a saw through a cutoff it moves three octaves either way is brighter by over half at 8 s than at 1 s and darker by over a third at 24 s than at 16 s.
- A vibrato with a delay of 0.3 s and a fade of 0.6 s: its reach, as reported, within 0.02 of the straight line all along; the pitch steady to 0.1 % before 0.28 s, wavering over 3 % after 0.95 s.
- A route of the velocity at 127 to the cutoff, +0.25: the same samples, to the bit, as the cutoff's knob two octaves up; -0.25 two down; +0.125 one; a velocity of 64 about an octave up (within 5 %, by brightness). No amount: as without it, to the bit. Every source moves a route (the second envelope not through its delay).
- The stepped random jumps over 1.5 octaves a block on a route of 4; the smooth one never faster than its smoothstep's steepest (0.26 octave a block at 2 Hz).
- An envelope with a delay of 0.1 s is exactly silent through it, held within 3 % at its top for its 0.2 s hold, then falls 20 dB a tenth of a second (its decay of 0.3 s).
- VEL TO ENV at 1: a hard note's envelope opens the filter over twice as bright as a soft one's; at 0 the soft one's as far as the hard one's.
- The accent: an accented note (velocity 100 over a line of 100) is over 1.3 times as bright in its first 10 ms as one at 99, and under 0.8 times at 80 to 120 ms; with no accent the two are the same to the bit.
- Nothing allocates (`the_modulation_does_not_allocate` in `tests/realtime_safety.rs`: every route's source, target and amount changed every block on every synth track, the LFOs' triggers, shapes and syncs, chords over each other); the output does not depend on how it is chopped into blocks; a voice with all of it on ends in exact silence.
- Every old song, patch and cartridge is the same to the byte: every song file in `songs/`, `factory/`, `tests/data/` and the auditions' songs (A's included), and every synth patch on the keys and on the bass, 418 renders, the base commit's renderer and patches against these (`.shots/same/render_all.sh` and `compare.sh` in this worktree); the synth's fingerprints hold; the cartridges remade differ only by the new knobs at their defaults.

**What it costs** (a voice, `cost_per_voice` in `tests/modulation.rs`, twelve voices of a saw held through 2 kHz, the quickest of seven rounds, on a machine other agents were loading):

| A voice | ns a sample | % of a core |
|---|---|---|
| nothing new (as always) | 35 | 0.17 |
| the envelopes' delays and holds | 36 | 0.17 |
| LFO 1 on each note, to the pitch and the filter | 39 | 0.19 |
| the same and to the level (the shaped way) | 41 | 0.20 |
| the matrix full (four routes, LFO 2 on each note, ENV 2) | 41 | 0.20 |
| all of it (and a fade, the accent, VEL TO ENV) | 43 | 0.20 |

So LFO 1 on each note adds about a tenth to a voice, a moved level or a full matrix under a fifth, everything at once a fifth: twelve such voices are about 2.5 % of a core. A sound with nothing new on costs what it did, or within a nanosecond: against the base checkout (`.shots/base` in the worktree), timed one after the other in both orders once the machine had calmed, N3's `cost_per_voice` gives the plain saw 35.0 and 34.8 ns against 34.3, the keys' default 39.6 and 39.5 against 39.2, the wavetable 43.2 against 42.3, both oscillators on the table 48.3 and 47.8 against 46.0 (the one row still about 2 ns over), unison 4 and 8 the same (70 and 104); package A's, the low pass of 12 dB 33.0 against 33.5, the drives 59.5 against 60.0. The first build kept each voice's motion inside the voice, and the plain saw was 1.4 ns over, every run: moved beside the voices (`Synth.motions`, as package A's drives are), it came back to within 0.7. Memory: a voice's motion about 140 bytes beside it, the voice 8 bytes more (its level's glide), a synth track's config about 200 more.

**The SHAPE page** (`src/gear/keyboard/`): `ShapeLayout`'s boxes now hold sections (a tabbed box holds several, `SynthSections.TABS`: `envelopes` for AMP, FILTER, ENV 2, WAVE; `lfos` for LFO 1, LFO 2, WAVE LFO), a box may have narrower knobs (the LFOs' six columns of 66 pixels); the second row is FILTER (eight knobs, ACCENT and ACCENT AT among them), DRIVE, the envelopes; the third the LFOs, MODULATION (`ShapeRoutes`: its layout, its drawing, the rings and the noodles), EFFECTS, OUT, and the sound's box with its buttons one over another. Only the shown tab's spots can be pressed (`SynthShape._show_tabs` hides the rest); a knob touched (by the keys too) shows its tab. The ids: `show:SECTION` a tab (`show:env2`), `jack:N` a source's jack (1 LFO 1 ... 7 RANDOM), `unroute:N` a route's OFF (0 to 3), `param:mod1_source` and its kin the route's cells, `choose:lfo_trigger:1` EACH NOTE. A jack's drag is pressed on the jack, moved and let go over a knob (`tap=studio_synth_2/jack:2+`, `move=.../param:cutoff`, `tap=.../param:cutoff-`). The panel's pages: FILTER, FILTER ENVELOPE, AMP ENVELOPE, DRIVE, OSC 1/OSC 2, FM TINE NOISE, WAVETABLE, WAVE ENVELOPE, WAVE LFO, LFO 1 and LFO 1 TO (a section of more than eight cut, `SynthSections.PANEL_CUTS`), LFO 2, ENVELOPE 2, MODULATION 1 2 and 3 4, EFFECTS OUT, MIX.

**Decisions the user might overturn:**
- **Four routes**, not six or more: a row each that reads on the page; LFO 1 keeps its four TO knobs and the wavetable its own envelope, LFO and velocity besides. More is a constant and twelve lines in every patch.
- **The targets are eight that make sense live**, worked out on the slow clock: the pitch, OSC 2's pitch, the cutoff, the resonance, the level, the place, the wavetable's position, LFO 1's depth. Not FM, the oscillators' levels, the noise or the drive: those are read every sample by the classic loop, and moving them would cost every sound; not the effects, which are the track's, not the voice's.
- **The sources:** LFO 1, LFO 2, ENV 2, the filter's envelope, the velocity, the key and a random number for each note (RANDOM, beyond the brief: for a line that is never quite the same twice). There is no mod wheel in the game to take.
- **A route is a share of its target's span** (24 semitones, 8 octaves...), the AMOUNT knob -1 to 1, said in the target's units on the page; a new route starts at a quarter (two octaves of the cutoff).
- **A jack dropped on a knob makes the route** (the Tank's noodles), and the list is where it is changed; OSC 1's picture stands for the pitch, SPREAD for the pan, VOLUME for the level, LFO 1's picture (and its TO knobs) for its depth.
- **The rings and noodles**: the noodles drawn over the page, faint until their jack or row is pointed at; the rings static (the route's reach) with a dot that moves (the newest voice). The cutoff also rings with ENVELOPE and LFO 1's TO FILTER.
- **Key sync does not restart on a legato slide**, nor the second envelope; a delay holds a retriggered envelope where it was.
- **The slow syncs come after 1/32 on the SYNC knob** (8, 16, 32 bars), so old files keep their numbers; the knob's travel is not in order there.
- **The accent**: three octaves at full, a quarter of the decay, its line by velocity (100 by default), no accent sweep, no louder amp.
- **The fade is a straight line** of the LFO's depth; the smooth random a smoothstep.
- **The page**: the envelopes and the LFOs by tabs (one of each seen at a time), the sound box's buttons one over another; a design pass on the instruments (iteration 17) is to reshape it.
- **A patch file without these knobs plays them at their defaults** (`Patch.ADDED_LATER`): a sound the player saved before, taken over a route, does not keep it; the Lug's path sets them too (`LugPath.FIXED`).

**For the user's phone.** The listening page's batch `auditions/2026-11-29-modulation/`, "Sounds that move" (made by its `make.py`, rendered by `tools/audition.sh --render 2026-11-29-modulation`): eight sounds, each with the game's nearest as A on the same phrase (house in A minor over Top four at 122), the sound's own track matched to its A within 0.1 dB to the ear (`.shots/modulation/levels.py` in the worktree): Wobble on every note (A: Wobble bass), Pad that breathes over 16 bars (eighteen bars; A: Warm pad), Vibrato that comes in (A: Soft lead), Acid whose accents talk (A: Acid line), Pluck that follows your touch (A: Bright pluck), Lead that says ee-ah (LFO 2 on the vowel filter; A: Vowel lead), Texture that drifts (smooth random; A: Drift pad), Pad that opens through its table (ENV 2 on the wavetable; A: Pulse pad). MP3s in `.shots/auditions/2026-11-29-modulation/`.

**What could not be verified.** Nobody has heard any of it: whether the accent talks, the breath reads as a breath, the vibrato comes in like a singer's, all judged from the tests' numbers and the spectrograms. The SHAPE page was seen in stills and pressed by the tests, never by a hand; whether a noodle across the page helps or clutters is the user's. The costs were measured on a shared machine; the wavetable's against the base only within that noise. A level moved by the matrix glides over 8 samples; a square LFO on it at its fastest might be heard stepping: not measured.

**Edits outside `audio/`:** `src/music/music.gd` (`motion`), `src/music/patch.gd` (`ADDED_LATER`), `src/gear/keyboard/` (`synth_sections.gd`, `shape_layout.gd`, `shape_screen.gd`, `shape_overlay.gd`, `synth_shape.gd`, `synth_pictures.gd`, `shape_routes.gd` new), `src/gear/lug/lug_path.gd` (`FIXED`), `patches/synth/` (every patch, the 38 knobs at their defaults), `cartridges/` (remade), `tests/test_modulation.gd` (new), `tests/test_filters_and_drive.gd` and `tests/test_synth_sounds.gd` (the panel's page titles), `auditions/2026-11-29-modulation/` (new). Docs: this section and the Status line, `docs/roadmap.md`, `audio/CLAUDE.md`, `src/music/CLAUDE.md`, `src/gear/CLAUDE.md`, `src/gear/lug/CLAUDE.md`, `auditions/CLAUDE.md`.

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
- 2026-11-30: package B (modulation that moves) done on its branch: LFO 1 on each note at a phase, with a delay and a fade; LFOs locked to 8, 16 and 32 bars and a smooth random; a second LFO, a second envelope and a matrix of four routes from seven sources to eight targets, made on the SHAPE page by dragging a jack onto a knob, each drawn as a noodle and a ring; a delay and a hold on every envelope; the filter envelope by velocity and the 303's accent. Every old sound the same to the byte (418 renders); a voice with nothing new costs what it did; eight sounds on the listening page against the game's nearest, unheard. See "As built by package B".
