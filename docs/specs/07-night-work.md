# Night work: things every later iteration stands on

Started on the night of 2026-11-26 to 27, while iteration 5's last packages (F, the rack, and G, the shelf) are built. The user asked what could run overnight that is useful for every later iteration, for a project that still needs a lot of manual testing and experimenting. They chose these, with their notes:

> "1) yea sure" (faster, sturdier tests)
>
> "I like the idea of using the time to design a lot of sounds and instruments. And a web page with examples I can rate and give feedback to improve, discard or include into the game. I feel we can design the instruments hardware here too. Some basic idiot proof instruments and some complex ones like the ones we have now. And the sounds it can make. Including some wavetable instruments and sounds like Serum and a Serum instrument."
>
> "Yea performance is a big deal. I want to be able to have maybe thousand of aliens dancing and right now seems like that's too much. We need all kind of performance tricks for animations dancing moving etc to be able to do this."

A fourth idea, giving feedback and taking notes inside the game for agents to pick up ("like a meta game that helps me to build the game"), is to be talked through with the user first: see `docs/vision.md`, "Ideas, not decisions". Nothing of it is built tonight.

Nothing in this file changes how the game plays. Sounds and instruments made tonight are **proposals**: they go on the listening page, and only what the user keeps goes into the game, later.

## For every package

- **Read** `CLAUDE.md` first, all of it, then `docs/vision.md`, then this file (this section and your package), then what your package names.
- **Standing rules.** Never play sound. Never open a visible window, never pass `--visible`, never open a browser or any window on the desktop. Never run `tools/play.sh` or `tools/lab.sh`. The user works on this machine. Leave everything under `.claude/worktrees/` other than your own worktree alone. All art is code. No GPL, LGPL or AGPL code, ports or presets, and nothing taken from another product: Serum and the rest are studied for ideas only, and their wavetables, presets, names and looks are not ours to use. Never push. Never write into the user's save folder (`~/.local/share/godot/app_userdata/f-project/`).
- **The machine is shared tonight** by up to seven agents (12 cores). Anything timed is noisy: compare by alternating runs with `main`, several rounds, and say how noisy it was. A test that fails only under load is still worth knowing about: tell package N1's story in your report, don't fix it yourself unless it is yours.
- **Territory:** stay in yours (each package names it). Keep edits to `CLAUDE.md`, this file and `docs/roadmap.md` small, and list every edit outside your territory in your report.
- **Done means:** `tools/check.sh` passes on your branch, its tail pasted in your report; before handing back, merge `main` into your branch if it moved and run the full check again. Your package's boxes ticked here and an "As built by package Nx" section (how it works, decisions the user might overturn, what it costs, limits, what nobody has verified). `CLAUDE.md` updated for what the next agent needs (commands, layout, gotchas). One Status line here and one in `docs/roadmap.md`. Commit on your branch, the message ending with the session's two attribution lines (your brief gives them).
- **Report back:** what it is and how to use it, every decision the user might overturn, every edit outside your territory, what could not be verified, numbers, picture paths, the tail of `tools/check.sh`.

## N1. Faster, sturdier checks

Every agent runs `tools/check.sh` several times a package; it takes about seven minutes, mostly the Godot tests one after the other, and a few tests have failed only when the machine was busy (a chair below the floor in a lift-off test, in `test_together` and `test_the_room`; a hit counted twice, since fixed).

- [ ] Make the full check much faster without weakening it: for example the Godot tests split across several processes at once, and the Rust side beside them. Whatever order or sharing the tests rely on today (they share one `Music` and run in file order: see the gotchas) has to keep holding, or be made unnecessary.
- [ ] Find the flaky tests: run the suite many times, under load as well (the other agents provide some), and record what fails how often. Fix the causes, not with waits or retries; a cause in the game itself gets the smallest fix, listed.
- [ ] `tools/test.sh --only` and everything documented about the tools keep working; the timeout is right for the new speed.

Territory: `tools/check.sh`, `tools/test.sh`, the test runner in `dev/`, `tests/`.

## N2. A thousand aliens

The far goal is a rave of thousands of aliens. Today the room starts with 40 and has room for about 100 before the frame gets expensive (numbers are in the iteration 4 spec and in later packages' "What it costs").

- [ ] A benchmark that can be run again by anyone: the party with 40, 200, 500 and 1000 aliens dancing, the frame's cost split as far as can be (scripts, animation, physics, drawing, draw calls, nodes), written to a file, and a history kept in the repository so that any later package can see if it made things slower.
- [ ] Find where the cost is and use every trick that fits: aliens far away or out of sight animated less often or by the GPU (their dance worked out in the vertex shader from the song's beat), instancing (`MultiMesh`) and fewer draw calls, levels of detail, cheaper bodies, whatever the profile says. The parts limit of the global shader buffer (`project.godot`) is one wall to plan for.
- [ ] **The near look must not change**: an alien close to the player looks and dances exactly as now (compare pictures from fixed seeds before and after), and the fingerprints in `tests/data/kit_seeds.txt` stay as they are. Far aliens may be simpler if it cannot be seen from where the player can stand; show it side by side.
- [ ] Report the numbers before and after for each count, and how far towards a thousand at 60 frames a second (16.6 ms) it got.

Territory: `src/crowd/`, `src/creature/` and their shaders, `dev/rave.gd` (measuring), a new benchmark tool in `tools/`.

## N3. A wavetable synth in the engine

The user's "our own Serum version with wavetables, a sick hardware and screen with the waves dancing like in Serum" (iteration 5's notes). This package is the engine half; the instrument is designed on paper by N5 and built later.

- [ ] A wavetable oscillator for the synth tracks, in Rust, real-time safe like the rest (no allocation in `render`, output independent of block size, denormals flushed): a table of single-cycle frames, a position that morphs smoothly between them, band-limited so high notes do not alias, unison with detune and spread if it fits, and the position modulated by an envelope and an LFO (the synth's own, or new ones).
- [ ] Our own wavetables, made in code: from additive harmonics, formulas, waveshaping, morphs between basic shapes, vowel-like formants, whatever gives a good range. A named set of them, as data the engine is handed (the engine never touches files).
- [ ] Every new knob a line in `params.rs`, so `describe()`, song and patch files, the renderer's `--set`, and the core groovebox's encoders pick it up by name. A synth patch that does not use it sounds exactly as before (test it).
- [ ] Tests in Rust as for the rest of the engine; rendered examples read as spectrograms. A few example patches in `patches/synth/` only if they are needed for tests; sound design is N6's.
- [ ] Something the game can show later: the engine reports what the oscillator is playing (the frame at the current position, or enough to draw it), so that a screen can show "the waves dancing". Through `get_state()` or a call on the binding; documented in the iteration 2 spec's "Binding API" style.

Territory: `audio/core` (a new file beside `synth.rs`, lines in `synth.rs` and `params.rs`), `audio/godot` if the binding needs it, the renderer.

## N4. The listening page, and a first batch of sounds

A page in a web browser where the user listens to proposals one after the other and says, for each, **keep**, **improve** or **throw away**, with a note. Agents make proposals overnight; the user rates them in a few minutes; the next agents read the ratings.

- [ ] `tools/audition.sh` starts a small local web server (Python's standard library, nothing to install) and prints the address; the user opens it themselves. Agents never open a browser.
- [ ] The page: batches newest first; each proposal with its title, what to listen for, a player for each sound (with its spectrogram if there is one), its pictures, and the three verdicts and a note. Saved as the user clicks, into `auditions/feedback.json`, which is committed like any file. Quick to go through with the keyboard (next, play, keep, throw away). Plain, good-looking, made for listening, not a dashboard.
- [ ] **The format** every batch follows (N5 and N6 write batches too, before the page exists on their branches, so keep to it):
  ```
  auditions/<batch>/batch.json     the batch: {"title", "made_by", "date", "about", "items": [item, ...]}
  item: {"id", "kind": "sound" | "kit" | "cartridge" | "song" | "instrument",
         "title", "about" (what it is and what to listen for, a sentence or two),
         "audio": [file names in the batch folder, or under .shots/auditions/<batch>/],
         "pictures": [file names],
         "source": what makes it (a patch file in the batch folder, a song file, a script),
         "replaces": the game's file it would replace, if any,
         "tags": ["lofi", "house", "bass", ...]}
  auditions/feedback.json          {"<batch>/<id>": {"verdict": "keep" | "improve" | "throw", "note": "...", "at": "<ISO time>"}}
  ```
  `<batch>` is `<date>-<what>`, for example `2026-11-27-sounds`. Audio is MP3 (`lame` and `ffmpeg` are installed) and is not committed: every proposal can be made again from its source, by `tools/audition.sh --render <batch>` or a script named in the batch, into `.shots/auditions/<batch>/`. Pictures (SVG made in code) are small and committed.
- [ ] **A first batch of sounds** from the engine as it is: for the two genres of iteration 5 (lo-fi, house and deep house), basses, keys, chords, leads, pads, plucks, and drum kits; better versions of what package B found weakest (the guessed kalimba, vibes, marimba, bell, flute and ride, and the house low end, which may be too heavy); and a few wild ones (the user once named "a sick bass with a NES sound, a crazy lead synth"). Each played in a short musical phrase that shows it off (a bass line, a chord progression, a drum loop), not a single note. A proposal that replaces something in the game says so (`replaces`). Proposals are patch files in the batch folder, never in `patches/`.
- [ ] Every proposal has been looked at as a spectrogram and its numbers by the agent: nothing clipping, nothing silent, nothing that is plainly broken. The user judges the rest.

Territory: `tools/audition.sh` and whatever it needs under `tools/`, `auditions/`.

## N5. Instrument designs, on paper

The user: "We can design the instruments hardware here too. Some basic idiot proof instruments and some complex ones like the ones we have now. And the sounds it can make. Including some wavetable instruments ... and a Serum instrument."

- [x] A batch of instrument designs for the listening page (`auditions/<date>-instruments/`, in N4's format, kind `instrument`): each one a sheet drawn in code (SVG) of its faceplate as fantasy hardware (pads, keys, knobs, screens, lights, in the spirit of the drum machine and keyboard in the game, the Polyend Play+ and the Roland Fantom the user named), what each control does, who it is for, what it would need from the engine (what exists, what is missing), and how it would feel to play in the room (walk up, focus, the hands).
- [x] The range the user asked for: **simple, idiot-proof ones** (a few controls, impossible to make sound bad: think one-knob basses, chord buttons that only play good chords, a groove toy) and **deep ones** like the instruments in the game now, among them **a wavetable synth** with a big screen of the waves moving (the engine half is N3). Around ten in all, each different in kind, not ten keyboards.
- [x] For each, **the sounds it makes**, rendered with today's engine where it can (the wavetable one waits for N3; N6 renders it), and said plainly where it cannot.
- [x] Our own look, no copying: Serum and the rest are references for ideas only.

Territory: `auditions/<date>-instruments/` only (and a script in it that makes the sheets and sounds). Nothing in the game changes.

### As built by package N5

The batch is `auditions/2026-11-27-instruments/`, in N4's format: `batch.json` (ten items of kind `instrument`), three pictures a design (`<id>.sheet.svg`: the faceplate with every control numbered and what it does; `<id>.room.svg`: the instrument on the DJ stand, seen over it towards the crowd as the game's Tab view shows it; `<id>.card.svg`: the design in words), `designs.md` (all the words in one file, with what the wavetable designs need from N3), and `songs/` (the song files the sounds are rendered from). Nothing in the game changed; the folder has a `.gdignore`, so Godot does not import the SVGs.

`python3 auditions/2026-11-27-instruments/make.py` makes the pictures, `batch.json`, `designs.md` and the song files (about 15 s); `--sounds` also renders the twelve phrases with the game's engine (`tools/render.sh`) into `.shots/auditions/2026-11-27-instruments/<clip>.mp3`, with `<clip>.spectrogram.png` and `<clip>.waveform.png` beside each (a few minutes; `--only <id>` for one design's); `--png DIR` writes a PNG of every picture. The words are in `designs.py`, the drawings in `faceplates.py`, `faceplates_deep.py` and `room.py` on the helpers in `svgkit.py`, the music in `sounds.py`: edit there, never the outputs.

| # | Design | Kind | Plays | Sounds today |
|---|---|---|---|---|
| 1 | Chord Bar: seven chord buttons that only play the key's chords, voice-led, with colour (plain, warm, lush, floaty), rhythm and a strum strip | simple | keys | two phrases (lo-fi, house) |
| 2 | Lug: one dinner-plate knob from SUB to GROWL (fifteen parameters along one path) and eight pads that follow the chord | simple | bass | two phrases; the knob's path is real |
| 3 | Bop Pot: a round pot, four jelly blobs (boom, tak, tss, shake), one BUSY dial over hand-written grooves, a FEEL lever | simple | drums | two phrases (BUSY 1 to 5; FEEL) |
| 4 | Plonk Bars: wooden bars that are only the song's key, two mallets, four sounds, TWO MALLETS harmony | simple | lead | one phrase on four sounds |
| 5 | Wobble Stick: a sprung joystick through the wavetable and the filter, WOMP in time | simple | bass | a stand-in only (a filter wobble); waits for N3 |
| 6 | Tank: the deep wavetable synth, a glass tank of waves standing at its back, two oscillators, three envelopes, two LFOs, modulation patched with noodles | deep | any synth part | none: waits for N3, N6 renders it |
| 7 | Squelch 16: an acid bass sequencer of sixteen sliders (the line you see), slide, accent, up, five knobs, a DICE | deep | bass | two phrases (acid line, three dice rolls) |
| 8 | Mouth Choir: five alien heads that sing the chords, a VOWEL slider | in between | keys | none: needs vowels (N3's tables or a formant filter) |
| 9 | Grab-Loop: grabs a bar of the party onto tape and chops it onto sixteen pads | deep | a new sample track | none: the engine plays no recorded sound |
| 10 | Crank: a music box whose crank plays an arpeggio of the chord, in time | in between | lead | two phrases (four shapes; house glass) |

**Decisions the user might overturn.** The ten themselves, their names and which are simple. The guard rails of the simple ones live in the game, not the engine (the knob that moves fifteen parameters, the grooves written by hand, the chords that only fit), as `CLAUDE.md` asks. Each design plays one of the engine's eleven tracks, so today it would take a part from the party's instruments; all at once needs more tracks. A Tank sound is a synth patch with wavetable knobs, so cartridges stay one kind per part. Chord buttons carry words for how they feel (HOME, SOFT, DREAMY, HOPEFUL, TENSE, SAD, STRANGE) and the chord's name small. Rhythm choices are amber on every instrument, the computer's keys green, as on the gear. The phrases have a quiet beat (and chords or a bass) under the instrument, so it is heard in a song. The Chord Bar's voice leading (the stack nearest the last chord, rootless ninths over a low root), the Lug's path (Sub bass, Round bass, Pluck bass, a resonant rubber and a growling Reese, frequencies moved on a log scale), the five lo-fi grooves of BUSY, the DICE's rules and the music box sound are first guesses written in `sounds.py`. The room pictures are drawn in SVG, not made in the engine.

**What it costs.** Nothing in the game. The pictures are 2.1 MB of SVG in all (the room pictures 100 to 215 KB each, the crowd and the floor; the cards about 13 KB). The phrases: master peaks 0.48 to 0.80, about -24 to -33 dBA to the ear (the shipped songs are -27 to -30); each was looked at as a spectrogram and its numbers.

**For N6.** The Wobble Stick's real sound (the stick through a table, WOMP at 1/4, 1/8, 1/16, 1/8T), the Tank's demos (glassy lo-fi keys, a house bass whose wave moves with every note, a pad sweeping the whole table over four bars, a wide unison lead) and, if N3 has vowel tables, a first Mouth Choir (a chord held with the vowel swept). What each needs from N3 is at the top of `designs.md`.

**Not verified.** Nobody has heard a phrase or seen the pictures on N4's page, which is not on this branch: the batch follows the format in this file, and the spectrograms are named `<clip>.spectrogram.png` beside the MP3, a guess at what the page looks for. The SVGs ask for Open Sans (Noto Sans and DejaVu Sans after it); a browser without them falls back to its own sans. The renders of today's engine stand in for the instruments' own behaviour: the Lug's knob is sections of two bars with its path at five points (a hand would turn it smoothly), the Squelch's cutoff steps up every two bars, the Crank's arpeggio is written as notes.

## N6. Wavetable sounds (after N3 and N4 are merged)

- [ ] A batch of wavetable sounds for the page: basses, leads, pads, plucks, for lo-fi and house and beyond, each in a short phrase, using N3's tables and modulation; and the demo sounds of N5's wavetable instrument.

Territory: `auditions/<date>-wavetables/`.

## Order

N1, N2, N3, N4 and N5 start at once, each in its own worktree; F and G of iteration 5 are still running beside them. N6 starts when N3 and N4 are merged. The lead merges each when it hands back and the full check passes on `main`; N2 is merged only if the near look is unchanged, otherwise it waits on its branch for the user.

## Status

- 2026-11-27, night: N1 to N5 started.
- 2026-11-27: N5 done on its branch: ten instrument designs on paper (`auditions/2026-11-27-instruments/`), five simple, two in between and three deep among them the Tank, each with a faceplate sheet, a picture on the DJ stand and its words, and twelve phrases rendered with today's engine for seven of them. See "As built by package N5". Nobody has heard or seen any of it.
