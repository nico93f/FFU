# `src/core/`: input actions, shapes, layers, gravity, the lift-off

Loaded when you work under `src/core/`, after the root `CLAUDE.md` and `src/CLAUDE.md`.

## Layout

  - `core/` — `Controls` (autoload, input actions defined in code), `Shapes` (mesh helpers), `Layers` (the physics layers, named once: world, player, things, guests, view), `Gravity` (autoload: the world's gravity as one level from 0 to 1, changed smoothly with `Gravity.set_level`), `Liftoff` (autoload: the low-gravity moment. `Liftoff.start(bars)` and `Liftoff.stop()`; it keeps the time by the song and tells the things, the crowd and the player when to leave the floor, when a kick pushes them and when to come down).

## Gotchas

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
