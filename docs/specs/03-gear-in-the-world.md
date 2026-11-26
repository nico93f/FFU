# Iteration 3: gear in the world

## Goal

Songs are written on instruments that stand in the room. The player walks up to a piece of hardware, focuses on it, and uses it for real: presses its pads, turns its knobs, plays its keys. This iteration builds the first two:

- a **drum machine** on a table: "the sickest most badass fantasy drum pattern gear that any drummer, producer, DJ, beat maker would love to use"
- a **synth keyboard** a few steps away, for the keys, the lead and the bass

## Why

The user saw iteration 2's groovebox and said: "it looks like a desktop app basically using the full screen. I wanted something that feels like hardware inside the game. That the player character can basically use for real by interacting with it. Or give me the impression that's the case, not by overlaying a desktop app. Something that feels more like an object in the world you can interact with. So you can go to a table and you have that for drums. Then you walk a few steps the other way and you have a synth keyboard to use to make the lead or the keys. Basically objects in the real world and you focus on them and use them a bit."

One panel that has to hold everything becomes an app. A device that does one job can be small and clear enough to be a thing on a table. So the split into separate instruments is the design, not decoration.

Their references for the feel, as photographs: a Polyend Play+ and a Roland Fantom 06. The files are outside the repository (product photos are not ours to commit): `/home/n/.claude/uploads/6a872dea-091e-401f-b0af-81f24ed79dbe/0257661f-image.jpg` and `/home/n/.claude/uploads/6a872dea-091e-401f-b0af-81f24ed79dbe/d9af3ae1-image.jpg`. Read them if they are still there. In words:

- **Play+:** a black slab. Top left, a small screen with a few buttons around it. Beside it a block of 15 knobs in three rows, each labelled with two functions. On the right, six large square function buttons (fill, patterns, save, copy, view, shift). Below, filling the lower two thirds, a grid of square backlit pads: 8 rows of 16 steps, each row a track in its own colour, the playing column lit red, plus four extra columns of function pads (mute, solo, variation, select).
- **Fantom 06:** a 61-key keyboard. Above the keys, left to right: two wheels, eight knobs over eight sliders, a colour screen with six encoders under it and a large dial, a synth section (cutoff and resonance knobs, buttons for oscillator, filter, amp, effects, LFO), transport buttons, and a 4 by 4 block of pads. A row of sixteen sound-category buttons runs just above the keys.

These are inspirations for the idiom and the feel. Ours is fantasy gear: do not copy either design, its proportions, or any branding. It can be better than anything real, because none of it has to be manufactured.

## Decisions

Contracts between the work packages. If one turns out wrong while implementing, change it, say so, and update this file.

### How gear works

- A piece of gear is an object in the room, built from shapes in code like everything else. Its pads, knobs, buttons, keys and screen are real parts of the object. Pads and lights are emissive, so the instrument glows with the music and throws some of its colour on what is around it.
- The player walks up and presses the interact key to **focus**. The camera moves in to a close view of the instrument, looking down on it at an angle, the way one looks at gear on a table. The user: "focus should go to the instrument / hardware. If it's too big maybe you can move the camera and make POV of a DJ kind of camera."
- While focused, the mouse works the instrument directly: the pointer presses the pad or key under it, drags a knob, turns the wheel over a control. Keys on the computer keyboard do what the instrument says they do. A second view from the same spot looks up over the instrument at the room; holding the right mouse button still looks around.
- The player's character is at the instrument and its hands go to what is being touched, so it reads as the character using the gear. (As built by package B: the focused view is the player's own, so only their hands and forearms are drawn. See "How to build an instrument".)
- Text is on the instrument's own screen: a small display on the object, sharp enough to read in the focused view. No overlay UI except the existing one-line prompt.
- Leaving returns to walking, and the song keeps playing.
- Everything a piece of gear does goes through `Music`, as before. Several instruments edit the same song. Gear holds no song state of its own beyond what view it is showing.
- One shared framework for all gear: focus and camera, turning the pointer into "which control", the kinds of control (pad, key, knob or encoder, button, light, display), the hands, and a way for tests and screenshot runs to press a control by its id. The second instrument must cost far less than the first.

### What happens to iteration 2's flat panel

It stays where it is, at the booth, unchanged: sit at the booth and the flat groovebox comes up as before. It is no longer the way the game is meant to be played. It is the user's private "mother groovebox", with every raw parameter of the engine, and a useful tool while the instruments are being built. Do not develop it further in this iteration and do not remove it.

### The drum machine

One job: drum patterns. What the user has agreed to (from the conversation of 2026-11-25; the full list is the target, the order is the priority):

1. **The grid.** A row per drum voice, 16 pads per row, every voice its own colour, the playing step sweeping across, pads flashing as they fire. Bars are pages. Press a pad to put a hit there, press again to take it away.
2. **More voices than three.** Eight: kick, snare, clap, closed hat, open hat (the closed hat cuts it off), a tom, a percussion voice, a cymbal or ride.
3. **Loud and soft.** Velocity on every hit, with a quick way to make accents and ghost notes.
4. **Chance** on every hit.
5. **Feel, per voice.** Swing per voice, and a "lazy to rushed" control that puts a voice a hair behind or ahead of the beat.
6. **Rolls and flams.** A hit can repeat inside its step: a flam, a drag, a roll.
7. **Nudge.** A single hit can sit a little early or late.
8. **Kits.** One control flips the whole bank of sounds: at least a dusty lo-fi kit and a punchy one. A few knobs per voice (tune, decay, level and the like).
9. **Mute and solo** per voice.
10. **Fills.** Hold a button and the end of the bar becomes a fill, different each time.
11. **Playing it.** Tap a voice's pad to play it live, hold with a repeat rate for rolls, and record what was played.

### The keyboard

One job: playing and writing notes on the three synth tracks (bass, keys, lead).

- Piano keys you can play, with the mouse and with the computer keyboard laid out like Ableton's (A W S E D F T G Y H U J K, Z and X for octave). The keys of the song's key are marked, the root more strongly; every key works.
- Choose which track it plays and which sound (patch).
- A chord button: one key plays the chord built from the key's own notes, as a triad, a seventh or a ninth.
- Record what is played into the pattern, and a step-by-step way to write and fix notes without playing in time (sixteen step buttons for the bar and bar paging is the usual hardware answer: choose a step, play what belongs there). Velocity, length and chance of what is on a step can be changed.
- A small bank of knobs for the sound, paging through the parameters the engine describes for the track, with names and values on the screen.
- The screen shows what is written on the track well enough to see where notes are.

### Engine and song changes this needs

- Tracks: the three drums become eight (ids `kick`, `snare`, `clap`, `hat`, `open_hat`, `tom`, `perc`, `cymbal`), followed by `bass`, `keys`, `lead`. Existing song files keep working: tracks are matched by id.
- A note gains `nudge` and `repeat` (the spare bits were reserved for them). Song files: optional sixth and seventh numbers on a note.
- Per track: its own swing amount, a timing offset ("lazy to rushed"), and mute. Solo is the game muting the others.
- A choke between the closed and the open hat.
- A fill the engine plays when asked, so it is exact to the sample.
- A live roll: hold a voice at a repeat rate.
- Kits as data: a named set of patches for the eight drum tracks.
- The game's song model lists whatever tracks the engine describes, so adding a track later is not a change to the game.

### The room

Still a test room. Put the drum machine and the keyboard where they can be walked to easily, clear of the dance floor and the booth, a few steps apart. Do not restyle anything.

## How to build an instrument

As built by package B: the framework every piece of gear in the room shares. It is in `src/gear/`; the keyboard in `src/gear/keyboard/` is the worked example.

### The pieces

| Class | What it is |
|---|---|
| `Focusable` | Anything the player walks up to and focuses on with `E`. `Main` keeps a list (`gear`) and only knows this much: `in_range`, `prompt()` (what `E` will do), `hint()` (the line shown while focused), `enter(player, rig)`, `leave(player, rig)`. The booth (`GrooveboxStation`) is one, and opens the flat panel. |
| `Instrument` | A `Focusable` that is an object you work with your hands. Holds the parts, turns the pointer into "which part", does focus, the two views and the hands. One instrument is a subclass. |
| `GearPart` | One thing that can be pressed or turned. It has an `id` (`play`, `step:3`: a kind, and after a colon which one), a box the pointer hits, and the point a finger lands on. The kinds: `GearButton` (a cap with lettering that lights in any colour and can `flash`), `GearPad` (the same in rubber, for hitting), `GearKey` (a piano key that tips and lights), `GearKnob` (an encoder with a ring of light; it turns whatever `Dial` it is given). |
| `GearLight` | A small light that only shows something. |
| `GearScreen` | The display: any `Control` drawn into a picture and shown on a sheet of glass on the object. All of an instrument's text goes here. |
| `GearHands` | The player's two hands. They wait at the edge of the instrument and go to what is touched. |
| `GearLook` | Colours, the plastic parts are made of, and `print_on` for lettering printed on the object. |

### Steps

1. **Subclass `Instrument`.** In `_init` call `super()`, set `gear_name` (what tools call it), `reach`, `stand_at` and `exit_at` (where the player stands and where they are put on leaving), `close_view` and `room_view` (camera position, what it looks at, lens, and how steady the picture is held), and make `hands = GearHands.new(left_rest, right_rest)`, hidden, as a child. The instrument's origin is on the floor in its middle; the player stands on its +Z side and faces -Z.
2. **Build the object** from `Shapes` and put the parts on it with `add_part(part, onto, at)`. `onto` can be any node of the object, so a tilted surface is one tilted `Node3D` with everything on it placed flat. Lettering: `GearLook.print_on(text, height)`, a child of whatever it is printed on.
3. **Say what the parts do** by overriding `_press(part)` and `_release(part)` (match on `part.kind`, use `part.index`), `_slides(from, onto)` if a held pointer may slide from part to part, `_wheel` for the wheel over anything that is not a knob, and `_key(event)` for the computer keyboard (return true for what you use; nothing else sees it then). Knobs need none of this: give a knob a `Dial` (`ParamDial` for an engine parameter, `NumberDial` for a number of your own; both in `src/ui/`) and dragging, the wheel, Shift for fine and a double click to reset all work.
4. **Light it every frame** from `Music` (`step`, `bar`, `beat_phase`, `level(id)`) and from the song: `button.light(color, glow)`, `pad.flash()`, `key.show_as(...)`. A glow of 1 is clearly lit; 3 blooms.
5. **Hands.** The pointer's touch is handled for you. For anything else that plays (keys of the computer keyboard), call `hands.touch(name, world_point)` and `hands.lift(name)`.
6. **Put it in the room.** A position constant in `src/room/party_room.gd`, and in `src/main.gd` create it, place it and add it to `gear`. That is all `Main` needs. The strip of floor along the +X wall towards -Z from the keyboard (around `Vector3(7, 0, -1.5)`) is free and was left for the drum machine.
7. **Test it** with real events: `instrument.point_of("step:3")` is where that part is on the screen through the camera; send a mouse event there with `get_viewport().push_input(event, true)`. See the helpers at the end of `tests/test_synth_keyboard.gd`. Screenshot runs press parts as `tap=keyboard/step:3`, `wheel=keyboard/knob:0*2`, `hover=keyboard/play` (the instrument's `gear_name`, a slash, the part), and only while the player is focused on it. `look=300x-40` drags with the right button, `key=Tab` switches the view, and the `interact` action leaves.

### What is decided for you, and can be changed in one place

- **The view is the player's own.** While focused the player's body is not drawn; only `GearHands` is, reaching in from the bottom of the picture. The spec said "the character is at the instrument": seen from above their own head the body only hid the instrument, so this is what was built. Close view: looking down at about 50 degrees through a 46 degree lens (a longer lens than the room's 70, so the far edge of the instrument does not shrink much). `Tab` (`Controls.GEAR_VIEW`) switches to the view over the instrument at the room and back. The right mouse button looks around in both; switching views recentres.
- **The close view is held steady.** `View.steady` at 1 stops the lens breathing with the kick and holds back the room's blur, colour split and jumping bands (`PostFx.steady`), because parts have to be read and hit. The room view has all of them.
- **The pointer finds parts by geometry**, not physics: a ray from the camera against each part's box in the part's own space (`GearPart.hit`), nearest wins. It works headless and in the same frame. The part under the pointer brightens (`hovered`).
- **Lettering** is `Label3D` lying flat, in a copy of the game's font with mipmaps. The font has no arrows or symbols: use words and ASCII.
- **Sizes that work** at this view: nothing to press smaller than 0.05 m across; lettering 0.015 m tall; a screen whose picture is about as many pixels as it covers on the real screen (the keyboard's is 800 by 300 for a sheet 0.8 m wide) with no text under 17 pixels. Instruments are built large, to the scale of the character's hands.
- **Parts are ids.** Two instruments may both have a `play`; the instrument's name in front keeps them apart for the tools. The flat panel keeps its plain ids.

### Things to know

- An instrument sees keys before `Main` does and takes the ones it uses. On the keyboard `E` is a note, so only `Esc` leaves there. An instrument that does not use `E` is left with `E` as well.
- `Instrument` handles `Tab` itself after the instrument has had its chance at the key.
- A test file that loads a song must sort after `tests/test_music.gd` (see `CLAUDE.md`): hence `test_synth_keyboard.gd`.
- Knob pages for a track's parameters: `KnobPages` (built from `Music.describe()` through `DialBank.build`) is not keyboard-specific and can be reused as it is.

## How the keyboard works

As built by package B. Walk to the keyboard by the right-hand wall, `E`. It plays and writes the song's synth tracks: whatever tracks the song says are synths, found by kind, never by number. Everything goes through `Music`; the keyboard keeps only what it is showing (which track, which octave, which step).

### The object

A wedge on a stand, about 1.5 m wide, under a lamp. Nearest the player, 37 keys (three octaves, C to C). Behind them a panel that rises towards the player, and on it, from the keys up:

| Where | What is there |
|---|---|
| Along the front | Sixteen step pads in four beats, each over a small running light, then four bar buttons. |
| Middle | Eight knobs, and over them the screen. |
| Left of the screen | `TRACK` (one button for each synth track, in its colour), `SOUND` < >, `OCTAVE` - +, and `KNOBS` < > beside the knobs. |
| Right of the screen | `PLAY`, `REC`, `CLEAR`; `CHORD` `TRIAD` `7TH` `9TH`; the three note knobs `VELOCITY`, `LENGTH`, `CHANCE`, each with its value over it. |

The keys of the computer keyboard are printed on the instrument where they act: letters on the piano keys they play, and in green beside each group of buttons.

### Playing

- Press a key with the pointer, or slide along the keys. Or use the computer keyboard as a piano, as in Ableton: `A W S E D F T G Y H U J K O L P`, from the C of the middle octave. Every key works.
- The keys of the song's key are lit and the others are dim; the root glows in the track's colour. Change the key at the booth and the marking follows.
- `OCTAVE` moves every key by an octave, so the letters stay on the same keys. Each track starts with its home C (`Track.home_pitch`) on the `A`, and remembers where it was left.
- `VELOCITY` is how hard keys are hit. The pointer and the computer keyboard have no touch of their own.
- `CHORD`: with `TRIAD`, `7TH` or `9TH` lit, one key plays the chord the song's key builds on it (`SongKey.chord`). Pressing the lit button turns it off.
- `REC` and `PLAY`: with both on, what is played is written into the pattern by `Music`, on the nearest step and as long as it was held.

### Writing by steps

Press a step pad (or `Enter`): that step is chosen, the pad pulses white, the screen names the step and what is on it, and the keys that are on it light up. Now:

| Do this | And this happens |
|---|---|
| Play a key | It is written on the step and heard. With `CHORD` on, the chord is. |
| Play a key that is on the step | It is taken off. A chord comes off when all of it is there. |
| Turn `VELOCITY`, `LENGTH`, `CHANCE` | Every note on the step changes. |
| `CLEAR` or Backspace | The step is emptied. |
| Another pad, or Left and Right | Another step; Left and Right go on over the bar line. |
| The chosen pad again, or `Enter` | Back to playing live. |

The bar buttons choose which bar the pads stand for and hold it; pressing the held one lets the pads follow the song again. With a step chosen they move the choice to the same step of that bar. With no step chosen `CLEAR` empties the whole track, on a second press.

### Knobs and the screen

The eight knobs page through every parameter `Music.describe()` lists for the track, in the same pages the flat panel has (`DialBank.build`). `KNOBS` < > turns the page. Drag a knob up and down, or turn the wheel over it; Shift is finer; a double click puts it back.

The screen, top to bottom: the track and its sound, the song's key, the range of the keys, the bar the pads stand for, and a light for playing and recording. Then the track's notes over the whole pattern: a column a step, a row a key of the keyboard, brighter the harder the note, paler if it has a chance, with the bar on show picked out, the playhead, and the chosen step; notes above or below the keys are marks on the top or bottom edge. Then a line with the page of knobs and what the keys do now (`LIVE`, `RECORDING`, the chord, the step). Then one place over each knob with its name, value and a bar.

### Lights

Step pads: lit in the track's colour where the track has notes, flashing as they fire; the running light under the playing step. Keys: bright while the pattern plays their note or a hand holds them. Track buttons follow their track's level; `PLAY` and the bar buttons pulse on the beat; the strips along the front and back of the case and a glow under it follow the level of the track being played.

### Keys

| Key | Does |
|---|---|
| `A` to `K`, `L`, and `W E T Y U O P` | Notes |
| `Z`, `X` | Octave down, up |
| `C`, `V` | Velocity down, up by 10 |
| `1` `2` `3` | Track |
| `[`, `]` | Previous, next sound |
| `,` and `.` | Previous, next page of knobs |
| `Q` | Chord: off, triad, 7th, 9th |
| Space | Play, stop |
| `R` | Record on, off |
| Enter | Write by steps, and done |
| Left, Right | Previous, next step |
| Backspace, Delete | Empty the step; with none chosen, clear the track (twice) |
| Tab | Look up at the room, and back |
| Esc | Leave |
| Right mouse button | Look around |

### Part ids

`key:0` to `key:36` (from the lowest; `SynthKeyboard.key_id(pitch)` finds the one for a pitch), `step:0` to `step:15`, `bar:0` to `bar:3`, `track:0`... (the synth tracks in the song's order), `sound:-1` and `sound:1`, `octave:-1` and `octave:1`, `page:-1` and `page:1`, `play`, `record`, `clear`, `chord:3`, `chord:4`, `chord:5`, `knob:0` to `knob:7`, `note:0` to `note:2`.

### Decisions package B made

All first guesses, made to have something to try.

- **Big and chunky.** White keys are 5.8 cm wide, buttons 5 to 9 cm. Real proportions would have made every button a few pixels.
- **A wedge.** The panel rises at 23 degrees and the screen at 49, so both face the player and little is lost to perspective, while the keys lie nearly flat.
- **Three octaves, and the computer keyboard is the middle one**, so there is an octave below it for the left hand and one above for chords to reach into.
- **The whole key is the marking**, lit or dim, not a dot on it: it reads at a glance and under the hands. An out-of-key key looks switched off, though it plays.
- **The keyboard has its own track**, apart from the track the booth's groovebox is pointed at (`Music.selected`).
- **A key on a chosen step toggles**, and nothing advances by itself: Right goes on. Hardware often advances after each note; this was simpler to make predictable.
- **The three note knobs stick.** What they were last set to is what the next written note gets, length and chance included, and what the knobs show on an empty step.
- **The knobs change every note on the step.** One note of a chord cannot be chosen by itself.
- **Keys light from what is written**, not from what the engine sounds: a note with a chance lights its key even when the dice leave it out.
- **The screen shows the whole pattern**, not only the bar on the pads, so four bars are 12 pixels a step.
- **Only one job.** No tempo, key, pattern length, loading or saving here: those are at the booth for now.
- **Leaving lets go of the chosen step**, and of every held note. Record stays as it was.
- **A lamp hangs over it**, so it can be found and read in the dark room, and a hand casts a shadow on the keys.

Not built: saving a sound, mute, a sustain or hold, an arpeggiator, wheels, moving a note, undo.

### Where it is in the code

`src/gear/keyboard/`: `SynthKeyboard` (what the parts and the keys do), `KeyboardBody` (the object, where every part is, and its lights), `KeyboardScreen` (what the screen draws), `StepWriter` (writing by steps, and which bar the pads stand for), `KnobPages` (the pages of knobs). Tests: `tests/test_synth_keyboard.gd`.

## Work packages

Each ends with `tools/check.sh` passing, this file's "Status" updated, and a report of what was verified, what was not, and what was decided.

### A. Drum engine and the song model

`audio/`, `patches/`, `songs/`, `tools/make_songs.py`, `src/music/`, and the tests for them.

Everything under "Engine and song changes this needs", through the binding and through `Music`, documented for the gear packages the way iteration 2's interface was. Two kits at least. The room and the flat panel keep working with eleven tracks. Shipped songs keep sounding as they do (the user has heard none of the lo-fi song yet, but the starter loop is approved: check its render is unchanged, or explain exactly why not).

### B. The gear framework and the keyboard

`src/gear/` (new), `src/main.gd`, the player and camera as needed, `dev/capture.gd`, tests. Runs in parallel with A, in its own worktree, so it must not depend on A's changes: the keyboard only needs what `Music` already offers.

The framework under "How gear works", and the keyboard under "The keyboard", placed in the room. Sitting at the booth still opens the flat panel.

### C. The drum machine

After A and B are merged. The drum machine under "The drum machine", built on B's framework and A's engine, placed in the room.

## Status

- [ ] A. Drum engine and the song model
- [x] B. The gear framework and the keyboard (2026-11-25). See "How to build an instrument" and "How the keyboard works".
- [ ] C. The drum machine
