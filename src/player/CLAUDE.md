# `src/player/`: the player and the camera

Loaded when you work under `src/player/`, after the root `CLAUDE.md` and `src/CLAUDE.md`.

## Layout

- `player/` — `Player` (steering, the jump, pushing what it walks into, being knocked along by what flies into it, floating; `player.grabber` is its `Grabber`), `PlayerBody` (a `Creature` from one hand-written recipe), `CameraRig`.

## Gotchas

- The follow camera stays in front of what is on the physics layer `CameraRig.BLOCKS_VIEW` and nothing else. `PartyRoom` puts the room's shell on it; a new wall has to be put on it too, and guests and gear must not be.
- A seated view may come with its framing (`enter_seated(view, fov, steady, framing)`: a function of the picture's shape, `aspect()`, width over height), which the rig asks again whenever the picture changes shape: an instrument's face square on (`GearFace.frame`) fills a picture of 16 by 9 and one of 21 by 9 alike. `aspect()` is the viewport's visible rectangle's (the game's 2D size, stretched as the window is: the same shape as the window); headless it is the test window's, which is not 16:9, so a test asks the face itself at the shape it wants (`face.frame(16.0 / 9.0)`, `tests/test_square_on.gd`). `enter_follow` drops it. The glide to a seat, a section moved in on and back out is the same ease-out at `SMOOTHING` (9 a second: two thirds of the way in a ninth of a second, there in about a third, no overshoot), as Big Walk's arms snap to a pose.
- The rig's camera leaves out one render layer, `Layers.OUT_OF_SIGHT`: a studio's wall that stands between the camera and the gear sat at is put on it (`StudioWalls`, `src/studio/CLAUDE.md`). A camera made elsewhere (a dev scene's view) has every layer and sees such a wall.
- Putting the player somewhere in one frame (`global_position = ...`) is, to the physics engine, a body moving at sixty metres a second: a thing it touches on the way is hit like that. `Player.sit` and `Player.stand` make the things blind to the player for three frames. A test that moves the player by hand waits a few physics frames before it puts a thing beside them.

## Elsewhere

- `Player`'s and `CameraRig`'s numbers are static variables, tunable live; the walk is `WALK_PACE`, which is `WALK_SPEED` (a constant the tests use) unless tuned: `src/core/CLAUDE.md`.
- A body moved every frame keeps everything that touches it awake (why the player's is left alone, `Player._resting`), and a held thing's shapes are on the player's body: `src/props/CLAUDE.md`.
- A body at rest is not told about gravity (`player.get_gravity()`): `src/core/CLAUDE.md`.
- `PlayerBody` is a `Creature`: `settle()` and how it animates itself, `src/creature/CLAUDE.md`.
