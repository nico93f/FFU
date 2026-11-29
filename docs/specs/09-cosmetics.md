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

1. **At the party nearly everybody is dressed; elsewhere most aliens are bare.** Where an alien is decides how dressed it is. On the dance floor nine in ten guests wear something, most of them two or three things; anywhere else (places outside the party, which do not exist yet) about one in five. The odds of each finish are the same everywhere, so a rare finish is as rare per thing, and a crowd in party clothes shows more of them. The odds live in one place, like `CreatureRanges`, to be tuned by eye. The user first answered "most aliens bare"; on seeing P1 they changed it: "this is super funny, kinda regret saying aliens should be mostly without cosmetics, in the party they should be mostly with one or more cosmetics, like at the dance floor, later when we make thigns outside party aliens would look normal, but there's something realyl fun on them using cosmetics at the dance floor".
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

- [x] Research first: how Big Walk dresses its characters (hats and cosmetics on bodies made of simple shapes), and how loot games show rarity through a finish. Ideas only.
- [x] Items as data: what an item is (its shape made in code, where it attaches, how it fits a body), its finish and colours, the odds of each, in one file to edit like `CreatureRanges`. About ten items to start.
- [x] Finishes in the shared materials (no material of its own per item, or a crowd stops drawing in batches), lights and neon moving with the music through `Music`.
- [x] A random alien gets items by the odds; a saved alien keeps its items (`to_dict`), with the kit's fingerprints recorded again on purpose if they change (say so).
- [x] Far aliens wear the same items, glow included, and the switch between near and far does not show. Measure with `tools/bench.sh` at 40 and 1000 aliens, before and after, and record it.
- [x] The line-up shows every item in every finish on a few bodies; the alien lab can put any item on an alien.
- [x] The player can wear an item (a recipe field of `PlayerBody`).

### P2. Items as things

Starts when P1 is merged. Territory: `src/props/` (the kinds and the pool), the crowd's blows and grabbing, `Sandbox` for god mode, tests.

- [ ] Every item is also a `ThingKind`: knocked off an alien by a blow, it falls and lies about; grabbed off an alien's head (`F` near the head, the Big Walk way); thrown onto an alien's head, it lands and stays; worn by the player.
- [ ] God mode keys: drop an alien wearing a chosen item and finish, drop items; listed in the hints, every key's place checked against what is already taken on foot.
- [ ] What it costs with a crowd and things flying: measured and recorded.

## For every package

As in iteration 6 (`docs/specs/08-easy-instruments.md`, "For every package"): the standing rules, physical first, Big Walk for how things move, funny and alive beats correct, critical looks at your own screenshots over several rounds, tests through the real game, `tools/check.sh` (as `TEST_JOBS=4 tools/check.sh` while other agents run), an "As built" section, `CLAUDE.md` (the `CLAUDE.md` of the area it concerns, the root only for what holds everywhere) and the roadmap updated, the report. The party room and its lighting are not touched.

## As built by package P1

Any creature can wear things: `CreatureRecipe.worn` is a list of `Item`s, and `ItemFit` puts each on the body as it is built, fitted to whatever shape that body is, out of the kit's own blobs, noodles and a new ring, with the finish as instance parameters on the kit's shared materials. At the party nine in ten guests wear something, most two or three things; anywhere else one alien in five; by the odds in **`src/creature/item_ranges.gd`** (the file to edit), from dice of their own: every seed's body is the one it always was. Far aliens wear the same, drawn and finished by the graphics card. The line-up shows every item in every finish, the alien lab puts any item in any finish on an alien, and the player can wear something. Items are not things yet: that is P2.

The code: `src/creature/item.gd` (`Item`: one thing worn, as data), `item_ranges.gd` (`ItemRanges`: the odds), `item_maker.gd` (`ItemMaker`: a seed's items), `item_fit.gd` (`ItemFit`: how each item fits a body), `shaders/item_finish.gdshaderinc` (the finishes, included by the two creature shaders and their two far copies).

### The items

| Item | Weight | Where it goes, and how it fits an odd body |
|---|---|---|
| Party hat | 16 | A cone with a pompom. Balances on the tip of the middle antenna (or eye stalk) if there is one, upright whatever the noodle does; otherwise on the crown at a jaunty angle. Sized to the head only so far: a giant's is too small for it, a tiny one's too big. |
| Shades | 16 | A lens over every eye with one bar across all of them, and arms back to the head: five eyes in a row get five-eyed shades, eyes one above the other a ladder, a ring of eyes spokes from the middle one, one eye a monocle, eyes on stalks a tiny pair each, riding the stalks. Lenses are dark with a cartoon glint; with a shiny or rarer finish the lenses light up too. A second pair goes up on the forehead. |
| Clown nose | 11 | On the end of whatever nose there is: over a button, on the tip of a cone, on the end of a trunk (riding it as it swings), or in the middle of the face if there is none. |
| Boppers | 9 | A big ball on the tip of every antenna; for whoever has none, a headband over the top with two springs that wobble. |
| Hoop earrings | 9 | Hanging from ear balls, hooked over the tips of horns, or off the sides of the head. |
| Bling chain | 9 | Chunky beads round whatever passes for a neck, hanging lower at the front, with a medallion and a jewel. Every bead sits on the surface where it hangs, round a pear, a box or a cone; on a body of one blob it is a belt, which reads as a rubber ring. |
| Top hat | 9 | Too tall and too narrow, on whatever is on top of the head; antennae and eye stalks poke out of it. |
| Propeller cap | 8 | A dome over the top of the head with a twisted blade on a stalk that spins, faster while the music plays and with a jolt on every kick. |
| Crown | 3 | Five points and pearls round the head where it starts to round off, with a jewel at the front; a big one slips down over the eyes. |
| Halo | 3 | A ring floating above whatever is highest: the head, antennae, stalks, horns, hats. |

Two things in one place stack: a second hat sits on the first (a crown on a top hat), the halo above them all. The maker never gives two things for one place; the lab can.

### The finishes

| Finish | Out of 1000 | What it looks like |
|---|---|---|
| Solid | 760 | The item's colour, lit by its own glow as the body is. Each item has its own plain colours (top hats mostly black, clown noses mostly red, crowns yellow) and a second (a pompom, a band, jewels, the lenses). |
| Pattern | 140 | Two colours: stripes that wind round it (a party hat's), polka dots in rows, checks, a zigzag, leopard. |
| Metallic | 60 | Gold, silver, rose gold, copper, blue chrome, gunmetal, with a studio's lights reflected in it that are not in the room (a bright strip on the horizon, a hot spot): metal reads as metal where nothing lights it. |
| Shiny | 20 | Pearly, a rainbow sliding over it as it turns, with sparse glitter that twinkles brighter than white. |
| Glowing | 12 | Shines by itself, bright enough to bloom, breathing with the bar and swelling on every kick. |
| Neon | 5 | A dark body outlined in bright tubes and wound with more, pulsing with the kick, switching between its two colours every bar. |
| Lights | 3 | Rows of bulbs round it in every colour, chasing round twice a beat and all flashing on the kick. |

What moves with the music reads `DanceClock` (which reads `Music` only), passed to the shaders as one global, `wear_clock` (the beat, seconds, the kick, and a whirl for the propeller), set once a frame.

### The odds, and where

Where an alien is decides how dressed it is. Whatever makes aliens hands `ItemMaker` the odds of its place (an `ItemRanges`); with none it gets the plain ones.

- **At the party** (`ItemRanges.party()`: the room's crowd, `Crowd.dress`, which also dresses whoever drops in with Y): nine in ten guests wear something (`PARTY_WEAR` 0.9); of those, one thing a quarter of the time, two a third, three a quarter, four now and then (`PARTY_HOW_MANY`), never two in one place. Over 20,000 seeds: 90 % dressed, 1.96 things a guest (2.18 for a dressed one): 149 plain, 28 patterned, 12 metal, and **8 shiny or rarer in a hundred guests** (4 glowing or better, 1.6 neon or lit), about three in the room's usual forty.
- **Anywhere else** (`ItemRanges.new()`, the default: `CreatureMaker.random(seed)`, `Alien.new(seed)`, a crowd told `crowd.dress = ItemRanges.new()`, the line-up, the lab's kit aliens): one in five (`wear_chance` 0.2); of those, one thing 14 times in 19, two 4 times, three once: 26 things in a hundred aliens. Out of those 26, about 20 plain, 4 patterned, 1.6 metal, and a shiny, glowing, neon or lit one about once in a hundred (45 in the first 4,000 seeds; glowing or better about once in two hundred, neon or lights once in five hundred). No place uses these yet: the party is the only place with aliens, and the studio has none.
- A new place picks its odds by handing its own `ItemRanges` to whatever makes its aliens (`Crowd.dress`, `Alien.new(seed, null, dress)`, `CreatureMaker.random(seed, null, dress)`): `ItemRanges.party()`, `ItemRanges.new()`, or either changed.
- The finishes' odds are the same in every place: a rare finish is 4 % of things anywhere.
- Sizes: 0.85 to 1.2 of the usual for the body, and one in eight comes out silly, too small (0.5 to 0.7) or too big (1.5 to 2.1).
- Tested over 6,000 seeds, both ways (`test_items_come_by_the_odds`, `test_at_the_party_nearly_everybody_is_dressed`, which also checks the room's crowd and a guest dropped in).

### Seeds keep their looks

`ItemMaker.random(seed)` draws from a stream of its own (another multiplier and offset than the body's), after the body is made. `CreatureRecipe.to_dict()` leaves `worn` out when nothing is worn. **The kit's fingerprints in `tests/data/kit_seeds.txt` were not recorded again: they are byte for byte as before**, and the test hashes the body without what it wears, so all 405 seeds still pass against the file recorded before the lab. What seeds wear is fingerprinted in a new file, `tests/data/kit_items.txt` (the same 405 seeds, by the plain odds and by the party's), recorded with `RECORD_ITEMS=1 tools/test.sh --only items --test every_seed_wears`: changing the odds or adding an item changes it, and never a body. **It was recorded again on purpose when the party was dressed up** (the party's column is new; the plain column is as it was).

### How it is drawn

- **Shared materials.** An item's parts are the kit's blobs (ball, pill, box, drum), its noodle, and one new shared mesh, a thin ring (`CreatureParts.ring_mesh`), all on the kit's existing blob and noodle materials. `creature_blob` gained two instance parameters, `finish` (which finish and pattern, 0 for the body) and `spin` (whirls a turn, for the propeller), and takes an item's second colour in `tint_low`; `creature_noodle` gained `finish`. Body parts take the same path as before (`finish` 0), so a bare crowd looks as it did.
- **The global buffer.** Every part with instance parameters takes the same 16 slots in it whatever it sets, so the new parameters cost nothing there; what costs is the parts themselves. A dressed alien has more parts: a party hat 2, a top hat 3, a crown 12, shades 5 to 25, a chain 12 to 28. With the party dressed (two things a guest) that is about a thousand more for the 48 to 70 near aliens, against room for about 16,000.
- **Far aliens.** `FarAlien` reads an item's parts as rigid parts of the segment they hang from, as it reads everything else, and the card dances them with it. A ring is drawn by a seventh MultiMesh (`FarAlien.Kind.RING`, binding 11 in `far_crowd.glsl`). The finish rides in the instance data: a blob's split, which an item never has, holds `-(2 + finish + 64 (spin + 8))` (`FarAlien.worn_code`), its colour below the split holds the item's second colour, and a noodle's glow carries sixteen times its finish. `far_blob` and `far_noodle` include the same finish file as the near shaders, so a glowing hat glows the same far and near, and the propeller spins on the card too. Things that ride a noodle's tip (a party hat on an antenna, shades on stalks, boppers' springs) hold still far away, as antennae already did.

### Looking at them

- The line-up: `tools/shot.sh --arg lineup-items=top_hat --arg lineup-seeds=30 res://dev/lineup.tscn` (one item in every finish on one body), `--arg lineup-items=crown --arg lineup-finish=solid --arg lineup-seeds=20,17,12,16,5,30,44` (one item on seven bodies), `--arg lineup-items=all --arg lineup-finish=glowing --arg lineup-light=dark` (every item glowing, in the dark), `--arg lineup-finish=patterns` (every pattern), `--arg lineup-player --arg lineup-wear=party_hat:stripes,shades` (the player).
- In any scene: `--arg items=all` (everybody wears something), `items=none`, `item-kind=CROWN` (one thing each, that), `item-finish=NEON`, on top of whatever odds the place uses; `--arg player-wear=top_hat:metallic`.
- The lab: the **Items** group, three places each with an item, a finish, two colours, a pattern and a size (`tap=alien:item_1=crown`, `tap=alien:item_1_finish=glowing`). Recipes for aliens can rule them like any parameter (a party where everybody wears a crown), and saved aliens keep them by name (`item_1`, `item_1_finish`...). An alien saved before items loads bare.
- The player: `PlayerBody.wearing`, put on the recipe by `PlayerBody.design()`; nothing by default.
- The best ten pictures from the build (every item in every finish lit and dark, party hats and shades on seven bodies, a crowd of forty from the floor, a thousand from the stand, real rare seeds glowing in a crowd of a hundred, the player, near against far, the lab) are in the scratchpad of the session that built it, `9P1/`.

### How to add an item

1. A name at the end of `Item.Kind`, and its place in `Item.SLOTS`.
2. A function in `ItemFit` that builds it and a line for it in `dress()`. The helpers: `_part` (a blob or ring of the item, `second` for its second colour, `spin` to turn), `_tilted` (a part of a hat that leans with it), `_bar` (a thin bar from one point to another), `_ride` (on the tip of an antenna, a stalk or a trunk); `_seat` and `_raise` (what is on top of the head), `_highest` (above everything), `_reach` (how far out a segment's surface is at a height and an angle); and the anchors `CreatureBuild` keeps: `eyes`, `stalks`, `antennae`, `trunk`, `nose`, `nose_at`, `ears`, `pivots`, `joints`.
3. Its weight in `ItemRanges.kinds`, and its plain colours in `colours` and `seconds` if not the general ones.

Then look at it on seven bodies and in every finish (above); `test_every_item_fits_every_kind_of_body` puts it on 60 bodies and checks it stays near them. Adding one changes what seeds wear: record `kit_items.txt` again. A finish is a branch of `wear_look` in the include, a name in `Item.Finish`, its chance and colours in `ItemRanges` and `ItemMaker._dress`; there is room for one more before the code (`finish + 1 + 8 pattern`) has to widen.

### What it costs

`tools/bench.sh --counts 40,1000 --rounds 3 --against` a checkout of `main` (`46b7915`), alternating round by round, recorded in `docs/bench/crowd.tsv`. The middle of three rounds, in milliseconds; the load was under 1 at the start and about 10 by the end (another agent began work).

| Aliens | View | Frame, main | Frame, P1 | Worst twentieth, main / P1 | Card, main / P1 | Draw calls, main / P1 | Nodes, main / P1 | Triangles, main / P1 |
|---|---|---|---|---|---|---|---|---|
| 40 | door | 5.30 | 5.10 | 6.75 / 6.10 | 1.43 / 1.45 | 1,233 / 1,234 | 4,882 / 4,926 | 0.33M / 0.34M |
| 1000 | door | 6.93 | 7.06 | 8.94 / 8.57 | 2.90 / 3.19 | 1,018 / 1,023 | 6,065 / 6,128 | 7.01M / 7.70M |
| 40 | stand | 9.01 | 8.59 | 11.33 / 10.29 | 2.64 / 2.59 | 2,028 / 2,029 | 4,882 / 4,926 | 0.45M / 0.46M |
| 1000 | stand | 11.66 | 11.65 | 13.61 / 13.50 | 4.09 / 4.12 | 1,889 / 1,891 | 6,230 / 6,312 | 7.30M / 8.00M |

- **The frame is the same within the noise** at both counts and both views, and so is the crowd's own script (1.04 ms with forty, 2.48 to 2.83 with a thousand, as on main).
- **Draw calls: one to five more**: what is worn is drawn in the same batches as the bodies, plus the far crowd's seventh MultiMesh, for rings.
- **Nodes: 44 to 82 more**, the items of the near aliens who wear something.
- **Triangles: about a tenth more with a thousand** (7.0 to 7.7 million from the door): the far crowd's MultiMeshes are drawn whole, so every far alien's hat and chain is there. The card took 0.3 ms more from the door with a thousand and nothing that shows from the stand.
- Not timed apart: building an alien that comes near now builds what it wears too (a chain looks up the body's surface about seventy times as it is fitted).

**With the party dressed** (nine in ten guests, two things each), measured again the same way against `main` with P1 at the old odds (`65161ef`): the machine was very busy (load 9 at the start, 37 at the end, other agents running hidden games), so only the side-by-side comparison and the counts mean anything.

| Aliens | View | Frame, one in five / dressed | Card | Draw calls | Objects | Nodes | Triangles |
|---|---|---|---|---|---|---|---|
| 40 | door | 10.95 / 11.42 | 2.04 / 2.04 | 1,234 / 1,235 | 2,224 / 2,617 | 4,920 / 5,333 | 0.34M / 0.49M |
| 1000 | door | 19.13 / 21.14 | 5.29 / 7.37 | 1,030 / 1,031 | 2,175 / 2,645 | 6,124 / 6,676 | 7.70M / 12.24M |
| 40 | stand | 21.48 / 20.66 | 7.01 / 5.04 | 2,030 / 2,031 | 3,932 / 4,340 | 4,920 / 5,333 | 0.46M / 0.62M |
| 1000 | stand | 29.50 / 28.58 | 7.73 / 9.17 | 1,891 / 1,891 | 4,638 / 5,262 | 6,298 / 6,888 | 7.99M / 12.58M |

- **The frame is the same within the noise**, the crowd's script too: the parts are drawn in the same batches (one more draw call).
- **About 400 more nodes and objects with forty** (the items of the near guests), and **60 % more triangles with a thousand** (7.7 to 12.2 million from the door): the far crowd draws every far guest's hat, shades and chain, never culled part by part, and a ball is 400 triangles whether it is a head or a bead. The card's own time went up 1.4 to 2 ms with a thousand (and not with forty), though under this load the card's numbers were noisy too.
- If that ever matters: a ball with fewer triangles for the small parts (beads, pompoms, jewels, glints), or fewer, bigger beads, would take most of it back; neither is done.

### Research

Ideas only. **Big Walk** has no hats: three body parts painted from 21 colours, by another player with a brush, seen in a mirror, with three metallic paints unlocked late by a "Get Shiny" achievement, which is rarity shown by finish alone; its worn things are bags another player puts on you. House House's goose is dressed by somebody else too (a ribbon, a crown). **Fall Guys** tailors each costume to the bean and moves its eyes per costume, and its designers check that a costume reads zoomed out; **Among Us** has a visor slot named after the bean's own glass, the same idea as glasses going wherever the eyes are. Loot games show rarity by adding one channel a tier: Fortnite's silver, gold, holo foil and its reactive items that light up with music; Counter-Strike's finish styles and pattern seeds; Rocket League's animated decals; Pokémon's shiny sparkle; TF2's unusual particles over hats. What was taken: each finish adds one thing to the last (colour, pattern, a reflection, a rainbow, a glow, movement); glitter sparse and brighter than white so the bloom halos it; metal reflecting a light that is not there, since a dark room has nothing to reflect; items fitted from anchors on the body (the eyes, the noses, the antennae) rather than one place for all.

### Decisions the user might overturn

All first guesses.

- **The ten items**, their weights, and that the maker never gives two in one place.
- **The odds**: at the party nine in ten dressed, about two things each (the user's word, the numbers mine, judged from the dance floor); elsewhere one in five, 1.3 things each; rare (shiny and better) 4 % of things everywhere: about eight in a hundred guests at the party, one in a hundred aliens elsewhere. The user's example had shiny at 1 %; here shiny is 2 %, glowing 1.2 %, neon 0.5 % and lights 0.3 %, so the rarest finishes are the ones that move with the music.
- **Shades**: dark lenses with a glint, lit only from shiny up; a second pair on the forehead.
- **A party hat on an antenna stays upright**, balancing, instead of tilting with the noodle.
- **A chain on a body of one blob is a belt.**
- **Plain colours by item** (black top hats, red clown noses, gold crowns), and every finish from shiny up with colours of its own.
- **Silly sizes** one item in eight.
- **The player wears nothing** unless told.
- **Neon switches colour every bar, lights chase twice a beat, the glow breathes with the bar**, all three jump on the kick, and the propeller whirls faster with the music.
- **Three places for items in the lab and files**, named `item_1` to `item_3`.

### Limits

- What rides a noodle's tip holds still on far aliens (as antennae do); everything else is the same near and far, spin and glow included.
- Patterns and bulbs are worked out in metres round the part's own axis: on the caps of a drum and on small beads they crowd, and on far aliens at a distance they shimmer.
- Lenses are flat discs: on a round face with eyes far apart, the outer ones can cut into the head.
- One more finish fits before the shaders' code has to widen.

### What nobody has verified

Nobody has watched any of it move: the glow breathing, neon switching on the bar, bulbs chasing, glitter twinkling and the propeller spinning were judged from still frames and from what the clock feeds the shaders; whether they are fun or tiring at a party is the user's to say. Near against far was compared in stills of the same crowd drawn all near and all far, not while walking through a thousand. Whether a rare one makes you look twice across the dark floor is judged from screenshots.
