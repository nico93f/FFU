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

#### As built by package A

Everything in the list above is in the engine, the binding, the song model and `Music`. This is the reference for whoever builds the drum machine. The iteration 2 spec still describes the rest (the synth, the master effects, `SongKey`, `Param`, how the flat panel works); where the two disagree, this one is newer. `tools/render.sh --describe` prints every parameter straight from the engine.

**Tracks.** Eleven, in this order. The order is the track index everywhere, so the bass, the keys and the lead moved from 3, 4, 5 to 8, 9, 10. Never write an index down: `Music.song.track_index(&"keys")`, or walk `Music.song.tracks`.

| Index | Id | Kind | Made by | Sound it starts with |
|---|---|---|---|---|
| 0 | `kick` | `kick` | the kick generator | Punchy kick |
| 1 | `snare` | `snare` | the snare generator | Snappy snare |
| 2 | `clap` | `clap` | the clap generator (new) | Tight clap |
| 3 | `hat` | `hat` | the hat generator | Closed hat |
| 4 | `open_hat` | `open_hat` | the hat generator, left to ring | Open hat |
| 5 | `tom` | `tom` | the kick generator, tuned higher | Punchy tom |
| 6 | `perc` | `perc` | the snare generator | Conga |
| 7 | `cymbal` | `cymbal` | the hat generator, long and metallic | Crash |
| 8 | `bass` | `synth` | the synth | Pluck bass |
| 9 | `keys` | `synth` | the synth | Dusty keys |
| 10 | `lead` | `synth` | the synth | Bright pluck |

- Every drum is a kind of its own, so `Patch.library(track.kind)` offers a tom only tom sounds. A drum's kind is the same word as its id. Kinds that share a generator share its parameters: the tom has the kick's (`pitch` now reaches 400 Hz), the open hat and the cymbal the hat's (`decay` now reaches 6 s), the percussion voice the snare's (`pitch` now reaches 3 kHz; with no body it is a shaker, with a short high body a clave).
- The clap is a few bursts of noise through a band-pass filter, the last one ringing out: `tone` (the middle of the band), `sharp` (how narrow), `bursts` (1 to 6), `spread` (seconds between bursts), `decay` (the tail).
- The closed hat cuts off the open hat: whenever `hat` plays, from the pattern or by hand, `open_hat` fades out within 30 ms. Hit at the same moment, the open hat is the one heard. Which track chokes which is in the engine's track table (`chokes`), and described.
- Only the kick ducks the tracks that have `duck` turned up. The tom is the same generator but does not.
- The engine describes each track's colour and home pitch as well, so the game keeps no list of tracks: `describe()["tracks"][i]` has `color` (a `Color`), `home_pitch` and `chokes` (an id, or "") next to `id`, `label`, `kind` and `params`. The six old tracks keep the colours they had.

**A note** is now `(step, pitch, velocity, length, chance, nudge, repeat)`.

- `nudge`: how far off its step the note starts, in hundredths of a step, -50 (half a step early) to 50 (half a step late). Default 0.
- `repeat`: how many times it is hit inside its step, 1 to 8, evenly spaced and all at the note's velocity: 2 is a drag, 3 a triplet, 4 and up a roll. Default 1.
- Both work on drum hits and on synth notes (a repeated synth note is struck again each time; it still ends once, where its length says). A nudge moves where a note starts, not where it ends.
- Where a hit lands, in steps from the start of the song: `step + swing + offset + nudge / 100 + k / repeat` for `k` from 0 to `repeat - 1`, where `swing` and `offset` are the track's (below). It sounds on the first sample at or after that. Tests check this to the sample, in Rust and through Godot.
- A note that is early on the very first step of the song has nowhere to be early to and plays at once; from then on it plays before the pattern comes round.

**Per track**, three parameters every kind of track has. They are set like any other (`Music.set_param("swing", 0.3, track)`), saved with the song, and left alone by patches and kits.

| Name | Group | Range | What it does |
|---|---|---|---|
| `swing` | `feel` | -1 to 1, default 0 | Added to the song's `swing` for this track; the sum is kept between 0 and 1. So 0 follows the song, a positive value swings the track harder, and -1 always plays it straight. |
| `offset` | `feel` | -0.5 to 0.5 steps, default 0 | "Lazy to rushed": moves everything the track plays from the pattern. Above zero is late (lazy), below is early (rushed). A synth note's end moves with it. |
| `mute` | `mix` | off, on | Silences the track: its output and its sends fade in about 10 ms. Its notes go on underneath, so a held chord is there again when it is unmuted. A muted kick does not duck and a muted closed hat does not choke. `Music.level` of a muted track is 0. |

**The fill.** `Music.set_fill(true)` holds it, `false` lets go. While it is held and the loop runs, the last `fill_length` steps of every bar (a parameter of the song, 1 to 16, default 8) are played as a fill:

- The fill is on the `snare` and the `tom`. The engine tunes the tom for each hit (5 semitones down, as set, 4 up, 7 up), so one tom track is four toms. That is the only place a drum's pitch changes: notes in the pattern still ignore pitch on drum tracks.
- Under it, what the pattern has on `snare`, `clap`, `hat`, `open_hat`, `tom` and `perc` is not played. The kick, the cymbal and the synths play on.
- It builds: few hits and soft at first, every sixteenth and loud by the last steps, with doubled hits near the end. There are four shapes (down the toms, a snare roll, up the toms, back and forth).
- It lands: the step after a fill, the bar line, gets a `cymbal` hit and a `kick`, each only if the pattern has nothing of its own on that step. This happens even if the button came up a moment before the bar line.
- Every step of a fill depends only on the seed, on which bar line it leads to and on how many steps are left before it. So each bar's fill is different, the same seed plays the same fills (offline renders are repeatable), and it does not matter when in the bar the button went down. `Music.set_playing(true)` picks a new seed, so in the game every take has new fills.
- Holding a fill does not change which notes with a chance play elsewhere.
- `Music.filling` says whether the step being heard is part of a fill. `fill` is in the `perform` group like `fx`: played, never saved.

**The live roll.** `Music.roll_on(track, velocity = 100, midi_pitch = 60)` holds a track's pad with repeat on; `Music.roll_off(track)` lets go. The track is hit again and again at the rate of the song parameter `roll_rate`, whose values are `1/4`, `1/8`, `1/8T`, `1/16` (the default), `1/16T`, `1/32`, `1/32T`, `1/64` (`Music.param_info("roll_rate")["choices"]`).

- While the loop runs the hits are on that grid counted from the start of the song, exact to the sample, beginning with the first grid line after the call. The grid is straight: a roll takes no swing and no track offset.
- While the loop is stopped the roll begins at once and keeps the tempo.
- Calling `roll_on` again for a track that is rolling changes the velocity (and on a synth the pitch) and keeps the time. Turning `roll_rate` while a roll is held moves it to the new grid. A track has one roll at a time. `Music.all_notes_off()` ends every roll. `Music.is_rolling(track)`.
- On a synth track the note is struck again each time and held for half the gap.
- With record on and the loop running, `Music` writes what the roll plays into the pattern as it is heard: a rate of a sixteenth or slower as one note per hit, on the nearest step, nudged where the hit falls between steps (`1/8T`); a faster rate as one note per step that repeats (`1/32` is `repeat` 2, `1/32T` 3, `1/64` 4). `1/16T` is three hits over two steps and a step holds one hit, so it cannot be written: `Music` warns and records nothing for it.

**Kits.** A kit is a named choice of patch for each drum track: `res://kits/<name>.json`, `{"name": "Dusty", "patches": {"kick": "Dusty kick", "snare": "Dusty snare", ...}}`. The patches are named, not copied, and looked up among those of the track's kind.

- `Kit.library() -> Array[Kit]` (shipped ones first, then `user://kits/`), `Kit.find("Dusty")`, `Kit.load_file(path)`; a `Kit` has `name`, `patches: Dictionary[StringName, String]` and `path`, and `save_file(path)`.
- `Music.apply_kit(kit) -> bool` puts it on the drums in one call and sets `Music.song.kit` to its name. False, with a warning, if one of its patches is missing; the others are applied all the same. The synth tracks are not touched.
- Two kits ship. **Punchy** is the sounds the engine starts with: Punchy kick, Snappy snare, Tight clap, Closed hat, Open hat, Punchy tom, Conga, Crash. **Dusty** is for lo-fi: Dusty kick, Dusty snare, Dusty clap, Soft hat, Dusty open hat, Dusty tom, Shaker, Dusty ride. There is also a Clave for the percussion track.
- The offline renderer takes `--kit kits/dusty.json`, and `--fill BAR` to hold the fill through a bar.

Each drum alone in a two-bar test beat at 100 BPM, every hit at velocity 100 (`tools/render.sh`; peak is linear and is one hit, "ear" is the A-weighted level over the two bars, so it also depends on how many hits the beat gave that drum):

| | Punchy peak | Punchy ear | Dusty peak | Dusty ear |
|---|---|---|---|---|
| kick | 0.529 | -40.2 dBA | 0.505 | -39.0 dBA |
| snare | 0.356 | -37.1 | 0.468 | -36.1 |
| clap | 0.311 | -36.3 | 0.275 | -37.1 |
| hat | 0.149 | -44.5 | 0.200 | -40.9 |
| open hat | 0.116 | -44.6 | 0.127 | -42.7 |
| tom | 0.370 | -40.6 | 0.358 | -42.0 |
| perc | 0.227 | -40.0 | 0.186 | -46.2 |
| cymbal | 0.142 | -45.2 | 0.111 | -46.3 |

Balanced by these numbers only. Nobody has heard a clap, a tom, a cymbal, a kit, a fill or a roll yet.

**Song files** stay format 1, and a file from iteration 2 loads as it did (tracks are matched by id; the new tracks are simply empty).

- A note is `[step, pitch, velocity, length]` and may go on with `chance`, then `nudge`, then `repeat`. A later one needs the earlier ones: `[4, 60, 100, 1, 100, -12]` is a nudged note, `[4, 60, 100, 1, 100, 0, 2]` a drag. The game writes a note only as long as it has to be.
- `swing`, `offset` and `mute` go in a track's `params` like any parameter. `fill_length` and `roll_rate` go in the song's `params`.
- An optional `"kit": "Dusty"` after the name is a label, like a track's `patch`: the song still carries every value itself.
- A patch file's `for` is `synth` or a kind of drum. A patch lists every parameter of its kind except `pan`, `duck`, `mute`, `swing` and `offset`, which belong to the song.
- The three templates name a kit and list all eleven tracks. `tools/make_songs.py` builds them from `kits/` and `patches/`.

**`Music`**, what is new (everything from iteration 2 is still there and unchanged):

| | |
|---|---|
| `put_note(track, step, pitch = 60, velocity = 100, length = 1, chance = 100, nudge = 0, repeat = 1) -> Note` | The two new arguments. There is no way to change one field of a note: to change a hit's velocity, call `put_note` again with **all** of its fields, or its nudge and repeat go back to 0 and 1. |
| `set_mute(track, on)`, `is_muted(track)` | The track's `mute` parameter: saved with the song. |
| `set_solo(track, on)`, `is_solo(track)`, `clear_solo()` | Solo is `Music` muting the others, over all eleven tracks. Several tracks can be soloed. It is played, not saved, and forgotten when a song is loaded. A muted track stays muted when soloed. |
| `is_audible(track)` | Not muted, and soloed if anything is: what a pad's light should show. |
| `set_fill(on)`, `fill_held()`, `filling: bool` | Above. |
| `roll_on(track, velocity = 100, midi_pitch = 60) -> bool`, `roll_off(track) -> bool`, `is_rolling(track)` | Above. |
| `apply_kit(kit) -> bool` | Above. |
| `set_param("swing" / "offset" / "mute", value, track)`, `set_param("fill_length" / "roll_rate", value)` | The new parameters, by name like the rest. |

No new signals: `song_changed` fires for all of the above that change the song or what is heard of it (mute, solo, kit, notes, parameters), `step_started` is as before.

`Song`: `tracks` are whatever `Song.layout()` (the engine's description) lists; `drum_tracks() -> Array[int]`; `kit: String`. `Track`: `color` and `home_pitch` come from the engine; `chokes: StringName`; `kind` is `Track.SYNTH` or the drum's own id. `Note`: `nudge`, `repeat`, `Note.MAX_NUDGE` (50), `Note.MAX_REPEAT` (8), `moved_to(step)`; `Note.new(step, pitch, velocity, length, chance, nudge, repeat)`.

**Binding** (`GrooveboxStream`, only `Music` uses it): `set_step_notes` takes two more arrays, `nudges` and `repeats`, after `chances` (eight arguments in all; each may be empty). New: `roll_on(track, pitch, velocity) -> bool`, `roll_off(track) -> bool`. `get_state()` has `fill`. `describe()` has `max_nudge` and `max_repeat`, and per track `color`, `home_pitch` and `chokes`.

**Things that are not obvious**

- **The engine reads the pattern one step ahead**, which is what lets a note be early. So a note written less than a step before it is due is first heard the next time round. Pressing a pad should still preview the hit (`Music.preview_note`), as the flat panel does.
- **Values are 32-bit.** An `offset` of 0.1 is really 0.100000001, which is one sample later than a tenth of a step. Halves, quarters and eighths are exact. Timing is exact to the engine's own arithmetic, which is what the tests mirror.
- **Mute is in the song; solo is not.** `Music.get_param("mute", track)` is the song's own mute. What the engine is told is `not is_audible(track)`.
- **`Music.level` of a muted or soloed-away track is 0**, since the level is measured after the mute. `Music.voices` still counts its notes.
- **A fill's hits are harder than a pattern's usual hits** (up to velocity 123 or so on the last step), so a fill is louder than the beat around it. With both shipped songs the mix still peaks under 0.81.
- **A fill silences the hats.** If that turns out wrong by ear, the list of what a fill replaces is one line in `audio/core/src/fill.rs`.
- **`fill_length` and `roll_rate` are saved with the song**; `fill` is not.
- **The flat panel** shows eight drum rows, eleven track buttons (four to a row, smaller), and its number keys go on with 7, 8, 9, 0 and minus. With `KEYS` on, `A S D F G H J K` are the eight drums. It keeps a note's nudge and repeat when it changes its velocity, length or chance, but has no controls for them, or for swing, offset, mute, fills, rolls and kits other than the raw `swing`, `offset`, `mute`, `fill_length` and `roll_rate` encoders that appear by themselves.
- **The lo-fi song** names the Dusty kit and has two open-hat hits (the last "and" of bars 2 and 4). With the open hat silenced it renders byte for byte as before; the starter loop renders byte for byte as before.
- **Not built:** a second note on one drum step (which is what a recorded `1/16T` roll would need), swing or offset on rolls, pitch on drum notes, saving a kit from `Music`, per-track fill settings.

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
| `GearPadField`, `GearCell` | A field of pads drawn as one mesh, for a grid of a hundred pads and more (added by package C). Each pad is still a part (`GearCell`) with its own colour, glow and flash, and its face can show a value as well as a colour: a bar that fills, a pad cut into blocks, a block to one side, a hollow pad (`GearPadField.look`). |
| `GearLight` | A small light that only shows something. |
| `GearScreen` | The display: any `Control` drawn into a picture and shown on a sheet of glass on the object. All of an instrument's text goes here. |
| `GearHands` | The player's hands, and past ten fingers their feet. They wait at the edge of the instrument; a finger goes to every part that is down. Since iteration 4: see "As built by package B" in `docs/specs/04-characters.md`. Drawn with `GearNoodles`. |
| `GearLook` | Colours, the plastic parts are made of, `print_on` and `print_at` for lettering printed on the object, and `lamp` for the lamp that hangs over it. |
| `BarPager` | Which bar of the pattern a row of sixteen step pads stands for: bars are pages. It follows the bar that is playing until one is asked for, and can be held still while the pointer is on the pads (`frozen`). It is also how an instrument sets the pattern's length on its bar buttons (`toggle_length`, `press`, `choose_length`, `length_key`), and it lights the bar buttons and `LENGTH` (`light`). Both instruments use it. |
| `WipeButton` | The red button that takes away every note of the instrument it is on, with its guard. A `GearButton` that lights itself. Put one on a body, say which tracks are the instrument's (`wipes()`), and `Instrument` does the rest: see "Starting again, and the pattern's length". |

### Steps

1. **Subclass `Instrument`.** In `_init` call `super()`, set `gear_name` (what tools call it), `reach`, `stand_at` and `exit_at` (where the player stands and where they are put on leaving), `close_view` and `room_view` (camera position, what it looks at, lens, and how steady the picture is held), and make `hands = GearHands.new(left_rest, right_rest)`, hidden, as a child. The instrument's origin is on the floor in its middle; the player stands on its +Z side and faces -Z.
2. **Build the object** from `Shapes` and put the parts on it with `add_part(part, onto, at)`. `onto` can be any node of the object, so a tilted surface is one tilted `Node3D` with everything on it placed flat. Lettering: `GearLook.print_on(text, height)`, a child of whatever it is printed on.
3. **Say what the parts do** by overriding `_press(part)` and `_release(part)` (match on `part.kind`, use `part.index`, and `part.second` for a part of a grid, whose id is `step:2:11`), `_slides(from, onto)` if a held pointer may slide from part to part, `_drag(part, by, fine)` if a held part takes a drag for itself (return true and the pointer may wander off it, as off a knob), `_wheel` for the wheel over anything that is not a knob, and `_key(event)` for the computer keyboard (return true for what you use; nothing else sees it then). `shift` and `ctrl` say whether those keys are down, for parts that do something else with one held. Knobs need none of this: give a knob a `Dial` (`ParamDial` for an engine parameter, `NumberDial` for a number of your own; both in `src/ui/`) and dragging, the wheel, Shift for fine and a double click to reset all work.
4. **Light it every frame** from `Music` (`step`, `bar`, `beat_phase`, `level(id)`) and from the song: `button.light(color, glow)`, `pad.flash()`, `key.show_as(...)`. A glow of 1 is clearly lit; 3 blooms.
5. **Hands.** The pointer's touch is handled for you. For anything else that presses parts (keys of the computer keyboard), call `hold(name, parts)` and `let_go(name)` on the instrument: the parts show that they are down and a finger goes to each. `poke(part)` is a touch with nothing held.
6. **Put it in the room.** A position constant in `src/room/party_room.gd`, and in `src/main.gd` create it, place it and add it to `gear`. That is all `Main` needs. The +X wall has the keyboard and, a few steps towards -Z, the drum machine; the -X wall is free.
7. **Test it** with real events: `instrument.point_of("step:3")` is where that part is on the screen through the camera; send a mouse event there with `get_viewport().push_input(event, true)`. The helpers are in `tests/gear_case.gd` (`GearCase`: `_click`, `_press`, `_release`, `_move`, `_hover`, `_wheel`, `_turn`, `_key`, `_tap`, `_until`); a test extends it and sets `_gear`. `tools/test.sh --only keyboard` runs only the test files with that in their name. Screenshot runs press parts as `tap=keyboard/step:3`, `wheel=keyboard/knob:0*2`, `hover=keyboard/play` (the instrument's `gear_name`, a slash, the part), and only while the player is focused on it. `look=300x-40` drags with the right button, `key=Tab` switches the view, and the `interact` action leaves.

### What is decided for you, and can be changed in one place

- **The view is the player's own.** While focused the player's body is not drawn; only `GearHands` is, reaching in from the bottom of the picture. The spec said "the character is at the instrument": seen from above their own head the body only hid the instrument, so this is what was built. Close view: looking down at about 50 degrees through a 46 degree lens (a longer lens than the room's 70, so the far edge of the instrument does not shrink much). `Tab` (`Controls.GEAR_VIEW`) switches to the view over the instrument at the room and back. The right mouse button looks around in both; switching views recentres.
- **The close view is held steady.** `View.steady` at 1 stops the lens breathing with the kick and holds back the room's blur, colour split and jumping bands (`PostFx.steady`), because parts have to be read and hit. The room view has all of them.
- **The pointer finds parts by geometry**, not physics: a ray from the camera against each part's box in the part's own space (`GearPart.hit`), nearest wins. It works headless and in the same frame. The part under the pointer brightens (`hovered`).
- **Lettering** is `Label3D` lying flat, in a copy of the game's font with mipmaps. The font has no arrows or symbols: use words and ASCII.
- **Sizes that work** at this view: nothing to press smaller than 0.05 m across; lettering 0.015 m tall; a screen whose picture is about as many pixels as it covers on the real screen (the keyboard's is 800 by 300 for a sheet 0.8 m wide) with no text under 17 pixels. Instruments are built large, to the scale of the character's hands.
- **Parts are ids.** Two instruments may both have a `play`; the instrument's name in front keeps them apart for the tools. The flat panel keeps its plain ids.

### Starting again, and the pattern's length

Added on 2026-11-26, after package C, so that a loop can be started from nothing and made one to four bars long without walking to the booth. Both instruments have both, with the same ids and keys, from shared code.

**The red button** (`wipe`, the key `0`) empties the instrument it is on, not the song. (Until iteration 4 it was `NEW SONG` and replaced the whole song; the user asked for this instead. A whole new song is `NEW` at the booth.) On the drum machine, `WIPE DRUMS`: every hit of all eight drum tracks goes. On the keyboard, `WIPE SYNTHS`: every note of bass, keys and lead, not only the track being played. In every bar, the bars a shorter pattern has cut off included. Everything else stays: the other instrument's notes, sounds, kit, patches, knobs, tempo, swing, key, mutes, the pattern's length, the song's name and file, and whether the loop is running. It is `Music.clear_tracks(instrument.wipes())`.

- There is no undo, so it asks first. The first press arms it for three seconds (`WipeButton.CONFIRM_MSEC`): the button blinks, and the instrument's screen says what will go, `WIPE EVERY DRUM HIT?  PRESS WIPE DRUMS AGAIN` or `WIPE BASS, KEYS AND LEAD?  PRESS WIPE SYNTHS AGAIN` (the tracks' own names), in a red box with a bar that runs out. A second press while it blinks, with the pointer or the key, does it.
- It stands down by itself when the time is up, and at once when anything else is pressed, a knob is touched, any other key goes down (a note, a voice, Shift, Tab), or the player leaves the instrument. Its key does nothing in the view of the room, where neither the button nor the question can be seen.
- It is lit red all the time. `TWICE` is printed under it and its key over it.
- `Instrument` does all of it for any instrument whose body has a `WipeButton` (`add_part` notices it): the press, the key (`Controls.WIPE`, seen before the instrument's own keys), the standing down, the wipe. The instrument says which tracks are its own (`wipes()`), may word the question (`wipe_question()`), and is told afterwards (`_wiped()`). `Instrument.is_wiping()` says whether it is armed, and `wipe.draw_warning(canvas, rect, question, big, small)` draws the question on a screen. The instrument's own `_press` is still called for it, as for any part.
- Afterwards everything shows the emptied tracks because nothing keeps the old notes: the instruments read `Music.song` every frame. The instrument stays where it was: the same bar, page of knobs, track, and (on the keyboard) the step being written. The drum machine lets go of its chosen hit.

**`LENGTH`** (`length`, the key `B`), beside the `BAR` buttons: how many bars the pattern has.

- Press `LENGTH`: it lights up and stays on, and the four `BAR` buttons show the length instead of the page, in `LENGTH`'s pink: lit as far as the pattern goes, the rest dim and breathing. The screen says the length and what to press.
- Then a `BAR` button, or a number key `1` to `4`: the pattern is that many bars long, and `LENGTH` goes out. `LENGTH` again instead lets go without changing anything. So does leaving the instrument.
- Shorter: the bars that are cut off keep their notes, unplayed, as `Music.set_length` has it.
- Longer: if the bars that are added are empty on every track they are filled by repeating what the pattern had, on every track (one bar to two: the second is a copy of the first; two to four: three and four are copies of one and two). If anything is written in them, left there when the pattern was shortened, they come back as they were and nothing is copied. (`BarPager.choose_length`, which calls `Music.set_length(steps, repeat)`.)
- Without `LENGTH` lit the `BAR` buttons are pages as before. A bar the pattern does not have is dark and does nothing; the bars it has are lit in teal, the one on the pads brightly.
- The length is the song's: both instruments, and the booth, show the same.

Decisions made here, all first guesses:

- **Where the red button is.** On the drum machine in the far right corner, beside `SWING`: the furthest point from the hands, with nothing next to it that is clicked (knobs are dragged). The knobs of the whole machine moved closer together to make room. On the keyboard at the far left of the knobs' row, on the other side from `PLAY`, `REC` and `CLEAR`; `KNOBS` < > moved a little towards the knobs. A hand that reaches for something far away still crosses other parts for as long as it presses, as it always did.
- **`0` and `B`.** The same keys on both instruments. Of the letters only `I` and `B` are free on both, and `I` lies between two notes of the keyboard. `0` is out of the way of everything that plays, and a number key was free on both.
- **Anything else stands the red button down**, not only the clock, so that a stray second press much later, or after doing something else, never wipes anything.
- **`LENGTH` stays on until used**, with no clock: a mouse is one finger, so it cannot be held like a function button. While it is on, a bar button cannot turn the page.
- **Longer copies, unless there is something to bring back.** Most hardware copies; the booth's `BARS` buttons never do and its `x2` always does. Copying over notes that a shorter pattern had only hidden would lose them with no undo, so those win.
- **One bar at a time is not special:** one bar to three gives three bars that are all the first.
- **`LENGTH` is pink** (`BarPager.LENGTH_COLOR`), a colour nothing else on either instrument's buttons has.
- **The drum machine's near row was regrouped** to fit `LENGTH` after the `BAR` buttons: `FOLLOW`, `GHOST`, `ACCENT` and `ROLL` each moved a little to the right.

Not built: a length that is not whole bars, a different length for each track, copying one bar to another, undo for either.

### Things to know

- An instrument sees keys before `Main` does and takes the ones it uses. On the keyboard `E` is a note, so only `Esc` leaves there. An instrument that does not use `E` is left with `E` as well.
- `Instrument` handles `Tab` itself after the instrument has had its chance at the key.
- A test file that loads a song must sort after `tests/test_music.gd` (see `CLAUDE.md`): hence `test_synth_keyboard.gd`.
- Knob pages for a track's parameters: `KnobPages` (built from `Music.describe()` through `DialBank.build`) is not keyboard-specific and can be reused as it is. The drum machine puts a page of its own in front of them (`DrumKnobs`).
- More than a few dozen lit parts: use a `GearPadField`, not a `GearPad` each. A `GearPad` is a node, a mesh and a material; the field is one mesh, and its pads are lit by a colour and four numbers each.
- An object that is not a node (`RefCounted`) must not hand out functions of its own to dials it keeps: the two would hold each other and never be freed, which Godot reports at exit as resources still in use. Use static functions (see `DrumKnobs`).
- The room's moving lights are turned down to a fifth while the picture is held steady (`PostFx.steady`, in `StageLights`): a beam sweeping across an instrument once a bar made its pads hard to read.
- Screens for encoders: `Gear.dial_cell` draws a knob's place (name, value, bar), and `PickDial` is a dial that picks from a list of names (a kit, a sound).
- `GearHands.new(left, right, reach_back)`: the two points where the hands wait, and how far behind them, towards the player, the shoulders are. Arms stretch, so the default suits any instrument whose near edge is at the bottom of the picture.

## How the keyboard works

As built by package B. Walk to the keyboard by the right-hand wall, `E`. It plays and writes the song's synth tracks: whatever tracks the song says are synths, found by kind, never by number. Everything goes through `Music`; the keyboard keeps only what it is showing (which track, which octave, which step).

### The object

A wedge on a stand, about 1.5 m wide, under a lamp. Nearest the player, 37 keys (three octaves, C to C). Behind them a panel that rises towards the player, and on it, from the keys up:

| Where | What is there |
|---|---|
| Along the front | Sixteen step pads in four beats, each over a small running light, then `LENGTH` and four bar buttons. |
| Middle | Eight knobs, and over them the screen. |
| Left of the screen | `TRACK` (one button for each synth track, in its colour), `SOUND` < >, `OCTAVE` - +, and `KNOBS` < > beside the knobs. At the far left of the knobs' row, away from everything else, the red `WIPE SYNTHS`. |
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

`LENGTH` (or `B`) and then a bar button, or a number key `1` to `4`, makes the pattern that many bars long; a chosen step that is cut off moves to the last step there is. The red `WIPE SYNTHS` (or `0`), pressed twice, takes every note of all three synth tracks away and nothing else. Both work the same way on the drum machine: see "Starting again, and the pattern's length".

### Knobs and the screen

The eight knobs page through every parameter `Music.describe()` lists for the track, in the same pages the flat panel has (`DialBank.build`). `KNOBS` < > turns the page. Drag a knob up and down, or turn the wheel over it; Shift is finer; a double click puts it back.

The screen, top to bottom: the track and its sound, the song's key, the range of the keys, the bar the pads stand for and how many there are (`BAR 1/2`), and a light for playing and recording. Then the track's notes over the whole pattern: a column a step, a row a key of the keyboard, brighter the harder the note, paler if it has a chance, with the bar on show picked out, the playhead, and the chosen step; notes above or below the keys are marks on the top or bottom edge. Then a line with the page of knobs and what the keys do now (`LIVE`, `RECORDING`, the chord, the step; with `LENGTH` lit `LENGTH: 2 BARS   PRESS BAR 1 TO 4`). Then one place over each knob with its name, value and a bar. While the red button is armed its question is over the notes, and on that line.

### Lights

Step pads: lit in the track's colour where the track has notes, flashing as they fire; the running light under the playing step. Keys: bright while the pattern plays their note or a hand holds them. Track buttons follow their track's level; `PLAY` and the bar buttons pulse on the beat; the strips along the front and back of the case and a glow under it follow the level of the track being played.

### Keys

| Key | Does |
|---|---|
| `A` to `K`, `L`, and `W E T Y U O P` | Notes |
| `Z`, `X` | Octave down, up |
| `C`, `V` | Velocity down, up by 10 |
| `1` `2` `3` | Track. With `LENGTH` lit, `1` to `4`: that many bars |
| `B` | `LENGTH` on, off |
| `0` | `WIPE SYNTHS`: twice empties bass, keys and lead |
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

`key:0` to `key:36` (from the lowest; `SynthKeyboard.key_id(pitch)` finds the one for a pitch), `step:0` to `step:15`, `bar:0` to `bar:3`, `track:0`... (the synth tracks in the song's order), `sound:-1` and `sound:1`, `octave:-1` and `octave:1`, `page:-1` and `page:1`, `play`, `record`, `clear`, `chord:3`, `chord:4`, `chord:5`, `knob:0` to `knob:7`, `note:0` to `note:2`, `length`, `wipe`.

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
- **Only one job.** No tempo, key, loading or saving here: those are at the booth for now. (The pattern's length and the red button were added later, on both instruments.)
- **Leaving lets go of the chosen step**, and of every held note. Record stays as it was.
- **A lamp hangs over it**, so it can be found and read in the dark room, and a hand casts a shadow on the keys.

Not built: saving a sound, mute, a sustain or hold, an arpeggiator, wheels, moving a note, undo.

### Where it is in the code

`src/gear/keyboard/`: `SynthKeyboard` (what the parts and the keys do), `KeyboardBody` (the object, where every part is, and its lights), `KeyboardScreen` (what the screen draws), `StepWriter` (writing by steps, and which bar the pads stand for), `KnobPages` (the pages of knobs). From the framework: `BarPager`, `WipeButton`. Tests: `tests/test_synth_keyboard.gd`, and `tests/test_wipe_and_length.gd` for the red button and `LENGTH`.

## How the drum machine works

As built by package C. Walk to the table by the right-hand wall, a few steps past the keyboard, `E`. It writes and plays the song's drum tracks: whatever tracks the song says are drums (`Song.drum_tracks()`), found by kind, never by number. Everything goes through `Music`; the machine keeps only what it is showing (which voice, which bar, what the pads show).

### The object

A black slab 1.4 m wide that leans towards the player on a table, under a lamp. From the edge nearest the player up:

| Where | What is there |
|---|---|
| Along the front | `PLAY`, `REC`, `CLEAR`; the four `BAR` buttons, `LENGTH` and `FOLLOW`; `GHOST` and `ACCENT`; `ROLL`; a wide `FILL`. |
| The grid | Eight rows, one for each voice, the kick nearest the player and the cymbal furthest. A row is, from the left: the pad that plays the voice (with its name on it, and beside it the key that plays it), its `M` (mute) and `S` (solo) pads, and its sixteen step pads in four beats. Every voice has its own colour, which is the engine's for the track, made more vivid. |
| Right of the grid | `VELOCITY`, `CHANCE`, `REPEAT`, `NUDGE`: what the pads show. |
| Over the grid | A running light for each column. |
| Top left | The screen, standing up. |
| Top middle | The eight knobs of the chosen voice, in two rows of four, laid out as their places on the screen are. |
| Top right | `KIT`, `TEMPO`, `SWING`; `KNOBS` < >, `ROLL` (how fast), `FILL LEN`. In the far corner, furthest from the hands, the red `WIPE DRUMS`. |

The keys of the computer keyboard are printed in green where they act.

### Writing a beat

The pads show one bar. Each pad is a step of its voice.

| Do this | And this happens |
|---|---|
| Press an empty pad | A hit is put there. With the loop stopped it is heard at once; playing, it is heard when the playhead gets to it (since the polish round after iteration 7, the user after playing: "it play the notes when you add them, that should be silent, the note should play on it's next tick"), and so is a hit changed with a press or the wheel. |
| Press a pad that has a hit | The hit is taken away. |
| Drag up or down on a pad, or turn the wheel over it | Its hit gets louder or softer. Dragging up from an empty pad puts a hit and sets how hard it is in one go. |
| Hold `Shift` and press | An accent (velocity 127). On a hit that is not one, the press makes it one. |
| Hold `Ctrl` and press | A ghost note (velocity 45), the same way. |
| Slide along a row | From an empty pad, every pad passed gets a hit. From a pad with a hit, every hit passed is taken away. |
| Hold a pad down without moving | Its hit is chosen and not taken away: the screen shows it. |

`ACCENT` and `GHOST` are Shift and Ctrl that stay on, for a hand that is only on the mouse; `C` and `V` step between ghost, plain and accent. They also set how hard the voices are played by hand.

A pad shows everything about its hit at once: the harder the brighter (an accent is nearly white and blooms), cut into blocks if the hit repeats, hollow if it only plays sometimes, and lit towards the right or the left if it is late or early. The pad under the playhead is lifted, and a hit flashes with the sound of its voice as it fires, so a hit that the dice left out does not flash.

### What a hit has: the four views

`VELOCITY`, `CHANCE`, `REPEAT` and `NUDGE` (or the keys `1` to `4`) turn the pads into a picture of that one thing, and the empty pads take the colour of the view. In a view:

| | The pads show | A press on a hit steps it through | Drag and wheel |
|---|---|---|---|
| `VELOCITY` | a bar as tall as the hit is hard | plain (100), accent (127), ghost (45) | up and down, 1 to 127 |
| `CHANCE` | a bar as tall as the hit is likely | 100%, 75%, 50%, 25% | up and down, 1 to 100% |
| `REPEAT` | the pad cut into as many blocks as the hit is hit | x1, x2 (the screen: `FLAM`), x3 (`DRAG`), x4 (`ROLL`) | up and down, 1 to 8 |
| `NUDGE` | a mark in the middle of the pad, which grows to the right the later the hit is and to the left the earlier | on the grid, 20 late, 20 early | left and right (the wheel: up is later), 50 early to 50 late, in hundredths of a step |

- A press never takes a hit away in a view. A press on an empty pad still puts a plain hit.
- Pressing the lit button, or its key, goes back to the hits.
- **Held, a number key is a function button:** the view lasts while the key is down, and the pads go back to what they showed when it comes up. So `2` held and the wheel over a hit sets its chance without leaving the hits. A short tap switches the view for good.
- Changing one thing about a hit leaves the others as they were (`BeatWriter` passes the whole note back to `Music.put_note`).
- A new hit is always plain: certain, once, on the grid. Only how hard it is can be set beforehand.

### The voices

- **Play.** Press a voice's pad, or `A S D F G H J K` for the eight voices from the kick up. It is heard at once whether or not the loop runs, and the character's hand goes to the pad. Playing a voice also chooses it.
- **Roll.** `ROLL` (or `Q`) stays on. While it is on, a held voice rolls at the rate of the `ROLL` knob (`Z` and `X`: slower, faster): `1/4` to `1/64`, triplets among them.
- **Record.** With `REC` and `PLAY` both on, what is played is written into the pattern by `Music`: a hit on the nearest step at the velocity it was played with, a roll hit by hit (or as repeats, for the fast rates). A roll at `1/16T` cannot be written (a step holds one hit); the screen says so.
- **Mute and solo.** The `M` and `S` pads of each row; `M` and `N` on the keyboard do it for the chosen voice. A row that is not heard goes grey. Mute is saved with the song, solo is not (that is `Music`'s rule).
- **Choose.** Anything touched on a row chooses that voice; `Up` and `Down` move the choice. The chosen row is a little brighter, and it is the voice the eight knobs turn and `CLEAR` empties.
- **Clear.** `CLEAR` (or Backspace) twice takes every hit of the chosen voice away, in every bar.

### Knobs

The eight voice knobs are the chosen voice's. Their first page is the same eight things for every drum:

| Knob | Turns |
|---|---|
| Sound | the voice's sound, from the patches there are for that drum (`[` and `]` step it too). Played when changed, if the loop is stopped. |
| Level | `level` |
| Tune | the drum's `pitch`, or `tone` for those that have no pitch (hats, the cymbal, the clap) |
| Decay | `decay`, or the snare's `noise_decay` |
| (its own name) | one knob of character: `drive` for kick and tom, `noise` for snare and percussion, `sharp` for the clap, `metal` for hats and the cymbal |
| Reverb | `reverb` |
| Swing | the voice's own `swing`, on top of the song's |
| Feel | the voice's `offset`: lazy (behind the beat) to rushed (ahead), shown as "lazy 12", "rush 8", "on beat", in hundredths of a step |

`KNOBS` < > (or `,` and `.`) goes on to further pages, which are every parameter the engine describes for the voice, as on the keyboard. Drag a knob up and down, or turn the wheel over it; Shift is finer; a double click puts it back. The place of the knob under the pointer lights up on the screen.

`KIT` flips every drum to another kit (`Kit.library()`), and leaves each voice's feel alone. `TEMPO` and `SWING` are the song's, the same ones the booth has. `ROLL` is how fast a held voice rolls and `FILL LEN` how many steps of the bar a fill takes.

### Bars, the playhead and the fill

- The four `BAR` buttons choose which bar the pads stand for and hold it; `Left` and `Right` do too. A bar the pattern does not have stays dark.
- `LENGTH` (or `B`) and then a `BAR` button, or a number key `1` to `4`, makes the pattern that many bars long. A new bar that is empty is filled with a copy of what was there; one that still has hits from before comes back as it was. See "Starting again, and the pattern's length".
- `FOLLOW` (or `P`) lets the pads follow the bar that is playing, which is how it starts. **While the pointer is on a step pad the page holds still**, so a pad never changes under a finger on its way down; it catches up when the pointer leaves the grid. The `BAR` button of the bar that is playing pulses, the one on the pads is lit.
- The running light over a column is lit while its step plays, and the pads of that column are lifted.
- `FILL` is a button to hold (`Enter` too): while it is down the end of every bar is one of the engine's fills, and the last steps of the bar, where the fill will be, turn amber on the pads. Nothing is written.

### The screen

Top line: the chosen voice and its sound, the kit, the tempo, the bar on the pads and how many there are (`BAR 1/2`), and a light for playing and recording. Under it on the left, the whole pattern in small: a row a voice, the kick lowest as on the pads, brighter the harder, paler with a chance, the bar on the pads picked out, the playhead. On the right, **what the hand is on**: for a hit, its voice and place ("SNARE 2.3.1": bar, beat, sixteenth) and its four values in the colours of their buttons ("127 ACCENT", "75%", "x2 FLAM", "+12 LATE"); for a knob its name and value; for a button what it does; with the hand on nothing, the hit that was last put or changed. Then a line with the page of knobs and what the pads show, and the eight places of the voice knobs with name, value and a bar. The small pattern is a little lighter as far as the pattern goes. With `LENGTH` lit the screen says `LENGTH  2 BARS`, `press a BAR button: 1 to 4`; while the red button is armed its question covers the pattern and the hand.

### Lights

Every pad is lit from what is written, from whether its voice is heard (`Music.is_audible`) and from how loud the voice is right now (`Music.level`). The voice pads flash with their voices. `PLAY` and the bar buttons pulse on the beat; `REC`, `ROLL` and `FILL` light while they act. Round the foot of the case a strip jumps with the kick. On the back, which faces the room, there is a light for each voice that flashes with it, and under the table a glow in the colours of what is playing.

All 152 pads are one `GearPadField`: one mesh, lit by a colour and four numbers a pad, and only what changed is sent to the renderer. Lighting the whole machine is about 0.4 ms of script a frame (measured headless with the lo-fi song playing: 0.38 ms for `DrumLights`, 0.1 ms for the field).

### Keys

| Key | Does |
|---|---|
| `A S D F G H J K` | Play the voices, kick to cymbal. With `ROLL` on, roll while held |
| `Shift`, `Ctrl` (held) | Accent, ghost: for a press on a pad and for a played voice |
| `C`, `V` | New hits softer, harder: ghost, plain, accent |
| `1` `2` `3` `4` | The pads show velocity, chance, repeat, nudge. A tap switches, a hold shows it while held. With `LENGTH` lit: that many bars |
| `B` | `LENGTH` on, off |
| `0` | `WIPE DRUMS`: twice takes every hit of every voice away |
| `Up`, `Down` | Choose the voice above, below |
| `M`, `N` | Mute, solo the chosen voice |
| `Left`, `Right` | The bar before, after |
| `P` | The pads follow the song, or not |
| `Q` | `ROLL` on, off |
| `Z`, `X` | A slower, faster roll |
| Enter (held) | Fill |
| Space | Play, stop |
| `R` | Record on, off |
| `[`, `]` | Previous, next sound of the chosen voice |
| `,` and `.` | Previous, next page of voice knobs |
| Backspace, Delete | Clear the chosen voice (twice) |
| Tab | Look up at the room, and back |
| `E`, Esc | Leave |
| Right mouse button | Look around |

### Part ids

The machine is `drums` to the tools: `tap=drums/step:1:4`. `step:V:C` is the step pad of voice `V` (0 the kick, 7 the cymbal: the song's drum tracks in order) on column `C` (0 to 15) of the bar on the pads. `voice:V`, `mute:V`, `solo:V`. `bar:0` to `bar:3`, `length`, `follow`, `play`, `record`, `clear`, `ghost`, `accent`, `roll`, `fill`, `wipe`. `mode:0` to `mode:3` (velocity, chance, repeat, nudge). `knob:0` to `knob:7` (the voice's: the far row is 0 to 3), `page:-1` and `page:1`, `kit`, `tempo`, `swing`, `rate`, `fill_length`.

`5:move_forward+,71:move_right+,221:move_right-,346:move_forward-,350:move_left+,395:move_left-,410:interact` walks to it and focuses on it (since iteration 4's package F it stands on the DJ stand, up the right-hand ramp; this walk is kept current in `CLAUDE.md`). `key=Shift+` and `key=Shift-` hold and let go of Shift.

### Decisions package C made

All first guesses, made to have something to try.

- **No knob for a hit's values.** Hardware has you hold a pad and turn a knob; a mouse is one finger. So a hit's values are set on its own pad, in a view of that value: a press steps through the usual settings, a drag or the wheel sets any. The number keys held are the "function button". Four knobs for the chosen hit were built first and taken out: they said nothing the pads did not, and cost a sixth of the width.
- **The kick is nearest the player**, the cymbal furthest, as in a drum rack or a piano roll. Hardware grids usually have the first track at the top.
- **Big.** 1.4 m by 0.8 m, pads 5.2 by 4.6 cm: about 45 by 38 pixels in the focused view, and the pointer hits a pad anywhere up to the next one.
- **A short, still press takes a hit away.** Shorter than 350 ms and moving less than 8 pixels. Longer chooses the hit; further is a drag.
- **Up and down is the value, along the row is painting.** The first 8 pixels of a drag decide which.
- **A pad shows all four values at once** when no view is on, so flams, late hits and maybe-hits can be seen in the beat itself.
- **Accent 127, plain 100, ghost 45.** The screen calls 115 and up an accent and 60 and down a ghost.
- **Flam, drag, roll are x2, x3, x4 and up**, a drummer's names. The engine's repeats are evenly spaced and all as loud as each other, so the "flam" is two even strokes inside the step, not a soft grace note just before the hit. A real flam would be an engine change.
- **Nothing sticks but how hard.** A new hit is certain, single and on the grid, whatever the last one was.
- **A new hit is always heard**, also while the loop plays, so the hand always gets a sound.
- **The pads follow the song and hold still under the pointer.** The alternative is no following until asked.
- **`ROLL` stays on; `FILL` has to be held.** `FILL` cannot be locked on.
- **`CLEAR` empties the voice in every bar**, not only the bar on the pads.
- **The first page of knobs is chosen by hand** (the table above), and the same for every drum, so the hand learns it. Everything else is on the pages after it.
- **`KIT` is a knob**, as the user's first description had it ("a few knobs to change feel, bank sound").
- **Tempo and the song's swing are on the machine**, though they belong to the whole song. Key, loading and saving are not: those are at the booth. (The pattern's length and the red button were added later, on both instruments.)
- **The machine has its own chosen voice**, apart from the track the booth is pointed at.
- **"THUMP 8 / BEAT ENGINE"** is printed on it. A placeholder: gear has a name on it.
- **The back is for the room:** eight lights, one a voice. From the dance floor that and the glow under the table are what is seen of it.
- **The room's moving lights dim to a fifth in the focused view** of any instrument (see "Things to know"). A change to the test room, made because a beam crossed the pads once a bar.
- **The screen is drawn at 560 by 240** for a sheet that covers about 500 by 210 pixels: a little denser than the keyboard's rule, so its 17 pixel text is about 15 on screen.
- **Mute, solo and the views stay as they are on leaving.** Held things (a roll, the fill, a held pad) are let go.

Not built: copying a bar, moving a hit, undo, saving a kit or a sound, a hit that is a real flam, a second hit on one step (so a `1/16T` roll is not recorded), swing on rolls, per-step sound changes, random variation, a choke shown on the pads.

### Where it is in the code

`src/gear/drums/`: `DrumMachine` (what the parts and the keys do), `DrumBody` (the object and where every part is), `DrumLights` (how it is lit, every frame), `DrumScreen` (what the screen draws), `StepHand` (what a press, a hold, a drag, a slide and the wheel do to a step pad), `BeatWriter` (changing a hit, through `Music`), `DrumKnobs` (the pages of voice knobs) and `FeelDial`. From the framework: `GearPadField`, `BarPager`, `WipeButton`, `PickDial`. Tests: `tests/test_the_drum_machine.gd` (named to sort after `test_music.gd`), and `tests/test_wipe_and_length.gd` for the red button and `LENGTH`.

### What package C changed in the keyboard

- Its three note knobs keep a note's nudge and repeat (they wrote the note back without them). There is a test.
- `StepWriter` keeps the bar on show in a `BarPager`. One thing behaves differently: when the song stops, the pads stay on the bar that was playing instead of going back to the bar last asked for.
- `KeyboardBody` and `KeyboardScreen` use the shared helpers (`Shapes.wedge`, `GearLook.lamp`, `GearLook.print_at`, `Gear.dial_cell`); its tests use `GearCase`. Nothing about how it looks or plays changed.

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

- [x] A. Drum engine and the song model (2026-11-26). Eleven tracks, nudge and repeat on every note, swing, offset and mute per track, the hat's choke, the fill, the live roll and two kits, through the binding and `Music`; the game's song lists the engine's tracks. Verified by tests (Rust and through Godot), renders and numbers, and by screenshots of the room and the flat panel. Nobody has listened to any of it. The reference is "As built by package A" above.
- [x] B. The gear framework and the keyboard (2026-11-25). See "How to build an instrument" and "How the keyboard works".
- [x] Starting again and the pattern's length, on both instruments (2026-11-26). The red `NEW SONG` button and `LENGTH`: see "Starting again, and the pattern's length". Verified by tests that press the real parts on both instruments and by screenshots of each state. Nobody has pressed them by hand. In iteration 4 the red button became `WIPE`: it empties the instrument it is on, not the song.
- [x] C. The drum machine (2026-11-26). See "How the drum machine works". All eleven items of the list are on it. Verified by tests that walk up to it and work its parts through the camera with real mouse and key events, and by screenshots of every state. Nobody has played it by hand or heard it: the size of things, the camera, every gesture and how a flam, a fill, a roll or a kit sounds from here are all still to be judged by the user.
