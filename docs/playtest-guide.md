# Playtest guide, 2026-11-29

Everything built on the night of 2026-11-28 and the morning after, in the order worth trying. All of it is in the play copy:

    cd /home/n/n/games/f-project/.claude/worktrees/play

Start the game with `tools/launch.py` (the menu, with presets) or `tools/play.sh` with the options below. Nobody but you has played any of this: agents judged it from stills, clip sheets, numbers and tests. Each part ends with what to tell the lead.

Keys that work everywhere on foot: **Tab** the god mode panel, **F1** hide everything over the picture, **F** grab, **R** let go (hold to throw), **H** put everything back.

## 1. The god mode panel and the glitches (10 minutes)

    tools/play.sh --song=res://songs/house.json

- **Tab** opens the panel on the right; the game goes on. WASD still walks, a right-button drag looks, every old key still works. **Esc** or Tab closes it.
- Six pages: THINGS, GUESTS, WORLD, MUSIC, GLITCH, TUNE. Click, or use the arrows and Enter. Comma and full stop turn the page. **/** finds an entry by name. **Backspace** (or right click) puts a row back to its default.
- Try, in this order:
  1. GLITCH: **Bodies on a few frames** (the "smiling friends" one), with its slider.
  2. GLITCH: **The picture loses its hold** (the image rolling and squeezed to a block).
  3. GLITCH: **Trip** (a few of them building up over 8 bars, then the world recovers).
  4. GUESTS: **Make the one in front a star**, **Everybody dances** (all great), **The old stare**.
  5. WORLD: **The world's speed** (10% to 300%, the song untouched), **Level** and **Go there** (another place without restarting).
  6. THINGS: **It rains things**.
  7. TUNE: any slider (272 numbers), then Backspace.
- Two buttons are on every page: **Put everything back** (H) and **All as it was** (undoes everything the panel changed).

Tell the lead: which glitch is the fun one and which to drop; whether Tab and the panel on the right feel right; what is missing from the panel.

Not built: giant and tiny guests, and each alien's clock drifting apart (both need deeper changes). Never seen moving by anybody: the panel's own animations, lag and snap, dropped frames.

## 2. Lights as things (10 minutes)

    tools/play.sh --song=res://songs/house.json

- The hall starts with four lights hung. The other 21 are in **the store**: against the left wall beside the left end of the stand, under the word LIGHTS.
- **F** takes a light. With one in the hands:
  - beside a floor stand: **R** tosses it in;
  - for a socket out of reach (ceiling, truss, walls): **look at the socket** (its ring turns bright), **hold R and let go**: it flies there from up to 13 m.
- It snaps in, charges through the bar, and comes on **on the next bar line**.
- Six kinds, each a part of the loop: moving head (the lead), par can (the kick), blinder (the first kick of every fourth bar), red laser (the whole last bar of every four), disco fan (jumps on every hat), mirror ball (turns once in eight bars, brighter with the keys).
- Take one down: **F** at one in reach; a high one comes down only when something is thrown at it.
- Everything at once: Tab, WORLD, "Lights to hang" (HANG, DOWN, GIVE). Or start with all 25: `tools/play.sh --all-lights --song=res://songs/house.json`.

Tell the lead: does a light coming on feel like adding a part to the loop; is throwing from 13 m fun or does it kill the carrying; do you find the sockets without a crosshair; is the laser better as a whole bar or a flash; are the four that start hung the right four; is it still too dark or now too bright (`[` and `]`).

Not verified: whether the lights sit on the beat (nobody watched or heard); the cost at your screen's size (roughly 1.5 to 1.9 ms for all 25 at 720p, measured on a busy machine).

## 3. The tutorial: by the book, then make it yours (15 minutes)

    tools/play.sh --guide=house-loop

(or the physical way: in the studio, **F** takes a book from the HOW TO stand, **E** with it in the hands opens it. The short one is `--guide=boom-bap-beat`.)

- **Part 1, by the book.** Eleven steps in a row. Do what the box says; it notices by itself and gives the next step. No lock, no key to continue. A press that is not the step changes nothing in the recipe ("Not this step." once). Exploring does not move it on: at the bass, grooves 1, 2 and 3 leave the step open, 4 completes it.
- **The turn:** "The loop is built. Now change anything you like."
- **Part 2, MAKE IT YOURS.** A list of things to try, ticked the first time you do each. At an instrument the list shows only what can be done there (the title counts all: "2/8").
- **F4** puts the loop back as built. **F3** puts the sidekick away and brings it back. Nothing else needs a key.
- **MUTE and SOLO**: a new pair beside the red WIPE button on every instrument, clicked with the pointer. On the stage they are the same mute and solo as the laptop's DAW.
- The text is plain instructions with one fact a step. **Your text file** is `guides/house-loop.txt` (a block a step: title, instruction, fact, done line, hint, the longer note). Edit the words, then `tools/guide_text.py load house-loop`. Steps cannot be added or removed there.

Tell the lead: does this shape fix what went wrong at the bass; is the pace right (a "done" line stays about two seconds); is the filtered list better or do you miss the whole list; are MUTE and SOLO where you look for them; and whether to build the next step you thought of (write each part to a cartridge and run it to the stage).

Not verified: the general music facts (tempo ranges, where house and boom bap come from...) are from general knowledge: treat them as a draft. The three facts about this game's own gear were checked against the code.

## 4. The stars (2 minutes)

Throw a guest onto a star spot with music playing. It now goes through a parade of every show-off move, a new one every bar, and is as quiet as the music (still in silence). No star "takes it easy" any more.

Tell the lead: is a new move every bar right or too frantic; are the moves themselves big enough.

## 5. The level editor, after the freezes (10 minutes)

    tools/level.sh edit

then open `my_levels/my_club.tscn`. What was fixed: clicking a piece in the 3D view now selects it, and one way the guests' dots could hang the editor for good is gone (a stage or a star spot covering a whole guests zone). **Your own three freezes were not reproduced**, so this is the part to test hardest:

1. Click the stage's top: an orange box, and its name lit in the Scene panel.
2. **W**, drag an arrow: it moves in half-metre steps.
3. Click the bare floor: nothing stays selected.
4. Select the star spot, **Ctrl+D**: nothing new shows (the copy lies on the original); "star2" is in the Scene panel: drag it away.
5. **R**, stretch the stage over the whole dance floor: the editor must keep answering, and a "have no room" warning comes up.
6. Drag `levels/kit/light_socket.tscn` and `light_store.tscn` in (click the bare floor first, or the new piece lands beside whatever is selected).
7. Ctrl+S, F6.

If it freezes again: note exactly the last thing you did (which piece, which key or tool, whether anything was selected), then Ctrl+C. That one sentence is what finds it.

Known and left: after a save, Ctrl+Z does not undo an earlier scale (type the size back); a box-select that touches a wall takes the hall along; the editor rewrites `project.godot` in the play copy when it closes (harmless).

## 6. Performance (while you do the rest)

The FPS counter is at the bottom right. The stage's instruments now rest when nobody sees them, fewer aliens are fully built in the dark, and far aliens are drawn only where seen. At your screen's size with 400 guests the bench gave 9 to 14 ms a frame (it was 14 to 22).

Tell the lead: where it still drops, how many guests, what was on (lights, a glitch, an effect), and whether an agent was working at the time. Your drops to 20 were never reproduced. In the dark the ring of guests who glance at you is about a metre narrower: say if the crowd feels less alive.

## 7. Live tuning (optional)

    tools/play.sh --tune

Edit `tuning.ini` beside the game: a saved number shows within a second. **F5** reads the file again, **F6** makes the crowd again. The same numbers are sliders in the god mode panel's TUNE page, with no file needed. `tools/tune.sh diff` prints what you changed, for the lead to make the new defaults. How-to: `docs/desk-mode.md`.

## Questions waiting for you

- Push through the crowd harder ("our player is a strong dude"): not built; a good first job at the desk with the TUNE sliders (Player, GuestFloor).
- Cartridges found physically (crates to rummage in): not built.
- The recipe carried to the stage part by part: not built; say go.
- The studio's tempo cannot be heard at the silent start (it follows the silent party's 100 BPM; fixed while a recipe is followed only): make it the rule always?
- The dimmer's default (30%): too dark?
- Carrying over from before: your notes from playing glances, the front row and rings, the wackier dances.

## Known rough edges

- The full check passes clean (553 tests, the lead's run on 2026-11-29). The tests that failed while several agents worked were each fixed at their cause, and three of the causes were bugs in the game, now fixed: the Chord Bar's top and the Crank's comb flew off below about 24 to 30 frames a second; the spin-back lost the first kick when let go; a cartridge poured into a studio nobody could hear never landed. Worth a try: the spin-back at the laptop (hold `-`, let go: the kick should be there on beat one), and the Chord Bar's strum.
- Playing the laptop is the slowest view (its own screen is drawn every frame).
- In a level whose stage faces another way, the old fixed fan, blinders and the stage side's wall of light do not turn with it (lights hung on sockets do).
