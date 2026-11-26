# The alien lab

Asked for by the user on 2026-11-26, to be built alongside the end of iteration 4. A tool for the user, not part of the game: a place to make aliens by hand and to make generators of aliens.

## What the user said

"The alien sandbox, a place where I can make all kinds of aliens playing with all the parameters, and build recipes for funny guys, like special ranges to get semi random results that follow a recipe so I can generate a bunch of 'tiny guys with long arms', 'gigantic guys with 1 eye', whatever. This first iteration will have everything I need to build aliens with all the parameters they currently have. When we focus on the alien models and animations this sandbox or lab needs to grow with it to support all the new stuff and changes, and I can constantly come here and make aliens, and make recipes like: I like this one, let's make a generator that makes things similar to this with tiny variations, and I can define those variations."

## Words

The user says "recipe" for a generator: a set of ranges that gives a kind of alien ("tiny guys with long arms"). The kit's code already uses `CreatureRecipe` for one single creature. In the lab's interface, use the user's words: an **alien** is one creature, a **recipe** is a generator. In code, choose names that cannot be confused and write down which is which.

## What it has to do

- [ ] **Make an alien by hand.** One alien on show, and a control for every parameter the kit has today: body segments and their shapes and sizes, legs, arms, eyes and their layout, extras, colours, how it carries itself. Changing a control changes the alien at once.
- [ ] **See it alive.** Turn it around, look close and from afar, and see it stand, walk, and dance to music (a song playing, with a choice of dance or a random one), since that is how it will be seen in the game.
- [ ] **Recipes: generators with ranges.** For each parameter a recipe says what is allowed: one fixed value, a range between two values, or a set of choices. "Tiny guys with long arms" is a recipe where height is small, arm length is large and everything else is left wide open.
- [ ] **Roll.** From a recipe, make a new random alien, and a whole sheet of them at once (a dozen or more side by side) to see what the recipe really produces. Pick one from the sheet to look at it alone or keep it.
- [ ] **"I like this one."** From any alien, make a recipe that produces things similar to it: every parameter close to this alien's value. The user defines the variations: one overall amount, and per parameter (lock this, vary that a little, leave that one completely free).
- [ ] **Keep them.** Save and load recipes and single aliens as named files in the repository (plain text, like songs and patches), so they can be used by the game later and survive changes to the kit: a file written today must still load when the kit has gained parameters (the new ones fall back to defaults).
- [ ] **Grow with the kit.** The lab's controls are built from the kit's own description of its parameters, not written by hand one by one. When someone adds a parameter to the kit, it must show up in the lab, in recipes and in files with no extra work, or with one obvious line.
- [ ] **Use them.** One call makes an alien from a named recipe and a seed, for the game to use. Hooking recipes into the party's crowd comes after, once the room package has landed.

## How it is used

A scene of its own that the user opens with one command. Plain controls are right here (sliders, pickers, lists): this is a workshop tool for the user, not gear in the game. It must be comfortable to sit in for an hour: readable, no hunting for a parameter, undo for the last change, and a way back to "what the kit would have made" for a seed.

## Status

Not built yet.
