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

- [x] A benchmark that can be run again by anyone: the party with 40, 200, 500 and 1000 aliens dancing, the frame's cost split as far as can be (scripts, animation, physics, drawing, draw calls, nodes), written to a file, and a history kept in the repository so that any later package can see if it made things slower.
- [x] Find where the cost is and use every trick that fits: aliens far away or out of sight animated less often or by the GPU (their dance worked out in the vertex shader from the song's beat), instancing (`MultiMesh`) and fewer draw calls, levels of detail, cheaper bodies, whatever the profile says. The parts limit of the global shader buffer (`project.godot`) is one wall to plan for.
- [x] **The near look must not change**: an alien close to the player looks and dances exactly as now (compare pictures from fixed seeds before and after), and the fingerprints in `tests/data/kit_seeds.txt` stay as they are. Far aliens may be simpler if it cannot be seen from where the player can stand; show it side by side.
- [x] Report the numbers before and after for each count, and how far towards a thousand at 60 frames a second (16.6 ms) it got.

Territory: `src/crowd/`, `src/creature/` and their shaders, `dev/rave.gd` (measuring), a new benchmark tool in `tools/`.

### As built by package N2

The aliens near the camera are what they always were: nodes of their own, animated by `Creature` and `Dance` in GDScript, exactly as before. Every other alien is danced and drawn by the graphics card, with no nodes and no script: a compute shader does for all of them at once what `Dance` and `Creature` do for one, and six `MultiMesh`es draw their parts. With no more aliens than the near ones (48; the room starts with 40) nothing changes at all, and the pictures are the same pixel for pixel.

#### How it works

- **Near and far** (`src/crowd/near_and_far.gd`, `NearAndFar`, the crowd's `split`). Near: the `NEAR_MOST` (48) aliens nearest the camera or the player (one out of the picture counts as 2.5 times as far), and whoever anything is happening to (`Alien.calm` is false: hit, flinching, knocked over, carried, flat, stepping aside, walking back, getting up, floating with a body, eyed by the player's hands, lent a body). Near ones are built and the crowd runs them as before (every frame within 7 m of the camera, less often further off, `Crowd.NEAR` and the rest are unchanged). Everybody else is far. The line between the two is drawn again every 0.1 s; a near alien goes far only 1.2 times beyond it (no flicker), at most 4 come near a frame of their own accord (a build is a third of a millisecond), and anything that happens to a far alien makes it near at once (`split.near(alien)`, called by the crowd wherever it stirs one: a blow, a knock, a grab, something leaning on it). It also does the crowd's looking about that used to be `Crowd._rank` (how often each is run, who notices the player): only near aliens notice the player.
- **Built or not** (`Creature.built`). False frees every part of a creature (its nodes) and keeps its numbers; true builds it again from its recipe, standing at rest, posed in full once (eyes, antennae), and the crowd lets it take six steps of its dance at once so that it does not come in from a standstill. `Alien.calm` says whether nothing is happening to it. Neither class gained a public function (both were at gdlint's 20).
- **What the card needs of an alien** (`src/crowd/far_alien.gd`, `FarAlien`): read once off the alien while it is built and at rest: its body and dance as numbers (hip height, joints, shoulders, hips and feet, every number of its `DanceStyle` and `Dance`), and every part (blob, noodle, eye) as it hangs from its segment, with its paint. Arms and legs are kept as what they are made of, because the card lays them anew every frame as `Creature` does. Bodies bigger than 4 segments, 4 arms or 6 legs never go far (no random alien is).
- **The card** (`src/crowd/far_crowd.gd`, `FarCrowd`; `src/crowd/shaders/far_crowd.glsl`). Once a frame a compute shader runs in two passes. One thread an alien: the dance (`Dance.apply`, every groove, arm move, head move and accent), then the springs of `Creature._move_body`, `_move_head` (with its looking about and blinking) and `_move_arms` for an alien standing on its spot, kept from frame to frame on the card, so a far alien moves with the same lag and overshoot as a near one; then where each segment of its body is (`_frame_body`). One thread a part: where that part is, laid straight into its MultiMesh (`_place_legs`, `bend`), hidden while the alien is near. The MultiMeshes are drawn with copies of the three creature shaders that read their paint from the instance's colour and custom data (`far_blob`, `far_noodle`, `far_eye`). Every alien has a place on the card from the start, near or far, so it can go far at any moment in step with the song; the card only works while somebody is far.
- **Lift-off**: a far alien floats on the card (the spring `Alien._drift_alone` has, pushed on every kick) and comes down there; bodies go only to near ones. On the way down the crowd puts its far aliens back on their spots at once (as far as anybody else knows; the card brings them down in their own time).
- **The parts limit** (`project.godot`'s shader buffer, about 16,000 parts): only near aliens have parts with instance parameters, so it is never reached. A crowd that starts with more than 48 puts each far alien away as soon as it is made (`split.put_away`): a thousand are never all built at once. Main with a thousand ran out (about 3,000 parts undrawn, and errors).
- **The floor's grid** moved out of `Crowd` into `CrowdGrid` (`src/crowd/crowd_grid.gd`), and the ranking into `NearAndFar`: `Crowd` was at the 1000-line limit.
- **A pillar is never lent around a thing lying there** (`Crowd._crowds_a_thing`). In a packed crowd (a thousand in this room, two to a square metre) the things lying about cannot be laid out clear of the guests, and a pillar that appeared around one threw it across the room, which set the floor falling over itself for good: with a thousand, main had about 40 guests knocked over at any moment (and this branch 15 to 25 before the fix), and the crowd's physics script cost 2.6 to 4.3 ms; now none, and 0.1 ms. With 40 guests nothing changes (the sandbox lays things clear of them).

#### Measuring

- `tools/bench.sh` runs the party with 40, 200, 500 and 1000 aliens (crowd seed 3, the lo-fi song) from the door and from the stand, 240 frames to settle and 300 measured, and splits the frame: the physics frame (and of it the crowd's), the process frame (and of it the crowd's), what comes after (drawing and waiting for the card), the renderer on the processor and on the card as it times itself, draw calls, objects, triangles, nodes, and how many aliens are run every frame, near and far. `--rounds 3 --against PATH` alternates with another checkout round after round (the only fair comparison on a shared machine); `--record "what changed"` adds the middle of the rounds to the history, `docs/bench/crowd.tsv`. `--with rave-near=96` hands every run an argument. `dev/rave.gd` measures it (`rave-bench=WARM:FRAMES`).
- `--arg dance-clock=fixed` makes `DanceClock` a clock of its own (120 beats a minute counted in frames, every ear hit on every beat), so that pictures come out the same twice; with `--arg rave-stop=1` the room's lights hold still too. `--arg rave-near=N` sets how many may be near (0: everybody on the card; 100000: nobody), for side by side pictures of the same crowd both ways. `--arg rave-things=none` takes every thing away.

#### What it costs

`tools/bench.sh --rounds 3 --against` main (main with the benchmark, `2dd7896`), alternating, on this machine (Ryzen 5 5600, RTX 3060) while up to seven other agents worked: the load was 6 to 18 on 12 threads, so a run could differ from the next by half. The middle of three rounds, the best and worst round's frame in brackets. "Crowd" is the crowd's own script, process frame plus physics frame; "near" how many aliens are built (the rest are far). All of it is in `docs/bench/crowd.tsv`, with main's first single measure above it.

| Aliens | View | Frame, main | Frame, N2 | Crowd, main | Crowd, N2 | Near / far | Nodes, main / N2 | Draw calls, main / N2 |
|---|---|---|---|---|---|---|---|---|
| 40 | door | 8.0 ms (6.4 to 9.6) | 7.6 ms (5.5 to 10.9) | 1.4 ms | 1.4 ms | 40 / 0 | 3,690 / 3,691 | 1,168 / 1,169 |
| 200 | door | 16.4 ms (14.2 to 21.1) | 11.5 ms (7.5 to 16.0) | 6.3 ms | 3.0 ms | 51 / 149 | 7,412 / 4,143 | 1,254 / 1,000 |
| 500 | door | 28.8 ms (17.5 to 33.0) | 7.7 ms (6.7 to 14.7) | 11.4 ms | 2.6 ms | 48 / 452 | 14,229 / 4,310 | 1,264 / 992 |
| 1000 | door | 44.2 ms (32.0 to 57.0) | 15.5 ms (8.1 to 16.6) | 21.5 ms | 4.6 ms | 49 / 951 | 25,898 / 4,874 | 1,314 / 1,004 |
| 40 | stand | 9.6 ms (8.4 to 18.3) | 8.7 ms (8.4 to 15.5) | 1.2 ms | 1.1 ms | 40 / 0 | 3,690 / 3,691 | 1,368 / 1,368 |
| 200 | stand | 15.3 ms (14.6 to 16.2) | 10.7 ms (8.6 to 10.8) | 4.4 ms | 1.9 ms | 51 / 149 | 7,396 / 4,120 | 1,566 / 1,296 |
| 500 | stand | 19.3 ms (18.6 to 19.9) | 11.2 ms (10.7 to 11.3) | 5.9 ms | 2.3 ms | 54 / 446 | 14,229 / 4,501 | 1,555 / 1,297 |
| 1000 | stand | 33.6 ms (29.3 to 40.7) | 12.5 ms (11.5 to 15.2) | 11.6 ms | 3.2 ms | 55 / 945 | 25,898 / 5,040 | 1,573 / 1,298 |

- **A thousand dance at 60 frames a second**: 12.5 ms a frame from the stand and 15.5 ms from the door on a busy shared machine (11.5 and 8.1 ms in the best round), against 33.6 and 44.2 ms on main (which also failed to draw about 3,000 of their parts). Of that the crowd itself is 3 to 5 ms; the rest is the room, the gear and the renderer, which cost about the same with forty.
- **The crowd costs about what its near ones do**: about 55 microseconds of script for each near alien, as it always has, and nearly nothing for each far one. From 200 aliens to 1000 the crowd's script grows by 1 to 1.5 ms (looking at more of them each frame, and the bodies lent near the player), against 15 ms on main.
- **The renderer on the processor** goes from 15.1 to 3.7 ms with a thousand from the door (19,000 objects to cull and sort down to 2,100), and **on the card** from 12.5 to 5.4 ms. The far crowd is six MultiMeshes: six draw calls, 7 million triangles with a thousand (it is never culled part by part, and the parts of near aliens are there too, folded to a point). The compute shader takes well under a millisecond of the card for a thousand (not measured apart; drawing nothing far made no difference that showed through the noise).
- **Physics**: the crowd's physics script with a thousand went from 2.6 to 4.3 ms to 0.1 ms, because the floor no longer falls over itself (see "No pillar around a thing lying there").
- **With forty nothing changed**: the same nodes, draw calls and frame within the noise; the card does nothing while nobody is far.
- **Making the crowd** (`crowd.made_in`, written by `rave-measure`): a thousand in 0.75 s, forty in 64 ms, on the busy machine. Each alien is built once, read for the card and, if it starts far, taken apart at once; main was not timed the same way (package C measured 0.3 ms to build one). An alien that comes near is built and warmed for about 0.7 ms (a build and six steps of its animation, estimated, not timed apart); no more than four do so in a frame of their own accord.
- **Walking into the crowd** (`--views walk`, the player from the door straight into the crowd for three seconds while it is measured, two rounds): with a thousand 10.6 ms a frame and 13.1 ms for the worst twentieth (main 49.2 and 57.1 ms), 62 near on average as they come and go; with 200, 11.5 ms (main 14.4).

#### The near look

- The room as it starts (40 aliens), fixed clock, from the door and from the stand at two frames, and the line-up dancing (24 aliens): main and this branch are the same pixel for pixel. `tests/data/kit_seeds.txt` is unchanged (no recipe or dance changed).
- 500 aliens from the stand: the nearest aliens are the same pixel for pixel; the rest differ, as near ones running at 21 to 33 frames a second (main) and far ones on the card (here) do.
- Far against near, the same crowd both ways (`rave-near=0` and `rave-near=100000`): 30 aliens seen from the booth over a second, and 500 from over the dance floor. Where each stands is the same; poses follow the same beat and differ in the little things listed below.

The best of the pictures, before and after and side by side, are in the scratchpad of the session that built this (`pkg-n2/`, ten of them): the room with a thousand from the DJ stand; the same with what the card draws tinted red (`--arg rave-mark-far`: the front rows below the rail are near, everything behind them far); the room as it starts and the line-up, main against N2, identical; thirty aliens near against far over a second; five hundred from above; five hundred from the stand with where they differ; main with a thousand; lift-off with three hundred; and a chart of the table above.

#### Decisions the user might overturn

- **48 near** (`NearAndFar.NEAR_MOST`). With a thousand seen from the door the crowd's script was 2.1 ms with 24 near, 2.9 ms with 48 and 5.4 ms with 96 (one run each, busy machine). With five hundred seen from the stand, the line between near and far was 6.4 m from the camera or the player, whichever is nearer; every alien within 4 m of the player was near.
- **What a far alien leaves out**: its antennae, tails and headphone leads hold still (as near aliens beyond 7 m did already); its feet never step; it does not notice the player or step out of anybody's way (only the near ones do); its hands follow the dance in its own space, so they do not trail round when it turns or spins; a jump lifts it whole, without tucking its legs; with the music stopped it stands still on its spot instead of shuffling about; its looking about and blinking are its own random ones, not the ones its nodes would have had. All of it is decided at a distance where the old crowd already ran aliens at 21 to 33 frames a second without their eyes.
- **No shadows from far aliens**: the only lamps that cast shadows hang over the gear on the stand, where no guest stands, and a MultiMesh as big as the room would be drawn into each of them.
- **Lift-off with more than 48 guests**: bodies only for near ones (main lent up to 128 nearest the player). Far ones float on the card and do not bump into anything.
- **No pillar around a thing lying there** (see above).

#### Limits

- Coming near is a pop of a few centimetres: springs that were on the card start again on the processor (warmed for 0.2 s of the dance). Going far is too.
- The far crowd is never culled part by part: it is drawn whole, behind the camera too (no shadows, so once). Fine for this room; a hall many times bigger would want it cut into pieces of floor.
- Asking a new guest in (Y) or sending one away lays the card's places out again (all of it, not measured apart). The far crowd's springs are kept when a guest is added, started again when one leaves.
- Needs a graphics card with compute shaders (Forward+). Headless (the tests) nothing far is drawn, but who is near and who is far is decided all the same, so the tests run the same code.
- The compute shader is a second copy of `Dance` and parts of `Creature` and `Alien`, in GLSL; the far shaders are copies of the creature shaders. A change to how aliens dance or look has to be made in both (each file says so).
- Building a thousand at the start still builds each once (to read it) and takes it apart: about half a second more than forty.

#### What nobody has verified

Nobody has watched it move. Everything was judged from still frames a few frames apart, fixed-clock pictures and numbers: whether the line between near and far can be seen while walking through a thousand (the pop as aliens come near, 4 a frame), whether far dancing reads the same in motion, and how it runs on another graphics card. The far crowd was looked at with the lo-fi song and the fixed clock only.

#### Found on the way

`Dance._learn_sides` never learns which side each arm is on (it copies the array onto itself), so in every dance the hands go to the middle in front of the shoulder instead of out to their own side (`to.x *= 0`). Left as it is, because the aliens are loved as they are; the far shader copies it. One line to fix if the user wants arms that go out to the sides.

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

- [ ] A batch of instrument designs for the listening page (`auditions/<date>-instruments/`, in N4's format, kind `instrument`): each one a sheet drawn in code (SVG) of its faceplate as fantasy hardware (pads, keys, knobs, screens, lights, in the spirit of the drum machine and keyboard in the game, the Polyend Play+ and the Roland Fantom the user named), what each control does, who it is for, what it would need from the engine (what exists, what is missing), and how it would feel to play in the room (walk up, focus, the hands).
- [ ] The range the user asked for: **simple, idiot-proof ones** (a few controls, impossible to make sound bad: think one-knob basses, chord buttons that only play good chords, a groove toy) and **deep ones** like the instruments in the game now, among them **a wavetable synth** with a big screen of the waves moving (the engine half is N3). Around ten in all, each different in kind, not ten keyboards.
- [ ] For each, **the sounds it makes**, rendered with today's engine where it can (the wavetable one waits for N3; N6 renders it), and said plainly where it cannot.
- [ ] Our own look, no copying: Serum and the rest are references for ideas only.

Territory: `auditions/<date>-instruments/` only (and a script in it that makes the sheets and sounds). Nothing in the game changes.

## N6. Wavetable sounds (after N3 and N4 are merged)

- [ ] A batch of wavetable sounds for the page: basses, leads, pads, plucks, for lo-fi and house and beyond, each in a short phrase, using N3's tables and modulation; and the demo sounds of N5's wavetable instrument.

Territory: `auditions/<date>-wavetables/`.

## Order

N1, N2, N3, N4 and N5 start at once, each in its own worktree; F and G of iteration 5 are still running beside them. N6 starts when N3 and N4 are merged. The lead merges each when it hands back and the full check passes on `main`; N2 is merged only if the near look is unchanged, otherwise it waits on its branch for the user.

## Status

- 2026-11-27, night: N1 to N5 started.
- 2026-11-27, night: N2 built on its branch (see "As built by package N2"): the aliens beyond the 48 nearest are danced and drawn by the graphics card, so a thousand dance at 12 to 16 ms a frame (main: 34 to 44 ms) and the room as it starts is the same pixel for pixel. Waits for the lead's merge.
