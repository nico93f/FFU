# The level kit: drawing your own place

How to build a party place by hand in Godot's editor, with the kit made for this game, and walk it. Written for somebody who has never used the editor. The design behind it is in `docs/specs/14-level-kit.md`.

## What a level is

A level is a list of **pieces**: the hall, a stage, a ramp, a place for the laptop, a zone where guests dance, a star spot. Each piece is one of the kit's **kinds**.

A level lives in two files with the same name, side by side:

- `NAME.tscn`, a **scene**: what you open and draw in Godot's editor.
- `NAME.json`, its **data**: what the game loads. It is written for you every time you save the scene. It is plain text, a piece a line, and can be read and compared.

Your levels are in `my_levels/`. They are yours: no agent edits them, and no tool writes over one. The game's own levels are in `levels/` (`playground`, `shady_club`, and `starter`, the small place a new level begins as).

## From nothing to walking your own room

1. **Make a level.** In a terminal, in the project's folder:

       tools/level.sh new my_club

   That writes `my_levels/my_club.tscn` and `my_levels/my_club.json`, a copy of the starter: a small hall with a stage, a ramp, a laptop, four instruments, a dance floor, the studio on its far wall. To begin from the playground instead: `tools/level.sh new my_playground --from playground`.

2. **Open Godot's editor.** `tools/level.sh edit` (or start Godot yourself and open this project's folder). The first time it takes a moment to read the project.

3. **Open your scene.** In the **FileSystem** panel (bottom left) open the folder `my_levels` and double-click `my_club.tscn`. The middle of the window now shows your place in 3D. The hall is drawn without its ceiling so that you can look in.

4. **Look around.** In the 3D view:
   - hold the **right mouse button** and use **W A S D** to fly, **Q** and **E** to go down and up; the mouse wheel zooms;
   - hold the **middle mouse button** and drag to turn round what you look at;
   - press **F** to fly to the piece you have selected;
   - the small coloured axes at the top right of the view turn it: click the green **Y** to look straight down, like a plan.

5. **Select a piece.** Two ways:
   - **In the Scene panel** (top left, the list of everything in the level): click the piece's name. This always works, also for a piece hidden behind another.
   - **In the 3D view**: click on any part of the piece. The nearest piece under the pointer is selected and gets an orange box round it; its name lights up in the Scene panel and the Inspector (right) shows it. A click on the hall's bare floor selects nothing (it is how to select nothing); the hall itself is selected by a click on one of its walls. Where pieces lie on top of each other (the guests' zone lies over the dance floor, the dance floor over the hall's floor), **Alt + right-click** lists everything under the pointer to choose from.

6. **Move a piece.** With it selected, press **W** for the move tool and drag one of the arrows (or the small squares between them, to slide along the floor). Pieces land on a grid of half a metre, so a small drag does nothing until it reaches the next half metre. **E** is the turn tool: pieces turn in steps of 15 degrees and never tip over. **Q** goes back to selecting.

7. **Size a piece.** With a piece selected, the Inspector shows what it holds under its kind's name: a platform has `Size`, `Rail`, `Neon`, `Colour`. Type numbers there (metres). You can also press **R** and drag with the scale tool: when you save, the kit turns the scale into the piece's size. (After a save, Ctrl+Z does not take back a scale made before it: type the size back instead.)

8. **Add a piece.** In the FileSystem panel open `levels/kit`: the shelf, a scene for each kind. First click the hall's bare floor so that nothing is selected (then the new piece goes straight under the level's top node; with a piece selected Godot puts it beside that one, or inside it if you hold Shift), then drag one (say `platform.tscn`) into the 3D view and drop it where you want it. In the Scene panel it must sit directly under the top node (the level itself), or in a folder ("Folders", below): if it landed inside another piece (a yellow warning says so), drag it onto the top node. Give it a name of its own: select it, press **F2**.
   - **Ctrl+D** makes a copy of the selected piece, in the same place (so you see nothing new in the 3D view), selected, with a 2 after its name: drag it away with the move tool. **Delete** removes the selected piece; **Ctrl+Z** undoes.

9. **Read the helpers.** The level draws what the pieces cannot say alone:
   - a **dot for every guest**, where the crowd will stand: pink in the packed zone, blue the loose ones about the hall, gold round a star spot out in the hall, orange in the lobby. Change the level's `Guests` number (select the top node; it is in the Inspector) and the dots follow;
   - a **green dotted line**, the way on foot from where the player comes in to the laptop, with its length;
   - a **yellow warning triangle** in the Scene panel beside any piece something is wrong with (hover over it to read what), and all of them on the top node: no place to come in, a stage no ramp leads up to, a zone that reaches outside the hall, the studio not on a wall, guests with no room where they are to stand (a stage or a star spot over their whole zone: their dots are put anywhere in it).

   They follow a third of a second after you stop changing things. The dots and the line are only drawn: a click on one selects what lies under it.

10. **Save.** **Ctrl+S**. The scene is saved and its data file written beside it; the Output panel (bottom) says `level: ... written` and lists any warnings.

11. **Walk it.** With your scene open, press **F6** (Run Current Scene, the clapperboard button at the top right). The game starts in your level as it is drawn, saved or not. **F8** stops it. From a terminal the same level is `tools/play.sh --level=my_club`, and it is in the launcher's menu (`tools/launch.py`, the line "Level"). In a game that is already running, the god mode panel goes there too: Tab, the WORLD page, "Level", then LOAD (the saved level; the party's song plays on).

### Folders: what belongs together moves together

A stage is a platform, its ramps, its instruments, its two lit sides and the equalizer behind it: put them in a **folder**, and moving or turning the folder moves and turns all of them as one. In the Scene panel select them (Shift-click or Ctrl-click their names), right-click one of them, **Reparent to New Node**, type `LevelGroup`, Create; then rename the new node (F2) to say what it holds ("stage"). Select the folder and move it (W) or turn it (E): everything in it goes along, and keeps to the grid. A row of synthesizers in a studio, a corner of sofas, a bar with its stools: the same. Drag a piece onto the folder's name to put it in, or onto the level's top node to take it out.

- The level's file has no folders: each piece is written where it stands in the world, with `"group": "stage"` after its other fields. `tools/level.sh scene` makes the folders again from that (each at the middle of its pieces). A level with no folders is written exactly as before.
- The pieces of a folder are written together, where the folder is in the Scene panel. In a studio SYNTH 1, 2... are numbered in that order: move a folder up or down in the Scene panel and the synthesizers in it may be numbered again.
- One level of folders: a folder put inside another is saved as part of the outer one. A folder only moves and turns (the scale tool does nothing to it); an empty folder is not in the file.
- A plain node (Node3D) is not a folder: pieces put in one are not part of the level, and the top node's warning says so (right-click the node, **Change Type**, `LevelGroup`).
- Two pieces in two folders may end up with the same name (Godot allows it there): the level warns, rename one.

**The stage moved without its gear** (your first `my_club`: the platform ended up 12 m forward of its instruments, sides and ramp): select the platform and drag it back where the gear is (or the other way round), then put the platform, its ramps, the gear, the sides and the equalizer in a folder as above. From then on, move the folder.

## The pieces

Each kind's own page is the comment at the top of its file in `src/level/kinds/`. Sizes are metres; a piece's place is the middle of its foot on the floor unless said.

**Rooms**

| Kind | What it is |
|---|---|
| `hall` | The party's room: a box with a floor, four walls and a ceiling, `Size` across, high and along. A level has one. It is what goes dark, what lifts off in the low-gravity moment. Not lower than 4 m: the tallest guests are over three and a half. |
| `studio` | The whole studio (the cartridges' library, the instruments songs are built on). Its place is the middle of its doorway **on the hall's inner wall**; it lies outside the hall. Turned 0 it is on the wall at +Z, 90 at +X, 180 at -Z, -90 at -X. Its front is as wide as the room of the studio it opens onto (today's: 12.8 m), and the hall's wall opens that wide. `Room` names the studio's own file it opens onto (`studio`, the game's, unless you say otherwise: see "Your own studio" below); in your club's scene it draws that studio in place. A level has one. |
| `lobby` | A calm, warm room off the hall behind a swing door, where a share of the guests stands about. Placed like the studio; `Size`, and `Offset` if its door is not in its middle. Optional. |

**Building**

| Kind | What it is |
|---|---|
| `platform` | A raised floor, solid down to the ground: a stage. `Rail` and `Neon` run round its open edges and leave a gap where a ramp arrives. |
| `ramp` | A slope from a platform's edge down to the floor. Its place is under the middle of its **top** edge; it goes down along its own +Z, so turn it to come off a platform's side. Make it as high as the platform. |
| `wall` | A solid box: a wall, a pillar, a block. |
| `neon` | One strip of light, anywhere, in pink (0) or cyan (1); it flashes with the snare. |
| `truss` | A frame on two posts with a row of warm lamps: the stage's sign. The show's blinders flash its lamps. |
| `dance_floor` | The lit tiles. Light only: where guests dance is the `guests` zones' business. |
| `speaker` | A speaker stack; its cones face its +Z. |
| `equalizer` | The wall of bars that stand as high as each track is loud (8 m wide, nearly 5 high). |
| `light_bars` | Strips under the ceiling that pass every note of the lead down the room. |
| `house_lights` | The old rig of four spots and two washes, which lights the hall at the top of the dimmer. |

**The party**

| Kind | What it is |
|---|---|
| `spawn` | Where the player comes in, facing the way it is turned. A level has one. |
| `gear` | A place for a piece of the stage's gear: `What` (drums, keys, synth, bass, lead, drums_2; laptop, booth, rack) and, for an instrument, its `Side`. The game makes the gear and stands it there; a level with no place for one has none of it. Instruments and the laptop are played from their +Z side: turn them 180 on a stage at -Z, so that their player faces the crowd. Dropped over a stage, it sits on it. |
| `stage_side` | The lit floor round one side's instruments (and a wall of light at its far edge), which shows the side that is heard. |
| `guests` | A zone where guests dance: `packed` (the thick of the crowd before the stage) or `loose`. |
| `keep_clear` | A circle no guest stands in. (Ramps' feet, doors and the spawn keep their own clear.) |
| `star_spot` | A star's platform with its spotlight. `Round`: its audience stands all round it. |
| `thing` | Something lying about to grab and throw (`What`: chair, keg, cone...). |
| `show_light` | One light of the level's own rig, always there: the edge of light on bodies and the light on the player (and, in a level without sockets, beams, a fan, washes, blinders). The numbers are explained in `src/room/show_light.gd`. |
| `light_socket` | A place where you hang a light in the game. `Form` is what holds it: `stand` (a pole on the floor, low enough to hang a light by hand), `wall` (an arm from the wall behind it: put the piece on the wall's face), `truss` (a clamp, for under a truss's beam), `ceiling` (a rod down from the ceiling). `Height` is how high the light hangs; the way the piece is turned is the way the light looks, tipped `Tilt` degrees down (90: straight down). `Suits` is the kind of light it is meant for (`mover` a moving head, `wash` a par can, `blinder`, `laser`, `dancer` a disco fan, `ball` a mirror ball): the store stocks one for it, though any light fits any socket. `Starts`: its light hangs when the game starts (the level's default show). |
| `light_store` | The rack where the lights that are not hung wait: one for every socket, so it grows as wide as the level has sockets (a light takes 0.95 m, four shelves high). It is taken from its -Z side: stand it with its back to a wall, near the stage. A level has one. |

**For the tools**

| Kind | What it is |
|---|---|
| `marker` | A named place: `place floor` is the place `floor` for `--arg rave-place=floor`. |
| `view` | A named camera: `view top` is the view `top` for `--arg rave-view=top` (pictures and clips). |

## Your own studio

The studio is a level of its own: a file you draw in the editor the same way, with its own shelf of pieces (every synthesizer, the drum machine, the easy machines, the laptop, the master, the fader, the furniture, the library's shelves, the book stand, the crate). Your club's studio piece says which studio it opens onto.

1. **Copy today's studio.** In a terminal, in the project's folder:

       tools/level.sh new-studio my_studio

   That writes `my_levels/studios/my_studio.tscn` and `my_studio.json`: today's studio, piece for piece. (`--from another_studio` copies another one of yours.)

2. **Open it.** In the editor's FileSystem panel open `my_levels/studios` and double-click `my_studio.tscn`. The room is drawn without its ceiling; a purple ghost of the hall's wall either side of its front, and THE PARTY in front of it, say where the party is. A click on the floor selects nothing; a click on a wall selects the room.

3. **Read the stand-ins.** Each instrument is a box the size of the real one, in the colour of what it plays, its name over it (SYNTH 2, keys; LUG, INTO SYNTH 1; DRUM MACHINE). A green square on the floor is where its player stands, with an arrow the way they look. Each easy machine's cable is drawn on the floor in the colour of the instrument it goes into, with its length.

4. **Move things.** As in a club (W to move, E to turn), but on a grid of **5 cm**, so you can place furniture finely. To move several pieces together, hold **Shift** and click their names in the Scene panel, then drag; to keep them together, put them in a folder ("Folders", above: a row of synthesizers, a sofa with its table and the master).

5. **Add things.** The studio's shelf is `levels/kit/studio/`: `synth.tscn`, `drum_machine.tscn`, `lug.tscn`, `chord_bar.tscn`, `crank.tscn`, `pot.tscn`, `mouth_choir.tscn`, `studio_laptop.tscn`, `master.tscn`, `party_fader.tscn`, `sofa.tscn`, `table.tscn`, `plant.tscn`, `floor_lamp.tscn`, `monitor.tscn`, `rug.tscn`, `library.tscn`, `book_stand.tscn`, `crate.tscn`, and for the room itself `window.tscn`, `ceiling_lamp.tscn`, `cloth_panel.tscn`, `bed.tscn`, `desk.tscn` ("The room is yours", below). Tip: right-click the folder, **Add to Favorites**, and it stays at the top of the FileSystem panel. Drag one in as in a club; give it a name of its own (F2).

6. **Connect a cable.** Select an easy machine; in the Inspector open **Into** and pick the synthesizer it should write into, by its name in the Scene panel (`synth 3`; for the Bop Pot the list has the drum machines). The cable's way appears on the floor, round whatever stands in it. `auto` (or Into left empty) goes into the nearest free jack that takes it. The list is made when you select the machine: rename a synthesizer and select the machine again. A name that is no longer there (you renamed the synthesizer) stays in Into and is warned; you can still type a name (the pencil beside the list).

7. **Choose what a synthesizer plays.** A synthesizer's **Track** is `auto` (the next free of bass, keys, lead, keys 3, bass 3, lead 3) or one of those. SYNTH 1, 2... is the order they come in the Scene panel; its **Label** puts your own word on its body in place of SYNTH N (BASS, PADS). A drum machine's **Drum Set** is `auto` (the first set, then the third), or one of them.

   **As many of each as you like.** Drag in a second drum machine, a fifth and sixth synthesizer, a second Lug, a second laptop, another master: every one is built and plays. Where there are two of a kind they are numbered on their stand-ins and in the game (DRUM MACHINE 1 and 2, LUG 1 and 2; synthesizers are always SYNTH 1 to 6), and the god mode panel lists every one under "The studio's gear". Point a second Lug's **Into** at SYNTH 5 and it writes there. The limits, in plain words: **six synthesizers and two drum machines have a sound of their own**, because the studio's engine plays six synth tracks and two sets of drums (the ones the party's stage plays on the side it hears, so a song made here plays there too). A **seventh synthesizer** (or a **third drum machine**) left on `auto` is drawn grey with NO TRACK LEFT over it and a warning saying why, and in the game it stands there dark, its screen saying NO TRACK LEFT: nothing plays it and no cable goes into it. To use it anyway, set its Track (or Drum Set) to one another already plays: the two then show and write the same notes, like two keyboards on one part (said in a warning, as a fact, not an error). Easy machines, laptops and masters have no limit; only the jacks do: each synthesizer and drum machine takes one cable, and a machine with no free jack starts unplugged. With two laptops, the one you sat at last chooses which block of the song the instruments show while it is stopped. The top node of the studio's scene counts them for you (**Counts**, in the Inspector, and over the room's back wall): "synthesizers 5 of 6, drum machines 1 of 2, easy machines 6, laptops 2, masters 1, instruments 15".

8. **Save and walk it.** Ctrl+S writes the data; **F6** walks it: the game in the starter's hall with your studio on its wall, you just inside its door, looking in.

9. **Put it in your club.** Open your club's scene, select the studio piece and pick `my_studio` in **Room** (a list of every studio: the game's `studio`, `bedroom`, `loft`, then yours; a file's path can still be typed). The club's scene draws your studio in place (read only: a click on it selects the studio piece); it is drawn again when you save the studio. F6 there, or `tools/play.sh --level=my_club`, and the club opens onto your studio.

   **Open this studio**, the button under Room, opens the studio's scene in a tab of its own (made first from its file if it has none). On one of the game's own studios the button says **Make my own copy of this studio and open it**: it copies it into `my_levels/studios/` as `my_studio` (`my_bedroom`, `my_loft`; `my_studio_2` if that is taken), sets Room to the copy (Ctrl+Z takes that back) and opens the copy. The game's own are never drawn over.

**Green and red: can you get there, is there room.** From the door a thin green line runs along the floor to where each player stands, the way you would walk there, round whatever is in the way. A **green square** means you can get to that instrument from the door; a **red square** means you cannot, and says why over it: BOXED IN BEHIND THE SOFA, WHERE ITS PLAYER STANDS IS IN THE BED, PAST THE LEFT WALL, NO ROOM TO STAND (something is too close), or NOBODY GETS IN BY THE DOOR (something stands in the doorway). A master is reached when you can get to its sofa. The **air each instrument needs** is drawn as faint boxes: behind a synthesizer the screen its piano roll rises into, over the drum machine's slot the room for a cartridge and your hand, and over each instrument the column its close view's camera looks down through. One turns **red**, with what is in it written over it (THE LEFT WALL IN ITS PIANO ROLL), when a wall, the ceiling or another piece is there; a red box shows through the wall it is in. In the game a wall or the ceiling in the way steps aside while you sit there, so over the camera only another piece counts; a piano roll in a wall still turns red, because that wall vanishes whenever you open the roll. Both are warned like any problem, and `tools/level.sh check my_studio` says the same in the terminal. They are worked out again only when you move a piece.

**Warnings** in the Scene panel tell you: a piece outside the room, two pieces standing in each other, an Into that names nothing, the wrong kind or one standing dark, a cable with no way along the floor (laid straight, in red) or over 12 m, a seventh synthesizer or a third drum machine (dark, and why), two instruments sharing a track or a set, a second fader, book stand or crate (one a studio). A studio missing something still runs: no laptop, no ARRANGE; no book stand, no books; no crate, no empties; no library, no cartridges.

**The library's shelves** (`library`): a run of bays with its back to a wall, its place on the wall's face, turned to face the room. `Genres` lists them left to right as you face them (`lofi, boom-bap, dub, synthwave, house, techno, drum-and-bass`; `yours` for your own cartridges, which takes what the others leave of its `Length`; `rest` for any genre no run names). They are packed against the run's right end. **The shelves decide which cartridges the studio has**: a genre no run names is not in this studio at all (the bedroom has lo-fi and yours only), unless a run says `rest`. `yours` holds everything you saved, whatever its genre. Over the room's back wall, under the counts, a line says which genres have no bay here (also on the top node, **Shelves**, and in `tools/level.sh check`); a genre mistyped is warned on its run.

**Books that stay shut**: each guided recipe needs certain gear (the house recipe: a drum machine, the laptop, the Chord Bar, the Lug, the Crank and synthesizers on bass, keys and lead; boom bap: a drum machine). In a studio without some of it, its book stays shut and says what is missing when you take it; the god mode panel's MUSIC page lists the books shut here.

**The room is yours too.** Select the `room` piece (a click on a wall selects it) and in the Inspector:

- **Size**: the room inside its walls, across, high and deep, in metres (3 to 20 across and deep, 2.6 to 6 high). Type them in: the scale tool's stretch shows only once you save. Today's is 12, 3.4, 10.4. The other pieces do not move when the room grows or shrinks: move them yourself, and the warnings say which stand outside it.
- **Where the door is.** The door into the party is always at the scene's middle (0, 0, 0), drawn faint with the quarter circle it swings through. Drag the room sideways (W, along X only: it will not go up, forward or turn) and the door ends up anywhere along the room's front, in a corner if you like. It stops when the door would leave the front.
- **Flooring**: boards (today's), carpet, concrete or tiles; **Walls**: plaster (today's), wood, brick or panels (wood to waist height, plaster above). **Floor Colour** and **Wall Colour** paint them in your colour; leave the colour see-through (its alpha at 0) for the look's own.
- **Beams** across the ceiling, on or off. **Lamps**: `auto` hangs lamps by the room's size (a big room gets more, a small one one over its middle), a soft light and a warm strip along the back wall; `none` leaves only the lamps you place.

**Windows** are pieces (`window.tscn`): drag one against any wall, and it goes flush into it. Set its **Width**, **Sill** (how high its bottom is) and **Top**. In the front (the hall's wall) it is glass onto the party; in any other wall it looks onto the night, since nothing is built outside the room. A window in the doorway, in another window, or away from every wall is drawn grey and not built (a warning says why); one wider than its wall is cut to fit. Today's studio has two, either side of the door.

**Lamps and cloth**: `ceiling_lamp.tscn` hangs a lamp from the ceiling wherever you put it (with `Lamps` on `none`, these and the floor lamps are the room's only light); `cloth_panel.tscn` is cloth on a wall, as many panels of about a metre as fill its **Size** (across, high, thick), from 0.8 m up (raise or lower them with the piece's Y). Also new: `bed.tscn` (its headboard is at the end that faces the front, unturned: turn it to put its head against a wall) and `desk.tscn` (the crate can stand on it, as on a table).

**Against a wall**: a piece that hangs on or stands against a wall (a window, the library's shelves, the fader, a monitor, cloth panels) dragged within 30 cm of a wall goes flush to it and turns to face the room. A monitor keeps a little turn on its bracket (up to 45 degrees), as today's two are turned in to the sofa.

**At an instrument in a small room** the camera may need to stand where a wall is (square on to a synthesizer pushed against the wall, or its piano roll rising into it): that wall, with its windows and what hangs on it, is not drawn while you sit there, and comes back when you stand up. Leave a synthesizer about half a metre from the wall behind it and its roll stays in the room.

**From your club**: the hole in the hall's wall is as wide as your studio's front, so a small room leaves the hall's wall either side of it. A room so big that it runs into the lobby is warned on the club's studio piece.

Four studios to start from: `tools/level.sh new-studio my_bedroom --from bedroom` (4 by 5 m, the door in a corner, one window onto the party, SYNTH 1, the Lug, the laptop, a lo-fi bay and YOURS, a bed), `--from loft` (12 by 9 m, concrete and brick, three windows, the back one onto the night), `--from back_room` (a club's back room, 9 by 7 m, brick: the drum machine, SYNTH 1 and 2, the Bop Pot, the Chord Bar, a sofa, YOURS, house and techno) and `--from mansion` (20 by 12 m: everything twice, six synthesizers, two drum machines, two of each easy machine, two laptops, every bay, monitors, plants, windows onto the night at the back; eight machines that write a synthesizer and six jacks, so the second Crank and the second Mouth Choir start unplugged: carry their plugs where you like).

## Trying your studios while you play

**Swap the studio** without leaving the game: Tab, the WORLD page, at the foot "The place": choose a studio in **Studio** (the game's and yours) and press **SWAP**. The game is built again with that studio behind the hall's wall, you just inside its door; the song you were making comes along and plays on (each part on the instrument there that plays its track), the party's song and the guests stay. A part the new studio has no instrument for (made on SYNTH 6 in the mansion, then the bedroom) keeps playing: "The studio's song" under SWAP says which. **Start with one**: `tools/play.sh --studio=bedroom` opens your level (any level) onto that studio; the launcher has it as its **Studio** line.

## Lights you hang in the game

A level's lights are things: they wait in the `light_store` and you carry them to the `light_socket`s while the party plays (take one with F; let go of it with R beside a stand, or look at a socket that is out of reach and hold R to throw it up there; it comes on at the next bar line).

- Drag in **one `light_store`** and stand it with its back to a wall near the stage. It needs no settings: it grows a place for every socket.
- Drag in a **`light_socket`** wherever a light should be able to hang, and set its `Form`, `Height`, `Tilt` and what it `Suits`. The piece's arrow in the editor shows the way the light will look. A `stand` is the only form a light is hung on (and taken off) by hand, so put some by the dance floor; the others are thrown at from up to 13 m away, so anywhere in the hall's air works.
- Tick `Starts` on the few that should be lit when the game begins: that is your level's default show. The rest of the lights start in the store.
- A level has room for **28 sockets**, of them at most 12 meant for moving heads, 20 for lamps in all (moving heads, par cans, blinders) and 2 for mirror balls: lamps are what a light costs the frame, lasers and disco fans cost next to nothing. The socket past the limit gets a yellow warning.
- The `show_light` pieces `edge` (the edge of light on every body) and `follow` (the light on the player) stay as they are: they are not things. A level may also keep fixed lights of its own as `show_light` pieces (the shady club has four beams and two washes that are always on).
- To see every light hung without carrying them: `tools/play.sh --all-lights`, or "Lights hung: every light" in the launcher.

## Other things worth knowing

- `tools/level.sh list` shows every level and studio; `tools/level.sh check my_club` (or `check my_studio`) says what is wrong with one without opening the editor.
- The level's own settings are on the top node of its scene: its name, how many guests, the grid (`Snap`, `Snap Turn`: 0 switches one off, for a piece that has to stand off the grid), and whether the dots and the way are drawn.
- The scene is where you draw; the `.json` is what counts. If you ever change the `.json` by hand, the scene does not follow: make a scene from data with `tools/level.sh scene my_levels/x.json my_levels/x2.tscn`.
- Commit both files of a level.
- A picture of your level without playing: `tools/shot.sh --arg level=my_club --arg rave-view=top res://dev/rave.tscn` (an agent can do this for you and look).

## If something goes wrong

The kit was built and tested without anybody seeing Godot's editor window (an agent cannot open it): you are the first. So:

- **The editor stops answering** (it did three times on 2026-11-29; one way the kit could do that was found and fixed: a stage or a star spot over the whole of a guests' zone left no room for the dots, and the kit looked for room for ever; and every search the kit does in the editor now gives up in good time): press **Ctrl+C** in the terminal you started it from, and copy the last lines that terminal shows to the agent, with what you were doing just before. The scene is as you last saved it.
- **A click in the 3D view selects nothing, or the wrong piece:** select it by its name in the Scene panel, which always works, and tell the agent which piece and where you clicked.
- **A piece jumps about or fights the mouse while you drag it:** select the top node and set `Snap` and `Snap Turn` to 0. Tell the agent which tool you were using.
- **Nothing is drawn, or a piece is missing its looks:** look at the **Output** panel at the bottom of the editor for red lines and copy them to the agent.
- **F6 starts something that is not your level:** make sure your scene's tab is the one in front; F6 runs the scene you are looking at (F5 runs the game in the playground).
- **The dots or the green line do not follow a change:** they come a third of a second after you stop; if they still do not, save (Ctrl+S), which works them out again.
- **Your club's studio piece says NO STUDIO CALLED ...:** its `Room` names a studio file there is not (`tools/level.sh list` lists them); the game opens onto its own studio meanwhile.
- **A cable is drawn red, or straight through something:** there is no way along the floor round what stands between the machine and its instrument; move something, or point `Into` at another instrument.
- **The stage moved without its gear, or pieces went missing from the file after you made a folder:** "Folders", above (the folder must be a `LevelGroup`, not a plain node).
- **A player's square is red but you can see a way:** the walk keeps the player's body (64 cm wide) off everything; a gap narrower than that is shut. Widen it, and tell the agent where if it still says no.
- **You broke your level:** nothing in `my_levels/` is touched by anything but you; `git` has every version you committed, and `tools/level.sh scene my_levels/x.json my_levels/x_again.tscn` makes a fresh scene from the data of the last save.

## Asking an agent for a new piece or a tool

A new kind of piece is one small file. Say what the thing is, what you want to set on it, and what the game should do with it, for example:

> "A new piece for the level kit: a bar. A counter I can size, with stools along one side; guests keep off it. Later aliens will stand at it."

The agent adds `src/level/kinds/bar.gd` (what it holds, how the game builds it, what the game should know of it, what can be wrong with it, how it is drawn in the editor), its line in `src/level/level_kinds.gd`, runs `tools/level.sh kit` so that it is on the shelf, and tests it. Your levels are untouched: they simply have no bar until you drag one in.

For a tool ("show me where the light of each lamp falls", "a button that mirrors the left side to the right"), say what you want to see or do while drawing: helpers are drawn by `src/level/level_scene.gd`.

## What is not there yet

- **One hall.** A level has one hall, a box. No second party room, no L shapes (walls and platforms inside the box, yes).
- **The lobby is a whole room** as it is: you place it, you do not rearrange its insides. The studio is yours, its room too ("Your own studio"). One studio a club, and always on a wall of the hall, its front onto the party (a home with no party behind the glass is for later).
- **A library run holds only what fits**: a run shorter than its bays need leaves the genres that do not fit off the shelves (said in the Output panel when the game starts: "no room on its 2.50 m for ..."). A genre no run names is on no shelf, unless a run says `rest`.
- **Six synthesizers and two drum machines with a sound each** in a studio (any number of the rest): more stand dark. Twelve and four would need the engine and the party to learn more (a question in `docs/specs/22-levels-you-build.md`).
- **One packed zone and one loose zone** are used; more are warned about.
- **A stage that looks along -Z** (its crowd at +Z, like the playground's) is what the show's fan and blinders and a `stage_side`'s wall of light are made for. Other ways work, but those lights do not turn with them yet.
- **No folders** in the scene: every piece sits directly under the top node.
- **Zones where certain aliens roam**, a bar, NPCs, dialogue, cutscenes: later kinds. The format is made for them: a level made with a newer kit opens in an older game with the unknown pieces kept.
- **Players' levels** (`user://levels/`) are read by `--level=`, but there is no editor inside the game.
