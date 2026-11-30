# f-project

A Godot 4.7 game, built mostly by agents with the user doing tweaking and taste calls.

**Read `docs/vision.md` first, then `docs/roadmap.md`** for where the work is and how to pick it up. The game is a groovebox inside a 3D world that reacts to the music. There is no game loop yet, on purpose. Much is still open: do not add enemies, scoring, goals or anything else the user has not asked for.

**How these instructions are kept.** This file holds only what holds wherever you work. Each area has a `CLAUDE.md` of its own (the index is at the end) with what is true there: what exists, its layout, commands and gotchas. Claude Code loads one by itself the first time you read or edit a file under its directory, with every `CLAUDE.md` between there and here (a file in `src/gear/pot/` brings `src/CLAUDE.md`, `src/gear/CLAUDE.md` and `src/gear/pot/CLAUDE.md`). Running a tool loads nothing: before you run `tools/shot.sh` or `tools/clip.sh` beyond the plain options, or plan, brief or review work in an area whose files you have not opened, read its file from the index. A new gotcha goes into the `CLAUDE.md` of the area whose code it is about, with a one-line pointer in any other area it bites; into this file only if it bites whatever you work on. Keep this file under 20 KB (30 KB at most) and each area's file under 40,000 characters: past that, a file loaded on demand is cut off.

What exists: a party in a level of plain data (the playground: a hall with a dance floor, 400 random alien guests dancing to the song and a raised DJ stand with the stage's two sides of instruments and the laptop; the studio, where you come in, with its easy instruments, a master for its song and a library of cartridges; a lobby), cartridges carried overhead through the crowd into the instruments, lights that are things carried from a store and hung in sockets where each joins the show on a bar line, things to grab and throw, a god mode panel (Tab) for everything the playground can do, and a Rust audio engine of 44 tracks behind `Music`. Anything new the game learns to do gets an entry in that panel, a few lines next to the feature (`src/god/CLAUDE.md`). Area by area, and how it came, it is in the area files (`src/CLAUDE.md` first); where the work is now, in `docs/roadmap.md`.

What comes next is the user's to say (see `docs/roadmap.md`); do not start it unasked. The instruments are left as they are while the user keeps using them; the groovebox core (engine, patterns, sounds) is picked up again from their feedback.

## Rules that hold everywhere

- Never play sound: the user is at this machine (agents hear with `tools/render.sh` and the numbers of `tools/clip.sh`).
- Never open a visible game window or pass `--visible` unless the user asks to watch. `tools/play.sh`, `tools/lab.sh` and `tools/launch.py` are the user's (an agent may run `tools/launch.py --print` and `--self-test`).
- `my_levels/` is the user's: an agent never writes there.
- One plain command per shell call: no chains (`&&`, `;`, a pipe into `tail`), no `rm -rf`, no `cp` or `mv` to outside the checkout, no script fed inline to an interpreter. Anything else makes the user approve a prompt on their phone. Read, Edit and Write for files; the project's tools as single commands; a helper script lives in the repository (`tools/`, `dev/`) or under `.shots/` and is run by its path.
- How anything in the 3D world moves, animates or feels: first ask "how does Big Walk do it?" (`docs/reference/big-walk.md`).
- Typed GDScript, art made by code, thin `.tscn`, `.uid` files committed (Conventions); no GPL, LGPL or AGPL under `audio/` (Gotchas).

## Commands

Always go through these scripts rather than calling `godot` directly. They refresh the import cache first; without that, a newly added `class_name` is unknown and unrelated scripts fail to parse.

| Command | What it is for |
| --- | --- |
| `tools/check.sh` | Format, lint, every script and scene loaded, every test, GDScript and Rust (about a minute and a half). Run after every change; `--fix` reformats first. |
| `tools/quick.sh` | At the desk: will the game still start? Formats and lints what changed, loads every script and scene, starts the game headless for 3 s (about 10 s). No tests. |
| `tools/tune.sh diff\|new\|list` | Desk mode's tuning file (`docs/desk-mode.md`): what it changes from the code's defaults, to bake in; a fresh one; every tunable number. |
| `tools/test.sh [--only FILE] [--test NAME]` | The Godot tests only, headless (`--repeat 20` for a flaky one, `--busy 40` as on a busy machine). |
| `tools/shot.sh [--frames 10,60] [--input ...] [--arg ...] [--realtime] [res://scene.tscn]` | The game run hidden, PNGs in `.shots/`: verify anything visual, then Read them. |
| `tools/clip.sh` | A clip with its sound, recorded hidden and silent (MP4), with a frame sheet, a waveform, a spectrogram and loudness to read. |
| `tools/bench.sh` | What the party costs with a crowd (`--against` another checkout): before and after a package that touches the crowd, the creatures or the room. |
| `tools/render.sh` | A song file rendered offline to a WAV, pictures and numbers: how an agent hears. `--describe` lists every engine parameter. |
| `tools/build.sh` | The Rust audio extension built into `bin/`, once after a fresh clone. |
| `tools/level.sh` | Levels without Godot's editor: `check`, `tidy`, `kit`, `scene`, `editor-check` (in `src/level/CLAUDE.md`). |
| `tools/audition.sh` | The listening page the user rates proposals on, which only the user opens (in `auditions/CLAUDE.md`). |
| `tools/make_songs.py`, `make_grooves.py`, `make_cartridges.py`, `make_song_cartridges.py` | The shipped songs, the Bop Pot's grooves and the found cartridges, rebuilt from what each script holds (edited there, not by hand). |

Every option, the `--input` and `--arg` reference, and where each instrument's ids and walks are: `tools/CLAUDE.md`.

For the user only:

- `tools/play.sh` — for the user only: the game in a normal window with sound (`--level=NAME` in another place; `--tune` with live tuning, `docs/desk-mode.md`).
- `tools/launch.py` — for the user only: a menu in the terminal that starts the game or the alien lab with any of its options (aliens, seed, the hall's lights, cosmetics, what the player wears, the lab's seed, recipe or alien, extra options), presets on Tab, settings kept in `.shots/launch.json`, back to the menu when the game closes. It reads the item and finish lists from `src/creature/item.gd`: a new option the game reads should get a line there. An agent may run only `tools/launch.py --print` (the command the saved settings give) and `--self-test`.
- `tools/lab.sh` — for the user only: the alien lab (making aliens, and recipes for them) in a window with sound. An agent looks at it with `tools/shot.sh res://src/lab/lab.tscn`; its `--arg`s and ids are in `docs/specs/06-alien-lab.md`, "As built".

## Layout

- `src/` — the game.
  - `music/` — `Music` (the autoload, the party's `SongPlayer`) and the song as data: songs, tracks, notes, patches, kits, cartridges as data, chords, sections, the list of songs.
  - `cartridges/` — cartridges as things: the library along the studio's walls, the crate of empties, the labels, the preview, looking through the shelf.
  - `gear/` — instruments as objects in the room: the parts, hands and slot they share, the keyboards (`keyboard/`), the drum machines (`drums/`), and a directory for each other instrument (`laptop/` with the studio's, `rack/`, `pot/`, `lug/`, `chord_bar/`, `crank/`, `choir/` the Mouth Choir, and `master/`, the studio song's master on the table in front of its sofa).
  - `groovebox/station.gd` — the booth (a `Focusable`) and the groovebox "hardware" on it, which only mirrors; sitting there opens the flat panel.
  - `ui/` — `Hud`, and the core groovebox played at the booth, whose dials, keys and drawing helpers the instruments reuse.
  - `creature/` — the kit every character is built with, what creatures wear, and the kit's description of every parameter.
  - `crowd/` — the guests: aliens, the bodies they borrow, where they stand and face, how they dance and look, near and far, the stars.
  - `lab/` — the alien lab: `AlienLab` (the scene's script), `LabPanel`, `LabStage`, `LabAlien`, `ValueEditor`, `RuleRow`, `LabSlider`, `LabChips`, `LabHistory`, `LabList`, `LabTheme`. See `docs/specs/06-alien-lab.md`.
  - `player/` — `Player` (steering, the jump, pushing what it walks into, being knocked along by what flies into it, floating; `player.grabber` is its `Grabber`), `PlayerBody` (a `Creature` from one hand-written recipe), `CameraRig`.
  - `props/` — things lying about that can be grabbed (`Thing`, `ThingPool`, `Grabber`), and the sandbox.
  - `lights/` — lights as things (iteration 13): the kinds of light, the store's stock, the sockets they are hung in, what each does in the show once it hangs.
  - `studio/` — the studio: its room, its song player, its door, its sound.
  - `guide/` — guided recipes (iteration 11): the sidekick walking the player through making music in the studio; a recipe as data, the facts it asks of the song, following it, the sidekick's dialogue box, the books a recipe starts from.
  - `god/` — the god mode panel (iteration 12, Tab on foot): one registry of entries that every feature adds itself to, the panel drawn from it, the toys, the tuned numbers as sliders, the glitches.
  - `level/` — the level kit (iteration 10): a level as data, its kinds of piece, the facts the game asks of it.
  - `room/` — the party's building, made from a level's pieces; everything in it that reacts to the song; the hall's light; the star spots' platforms.
  - `core/` — `Controls` (input actions), `Shapes`, `Layers`, and the autoloads `Gravity` and `Liftoff` (the low-gravity moment).
- `dev/` — dev-only code inside the engine: the screenshot and input autoload, the test runner, `Playground` (the playground's measures, for tests and tools), and scenes for looking at things (`rave.tscn`, `lineup.tscn`, `things.tscn`, `chords.tscn`, `level_sketch.tscn`).
- `levels/` — the game's own levels, as data (`playground.json`, the default; `shady_club.json`; `starter.json`, what a new level of the user's begins as), written the kit's way (`tools/level.sh tidy`), `levels/studios/` the studios (`studio.json`, today's: a studio is a level of its own a club's studio piece opens onto, iteration 18), and `levels/kit/`, the shelf: a scene for each kind of piece (`tools/level.sh kit`; a studio's in `levels/kit/studio/`). `my_levels/` — the user's own levels, a scene and its data each: theirs, never edited by an agent. See `docs/level-kit.md`.
- `guides/` — the guided recipes, a file each, plain data written by hand: a new file is a new recipe and a new book on the stand in the studio (`src/guide/CLAUDE.md`). Beside each, its words alone as a text file (`house-loop.txt`), which the user writes and `tools/guide_text.py load` reads back into the recipe.
- `tests/` — `test_*.gd` scripts extending `TestCase`; `tests/data/` holds song files that the game's tests and the engine's read.
- `tools/` — shell entry points. `tools/audition/` is the listening page (plain HTML, CSS and JS, no build), served by `tools/audition.py`.
- `auditions/` — invisible to Godot: proposals for the user to listen to and rate, a folder a batch, and `feedback.json`, the user's verdicts.
- `factory/` — the song factory's (`docs/song-factory.md`): `categories/<category>/songs/<song>/` holds `song.json` and `about.json` (`{"title", "category", "verdict", "made"}`), read by the game's list of songs as they are (thrown ones left out, waiting ones marked NEW). Adding a song to the game is writing such a folder. `studio-loops/` has package H's two loops.
- `songs/`, `patches/<kind>/`, `kits/`, `cartridges/<genre>/`, `grooves/` — the shipped songs, sounds, drum kits, found cartridges and the Bop Pot's grooves, JSON made by the scripts in `tools/` (the player's own go to `user://`).
- `aliens/` — saved aliens (`singles/`) and recipes for aliens (`recipes/`), JSON by parameter name, made in the alien lab.
- `words/` — `instruments.txt`: a plain line of what every control and engine knob does, shown beside its name under the pointer; the user's to rewrite, read by the game as it is.
- `audio/` — Rust workspace, invisible to Godot (`.gdignore`).
  - `audio/core` (`groovebox-core`), the engine, pure Rust; `audio/godot` (`groovebox-godot`), the thin binding that exposes `GrooveboxStream`.
- `groovebox.gdextension`, `bin/` — how Godot finds the built extension. `bin/` is build output, not committed.

## The music contract

Three layers, and each only talks to the next:

1. **`Song`** is the data: tempo, swing, the key, a `Track` for each of the engine's tracks with its sound, and its sections (a pattern for every track, a chord progression, bars, mutes and changes over time). The functions on `Song` and `Track` that change it do not tell the engine.
2. **`Music`** (autoload) owns the song, pushes it to the engine and publishes what is being heard (`step`, `bar`, `level(track)`, `pitch(track)`, `deck(name)`, `chord()`, where a song of sections is...). It is the only code that touches `GrooveboxStream`. It is the party's `SongPlayer`; the studio has another (`main.studio.music`) with the same interface, and `main.music_at(point)` says which is heard where.
3. **The world** reads `Music` every frame and never anything else. A new reactive object is a node whose `_process` reads those values; see `src/room/` for examples.

Read anything, change only through `Music` (or the song player an instrument was made with): whatever plays or edits calls it (`note_on`, `put_note`, `set_param`, `hand_over`, `set_progression`, `write_notes`...). The contract in full, its functions and the specs that document them, what `Music.level` measures and the tracks: `src/music/CLAUDE.md`. What each thing in the room follows: `src/room/CLAUDE.md`.

## Conventions

- Typed GDScript everywhere. An untyped declaration is a compile error in this project.
- All art is generated by code: `_draw()`, shaders, particles, procedural meshes and animation. Do not add image or model assets without asking.
- Keep `.tscn` files thin and build node trees in code where practical. Hand-edited scene files are easy to corrupt.
- Commit the `.uid` files Godot creates next to scripts.
- "Helping wheels" (narrower knob ranges, guard rails) belong to the game, never to the engine, which takes physical units (Hz, 0 to 1) and stays neutral. There are none at the moment: the core groovebox shows the engine's own ranges, and `Param` maps them to knob travel.

## Gotchas

- A shell loop that waits for a check by its name, `until ! pgrep -f "tools/check.sh"; do sleep 5; done`, never ends: `pgrep -f` matches the loop's own command line, which holds the same words. Run the check in the background and wait for it to finish, or wait on its PID, or write the pattern so it cannot match itself (`pgrep -f "[t]ools/check.sh"`). Several such loops were left sleeping for hours.
- Godot exits 0 on most script errors. The scripts detect errors by reading the output, so a new way of running the engine needs the same treatment.
- `--headless` cannot render, so screenshots need a real window. `tools/shot.sh` opens it on a hidden Hyprland special workspace (`special:agent`). The user works on this desktop: never launch a visible game window yourself, and never pass `--visible` unless they ask to watch.
- A hidden window is never asked to draw the next frame, so a game started there with vsync on hangs forever. `tools/shot.sh` passes `--disable-vsync`; anything else that runs the game hidden must too.
- The audio engine always runs in real time. A plain `tools/shot.sh` run races ahead of it, so music-driven visuals barely move between frames; pass `--realtime` for those.
- Godot reports the playback of any stream still playing at exit as a leaked instance, and the tools treat that as an error. Anything that quits the game must `await Music.shut_down()` first (the dev tools and the window's close button do).
- No GPL, LGPL or AGPL code or crates under `audio/` (the game may be sold). `tools/licenses.py` enforces it for crates; it cannot see copied code.
- A GDScript runtime error aborts the current function without throwing. A test that crashes can look like a pass, which is why a test with no assertions counts as a failure.
- `Music` reports problems (an unknown parameter, a song file that had to be clamped) through its `warned` signal and a printed line starting `music:`. Those lines in the test output are tests provoking them on purpose.
- Tests that write files write to `res://.shots/tests/` (ignored by git), never to `user://`, which is outside the project, and each test file in a folder or under names of its own: the files run at the same time. (Each test process has a `user://` of its own as well, an empty folder thrown away afterwards: `tools/test.sh` sets `XDG_DATA_HOME`.)
- Each test file runs in a Godot process of its own (`tools/test.sh`), so the order of the files means nothing and no file sees what another did; the tests of a file run in the order they are written, in one process, or in a few when the file is long (each process getting some of them, still in that order). So every test must pass when it runs first in a fresh game: `tools/test.sh --only file --test name` runs it that way. A test that runs first meets the game as it boots: `Music` has heard nothing yet (`Music.frames_heard` is 0, and every level and voice count reads 0 though the boot song is about to sound; `MusicCase._silence` waits for it), and the reverb of the boot song's first notes rings on the master bus for a second or more (`MusicCase._start(song, true)` waits for the bus to be quiet).
- A test waits a length of time by the clock on the wall, `await wall_seconds(0.3)` (`TestCase`), never `get_tree().create_timer`: that counts the game's time, which runs ahead of the wall's while the game catches up after a slow frame. A timer of 0.15 s started as the game booted was over in 13 ms, and one of 0.3 s started in the frame a test built the room in, in 110 to 230 ms: the audio had not been mixed yet.
- The guests are different every time the game starts, in tests too: a test or a screenshot that depends on who is in the room, or where, fixes them first (`main.alien_seed = N` before the game enters the tree, `crowd.populate(count, seed)` after it, or `--arg alien-seed=N`). Nobody stands on the stand and no way through the crowd is kept free, so a walk that must arrive starts on the stand (`Player.stand`, `rave-place`). The whole gotcha, and how many guests a test should have, are in `src/crowd/CLAUDE.md`.
- The game's font has letters, digits and punctuation only: no arrows or symbols. Lettering on gear uses words.
- A script run with `godot -s` is compiled before the autoloads exist, so it cannot name `Music` or anything that does. The tools never do this; use a test or a scene.
- Things are never made with `Thing.new` or freed: they come from a `ThingPool` (`pool.take(kind, place)`) and go back to it (`pool.park(thing)`). The room's pool is `main.sandbox.pool`. A parked thing is outside the tree, and only its pool frees it.
- gdlint allows a class 20 public functions and 1000 lines. `Creature` and `Alien` have exactly that many functions (an alien dropped in is `alien.place(spot, yaw, coming_from)`, not a function of its own), and `Crowd` is near the line limit (where guests may stand went out into `GuestFloor`, the floor's squares into `CrowdGrid` and the ranking into `NearAndFar` for that): something new to ask of them is a variable (with a setter if it has to act: `creature.fade`, `alien.eyed`) or replaces something.
- `Instrument` is at the linter's 20 public functions too: see `src/gear/CLAUDE.md`.
- `gdformat` never settles on a lambda of several lines inside a dictionary literal: every run copies the file's comments into it again, and `--check` fails for ever. Give the dictionary a named function instead.
- A number that can be tuned live (desk mode, `--tune`) is an UPPER_CASE `static var`, not a `const`, inside `# gdlint: disable=class-variable-name` comments: read it like a constant, never assign it, and do not use it where a constant is needed (another `const`, a default argument, a `match` pattern). The list of what is tunable, and how to add a number: `src/core/CLAUDE.md`.
- Do not edit scripts while `tools/test.sh` or `tools/check.sh` runs: each test process compiles the scripts as they are when it starts, against the class list the import made, and a class added meanwhile is unknown to them.

## Index: before you touch an area, read its file

| Before you touch | Read |
| --- | --- |
| Any of the game's code | `src/CLAUDE.md` (what exists; asking the level, the floor's height, nodes) |
| The song, `Music`, chords, sections, the list of songs, patches, kits | `src/music/CLAUDE.md` |
| The sounds: patches and kits as files, `Patch`, `Kit`, a sound heard without the song taking it, the synth's knobs of iteration 16 | `patches/CLAUDE.md` |
| Instruments: parts, hands, slots, keyboards, drum machines, the stage's sides, the camera square on to a face | `src/gear/CLAUDE.md` |
| The synthesizer's piano roll and big screen's pages; the drum machine's own | `src/gear/keyboard/`, `drums/` |
| The party's laptop and DAW, the studio's laptop and ARRANGE | `src/gear/laptop/CLAUDE.md` |
| The rack, the Bop Pot, the Lug, the Chord Bar, the Crank, the Mouth Choir, the studio's master, the cables from the easy machines | `src/gear/rack/`, `pot/`, `lug/`, `chord_bar/`, `crank/`, `choir/`, `master/`, `cable/` |
| The flat groovebox, the HUD, the dials | `src/ui/CLAUDE.md` |
| The guests: crowd, dances, gaze, stars, near and far | `src/crowd/CLAUDE.md` |
| Creatures' bodies, what they wear | `src/creature/CLAUDE.md` |
| The building, the hall's light, what reacts to the song | `src/room/CLAUDE.md` |
| Levels, the level kit (`levels/` too) | `src/level/CLAUDE.md` |
| Guided recipes, the sidekick, its books (`guides/` too) | `src/guide/CLAUDE.md` |
| The god mode panel, its registry of entries, the glitches | `src/god/CLAUDE.md` |
| The studio | `src/studio/CLAUDE.md` |
| Cartridges as things, the library | `src/cartridges/CLAUDE.md` |
| Things, the hands, the sandbox, physics | `src/props/CLAUDE.md` |
| Lights as things: the kinds, the store, the sockets, hanging one | `src/lights/CLAUDE.md` |
| The player, the camera | `src/player/CLAUDE.md` |
| The alien lab | `src/lab/CLAUDE.md` |
| The words of what each control does (`words/`, `GearWords`) | `words/CLAUDE.md` |
| Input actions, gravity, the lift-off | `src/core/CLAUDE.md` |
| The audio engine (Rust) | `audio/CLAUDE.md` |
| Writing or running tests | `tests/CLAUDE.md` |
| Running a tool beyond its plain options | `tools/CLAUDE.md` |
| The dev scenes | `dev/CLAUDE.md` |
| Proposals for the listening page | `auditions/CLAUDE.md` |
