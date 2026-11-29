# `src/core/`: input actions, shapes, layers, gravity, the lift-off

Loaded when you work under `src/core/`, after the root `CLAUDE.md` and `src/CLAUDE.md`.

## Layout

  - `core/` — `Controls` (autoload, input actions defined in code), `Shapes` (mesh helpers), `Layers` (the physics layers, named once: world, player, things, guests, view), `Gravity` (autoload: the world's gravity as one level from 0 to 1, changed smoothly with `Gravity.set_level`), `Liftoff` (autoload: the low-gravity moment. `Liftoff.start(bars)` and `Liftoff.stop()`; it keeps the time by the song and tells the things, the crowd and the player when to leave the floor, when a kick pushes them and when to come down).

  - Live tuning, desk mode (`docs/desk-mode.md`): `Tunables` (THE LIST of what is tunable, by group, with each number's default; applying a tuning file; from code for a panel of sliders: `groups()`, `value`, `set_value`, `reset_number`, `range_of`, `reset`; `fresh_text`, `diff_text` for `tools/tune.sh`), `Tuning` (the file's text: its lines, numbers read and written, `same`; and `given` with `fill`, what objects made with `new()` are given), `Tuner` (in the game with `--tune`, made by `Main`: watches the file, F5 and F6, the note in the bottom right corner, `remake_crowd`).

## Gotchas

- Making a class's numbers tunable (`Tunables`): turn each `const` into a `static var` where it stands, its comment kept, between `# gdlint: disable=class-variable-name` and `# gdlint: enable=...` (add `class-definitions-order` to both when constants that stay constants sit among them), and give the class a line in `Tunables.groups()` (`numbers(Class, about)`, `.remaking()` if what they change is made with the crowd). A class whose objects are made again and again (`DanceRanges`) is `made(...)` and calls `Tuning.fill(self)` in its `_init`. Only the UPPER_CASE static variables are listed, found in the script's source: a `const` stays out. A number used where a constant is needed (a test's `const`, a default argument) stays a `const`; `Player.WALK_SPEED` is one, and the walk is tuned through `WALK_PACE` beside it.
- A number the crowd copies when it is made (where guests stand, how a dance is drawn, the far guests' sizes) needs the crowd made again (`Tuner.remake_crowd`: the same seed and count, so stars, knocked guests and guests asked in are lost); `Tunables.Report.remake` says so, and the `Tuner` does it by itself for a saved file. A number read once when a node is made (`Player.RADIUS`, `CameraRig.BASE_FOV`) is left a constant.
- The `Tuner` exists only with `--tune` and never in an exported game; taken out of the tree it puts every number back (`Tunables.reset`). A test of it makes one with `Tuner.wanted(["--tune=res://.shots/tests/..."])` and joins it to the game (`tests/test_tuning.gd`); static variables outlive a test, so one that sets a number puts it back.
- An input action's keys are physical positions (`physical_keycode`), so they do not move with the keyboard layout.
- The low-gravity moment lifts only what is in the hall's air (`Liftoff.lifts(point)`, `Liftoff.room` is the level's hall, `PartyRoom.hall()`); the studio and the lobby keep their weight, each through an `Area3D` that overrides gravity there with the world's level (`Gravity.level`), and the crowd lifts only the guests whose spot is in the hall. So a hand on the physics space's gravity is felt only in the hall: a test that sets it puts the player in the hall first (`test_player.gd`). A `ReflectionProbe` would give the studio its warm ambient light, but it leaves textures behind at exit (an error to the tools): the studio's own materials carry their ambient instead (`StudioLook`).
- A body at rest is not told about gravity either: `player.get_gravity()` can be a moment out of date for a player who stands still. `Gravity.level` is always right. `Gravity` only writes to the physics space while its level changes, so code that sets the space's gravity by hand is left alone, and has to put it back.
- The low-gravity moment (`Liftoff`) only keeps the time. Whatever should float listens to `Liftoff.began`, `pushed` and `ended` and asks `Liftoff.pull` every physics frame while `Liftoff.up`; a node that does so in `_physics_process` switches that off in `_ready` (a node with a `_physics_process` is switched on when it enters the tree, whatever was said in `_init`), or it moves its bodies for ever and nothing sleeps. `Liftoff` is an autoload and outlives the room: `Sandbox` calls `Liftoff.reset()` when it leaves the tree, and a test that starts a moment ends it.
- The moment waits for a kick and counts bars from `Music`, which a run that is not `--realtime` races past: frame numbers mean nothing there. `rave-lift=FRAME:BARS` with many bars holds it up for measuring.

## Elsewhere

- The physics engine, and whatever falls reading the world's gravity every physics frame: `src/props/CLAUDE.md`.
- The keys that act only on foot (F, R, T, Y... and the number row): `src/props/CLAUDE.md`.
- F2 and F3, the sidekick's keys (`guide_ok`, `guide_away`), taken before any instrument: `src/guide/CLAUDE.md`.
- The lift-off in a screenshot run (`lift_off`, `rave-lift`): `tools/CLAUDE.md`.
