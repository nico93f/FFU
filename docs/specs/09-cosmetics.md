# Parallel work: cosmetics

Written 2026-11-27, from the user's ideas in `docs/parallel-work.md` ("Cosmetics for the player and the aliens") and a chat the same day. It runs beside the core iteration (iteration 6, `docs/specs/08-easy-instruments.md`), which does not touch the creature kit or the crowd. Started only on the user's word.

## What the user said

> "Wacky randomly generated aliens are already funny and gives a lot of variety, but we need more, I want a game that's funny to even just look at it, so we need to implement "wearable cosmetics", also randomly generated, with increasingly rarity and colors, so for example, a 1% drop cosmetic would be shinny, an 80% cosmetic would be a solid regular color, for rares we can use all the kind of things people love: glowing, with lights, neon, whatever."

> "Cosmetic items should be wearable by the player or aliens, so in a party we can spawn aliens with all kind of items, and maybe in the future the player can interact with them and get the items somehow so if you notice an alien with a glowing sunglasses and you say oh that's rare I want that, etc..."

> "We need some kind of system store player items, and something like a cupboard with a mirror to wear all your items."

> "We might grow this feature in the future, for now we need some list of items, and how they change and rarity. We might start with a few and while i get more ideas i can say hey let's add this kind of object, etc."

> "We probably can take a lot of ideas from things like Fortnite and games like that"

> "And we need a system to just use any item we want or spawn aliens with whenever item we want while we are in our DJ god mode sandbox"

Their answers to three questions: **"most aliens bare, items physical, rarity shown by finish"**.

## Decisions

1. **Most aliens are bare.** About one in five wears something; a rare finish turns up about once in a crowd of a hundred. The odds live in one place, like `CreatureRanges`, to be tuned by eye.
2. **Rarity has two layers: the item and its finish.** Which item (a cap is common, a crown is rare) and how it is finished, from common to rare: a solid colour, a pattern, metallic, shiny, glowing, and lights or neon that move with the music. A dozen items times the finishes times colours gives hundreds of combinations, and a new item multiplies them all.
3. **Rarity shows only through the finish.** No labels, no colour-coded tiers. A rare one is seen across a dark dance floor because it shines, glows or moves.
4. **Items are physical.** Every item worn is also a thing in the world (`Thing`, from a pool): a blow can knock it off an alien and it falls and lies there; the player can grab it off an alien's head, wear it, throw it, and a thing thrown onto an alien's head lands there and stays. No inventory yet: what the player wears is what is on their head.
5. **Items fit odd bodies, and that is where the comedy is.** Glasses stretch across all five eyes, a hat balances on a noodle tip, a chain sits round whatever passes for a neck. How each item adapts to a body is designed, not left to chance.
6. **Accessories first, clothes later.** Things that attach to a point of a body: hats and headwear, glasses, chains and necklaces, earrings, antenna toppers. Clothes over blob bodies are a later round.
7. **Near and far aliens both wear them.** Since night package N2 the aliens beyond the nearest 48 are drawn by the graphics card (`FarCrowd`, `far_crowd.glsl`, `FarAlien`): items, glow included, are drawn there too, so nothing pops when an alien changes between near and far.
8. **God mode.** The sandbox can drop in an alien wearing a chosen item and finish, or drop items themselves; the alien lab can put any item on an alien exactly.
9. **Later, not now:** the cupboard with the mirror and a store of the player's items; getting items from aliens as part of a game; clothes.
10. **Ideas from other games, never their items.** Rarity, shine and glow are common ground; every item and finish is ours, made in code.

## Packages

Order: P1, then P2.

### P1. Items on bodies

Territory: the creature kit (`src/creature/`), the far crowd (`src/crowd/far_*.gd`, `src/crowd/shaders/`), the alien lab (`src/lab/`) for choosing items, a dev scene or the line-up for looking at them, tests. `Alien` and `Crowd` are at gdlint's limits: add to them by variables or by replacing, as their gotchas say.

- [ ] Research first: how Big Walk dresses its characters (hats and cosmetics on bodies made of simple shapes), and how loot games show rarity through a finish. Ideas only.
- [ ] Items as data: what an item is (its shape made in code, where it attaches, how it fits a body), its finish and colours, the odds of each, in one file to edit like `CreatureRanges`. About ten items to start.
- [ ] Finishes in the shared materials (no material of its own per item, or a crowd stops drawing in batches), lights and neon moving with the music through `Music`.
- [ ] A random alien gets items by the odds; a saved alien keeps its items (`to_dict`), with the kit's fingerprints recorded again on purpose if they change (say so).
- [ ] Far aliens wear the same items, glow included, and the switch between near and far does not show. Measure with `tools/bench.sh` at 40 and 1000 aliens, before and after, and record it.
- [ ] The line-up shows every item in every finish on a few bodies; the alien lab can put any item on an alien.
- [ ] The player can wear an item (a recipe field of `PlayerBody`).

### P2. Items as things

Starts when P1 is merged. Territory: `src/props/` (the kinds and the pool), the crowd's blows and grabbing, `Sandbox` for god mode, tests.

- [ ] Every item is also a `ThingKind`: knocked off an alien by a blow, it falls and lies about; grabbed off an alien's head (`F` near the head, the Big Walk way); thrown onto an alien's head, it lands and stays; worn by the player.
- [ ] God mode keys: drop an alien wearing a chosen item and finish, drop items; listed in the hints, every key's place checked against what is already taken on foot.
- [ ] What it costs with a crowd and things flying: measured and recorded.

## For every package

As in iteration 6 (`docs/specs/08-easy-instruments.md`, "For every package"): the standing rules, physical first, Big Walk for how things move, funny and alive beats correct, critical looks at your own screenshots over several rounds, tests through the real game, `tools/check.sh` (as `TEST_JOBS=4 tools/check.sh` while other agents run), an "As built" section, `CLAUDE.md` and the roadmap updated, the report. The party room and its lighting are not touched.
