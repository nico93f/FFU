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

As in iteration 7 (`docs/specs/11-song-structure.md`, "For every package"): the standing rules, the user playtesting on this machine (modest load, `TEST_JOBS=4 tools/check.sh` at the end, no `pgrep -f` waiting loops), physical first, Big Walk for how things move and feel, funny and alive beats correct, critical looks at your own screenshots over several rounds, a plan view and views from where the player stands, tests through the real game, "As built", `CLAUDE.md` (the `CLAUDE.md` of the area it concerns, the root only for what holds everywhere) and the roadmap updated, the report. Measure with `tools/bench.sh` before and after.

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

**Its lights were built on 2026-11-28 as iteration 9's package E** (`docs/specs/13-a-living-party.md`, "E. The peak of the party: club lighting" and "As built by package E"): the hall dark on a dimmer, a show of moving beams, washes and blinders that follows the song, the cost measured. What is left of L2 is its details (the bar, posters, plants, things to grab) and the lobby's dressing.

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

Built twice. The first layout (merged 2026-11-27) put the three spaces on one line, the lobby between the studio and the hall and a runway kept free of guests down the middle; the user played it and asked for another, and this section is the second, the one in the game.

### What the user said about the first layout

> "The free line to walk from the stage to the studio: Having to walk in between dozens of aliens and pushing them with a cartridge on your hands is super funny, a direct straight line with almost no aliens is boring, it should not be that easy to travel from one to the other."

> "I don't like the lobby, I don't like how there's no wall or door and the music volume is so different, if feels very unrealistic and it breaks inmersion. The lobby should be a separate room and it should not be in between the party and the studio."

With a sketch: the studio top left, the party in the middle, the lobby bottom right.

### The plan

Three rooms, none between the other two. The **hall** is the party: the dance floor, the DJ stand at its far end, most of the guests. The **studio** is where it always was, off the hall's near end, its long window and its swing door straight onto the hall, and the player comes in just in front of its door, facing the stand (decision: the studio's door rather than the lobby, so that the run starts where the player stands, every studio walk stays as it was, and the lobby is somewhere to go, not something to cross). The **lobby** is a room apart off the hall's right-hand wall, near the stand end, behind a swing door like the studio's: warm, low, calm, with its own walls and ceiling, the party heard through them.

Nothing is kept free between the studio and the stand. The run with a cartridge overhead goes out of the studio's door, straight across the hall into the crowd, through the packed front of the dance floor, pushing guests aside, and up the middle ramp to the mixer's place. The guests stand packed on the 13 m before the stand, where they shift a little when pushed and do not part, and looser over the rest of the hall; nobody stands at the foot of a ramp, round where the player comes in, or either side of the lobby's door, so the stand can be got onto and the doors opened, if not easily. From the studio's door the stand is straight ahead, under its frame of lamps; from the stand the studio's window glows at the far end of the hall, in its warm frame.

The plan as drawn and as built: `20-plan-drawn.png` in the package's screenshot folder (the first layout's are `00-plan-draft.png` and `01-plan.png`); in the game, `tools/shot.sh --arg rave-view=plan res://dev/rave.tscn`, straight down on the whole building with the ceilings taken away, the stand at the top, the studio at the bottom and the lobby at the right.

### The building, in numbers

Metres; x across, z along the hall (the studio at +Z, the stand at -Z), as before.

| | Now | The first layout | Iteration 4, F |
|---|---|---|---|
| The hall (`HALL`) | 40 wide (x ±20), 37 deep (z -24 to 13), 9 high | 40 × 29 (z -24 to 5), the lobby beyond | the room: 28 × 26 × 7 |
| The studio | as it was: x ±6, z 13.4 to 23.8; its front, window and door in the hall's +Z wall, a warm frame round it | the same, its front the lobby's wall | the same, behind the room's +Z wall |
| Where the player comes in (`SPAWN_POSITION`) | (0, 0, 10.5), in the hall, facing the stand, the studio's door 2.5 m behind | the same point, in the lobby | the same point |
| The lobby (`LOBBY`) | x 20.4 to 34.4 (14 wide), z -24 to -8 (16 deep), 4.5 high; warm floor, walls and ceiling, four lamps, half the party's fog, its own weight | 32 × 7.6 between the studio and the hall, an arch and glass onto the hall | (none) |
| The lobby's door (`lobby_door`) | a `StudioDoor` in the hall's +X wall at z -11.5, as wide as the studio's (1.64 m), swinging both ways as the player walks through; neon stops either side of it, a warm frame round it | an open arch 7 m wide | |
| The stand, its ramps, the truss | unchanged from the first layout: 22 × 9 (x ±11, z -24 to -15), 1.3 high; the middle ramp 3.2 wide down to z -10.4; one up each side from x ±15.6, at z -19.4 | | 22 × 7.5, front at z -5.5 |
| The dance floor | 34 × 21 m of lit tiles (x ±17, z -14 to 7), 23 × 14 of the old tiles | 34 × 14 | 11.9 m square |
| Where the guests are packed (`PACKED`) | x ±17, z -14 to -1: the 13 m before the stand | the dance floor, either side of the runway | |
| Guests | 400: 306 packed on the front of the dance floor, 54 over the rest of the hall, 40 in the lobby | 300, 60, 40 | 40 |
| Kept clear of guests | a ramp's foot (2.2 m, `RAMP_FOOT_CLEAR`), where the player comes in (3.6 m, `SPAWN_CLEAR`), either side of the lobby's door (2 m, `DOOR_CLEAR`), a metre from the stand, the ramps, the speakers and the walls; no aisles (`aisles()` is empty) | also the runway and the studio's window | the two aisles |
| Things lying about | 12: four round where the player comes in, a heap in the hall's corner left of the studio's window, three on the stand | the same, the heap left of the arch | 12 |

The moving lights, washes, light strips (now running the hall's whole length, to a metre short of the studio's front), speakers and the equalizer wall are as in the first layout, spread for the longer hall.

### The stand: the mixer and eight places

Asked for by the user while the first layout was being built, through the lead: cartridges will be plugged into one device on the stand, a mixer with a channel each and two racks (one playing, one being built for the next section), with eight instruments round it, one for each channel (two drum machines, two bass keyboards, two keys keyboards, two lead keyboards), the instruments being for playing live on top. Nothing of it is built; the stand is laid out for it. Unchanged by the second layout, so that package C of iteration 7 builds on it.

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

In the hall the party is full and clear, from where the player comes in to the stand: there is nothing in between any more. The studio is package C's and I's, unchanged: its door leaks the party in, more as it swings open and the nearer the player is to it, and only the room that is heard plays.

The lobby has no song player of its own: the party is heard there through its wall and its door, the way the studio hears it. With the door shut, at `StudioSound.THROUGH_WALL` (0.12 of full, about -18 dB) through a low-pass at `WALL_MUFFLED` (200 Hz): the bass and the kick through the wall. As the door swings open the leak through it is added, by the studio's own rule (`THROUGH_DOOR`, falling off with the distance from the doorway, `FALL_OFF`), up to about 0.8 and a low-pass that opens towards 20 kHz beside the open door. Walking out, the lobby's share fades over the metre either side of the doorway's plane (`PartyRoom.lobby_at` gives how far into the lobby the ears are and how open the door is to them; the studio hands it to `StudioSound.hear` each frame), while the door is open because the player is pushing it, so there is no step anywhere: walking out through the door, the biggest change from one physics frame to the next is tested to stay under 0.3 of full volume, and the bus follows smoothly (`FOLLOW`). Tested: quiet and muffled inside with the door shut, twice as loud and twice as clear beside it with the door swung open, quiet again when it swings shut, full in the hall after walking out.

### The guests by space

(Since iteration 9's package D, `docs/specs/13-a-living-party.md`, the dance floor's 306 are split differently: the two star platforms out in the hall, at (±7, 0.5), each have a crowd of about 35 packed round them in two rings, and each spot at the stand's front a ring of the front rows; the rest, about 230, are scattered over `PACKED` as before, a front row at the rail facing the stand and rings of friends behind it. Nobody stands within 0.8 m of a platform's edge. See "As built by package D" there.)

As in the first layout (`GuestFloor`'s lobby, its groups facing each other, the plain odds, `DanceRanges.still`; see the first layout's notes in the history of this file), with these changes. The dance floor's guests stand on `PartyRoom.PACKED`, the front 13 m of it (`floor_area`), 0.9 m apart; `GuestFloor.floor_share` (the room's `FLOOR_SHARE`, 0.85) puts 306 of the 360 who dance there, the rest about the hall, where they keep their elbow room. A packed guest steps aside no further than `GuestFloor.PACKED_ASIDE` (0.3) of the way to its neighbours (`GuestFloor.elbow`): pushed, the packed crowd shifts and squeezes and the player shoves through it; the looser guests step aside as before. The keep-clear circles are the crowd plan's `keep_clear`; `keep_out` is the walls (each wall's real rectangle, the lobby's included) and the speakers. The lobby's 40 stand in groups in its own room.

A guest dropped in with Y, or asked in by `Crowd.invite`, takes no spot within reach of the player or of a thing lying about (`GuestFloor.taken`, circles round the player and each loose thing, handed to `free_spot`), and guests dropped in one after another, within a second and a metre of each other, land side by side instead of on top of one another (`Sandbox._beside`). Y in the lobby or the studio drops nobody in, as before.

### The run

From beside the shelf to the mixer's place about ten seconds of the clunky walk with a cartridge overhead, and twelve to behind the keys keyboard and the drop into its slot (traced on crowd seed 3: out of the studio's door at 2.3 s, into the packed crowd at 5.7 s, out of it at the middle ramp's foot at 8 s, at the top of the ramp at 9.3 s). That is about what the first layout's runway took: across the packed front the player still makes 3.8 m a second against 4.2 on the open floor, because the guests are shoved aside as they are reached, seven to twelve of them on the way. The crowd's resistance is a matter of its behaviour (how fast a guest steps aside, `Alien.ASIDE_SPEED`, 3 m/s; how far a packed one may, `PACKED_ASIDE`; how hard the player pushes): left as it is for the user to try, since how it feels to push through is a taste call. Tested through the real game (`tests/test_the_playground.gd`): taken off the shelf and held up, out of the studio's door, across the hall through the crowd to the middle ramp's foot within a generous minute (side-stepping when stuck, as a player would), at least four guests shoved on the way, up the ramp and round to behind the keys keyboard, never leaving the hands or coming down from over the head, then dropped by the slot, slammed in, and poured into the keys on the bar line.

### Lift-off

The moment is the hall's (`Liftoff.room` is `PartyRoom.HALL`); the lobby keeps its weight through an `Area3D` over its own room, as the studio does; the crowd lifts only the guests whose spot is in the hall. Tested from the hall and from the stand, with the lobby's guests on their feet throughout, and a chair in the lobby staying on its floor.

### Walks, places, views

No scripted walk crosses the crowd any more except the run itself: every walk to gear in `CLAUDE.md` starts on the stand, at the top of the middle ramp (`--arg rave-place=apron` in `res://dev/rave.tscn`), or at the gear's own place (`--arg rave-place=keys --input 20:interact`; `drums`, `lead`, `bass`, `booth`, `laptop`, `rack`, `shelf`), each traced and focused at the end. The studio's walks and the chair are unchanged, since the spawn and the studio did not move. The run is given with its crowd seed (3), since another crowd may turn it aside. New places: `lobbydoor` (in front of the lobby's door, in the hall), `foot` (the middle ramp's foot), `apron`, and one for each piece of gear; gone: `arch`. New views: `lobbydoor` (the lobby's door from the hall, over the crowd), `run` (down the hall from over the studio's door); `lobby` looks at the lobby's door from its far corner; `plan` has the stand at the top.

### Tests

What changed for the second layout: nothing walks through the crowd and expects to get anywhere unless walking through the crowd is what is tested. `test_the_room.gd`'s walks to the six pieces of gear start at the top of the middle ramp (`Player.stand`), not where the player comes in; its drop-in test stands the player with `Player.stand` instead of setting the position (which, to the physics engine, is a body flying at sixty metres a second through whatever is on the way). `test_the_playground.gd` checks the new building (the studio onto the hall, the lobby's door in the hall's side, the straight line from where the player comes in to the mixer never in the lobby, no aisles, more than eight guests on that straight line, the ramp feet clear), the lobby heard through its wall and door, and the run through the crowd (a generous minute, side-steps when stuck, at least four guests shoved). `test_the_studio.gd` hears the party full where the player comes in; `test_together.gd`'s lift-off puts away the things lying round where the player stands, so that the one grabbed in mid air is the one floating by; `test_the_aliens.gd`'s big crowd looks at the packed front, where the guests now are; `test_the_far_crowd.gd` has a test for the cause of the flake below.

**The flake** (`test_the_room.gd`'s drop-in test, "they land, walk to spots of their own", now and then under load): it did not fail here in 12 runs at `--busy 40` on either layout, nor in 6 at `--busy 120`; but its sibling, a knocked-over guest walking home off the stand, failed the same way in a full run, and that showed the cause. A guest walking the last few centimetres home is calm (`Alien.calm` counts anything within one and a half shuffles, 0.45 m, as on its spot), so the crowd may send it far just then, when the camera is turned away; a far alien is never moved again, and it stayed up to 0.45 m short of its spot for good, never `at_home()` (which wants it within 5 cm). Whether it went far before or after the last step depended on when the ranking ran, which is why it showed only on a busy machine. Now `NearAndFar._go_far` puts the alien on its spot as it goes (the card draws it there anyway). Checked: the drop-in test 12 of 12 and the walk-home test 8 of 8 at `--busy 40`. Also fixed on the way, as things that could make the drop-in test fail: a dropped-in guest could take a spot under the player or under a thing lying about, and two dropped in a moment apart could land on one another (both above).

**Skipped since 2026-11-28** (the user: "we can skip the damn chair test for now"): `test_the_room.gd`'s chair carried up and thrown off the stand, now named `skipped_a_thing_carried_up_and_thrown_off_the_stand_lands_in_the_crowd`. About one run in six the chair comes down on the head of a guest packed in front of the stand and stays there: a thing resting on a dancing guest's pillar only counts as leaning on it (`Crowd._scan`), and a packed guest's step aside (`PACKED_ASIDE`) is too short to drop it. A gap in the game, not only the test: bring the test back (rename it `test_...`) with a fix, a guest shrugging off what lies on its head or the thing sliding off.

### What it costs

Measured with `tools/bench.sh --counts 400,1000 --views floor,stand,lobby --rounds 2 --against` the first layout (`f200d2c`, main with it merged), each in turn, on a machine shared with other agents and the user's playtest (load 12 falling to 2); recorded in `docs/bench/crowd.tsv`. Each layout from its own places: the lobby view is from inside each one's lobby, looking towards the hall.

| View | Guests | Frame, first layout | Frame, now | p95, first / now | Draw calls, first / now | Aliens run every frame, first / now |
|---|---|---|---|---|---|---|
| The dance floor | 400 | 12.2 ms | 12.8 ms | 14.5 / 14.7 | 1203 / 1086 | 37 / 48 |
| The dance floor | 1000 | 13.8 ms | 13.1 ms | 18.9 / 14.9 | 1058 / 1063 | 49 / 48 |
| The stand | 400 | 17.0 ms | 17.0 ms | 18.9 / 19.4 | 1843 / 1820 | 6 / 8 |
| The stand | 1000 | 17.3 ms | 16.8 ms | 19.2 / 19.4 | 1844 / 1819 | 13 / 15 |
| The lobby | 400 | 11.0 ms | 12.1 ms | 13.2 / 14.2 | 1100 / 2029 | 6 / 17 |
| The lobby | 1000 | 10.5 ms | 13.2 ms | 12.7 / 15.7 | 1095 / 2000 | 7 / 33 |

The dance floor and the stand cost what they did, within the spread between rounds (a millisecond or more on both sides). The lobby costs one to three milliseconds more, though it is a smaller, closed room: its camera looks towards the hall through its wall, and the game has no occlusion culling, so the stand's gear behind the wall is drawn (900 more draw calls, about what the stand view has) and the packed crowd behind it counts as in the picture, so more guests are run in full. It is still the cheapest view but one, under the stand's. If it matters: box occluders on the lobby's walls (`OccluderInstance3D` with a `BoxOccluder3D`, made in code, and occlusion culling turned on in `project.godot`), or the crowd's ranking told what is behind a wall; neither is done here.

### Decisions (the user may overturn any)

- **The player comes in at the studio's door**, in the hall, facing the stand, not in the lobby: the run starts where the player stands, and the lobby is a place to go to. Moving the start into the lobby is `SPAWN_POSITION` (and the walks that start there).
- **The lobby is off the hall's +X wall near the stand end**, the sketch's bottom right turned to the hall: away from the run, reached through a door from the side of the dance floor. Its door is a swing door like the studio's, which the player walks through without stopping.
- **The packed crowd is the front of the dance floor**, the 13 m before the stand, where the run has to go; the back of the floor and the rest of the hall are looser, so that the start of the run is open and the push comes at the end, in front of the stand. Nobody stands at a ramp's foot.
- **The crowd's resistance is as it was** (guests step aside at 3 m/s), apart from packed guests stepping aside less: the push slows the run by a tenth, not more. Making it harder is the crowd's behaviour, for the user to judge first.
- **The stand, the mixer's place, the eight places, `PLACE_ROOM`, `INSTRUMENT_TURN` and the ramps did not move**, as asked.
- **The lobby keeps its weight** in the low-gravity moment, and **Y drops nobody in there**: the party is the hall.
- **The lobby is calm by construction** (lower, warm, four lamps, half the fog, no neon) but not dressed: L2's.

### Edits outside the room

`src/crowd/` (`GuestFloor`'s lobby, groups and counts, `floor_share`, `PACKED_ASIDE`, `taken`; `Crowd.COUNT` 400, `lobby_dress`, `lobby_moves`, `guests`, `invite` keeping off the player and things; `NearAndFar._go_far` putting an alien on its spot; `Alien.new`'s fourth argument; `DanceRanges.still`), `src/studio/` (its constants from the hall's end again, `lobby` handed in by `Main`; `StudioSound`'s wall and door for the lobby; `StudioDoor` working in any wall, its pushers taken in its own frame), `src/props/sandbox.gd` (where things lie, `effects_kept_out`, drops side by side), `src/main.gd` (the lobby's door and hearing, Y kept out of the lobby), `dev/rave.gd`, `tools/bench.sh`, the tests above, `CLAUDE.md`, this spec and the roadmap.

### What nobody has verified

Nobody has walked the second layout by hand, or heard it: the party through the lobby's wall and door is bus volume and a low-pass set by numbers. Whether ten seconds through the crowd feels like a funny push or a slog (or, since the guests make way quickly, still too easy), whether the stand is found from the studio's door with the music going and the fog thick, whether the lobby is found at all from the dance floor (its door is in the side wall, about 10 m from the stand's front corner, with only a warm frame and a gap in the neon to say so), and whether the lobby feels like a room apart: all judged from stills, traces and tests. The lobby's guests do not chat yet (L3). The rooms are shells with the old dressing spread out (L2).
