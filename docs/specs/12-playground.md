# Iteration 8: the playground (lobby, dance floor, studio)

Started 2026-11-27 on the user's word, from their first deep playtest, beside iteration 7 (song structure).

## What the user said

> "I found a super fun emerging gameplay mechanic that we need to explore: Making music from cartridges is fun af, and mixing genres give unexpected cool moments, if you take a lofi lead or drums and put it on top of a house song, it's amazing for a while."

> "Running clunky and funny from the studio to the DJ stand and switching 1 cartridge at the time, and transforming the song is really fun, and a lot things can happen in the middle that grab your attention, that's the game loop right there. You need to constantly go from studio to scenario to build the song. Maybe in latest stages you have a bunch of things that helps you, you can carry more than 1 cartridge, you have a skateboard to move faster, etc. Upgrades"

> "But right now the low level feeling is funny as hell. So we need to keep it and embrace it."

> "So: Cartridges with stuff you can carry and plug to transform the music playing live is a sick mechanic that I love. The path between the scenario and the studio is a core level design and anything that happen in the middle that grab our attention too."

> "We can rework the sandbox level mmaybe with a better design for this is mind, a better layout, and 3 separate spaces: Lobby, no music, a few aliens chatting, no dancing, much less cosmetic but still some cosmetics. The dance floor everyone dancing and most with cosmetics. The studio. Make a nice layout that feels like a real party place, more room in the dance floor, more lights, more details, 400 default alien count, everything MORE, we don't need to be super worry about level design this never will be a level, is my god dj playground"

## The goal

The playground feels like a real party place built around the game loop the user found: carry a cartridge from the studio's shelf to the DJ stand, plug it in, hear the song change, run back for the next, with things on the way that grab your attention. Three spaces: a lobby, a dance floor, the studio. Everything more: room, lights, detail, guests (400 by default).

## Decisions (the user may overturn any)

1. **Three spaces, one building.** The **lobby**: where you come in, no music of its own (the party heard through the walls and doors, muffled), a few aliens standing in small groups chatting, nobody dancing, few cosmetics (the plain odds). The **dance floor**: big, the DJ stand with the party's gear, everybody dancing, most dressed (the party's odds), lights everywhere. The **studio**: as it is inside (the back row, the shelf of cartridges, the sofa, the window onto the dance floor), placed so that the run between its shelf and the DJ stand is a real path.
2. **The path is level design.** The run from the studio's shelf to the stand should take a good handful of seconds of the clunky walk, cross or skirt the dance floor and pass through things that can grab the attention (the crowd's edge, the lobby's chatters, things lying about), with no dead ends, no fiddly doors that stop a running player, and the cartridge carried overhead the whole way. Someone carrying a cartridge should always see where the stand and the studio are.
3. **The party room's look may change** for this: the "do not polish or restyle the party room" rule is lifted for the playground. Still all art in code, still the game's own style (no imitation of any real venue).
4. **400 guests by default**, spread over the spaces (most on the dance floor, a few dozen in the lobby), within the frame budget of `tools/bench.sh` (night package N2's near and far crowd).
5. **The run stays clunky and funny.** No upgrades yet (carrying more, a skateboard): they are for later, on the user's word.
6. Everything that works today keeps working in the new layout: the instruments on the stand, the laptop's effects, the cartridge slots and the shelf, the song list and the sharing between rooms (the party and the studio; the lobby has no music of its own), lift-off, the sandbox keys, the alien lab, the scripted walks of `tools/shot.sh` and the tests (rewritten for the new places).

## For every package

As in iteration 7 (`docs/specs/11-song-structure.md`, "For every package"): the standing rules, the user playtesting on this machine (modest load, `TEST_JOBS=4 tools/check.sh` at the end, no `pgrep -f` waiting loops), physical first, Big Walk for how things move and feel, funny and alive beats correct, critical looks at your own screenshots over several rounds, a plan view and views from where the player stands, tests through the real game, "As built", `CLAUDE.md` and the roadmap updated, the report. Measure with `tools/bench.sh` before and after.

## Packages

Order: L1 first. L2 and L3 when L1 is merged, side by side.

### L1. The layout

Territory: `src/room/` (`PartyRoom` and what it builds), where the studio and the gear stand (`src/studio/studio.gd`'s placement, the gear's places), the crowd's spots (`GuestFloor` and the crowd's count), the walks in `CLAUDE.md` and every test that walks somewhere.

- [ ] The three spaces and how they connect (decisions 1 and 2): plan it first as a plan view, then build it. A bigger dance floor with the DJ stand and the party's gear; the lobby where the player starts; the studio placed for the run.
- [ ] Sound by space: the party's music on the dance floor, muffled in the lobby (no music of its own there), the studio as it is (package I's rules: only the heard room plays).
- [ ] 400 guests by default: the dance floor's dancing (the party's cosmetic odds), the lobby's standing in small groups (the plain odds; their chatting is L3's), and the crowd's tricks keeping the frame within budget (measure).
- [ ] Every scripted walk in `CLAUDE.md` and every test rewritten for the new places; the sandbox, lift-off, the song list, the shelf and the slots working there.

### L2. Lights and details: everything more

Starts when L1 is merged. Territory: what the spaces look like (`src/room/` and its shaders, the lobby's and the dance floor's dressing), lights that follow the music on the dance floor.

- [ ] A real party place: more lights (more of them, moving, following the music as today's do), more details (a bar in the lobby, posters, plants, cables, speakers, a coat rack...), things you might grab. All in code.
- [ ] The lobby lit and dressed as a calm place, the dance floor as the opposite.
- [ ] The frame within budget with 400 guests (measure).

### L3. The lobby's life

Starts when L1 is merged. Territory: the crowd's behaviour for the lobby (`src/crowd/`; `Alien` and `Crowd` are at gdlint's limits), its copy in `far_crowd.glsl` if far chatters need one.

- [ ] Aliens in the lobby stand in small groups and chat: turning to each other, gestures, nods, laughs, someone wandering from one group to another, never dancing. They notice the player going by with a cartridge overhead. Big Walk for how characters talk to each other.
- [ ] They react to the physical world as the dancers do (knocked over, carried, thrown, getting up and going back to their group).
