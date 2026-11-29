# `src/level/` and `levels/`: the level kit

Loaded when you work under `src/level/`, after the root `CLAUDE.md` and `src/CLAUDE.md`; `levels/CLAUDE.md` sends you here. `my_levels/` is the user's: an agent never writes there (the root's Layout).

## What exists

**The level kit** (iteration 10, `docs/specs/14-level-kit.md`, package A): a place is **a level, plain data** (`levels/NAME.json`: a list of pieces, a piece a line; `Level`), and the game asks the level, never constants. Each kind of piece (hall, studio, lobby, platform, ramp, wall, neon, truss, dance floor, speaker, equalizer, light bars, house lights, spawn, gear, stage side, guests, keep clear, star spot, thing, show light, marker, view) is **one `@tool` script** in `src/level/kinds/` that holds its fields (`@export`), builds itself, tells the game its facts and says what is wrong with it; `LevelKinds` is the table. `PartyRoom.new(level)` builds the room from the pieces and `LevelFacts` (`room.facts`, `PartyRoom.level_facts()`) is what everybody asks: `ground(x, z)`, the hall, where guests may stand, where the gear goes, the star spots, the show's lights, the things, the spawn. The game starts in **the playground** (`levels/playground.json`, everything "The playground" in `src/room/CLAUDE.md` tells, to the pixel and the alien) unless told (`--level=NAME`, `main.level`); `levels/shady_club.json` is a second place (one low room, four instruments and the laptop, sixty guests, no lobby, the studio five metres nearer). The studio and the lobby are whole rooms a level places (the middle of the doorway on the hall's inner wall, a quarter turn). The user draws their own levels in Godot's editor (`my_levels/`: theirs, agents never edit them): a level's scene is a `LevelScene` with the pieces as its children, dragged in from the shelf `levels/kit/`, kept on a grid, with dots where the guests will stand, the way to the laptop and warnings drawn while editing; saving the scene writes its data, and running the scene (F6) is the game in it. `docs/level-kit.md` is the how-to. See "As built by package A" in the spec. The playground's measures by name (`STAND_HEIGHT`, `SPAWN_POSITION`, `ramp_end`...) are `Playground` (`dev/playground.gd`), for tests and tools only.

## Layout

  - `level/` — the level kit (iteration 10): `Level` (a level as data: its file, its format and upgrades, `chosen()` for the command line's), `LevelKinds` (the table of kinds; a piece of data to a node and back), `LevelPiece` (what every kind extends: `build`, `tell`, `check`, `sketch`, the grid), `kinds/` (a `@tool` script a kind), `LevelFacts` (what the game knows of a level, `ground(x, z)` among it), `LevelSide` and `LevelOpening` (two of its facts), `LevelScene` (a level's scene in Godot's editor: its helpers, its warnings, saving its data, `walk()`), `LevelWay` (the way on foot between two points, for the editor). See "As built by package A" in `docs/specs/14-level-kit.md`.

## Commands

- `tools/level.sh list | new NAME [--from LEVEL] | check NAME | save SCENE | scene DATA SCENE [GRID] | tidy DATA | kit | editor-check SCENE | edit` — levels without Godot's editor open (iteration 10): `check` says what is wrong with a level and how long its run is; `tidy` writes a level's file the kit's way (every field, a piece a line: the game's own levels are kept so, a test compares); `kit` remakes the shelf `levels/kit/` (after adding a kind); `scene` makes any level's data a scene; `editor-check` runs Godot's editor itself with no window on a level's scene and says what it drew there and any error (the one way an agent sees the editor's side: make a scene in `dev/` for it and remove it after); `new` makes the user a level of their own in `my_levels/` and `edit` opens Godot's editor in a window: both for the user only. An agent never writes into `my_levels/`.

## Gotchas

- A level's pieces are nodes of the kit's kinds (`@tool` scripts), the same in the game and in Godot's editor. In the editor only `@tool` scripts run: a kind's `_sketch()` may call static functions and read constants of the game's classes (`Shapes.box`, `Speaker.CABINET`) but must not make one (`DanceFloor.new()` is an empty shell there) nor touch an autoload; a kind whose `_build()` does either draws a stand-in in `_sketch()`. `GuestFloor` and `StarSpot` are `@tool` so that the editor can work out where guests stand: keep them free of autoloads.
- A piece's name is its node's name: no two pieces of a level are called the same (Godot renames the second, and a round trip would not come back the same). A `view` and a `marker` are called by their name without `view ` or `place ` in front, so that the view `floor` and the place `floor` can both be.
- A level's file is written the kit's way (every field of every piece, numbers to four decimals): after writing one by hand run `tools/level.sh tidy`, or the test that reads the game's levels back fails. A height the game compares (`ground`) is the number the file says (1.3), not the nearest a `Vector3` holds.
- A kind never warns with `push_warning` (its `at:` line is an error to the tools): what is wrong with a level is words (`_check`), printed as lines that start `level:`.

## Elsewhere

- The game asks the level, never constants; a level may have no lobby, booth or rack; `PartyRoom.ground(x, z)`: `src/CLAUDE.md`.
- The studio placed by a level (`Studio.stand_at`, `studio.own`): `src/studio/CLAUDE.md`.
- A new floor that things can land on fast needs the party's depth: `src/props/CLAUDE.md`; a new wall goes on `CameraRig.BLOCKS_VIEW`: `src/player/CLAUDE.md`.
- `Playground`, the playground's measures by name for tests and tools, and `level_sketch.tscn`: `dev/CLAUDE.md`.
