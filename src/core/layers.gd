class_name Layers
extends RefCounted
## The physics layers, named once. A body is *on* layers (`collision_layer`:
## what it is) and *sees* layers (`collision_mask`: what stops it). They are
## named in `project.godot` too, for the editor.
##
## | Layer | Bit | Who is on it |
## |---|---|---|
## | 1 | `WORLD` | What never moves: the room's shell, the gear. |
## | 2 | `PLAYER` | The player's capsule, and the shape of what they carry. |
## | 3 | `THINGS` | Loose things: every `Thing`. |
## | 4 | `GUESTS` | The guests, once they are physical. Nothing is on it yet. |
## | 5 | `VIEW` | What the camera may not go behind: the room's shell. |
##
## A new static body is on `WORLD` without being told: it is layer 1.
##
## And one render layer (what is drawn, not what collides): `OUT_OF_SIGHT`,
## which the game's camera leaves out (`CameraRig`). A studio's wall is put
## on it while it stands between the camera and the gear the player sits at
## (iteration 18, package D: `StudioWalls`); lights still see it, so its
## shadows stay. Everything else is drawn on render layer 1.

const WORLD: int = 1 << 0
const PLAYER: int = 1 << 1
const THINGS: int = 1 << 2
const GUESTS: int = 1 << 3
const VIEW: int = 1 << 4
const OUT_OF_SIGHT: int = 1 << 19

## What stops the player: the room, things lying about, guests.
const PLAYER_SEES: int = WORLD | THINGS | GUESTS
## What stops a thing: all of that, and the player.
const THING_SEES: int = WORLD | PLAYER | THINGS | GUESTS
## What a guest should be stopped by when it becomes physical.
const GUEST_SEES: int = WORLD | PLAYER | THINGS | GUESTS
