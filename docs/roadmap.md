# Roadmap

Where the work is, what comes next, and how to pick it up in a fresh session. Keep this file current: whoever finishes a piece of work updates "Status" before stopping.

## Picking up in a new session

1. Read `CLAUDE.md` (loaded automatically), then `docs/vision.md`, then this file.
2. Run `tools/check.sh`. It should pass before you change anything.
3. Find the current iteration below, open its spec in `docs/specs/`, and look at "Status" to see which work packages are done.
4. Ask the user what they want next if the current iteration is finished. Do not start the next phase on your own.

How the user likes to work:

- They want something to try, not a long discussion. With vague requirements, make the decisions, build, and report the decisions plainly so they are easy to overturn. Nothing from a first pass is locked.
- The main session stays a conversation about vision and ideas. Implementation is delegated to subagents, briefed by pointing at the spec. One work package per agent, one after another, since they share this working tree.
- Agents cannot hear. They verify sound with `tools/render.sh` and numbers; the user is the ears, with `tools/play.sh`. Say clearly what nobody has listened to yet.
- Never play sound and never open a visible window: the user works on this machine.
- Commit each time a work package passes `tools/check.sh` (the user asked for this on 2026-11-25). Never push; there is no remote.

## Where the work is now (2026-11-26)

**Iteration 4: characters, and how it feels to move** (`docs/specs/04-characters.md`). The user played iteration 3, said "for now the instruments are perfect", and turned to the 3D side: the player character, randomised alien guests, walking, camera, animation and juice, with Big Walk (House House) as the north star for all of it. The room and its lighting stay as they are. More feedback on the instruments will come as the user keeps using them.

## Phase 1: the core

The goal: the groovebox, the engine and patterns, until it feels good to write pretty much any kind of music. The test is two very different tracks, a chill lo-fi one and a hard dubstep one: whatever is missing for both is the to-do list. The party room is only a test room and is not to be polished.

The **core groovebox** grows with the engine: an engine feature is not done until the core groovebox can use it.

### Iterations

| # | What | Spec | State |
|---|---|---|---|
| 1 | First prototype: room, five-track one-bar groovebox, reactive world | (none; see git history) | done |
| 2 | Real notes and a lo-fi-capable groovebox | `docs/specs/02-notes-and-lofi.md` | built; the user has not played it yet |
| 3 | Gear in the world: the drum machine and the synth keyboard as objects you walk to and use | `docs/specs/03-gear-in-the-world.md` | built; the user has not played it yet |
| 4 | Characters, and how it feels to move: the player, alien guests, walking, camera, animation | `docs/specs/04-characters.md` | in progress |
| 5 | Using the things found in the wild: patterns, sounds, instruments and effects you come back to the party with, and plug in | `docs/specs/05-cartridges.md` (draft from the brainstorm) | next: starts when iteration 4 is done, while the user playtests it |
| later | Sound design: shaping sounds as a player, modulation, more engines | not written | later |
| later | Song sections: build, drop, half time; arranging | not written | later |

The order after iteration 3 is a proposal, not a decision. Dubstep needs tempo-synced modulation (the wobble) and half time, which is why sound design and sections are on the list.

**Iteration 5**, in the user's words (2026-11-26): whatever the game outside the party turns out to be (2D action, 3D exploring like Big Walk, both, more: not decided, and it does not matter here), "you come back to the party with stuff to use: MIDI patterns you can plug in an instrument and get a nice sound, maybe a drum loop or a sick bass line, you might come back with some instrument, a sick bass with a NES sound, a crazy lead synth, a cool arpeggio to plug in the keys, whatever: tools." "You can plug it in and expand the loop, start a fresh one, it doesn't matter, you have new stuff to use. And this stuff is dead easy, anyone that has no idea of music theory can use it." Examples: "a simple object I can plug in the keyboard and get a beautiful lofi chord progression with complex chord shapes", "a funky bass line I can plug and play and tweak a bit with the same instrument". Design it for a player who knows music, like the user; the helping sidekick for players who do not is left out. It is to be worked on while the user playtests iteration 4, after a brainstorm about how it works and feels.

**Iteration 3** started as the user's wish for "the sickest most badass fantasy drum pattern gear that any drummer, producer, DJ, beat maker would love to use", and grew when they saw iteration 2's flat groovebox: instruments are to be objects in the room. The spec has both.

### Status

- 2026-11-25: iteration 1 committed (`25233ae`). The user played it and liked it as a starting point.
- 2026-11-25: iteration 2 specified and started. See the spec's own "Status" section for its work packages.
- 2026-11-25: iteration 2, package A done: the engine plays real notes (pitch, velocity, length, chance) over 1 to 4 bars with swing on six tracks, through a polyphonic synth and parameterised drums, with reverb and a tape section; every parameter is named and described by the engine; `tools/render.sh` renders song files and prints mix numbers; first patches and three songs exist. Verified by tests and renders only. Nobody has listened to it yet, and the game still shows the first prototype's one-bar panel on top of it. Next: package B.
- 2026-11-25: iteration 2, package B done: the game's song is real data (`Song`, `Track`, `Note`, a key with a chord helper), loaded from and saved to the JSON song format, with patches; `Music` drives the whole engine API (parameters by name, live notes, live recording) and the game boots into `songs/lofi.json`. In the room the crowd now glows with the keys. Verified by tests through the real engine and by screenshots. Nobody has listened to it or played it by hand yet; the panel is still the first prototype's, adapted to keep working. Next: package C, which builds on the interface documented in the spec under "The game-side interface".
- 2026-11-25: engine follow-up before the user's first listen: track levels and the output peak are held until read, so short hits are never missed by the game; the synth gained `tine`, `spread` and `chorus`; the lo-fi song was rebalanced against the starter loop (less sub, drums and bass closer to the keys, some stereo width). Verified by numbers and renders only.

- 2026-11-25: iteration 2, package C done, which completes the iteration's three packages: the core groovebox is the front of a piece of fantasy hardware. A console that is always there (track buttons, a display over eight encoders that page through every parameter the engine describes, patches, transport, record, the held effect, the master filter) and a 16 by 16 pad matrix that folds out above it: notes with velocity, length and chance, the key lit on the pads, fold, a chord helper, bars and pitch paging, plain drum rows, key and length buttons, new, load and save. The computer keyboard plays and records, laid out as in Ableton. Verified by tests that drive it with real mouse and key events and by screenshots of every state. Nobody has played it by hand or listened to anything yet: the user trying to write a lo-fi track on it is the real test of the whole iteration, and the gestures are first guesses (listed in the spec under "Decisions package C made"). Next: the user plays it; then iteration 3.
- 2026-11-25: the user saw screenshots of iteration 2's groovebox before playing it: it reads as a desktop app over the screen, and they want gear as objects in the world that you walk to and focus on (see `docs/vision.md`). Iteration 3 needs rethinking around that before a spec is written; the flat panel's logic and tests carry over, its presentation does not.
- 2026-11-25: iteration 3 specified and started, on the user's word ("start working in the new stage for the sequencer for drums and the keyboard"). The user had still not played iteration 2 and will test everything together.
- 2026-11-25: iteration 3, package B done: gear is objects in the room. A framework for instruments (`src/gear/`: walk up and focus, a close view of the player's own with their hands on the instrument and a second view over it at the room, the pointer working real pads, keys, knobs and buttons, a screen on the object, parts pressed by id in tests and screenshot runs), and on it the synth keyboard, standing by the right-hand wall: three octaves lit by the song's key, the computer keyboard as a piano, track, sound and octave, a chord helper, record, sixteen step pads for writing and fixing notes with velocity, length and chance, eight knobs over every parameter of the track, and a screen with the track's notes. The booth still opens the flat groovebox. Verified by tests that walk up to it and click its parts through the camera with real mouse and key events, and by screenshots. Nobody has played it by hand: how it feels under a real mouse, the camera angle, the size of things and every gesture are first guesses (listed in the spec under "Decisions package B made"). Built on the six-track engine, without package A; it finds synth tracks by kind, so it should not care when A adds drum tracks. Next: merge with A, then package C on this framework.
- 2026-11-26: iteration 3, package A done: the engine has eleven tracks (eight drums: kick, snare, clap, closed and open hat with a choke, tom, percussion, cymbal), every note can be nudged and repeated inside its step, every track has its own swing, a lazy-to-rushed offset and a mute, a held fill plays the end of each bar on the snare and toms and lands on the bar line, a pad can be held as a roll in time, and two kits (Punchy, Dusty) change all the drums at once. `Music` offers all of it, with solo and with rolls that record; the game's song takes its tracks and their colours from the engine. The starter loop renders byte for byte as before. Verified by tests, renders and numbers only: nobody has heard a new drum, a kit, a fill or a roll. The room and the flat panel were only adapted to eleven tracks. Next: package C, on the reference in the spec under "As built by package A".

- 2026-11-26: iteration 3, package C done, which completes the iteration's three packages: the drum machine is an object on a table by the right-hand wall, a few steps from the keyboard. A grid of eight rows of sixteen pads, a row a voice in its own colour, the playhead sweeping across and hits flashing with their voices; press for a hit, press again to take it away, drag or wheel for louder and softer, Shift and Ctrl for accents and ghost notes; four views that show and set velocity, chance, repeats (flam, drag, roll) and nudge on the pads themselves; beside every row a pad to play the voice (and roll it), mute and solo; knobs for the voice's sound, tune, decay, swing and lazy-to-rushed, for the kit, tempo, swing, roll rate and fill length; bars as pages that follow the song; a fill to hold; record. The framework gained a pad grid drawn as one mesh, and the keyboard's note knobs now keep nudge and repeat. Verified by tests that work its parts through the camera with real mouse and key events and by screenshots. Nobody has played it by hand or heard it: the user playing a beat into it is the test of the whole iteration, and its gestures and sizes are first guesses (listed in the spec under "Decisions package C made"). Next: the user plays iterations 2 and 3.

- 2026-11-26: a red NEW SONG button and a LENGTH button on both instruments (`9606359`). The user then played iteration 3: "for now the instruments are perfect", and they love the hands. Their feedback: the red button should clear only the instrument it is on; a whole new song belongs to a future piece of gear, a laptop with the big picture.
- 2026-11-26: the user arrived at an idea for the game loop (in `docs/vision.md`, still an idea) and asked for iteration 4: characters, camera, walking and animation, with Big Walk as the north star. Specified and started.

- 2026-11-26: iteration 4, package A done: a kit for creatures built in code from a recipe (`src/creature/`: a stack of blobs, noodle legs and arms, eyes that look and blink, noses, antennae, tails), random recipes from a seed inside ranges kept in one file, and a shared animation that works from how the creature is moved (feet that plant and step, a body that leans, squashes and settles, hands that lag and catch up) with a way to layer a dance on top. A line-up scene shows what the ranges produce. The player is one fixed recipe, an orange pear in shorts and headphones with arms to its ankles; walking, the jump and the follow camera were redone around it, gravity is read from the world, and 3D physics is Jolt. Verified by tests and by screenshots a few frames apart. Nobody has steered it by hand: how it feels is the user's to judge. Next: C (aliens) and D (grabbing) on this kit; see "As built by package A" in the spec.
- 2026-11-26: iteration 4, package C done: the guests are aliens (`src/crowd/`). Each is a random creature with a dance of its own, both from one seed, and the room has different ones every time it starts (`--alien-seed=N` brings a room back). A dance is one groove for the body, one move for the arms, one for the head and one big accent every few bars (a jump that lands on the beat, a spin, a drop, a freeze), each landing on the beat, and each alien follows one part of the song: it dances in full while that part plays and coasts when it is silent. They sink with the filter, throw their hands up with the held effect, stand about and look at the booth when the music stops, look at the player who comes near, step out of their way and go back. A guest between the camera and the player turns see-through. The crowd still glows with the keys. For crowds: far and unseen aliens are run less often, the song is read once for everybody, physics bodies come from a pool of 16; 300 aliens dancing in the room went from about 30 frames a second to about 60, measured, and the spec says what thousands would take (the far crowd drawn and danced by shaders, with no nodes). Verified by tests and by still frames. Nobody has seen them move or heard what they dance to: whether it is funny, and whether it is on the beat to the eye, is the user's to judge. Next: D (grabbing), then E (aliens in the physical world); see "As built by package C" in the spec.

## Phase 2: real levels (later)

Start a new level from scratch and design it step by step with the user: size, dancers, animations, lights, effects, particles, shapes. Then grooveboxes designed for each level's style. Nothing here is planned yet.

## Backlog

Ideas that have come up and are not scheduled. See `docs/vision.md` for the bigger ones.

- The groovebox as real hardware in the world, instead of a flat panel.
- More gear: instruments in the room you can pick up and play into the song.
- Exporting a finished song as audio or MIDI.
- A frame-locked audio mode for screenshot runs, so music-driven pictures are repeatable.
- Undo in the groovebox.
- Copy and paste, moving a note, mute and solo, saving a patch from the groovebox, naming songs.
- `Music.level` measures each track against the loudest it has been lately, so a quiet song loaded while a loud one is still ringing reads dim for a few seconds.
- A real limiter in place of the soft ceiling on the master; live notes exact to the sample instead of to the block.

- A laptop in the room: gear with the big picture of the song. Instruments build bars and patterns; the laptop arranges the song, mixes, and is where a whole new song is started.

## Not now

Things the user has said are far ahead of the plan. Do not design for them, build towards them or bring them up.

- Connecting real hardware to the game: MIDI keyboards, the user's electronic drum kit, controllers. "Gear" in the vision means instruments inside the game.
- The game loop, story, what characters are like as people (personalities, the sidekick idea), cutscenes, dialogue. How characters look and move is iteration 4 and very much now; the 2D roguelike half of the user's game loop idea is not started until they ask. The user: "we are focusing 100% on the part of the game where you are focused in the songwriting and composition, that's our core, all the things around will appear eventually."
- 2026-11-26: iteration 4, package D done: things to grab, and grabbing. Eight kinds of party junk lie about the room as real rigid bodies (a disco ball, a plastic chair, a beach ball, a traffic cone, a pizza box, a keg, a pool ring, a bass bin: 0.25 to 30 kg), all code, two nodes each, pooled, asleep when at rest. The player grabs what is nearest in front (F or the left mouse button) with Big Walk's timings: arms out in 0.07 s, overhead in 0.1 s, no wind-up, no bounce, rigid over the head; lowers and lifts it again; drops it, puts it down, throws it or kicks it (R or the right button: tap, or hold to wind up and aim with the camera). Weight decides how far it goes and how the body carries it; the bass bin is too heavy to lift. Walking into things shoves them by their weight; what is carried cannot go through a wall. The world's gravity is one value (`Gravity`, an autoload) that every body and the player follow; the sandbox keys T, G and H make another thing, step gravity through normal, low and nearly none, and put everything back. Verified by tests that press the keys and by frame sheets from `dev/things.tscn`. Nobody has grabbed anything by hand, and things make no sound: whether the lift is funny in motion and whether the throws feel like those weights is for the user to say (decisions are listed in the spec under "Decisions package D made").
