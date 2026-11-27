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

- [x] The three spaces and how they connect (decisions 1 and 2): plan it first as a plan view, then build it. A bigger dance floor with the DJ stand and the party's gear; the lobby where the player starts; the studio placed for the run.
- [x] Sound by space: the party's music on the dance floor, muffled in the lobby (no music of its own there), the studio as it is (package I's rules: only the heard room plays).
- [x] 400 guests by default: the dance floor's dancing (the party's cosmetic odds), the lobby's standing in small groups (the plain odds; their chatting is L3's), and the crowd's tricks keeping the frame within budget (measure).
- [x] Every scripted walk in `CLAUDE.md` and every test rewritten for the new places; the sandbox, lift-off, the song list, the shelf and the slots working there.

### L2. Lights and details: everything more (deferred)

Deferred by the user on 2026-11-27: "the lights and detail can wait for a next iteration". Not started.

Starts when L1 is merged. Territory: what the spaces look like (`src/room/` and its shaders, the lobby's and the dance floor's dressing), lights that follow the music on the dance floor.

- [ ] A real party place: more lights (more of them, moving, following the music as today's do), more details (a bar in the lobby, posters, plants, cables, speakers, a coat rack...), things you might grab. All in code.
- [ ] The lobby lit and dressed as a calm place, the dance floor as the opposite.
- [ ] The frame within budget with 400 guests (measure).

### L3. The lobby's life (deferred)

Deferred by the user on 2026-11-27: "ah no i don't want the chatting lobby either, also future iteration". Not started.

Starts when L1 is merged. Territory: the crowd's behaviour for the lobby (`src/crowd/`; `Alien` and `Crowd` are at gdlint's limits), its copy in `far_crowd.glsl` if far chatters need one.

- [ ] Aliens in the lobby stand in small groups and chat: turning to each other, gestures, nods, laughs, someone wandering from one group to another, never dancing. They notice the player going by with a cartridge overhead. Big Walk for how characters talk to each other.
- [ ] They react to the physical world as the dancers do (knocked over, carried, thrown, getting up and going back to their group).

## As built by package L1

### The plan

One building, three spaces on one line down its middle, built round the run. The **studio** stays where it was (its inside, its walks and its places untouched); in front of its window and door is the **lobby**, where the player comes in; through an arch in the lobby's far wall is the **hall**, the party, with the DJ stand at its far end. The runway, kept free of guests, runs straight from the studio's door through the lobby, the arch and the middle of the dance floor to a ramp up the middle of the stand's front, and the run with a cartridge overhead ends at the top of it, on the place kept for the mixer (`PartyRoom.MIXER_AT`), with the instruments round it. From the studio's door the stand is straight ahead (lit, under a frame of lamps); from the stand the studio's window is straight back, framed in warm light at the end of the lobby, through the arch. The crowd is on both sides of the runway the whole way through the hall (the crowd's edge at arm's length), the lobby's groups on both sides of it in the lobby, things lying about beside it, and anyone can leave it and push through the dancers instead. The stand has three ways on and off (the middle ramp, and a ramp up each of its sides to the walkway between its two rows), the lobby an arch, the studio its swing door: no dead ends, and no door that stops a running player.

The plan as drawn before building, and as built: `01-plan.png` (and `00-plan-draft.png`, the first draft, with the stand as it was before the mixer and the eight places were asked for) in the package's screenshot folder; in the game, `tools/shot.sh --arg rave-view=plan res://dev/rave.tscn` (the whole building straight down, on its side, the studio at the right).

### The building, in numbers

Metres; x across, z along the building (the studio at +Z, the stand at -Z), as before.

| | Now | Was (iteration 4, F) |
|---|---|---|
| The hall | 40 wide (x ±20), 29 deep (z -24 to 5), 9 high | the room: 28 × 26 × 7 |
| The lobby | 32 wide (x ±16), 7.6 deep (z 5.4 to 13), 4.5 high; warm floor and walls, four lamps, half the party's fog | (none) |
| The wall between | z 5.0 to 5.4, up to the hall's ceiling: the arch x ±3.5, 4 m high; glass either side from x ±4.4 to ±12, 0.8 to 3.7 m up; neon round the arch on the hall's side | |
| The studio | as it was: x ±6, z 13.4 to 23.8, its front the lobby's +Z wall | the same, behind the room's +Z wall |
| Where the player comes in | (0, 0, 10.5), in the lobby, facing the stand, the studio's door 2.7 m behind | the same point, in the room |
| The stand | 22 wide (x ±11), 9 deep (z -24 to -15), 1.3 high | 22 × 7.5, front at z -5.5 |
| Its ramps | the middle one 3.2 wide, from the front edge (z -15) down to z -10.4; one up each side, 2.4 wide, from x ±15.6 up to the stand's side at x ±11, its middle at z -19.4 (the walkway between the rows); all 4.6 long (16 degrees), railed both sides | two, 2.4 wide, at x ±7.4 down the front |
| The truss | two posts at the stand's front corners, a beam 6 m up across the front, eleven warm lamps and a cyan strip under it (flashing with the snare like the neon) | (none) |
| The dance floor | 34 × 14 m (x ±17, z -14 to 0), 23 × 10 of the old tiles at the old size; the sweep crosses it once a bar | 11.9 m square, 8 × 8 |
| The runway | 1.1 m either side of x 0, from the studio's door (z 13) to a step up the middle ramp (z -11.4); pink strips along its edges in the hall | two aisles from the door to the ramps |
| Guests | 400: 300 on the dance floor, 60 elsewhere in the hall, 40 in the lobby | 40: 28 on the dance floor, 12 about the room |
| Things lying about | 12: four round where the player comes in, a heap in the hall left of the arch, three on the stand (a beach ball at the front, a chair and a cone in the back corner beyond the bass keyboards) | 12 |

The moving lights, washes, light strips (13 now, 36 m long, from over the stand's front to the arch), the speaker stacks (1.8 times their size, on the floor in front of the side ramps) and the equalizer wall (on the back wall over the stand) are the room's as they were, placed and spread for the bigger hall; every reactive piece follows what it followed. A warm spot from over the stand lights the mixer's place, the booth and each of today's four instruments.

### The stand: the mixer and eight places

Asked for by the user while this package was being built, through the lead: cartridges will be plugged into one device on the stand, a mixer with a channel each and two racks (one playing, one being built for the next section), with eight instruments round it, one for each channel (two drum machines, two bass keyboards, two keys keyboards, two lead keyboards), the instruments being for playing live on top. Nothing of it is built; the stand is laid out for it.

| Place | Constant | Where (x, z), on the stand | Now |
|---|---|---|---|
| The mixer and its racks | `MIXER_AT`, `MIXER_ROOM` (4.2 × 2.8 m kept clear) | (0, -17.6): the middle of the front, at the top of the middle ramp | a lit outline |
| Keys 1, keys 2 | `KEYS_AT` | (-4, -17.5), (-8, -17.5): front row, towards -X | the keys keyboard, an empty place |
| Drums 1, drums 2 | `DRUMS_AT` | (4, -17.5), (8, -17.5): front row, towards +X | the drum machine, an empty place |
| Lead 1, lead 2 | `LEAD_AT` | (-4, -21), (-8, -21): back row, behind the keys | the lead keyboard, an empty place |
| Bass 1, bass 2 | `BASS_AT` | (4, -21), (8, -21): back row, behind the drums | the bass keyboard, an empty place |
| The booth | `BOOTH_POSITION` | (0, -21): back row, behind the mixer | the flat groovebox |
| The laptop | `LAPTOP_POSITION` | (9.9, -16.3): the front right corner, turned to the dance floor | the effects desk |
| The rack | `RACK_POSITION` | (-9.9, -23.47): the back left corner, against the wall | set aside, as it was |

Every instrument is turned round (`INSTRUMENT_TURN`, PI), its player behind it facing the crowd, about 0.9 m back. Each place keeps `PLACE_ROOM` (2.2 m across, 3.2 m from the instrument's front edge to behind its player's camera); between the rows is a walkway (z about -19.4) that the side ramps arrive on; behind the back row 2.1 m for the back row's cameras before the wall; the gaps between the inner and the outer places of a row (2.2 m, at x ±6) and between the mixer's room and the inner front places (1 m) let the player through. The empty places have dim outlines on the floor; the old names (`KEYBOARD_POSITION`, `DRUM_MACHINE_POSITION`, `LEAD_KEYBOARD_POSITION`, `BASS_KEYBOARD_POSITION`) are the first place of each kind.

### Sound by space

The lobby has no song player of its own: the party's is heard there through the arch and the glass, at `StudioSound.LOBBY_SHARE` (0.4 of full) through a low-pass at `LOBBY_CUTOFF` (420 Hz), opening on the last three metres to the arch and all there through it (`PartyRoom.muffled(point)`, 1 in the lobby to 0 in the hall, handed to `StudioSound.hear` by the studio each frame). From inside the studio the party now comes in through its door from beyond the lobby, so quieter (the door's leak times `LOBBY_SHARE`, its low-pass no higher than 840 Hz). Package I's rules hold: only the room that is heard plays (in the lobby the party plays, muffled, and the studio's engine rests), and a song shared by both rooms is heard full in the studio. Tested: muffled at the spawn, clearer at the arch, full and clear in the hall, muffled again back in the lobby.

### The guests by space

`GuestFloor` has a lobby now (`lobby`, `lobby_share`, `lobby_most`; `counts(count)` says how many stand where: a tenth in the lobby, up to 60, three quarters of the rest on the dance floor, never fewer than 28 there, the rest about the hall). The lobby's guests come last in the crowd (so `aliens[0]` and the cues that pick guests by number are dancers), each in a group of two to five on a ring round a middle of its own, groups at least 3.2 m apart, facing the middle (`gathered[index]`, `GuestFloor.facing`); they wear the plain odds (`Crowd.lobby_dress`, `ItemRanges.new()`: about one in five dressed) against the party's (`Crowd.dress`, nine in ten), and dance within `DanceRanges.still()` (no groove, no crouch, arms hanging, head still, no accent, mouth shut), which the far crowd's shader reads as standing still too: near or far, they stand facing each other, looking about and at the player going by, and nobody dances. Nobody stands on the runway, round where the player comes in (3.6 m), in front of the studio's window (`STUDIO_VIEW`, so that it looks out over the lobby at the party), within 2.2 m of a side ramp's foot, or within a metre of the stand, the ramps, the speakers or a wall. A guest dropped in with Y looks for a spot round where it lands first (`GuestFloor.FIND_NEAR`, 6 m: on the dance floor as close as the dancers stand, `packed`, else in the hall with elbow room), so it walks a few steps; in the lobby (and the studio) Y drops nobody in. Small changes to the crowd for this: `Alien.new` takes the moves of where it is (a fourth argument), and `Crowd` gained `lobby_dress`, `lobby_moves` and `guests` (how many it makes when it enters the tree, for tests). The lobby's chatting is L3's.

### The run

From beside the shelf to the top of the middle ramp, the mixer's place, about 9.5 seconds of the clunky walk with a cartridge overhead; to behind the keys keyboard and the drop into its slot about 11 (traced: out of the studio's door at 2 s, through the arch at 4 s, up the ramp at 9 s). On the way: the studio's door swinging, the lobby's groups either side and the things lying about round where the player came in, the dancers either side of the runway at arm's length the whole way across the hall, the truss and the mixer's lit outline ahead. Tested through the real game (`tests/test_the_playground.gd`): taken off the shelf and held up, walked out of the studio, through the lobby and the arch, down the runway, up the middle ramp and round to behind the keys keyboard, never leaving the hands or coming down from over the head, in 6 to 15 seconds of walking, then dropped by the slot, slammed in, and poured into the keys on the bar line.

### Lift-off

The moment is the hall's: `Liftoff.room` is `PartyRoom.HALL`, and the lobby keeps its weight through an `Area3D` that overrides gravity there, as the studio's does (with a low ceiling, a player afloat with a thing over their head put things through it); the crowd lifts only the guests whose spot is in the hall. Tested from the hall and from the stand, with the lobby's guests on their feet throughout.

### Walks, places, views

Every scripted walk in `CLAUDE.md` that started at the old door was found again by tracing (`--arg rave-trace=10`) and focusing at the end, on two crowd seeds: the booth, the keyboard, the drum machine, the bass and lead keyboards, the laptop, the rack, and the run with a cartridge; the studio's walks, the chair and the shelf are unchanged, since the spawn and the studio did not move. `dev/rave.tscn` knows places by name (`--arg rave-place=stand`, `lobby`, `door`, `shelf`, `arch`, `floor`, `mixer`; `PLACES` in `dev/rave.gd`), so that the next change of layout moves them in one place, and has new views (`lobby`, `arch`, `run`; `plan` shows the whole building). `tools/bench.sh` has a `lobby` view and gives each checkout its own stand, floor and lobby (by name where the checkout knows them).

### Tests

New: `tests/test_the_playground.gd` (the three spaces on one line and the stand's places; sound by space; the 400 guests by space with their odds, groups and stillness; the run). Rewritten for the new places: `test_the_room.gd` (all three ramps, the walks from the lobby to the six pieces of gear through the gaps between the places, the chair thrown off the stand's front, guests off the runway, the drop-in near where it lands and refused in the lobby), `test_the_studio.gd` (the party muffled in the lobby and full in the hall), `test_together.gd` (lift-off from the hall, with a crowd small enough to be all near), `test_the_aliens.gd`, `test_things.gd`, `test_the_laptop.gd`, `test_the_studio_laptop.gd`, `test_synth_keyboard.gd`, `test_the_drum_machine.gd`.

### What it costs

Measured with `tools/bench.sh --counts 400,1000 --views floor,stand,lobby --rounds 2 --against` the commit this branch started from (the old room, each in turn, on a machine shared with other agents and the user's playtest, load 4 to 8; recorded in `docs/bench/crowd.tsv`). Each layout is measured from its own places: the old room's "lobby" is its door, where the player came in.

| View | Guests | Frame, old room | Frame, the playground | p95, old / new | Draw calls, old / new |
|---|---|---|---|---|---|
| The dance floor | 400 | 15.9 ms | 12.8 ms | 18.8 / 15.0 | 1035 / 1204 |
| The dance floor | 1000 | 11.8 ms | 10.0 ms | 14.0 / 11.3 | 1016 / 1056 |
| The stand | 400 | 14.9 ms | 14.0 ms | 18.6 / 16.6 | 1890 / 1814 |
| The stand | 1000 | 18.8 ms | 16.3 ms | 24.2 / 21.6 | 1892 / 1814 |
| Where the player comes in (the lobby; the old door) | 400 | 7.9 ms | 5.8 ms | 9.6 / 7.6 | 1019 / 1086 |
| Where the player comes in | 1000 | 8.0 ms | 5.7 ms | 10.2 / 6.6 | 1022 / 1081 |

The playground costs no more than the old room in any view, and less in most: the same crowd is spread over a hall twice the floor, so fewer guests are near the camera and run in full (on the floor at 400, 37 every frame against 46), and from the lobby the camera has a wall and the arch in front of it, with only the lobby's own guests near (6 run every frame). The spread between rounds is wide on the old room's side (the floor at 400 went from 12 to 20 ms), so the honest reading is "the same or better", not the exact gains. The four lobby lamps, the six spots on the stand, the truss, the glass and the lobby's thinner fog do not show; the bigger dance floor (230 tiles instead of 64) is a few more draw calls. 400 guests by default cost about what 1000 do in this hall seen from the floor, because the far crowd draws them.

### Decisions (the user may overturn any)

- **The studio did not move**: the lobby goes between it and the hall, so its window looks out over the lobby, through the arch and the glass, at the party, and its door opens onto the lobby. Every studio walk and place stays as it was.
- **One straight line** from the studio's door to the mixer: the runway down the middle of the dance floor, kept free, the crowd on both sides. The stand and the studio are found by looking straight ahead or straight back.
- **The middle of the stand's front is the mixer's** (empty, outlined), with the eight places round it; the booth moved behind it into the back row; the side ramps moved from the front to the stand's sides, arriving between the two rows; the laptop is in the front right corner, the rack in the back left.
- **The run is about 9.5 s** to the mixer's place (11 s to an instrument): longer than the old room's 7 or so, for "more room in the dance floor". Shortening it is moving the stand forward (`HALL_BACK`).
- **The lobby keeps its weight** in the low-gravity moment, and **Y drops nobody in there**: the party is the hall.
- **The lobby is calm by construction** (lower, warm, four lamps, half the fog, no neon) but not dressed: L2's. The party's picture effects (the post shader, the lens) still reach it, as they reach the hall; the keys' glow on the guests and the held effect's hands-up reach the lobby's guests too (one number for the whole crowd).
- **400 guests**: 300 dancing on the floor, 60 about the hall, 40 standing in the lobby.
- **A frame of lamps over the stand** (the truss) as its sign from the far end, **neon round the arch** and along the runway's edges in the hall, and **a warm frame round the studio's front**, for finding the way; L2 may restyle them.

### Edits outside the room

`src/crowd/` (`GuestFloor`'s lobby, groups, counts and spots near where a guest lands; `Crowd.COUNT` 400, `lobby_dress`, `lobby_moves`, `guests`, the lobby's guests made and faced, lift-off sparing the lobby; `Alien.new`'s fourth argument; `DanceRanges.still`), `src/studio/` (its constants from the lobby's wall, its front painted as the lobby; `StudioSound`'s lobby), `src/props/sandbox.gd` (where things lie, `effects_kept_out`), `src/main.gd` (Y kept out of the lobby), `dev/rave.gd`, `tools/bench.sh`, the tests above, `CLAUDE.md`, this spec and the roadmap.

### What nobody has verified

Nobody has walked it by hand, or heard it: the muffled party in the lobby is bus volume and a low-pass, set by numbers. Whether 9.5 seconds feels like a good run or a long one, whether the runway reads as a runway or as a gap in the crowd, whether the stand and the studio are found at a glance with the music going and the fog thick, whether the lobby feels like a lobby with its guests standing still, and whether the mixer's outline and the empty places read as "something goes here": all judged from stills, traces and tests. The lobby's guests do not chat yet (L3). The room is a shell with its old dressing spread out (L2).
