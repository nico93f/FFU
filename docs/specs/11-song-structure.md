# Iteration 7: song structure, and full songs

Started 2026-11-27 on the user's word, while they do their first deep playtest of the game.

## What the user said

> "Make the song structure build setup, where you can arrange, tracks and build full complex songs, either from simple rearrange of existing patterns into a song of 2 mins by muting and adding effects every few bars or by actually making 4 or 5 distinctive song sections with different chord progressions, leads, build up, etc."

> "Then extend each song in the list using the factory project, in my next playthrough all songs should be 2 min up to 6 or 8 minutes as a real song with real song structure"

> "That's insanely powerful already with the patterns we can build, just this tiny addition makes actual songs possible and not just 4 bar loops, this will feel like a party for real"

Before this, on where arranging lives: "Making songs just with instruments and arranging in the laptop feels way more fun and natural in this stage" (`docs/vision.md`). Every genre agent of the song factory hit the same wall: "nothing changes over time in a loop, four bars at most and no sections" (`factory/categories/*/walls.md`).

## The goal, and the test

In the user's next playthrough every song in the list (but Empty and Starter) is a real song of 2 to 8 minutes with a real structure, and they can make one themselves: by rearranging a loop's patterns into a two-minute song with mutes and effects every few bars, or by making four or five distinct sections with their own chords, leads and build-ups.

## Decisions (the user may overturn any)

1. **A song is sections played in order.** A section has a name (INTRO, VERSE, BUILD, DROP, BREAK, OUTRO, or the player's), a length in bars (its patterns, up to four bars, repeat over it), its own patterns for every track, its own chord progression, mutes per track per bar, and changes over time: the laptop's effects and any knob, set or swept at bar and beat positions (a filter opening over eight bars, an echo throw on the last beat, the kick out for a bar). An arrangement can repeat a section.
2. **Two ways to make one, both on the studio's laptop** (an ARRANGE page beside the progression): **from a loop**, one press turns the loop into a full song in a genre's structure made of mutes and effects only (intro with the drums alone, a build that filters up, the drop, a break, the drop again, an outro), which the player then changes; and **by hand**: new sections (a copy of one, or empty), their order, lengths, mutes and effects, each section's chords on the progression page.
3. **The instruments edit the section they are on**: the one playing, or the one chosen on the laptop while stopped. What is changed is kept in that section.
4. **At the party, a song plays through its structure.** The party's laptop shows where the song is (the section, the bar of how many) and can jump to a section (performing). When a song ends the party goes on to the next song of the list, like a DJ set; in the studio a song goes round from the top.
5. **Old songs still load**, as one section that goes round.
6. **Every song in the picker but Empty and Starter becomes a full song**, made by the song factory by pressing the instruments and the laptop, with the structure its category's knowledge says. The loop versions are kept in the songs' folders.
7. **Cartridges are the core mechanic** (the user's playtest the same day, `docs/vision.md`): a cartridge plugged into an instrument while a full song plays takes that instrument's tracks over and keeps them across section changes, the arrangement playing underneath and the cartridge riding on top, until it is pulled out or another goes in; then the track goes back to the arrangement. The rack stays set aside. The rack's sections and the renderer's songs of sections (`tests/data/sections.json`) are prior art to reuse, not to extend.

## For every package

- Read `CLAUDE.md`, `docs/vision.md`, this file, and the "As built" sections it names. The studio's instruments are in `docs/specs/08-easy-instruments.md`; the song list and sharing between rooms in its "As built by package I"; the factory in `docs/song-factory.md`.
- Standing rules: never play sound; never open a visible window or pass `--visible`; never run `tools/play.sh`, `tools/lab.sh` or `tools/launch.py` (only `--print` and `--self-test`); leave `.claude/worktrees/` alone apart from your own; all art is code; no GPL code; never write into `~/.local/share/godot/app_userdata/f-project/`; do not touch the party room's look or lighting.
- **The user is playtesting on this machine**: keep the load modest. One hidden game at a time; the full check at the end as `TEST_JOBS=4 tools/check.sh`. Wait for a background check by running it in the background, never with a `pgrep -f` loop (see the gotcha).
- Physical first; funny and alive beats correct; look at your own screenshots critically; render what you make and read the pictures (you cannot hear).
- **Done means**: tests through the real game; the check passing (paste its tail); screenshots in the scratchpad folder named in your brief; this file's boxes ticked and an "As built by package X" section; `CLAUDE.md` updated in small edits (the `CLAUDE.md` of the area it concerns, the root only for what holds everywhere); one Status entry in `docs/roadmap.md`; committed on your branch.
- **Report back**: how it works and its controls; every decision the user might overturn; each edit outside your territory; what you could not verify; screenshot paths; the tail of the check.

## Packages

Order: A and F0 start at once. B starts when A is merged; C when A and iteration 8's L1 are merged. F starts when B is merged. G at once (added later); H when C is merged.

### A. Songs of sections: the model and the engine

Territory: `src/music/` (the song as sections, `Music`'s interface), the engine under `audio/` if playback needs it, the song file format, `tools/render.sh` for whole songs, tests.

- [x] The song as sections and an arrangement (decision 1), saved in the song file and read back; old songs load as one section.
- [x] Playing it: each section's patterns, progression and mutes from its first bar, exact to the sample at every boundary, and the changes over time (effects, knobs, mutes per bar) where they are written, in the engine wherever exactness matters. The arrangement goes round or ends (decision 4) as `Music` is told. Decide between handing sections over (as the rack does) and patterns switched inside the engine; measure, and report why.
- [x] `Music` publishes where the song is (the section, its name and index, the bar in the section and in the song, the song's length in bars and time) and can jump to a section on the next bar line, or at once.
- [x] Editing: the instruments' edits go to the section they are on (decision 3) through `Music`, with nothing lost when a section ends.
- [x] `tools/render.sh` renders a whole song, start to end, and prints its sections with their times.
- [x] Both rooms keep working (package I's sharing: a shared song plays in both; the studio going its own way).

### B. Arranging on the studio's laptop

Starts when A is merged. Territory: the studio laptop (`src/gear/laptop/studio_laptop*.gd` and what it needs), its tests.

- [x] An ARRANGE page on the studio's laptop: the sections as blocks along the song (name, length, colour by name), the one playing lit, the one chosen for editing marked; add (a copy or empty), remove, move, lengthen, rename from a short list or typed, repeat.
- [x] For the chosen section: mutes per track per bar (a grid to tap), and changes over time: a laptop effect or a knob set or swept over bars (a short list of the useful ones first: the filter, the echo throw, the gate, a riser), drawn on the same grid.
- [x] **From a loop**: a button that turns the song's loop into a full song in a structure for its genre (decision 2), made of mutes and effects only, about two minutes, then changed by hand.
- [x] The progression page edits the chosen section's chords.

#### As built by package B

The studio's laptop has a second page, ARRANGE. Its screen turns into a touchscreen and the camera leans in to it. The song shows as blocks along the top, one for each entry of the arrangement, and you choose one. Under the blocks are the tools for the chosen block's section, then its grid: a row for each track that plays in it and a column a bar, a tap mutes a bar, and below the rows five lanes of effects drawn along the bars. FROM A LOOP turns a loop into a song of about two minutes in its genre's shape. The chords page edits the chords of the section the song is on and says which section that is. Nobody has pressed it with a real mouse or heard a song arranged on it: it was checked through the real game with real clicks and keys, by screenshots, and by renders of what FROM A LOOP made of the shipped songs.

**Where it is.**

| | |
|---|---|
| `src/gear/laptop/arrange_page.gd` | `ArrangePage` (`main.studio.laptop.arrange`): what the page does: the chosen entry, every action, its keys, typing a name, its spots |
| `src/gear/laptop/arrange_layout.gd` | `ArrangeLayout`: where everything is on the screen, in its pixels: what the screen draws and where the spots go |
| `src/gear/laptop/arrange_screen.gd` | `ArrangeScreen` (`laptop.screen.arrange`): the picture, in two layers: what changes with the song, and `live` (the playhead, the pointer, what is held, a stretch being drawn) |
| `src/gear/laptop/section_lanes.gd` | `SectionLanes`: the five lanes as stretches of bars, written into a section's changes and read back |
| `src/gear/laptop/song_shapes.gd` | `SongShapes`: FROM A LOOP's recipes, one for each genre, and the genre guessed for a song |
| `src/gear/screen_spot.gd` | `ScreenSpot`: a patch of a screen pressed like a key, for any instrument with a touchscreen |
| `tests/test_arranging.gd` | five tests through the real game |
| `tests/test_arrange_shapes.gd` | six tests of the lanes and the recipes as data |

**Getting there.** At the studio's laptop (`rave-place=0,0,22.8,0` and `20:interact` in `res://dev/rave.tscn`), the rocker at the right end of the PLAY row, THE SCREEN (`page`, key A), flips between CHORDS and ARRANGE. On ARRANGE the camera leans in square to the screen, which then fills the picture, and the hands wait just outside it on either side: a finger reaches in from the side to what is pressed (from the near edge it would cross the whole picture from behind the camera). Tab still looks out at the party, and Esc leaves. The page stays as it was left.

**The screen.** The header holds CHORDS (back), the song's name, its length in bars and minutes (always shown), GENRE and FROM A LOOP. Under it is the song as blocks, each as wide as its bars (no narrower than 58 pixels), in the colour of its name (INTRO teal, VERSE blue, CHORUS and HOOK gold, BUILD orange, DROP pink-red, BREAK violet, BRIDGE green, OUTRO slate; another name gets a colour of its own; DROP 2 is a DROP), with its name and bars. The chosen block is framed in white with an EDITING tab under it, and the other entries of the same section are outlined. The block heard has a play mark, lights up as far as it has been played, pulses on the beat, and a white playhead runs through the strip. Ticks every 15 seconds run under the strip (every 30 past six minutes), with the time every other tick. Then come the tools (or the names to choose from), then the chosen section's grid: the bar numbers along its top, a row for each track that has notes in the section (or a mute in it), each bar's cell showing the track's hits in its colour, and dark with a dash where it is muted. While the chosen block is the one heard, its bar is lit and a line runs through it. Under the rows are the five lanes, each in its effect's colour. The footer holds PLAY, FROM HERE and LOOP IT, and a line saying what the pointer is on (or what is heard and what is edited). An empty section says that nothing plays in it yet, and an empty lane says faintly what it does.

**Its parts, ids and keys.** All of these are on the screen unless marked otherwise; tools reach them as `tap=studio_laptop/ID`. Keys work while the page shows. On this page the chords page's keys are off (1 to 8 are names there).

| Part | Id | Key | Does |
|---|---|---|---|
| THE SCREEN (on the keyboard) | `page` | A | CHORDS or ARRANGE, on either page |
| CHORDS | `chords` | A | Back to the chords |
| GENRE | `genre` | G (Shift: back), the wheel | Which genre FROM A LOOP makes: GUESS (from the song's name or tempo) until chosen |
| FROM A LOOP | `loop` | L | The chosen section's loop made into a whole song in the genre's shape (below). Over a song of more than one section it asks first (a box on the screen) and does it on a second press within 3 s; anything else pressed calls it off |
| A block | `block:E` | Left, Right | Chooses entry E (from 0) for editing. While stopped the instruments and the chords page then edit its section. A double click plays from it. The wheel: 4 bars longer or shorter (1 with Shift) |
| NEW | `new` | N | A new, empty section after the chosen block: 8 bars, named the first name of the list no section has, chosen |
| COPY | `copy` | C | A copy of the chosen section after it, its own from then on (DROP 2), chosen |
| AGAIN | `again` | R | The same section once more after itself: change one and both change (outlined together) |
| REMOVE | `remove` | X, Delete, Backspace | The chosen block out of the song, and its section with it if that played nowhere else. The last block stays |
| Move earlier, later | `move:-1`, `move:1` | [ and ] | Swaps the block with its neighbour |
| -8, -4, +4, +8 | `long:-8`, `long:-4`, `long:4`, `long:8` | minus, equals (with Shift: 8) | Shorter or longer, to the next multiple of 4 (or 8) down or up; under four bars, halved and doubled; 1 to 64 |
| The length | `length` | | Shows it. A tap steps through 4, 8, 16 and 32; the wheel works as on a block |
| NAME | `name` | | Opens the list of names in place of the tools, and closes it |
| A name | `name:0` to `name:7` | 1 to 8 | INTRO, VERSE, CHORUS, BUILD, DROP, BREAK, BRIDGE, OUTRO (a second DROP is DROP 2) |
| TYPE | `type` | T | Types a name on the computer keyboard (letters, digits, a space, a dash, 14 at most). Backspace takes back, Enter keeps it, Esc does not; a press anywhere else keeps it |
| A bar's number | `column:B` | | Mutes every track with a row on bar B (from 0), or lets all of them play |
| A track's name | `row:T` | | Mutes track T all through the section, or lets it play |
| A cell | `mute:T:B` | | Mutes track T on bar B, or lets it play. Dragging along the row does the same to every bar passed |
| A lane's name | `lane:L` | | Clears lane L |
| A lane's cell | `fx:L:B` | | Dragged along a lane, a stretch over the bars passed, in the lane's first shape. A tap on a stretch gives it its next shape (after the last it goes). A tap on an empty bar makes a stretch of that bar (the echo: thrown on its last beat) |
| PLAY | `top` | Space | Plays the song from its top, or stops it |
| FROM HERE | `here` | Enter | Plays from the chosen block: at once while stopped, or from the next bar line while playing |
| LOOP IT | `hold` | H | The block heard goes round by itself (`holds_section`). Switched on, the song first goes to the chosen block (starting it if stopped). Switched off, it plays on |

T is a track by its index in the engine's order: 0 kick, 1 snare, 2 clap, 3 hat, 4 open hat, 5 tom, 6 perc, 7 cymbal, 8 bass, 9 keys, 10 lead. A track has a row (and cells) only while it has notes in the section or a mute in it. L is a lane: 0 FILTER, 1 LOWS, 2 HIGHS, 3 ECHO, 4 GATE. B counts bars from 0, and every bar of the section has a column (up to 64; a 32-bar section's cells are 30 pixels wide). A spot is laid out again as soon as anything changes, in the same press. A spot that is not on the page (a bar past the section's end, a track with no notes) is hidden, and a click at its old place hits whatever is there now: a tool presses only what the page shows.

**The lanes** (`SectionLanes`) are the short list of changes over time. Each is a laptop effect, and each stretch of bars on it is written into the section's changes (`Section.sweep` and `Section.set_at`, through `set_changes`), so the song plays and saves like any other. At the end of a stretch a change puts the knob back where the song has it, unless the next stretch on the lane starts there or the section ends there. Any other change a section has (another knob, a track's, a factory's) is kept as it is and not drawn.

| Lane | Moves | Dragged: first shape | A tap cycles | Values |
|---|---|---|---|---|
| FILTER | the master `cutoff` | OPENS | OPENS, CLOSES, SHUT, gone | from 350 Hz up to the song's own cutoff, back down, or held at 350 Hz |
| LOWS | `lows` (bass only) | IN | IN, OUT, ON, gone | 0 up to 0.8, 0.8 down to 0, or held at 0.7 |
| HIGHS | `highs` (highs only: the riser) | IN | IN, OUT, ON, gone | 0 up to 0.7, down, or held at 0.6 |
| ECHO | `throw` | ON (held) | gone | 1 over the bars; a tap on an empty bar throws its last beat (3.75 to 4 for bar 4) |
| GATE | `gate` | ON | gone | 1 over the bars |

A stretch is drawn as the knob moves: a ramp rising as the filter opens or LOWS come in, falling as they close or go out, and a full block while held. Its word sits where the ramp is low.

**FROM A LOOP** (`SongShapes`) builds the song from the chosen section's loop: every other section goes, and each section of the genre's recipe is a copy of the loop (its patterns, chords and parts), with its own length, mutes and lanes. A section played twice in the recipe is one section in two entries, so changing the drop changes both drops. The genre comes from a word in the song's name (drum and bass, dnb, jungle, boom, synth, techno, house, dub, lo-fi, lofi). Otherwise it comes from the tempo: under 84 lo-fi, under 96 boom bap, under 117 synthwave, under 127 house, under 150 techno, and drum and bass above. Dub is only ever guessed by name. GENRE chooses another genre; a new song is guessed again. While the song plays, FROM A LOOP goes back to its top on the next bar line; while stopped it is shown from its intro.

| Genre | Bars (time) | Sections |
|---|---|---|
| Lo-fi | 48 (2:24 at 80) | INTRO 4: the keys alone, LOWS going OUT over the four bars. VERSE 8: no lead. CHORUS 8: everything. BREAK 4: no drums or bass, the echo thrown on its last beat. CHORUS again. THIN 8: no kick or bass in bars 1 to 4 with HIGHS going OUT over them, no lead in 5 to 8. OUTRO 8: the drums out in 5 and 6, the keys alone in 7 and 8, LOWS coming IN over 5 to 8 |
| Boom bap | 48 (2:08 at 90) | INTRO 4: the keys alone, HIGHS held ON. VERSE 16: no lead, bar 16 without drums or bass. HOOK 8: everything. VERSE 2 8: the same, bar 8 without drums or bass. HOOK again. OUTRO 4: the drums out in 3 and 4, HIGHS coming IN |
| Dub | 40 (2:13 at 72) | INTRO 4: the drums alone, then with the keys, the echo thrown on its last beat. RIDDIM 8: no lead. MELODY 8: everything, the echo on its last beat. DUB 8: drums and bass, then bass, snare and perc, then all but the bass, then all, the echo thrown on bars 2 and 6. MELODY again. OUTRO 4: drums and bass, then nothing, the echo held from bar 2 to the end |
| House | 72 (2:19 at 124) | INTRO 16: kick and hats, then all the drums from bar 9. BUILD 8: no lead, the FILTER OPENS over the eight bars. DROP 16: everything. BREAK 8: no kick, clap or bass, LOWS IN over 6 bars and OUT over 2. DROP again. OUTRO 8: drums and bass, then kick and hats |
| Techno | 80 (2:28 at 130) | INTRO 16: kick and hats, then all the drums from bar 9, the tom only in bar 16. GROOVE 16: no keys or lead. BUILD 16: everything, the FILTER OPENS over sixteen bars. BREAK 8: no kick or bass, the echo thrown on its last beat. DROP 16: everything. OUTRO 8: the drums alone, then kick and hats |
| Synthwave | 72 (2:46 at 104) | INTRO 8: keys and lead, the hats from bar 5, the tom in bar 8, LOWS going OUT over eight bars. VERSE 16: the lead from bar 9, no cymbal, the tom in bar 16. CHORUS 16: everything, the cymbal on bars 1 and 9, the tom on 8 and 16. BREAK 8: no drums or bass, LOWS IN and OUT over four bars each. CHORUS again. OUTRO 8: the drums out from bar 3, the bass from 5, the lead out in 8, LOWS IN over 3 to 8 |
| Drum and bass | 112 (2:34 at 174) | INTRO 16: keys and lead, the drums but the kick from bar 9 with HIGHS IN over 9 to 15, bar 16 the keys alone. DROP 32: everything, no lead in 17 to 24. BREAK 16: no drums or bass, the hats back in 13 to 16 with HIGHS IN. DROP again. OUTRO 16: drums and bass, then the drums alone |

They follow F0's "From a loop" recipes, with these changes:

- Where a recipe moved something a section cannot, the change is moved onto a lane. The slowdown is one of `Section.FIXED`: it holds the song's own clock, so lo-fi's break gets the echo thrown on its last beat in place of a tape drag, and its outro winds down with LOWS alone. Dub's and techno's `echo_feedback` became echo throws and holds.
- Some names changed. Lo-fi's VERSE + TUNE is CHORUS. Techno's MAIN is BUILD (its filter opens) and the second time DROP. Drum and bass's "pad and top" are the keys and the lead.

Rendered (`tools/render.sh --song`) from the house and lo-fi songs as the button made them, the sections start where the table says (house: the build at 0:30.97, the drop at 0:46.45, the break at 1:17.42; lo-fi: the break at 1:01.54, THIN at 1:38.46). The spectrograms show the build's filter opening as a wedge, the break's low end gone and LOWS closing and opening, and the lo-fi intro and outro opening and closing. All seven shipped genre songs were made full by the button, from 2:08 to 2:37.

**The chords page and the chosen section.** In a song of sections the chords page's header starts with a pill naming the section whose chords it shows, in its colour: CHOSEN while stopped, HEARD while playing. While stopped that is the block chosen on ARRANGE, which the laptop keeps showing to the studio's instruments (`choose_section`, every frame while it is awake). While playing it is the section heard: A's rule for every instrument. The mark for the next chord goes back to bar 1 whenever another section is shown. Nothing in `src/music/` was needed for this: A routes `set_progression` to the section shown.

**For `tools/shot.sh` and the factory.** `tools/shot.sh --realtime --arg rave-place=0,0,22.8,0 --arg rave-studio-song=res://songs/house.json --input 20:interact,50:key=A,70:key=L res://dev/rave.tscn` is the house song made full and playing. More: `80:tap=studio_laptop/block:1` (the build), `90:tap=studio_laptop/mute:8:2` (the bass out on its bar 3), `100:tap=studio_laptop/fx:2:0+,103:move=studio_laptop/fx:2:3,106:tap=studio_laptop/fx:2:3-` (a riser over bars 1 to 4), `110:tap=studio_laptop/fx:3:7` (the echo thrown on bar 8's last beat), `120:key=T,122:key=R,124:key=I,126:key=S,128:key=E,130:key=Enter` (named RISE). Leave a frame or two between taps. The song is the studio's own from the first edit (package I), and `Music.save_song` writes it.

**What it costs.** Drawing the page's still layer (every block, the grid's hits, the lanes) takes about 2.5 ms, but only when the song or the page changes (a press, a new song); the live layer takes about 0.1 ms a step (measured on synthwave made full, playing, in a hidden window). The spots are made the first time they are laid out and kept (hidden when not on the page): a few hundred nodes without meshes for a usual song, about 1100 at most (64 bars and every track).

**Decisions the user might overturn.**

- **ARRANGE is a page of the laptop's screen, made a touchscreen, with the camera leaning in to it.** The alternatives were keys relabelled per page, or a new device beside the laptop (outside the territory). Every control is on the screen, so the keyboard is not needed there, and Space, A, Tab and Esc work as before.
- **A block is an entry of the arrangement.** AGAIN repeats the same section (linked: change one, both change); COPY makes a section of its own. REMOVE takes the block, and the section only if it plays nowhere else.
- **Only tracks with notes in the section have rows**, so the grid fits; an empty section shows only its lanes.
- **Five lanes, with their shapes and values**: the filter shuts to 350 Hz and opens to the song's own; LOWS 0.8 and HIGHS 0.7 when they come in, 0.7 and 0.6 held. A stretch lets go at its end. The ramps draw the knob, so a filter opening rises. "Any knob later" is not built.
- **While the song plays, the chosen block stays where it was chosen** (it does not follow the playhead), and the instruments and the chords page edit the section heard (A's rule; the pill says HEARD). To work on one section while hearing it, use LOOP IT.
- **Lengths**: shortening goes to the next multiple of 4 or 8 down and lengthening to the next one up, halving and doubling under four bars. The length readout steps through 4, 8, 16 and 32. NEW is 8 bars, named the first free name.
- **FROM A LOOP replaces every section** with copies of the chosen one, asks twice only when the song has more than one section, guesses the genre from the name and then the tempo (dub only by name), and makes the changes to F0's recipes listed above.
- **LOOP IT jumps to the chosen block first.** LOOP IT, FROM HERE and PLAY make a shared song the studio's own, as the laptop's PLAY did (package I).
- **E does nothing on the ARRANGE page**: only Esc leaves, as on the chords page.
- **The look**: section colours by name, the playhead and progress on the block heard, the EDITING tab, the faint hints in empty lanes, the hands waiting at the screen's sides.

**Edits outside the territory.** `src/music/music.gd`: `SongPlayer.set_mutes(index, mutes)`, a section's mutes all at once (FROM A LOOP and a whole row or bar in one word to the engine instead of one a bar). `src/gear/screen_spot.gd`: `ScreenSpot`, new and reusable. Small edits to `CLAUDE.md` (iteration 7's paragraph, the laptop's line for `tools/shot.sh`, the layout, two gotchas) and a Status entry in `docs/roadmap.md`. Nothing in `src/room/` or the studio's placement.

**What could not be verified.** Nobody has pressed it with a real mouse or heard an arranged song. Unknowns: whether the lean-in view is comfortable to work in; whether rows 14 to 26 pixels tall are easy to hit (a song with every track has 16 rows); whether the hands reaching in from the side read as fun or get in the way; whether the recipes sound like their genres (two rendered and seen as spectrograms only); whether a filter opening from 350 Hz is the right build. The page was not timed in a whole frame with `tools/bench.sh`, only its drawing.


### C. The stage: a mixer with two racks, and eight instruments (replaces "full songs at the party")

Rewritten 2026-11-27 from the user's playtest and answers (`docs/vision.md`: "Cartridges carried and plugged in live are the core mechanic", and the mixer's entries, kept under "What changed, and when" since package J replaced the mixer). Starts when A is merged and iteration 8's L1 (the playground's layout, with the stand's places for the mixer and eight instruments) is merged. Territory: the mixer (a new piece of gear on the stand, its own folder in `src/gear/`), the party's instruments losing their cartridge slots and gaining their track, four new party instruments, `Deck` and the party's laptop where they meet the racks, the engine's tracks if that is the way, tests.

The user's words: "I feel the instruments in the scenario should not have cartridge input at all, cartridges are only for taking stuff from the studio to the scenario, and you need to plug them somehwere the sound and control it's volume, effects etc, like global track stuff, and the instruments in the scenario are only for live playing stuff on top." "the instruments in the stage should always be playing what the song is playing, and you can add as many tracks of an instrument as instruments you have in the scenario and they relate 1:1 , so you are limited by your mixer and you can always on top change the lines, etc." "For our playground we can a start with a 2 drum machine tracks, 2 bass, 2 lead, 2 keys so we can overlap if we want but not necessarily." "For building the next section maybe we can 2 tracks and changing sections is just changing from rack 1 to 2 and viceversa, so part of the gameplay is build the current section and the next one." Live playing on the stage's instruments is not recorded ("live only for sure").

- [x] **The mixer**, the destination of the run from the studio (at the stand's place L1 keeps for it): eight tracks, each tied one to one to an instrument on the stand (drums A and B, bass A and B, keys A and B, lead A and B). A cartridge slams into a track's mouth (thrown or dropped as today, or with the pointer while working the mixer; one of the wrong kind is spat out) and plays from the next bar line; pulled out, its track goes quiet. Each track has a fader, mute and a few effects (a filter, an echo send, your choice of one or two more); the whole-song effects stay global (the laptop's).
- [x] **Two racks**: rack 1 plays while rack 2 is built, and the other way round. A rack is the eight tracks' cartridges and settings: the section. Switching racks changes section on the next phrase line (8 bars by default; or at once, with a NOW / PHRASE switch as on the Bop Pot), seamless. It is clear at a glance which rack plays, which is being built and when the switch lands.
- [x] **The stage's instruments** lose their cartridge slots; each plays and shows what its track plays (pads, keys, lights), and the player can change the line on it live (not recorded into the cartridge on the shelf). Four new instruments for the B tracks (a second drum machine and a second bass, keys and lead keyboard: the existing classes on new tracks), at L1's places.
- [x] **A loaded song fills the racks** (the lead's proposal, taken as the user's yes): loading a song from the list puts its current section in one rack and its next in the other; when it moves on, the following section loads into the freed rack by itself, so a full song plays through like an autopilot DJ; the player takes over any time by swapping a cartridge into the playing rack or rebuilding the next one, and from then on that rack is theirs. A song built from scratch is the player filling both racks, back and forth. When the arrangement ends, the party goes on to the next song of the list. *(Dropped while C was built, on the user's word: "just playing the full songs as a special case of 'i just want to hear this song in the party' is enough, i don't need real time racks or anything. is mosty for demos". A loaded song plays through its sections and goes round, as before; the racks only show where it is, and nothing goes on to the next song by itself.)*
- [x] **Sound**: eight tracks of two kinds each mean more than the engine's eight drums and three synths today: more tracks in the engine (a line each in `params.rs`) or a small engine per track following the party's clock (as the cartridge preview does). Choose, measure (a core's share with both racks' worth), and report why.
- [x] The studio keeps its cartridge slots and WRITE, where cartridges are made; the shelf, the crate and the C key work as before.

#### As built by package C

The stage has a mixer at the top of the middle ramp (`PartyRoom.MIXER_AT`) and eight instruments round it, two of each kind, each tied to one of the mixer's eight tracks. Cartridges carried from the studio go into the mixer; the instruments have no slots and are played live on top. The mixer has two racks, each a section of the party's song: one plays, the other is cued, and SWITCH changes between them on the phrase line or at once. A loaded song fills the racks and plays through by itself; the player takes them over by changing what one holds. Nobody has played or heard any of it: it was checked through the real game (six tests in `tests/test_the_mixer.gd`, real clicks and keys), by renders, Rust tests and screenshots.

**Where it is.**

| | |
|---|---|
| `src/gear/mixer/mixer.gd` | `Mixer` (`main.mixer`): the instrument, its parts, where a cartridge on foot goes (`aimed`, `sending`), the hands while working it, what goes in and out |
| `src/gear/mixer/mixer_racks.gd` | `MixerRacks` (`mixer.racks`): the two racks as sections of `Music.song`, AUTO, taking over, SWITCH, the sounds each rack keeps |
| `src/gear/mixer/mixer_body.gd` | `MixerBody`: the desk, the sign over it, every light (one multimesh), the cables on the floor to the instruments |
| `src/gear/mixer/mixer_mouth.gd` | `MixerMouth`: a mouth, E's `GearSlot` that catches only what the mixer sends it |
| `src/gear/mixer/mixer_fader.gd`, `mixer_switch.gd` | the fader and the SWITCH, parts the pointer works |
| `audio/core/src/params.rs` | the second set of tracks and the strips' parameters |
| `audio/core/tests/mixer.rs` | four tests of the second set and the strips |
| `tests/test_the_mixer.gd` | six tests through the real game |

**The sound: more tracks in the engine, not an engine per track.** The engine has a second set of eleven tracks after the first (`kick_2` ... `cymbal_2`, `bass_2`, `keys_2`, `lead_2`: 22 in all, `SET`, `SETS`, `twin`, `set_of` in `params.rs`), the stage's second instrument of each kind: twins of the first, the same sounds to begin with, a noise of their own, a lighter colour, the second hat choking the second open hat, the second kick ducking like the first. Every song file plays the first set, as before. Why not a small engine per mixer track following the party's clock:

1. **The laptop's effects, the master and the sections are one engine's.** The deck's effects, the tape, the reverb, the master filter and the slowdown work on one engine's master bus; engines that follow keep their leader's time but not its pitch, so the slowdown, the tape stop and the spin-back would not touch eight engines of tracks (or each would need its own copy, out of step). A section's mutes and changes over time, the arrangement and the song's end (package A) are the engine's too: with one engine the stage plays a loaded song exactly as A made it play.
2. **Cost**, measured with the offline renderer (`--no-stats`, 64 bars of the house song at 124 BPM, 123.9 s of audio, best of three interleaved rounds, a busy machine):

| | Time | A core's share |
|---|---|---|
| House, the engine before this package | 4.14 s | 3.34 % |
| House, this engine (the second set silent) | 4.53 s | 3.66 % |
| House on both sets at once (all eight mixer tracks full) | 7.45 s | 6.02 % |
| An empty song, before / now | 2.38 / 2.70 s | 1.92 / 2.18 % |
| One engine per part: drums, bass, keys, lead alone | 3.21, 3.30, 3.26, 3.19 s | 2.6 % each |

So the whole stage, both sets full, costs about 6 % of a core; eight engines of one part each would cost about 21 % (eight times 2.6 %) before the party's own. The cued rack costs nothing: it is a section the engine is not playing. A track of the second set that has never played a note is not worked out at all (`Channel.pristine`), so a song that does not use it costs what it did and sounds sample for sample the same: every song in `songs/`, `tests/data/` and the factory, and renders with fills, the held effect, the laptop's effects and a kit, compared byte for byte with the renderer before this package (28 renders, all the same). What is left (0.3 % of a core) is the strips' parameters gliding.
3. **The strips** (the mixer's fader, mute, filter and sends) are 40 global parameters, five for each mixer track (`drums1_fader`, `drums1_mute`, `drums1_filter`, `drums1_echo`, `drums1_space`, then `drums2_...`, `bass1_...` to `lead2_...`; `STRIPS` and `strip_param` in `params.rs`, `strip_of(track)` the strip a track plays through: a set's eight drums together, each synth on its own). Group `strip`: played like the laptop's effects, never saved with a song, not handed over, and kept through a new song (`Controls::reset` leaves them). In the mix each track is multiplied by its strip's fader squared and by one less its mute (no click, the kick of a muted strip does not duck), then filtered (below 0 a low-pass closing from 20 kHz to 110 Hz, above 0 a high-pass opening from 20 Hz to 6 kHz, resonance 0.35, faded in over the first 8 % of the knob, its cutoff worked out every 16 samples on the engine's clock), and the sends add to the track's own echo and reverb sends. At rest none of it touches a sample. A handover names the song's parameters it brings in one 64-bit word, so only the first 64 globals can be handed over (`HANDED_GLOBALS`): every one that is a sound, none of the strips'.

**The mixer.** A desk four metres wide, 0.92 m high, at `MIXER_AT`, turned round like every instrument: its player stands behind it and faces the crowd. On the player's left **rack 1**, on their right **rack 2**, each eight mouths laid out as a map of the stand (the drum machines' and the keys' in the row nearer the crowd, the basses' and the leads' behind, the drums and the basses on the side those instruments stand). Between the racks the eight **strips**, in the order DRUMS 1, DRUMS 2, BASS 1, BASS 2, KEYS 1, KEYS 2, LEAD 1, LEAD 2: a meter, FILTER, ECHO and SPACE knobs, MUTE and a fader each. On a ledge on the player's side, the **SWITCH** (a crossfader cap over the rack playing, which slides across as the phrase line comes and arrives as the switch lands), PHRASE / NOW and AUTO. Over the desk's crowd edge, on two posts, **the sign**: each rack's big number, what it is doing (PLAYING, NEXT, IN 3, EMPTY) and its section's name, framed gold while it plays, blue while it is cued, pink once it is the player's; between them eight bars of the phrase, which turn white and count down to a switch, the last one blinking. On the desk's face: under each rack a window for each track in its colour, jumping with what it plays while that rack plays, and between them a wall of meters. A song's own part standing in a rack's mouth (no cartridge) is a glowing brick in its track's colour. Strips of light on the stand's floor run from the desk to each of the eight instruments in its track's colour, jumping with it, and a cartridge going in flashes its window, its rack's frame and its cable to its instrument white; a rack coming in flashes the sign.

**How it plays.**

| Where | What | Does |
|---|---|---|
| On foot, near the desk (any side) | carry a cartridge up | The mouth it would go into beckons, with the cartridge ghostly in it, and the hint says `R  drop it in`: its own track's mouth in the rack it is held over (the nearer of the two of its kind there); held right over a mouth (within 15 cm), that one, which spits out a cartridge that is not for it. An empty one is spat out by whichever mouth it is over |
| | R (drop, put down, throw) | Slammed in. Into the rack that plays: heard from the next bar line (A's handover, its notes and its sound). Into the cued rack: written into that rack's section now, its sound kept until the rack comes in. A full mouth's cartridge is knocked out. The player has the racks from now on |
| | F | Takes the nearest cartridge out, as anything is grabbed: its track goes quiet in that rack, at once if it plays |
| | E | Work the mixer: stands the player behind it; a cartridge carried up comes along into the hands |
| Working it | click a cartridge | Into the hands (low in the middle of the picture) |
| | click a mouth | The cartridge in the hands goes into its own track in that rack (one already there comes into the hands) |
| | SWITCH, or Space | To the other rack, on the next bar line (polish round 1: always; BAR / PHRASE / NOW and AUTO are off the mixer). Again before it lands: called off |
| | a fader: drag, the wheel | The track's level (away from the player is louder; 4 % a click of the wheel) |
| | MUTE (in front of each mouth), or A to K (Shift: the cued rack) | Takes the track out of that rack, or lets it back in: every bar of the rack's section, so it is heard from the next bar line and comes back with the rack (A is DRUMS 1 ... K is LEAD 2, in the rack playing). The mouth's window goes red. The player has the racks from then on |
| | LOWS, HIGHS, FILTER, GLITCH, ECHO, GATE (the row of pads nearest the player) | The laptop's effects, held as long as a pad is held (`Deck.hold` with the mixer as holder): a switch and a glitch from the same place |
| | FILTER, ECHO, SPACE: drag, the wheel; a double click puts one back | The track's filter (left a low-pass, right a high-pass, the middle nothing), echo and reverb sends |
| | 1 to 9, 0, minus; Q; Z | The laptop's effects, held as on foot (`Deck.reads_keys`): a glitch or a sweep right before a switch |
| | Tab | Looks over the desk at the party |
| | E or Esc | Leaves; a cartridge in the hands is over the head again |

The tools call it `mixer`: `tap=mixer/switch`, `tap=mixer/mute:0:4` (rack 1's KEYS 1: racks 0 and 1, strips 0 to 7 in the order above), `tap=mixer/fx:3+` and `tap=mixer/fx:3-` (hold and let go of GLITCH: 0 LOWS, 1 HIGHS, 2 FILTER, 3 GLITCH, 4 ECHO, 5 GATE), `wheel=mixer/fader:4*-5`, `wheel=mixer/filter:0*-4`, `wheel=mixer/echo:2*3`, `wheel=mixer/space:6*3`, `tap=mixer/mouth:1:2` (rack 2's BASS 1: racks 0 and 1, strips 0 to 7), keys `key=Space`, `key=A` to `key=K`. In `res://dev/rave.tscn`: `--arg rave-place=mixer --input 20:interact` stands the player behind it and works it, `--arg rave-place=mixer_front` stands them in front of it facing it, `--arg rave-view=mixer` is the desk from the runway, `desk` from behind, `eight` the whole stand; `--arg rave-mixer=demo` fills both racks with found cartridges (`Mixer.fill_demo`) and `--arg rave-switch=FRAME` presses SWITCH (needs `--realtime` to land).

**The racks, a loaded song, taking over** (`MixerRacks`). A rack is a section of the party's song (`Music.song`): an entry of its arrangement.

- **AUTO** (after any song is loaded: N, the list, the booth): rack 1 holds the even entries and rack 2 the odd ones, so the section playing is in one rack and the next in the other; the engine plays the arrangement by itself (A's mutes, changes over time and all), and as each section comes in, the rack it left holds the one after the next (`refilled`). At the song's end it goes round from its top (`Music.goes_round` stays on). A song of one loop goes round for ever in rack 1; rack 2 is EMPTY until something goes in.
- **Taking over**: a cartridge into or out of either rack, or SWITCH, ends AUTO. The section playing goes round by itself (`Music.holds_section`), the cued rack keeps the section that was coming, and the two racks stay those two entries until the player switches. The cued rack is made a section of its own (a copy of the one playing, called RACK 1 or RACK 2) when there is no next entry (a song of one loop, the last section) or when the next is the same section; a section that plays in other entries too is changed there as well. A rack the player changed says so (its frame pink).
- **SWITCH** asks the engine to jump (`Music.jump_to`): with BAR (`racks.lands`, the default) at once, landing on the next bar line the engine has not reached; with PHRASE at the start of the bar before the phrase line, landing on it; with NOW at once (the next step, the same place in the bar). The phrase is 8 bars counted from when the rack playing came in (`racks.phrase`; the tests make it 2).
- **Mutes are the rack's** (`racks.set_muted`, `is_muted`, `toggle_mute`): a track muted in a rack is muted on every bar of that rack's section (A's mutes on bars, `Music.set_mutes`), so it is heard from the next bar line, only while that rack plays, and the other rack can be the same section with more or fewer tracks. A mute takes the racks over like a cartridge does. The strips' own `_mute` parameters are still in the engine and still mute a track across both racks, but no button on the mixer sets them now.
- **Sounds.** The engine has one sound a track, but each rack may hold its own (a cartridge's): a rack keeps the sounds it holds that are not the song's own (`sounds`), the rack leaving keeps what it plays with (knobs turned on its instruments too), and the incoming rack's are handed over into its section on the bar line the switch lands on (at once with NOW). A cartridge into the cued rack never changes what the playing one sounds like.
- **AUTO again** (`resume`): the song carries on from the section playing; the cued rack is filled by the song again (its cartridges put out), each rack the song leaves puts its cartridges out, and the song's own sounds come back with the next section.
- **Cartridges never bring their tempo or swing on the stage** (the song keeps its own), except a drum cartridge into a stage where nothing plays at all (a song from scratch), which sets the time.
- **The spin-back** replays the section playing from its top rather than the song from its top (`Deck.starting_again`, new).
- **A new song** puts every cartridge out of the mixer (they fly out over the player's side) and fills the racks from it. H leaves the mixer's cartridges where they are (`GearSlot.keeps`), like the rack's.

**The stage's instruments.** `main.keyboard`, `bass_keyboard`, `lead_keyboard`, `drums` at the first place of each kind, as before, and new `keyboard_2`, `bass_keyboard_2`, `lead_keyboard_2`, `drums_2` (the same classes on the second set: `SynthKeyboard.new(null, &"keys_2", false)`, `DrumMachine.new(null, 1, false)`) at L1's second places, all turned to the crowd, each with a warm spot over it. None has a slot (the third argument), and REC does nothing on them (`live_only`): played live only. Each plays and shows what its track plays in the section heard, and a line changed on it (a step written, a knob) changes that rack's section; the cartridge on the shelf is not touched. The second drum machine has a kit of its own (`Music.apply_kit(kit, 1)`). The studio's instruments keep their slots and WRITE.

**What the room follows** when there are two of each kind: the louder of the two. `Music.level(&"kick")` (and `pitch`, `voices`) of a first-set id is now the louder of the track and its twin, so the speakers, the floor, the lens, the neon, the crowd's glow and its dances, lift-off's kick all follow either drum machine, either bass, either keys, either lead without a change in `src/room/` or `src/crowd/`; `level(&"kick_2")` is that track alone, and `Music.track_level(index)` is exactly one track (what the instruments light themselves by now). The equalizer wall over the stand shows the first set's eleven groups, each the louder of its two.

**Decisions the user might overturn.**

- **One engine with a second set of tracks**, not an engine per mixer track (above).
- **The strips are the mixer's, one for each track and shared by both racks**: a fader pulled down stays down across a switch (a DJ's filter sweep goes across the transition), and a new song leaves them where they are. The spec said "a rack is the eight tracks' cartridges and settings"; here the settings that belong to a rack are the cartridges' own sounds, and the mixer's strips are the user's "global track stuff".
- **The extra controls are FILTER (low-pass and high-pass on one knob) and SPACE (a reverb send)**, beside ECHO, MUTE and the fader.
- **Rack 1 on the player's left, rack 2 on their right** (as two decks with the mixer between them); each rack a map of the stand. From the runway rack 1 is on the right.
- **On foot the rack is the half the cartridge is held over**, and its kind chooses the mouth (the nearer of its two); held right over another mouth, that one spits it out. Mouths take no empties.
- **AUTO until the player touches a rack**: a cartridge in or out, a MUTE, or SWITCH, and the song stops moving on by itself (the section playing goes round) until AUTO is pressed. The faders and knobs do not take over.
- **The cued rack is a copy of the section playing** when the song has no next section to give it (a loop, the last section).
- **BAR by default**: SWITCH lands on the next bar line, as the user asked (below); PHRASE (8 bars from when the rack playing came in) and NOW (at once) are a press of B away.
- **MUTE is per rack and on the mouths**, not on the strips: muting is how a rack is built (the user: "the second rack ... with maybe more voices or less voices"). The strips keep the fader, FILTER, ECHO and SPACE, shared by both racks.
- **Six of the laptop's effects on the mixer** (LOWS, HIGHS, FILTER, GLITCH, ECHO, GATE), the ones that suit a transition; the rest (crush, freeze, slowdown, tape stop, spin-back) stay on the number row there and on the laptop.

**The user's words that sharpened the package** (relayed by the lead while it was being built): "I also like the idea of racks being basically a section, so you build a section, by plugging cartridges and muting unmuting etc so the stage is basically playing the rack loop, then in the second rack you build a pretty similar rack but with maybe more voices or less voices (tracks) or whatever and then you can make the switch between racks with some manual button that makes the change in the next bar start, and you can manually trigger an fx like glitch or whatever", and "now I want a simple basic loop that makes me in the playtest have fun and build cool songs". So the switch lands on the next bar line by default, MUTE is per rack, and GLITCH (with five more effects) is a pad on the mixer. A loaded song filling the racks by itself (AUTO) was already built and is kept, but it is secondary: the loop is building the two racks by hand.
- **No tempo or swing from cartridges on the stage**, except into a silent stage.
- **A loaded song is for hearing a song in the party** (the user: "is mosty for demos"): it plays through its sections and goes round from its top, as before the stage, and nothing goes on to the next song by itself (built at first, then taken out: `Mixer.next_song`, `Studio.keeps_own` are gone). The racks show where it is (AUTO) and the player takes it over by touching a rack; the loop the user wants to play is building the two racks by hand.
- **Pulled out goes quiet at once** (in the rack playing); slammed in comes in on the next bar line.
- **The spin-back replays the section**, as the rack did.
- **The flat groovebox (the booth) shows the first set only**: its faceplate is laid out for eleven tracks. The second set is played and edited on the stage's second instruments.
- **The look**: the sign over the desk, gold for playing, blue for cued, pink for the player's, white for the countdown; the bricks of the song in the mouths; the cables on the floor; the switch sliding across.

**Edits outside the territory.** `src/room/party_room.gd` (the mixer's outline the size of its room, the dim outlines of the second places gone, a warm spot over every place); `src/studio/studio.gd` (`keeps_own`); `src/gear/rack/rack_hold.gd` (any instrument and a spot: the mixer's hands use it); `src/gear/laptop/deck.gd` (`starting_again`, `reads_keys`); `src/gear/laptop/laptop_screen.gd`, `song_shapes.gd`, `studio_laptop.gd` (the first set); `src/ui/` (the flat groovebox's tracks, drum rows and lights: the first set, exact levels); `dev/rave.gd` (`rave-mixer`, `rave-switch`, the places `mixer` and `mixer_front`, the views `mixer`, `desk`, `eight`); tests changed for the stage's instruments losing their slots and recording (`test_slamming_cartridges.gd` now slams into the studio's keyboard and drum machine, `test_the_rack.gd` lost the test of an instrument's own slot waiting for the rack, `test_synth_keyboard.gd` and `test_the_drum_machine.gd` record with `live_only` off, `test_the_playground.gd` drops the run's cartridge into the mixer and finds the eight instruments, `test_sections_in_the_game.gd` follows the party's song to its last section, `test_song.gd`, `test_audio_engine.gd`, `test_panel.gd`, `test_music_drums.gd` for two sets); the engine's own tests for two sets; small edits to `CLAUDE.md` and a Status entry in `docs/roadmap.md`.

**What nobody has verified.** Nobody has played or heard any of it. Unknowns: whether the slam into the mixer feels as good as into an instrument did; whether the mixer and its sign read from the runway with the crowd and the fog (judged from stills: the sign is high and partly under the hints at the top of the picture from the floor); whether a rack on each side is clear, and whether the rack being chosen by the half a cartridge is held over is easy or fiddly; whether eight bars is a good phrase; whether AUTO stopping the moment a cartridge goes in is what a player wants, or the song should play on round their rack; whether the strips' filter and sends sound like a DJ mixer's (rendered as numbers only, in `audio/core/tests/mixer.rs`); whether a switch sounds seamless by ear (the engine's sections are exact to the sample, and a rack's sounds come in on the same bar line); whether the stage's lights cost much (not timed in a whole frame with `tools/bench.sh`). The walks in `CLAUDE.md` that went straight up the middle onto the walkway are blocked by the mixer now: the tests place the player instead.

#### Polish round 1: the mixer, after the user's playtest

The user's words: "i feel the full songs were buggy when i loaded a song after messing with a blank song and playtesting writing a song from 0 with cartridges"; "I don't like the big sign with Section 1 and Section 2 and the bars highlighting, that's not very rave kind, feels weird, i prefer some basic UI elements to know what's being played and also it doesnt work for full songs, for full is better to see what section it is and how much is left and what's next etc."; "The controls of the mixer are weird, it's not clear how to change from a rack to other and the auto, verse, bar, super confusing and the default should be ON NEXT BAR".

- **The bug.** Loading a song did put the racks back to playing it through (AUTO on, nothing held), but it did not always start it from its top: a SWITCH on its way when the song was loaded made the new song start at its second section (the engine kept the jump it had taken for the old song: `Engine::jump` survived `Controls::reset`), and for a moment after any load `Music` published the old song's entry and section from reports still on their way (the mixer and the instruments showed a section of the new song by the old one's number). Now the arrangement counts its resets (`Sections::resets`) and the engine drops a jump taken before one, and `Music` ignores reports of blocks made before the load (`_loaded_at_frame`). The other way a full song "loops for ever" is by design: touching a rack (a cartridge in or out, a MUTE, SWITCH, the keys A to K or Space at the mixer) takes the racks over and the section playing goes round; with AUTO gone, loading a song (N, the list, the booth) is how a song plays through by itself again, and the box on the screen says which it is. Tested in `test_a_song_loaded_after_building_in_the_racks_plays_through_from_its_top` (an empty song, cartridges in both racks, switched twice, a switch on its way, a song of three sections chosen from the list: it plays from A for its two bars, then B, C and round).
- **The controls now.**

| Control | Does |
|---|---|
| SWITCH (the crossfader), or Space | To the other rack on the next bar line; again before it lands calls it off. "RACK 1  SWITCH  RACK 2 / ON THE NEXT BAR  SPACE" is printed by it |
| MUTE by each mouth, or A to K (Shift: the next rack) | A track out of that rack, from the next bar line |
| the pads LOWS ... GATE; 1 to 0, Q, Z | The laptop's effects, held |
| faders, FILTER, ECHO, SPACE | The strips, as before |
| (gone) BAR / PHRASE / NOW, B; AUTO, Enter | `MixerRacks` still lands a switch on the phrase line or at once if `lands` is set in code; nothing on the mixer sets it. `resume` is gone |

- **Which rack plays**: each rack says it in big words on itself, at its player's edge on the deck and on its face for the crowd: PLAYING (gold), NEXT (blue), COMING IN (white, blinking in its last bar) or EMPTY (`MixerBody.states`, `player_states`). The rack's plate and edge still glow in its colour and flash white as a rack comes in or a cartridge goes in.
- **The sign is gone** (the board, its posts, the racks' numbers and section names, the phrase's bars on it and on the ledge, the frames).
- **A box at the bottom left of the screen** (`SongStatus`, `hud.status`, in the game's font, shown in the party, hidden in the studio, at the booth and over the list): with a song playing through, the section and the bars left of it ("INTRO   30 bars left", "last bar"), what comes next ("next  MAIN", "next  INTRO, from the top", "then the end") and the song's name with the time left of it ("House   6:06 left of 6:11"); building in the racks, "RACK 1 PLAYING   bar 2 of 4", "rack 2 next: SWITCH at the mixer brings it in" or "RACK 2 COMES IN ON THE NEXT BAR", and "your racks: rack 1 goes round until you switch"; a song of one loop, its name, its bar and "a loop: it goes round". `says()` and `words()` for tests. Tested in `test_a_box_in_the_corner_says_where_the_song_is`.
- **Decisions the user might overturn**: touching a rack while a full song plays still takes it over (the section goes round until SWITCH or a song is loaded), rather than the song playing on round the change; the box hides in the studio (the studio has its own song); bars left rather than seconds for the section; the words on the racks rather than lights alone.

### G. A ton of cartridges, organised (today's playtest)

Added 2026-11-27, the user's deliverable for the day: "In the studio, give me a TON of cartridges organized by categories I can use to playtest, so I'll grab leads basslines drums etc all the time and run to the stage and put them in the rack and build some cool 4 bars loops or whatever, and then in the studio mess with the lead or whatever, save the cartridge and run to the stage to change it etc, and build a second section and try to switch plus effect, and that's it, that's the deliverable of today". Starts at once. Territory: the found cartridges (`cartridges/`, made by a script in `tools/`), the shelves in the studio and looking through them (`src/cartridges/cartridge_shelf.gd`, `shelf_focus.gd`, and new files beside them), where the shelves stand in the studio.

- [x] Hundreds of found cartridges, every genre the game has (lo-fi, boom bap, dub, house, techno, synthwave, drum and bass), every kind (drums, bass, keys, lead): from the factory's full songs (every distinct part of every section of every song in `factory/categories/`, named by song and section: "Night bus: switch bass"), the shipped songs, and the 37 found ones today. No two the same; only parts that play something worth carrying.
- [x] Organised so the right one is found in seconds: by kind and by genre (shelves, boards, labels, colours; more shelves or a library wall in the studio if one shelf is not enough), readable from where the player stands; looking through a shelf (package G of iteration 5's view) works for all of them; the player's own cartridges in a place of their own.
- [x] Every cartridge plays what it says (a test pours a sample of them and checks notes and sound), the pool's cap and the frame within budget with hundreds on the shelves (measure).

#### As built by package G

**203 found cartridges** (was 37), every genre and kind, and a library of them along the studio's two side walls: a bay for each genre and one for the player's own, each looked through as iteration 5's shelf was. Checked by tests through the real game and screenshots; nobody has played it or heard the new cartridges.

| Genre | Drums | Bass | Keys | Lead | All |
|---|---|---|---|---|---|
| Lo-fi | 13 | 11 | 11 | 11 | 46 |
| Boom bap | 5 | 4 | 4 | 3 | 16 |
| Dub | 3 | 3 | 3 | 4 | 13 |
| House | 18 | 9 | 11 | 9 | 47 |
| Techno | 11 | 3 | 6 | 5 | 25 |
| Synthwave | 9 | 7 | 5 | 5 | 26 |
| Drum and bass | 13 | 6 | 6 | 5 | 30 |
| **All** | **72** | **43** | **46** | **42** | **203** |

(Lo-fi and house count the 37 found ones of iteration 5; the other 166 are new.)

**Where they come from: `tools/make_song_cartridges.py`.** It reads every factory song (`factory/categories/*/songs/*/song.json`, then their `loop.json`) and the shipped songs (`songs/*.json`, Empty left out), and for every section, in the order the arrangement first plays them, takes what the drum machine plays (the eight drums together) and what each synth part plays, with the song's sound (the patch label and every knob, the engine's default for a knob the song does not list) and for drums the kit, tempo, swing, fill length and roll rate, exactly as a captured cartridge holds them. Named by song and section, the way the user asked: "Night bus: switch bass", "Back room piano: break keys"; a song of one loop by the song alone ("House: bass"); a factory loop after its full song. Rules: a track muted all through a section is not part of that section's drums (an intro of kick and hats is its own cartridge; mutes on some bars are ignored); the same part twice (sections that differ only by mutes, a loop and its full song, a shipped loop and the full song made from it, one of the 37) is written once, under the first name; drums of fewer than four hits and a synth part of fewer than two notes are left out; each part is as short as it repeats (four bars of one bar is a one-bar cartridge). A melodic one says the section's chords in `changes` ("i | VI | iv | v"), so the C key's random finds give the bass, keys and lead of one find the same chords. They are written to `cartridges/songs/<genre>/`, which `tools/make_cartridges.py` leaves alone; run the script again whenever the songs change (it overwrites that folder and prints the counts). The Lug's sounds have no patch file ("Lug, sub"): `test_the_cartridges.gd` accepts that label.

**The library** (`src/cartridges/cartridge_library.gd`, `CartridgeLibrary`, `main.cartridges.library`). Each bay is a `CartridgeShelf` (rewritten): a bookcase 2.5 m tall, 0.45 deep, with six boards and a header with the bay's name in big letters, as long as its cartridges need (2.5 m at most for the biggest). The wall at -X holds the slow genres, from the window to the back: LO-FI, BOOM BAP, DUB, SYNTHWAVE; the wall at +X: YOURS (the player's own, taking what is left of that wall, 0.7 m at least: a dozen or so before the rest stand on the floor in front), HOUSE, TECHNO, DRUM AND BASS. Both rows run from z 14.5 (far enough from the wall between the rooms that no cartridge is in reach of F from the party's side) to about 21.25 (so that the back row's end instruments are not nearer than the last bay's middle). Inside a bay the cartridges stand like books, from the bottom board up and left to right: the drums first (red), then bass (blue), keys (teal) and leads (violet), each kind's run starting after a gap with its name on the board's edge, and by name within a kind, so a song's parts stand together. **Why**: genre first because a genre is what one bay can hold readably in one view (the biggest has 47, every name lent a label) and because a genre's parts play together; kind second, by height and colour, because the user reaches for "a lead, a bassline, drums": the same order in every bay makes the kinds read across the whole wall as bands of colour (red at the bottom, violet at the top of every bay). A genre that a later harvest adds goes on the wall with more room.

To make room the studio changed (`src/studio/studio.gd`): the empty table on the +X wall went (`TABLES` keeps the crate's table only; `Cartridges` reads `TABLES[0]`), the cloth panels on the +X wall went, the two monitors moved from the front corners to either side of the door (the plants stay in the corners, in front of the library), and four lamps wash the two walls instead of one. The back row, the sofa, the window and the door are as they were.

**Looking through** (`ShelfFocus`): one gear for the whole library. On foot it follows the player to the nearest bay (`shelf`), so E looks through the bay in front of you; the prompt names it (`E  look through the cartridges: HOUSE`). Against other gear it counts 0.3 m further than it is (`ShelfFocus.how_far`), so an instrument about as near wins: the back row's ends and the front row stand by the library. The view is that bay alone, every board, every name (a wider lens, 65, from 2 m out); `shelf/cart:B:I` is board B (0 the bottom, up to 5) and the I-th from the left of the bay looked through. Hover to hear, click to take, bring one back to put it home: as before. One without a place (an empty, a new one of the player's) goes to the first free place in YOURS, from the bottom board. `CartridgeLabels.favour` names the bay looked through before anything merely near (56 labels; the biggest bay is 47).

**Resting while the player is in the party.** Two hundred bodies at rest weigh on the physics and, worse, change the order Jolt solves the party's contacts in: a test of a chair thrown off the stand into the guests (`test_the_room.gd`) started to fail 2 times in 9 (0 in 15 without the new cartridges). So the 166 made from the songs are put on their shelves the first time the player comes within 2 m of the studio's wall (`Cartridges.LATER_DIR`; the 37 and the player's own are there from the start, as before), and while the player is further off than that, every cartridge asleep at home is out of the physics world (`process_mode` disabled; `Cartridges._rest_the_library`): one that anything moves comes back at once, and all of them as the player comes near, put to sleep again (`settle`). With that the chair test passed every time alone and in its file's order, but under the full check's load it still failed now and then: the bays' boards are bodies too, and the throw is chaotic (the chair sometimes sits on a guest's head for a few seconds before it comes down, then lands on the floor as the test wants). So the test now waits 900 physics frames for the chair to come down instead of 300 (`tests/test_the_room.gd`, one number and a comment). The party pays nothing for the library. One effect for tools: `rave-hand` and `rave-slot` find a cartridge made from a song only once the player has been near the studio.

**What it costs** (`dev/rave.tscn --arg rave-measure`, hidden window, 1280 by 720, 400 guests, seed 3, 600 frames, one run each on this busy machine): standing in the studio facing the -X wall, 12.5 ms a frame with the library and 12.1 ms with no cartridges (`rave-cartridges=none`); 1219 against 1215 draw calls; physics 1.5 against 1.1 ms (207 sleeping bodies). Looking through the lo-fi bay with one playing: 11.4 ms, 413 draw calls, 56 labels lent. The frame is the crowd's; the library is under half a millisecond. The pool holds 207 cartridges at the start (203 and four empties), well under its cap of 600, so neither cap nor labels needed changing. Everything settles to sleep (`Cartridges.settle`) and stays put (the stocked-shelf test).

**Tests**: `tests/test_library_cartridges.gd` (hundreds, every genre and kind at least three, no two the same or named twice; a drum loop, a bass, keys and a lead of every genre poured together through the real `Music`, each whole, with its patch label, every knob and its length, and each heard playing); `tests/test_the_shelf.gd` rewritten for the bays (the lo-fi bay looked through with every board and every name in view, hover, take and put back, the player's own taken from YOURS, every bay giving up a cartridge that plays held overhead, the drum and bass bay looked through, a lead heard and taken); `test_slamming_cartridges.gd`'s stocked-shelf test checks every cartridge stands in its genre's bay.

**For tools.** `--arg rave-place=-4.6,0,15.75,90 --input 20:interact` looks through the lo-fi bay, the first on the -X wall. A bay's place depends on the counts, so tests ask `cartridges.library.bay_for("house")` (`middle()`, `out()`, `facing_yaw()`).

**Decisions the user might overturn.**

- Genre bays, kinds in order inside (above), slow genres on the -X wall and fast ones on the +X wall, the player's own nearest the window on the +X side.
- Kinds flow from board to board like books (a board can end the drums and start the bass) rather than a board per kind: a board per kind would need half as much wall again.
- What counts as a part: whole-section mutes make a cartridge of what plays (a kick-and-hats intro is its own drum cartridge); a part with fewer than four hits or two notes is left out; a part heard in several songs keeps the name it first had (full songs before loops before shipped songs).
- The Bop Pot's twenty named grooves were not made into cartridges (not asked; one more source for the script if wanted).
- The studio's furniture moved as above.

**Not verified.** Nobody has played it or heard the new cartridges: whether the bays read from across the studio, whether finding one by genre then colour is quick by hand, whether the sounds that come with a part out of its song (a pad that leaned on the song's reverb, a part written against a section's changes) still sound good alone or in another song, and whether the drum cartridges' tempos jumping between genres is fun. The sample test hears notes, not quality.

**Edits outside the territory.** `src/studio/studio.gd` (as above), `src/cartridges/cartridges.gd` (`library` instead of `shelf`, the crate's table, `labels.favour`, resting the library), `src/cartridges/cartridge_pool.gd` (a cartridge taken is back in the physics world), `src/cartridges/cartridge_labels.gd` (`favour`, the genres' names), `tests/test_the_cartridges.gd` (Lug labels), `tests/test_slamming_cartridges.gd` (the stocked-shelf test), `tests/test_the_room.gd` (the thrown chair's wait), and small edits to `CLAUDE.md` and `docs/roadmap.md`.

### H. Headphones in the studio, and saving a cartridge (today's playtest)

Starts when C (the stage's mixer) is merged. Territory: what is heard in the studio (`src/studio/studio_sound.gd`, the studio's song player and its clock), package I's sharing rules, the studio instruments' slots and WRITE.

The user's words: "We definetely need to rework what you hear in the studio, right now is not useful and it's annoying. I love the headphone idea, so basically when you take an instrument in the studio, you can hear the song in the party but pretty low, so when you play the instrument you hear what you are playing way over the song, which is great for coming with new parts, but also gives you this feeling that you are not really sure how it's going to land until you go to the stage".

- [x] At a studio instrument: the party's music (whatever the stage plays) low and clear, as on headphones, and the studio's own tracks loud over it, always on the party's bar. Walking about the studio: the party through the glass, muffled, as in the lobby. Only what is heard is rendered.
- [x] The studio is the player's workbench: its song is only what they are building, locked to the party's clock; loading a song from the list goes to the party only (a change to package I's "both rooms", proposed to the user with this package).
- [x] Saving a cartridge: a cartridge poured into a studio instrument, changed there, is saved with WRITE back onto that cartridge (the player's own) or as the player's own copy (a found one, named after it), without needing an empty from the crate each time; the crate still works.

#### As built by package H

*(Replaced by iteration 15's package S, on the user's word: the glass lets nothing through and the headphones are gone; a fader by the studio's door says how much of the party is heard in there, and the party's engine rests in the studio while that and the door are shut. See "As built by package S" in `docs/specs/19-real-instruments-easy-inputs.md`.)*

**What is heard where** (`StudioSound.hear`, its new `phones`):

| Where | The party's bus | The studio's bus |
|---|---|---|
| In the hall | full, clear | silent (the door lets it out as far as it is open, as before) |
| In the lobby | through its wall and door, as L1 built it | silent |
| Walking about the studio, the door shut | through the glass: 0.12 of full (-18 dB), low-passed at 200 Hz (`THROUGH_GLASS`, `GLASS_MUFFLED`, the lobby's numbers) | full |
| ... the door swinging open | louder and clearer as it opens and the nearer the door (the same rule as the lobby's door) | full |
| At any of the studio's instruments (keyboard, drum machine, laptop, Lug, Chord Bar, Crank, Bop Pot: `Studio.at_gear()`) | the headphones: 0.2 of full (-14 dB), clear (`HEADPHONES`), the door changing nothing | full |

The sofa and the shelf are not instruments: the party is behind the glass there. **Only what is heard is rendered**: the party is now heard everywhere, so its engine never rests while the game runs; the studio's rests out in the party with its door shut (`unheard`) and while its song is stopped and quiet (`rests_when_still`, now also counted while it rests, so a stopped studio does not wake to render silence as the player walks in). The party's `SongRest` path is still there for whatever rests it.

**The studio's song on the party's bar** (`SongPlayer.locked_to`, set to `Music` by the studio): while the party plays and its engine runs, the studio's engine follows the party's clock (iteration 5's `follow`), at the party's tempo, on its steps and bar lines; it is joined again every time the studio's engine wakes (a paused engine has to be), and plays alone while the party is stopped. The studio's own tempo is not heard while it follows; recording there counts steps at the party's tempo. A song of sections in the studio plays through its sections on the party's clock (it takes the party's song top, as A's followers do).

**The workbench.** The studio starts with the empty song, stopped, and never takes the party's song any more: N, the picker and the booth load into the party only (the line over the game says "NOW PLAYING ... IN THE PARTY", the list's header "LOADS INTO THE PARTY"). Package I's sharing (`SongPlayer.share`, `own`, `shares`) is still in `SongPlayer` but nothing in the game calls it; `Studio.plays_party_song` and the studio's retaking of the party's song are gone. The laptop's pill always says THE STUDIO'S OWN SONG. `main.music_at(point)` is the studio's song in the studio only while it plays, so a cartridge held up in a studio whose song is stopped plays with the party's (in its key, on its bar) instead of alone.

**Saving a cartridge** (`GearSlot.write`, the WRITE button). With an empty one in the slot, as before: written, then named on the computer keyboard. With a written one in the slot, WRITE saves what the instrument plays now of that cartridge's kind (its track's notes, length and every knob, as a capture), at once, with no name to type and the screen saying SAVED for a moment:

- **the player's own** (any author but `found`): onto itself, its file written again under its name;
- **a found one**: as a new cartridge of the player's, `"<its name>, mine"` (`GearSlot.MINE`; `", mine 2"` if that name is taken), written to `Cartridge.save_dir` like any of the player's, looking the player's (the OWN look); the cartridge in the slot holds the copy from then on, so the copy is what comes out of the slot, and it has no place on the shelf until H puts everything back (the found one's file is untouched and comes back on the shelf with H).

Not while what went in is still pouring (WRITE does nothing until it has landed). A pour into a studio whose engine rests because it is still now wakes it (`hand_over` stirs the player), so a cartridge slammed into a stopped studio lands at once, as A said it would. The crate of empties works as before; WRITE no longer writes only once.

**Decisions the user might overturn.**

- **How loud**: the headphones at -14 dB of the party, the glass at -18 dB and 200 Hz (the lobby's). Both are one constant in `StudioSound`.
- **Headphones at every studio instrument, the laptop included**; the sofa and the shelf hear the glass.
- **The studio follows the party's tempo** (its own tempo knob and tap tempo do nothing audible while the party plays); when the party is stopped it plays alone at its own.
- **Saving a found cartridge needs no name**: it is "..., mine" and can be renamed only by writing an empty one. Saving one's own overwrites it, with no undo.
- **WRITE saves whenever pressed**, changed or not.
- **The found cartridge's copy leaves the shelf's places** (no home) until H.
- **A cartridge held up in a stopped studio plays with the party**, not alone.

**Edits outside the territory.** `src/gear/instrument.gd` (`_push_write`: no naming after saving a written one), `src/core/controls.gd` and `src/ui/song_picker.gd` (words), `src/main.gd` (words), `tests/test_slamming_cartridges.gd` (the preview in the studio plays with the party while the studio is stopped; WRITE again saves), `tests/test_the_studio.gd` (the glass, an empty studio song, N into the party only), `tests/test_sections_in_the_game.gd` (the two tests of the studio sharing the party's sections replaced by one of the studio's own song of sections on the party's clock), `tests/test_one_song.gd` (package I's tests rewritten for the workbench), `tests/test_the_shelf.gd` (a cartridge hovered at the shelf while the studio is stopped plays with the party's song, under it), `tests/test_the_bop_pot.gd` (the party plays at the tempo the tests give the studio's song, which follows it), a new `tests/test_headphones.gd`; small edits to `CLAUDE.md` and a Status line in `docs/roadmap.md`.

**What nobody has verified.** Nobody has heard it: whether -14 dB under the headphones is "pretty low" and the studio's notes "way over" it, and whether the glass at -18 dB muffled is pleasant or annoying, are guesses checked only as bus levels. The studio following the party's clock is checked by counting steps (step for step for two seconds, at the party's tempo though the studio's song says 90) and on waking (within four steps); nobody has heard a part made in the studio land on the stage. The song factory's pressing sessions (package F's `play.py` and `make.py`), which loaded a song from the list into the studio, would now load it into the party: they are done, but would need the song loaded into the studio another way to be run again.

### J. The stage in two sides (replaces the mixer; the user's playtest)

Added 2026-11-27 from the user's playtest of C: "I find the 2 tracks per instrument in the mixer very confusing ... let's get rid of that, 1 cartridge slot per track. But I found the live instrument super useful and I found the instrument being a reference to the cartridge that you can live edit is also super cool." "The rack as is is basically an inconvinience, and extra step making the fun less fun. Cartridges should always go to an instrument. In the stage we have 2 sets of instruments, so on the left side we have one of each, in the right side we have one of each. In the center you have the the laptop." The loop: "1) start with a silent room 2) go to studio pick a cartridge and go to the stage 3) go to the right side and put in an instrument it start playing, because by default right side is playing and all tracks are unmuted and ready to play 4) you go back and forth from the studio and fill all instrument your section now have 4 tracks and you can use the laptop at any point to control tracks, S, M, F, track volume etc all from the DAW 5) use same or other cartridges to build the left side of the instruments, and at any point use the daw to switch sections with a manual fx in the middle". And: "some basic level changes to show very clearly what side is playing at that moment ... for now just higfhlighting with lighting or whategver"; "keep some extra instruments in each side tho, an extra drum machine and an extra keyboard, that's it for now"; the game starts silent, with the launcher able to start silent or with a song for showing people; full songs from the list play as demos.

- [x] The mixer device and the racks are gone from the stage. Each stage instrument has its cartridge slot again (one slot, one track); a cartridge slammed in plays from the next bar on that instrument's track, and the instrument shows it and can change its line live.
- [x] Two sides: left and right, each with a drum machine, a bass, keys and lead keyboard, an extra drum machine and an extra keyboard, each instrument its own track(s). Both sides play in time all along; one side is heard. The right side is heard by default.
- [x] SWITCH changes the side heard on the next bar line (from the laptop: package K gives it its DAW; until then a key at the laptop). The side heard is unmistakable: lit up (lights, floor, glow), the other dimmed.
- [x] Every track's level, mute, solo, filter and sends reachable for package K's DAW (the strips C built may be reused per instrument).
- [x] The game starts silent; `tools/launch.py` offers starting silent or with any song of the list. A song loaded from the list plays as a demo on one side.

#### As built by package J

The mixer (`src/gear/mixer/`, `MixerRacks`, the corner box's rack lines, `tests/test_the_mixer.gd`) is gone. The stand has two sides of six instruments with the laptop between them; every instrument has its slot again and its own track(s); both sides play in time all along and one is heard, switched on the next bar line, the side heard lit up and the other dimmed. The game starts silent. Checked through the real game (`tests/test_the_stage.gd`, six tests), four Rust tests of the sides (`audio/core/tests/sides.rs`), 22 renders compared byte for byte with the renderer from before, and screenshots; nobody has played or heard it.

**The layout** (`PartyRoom.RIGHT_PLACES`, `place(part, side)`; the right side is +X, on the right of whoever comes up from the studio, and the left is its mirror). Each side, out from the middle, in three columns at x 3.0, 5.8 and 8.6: in the front row (z -17.5) the drum machine, the keys keyboard and the second keyboard (SYNTH); in the back row (z -21) the bass keyboard, the lead keyboard and the second drum machine (DRUMS 2). The laptop stands at the top of the middle ramp where the mixer was (`LAPTOP_POSITION`, turned to the crowd like the instruments), the booth in the middle of the back row, the rack where it was at the back left. A metre or more between neighbours (gaps at x ±4.45 and ±7.2), the walkway between the rows and the side ramps as they were.

| Side | Instrument (the tools' name) | Tracks | Its strip (the DAW's id) |
|---|---|---|---|
| right | drum machine (`drums`) | `kick` ... `cymbal` (the first set: every song's) | `drums1` |
| | bass keyboard (`bass_keyboard`) | `bass` | `bass1` |
| | keys keyboard (`keyboard`) | `keys` | `keys1` |
| | lead keyboard (`lead_keyboard`) | `lead` | `lead1` |
| | second drum machine (`drums_3`) | `kick_3` ... `cymbal_3` | `drums3` |
| | second keyboard (`synth`) | `keys_3` | `keys3` |
| left | the same: `drums_2`, `bass_keyboard_2`, `keyboard_2`, `lead_keyboard_2`, `drums_4`, `synth_2` | the second set, and the fourth's drums and `keys_4` | `drums2`, `bass2`, `keys2`, `lead2`, `drums4`, `keys4` |

**The second keyboard** plays a track of its own (the third or fourth set's keys track, the electric piano to begin with) and takes **any synth cartridge**, bass, keys or lead: its sound comes with the cartridge. The other keyboards take their own part's.

**The tracks.** The engine has four sets of eleven tracks (44: `SETS` 4 in `params.rs`, a line a track; `kick_3`, `keys_4`...; `twin` is the same track in the next set, `side_of` the side: the first and third sets the right, the second and fourth the left). A track that never plays a note is not worked out (C's `Channel.pristine`), so every song plays and sounds as before: 22 renders (every song in `songs/`, `tests/data/`, a third of the factory's, a fill, a kit, the held effect, the laptop's slowdown, gate, crush, freeze and spin-back) are byte for byte the renderer's before this package. The bass and lead of the third and fourth sets have no instrument; they cost nothing. The masks that named tracks in 32 bits (a handover's tracks, the tracks busy, the lanes held, a live event's track) are 64 bits now.

**Both sides play, one is heard** (`side`, a played global, `["left", "right"]`, the right by default; `side_lands`, `["bar", "now"]`). The engine multiplies each track by its side's gain: 1 for the side heard, 0 for the other, crossing in 2 ms (96 samples) on the bar line, so a held chord does not click; at rest the side heard is multiplied by exactly 1. A change of `side` lands on the first bar line whose step the engine has not read (as a handover does), at once with `side_lands` "now" or while stopped; asked back before it lands it is called off. The side not heard keeps playing and is reported (its levels before the side), and its kick does not duck. The engine publishes the side heard (`get_state()["side"]`). `Music` zeroes the side not heard in `level`, `track_level` and `voices`' choice of loudest, so the room, the crowd's energy and the instruments' lights follow the side heard; `track_loudness(index)` is how loud any track plays, heard or not.

**Slots.** Each stage instrument's slot (`GearSlot`) pours into its own tracks on the next bar line (A's handover): a drum machine's into its set (`into_set`, new), a keyboard's into its track. The instrument shows it (its pads, keys and lights follow its track) and its line is changed live on it (REC does nothing: `live_only`; not written into the cartridge). On the stage (`Main._set_up_stage`): H leaves what is in the slots (`keeps`); taken out by hand a track goes quiet at once (`quiets`, new); a drum cartridge brings its tempo and swing only while no stage drum machine has a note or one on its way (`brings_time`, new; `Stage.drums_silent`), so the first drums set the party's time and later ones play at it. WRITE works as in the studio (it saves what the instrument plays now: a found cartridge as "..., mine").

**The switch and the lights.** For now SWITCH is **X on foot** (`Controls.SWITCH_SIDES`, in the sandbox's hints: "X  switch sides"; not in the studio), and `Music.switch_side()` for package K's laptop: the next bar line, again before it lands calls it off, `switch_side(true)` at once. `StageSides` (`room.sides`) lights each side: a warm spot over each of its instruments (6.5 heard, 0.6 dimmed), a frame and a glowing floor round its six places on the stand, and a wall of light high on the back wall behind it, a frame filled with upright bars in its colour (the right pink, the left cyan; it said LEFT or RIGHT until the user asked for "less text, more lights"); the side heard is lit up, the other dimmed to a glow; a switch on its way makes the coming side blink on the beat, and landing it flashes up. The corner box (`SongStatus`) says "RIGHT SIDE PLAYING   bar 2 of 4", "left side: 3 instruments      X  switch sides" (or "LEFT SIDE COMES IN ON THE NEXT BAR") and "right side: 4 instruments"; before anything plays, "RIGHT SIDE PLAYING   silent" and "the party waits for the first cartridge". A song of sections from the list shows its sections as before.

**What K can drive** (`Music`, the party's; `Stage` behind it, `Music.stage`):

```
Music.stage_tracks()          # 12 dictionaries, left side first: id ("drums1"), side (0 left, 1 right),
                              # kind (drums, bass, keys, lead, synth), name ("DRUMS", "DRUMS 2", "BASS",
                              # "KEYS", "LEAD", "SYNTH"), gear ("drums_3"), has_cartridge, cartridge
Music.set_stage_level(id, 0.8);  Music.stage_level(id)          # the fader, 0..1 (the gain is its square)
Music.set_stage_mute(id, true);  Music.stage_muted(id)
Music.set_stage_solo(id, true);  Music.stage_soloed(id)         # within its side
Music.set_stage_filter(id, -0.5)                                # -1 low-pass closed, 0 open, 1 high-pass
Music.set_stage_send(id, &"echo", 0.3)                          # &"echo" or &"space" (the reverb)
Music.stage_meter(id)                                           # 0..1 on -48 dB..0, heard or not
Music.side_heard()                                              # 0 left, 1 right, as heard
Music.switch_side(at_once = false);  Music.switch_waiting()
Music.hear_side(side)                                           # at once (a demo song: the right)
signal side_switched(side);  signal stage_changed()             # a cartridge in, out or poured; a strip
```

Mute and solo are kept in `Stage` and given to the strips' `_mute` (a strip is silent while muted or while another of its side is soloed). The strips are C's, now one for each part of each set: 16 of five parameters (`drums1_fader` ... `lead4_space`, `Song.strips()`), played, not saved, kept through a new song; `Main` puts them back to rest and the right side heard when it sets the stage up and when it leaves the tree. The track's own `level`, `mute` and sends are still there too (`Music.set_param(name, value, track)`).

**Silent start, and the launcher.** The party's first song is `SongPlayer.SILENT_SONG` (`songs/empty.json`, playing: the party waits for the first cartridge); `--song=res://...` on the command line starts it with that song instead. `tools/launch.py` has a line "The party starts": silence, or any song of the list (the shipped ones and the factory's but thrown ones, 28 today), and a preset "Show it off: Neon coast". `tools/launch.py --print` with the defaults prints `tools/play.sh`; with Neon coast chosen, `tools/play.sh --song=res://factory/categories/synthwave/songs/neon-coast/song.json`. A song loaded from the list (the picker, N, the booth) plays as a demo on the right side's tracks (the first set, as songs always did), which is heard at once; every stage cartridge is knocked out of its instrument (the song replaced what they played).

**The tools.** In `res://dev/rave.tscn`: `--arg rave-stage=demo` fills four instruments on the right and three on the left with found cartridges (`right`: the right's only), `--arg rave-switch=FRAME` switches the side heard, `--arg rave-view=sides|right|left`, and places `keys`, `drums`, `synth`, `lead`, `bass`, `drums_3`, `left_keys`, `left_drums`, `laptop` (behind it, at the top of the middle ramp). `--input 60:switch_sides` is X.

**Decisions the user might overturn.**

- **The right side is +X**, the right of someone coming from the studio; standing at the instruments facing the crowd it is on the player's left.
- **The layout**: drum machines nearest the laptop, keys and the second keyboard out along the front, bass, lead and the second drum machine behind.
- **The second keyboard takes any synth cartridge** and plays it on a keys track of its own.
- **Four sets of tracks in one engine** (44), not two engines: the laptop's effects, the sections and the master stay one engine's (C's reasons); the two unused synth tracks of the third and fourth sets cost nothing.
- **A 2 ms crossfade on the bar line** between the sides; the side not heard is silent, not quieter.
- **The side not heard does not light the room or its instruments** (they still show their steps); its meters (`stage_meter`) move.
- **X on foot is SWITCH until K**: no key at the laptop, which is K's.
- **Taken out, a stage track goes quiet at once**; a cartridge knocked out by another keeps playing until the new one lands.
- **The first drums set the time**: a drum cartridge brings its tempo and swing only while no stage drums play.
- **A song from the list knocks the stage's cartridges out** and is heard on the right at once.
- **The silent start plays the empty song** (the transport runs), so the first cartridge lands on a bar line, at the empty song's 100 BPM until drums bring theirs.

**Edits outside the territory.** `src/props/sandbox.gd` and `src/core/controls.gd` (the X key, as the lead asked); `src/music/track.gd` and `cartridge_slot.gd` (sides, the part of any set); `src/gear/keyboard/synth_keyboard.gd` and `drums/drum_machine.gd` (the slot's kinds and set; `slotted` no longer means live only); `dev/rave.gd`; tests changed for the layout and the four sets: `test_the_playground.gd` (twelve places, the run to the right side's keys), `test_the_room.gd` (the gap the walks go through), `test_the_laptop.gd` (the laptop at the centre), `test_slamming_cartridges.gd` (the stage's keyboards have slots), `test_music.gd` (the game boots silent), `test_song.gd`, `test_audio_engine.gd`; the engine's own tests for four sets and sides (`drums.rs`, `mixer.rs`, `offline.rs`, `songs.rs`, `params.rs`).

**What nobody has verified.** Nobody has played or heard it: whether the crossfade is clean by ear (2 ms; checked as the largest jump between samples), whether the two sides read from the floor through the fog and the crowd (from stills: the walls of light and the floors read; the dimmed side's instruments are dark), whether the dimmed spots are too dark to play the other side by, whether the corner box's lines are enough. Building on the left while a song of sections from the list plays fills only the section playing (A's handover lands into the section playing): a song of sections is a demo; building starts from silence or the Empty song. The walks in `CLAUDE.md` traced from `apron` before this package need retracing.

### K. The laptop as a DAW (after J)

The user: "In the center you have the the laptop. Where you can mix, use real time effects, mute or solo tracks, we can have an ableton kind of UI with different tabs or whatever ... and you can either focus and almost the full screen becomes this laptop screen with ableton vibe, and you use it like a DAW playing live but with a super simple UX ... and when you are for the section change you can do it right from the laptop. So you have 2 view modes, similar to now where the screen is small and the focus is in the party and you can apply fx and see the people go crazy in real time, or you can foxus in the screen and see the DAW good and use it for real."

- [x] The party's laptop at the stand's centre, two views: the glance (the party in view, the effects under the hands, as today) and the focus (the camera fills the view with the laptop's screen: a DAW, Ableton-like, simple), an in-world screen, not an overlay. *(The views are built; where the laptop stands is J's.)*
- [x] Per track (every instrument of both sides): level, mute, solo, filter, sends; the real-time effects; the side SWITCH with an effect into it; which side plays and what each track holds.

#### As built by package K

Built at the same time as J, against the interface J puts on `Music` (`stage_tracks`, `set_stage_level` ... `switch_side`, `side_switched`, `stage_changed`). Everything the laptop does to the stage goes through **`StageDesk`** (`laptop.desk`, `src/gear/laptop/stage_desk.gd`), which calls `Music` wherever it has the call (`Music.has_method`) and otherwise stands in: twelve tracks of its own (LEFT and RIGHT, each DRUMS, BASS, KEYS, LEAD, DRUMS 2, KEYS 2; the right heard), meters following the party's song, SWITCH landing on the bar line, and every call written down in `desk.calls`. The interface has no getters for a track's filter and sends: the desk shows what it last set (or `Music.stage_filter` / `stage_send`, if J adds them). Until J is merged the laptop's DAW works the stand-in; once J is in it works the stage with no change here.

**The two views** (`Laptop.daw`, `show_daw`). The glance is as before: over the player's head at the party, the effects under the hands, the screen small at the bottom. Tab, or a click anywhere on the screen (`screen`), moves the camera in, square on to the screen, until it fills 86 % of the picture (a little low, under the hints), the picture held steady; the hands wait either side of the screen and reach in to what is pressed. Tab, Esc or THE PARTY on the screen (`back`) goes back out; Esc at the glance leaves. The screen is now 16 by 9 (0.96 by 0.54 m, 1280 by 720 pixels), the lid longer to hold it; it is the in-world screen, a touchscreen of `ScreenSpot`s (`DawPage`), drawn by `LaptopScreen`. The song's box at the bottom left (`SongStatus`) hides while the DAW is shown; the DAW's header says the section and the bars left of it instead.

**On the screen** (`DawPage`):

| Where | What | Pointer | Keys (both views) |
|---|---|---|---|
| Top | tabs MIX and FX, the tempo heard and the beat, the effects held (or the section and bars left), THE PARTY | click | F the other tab, Tab |
| MIX | a strip for every track, the left side's six on the left, the side heard framed gold (HEARD), the other faint (NEXT, COMING IN blinking while a switch waits): the kind's colour, the name, the cartridge it holds (or EMPTY), a fader with a meter, M, S, FILTER (left a low-pass, right a high-pass), ECHO, SPACE | the fader: drag (up is louder) or the wheel (4 % a click); M and S: click; the knobs: drag or the wheel (8 % a click), Shift fine, a double click puts one back; a click anywhere on a strip chooses it (outlined) | left and right choose a strip, M mute it, S solo it, up and down its fader by 5 % |
| FX | the eleven effects as big pads in their colours, with their keys and how far each has taken over | held while pressed, the pointer slides from pad to pad | 1 to 9, 0, minus, as on the keys (a finger goes to the pad) |
| Right, always | the side HEARD, big; NEXT (or "LEFT ON THE NEXT BAR", blinking); SWITCH; AT ONCE; INTO THE SWITCH: NONE, GLITCH, ECHO, FILTER, GATE, LOWS, HIGHS, CRUSH | SWITCH to the other side on the next bar line (again: called off, in the stand-in), AT ONCE at once; a chip chooses the effect fired into the switch: held from the press until the side lands (at once: a beat of it) | Space SWITCH, Shift Space at once; holding an effect's number key and pressing Space works too |

Ids for tests and `tools/shot.sh`: `laptop/screen` (the glance), `tab:mix`, `tab:fx`, `back`, `strip:I`, `fader:I`, `mute:I`, `solo:I`, `filter:I`, `echo:I`, `space:I` (I from 0, in `stage_tracks()` order), `fx:EFFECT` (`fx:glitch`), `switch`, `switch_now`, `into:EFFECT` (`into:none`). The physical keys keep their ids (`glitch`...). Tests: `tests/test_the_laptop_daw.gd` (in and out, a fader dragged and wheeled, M and S, the filter through the middle and back, the sends, the keys, an effect held on the FX tab, SWITCH with GLITCH fired into it, Space), through the real game, reading the stage back through the desk and the stand-in's calls.

**Decisions the user might overturn.**

- **One picture on the screen in both views**: the glance shows the DAW small, not the old FX DECK picture; the effects held are in its header in their colours.
- **The keys work in both views** (Space, M, S, arrows, F), so a mute or a switch can be done while watching the party.
- **INTO THE SWITCH is a chip chosen beforehand, NONE by default**, holding the effect from the press to the landing; hold-an-effect-then-SWITCH by hand works as well.
- **Tab is the DAW**: the old Tab view down at the keys is gone.
- **The side's strips are drawn faint while not heard**, still worked as the heard ones.
- **Strips are numbered 0 to 11 for ids**, not by side and instrument.

**Not verified.** Nobody has played it; the real stage (J) has not been met: the DAW was tested on the stand-in only, so the first run with J may show a different order or naming of tracks, a different side for "left", or a SWITCH that does not call off on a second press. The screen is tinted by the party's light and grading in the focused view (readable, see the screenshots); whether a 16 by 9 lid still leaves enough of the crowd in view over the laptop at the stand's centre is J's placement to check.

**Edits outside the territory.** `src/main.gd` (the song's box hides while the DAW is shown: one line), `tests/test_the_laptop.gd` (Tab goes in to the screen), small edits to `CLAUDE.md` and a Status line in `docs/roadmap.md`.

### F0. The factory plans the full songs

Starts at once: research and writing only, no game code, no hidden games. Territory: `factory/categories/*/knowledge.md` (a section on structure) and a plan per song.

- [x] For each category, how songs in it are structured: the sections, their lengths, what changes between them (which parts drop out or come in, where the build-ups and drops are, how long an intro and an outro last, typical song lengths), in our own words, added to its `knowledge.md`.
- [x] For every song in the picker but Empty and Starter (the factory's eleven and the shipped genre songs), a plan in its folder (`structure.md`): the sections, in order, with lengths, what each changes, and the target length (2 to 8 minutes, as the genre wants). For the shipped songs, a folder in their category.

#### As built by package F0

Research and writing only: nothing in the game changed, no game was run, nothing was rendered or heard. Everything is under `factory/` (and this section, and a line in `docs/roadmap.md`).

**Where it is.**

- **Each category's `knowledge.md` has a section on song structure** (house and techno a Part 3): how long songs in the genre are and how they are counted, the usual sections with their lengths in bars and what each is, shapes that work (in bars and minutes at the genre's tempo), the moves between sections (layers in and out, filters, fills, builds, drops, breakdowns, switch-ups, the DJ's intros and outros in the club genres, throws and washes in dub), what the game can and cannot do of it after iteration 7, and **a FROM A LOOP version**: an exact recipe of mutes and effects only, in bars, for package B's one-press button (lo-fi 48 bars, boom bap 48, dub 40, house 72, techno 80, synthwave 72, drum and bass 112: two to two and a half minutes). The maturity lines say they changed. `studio-loops/` gained a short `knowledge.md` saying it builds on house and lo-fi.
- **Every song in the picker but Empty and Starter has a `structure.md`** in its folder: the factory's nine, the three studio loops, and a new folder for each of the seven shipped genre songs, `factory/categories/<category>/songs/<name>-full/` (`lofi-full`, `boom-bap-full`, `dub-full`, `house-full`, `techno-full`, `synthwave-full`, `drum-and-bass-full`), each with an `about.json` (`"title": "<Name>, full"`, `"verdict": "waiting"`, `"extends": "songs/<name>.json"`) and no `song.json`, so the game's list skips the folder until F writes the song. Each plan gives the loop as the sections find it (which tracks follow the chords and which are by hand), the arrangement as a table (each section's name, bars, where it starts in bars and time, what it is, *loop* or *new*), every section's mutes per track per bar and changes over time, the new material written out to press (progressions as laptop key presses, lines and basses as notes with steps and lengths, drum patterns as hits), why the structure suits the song, and what the game may lack for it.
- **How to read a plan** is in `factory/README.md` ("Full songs", "Reading a structure.md"), once for all of them.
- **What the plans need that iteration 7 may not give** is in each category's `walls.md`, under "Iteration 7", most important first, for package F to strike out what A and B did give.

**The songs, their targets, and how much is new.** New material counts notes and hits pressed into the song; "typed" is a progression typed or one named progression pressed on the laptop.

| Song | Category | Tempo | Target | Shape (sections) | New material |
|---|---|---|---|---|---|
| Late train | lofi | 76 | 52 bars, 2:44 | 8 | a B on SUNDAY MORNING (one press), a flute line (12), a ride (8) |
| Lo-fi starter, full | lofi | 78 | 56 bars, 2:52 | 8 | a bridge: TWO CUPS (one press), the Chord Bar, bass (14), tune (11) |
| Lo-fi loop | studio-loops | 80 | 48 bars, 2:24 | 7 | **none**: lo-fi's FROM A LOOP exactly |
| Lo-fi loop, with tape | studio-loops | 80 | 56 bars, 2:48 | 9 | a B on COFFEE RINGS (one press) and the pot's BUSY 2 (one press) |
| Crate dust | boom-bap | 90 | 76 bars, 3:23 | 8 | a hook: chords typed, bass (18), open hats (2) |
| Boom bap, full | boom-bap | 90 | 80 bars, 3:33 | 8 | a hook phrase (19), open hats (2); a bridge: chords typed, the Chord Bar, bass (14) |
| One drop | dub | 72 | 68 bars, 3:47 | 9 | the steppers' kick (8 a bar) |
| Dub, full | dub | 70 | 68 bars, 3:53 | 9 | a vocal line (18); a chorus: chords typed, the Chord Bar's skank, bass (24), phrase (10) |
| Back room piano | house | 123 | 184 bars, 5:59 | 10 | a breakdown: chords typed, piano and pad held (28); a roll (44); a crash |
| House, full | house | 124 | 192 bars, 6:12 | 8 | a breakdown: chords typed, stabs (32 presses), bass (4); a roll (44) |
| House loop | studio-loops | 124 | 160 bars, 5:10 | 10 | a breakdown on UP ALL NIGHT (one press); a roll (44); a crash |
| Third shift | techno | 130 | 216 bars, 6:39 | 8 | the peak's drone (2 notes); the rest is sweeps |
| Squelch | techno | 133 | 192 bars, 5:46 | 7 | a roll (44); a second acid line (25) |
| Techno, full | techno | 132 | 224 bars, 6:47 | 9 | the break's stabs on Eb and F (15 presses); a roll (44) |
| Neon coast | synthwave | 104 | 120 bars, 4:37 | 10 | a verse bass (8); a pre-chorus: chords typed, bass (8), snare climb (8); a bridge: chords typed, bass (8) |
| Synthwave, full | synthwave | 110 | 112 bars, 4:04 | 8 | a rock-beat verse (8 taps); a break: chords typed, the Chord Bar's pad, the Crank's arp, bass (8) |
| Night bus, 174 | drum-and-bass | 174 | 224 bars, 5:09 | 8 | a switch-up bass (16); a breakdown: chords typed; a roll (44); a crash |
| Pot jungle, 170 | drum-and-bass | 170 | 208 bars, 4:54 | 8 | an edit: the pot's BUSY 5 (one press); a breakdown: chords typed; a roll on the clap (44) |
| Drum and bass, full | drum-and-bass | 174 | 224 bars, 5:09 | 8 | a breakdown: chords typed, the Chord Bar's pad, bass (4); a roll (44); half time (14) |

**The most new material**: Dub, full (a vocal line and a whole chorus on new chords: about 50 notes and the Chord Bar), Back room piano and House, full (their breakdowns by hand, piano and pad or stabs and bass, and a roll each), Neon coast (three new sections: a verse, a pre-chorus and a bridge, each with its bass) and Boom bap, full (a hook phrase and a bridge). **The least**: the lo-fi loop (none), One drop (one kick pattern), Third shift (two drone notes), the tape take (two presses). Songs made on the easy instruments (the studio loops, Pot jungle, half of Late train, Night bus and Neon coast) get new chords for a section in one press, because their parts follow; every shipped song's parts are by hand and have **no progression in the file**, so each shipped plan starts by typing its loop's chords on the laptop (step 0).

**Decisions the user might overturn.**

- **The lengths**: lo-fi 2:24 to 2:52, boom bap 3:23 to 3:33, dub 3:47 to 3:53, synthwave 4:04 to 4:37, drum and bass 4:54 to 5:09, house 5:10 to 6:12, techno 5:46 to 6:47. The club genres keep the DJ's 32 bars at each end (house's classic and deep shapes come in over 16 and go out over 24 or 32); nothing is 8 minutes.
- **One plan is mutes and effects only on purpose** (the lo-fi loop: the user's first way, and the button's), and every other has a section or more of new material (the second way), most of them one or two new sections rather than four or five; Neon coast is the one in full pop form.
- **The shipped songs' full versions are new factory folders called "<Name>, full"** beside the shipped loops, which stay; whether the full one replaces the loop in `songs/` is package F's and the lead's call.
- **No STOP at the end of a song** (it would hold the song's own time still): the lo-fi endings wind down with SLOW. **No rewind written** (the spin-back starts a song from the top).
- **Fills and crashes are moved to the ends and tops of blocks** by muting their tracks in the other bars, where they have a track of their own; Back room piano keeps its turnaround every four bars.
- **Where a plan needs a section to reach a track's knob or the master** (the keys' cutoff, a track's echo send at a beat, `echo_feedback`, the tape's wow), it gives the laptop-effect stand-in beside it.

**Not verified.** Nothing has been pressed, rendered or heard; the notes were checked against the chords on paper only; the sweeps' values (LOWS 0.7, HIGHS 0.5) are guesses to be judged by render. Every plan assumes package A's sections as the spec describes them (patterns of up to four bars repeated, mutes per track per bar, changes at bar and beat positions, a progression per section, instruments writing the section they are on) and none of A's details.

### F. The factory makes them full

Starts when B is merged (it presses the ARRANGE page). Territory: the factory's folders, its listening batches, the shipped genre songs if they become full songs.

- [x] Every song in the picker but Empty and Starter made into a full song by pressing the instruments and the laptop, from its plan: new sections with their own patterns and chords where the plan says, mutes and effects for the rest. The loop version kept.
- [x] Rendered whole and on the listening page; each song's walls added to its category.
- [x] In the game's list, each song plays as the full song.

#### As built by package F: lo-fi, boom bap, dub and the studio loops

Nine songs made full by pressing, in the real game, from their loops (2026-11-28; branch of the lo-fi, boom bap and dub agent): Late train (52 bars, 2:44), Lo-fi starter full (56, 2:52), the lo-fi loop (48, 2:24, FROM A LOOP alone), the lo-fi loop with tape (57, 2:51), Crate dust (76, 3:23), Boom bap full (80, 3:33), One drop (68 game bars, 3:47), Dub full (68, 3:53) and the house loop (160, 5:10). Each is `song.json` in its factory folder, so the game's list plays the full song (the factory's loops are kept beside as `loop.json`; the shipped loops stay in `songs/`), with its session (`full_session.py`, every press with the recipe in words), its presses as data (`presses.json`), and "As pressed" at the end of its `structure.md` (what changed from F0's plan and why, the numbers, a verdict); `about.json` has `"verdict": "waiting"` and the length. A session loads the loop from the song list (the key left of 1), takes the shared song as the studio's own with the laptop's PLAY, types a shipped song's chords on the loop first, makes every section as a COPY of the untouched loop (named, sized), repeats by AGAIN and `]`, then mutes and lanes each, and writes the new material section by section with the block chosen: a section's chords on the chords page, an instrument's red button for that section's bass, keys or lead (the Lug's, the Chord Bar's, the Crank's: each takes its own track of the section shown, nothing else), then the Chord Bar, the keyboard or the drum machine; the Bop Pot's BUSY lands in the section chosen. 26 to 388 presses a song, 7 to 57 seconds, played by `auditions/2026-11-28-full-lofi-boombap-dub/play.py` (`chords.tscn`, hidden, real time), which keeps a model of the page so that nothing is tapped that the page does not show. Rendered whole, every song is within a dB of its loop to the ear (-27.1 to -28.8 dBA), peaks 0.76 to 0.94 (One drop's steppers over its sub). Batch `2026-11-28-full-lofi-boombap-dub` (rendered, `--check` passing). What the page could not do is the categories' `walls.md` (studio loops have one now), most important first: the five lanes are all a section can be given from the studio (no tape, reverb or echo feedback, no track's knob: dub's desk and lo-fi's record are stand-ins: the ECHO held for a wash, LOWS for a warp); no SLOW or FREEZE in a section; a hand-written part is written again for each new section; the studio cannot open a song file, and the list reads only `song.json`, so a kept full song takes its loop off the list (the runner puts it back while a session runs). Awkward on the page: a track has a row only once it has notes (write, then mute); a copy carries its section's mutes and lanes (copy the untouched loop first); LOWS and HIGHS have one depth; a long name is cut on a narrow block; a scripted wheel cannot be fine (lengths in fours). Nobody has heard any of it.

#### As built by package F

**Synthwave and drum and bass** (one genre agent; the batch `auditions/2026-11-28-full-synthwave-dnb/`). Five full songs, each pressed from its loop in the studio in two sittings by `auditions/2026-11-28-full-synthwave-dnb/make.py --play NAME` (the sittings are `full_session.py` in each song's folder, on helpers in the batch's `presses.py`): a sitting loads the song from the game's list of songs (the key left of 1, the pointer, Enter: the loop the first time, then what the sitting before saved, kept in the folder as the song), presses, and ends with `chords-save`. The first sitting builds the song: FROM A LOOP for the genre's skeleton, then COPY, AGAIN, LATER, REMOVE, names and lengths on the ARRANGE page, chords typed on the chords page for a section, and the new material on the instruments while that section is chosen (bass lines by steps on the studio keyboard after CLEAR, drum hits and four-bar rolls on the drum machine, the Chord Bar's HOLD on cleared keys, the Crank turned with REC under LOOP IT, the Bop Pot's BUSY 5). The second reads the grid as the first left it and drags the mutes along the rows, draws the lanes, and taps away rows of empty tracks left by FROM A LOOP. **Neon coast** (the boot song) is 120 bars, 4:37: INTRO, VERSE (the bass in half notes, the arp and the gated clap from bar 9), PRE (Dm F G G, a snare climb, a HIGHS riser), CHORUS (the loop), VERSE 2, PRE, CHORUS, BRIDGE (F G Em Am, the drums out and back in two steps), CHORUS 2 (four on the floor), OUTRO. **Synthwave, full** 112 bars, 4:04 (rock-beat verses with a held bass, a break on Gm Bb F C with the Chord Bar's pad, the Crank's arp and a new bass). **Night bus, 174** 224 bars, 5:09 (the DJ's 32-bar intro and outro, a crash, a switch-up reese line, a breakdown on Ebmaj7 Dm7 Cm7, a build with a roll). **Pot jungle, 170** 208 bars, 4:54 (an edit on the pot's Funky drummer, a breakdown on Fmaj7 G Em7 Am that the sub, pad and lead follow, a roll on the clap). **Drum and bass, full** 224 bars, 5:09 (a 48-bar first drop, a breakdown on Bbm Db Eb Fm with the Chord Bar's ninths and a held bass, a build, sixteen bars of half time). Each folder keeps its loop (`loop.json` for the factory's three; the shipped two stay in `songs/`), `presses.json`, `about.json` waiting with its length, `notes.md` and the plan with where the song differs from it. Rendered whole: every section starts where planned, peaks 0.81 to 0.93, -27.4 to -28.2 dBA over the whole song. Two rounds changed by ear: Neon coast's bridge (LOWS held hid its new chords) and Synthwave, full's verses (the pump all through made two and a half minutes of one density; the genre's held verse bass fixed it). The walls, most important first: a bug, a section made shorter keeps its mutes past its new end, `Song` saves them and the renderer refuses the file (the game's reader drops them with a warning; the kept songs are clean because each second sitting loaded the first's file back); no tune in synthwave (sounds belong to the song, so no section can give the lead a voice), the lanes' one depth each (LOWS held over a breakdown is near silence), the Bop Pot's STYLE putting its kit on the whole song again, the Chord Bar writing only on empty keys and the Crank dressing an empty lead in its own sound, no silent last beat and no rewind for drum and bass; all in `factory/categories/synthwave/walls.md` and `drum-and-bass/walls.md`. Nobody has heard them. One edit outside the two categories and the batch: the validation batch's `make.py` (`auditions/2026-11-27-factory-synthwave-dnb/`) now reads and writes the loops as `loop.json` and `loop-presses.json`.

#### As built by package F

**House and techno** (one of the genre agents). Back room piano (184 bars, 5:59), House, full (192, 6:12), Third shift (216, 6:39), Squelch (192, 5:46) and Techno, full (224, 6:47) were each pressed in the studio in one hidden run of under a minute (400 to 670 presses): the loop loaded off the game's list, stopped at the laptop, copied once per section on the ARRANGE page, each block named and lengthened, the new material written on the instruments with its block chosen (Back room piano's and House, full's breaks on new chords, a snare roll in every build, crashes, Back room piano's drop snare, Third shift's peak drone and stabs, Techno, full's break stabs and peak toms, Squelch's second acid voice and ACID 2's line), then the mutes and the lanes block by block, and the song saved with `chords-save`. The sessions, the player, the batch's maker, a per-section loudness meter and the picture-taker are in `auditions/2026-11-28-full-house-techno/` (`sessions.py`, `studio.py` with the ARRANGE page's helpers, `play.py`, `make.py`, `loudness.py`, `pictures.py`). Each folder keeps the full song as `song.json` (the game's list plays it), the factory loops as `loop.json` (with their old presses as `loop.presses.json`), every press in `presses.json`, `about.json` waiting with its length, and an "As made" section at the end of its `structure.md` for what changed from the plan. Rendered whole and measured by section: drops at -12.5 to -13.8 LUFS, breaks at -19 to -23, builds at -18, peaks under 0.9. The plans moved a track's knobs (the acid line's cutoff above all): the page's five lanes are all on the whole mix, so that movement came from the whole-mix filter where the kick is out, a second voice, new notes, the gate and throws instead (walls, package F, in both categories, with the empty one-bar synth track that LENGTH lengthens for all three and the red button that empties all three). Nobody has heard them; the user rates them on the page.

## As built by package A

A song is now sections played in order, in the model, the file, the engine and `Music`; nothing in the room shows it yet (that is B's and C's). Nobody has heard a section change, a mute on a bar or a sweep: checked by tests (to the sample in Rust, through the real game in Godot) and by a render's numbers and pictures.

### The model

- **`Song`** has `sections` (one to 16 `Section`s), `arrangement` (the sections in the order they play, by index, a section as often as wanted, up to 128 entries) and `section`, the section the song is on: the one heard while it plays, the one chosen while it is stopped. `song.tracks` keep the song's **sound** (`patch`, `params`: the same in every section) and show the **patterns of that section**: `song.tracks[i].notes`, `length`, `chord_part`, `put`, `remove`... are that section's. So every instrument works as it did and edits the section it is on, untouched. `song.progression` is that section's chords. Setting `song.section` on a song that is not playing only shows another section; on the running song `Music` does it (below).
- **`Section`**: `name` (in capitals, each its own: a second DROP is "DROP 2"; a short list in `Section.NAMES`), `bars` (how long it plays, 1 to 64; 0 is "as long as its loop"), `patterns` (a `TrackPattern` per track: notes, a length of up to four bars, a chord part), `progression`, `mutes` (a bit per bar per track: `is_muted`, `set_muted`) and `changes` (`Section.Change`: a parameter of the song, or with `track` of a track, set at `bar` or swept from `from` to `to` over `bars` bars; `Section.set_at(...)` and `Section.sweep(...)` make them). Bars count from 0 at the section's top and may be fractions: 7.75 is the last beat of the eighth bar.
- **The loop of a section** is its longest pattern (at most four bars), and it repeats over the section's bars; each track loops its own length inside the loop, as in a song of one loop. `Music.step` and `Music.bar` stay the step and bar of that loop, so the instruments' playheads and pages are right in an eight-bar section of four-bar patterns; where the song is in the section is `Music.section_step` and `section_bar`.
- **A song of one loop** is one section called LOOP, as long as its loop, with no mutes or changes, played once and round (`song.is_plain()`). It is written exactly as before (format 1) and the engine plays it exactly as before (it is given no arrangement): every song in `songs/`, `tests/data/` and the factory renders byte for byte as it did before this package (compared, md5 of every render, with fills, presses and the held effect). Renaming its section, giving it bars, a mute or a change, or a second section makes it a song of sections (format 2).
- **Changes over time** hold their parameter at their value from where they start (sweeping first, along the knob's travel: a frequency evenly in octaves) to the end of the section, over whatever the song has; then it goes back to the song's own value. Any parameter of the song or of a track can change, the laptop's effects included (`throw`, `gate`, `crush`, `lows`, `highs`, `freeze`, `rewind`, `fill`, `fx`, `cutoff`...), but the four that move the clock or are not a sound (`tempo`, `length`, `slow`, `stop`: `Section.FIXED`) and a track's `mute` (its mutes are bars). The world follows them by itself: the master filter's fog and blur follow a sweep (`Music.filter_open` is the filter as applied), and `Music.deck(name)` reports an effect a section holds.
- **A mute on a bar** is the track's mute from the sample of the bar line, and no note of it that starts in the bar plays (so a muted kick has no click on the downbeat); what still rings fades out in 10 ms, as the mute button. Back from a muted bar with nothing ringing, the track is at full at once, so the downbeat keeps its edge (tested: the first kick back is as loud as the first of the song within 1 %). A track's own `mute` and solo work as before, on top.
- **Notes held over the end of an entry** end on its bar line, as a part handed over does (a pad held across a loop point inside a section rings on, as before).

### The file: format 2

A song of one loop is written as format 1, as it always was. A song of sections:

```json
{
  "format": 2,
  "name": "House, arranged",
  "tempo": 124, "swing": 0,
  "key": {"root": 9, "scale": "minor"},
  "params": {"reverb_level": 0.6},
  "tracks": [{"id": "kick", "patch": "Club kick", "params": {"level": 0.9}}],
  "sections": [
    {
      "name": "BUILD",
      "bars": 4,
      "length": 16,
      "progression": [5, 3],
      "tracks": [
        {"id": "kick", "notes": [[0, 60, 120, 1], [4, 60, 120, 1]]},
        {"id": "keys", "length": 64, "part": {...}, "notes": [...]}
      ],
      "mutes": {"kick": [3]},
      "changes": [
        {"param": "highs", "from": 0, "to": 1, "bar": 0, "bars": 4},
        {"param": "throw", "value": 1, "bar": 3.75},
        {"track": "keys", "param": "cutoff", "from": 600, "to": 8000, "bar": 0, "bars": 4}
      ]
    }
  ],
  "arrangement": ["INTRO", "VERSE", "BUILD", "DROP", "BUILD", "DROP", "OUTRO"]
}
```

The top-level tracks have the sound only; a section's tracks have patterns only (`length`, `part`, `notes`, as in format 1). A section's `length` is what its tracks are long unless they say (the game writes its loop's length there); `bars` left out is "as long as its loop"; `progression` left out is one bar of chord 1. The arrangement names sections (or numbers them from 0); left out, each plays once in order. A change has a `value`, or sweeps `from` `to` over `bars`. The game's reader puts mistakes right with a warning; the renderer's (`audio/core/src/song.rs`) refuses them, with where. `tests/data/song_of_sections.json` is a whole example (the house loop rearranged by mutes and changes, with a build of its own: 48 bars, 1:33), written by the game. Format 1's own `"sections"` (the renderer's parts changed on bar lines, the rack's output) are still read by the renderer as before; the game ignores them, as it did.

### Playing it: inside the engine, not handed over

The engine holds every section's patterns (16 sections × 11 tracks × 64 steps × 6 notes, about 540 KB per engine, on the heap) and the arrangement, and works out from its own step count, on every step it reads, which entry it is in, its section and how far into it: so every boundary is on the exact sample of its bar line, a step ahead as notes always are, and a section's notes, lengths and mutes come in together. Why not hand sections over as the rack does:

1. The changes over time have to be in the engine anyway: done from the game they would step by frames (60 a second, 93 ms headless) and depend on how busy the machine is. With the arrangement in the engine too, one mapping from a step count to a place in the song gives the boundaries, the mutes, the changes, jumps, holding a section, the end, skipping ahead while nobody listens (package I), the renderer and following another engine; with handovers, each of those needs the game to act in time.
2. A handover waits for the game to queue the next section a bar ahead (and for a resting engine, which renders nothing, to wake), one at a time per track; an edit made between its bar line and the game hearing it is lost; and it brings every parameter of a track, so a knob turned in the last bar of a section would snap back on the bar line. None of that happens here: an edit goes into its section's own storage, heard when that section plays.
3. Cost, measured on the renderer (`--no-stats`, same 48 bars at 124): the house loop as one 48-bar section plays byte for byte as the loop and costs the same (2.33 to 2.56 s for 93 s of audio, against 2.34 to 2.53 s for the loop: about 2.6 % of a core either way); three sweeps running the whole time (the master filter, the keys' filter, highs only) cost about 5 % of that more (2.50 to 2.67 s). Cost did not decide it: iteration 5's package A measured a handover as costing nothing measurable either.

Changes over time and mutes are worked out on the transport's own samples: at every bar line, at the start and end of every change, at every entry, and every 64 samples (about 1.3 ms) while something sweeps; what they hold is laid over the controls' values ("the overlay") and every parameter glides there over the 10 ms every knob glides. The instants are counted in samples, so the output does not depend on how it is chopped into blocks (tested, with sweeps, sets, mutes and a tempo of 123, against blocks of 1 to 4096 frames). When the transport starts, what the first section holds is there from its first sample, not glided to. The arrangement and each section's changes are copied by the engine under a sequence number when they change (it never plays half an edit); nothing allocates on the audio thread (tested, with jumps, holds, the end, arrangements changed while playing and a handover into a section).

At the end the song goes round from its top, or with `Music.goes_round` off it plays nothing more (what rings rings on), the engine says so, and `Music` emits `song_ended` and stops the loop unless something loaded another song meanwhile. A song of one loop always goes round. A jump lands on the next bar line of the section playing, or "at once" on the next step at the same place in the bar (the beat goes on); asked for while stopped, it is where the song starts. `Music.holds_section` makes the entry playing go round by itself (for working on one, or holding one at a party).

### `Music`, for B, C and F

Where the song is, as heard (all ordinary values on `Music` and on the studio's player, read every frame):

| | |
|---|---|
| `song.section`, `section_name()` | the section it is on (heard, or chosen while stopped), and its name |
| `entry` | which entry of `song.arrangement` it is playing |
| `section_step`, `section_bar` | how far into the entry, in steps and bars |
| `section_bars()` | how many bars the section plays for |
| `song_place`, `song_bar` | how far from the song's top, in steps and bars |
| `song_bars()`, `song_seconds()` | how long the song is from its top to its end, at its tempo |
| `ended` | it played to its end and stopped there |
| `step`, `bar`, `chord_bar()`, `chord()` | as before: the step and bar of the section's loop, the section's chord heard |

Signals: `section_started(entry, section)` when an entry is heard starting (or one is chosen while stopped); `song_ended`. Neither is an edit: the song's `revision` does not move (so the studio does not take the party's song again at every section), but `chords_changed` and `song_changed` are emitted when the section shown changes, so whatever shows notes or chords redraws.

```gdscript
# Where the song is, for a screen: "DROP  bar 3 of 8  (bar 21 of 48, 1:33)".
var line: String = "%s  bar %d of %d  (bar %d of %d, %d:%02d)" % [
	Music.section_name(), Music.section_bar + 1, Music.section_bars(),
	Music.song_bar + 1, Music.song_bars(),
	int(Music.song_seconds()) / 60, int(Music.song_seconds()) % 60]

# Jump to the drop on the next bar line, or at once; hold it; let it go.
Music.jump_to(Music.song.entry_of(Music.song.index_of_section("DROP")))
Music.jump_to(3, true)
Music.holds_section = true
Music.holds_section = false

# A song that stops at its end instead of going round (nothing in the game
# turns it off today):
Music.goes_round = false
Music.song_ended.connect(func() -> void: Music.load_song(SongList.song_of(list.next_after(Music.song))))
```

Building and changing the running song (each tells the engine, emits `song_changed`, and makes a shared song the studio's own):

```gdscript
# A copy of section 0 as an eight-bar BUILD after it: a filter sweep over its
# eight bars, the keys down on its second half, the kick muted on its last
# bar, an echo throw on the last beat.
var build: int = Music.add_section("BUILD", 8, 0)        # name, bars, copy of, (at entry)
Music.set_changes(build, [
	Section.sweep("cutoff", 300.0, 18000.0, 0.0, 8.0),
	Section.set_at("throw", 1.0, 7.75),
	Section.set_at("level", 0.2, 4.0, Music.song.track_index(&"keys")),
])
Music.set_bar_mute(build, Music.song.track_index(&"kick"), 7, true)
Music.set_section_bars(build, 8)
Music.rename_section(build, "RISE")           # returns the name it got
Music.set_arrangement(PackedInt32Array([0, build, 0]))
Music.remove_section(build)                   # and its entries; later ones move down
# While stopped, show a section to the instruments, which then edit it:
Music.choose_section(build)                   # false while playing
```

Editing is as before, into the section shown: `put_note`, `remove_note`, `set_length` and `set_track_length`, `clear_tracks` (the red buttons wipe the section's tracks, not the song's), `set_part` and `set_progression` (the section's chords; its parts follow them). The sound is the song's: `set_param` on a track, `apply_patch`, `apply_kit` change every section. `set_key` writes every section's parts again. A note being recorded at the end of a section goes into that section, not the next. A song being built in code before `Music.load_song` uses `Song`'s own: `song.add_section(name, bars, copy_of)`, `song.section = i` to fill its patterns with `song.tracks[...].put(...)`, `song.sections[i].set_muted(...)`, `song.sections[i].changes.append(Section.sweep(...))`, `song.arrangement = PackedInt32Array([...])` (see `_three()` in `tests/test_song_sections.gd`).

### Building one without the laptop (for B, C and F until the ARRANGE page)

Write a format-2 file by hand (or copy `tests/data/song_of_sections.json`, made from `songs/house.json`), hear it with `tools/render.sh --song FILE` (it prints the sections and when each starts, renders from the top to the end, and the numbers for each track), and play it in the game with `tools/shot.sh --realtime --arg rave-song=res://FILE res://dev/rave.tscn`, `--arg rave-jump=FRAME:ENTRY[:now]` to jump and `--arg rave-ends` for a song that ends.

### Following the song's clock (a cartridge on a channel of its own)

A song player that follows `Music` with a loop of its own (`player.follow(Music)`, `Music.lead(stream)`, as the cartridge preview does, and as the stage's mixer channels will) keeps looping from where the party's transport started (or from a restart handover), through section changes, jumps and holds, and through the song going round: it stays on the same bar lines, since a jump at once keeps the place in the bar and one on the next bar line lands on one (tested: a one-bar loop following a song that jumps at once and on a bar line hits every bar line exactly). At the song's end the song plays nothing more and the follower plays on until `Music` stops the loop (once the end is heard, unless something loaded another song first); the next song starting is a new run, which the follower joins from its own top on the new song's first step, at its tempo. One thing breaks the bar lines: a section that is not whole bars long (`bars` 0 with a loop of, say, 12 steps) moves the song's bar lines off the transport's. A follower that plays a song of sections itself (the studio taking the party's song up in step) takes the leader's song top and is at the same entry and place.

### A pour over a song of sections

`Music.hand_over` (a cartridge into an instrument, the rack) lands into the section playing on its bar line, or the section shown if it lands at once while stopped: that section's patterns of those tracks are replaced, and their sound, which is the song's, everywhere; the other sections keep theirs (tested). `handed_over` and `song` follow as before. The rack's sections are still a song of one loop and play as before. A track held by something live across sections (a cartridge riding over the arrangement) was asked for and then set aside by the user's new direction (cartridges on a mixer on the stage, playing on top as followers): it is not built.

### The two rooms

The studio sharing the party's song follows its sections as it follows its place (the section heard is not an edit, the song stays the party's: tested); its first change makes the song its own where it is, its engine joining the party's at the same entry and place, then playing on alone (tested: in step to within two steps, on into its own next section and round). A room nobody hears rests and keeps its song's place by the clock as data (package I); for a song of sections it moves on through the arrangement by the clock (`SongRest` with `Music._rest_step`), round or to the end as told. A jump asked of a resting player is taken by its engine only when it wakes.

### Decisions the user might overturn

1. Sounds belong to the song, not to a section: a knob turned in the verse changes the drop too, and a section changes a sound only by its changes over time.
2. A change holds until its section ends, then lets go; and while it holds a parameter it wins over that knob (the knob changes the song's value, heard once the section lets go).
3. A mute on a bar is the mute button for that bar, and stops the bar's notes starting.
4. Notes held over from one entry end on the next's bar line.
5. Starting plays from the top (or where a jump asked for while stopped), not from the section chosen for editing.
6. "At once" keeps the place in the bar; there is no "at once from its top".
7. At its end a song that does not go round stops the loop, unless something loads another song in `song_ended`. Both rooms go round until C sets the party's `goes_round` off.
8. Format 2 only for a song with structure; a song of one section that is renamed becomes one.
9. The engine's limits: 16 sections, 128 entries, 64 bars a section, 64 changes a section; patterns are still four bars at most.

### What could not be verified

Nobody has heard any of it. The section boundaries, mutes and sweeps are exact by Rust tests and look right in the demo's spectrogram (`tools/render.sh --song tests/data/song_of_sections.json`: the intro's filter opening with the kick joining on bar 5, the build's highs-only sweep and gate, the break without drums, the outro closing). A follower that itself plays a song of sections may be a step out for a moment if its leader jumps while it joins (only the studio taking the party's song up does that, for a moment). A resting player does not follow a jump until it wakes.

### Edits outside the territory

`dev/rave.gd` (three options: `rave-song`, `rave-jump`, `rave-ends`), two existing tests (`tests/test_song.gd` and the Rust `handover.rs`/`song.rs` tests now use format 3 as the unknown one, and a landing's new `section`), two new test files (`tests/test_song_sections.gd`, `tests/test_sections_in_the_game.gd`) and the fixture `tests/data/song_of_sections.json`, and small edits to `CLAUDE.md` and `docs/roadmap.md`. The engine's API grew (sections' notes and lengths, the arrangement, bars, mutes, changes, ends, holds, jumps, a handover's section, `get_state()`'s `entry`, `section`, `section_step`, `place`, `ended`); the old calls are about section 0 and unchanged.
