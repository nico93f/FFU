# Night work: things every later iteration stands on

Started on the night of 2026-11-26 to 27, while iteration 5's last packages (F, the rack, and G, the shelf) are built. The user asked what could run overnight that is useful for every later iteration, for a project that still needs a lot of manual testing and experimenting. They chose these, with their notes:

> "1) yea sure" (faster, sturdier tests)
>
> "I like the idea of using the time to design a lot of sounds and instruments. And a web page with examples I can rate and give feedback to improve, discard or include into the game. I feel we can design the instruments hardware here too. Some basic idiot proof instruments and some complex ones like the ones we have now. And the sounds it can make. Including some wavetable instruments and sounds like Serum and a Serum instrument."
>
> "Yea performance is a big deal. I want to be able to have maybe thousand of aliens dancing and right now seems like that's too much. We need all kind of performance tricks for animations dancing moving etc to be able to do this."

Nothing in this file changes how the game plays. Sounds and instruments made tonight are **proposals**: they go on the listening page, and only what the user keeps goes into the game, later.

## For every package

- **Read** `CLAUDE.md` first, all of it, then `docs/vision.md`, then this file (this section and your package), then what your package names.
- **Standing rules.** Never play sound. Never open a visible window, never pass `--visible`, never open a browser or any window on the desktop. Never run `tools/play.sh` or `tools/lab.sh`. The user works on this machine. Leave everything under `.claude/worktrees/` other than your own worktree alone. All art is code. No GPL, LGPL or AGPL code, ports or presets, and nothing taken from another product: Serum and the rest are studied for ideas only, and their wavetables, presets, names and looks are not ours to use. Never push. Never write into the user's save folder (`~/.local/share/godot/app_userdata/f-project/`).
- **The machine is shared tonight** by up to seven agents (12 cores). Anything timed is noisy: compare by alternating runs with `main`, several rounds, and say how noisy it was. A test that fails only under load is still worth knowing about: tell package N1's story in your report, don't fix it yourself unless it is yours.
- **Territory:** stay in yours (each package names it). Keep edits to `CLAUDE.md`, this file and `docs/roadmap.md` small, and list every edit outside your territory in your report.
- **Done means:** `tools/check.sh` passes on your branch, its tail pasted in your report; before handing back, merge `main` into your branch if it moved and run the full check again. Your package's boxes ticked here and an "As built by package Nx" section (how it works, decisions the user might overturn, what it costs, limits, what nobody has verified). `CLAUDE.md` updated for what the next agent needs (commands, layout, gotchas). One Status line here and one in `docs/roadmap.md`. Commit on your branch, the message ending with the session's two attribution lines (your brief gives them).
- **Report back:** what it is and how to use it, every decision the user might overturn, every edit outside your territory, what could not be verified, numbers, picture paths, the tail of `tools/check.sh`.

## N1. Faster, sturdier checks

Every agent runs `tools/check.sh` several times a package; it takes about seven minutes, mostly the Godot tests one after the other, and a few tests have failed only when the machine was busy (a chair below the floor in a lift-off test, in `test_together` and `test_the_room`; a hit counted twice, since fixed).

- [ ] Make the full check much faster without weakening it: for example the Godot tests split across several processes at once, and the Rust side beside them. Whatever order or sharing the tests rely on today (they share one `Music` and run in file order: see the gotchas) has to keep holding, or be made unnecessary.
- [ ] Find the flaky tests: run the suite many times, under load as well (the other agents provide some), and record what fails how often. Fix the causes, not with waits or retries; a cause in the game itself gets the smallest fix, listed.
- [ ] `tools/test.sh --only` and everything documented about the tools keep working; the timeout is right for the new speed.

Territory: `tools/check.sh`, `tools/test.sh`, the test runner in `dev/`, `tests/`.

## N2. A thousand aliens

The far goal is a rave of thousands of aliens. Today the room starts with 40 and has room for about 100 before the frame gets expensive (numbers are in the iteration 4 spec and in later packages' "What it costs").

- [ ] A benchmark that can be run again by anyone: the party with 40, 200, 500 and 1000 aliens dancing, the frame's cost split as far as can be (scripts, animation, physics, drawing, draw calls, nodes), written to a file, and a history kept in the repository so that any later package can see if it made things slower.
- [ ] Find where the cost is and use every trick that fits: aliens far away or out of sight animated less often or by the GPU (their dance worked out in the vertex shader from the song's beat), instancing (`MultiMesh`) and fewer draw calls, levels of detail, cheaper bodies, whatever the profile says. The parts limit of the global shader buffer (`project.godot`) is one wall to plan for.
- [ ] **The near look must not change**: an alien close to the player looks and dances exactly as now (compare pictures from fixed seeds before and after), and the fingerprints in `tests/data/kit_seeds.txt` stay as they are. Far aliens may be simpler if it cannot be seen from where the player can stand; show it side by side.
- [ ] Report the numbers before and after for each count, and how far towards a thousand at 60 frames a second (16.6 ms) it got.

Territory: `src/crowd/`, `src/creature/` and their shaders, `dev/rave.gd` (measuring), a new benchmark tool in `tools/`.

## N3. A wavetable synth in the engine

The user's "our own Serum version with wavetables, a sick hardware and screen with the waves dancing like in Serum" (iteration 5's notes). This package is the engine half; the instrument is designed on paper by N5 and built later.

- [x] A wavetable oscillator for the synth tracks, in Rust, real-time safe like the rest (no allocation in `render`, output independent of block size, denormals flushed): a table of single-cycle frames, a position that morphs smoothly between them, band-limited so high notes do not alias, unison with detune and spread if it fits, and the position modulated by an envelope and an LFO (the synth's own, or new ones).
- [x] Our own wavetables, made in code: from additive harmonics, formulas, waveshaping, morphs between basic shapes, vowel-like formants, whatever gives a good range. A named set of them, as data the engine is handed (the engine never touches files).
- [x] Every new knob a line in `params.rs`, so `describe()`, song and patch files, the renderer's `--set`, and the core groovebox's encoders pick it up by name. A synth patch that does not use it sounds exactly as before (test it).
- [x] Tests in Rust as for the rest of the engine; rendered examples read as spectrograms. A few example patches in `patches/synth/` only if they are needed for tests; sound design is N6's.
- [x] Something the game can show later: the engine reports what the oscillator is playing (the frame at the current position, or enough to draw it), so that a screen can show "the waves dancing". Through `get_state()` or a call on the binding; documented in the iteration 2 spec's "Binding API" style.

Territory: `audio/core` (a new file beside `synth.rs`, lines in `synth.rs` and `params.rs`), `audio/godot` if the binding needs it, the renderer.

### As built by package N3

**What it is.** Either oscillator of the synth (all three synth tracks: bass, keys, lead) can be the wavetable: set `osc1_shape` or `osc2_shape` to 4, "wavetable", the fifth choice after sine, triangle, saw and square. Both read the track's one table (`wave_table`) at one position per voice, which the knob, the velocity, an envelope and an LFO of the wavetable's own move; the first oscillator can stack up to eight detuned copies spread across the stereo field (unison). Everything else in the synth (FM from the second oscillator into the first, noise, tine, the filter and its envelope, the loudness envelope, the first LFO, glide, spread, chorus) works as before, around it. Where neither oscillator is "wavetable", the `wave_*` knobs do nothing and the synth runs the code it always ran.

The code: `audio/core/src/wavetable.rs` (the tables, how they are made and read), the oscillator's part in `synth.rs` (`WaveConfig`, `WaveVoice`, `Voice::tick_wave`, the position LFO), fifteen lines in `params.rs`, the report in `controls.rs` and `engine.rs`, two calls and two state keys in the binding.

**For a sound designer who cannot hear** (N6): everything is a parameter by name, so `tools/render.sh --set keys.osc1_shape=4 --set keys.wave_table=8 --set keys.wave_env=0.9 ...` or a patch file does it all. `tools/render.sh --describe` lists the knobs and the tables' names; `tools/render.sh --wavetables` draws every table's frames (`.shots/audio/wavetables/wavetables.png`, one sheet, and `NAME.png` each: the first frame in front, the last at the back); `tools/render.sh --linear ...` draws the spectrogram on a straight frequency scale up to half the sample rate, where an alias would show as a line going the wrong way. Mind the master's soft ceiling (`tanh`) when judging aliasing: played loud, it adds harmonics of its own that fold back; `--set volume=0.06` takes it out of the picture.

#### The knobs

Group `wave` (one page of eight on an instrument), `wave env` and `wave lfo` (sharing the next page):

| Name | Range (default) | What it does |
|---|---|---|
| `wave_table` | the tables below (basic) | Which table. Both oscillators read the same one. |
| `wave_position` | 0 to 1 (0) | Where in the table: 0 the first frame, 1 the last, a blend of the two neighbours between. The next four are added to it and the sum is kept between 0 and 1. |
| `wave_vel` | -1 to 1 (0) | How much further a harder note reaches. At velocity 127 the position is as set; softer notes sit back by up to this much (forward, below zero). |
| `wave_env` | -1 to 1 (0) | How far the position's envelope moves it at its peak. 0.8 with a short decay is a pluck that starts far into the table and falls back. |
| `wave_lfo` | -1 to 1 (0) | How far the position's LFO moves it: from where it is up by this much and back each cycle (down, below zero). Unipolar: 1 from a position of 0 sweeps the whole table. |
| `wave_unison` | 1 to 8 (1) | Copies of the first oscillator stacked on every note. Only where `osc1_shape` is "wavetable". |
| `wave_detune` | 0 to 100 cents (20) | How far the outermost copies are from the note, either way; the others evenly between. |
| `wave_width` | 0 to 1 (0.6) | How far the copies are spread from left to right. 0 keeps a stack mono. |
| `wave_attack`, `wave_decay`, `wave_sustain`, `wave_release` | as the synth's own envelope (0.001 s, 0.8 s, 0, 0.5 s) | The position's envelope: started by each note (not by a legato slide), one per voice. Times are to fall by 60 dB, like every decay here. |
| `wave_lfo_shape`, `wave_lfo_rate`, `wave_lfo_sync` | as the synth's LFO (sine, 0.5 Hz, off) | The position's LFO, one for the track. Locked to the song by `wave_lfo_sync` (1/8 is the wobble), it is in the same place every bar. Its random shape picks a new value each cycle, locked or not. |

#### The tables

Fourteen, in `wave_table` order. Made in code from a formula each (`wavetable.rs`), nothing taken from anywhere. "Frames" is how many are stored; between two the oscillator blends, so a table of a few shapes needs only those.

| # | Name | Frames | From position 0 to 1 | For |
|---|---|---|---|---|
| 0 | `basic` | 4 | sine (0), triangle (1/3), saw (2/3), square (1), each blending into the next | everything; a supersaw at 2/3 with unison |
| 1 | `pulse` | 64 | a square narrowing to a pulse 3 % wide | PWM pads and leads (an LFO on the position), hollow basses |
| 2 | `sync` | 64 | a saw restarted every cycle while running 1 to 8 times faster | screaming leads, sweeps. Its last frame is a saw three octaves up, with nothing of the note under it: up high it can fall silent |
| 3 | `bend` | 32 | a cosine bent until it is nearly a saw (phase distortion) | soft to biting basses and keys, a filter-like opening without the filter |
| 4 | `reso` | 64 | a ringing that fades over each cycle and rings higher, from the note to its 16th harmonic | resonant plucks and sweeps |
| 5 | `fold` | 32 | a sine driven into a fold, harder and harder | glassy, bright, West-coast tones |
| 6 | `fm` | 32 | a sine bent by itself, index 0 to 5 | electric pianos, brass, bells with an envelope |
| 7 | `growl` | 32 | a sine bent by its 2nd and 3rd harmonics, then driven | wobble and growl basses |
| 8 | `vowels` | 64 | a voice singing u, o, a, e, i, the formants gliding between | talking basses and plucks, choirs. True at A2 (110 Hz); played higher the vowels move up with it, as on every wavetable |
| 9 | `organ` | 5 | drawbars pulled out: a flute (8' alone), then 8' 4' 2 2/3', then 2' too, then a bright mix, then all seven | organs, from soft to full |
| 10 | `chip` | 5 | 4-bit triangle (0), 4-bit saw (1/4), square (1/2), pulses of a quarter (3/4) and an eighth (1) | old console sounds: set the position to one of those five |
| 11 | `crush` | 32 | a sine with fewer and fewer steps, in loudness and in time: 64 levels to 2 | lo-fi grit, chip basses |
| 12 | `comb` | 64 | a saw through a comb that slides down, ending as the saw an octave up | flanging with an LFO, hollow keys |
| 13 | `drift` | 8 | eight made-up voices, a few humps over the harmonics each | slow evolving pads (a slow LFO) |

#### Starting points

Each is a handful of knobs over the track's own sound; renders of all five, with their numbers, came out clean (peaks 0.25 to 0.64, nothing clipping):

- Wobble bass: `osc1_shape` 4, `wave_table` 7, `wave_position` 0.05, `wave_lfo` 0.85, `wave_lfo_sync` 7 (1/8), a sine an octave down on `osc2` (`osc2_shape` 0, `osc2_level` 0.5, `osc2_semi` -12), `sustain` 1, `cutoff` 3000.
- Talking pluck: `wave_table` 8, `wave_position` 0, `wave_env` 0.9, `wave_decay` 0.5, `wave_sustain` 0.1, `wave_vel` 0.3, `sustain` 0, `decay` 0.9.
- Supersaw: `wave_table` 0, `wave_position` 0.667, `wave_unison` 7, `wave_detune` 28, `wave_width` 1, `cutoff` 2600 with some `filter_env`.
- PWM pad: `wave_table` 1, `wave_position` 0.15, `wave_lfo` 0.6, `wave_lfo_shape` 1, `wave_lfo_rate` 0.25, `wave_unison` 3, `wave_detune` 12, slow `attack` and `release`.
- Chip lead: `wave_table` 10, `wave_position` 0.75, `cutoff` 18000, `resonance` 0, short notes.

#### How it works

- **Band-limiting.** Every frame is kept at nine levels, one an octave: the first with harmonics up to the 256th, each next with half as many, the last a sine. At every tick of the synth's slow clock (eight samples) each voice picks, for each oscillator, the richest level whose top harmonic stays under half the sample rate at the pitch it plays right now: glide, the pitch LFO and the sharpest unison copy included. Nothing folds back. A note too high for even its fundamental is silent. Levels are read in a straight line between samples and stored finely enough (4096 samples a cycle for the first level, down to 64 for the sine) that what that leaves, faint images of each harmonic, stays about 70 dB or more under the note.
- **Measured** (`high_notes_do_not_alias_where_the_plain_saw_does`): a held saw from `basic`, at MIDI 84 to 117, has 74 to 83 dB less energy off its harmonics than on them; the classic saw (poly-BLEP) at the same notes 34 to 44 dB. The pictures of a glide from MIDI 24 to 118 show it: no line going down for the wavetable; the classic saw folds back.
- **The frames.** A table is a formula for each frame, either of the wave over a cycle (sampled at 16384 points and taken apart into harmonics) or of each harmonic's strength. Each frame is then built at every level from its harmonics, with nothing at 0 Hz, and scaled so that its loudest point is 1 (one scale for all its levels, so a note keeps its loudness up the keyboard). Peak-scaled, not loudness-scaled: a thin pulse or a formant buzz is quieter than a sine of the same peak, as on most wavetable synths.
- **The position** of a voice is worked out at every slow tick (knob + velocity + its envelope + the LFO, kept between 0 and 1) and moves there in a straight line over the next eight samples, so a fast sweep does not step. A new voice starts at its position at once. The envelope runs on the slow clock, one per voice; the LFO is the track's, like the synth's first, and is put right on every step when locked to the song.
- **Unison.** The copies are spread evenly in pitch, start at fixed points of the cycle (the same every note, so a note sounds the same every time), and are placed so that each pair the same distance from the note goes to opposite sides, the sharper one right in one pair and left in the next. A stack is scaled by one over the square root of its size, which keeps it about as loud as one copy. With any width a voice differs from side to side and is filtered on each side (a second filter per voice, started from where the first one is). FM from the second oscillator pushes every copy.
- **The bank** of tables is made once per process, on the first `Engine::new` (or the first `wavetable::bank()`), on one thread per table: about 60 ms on this machine under load, 502 frames, 18.9 MB. Never on the audio thread; every engine and stream after that shares it.

#### Binding API (additions)

In the style of the iteration 2 spec's "Binding API":

- `get_state()` has two more per-track arrays: `wave_tables` (`PackedInt32Array`: the `wave_table` value the track plays, or -1 where neither oscillator is "wavetable") and `wave_positions` (`PackedFloat32Array`: where in that table the newest sounding voice reads, 0 to 1, with its envelope, velocity and the LFO in it; while no voice sounds, where a new note would start, the knob and the LFO; -1 where there is no table). And `wave_voices` (`PackedFloat32Array` of `get_track_count() * describe()["voices"]`, track `t`'s voice `v` at `t * voices + v`): where every voice reads, or -1 for a silent voice, a track with no table and a drum, for a screen that draws a line of light for every note that sounds (N5's Tank asks for one). Voices are in the engine's order, not the notes'. Like `voices`, all three describe the last block and are not held.
- `wave_frame(table, position, points) -> PackedFloat32Array`: the shape of a table's frame at a position, `points` values (2 to 4096) evenly over one cycle, about -1 to 1, blended between frames exactly as the oscillator plays it (from the richest level). Empty for an unknown table. It reads the shared tables on the calling thread and nothing of the stream: any code may call it, every frame.
- `wave_frames(table) -> int`: how many frames the table has (0 for none): a screen that draws a table's frames one behind another, as the renderer's pictures do, asks `wave_frame` at `i / (frames - 1)` for each.
- The tables' names are the `choices` of `wave_table` in `describe()`.

So a screen showing "the waves dancing" reads `wave_tables[track]` and `wave_positions[track]` from `Music` once a frame and draws `wave_frame(table, position, 128)`. Nothing in `Music` passes these on yet: that is a line or two in `src/music/` for whoever builds the instrument (`get_state()` has one owner).

In Rust: `Controls::snapshot().waves` (`[Option<(table, position)>; TRACKS]`) and `.wave_voices` (`[[position or -1; VOICES]; TRACKS]`), `wavetable::bank().tables()[n].shape(position, points)`.

Against N5's list of what its wavetable designs need from N3 (`auditions/2026-11-27-instruments/designs.md`, merged while this was built): an oscillator choice in the synth tracks, own named tables (glassy: `fold`; vowels OO to EE: `vowels`; gritty: `crush`, `growl`; hollow: `comb`, `pulse`; basic morphs: `basic`), a position that moves without clicks and does not alias, an envelope and a synced LFO on it, unison with detune and spread (to eight), the frames of a table (`wave_frame`, `wave_frames`) and each voice's position every frame (`wave_voices`): all there. What it lists beyond N3 (a second table per voice, a sub oscillator, warp modes, more envelopes and LFOs, a modulation matrix, formants apart from the pitch) is not.

#### A sound that does not use it is the sound it was

- `audio/core/tests/synth_fingerprints.rs` holds fingerprints of the synth's exact output, recorded from `main` (`0ad7449`) before any of this: the three synth tracks at their defaults, every track together with drums, playing by hand, five combinations (FM from a square, a random LFO locked to the song, a saw LFO on pan, a sine pluck with a tine, a wide chorus pad) and every synth parameter turned on its own (56 scenarios, each two seconds of a phrase with a chord, a legato line, soft and hard notes, repeats and nudges, chopped into blocks of 500). All are bit for bit the same. When the classic synth is changed on purpose, they are recorded again (`RECORD_FINGERPRINTS=1`, see the file).
- Every synth patch in `patches/synth/` now lists the fifteen `wave_*` knobs at their defaults (the test that a patch sets every knob of its kind demands it, as for `glide` before), and every one of them sets `osc1_shape` and `osc2_shape` to a plain shape, so choosing any of them turns the wavetable off. The 27 synth cartridges were made again with `tools/make_cartridges.py` (which copies each patch's knobs), which added the same fifteen lines and nothing else: the game's test that pours each shipped cartridge into an instrument and captures it back wants every knob in the file. The songs were not made again: a knob a song does not list is its default, which is off.
- The classic path costs what it did: the lo-fi, house and synthwave songs, 16 bars each, rendered six times in turn with `main`'s renderer and this one, took the same time within the noise (best of six: 1450 against 1398 ms, 819 against 786, 1130 against 1097; the machine was shared, load 4 to 6).

#### What it costs

Twelve voices held on the keys, the engine timed with and without them, best of seven rounds (`cargo test --release -p groovebox-core --test wavetable -- --ignored --nocapture cost_per_voice`), per voice:

| Sound | ns a sample | % of a core |
|---|---|---|
| plain saw, the classic oscillator | 34 | 0.16 |
| the keys' default (FM, tine, chorus) | 38 | 0.18 |
| wavetable | 39 | 0.19 |
| wavetable on both oscillators | 43 | 0.21 |
| wavetable, unison 4 (spread, two filters) | 65 | 0.31 |
| wavetable, unison 8 | 99 | 0.47 |
| wavetable, unison 8, envelope and LFO moving | 99 | 0.48 |

So a wavetable voice costs about what a classic one does, and a full twelve-note chord of unison 8 about 6 % of a core. Measured on a shared machine (load about 5); the ratios are what to trust. The bank: about 60 ms once per process, 18.9 MB.

#### Decisions the user might overturn

- One table per track, shared by both oscillators at one position (Serum has a table for each). The second oscillator reads it too when set to "wavetable", at its own pitch, without unison: for an octave layer or wavetable FM.
- Unison only for the first oscillator, and only when it is the wavetable: the classic shapes have none (the `basic` table has the saw, for a supersaw).
- The position's LFO is one for the track, not one per note, and moves the position one way from the knob (like the tremolo here), not both ways.
- Velocity reads "the hardest note is as set, softer ones sit back", like `vel_tone`.
- Up to the 256th harmonic: a note under 94 Hz (at 48 kHz) loses what lies above 256 times its pitch (10.5 kHz for an E at 41 Hz, 8.4 kHz for a C at 33 Hz). Raising it to 512 costs about twice the memory.
- No warp modes at play time (bending, syncing or folding the read): they would add harmonics past the band limit and alias. They are baked into tables instead (`sync`, `bend`, `fold`, `crush`).
- Frames are scaled to the same peak, not the same loudness.
- The tables, their order and their names (lowercase single words, shown on the knob).
- Unison copies start at the same points every note (not at random ones).
- The screen is shown the newest voice.
- No new patches: sound design is N6's.

#### Limits

- FM into or out of a wavetable adds sidebands that can alias, as FM always could here.
- A voice changes level all at once on the slow clock: a pitch sweep across a level's boundary loses or gains the top octave of harmonics (above a quarter of the sample rate) in one step. Faint (under -90 dB) in the pictures.
- Tables of a few frames blend between them rather than morph (`basic`, `organ`, `chip`, `drift`): half way from a 50 % to a 25 % pulse in `chip` is a mix of the two, not a 37 % pulse.
- Every process that makes an engine pays the 60 ms and the 19 MB, used or not: the game, every Godot test run, the renderer.
- The game has no instrument or screen for it yet, and `Music` does not pass the report on (see above). The core groovebox and the instruments' knob pages show the fifteen knobs by themselves (two more pages), untested by hand. On the flat groovebox a synth track now has ten pages for eight buttons, so its last button is MORE (the next seven pages), as the panel already did for more pages than buttons.

#### Found on the way, not fixed

- The synth's own LFO with the random shape, locked to the song (`lfo_shape` 4 with any `lfo_sync`), never changes value: the song puts its phase right on every step, so it is never seen to wrap, and a new random value is only taken on a wrap. Free-running it works. Nothing shipped uses it. Fixing it changes how that combination sounds, so it is left for a package that may (the position LFO here counts the song's cycles instead, and works).

#### What nobody has verified

- Nobody has heard any of it: every judgment is from spectrograms and numbers. Whether the tables are musical, whether the defaults are good starting points, and whether unison sounds like a supersaw are N6's and the user's to find out.
- The binding was checked once from GDScript by a test that was then removed (`tests/` is N1's): `wave_frame` draws a sine and a square from `basic`, and `get_state()` reports the table and the position for the keys and -1 for the kick. No Godot test keeps it.
- Nothing in the game draws a frame yet, so whether the frames dance well on a screen is untested.

#### Pictures

Made by `tools/render.sh --wavetables`, by the sweep song (the lead gliding up two semitones a step from MIDI 24, `glide` 0.14, filter open; rendered with `--linear --set volume=0.06` and `lead.osc1_shape=4 lead.wave_table=0 lead.wave_position=0.6667`, then `lead.osc1_shape=2`) and by five four-bar songs of the starting points above; the lead's copies of them are in the session's scratchpad (`pkg-n3/`), not in the repository.

#### Edits outside the package's territory

`patches/synth/*.json` (fifteen lines each, at the defaults), `cartridges/` (the 27 synth cartridges made again, the same fifteen lines each), `tests/test_panel.gd` (`test_every_parameter_the_engine_describes_is_on_an_encoder` pressed a button per page, which only works for eight pages or fewer: a helper `_page` now presses MORE to reach the rest, and `_show` uses it), `tools/render.sh` (`--wavetables`, `--linear`), and the docs: this section, a status line here and in `docs/roadmap.md`, `CLAUDE.md`, and two pointers in `docs/specs/02-notes-and-lofi.md`.

## N4. The listening page, and a first batch of sounds

A page in a web browser where the user listens to proposals one after the other and says, for each, **keep**, **improve** or **throw away**, with a note. Agents make proposals overnight; the user rates them in a few minutes; the next agents read the ratings.

- [x] `tools/audition.sh` starts a small local web server (Python's standard library, nothing to install) and prints the address; the user opens it themselves. Agents never open a browser.
- [x] The page: batches newest first; each proposal with its title, what to listen for, a player for each sound (with its spectrogram if there is one), its pictures, and the three verdicts and a note. Saved as the user clicks, into `auditions/feedback.json`, which is committed like any file. Quick to go through with the keyboard (next, play, keep, throw away). Plain, good-looking, made for listening, not a dashboard.
- [x] **The format** every batch follows (N5 and N6 write batches too, before the page exists on their branches, so keep to it):
  ```
  auditions/<batch>/batch.json     the batch: {"title", "made_by", "date", "about", "items": [item, ...]}
  item: {"id", "kind": "sound" | "kit" | "cartridge" | "song" | "instrument",
         "title", "about" (what it is and what to listen for, a sentence or two),
         "audio": [file names in the batch folder, or under .shots/auditions/<batch>/],
         "pictures": [file names],
         "source": what makes it (a patch file in the batch folder, a song file, a script),
         "replaces": the game's file it would replace, if any,
         "tags": ["lofi", "house", "bass", ...]}
  auditions/feedback.json          {"<batch>/<id>": {"verdict": "keep" | "improve" | "throw", "note": "...", "at": "<ISO time>"}}
  ```
  `<batch>` is `<date>-<what>`, for example `2026-11-27-sounds`. Audio is MP3 (`lame` and `ffmpeg` are installed) and is not committed: every proposal can be made again from its source, by `tools/audition.sh --render <batch>` or a script named in the batch, into `.shots/auditions/<batch>/`. Pictures (SVG made in code) are small and committed.
- [x] **A first batch of sounds** from the engine as it is: for the two genres of iteration 5 (lo-fi, house and deep house), basses, keys, chords, leads, pads, plucks, and drum kits; better versions of what package B found weakest (the guessed kalimba, vibes, marimba, bell, flute and ride, and the house low end, which may be too heavy); and a few wild ones (the user once named "a sick bass with a NES sound, a crazy lead synth"). Each played in a short musical phrase that shows it off (a bass line, a chord progression, a drum loop), not a single note. A proposal that replaces something in the game says so (`replaces`). Proposals are patch files in the batch folder, never in `patches/`.
- [x] Every proposal has been looked at as a spectrogram and its numbers by the agent: nothing clipping, nothing silent, nothing that is plainly broken. The user judges the rest.

Territory: `tools/audition.sh` and whatever it needs under `tools/`, `auditions/`.

### As built by package N4

**Starting it.** `tools/audition.sh` serves the page on `http://localhost:8765/` (the next free port if that one is taken; `--port` for another), on this machine only, and prints the address. It opens nothing and plays nothing: the user opens the address. Ctrl+C stops it. The audio has to exist first: `tools/audition.sh --render 2026-11-27-sounds` (about two and a half minutes on a busy machine).

**The tool** (`tools/audition.py`, Python's standard library only, behind `tools/audition.sh`):

- serving: the page (`tools/audition/`: `index.html`, `style.css`, `app.js`, no build, no outside requests), `GET /api/batches` (every batch as the page shows it, newest first by `date`, then folder name; a batch whose `batch.json` cannot be read is listed with its error), `GET /api/feedback`, `POST /api/feedback` with `{"key": "<batch>/<id>", "verdict"?, "note"?}`, and the files of a batch at `/files/<batch>/<name>`, looked for in `auditions/<batch>/` and then `.shots/auditions/<batch>/`, with byte ranges. A `source` outside the batch folder is served only if some batch names it.
- `--render BATCH [--only TEXT] [--stats] [--jobs N] [--keep-wav]`: every song file in the batch's `songs/` folder becomes `<name>.mp3` (192 kbit/s) and `<name>.spectrogram.jpg` in `.shots/auditions/<batch>/`, with the renderer's numbers in `<name>.txt` (every track's with `--stats`). A song file may carry `"audition": {"tail": 2.5, "bars": 6, "seed": 7, "args": [...]}`, which is taken out before the renderer sees it. Then a `render.sh` or `render.py` at the top of the batch, if there is one, is run with the batch folder and the output folder as its two arguments (for a batch that makes its sound another way). It prints a line per song: length, peak, A-weighted level, and a warning at the ceiling (peak 0.98) or nearly silent (under -50 dBA).
- `--check [BATCH]`: the batch against the format (fields, kinds, unique ids, pictures there); audio not rendered yet is a note, not an error.
- `--self-test`: a server on a scratch folder, tried as the page uses it (listing, a file and part of one, a verdict and a note written to the file, refusals). A second.
- `--page-test`: the page itself, driven in headless Chromium through the DevTools protocol by `tools/audition/test.mjs` (Node, no packages), on a made-up batch of three proposals in a scratch folder: every key, verdicts and notes reaching the scratch `feedback.json`, the A switch, waveforms where there is no spectrogram, a proposal with only a picture, an address opening a proposal, no errors on the page. Chromium runs muted and the page's audio is replaced by an offline one before it loads, so nothing can sound. About ten seconds. Run it after changing anything in `tools/audition/`. Neither test is in `tools/check.sh` (N1's territory); both could be, the page test only where Node and Chromium are installed.
- `--auditions DIR --rendered DIR`: serve or render another folder, for trying the page without touching `auditions/feedback.json`.

**N5's batch** (`2026-11-27-instruments/`, written before the page existed) passes `--check`, shows on the page with its sheets full width and its phrases as takes ("Lofi", "House"), and `tools/audition.sh --render 2026-11-27-instruments` makes its audio from its `songs/` folder like any other batch's.

**What the format gained, all optional, so batches written before the page still work:** an item may have `"group"` (a heading the page puts it and the items after it under: "Lo-fi · bass"); an audio file named `<name>.now.mp3` (or ending `-now`) is "Now in the game", the other side of `<name>.mp3`; an audio file `x.mp3` has its spectrogram in `x.spectrogram.jpg` (or `.png`, `.webp`, `.svg`) beside it, and without one the page draws its waveform; `replaces` is `null` when there is nothing to replace. A take is labelled "Proposal" when its file is named after the item, else by what is left of its name (`wavetable-pad-demo2.mp3` in item `wavetable-pad` is "Demo2").

**The page.** One proposal at a time, big: where it is (batch, group, "12 of 45"), its title, what to listen for, its tags, a round play button, its takes as a switch, the spectrogram as the place to click (it plays from there; the part still to come is a little darker, a white playhead runs over it), what it would replace and what it is made from (a link to the patch file), its pictures full width, the three verdicts and a note. On the left the batches, newest first, each with a thin bar of how many are kept, sent back and thrown, and its proposals under their groups, each with a dot in its verdict's colour (thrown ones struck through) and a mark for a note. Dark, quiet, nothing that moves but the playhead. The keys:

| Key | |
|---|---|
| Space | play, pause |
| J, down | next proposal, and it starts playing |
| K, up | the one before |
| U | next one without a verdict |
| A | the other take, at the same place (proposal and "now in the game") |
| left, right | 3 seconds back, forward (10 with Shift); R from the top; L loop |
| 1 | keep, and on to the next after a moment |
| 2 | improve: the note opens; Enter saves it and goes on |
| 3 | throw away, and on to the next |
| 0, Backspace | take the verdict back |
| N, Enter | write a note: Enter saves and goes on, Shift+Enter is a new line, Esc leaves it |
| ? | every key |

Every take of a proposal is decoded ahead (the next proposal's too, while this one plays) and started together, each through its own gain with only one heard, so a sound starts at once and A switches with a 6 ms crossfade at exactly the same place. Each verdict is posted the moment it is given; a note 0.5 s after the last key, on leaving it, on moving on, and if the tab closes with one unsent (`sendBeacon`). The server writes `auditions/feedback.json` whole each time (to a temporary file, then renamed), read again first so two tabs never undo each other, sorted, two spaces, so it diffs cleanly when committed. An entry has `verdict` only once one is given, `note` only if there is one, and goes when both are taken back. The address names the proposal (`#2026-11-27-sounds/kalimba`), so a reload, or a link from an agent, opens it.

**The first batch** (`auditions/2026-11-27-sounds/`, "Sounds, first batch"): 45 proposals, 65 new patches and 6 kits, made by `make.py` in that folder, which writes the patch and kit files in the game's own formats (`patches/<kind>/`, `kits/`), a song file per phrase (`songs/<id>.json`, and `songs/<id>.now.json` for 23 of them) and `batch.json`. Each new patch is written as the game's closest patch ("base") with its changes, so what is new is easy to read; a kept one is copied into `patches/` or `kits/` as it is. Every phrase plays the proposal alone for two bars and then from the top with a quiet band of the game's own sounds (drums, and the chords or the bass), so it is heard bare and in a mix; kits play their beat for four bars. Lo-fi phrases are in C major over the boot song's changes (Dm9, G13, Cmaj9, Am9) at 80 with the lo-fi master (tape and all); house ones in A minor over Top four (Am9, Fmaj9, Dm9, G6/9) at 122 with the house master; the wild ones at 110 to 150 on a clean master.

| Group | Proposals |
|---|---|
| Lo-fi · keys and pads | Suitcase Rhodes (auto-panning electric piano; A is Dusty keys), Felt piano, Wurly, Tape organ, Dusk pad (A is Warm pad), Soft pluck, Music box |
| Lo-fi · bass | Thumb upright (would replace Mellow bass), Felt sub, Fingered electric bass (slides), Sliding 808 |
| Lo-fi · leads | Kalimba, again; Motor vibes; Flute, with breath (each would replace B's); Warped cassette lead |
| Lo-fi · drums | Vinyl kit (A is Dusty), Brushes (A is Tape), Lo-fi ride (would replace Dusty ride) |
| House · the low end | The low end, lighter (kick and sub together; would replace the Deep kit's kick and the Sub bass), Deep kick, lighter, Round sub, lighter |
| House · bass | Velvet FM bass, Acid line |
| House · keys and pads | Chord memory, warmer (would replace Deep stab), Club organ (House organ), Piano house, Deep Rhodes (Velvet keys), Silk pad (Warm pad), Dub chord |
| House · leads | Marimba, again; Glass bell and Soft bell (two ways to the Dub bell); Glass pluck (Short pluck); Steel pan |
| House · drums | House ride (would replace Ride), Warehouse kit (A is Club), Hand percussion (A is Deep) |
| Wild ones | NES bass, Chip lead, Chip kit (a little console band at 150), Hoover, Crazy lead, Wobble bass, Alien chatter, Theremin |

**How they were checked.** Every phrase rendered and read as numbers (every track's peak, RMS, A-weighted level and energy by band, in `.shots/auditions/2026-11-27-sounds/<name>.txt`) and as a spectrogram, all 68 side by side on contact sheets, and the ones that replace something also alone, with a legend, against what they replace. What that changed: the Vinyl and Brushes kicks were mostly sub and 5 to 7 dB quieter to the ear than the kits they are heard against (pitched up, given body); the first 808 was mostly FM overtones, then one long note sliding about the whole loop, as every tie chained into the next bar (now struck on each beat it should be, sliding while still loud); the wobble sat in the sub (an octave up, the square beside the saw instead of under it); the theremin, music box, piano and organ were 3 to 8 dB hotter than the rest. **Every proposal with a "now" side is within about 1.5 dB of it to the ear**, so the louder one does not win by being louder (the comparisons were up to 5 dB apart before). Final mix numbers: peaks 0.54 to 0.80, -36 to -27 dBA to the ear, nothing near the ceiling, nothing silent.

**What the engine could not do, for the next round of sound design:** no pulse width (the NES pulse is two squares an octave apart, a three-step wave); no pitch envelope (an 808 drop, a zap or a tom sweep on a synth only by sliding between notes); one LFO per track (no vibrato with a filter wobble, no delayed vibrato on the flute); one 12 dB low-pass (no high-pass, band-pass or formants: no choir, no vowels); no decay that follows the key (a marimba or vibraphone rings as long high as low); the cymbal has no bell "ping" and one plain decay (a ride's wash cannot build); drum voices cannot be tuned per hit (one conga pitch per kit); no drive or crush on a track (the crusher is the laptop's, on everything).

**Decisions the user might overturn:** the key map, and that 1 and 3 move on by themselves while 2 stops for a note; that moving on starts the next one playing; the page being dark only; two bars alone then four with the band; a "now" side for new sounds that would not replace anything (Suitcase Rhodes against Dusty keys, the kits against the game's kits), labelled "Now in the game" all the same; levels matched to the ear rather than left at each patch's own; the optional `group` field; 8765 as the port; the JPEG spectrograms (magma, 30 Hz to 14 kHz, log); the names of the proposals.

**What it costs:** rendering the batch, 68 songs with every track's numbers, 2 min 20 s with four at once on a machine shared with six other agents; 25 MB of MP3 and 14 MB of spectrograms in `.shots/`. The page holds each take it has decoded in memory (about 8 MB for a 20 second phrase) and keeps the 18 most recent.

**What nobody has verified:** nobody has heard any of it. The page was driven by `--page-test` and, the same way, through this batch (45 proposals listed, a real phrase decoded, every key), and photographed; the server by `--self-test` and `curl`. Playback in a real browser with a sound card (how instant it feels, whether the A switch is clean to the ear), Safari and Firefox, and the narrow layout are unverified.

## N5. Instrument designs, on paper

The user: "We can design the instruments hardware here too. Some basic idiot proof instruments and some complex ones like the ones we have now. And the sounds it can make. Including some wavetable instruments ... and a Serum instrument."

- [x] A batch of instrument designs for the listening page (`auditions/<date>-instruments/`, in N4's format, kind `instrument`): each one a sheet drawn in code (SVG) of its faceplate as fantasy hardware (pads, keys, knobs, screens, lights, in the spirit of the drum machine and keyboard in the game, the Polyend Play+ and the Roland Fantom the user named), what each control does, who it is for, what it would need from the engine (what exists, what is missing), and how it would feel to play in the room (walk up, focus, the hands).
- [x] The range the user asked for: **simple, idiot-proof ones** (a few controls, impossible to make sound bad: think one-knob basses, chord buttons that only play good chords, a groove toy) and **deep ones** like the instruments in the game now, among them **a wavetable synth** with a big screen of the waves moving (the engine half is N3). Around ten in all, each different in kind, not ten keyboards.
- [x] For each, **the sounds it makes**, rendered with today's engine where it can (the wavetable one waits for N3; N6 renders it), and said plainly where it cannot.
- [x] Our own look, no copying: Serum and the rest are references for ideas only.

Territory: `auditions/<date>-instruments/` only (and a script in it that makes the sheets and sounds). Nothing in the game changes.

### As built by package N5

The batch is `auditions/2026-11-27-instruments/`, in N4's format: `batch.json` (ten items of kind `instrument`), three pictures a design (`<id>.sheet.svg`: the faceplate with every control numbered and what it does; `<id>.room.svg`: the instrument on the DJ stand, seen over it towards the crowd as the game's Tab view shows it; `<id>.card.svg`: the design in words), `designs.md` (all the words in one file, with what the wavetable designs need from N3), and `songs/` (the song files the sounds are rendered from). Nothing in the game changed; the folder has a `.gdignore`, so Godot does not import the SVGs.

`python3 auditions/2026-11-27-instruments/make.py` makes the pictures, `batch.json`, `designs.md` and the song files (about 15 s); `--sounds` also renders the twelve phrases with the game's engine (`tools/render.sh`) into `.shots/auditions/2026-11-27-instruments/<clip>.mp3`, with `<clip>.spectrogram.png` and `<clip>.waveform.png` beside each (a few minutes; `--only <id>` for one design's); `--png DIR` writes a PNG of every picture. The words are in `designs.py`, the drawings in `faceplates.py`, `faceplates_deep.py` and `room.py` on the helpers in `svgkit.py`, the music in `sounds.py`: edit there, never the outputs.

| # | Design | Kind | Plays | Sounds today |
|---|---|---|---|---|
| 1 | Chord Bar: seven chord buttons that only play the key's chords, voice-led, with colour (plain, warm, lush, floaty), rhythm and a strum strip | simple | keys | two phrases (lo-fi, house) |
| 2 | Lug: one dinner-plate knob from SUB to GROWL (fifteen parameters along one path) and eight pads that follow the chord | simple | bass | two phrases; the knob's path is real |
| 3 | Bop Pot: a round pot, four jelly blobs (boom, tak, tss, shake), one BUSY dial over hand-written grooves, a FEEL lever | simple | drums | two phrases (BUSY 1 to 5; FEEL) |
| 4 | Plonk Bars: wooden bars that are only the song's key, two mallets, four sounds, TWO MALLETS harmony | simple | lead | one phrase on four sounds |
| 5 | Wobble Stick: a sprung joystick through the wavetable and the filter, WOMP in time | simple | bass | a stand-in only (a filter wobble); waits for N3 |
| 6 | Tank: the deep wavetable synth, a glass tank of waves standing at its back, two oscillators, three envelopes, two LFOs, modulation patched with noodles | deep | any synth part | none: waits for N3, N6 renders it |
| 7 | Squelch 16: an acid bass sequencer of sixteen sliders (the line you see), slide, accent, up, five knobs, a DICE | deep | bass | two phrases (acid line, three dice rolls) |
| 8 | Mouth Choir: five alien heads that sing the chords, a VOWEL slider | in between | keys | none: needs vowels (N3's tables or a formant filter) |
| 9 | Grab-Loop: grabs a bar of the party onto tape and chops it onto sixteen pads | deep | a new sample track | none: the engine plays no recorded sound |
| 10 | Crank: a music box whose crank plays an arpeggio of the chord, in time | in between | lead | two phrases (four shapes; house glass) |

**Decisions the user might overturn.** The ten themselves, their names and which are simple. The guard rails of the simple ones live in the game, not the engine (the knob that moves fifteen parameters, the grooves written by hand, the chords that only fit), as `CLAUDE.md` asks. Each design plays one of the engine's eleven tracks, so today it would take a part from the party's instruments; all at once needs more tracks. A Tank sound is a synth patch with wavetable knobs, so cartridges stay one kind per part. Chord buttons carry words for how they feel (HOME, SOFT, DREAMY, HOPEFUL, TENSE, SAD, STRANGE) and the chord's name small. Rhythm choices are amber on every instrument, the computer's keys green, as on the gear. The phrases have a quiet beat (and chords or a bass) under the instrument, so it is heard in a song. The Chord Bar's voice leading (the stack nearest the last chord, rootless ninths over a low root), the Lug's path (Sub bass, Round bass, Pluck bass, a resonant rubber and a growling Reese, frequencies moved on a log scale), the five lo-fi grooves of BUSY, the DICE's rules and the music box sound are first guesses written in `sounds.py`. The room pictures are drawn in SVG, not made in the engine.

**What it costs.** Nothing in the game. The pictures are 2.1 MB of SVG in all (the room pictures 100 to 215 KB each, the crowd and the floor; the cards about 13 KB). The phrases: master peaks 0.48 to 0.80, about -24 to -33 dBA to the ear (the shipped songs are -27 to -30); each was looked at as a spectrogram and its numbers.

**For N6.** The Wobble Stick's real sound (the stick through a table, WOMP at 1/4, 1/8, 1/16, 1/8T), the Tank's demos (glassy lo-fi keys, a house bass whose wave moves with every note, a pad sweeping the whole table over four bars, a wide unison lead) and, if N3 has vowel tables, a first Mouth Choir (a chord held with the vowel swept). What each needs from N3 is at the top of `designs.md`.

**Not verified.** Nobody has heard a phrase or seen the pictures on N4's page, which is not on this branch: the batch follows the format in this file, and the spectrograms are named `<clip>.spectrogram.png` beside the MP3, a guess at what the page looks for. The SVGs ask for Open Sans (Noto Sans and DejaVu Sans after it); a browser without them falls back to its own sans. The renders of today's engine stand in for the instruments' own behaviour: the Lug's knob is sections of two bars with its path at five points (a hand would turn it smoothly), the Squelch's cutoff steps up every two bars, the Crank's arpeggio is written as notes.

## N6. Wavetable sounds (after N3 and N4 are merged)

- [x] A batch of wavetable sounds for the page: basses, leads, pads, plucks, for lo-fi and house and beyond, each in a short phrase, using N3's tables and modulation; and the demo sounds of N5's wavetable instrument.

Territory: `auditions/<date>-wavetables/`.

### As built by package N6

**What it is.** `auditions/2026-11-27-wavetables/`, "Wavetable sounds": 33 proposals on the listening page, made by `make.py` there in N4's way (each sound a game patch, its `base`, with its changes; a phrase song per proposal; `batch.json`), and the Tank's and the Wobble Stick's own sounds in N5's batch. `python3 auditions/2026-11-27-wavetables/make.py` writes the 33 patches (`patches/synth/`), 44 songs (`songs/`, eleven with a `.now` side) and `batch.json`; `tools/audition.sh --render 2026-11-27-wavetables` makes the audio (about a minute with six at once). In `make.py` a choice can be named: `wave_table="fold"`, `wave_lfo_sync="1/8"`, `osc1_shape="wavetable"`.

The phrases are the first batch's, so the two batches sound like one family: lo-fi in C major over the boot song's changes at 80 with the lo-fi master, house in A minor over Top four at 122 with the house master, the sound alone for two bars (four for the pads whose movement takes four) and then from the top with a quiet band of the game's own sounds. Beyond those, each brings its own: a half-time beat at 140 for the wobbles, a two-step at 132, the game's drum and bass line at 174, a trance tune at 138, the chip tune at 150.

| Group | Proposals (A: a "now" side) |
|---|---|
| Lo-fi · keys and pads | Bent keys (A: Dusty keys), Glass keys, Drawbar swell, Drift pad (A: Warm pad), Hum pad |
| Lo-fi · bass | Warm wave bass (A: Mellow bass), Crushed bass |
| Lo-fi · leads and plucks | Wooden pluck, Vowel lead, Hollow lead |
| House · bass | Sub with grit (A: Sub bass), Drawbar organ bass (A: Organ bass), Deep reese (A: Reese bass), Acid in the wave, Talking bass |
| House · keys and pads | Wave stab (A: Deep stab), Drawbar organ (A: House organ), Pulse pad (A: Warm pad), Jet pad, Supersaw chords |
| House · leads and plucks | Vowel pluck, Folded pluck (A: Short pluck), Sync lead |
| Beyond · bass | Growl wobble (1/8, then 1/16 and 1/8T), Yoi bass, Snarl bass, Rolling reese (A: Reese bass, on the game's drum and bass line) |
| Beyond · leads and wild ones | Supersaw lead, Chip bass, stepped (the console's 16-step triangle), Chip lead, duty flip, Alien choir (a first Mouth Choir), Drops, Crumbling arp |

**How they move**, since that is what a wavetable is for, and each `about` says where to hear it: the position's envelope inside every note (keys and plucks struck bright that relax, a bass that snarls open, a drawbar organ that pulls its drawbars out while the chord is held, a drop whose ringing rises); the position's LFO locked to the song across bars (pads that drift through a table every two or four bars, a comb that flies like a jet, a pulse that narrows and widens, an arp that crumbles over each bar, wobbles at 1/8, 1/16, 1/8T, a yoi on every beat); velocity, so accents reach further into the table; and unison (supersaws of seven and eight, a reese of three or four, two copies a few cents apart for shimmer). All fourteen tables are used, `fm` only in the Tank's bass. Every low end is a classic sine on the second oscillator under the wave, since a track has one table.

**The Tank and the Wobble Stick** (`auditions/2026-11-27-instruments/`, its `sounds.py` in its own style, `designs.py` for their two cards): the Wobble Stick's stand-in is gone; it has three phrases on one riff at 140: WOMP at 1/4, 1/8, 1/16 and 1/8T on its GRITTY table; WOMP at 1/8 on each of its four tables, GLASSY, VOWEL, GRITTY and HOLLOW (N3's `fold`, `vowels`, `growl`, `comb`: the stick's TABLE choices, a decision the user can overturn); and a hand on the stick, written as two slow LFOs (the wave every two bars, the filter every four). The Tank has the four N5 asked for, each with the "noodles" today's engine has (one table, ENV 2 and LFO 2 on the position, VELO, unison): glassy lo-fi keys with the POSITION knob turned up after four bars, a house bass on the `fm` table whose wave moves with every note and then also with a random LFO on sixteenths, a pad sweeping the whole `fold` table down over four bars and back up over four, a lead of six detuned pulses whose width moves every half bar. `tools/audition.sh --render 2026-11-27-instruments` (or N5's `make.py --sounds`) renders them.

**How they were checked.** Every phrase as numbers (each track's peak, RMS, level to the ear and bands, `--stats`), every sound alone as a spectrogram, the bright and high ones also on a linear scale at a low master volume (no line goes the wrong way: nothing aliases), and the eleven most likely to click (the yoi's jump, the Tank's random LFO and its section change, the wobbles' rate changes, the pads' releases) through a peak detector on the second difference (nothing found but each wave's own edge once a cycle and the lo-fi master's crackle). What looking changed: Warm wave bass, Crushed bass and Sub with grit came out nearly pure sines (their grit 40 dB down), so their positions went up and their filters opened; Bent keys' strike reached only 1.1 kHz (more bend, longer); the `reso` table rings at most at the 16th harmonic, 880 Hz on an A1, so Acid in the wave went up an octave; Sync lead sat 6 dB under the other leads; Drops' falling ring was too quick to hear as one, so it rises now, as a drop's bubble does; the Tank's pad flashed bright in its tail, where its LFO started a new cycle after the last chord (it now ends at the bright end, and the new cycle takes it soft); the "now" pairs were up to 6 dB apart. **Every "now" pair is within 1 dB to the ear**, except Warm wave bass, 2.2 dB under Mellow bass to the ear and 2 dB over it in RMS (it is darker; matching the ear would have made it boom). Final mixes: peaks 0.55 to 0.81, -27.0 to -33.7 dBA (the first batch: -27 to -36); the Tank's and Wobble Stick's phrases: peaks 0.48 to 0.69, -26.9 to -30.8 dBA.

**Decisions the user might overturn:** the 33 and their names; reusing the first batch's phrases; four bars alone for the pads that need them; `replaces` set for the eight whose job is a game sound's (Mellow bass, Sub bass, Organ bass, Reese bass, Deep stab, House organ, Warm pad, Short pluck), a "now" side without it for Bent keys, Drift pad and Rolling reese; levels matched to the ear (Warm wave bass the exception, above); the sine under every bass; the vowel sounds played an octave under the tunes they share with the first batch, where vowels are truest; the yoi made with a falling saw, whose jump back to ee at each beat is the "y" (it may tick); the Wobble Stick's four tables; the Tank's demos written with what the engine has today, a part each.

**What it costs.** Nothing in the game. 33 patch and 44 song files in the batch folder (0.9 MB, mostly notes); rendering the batch with every track's numbers, a minute with six at once on a shared machine; 28 MB in `.shots/auditions/2026-11-27-wavetables/`. In the engine, by N3's table (a voice of eight copies about 0.47 % of a core): the heaviest is Supersaw chords, four notes of seven copies, with the ones still ringing about 3 % of a core.

**Limits.** The vowels are true at A2 and move with the pitch: the choir and the vowel leads sound smaller than a person, and the talking basses darker. The position's LFO is the track's: a wobble does not start again with each note. The hand on the Wobble Stick and the Tank's knob are written as LFOs and sections, not moved by a hand.

**What the engine lacked**, for the next round of engine work, most wanted first:

1. Formants apart from the pitch (a formant filter, or a vowel table that keeps its formants where they are): choirs, vowel leads and the Mouth Choir need it.
2. An LFO that starts again with every note (key sync, one per voice), and a start phase: a wobble cannot begin each note the same way, sine and triangle start halfway, and a sweep cannot start at the bottom.
3. More than one source on the position at once with shapes of their own (the Tank's noodles: an envelope, two LFOs, velocity, a modulation matrix), and slower locked LFOs (8 and 16 bars) and a random that glides, for long pads; the random LFO now steps.
4. Envelope shapes: decays fall exponentially to a 60 dB time, so the position cannot move evenly through a bar (only the attack is straight), and there is no delay or hold.
5. A `reso` table that rings higher than the 16th harmonic (880 Hz on a low A), so a resonant sweep works on a real bass line.
6. A position that snaps to frames, for chip duty flips that land on true pulse widths rather than blends of two.
7. A sub oscillator of its own (the second oscillator is spent as a sine sub in nearly every bass here), a second table, unison on the second oscillator.
8. A high-pass and a band-pass filter and drive on a track (N4 asked too): growls and reeses want drive after the filter, pads want thinning.
9. The position following the key, so a bright table does not turn shrill up the keyboard.

**What nobody has verified.** Nobody has heard any of it: the sounds are judged from pictures and numbers. Whether a vowel reads as a vowel, whether the growl is nasty enough, whether the supersaws are wide or merely loud, and whether the yoi ticks are the user's to say.

**Found on the way, not fixed.** ffmpeg's `showspectrumpic` draws its log frequency scale wrongly at some sizes: at 1000x500 a 100 Hz tone lands near 450 Hz and 1 kHz near 1.4 kHz (900x900 with `start=30` is wrong too); `tools/render.sh`'s 1200x600 and the page's 1600x400 are right. Running N5's `make.py` rewrites nine of its other song files with N3's fifteen `wave_*` knobs at their defaults (the game's patches gained them): the sound is the same, and those files were left as N5 committed them.

**Edits outside the territory:** in N5's batch only its two wavetable designs: `sounds.py` (the Wobble Stick's songs rewritten, the Tank's added, their clips), `designs.py` (their "sounds" and "listen to", the Wobble Stick's stand-in tag), one sentence of `make.py`'s batch text, and what `make.py` makes of them (`batch.json`, `designs.md`, `tank.card.svg`, `wobble-stick.card.svg`, seven new song files, the stand-in's song removed). Docs: this section and a status line, `docs/roadmap.md`, `CLAUDE.md`.

## Order

N1, N2, N3, N4 and N5 start at once, each in its own worktree; F and G of iteration 5 are still running beside them. N6 starts when N3 and N4 are merged. The lead merges each when it hands back and the full check passes on `main`; N2 is merged only if the near look is unchanged, otherwise it waits on its branch for the user.

## Status

- 2026-11-27, night: N1 to N5 started.
- 2026-11-27, night: N4 done on its branch: the listening page (`tools/audition.sh`, then open `http://localhost:8765/`) and a first batch of 45 sounds for lo-fi, house and a few wild ones, 23 of them with the game's current sound on the other side of A. See "As built by package N4".
- 2026-11-27: N5 done on its branch: ten instrument designs on paper (`auditions/2026-11-27-instruments/`), five simple, two in between and three deep among them the Tank, each with a faceplate sheet, a picture on the DJ stand and its words, and twelve phrases rendered with today's engine for seven of them. See "As built by package N5". Nobody has heard or seen any of it.
- 2026-11-27, night: N3 done on its branch: a wavetable oscillator in the synth (either oscillator, fourteen tables made in code, band-limited per octave, a position moved by velocity, an envelope and an LFO that can lock to the song, unison up to eight copies spread in stereo), what it plays reported to the binding for a screen, and every classic sound bit for bit as before. See "As built by package N3".
- 2026-11-27, night: N6 done on its branch: 33 wavetable sounds on the listening page (`auditions/2026-11-27-wavetables/`: lo-fi and house keys, pads, basses, leads and plucks, and beyond: wobbles, a yoi, a reese for drum and bass, supersaws, a console duo, a first alien choir), eleven against the game's sound at the same loudness, and the Tank's four and the Wobble Stick's three sounds in N5's batch. Checked by numbers and spectrograms; nobody has heard them. What the engine lacked for sound design is listed for the next round. See "As built by package N6".
