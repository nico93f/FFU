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
- The player's character is at the instrument and its hands go to what is being touched, so it reads as the character using the gear.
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
- [ ] B. The gear framework and the keyboard
- [ ] C. The drum machine
