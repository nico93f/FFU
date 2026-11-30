# `dev/`: dev-only code that runs inside the engine

Loaded when you work under `dev/`, after the root `CLAUDE.md`.

## Layout

- `dev/` — dev-only code that runs inside the engine: screenshot and scripted-input autoload, test base class, test runner, and three scenes for looking at things: the line-up of creatures in plain light (`lineup.tscn`), `things.tscn` for the things that can be grabbed, the grab itself and what a heap costs, the game with cameras, a stopwatch and cues (throw this at that alien, lift off) for looking at the crowd (`rave.tscn`; what it measures for `tools/bench.sh`, and what `rave-off` switches off, is `rave_bench.gd`), and the game with a test bench for the song's chords in the studio (`chords.tscn`, `chord_bench.gd`). `playground.gd` (`Playground`) is the playground level's measures by name, for tests and tools only (a test holds them against the level); `level_tool.tscn` is what `tools/level.sh` runs; `level_sketch.tscn` is a level as Godot's editor draws it while it is built (its pieces sketched, the guests' dots, the way), for a picture: `tools/shot.sh --arg level=shady_club res://dev/level_sketch.tscn` (`--arg sketch-view=side` from over a corner).

`boot.gd` is what `tools/quick.sh` runs (the main scene headless for a few seconds), and `tune.gd` what `tools/tune.sh` runs (`Tunables` against a tuning file).

## Elsewhere

- `res://dev/rave.tscn`'s arguments (views, places by name, stars, throws, measuring...) and `res://dev/lineup.tscn`'s: `tools/CLAUDE.md`, under `tools/shot.sh` (all of them are listed at the top of `dev/rave.gd` and `dev/lineup.gd`).
- `rave_lights.gd` (`dev/rave.tscn`'s cues for the lights that are things), `light_cost.gd` (`rave-light-cost`: what each kind of light costs a frame, measured inside one run) and `light_run.input` (the presses of the clip of a light carried from the store and thrown up into its socket): `src/lights/CLAUDE.md`.
- `synth_clip.input`, `plug_clip.input`, `roll_clip.input`, `sounds_clip.input` and `fader_clip.input` (the presses of the clips of iteration 15's packages A, B, C, D and S: SYNTH 1's eight bars, the Lug into SYNTH 1, SYNTH 2's piano roll, SYNTH 2's SOUNDS and SHAPE pages, the fader by the studio's door): `src/studio/CLAUDE.md`. `chords.gd`'s `chords-measure` measures those pages too (`sounds_us`, `shape_us`). `shared_loops_clip.input` (package G's: a chorus sharing the verse's drums on ARRANGE): `src/gear/laptop/CLAUDE.md`. `synth4_clip.input` (package D2's: SYNTH 4's brass stabs on its piano roll, its row on ARRANGE): `src/studio/CLAUDE.md`. `cables_clip.input` (package E's: the Lug's plug carried from SYNTH 1 to SYNTH 4, a groove pressed and a light running down the cable) and `chords.gd`'s `chords-place` and cable views: `src/studio/CLAUDE.md`. `pointer_clip.input` (iteration 17's package A: the pointer alone at SYNTH 2's keys, piano roll and SHAPE page, then at the drum machine) and `chords.gd`'s `hands_us` and `hands_processed`: "As built by package A" in `docs/specs/21-instruments-anyone-can-read.md`.
- `res://dev/things.tscn`: `src/props/CLAUDE.md`; `res://dev/chords.tscn`: `src/studio/CLAUDE.md`; `res://dev/crank_songs.tscn`: `src/gear/crank/CLAUDE.md`; `res://dev/guide_cost.tscn` (what a guided recipe costs a frame) and `dev/guide_clip.input` (the presses of a clip of the whole house recipe): `src/guide/CLAUDE.md`.
- `rave-god=FRAME:ID` (an entry of the god mode panel pressed or set at a frame), and `dev/rave.gd` finding the game again after the panel loaded another level (`_adopt`): `src/god/CLAUDE.md`.
- `Playground` and the rule that nothing in `src/` names a place of the playground: `src/CLAUDE.md`; `level_tool.tscn`, behind `tools/level.sh`: `src/level/CLAUDE.md`.
- `DevCapture` and Movie Maker (the movie's size from `--shot-size`): `tools/CLAUDE.md`, Gotchas.
- The test runner and `TestCase`: `tests/CLAUDE.md`, and the root's Gotchas on tests.
