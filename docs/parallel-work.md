# Parallel work: things the user knows they want

Ideas the user knows they want in the final game. None of them is a priority, and none is the core. They are kept here, in the user's words, so that while a core iteration runs, the lead can see whether one of them fits beside it.

The user asked for this on 2026-11-27: "I have a few ideas for future iterations, of all kinds that I know I want in the final game, not a priority at all, but i feel are perfect for parallel work, I want a place to put them in my words so I can have agents to check if it's a good time to run any of those in parallel while a core stage like this one is running".

## How this file is used

- **The user adds ideas in their own words**, anywhere under "Ideas". A line is enough. The lead fills in the rest (what it touches, what it needs first) and never rewrites the user's words.
- **While a core iteration runs, the lead reads this file** and looks for one that fits the moment:
  - Its territory is not touched by any running package (see the iteration's spec).
  - It does not wait on something the user has not decided (for example the game loop).
  - It can be judged from screenshots or a short look, without the user's playtest: their playing time goes to the core first.
  - The machine and the user's attention have room for it.
- **The lead proposes the best fit to the user** in a line or two, with why now. It is started on the user's word.
- When one is started, it gets a spec in `docs/specs/` like any package, and its state here says so. When it is done, its state says where it lives.

## Ideas

### Cosmetics for the player and the aliens

- **The user's words** (2026-11-27): "Cosmetics the user or the aliens can use (hat, sunglasses, clothes, all kind of wacky things)".
- **Touches:** the creature kit (`src/creature/`); the far aliens' compute shader and its MultiMeshes (`src/crowd/shaders/`, `FarAlien`), which draw a second copy of every alien's look; maybe the alien lab (`src/lab/`) for choosing them.
- **Needs first:** nothing.
- **Clashes with:** any running package in the creature kit or the crowd.
- **The user's answers** (2026-11-27), to how dressed a crowd is, whether items are things, and how rarity shows: "most aliens bare, items physical, rarity shown by finish".
- **State:** spec written, `docs/specs/09-cosmetics.md` (P1 items on bodies, P2 items as things). P1 started 2026-11-27 on the user's word, beside iteration 6.

#### User proposal and ideas to kickoff

Wacky randomly generated aliens are already funny and gives a lot of variety, but we need more, I want a game that's funny to even just look at it, so we need to implement "wearable cosmetics", also randomly generated, with increasingly rarity and colors, so for example, a 1% drop cosmetic would be shinny, an 80% cosmetic would be a solid regular color, for rares we can use all the kind of things people love: glowing, with lights, neon, whatever.

Cosmetic items should be wearable by the player or aliens, so in a party we can spawn aliens with all kind of items, and maybe in the future the player can interact with them and get the items somehow so if you notice an alien with a glowing sunglasses and you say oh that's rare I want that, etc...

We need some kind of system store player items, and something like a cupboard with a mirror to wear all your items.

We might grow this feature in the future, for now we need some list of items, and how they change and rarity. We might start with a few and while i get more ideas i can say hey let's add this kind of object, etc.

We probably can take a lot of ideas from things like Fortnite and games like that

And we need a system to just use any item we want or spawn aliens with whenever item we want while we are in our DJ god mode sandbox


### Demo songs, always being made

- **The user's words** (2026-11-27, hearing that an agent was making two loops with the studio's instruments): "i want to be able to play all those demo songs with a button and see the instruments playing the actual notes like if i would write them, that would be cool, and we can have subagents in parallel always making cool music with different sets of instruments, and voices, and features, and presets etc, those will be insane for demo, for playtest, and for general QA, we can have literally hundreds and growing with each feature and instrument and sound and samplke and whatever we add in the game music realted"
- **Touches:** a demo format (the presses that make a song), a player for it in the studio, the listening page, the tests. Each new batch of demos is its own work in `auditions/` and a demo folder.
- **Needs first:** iteration 6's package H (the first two loops made by pressing the instruments) and a decision on what "playing a demo" shows.
- **Clashes with:** little once the format and the player exist; each batch of demos is new data.
- **State:** grown into a second project, the song factory: `docs/song-factory.md`. The game's side is a draft spec, `docs/specs/10-recipes-and-replay.md`, waiting for the user's word after the iteration 6 playtest.

### Places that give a feeling of progression

- **The user's words** (2026-11-27): "some places i know i will need: a shady party for the first levels when the player is an unknown DJ, a more normal party for when you start taking off but still not quite known, a small apartment, a better appartment, you know places that gives you some kind of progression feeling when we connect the game loop."
- See also `docs/vision.md`, "Progression by venue" and "Progression at home too" (the moon at the end, the mansion with a party room).
- **Touches:** new scenes of their own. The party room in `src/room/` stays as it is: it is the test room and is not restyled.
- **Needs first:** nothing to build them as places to walk around. How they connect into a game is the game loop, which waits for the user.
- **Clashes with:** little. Each place is new code.
- **State:** idea.

### More alien types, funnier moves, interactions

- **The user's words** (2026-11-27): "More alien types, funnier moves, interactions, etc."
- **Touches:** the creature kit and its ranges (`CreatureRanges`, `CreatureMaker`), the dances (`src/crowd/`, `DanceRanges`, `Dance`) and their second copy in `far_crowd.glsl`; the alien lab's recipes (`aliens/`).
- **Needs first:** nothing.
- **Clashes with:** cosmetics (same kit), and anything running in the crowd.
- **State:** idea.

### Things going on at the party

- **The user's words** (2026-11-27): "Things going on the party, maybe some aliens fight and you need to split them up, etc."
- See also `docs/vision.md`, "Wacky things going on all over an alien party (bathroom, reception, bar, dance floor)".
- **Touches:** the crowd (`Alien`, `Crowd`, both at gdlint's limits), the physical world (grabbing, throwing).
- **Needs first:** nothing to make one happen in the sandbox. Whether it counts for anything (keeping the party alive) is the game loop.
- **Clashes with:** anything running in the crowd.
- **State:** idea.
