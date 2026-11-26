# f-project

A Godot 4.7 game, built mostly by agents with the user doing tweaking and taste calls.

**Read `docs/vision.md` first, then `docs/roadmap.md`** for where the work is and how to pick it up. The game is a groovebox inside a 3D world that reacts to the music. There is no game loop yet, on purpose. Much is still open: do not add enemies, scoring, goals or anything else the user has not asked for.

What exists: a party room you walk around in third person, gear in it that you walk up to and focus on (a booth with the flat groovebox, and since iteration 3 two instruments that are objects you play with the pointer and the computer keyboard: a synth keyboard, and a drum machine on a table with a grid of pads for the eight drum voices), and a room that reacts to the song. Since iteration 3 the engine has eleven tracks (eight drums, then bass, keys and lead), real notes with velocity, length, chance, nudge and repeats, a swing, offset and mute per track, drum fills, rolls and kits, patterns of up to four bars with swing, a polyphonic synth, reverb and tape; the game's model of the song (`src/music/`) covers all of it and the game boots into a four-bar lo-fi song. The core groovebox (`src/ui/`) is the front of a piece of fantasy hardware drawn flat over the room: a pad matrix, eight encoders that page through every engine parameter, a display, buttons. See `docs/specs/02-notes-and-lofi.md`, and "How the core groovebox works" in it for every control and key.

**Current phase: the groovebox core** (engine, patterns, sounds), until writing any kind of music in it feels good. The party room in `src/room/` is only a test room: its look is not the game's style, so do not polish or restyle it. Visual design comes later, with the user, one element at a time.

## Commands

Always go through these scripts rather than calling `godot` directly. They refresh the import cache first; without that, a newly added `class_name` is unknown and unrelated scripts fail to parse.

- `tools/check.sh` — format check, lint, load every script and scene, run tests, for both GDScript and the Rust audio workspace (plus a dependency licence check). Run after every change. `--fix` reformats first.
- `tools/test.sh [--only drum]` — Godot tests only. They run headless, so audio is mixed for real but silently. `--only` runs just the test files whose name contains that text (the whole suite takes about a minute and three quarters).
- `tools/shot.sh [--frames 10,60] [--input ...] [--realtime] [res://scene.tscn]` — run the game hidden and save PNGs to `.shots/`, then Read them. Use it to verify anything visual.
  - `--input 5:move_forward+,140:move_forward-,150:interact` presses input actions at frames (`+` hold, `-` release, bare is a tap). That example walks to the booth and sits down.
  - More kinds of `--input` entry drive the groovebox once seated: `170:tap=track:9` clicks something on its faceplate by id (track 9 is the keys), `180:key=M` presses a key, `190:tap=pad:0:13+,192:move=pad:7:13,194:tap=pad:7:13-` drags, `200:wheel=dial:2*-3` turns the wheel. The ids are in `src/ui/panel_layout.gd` (`play`, `fold`, `master`, `soft:3`, `dial:0`, `pad:column:row`...). A tap takes two frames, so leave a few between entries.
  - An instrument in the room is driven the same way while the player is focused on it, with its name in front of the id: `tap=keyboard/step:3`, `wheel=keyboard/knob:0*2`, `tap=keyboard/key:12+`, `hover=keyboard/play`. `5:move_right+,112:move_right-,115:move_forward+,157:move_forward-,180:interact` walks to the keyboard and focuses on it; `key=Tab` looks up at the room; the `interact` action (not the E key, which is a note there) or `key=Escape` leaves. The keyboard's ids are listed in the iteration 3 spec. The drum machine is `drums`: `5:move_right+,112:move_right-,115:move_forward+,232:move_forward-,250:interact` walks to it and focuses on it, `tap=drums/step:1:4` presses the snare's pad on the fifth step, `tap=drums/mode:0` shows velocity on the pads, `tap=drums/length` and then `tap=drums/bar:1` makes the pattern two bars long, `tap=drums/new_song` twice (or `key=0` twice) starts an empty song, `wheel=drums/knob:2*3` turns a voice knob, `key=Shift+` holds Shift; its ids are in the spec too.
  - `look=300x-40` drags with the right mouse button by that many pixels: it turns the camera, on foot or at a piece of gear. Directions of `move_*` follow the camera.
  - `--realtime` runs at real speed. Needed for anything driven by the music; see Gotchas.
- `tools/render.sh [--song songs/lofi.json] [--name x] [--bars 4] [--solo keys] [--set keys.level=0.2] [--patch keys=patches/synth/warm-pad.json] [--kit kits/dusty.json] [--fill 4] ...` — render a song file with the audio engine offline to `.shots/audio/` as a WAV, a spectrogram and a waveform picture, then Read the pictures. It also prints numbers for the mix and for each track alone: peak, RMS, an A-weighted level ("to the ear"), how the energy splits across six bands, and how alike left and right are (1 is mono), over everything and above 300 Hz. This is how an agent "hears". Never play sound: the user is at this machine. `--help` lists the rest (`--mute`, `--tail`, `--seed`, `--sweep`, `--hold`...).
  - `tools/render.sh --describe` prints every engine parameter as tables, straight from the engine; `--describe-json` the same as JSON.
- `tools/make_songs.py` — rebuild `songs/empty.json`, `songs/starter.json` and `songs/lofi.json` from the kit and patch files plus the notes written in that script. Those three songs are edited there, not by hand.
- `tools/build.sh` — build the Rust audio extension into `bin/`. Needed once after a fresh clone; after that the other tools rebuild it whenever something under `audio/` changed.
- `tools/play.sh` — for the user only: the game in a normal window with sound.

## Layout

- `src/` — the game.
  - `music/` — `Music` (autoload), and the song as data: `Song`, `Track`, `Note`, `SongKey` (the key and its chords), `Patch` (a named sound), `Kit` (a named set of patches for the drums), `Param` (knob maths for an engine parameter). See "The music contract".
  - `gear/` — instruments as objects in the room. `Focusable` (anything you walk up to and focus on; `Main` only knows these), `Instrument` (focus, the two views, the pointer on real parts, hands), the parts (`GearPart`, `GearButton`, `GearPad`, `GearKey`, `GearKnob`, `GearLight`, `GearScreen`, and `GearPadField` with its `GearCell`s for a big grid of pads drawn as one mesh), `GearHands`, `GearLook`, `BarPager` (which bar sixteen step pads stand for, and setting the pattern's length on the bar buttons). Also `NewSongButton` (the red button on each instrument that wipes the song, with its guard). `gear/keyboard/` is the synth keyboard built on it: `SynthKeyboard`, `KeyboardBody`, `KeyboardScreen`, `StepWriter`, `KnobPages`. `gear/drums/` is the drum machine: `DrumMachine`, `DrumBody`, `DrumLights`, `DrumScreen`, `StepHand` (the pointer on a step pad), `BeatWriter` (changing a hit), `DrumKnobs`, `FeelDial`.
  - `groovebox/station.gd` — the booth (a `Focusable`) and the groovebox "hardware" on it, which only mirrors; sitting there opens the flat panel.
  - `ui/` — `Hud`, and the core groovebox as you play it when seated at the booth. Instruments reuse its encoders (`Dial`, `ParamDial`, `NumberDial`, `PickDial`, `DialBank.build`), `LiveKeys` and the flat drawing helpers in `Gear` for their screens. `GrooveboxPanel` is the Control (input, and what each button does). Around it: `PanelLayout` (where everything is; each pressable thing is a `Spot` with an id), `NoteGrid` (what the pads stand for and do), `DialBank` with `Dial`, `ParamDial`, `NumberDial` (the encoders, built from the engine's description), `LiveKeys` (the computer keyboard as a piano), `SongShelf` (load, new, save), and the drawing: `PanelPainter`, `DisplayPainter`, `PadMatrix`, `Gear` (the look).
  - `player/` — `Player`, its placeholder body, `CameraRig`.
  - `room/` — the party room and everything in it that reacts to the song; `room/shaders/`.
  - `core/` — `Controls` (autoload, input actions defined in code), `Shapes` (mesh helpers).
- `dev/` — dev-only code that runs inside the engine: screenshot and scripted-input autoload, test base class, test runner.
- `tests/` — `test_*.gd` scripts extending `TestCase`, with `test_*` methods using `check`, `eq`, `near`. `music_case.gd` is what the tests of `Music` share, and `gear_case.gd` what the tests of the instruments share (the game, and real mouse and key events on parts found by id); `tests/data/` holds song files that both the game's tests and the engine's read.
- `tools/` — shell entry points.
- `songs/` — song templates (JSON), read by the game and by the offline renderer; the game starts with `songs/lofi.json`. `patches/<kind>/` — named sounds (JSON) for `synth` tracks and for each kind of drum (`kick`, `snare`, `clap`, `hat`, `open_hat`, `tom`, `perc`, `cymbal`). `kits/` — a patch for each drum, by name. The formats are in the iteration 2 spec, and what iteration 3 added to them in its own. What the player saves goes to `user://songs/` and `user://patches/`.
- `audio/` — Rust workspace, invisible to Godot (`.gdignore`).
  - `audio/core` (`groovebox-core`) — the audio engine. Pure Rust, no Godot, no dependencies. `Engine` renders on the audio thread; `Controls` (all atomics) is how every other thread sets parameters and notes and reads back state. Tested by rendering offline.
    - `params.rs` is the single source of truth for every knob: the track table and one table of named parameters per kind of track. A new parameter is one line there plus reading it where it is used; `describe()`, the renderer's `--set` and song files pick it up by name.
    - `engine.rs` (sequencer and mix), `synth.rs` (the polyphonic synth all three melodic tracks are instances of), `drums.rs` (four generators behind the eight drums), `fill.rs` (the drum fill), `reverb.rs`, `tape.rs`, `fx.rs` (echo, stutter), `filter.rs`.
    - `song.rs` reads song, patch and kit files for the renderer and the tests, with its own small JSON reader. The engine itself never touches files.
    - `src/bin/render.rs` is the offline renderer behind `tools/render.sh`.
  - `audio/godot` (`groovebox-godot`) — thin gdext binding. Exposes `GrooveboxStream`, an `AudioStream`. Its API is documented in the iteration 2 spec under "Binding API".
- `groovebox.gdextension`, `bin/` — how Godot finds the built extension. `bin/` is build output, not committed.

## The music contract

Three layers, and each only talks to the next:

1. **`Song`** is the data: tempo, swing, a pattern of up to 64 steps, the key, a `Track` of `Note`s for each of the engine's tracks (real pitches, velocity, length, chance, nudge, repeat), and the engine parameters the song sets, by name. It reads and writes the JSON song format. The key (`SongKey`) exists only here: it says which notes to highlight and builds chords; the engine plays any pitch.
2. **`Music`** (autoload) owns the song, pushes it to the engine, and publishes what is being heard: `step`, `bar`, `beat_phase`, `bar_phase`, `level(track)`, `pitch(track)`, `voices(track)`, `filter_open`, `fx`. It is the only code that touches `GrooveboxStream`.
3. **The world** reads `Music` every frame and never anything else. A new reactive object is a node whose `_process` reads those values; see `src/room/` for examples.

Read anything, change only through `Music`. Whatever plays or edits (the core groovebox today, an instrument lying in the room later) calls `Music`: `note_on`, `note_off`, `play_note`, `preview_note`, `put_note`, `remove_note`, `set_param`, `apply_patch`, `apply_kit`, `set_mute`, `set_solo`, `set_fill`, `roll_on`, `roll_off`, `open_song`, `save_song` and a few more. The functions on `Song` and `Track` that change them do not tell the engine; they are for `Music` and for building a song in code before `Music.load_song`. The whole interface is documented in the iteration 2 spec under "The game-side interface", and what iteration 3 added (the drums, feel, fills, rolls, kits) in its spec under "As built by package A".

`Music.level(track)` is each track measured against the loudest it has been lately, so it fills 0 to 1 at any velocity and volume. Good for lights, wrong for a mixer meter.

What each thing in the room follows today: kick → speakers, floor flash, lens; snare → wall neon; hat → booth trim; bass → floor colour; keys → the crowd's glow; lead → ceiling bars and moving lights; filter → fog, blur, darkness; held effect → glitch, colour split, wide lens. The keyboard lights itself from the track it is playing: its pads, keys, strips and glow. The drum machine lights itself from the eight drum tracks: its pads, the lights on its back, the glow under its table.

The tracks are the engine's: eight drums (`kick`, `snare`, `clap`, `hat`, `open_hat`, `tom`, `perc`, `cymbal`), then `bass`, `keys`, `lead`. `Song` builds its tracks, with their names and colours, from what the engine describes (`Song.layout()`), so a track added to the engine's table is a track in the game with no other change. Tracks are numbers wherever something is played or edited, in that order; get one with `Music.song.track_index(&"keys")` and never write the number down. `Song` and `Note` repeat a few of the engine's sizes; `Music` asserts that they match.

## Conventions

- Typed GDScript everywhere. An untyped declaration is a compile error in this project.
- All art is generated by code: `_draw()`, shaders, particles, procedural meshes and animation. Do not add image or model assets without asking.
- Keep `.tscn` files thin and build node trees in code where practical. Hand-edited scene files are easy to corrupt.
- Commit the `.uid` files Godot creates next to scripts.
- "Helping wheels" (narrower knob ranges, guard rails) belong to the game, never to the engine, which takes physical units (Hz, 0 to 1) and stays neutral. There are none at the moment: the core groovebox shows the engine's own ranges, and `Param` maps them to knob travel.
- `songs/*.json` and `patches/` are generated or tuned by hand elsewhere (`tools/make_songs.py`). Tests must not depend on the exact notes or levels in them; build a song in code instead (see `_beat()` in `tests/test_music.gd`).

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
- Under `--headless` Godot's dummy audio driver mixes about 93 ms at a time (eight engine blocks back to back), and only the last block's report is ever seen. So in tests `Music.step` can skip a step at fast tempos: wait for a condition, never count steps or frames. Levels are the exception: the engine holds each track's peak (and the output's) until `get_state()` reads it, so a short hit is reported once however many blocks went by.
- `GrooveboxStream.get_state()` takes those held peaks when it reads them. It has one owner, `Music`; a second caller would steal hits from whatever follows `Music.level()`. A test that needs the raw state makes its own `GrooveboxStream`.
- The engine reads the pattern one step ahead of the music, so that a note can be early (a nudge, a rushed track). A note written less than a step before it is due is first heard the next time round.
- A note is replaced whole: `Music.put_note` on a step that has a note takes every field from the call. Whatever edits one field of a note must pass the others back, or its nudge and repeat return to 0 and 1.
- Mute is a track parameter and is saved with the song; solo lives in `Music` and is not. `Music.level` of a track that is muted, or silenced by another's solo, is 0.
- The reverb and echo of one test ring on, far below hearing, for seconds into the next. On the master bus there is no exact silence between the hits of a later test: `MusicCase` finds hits by a threshold there. Exact timing is tested on a fresh `GrooveboxStream` on its own bus (`tests/test_audio_engine.gd`) and in Rust.
- The lo-fi song's tape hiss and crackle keep sounding while the loop is stopped. A test that needs silence loads a song built in code (`Song.new()` has no tape).
- `Music` reports problems (an unknown parameter, a song file that had to be clamped) through its `warned` signal and a printed line starting `music:`. Those lines in the test output are tests provoking them on purpose.
- Tests that write files write to `res://.shots/tests/` (ignored by git), never to `user://`, which is outside the project.
- Songs and patches are plain JSON read with `FileAccess`, not imported resources. An export preset will have to include `*.json` explicitly, or the built game finds no songs.
- In tests, send mouse clicks with `get_viewport().push_input(event, true)`: the headless window is 64 pixels wide, and without `true` positions are scaled to it.
- Tests of the groovebox press things by id, never by position: `panel.center_of("pad:3:0")` (see the helpers in `tests/test_panel.gd`). `push_input` is handled at once, so no frame has to pass between a press and what it did.
- Test files run in alphabetical order and share the one `Music`. The first test of `tests/test_music.gd` looks at the song the game booted into, so no test file that loads a song may sort before it (hence `test_the_drum_machine.gd`).
- The pads of a synth track are not drawn every frame, only when what they show has changed. That is decided by `PadMatrix._state()`: anything new that the pads show has to be added to it, or the pads will lag behind.
- With `KEYS` on (the computer keyboard as a piano) the letters A to K and the row above are notes, and the panel swallows them before anything else sees them. Anything that must work while playing needs a key outside those: that is why the effect is also on B and getting up also on Esc.
- An input action's keys are physical positions (`physical_keycode`), so they do not move with the keyboard layout.
- Whatever is focused on sees keys before `Main` and takes the ones it uses. At the synth keyboard the letters are always notes, E among them, so only Esc leaves there; Tab switches its view (at the flat panel Tab is the next track). The drum machine uses A to K for its voices and not E, so E leaves it as well.
- Parts of an instrument are found through the camera: `Instrument.point_of(id)` and `part_at(screen_point)`. Both work headless, so tests click real parts with real mouse events. A test must not assume where a part is on the screen.
- While the player is focused on an instrument their body is hidden and `GearHands` is drawn instead, and the camera asks for a steady picture: no lens breathing, and `PostFx.steady` holds back the blur, the colour split and the jumping bands. Anything new that makes the picture hard to read should respect `PostFx.steady` too.
- The game's font has letters, digits and punctuation only: no arrows or symbols. Lettering on gear uses words.
- A window that is not 16:9 (the headless one is not) shows more or less of an instrument than the game does. A test that asks whether a part is in the picture puts the point through the lens itself (`_in_picture` in `tests/gear_case.gd`) instead of asking the camera.
- `Patch.library` and `Kit.library` read files every time they are called. Anything that shows a list of sounds or kits every frame (a knob, a screen) keeps the list and reads it again when the player focuses on it (`DrumKnobs.refresh`).
- A `RefCounted` object that keeps dials whose functions are its own keeps itself alive for ever, and Godot then reports "resources still in use at exit", which the tools treat as an error. Give such dials static functions (`DrumKnobs`), or keep them on a node.
- The room's moving lights and washes are at a fifth of their strength while the camera holds the picture steady over an instrument (`StageLights`, from `PostFx.steady`), and back to full in the view of the room.
- A press on one of the drum machine's step pads is decided when it ends: short and still takes the hit away, long chooses it, moved is a drag. A test or a screenshot run that wants to keep a hit must not tap its pad.
- The red `NEW SONG` button of an instrument (`new_song`, the key `0`) only wipes the song on a second press within three seconds, and anything else pressed in between (a part, a knob, any key) stands it down: a test or a screenshot run sends the two presses one after the other. `Instrument` handles the button for every instrument; an instrument's `_key` never sees its key.
- While an instrument's `LENGTH` is lit (`length`, the key `B`) its `BAR` buttons and the number keys 1 to 4 set the pattern's length instead of what they usually do, and it stays lit until one of them is pressed. A test or a screenshot run that wants a bar on the pads must not leave it lit.
- The screen of an instrument is a `SubViewport` drawn every frame. Its picture has no mipmaps, so it is sized to what it covers in the focused view; from across the room it shimmers a little.
