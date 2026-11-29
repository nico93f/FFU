# Iteration 10: the level kit

Started 2026-11-28, on the user's word, after iteration 9's first five packages.

## Goal

The user builds party places themselves, by hand, in Godot's editor, with tools made for this game; agents make the tools and the pieces they ask for. The game loads a place as plain data. It starts small and is built to grow: more kinds of things to place, and one day an editor for players.

## What the user said (2026-11-28)

- "I want to learn to model and design levels like this in godot myself with the actual GUI so I don't an agent even for making a party place as I want so I can play experiment and have fun myself designing a place like the ones I went or from reference of the internet of nice rave places etc. what you think about at. Mostly design the layout place some items maybe some basic 3d modeling with simple shapes that matches the game look etc"
- "Oooh dude I love the idea of a map builder with all kind of custom tools we can make on the go so it's specialized for this game and I can ask agent to build assents and stuff and I can actually build the world omg this is a great idea"
- "The level kit can grow so much also. I will definitely think about it as a polish tool for users, for regular players to create their own levels. We don't have to start, we don't have to do it super polished from the start, but it has to had a really nice foundation for it. And also, we can make it grow so much. For example, placing aliens in places, making zones where certain aliens can move around. We can place a star stands. We can design the stage, the instruments, the bar, the NPCs, dialogues. So many things. Cutscenes, whatever. So we need to do it in a way we can finish that eventually. But for starter, just having something I can use to design my own places, that will be amazing."
- About the playground the first level will be: "FOr this prototype we should priorize fun. So new layout, places to put lights, lights in a deposit not so far, cartridges and studio closer to the stage. Later other levels might have places very fall apart, maybe you need a vehicle in between, whatever, for my playground i want to be able to do things fast."
- Where the game is going (the venues a kit has to serve): "shady small club -> normal club -> better club -> vip club -> club in the moon", and the last stage "a big party with aliens of all planets waiting for the end of the universe at the end of the last song."

## Rules (the foundation)

1. **A level is plain data the shipped game loads.** Not code, and not something that can carry a script: so players' levels can one day be shared safely, and an editor inside the game can write the same data. Godot's editor with our tools is the first way to author it.
2. **Every kind of thing in a level is a small registered piece** (a floor, a wall, a ramp, a platform, a star spot, a guest zone, a light socket...) with its own description of what it holds. A new kind (an alien placed by hand, a zone where certain aliens roam, a bar, an NPC, a dialogue, a cutscene camera) is added without touching old levels.
3. **A format version from the first day,** and old levels brought up to date when they are opened.
4. **The game asks the level, never constants.** How high the floor is anywhere, where guests may stand and how packed, where the stage's gear goes, the star spots, where the player comes in, what lifts off in the low-gravity moment, what the camera must not pass: all from the level.
5. **The user's level files are the user's.** Agents never edit them. Levels agents make (the playground as it is today, samples) live apart.
6. **The look stays the game's:** pieces are built by code, or from the kit's simple shapes, in the game's materials. All art is code.
7. **Nothing lost:** today's playground, rebuilt as a level with the kit, plays as it does now (the tests, the cost, the pictures).

## Packages

### A. The foundation, and the first tools

- [x] The level as data: the format (versioned), the registry of kinds, loading it in the game (`--level=`, a launcher line), saving it.
- [x] The game reads the level (rule 4) for the hall at least: floors, walls, ramps, platforms, the stand, the stage's places, guest zones (packed, loose, round a platform, keep clear), star spots, the show's lights, where the player comes in, the things lying about. The studio and the lobby as whole rooms placed in a level (where, facing which way) if that can be done soundly in this package; if not, they stay where they are and the report says what it takes. (Done: both are placed.)
- [x] Today's playground as a level, loaded by default, playing as it does now.
- [x] Authoring in Godot's editor: the kit's pieces as nodes to place and size, a shelf of them, helpers drawn in the editor (where guests will stand and how packed, the way from the studio to the stand, what is missing or wrong), a way to walk the level being edited, and saving to the data. (Built and tested through the game; nobody has opened the editor's window on it yet: see "Never seen working".)
- [x] A second, small, different place made with the kit by the agent (a shady little club), as proof that the game does not assume the playground.
- [x] A how-to for the user, for this project (`docs/level-kit.md`): from opening the editor to walking their own room, and how to ask an agent for a new piece or tool.

Later packages (not started): lights as things on the kit's sockets (iteration 9's queue), more kinds, the user's own playground layout (theirs to build).

## As built by package A

### The format

A level is one JSON file: a format number, a name, how many guests, and a list of **pieces**, a piece a line. Metres; `turn` is degrees about the vertical, left out when 0. `levels/playground.json` is 78 pieces of this (some left out here):

    {
    	"format": 1,
    	"name": "The playground",
    	"guests": 400,
    	"pieces": [
    		{"kind": "hall", "name": "hall", "at": [0, 0, -5.5], "size": [40, 9, 37], "neon": true, "colour": [0.1, 0.08, 0.16]},
    		{"kind": "studio", "name": "studio", "at": [0, 0, 13]},
    		{"kind": "lobby", "name": "lobby", "at": [20, 0, -11.5], "turn": 90, "size": [16, 4.5, 14], "offset": 4.5, "share": 0.1, "most": 60},
    		{"kind": "platform", "name": "stand", "at": [0, 0, -19.5], "size": [22, 1.3, 9], "rail": true, "neon": true, "colour": [0.13, 0.11, 0.2]},
    		{"kind": "ramp", "name": "left ramp", "at": [-11, 0, -19.4], "turn": -90, "size": [2.4, 1.3, 4.6], "glow": true, "rail": true, "lip": false, "foot_clear": 2.2},
    		{"kind": "gear", "name": "right keys", "at": [5.8, 1.3, -17.5], "turn": 180, "what": "keys", "side": "right"},
    		{"kind": "guests", "name": "packed floor", "at": [0, 0, -7.5], "size": [34, 13], "how": "packed", "share": 0.85}
    	]
    }

- Every piece has `kind`, `name` (its node's name in the scene: no two pieces of a level are called the same), `at` and maybe `turn`; the rest is its kind's own fields, every one written (so that a default changed in the code later changes no level). Numbers are written to four decimals, a turn to three.
- **Nothing in it can run** (rule 1). A kind is a name looked up in the game's own table; only the fields the kind declares are set, each read by its type (a number, a whole number, yes or no, words, `[x, y]`, `[x, y, z]`, a colour as `[r, g, b]`). A `"script"` in a piece is words that are kept and never used. A test holds this.
- **Versions** (rule 3): `Level.FORMAT` is 1. `Level.STEPS` is where a later format adds a function that brings a level's data one format on; opening runs them in turn. A file from a newer game opens with a warning.
- **Nothing is lost by opening and saving**: a kind this game does not know becomes an `unknown` piece that carries its data whole; a field a kind does not know is kept on the piece (`LevelPiece.extra`); what the top of the file says besides its four keys is kept on the level. A test opens a level "from later" and writes it back.
- **Where levels live** (rule 5): the game's own in `levels/` (`playground`, `shady_club`, `starter`), the user's in `my_levels/` (made by `tools/level.sh new`, never written over, never edited by an agent), a player's one day in `user://levels/`. `--level=NAME` looks in the user's first, then the game's, then the player's; or takes a file's path.

### The registry: a kind is one file

`src/level/kinds/` has a `@tool` script for each kind (23 and `unknown`), each a node (`extends LevelPiece`) and the whole of its kind:

- what it holds: its `@export` variables, which are both the fields of the file (`LevelKinds.data_of`, `piece_of` read the script's own property list) and what the editor's inspector shows;
- how the game builds it: `_build()`, its meshes, bodies and lights as its own children, in its own space;
- what the game should know of it: `_tell(facts)`;
- what can be wrong with it: `_check(facts)`, in words;
- how it looks in the editor: `_sketch()`, by default `_build()`; a kind whose looks need the game running (the dance floor's tiles, a speaker's cones, the show's lights) draws a stand-in.

`LevelKinds.SCRIPTS` is the table. **Adding a kind**: the file, its line in the table, `tools/level.sh kit` (the shelf's scene for it); a test fails if a file in `kinds/` is not in the table or not on the shelf. Old levels are untouched.

The same node is the piece in the game and the piece the user places, so the two cannot part ways. The kinds: `hall`, `studio`, `lobby`; `platform`, `ramp`, `wall`, `neon`, `truss`, `dance_floor`, `speaker`, `equalizer`, `light_bars`, `house_lights`; `spawn`, `gear`, `stage_side`, `guests`, `keep_clear`, `star_spot`, `thing`, `show_light`; `marker`, `view`. `docs/level-kit.md` says what each is.

### How the game asks the level

`PartyRoom.new(level)` makes each piece a node, gathers the level's **facts** (`LevelFacts.from`: every piece tells its own) and has each piece build itself; then it adds what is one for the room (the show, the one rail, the stage's lit sides, the crowd, the stars' platforms). `Main` has `level` (set before it enters the tree; not set: `Level.chosen()`, the command line's or the playground).

`LevelFacts` is plain numbers, and it is what everything asks (rule 4):

- `ground(x, z)`: raised floors (platforms, ramps, the tops of star platforms) are filed in a grid of 1 m squares, each square listing the few it touches; a point looks only at those, exactly (no sampling: a ramp's slope is its formula, an edge is an edge). Most of a dance floor is one look-up. A test compares it with the old room's rule at 23,000 points.
- the rooms: `hall` (what lifts off, what is dark, what beams stay inside), `lobby`, `lobby_door`, `studio_door`; `indoors`, `in_lobby`, `into_lobby`.
- the crowd's plan (`plan_into(GuestFloor)`): the packed zone and its share, the loose zone (the hall's floor if none), what is not floor (`raised`, walls, speakers), circles kept clear (the spawn, ramps' feet, doors), the star spots, where the music comes from (the laptop). `GuestFloor` itself is unchanged: the same crowd, alien for alien (the list of 400 spots is identical before and after).
- `places` (each piece of gear by what it is and its side), `sides` (the stage's lit floors), `show` (the lights), `things`, `spawn` and `spawn_yaw`, `center`, `markers` and `views` for the tools.

`PartyRoom` keeps the names others used where they are not layout: `ground`, `star_spots`, `raised`, `aisles`, `indoors`, `in_lobby`, `place`, `lobby_at`, and `hall()` and `level_facts()` (the facts of the room made last; of the chosen level before any room). Its constants are now only the kit's (how thick a wall is, the looks, how much room guests leave). **The playground's measures by name** (`STAND_HEIGHT`, `SPAWN_POSITION`, `HALL_END`, `ramp_end`...) moved to `dev/playground.gd` (`Playground`), for the tests and tools that are about that level; a test holds each against what the level says. The game never names `Playground`.

Who changed: `Main` (gear where the level has places; a level without a booth, a rack or some instrument has none), `StageSides` (from the facts and the spots the `gear` pieces hang), `StarStages`, `ClubLook.rig()` (the level's `show_light`s), `ClubShow` (`PartyRoom.hall()`), `Sandbox` (`start` from the facts), `Liftoff` (set by the room), `dev/rave.gd` (its places and views are the level's markers and views; `rave-place=keys` is where that gear's player stands, from its piece), `tools/bench.sh` (knows this checkout has named places).

### The studio and the lobby: placed

Both are whole rooms a level places: the middle of the doorway on the hall's inner wall, and a quarter turn that says which wall (0 at +Z, 90 at +X, 180 at -Z, -90 at -X). The hall leaves each a hole in its wall and its low strips of light a gap at the door.

- **The lobby** is built by its piece in its own space (its door at the origin), so it goes wherever the piece does: walls, lining, door, lamps, fog, its own weight. `lobby_at` and `in_lobby` ask the facts in the door's space. A level without a lobby has none (`room.lobby_door` is null; the shady club).
- **The studio** builds itself as before, in its own space, which is the playground's (its door at z 13: `Studio.HALL_FACE`, `DOOR_AT`). `Studio.stand_at(door)` moves the whole room; `contains`, `inside`, `music_at` and what wakes its instruments answer in its own space (`own(point)`). The library and the crate go with it (`Cartridges.stand_at`, `CartridgeLibrary.stand_at`, `CartridgeShelf.placed`). Nothing of what its instruments do was touched. In the playground the two spaces are the same, which is why its tests still read `Studio.KEYBOARD_AT` as a place in the world.
- Tested in the shady club, whose studio is five metres nearer: its gear and bays are in it, the player is heard to be inside, a cartridge off its shelf is slammed into a keyboard on the club's stage and plays. And with that studio moved to the club's +X wall, a quarter turn round: the same, and the player walks out of its swing door into the hall with the cartridge overhead.
- Not done: a studio at 180 or -90, and a lobby anywhere but the playground's (at 90), have not been run; the quarter turns are exact and the code is the same for all four. A room inside the hall, or two of one kind, is warned about.

### The editor's side

- A level's **scene** is a `LevelScene` (`src/level/level_scene.gd`, `@tool`) with the pieces as its children. `tools/level.sh new NAME` makes one in `my_levels/` from the starter (or `--from` any level).
- **The shelf** is `levels/kit/`, a scene a kind, dragged from the FileSystem panel into the view.
- **Saving** the scene writes the data beside it (`NOTIFICATION_EDITOR_PRE_SAVE`; also a button in the inspector, "Save the level's data"). A scale given with the scale tool is folded into the piece's size then.
- **The grid**: a piece moved lands on `snap` (0.5 m; x and z), turns in steps of `snap_turn` (15 degrees) and is never tipped; gear, the spawn and a stage's lit floor are put on the floor under them.
- **Helpers**, drawn a third of a second after the last change: a dot for every guest from the crowd's own plan (`GuestFloor` and `StarSpot` are `@tool` for this), coloured by where it stands; the way on foot from the spawn to the laptop (`LevelWay`, a search over half-metre squares that takes ramps and refuses edges) with its length; warnings on the piece (`_get_configuration_warnings`) and all of them on the root.
- **Walking it**: run the scene itself (F6): a `LevelScene` that is the running scene starts the game in the level as drawn (`walk()`). Or `tools/play.sh --level=NAME`; the launcher has a "Level" line.
- `tools/level.sh` does the rest without the editor: `list`, `new`, `check`, `save`, `scene`, `tidy`, `kit`, `edit`, and `editor-check` (the editor without a window, for an agent).

### Never seen working

No agent can open the editor's window. Everything above runs in tests with the editor's side switched on in the game (`sketching`): pieces draw, the helpers count 400 dots and measure the run, warnings come and go, the grid snaps, the pre-save notification writes the file, a scene run by itself is the game in it. Godot's editor itself was run without a window on the project with a level's scene open (`tools/level.sh editor-check SCENE.tscn`, which has the scene say what it drew): the shady club's scene drew 41 of 41 pieces (133 parts), 60 dots and a run of 24 m; the playground's 78 of 78 (293 parts), 400 dots and 29 m; no error, no warning. And a level's scene run by itself in a hidden window is the game in it (`.shots/club/f6/frame_0060.png`). `dev/level_sketch.tscn` draws a level in a window the way the editor does, by the same code, for a picture (`.shots/sketch/shady_club/frame_0040.png` from above, `.shots/sketch/playground/frame_0040.png` from over a corner). What nobody has seen: the pieces under the editor's own gizmos (dragging, the scale tool, undo), the inspector's button, the dots and warnings as they look, F6 from the editor. If the grid fights a drag, set `Snap` to 0 on the level's top node.

### After the user's first try (2026-11-29)

The user drew in the editor for the first time: a click in the 3D view selected nothing, and the editor froze three times (once duplicating a star spot), hard enough to be killed from the terminal.

- **Selection.** Godot's editor picks only nodes with an owner; the sketches had none. Each mesh and word of a sketch is now owned by its piece (not saved, not listed, not copied by Ctrl+D), so a click selects the nearest piece under the pointer; the hall's floor is left out (a click there selects nothing; the walls select the hall). Proved in Godot's editor itself, headless, on the user's own level with the user's own camera: clicks on 23 pieces selected nothing before and the nearest piece after; `editor-check` says a click selects 41 of 41 pieces of the club, 78 of 78 of the playground. A shelf piece opened and saved on its own keeps no sketch. Not seen: the orange box and the gizmos as they look.
- **A hang, found and fixed.** `GuestFloor._scatter` looked for a free spot for ever when no spot of a guests zone fits: a platform (or a star spot) over the whole packed zone, which a size dragged in the inspector or the scale tool gives at once (a platform's footprint follows its scale). `tests/data/levels/stage_over_the_floor.json` hung the old code (killed after 60 s) and draws in 8 ms now, its guests put anywhere in their zone and the level saying how many have no room. Found by a run of 400 random silly changes to the user's level (moves, kilometre drags, sizes times 0 to 60, scales, duplicates, deletions, a thousand guests), which hung on the 26th before and came back from every one after (the slowest 154 ms).
- **Bounded besides:** the way to the laptop (each square looked at once, a hall over 100 by 100 m not searched and said so, the walk back no longer than the squares), the grid of raised floors (40,000 squares at most), the rings round a star's platform (200 a ring). The way, and every level's crowd at 40 to 1000 guests and three seeds, are the same point for point as before.
- **Not reproduced:** the user's own three freezes. On the user's level, with the code they had, Godot's editor came back at once from everything tried: headless, Ctrl+D on the star spot, Ctrl+C and Ctrl+V (a star inside the star), the copy dragged along across the stage; in a hidden window, a click on every piece in view, a box over the whole view and Ctrl+D. If it freezes again the terminal's last lines are the clue (`docs/level-kit.md`, "If something goes wrong").

### Nothing lost (rule 7), as measured

- **The crowd**: `rave-list` (every alien's seed, size, spot and dance, seed 3) is the same file before and after, byte for byte.
- **The pictures**: eight views with `dance-clock=fixed`, `rave-stop=1`, seed 3 (top, stand, corner, lobby, plan, window, studio, the stage's sides at the house lights), before and after: 0 to 84 pixels of 921,600 differ, where two runs of the same code differ by 62 (the frame counter, a glint).
- **The cost** (400 guests, against `main`, on a machine other agents were loading): the same draw calls (2,818 against 2,815 at the door), triangles and aliens near and far; 158 more nodes (a node and a holder a piece). A frame from the dance floor, the middle of three rounds: 18.19 ms against 17.97; from the door 20.87 against 21.31. Within the noise of the day (rounds of the same checkout spread from 18 to 23 ms).
- **The tests**: all of them, with the playground's measures read from `Playground`; `test_club_lights.gd` finds the lobby's lamps, the tiles and the house lights' rig under their pieces now.
- Clips (15 s, `tools/clip.sh --clean`, the house song): `.shots/clips/level-kit-playground.mp4` and `.shots/clips/level-kit-shady-club.mp4`, each with its sheet.

### What is left

- The show's fan and blinders, and a `stage_side`'s wall of light, look along +Z from a stage at -Z; they do not turn with a level (`ClubShow` was being worked on by iteration 9's package F).
- One hall (the shaders' dark, the low-gravity moment and the beams know one box); one packed and one loose zone; no folders in a scene.
- The studio's front wall is painted the playground's wall colour, whatever the hall's.
- A hall lower than 4 m is warned about: the tallest guest is 3.66 m.
- `ClubLook`'s constants for the playground's rig (`MOVERS`, `MOVER_REST`...) now only describe `levels/playground.json`; a test holds two of them against it.

