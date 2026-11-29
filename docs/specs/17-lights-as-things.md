# Iteration 13: lights as things

Queued by the user on 2026-11-28 ("Yeah, go on, do it. Do it when it's ready"), started the same night when performance (iteration 9, package F) and the level kit (iteration 10) had landed. The first prototype of "running the party as the loop" (`docs/vision.md`).

## Goal

The hall starts with a default light show, and the rest of the lights are things: the player takes one from a store not far from the stage, carries it through the party, installs it somewhere, and it joins the show with a rhythm of its own. Each light installed should feel like adding a part to the loop: the party looks better with every one, in time with the song.

## What the user said (2026-11-28)

> "Probably managing lights would be another part of the game mechanics: You make the music, keep the party interesting, put aliens in the start places, you go to somehwere to adjust lights, add more lights, more neon, throw confetti whatever, that's part of the game loop and the core mechanics."

> "putting new lights should feel like putting more things in the current loop, a light that fires every 4 bars a big red line, dancing colorful lights with the hats, whatever, if has to feel like you are making the song and the party better at the same time"

> "the first prototype of this would be just that, start with a default lighting show, and be able to take phisical stuff, grab them and move around the place installing lights and making the party look better with each one. The tention will become, making lighting, making music, serving people, water, someone trip in a cable and a light is not working anymore ... I don't want to compromise to anything yet. But we are finding a direction. We need to prototype it while playtesting for taste and fun."

> "FOr this prototype we should priorize fun. So new layout, places to put lights, lights in a deposit not so far, cartridges and studio closer to the stage ... for my playground i want to be able to do things fast."

> "Our player is a strong dude it can carry lights and aliens like nothing."

About the hall's light: "I don't want to be so dark I can barely see". About the music: "music has to be the core, all other accessories".

## Rules

1. **Physical first:** a light is a thing with weight that is grabbed, carried overhead, dropped, thrown and knocked about like any other; installing is carrying it to a place and letting go, as a cartridge is slammed into a slot. No menu.
2. **In time:** a light installed joins the show on a bar line, as a cartridge pours, and what it does follows the song (a part, or every so many bars). It must read as "I added that" within a bar or two.
3. **The show is still a list of data** (`ClubShow.lights`, `ShowLight`): an installed light is an entry in it, a light taken down is gone from it.
4. **Places for lights are pieces of the level kit** (sockets, and the store), so the user places them in levels they build; the game's own levels get some.
5. **Nothing lost:** everything today's show has can still be had (every light installed is at least today's look), and the house lights are as they were.
6. **Inside the budget** (package F): the main thread at most 12 ms with 400 guests; every kind of light says what it costs, and the number of sockets a level may have follows from that.
7. **Nothing of a game around it yet:** no scoring, no meter, no lights failing, no tasks. A toy to find the fun with.

## Packages

### A. The prototype

- [ ] Lights as things: a handful of kinds that look like what they do (a moving spot, a wash, a strobe or blinder, a bar that fires "a big red line" every four bars, something that dances with the hats, a mirror ball or the agent's own), each with a rhythm of its own that can be told from looking at it, built by code in the game's look.
- [ ] Sockets: a kind of level piece (on the floor on a stand, on a wall, on a truss, under the ceiling), and installing: carried there and let go (or thrown up at one out of reach), caught, lit on the next bar line; taken down again by hand.
- [ ] The store: a kind of level piece, a rack or cage of lights "not so far" from the stage; the playground, the shady club and the starter get sockets and a store.
- [ ] The default show and what is in the store: the hall starts with less than today's show, the rest waits in the store; a way to start with everything installed (today's look), for comparing and for the tests.
- [ ] What each light costs, against the budget; the sockets a level may have.
- [ ] A clip: the store, a light carried through the crowd and installed, the show growing light by light with the song.

### Later (not started)

- B. The player pushes harder through the crowd ("sometimes is hard to pass through aliens, we need to push hardred and make space when we walk around"): a matter of feel, best done with the user at the desk with live tuning (the player's push and the guests' stepping aside are tunable numbers now).
- C. Cartridges found physically ("it should be phisical as taking the lights ... actually finding some cartridge somewhere and using it idk, the current shell is still a great fallback"): crates or piles to rummage through; the agent researches games that do it.
- The user's own quick playground layout, built by them with the kit.
