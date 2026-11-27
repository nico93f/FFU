# Iteration 2: real notes, and a groovebox you can write lo-fi on

> **Since iteration 3** (`docs/specs/03-gear-in-the-world.md`, "As built by package A") the engine has eleven tracks, not six: eight drums (`kick`, `snare`, `clap`, `hat`, `open_hat`, `tom`, `perc`, `cymbal`) and then `bass`, `keys`, `lead`, so the three synths are tracks 8, 9 and 10. A note also has a nudge and a repeat count, every track has `swing`, `offset` and `mute`, and there are fills, rolls and kits. This document is still the reference for everything else, and has been corrected below where iteration 3 changed what it says. Read "0 to 5" and "six tracks" in the older passages as history.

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

Iteration 3 added five drums to that table; see the note at the top.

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

`GrooveboxStream` as built by package A (`audio/godot/src/lib.rs`). Every call is safe from any thread and returns at once; a change is heard from the engine's next mix block (about 10 ms). Tracks are numbers in the engine's order (0 to 10 since iteration 3). Since iteration 5 a track has a length of its own, a set of tracks can be handed over on a bar line, and a stream can follow another's clock: those calls are listed in `docs/specs/05-cartridges.md`, "As built by package A". Since package N3 of the night work `get_state()` says which wavetable each track plays and where in it (`wave_tables`, `wave_positions`, and per voice `wave_voices`), and `wave_frame` and `wave_frames` draw a table's frames: see `docs/specs/07-night-work.md`, "As built by package N3".

**Describing the engine**

- `describe() -> Dictionary`:
  - `globals`: Array of parameter dictionaries.
  - `tracks`: Array of `{index: int, id: String, label: String, kind: String, color: Color, home_pitch: int, chokes: String, params: Array}`, in engine order. `kind` is `synth`, or for a drum the kind of drum, which is also its id. `params` are parameter dictionaries whose `default` is that track's own. (`color`, `home_pitch` and `chokes` are iteration 3's.)
  - `max_steps` (64), `steps_per_beat` (4), `steps_per_bar` (16), `notes_per_step` (6), `voices` (12, per synth track), and since iteration 3 `max_nudge` (50) and `max_repeat` (8).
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

- `set_step_notes(track, step, pitches, velocities, lengths, chances, nudges, repeats)`: replaces every note that starts on that step. Six `PackedInt32Array`s, one entry per note (`nudges` and `repeats` are iteration 3's). All but `pitches` may be shorter than it or empty: a missing length is 1, a missing chance 100, a missing velocity 100, a missing nudge 0, a missing repeat 1. Empty `pitches` clears the step. At most 6 notes are kept. A drum track plays the first note only and uses its velocity and chance.
- `clear_track(track)`
- `set_seed(seed)`, `get_seed() -> int`: the dice for notes with a chance below 100. They are thrown afresh from the seed every time the sequencer starts, so the same seed plays the same song. The default is fixed; the game sets a new seed when it wants a different take.

**Playing by hand** (independent of the pattern and of the transport)

- `note_on(track, pitch, velocity) -> bool`, `note_off(track, pitch) -> bool`. On a drum track `note_on` is a hit and `note_off` does nothing. `note_off` only ends notes started by `note_on`, never the pattern's.
- `play_note(track, pitch, velocity, steps) -> bool`: a note that lets go by itself after that many sixteenths at the current tempo. For "placing a note plays it" and for pads.
- `all_notes_off() -> bool`: the panic button.
- Since iteration 3: `roll_on(track, pitch, velocity) -> bool` and `roll_off(track) -> bool`, a hit repeated in time for as long as a pad is held.
- Since iteration 6 (package G): a track's **lane**, a second pattern it plays instead of its own while the lane is held, on the same grid and exact to the sample (the Crank's arpeggio): `set_lane_notes(track, step, ...)` (the six arrays of `set_step_notes`), `clear_lane(track)`, `set_lane_length(track, steps)` (0: the track's own length), `hold_lane(track, held) -> bool`, `is_lane_held(track) -> bool`. Not part of the song: `reset` and handovers leave it alone. See "As built by package G" in `docs/specs/08-easy-instruments.md`.
- These go through a queue of 64 events that the engine empties once per mix block. They return false if the event was dropped (no such track, or the queue is full).

**What is playing**

- `get_state() -> Dictionary`: `playing`, `step` (place in the pattern, -1 while stopped), `bar` (from 0), `beat_phase` (0 to 1; runs evenly, swing does not bend it), per track `levels` (`PackedFloat32Array`: the track's envelope after velocity and level, 0 to 1), `notes` (`PackedInt32Array`: last pitch, -1 if none yet) and `voices` (`PackedInt32Array`: how many are sounding), `cutoff` (master filter in Hz, as applied), `fx` (0 to 1), `fill` (since iteration 3: whether the step sounding is part of a fill), `peak` (the output), `frames_rendered`, `block_frames`.
- `levels` and `peak` are **held until read**: each is the loudest it has been since the previous `get_state()`, however many blocks Godot mixed in between (eight at a time when headless, possibly several on a real device). So a hit shorter than the gap between two reads is still reported, exactly once. With no block mixed in between, they repeat the last block's level rather than dropping to zero. Reading takes the held peaks, so `get_state()` has one owner: `Music`. Anything else that called it would steal hits from the room's lights. Everything else in the state describes the last block only.

**Where this departs from the first draft**

- The engine loops any `length` from 1 to 64 steps. Offering only 16, 32 and 64 is the game's choice.
- `play_note`, `all_notes_off`, `reset`, `set_seed` and `get_seed` are additions.
- `levels` and `peak` are peaks held until the next read, rather than the value at the end of the last block, so a short hat is never missed.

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

`level`, `pan` (-1 left to 1 right), `echo` and `reverb` (sends, after the level), `duck` (how far each kick pushes this track down for a moment), `vel_amp` (how much velocity changes loudness: 0 not at all, 1 fully). Since iteration 3 also `mute`, and in a `feel` group `swing` and `offset`; and the song has `fill`, `fill_length` and `roll_rate`. See the iteration 3 spec.

**Kick**: `pitch` (where it settles, Hz), `sweep` (how many semitones above that it starts), `sweep_time`, `attack` (softens the front), `decay`, `drive` (saturation), `click` (noise on the front), `tone` (low-pass over the drum). Low sweep, some attack and a low tone is a soft dusty kick; a big fast sweep with drive and click is a punchy one.

**Snare**: a pitched body (`pitch`, `sweep`, `sweep_time`, `body` level, `body_decay`) under noise (`noise` level, `noise_decay`, kept between `noise_low` and `noise_high`). A high, short body with little noise is a rim.

**Hat**: `decay`, `tone` (everything below is cut), `high_cut`, `metal` (0 noise, 1 a metallic cluster of square waves).

Since iteration 3 the tom has the kick's parameters, the open hat and the cymbal the hat's, the percussion track the snare's, and the clap its own (`tone`, `sharp`, `bursts`, `spread`, `decay`). Since iteration 6 the cymbal has six more, for a ride: `ping`, `ping_pitch`, `ping_decay`, `tick`, `swell`, `darken` (at 0, 3000, 3, 0, 0, 0 it is the hat's sound exactly; see "As built by package A" in `docs/specs/08-easy-instruments.md`).

**Synth** (bass, keys, lead)

| Group | Names | What they do |
|---|---|---|
| `osc` | `osc1_shape`, `osc1_level`, `osc2_shape`, `osc2_level`, `osc2_semi`, `osc2_detune` | Two oscillators (sine, triangle, saw, square). The second is tuned relative to the note in semitones and cents |
| `osc` | `fm`, `fm_env`, `fm_decay` | How strongly oscillator 2 bends the phase of oscillator 1 (two-operator FM; it does so even with `osc2_level` at 0); how much of that fades after the note starts (0 none, 1 all); how fast. An electric piano is sine into sine at the same pitch, `fm` about 1.5, most of it fading |
| `osc` | `noise` | White noise into the filter |
| `osc` | `tine`, `tine_semi`, `tine_decay` | A struck partial: a sine that many semitones above the note that rings when the note starts and dies away at its own rate, like the tine of an electric piano or the ping of a bell. Brighter when struck harder (`vel_tone`). 36 is three octaves up; a value that is not an octave or a fifth sounds more like metal |
| `filter` | `cutoff`, `resonance`, `filter_env`, `filter_attack`, `filter_decay`, `filter_sustain`, `filter_release`, `filter_key` | Low-pass filter; how many octaves its own envelope opens it; that envelope; how much the cutoff follows the note (1 keeps the tone even up the keyboard, pivoting on middle C) |
| `amp` | `attack`, `decay`, `sustain`, `release`, `vel_tone` | Loudness envelope. With `sustain` at 0 it is a pluck and frees its voice by itself. `vel_tone` is how much velocity changes brightness (filter and FM) |
| `lfo` | `lfo_shape`, `lfo_rate`, `lfo_sync`, `lfo_pitch`, `lfo_filter`, `lfo_amp`, `lfo_pan` | One LFO per track. `lfo_sync` at 0 runs at `lfo_rate` Hz; otherwise one cycle lasts that stretch of the song and stays locked to it. The last four are how far it moves pitch (semitones), filter (octaves), loudness and stereo position |
| `stereo` | `spread`, `chorus`, `chorus_rate` | `spread` places the notes of a chord apart from left to right; the first note of a chord, and so any line of single notes, stays in the middle. `chorus` mixes in a slowly wavering copy of the track on each side, which thickens and widens even a single note; `chorus_rate` is how fast it wavers (the amount of detune stays the same). Both at 0 leave the track exactly mono. Keep them off on a bass |
| `wave`, `wave env`, `wave lfo` | `wave_table`, `wave_position`, `wave_vel`, `wave_env`, `wave_lfo`, `wave_unison`, `wave_detune`, `wave_width`, `wave_attack`... `wave_lfo_sync` | Since package N3: the wavetable, heard where `osc1_shape` or `osc2_shape` is its fifth choice, "wavetable". See `docs/specs/07-night-work.md`, "As built by package N3" |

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
- `notes` are `[step, pitch, velocity, length]`, with an optional fifth number: chance in percent. Missing means 100. Since iteration 3 an optional sixth (nudge, in hundredths of a step) and seventh (repeat) as well.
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

As built by package B (the game, `src/music/song.gd`):

- The game reads leniently. A file that is not a format 1 song is refused. Anything smaller is put right with a warning: a value outside its range is clamped, an unknown parameter, track or scale is dropped (the scale becomes `major`), and a note that is malformed, starts outside the pattern, repeats another note's step and pitch, or is one too many for its step is left out.
- The game writes the layout `tools/make_songs.py` writes, so a saved song and a template diff cleanly. A song keeps the parameters its file listed plus whatever was turned since, in that order; nothing is added or removed behind the player's back, so loading and saving a file gives the same data back. A whole number is written without ".0".
- A track with no patch label, no parameters and no notes is not written. Notes that start past the end of the pattern (left there by making the pattern shorter) are not written either.
- `fx` (the `perform` group) is played, not stored: the game never writes it and drops it from a file that has it.
- Scale names: `major`, `minor` (natural), `dorian`, `phrygian`, `lydian`, `mixolydian`, `harmonic_minor`, `major_pentatonic`, `minor_pentatonic`.

### Patches

A patch is a named set of parameter values for one kind of track: `res://patches/<kind>/<name>.json` with `{"name", "for", "params"}`, where `for` is `synth`, `kick`, `snare` or `hat` (and since iteration 3 `clap`, `open_hat`, `tom`, `perc` or `cymbal`). Choosing a patch copies its values onto the track.

As built by package A: a patch lists every parameter of its kind except `pan` and `duck` (and since iteration 3 `mute`, `swing` and `offset`), which belong to the song. So choosing one never leaves part of the previous sound behind, and never moves the track in the mix other than its level and sends. A test enforces this for every file under `patches/`. The first set:

| Kind | Patches |
|---|---|
| `kick` | Punchy kick (the first prototype's), Dusty kick |
| `snare` | Snappy snare (the first prototype's), Dusty snare, Rim |
| `hat` | Closed hat (the first prototype's), Soft hat, Metal hat |
| `synth` | Pluck bass and Bright pluck (the first prototype's bass and lead), Round bass, Dusty keys (the electric piano), Warm pad, Soft lead |

The engine's own defaults for the six tracks are Punchy kick, Snappy snare, Closed hat, Pluck bass, Dusty keys and Bright pluck, also enforced by a test. (The five drums iteration 3 added start as Tight clap, Open hat, Punchy tom, Conga and Crash.)

As built by package B: patches the player saves go to `user://patches/<kind>/<name as a file name>.json`, in the same format, with every parameter of the kind except `pan` and `duck`. A saved patch wins over a shipped one of the same name.

### The songs that ship

Added after iteration 4, when the user asked for more than the one lo-fi loop to walk around in: "some house, some drum & bass, etc, it doesn't have to be amazing, just standard songs i can change easily". Each is four bars of the textbook version of its genre and a starting point to edit: the drum pattern the genre is known by, a bass, chords and a short line on top, the last bar varied a little, every synth note in the song's key. They are written in `tools/make_songs.py` like the first three, and the booth's `LOAD` lists them (seven to a page, by file name).

| File | Name | Tempo | Key | Kit | What is in it |
|---|---|---|---|---|---|
| `boom-bap.json` | Boom bap | 90, swing 0.4 | C dorian | Break | Cm9 and F13. Swung kick and snare, the snare a sixteenth of a step late, ghost notes on the snare and the hat that are nudged late, Round bass, Dusty keys, a Soft lead answering in bars 2 and 4, a little tape drive |
| `drum-and-bass.json` | Drum and bass | 174 | F minor | Break | Fm9, Dbmaj7, Eb. The two-step (kick on 1 and the "and" of 3, snare on 2 and 4) with ghost snares and a drag into the turnaround, hats in eighths, Reese bass under the kicks, Warm pad, a Bright pluck line |
| `dub.json` | Dub | 70, swing 0.3 | B minor | Dusty, with the Rim as the snare | Bm and Em. A one drop (nothing on 1, kick and rim on 2 and 4), shuffled hats, Sub bass with gaps, Dusty keys on every offbeat, echo on the rim, a conga and a sparse Soft lead, some tape |
| `house.json` | House | 124 | A minor | Club | Am7, Dm7, Em7. Four on the floor, the hat opening on every offbeat, clap on 2 and 4, Pluck bass on the offbeats ducked hard under the kick, Chord stab, a Bright pluck answer in bars 2 and 4, a snare roll into the turnaround |
| `synthwave.json` | Synthwave | 110 | D minor | Punchy | Dm, Bb, F, C. Kick on every beat under a snare with a lot of reverb, sixteenth hats, Pluck bass jumping octaves in eighths, Warm pad, the chord as a sixteenth arpeggio on a Short pluck, toms round the last snare |
| `techno.json` | Techno | 132 | G minor | Club, with the Clave as percussion | One chord. A hard kick on every beat, Sub bass rolling in the three sixteenths between kicks, offbeat open hat, a clave and a Chord stab with echo, a three-step Short pluck figure, toms in bars 2 and 4, a snare roll at the end |

The sounds they needed, kept plain:

- Kits: **Club** (Club kick, Snappy snare, Tight clap, Closed hat, Tight open hat, Punchy tom, Shaker, Crash) for house and techno, and **Break** (Break kick, Break snare, Tight clap, Closed hat, Open hat, Punchy tom, Conga, Crash) for drum and bass and boom bap.
- Drum patches: Club kick (short, driven, a fast sweep), Break kick (higher and shorter still, with a click), Break snare (a short high body under bright noise), Tight open hat (a third of a second, so it fits between offbeats).
- Synth patches: Reese bass (two saws 22 cents apart through a low filter that an LFO moves over two bars), Sub bass (a sine with a little FM and a triangle an octave up, so that it is heard on small speakers), Chord stab (saw and square, a fast filter envelope, no sustain), Short pluck (the same idea, shorter and brighter, for arpeggios).

Mixed against the two older songs by `tools/render.sh` numbers, one pass of each: master peak, and the A-weighted level.

| | Starter | Lo-fi | House | Techno | Drum and bass | Boom bap | Synthwave | Dub |
|---|---|---|---|---|---|---|---|---|
| Peak | 0.785 | 0.670 | 0.746 | 0.749 | 0.698 | 0.660 | 0.807 | 0.629 |
| To the ear, dBA | -27.5 | -27.1 | -27.6 | -27.9 | -26.7 | -27.8 | -27.6 | -27.5 |

Nobody has heard any of them. Where the hits land and which notes are played were checked against the grid and the key; whether a sound is a good kick, reese or stab, and whether a groove feels right, was judged by numbers and pictures only.

### The key, in the game

- The song has a key: a root and a scale (at least major, natural minor, dorian, mixolydian, and the two pentatonics).
- The piano roll shows every note. Notes in the key are highlighted and the root is marked more strongly. Out-of-key notes are dimmer but fully usable. This is the model Ableton users know from its scale mode, including a **fold** toggle that hides the rows outside the key for when you want them out of the way.
- A chord helper: with it on, placing a note places the chord built on that note from the key's own notes, as a triad, a seventh or a ninth. This is how someone with no theory gets lo-fi chords.

As built by package B (`SongKey.chord`): the chord is the root, then every other note of the key going up, three, four or five notes in all. In a seven-note scale that is stacked thirds: in C major a triad on D is D F A, a seventh adds C, a ninth adds E. A pentatonic scale has no thirds to stack, so its chords come out as open, fourth-based shapes (in A minor pentatonic a triad on A is A D G); they are always in key. A root outside the key keeps its place and takes the rest from the key.

### Many instruments, one song

Anything that plays or edits goes through `Music` and nothing else: the panel today, or an instrument lying in the room later. Keep that interface small and free of UI concerns: play a note, release a note, edit the song, turn a parameter.

### The game-side interface

As built by package B. This is everything package C builds on. Tracks are numbers in the engine's order wherever something is played or edited (0 to 10 since iteration 3, which put five more drums before the synths: do not write the numbers down); the world reads by id (`&"kick"`). `Music.song.track_index(&"keys")` turns one into the other. What iteration 3 added to `Music`, `Song`, `Track` and `Note` is in its own spec, and what iteration 5 added (a length per track, `hand_over`, `bar_count`, `track_step`, `lead`) in `docs/specs/05-cartridges.md`, "As built by package A". Since then `song.length` is the longest track's and `put_note` checks the track's own length.

The rule: **read anything, change only through `Music`.** `Music.song` and everything in it (tracks, notes, key, parameter dictionaries) may be read freely, every frame. The functions on `Track` and `Song` that change them are for `Music` itself and for building a song in code before `Music.load_song`; calling them on the running song changes the data without telling the engine.

#### `Music` (autoload, `src/music/music.gd`)

What is being heard (properties, updated every frame, held back by the output delay):

| | |
|---|---|
| `playing: bool` | Whether the loop runs, as last asked for. Read it; set it with `set_playing`. |
| `step: int` | Step of the pattern, 0 to `song.length - 1`. Rests at 0 while stopped. |
| `bar: int` | `step / 16`. |
| `beat_phase`, `bar_phase: float` | 0 to 1 through the beat and through the 16-step bar. Swing does not bend them. |
| `filter_open: float` | Master filter, 0 closed to 1 open, over the engine's own cutoff range. |
| `fx: float` | How much the held effect has taken over, 0 to 1. |
| `level(id) -> float` | How loud a track is right now, 0 to 1, measured against the loudest it has been lately (see below). |
| `pitch(id) -> float` | Where the track's last note sits in its home register: 0 at `Track.home_pitch`, 1 two octaves up, 0.5 before any note. |
| `voices(id) -> int` | How many notes the track is sounding. 3 while a triad is held; a drum reads 1 while a hit rings. |

Signals: `step_started(step)` (as heard; a long frame can skip steps, so do not count them), `song_loaded` (a different song: rebuild everything), `song_changed` (anything in the song changed, including every knob movement and `song_loaded`), `warned(message)` (something was refused or put right; also printed as a line starting `music:`).

Transport and what the groovebox is pointed at:

- `set_playing(on)`. Starting always begins at step 0 and throws new dice for notes with a chance.
- `selected: int`. The track being edited. It lives here only so the booth in the world can mirror it. Assigning wraps round, so `Music.selected += 1` is "next track".
- `recording: bool`. While it is on and the loop runs, notes played by hand are also written into the pattern: on the nearest step (swing included), with their velocity, for as long as they were held. They add to what is there. A note is written when its key comes up and its step has gone by; turning recording off or stopping writes whatever is still held.

Playing by hand, independent of the pattern and of the transport:

- `note_on(track, pitch, velocity = 100) -> bool`, `note_off(track, pitch) -> bool`. On a drum track `note_on` is a hit, the pitch does not matter and `note_off` does nothing.
- `play_note(track, pitch, velocity = 100, steps = 1) -> bool`. Lets go by itself: a pad tap.
- `preview_note(track, pitch, velocity = 100, steps = 1) -> bool`. The same sound, but never recorded, even with record on: for hearing a note that was just written into the pattern some other way. Added by package C, whose pads write a note and play it.
- `all_notes_off()`.
- They return false only if the engine could not take the event (no such track, or more than 64 events since its last mix block).

Editing the pattern:

- `put_note(track, step, pitch = 60, velocity = 100, length = 1, chance = 100) -> Note`. Adds a note, or replaces the one on the same step at the same pitch; that is also how to change a note's velocity, length or chance. On a drum track it replaces the hit on that step, and pitch and length are ignored (`Music.put_note(0, 4)` is a kick on step 4). Returns the note as stored, or null if it does not fit: a step outside the pattern, no such track, or a synth step that already starts 6 notes. **It does not play the note**; call `play_note` when the player should hear it.
- `remove_note(track, step, pitch = 60) -> bool`. A note that is sounding at that moment still plays to its end.
- `clear_track(track)`, and `clear_tracks(tracks)` for several at once with one `song_changed` (the red button of an instrument, since iteration 4).
- `set_length(steps, repeat = false)`. Any length from 1 to 64; `Song.LENGTHS` (16, 32, 64) is what to offer. Making the pattern shorter keeps the notes past the end (not played, not saved) and they come back when it is made longer again. With `repeat`, a longer pattern is filled by repeating what was there.
- `set_key(root, scale)`. Changes highlighting and the chord helper only; written notes stay.

Parameters, by the engine's names and in its units:

- `describe() -> Dictionary`: `GrooveboxStream.describe()` as documented under "Binding API", with `min`, `max` and `default` rounded for display. Build knobs from `describe()["globals"]` and `describe()["tracks"][track]["params"]`.
- `param_info(name, track = Music.GLOBAL) -> Dictionary`: one description by name, empty if there is none.
- `set_param(name, value, track = Music.GLOBAL) -> bool`: clamps to the range, rounds a stepped parameter, stores the value in the song and sends it to the engine. False plus a warning for an unknown name or track. `tempo`, `swing` and `length` are song parameters like any other here. `fx` is too, but it is played and not stored: `Music.set_param("fx", 1.0)` holds the stutter, `0.0` lets go.
- `get_param(name, track = Music.GLOBAL) -> float`: the song's value, or the engine's default for it. NaN for an unknown name.
- `Param` (static helpers, `src/music/param.gd`) for a description `info`: `Param.position(info, value)` is where a knob stands, 0 to 1, following the parameter's curve; `Param.value(info, position)` is the inverse; `Param.fit(info, value)` clamps and rounds; `Param.choice(info, value)` is the name of a stepped value ("saw", "1/8") or "". So an encoder is `Music.set_param(name, Param.value(info, Param.position(info, Music.get_param(name, t)) + turn), t)`. A stepped parameter (`curve` is `"step"`) should move by whole values instead, or a small turn rounds back to where it was.

Patches and songs:

- `Patch.library(track.kind) -> Array[Patch]` lists the patches that fit a track, shipped ones first (it reads the files each call: call it when a picker opens, not every frame). A `Patch` has `name`, `kind`, `params`, `path`.
- `Music.apply_patch(track, patch) -> bool` copies its values onto the track and sets `track.patch` to its name. `Music.save_patch(track, name, path = "") -> Patch` keeps the track's current sound as a patch in `user://patches/`.
- `Music.open_song(path) -> bool` loads a song file; false plus a warning, and the current song keeps playing, if it is not one. `Song.list_files(Song.TEMPLATE_DIR)` and `Song.list_files(Song.USER_DIR)` give the paths to offer; `songs/empty.json` is the "new song".
- `Music.load_song(song)` replaces the song with one built in code.
- `Music.save_song(path = "") -> String` writes the song and returns the path, or "" on failure. With no path it goes to `user://songs/<song name as a file name>.json`. `Music.song.name` may be assigned directly before saving.
- `Music.shut_down()` must be awaited by anything that quits the game.

#### `Song`, `Track`, `Note` (`src/music/`)

- `Song`: `name`, `tempo`, `swing`, `length`, `key: SongKey`, `params: Dictionary[String, float]` (global parameters the song sets, other than tempo, swing and length), `tracks: Array[Track]`, `warnings` (from reading a file). `track_index(id)`, `track(id)`, `bars()`, `copy()`. Files: `Song.load_file(path)` (null if not a song), `save_file(path)`, `from_json(text)`, `to_json()`, `Song.list_files(dir)`, `Song.file_name(title)`. Constants: `STEPS_PER_BEAT` 4, `STEPS_PER_BAR` 16, `MAX_STEPS` 64, `NOTES_PER_STEP` 6, `LENGTHS`, `TEMPLATE_DIR`, `USER_DIR`.
- `Track`: `id`, `title` ("KEYS"), `kind` (`synth`, or the drum's own id), `color`, `home_pitch` (the C where a view of the track should start: 24 bass, 48 keys, 60 lead), `patch` (a label), `params`, `notes: Array[Note]` (sorted by step, then pitch). Reading: `is_drum()`, `notes_per_step()`, `is_empty()`, `note_at(step, pitch = 60)` and `has_note(step, pitch = 60)` (the note that *starts* there; constant time, fine to call for every pad every frame; a drum ignores the pitch), `notes_at(step)`, `note_over(step, pitch, song.length)` (the note that starts there *or is still held there*, wrapping over the loop point: what a pad shows), `pitch_range()`.
- `Note`: `step`, `pitch` (MIDI, 60 is middle C), `velocity` 1 to 127, `length` in steps (may run over the loop point), `chance` 1 to 100. `end()`, `covers(step, pattern_length)`, `copy()`, `same_as(other)`, `to_array()`. `Note.new(step, pitch, velocity, length, chance)` clamps everything into range. Notes read from the song are the song's own objects: do not assign to their fields, call `Music.put_note` again.

#### `SongKey` (`src/music/song_key.gd`), the key helper

`Music.song.key` has `root` (0 for C to 11 for B) and `scale` (a name from `SongKey.scale_names()`).

- `contains(pitch)`: lit pad or dark pad. `is_root(pitch)`: the stronger mark. `degree(pitch)`: which note of the scale, -1 if outside.
- `pitches(low, high) -> PackedInt32Array`: every pitch of the key in a range, lowest first: the rows left by fold.
- `nearest(pitch)`: the closest pitch in the key.
- `chord(root_pitch, size = SongKey.TRIAD) -> PackedInt32Array`: the chord helper. `size` is `SongKey.TRIAD` (3), `SEVENTH` (4) or `NINTH` (5) notes. Lowest first, starting with `root_pitch` itself. Place it with one `put_note` per pitch; a step takes 6 notes, so check for null.
- `label()` ("C major"), `SongKey.note_name(pitch)` ("F#"), `SongKey.pitch_name(pitch)` ("C4"), `SongKey.SCALE_LABELS[scale]` ("Minor pentatonic").

#### Decisions package B made, and things that are not obvious

- **`level()` is relative, not a meter.** The engine's level tops out at velocity gain times track level. `Music` divides it by the loudest that track has been lately (a ceiling that halves every 8 seconds), so a quiet track or a track of ghost notes moves the world through the whole 0 to 1 range and its own accents still stand out. It is right for lights and pads. It is wrong for a mixer meter: turning a track down does not lower it for long.
- **No guard rails yet.** The first prototype clamped tempo to 70 to 170 and kept the filter and resonance knobs away from their extremes. Those are gone: the core groovebox is the mother groovebox and shows the engine's own ranges. Helping wheels come back as the user authors them.
- **Placing is silent.** `put_note` never plays; whoever places the note decides whether it is heard (the core groovebox calls `preview_note`). Recording and loading rely on that.
- **Every start is a new take.** `set_playing(true)` reseeds the engine's dice, so a 50 % note does not make the same choices every time the player presses play.
- **Loading restarts the loop** from step 0 if it is running, and keeps `selected`.
- **The lo-fi song's tape hiss and crackle sound while stopped**, by design of the tape section. The test for "stopped is quiet" uses a song built in code with no tape.
- **Headless audio arrives in bursts.** Under `--headless` Godot's dummy driver mixes about 93 ms (eight engine blocks) at once, and `get_state()` only ever shows the last block. So in tests `Music.step` can jump two steps at fast tempos. Tests wait for conditions and never count steps. Levels are no longer affected: since the follow-up to package A the engine keeps each track's peak until it is read (see `get_state()` under "Binding API"), so a short hit is reported however many blocks go by. Nobody has measured how large the bursts are with a real audio device.
- The first prototype's panel, which package B kept alive, is gone: package C replaced it, and moved the filter keys off Z and X. See "How the core groovebox works".

## How the core groovebox works

As built by package C. Sit at the booth (`E`) and the faceplate comes up over the room. Everything on it goes through `Music`.

### The faceplate

Two parts.

**The console** is always there, along the bottom:

| Section | What is on it |
|---|---|
| Tracks (left) | A button for every track (eleven since iteration 3, four to a row) in the tracks' colours, each with a light that follows its track. `MASTER`. A patch readout between a previous and a next button. |
| Display and encoders (middle) | A display: one line about what the encoders are on, the page, tempo, swing, key and bar, with a light per track and four beat lights; under it eight places, one over each encoder, with the group, name, value and a bar for what that encoder turns. Eight buttons under the display choose the page. Eight encoders under those. |
| Performing (right) | `PLAY`, `REC`, `KEYS`, `PADS`, the `FX` pad (hold), and the master `FILTER` knob. |

**The pad matrix** folds out above the console (`PADS`, or Enter) and away again for performing with the room in view. On sitting down it is out.

- Sixteen columns, the steps of one bar, by sixteen rows of pitches for a synth track; or one tall row for each drum.
- A pad at the left end of every row names the row and plays it while held.
- A strip above counts the beats (`2.3` is bar 2, beat 3) and lights the step that is playing.
- Beside the matrix, the sequencer's buttons: `BAR` 1 to 4 and `FOLLOW`; `LENGTH` 1, 2 or 4 bars and `DOUBLE IT`; `PITCH` (octave down and up, row down and up); `KEY` (root and scale, each with a previous and a next button); `FOLD`; `CHORD` (`TRIAD`, `7TH`, `9TH`); three `NOTE` encoders (`VELOCITY`, `LENGTH`, `CHANCE`) with a readout of the selected note; `CLEAR`; `SONG` (`NEW`, `LOAD`, `SAVE`) with the song's name under it.

### Writing notes

| Do this | And this happens |
|---|---|
| Press an empty pad | A note is written there, one step long, at the velocity the `VELOCITY` encoder shows, and it is heard. With `CHORD` on, the whole chord is written. |
| Press a pad with a note and let go | The note is removed. Any pad the note is held across does this. With `CHORD` on, the chord's other notes on that step go with it. |
| Hold a pad with a note (a third of a second) | The note stays and is selected (white outline). |
| Press a pad and drag along the row | Synth: the note becomes as long as the pads dragged across, whether new or old. Drums: the stroke paints hits, or erases them if it started on a hit. |
| Turn the wheel over a pad with a note | Its velocity, 4 a click. The note is selected. |
| Turn `VELOCITY`, `LENGTH`, `CHANCE` | The selected notes change: the note just written or touched, or the whole chord one pad wrote. `VELOCITY` with nothing selected sets how hard the next notes are hit. |

The lights: a pad whose pitch is in the key glows faintly in the track's colour, more on the key's root, and is dark outside the key; all of them work the same. A note's first pad is bright, brighter the harder it is hit, with a white bar up its left edge for velocity and its chance written on it if that is below 100; the pads it is held across are lit dimmer. A drum hit fills its pad from the bottom, higher and brighter the harder it is. The playing step lights its column, and notes flash white as they play. `FOLD` leaves only the rows of the key. A row arrow glows when the track has notes out of sight that way. Pads past the end of the pattern are dead.

The rows start on the C under the track's lowest note (the track's home if it is empty). If the notes do not all fit above that C, they are put in the middle of the rows instead.

### Encoders

The eight encoders page through every parameter `Music.describe()` lists, for the selected track or, with `MASTER` lit, for the whole song. The pages are built from that description alone (`DialBank.build`): parameters of the same group stay together, at most two groups share a page, and a group of more than eight is split evenly ("OSC A", "OSC B"). If there are ever more than eight pages the last button becomes `MORE`. Each group gets a colour worked out from its name. So a parameter or a group added to the engine appears with no UI work.

Drag an encoder up and down (the whole range in 200 pixels), or turn the wheel over it or over its place on the display. Shift makes both five times finer. A double click puts it back to its default. A stepped parameter moves by whole values. The tempo clicks through whole beats per minute (0.1 with Shift): the one hand-made exception.

### Keys

| Key | Does |
|---|---|
| Space | Play, stop |
| 1 to 9, 0, minus, Tab, Q | Select a track (the first to the eleventh); next track; previous track |
| Enter | Pad matrix out or away |
| Left, Right | Previous, next bar |
| Up, Down | Rows up, down by one |
| Z, X | The computer keyboard's octave down, up; the rows go with it |
| C, V | Velocity down, up by 10 (of the selected notes and of what is played next) |
| `,` and `.` | Master filter down, up, while held |
| F, B | Hold the effect |
| R | Record on, off |
| M | Computer keyboard as a piano, on or off |
| E, Esc | Get up |

With `KEYS` on, `A W S E D F T G Y H U J K` play the selected track from a C upwards; the row pads show which key plays which row. On a drum track the white keys `A S D F G H J K` are the eight drums in track order. With `CHORD` on a key plays the chord. `E` and `F` are notes then, so Esc gets up and B holds the effect. With `REC` on and the loop running, what is played (keys, or the row pads) is written into the pattern by `Music`.

### Sounds and songs

- The patch buttons step through `Patch.library` for the track's kind (read on each press) and apply the patch at once; if the loop is stopped a note is played to show it. The panel cannot save a patch.
- `LOAD` lists the templates and then the player's songs on the display, each over the button that loads it; the last button is `MORE` or `CANCEL`. With more songs than fit (seven to a page, and nine ship) the last button is always `MORE`, the display says which page is showing, and `LOAD` again puts the list away. `NEW` starts from `songs/empty.json`. `NEW` and `CLEAR` ask for a second press.
- `SAVE`: a song loaded from the player's folder is saved over its own file. Any other (a template, a new one, one loaded by code) gets a file of its own the first time, named after the song, with a number added if the name is taken ("Lo-fi starter 2"). There is no typing of names.

### Decisions package C made

All first guesses, made to have something to try.

- **Two states, not two instruments.** The console is the same in both; the matrix folds out. Out, it covers most of the room.
- **Sixteen rows, wide pads.** A ninth chord on C fits unfolded; two octaves fit folded. The pads are 46 by 22 pixels, wider than tall, which is what fits.
- **A tap removes, a hold selects.** As on a step sequencer with trigs. The cost: a quick click cannot select a note.
- **A written note is always heard**, also while the loop runs, as a two-step blip (`Music.preview_note`, so it is never recorded).
- **Velocity sticks, length and chance do not.** New notes are one step, 100 %, at the last velocity set. Long notes are made by dragging.
- **With `CHORD` on a pad is a chord** in every way: written, selected, edited, removed and played live together.
- **Fold hides notes** that are outside the key. Nothing shows that they exist.
- **Drums stay plain**: a row per drum (eight since iteration 3), velocity and chance, paint and erase. Nothing else, since the drum machine is next.
- **Tempo and swing are only on the master page** (its first page, so `MASTER` shows them at once). The key and the 1, 2, 4 bar buttons are beside the matrix, so they cannot be reached with the matrix away; the pattern length can, as a raw parameter.
- **`fx` is also an encoder** on the master page, because every described parameter is. Turning it holds the stutter until it is turned back.
- **Keys.** The filter moved from Z and X to `,` and `.`. Z and X are octaves, as in Ableton, which is also where M, C and V come from. The effect is on B as well as F.
- **No typing.** Songs name themselves; see above.
- **The pads of a synth track are redrawn only when something they show changes** (`PadMatrix._state`), because drawing 256 pads every frame cost several milliseconds. Whatever new thing the pads show must be added there.
- **The HUD prompt** is one line of what the mouse and keys do in the current state (`GrooveboxPanel.hint`), a little smaller and higher than before to leave room.

### Not built

Saving a patch, renaming or deleting a song, undo, copy and paste, mute and solo, moving a note, and making a note longer than the bar on show by dragging (the `LENGTH` encoder does it).

### Where it is in the code

`src/ui/`: `GrooveboxPanel` (the Control: input, and what each button does), `PanelLayout` (where everything is; every pressable thing is a `Spot` with an id such as `pad:3:0`), `NoteGrid` (what the pads stand for and do), `DialBank`, `Dial`, `ParamDial`, `NumberDial` (the encoders), `LiveKeys` (computer keyboard and row pads as an instrument), `SongShelf` (load, new, save), `PanelPainter`, `DisplayPainter`, `PadMatrix` (drawing) and `Gear` (the look: colours, buttons, encoders, lettering).

Tests (`tests/test_panel.gd`) and screenshots press things by id: `panel.center_of("fold")`, and `tools/shot.sh --input 150:interact,170:tap=track:4,180:tap=fold,190:key=M`.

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
  - Follow-up (2026-11-25): levels and the output peak are held until read; the synth gained a struck partial (`tine`), a per-voice `spread` and a `chorus`; the lo-fi song and its patches were rebalanced against the starter loop, the one mix a person has approved. The starter song renders byte for byte as before. Still unheard.
- [x] B. The song in the game (2026-11-25). `src/music/` is the real model (`Song`, `Track`, `Note`, `SongKey`, `Patch`, `Param`) and `Music` drives the engine's whole API: song files, patches, parameters by name, live notes and live recording. The game boots into `songs/lofi.json`; in the room the crowd glows with the keys. Verified by tests through the real engine (headless) and by screenshots. Nobody has listened to it or played it by hand yet, and live recording has only been exercised by a test. The interface for package C is under "The game-side interface".
- [x] C. The core groovebox, as gear (2026-11-25). `src/ui/` is the front of a piece of fantasy hardware: a console that is always there (tracks, a display over eight encoders that page through every parameter the engine describes, transport, the held effect, the master filter) and a 16 by 16 pad matrix that folds out above it with the sequencer's buttons. Everything on the package's list is in. Verified by tests that drive it with real mouse and key events through the real engine, and by screenshots of every state. Nobody has played it by hand or listened to anything yet, so feel is unjudged: how the pads respond to a real mouse, whether the gestures are the right ones, and whether a track written on it sounds good. How it works, every control and key, and the decisions made are under "How the core groovebox works".
