# Iteration 11: guided recipes

Started 2026-11-28, on the user's word, beside iteration 10 (the level kit) and iteration 9's package F (performance).

## Goal

The game walks the player through making music, a step at a time, and notices by itself when each step is done. A first prototype: a house loop made in the studio from nothing, guided by plain floating text. It is what tutorials will be made of, and a feature of its own that the game can reuse, from a small loop to a full song.

This is package R3 of the draft `docs/specs/10-recipes-and-replay.md` ("Following a recipe"), taken first and on its own: R1 (a song kept as the presses that make it) and R2 (the character making it by itself) are not part of it.

## What the user said (2026-11-28)

> "Hey, I think there is another thing we can work in parallel. And it's kind of the tutorial, but it's more than the tutorial. We can call it like a guided recipe or something like that. It's what tutorials are gonna be made of, but also it's a good feature on itself, and we can reuse it for different things in the gameplay, from making small loops to full songs using all the features. So for a first iteration, a prototype, I should have something like guided recipe where I can make, for example, a house song, and it works on this idea of the psychic. We don't have to design the psychic at all right now. Everything can be like floaty windows or something, floating text, whatever, and later will be implemented through the psychic as an actual character that moves around, have personality and all. But for now, it's just simple text saying, okay, house have 4 on the floor, so take the drum track and put a kick in each beat and add a new bar and so on, so on, and guide you through making the full loop inside your studio. You don't have to leave the party to make the full loop, and then we'll find some mechanic to take the entire loop and plug it into the stage. Or we can keep the cartridge one by one. That's also funny. But anyway, that's something else that I think will start as a prototype and can be easily converted into an actual mechanic."

("The psychic" is read as the sidekick of `docs/vision.md`, "A wacky sidekick": the message was dictated. To confirm with the user.)

Said before, and still the idea behind it (`docs/vision.md`, "The song factory" and "Learning from famous songs"):

> "if it follows every step 1 by 1 perfectly it ends up with the exact same song, if he imporovise and express itself, then it end up with a very similar song, structure, etc but with a different sound and that's ammazing feature right there, that's actual gameplay"

> "like a house song usually does this here, and this here, and use this progression, and make leads liek that, so you can follow the tutorial and make a song, or do it your own way while the tutorial explain concepts"

About who it is for (the note "Full steam release"): the user makes music but calls themselves a noob at theory, and wants that to be the test: if the game teaches them, it teaches anybody.

## Rules

1. **A guided recipe is plain data**, like a level: a list of steps in a file, no code in it. A new recipe is a new file. The sidekick, tutorials and anything in the gameplay that asks the player for music ("give me a four on the floor") read the same data later.
2. **A step is done when the song says so**, never when the player presses "next". Each step names what must be true of the song ("a kick on every beat", "the drums are two bars long", "a bass note on the root of every chord"), and the game reads the studio's song to see it. Those checks are small named facts about the music, kept in one place: the groove meter (`docs/groove-meter.md`) is designed on the same kind of facts and should be able to use them later. The meter itself is not built here.
3. **Structure and taste** (the draft's words): a structure step is checked, loosely (what makes it house); a taste step is the player's ("now change the bass until you like it") and is done when they say so or have changed something. Following every step exactly gives a good loop; doing it their own way must still get through.
4. **The player is never locked.** Any instrument can be played at any time, steps can be done out of order or with another instrument that makes the same thing true (the Bop Pot or the drum machine), and the recipe can be left and picked up.
5. **Who speaks is a separate thing from what is said.** The recipe gives lines ("say this", "point at that"); today a floating panel shows them and a marker floats over the instrument to go to. Later the sidekick, a character with a personality, says the same lines. Nothing of the character is designed here.
6. **Every step says why**, in a line, in plain words for somebody who knows no theory. The words are the product: short, friendly, a little funny, never a lecture.
7. **The instruments are left as they are.** The guide reads the song and points at things; it changes no instrument's behaviour.

## Packages

### A. The prototype: a house loop in the studio

- [ ] The recipe as data (a format with a version), the named facts it checks, and the thing that follows one: which step the player is on, what is done, what comes next.
- [ ] The floating guide: the step and its why, how far along the recipe is, and where to go (a marker over the instrument, and the exact parts to press if that can be pointed at without changing the instrument).
- [ ] A way to start, leave and pick up a recipe, in the studio, and from the command line and the launcher.
- [ ] "House loop": from an empty studio song to a full loop (drums, bass, chords, a lead), with the studio's own instruments, the steps and their words written for a music noob.
- [ ] A second, very small recipe (a single beat, in another genre), to show a recipe is only a file.
- [ ] Proof it can be finished: the house recipe played through from start to end with real presses on the instruments, in a test and in a clip; the loop it leaves rendered and looked at.

Not in it: the sidekick as a character; taking the finished loop to the stage (the user thinking aloud: plug the whole loop in, or keep carrying cartridges one by one; an idea, `docs/vision.md`); recording presses and the character making a song by itself (the draft's R1 and R2); rewards, scoring, the party meter.
