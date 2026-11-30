# Iteration 18: levels you build

Started 2026-11-30 on the user's word, while they are away. The level kit (iteration 10, `docs/specs/14-level-kit.md`; the user's how-to `docs/level-kit.md`) makes a place plain data (`levels/NAME.json`) drawn in Godot's editor with a shelf of pieces; the studio is one whole room a level places, its insides built in code with fixed places. This iteration opens the studio to the user's hands first, then grows the kit for every kind of place.

## What the user said

"Probably our next task should be updating the level editor to allow me to build studios with any layout I want, place instrument whatever I want etc so I can make my dream studio and I can design different studios for different progressions of the game. And while we are at it maybe we can also improve the level editor and make that making levels (dance floor, hall, bathrooms, the bar, etc) is easy and fun and powerful. We don't have to all at once of course. Step by step and made for grow plus a few iterations."

Earlier, on the kit (2026-11-28): "I want to learn to model and design levels like this in godot myself with the actual GUI ... Mostly design the layout place some items maybe some basic 3d modeling with simple shapes that matches the game look etc". "The level kit can grow so much also ... placing aliens in places, making zones where certain aliens can move around. We can place a star stands. We can design the stage, the instruments, the bar, the NPCs, dialogues ... But for starter, just having something I can use to design my own places, that will be amazing." And on progression (2026-11-26): "your room or your house also start in a tiny apartment with a laptop to a mansion with a room only for parties at the end game".

## Rules

- A level stays plain data the shipped game loads (no scripts in it), with a format version; new kinds of piece never break old levels.
- `my_levels/` is the user's: no agent writes there. The playground and the shady club keep playing exactly as they do.
- Physical first: the instruments, cables and furniture the user places are the real ones.
- Step by step: each package something the user can open in Godot's editor and try.

## Packages

### A. The plan (now)

- [ ] Read the level kit as built (its "As built" sections, `src/level/`, `levels/kit/`, `tools/level.sh`, `docs/level-kit.md`) and the studio's code (`src/studio/`: every fixed place, `StudioSynths.lineup`, the easy machines' places, `StudioCables` and their `via` routes, the master, the fader, the shelf's bays, the book stand, the camera faces, the tests' walks), and the user's own level if it helps (read only, never write: the play copy's `my_levels/`). Propose how a studio becomes pieces the user places (each instrument a piece, any number of them; the room's walls, door, window and furniture; cables routed between what is placed; the song's tracks given to the synthesizers placed), how a level can hold several studios (progression), what in the code must stop assuming fixed places, and the packages in order, each small and tryable in the editor, then the kit's growth for halls, bars and bathrooms as later iterations. Plain words for the user; technical detail for the agents.

### B onwards. From the plan

## Status

- 2026-11-30: written; A started (one Opus agent).
