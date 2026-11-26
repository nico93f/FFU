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

- [x] A. Drum engine and the song model (2026-11-26). Eleven tracks, nudge and repeat on every note, swing, offset and mute per track, the hat's choke, the fill, the live roll and two kits, through the binding and `Music`; the game's song lists the engine's tracks. Verified by tests (Rust and through Godot), renders and numbers, and by screenshots of the room and the flat panel. Nobody has listened to any of it. The reference is "As built by package A" above.
- [x] B. The gear framework and the keyboard (2026-11-25). See "How to build an instrument" and "How the keyboard works".
- [ ] C. The drum machine
