# `src/creature/`: the kit every character is built with

Loaded when you work under `src/creature/`, after the root `CLAUDE.md` and `src/CLAUDE.md`.

## What exists

**Cosmetics** (`docs/specs/09-cosmetics.md`), package P1: at the party nine in ten guests **wear something**, most of them two or three things (elsewhere, the default, one alien in five; where an alien is decides, `ItemRanges.party()` against `ItemRanges.new()`, the party's crowd by `Crowd.dress`) (ten items: party hat, top hat, propeller cap, crown, halo, shades, clown nose, bling chain, hoop earrings, boppers), fitted to its odd body, and rarity shows only by the finish (plain, pattern, metal, shiny, glowing, neon, lights moving with the music). Near and far aliens wear the same; the line-up, the lab and the player can wear anything. Items are not things yet (P2). See "As built by package P1" there.

## Layout

  - `creature/` — the kit every character is built with. `CreatureRecipe` (what a creature is made of, as data), `CreatureRanges` (the limits random ones are made within: the file to edit to change what turns up), `CreatureMaker` (a recipe from a seed), `Creature` (the node: builds itself from a recipe and animates itself from how it is moved), `CreatureBuild` and `CreatureParts` (putting it together from blobs, noodles and eyes; `creature/shaders/`), `CreaturePose` and `CreatureMotion` (extra motion layered on top: a dance), `BeatBob` (the simplest one), `Adrift` (a slow roll with the bar, for whoever floats). See "As built by package A" in the iteration 4 spec. What creatures wear (cosmetics, package P1): `Item` (one thing worn, as data: kind, finish, colours, pattern, size; `recipe.worn`), `ItemRanges` (the odds: the file to edit to dress the crowd up or down), `ItemMaker` (a seed's items, from dice of their own), `ItemFit` (each item fitted to an odd body, as it is built), and the finishes in `shaders/item_finish.gdshaderinc`, which the near and far shaders all include. See "As built by package P1" in `docs/specs/09-cosmetics.md`. The lab added the kit's description of every parameter: `KitParam`, `KitParams`, `CreatureParams` (one line there for a new parameter), `AlienParams`, and `AlienDesign` (one alien), `AlienBreed` and `AlienRule` (a recipe for aliens), `AlienFiles`; `DanceParams` is in `crowd/`.

## Gotchas

- A `Creature` works out its walk, lean and flailing from how its node moved since the last frame. So: after putting one somewhere call `settle()` (a move of more than two metres does it by itself), and animate it once a frame only. One moved in physics frames turns `self_driven` off and calls `advance` there, as `Player` does with its body.
- Every part of every creature shares one of three materials and differs by per-instance shader parameters. The engine keeps those in a buffer of fixed size (`rendering/limits/global_shader_variables/buffer_size` in `project.godot`, raised to about 16,000 parts); past it parts stop drawing and errors are printed. A new part must use `CreatureParts`, not a material of its own, or a crowd stops being drawn in batches. Far aliens have no parts (see `src/crowd/CLAUDE.md`), so a thousand fit; a crowd that starts big puts each far alien away as soon as it is made (`NearAndFar.put_away`), because a thousand built at once would not.
- What a seed gives depends on `CreatureRanges` and on the order `CreatureMaker` draws things in. Change either and every seed is a different creature; something that must keep its looks keeps its recipe (`to_dict`).
- A `CreatureMotion` must not keep the creature it moves: the creature keeps the motion, and two things that keep each other are never freed.
- A field added to `CreatureRecipe` or `DanceStyle` changes `to_dict()`, and so the fingerprints in `tests/data/kit_seeds.txt`: record them again on purpose, and say so (the dances' with `RECORD_DANCES=1 tools/test.sh --only alien_kit --test makes_from_every_seed`, which keeps and still checks the bodies').
- What a creature wears (`recipe.worn`) is left out of `to_dict()` when it wears nothing and out of the body's fingerprints always; a seed's items have dice of their own (`ItemMaker`) and fingerprints of their own (`tests/data/kit_items.txt`, recorded with `RECORD_ITEMS=1 tools/test.sh --only items --test every_seed_wears`). Changing the odds in `ItemRanges`, or adding an item, changes what seeds wear and never their bodies.
- What is worn moves with the music through the shader global `wear_clock` (the beat, seconds, the kick, a whirl), set by `DanceClock.tick`: a scene that shows creatures wearing lights or neon, or a propeller, ticks the clock each frame (the crowd, the line-up and the lab do).

## Elsewhere

- The far aliens' copies of the creature shaders and of `Dance` (`shaders/far_*`, `far_crowd.glsl`): `src/crowd/CLAUDE.md`.
- The dark club in the creature shaders (`club.gdshaderinc`): `src/room/CLAUDE.md`.
- The alien lab's words (`AlienDesign`, `AlienBreed`): `src/lab/CLAUDE.md`.
