# Night work: things every later iteration stands on

Started on the night of 2026-11-26 to 27, while iteration 5's last packages (F, the rack, and G, the shelf) are built. The user asked what could run overnight that is useful for every later iteration, for a project that still needs a lot of manual testing and experimenting. They chose these, with their notes:

> "1) yea sure" (faster, sturdier tests)
>
> "I like the idea of using the time to design a lot of sounds and instruments. And a web page with examples I can rate and give feedback to improve, discard or include into the game. I feel we can design the instruments hardware here too. Some basic idiot proof instruments and some complex ones like the ones we have now. And the sounds it can make. Including some wavetable instruments and sounds like Serum and a Serum instrument."
>
> "Yea performance is a big deal. I want to be able to have maybe thousand of aliens dancing and right now seems like that's too much. We need all kind of performance tricks for animations dancing moving etc to be able to do this."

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

- [x] `tools/audition.sh` starts a small local web server (Python's standard library, nothing to install) and prints the address; the user opens it themselves. Agents never open a browser.
- [x] The page: batches newest first; each proposal with its title, what to listen for, a player for each sound (with its spectrogram if there is one), its pictures, and the three verdicts and a note. Saved as the user clicks, into `auditions/feedback.json`, which is committed like any file. Quick to go through with the keyboard (next, play, keep, throw away). Plain, good-looking, made for listening, not a dashboard.
- [x] **The format** every batch follows (N5 and N6 write batches too, before the page exists on their branches, so keep to it):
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
- [x] **A first batch of sounds** from the engine as it is: for the two genres of iteration 5 (lo-fi, house and deep house), basses, keys, chords, leads, pads, plucks, and drum kits; better versions of what package B found weakest (the guessed kalimba, vibes, marimba, bell, flute and ride, and the house low end, which may be too heavy); and a few wild ones (the user once named "a sick bass with a NES sound, a crazy lead synth"). Each played in a short musical phrase that shows it off (a bass line, a chord progression, a drum loop), not a single note. A proposal that replaces something in the game says so (`replaces`). Proposals are patch files in the batch folder, never in `patches/`.
- [x] Every proposal has been looked at as a spectrogram and its numbers by the agent: nothing clipping, nothing silent, nothing that is plainly broken. The user judges the rest.

Territory: `tools/audition.sh` and whatever it needs under `tools/`, `auditions/`.

### As built by package N4

**Starting it.** `tools/audition.sh` serves the page on `http://localhost:8765/` (the next free port if that one is taken; `--port` for another), on this machine only, and prints the address. It opens nothing and plays nothing: the user opens the address. Ctrl+C stops it. The audio has to exist first: `tools/audition.sh --render 2026-11-27-sounds` (about two and a half minutes on a busy machine).

**The tool** (`tools/audition.py`, Python's standard library only, behind `tools/audition.sh`):

- serving: the page (`tools/audition/`: `index.html`, `style.css`, `app.js`, no build, no outside requests), `GET /api/batches` (every batch as the page shows it, newest first by `date`, then folder name; a batch whose `batch.json` cannot be read is listed with its error), `GET /api/feedback`, `POST /api/feedback` with `{"key": "<batch>/<id>", "verdict"?, "note"?}`, and the files of a batch at `/files/<batch>/<name>`, looked for in `auditions/<batch>/` and then `.shots/auditions/<batch>/`, with byte ranges. A `source` outside the batch folder is served only if some batch names it.
- `--render BATCH [--only TEXT] [--stats] [--jobs N] [--keep-wav]`: every song file in the batch's `songs/` folder becomes `<name>.mp3` (192 kbit/s) and `<name>.spectrogram.jpg` in `.shots/auditions/<batch>/`, with the renderer's numbers in `<name>.txt` (every track's with `--stats`). A song file may carry `"audition": {"tail": 2.5, "bars": 6, "seed": 7, "args": [...]}`, which is taken out before the renderer sees it. Then a `render.sh` or `render.py` at the top of the batch, if there is one, is run with the batch folder and the output folder as its two arguments (for a batch that makes its sound another way). It prints a line per song: length, peak, A-weighted level, and a warning at the ceiling (peak 0.98) or nearly silent (under -50 dBA).
- `--check [BATCH]`: the batch against the format (fields, kinds, unique ids, pictures there); audio not rendered yet is a note, not an error.
- `--self-test`: a server on a scratch folder, tried as the page uses it (listing, a file and part of one, a verdict and a note written to the file, refusals). A second.
- `--page-test`: the page itself, driven in headless Chromium through the DevTools protocol by `tools/audition/test.mjs` (Node, no packages), on a made-up batch of three proposals in a scratch folder: every key, verdicts and notes reaching the scratch `feedback.json`, the A switch, waveforms where there is no spectrogram, a proposal with only a picture, an address opening a proposal, no errors on the page. Chromium runs muted and the page's audio is replaced by an offline one before it loads, so nothing can sound. About ten seconds. Run it after changing anything in `tools/audition/`. Neither test is in `tools/check.sh` (N1's territory); both could be, the page test only where Node and Chromium are installed.
- `--auditions DIR --rendered DIR`: serve or render another folder, for trying the page without touching `auditions/feedback.json`.

**N5's batch** (`2026-11-27-instruments/`, written before the page existed) passes `--check`, shows on the page with its sheets full width and its phrases as takes ("Lofi", "House"), and `tools/audition.sh --render 2026-11-27-instruments` makes its audio from its `songs/` folder like any other batch's.

**What the format gained, all optional, so batches written before the page still work:** an item may have `"group"` (a heading the page puts it and the items after it under: "Lo-fi · bass"); an audio file named `<name>.now.mp3` (or ending `-now`) is "Now in the game", the other side of `<name>.mp3`; an audio file `x.mp3` has its spectrogram in `x.spectrogram.jpg` (or `.png`, `.webp`, `.svg`) beside it, and without one the page draws its waveform; `replaces` is `null` when there is nothing to replace. A take is labelled "Proposal" when its file is named after the item, else by what is left of its name (`wavetable-pad-demo2.mp3` in item `wavetable-pad` is "Demo2").

**The page.** One proposal at a time, big: where it is (batch, group, "12 of 45"), its title, what to listen for, its tags, a round play button, its takes as a switch, the spectrogram as the place to click (it plays from there; the part still to come is a little darker, a white playhead runs over it), what it would replace and what it is made from (a link to the patch file), its pictures full width, the three verdicts and a note. On the left the batches, newest first, each with a thin bar of how many are kept, sent back and thrown, and its proposals under their groups, each with a dot in its verdict's colour (thrown ones struck through) and a mark for a note. Dark, quiet, nothing that moves but the playhead. The keys:

| Key | |
|---|---|
| Space | play, pause |
| J, down | next proposal, and it starts playing |
| K, up | the one before |
| U | next one without a verdict |
| A | the other take, at the same place (proposal and "now in the game") |
| left, right | 3 seconds back, forward (10 with Shift); R from the top; L loop |
| 1 | keep, and on to the next after a moment |
| 2 | improve: the note opens; Enter saves it and goes on |
| 3 | throw away, and on to the next |
| 0, Backspace | take the verdict back |
| N, Enter | write a note: Enter saves and goes on, Shift+Enter is a new line, Esc leaves it |
| ? | every key |

Every take of a proposal is decoded ahead (the next proposal's too, while this one plays) and started together, each through its own gain with only one heard, so a sound starts at once and A switches with a 6 ms crossfade at exactly the same place. Each verdict is posted the moment it is given; a note 0.5 s after the last key, on leaving it, on moving on, and if the tab closes with one unsent (`sendBeacon`). The server writes `auditions/feedback.json` whole each time (to a temporary file, then renamed), read again first so two tabs never undo each other, sorted, two spaces, so it diffs cleanly when committed. An entry has `verdict` only once one is given, `note` only if there is one, and goes when both are taken back. The address names the proposal (`#2026-11-27-sounds/kalimba`), so a reload, or a link from an agent, opens it.

**The first batch** (`auditions/2026-11-27-sounds/`, "Sounds, first batch"): 45 proposals, 65 new patches and 6 kits, made by `make.py` in that folder, which writes the patch and kit files in the game's own formats (`patches/<kind>/`, `kits/`), a song file per phrase (`songs/<id>.json`, and `songs/<id>.now.json` for 23 of them) and `batch.json`. Each new patch is written as the game's closest patch ("base") with its changes, so what is new is easy to read; a kept one is copied into `patches/` or `kits/` as it is. Every phrase plays the proposal alone for two bars and then from the top with a quiet band of the game's own sounds (drums, and the chords or the bass), so it is heard bare and in a mix; kits play their beat for four bars. Lo-fi phrases are in C major over the boot song's changes (Dm9, G13, Cmaj9, Am9) at 80 with the lo-fi master (tape and all); house ones in A minor over Top four (Am9, Fmaj9, Dm9, G6/9) at 122 with the house master; the wild ones at 110 to 150 on a clean master.

| Group | Proposals |
|---|---|
| Lo-fi · keys and pads | Suitcase Rhodes (auto-panning electric piano; A is Dusty keys), Felt piano, Wurly, Tape organ, Dusk pad (A is Warm pad), Soft pluck, Music box |
| Lo-fi · bass | Thumb upright (would replace Mellow bass), Felt sub, Fingered electric bass (slides), Sliding 808 |
| Lo-fi · leads | Kalimba, again; Motor vibes; Flute, with breath (each would replace B's); Warped cassette lead |
| Lo-fi · drums | Vinyl kit (A is Dusty), Brushes (A is Tape), Lo-fi ride (would replace Dusty ride) |
| House · the low end | The low end, lighter (kick and sub together; would replace the Deep kit's kick and the Sub bass), Deep kick, lighter, Round sub, lighter |
| House · bass | Velvet FM bass, Acid line |
| House · keys and pads | Chord memory, warmer (would replace Deep stab), Club organ (House organ), Piano house, Deep Rhodes (Velvet keys), Silk pad (Warm pad), Dub chord |
| House · leads | Marimba, again; Glass bell and Soft bell (two ways to the Dub bell); Glass pluck (Short pluck); Steel pan |
| House · drums | House ride (would replace Ride), Warehouse kit (A is Club), Hand percussion (A is Deep) |
| Wild ones | NES bass, Chip lead, Chip kit (a little console band at 150), Hoover, Crazy lead, Wobble bass, Alien chatter, Theremin |

**How they were checked.** Every phrase rendered and read as numbers (every track's peak, RMS, A-weighted level and energy by band, in `.shots/auditions/2026-11-27-sounds/<name>.txt`) and as a spectrogram, all 68 side by side on contact sheets, and the ones that replace something also alone, with a legend, against what they replace. What that changed: the Vinyl and Brushes kicks were mostly sub and 5 to 7 dB quieter to the ear than the kits they are heard against (pitched up, given body); the first 808 was mostly FM overtones, then one long note sliding about the whole loop, as every tie chained into the next bar (now struck on each beat it should be, sliding while still loud); the wobble sat in the sub (an octave up, the square beside the saw instead of under it); the theremin, music box, piano and organ were 3 to 8 dB hotter than the rest. **Every proposal with a "now" side is within about 1.5 dB of it to the ear**, so the louder one does not win by being louder (the comparisons were up to 5 dB apart before). Final mix numbers: peaks 0.54 to 0.80, -36 to -27 dBA to the ear, nothing near the ceiling, nothing silent.

**What the engine could not do, for the next round of sound design:** no pulse width (the NES pulse is two squares an octave apart, a three-step wave); no pitch envelope (an 808 drop, a zap or a tom sweep on a synth only by sliding between notes); one LFO per track (no vibrato with a filter wobble, no delayed vibrato on the flute); one 12 dB low-pass (no high-pass, band-pass or formants: no choir, no vowels); no decay that follows the key (a marimba or vibraphone rings as long high as low); the cymbal has no bell "ping" and one plain decay (a ride's wash cannot build); drum voices cannot be tuned per hit (one conga pitch per kit); no drive or crush on a track (the crusher is the laptop's, on everything).

**Decisions the user might overturn:** the key map, and that 1 and 3 move on by themselves while 2 stops for a note; that moving on starts the next one playing; the page being dark only; two bars alone then four with the band; a "now" side for new sounds that would not replace anything (Suitcase Rhodes against Dusty keys, the kits against the game's kits), labelled "Now in the game" all the same; levels matched to the ear rather than left at each patch's own; the optional `group` field; 8765 as the port; the JPEG spectrograms (magma, 30 Hz to 14 kHz, log); the names of the proposals.

**What it costs:** rendering the batch, 68 songs with every track's numbers, 2 min 20 s with four at once on a machine shared with six other agents; 25 MB of MP3 and 14 MB of spectrograms in `.shots/`. The page holds each take it has decoded in memory (about 8 MB for a 20 second phrase) and keeps the 18 most recent.

**What nobody has verified:** nobody has heard any of it. The page was driven by `--page-test` and, the same way, through this batch (45 proposals listed, a real phrase decoded, every key), and photographed; the server by `--self-test` and `curl`. Playback in a real browser with a sound card (how instant it feels, whether the A switch is clean to the ear), Safari and Firefox, and the narrow layout are unverified.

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
- 2026-11-27, night: N4 done on its branch: the listening page (`tools/audition.sh`, then open `http://localhost:8765/`) and a first batch of 45 sounds for lo-fi, house and a few wild ones, 23 of them with the game's current sound on the other side of A. See "As built by package N4".
- 2026-11-27: N5 done on its branch: ten instrument designs on paper (`auditions/2026-11-27-instruments/`), five simple, two in between and three deep among them the Tank, each with a faceplate sheet, a picture on the DJ stand and its words, and twelve phrases rendered with today's engine for seven of them. See "As built by package N5". Nobody has heard or seen any of it.
