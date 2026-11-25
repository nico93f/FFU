# f-project

A Godot 4.7 game, built mostly by agents with the user doing tweaking and taste calls.

**Read `docs/vision.md` first, then `docs/roadmap.md`** for where the work is and how to pick it up. The game is a groovebox inside a 3D world that reacts to the music. There is no game loop yet, on purpose. Much is still open: do not add enemies, scoring, goals or anything else the user has not asked for.

What exists is the first prototype: a party room you walk around in third person, a booth you sit at to play a groovebox, and a room that reacts to the song. Under it, since iteration 2, is an engine that goes much further than that panel shows: six tracks, real notes with velocity, length and chance, patterns of up to four bars with swing, a polyphonic synth, reverb and tape. The game side (`src/music/`, `src/ui/`) has not caught up yet; see `docs/specs/02-notes-and-lofi.md`.

**Current phase: the groovebox core** (engine, patterns, sounds), until writing any kind of music in it feels good. The party room in `src/room/` is only a test room: its look is not the game's style, so do not polish or restyle it. Visual design comes later, with the user, one element at a time.

## Commands

Always go through these scripts rather than calling `godot` directly. They refresh the import cache first; without that, a newly added `class_name` is unknown and unrelated scripts fail to parse.

- `tools/check.sh` — format check, lint, load every script and scene, run tests, for both GDScript and the Rust audio workspace (plus a dependency licence check). Run after every change. `--fix` reformats first.
- `tools/test.sh` — Godot tests only. They run headless, so audio is mixed for real but silently.
- `tools/shot.sh [--frames 10,60] [--input ...] [--realtime] [res://scene.tscn]` — run the game hidden and save PNGs to `.shots/`, then Read them. Use it to verify anything visual.
  - `--input 5:move_forward+,140:move_forward-,150:interact` presses input actions at frames (`+` hold, `-` release, bare is a tap). That example walks to the booth and sits down.
  - `--realtime` runs at real speed. Needed for anything driven by the music; see Gotchas.
- `tools/render.sh [--song songs/lofi.json] [--name x] [--bars 4] [--solo keys] [--set keys.level=0.2] [--patch keys=patches/synth/warm-pad.json] ...` — render a song file with the audio engine offline to `.shots/audio/` as a WAV, a spectrogram and a waveform picture, then Read the pictures. It also prints numbers for the mix and for each track alone: peak, RMS, an A-weighted level ("to the ear"), and how the energy splits across six bands. This is how an agent "hears". Never play sound: the user is at this machine. `--help` lists the rest (`--mute`, `--tail`, `--seed`, `--sweep`, `--hold`...).
  - `tools/render.sh --describe` prints every engine parameter as tables, straight from the engine; `--describe-json` the same as JSON.
- `tools/make_songs.py` — rebuild `songs/empty.json`, `songs/starter.json` and `songs/lofi.json` from the patch files plus the notes written in that script. Those three songs are edited there, not by hand.
- `tools/build.sh` — build the Rust audio extension into `bin/`. Needed once after a fresh clone; after that the other tools rebuild it whenever something under `audio/` changed.
- `tools/play.sh` — for the user only: the game in a normal window with sound.

## Layout

- `src/` — the game.
  - `music/` — `Music` (autoload), `Song`, `Track`. See "The music contract".
  - `groovebox/station.gd` — the booth and the groovebox "hardware" in the world.
  - `ui/` — `Hud`, and `GrooveboxPanel`, the groovebox as you play it when seated.
  - `player/` — `Player`, its placeholder body, `CameraRig`.
  - `room/` — the party room and everything in it that reacts to the song; `room/shaders/`.
  - `core/` — `Controls` (autoload, input actions defined in code), `Shapes` (mesh helpers).
- `dev/` — dev-only code that runs inside the engine: screenshot and scripted-input autoload, test base class, test runner.
- `tests/` — `test_*.gd` scripts extending `TestCase`, with `test_*` methods using `check`, `eq`, `near`.
- `tools/` — shell entry points.
- `songs/` — song templates (JSON), read by the offline renderer today and by the game from package B on. `patches/<kind>/` — named sounds (JSON) for `kick`, `snare`, `hat` and `synth` tracks. The formats are in the iteration 2 spec.
- `audio/` — Rust workspace, invisible to Godot (`.gdignore`).
  - `audio/core` (`groovebox-core`) — the audio engine. Pure Rust, no Godot, no dependencies. `Engine` renders on the audio thread; `Controls` (all atomics) is how every other thread sets parameters and notes and reads back state. Tested by rendering offline.
    - `params.rs` is the single source of truth for every knob: the track table and one table of named parameters per kind of track. A new parameter is one line there plus reading it where it is used; `describe()`, the renderer's `--set` and song files pick it up by name.
    - `engine.rs` (sequencer and mix), `synth.rs` (the polyphonic synth all three melodic tracks are instances of), `drums.rs`, `reverb.rs`, `tape.rs`, `fx.rs` (echo, stutter), `filter.rs`.
    - `song.rs` reads song and patch files for the renderer and the tests, with its own small JSON reader. The engine itself never touches files.
    - `src/bin/render.rs` is the offline renderer behind `tools/render.sh`.
  - `audio/godot` (`groovebox-godot`) — thin gdext binding. Exposes `GrooveboxStream`, an `AudioStream`. Its API is documented in the iteration 2 spec under "Binding API".
- `groovebox.gdextension`, `bin/` — how Godot finds the built extension. `bin/` is build output, not committed.

## The music contract

Three layers, and each only talks to the next:

1. **`Song`** is the data: tracks, 16-step patterns, tempo, the scale. Melodic steps store a row of the note grid, never a raw pitch, so everything the player writes is in key. (This is still the first prototype's model. Package B of iteration 2 replaces it with real notes and song files.)
2. **`Music`** (autoload) owns the song, pushes it to the engine, and publishes what is being heard: `step`, `beat_phase`, `bar_phase`, `level(track)`, `pitch(track)`, `filter_open`, `fx`. It is the only code that touches `GrooveboxStream`.
3. **The world** reads `Music` every frame and never anything else. A new reactive object is a node whose `_process` reads those values; see `src/room/` for examples. Editing goes through `Music.set_step`, `set_cutoff`, `hold_fx` and friends.

What each thing in the room follows today: kick → speakers, floor flash, lens; snare → wall neon; hat → booth trim; bass → floor colour; lead → ceiling bars and moving lights; filter → fog, blur, darkness; held effect → glitch, colour split, wide lens.

`Song.tracks` must list the engine's tracks in the engine's order (kick, snare, hat, bass, keys, lead); `Music` asserts the count.

## Conventions

- Typed GDScript everywhere. An untyped declaration is a compile error in this project.
- All art is generated by code: `_draw()`, shaders, particles, procedural meshes and animation. Do not add image or model assets without asking.
- Keep `.tscn` files thin and build node trees in code where practical. Hand-edited scene files are easy to corrupt.
- Commit the `.uid` files Godot creates next to scripts.
- Knob ranges and curves are "helping wheels" and belong to the game, in `Music` and `Song`: the engine takes physical units (Hz, 0 to 1) and stays neutral.

## Gotchas

- Godot exits 0 on most script errors. The scripts detect errors by reading the output, so a new way of running the engine needs the same treatment.
- `--headless` cannot render, so screenshots need a real window. `tools/shot.sh` opens it on a hidden Hyprland special workspace (`special:agent`). The user works on this desktop: never launch a visible game window yourself, and never pass `--visible` unless they ask to watch.
- A hidden window is never asked to draw the next frame, so a game started there with vsync on hangs forever. `tools/shot.sh` passes `--disable-vsync`; anything else that runs the game hidden must too.
- The audio engine always runs in real time. A plain `tools/shot.sh` run races ahead of it, so music-driven visuals barely move between frames; pass `--realtime` for those.
- `Engine::render` runs on Godot's audio thread: no allocation, locks, logging or Godot calls in it or anything it calls. A test counts allocations. Musical time is counted in samples there, never in game frames or `delta`.
- Anything in the engine that decays or feeds back must snap to zero when tiny (`filter::flush`, `filter::glide`). Otherwise silence turns into denormal numbers, which are slow, and never becomes exact. The timing tests find hits by looking for exact zeros between them, so a new effect on the master bus must pass a silent input through as exact silence when it is turned off.
- Output must not depend on how it is chopped into blocks (a test renders the same song in odd block sizes and compares every sample). Slow-moving work in the engine runs on a clock that counts samples, never "once per block". Parameters are the exception: they are read once per block.
- A synth track's exact silence comes about a third of a second after its last voice ends: its rumble filter has to settle first.
- The Rust tests run optimised (`[profile.dev] opt-level = 2`) because they render minutes of audio. Overflow checks stay on.
- The engine reports sound about one mix block before it is heard. `Music` holds reports back by the output delay; read `Music`, not `GrooveboxStream.get_state()`.
- Godot reports the playback of any stream still playing at exit as a leaked instance, and the tools treat that as an error. Anything that quits the game must `await Music.shut_down()` first (the dev tools and the window's close button do).
- No GPL, LGPL or AGPL code or crates under `audio/` (the game may be sold). `tools/licenses.py` enforces it for crates; it cannot see copied code.
- A GDScript runtime error aborts the current function without throwing. A test that crashes can look like a pass, which is why a test with no assertions counts as a failure.
- In tests, send mouse clicks with `get_viewport().push_input(event, true)`: the headless window is 64 pixels wide, and without `true` positions are scaled to it.
