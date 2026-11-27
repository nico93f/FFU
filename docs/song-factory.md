# The song factory (working name)

A second project beside the game, decided by the user on 2026-11-27. It makes songs by playing the game's own instruments, using well-known production formulas, and feeds what it makes and what it finds back into the game. This file is its starting plan: a draft to be shaped with the user, not yet running.

## In the user's words

> "BESIDES THE GAME WE SHOULD HAVE A SEPARATE PROJECT IN CHARGE OF CONSTANTLY USING WELL KNOWN MUSIC PRODUCTION FORMULAS TO BUILD SONGS WITH OUR GAME, BOTH THE GAME AND THE MUSIC GENERATOR WITH THE GAME ARE FULL PROJECTS AND THEY RETROFIT"

> "This is free demo content if we can replay the game and look at the character actually making the music from scratch and building the full song, once the song is built I can take control of the little guy and go to the party, play it, do effects, have some real world experience of being in the party, making effects, grabing aliens and throwing them and having fun with the actual song you know? FREE CONTENT"

> "this formulas we will use to make free content and build cool songs, in a big part will be part of different tutorials, and the user is being walk into making a song like this, if it follows every step 1 by 1 perfectly it ends up with the exact same song, if he imporovise and express itself, then it end up with a very similar song, structure, etc but with a different sound and that's ammazing feature right there, that's actual gameplay, and we can generate hundreds of those all the time with AI and an agent specialized in that, everything retrofit so well, testing, ad content, fun gameplay, fun playtest, amazing actual songs made by our own engine, etc"

Where it came from: `docs/parallel-work.md`, "Demo songs, always being made", and `docs/vision.md` ("A second project: songs made with the game", "Learning from famous songs", "A wacky sidekick", "Levels as briefs").

## When: validate first, scale later

> "Right now I would use the factory to build just one or 2 songs of each genre, validates it can actually make music IN THE game and stop until we have a way more mature engine and a lot more of instruments samples etc, just then we will use it to build HUNDREDS of songs in all kind of genres"

1. **Now: a validation run.** One or two songs in each genre, made only by playing the game's instruments: proof that it can make music in the game, and, as valuable, a list per genre of what the engine and the instruments still lack.
2. **Then it stops**, while the game grows (engine, instruments, samples, sounds), with that list among its inputs.
3. **Later: hundreds of songs** in every kind of genre, with the full machinery below (recipes, the autopilot, tutorials, its own lead session).

## How a song gets made: a genre agent

> "i love the idea of specialized agents doing research on well stablished genres on demand, and look at our game and say, ok how i will build a song like this with this tool, and actually think about it, and the output is an infinite replayable song, if it's good nice we keep it, if not we discard it, tweak the agent or whatever or just try again and see if a different agent with a bit of different research and some feedback from me can make a better song, and so on iterate until we have something good or not, that's finme too"

1. **Research** the genre, as it is really made: structure, tempo, drums, bass, chords, leads, sounds, the tricks that make it that genre. Written down in our own words as a formula sheet (`factory/formulas/<genre>.md`).
2. **Look at the game** and think: how would I build this with these instruments, these sounds, this engine? Write the plan before pressing anything.
3. **Build it** by playing the instruments (presses, never notes set by hand), render, measure, iterate.
4. **Output: a song that replays for ever**, its presses kept, on the listening page; and a report of the walls it hit (`factory/walls/<genre>.md`).
5. **The user keeps or throws it.** A kept song joins the game's list of songs. One thrown or to improve goes to another try, with the user's feedback, the previous research and notes, and maybe a different agent or brief, until it is good, or not, which is fine too.

## How the two projects feed each other

| The game gives the factory | The factory gives the game |
|---|---|
| Every new instrument, sound, preset and feature, as new material at once | Songs: demos, tutorials, content for trailers |
| The instruments' ids and the recipe format, to play them by | Hundreds of recipes that are also tests: replayed after every change, they catch a broken instrument or a sound changed by accident |
| | A wishlist of what was missing or awkward while making songs ("no way to make a drop", "the Lug cannot play a sus chord"), which the game's lead reads |

## The recipe: one format, four uses

A song is kept as **the presses that make it**, at the musical level and timed in bars and beats: "bar 1: laptop, Sunday morning; bar 2: Lug, BOUNCE; bar 3: slap BOOM". Not frames, not the finished notes. The finished song is what replaying it gives.

1. **Watch.** The player's own character makes the song from scratch: walks from instrument to instrument, steps up, plays. The recipe says what; the replay does the walking.
2. **Take over.** At any moment the player takes control. They are where the character was, with the song as far as it got, and can finish it their way or take it to the party: play it live, the laptop's effects, aliens, lift-off.
3. **Follow.** A tutorial is the same recipe with the character stopping at each step for the player to do it. Following every step exactly gives the exact song; improvising gives a song with the same structure and a sound of its own. That is gameplay.
4. **Test.** The test suite replays every recipe headless and renders it: an instrument that broke, or a sound that changed, shows.

A fifth falls out of the first: a replay with a camera path is a trailer, made of real songs made in the game.

## Steps the tutorial checks, and steps that are the player's

What makes a tutorial gameplay rather than painting by numbers: each step of a recipe says whether it is **structure** (four bars of chords, a drop at bar 17, the kick coming back) or **taste** (which sound, where the knob sits, which fill). A tutorial checks structure loosely, by what the song now holds rather than by the exact press, and lets taste go wherever the player takes it, ideally noticing and enjoying it when they do. To be designed with the user.

## The user's taste is the tutorial's suggestions

> "also, the loop itself of ME reacting to a new or improved loop made by agents, and adding taste and juice, is that "taste and juice" part of the real gameplay of the game, where the tutorial suggest something (what the agent did for me), and then me (or the player) tweak the sound, move some knobs, get's a slightly different sound, use different presets, add revebrs, add delay, whatever, those are all suggestion for the real player: try playing with the knobs in this area, try moving this, etc... so the same loop that let me playtest the game, is the same loop that makes great mmusic, is the same loop that gives content and actual gameplay"

So the game records what the player does in the studio as a recipe, the same format it replays. When the user takes an agent's recipe and adds taste and juice (moves knobs, swaps presets, adds reverb or delay), their session is a new version of the recipe, and what they changed from the agent's version is exactly the taste layer: it becomes the tutorial's suggestions to a player ("try the knob between PLUCK and RUBBER", "try more echo on the keys"). The human ear, which the agents lack, goes into the data. The user's playtest, the music, the content and the gameplay are one loop.

## What the factory is made of

1. **A book of formulas.** Researched and written down in our own words: song structures by genre (intro, build, drop, breakdown, outro), chord progressions, drum and bass patterns, how leads move, which sounds sit together, arrangement tricks, what makes a section feel like a lift. Formulas and patterns only, never copied melodies. Famous bands as references, under parody names in the game ("The Bugs").
2. **Recipes**, made in batches around a theme (a new instrument, a sound pack, a genre, a formula), about ten a batch.
3. **Its own quality loop.** Agents cannot hear: each song is checked against its formula, its levels and its spectrogram, then lands on the listening page, where the user's keep, improve or throw teaches the factory which formulas work.
4. **The wishlist** for the game.

## How it runs

- **Same repository, its own folder and docs, its own lead session** running beside the game's. It needs the game's instruments, engine and tools, so a separate repository would only add friction; a session of its own keeps the music work from crowding the game work. The two share only a few files: the recipe format, the instruments' ids, the listening page, the wishlist.
- The factory never changes the game's code: what it lacks goes on the wishlist.

## What the game needs first

1. **Recipes and the autopilot** (`docs/specs/10-recipes-and-replay.md`, a draft): the format, replaying it headless and rendering it (the tests), and the character making the song in the studio with the player able to take over.
2. **Arranging loops into a song** with sections, on the laptop: the instruments make loops of up to four bars, and songs need more.
3. **Carrying the song from the studio to the party.**

The second and third were coming anyway; the first is new.

## Open

- Its name.
- Where its files live (a top-level folder of its own is the guess).
- How many songs a batch, how often, at what cost.
- How a tutorial tells structure from taste, and what it says when the player wanders off.
- Whether recipes ship with the game (as tutorials and demos), and how many.
