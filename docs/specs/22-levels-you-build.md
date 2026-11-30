# Iteration 18: levels you build

Started 2026-11-30 on the user's word, while they are away. The level kit (iteration 10, `docs/specs/14-level-kit.md`; the user's how-to `docs/level-kit.md`) makes a place plain data (`levels/NAME.json`) drawn in Godot's editor with a shelf of pieces; the studio is one whole room a level places, its insides built in code with fixed places. This iteration opens the studio to the user's hands first, then grows the kit for every kind of place.

## In short (for the user)

- A studio becomes a file of its own that you draw in Godot's editor, as you draw your club: every synthesizer, drum machine, easy machine, the laptop, the master, the fader, the shelves, the book stand, the crate and the furniture are pieces you drag in, move and turn, as many as you like.
- Your club's studio piece says which studio file it opens onto, so a studio can be swapped as the game goes on (a bedroom, a club's back room, a mansion), and several clubs can share one.
- You point each easy machine's cable at an instrument in the inspector; the game lays it along the floor round whatever is in the way, and the editor draws it.
- Up to six synthesizers and two drum machines get a sound of their own (what the party's stage can play too); one more stands dark and the editor says why.
- First, today's studio turned into such a file and playing exactly as now, for you to copy and rearrange. Then any number of each, then the room itself (its size, door, windows, lamps), then helpers that warn when something cannot be reached or overlaps, then studios for progression. Halls, bars and bathrooms get the same treatment in the iterations after.
- Four questions for you at the end ("For the user to decide"): nothing waits on them.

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

- [x] Read the level kit as built (its "As built" sections, `src/level/`, `levels/kit/`, `tools/level.sh`, `docs/level-kit.md`) and the studio's code (`src/studio/`: every fixed place, `StudioSynths.lineup`, the easy machines' places, `StudioCables` and their `via` routes, the master, the fader, the shelf's bays, the book stand, the camera faces, the tests' walks), and the user's own level if it helps (read only, never write: the play copy's `my_levels/`). Propose how a studio becomes pieces the user places (each instrument a piece, any number of them; the room's walls, door, window and furniture; cables routed between what is placed; the song's tracks given to the synthesizers placed), how a level can hold several studios (progression), what in the code must stop assuming fixed places, and the packages in order, each small and tryable in the editor, then the kit's growth for halls, bars and bathrooms as later iterations. Plain words for the user; technical detail for the agents. Done: "The plan (package A)", below.

### B onwards. From the plan

In this order; each is one agent, merged and in the play copy before the next starts, unless the lead finds two can run side by side (C and the first half of E touch little in common). Sections named are those of "The plan (package A)" below.

- [ ] **B. The studio as pieces** (large). A studio is a level file of its own (`levels/studios/studio.json`: today's studio, place for place), placed by a party level's `studio` piece, which names it (`room`). Every instrument, the furniture, the library's runs of bays, the book stand and the crate are pieces (sections 2 and 3); one of each kind is built (up to six synthesizers), and a studio with none of something still runs (section 4). Each easy machine's cable is plugged at the start into the piece its `into` names, and is laid along the floor round whatever stands in the way (section 6). The editor: a studio's scene with its own shelf (`levels/kit/studio/`), a 5 cm grid, the instruments drawn as stand-ins with their names and where their player stands, each cable's way drawn, plain warnings; F6 walks it; the club's scene draws the studio it opens onto in place (section 8). The playground, the shady club and the starter play exactly as today (section 9). **Try:** `tools/level.sh new-studio my_studio` makes `my_levels/studios/my_studio.tscn`; open it, swap SYNTH 2 and the drum machine, carry the Lug to the other side of the room and point its cable at SYNTH 3, take the Crank out, F6 and play; in `my_club.tscn` set the studio piece's Room to `my_studio`.
- [ ] **C. Any number of each** (medium). Two drum machines, six synthesizers, two of any easy machine, as many laptops and masters as wanted; the tracks dealt (section 5), every one named for the tools, the recipes and the god mode panel; the seventh synthesizer and third drum machine stand dark and say why; the cost of a big studio measured. **Try:** drag in a second drum machine, SYNTH 5 and 6, a second Lug pointed at SYNTH 5, a second laptop; F6 and write with both Lugs, play both drum machines; the god mode panel lists every one; a seventh synthesizer is dark and the editor's warning says why.
- [ ] **D. The room is yours** (large). The room as a piece with a size and a look (floor, walls, ceiling, lamps), the entrance anywhere along the room's front, windows on any wall (onto the party on the front, onto the night elsewhere), lamps and wall panels as pieces, pieces that stand against a wall snapping flush to it; the studio's sound, its resting and its weight worked out from the room as drawn (section 7). **Try:** a bedroom studio of 4 by 5 m, the door in a corner of its front, one window onto the party, a desk with the laptop, SYNTH 1 and the Lug, a lo-fi bay and YOURS, a bed; F6, and put it in your club.
- [ ] **E. Helpers that tell you** (medium). For any level, the studio first: where each instrument's player stands, green when the walk from the door gets there and red when not, with the walk drawn; the air each instrument needs (a synthesizer's piano roll rising behind it, the close view's camera, the slot) and what is in it; overlaps; Into and Room chosen from lists; "Open this studio" on the club's studio piece; folders, so that what belongs together moves together (a stage with its gear, sides and ramp; a row of synthesizers), in every level; the counts against the limits on the top node (section 8). **Try:** box the Crank in behind the sofa and see it go red with the reason; push a synthesizer against a wall and see its piano roll's air go red; put your club's stage and its instruments in a folder and move them together.
- [ ] **F. Studios for progression** (medium). Three studios made by an agent as samples (a bedroom, a club's back room, a mansion's studio with everything twice); the studio a level opens onto swapped in the running game from the god mode panel, keeping the song made so far; `--studio=NAME` and a launcher line; each recipe's book saying what gear it needs, and staying shut in a studio without it (section 10). **Try:** from the panel, the bedroom, then the back room, then the mansion, the loop you made coming along; your own studio in the list.

Later iterations (halls, dance floors, bars, bathrooms, life in a level, the editor as a toy) are sketched under "Later iterations", not boxes here.

## The plan (package A)

### 1. Where the studio is today

`Studio` (`src/studio/studio.gd`, 959 lines) builds a fixed room in code (12.8 m across, 10.4 deep, 3.4 high, its front in the hall's wall with two windows and the door in the middle) and puts everything at constants in its own space, whose door is at z 13 (`HALL_FACE`, `DOOR_AT`): `DRUMS_AT`, `SOFA_AT`, `MASTER_AT`, `TABLES` (the crate's), `FADER_AT`, `MONITORS`, `LAPTOP_AT`, `CHORD_BAR_AT`, `LUG_AT`, `CRANK_AT`, `POT_AT`, `MOUTH_CHOIR_AT`, `BOOKS_AT`, `BOOKS_TURN`, `LAMP_AT`, `PLANTS`, the back row's `PLACE` and `STAND`; and `StudioSynths.lineup`, a static list of the synthesizers' tracks and places. A level places the whole room (`StudioPiece`: the middle of its doorway on the hall's inner wall, a quarter turn) and the library and crate follow (`Cartridges.stand_at`).

Who else holds a fixed place or a fixed line-up:

- `StudioCables`: the usual jacks by index (`Studio.USUAL_SYNTH` [0, 1, 2], `CHOIR_SYNTH` 3), the Mouth Choir's way round the drum machine's table (`CHOIR_VIA`), the five machines by variable, `BACK_SAYS` written out by hand. (`OUTS`, `SYNTH_JACK`, `DRUMS_JACK` are in each machine's or instrument's own space: they stay.)
- `CartridgeLibrary`: the bays laid along the two side walls (`WALLS`, x at `±Studio.HALF_WIDTH`, z from `FROM_Z` 14.5 to `TO_Z` 21.25); `Cartridges._crate_at` (`Studio.TABLES[0]`), `LIBRARY_AWAKE_FROM` (`Studio.WALL_MIDDLE`).
- `Guides`: the book stand at `Studio.BOOKS_AT`; recipes name gear by `Studio`'s variables (`GuideStep.gear_names()`, with `StudioSynths.recipe_names()` from the static line-up) and their facts name tracks by id (`"track": "bass"`): a recipe assumes the usual cabling.
- `Studio` itself: the variables `synth_1` to `synth_4`, `drums`, `pot`, `laptop`, `lug`, `chord_bar`, `crank`, `mouth_choir`, `master`, `fader`; `instruments()`; `god_entries` (the five easy machines by name), `_take_back_all`, `_write_again`, `_name_chords` (one Chord Bar into one laptop); the screens drawn by turns (`_turning`: the synthesizers and one drum machine); the room's measures in `contains`, `inside`, `_rest_unless_seen`, `_put_out_lamps_over_the_roof`, the fog-free volume and the gravity area.
- `StudioSynths`: `_real()`, `_every_loop`, `_arm_all` (the synthesizers and `studio.drums`); the god mode lines by index.
- `Main`: the studio's gear appended by variable.
- The back-row machines' `exit_at` (`Studio.BACK_ROW_EXIT`, in their own space: it stays, as a constant of theirs).
- `StudioPiece`: the front's width (`Studio.FRONT_WALL`), the markers `studio` and `shelf` at fixed offsets. `LobbyPiece` and `LevelFacts` borrow `Studio.DOOR_HALF` and `DOOR_TOP` (the doorway's size: they stay).
- `dev/chords.gd` (the bench at `LAPTOP_AT`, `chords-places`), and tests: `test_chord_progression.gd` (the back row's places), `test_lug.gd`, `test_the_chord_bar.gd`, `test_the_bop_pot.gd`, `test_mouth_choir.gd`, `test_cables.gd`, `test_the_sidekick.gd`, `test_the_studio_laptop.gd`, `test_a_fourth_synthesizer.gd` (adds a line to the static line-up), the walks in `test_the_studio.gd` and `test_cables.gd`.

### 2. A studio is a level of its own

**Decided:** a studio is its own level file, and a party level's `studio` piece names which one it opens onto. Not pieces inside the party level, because:

- one studio file serves every level that opens onto it (the playground, the shady club and the starter all have today's studio: one file, not three copies of forty pieces);
- progression is swapping a name, and studios become content: made, kept, given (a bedroom, a back room, a mansion);
- the user draws a studio in a scene of its own, small, on a grid fine enough for furniture (5 cm), without the hall's crowd dots and the run to the laptop in the way;
- the game keeps one studio a level, `main.studio`, which some thirty places ask (the cartridges, the guides, the god mode panel, the dev scenes, the tests): nothing of that has to learn "which studio".

The cost: the hall is not seen while drawing the studio. The club's scene draws the studio it opens onto in place (read only: a click on it selects the studio piece), and the studio's scene draws a ghost of the hall's wall along its front.

**The file.** The same format as any level (`Level`, format 1, a piece a line, every field written): a studio is a level with a `studio_room` piece. The game's studios are in `levels/studios/`, the user's in `my_levels/studios/` (theirs; made by `tools/level.sh new-studio NAME [--from STUDIO]`, run by the user), a player's one day in `user://levels/studios/`; `Level.studio_named(name)` looks in that order, as `Level.find` does for levels. Its `guests` is 0 and ignored.

**Its own space** is the studio's as a party level places it: the middle of the entrance doorway on the hall's inner face is the origin, +Z into the room, x across. The playground's studio file is today's places less 13 m along z (`HALL_FACE`); world places in the playground do not move (its `studio` piece is at z 13, turned 0). `Studio.stand_at(door)` becomes `transform = door`; `own(point)` is unchanged in meaning.

**The `studio` piece** gains one field, `room` (words, default `studio`, the game's studio file): every level written before opens onto today's studio, the user's `my_club.json` included, with no format step. The front's width and the room's depth it tells and draws come from the studio file (B: today's; D: the room's size). `LevelFacts.studio_room` carries the name; `Main` opens the file (missing or broken: the game's `studio`, and a `level:` line says so). A level still has one studio (a second piece is warned, as now). The markers `studio` and `shelf` (for `rave-place`) become `marker` pieces in the studio file, told into the party level's facts through the studio piece's transform.

**How the game builds it.** The studio's pieces tell their facts into a `StudioFacts` (`src/studio/studio_facts.gd`, `@tool`, plain data like `LevelFacts`: the room's box and entrance, each instrument's place and fields by kind in the level's order, the furniture, the crate, the book stand, the library's runs, the markers, what is wrong). `LevelFacts` holds one (`facts.studio`) for a level that is a studio, so the kinds' `_tell(facts)` stays as it is. `Studio.new(level)` makes the pieces (`LevelKinds.pieces_of`) and builds the room and the furniture as the pieces' own children (`LevelPiece.build` takes the node it builds into, a `PartyRoom` or a `Studio`; `room` stays typed for the party's kinds, studio kinds read `studio`); in `_ready` (an instrument reads the engine's description, which a song player has only once in the tree) it makes the instruments at their places, as `Main` makes the stage's gear at `gear` places. The pieces whose looks need the game (the instruments, the monitors that pulse with the studio's song) draw a stand-in in the editor and are made by `Studio` in the game.

`Studio` keeps its variables as **the first of each kind** (`synth_1` to `synth_4` the first four synthesizers, `drums`, `pot`, `lug`, `chord_bar`, `crank`, `mouth_choir`, `laptop`, `master`, `fader`; null when the studio has none), and gains `all(kind)` (every one, in the level's order); `_get` answers `synth_N` and, from C, the second of a kind (`lug_2`, `drums_2`). So tests, recipes and dev scenes that name the first keep working.

### 3. The pieces of a studio

A kind each is one file in `src/level/kinds/`, in `LevelKinds.SCRIPTS`, on the shelf in `levels/kit/studio/` (a kind with a `what` gets a shelf scene per `what`, preset: `lug.tscn`, `sofa.tscn`; `tools/level.sh kit` makes them). A studio kind in a party level, or a party kind in a studio (a `guests` zone, a `hall`), is warned and not built; `marker`, `view` and `thing` work in both (things lying about in a studio).

| Kind | Fields | What it needs to stand on its own |
|---|---|---|
| `studio_room` | B: none (today's room, look and lamps). D: `size` (across, high, deep), `floor`, `walls`, `beams`, `lamps` (auto or none) | The room the rest stands in. One. Its front is the hall's wall (z 0 in its space, the hall's wall's thickness beyond it). |
| `window` (D) | `width`, `sill`, `top` | On a wall face of the room; on the front, glass onto the party; elsewhere onto the night. |
| `synth` | `track` (`auto`, or a synth track id); C: `label` (words on its body; empty: SYNTH N) | Its footprint (the keyboard and case, `KeyboardBody.HALF_WIDTH` 0.765 each side, about 0.75 deep), its jack at its left end (`StudioCables.SYNTH_JACK`, the box 0.12 m and its sign 0.24 overhanging: 0.2 m clear to a neighbour on that side), its player 0.9 m out at its +Z, reach 2.9 m. Its piano roll rises 1.5 m wide over its far side up to about 2.2 m (`RollStand.UP_AT`, `SIZE`): that air must be free. Its face fits itself (`GearFace`). Its sound: one synth track of the studio's song (section 5). SYNTH N by its order among the synthesizers in the file. |
| `drum_machine` | `set` (`auto`, `1` or `3`) | Its table (`DrumBody.TABLE` 1.74 by 1.02), its slot over it, its jack on the table's right front corner (`DRUMS_JACK`), its player at its +Z. Nine drum tracks of a set. |
| `easy_machine` | `what` (`lug`, `chord_bar`, `crank`, `pot`, `mouth_choir`), `into` (a piece's name; empty: section 6) | Its footprint, its INTO sign where its kind has it (`StudioCables.OUTS`, its own space), its player in front and the place it puts them back down (`BACK_ROW_EXIT`, its own). The Mouth Choir is reached only from behind within its width and lets a cable pass under it. It writes the track of what it is plugged into. |
| `studio_laptop` | none | The song's chords, key, tempo and ARRANGE. Its player at its +Z. |
| `master` | `seat` (a furniture piece's name; empty: the nearest sofa whose seat is within 2.5 m at its +Z; none: worked standing) | The song's master, worked from the seat (today the sofa's, `StudioSofa.SIT_AT`). |
| `party_fader` | none | On a wall at hand height, the latch side of the door by default; reached only from in front (`PartyFader.in_range`). One a studio: how much of the party comes in is its. |
| `furniture` | `what` (`sofa`, `table`, `plant`, `floor_lamp`, `monitor`, `rug`; D adds `bed`, `desk`, `ceiling_lamp`, `cloth_panel`), `size` (a table's, a rug's, a desk's, a panel's), `colour` | Solid where it is solid (the cables lie round it, the walk goes round it). A monitor is made by `Studio` (it pulses with the song); its turn is the piece's. |
| `crate` | none | The crate of empties; it stands on whatever is under it (the editor drops it onto a table's top as a gear piece onto a stage). |
| `book_stand` | none | The guided recipes' books (`GuideBooks.set_up` at its place). One is used. |
| `library` | `genres` (words, in order: `lofi, boom-bap, dub, synthwave`; `yours` the player's own; `rest` every genre no run names), `length` | A run of bays along its own X with its back to a wall, laid as today's `_line_wall` lays a wall: each genre's bay as long as its cartridges, `yours` taking what is left; the player needs 0.9 m clear in front of a bay and its view 2 m (`ShelfFocus.STAND_OUT`, `VIEW_OUT`). |

The playground's studio as such a file: the room; synth 1 to 4 (`bass`, `keys`, `lead`, `keys_3`); the drum machine; the Lug, the Chord Bar, the Crank, the Bop Pot and the Mouth Choir, their `into` SYNTH 1, 2, 3, the drum machine and SYNTH 4; the laptop; the master (`seat`: the sofa); the fader; the sofa, the table behind it, the crate on it, two plants, the floor lamp, two monitors on the wall, the rug; the book stand; two library runs (`lofi, boom-bap, dub, synthwave` along the -X wall facing +X; `yours, house, techno, drum-and-bass` along the +X wall facing -X; each 6.75 m, as `FROM_Z` to `TO_Z`); markers `studio` and `shelf`. In B the beams, the cloth panels on the back wall, the hung lamps, the fill light and the cove strip are the room's own; D makes them pieces or the room's choices.

### 4. What holds one of each today, or none

**Two of a kind** (the code holds one, and has to hold any number in C):

- one variable each in `Studio`, one entry each in `instruments()` and `Main`'s gear list; the tools' names (`gear_name`: `lug`, `studio_drums`) and the god mode ids (`studio.into.lug`) would be the same twice;
- `StudioCables` makes one cable for each of five machines and one drums jack; the usual jacks by index;
- `_name_chords` joins one Chord Bar to one laptop; `_write_again` and `_take_back_all` press five machines by name;
- `StudioSynths._real`, `_every_loop` (LENGTH everywhere), `_arm_all` (REC everywhere) know one drum machine; `_turning` draws its screen by turns but no second's;
- `SongPlayer.synthesizers` lists the synthesizers' tracks only: a second drum machine's (set 3, empty) are not in `SongTracks.used`, so ARRANGE has no rows for them until they have notes;
- two laptops awake would both push their chosen block to the instruments every frame while the song is stopped (`ArrangePage.update`): they would fight. Only the laptop last used pushes;
- two faders would both set the share: one a studio (a second is warned and not built);
- two book stands: the books stand on the first (a second warned).

**None of a kind** (today a crash or a quiet break; in B each must run):

- fewer than three synthesizers: `synth_3 = synths[2]` is out of range; no drum machine: `StudioCables._ready` and `StudioSynths._real` dereference `studio.drums`; no easy machine: `StudioCables`, `god_entries`, `_take_back_all`, `_write_again` dereference each; no master: `master.stand_at`; `Main` appends every variable to `gear`, nulls included. Each guarded: whatever is missing is left out.
- no laptop: the chords cannot be typed and ARRANGE is not there (the Chord Bar's REC still writes chords); fine, and the editor says so.
- no fader: the party is heard only through the open door (`PartyFader.FIRST`, shut, is what is assumed today).
- no book stand: no books (`--guide=` still starts a recipe); no crate: no empties to WRITE into (said); no library run: no cartridges on shelves in this studio (said); no sofa: the master is worked standing.

### 5. Tracks

The engine has 48 tracks, four sets of twelve (nine drums, the bass, the keys, the lead: `kick` ... `lead`, then `_2`, `_3`, `_4`). The studio's engine hears the stage's right side, the first and third sets, and so does the party when a studio song is taken there: six synth tracks (`bass`, `keys`, `lead`, `bass_3`, `keys_3`, `lead_3`) and two sets of drums. That is the limit this iteration keeps: **six synthesizers and two drum machines** with a sound each.

- **Dealt:** a synthesizer whose `track` names one gets it; the others (`auto`) take what is left in this order: `bass`, `keys`, `lead`, `keys_3`, `bass_3`, `lead_3` (SYNTH 4 on `keys_3` as today). A drum machine: the first set, then the third (the stage's right second drum machine's, so a song made with two plays on both there). The playground's studio file names every track, so nothing moves.
- **Past the limit:** a seventh synthesizer on `auto` (or a third drum machine) is built dark: its screen says NO TRACK LEFT, it takes no press, no cable goes into it; the editor warns on it ("the studio's engine plays six synthesizers: name a track another plays to share it"). Naming a track another synthesizer plays is allowed and means two keyboards on one part (both show and write the same notes), warned as a fact, not an error.
- **Why not twelve and four now:** a studio song using the second and fourth sets would play them on the stage's left side, unheard while the right is, when taken to the party; the engine would have to hear both sides in the studio (a third choice of its `side`), and the party to play a studio song's left tracks. A package of its own later, if the user wants more (a question below).
- **Who finds them:** the laptop's chords page, ARRANGE, FROM A LOOP and the recipes' put-back already ask `SongTracks` through the studio's song player. B sets `SongPlayer.synthesizers` from the placed synthesizers (instead of the static line-up); C makes it every placed real instrument's tracks (the drum machines' too, renamed `placed`, `synths_used` still the synth ones) so that a second drum machine's rows are on ARRANGE before it has a note. `StudioSynths.lineup` goes (B): the line-up is the placed pieces; `test_a_fourth_synthesizer.gd` builds a studio file of five instead.
- **Recipes** name gear by the first of a kind (`synth_2`, `drums`, `lug`) and check facts by track id: they assume the usual cabling, as they do today when the player re-plugs. F gives each recipe its needs (the gear it names) so that a book in a studio without them says so; reading a fact as "the track of the instrument the step points at" is left for the recipes' own iteration.

### 6. Cables

- **Where a cable starts:** declared in the studio file. Each easy machine's `into` names the piece it is plugged into when the game starts and where H puts it back. Empty: the nearest jack that takes it (a synthesizer with a track for a machine that writes notes, a drum machine for a Bop Pot) and that no machine earlier in the file has taken, nearest by the way along the floor. None left: it starts lying by its machine, unplugged (NOT PLUGGED IN), and the editor warns. `into` naming nothing, or something that does not take it, is warned and treated as empty. Re-plugging by hand in the game is as today (not saved).
- **How it lies:** a new `CableWay` (`src/gear/cable/`) finds the way along the floor from below the machine's sign to below the jack, round what stands there: a search over squares of 10 cm on the room's floor, the straight line tried first, every footprint the room knows (`CableRoom`'s boxes and cylinders, grown by the cable's radius) refused, bounded (each square looked at once, a most of squares), and the way simplified to its corners; `GearCable.relay()` lays the rope through those corners (as it lays through `via` today) into any jack, not only the usual one. `CHOIR_VIA` and `GearCable.via` as data go. A straight way that is clear stays straight, so every cable but the Mouth Choir's lies as today; the Mouth Choir's may lie a slightly different way round the drum machine's table. Laid along a found way, a cable no longer meets the gotcha of being pushed under the floor by a box that reaches it.
- **Long cables:** `rope.natural` is the way's length times 1.06 and it stretches to twice that (as today). A way over 12 m is warned in the editor (the rope's `COUNT` points spread thinner; B checks how it looks at 12 m in a picture and sets the warning by it).
- **Jacks:** every placed synthesizer with a track and every drum machine has one, built as today in its own space; refusing a plug of the other kind, one plug a jack, H, the god mode's PLUG BACK and its text (worded from the cables, not written by hand) all as today.
- **In the editor:** each cable's way is drawn on the floor in its instrument's colour, with its length; red, and warned, where no way was found.

### 7. The room (package D)

- `studio_room` gets a `size` (across 3 to 20 m, high 2.6 to 6, deep 3 to 20), a floor (boards, carpet, concrete, tiles), walls (plaster, wood, brick, panels) and their colours, `beams`, and `lamps` (`auto`: hung lamps spread by the size, today's five for today's room; `none`: only `ceiling_lamp` and `floor_lamp` pieces). Today's room is its defaults, so B's file needs no change.
- **The front** is the room's -Z face, at z 0, in the hall's wall; the entrance door is always at the origin and the room's `at` moves it sideways (x only), so the door can be anywhere along the front. The front is built with a hole for each `window` on it (today's two are two `window` pieces) and the doorway; the hall leaves a hole the room's width (`StudioPiece` tells `facts.openings` from the studio file), and `on_a_wall` checks that width. A studio box that overlaps the lobby's, or another room's, is warned in the party level.
- **Windows elsewhere** (side or back walls) are glass onto the night (a dark glass with a faint glow), since nothing is built outside the room.
- **What follows the room:** `contains`, `inside`, `music_at`, `StudioSound.hear` (the door's place and how far in), `_rest_unless_seen` (the entrance), the fog-free volume and the gravity area (the room's box), `_put_out_lamps_over_the_roof` (its height), `Cartridges` waking the library (near the room), the camera's walls (`CameraRig.BLOCKS_VIEW`).
- **Against a wall:** a piece that belongs on one (`library`, `party_fader`, a `monitor` on the wall, `window`, `cloth_panel`) dropped within 0.3 m of a wall face goes flush to it, turned to face the room.
- **The close view in a small room:** the camera square on to a face may sit behind a wall. The studio's shell is on a render layer the camera leaves out while seated at gear (the room round a face is dimmed anyway, `FaceDim`), so a face is never hidden by a wall; E also warns when the close view's place is outside the room.

### 8. The editor

**What the user does** (the how-to, `docs/level-kit.md`, gets "Drawing a studio" in B and grows with each package):

1. `tools/level.sh new-studio my_studio` (from today's studio; `--from` another) makes `my_levels/studios/my_studio.tscn` and `.json`.
2. Open it from the FileSystem panel. The room is drawn without its ceiling; along its front a ghost of the hall's wall says where the party is.
3. Drag pieces from `levels/kit/studio/` (instruments, furniture, shelves, the book stand, the crate). Tip: right-click the folder, Add to Favorites, and it stays at the top of the panel.
4. Move (W), turn (E): a 5 cm grid and 15 degree steps (the studio scene's own `Snap`; the hall's stays 0.5 m). Several pieces at once: Shift-click their names in the Scene panel, then move (E adds folders).
5. Connect: select an easy machine, set `Into` to the synthesizer's piece name (a list to choose from in E); the cable's way appears on the floor.
6. Read the stand-ins: each instrument a box of its footprint in its track's colour with its name (SYNTH 2, LUG, DRUM MACHINE), an arrow the way its player looks and a green patch where they stand (red in E when nobody can get there); warnings on the pieces as in any level.
7. Ctrl+S writes the data; F6 walks it: the game in the starter's hall with this studio on its wall (in memory) and the player in its doorway facing in.
8. Use it: in a club's scene select the studio piece and set `Room` to `my_studio`; the club's scene draws it in place.

**Helpers, by package:**

- B: the studio's stand-ins and their names; where each player stands; the cables' ways; warnings: a piece outside the room, two footprints that overlap, an `into` that names nothing or the wrong kind, a cable with no way, a second of a kind not yet built (until C), a seventh synthesizer; the club's studio piece drawing its studio (the file read again only when it changed on disk). `tools/level.sh editor-check` on a studio scene says what it drew and that a click selects every piece.
- C: counts on the top node against the limits ("synthesizers 5 of 6, drum machines 1 of 2, instruments 14").
- D: snapping flush to walls; the hall's wall ghost; windows and the door shown on the walls.
- E (for every level, the studio first): the walk from the entrance to each instrument's player (`LevelWay` with a cell of its own, 10 cm in a studio, and the footprints as what is in the way; bounded), drawn, and red with a reason where it does not get there; the air each instrument needs, drawn faint (a synthesizer's piano roll, the close view's camera, a drum machine's slot) and warned when something is in it; `into` and the studio piece's `room` as lists (`_validate_property` giving an enum of the level's synthesizers or the studio files); an inspector button "Open this studio" on the club's studio piece (`EditorInterface.open_scene_from_path`); **folders**: a `LevelGroup` node (`@tool`, not a piece) under the level's top node holding pieces, moved and turned as one, saved flat (each piece's transform as the world has it, and a `group` field with the folder's name that every piece has) and made again by `tools/level.sh scene`; and, if cheap, the instruments drawn in the editor as they look (their bodies built from constants without a song player) instead of boxes.

**What the user's first try taught** (`docs/specs/14-level-kit.md`, "After the user's first try", and their `my_club`):

- A click selected nothing until each sketch's meshes were owned by their piece: every new kind's stand-in is owned the same way, and `editor-check` holds that a click selects each.
- The editor froze three times; one cause (a search with no end) was found and every search bounded. Every helper this iteration adds (the cable's way, the walk to each instrument, the studio drawn inside the club) is bounded and gets a line in the silly arrangements of `tests/test_level_editor.gd`, run over a studio level too.
- In their level the stage's platform stands 12 m forward of its instruments, lit sides and ramp, which stayed by the far wall: what belongs together does not move together. Hence the Shift-click tip in B and folders in E.
- The hall's 0.5 m grid would throw today's studio off at the first touch (its synthesizers stand at x ±1.72 and ±3.45): a studio scene has its own, 5 cm.
- Their level still has today's starter's gear and lights from before the lights as things; it opens unchanged. Whether they drew more since the fixes is not known: ask.

### 9. Nothing lost (package B)

- The playground's studio file is read back byte for byte (`tools/level.sh tidy`), and every place in it is held by a test against `Playground`'s world places for the studio (`Playground.STUDIO_LUG_AT` and the rest, in `dev/playground.gd`: the tests that named `Studio.LUG_AT`, `POT_AT`, `PLACE`... read those). The game never names them.
- The same tests pass, walks included; the same pictures from the studio's views (`chords-view=plan`, `cables`, `rave-view=studio`, `window`) within the noise of two runs, the Mouth Choir's cable said apart; the same crowd (`rave-list`); the studio's cost the same (`chords-measure`, quiet machine); a clip of the studio walked through.
- The shady club, the starter and `test_another_place.gd` (the studio on the +X wall) as before.
- A studio with nothing but its room runs: no crash, no cables, the god mode panel's studio sections empty, the shelf empty, the player in and out.
- A rearranged studio (an agent's test file: the drum machine where SYNTH 2 was, the Lug across the room, the Crank gone) plays: each machine writes its instrument, each cable lies on the floor through nothing (`test_cables.gd`'s checks), the walk to each.

### 10. Several studios, and progression (package F)

- **One studio a level**, swapped. Several studios in one level (a mansion with two) would need `main.studio_at(point)` everywhere `main.studio` is asked, a song player each, the library and the recipes told which: not now; the file format does not stand in its way.
- **Three samples** by an agent in `levels/studios/` (the user makes their own): `bedroom` (4 by 4.5 m: a desk with the laptop, SYNTH 1, the Lug, a lo-fi bay and YOURS, a bed, the crate on the desk, the book stand), `back_room` (a club's: the drum machine, two synthesizers, the Bop Pot and the Chord Bar, a sofa, house and techno bays), `mansion` (everything twice: six synthesizers, two drum machines, two of each easy machine, two laptops, every bay, monitors, plants). Each a test that the game does not assume today's studio.
- **Swapping in the running game:** the god mode panel's WORLD page, a choice "Studio" of every studio file, builds the game again with it (`GodMode.load_level` with a studio given) and hands the studio's song to the new studio's player (the party's plays on, as it does through a level load), so the loop made is not lost; its tracks are dealt again, and a part on a track the new studio has no synthesizer for keeps playing and is listed as such. `--studio=NAME` starts the game with it; `tools/launch.py` gets a "Studio" line from the list.
- **Recipes' needs:** a recipe file says the gear it names (`needs`, made from its steps by `tools/guide_text.py` or written), and a book in a studio without it says what is missing instead of opening.
- **Cartridges in a studio:** the library's runs decide what is on its shelves (a bedroom with a lo-fi bay holds the lo-fi ones and the player's own); a `rest` bay holds everything else. The editor says what has no bay. (A question below.)
- **A studio standing alone** (the home of the progression: a tiny apartment with no party behind the glass) is a level that is only a studio. Sketched, not built: the party's systems assume a hall (the crowd, the show, the lift-off, the party's song resting), and F6 on a studio scene already walks it on the starter's wall.

### 11. What stays as it is

- The stage's gear stays `gear` places on the hall's side; the lobby a whole room; the hall one box. Cables are not saved (every game starts with the file's).
- The instruments themselves are not changed (17's faces, the SOUNDS page, the piano roll): only where they stand and what they are plugged into. Package B does not touch `factory/`, `patches/` or `src/gear/keyboard/sound*` (other agents' territories this week).
- `Instrument` stays at the linter's 20 public functions; `Studio` gets smaller (the room into `StudioRoomPiece`, the furniture into its kind, the gear into a `StudioGear` that makes and lists the instruments).

### 12. What is hard or risky

- **B is wide**: `Studio`, `StudioSynths`, `StudioCables`, `CartridgeLibrary`, `Cartridges`, `Guides`, `Main`, `StudioPiece`, `LevelPiece.build`, `dev/chords.gd`, a dozen tests. "Exactly as today" is the guard: the same tests and walks, the same pictures, the same numbers. Its one visible difference, the Mouth Choir's cable's way, is said up front.
- **The editor is unseen by agents**: the user is the first to drag a synthesizer. Stand-ins, the club drawing its studio and F6 on a studio are proved headless (`editor-check`, `sketching` in tests), the look only by the user.
- **Cables on any floor**: a new search that runs in the game and in the editor; very long cables; a room packed so tight no way exists (warned, laid straight).
- **Tracks**: six and two is a real limit; a seventh synthesizer dark may disappoint in a "dream studio"; growing it is an engine and party change (section 5).
- **Small rooms**: the close view behind a wall, the piano roll into a wall, the camera following the player in 4 m (D, E).
- **Cost**: a mansion's studio is twice today's instruments; their screens are drawn by turns and rest unseen, the cables sleep, the lamps over the roof are put out; C measures it quiet, and the editor's counts carry the budget.
- **Recipes** assume the usual cabling and the first of each kind; a user's studio cabled otherwise can make a step's check miss (as re-plugging by hand can today).
- **Bays of fixed length**: a run's bays grow with the found cartridges (the factory adds songs); a run too short for its genres warns which bays do not fit, in the editor and the game's `level:` lines.

## Later iterations, sketched

Not boxes; each starts from the user's word, with the user's words first, as this one did.

- **Rooms of every kind** (19): the studio's way for every room joined to a hall by a door: a `room` piece naming a room file of any sort. The lobby's insides as pieces; **a bar** (a counter of any length with stools, a bartender's place, guests who queue and stand at it); **bathrooms** (stalls, sinks, mirrors, a queue zone); a VIP room. Several rooms a level (the studio stays one).
- **Halls you shape** (20): a hall of several boxes (an L, a balcony, a second floor up stairs) and doorways between them; **the stage as a folder** carrying its gear, lit sides, ramp and the show's fan, which turns with it; the stage's instruments as the same pieces as the studio's (a synthesizer placed on a stage plays the party's song on a side's strip); **dance floors of any shape** (tiles in a drawn outline); the venues of the progression: "shady small club -> normal club -> better club -> vip club -> club in the moon".
- **Life in a level** (21): zones where certain aliens roam (by kind, later by taste with the groove meter), aliens placed by hand, NPCs' places (a bartender, a bouncer), dialogue triggers, cutscene cameras.
- **The editor as a toy** (22): a palette docked in the editor with pictures of every piece (an editor plugin), prefabs (a set of pieces saved and dropped as one: a DJ booth with its lights), mirror and repeat (a row of speakers), a `block` kind for simple modelling in the game's materials and colours (the user's "basic 3d modeling with simple shapes"), a level's own colour palette, "walk from here".
- **Later still:** a studio or a home standing alone (the apartment to the mansion), an editor inside the game for players writing the same data, levels shared.

## For the user to decide

Nothing below blocks the work; each has a default the packages follow until the user says otherwise.

1. **Do a studio's shelves decide which cartridges it has?** A bedroom with only a lo-fi bay would hold only lo-fi cartridges and your own, the rest found later as you progress. Default: yes, and an "everything else" bay exists for a studio that wants them all.
2. **Six synthesizers and two drum machines with a sound each: enough for now?** Twelve and four is an engine change, and the party would have to learn to play a studio song's extra tracks. Default: six and two; a seventh stands dark (or shares another's part, if you name its track).
3. **One studio a club, swapped as you progress, or places with several studios** (a mansion with two)? Default: one a club.
4. **Should every studio look onto the party through its front, as now, or do you want home studios with no party behind the glass** (the tiny apartment) soon? Default: every studio on a hall's wall in this iteration; the home is sketched for later.

## Status

- 2026-11-30: written; A started (one Opus agent).
- 2026-11-30: A done: "The plan (package A)" above, the packages B to F as boxes, the later iterations sketched, four questions for the user. Nothing built.
