# Iteration 2: real notes, and a groovebox you can write lo-fi on

## Goal

After this iteration the user can sit at the groovebox and write a nice chill lo-fi track from nothing: held chords with a warm electric-piano sound, a round bass, a melody, drums that swing and breathe, over a few bars, with some tape character over the whole thing.

Lo-fi is the target because it needs everything the first prototype lacks. None of it is lo-fi-specific; it is the general note, sound and pattern machinery every later genre will use.

## What the first prototype cannot do

- Every note is a pluck: nothing can be held.
- One note at a time per track: no chords.
- No feel: no swing, no loud and soft hits.
- One fixed sound per track.
- One bar.
- Notes are rows of one hard-wired scale.

## Decisions

These are the contracts between the work packages. If one turns out wrong while implementing, change it, say so in your report, and update this file.

### Tracks

Six, in this order. The order is the track index everywhere.

| Index | Id | Kind | Plays |
|---|---|---|---|
| 0 | `kick` | drum | one sound, velocity |
| 1 | `snare` | drum | one sound, velocity |
| 2 | `hat` | drum | one sound, velocity |
| 3 | `bass` | synth | notes with pitch, velocity and length |
| 4 | `keys` | synth | the same, mostly chords |
| 5 | `lead` | synth | the same |

All three synth tracks are the same polyphonic instrument with different settings. Keep the code a table of tracks so more can be added later.

### Notes

- A pattern is up to 64 steps (4 bars of sixteenths). Its length is 16, 32 or 64 steps and is the same for all tracks.
- A note is `(step it starts on, pitch as a MIDI number, velocity 1 to 127, length in steps, chance)`. Synth tracks can start up to 6 notes on the same step. Drum tracks use only the step, the velocity and the chance.
- **Chance** is the probability that the note plays each time the pattern comes round, 1 to 100 percent, default 100. It works on synth notes as well as drum hits. The random source is seedable, so tests and offline renders are repeatable.
- Notes are real pitches, not rows of a scale. The key only exists in the game, for highlighting and helpers.
- **Swing** is one amount for the whole song, from 0 (straight) to 1 (triplet feel): it delays every second sixteenth. A note's end swings the same way as a note's start.
- Timing stays counted in samples and exact. The existing timing tests must keep their precision.

### How the game hands notes to the engine

Keep the existing style: `Controls` is all atomics, the audio thread never allocates, locks or waits. Use a fixed grid of atomic slots (track × step × note slot), each packing pitch, velocity and length. An edit is a handful of atomic stores. Do not build a message queue for the pattern.

As built: a slot is 64 bits. Pitch, velocity, length and chance take a byte each in the lower half (a velocity of 0 marks an empty slot); the upper 32 bits are spare and written as zero, kept for the per-note fields of the next iteration (a timing nudge and a repeat count).

Live playing (a key held down) is different: it needs note-on and note-off at any moment. Give it a small fixed-capacity lock-free queue of live events.

### Parameters, and how the core groovebox keeps up with the engine

Every knob the engine has is a named parameter with a range. There are two sets: global ones (tempo, swing, pattern length, master filter, effects, tape) and per-track ones (the sound of that track, its level, pan and sends).

The engine describes itself. `GrooveboxStream.describe()` returns every parameter with its name, a short label, a group (such as `osc`, `filter`, `amp`, `lfo`, `send`), minimum, maximum, default, and whether a knob should move through it linearly or exponentially. Rust is the single source of truth for this.

The core groovebox builds its knobs from that description. So a parameter added to the engine shows up in the core groovebox with no UI work, which is what "they grow together" means in practice. Hand-made controls can replace generated ones wherever that makes a better instrument.

The engine takes physical units and stays neutral. Guard rails ("helping wheels") belong to the game.

### What the sounds must be capable of

With settings alone, no code changes, it must be possible to get at least:

- a soft, dusty kick and a punchy one
- a snappy snare and a quiet rim-like one
- a closed hat that responds to velocity
- a round bass that holds a note
- an electric-piano-like sound for chords (simple two-operator FM is the usual way)
- a warm pad
- a soft lead and a bright pluck

That means, for the synth: a few oscillator shapes, a second oscillator with detune, FM between them, a low-pass filter with its own envelope, an attack-decay-sustain-release envelope for loudness, velocity affecting loudness and brightness, and one LFO that can move pitch, filter or loudness (rate in Hz or locked to the tempo). For the drums: enough per-drum parameters to move between the pairs above.

Over the whole mix: the existing filter, echo and stutter, plus a reverb, plus a "tape" section (slow pitch wobble, hiss or crackle, saturation). Lo-fi depends on those last two.

Everything is our own code. No GPL sources, no ports of GPL code. The licence gate in `tools/check.sh` stays.

### Binding API

`GrooveboxStream` as built by package A (`audio/godot/src/lib.rs`). Every call is safe from any thread and returns at once; a change is heard from the engine's next mix block (about 10 ms). Tracks are numbers, 0 to 5, in the order of the table above.

**Describing the engine**

- `describe() -> Dictionary`:
  - `globals`: Array of parameter dictionaries.
  - `tracks`: Array of `{index: int, id: String, label: String, kind: String, params: Array}`, in engine order. `kind` is `kick`, `snare`, `hat` or `synth`. `params` are parameter dictionaries whose `default` is that track's own.
  - `max_steps` (64), `steps_per_beat` (4), `steps_per_bar` (16), `notes_per_step` (6), `voices` (12, per synth track).
  - A parameter dictionary is `{name, label, group, min, max, default, curve, unit, choices}`. `curve` is `"lin"`, `"exp"` (move the knob evenly in ratio; `min` is above zero) or `"step"` (whole numbers only). `choices` is a `PackedStringArray` naming each value of a stepped parameter from `min` up, or empty. `unit` is `Hz`, `s`, `st` (semitones), `ct` (cents), `oct`, `BPM`, `steps` or empty.
- `get_track_count() -> int`

**Transport**

- `set_playing(on)`, `is_playing() -> bool`. Starting always begins at step 0, even if a stop and a start arrive between two mix blocks. Stopping lets go of the notes the pattern was holding; they fade with their own release.

**Parameters**

- `set_global(name, value) -> bool`, `get_global(name) -> float`. Tempo, swing and pattern length are global parameters too (`tempo`, `swing`, `length`).
- `set_track_param(track, name, value) -> bool`, `get_track_param(track, name) -> float`
- Setters clamp to the range, round a stepped parameter, and return false for an unknown name or track. Getters return NaN for those.
- `reset()`: every parameter back to its default, every pattern empty, every sounding note let go. The clean slate to load a song onto, since a song file only lists what differs from the defaults.

**The pattern**

- `set_step_notes(track, step, pitches, velocities, lengths, chances)`: replaces every note that starts on that step. Four `PackedInt32Array`s, one entry per note. `lengths` and `chances` may be shorter than `pitches` or empty: a missing length is 1, a missing chance 100, a missing velocity 100. Empty `pitches` clears the step. At most 6 notes are kept. A drum track plays the first note only and uses its velocity and chance.
- `clear_track(track)`
- `set_seed(seed)`, `get_seed() -> int`: the dice for notes with a chance below 100. They are thrown afresh from the seed every time the sequencer starts, so the same seed plays the same song. The default is fixed; the game sets a new seed when it wants a different take.

**Playing by hand** (independent of the pattern and of the transport)

- `note_on(track, pitch, velocity) -> bool`, `note_off(track, pitch) -> bool`. On a drum track `note_on` is a hit and `note_off` does nothing. `note_off` only ends notes started by `note_on`, never the pattern's.
- `play_note(track, pitch, velocity, steps) -> bool`: a note that lets go by itself after that many sixteenths at the current tempo. For "placing a note plays it" and for pads.
- `all_notes_off() -> bool`: the panic button.
- These go through a queue of 64 events that the engine empties once per mix block. They return false if the event was dropped (no such track, or the queue is full).

**What is playing**

- `get_state() -> Dictionary`: `playing`, `step` (place in the pattern, -1 while stopped), `bar` (from 0), `beat_phase` (0 to 1; runs evenly, swing does not bend it), per track `levels` (`PackedFloat32Array`: the loudest the track's envelope got during the last block, after velocity and level, 0 to 1), `notes` (`PackedInt32Array`: last pitch, -1 if none yet) and `voices` (`PackedInt32Array`: how many are sounding), `cutoff` (master filter in Hz, as applied), `fx` (0 to 1), `peak` (loudest output sample of the block), `frames_rendered`, `block_frames`.

**Where this departs from the first draft**

- The engine loops any `length` from 1 to 64 steps. Offering only 16, 32 and 64 is the game's choice.
- `play_note`, `all_notes_off`, `reset`, `set_seed` and `get_seed` are additions.
- `levels` is the peak over the block rather than the value at its end, so a short hat is not missed.

### Parameters

`tools/render.sh --describe` prints every parameter as Markdown tables (name, label, group, range, default, curve, unit, choices), straight from the engine, and `--describe-json` prints the same as JSON in the shape of `describe()`. Run it rather than trusting a copy. What the tables do not say is what each one does:

Times for anything that fades (`decay`, `release` and the like) are the time to fall by 60 dB, which is roughly "until it is gone".

**Global**

| Group | Names | What they do |
|---|---|---|
| `song` | `tempo`, `swing`, `length` | BPM; 0 straight to 1 triplet; pattern length in steps |
| `master` | `volume`, `cutoff`, `resonance` | Output level before the soft ceiling; the low-pass filter over everything |
| `perform` | `fx` | 0 off, 1 the held stutter |
| `echo` | `echo_time`, `echo_feedback` | Left echo time in steps (right is twice it); how much it repeats |
| `reverb` | `reverb_time`, `reverb_damp`, `reverb_level` | Tail length in seconds; how fast the tail loses treble; how loud the reverb is |
| `tape` | `tape_wow`, `tape_flutter`, `tape_drive`, `tape_hiss`, `tape_crackle` | Slow pitch drift (about 1 % at full); fast pitch shiver; saturation; hiss level; crackle amount. All 0 is a clean, exact pass-through. Hiss and crackle sound even when the song is stopped |

**Every track** (`mix` and `send` groups)

`level`, `pan` (-1 left to 1 right), `echo` and `reverb` (sends, after the level), `duck` (how far each kick pushes this track down for a moment), `vel_amp` (how much velocity changes loudness: 0 not at all, 1 fully).

**Kick**: `pitch` (where it settles, Hz), `sweep` (how many semitones above that it starts), `sweep_time`, `attack` (softens the front), `decay`, `drive` (saturation), `click` (noise on the front), `tone` (low-pass over the drum). Low sweep, some attack and a low tone is a soft dusty kick; a big fast sweep with drive and click is a punchy one.

**Snare**: a pitched body (`pitch`, `sweep`, `sweep_time`, `body` level, `body_decay`) under noise (`noise` level, `noise_decay`, kept between `noise_low` and `noise_high`). A high, short body with little noise is a rim.

**Hat**: `decay`, `tone` (everything below is cut), `high_cut`, `metal` (0 noise, 1 a metallic cluster of square waves).

**Synth** (bass, keys, lead)

| Group | Names | What they do |
|---|---|---|
| `osc` | `osc1_shape`, `osc1_level`, `osc2_shape`, `osc2_level`, `osc2_semi`, `osc2_detune` | Two oscillators (sine, triangle, saw, square). The second is tuned relative to the note in semitones and cents |
| `osc` | `fm`, `fm_env`, `fm_decay` | How strongly oscillator 2 bends the phase of oscillator 1 (two-operator FM; it does so even with `osc2_level` at 0); how much of that fades after the note starts (0 none, 1 all); how fast. An electric piano is sine into sine at the same pitch, `fm` about 1.5, most of it fading |
| `osc` | `noise` | White noise into the filter |
| `filter` | `cutoff`, `resonance`, `filter_env`, `filter_attack`, `filter_decay`, `filter_sustain`, `filter_release`, `filter_key` | Low-pass filter; how many octaves its own envelope opens it; that envelope; how much the cutoff follows the note (1 keeps the tone even up the keyboard, pivoting on middle C) |
| `amp` | `attack`, `decay`, `sustain`, `release`, `vel_tone` | Loudness envelope. With `sustain` at 0 it is a pluck and frees its voice by itself. `vel_tone` is how much velocity changes brightness (filter and FM) |
| `lfo` | `lfo_shape`, `lfo_rate`, `lfo_sync`, `lfo_pitch`, `lfo_filter`, `lfo_amp`, `lfo_pan` | One LFO per track. `lfo_sync` at 0 runs at `lfo_rate` Hz; otherwise one cycle lasts that stretch of the song and stays locked to it. The last four are how far it moves pitch (semitones), filter (octaves), loudness and stereo position |

Each synth track has 12 voices. A note at a pitch that is already sounding takes over that voice; when all are busy the quietest released voice goes first, then the oldest.

### Song files

One JSON format, read and written by the game and read by the offline renderer. It is what makes templates, saving, demos and "let an agent hear this song" the same thing.

```json
{
  "format": 1,
  "name": "Lo-fi starter",
  "tempo": 78,
  "swing": 0.35,
  "length": 64,
  "key": { "root": 0, "scale": "major" },
  "params": { "cutoff": 9000.0 },
  "tracks": [
    {
      "id": "keys",
      "patch": "Dusty keys",
      "params": { "level": 0.5 },
      "notes": [[0, 62, 90, 14], [0, 65, 80, 14]]
    }
  ]
}
```

- `params` are engine parameters by name; anything missing is the engine's default. An unknown name is an error in the renderer and a warning in the game.
- `notes` are `[step, pitch, velocity, length]`, with an optional fifth number: chance in percent. Missing means 100.
- `key.root` is a pitch class, 0 for C to 11 for B. The engine ignores `key`.
- `patch` is only a label for display. The song carries its own parameter values and does not depend on the patch file.
- Templates that ship with the game live in `res://songs/`. Songs the player saves live in `user://songs/`.

As built by package A:

- `tempo`, `swing` and `length` sit at the top level; everything else global goes in `params`.
- The renderer and the engine's tests read strictly: an unknown parameter or track, a value outside its range, a note outside the pattern, more than 6 notes on a step of a synth track or more than 1 on a drum track are all errors that name the place. The game should clamp and warn instead.
- A drum note still has four numbers; pitch and length are ignored (the shipped files write 60 and 1).
- The shipped songs name their scale `major` or `minor_pentatonic`. Package B picks the full list of names; keep those two.
- The three templates list all six tracks with every parameter of each sound written out, so they read the same whatever the engine's defaults become.
- `songs/empty.json`, `songs/starter.json` and `songs/lofi.json` are generated by `tools/make_songs.py` from the patch files plus notes written by name in that script. Edit them there and rerun it; it overwrites the three files.

### Patches

A patch is a named set of parameter values for one kind of track: `res://patches/<kind>/<name>.json` with `{"name", "for", "params"}`, where `for` is `synth`, `kick`, `snare` or `hat`. Choosing a patch copies its values onto the track.

As built by package A: a patch lists every parameter of its kind except `pan` and `duck`, which belong to the song. So choosing one never leaves part of the previous sound behind, and never moves the track in the mix other than its level and sends. A test enforces this for every file under `patches/`. The first set:

| Kind | Patches |
|---|---|
| `kick` | Punchy kick (the first prototype's), Dusty kick |
| `snare` | Snappy snare (the first prototype's), Dusty snare, Rim |
| `hat` | Closed hat (the first prototype's), Soft hat, Metal hat |
| `synth` | Pluck bass and Bright pluck (the first prototype's bass and lead), Round bass, Dusty keys (the electric piano), Warm pad, Soft lead |

The engine's own defaults for the six tracks are Punchy kick, Snappy snare, Closed hat, Pluck bass, Dusty keys and Bright pluck, also enforced by a test.

### The key, in the game

- The song has a key: a root and a scale (at least major, natural minor, dorian, mixolydian, and the two pentatonics).
- The piano roll shows every note. Notes in the key are highlighted and the root is marked more strongly. Out-of-key notes are dimmer but fully usable. This is the model Ableton users know from its scale mode, including a **fold** toggle that hides the rows outside the key for when you want them out of the way.
- A chord helper: with it on, placing a note places the chord built on that note from the key's own notes, as a triad, a seventh or a ninth. This is how someone with no theory gets lo-fi chords.

### Many instruments, one song

Anything that plays or edits goes through `Music` and nothing else: the panel today, or an instrument lying in the room later. Keep that interface small and free of UI concerns: play a note, release a note, edit the song, turn a parameter.

## Work packages

One agent each, in this order, because they share one working tree. Each ends with `tools/check.sh` passing, this file's "Status" updated, and a report of what was verified, what was not, and what was decided.

### A. Engine, binding, sounds and the renderer

Everything under `audio/`, plus `res://patches/` and `res://songs/`.

- The note model, pattern length, swing, velocity and note lengths in the sequencer.
- Six tracks; the polyphonic synth; drum parameters; the parameter system and `describe()`.
- Reverb and the tape section.
- The binding API above.
- The renderer reads a song file: `tools/render.sh --song songs/lofi.json`. Keep its pictures; add whatever numbers help judge a mix (peak and loudness per track, for instance).
- A first set of patches covering the list above, and three songs: `songs/empty.json`, `songs/starter.json` (the first prototype's loop), and `songs/lofi.json` (four bars, around 78 BPM, swung, seventh chords on the keys, bass, a sparse melody, soft drums, tape on). Tune them with the renderer. They are a starting point for the user's ears, not finished work.
- Tests in the existing style: exact timing with and without swing, note length, polyphony and voice stealing, velocity, parameters clamped and described consistently, every song in `songs/` renders in range and audibly on each track it uses, no allocation in `render`.
- The Godot side must keep loading: update `src/music/music.gd` only as far as needed to compile and play the starter song through the new API. Package B rewrites it properly.

If time runs short, the order to protect is: notes and timing, the synth, parameters and `describe()`, the song renderer, reverb, patches and songs, the LFO, tape.

### B. The song in the game

`src/music/`, the tests, and only what the room needs to keep working.

- `Song`, `Track`, `Note` and the key as described; loading and saving song files; patches.
- `Music` drives the new engine API and still publishes what is heard. It gains live playing (`note_on`, `note_off`) and parameter access by name. The game boots into `songs/lofi.json`.
- Live recording, if it fits: with the loop running and record armed, played notes are written into the pattern at the nearest step, with the length they were held.
- The room: keep it working with six tracks and give the keys track one simple reaction. Nothing more; it is a test room.
- The panel may be left basic but must not be broken: package C replaces it.

### C. The core groovebox, as gear

`src/ui/`, and screenshots to check it.

The user wants to build songs with gear, not in an Ableton-style window: "I love the idea of using gear instead of programming something in an imaginary DAW." So this is the front of a piece of hardware, drawn flat for now, and it should think like hardware: a pad matrix, a row of encoders, buttons, a small display, pages instead of scrolling canvases. It is fantasy gear, so it can have more pads and a better display than anything real, but it should still feel like a thing with buttons. Push, the Deluge, the OP-1 and Sloop are inspirations for the idiom, not designs to copy.

- **Notes on a pad matrix** for synth tracks: columns are steps, rows are pitches, every pitch has a pad. Pads for notes in the key are lit, the root more strongly; pads outside the key are dark but work the same. A fold button leaves only the key's rows. Buttons move up and down in pitch and between bars. Press a pad to place a note and hear it; press again to remove it. There must be a hardware-like way to set a note's length, velocity and chance (hold a pad and press another, hold a pad and turn an encoder, or better).
- **The chord helper** as a button: with it on, placing a note places the chord built on it from the key's own notes, as a triad, a seventh or a ninth.
- **Drums:** a plain row of 16 pads per drum voice with velocity and chance. Keep it plain: the dedicated drum machine is the next iteration, so anything fancy here would be built twice.
- **Song controls:** tempo, swing, pattern length, key, play and stop, and a way to start from a template, save and load.
- **Encoders:** a bank of encoders that pages through every parameter the engine describes for the selected track, grouped, with the display showing names and values, plus a way to choose a patch. A master page does the same for the global parameters.
- **Playing live** from the computer keyboard, laid out like Ableton's (A W S E D F T G Y H U J K for one octave, Z and X to change octave), behind a toggle, since those keys do other things when it is off.
- It needs more room than the first panel. A compact state for performing with the room visible and a larger one for writing is one way; decide and show it in screenshots.
- The lights matter: pads and display should move with the music.

## Status

- [x] A. Engine, binding, sounds and the renderer (2026-11-25). Verified by tests, renders and numbers only: nobody has listened to any of it yet. `src/music/` still holds the first prototype's one-bar, row-based song, driving the new API just enough to play.
- [ ] B. The song in the game
- [ ] C. The core groovebox panel
