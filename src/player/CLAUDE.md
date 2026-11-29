# `src/player/`: the player and the camera

Loaded when you work under `src/player/`, after the root `CLAUDE.md` (its line in Layout) and `src/CLAUDE.md`.

## Gotchas

- The follow camera stays in front of what is on the physics layer `CameraRig.BLOCKS_VIEW` and nothing else. `PartyRoom` puts the room's shell on it; a new wall has to be put on it too, and guests and gear must not be.
- Putting the player somewhere in one frame (`global_position = ...`) is, to the physics engine, a body moving at sixty metres a second: a thing it touches on the way is hit like that. `Player.sit` and `Player.stand` make the things blind to the player for three frames. A test that moves the player by hand waits a few physics frames before it puts a thing beside them.

## Elsewhere

- `Player`'s and `CameraRig`'s numbers are static variables, tunable live; the walk is `WALK_PACE`, which is `WALK_SPEED` (a constant the tests use) unless tuned: `src/core/CLAUDE.md`.
- A body moved every frame keeps everything that touches it awake (why the player's is left alone, `Player._resting`), and a held thing's shapes are on the player's body: `src/props/CLAUDE.md`.
- A body at rest is not told about gravity (`player.get_gravity()`): `src/core/CLAUDE.md`.
- `PlayerBody` is a `Creature`: `settle()` and how it animates itself, `src/creature/CLAUDE.md`.
