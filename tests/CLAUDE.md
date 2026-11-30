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
- No `static var` in a test script: `tools/check.sh`'s and `tools/quick.sh`'s step that loads every script then reports hundreds of instances leaked at exit and fails (found in iteration 15's package D2 with a `static var _lineup: Array[Array] = []` in a test extending `GearCase`). Keep what a test puts back in a constant or an instance variable (`tests/test_a_fourth_synthesizer.gd` trims `StudioSynths.lineup` back to `SYNTHS`).
- In tests, send mouse clicks with `get_viewport().push_input(event, true)`: the headless window is 64 pixels wide, and without `true` positions are scaled to it.
- Tests of the groovebox press things by id, never by position: `panel.center_of("pad:3:0")` (see the helpers in `tests/test_panel.gd`). `push_input` is handled at once, so no frame has to pass between a press and what it did.
- Headless a MultiMesh gives back white for every instance colour: a test reads what a tile or a cone shows from the script (`DanceFloor.resting`, `ClubBeams.drawn`, `ClubShow.shown`, `body`, `rim`), not from the mesh.

### On a busy machine (found 2026-11-29: what each test that failed under load had assumed)

Frames there are long and uneven: 50 to 300 ms each, several physics frames to one drawn frame, the audio mixed late. `--busy 100` (every frame held back 100 ms) reproduces most of it in a few seconds; what starves the audio thread too needs real load (`--repeat 36 --jobs 36` of the test itself).

- A step a frame is a speed only on frames of one length. A test that drags, turns or moves something "so far each frame" drives it by the game's time instead: so far times `get_process_delta_time()` of the frame it resumed in, which is the `delta` the nodes' `_process` gets in that frame (the `process_frame` signal comes before them), cut into pieces when that is long (`test_crank.gd`'s drag).
- `wall_seconds(t)` ends on the first frame after `t`, which on a busy machine is a good way after. A test of something timed by the wall clock (tap tempo, a swipe) notes when it sent each event (`Time.get_ticks_msec()` right after the click: a click is handled at once) and expects what those times say, not what it meant to send (`test_the_studio_laptop.gd`).
- Several physics frames run before each drawn frame. What is worked out in `_process` (what is heard where, eased by the time gone; a carried alien, drawn where its body is) stands still between them: "three physics frames after" may come before any drawn frame, and "no step bigger than X a physics frame" measures the frame rate. Measure what moves in physics frames (the body carried, `PartyRoom.lobby_at`), or hold what is changed for a stretch of the game's time and then read what follows it (`test_together.gd`, `test_the_playground.gd`'s lobby).
- `Music.step` is what is heard, a mix or two after it is written (headless a mix is 4096 frames), and counts through the loop as heard: a test that changes the loop's length and then compares steps waits until the new length is heard (a step past the old length shows up) before taking its first (`test_the_bop_pot.gd`).
- A chance test does not draw a line through the spread of a few seconds' dice. It asks what the dice are meant to give (a ranking), with enough of them: a gaze can be run on its own for minutes of the song at a fixed step inside one frame (`_look_on` in `test_glances.gd`).
- A long file's tests are dealt out to two or more processes that run at the same time, and how long is read from the last run's times (`.shots/test_times.txt`, `PART_SECONDS` 30), which a busy machine stretches: a file of 13 s quiet can run in two parts the next time. So a test that empties or counts a scratch folder uses a folder of its process's own (`SAVES_IN % OS.get_process_id()`, as `test_saving_in_the_studio.gd`, `test_the_shelf.gd` and `test_slamming_cartridges.gd` do); `--repeat` runs whole copies of a file side by side, which needs the same.
- A spring moved on in one step of the frame's length goes wider every frame once the frame is long enough (`src/gear/CLAUDE.md`): a test of anything that springs at a slow machine's frame rate calls its `_process(0.05)` over and over in one frame (`test_the_chord_bar.gd`, `test_crank.gd`).

Found later the same day (iteration 14's ARRANGE tests and the far crowd):

- What a frame reads of the levels (`level`, `track_loudness`, `output_peak`) is the loudest since the place two places before, not at the place it reads: `SongPlayer._hear` adds the reports that came due to the one it published last, so that no hit is skipped. On long frames that reaches back over a bar line: at 95 ms a frame a snare on bar 4's last beat read 0.08 on bar 5's second step, where it had died below 0.05. A test that reads levels bar by bar says a bar is quiet only from the frames whose span is all in it, and that it plays from the frames read on it (`Heard.alone` and `played`, `_loudest_by` in `test_arrange_chores.gd`). Audio captured off a bus is wrong the other way: what came in since the last frame was mixed up to now, a frame or two past the place published. The riser test's `_heard_by_bar` meets that past about 100 ms a frame (2 of 4 at `--busy 100`, 0 of 24 at load 24); not fixed.
- Work a node does a drawn frame at a time (the crowd ranks 48 guests a frame and builds 4) is waited for in drawn frames (`process_frame`), not physics frames, of which several run to one drawn frame on a busy machine (`_settle` in `test_the_far_crowd.gd`).
- The studio's song rests once it has been stopped and quiet for half a second, which long frames pass before a test plays it: started, it wakes, and what it publishes until its engine is heard is in `src/music/CLAUDE.md`.

## Elsewhere

- Each area's file says how its tests wait (for a signal, a mode or a condition) and set up: read it before testing that area.
- How many guests a test should have, and how to have them all built: `src/crowd/CLAUDE.md`.
- The party starts silent, so a test that needs music loads its own song: `src/music/CLAUDE.md`; a song in the studio goes into `studio.music` by hand: `src/studio/CLAUDE.md`.
- In the studio the party is not heard until the fader by the door is opened (and its engine rests meanwhile), and what reaches the ears is read off the `Master` bus a mix block after a change (a muted bus's own meter reads it before the mute): `src/studio/CLAUDE.md`.
- A test of another place sets `main.level`, and the playground's measures are `Playground`: `src/CLAUDE.md`.
- Raw engine state in a test comes from a `GrooveboxStream` of its own (`get_state()` has one owner, `Music`): `src/music/CLAUDE.md`.
- Whether a part is in the picture (`_in_picture` in `gear_case.gd`), and where the camera sits at an instrument whose close view is its face (`_close_place`, iteration 17's package C): `src/gear/CLAUDE.md`.
- A test that follows a guided recipe waits for a step's mark or the sidekick's line, never frames, and waits a frame before it loads the party's song: `src/guide/CLAUDE.md`.
- What the sandbox's keys do is said by the god mode panel's entries, not the hint line (`main.god.says(&"gravity")`); an entry is pressed from a test with `main.god.press(id)` and `set_value(id, value)`, or with real events at `main.god.panel.capture_point("god/" + id)` (`tests/test_god_mode.gd`): `src/god/CLAUDE.md`.
