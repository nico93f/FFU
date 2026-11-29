# `audio/`: the Rust workspace and the audio engine

Loaded when you work under `audio/` (invisible to Godot), after the root `CLAUDE.md`, where the rule against GPL, LGPL and AGPL code is.

## What exists

**Night work** (`docs/specs/07-night-work.md`): since package N3 the synth has a **wavetable oscillator**. Either oscillator of a synth track can be "wavetable" (`osc1_shape` or `osc2_shape` 4): fourteen tables made in code (`audio/core/src/wavetable.rs`), a position moved by the knob, velocity, an envelope and an LFO, unison up to eight copies, all as `wave_*` knobs. `get_state()` reports which table and where each track (and each voice) reads, and `wave_frame` draws the frame, for a screen; nothing in the game uses it yet. See "As built by package N3" there. Package N6 designed 33 sounds with it for the listening page (`auditions/2026-11-27-wavetables/`) and the Tank's and the Wobble Stick's in N5's batch; "As built by package N6" lists what the engine lacked for sound design.

## Layout

  - `audio/core` (`groovebox-core`) — the audio engine. Pure Rust, no Godot, no dependencies. `Engine` renders on the audio thread; `Controls` (all atomics) is how every other thread sets parameters and notes and reads back state. Tested by rendering offline.
    - `params.rs` is the single source of truth for every knob: the track table and one table of named parameters per kind of track. A new parameter is one line there plus reading it where it is used; `describe()`, the renderer's `--set` and song files pick it up by name.
    - `engine.rs` (sequencer and mix; a track plays its lane instead of its pattern while the lane is held), `handover.rs` and `clock.rs` (handing tracks over on a bar line, clocks other engines follow), `synth.rs` (the polyphonic synth all three melodic tracks are instances of, the wavetable oscillator included), `wavetable.rs` (the wavetables: made in code once per process, band-limited per octave, read by `synth.rs`), `drums.rs` (five generators behind the eight drums: the cymbal is the hat with a ping, a tick, a swell and a darkening wash), `fill.rs` (the drum fill), `reverb.rs`, `tape.rs`, `fx.rs` (echo, stutter), `filter.rs`, `deck.rs` (the laptop's effects on the master bus: lows, highs, crush, gate, echo throw, freeze, spin-back), `speed.rs` (the slowdown and the tape stop: the whole engine running slower).
    - `song.rs` reads song, patch and kit files for the renderer and the tests, with its own small JSON reader. The engine itself never touches files.
    - `src/bin/render.rs` is the offline renderer behind `tools/render.sh`.
  - `audio/godot` (`groovebox-godot`) — thin gdext binding. Exposes `GrooveboxStream`, an `AudioStream`. Its API is documented in the iteration 2 spec under "Binding API".

## Gotchas

- `Engine::render` runs on Godot's audio thread: no allocation, locks, logging or Godot calls in it or anything it calls. A test counts allocations. Musical time is counted in samples there, never in game frames or `delta`.
- Anything in the engine that decays or feeds back must snap to zero when tiny (`filter::flush`, `filter::glide`). Otherwise silence turns into denormal numbers, which are slow, and never becomes exact. The timing tests find hits by looking for exact zeros between them, so a new effect on the master bus must pass a silent input through as exact silence when it is turned off.
- The effects on the master bus (`deck.rs`: the gate, the freeze, the spin-back) keep time by the place of the sample being made, `here` in `Engine::render`'s loop, read before the transport moves on to the next sample. Read after it, a sample late, a place on a beat line exactly (the song started again from its top as the spin-back is let go of, which is what the laptop does) was already past it, and the spin-back waited for the next beat (`let_go_as_the_song_starts_again_the_spin_back_drops_it_in_on_the_one` in `tests/deck.rs`).
- Output must not depend on how it is chopped into blocks (a test renders the same song in odd block sizes and compares every sample). Slow-moving work in the engine runs on a clock that counts samples, never "once per block". Parameters are the exception: they are read once per block.
- A synth track's exact silence comes about a third of a second after its last voice ends: its rumble filter has to settle first.
- The Rust tests run optimised (`[profile.dev] opt-level = 2`) because they render minutes of audio. Overflow checks stay on.
- `audio/core/tests/synth_fingerprints.rs` holds the classic synth's exact output, every parameter turned in turn, recorded before the wavetable went in. A change to the synth that changes how a sound without the wavetable sounds fails it: if that is the point, record them again (`RECORD_FINGERPRINTS=1`, see the file) and say so. They are exact floats, so they hold on this platform.
- A new synth parameter is written into every patch in `patches/synth/` (a Rust test demands that a patch set every knob of its kind but `pan`, `duck`, `mute`, `swing` and `offset`), as `glide` and the fifteen `wave_*` knobs were (and the cymbal's six in `patches/cymbal/`), and then the cartridges are made again with `tools/make_cartridges.py` (a Godot test pours every shipped cartridge and captures it back, every knob included). A synth track has more pages of knobs than the flat groovebox has buttons: its last button is MORE.
- The wavetables are made on the first `Engine::new` (or `wavetable::bank()`) in a process, about 60 ms on several threads and 19 MB, and shared after that; never on the audio thread. Every process that makes an engine pays it, tests included.
- The synth's own LFO with the random shape, locked to the song (`lfo_shape` 4 with any `lfo_sync`), never changes value (a known bug, left alone so that classic sounds stay as they were; nothing shipped uses it). The wavetable's LFO does not have it.

## Elsewhere

- Hearing a render (`tools/render.sh`: `--describe`, `--wavetables`, `--linear`, `--press`): `tools/CLAUDE.md`.
- What the game meets of the engine (reports a block early, the pattern read a step ahead, track lengths, sections, handovers, the four sets of tracks, the slowdown): `src/music/CLAUDE.md`.
