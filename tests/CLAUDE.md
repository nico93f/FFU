# `tests/`: the Godot tests

Loaded when you work under `tests/`, after the root `CLAUDE.md`, whose Gotchas hold for every test (an assertion in each, every test passing first in a fresh game, the wall clock, files only under `res://.shots/tests/`).

## Layout

- `tests/` — `test_*.gd` scripts extending `TestCase`, with `test_*` methods using `check`, `eq`, `near`, and `wall_seconds` to wait. `music_case.gd` is what the tests of `Music` share, and `gear_case.gd` what the tests of the instruments share (the game, and real mouse and key events on parts found by id); `tests/data/` holds song files that both the game's tests and the engine's read.

## Conventions

- `songs/*.json` and `patches/` are generated or tuned by hand elsewhere (`tools/make_songs.py`). Tests must not depend on the exact notes or levels in them; build a song in code instead (see `_beat()` in `tests/test_music.gd`).

## Gotchas

- Under `--headless` Godot's dummy audio driver mixes about 93 ms at a time (eight engine blocks back to back), and only the last block's report is ever seen. So in tests `Music.step` can skip a step at fast tempos: wait for a condition, never count steps or frames. Levels are the exception: the engine holds each track's peak (and the output's) until `get_state()` reads it, so a short hit is reported once however many blocks went by.
- The reverb and echo of one test ring on, far below hearing, for seconds into the next. On the master bus there is no exact silence between the hits of a later test: `MusicCase` finds hits by a threshold there. A threshold alone is not enough: the tail of a noisy drum flickers as it fades through it, and now and then comes back just over it after a quiet stretch, a dozen milliseconds after the hit. So `MusicCase._onsets` counts only a sound that also rises to `HIT_LEVEL` within a few frames; whatever looks for hits another way on the master bus has to do the same. Exact timing is tested on a fresh `GrooveboxStream` on its own bus (`tests/test_audio_engine.gd`) and in Rust.
- A song with tape (the lo-fi song) keeps hissing and crackling while the loop is stopped. A test that needs silence loads a song built in code (`Song.new()` has no tape).
- In tests, send mouse clicks with `get_viewport().push_input(event, true)`: the headless window is 64 pixels wide, and without `true` positions are scaled to it.
- Tests of the groovebox press things by id, never by position: `panel.center_of("pad:3:0")` (see the helpers in `tests/test_panel.gd`). `push_input` is handled at once, so no frame has to pass between a press and what it did.
- Headless a MultiMesh gives back white for every instance colour: a test reads what a tile or a cone shows from the script (`DanceFloor.resting`, `ClubBeams.drawn`, `ClubShow.shown`, `body`, `rim`), not from the mesh.

## Elsewhere

- Each area's file says how its tests wait (for a signal, a mode or a condition) and set up: read it before testing that area.
- How many guests a test should have, and how to have them all built: `src/crowd/CLAUDE.md`.
- The party starts silent, so a test that needs music loads its own song: `src/music/CLAUDE.md`; a song in the studio goes into `studio.music` by hand: `src/studio/CLAUDE.md`.
- A test of another place sets `main.level`, and the playground's measures are `Playground`: `src/CLAUDE.md`.
- Raw engine state in a test comes from a `GrooveboxStream` of its own (`get_state()` has one owner, `Music`): `src/music/CLAUDE.md`.
- Whether a part is in the picture (`_in_picture` in `gear_case.gd`): `src/gear/CLAUDE.md`.
- A test that follows a guided recipe waits for a step's mark or the sidekick's line, never frames, and waits a frame before it loads the party's song: `src/guide/CLAUDE.md`.
- What the sandbox's keys do is said by the god mode panel's entries, not the hint line (`main.god.says(&"gravity")`); an entry is pressed from a test with `main.god.press(id)` and `set_value(id, value)`, or with real events at `main.god.panel.capture_point("god/" + id)` (`tests/test_god_mode.gd`): `src/god/CLAUDE.md`.
