# Draft: recipes and the autopilot

A draft, written 2026-11-27, for after the user's playtest of iteration 6. Not started: it needs the user's word. It is the game's side of the song factory (`docs/song-factory.md`): what the factory needs from the game before it can run.

## What the user said

> "i want to be able to play all those demo songs with a button and see the instruments playing the actual notes like if i would write them"

> "once the song is built I can take control of the little guy and go to the party, play it, do effects, have some real world experience of being in the party"

> "if it follows every step 1 by 1 perfectly it ends up with the exact same song, if he imporovise and express itself, then it end up with a very similar song, structure, etc but with a different sound"

More in `docs/song-factory.md`.

## The goal

A song can be kept as the presses that make it, replayed headless as a test, and replayed in the game by the player's own character making it from scratch in the studio, with the player able to take over at any moment.

## Packages (a first cut)

### R1. The recipe format, and replaying it headless

- [ ] A recipe as data: steps at the musical level (which instrument, which part or action, press, hold, turn, let go), timed in bars and beats of the song, never in frames; a title, the formula it follows, notes for a person.
- [ ] Each step marked structure or taste, for tutorials later.
- [ ] Replayed headless through the instruments' real parts (the same path as the player's presses, never by setting the song in code), into a song file; rendered with `tools/render.sh`.
- [ ] Every recipe in the repository replayed by the test suite, with its result kept and compared, so an instrument that breaks or a sound that changes shows.
- [ ] Package H's two loops of iteration 6 written as the first two recipes.
- [ ] **Recording**: what the player does in the studio written down as a recipe, in the same format, so a session of the user's tweaking an agent's recipe is a new version of it, and what they changed is the taste layer a tutorial suggests (`docs/song-factory.md`, "The user's taste is the tutorial's suggestions").

### R2. The autopilot

- [ ] The player's character makes the song in the studio: walks to each instrument as the recipe needs it (the walk worked out by the game, not written in the recipe), steps up, plays it with its own hands, steps away. Big Walk for how it moves.
- [ ] The player takes over at any moment with any input: they are where the character was, the song as far as it got.
- [ ] A button to start one (physical first: a crate of records in the studio, a jukebox, or a page on the laptop: to be chosen with the user).
- [ ] At the end the finished song loops.

### R3. Following a recipe (a tutorial, first pass)

- [ ] The character stops at each step and the player does it; structure steps checked loosely by what the song holds, taste steps left to the player. To be designed with the user before it is built.

## Not in it

Arranging loops into a song with sections, and carrying the song to the party: their own iterations, which the factory needs next.
