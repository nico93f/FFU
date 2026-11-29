# Iteration 9: a party that feels alive

Started 2026-11-28, on the user's word, while they playtest the music making on the same machine.

## Goal

The guests should feel like people at a real club, not a sandbox of aliens. The user, starting the session:

> "Focus for this session: the aliens. I want the party to feel alive, like a real club, not a sandbox of aliens. Right now they mostly dance on the spot and stare at me. I want them to react better to the music, move around more, not stare all the time, and feel like people at a party."

From the lead's list of easy wins, the user chose two to build now (glances, not stares; a front row and friends) and deferred the rest (see "Being talked through" and "Deferred").

## What the crowd does today (read in the code, 2026-11-28)

- **The stare.** Every built alien within `Alien.LOOKS_WITHIN` (3.6 m) of the player calls `watch(player)` every frame for as long as it stays that close, with no timer, chance or cooldown (`Alien.notice`, `src/crowd/alien.gd` around line 359; called before every update for aware aliens, `crowd.gd` around 490). Head and eyes turn (the head up to 0.9 rad, `Creature._move_head`), the body never does. In the packed front that is 25 to 30 heads on the player at once. Far aliens never look at the player.
- **Facing.** `Crowd._facing` (crowd.gd around 979): 45 % face the stage within 0.6 rad (`FACE_STAGE`), 55 % face anywhere, drawn once in `populate`, everywhere on the floor, the packed front included. The lobby's rings face their middle (`GuestFloor._gather`, `plan.gathered`).
- **The silent start.** The empty song counts as playing (`Music.playing` true, energy 0), so `Alien._idle` (the shuffle and the look at the stand while stopped) never runs and `Dance.apply` returns at once: the floor stands dead still until the first cartridge. (Deferred with the music's reactions, below.)
- **No reaction to changes in the song.** Nothing in `src/crowd/` or `src/room/` listens to a `Music` signal; the dancing follows `DanceClock.energy` (how much music sounds, smoothed) and each alien's ear.

## What the research said (short)

A quick pass on 2026-11-28 (club ethnography, crowd and gaze studies, a few games). Sources and the full notes are in `docs/reference/club-crowds.md`; what bears on this iteration:

- A polite glance at a stranger lasts 0.02 to 0.56 s (median 0.06 s); about a second or more reads as a stare (Arminen & Heino 2023). Mutual gaze between friends is comfortable at 2 to 5 s (Binetti 2016).
- 55 to 70 % of people in public crowds are in groups of 2 to 4; conversation groups top out at about four and stand in a ring facing a shared middle (Moussaïd 2010, Dunbar 1995, Kendon's F-formations).
- The front by the booth goes hardest; the back and the edges are looser and change more.
- Big Walk (`docs/reference/big-walk.md`): moves are snaps (a head turns about 90 degrees in three frames, 100 ms); small changes of state do the comedy.
- Games (Planet Coaster, Assassin's Creed Unity, Hitman): gaze has somewhere to be; groups move as one unit with members loose inside it; full behaviour only for the few nearest the player.

## Rules

- Everything here is the crowd's (`src/crowd/`, and `src/creature/` only if unavoidable: `Creature` is at the linter's limits and the player uses it too). Music making (`src/music/`, `src/gear/`, `src/studio/`, `audio/`) is not touched; reading `Music`'s values is fine.
- What changes for near aliens and not far ones must not show at the line between them. A change to how aliens dance or look is made in both `Dance` and `shaders/far_crowd.glsl` (see `src/crowd/CLAUDE.md`); a change to where they stand or face is data and costs nothing on the card.
- Measure the cost (`tools/bench.sh --counts 400,1000 --views floor --rounds 1`, before and after) and write it here.
- Keep the machine's load modest: the user plays on it. Tests with `TEST_JOBS=3`, a handful of screenshot runs, one bench round.

## Packages

A and B touch different files and run side by side; each lists its edits to the other's files.

### A. Glances, not stares

What the user sees: pushing through the crowd, heads flick to them for a moment and away; a longer look when they bump into someone; otherwise guests look at the stand, at the friends next to them, now and then at the lights.

- [x] A glance at the player is a quick snap (Big Walk), held about 0.3 to 1 s, then the eyes go elsewhere; a cooldown per alien (tens of seconds) before it may glance again. More likely when the player is in front of it, close, or moving fast; a bump (being pushed aside, a flinch) gives a longer look, 1 to 2 s, then away. The numbers are the agent's first guess, at the top of the class, for the user to tune.
- [x] Where the eyes are otherwise, chosen on a timer: the stand (for those facing it), the guests beside it (from the crowd's grid: the nearest one to three; after package B these are its ring), now and then the lights overhead. Friends held 2 to 5 s; the creature's own random wander stays on top.
- [x] The lobby's guests look at the others in their ring, not at the player.
- [x] Near aliens only; far aliens are unchanged (they never looked at the player).
- [x] A count: how many heads are on the player at once walking through the packed front, before and after (`rave-trace` or a test), written here.
- [x] `tests/test_the_aliens.gd`'s looking test changed to the new rule (a glance comes, and ends), and a test that no guest stares: near the player for ten seconds, nobody watches them more than a small share of the time.

#### As built by package A

**How it works.** Where a near guest looks is its `Gaze` (`src/crowd/gaze.gd`, `alien.gaze`): a `RefCounted` that is also a `CreatureMotion` on the alien (for what a look does to the head on top of where it points). `Alien` runs it from `_stand` (`gaze.update`, while the alien is its own to move) and tells it what happens: `notice` hands it the player (`saw`: perhaps a glance), the first frame of being pushed aside by the player is `bumped`, `flinch` is `jolted`, getting up is `got_up`, the music stopping is `wonder` (the old look at the stand, now in world space: `_idle` used to hand `watch` a point in the crowd's space), and every build and `place` is `calm_down`. `Creature` is untouched; `Alien` keeps its 20 public functions (the gaze is a variable). Far aliens are unchanged: the card's `far_crowd.glsl` still looks about as it pleases.

- **What it looks at** (`Gaze.Target`): `ABOUT` (`look_around()`: the creature's own random wander, as before), `STAGE` (`alien.stage`: the laptop's point, about (0, 2.7, -17.4); for the lobby's guests, the middle of their ring), `FRIEND` (a guest beside it, at the height of its face, `FACE`), `LIGHTS` (a point 7 m over its feet and 3 m ahead, swinging 0.8 rad from side to side once a bar with the moving lights, `LIGHTS_*`), `PLAYER` (a glance, or a longer look after a bump), `BLOW` (where something that hit it came from). Within one, the eyes move on every 0.6 to 2 s by a little (`*_DRIFT`: up to 3 m along the stand, 0.12 m over a face). The eyes snap (`Creature`'s eyes take any new point at once) and the head follows on its spring (15 rad/s, a sixth's overshoot: about 0.12 s to most of the way): Big Walk's snap, not a pan.
- **On a timer.** When a look has had its time, the next is drawn from a mix by where the guest stands: facing the stand within 0.9 rad (`FACES_STAGE`), `MIX_FACING` = stand 0.45, friends 0.25, lights 0.08, about 0.22; turned another way, `MIX_TURNED` = 0.08, 0.45, 0.12, 0.35; in a ring of friends in the hall (package B's rings and the back rows' pairs), `MIX_FRIENDS` = 0.1, 0.55, 0.1, 0.25; in a group in the lobby, `MIX_RING` = the group's middle 0.08, the group 0.72, about 0.2. Holds: stand 2.5 to 7 s, a friend 2 to 5 s (the research's mutual gaze), lights 1.2 to 3 s, about 1.5 to 4 s. A friend looked at looks back half the time (`LOOK_BACK`), as long.
- **Friends** are found by `Neighbours` (`src/crowd/neighbours.gd`), an index of who stands where by their spots, one per crowd (kept on the crowd as a meta value, made again when its guests change). One dancing in a ring of friends in the hall (package B's `plan.friends`: a ring of two to four, or a pair in the dance floor's back rows) has the others of its ring (`Neighbours.ring_of`); one in a group in the lobby the others of its group (the same `Alien.stage`, the group's middle, so nobody across the wall); anybody else (the front rows, those on their own) the three nearest spots within 2.4 m (`FRIENDS`, `FRIENDS_WITHIN`) among the hall's guests. Those behind count as 2.5 times as far. Found once a spot, again if the guest has moved or a friend has gone. Guests asked in later (Y) have no ring.
- **Glances at the player** (`saw`, for the guests within `Alien.LOOKS_WITHIN`, 3.6 m, that are near and on their feet, never the lobby's): a chance a second of `GLANCE_RATE` 1.5, times how much in front of it the player is (0.08 behind, `GLANCE_BEHIND`), times how near (from 1 at 0.8 m to 0.06 at 3.6 m, squared in between: the ones right beside them glance, a few metres off hardly), times how fast they move (0.5 standing, 1 at 3 m/s). A glance holds 0.3 to 1 s (`GLANCE_FOR`), then the eyes go elsewhere (a blink half the time); none again for 20 to 45 s (`GLANCE_AGAIN`), nor in the first second after coming near or being put somewhere (`GLANCE_SETTLE`). With a glance the head cocks (35 %, 0.22 rad) or the chin comes up in a little nod (30 %); the rest just look.
- **Bumps.** Pushed aside by the player, three times in four it looks at them for 1 to 2 s (`BUMP_FOR`, `BUMP_LOOKS`), mouth dropping open and the head half cocked; not again for 6 s (`BUMP_AGAIN`). Hit by something, it looks at the player if they are near (70 %, `BLAMES`), otherwise where the blow came from for 0.6 to 1.3 s. Up again after being knocked over or thrown, it gives the player, if near, the same long look. A bump look in the lobby is allowed: anyone pushed looks round.
- **At the line between near and far** a guest that comes near starts by looking about for 0.5 to 2.5 s (`CALM_FOR`) and does not glance for a second; its creature is told `look_around` so that no old point is taken up as it is built.
- **To tune:** every number above is a constant at the top of `Gaze` (and `Neighbours.BEHIND`, `BEHIND_COUNTS`), a first guess.

**The count** (`tests/test_glances.gd`, the game with `alien-seed=3` on package B's layout, heads on the player counted every physics frame among the guests built near; it prints its numbers; the after column is the range over six runs):

| | before | after |
| --- | --- | --- |
| standing 10 s in the packed front at (1, 0, -8), facing the stand | 20 heads, all of the time (each 100 %, the longest look 10 s) | 0.7 to 0.85 on average, 3 to 5 at most; 11 to 13 guests glanced; the most any one looked, 10 % of the time; the longest look 1 s |
| pushing through the front from z 0.5 to -12 (about 4 s) | 21.5 on average, 34 at most, 54 guests | 2.1 to 3.6 on average, 4 to 8 at most; 9 to 13 guests looked; the longest look 1.4 to 1.8 s (a bump) |

(Before package B's layout the after numbers were 0.6 and 3, and 3.1 and 8; the before ones 20, and 22 and 34.) Where the rest of the eyes went, standing in the front for 6 s: the stand 38 %, friends 23 %, the lights 5 %, about 33 %, the player 1 %; 29 guests looked at a friend, 5 of them in a ring, and friends looked at each other. In the lobby, standing 1.6 m from the nearest guest, its guests looked at their own group about 70 % of the time and never at the player.

**Tests.** `test_the_aliens.gd`'s looking test is now `test_an_alien_glances_at_the_player_steps_aside_and_goes_back`: right in front of a guest a glance comes (within 15 s; at these rates it fails one time in a few thousand), ends within `GLANCE_FOR`, and does not come again at once. `tests/test_glances.gd`: nobody stares standing in the front (at most 6 at once, nobody more than 35 % of the time, somebody glances, every look ends); heads flick to the player pushing through (at most 10 at once, at least 3 look, a bump's longer look comes and ends); the eyes go to the stand, friends (within 2.4 m, or of the guest's own ring; some mutual) and the lights, the player under 10 %; the lobby looks at its own ring and never at a player standing by; a guest that comes near starts looking about.

**Seeing it.** `--arg rave-gaze` in `dev/rave.tscn` draws a spike from every near guest's head to what it looks at (`dev/gaze_lines.gd`: red the player, yellow the stand, green a friend, blue the lights, orange a blow), and `--arg rave-hud=hidden` takes the hints off the picture. Before and after from over the front: `tools/shot.sh --frames 300 --arg alien-seed=3 --arg song=res://songs/house.json --arg rave-place=1.0,0,-9.0,0 --arg rave-camera=7.0,7.5,-3.0,0.5,0.5,-9.5 --arg rave-fov=55 --arg rave-gaze --arg rave-hud=hidden res://dev/rave.tscn`.

**Not judged.** Nobody has seen it move. Frames a few apart show the eyes on the player for about half a second and the spikes changing, but not whether the snap reads as a snap at play speed, whether the cock and the nod show at the distance the follow camera keeps, whether friends' long mutual looks read as friends or as a stare between two aliens, or whether looking up at the lights reads as that. The bump look while pushing through leaves a wake of heads turned after the player (3 on average, up to 8): meant, and the first thing to tune down if it reads as staring again (`BUMP_LOOKS`, `BUMP_FOR`).

**Cost.** Near guests only, so close to nothing: timed in the game (seed 3, the player in the packed front, headless), `Gaze.update` takes 1.8 to 2 µs a call for each of the 58 guests built near, and `saw` 1.3 µs for each of the 32 aware: about 0.15 ms a frame, where the old `watch` every frame for the aware ones took some of that already. One round of `tools/bench.sh --counts 400,1000 --views floor --rounds 1 --against` the main checkout, on a machine loaded by two other agents' checks (load average 20 before, 14 after), gave the crowd's script 3.62 ms before and 4.49 after at 400 guests, 3.32 and 3.73 at 1000; the frame 28.8 and 33.2 ms at 400, 24.9 and 26.5 at 1000. Drawing, which the package does not touch, moved by as much (12.8 to 14.6 ms at 400): those numbers are mostly the load, and were not recorded in `docs/bench/crowd.tsv`. Worth a quiet round before merging.

### B. A front row, and friends

What the user sees: the packed front turned to the stand, like a real front row; behind it and round the edges of the floor, little rings of two to four facing each other, friends bobbing to the same beat; a few on their own.

- [x] The packed front (`plan.floor_area`) faces the stand, most within a small angle; whether its back rows loosen into pairs is the agent's call, to report.
- [x] The looser hall's dancers stand mostly in groups of 2 to 4 (singles among them), each ring facing its middle, kept clear of the other spots and of everything `keep_clear` keeps. A second array beside `plan.gathered` (which means "a lobby guest" and must keep meaning that).
- [x] Friends share their groove's timing (its beats and lateness, copied after `DanceStyle.random`, so the style's own dice are unchanged); each keeps its own arms, head and accent.
- [x] Far aliens face the same way as near ones (the facing is data): checked at the line between them.
- [x] The lobby is untouched.
- [x] Every seed's room changes: the scripted run with `alien-seed=3` in CLAUDE.md and `test_the_playground.gd`'s walks are retraced, the layout tests updated.

### As built by package B

Built 2026-11-28 in a worktree of its own, beside A. Everything is data the crowd's plan (`GuestFloor`) works out once, when the crowd is made; nothing runs per frame.

**How the plan places and faces them.** `GuestFloor.spots(count, rng, stage)` (the stage is `Crowd.stage`, over the laptop) now also says which way every guest faces (`plan.yaws`) and who dances with whom (`plan.friends`: the middle of the ring a dancer is in, `Vector3.INF` for one on its own and for the lobby's). `plan.gathered` still means "a lobby guest" and nothing else. In order:

1. **The front rows** (`floor_area`, `PartyRoom.PACKED`: 306 of 400, 0.9 m apart). Their spots are drawn first with the same dice as before, so every seed's packed spots are where they were. Each faces the stand like a front row: a point `FRONT_FOCUS` (8 m) behind the stage, away from the floor, so that the ends of the 34 m rows turn in by up to about 55 degrees instead of 80 to the laptop itself. Give or take `FRONT_SPREAD` (0.15 rad) in the front row, widening evenly to `BACK_SPREAD` (0.4) in the back one. Seed 3: 250 of the 256 front-row guests face within 0.6 rad of the stage itself, and none turns its back on it.
2. **The back rows loosen into pairs** (my call: yes, as a step between the front row and the rings). In the last `BACK_ROWS` (4 m) of the floor area, each guest turns, with the chance `BACK_PAIRS` (0.3), to its nearest neighbour there (within 1.6 times the packing) that has not turned to anybody yet. The two face each other, give or take `RING_TURN`, and dance to one time. About half the back rows end up paired: 25 pairs for seed 3, 21 for seeds 5 and 7. Their spots do not move.
3. **The rest of the hall** (54 of 400): rings of friends. A ring of one to four (`RING_SIZES`, weights 0.16, 0.36, 0.28, 0.2) round a middle drawn anywhere in the hall, at `RING_RADIUS` by its size (0.55, 0.62, 0.78 m: friends 1.1 to 1.4 m apart) plus up to `RING_LOOSE` (0.15). Its friends are spread evenly round it, give or take `RING_WOBBLE` (0.2 rad), and face its middle, give or take `RING_TURN` (0.12 rad). A ring of one (on its own) faces the stage, give or take `ALONE_SPREAD` (0.6 rad). A ring is kept only if every spot of it fits (walls, the stand, the ramps, the speakers, and `keep_clear`'s circles round the spawn, the ramps' feet and the lobby's door), keeps `Crowd.ELBOW_ROOM` (1.25 m) from every spot found before, and its middle keeps `RINGS_APART` (2.6 m) from every other ring's. When there is no room, both shrink by a tenth after every 160 failed tries, and after `RING_TRIES` (6000) the rest dance on their own (`_alone`, the old scatter). Seed 3: 17 rings (seven pairs, four of three, six of four) and 4 on their own; seeds 5 and 7: 18 rings and 9 on their own. Of the 54, 26 to 33 stand in the 8 m behind the front rows; the rest are round the floor's sides and at the back of the hall. The rings take their middles evenly over the hall (no pull towards the front): the back of the floor reads as islands of friends with floor between them.
4. **The lobby**, as it was (groups facing their middle, still, the plain odds), with two changes. Its groups now come from dice of their own (from the crowd's seed: `rng.seed * 31 + 5`), so whatever changes in the hall does not move it again; it moved this once. And two of the lobby stand at least `GROUP_LEAST` (0.65 m) apart, in a group or between groups (a group drawn tighter is drawn again): drawn anew, seed 6's lobby had two guests 0.58 m apart, which the room's layout test refuses. Its groups of five could always come that close; the old draw was lucky.

**Friends dance to one time.** `Crowd.populate` gives every friend in a ring the time of the first of it, with `GuestFloor.keep_time` (in `GuestFloor`, not `DanceStyle`, which package C is changing). The fields it copies: `groove_beats` and `groove_late` from the friend; `head_beats` and `head_late` set to them (the head goes with the groove, as `DanceStyle.random` makes it); `arms_beats` and `arms_late` the same, keeping the pace the arms had against the groove (double, half or the same), except a clap (on two and four). Everything else is the alien's own: its groove's kind and size, its arms, head move, ear, accent, all from the dice of its seed (the test compares the rest of `to_dict()` with `DanceStyle.random(seed)`). The copy is made after `DanceStyle.random` and before `NearAndFar.put_away` reads the dance for the graphics card, so far friends dance the same time (the test reads the card's numbers). The kit's fingerprints (`tests/data/kit_seeds.txt`) are unchanged.

**Near and far face alike** by construction: the card takes each alien's `home_yaw` as it is (`FarCrowd.home`). Checked at the line with `rave-mark-far`, from the stand (a wall of faces, the far ones tinted, no seam) and down the hall from the studio's door.

**A guest asked in** (Y, `Crowd.invite`) faces by `GuestFloor.face`: on the dance floor the front row's way, elsewhere on its own, facing the stage. It joins no ring. `Crowd._facing` and its `FACE_STAGE` and `FACING_SPREAD` are gone; facing is all `GuestFloor`'s now (`crowd.gd` is 9 lines shorter, at 974).

**The run** (crowd seed 3, `test_the_playground.gd`): 14 guests stand within a metre of the straight line from the spawn to the middle ramp's foot (13 before), 8 are shoved on the way through (7 before), 5.4 s across the floor and 11.1 s in all (the same as before). A pair of friends now stands near that line just behind the front rows. The scripted run in CLAUDE.md is retraced: its tail had gone stale with iteration 7's package J (it ended by the left side's drum machine) and now goes right along the stand's front, through the gap beyond the drum machine and round behind the right side's keys keyboard, where the cartridge drops into the slot (about 13 s).

**Where to tune**: every number above is a constant at the top of `GuestFloor` (`FRONT_FOCUS`, `FRONT_SPREAD`, `BACK_SPREAD`, `BACK_ROWS`, `BACK_PAIRS`, `RING_SIZES`, `RING_RADIUS`, `RING_LOOSE`, `RING_WOBBLE`, `RING_TURN`, `RINGS_APART`, `ALONE_SPREAD`, `GROUP_LEAST`). How many stand in the hall rather than the packed front is still the room's `FLOOR_SHARE` (0.85).

**Tests.** New: `test_the_playground.gd`'s `test_a_front_row_at_the_stand_and_rings_of_friends_behind_it` (the front rows face the stand, most within 0.6 rad and none away from it; the back rows have pairs; the hall's dancers stand mostly in rings of two to four, a few alone, every friend facing its ring's middle, off what the plan keeps clear and with room between friends; friends share the groove's, head's and arms' time, near and on the card, and keep their own moves; the lobby's guests are in no ring). It fails with the timing copy taken out. The other layout tests pass as they were, the closest-two check included, once the lobby's guard was in.

**Cost.** Making the plan (`spots`) takes 12 to 14 ms for 400 guests, of about 350 ms for making the whole crowd. Per frame nothing changed. The bench (`tools/bench.sh --counts 400,1000 --views floor --rounds 1 --against` main, one round, on a machine shared with two other agents' work, its load falling from 9.5 to 4.7 while it ran, this checkout first in each pair):

| View | Guests | Frame, main | Frame, B | p95, main / B | Crowd script, main / B | Draw calls | Nodes | Run every frame / full / far |
|---|---|---|---|---|---|---|---|---|
| The dance floor | 400 | 13.9 ms | 16.6 ms | 16.1 / 18.3 | 2.12 / 2.40 | 2758 / 2758 | 9474 / 9474 | 48 / 50 / 350, both |
| The dance floor | 1000 | 17.1 ms | 16.7 ms | 18.3 / 18.4 | 2.45 / 2.40 | 2758 / 2758 | 10069 / 10069 | 48 / 48 / 952, both |

Everything that says what is drawn and run is the same in both (draw calls, objects within ten, nodes, who is near and far), as it should be for a change that is only where the guests stand and which way they face. The 400 row's frame differs by the load: B ran first, at the busiest moment; at 1000, run later, B is the faster by 0.4 ms. Not recorded in `docs/bench/crowd.tsv` for that reason: one round with the load moving under it is no number for the history.

**Decisions the user may overturn.**
- The front row faces a point 8 m behind the laptop, not the laptop: the ends of the rows turn in, not sideways. `FRONT_FOCUS` 0 faces the laptop itself.
- The back rows loosen into pairs, about half of them. `BACK_PAIRS` 0 keeps the whole front a front row.
- The ring sizes (pairs most often, then threes, then fours), one ring in six a dancer on its own (4 to 9 of the hall's 54), facing the stage.
- The rings are spread evenly over the hall, not drawn in towards the front.
- Whoever comes in from the studio now sees the front row's backs, and the faces and profiles of the rings in front of them (iteration 4 had half the guests face anywhere on purpose, "so that whoever walks in at the door sees faces and not only backs").
- Friends share the time, not the ear: a friend who listens to the hats bobs on its friend's beats, moved by the hats.
- Guests asked in with Y join no ring.
- The lobby has dice of its own and keeps two of its guests 0.65 m apart.

**What could not be judged from stills.** Whether friends are seen to bob together in motion (they share the time exactly, but with different grooves, arms and ears it may read as loosely as it does in a club, or not at all); whether the rings read as groups at eye level while walking through them (from above they do, plainly); and how it feels to push through a ring compared with the packed front. The screenshots are in the lead's scratchpad (`b-front-row/`).

**Edits outside the crowd.** `dev/rave.gd`: an `above` view (the hall's floor from high over the studio's door, with the ceilings and the bars of light taken away). `CLAUDE.md`: "The playground" paragraph, the `crowd/` line in Layout, the `rave-view` list, the scripted run, and the gotcha about `plan.gathered` (now with `friends`, `yaws` and `keep_time`). This section and the boxes above. One Status line in `docs/roadmap.md`.

### C. More dances, and wackier

Started 2026-11-28 on the user's word, beside A and B. The user: "Yes i like add more wacky dances, not necessarily a rarity chance to low, objects with low span look great and it makes finding thing fun, but aliens dancing is just a funny thing to watch all the time, but its also funnny that in real life most people dance very normal and common and most do the same stuff, and some are great dancers and have some cool moves, so we need to reflect that in some way, but also we need to embrace the wackines of the aliens and make them all move in a lot of ways so any crowded place feels different and variant." And before: "i like how they dance, but i would love more wacky dances or more variation on the dance moves, i never said i want it like it is forever, i just said it was funny as is for a first iteration."

What the user sees: a crowd where most guests dance the plain, common stuff everyone does (bob, sway, step, shoulders), each still odd in its own alien body; a fair share (not a rare few) of good dancers with cool moves, who mix them up every few bars; and so many moves between them that any patch of the crowd looks different from the next.

- [x] Many more moves for the body, the arms, the head and the accents, from real club dancing (researched) and from what an alien body can do that a person's cannot. Each written in both `Dance` and `far_crowd.glsl`.
- [x] How good a dancer is, as data in the style: plain dancers repeat one simple move; good dancers have more moves, bigger and tighter on the beat, and switch between them every few bars. The share of each is the agent's first guess, in `DanceRanges`, for the user to tune.
- [x] The arms go out to their own sides (`Dance._learn_sides`, the slip found in N2), in both copies.
- [x] Near and far dance the same: checked at the line between them.
- [x] The fingerprints in `tests/data/kit_seeds.txt` recorded again on purpose (every seed dances differently now), and the lab's `DanceParams` taught every new parameter.
- [x] The cost of the bigger dance on the card and on the processor, measured.

See "As built by package C" below.

### As built by package C

Built 2026-11-28 on the branch `worktree-agent-a483abeaf9260366c`. Files: `src/crowd/dance_style.gd`, `dance_ranges.gd`, `dance.gd`, `dance_params.gd`, `far_alien.gd`, `shaders/far_crowd.glsl`; `dev/lineup.gd` (`lineup-move`); tests in `tests/test_the_dances_vary.gd` (new), `test_the_aliens.gd`, `test_alien_kit.gd`; `tests/data/kit_seeds.txt` recorded again.

#### What you see

Most of the crowd dances the plain things everybody does at a club: a bounce, a sway, the two-step, the shoulders, fists swinging at the belly or arms hanging, a nod, now and then a fist pump or a clap. They dance it smaller and softer than the rest, the same move bar after bar, each odd in its own body (and now and then one of them with a wacky body move: a metronome tip or a jelly wobble). A good third are good or great dancers: they have two to four figures (a groove, arms and a head together), mostly of the cool and the wacky moves, dance them bigger and crisper, with their hands all the way out, and go on to the next figure on a bar line every one, two or four bars, nearly always with an accent too. The arms go out to their own sides now, in both copies of the dance: before, every hand went to the middle in front of its shoulder.

#### How it works

- **How good a dancer is** (`DanceStyle.skill`: `PLAIN`, `GOOD`, `GREAT`) decides, as the alien dances, how big its moves are (its groove, head and accent, times `DanceStyle.SKILL_SIZE`: 0.75, 1, 1.25), how crisp a hit is (how fast it fades, times `SKILL_CRISP`: 0.7, 1, 1.3) and how far its hands get to the pose its arms are after (`SKILL_REACH`: 0.75, 0.95, 1). It is read every frame, so the lab and the tests can change it on a dancing alien.
- **Figures.** A style holds up to four figures: the first is `groove`, `arms` and `head` as before; the others are `groove_2`, `arms_2`, `head_2` to `_4` (a dancer with fewer has figures of its kind there all the same, unused, so that more `moves` in the lab or in a recipe for aliens brings them in). `moves` says how many it goes through and `change_bars` every how many bars it goes on to the next. Which one it dances is worked out from the song's place, never from frames: `DanceStyle.figure_at(beat)` is `floor(beat / (change_bars × 4)) + start()` round its figures, with the beat the dance asks a moment early (`Dance.AHEAD`), so that the new figure lands on the bar line; `start()` (the seed, modulo 12) keeps good dancers side by side from all being on the same figure. All figures share the dancer's timing (`groove_beats`, `groove_late`), so friends who share their groove's timing (package B) bob together whatever figure each is on. `Dance.figure` says which it danced last.
- **The maker** (`DanceStyle.random`): the skill from the bag `DanceRanges.skills`; a plain dancer one figure from the `plain_` bags; a good one `good_moves` figures changing every `good_change` bars, each move of them from the `plain_` bags `good_common_chance` of the time (0.35) and from the `cool_` bags otherwise; a great one the same with `great_moves`, `great_change` and `great_common_chance` (0.15). No two figures of one dancer have the same groove or the same arms if four draws can help it. The accent comes from `plain_accents` (mostly none) or `cool_accents` (nearly always one). A clap is on two and four whatever the arms' pace (worked out in `Dance` now, not by the maker setting the arms' timing).
- **The lobby** (`DanceRanges.still`) is plain only, one figure, no groove, arms hanging, head still, no accent, as before.
- **The lab** (`DanceParams`) has a group of its own, "Good dancers": the skill, how many figures, every how many bars, and each further figure's groove, arms and head.

#### The shares, and where to tune them

All in `src/crowd/dance_ranges.gd`, under "how good a dancer is":

| | Share (`skills`) | Figures | Changes every | Cool moves | Size, crispness, reach |
|---|---|---|---|---|---|
| Plain | 55 % (11 in the bag of 20) | 1 | never | none (the `plain_` bags) | 0.75, 0.7, 0.75 |
| Good | 30 % (6) | 2, 2 or 3 (`good_moves`) | 2, 4 or 4 bars (`good_change`) | 65 % of its moves | 1, 1, 0.95 |
| Great | 15 % (3) | 3, 4 or 4 (`great_moves`) | 1, 2 or 2 bars (`great_change`) | 85 % | 1.25, 1.3, 1 |

Over seeds 0 to 599 they come out at 52, 35 and 13 % (the test allows six points either way of the bag's). How big, crisp and reaching each skill is: `DanceStyle.SKILL_SIZE`, `SKILL_CRISP`, `SKILL_REACH`. Which moves are common and which cool, and how often each comes up: the `plain_` and `cool_` bags (a move written twice comes up twice as often; a move may be in both).

#### The moves

29 new ones, 63 in all with the 34 there were. The club moves come from a short research pass (people at clubs mostly bounce, sway and two-step and only now and then do a set move; house dancers jack and shuffle; ravers shuffle, run and do "big fish, little fish, cardboard box"; popping and voguing for the arms; the dad-dance classics); the alien moves are what blobs and noodles can do that a person cannot.

| | Already there | New: from the club | New: alien |
|---|---|---|---|
| Groove (17) | BOUNCE, SWAY, ROCK, TWIST, STOMP, PUMP, HULA, HOP | STEP (the two-step: over to one side and back, dipping, the other foot lifting in after), SHRUG (a shoulder up on the beat, one side then the other), JACK (house jacking: the chest forward and the hips back on the beat), RUN (the running man, or a skank: knees up in turn, dipping as each lands), SHUFFLE (the body snaps from side to side on its feet, the feet flicking twice a go) | JELLY (every beat sets the whole body wobbling, 3.2 times a second, settling), TICK (tips far over to one side and then the other, like a metronome), MELT (melts lower and wider all through the bar and springs back up on the bar line), WIND (the body winds round on its feet a notch a beat, up to about 70 degrees at the usual size, the legs twisting under it, and lets go on the bar line) |
| Arms (23) | HANG, PUMP, SWITCH, ROOF, WAVE, POINT, ROBOT, CLAP, ROLL, FLAP, FOLLOW, LASSO, SHAKE | SWING (fists at the belly, swinging from side to side: what most people's arms do), PUNCH (boxing the air in turn), FISH (big fish, little fish, the top and the bottom of the box), VOGUE (the hands snap from one frame of the face to the next), SPRINKLER (a hand behind the head, the other arm ticking across in six steps and sweeping back), MOWER (the lawnmower: a cord yanked up across the body on the beat), CONDUCT (beating the bar's shape: down, in, out, up), RIPPLE (popping's arm wave: arms out, a wave going along them) | WINDMILL (the arms go all the way round at the sides, half a turn a go, most of it just after the beat), FLAIL (each hand thrown somewhere new every half go, from eight places, in an order that comes with the seed) |
| Head (10) | STILL, NOD, BANG, TILT, LOOK | UP (the chin up on the beat: the cool nod), WAG (side to side), CIRCLE (round once every two goes) | OWL (whipped round about 85 degrees at the usual size, further for a great dancer: one way for a go, ahead, the other way), BOBBLE (wobbles on its neck after every beat, like a bobblehead) |
| Accent (13) | NONE, JUMP, SPIN, DROP, FREEZE, TURN, SHIMMY, STRETCH | POSE (strikes a pose: a hand on the hip, the other up, chin up, tilted), CLAPS (claps over the head on two beats: a build-up), HELLO (waves at the stage for two beats), BOW (a deep bow) | PIROUETTE (a whole turn on its feet in a beat, its legs winding under it and unwinding) |

Over seeds 0 to 599 a dancer has 1.8 figures on average, there are 795 different figures among the 1,092 danced, two in three dancers have an accent, and every ten guests side by side dance at least 11 different pairs of a groove and arms, 17 in the middle patch of sixty (`test_a_patch_of_the_crowd_dances_many_ways` wants at least four grooves and four arm moves in every ten). Before, a dancer was one fixed figure of 8 grooves and 13 arm moves.

#### Near and far

Every new move is in the card's copy (`far_crowd.glsl`) as well, with the same numbers. The card is told, per alien, its sizes as its skill makes them (rows 18, 20 and 21 of `FarAlien`), and in the two rows that were free: row 26, how many figures, every how many bars, which it starts on and how crisp it is; row 27, the second to the fourth figures (each `groove + 32 × arms + 1024 × head`) and how far its hands get. The per-frame push constant is unchanged. The arms' sides were already in the card's data (rows 6 to 9); the card uses them now. `tests/test_the_dances_vary.gd` checks what can be checked without a graphics card (the tests are headless): every move's number on the card, that the card has a branch for it, the shared numbers (`AHEAD`, `HIT_FADE`...), every place a hand goes, and that `FarAlien` packs the figures the way the card unpacks them. The line itself was looked at: the same crowd all near (`rave-near=100000`) against all far (`rave-near=0`) from the stand, with the fixed clock: the same figures and much the same poses, differing in the little things N2 listed (springs that started at another moment), with no systematic difference; and the room with `rave-mark-far` from over the floor.

#### What it costs

`tools/bench.sh --counts 400,1000 --views floor,stand --rounds 2 --against` main (`98c7165`, with A and B; this branch merged with it, `10e66fa`), alternating, recorded in `docs/bench/crowd.tsv` as "C: more dances". The machine was busy (load 10 to 17 on 12 threads in the first round, about 2 by the end of the second), so the second round is the fairer one:

| Aliens | View | Frame, main / C (2nd round) | Middle of both rounds, main / C | The crowd's script, main / C | The card, main / C |
|---|---|---|---|---|---|
| 400 | floor | 19.7 / 19.7 ms | 21.9 / 20.6 ms | 3.15 / 3.08 ms | 3.25 / 3.34 ms |
| 1000 | floor | 18.6 / 19.4 ms | 19.6 / 21.9 ms | 2.89 / 3.16 ms | 5.60 / 5.54 ms |
| 400 | stand | 24.8 / 24.6 ms | 25.6 / 27.6 ms | 1.89 / 2.03 ms | 3.62 / 3.60 ms |
| 1000 | stand | 25.0 / 26.0 ms | 25.6 / 29.1 ms | 2.29 / 2.55 ms | 6.22 / 6.28 ms |

- **On the card nothing shows**: the renderer's own time on the card is the same to a tenth of a millisecond with a thousand (the far crowd's compute shader is inside it). What the card does more for each far alien: two more rows read (a few dozen bytes), the figure worked out (a floor and a modulo), the crispness in each hit, and per hand a loop over an accent's hands; each alien still takes one branch of each kind of move. What it can cost is divergence: the 64 aliens a work group dances now take many more different branches than before (17 grooves, 23 arm moves), and a group pays for every branch any of its aliens takes. With a thousand that did not show; a rave of many thousands would want the aliens on the card sorted by move, or the moves turned into data (a table of poses) rather than branches.
- **On the processor**, the crowd's script is within the noise (0.1 to 0.3 ms more, or less, with 48 near). What a near alien does more each frame: three numbers looked up for its skill, which figure it dances (a floor and a modulo), and the accents' hands per hand instead of once: a few microseconds against the 55 its body costs. The far ones cost the processor nothing more.
- The frames, a millisecond or so either way in the fair round, are the room and the renderer as before. An earlier pair of runs against main with B and without A came out 9 ms worse from the floor with 400 here, and was the comparison's fault: main then had B's new layout of the floor and this branch did not yet; merged, it is gone.

#### Decisions the user might overturn

- **55 / 30 / 15** plain, good and great. A good third with cool moves is my reading of "a fair share (not a rare few)" beside "most people dance very normal".
- **Plain dancers are smaller and softer** (0.75 of the size, hits fading 0.7 as fast, hands 0.75 of the way), great ones bigger and crisper. Plain could just as well be as big and only simpler.
- **Plain dancers get a wacky body move now and then** (TICK and JELLY are each once in the plain grooves' bag of 23), so that even the plain floor is alien; and nearly a third of plain dancers hang their arms (6 in 21).
- **A figure is a groove, arms and a head together**, switched as one. They could switch apart (the body every four bars, the arms every two), which would make even more combinations and less of a "new move".
- **Figures go round in order**, from a start of their own, not at random: a good dancer has a little routine, as people do. Every dancer changes on bar lines; with `change_bars` of 2 and 4 many change on the same 4-bar line, which follows the music's phrases and may look like a wave of change across the room every four bars.
- **The wacky ones**: OWL turns the head further than a neck goes (on top of where package A's glances point the eyes: both add up); WIND and PIROUETTE twist the legs under the body; FLAIL throws the hands about on the half beat. All funny in still frames; whether they are too much in motion is the user's to say.
- **Accents by skill**: plain dancers have none seven times in twelve, good and great nearly always one.

#### What nobody has verified

Nobody has watched any of this move, and nobody has heard it against the music. Everything was judged from still frames a sixth to a quarter of a beat apart (frame sheets of every kind of new move on one body and on several, with the fixed clock), from real-time frames of the house song from the floor, and from numbers. Whether each move lands on the beat to the eye (they are built like the old ones: a hit on the beat asked for a moment early, or a side that flips each go; the twisting moves snap because the body's twist is not sprung), whether a change of figure reads as "a new move" rather than a glitch, whether the crowd as a whole is too busy or not plain enough, whether RUN and SHUFFLE read on short legs (a foot lifts at most about half the hip's height, so on a short body they are small), and whether the twisting legs read as funny or as broken: all for the user to judge in the game.

#### The test of cooling off that failed now and then

`tests/test_the_aliens.gd`'s `test_those_who_listen_to_a_track_cool_off_when_it_goes_quiet` failed about one run in ten ("but much less than before (0.0182, was 0.0258)"), from before today. Found by printing what it saw: it read how deep the alien was asked to drop over 200 frames (1.4 s) starting as soon as the kick's listeners were warm, 0.4 s into the song. But the room's energy (how much music there is) was still climbing all through those frames, from 0.19 to 0.83 (it settles over seconds), so a go was four beats long at first and two later; and in a test the beat moves in jumps of a whole mix (93 ms, a third of a beat at its 240 a minute), so each of the one or two bounces in the window was seen anywhere from on the hit to a third of a beat after it (a pulse of 1 down to 0.27). Which bounce fell inside the window, and where the jumps fell on it, gave the two values. Now it waits until the energy has stopped changing, with the kick and again without it, and reads the drop with the beat put exactly on a bar line before the alien dances (the clock still reads the song for everything else): 0.0728 lively and 0.0191 quiet, the same to four figures in every run, against the same limits as before (more than 0.005, less than 0.6 of lively). 24 runs side by side: no failure.

#### Edits outside package C's files

- `dev/lineup.gd`: `lineup-move` (every alien of the line-up dances chosen moves), for frame sheets of one move.
- `tests/test_alien_kit.gd`: a way to record the dances' fingerprints again (`RECORD_DANCES=1`), the bodies' still checked.
- `tests/test_the_aliens.gd`: the dance tests know the two bags and the figures; `_bouncer` is a good dancer of one move. And `test_those_who_listen_to_a_track_cool_off_when_it_goes_quiet`, which failed about one run in ten from before today (the lead's finding), now measures something steady (see below).
- `src/crowd/guest_floor.gd` (package B's `keep_time`): the arms take the ring's time whatever the first figure's arms are (the exception for a clap is gone: a clap's timing is `Dance`'s own now), so that every figure of a good dancer in a ring dances to the ring's time; `tests/test_the_playground.gd`'s rings test checks the arms always, and `test_a_good_dancer_among_friends_keeps_the_ring_s_time_in_every_figure` (new) that a good dancer keeps its figures and when it changes them.
- `CLAUDE.md`: the crowd's line, `lineup-move`, and three gotchas (figures and skill, recording the fingerprints, the card's layout and the test of it). `docs/specs/04-characters.md`: "How to add a move" brought up to date, and a pointer here from its dance table. `docs/roadmap.md`: one status line.

### D. Star spots: the player's favourite dancers, and a floor that is not all backs

Started 2026-11-28 on the user's word, after they played A, B and C ("Super fun").

The user: "I want a dance floor section in the stage. If i take an alien from the party, grab him and put it in that specific part of the stage, then it will dance harder, so if you find some funny looking guy or some great dancer you put it there and make your own favorite characters and dancer stars and you can look at them".

Then, deciding the scope: "Change the level a bit to make cool spots for the dancers. It doesn't have to be in the stage at all actually maybe some in the as stage and some in some high platforms around the party and people can also circle those places and pack there. Right now the stage is the only place that the pack together and it feels weird looking from behind because it's all backs, in real parties you never feel like everybody is giving you their back, that's true on concerts but in parties people is mostly dancing in circles or looking to other places and some are looking at the stage". "I think it should get more dances moves so it's always funny to put a funny looking guy even if he doesn't dance too good. But they always have the chance to dance pretty calm in the star spot too that could also be fun sometimes but less fun". "4 is good for now. It should be easy to add more around tho".

What the user sees: four star spots, some on the stage and some on high platforms out in the party, each lit; an alien carried or thrown onto one stays there, faces its audience and shows off, with more moves than it had in the crowd (now and then one takes it easy up there instead); guests pack round the platforms and watch; and the floor, seen from the studio's door, is no longer a wall of backs: circles, people looking other ways, people round the platforms, and some facing the stage.

- [x] Star spots as data: a list of places (`PartyRoom`), four to start, a new one a line in that list. Some on the stand, some on new high platforms around the hall, built in code like the rest of the room, lit, clearly somewhere to put a dancer. How the player gets an alien up onto a platform (a throw, a step, a ramp) is the agent's call: physical first.
- [x] An alien that lands on a star spot from the player's hands (dropped, put down or thrown) becomes its star: stays there, turns to its audience, dances with more moves than it had (show-off figures on top of its own), big and tight; with a chance, the agent's first guess, that it dances calm up there instead. It stays built and run as itself (never far) while it is a star.
- [x] Taking one off: grabbed like any guest; thrown back, or knocked off its spot, it stops being a star and walks home. One put on a taken spot bumps the old one off. H leaves the stars where they are.
- [x] The crowd packs round the platforms, facing them, and near guests look at the stars now and then (`Gaze`).
- [x] The floor is not all backs (this changes package B's front rows): fewer facing the stage, more rings and pairs inside the packed floor, some turned to the platforms, some looking other ways. The run from the studio to the stand still pushes through people.
- [x] Layout tests and the scripted run retraced; the cost measured (the room and the crowd both change), with a quiet bench of A, B, C and D together.

See "As built by package D" below.

### As built by package D

Built 2026-11-28 on the branch `worktree-agent-a32a95fadbc7c006a`, on main with A, B and C.

#### What you see

Four round platforms, each with a star drawn in light on its top, a ring of light round its top edge, thin upright lines of light round its side with a band of light climbing them on every beat, and a spotlight over it: dim and in its colour while it waits, "somebody could dance here". Two are go-go podiums at the front of the stand, either side of the middle ramp, just off its edge over the dance floor and 0.3 m higher than the stand: right in front of you at the laptop. Two stand out in the hall either side of the way from the studio's door to the stand, 2 m high and 2 m across, each with a crowd packed round it in two rings, leaving it a little room.

Carry a guest to a platform and let go of it there (R), or throw it from a few metres off (hold R): it comes down on the platform, the platform flashes, its spotlight comes up white and warm with a beam through the fog, the guests round it turn to look, mouths open, and the guest gets up in the middle of the top and dances as a star: its own first figure and three show-off ones, bigger and crisper than anybody in the crowd, a new figure every bar or two, an accent every bar or two. Out in the hall it faces whoever put it there and then works the room, a quarter turn every two bars. One time in five it takes it easy up there instead: one small slow figure, swaying under the spotlight. Put another guest on a taken spot and the old star is flung off into its audience (from the stand's front, a stage dive into the dance floor), gets up and walks back to its own spot. Jump and grab a star off its platform, throw it into the crowd, and it walks home. H leaves the stars where they are; the low-gravity moment floats them off and brings them back down on their spots.

The floor round them is no longer a wall of backs: a front row at the rail faces the stand; behind it the packed floor dances in rings of two to four, and those on their own there face the stage, the nearest platform or anywhere; the platforms' first rings face them.

#### The spots, and how to add one

Plain data: `PartyRoom.star_spots()` returns the list of `StarSpot`s (`src/room/star_spot.gd`: `at`, the middle of the top a star dances on, its height in y; `radius`; `facing`, which way its star faces at first; `round`, whether its audience stands all round it). A new spot is a line in that list. Its platform and light (`StarStages`), the crowd round it (`GuestFloor.podiums`), the catching (`StarSpots`), `PartyRoom.ground`, the dev tools' places and views (`rave-place=star:N`, `rave-view=star:N`) and the tests follow from the list. Mind only that a spot keeps clear of the ramps, the instruments and the run, and that a round one takes two rings of the dance floor's guests (about 35).

| Spot | Middle (x, z) | Top | Across | Its star faces | Its audience |
|---|---|---|---|---|---|
| 0 | (-3.3, -14.15) | 1.6 m (0.3 over the stand) | 1.5 m | out over the dance floor | in front: a ring of the front rows facing it |
| 1 | (3.3, -14.15) | 1.6 m | 1.5 m | the same | the same |
| 2 | (-7.0, 0.5) | 2.0 m | 2.0 m | whoever put it there, then round its crowd | two rings round it, about 35 guests, the first facing it |
| 3 | (7.0, 0.5) | 2.0 m | 2.0 m | the same | the same |

The numbers are constants at the top of `PartyRoom` (`FRONT_STAR_X`, `FRONT_STAR_RADIUS`, `FRONT_STAR_RISE`, `FRONT_STAR_GAP`, `HALL_STAR_AT`, `HALL_STAR_HEIGHT`, `HALL_STAR_RADIUS`). The stand's two stand 0.1 m in front of its edge, behind its rail (left as it was), 0.65 m from the middle ramp's rail and in front of the drum machines: nothing on the stand moved and every way across it is as it was. The hall's two are 7 m either side of the straight way from the studio's door to the middle ramp, so that way is no freer than it was.

How high: a guest carried over the head has its feet about 1.65 m up, so one carried to a spot at the stand's front (1.6 m, 0.3 m over the stand the player stands on) hangs over it and drops onto it. The hall's are higher than that, so that a star dances over the heads of its crowd (at 1.5 m, tried first, the stars were hidden behind the crowd's tall guests from anywhere on the floor): a guest is thrown onto one, or let go of beside it and tossed up onto its edge (below).

#### Getting one up there: catching

`StarSpots` (`crowd.stars`, a node of the crowd's) hears the player's hands (`Grabber.released`). A guest just let go of (dropped, put down, thrown, kicked) is watched for `WATCH_FOR` (3 s); nothing else is ever caught (a guest knocked onto a platform by a chair, or flung off another, gets up there and walks home off its edge, as off the stand). As it leaves the hands:

- **Tossed up**: let go of against the side of a platform whose top is higher than its feet (it would start inside it: the hands' last push carries it forward), it is put on the edge of the top instead (`_onto_the_edge`), as if tossed up there.
- **Aimed**: its path is worked out under the world's gravity; if it would come down within `ASSIST_REACH` (1.6 m) of a spot's edge (and goes towards it, or is over it already: a star thrown off its own spot is not sent back), it is sent on a path that lands on the middle of that spot, over its edge with `ASSIST_CLEARS` (0.3 m) to spare, as long as that asks no more than `ASSIST_SPEED` (4 m/s) of change of the throw. A near miss lands; a heavy guest thrown weakly from far off falls short.
- **Pulled**: in the air over a spot (within `PULL_REACH`, 0.6 m, of its top's edge) it is drawn to the middle (`PULL` 14 per second squared a metre off, damped by `PULL_DAMP` 3, at most `PULL_MOST` 16 m/s²). A star tumbling on its top is drawn the same way, so it does not roll off.
- **Caught**: coming down over the top, its middle no more than `CATCH_ABOVE` (2.6 m) over it, it is that spot's star (`_crown`): its own spot, way and elbow room are kept, its home is the spot's top facing its audience, it steps aside no further than `STAR_ELBOW` (0.2 m), it dances as a star, and it is made near if it was not. It lies there as any thrown guest does, gets up and walks to the middle of the top. Three in four of the guests within `CHEER_WITHIN` (7 m) look at it, mouths open (`Gaze.cheer`), and the platform flashes (`StarStages`).

#### Being a star

`Alien.star` is a variable with a setter (`Alien` keeps its 20 public functions): the style it dances up there, or null. Setting it sets `alien.dance.style` (`Dance.style` has a setter now that works its reach and its jump out again), while `alien.style` stays its own, which is what the graphics card read. A star is never `calm`, so `NearAndFar` never sends it far, whatever the camera does.

- **Showing off** (`DanceStyle.showing_off`, from the guest's own dice: the same guest shows off the same way every time): its own first figure, so that it is still itself up there, and three show-off figures from the stars' bags in `DanceRanges` (`star_grooves`, `star_arm_moves`, `star_head_moves`: the cool and the wacky moves, and three new ones only stars do); a new figure every bar or two (`star_change`); an accent from `star_accents` every bar or two (`star_accent_bars`; never none, the new CALLOUT the likeliest); `Skill.STAR`, a fourth skill, 1.45 times as big and 1.5 times as crisp as the usual (`DanceStyle.SKILL_SIZE`, `SKILL_CRISP`), never smaller than `star_least` (1) in its groove, arms, head and accent, keeping at least `star_lazy` (0.75) of its dance when its part goes quiet. A plain dancer or an odd body shows off all the same.
- **Taking it easy** (`DanceStyle.taking_it_easy`), one time in five (`StarSpots.CALM_CHANCE`, 0.2, drawn again every time a guest goes up): one figure from `calm_grooves`, `calm_arm_moves`, `calm_head_moves` (a sway, a bounce or a two-step; arms hanging or swinging; a nod, a tilt or nothing), plain, at half the pace, `calm_size` (0.55) of its size, no accent.
- **The new moves**, each in `Dance` and in `far_crowd.glsl` as "How to add a move" says (the card never dances them, since nobody in the crowd draws them: `test_the_aliens.gd` checks that): BODYROLL (a wave up the body every go: the hips forward, then the chest, then the head), HYPE (both fists pumping over the head on the beat, and every other go the leading hand pointing out at the crowd), GUITAR (air guitar: the leading hand strums down at the hip on the beat, the other holds the neck out to its side, sliding along it), and the accent CALLOUT (points straight out at whoever it faces, chin up, leaning back, the other hand on its hip: "you!").
- **Facing**: a star at the stand's front faces the dance floor. Out in the hall it faces whoever put it there, then every `TURN_BARS` (2) bars of the song turns a quarter further round, its own way, on the bar line.
- **Its eyes** (`Gaze._up_there`): out over its audience (0.55), at the guests below it (0.25), at the lights (0.2).

#### Coming off

A star whose body is more than `FALLEN_OFF` (0.35 m) off its top (past its edge, or below it) while it is a loose body is a star no more (`_dethrone`): its own spot, way and elbow room come back (and the graphics card is told its spot again), it dances its own dance, and, being loose, it lands, gets up and walks home as any thrown guest does. That covers a star grabbed off its platform (from the floor of the hall, a jump and a grab at its top) and thrown or dropped somewhere else, one knocked off by a thing, and one bumped. A star in the player's hands is still a star; put back on its spot it stays one. A new star on a taken spot bumps the old one (`_bump`): it is flung into its audience at `BUMP` (3.4 m/s out, 4.4 up), up to `BUMP_WIDE` (0.6 rad) either side of straight out, spinning at `BUMP_SPIN` (8 rad/s), dazed `BUMP_DAZE` (0.8), as `Crowd.knock` does it, and can bowl a guest over where it lands. H (`Crowd.put_back`) puts every guest on its home, which for a star is its spot, and keeps a star that was asked in (Y) where it sends the other guests asked in away. The low-gravity moment lifts a star as anybody in the hall and steers it back over its home, its spot, before it comes down.

#### The crowd round the platforms, and a floor that is not all backs

This replaces package B's front. Everything is still data `GuestFloor` works out once (`spots`); every seed's floor changes (the lobby's dice are its own: it did not move).

1. **The platforms' crowds** first (`GuestFloor.podiums`, the room's star spots; `_circle_podiums`): round each platform out in the hall `AUDIENCE_RINGS` (2) rings, the first `PODIUM_GAP` (0.8 m: a little room round it) and a guest's half width off its edge, the next as far again as the dance floor's dancers stand apart (0.9 m), each guest a little off its even share of the ring; round each spot at the stand one ring, as far round as there is floor. The first ring faces the platform, give or take `AUDIENCE_SPREAD` (0.3 rad); the outer ring dances as the packed floor does (3). They count among the dance floor's guests (306 of 400, the room's `FLOOR_SHARE` 0.85, as before).
2. **The packed floor** (`PartyRoom.PACKED`, the 13 m before the stand), scattered as before round them. Its first `FRONT_ROWS` (2.8 m) are a front row at the rail facing the stand as B's did (a point `FRONT_FOCUS`, 8 m, behind it, give or take 0.15 to 0.4 rad); whoever stands within `AUDIENCE_REACH` (1.3 m) of a platform's edge faces the platform.
3. **Behind the front rows** the packed floor dances in rings (`_ring_the_floor`): each guest in turn, in an order of the dice's, draws a ring size (`FLOOR_RING_SIZES`, as weights: on its own 0.34, two 0.33, three 0.2, four 0.13) and gathers that many of its nearest neighbours that are in no ring yet, within `FLOOR_RING_REACH` (1.7) times the floor's spacing; the ring faces its middle (`friends`, give or take `RING_TURN`) and dances to one time (`keep_time`). One left on its own faces the stage (`ALONE_TO_STAGE`, 0.3), the nearest platform within 10 m (`ALONE_TO_PODIUM`, 0.3), or anywhere.
4. **The rest of the hall**: B's rings of friends, kept off the platforms' crowds.

Packed guests step aside no further than `PACKED_ASIDE` of the spacing, those round a platform too (`GuestFloor.packed_in`), and nobody steps into a platform (`elbow`). A guest asked in (Y) near a platform faces it (`face`).

Crowd seed 3, as it stands: of the 360 who dance, 117 face the stage within 0.6 rad (272 on package B's floor; seeds 5 and 7: 131 and 137, were 291 and 282); 210 dance in rings of friends (100 on B's), 56 pairs, 26 threes and 5 fours; 42 stand in the front row facing the stand, 28 in the first rings round the hall's platforms and 7 in front of the stand's two, facing them; 73 dance on their own in the packed floor or the hall, 30 of them facing the stage. About 70 stand in the two crowds round the hall's platforms and about 230 are scattered over the packed front (306 were).

**Backs from the studio's door** (the camera of `rave-view=run`, over the door, 60 degrees high at 16:9; the guests dancing in its picture; a back is a guest turned away from the camera within 60 degrees, a face one turned to it as much; within 20 m is what is seen, since those further off are hidden behind them):

| | Within 20 m, turned away | faces | Within 40 m (everybody in the picture), turned away | faces |
|---|---|---|---|---|
| Package B's floor (main), seeds 3, 5, 7 | 0.64, 0.72, 0.70 | 0.19, 0.13, 0.11 | 0.55, 0.57, 0.58 | 0.08, 0.06, 0.05 |
| Now | 0.34, 0.39, 0.40 | 0.33, 0.34, 0.28 | 0.35, 0.36, 0.40 | 0.29, 0.30, 0.26 |

About 150 guests are in the picture within 20 m (120 before: the platforms' crowds stand nearer the door). Weighted by how big each looks from there the shares are the same within 0.03. The nearest 25 or so (within 12 m) are the exception: about half of them turn away (0.52 to 0.56, B's 0.29 to 0.50), since they are the near sides of the two platforms' crowds, watching their platform.

**Looking at the stars** (`Gaze`): before its timer's usual mix, a near guest looks at the nearest star within `STAR_SEEN` (11 m) if that star is within `STAR_FRONT` (1.4 rad) of where it faces, with a chance from `STAR_LOOKS.x` (0.12) at that distance to `STAR_LOOKS.y` (0.55) right by the platform (squared in between), for 1.5 to 4 s (`STAR_FOR`); and as a star lands (`cheer`) for 1.2 to 2.6 s, mouth open. With the platform empty there is no star to look at: its crowd looks at each other, the lights and about, as any guest turned away from the stand does (package A's `MIX_TURNED`), and those in rings at their ring. A guest in a ring now looks back only at one of its ring: with rings all over the packed floor, a guest not in a ring looking at one in it was looked back at, which package A's test of rings caught.

#### The run

Crowd seed 3, `test_the_playground.gd`'s walk from the shelf to behind the keys keyboard, the same code before (main, with A, B and C) and after:

| | Before | Now |
|---|---|---|
| Guests within a metre of the straight line from where the player comes in to the middle ramp's foot | 14 | 16 |
| Guests shoved on the way across the dance floor | 9 | 15 |
| Across the dance floor | 6.2 s | 7.1 s |
| In all, shelf to keyboard | 12.0 s | 12.8 s |

The run goes between the two platforms' crowds and through the packed floor's rings: no free lane, and a little more of a push than before.

The scripted run in `CLAUDE.md` (the `alien-seed=3` line) is retraced: its walk from the ramp's top to the gap beyond the drum machine is 8 frames longer, since the crowd now lets the player off the ramp 0.6 m further left; the cartridge goes into the right side's keys keyboard's slot as before, at about 14 s.

#### Every number to tune, and where

- Where the spots are and how big: the top of `PartyRoom` (`FRONT_STAR_*`, `HALL_STAR_*`), and the list in `PartyRoom.star_spots()`.
- Catching, the toss, the aim, the pull, bumping, how often a star takes it easy, a hall star's turns, the cheer: the top of `StarSpots` (`WATCH_FOR`, `ASSIST_REACH`, `ASSIST_SPEED`, `ASSIST_CLEARS`, `PULL_REACH`, `PULL`, `PULL_DAMP`, `PULL_MOST`, `CATCH_ABOVE`, `FALLEN_OFF`, `CALM_CHANCE`, `STAR_ELBOW`, `BUMP`, `BUMP_SPIN`, `BUMP_DAZE`, `BUMP_WIDE`, `TURN_BARS`, `CHEER_WITHIN`, `CHEERS`).
- What a star dances: the stars' and the calm star's bags and sizes in `DanceRanges` (`star_*`, `calm_*`); how big and crisp `Skill.STAR` is: `DanceStyle.SKILL_SIZE`, `SKILL_CRISP`, `SKILL_REACH`.
- Where the guests look: the top of `Gaze` (`STAR_SEEN`, `STAR_FRONT`, `STAR_LOOKS`, `STAR_FOR`, `CHEER_FOR`, `MIX_STAR`).
- The floor: the top of `GuestFloor` (`FRONT_ROWS`, `FLOOR_RING_SIZES`, `FLOOR_RING_REACH`, `ALONE_TO_STAGE`, `ALONE_TO_PODIUM`, `ALONE_PODIUM_WITHIN`, `PODIUM_GAP`, `AUDIENCE_RINGS`, `AUDIENCE_SPREAD`, `AUDIENCE_REACH`).
- The look: the top of `StarStages` (the light and its beam, empty and with a star; the glow at rest and on a kick; the flash; the colours) and `src/room/shaders/star_stage.gdshader` (how many lines, the star's shape).

#### Tests

New, `tests/test_star_spots.gd`, all through the game with crowd seed 3: a guest carried to a platform in the hall and let go of beside it is tossed up onto it and is its star, turned to whoever put it there, gets up in the middle of it, dances as a star (or easy), and stays built and run while the player is at the far end of the hall and a guest beside the platform has gone to the card; one thrown from 3.4 m off, over the platform's crowd, lands on it; two hundred times put up there it takes it easy about as often as `CALM_CHANCE` says, and told to or not it does; a second star bumps the first, which is flung off, its own spot its home again, and walks home; a star grabbed off its platform with a jump and thrown into the crowd is a star no more and walks home; H leaves all four stars, one asked in among them; the low-gravity moment floats a star and brings it down on its spot; nobody stands on or against a platform, a crowd packs round each, facing it, and its guests look at its star when there is one and never when there is none. `test_the_playground.gd`: package B's front-row test rewritten for this floor (a front row at the rail facing the stand, fewer than half the dance floor facing the stage, rings of two to four everywhere, the packed floor in rings, friends to one time, near and far) and a new test of the backs from the studio's door, crowd seeds 3 and 7 (under 0.45 turned away, over 0.2 faces). Changed for the new layout: `test_the_room.gd` and `test_the_aliens.gd` (the first guests stand where the dancers are packed, `GuestFloor.packed_in`, the platforms' crowds among them; every move of the crowd's bags comes up, and the stars' own never in the crowd), `test_the_dances_vary.gd` (a fourth skill), `test_alien_kit.gd` (the stars' bags are said not to be the lab's parameters: `DanceParams.NOT_PARAMETERS`), `test_together.gd` (its place for a guest to be hit, `SPOT`, was by where a platform now stands: moved to (15, 2)).

Fixed on the way, found by those tests: a thing laid out on top of another at the start (the pizza box on the bass bin) stayed put when the one under it was moved clear of a guest, and fell (`Sandbox._lay_out`); a guest that came to rest leaning on a platform got up inside it, and getting up swung its head out sideways through whatever lay beside it (`Alien._begin_getting_up` now gets up where its feet are when its middle is over something higher than it lies, and `_get_up` tips it up the way it lies); walking home it hops up onto a platform in its way as its leading edge reaches it (`CLIMB_AHEAD`; `CLIMB` 12 m/s, was 6) instead of walking into its side; and `Crowd.put_back` erased a freed guest from its list.

#### Dev tools

`dev/rave.gd`: `rave-place=star:N` (by star spot N, facing it: up on the stand behind the two at its front, on the floor on the studio's side of the two in the hall), `rave-view=stars` (the four from over the dance floor) and `rave-view=star:N` (one from where its audience is, over their heads), `rave-star=FRAME:ALIEN:SPOT` (and `:calm` or `:show`: that alien is the star of that spot from that frame, standing on it). `rave-gaze` draws a look at a star in magenta. Two stars either side of the laptop: `tools/shot.sh --realtime --frames 240 --arg alien-seed=3 --arg song=res://songs/house.json --arg rave-star=5:10:0 --arg rave-star=5:60:1 --arg rave-place=laptop --input 20:interact res://dev/rave.tscn`; a throw onto a platform: `tools/shot.sh --frames 98,110,122,136,240 --arg alien-seed=3 --arg rave-place=7,0,4.6,0 --arg rave-bring=10:1.0 --arg rave-camera=11.0,4.0,3.2,6.5,1.9,2.2 --input 30:grab,70:let_go+,100:let_go- res://dev/rave.tscn`.

#### What it costs

Two benches of `tools/bench.sh --counts 400,1000 --views door,floor,stand --rounds 2`, alternating with the other checkout round after round, with the machine quiet (nothing else running; load 0.8 to 1.8). No stars on the spots in either: what is measured is the room and the floor as everybody gets them.

**A, B, C and D together against the code from before today** (`2362f7b`), recorded in `docs/bench/crowd.tsv` as "D: star spots (A, B, C and D against before today)":

| View | Guests | Frame, before / now | p95, before / now | The crowd's script | Drawing | The card | Draw calls | Run every frame / built |
|---|---|---|---|---|---|---|---|---|
| The door | 400 | 11.32 / 11.84 ms | 12.61 / 13.21 | 0.92 / 1.26 ms | 4.51 / 4.63 ms | 4.13 / 4.27 ms | 2800 / 2812 | 2 / 4, 48 / 48 |
| The door | 1000 | 11.54 / 12.00 ms | 12.80 / 13.52 | 1.30 / 1.48 ms | 4.41 / 4.52 ms | 4.81 / 4.81 ms | 2800 / 2812 | 7 / 12, 48 / 48 |
| The floor | 400 | 13.82 / 13.94 ms | 15.27 / 15.62 | 2.10 / 2.20 ms | 5.43 / 5.59 ms | 4.85 / 4.95 ms | 2758 / 3031 | 48 / 38, 50 / 57 |
| The floor | 1000 | 13.65 / 13.57 ms | 15.37 / 15.19 | 2.08 / 2.30 ms | 5.39 / 5.15 ms | 5.00 / 5.00 ms | 2758 / 2764 | 48 / 49, 48 / 49 |
| The stand | 400 | 19.35 / 19.15 ms | 20.99 / 20.54 | 1.43 / 1.51 ms | 11.69 / 11.35 ms | 6.15 / 6.13 ms | 2731 / 2742 | 8 / 3, 58 / 58 |
| The stand | 1000 | 20.14 / 20.25 ms | 21.32 / 21.48 | 1.80 / 1.81 ms | 11.89 / 11.95 ms | 7.23 / 7.28 ms | 2732 / 2743 | 15 / 10, 56 / 58 |

**D alone, against main** (`/home/n/n/games/f-project`, with A, B and C; load 1.5 to 2.5, a little busier), not recorded:

| View | Guests | Frame, main / D | p95, main / D | The crowd's script | Draw calls |
|---|---|---|---|---|---|
| The door | 400 | 11.80 / 12.15 ms | 13.60 / 13.46 | 1.06 / 1.28 ms | 2800 / 2812 |
| The door | 1000 | 12.27 / 12.16 ms | 13.74 / 13.72 | 1.45 / 1.50 ms | 2800 / 2812 |
| The floor | 400 | 14.12 / 14.07 ms | 15.70 / 15.30 | 2.34 / 2.22 ms | 2758 / 3031 |
| The floor | 1000 | 14.37 / 14.28 ms | 16.58 / 16.13 | 2.36 / 2.38 ms | 2758 / 2764 |
| The stand | 400 | 19.42 / 20.99 ms | 20.98 / 27.91 | 1.60 / 1.59 ms | 2731 / 2742 |
| The stand | 1000 | 21.38 / 20.70 ms | 23.66 / 22.76 | 2.04 / 1.83 ms | 2731 / 2743 |

The stand with 400 is one round of D's that went bad (20.05 and 21.94 ms, its p95 27.9: a hitch the other round did not have) while everything it is made of is as main's; everywhere else D is within a few tenths of main either way.

What the frame is made of shows where it goes: about 12 more draw calls everywhere (the four platforms, their tops and rings: 16 meshes, most of them seen from somewhere), four more spot lights with beams through the fog (inside the card's time, which moved by a tenth of a millisecond at most), and the crowd's script a tenth to a third of a millisecond more, of which A's glances and B's and D's rings are most (D adds a look for a star to `Gaze._choose`, a few microseconds a choice, and `StarSpots` runs over four spots and its few watched guests a frame: nothing measurable with no stars). The floor view with 400 has 273 more draw calls and 7 more aliens built: its camera, low among the guests, has more of them near it on the new floor (the platforms' crowds), and a near alien is a dozen or more draw calls; the frame is the same within the rounds' spread. A star costs what a near alien costs, since it is one, and can keep a fifty-third alien near when the camera is far from it: four stars at most.

#### Decisions the user might overturn

- **Where the four are**: two go-go podiums at the stand's front flanking the laptop, and two platforms out in the hall either side of the run, at the back of the packed floor, each with its crowd. "Around the party" could as well be against the side walls; the stand's could be on the stand itself (there is little room between the instruments).
- **How high**: the stand's 0.3 m over the stand (a carried guest drops onto it), the hall's 2 m (over their crowds' heads; at 1.5 m the stars were hidden). "High platforms" might want them higher still.
- **Getting one up there is a drop or a throw, with help**: a guest let go of against a high platform's side is tossed up onto its edge; a throw or a drop that would come down within 1.6 m of a spot is sent onto its middle (if it asks no more than 4 m/s more of the throw); over a spot it is pulled to the middle. No steps or ramps: the player stays on the floor, and jumps to grab a star off a platform in the hall.
- **One in five takes it easy** (`CALM_CHANCE`), drawn again every time a guest goes up.
- **A star keeps its own first figure** and gets three show-off ones, mostly cool and wacky moves, a new one every bar or two; four new moves only stars do.
- **A star in the hall faces whoever put it there**, then turns a quarter every two bars; one at the stand always faces the floor.
- **The guests round a star look at it as it lands** (three in four within 7 m) and now and then after; a platform's first ring faces it, star or not, with 0.8 m of room round it.
- **A new star bumps the old one off with a fling into the audience**, rather than the old one stepping down.
- **H keeps the stars**, even one that was asked in with Y.
- **The floor**: a front row of 2.8 m at the rail facing the stand; the packed floor behind it in rings (a third of those drawn there on their own, three in ten of them facing the stage and three in ten the nearest platform); two rings round each platform in the hall, the first facing it.
- **The front is a little less packed**: about 230 scattered over `PACKED` where 306 were, since the platforms' crowds take the rest of the dance floor's share.

#### What nobody has verified

Nobody has played it or watched it move at play speed. Everything was judged from stills, frame sheets a few frames apart, tests and numbers. In particular: whether a throw onto a platform feels like the player's own throw or like the game taking over (the aim changes the path the moment the guest leaves the hands; a big correction might look like a guest flying off at an odd angle), and whether the toss up onto a high platform from beside it reads as a toss or as a jump cut (the guest is put up on the edge in one frame); whether a star's dance reads as "dancing harder" in motion (bigger and crisper, a new figure every bar or two: from stills it is plainly bigger, with arms up and new moves, but the rhythm and whether BODYROLL, HYPE, GUITAR and CALLOUT read as what they are can only be seen moving); whether the calm star is funny or just dull; whether the hall star's quarter turns every two bars look like working the room or like a turntable; whether the stage dive of a bumped star reads; whether the platforms read as "somewhere to put a dancer" before anybody is on them; and how it feels to push through the rings of the packed floor compared with B's front. From the floor at eye level the hall's stars are often hidden by the crowd's tall guests even at 2 m, unless the player is near; from the stand, from the laptop and from over the crowd they are plain to see.

#### Edits outside the crowd and the room

`src/props/sandbox.gd` (a thing on top of another goes where the one under it is moved), `dev/rave.gd` and `dev/gaze_lines.gd`, the tests above, `CLAUDE.md` (the playground paragraph, the layout lines for `room/` and `crowd/`, the dev options, a gotcha for the star spots, the run retraced), `docs/specs/12-playground.md` (a note on the new split of the dance floor), `docs/specs/04-characters.md` ("How to add a move": the stars' bags), this section and the boxes above, one status line in `docs/roadmap.md`.

### E. The peak of the party: club lighting

Started 2026-11-28 on the user's word, after they played A to D. (This is the lights half of iteration 8's deferred L2, asked for now.)

The user: "There something that really bothers me in the current playground. Lighting doesn't feel like a club at all. It looks like a club with it's cold lights turn ON like at the end of the party. It doesn't feel or look like the PEAK of the party. With everything darker, shinny lights dancing and people on the dark of a nice party, you knoiw what i mean?"

What the user sees: the hall dark, as a club is at its peak; beams and spots of coloured light moving over the crowd with the music; guests as shapes in the dark, caught by a beam, lit from the edges, their glowing and neon things shining; the dance floor and the stand glowing instead of flooding the room with light; haze the beams show in. The house lights (today's look) are what a club turns on at the end of the night.

- [x] The hall is dark by default: ambient and fill light down, the floor's tiles and the neon dimmer and coloured, so that light comes from the show (beams, spots, strobes, the floor's pulse), not from everywhere.
- [x] Lights that dance: moving beams and spots over the crowd, following the song as the room already does (what follows what is in `src/room/CLAUDE.md`, "What the room follows"), with haze they show in. More of them, more colour, more contrast.
- [x] Guests read in the dark: silhouettes with an edge of light, picked out as beams pass; what glows on them (finishes, the keys' glow) carries further. Near and far aliens lit alike (the far shaders are copies: change both).
- [x] The player, a cartridge overhead, the star spots and the instruments stay readable: nothing the player has to do gets harder to see. The steady picture at an instrument (`PostFx.steady`) still holds.
- [x] The silent start is dark too, and quieter (lights waiting), not the house lights.
- [x] The studio and the lobby keep their own light; the hall's dark does not leak in.
- [x] `--house-lights` on the command line (and a line for the launcher) brings back today's look, to compare.
- [x] The cost measured before and after (`tools/bench.sh`).

Added by the user while it was being built (2026-11-28): "we might need to tweak that lighting, I don't want to be so dark I can barely see etc, maybe we can even control the "global light" like a dimmer for the lights of the entire place, that will give different vibes depending how dark or light you put it".

- [x] A dimmer for the hall, one number from the darkest club (still playable) to the house lights (the look before); everything made dark scales by it, the show fades out towards the house lights instead of stacking on a bright room; `--lights=0..1` beside `--house-lights`; two keys on foot step it. The studio and the lobby keep their light.

And, thinking ahead (not to be built now): "putting new lights should feel like putting more things in the current loop, a light that fires every 4 bars a big red line, dancing colorful lights with the hats, whatever, if has to feel like you are making the song and the party better at the same time". So the show is built as a list of lights, each an entry of data.

### As built by package E

Built 2026-11-28. Judged from stills and tests: nobody has seen it move (see "What nobody has verified").

#### What the user sees

The hall is a dark club. The guests are shapes in saturated colour with an edge of light that swells on every kick; their eyes show; what glows on them (glowing, neon and lights finishes) is as bright as ever and is now what stands out. Beams of two colours cut through haze: eight from the ceiling swinging over the floor and landing as pools of light on whoever is under them, eight from the stand's truss fanning out over the heads. The floor's tiles glow low and pulse with the kick. Every fourth bar the row of warm lamps on the truss flashes down the hall. The stand's floors, frames, walls of light and equalizer are as they were, so the stand is the brightest place. The player has a soft light of their own from above. With no music the beams hang nearly still, dim and blue, and the floor does not sweep. `[` and `]` step the hall's light from that dark up to the look before this package.

#### How it is built

**The dimmer** (`src/room/club_look.gd`, `ClubLook`, static): `dimmer` is 0 (the darkest club) to 1 (the house lights), `DEFAULT` 0.3; `level` is what is shown, eased after it (`EASE`, by `ClubShow`); `lit()` is `level` to the power `CURVE` (1.6: small steps at the dark end) and `blend(house, club)` a number between the two ends by it; `show()` is how much of the show is on (1 up to `SHOW_FADES_FROM`, 0.45, then down to 0 at the house lights). `--lights=0.4` and `--house-lights` set it at the start (`ClubLook.start()`), `Controls.LIGHTS_DOWN` and `LIGHTS_UP` (`[`, `]`, in `Sandbox`, a step of 0.1, repeating while held) while playing, and the hints say `[ ]  lights: 30%`. `tools/launch.py` has "The hall's lights" (the party's own, darkest, 10 to 70 %, house lights) and two presets.

**What goes dark, and how.** Nothing was lit by lamps in the house look: every body shone by itself (its `glow`, about 0.3 of its colour, three times that on a chord of the keys) and took the room's violet ambient, and the tiles were bright. So:

- Bodies, eyes and things: in their shaders, by where they stand (`src/room/shaders/club.gdshaderinc`, included by `creature_blob`, `creature_noodle`, `creature_eye`, their far copies and `thing.gdshader`: the same lines in each, so near and far are lit alike). `club_in_hall` is 1 inside `PartyRoom.HALL` and 0 from 0.4 m outside it (the doorways). In the hall a body keeps `BODY_GLOW` of its own glow and `BODY_AMBIENT` of the ambient (the shader's `AO`), its eyes `EYE_GLOW`, the keys' glow `KEYS_GLOW`, metal and shiny finishes `WEAR_SHINE` of their make-believe reflections, a thing `THING_GLOW`; glowing, neon and lights finishes keep everything. The environment itself is not touched, so the lobby, the studio, the gear and the hall's own walls are lit as before.
- The floor's tiles (`DanceFloor`: `FLOOR_IDLE`, `FLOOR_KICK`, `FLOOR_SWEEP`, the sweep only with music), the neon strips (`NEON_REST`, `NEON_SNARE`), the ceiling strips (`BARS_REST`, `BARS_LEAD`): each `blend`s its old constant with the dark club's.
- The house lights' own four moving lights and two washes (`StageLights`) are untouched and fade out as the show comes in.

**The show** (`ClubShow`, `room.club`) lights the hall from a list of lights as data (`ShowLight`: `name`, `kind`, `on`, where it hangs and how its lamps spread, `count`, its colour (one of the show's two of the moment, or fixed), what it `follows` (a part's level) or `every_bars` (it fires on the first kick of every so many bars, and `on_sections`), `rest` and `hit` (how bright at rest and at the top of what it follows), and a beam's swing, length, width and angle). `ClubLook.rig()` is the game's list:

| name | kind | what | follows |
|---|---|---|---|
| `movers` | `BEAMS` | 8 spots under the ceiling in two rows of four (real lamps, no shadows, 9 degrees), each with a cone of light drawn round it; they circle under their lamps once in two bars and lean out and back over four, the hall's two halves mirrored | the lead (brightness); the bars (where they point) |
| `fan` | `FAN` | 8 cones from the stand's truss out over the crowd's heads, opening and closing over two bars, tipping over four; they light nothing | the hat |
| `washes` | `WASH` | 2 soft lamps over the floor | the kick |
| `edge` | `EDGE` | the edge of light on every body and thing in the hall | the kick |
| `blinders` | `BLINDER` | the truss's row of warm lamps flashing, and one lamp throwing the flash down the hall | the first kick of every 4th bar, and a section starting |
| `follow` | `FOLLOW` | a soft warm light from 6 m over the player, a pool 1.7 m in radius on the floor; out in the studio and the lobby | nothing: always there |

Every one is scaled by the dimmer (`show()`), by a steady picture over an instrument (`STEADY_SHARE`, a fifth, as `StageLights`), and, but for the blinders and the player's light, by the music (`ClubLook.alive()`: `WAITING_SHARE` of it, breathing over `BREATH_SECONDS`, in the silence, all of it at full `heat`). `heat` is `ClubShow`'s own reading of `Music`: each of six parts (kick, snare, hat, bass, keys, lead) counts as sounding for `HEAT_HOLD` seconds after a hit, and `HEAT_FULL` (2.4) of them sounding is 1. The show's two colours are a pair from `ClubLook.PALETTES`, the next pair every `PALETTE_BARS` (8) bars, and `WAITING` blue in the silence. `club.shown[name]` is how bright each light is now, `club.find(name)` the entry, `club.fire(name)` fires one. A light switched `on` off, or taken out of `club.lights`, is gone; a new entry is a new light (its lamps are built when the list is given). The cones are one MultiMesh for all (`ClubBeams`, `shaders/beam.gdshader`: added onto the picture, soft at the edges, thinning along the beam) and are cut off at the hall's walls. There is also a little more haze in the hall's air in the dark (`HAZE`, a `FogVolume`).

**The stars' spotlights** (`StarStages`) are as package D made them: in the dark a star's white spot and its beam through the fog are the brightest thing on the floor without a change.

#### Decisions the user might overturn

- **How dark.** The default is 0.3 on the dimmer (a body keeps about a fifth of its own glow and a quarter of the ambient); at 0 (a twentieth and a tenth) guests are silhouettes with eyes and edges, and whoever a beam lands on is lit whole. Erring light, as asked.
- **A beam's pool is bright**: whoever a moving spot lands on is lit about as much as at the house lights, for as long as it is on them. That is what picks guests out of the dark; it also means a still can catch three or four guests looking like the house lights.
- **The keys' glow is held back to a twentieth in the dark** (`KEYS_GLOW`; about a fourteenth at the default: it and the floor's tiles come up later on the dimmer's travel than the rest, `KEYS_STEEP`, `FLOOR_STEEP`). At the house lights a chord lights every guest up to four times their own glow; in the dark that turned the whole hall back into the house lights on every chord. It still breathes with the keys, low.
- **No strobe.** A flicker over the whole picture several times a second is the kind of thing a game sold on Steam is warned about; the blinders are one flash that fades, every fourth bar. A strobe would be one more `ShowLight` kind.
- **The blinders fire every four bars** whatever the song does there (and on a section's start, in a song of sections). A drop or a fill would be a better cue; the engine does not say where those are.
- **Which part drives what:** the lead keeps the moving lights (as before), the hat gets the fan (it drove only the booth's trim), the kick gets the edge, the washes and the blinders.
- **A light on the player** always, so they and what they carry are found. It also lights the guests within two metres, the ones that might be grabbed.
- **The stand's instruments, the hall's walls and the gear keep the room's ambient light:** only bodies and things go dark. The walls were nearly black already.
- **Eyes shine in the dark** (half of what they did). It reads as a crowd of characters; it may read as creepy.
- **The dimmer's keys are `[` and `]`**, a tenth a press.
- **A dimmer as a thing in the room** was not built. The physical-first place for one would be a big lever on the wall beside the studio's door on the hall's side (the first thing in front of the player), or on the stand's rail beside the laptop.

#### Every number to tune

All in `src/room/club_look.gd`, with a line each on what it does: the dimmer (`DEFAULT`, `STEP`, `EASE`, `CURVE`, `SHOW_FADES_FROM`), the darkest club (`BODY_GLOW`, `KEYS_GLOW`, `KEYS_STEEP`, `BODY_AMBIENT`, `EYE_GLOW`, `THING_GLOW`, `WEAR_SHINE`, `FLOOR_*`, `NEON_*`, `BARS_*`), the show (`RIM_REST`, `RIM_KICK`, `PALETTES`, `PALETTE_BARS`, `WAITING`, `WAITING_SHARE`, `BREATH_SECONDS`, `HEAT_*`, `MOVERS`, `MOVERS_ACROSS`, `MOVERS_SPREAD`, `MOVER_*`, `WASH*`, `CONE_*`, `TRUSS_*`, `BLINDER_*`, `FOLLOW_*`, `HAZE`, `STEADY_SHARE`), and the list itself in `rig()`. Two are elsewhere: how much of the edge is the light's own colour (`CLUB_RIM_OWN` in `shaders/club.gdshaderinc`) and how a cone thins along its length (`shaders/beam.gdshader`). The house lights' numbers stayed where they were (`DanceFloor.IDLE_GLOW`, `KICK_GLOW`, `SWEEP_GLOW`, `PartyRoom.NEON_GLOW`, `NEON_SNARE`, `BLINDER_GLOW`, `LightBars.REST_GLOW`, `LEAD_GLOW`, `StageLights`).

#### The cost

What was added: eight spot lamps and two omni lamps without shadows in place of the house lights' four and two (those are hidden while the show is on), one lamp over the player, one for the blinders (lit a fraction of a second every four bars), one MultiMesh of sixteen cones (one draw), one `FogVolume`, a few lines in seven shaders, and four shader globals set a frame. One draw call, 13 objects and 15 nodes more than before.

`tools/bench.sh --counts 400,1000 --views door,floor,stand --rounds 2 --against` main, twice; the machine was never quiet (other agents were building; load 1.4 to 9), so the rounds that ran side by side under the same load are what to read. Milliseconds a frame, this branch against main:

| view, guests | first run, its quiet round | second run, the middle of two rounds | the card (`render_gpu`), second run |
|---|---|---|---|
| door, 400 | 12.78 / 11.87 | 17.15 / 16.83 | 3.45 / 3.42 |
| door, 1000 | 12.50 / 12.65 | 17.77 / 17.30 | 6.33 / 6.25 |
| floor, 400 | 14.22 / 13.80 | 19.67 / 18.96 | 3.48 / 3.36 |
| floor, 1000 | 13.86 / 13.44 | 17.08 / 19.31 | 5.25 / 5.14 |
| stand, 400 | 20.05 / 19.42 | 26.41 / 23.20 | 3.86 / 5.04 |
| stand, 1000 | 20.79 / 19.92 | 25.08 / 25.08 | 6.47 / 6.41 |

So: about 0.3 to 0.9 ms a frame more, most of it on the processor's side of the renderer (`render_cpu` 0.2 to 0.45 ms more in every pair), about 0.1 ms on the card; the pairs that differ by more (the stand with 400, the floor with 1000, in both directions) are the machine's noise. It does not grow with the crowd: 1000 guests cost the same extra as 400. The second run is in `docs/bench/crowd.tsv` ("E: club lighting"); a quiet run should be taken again before anything is concluded from tenths. If the half millisecond matters, the moving spots are where it is: fewer of them with real lamps (the cones cost nothing to speak of) is the first thing to try.

#### Tests

`tests/test_club_lights.gd` (five, through the game, headless, by the numbers the shaders and the lamps are given): the hall is dark at the default, the dimmer's top gives the old numbers (bodies whole, no edge, no haze, every show lamp out, the house lights' movers on at their old rest, the truss's lamps and the tiles as they were) and its bottom the darkest; the studio and the lobby keep theirs (the environment's ambient, the lobby's four lamps and the studio's at any level of the dimmer, the dark's box is the hall's, no show lamp outside the hall, the player's light out in the lobby); the keys step it, it eases, it stops at both ends and the hints follow; the lights follow the song (no heat in the silence, the edge swells on a kick, the heat comes up, the blinders fire on a fourth bar and fade, a steady picture holds the show to a fifth); the show is a list (a light switched off is out and its beams gone, one taken out loses its lamps, a new entry fires). Nothing pinned the old light levels. `tools/launch.py --self-test` checks its new line.

#### What nobody has verified

How any of it moves. The beams' swing, the fan opening and closing, the edge pulsing on the kick, the floor's pulse, the blinders' flash and fade, the palette changing every eight bars, the dimmer easing, and the lights coming up as a song starts were all judged from stills and from frames a tenth of a second apart. In particular: whether the beams' motion reads as dancing with the song or as wandering (they are locked to the bars, not to hits); whether the edge on four hundred bodies pulsing together on every kick is exciting or tiring; whether the blinders every four bars are too much; whether the player's light reads as a follow spot or as a bug; and whether the default is the right darkness on the user's screen (a still on a dark desktop reads brighter than a game played in a lit room). Not checked pixel for pixel either: that the dimmer's top is the old picture is tested by the numbers the shaders and lamps are given and was compared by eye (the same view before the package and at `--house-lights`), not by a difference of two pictures.

#### Edits outside the room

`src/creature/shaders/` (the three creature shaders) and `src/crowd/shaders/far_blob`, `far_noodle`, `far_eye` (the same lines in each), `src/props/shaders/thing.gdshader`, `project.godot` (four shader globals), `src/core/controls.gd` and `src/props/sandbox.gd` (the dimmer's two keys and the hint), `src/main.gd` (who the player's light follows), `tools/launch.py` (a line and two presets), `tools/shot.sh` (`SHOT_LOG=file` keeps the engine's whole output: a shader that does not compile says why only there), `dev/rave.gd` (`rave-fire=FRAME:NAME`), `tests/test_club_lights.gd`, `CLAUDE.md`, `docs/specs/12-playground.md` (L2 points here for its lights), this section, one status line in `docs/roadmap.md`, `docs/bench/crowd.tsv`.

### F. Performance: a frame budget, and using the dark

Started 2026-11-28 on the user's word, after playing A to E.

The user: "We need better performance. FPS can drop up to 20 I believe with a big party. The new lights. The song. Fx. Etc. But I noticed something. With the darker lights and general chaos of the party. You don't really see much details about the dancing and the creatures the cosmetics etc. I feel we can pull a few optimization tricks with this. This is actually helpful. At the dance floor where the big density is with dark lights and all and crazy things happening around you . You almost dont see short aliens at the floor, you mostly see medium and big ones, and the details are less visible we need to use all that on our favor. Specially since we will add more things. More lights. Lights that dance with the music. Fx that do crazy things. Etc."

(The user played while agents ran checks and benches on the same machine, which drops frames by itself; how many guests they had and where they stood is not known. The FPS counter in the HUD's corner is new the same day.)

What the user sees: the same party, smoother. Nothing they love near them looks worse.

- [x] Where the time goes, measured: by view (the door, the floor, the stand, a hall star spot, the laptop), by count (400, 1000), with a song playing, with the laptop's effects held, at the default dimmer and at the house lights. The worst cases named.
- [x] A budget proposed for the user to decide, and a line in the bench that says whether a run is inside it.
- [x] What the dark allows, each trick measured alone: fewer aliens built near; simpler far aliens (shapes, eyes, what they wear) by distance and by how lit they are; guests nobody can see left out (short ones behind tall ones in the packed floor); the show's lamps; anything else the measuring finds. How hard each goes follows the dimmer: at the house lights the detail is back.
- [x] Never at the cost of: the guests next to the player, whoever a beam is on, the stars on their spots, anyone something is happening to.
- [x] Before and after clips from the same views, for the user to see nothing was lost.

See "As built by package F" below.

### As built by package F

Built 2026-11-28 on the branch `worktree-agent-aeabe399396f697af`, on main at `2784e7b` (A to E), and merged with main after the level kit (iteration 10, package A). Everything below was measured on this machine: an AMD Ryzen 5 5600 (6 cores, 12 threads) and an NVIDIA GeForce RTX 3060, the user's screen a 3440 by 1440 at 100 Hz. Numbers from `tools/bench.sh` (crowd seed 3, the house song playing unless said, the default dimmer, a fixed 60 frames a second of game time with vsync off, so a frame takes what it costs). Other agents' test suites loaded the machine again and again (up to a load of 48 on 12 threads): runs made under load were thrown away, and the benches that count waited before each run for the machine to be quiet (`--calm 3.5`, new).

#### Where the time went

The frame was the processor's, nearly everywhere, and the biggest share of it was not the crowd: it was **the instruments on the stand**, which lit themselves, moved their parts and drew their screens every frame whether anybody could see them or not. Taking parts of the party away one at a time (`tools/bench.sh --each-off`, `rave-off` in `dev/rave.gd`), 400 guests, 1280 by 720:

| Taken away | The stand (22.3 ms a frame) | The floor (16.7 ms) |
|---|---|---|
| Every instrument (hidden and stopped) | 16.9 ms (of it their screens 8.8) | 10.5 ms (screens 0.1: none is drawn from 15 m) |
| The crowd's script (nobody moves) | 4.0 | 6.0 |
| The near aliens drawn (still run) | 2.5 | 2.6 |
| The studio (seen through its window, a thousand draw calls) | 2.4 | 0 |
| The room's lamps, but the show's | 1.1 | 0 |
| The show's lights (of it the eight moving spots) | 1.1 (1.0) | 1.3 (0.7) |
| The cartridges, the star platforms, the hints, the fog, the glow | about 0.4 each | 0.1 to 0.2 |
| The far crowd, the room's full-screen pass, the dance floor's tiles, the lamps' shadows | 0.3 or less each | 0.1 or less |

So the stand and the laptop were the worst cases (22 to 24 ms, the camera among fourteen instruments, all of them behind it); from the door and the floor the instruments, 15 to 30 m off with their screens no longer drawn, still cost 9 to 10 ms of a 14 to 17 ms frame. The crowd's own script was 1.6 to 3.7 ms, and every near alien cost about 0.15 ms of the processor all told (its script, its moving parts, a dozen draw calls).

The graphics card took 4 to 8 ms at 1280 by 720 and 6 to 10 ms at the user's 3440 by 1440 (`--gpu`, Godot's own timing of each pass): the opaque pass 3 to 5.6 ms, the depth pre-pass 0.7 to 1.8 (the far crowd's triangles, twice), the instruments' screens and the room's full-screen pass together 0.7 to 0.9, the glow 0.55, the tone map 0.4, the fog and the cones 0.1 to 0.3. A thousand guests are 2 to 3 ms of the card more than four hundred, nearly all of it far aliens' triangles. On this machine the card waits for the processor; on a card a third as fast it would be the other way round.

The song costs the main thread nothing to speak of (the audio engine renders on Godot's audio thread); see below for what it costs that thread and what a song does to the rest. Held effects: see below.

#### The tricks

Each is switched back alone for measuring (`rave-off=rest`, `screen-turns`, `fewer-near`, `far-cull`, `far-rough`; `tools/bench.sh --each-off`), and each was kept because it paid.

**1. The stage rests while nobody sees it** (`src/room/stage_rest.gd`, `StageRest`, `main.stage_rest`; the studio's instruments did this already, `Studio._rest_unless_seen`). For each of the hall's fourteen (the stage's twelve, the laptop, the booth), every second frame: a ball round its parts against the camera's picture (wider by 0.2 rad and 0.5 m). Out of the picture it **rests**: none of it is processed (`PROCESS_MODE_DISABLED`) and its screens are not drawn; it shows what it last showed and lights itself again the frame it is seen. In the picture but more than 9 m from the camera it is **slow**: processed one frame in three, the fourteen taking turns. In the picture and near, it is awake, and its screens (a picture of the song's state drawn afresh, about a millisecond each) are drawn **one frame in three unless it is being played** (`Instrument.focused`, or `Main.focused` for the booth): they show the same thing a step of the song at a time, and the one being played is drawn every frame. Whatever it is, its slot (a cartridge on its way in lands and pours, the instrument jumps) and its solid table (switched off, a solid leaves the physics world: the player could have walked through an instrument behind them) go on every frame. `Main.focus` wakes an instrument before the first key or click reaches it. Nothing of the music is touched: what it plays is the song's.
What it costs the eye: an instrument turned to shows its old picture for at most two frames; from across the hall the pads and keys follow the song twenty times a second instead of sixty, and what fades (a pad's flash, a button's light) fades three times slower; the screens of the instruments beside the one played update twenty times a second. In the clips nothing differs.
What it saves, alone (400 guests, 1280 by 720, the house song; each taken back alone in the same bench, `--each-off`, two runs on the stand and at the laptop, one on the floor and at the door, the machine quiet but for other agents now and then):

| Taken back | The stand | Playing the laptop | The floor | The door |
|---|---|---|---|---|
| The rest (`rest`: every instrument awake, as before) | 14.4, 15.1 to 24.8, 25.9 ms (+10.4, +10.8) | 15.6, 13.8 to 25.9, 22.6 (+10.3, +8.8) | 10.7 to 15.8 (+5.0) | 9.2 to 13.1 (+3.9) |
| The screens by turns alone (`screen-turns`) | +3.6, +2.0 | +2.1 | +0.6 | +0.3 |

So the rest takes off about two fifths of the frame where the camera is among the instruments, and a third on the floor and at the door, where every instrument is in the picture but far: there they are slow, not resting. With every screen switched off altogether (`screens`) the stand would save another 2 to 4 ms and the laptop 1 to 3: what is left of the screens is the ones near the camera, drawn a frame in three, and at the laptop its own big screen, drawn every frame while it is played.

**2. Fewer aliens built near in the dark** (`NearAndFar.wanted()`). How many dance as themselves follows the dimmer: `NEAR_DARK` (32) in the darkest club, `NEAR_MOST` (48, as before) at the house lights, 34 at the default. A crowd of 48 or fewer is all near whatever the light, as before. The nearest are near whatever the number (by their distance from the camera or the player, whichever is less), and so are the stars and whoever anything is happening to, as before: the tests check that the sixteen nearest the player are built in the darkest club, and that more come near as the lights come up.
What it costs the eye: guests 3 to 4 m off are danced by the card instead of being built: the same dance and look, but their eyes go where the card's wander takes them, not to the stand or their friends, and they do not glance at the player (glances come almost only from within 2 m: package A's chance falls with the square of the distance). The ring round the player that looks, glances and steps aside is about a metre narrower in the dark.
What it saves, alone (the same bench; as many near in the dark as at the house lights is `fewer-near`): 2.0 ms on the floor (10.7 to 12.7), 2.7 at the door (9.2 to 11.9), 1.3 at the laptop (15.6 to 16.9); nothing measurable on the stand (-1.2 and +0.3 in two runs: from there the camera's nearest are behind the rail, and the 16 nearest the player and camera are a small ring either way). Built near at the default dimmer: 34 to 41 where it was 48 to 58.

**3. The far crowd drawn only where it is seen, and rough from across the hall** (`FarCrowd`, `shaders/far_crowd.glsl`, `FarAlien` row 14, `CreatureParts.rough_blob`, `rough_noodle`, `rough_ring`). The card's dance pass now also decides, for each far alien, whether the ball it dances inside (half its height round its middle, plus its arms at full stretch and 0.3 m) is in the camera's picture (the picture's six sides, worked out from the camera each frame), and if it is, whether it is drawn in full (within `FarCrowd.full_within()`: 14 m in the darkest club, 16.4 m at the default, further as the lights come up, the whole hall at the house lights; or in the pool of light of a moving spot, `ClubShow.pools`) or rough. The parts pass writes only what is drawn, packed at the front of fourteen MultiMeshes (seven kinds in full and seven rough) by a counter each, and the counts are copied into the MultiMeshes' draw commands (Godot's indirect MultiMeshes, `use_indirect`): what is left out costs the card nothing, and neither do the slots of the near aliens, which before were drawn as squashed parts out of sight. The rough shapes are the same shapes in the same unit box with fewer sides: a ball 12 round and 6 high (440 triangles to 168), a noodle 6 round and 5 along (176 to 84), a ring 16 round with a tube of 6 (720 to 192), a pill and a drum 12 round; a box is a box. Eyes and what is worn are drawn as ever, with the rough shapes.
What it costs the eye: nothing anybody can find. From the studio's door at 3440 by 1440, with the dance clock fixed so both pictures are the same moment (`dance-clock=fixed`, `rave-stop=1`), the hall with everything in full and the hall as now differ in 1036 of 4.95 million pixels by more than 6 %, all of them on the silhouettes of guests 20 to 30 m off; side by side at full size the two cannot be told apart (`.shots/lod_crops.png`: the top half in full, the bottom rough). From the packed floor, 98 pixels. A guest walking out of the picture's edge comes back within a frame: its ball is generous.
What it saves, alone, on the card (1000 guests, 3440 by 1440, the card's own timing): the rough shapes 1.4 ms from the door (8.04 to 6.62) and 1.0 from the stand (9.26 to 8.29); leaving out what is out of the picture 1.0 ms on the floor (7.63 to 6.61); the far crowd's triangles 10.6 M to 5.6 M from the door, 9.6 M to 4.1 M on the floor, 10.2 M to 6.8 M from the stand. The frame itself does not move on this machine, whose card waits for the processor; on a card a third as fast (a GTX 1650 against this RTX 3060) it would be about three times that, and at 1000 guests the difference between 60 frames a second and not.

**Measured and not done:**
- **The far dance worked out less often for the far and dim**: the card's dance and parts passes together take 0.05 ms with 400 guests and 0.08 ms with a thousand (timed on the card, `Far_Crowd_Dance` in `--gpu`); not worth a seam.
- **Short guests behind tall ones in the packed floor**: the card's depth pre-pass already throws away every hidden pixel before it is lit, so what such a guest still costs is its triangles, and with the rough shapes those are few. Leaving them out would need the card to know who hides whom (a pass over the depth of the frame before, or the crowd's grid on the card): about half a millisecond to win on the card at a thousand guests, for a new way for guests to pop. Left on the table.
- **The show's moving spots** are about a millisecond of the processor where the camera sees the floor (0.7 to 1.0 ms: the renderer working out what each moving lamp lights, every frame, and the show's own script), 0.2 to 0.5 ms of the card. They are what lights the dark, so they stay; if the show grows, the cheapest step is to move the real lamps every other frame (the cones are drawn apart and can go on moving every frame).
- **The full-screen passes** (the room's own, the laptop's effects', the glow, the tone map) are 1.7 to 2.2 ms of the card at 3440 by 1440 together, none of the processor; see the effects held, below.

#### The budget, proposed (for the user to decide)

On this machine, at the user's 3440 by 1440, a song playing, at the default dimmer, measured as the bench does (no vsync: what a frame costs):

- **The game holds 60 frames a second with 400 guests wherever the player is**: the worst twentieth of frames under 16.7 ms.
- **Of that, the party as it stands today takes at most 12 ms with 400 guests and 14 ms with 1000** (the worst twentieth), which keeps **4.7 ms and 2.7 ms for the lights and effects to come**. On the user's 100 Hz screen (10 ms a frame) the party alone does not fit at 100 today anywhere: 60 is the line this proposes, 100 a later one.
- **The card takes at most 8 ms with 1000 guests at 3440 by 1440** (half a 60th of a second), so that a card half as fast still makes 60 there, and one a third as fast at 1920 by 1080.

`tools/bench.sh --budget 400:12,1000:14` prints a line for each run saying whether its worst twentieth is inside (and by how much): the record above ran with it. Where it stands today, at 1280 by 720: inside at the door (11.9, 12.2), on the floor with 1000 (12.5) and at a star spot with 1000 (13.6); just over on the floor with 400 (14.1), at a star spot with 400 (14.0) and on the stand (13.5, 15.5); over at the laptop (16.6, 17.2), by 4.6 and 3.2 ms. Main was over everywhere by 3 to 15 ms. At 3440 by 1440 with 400 guests it is the same picture: inside at the door (10.75), just over on the floor (12.65) and on the stand (14.17), over at the laptop (15.94); the card at 5.5 to 7.2 ms with 400 and 6.6 to 8.3 with 1000, inside its 8 ms but for the stand with 1000. The budget also says what is free for the lights and effects to come: today about 4 ms at 400 guests under 60 frames a second at the door and on the floor, 1 to 2 on the stand, nearly nothing playing the laptop.

What would bring the stand and the laptop in, measured: the laptop's own big screen, drawn every frame while it is played, is most of the laptop's "drawing" (with every screen off, playing the laptop drops from 15.6 to 12.5 ms in the run that measured it); the instruments' parts that set their transforms and materials every frame though nothing changed (`GearKey`, `GearButton`, `GearKnob`) are about 2.6 ms for the five or six awake on the stand; both are in `src/gear/`, which this package left alone. Drawing a screen only when what it shows has changed, and those parts only when they move, would be the next step, with the music side's agreement.

**A modest machine** (a guess, nothing measured): a processor about two thirds as fast for one thread as this Ryzen 5 5600 (an older four-core: an i5-7400, a Ryzen 3 1200) makes the processor's part about half again as long, 15 to 25 ms at 400 guests here: 40 to 65 frames a second, the stand and the laptop at the bottom of that. A card of a GTX 1650's class (about two fifths of an RTX 3060) at 1920 by 1080 (two fifths of the user's pixels) takes about what this card takes at 3440 by 1440, a little more for the far crowd's triangles: 6 to 11 ms, inside the budget for the card. So on such a machine the processor is the limit, as here, and 1000 guests would be about 40 to 55.

#### Before and after

`tools/bench.sh --calm 3.5 --against main --counts 400,1000 --views door,floor,stand,star,laptop --rounds 2 --song res://songs/house.json`, main at `d3b2e97` (with the level kit), this branch merged with it (`f91e695`), each run waiting for the machine to be quiet (`--calm`), the middle of two rounds, recorded in `docs/bench/crowd.tsv` as "F: the stage rests unseen, fewer near in the dark, far aliens culled and rough". 1280 by 720, so that it lines up with the history:

| View | Guests | Frame, main / F | Worst twentieth (p95), main / F | Process | Drawing | The card |
|---|---|---|---|---|---|---|
| The door | 400 | 14.12 / 10.18 ms | 16.40 / 11.91 | 8.09 / 5.06 | 5.66 / 4.74 | 4.96 / 3.52 |
| The door | 1000 | 14.56 / 10.40 | 17.29 / 12.21 | 8.48 / 5.35 | 5.70 / 4.67 | 5.26 / 3.55 |
| The floor | 400 | 18.03 / 12.22 | 20.31 / 14.09 | 10.01 / 6.30 | 7.56 / 5.49 | 4.62 / 3.06 |
| The floor | 1000 | 16.34 / 10.60 | 18.74 / 12.53 | 9.65 / 5.81 | 6.26 / 4.40 | 5.99 / 3.76 |
| The stand | 400 | 22.96 / 10.76 | 24.89 / 13.50 | 9.05 / 4.85 | 13.47 / 5.56 | 6.89 / 3.75 |
| The stand | 1000 | 23.69 / 12.60 | 25.46 / 15.53 | 9.36 / 5.56 | 13.88 / 6.62 | 8.13 / 4.50 |
| A star spot in the hall | 400 | 16.03 / 12.05 | 18.26 / 13.98 | 9.52 / 6.34 | 6.06 / 5.27 | 5.54 / 3.26 |
| A star spot in the hall | 1000 | 18.10 / 11.41 | 20.30 / 13.62 | 10.66 / 6.21 | 6.97 / 4.79 | 5.60 / 3.76 |
| Playing the laptop | 400 | 25.24 / 14.65 | 27.41 / 16.64 | 9.96 / 5.66 | 14.89 / 8.64 | 5.63 / 4.24 |
| Playing the laptop | 1000 | 25.18 / 15.14 | 27.55 / 17.21 | 9.70 / 5.82 | 15.10 / 8.96 | 8.07 / 5.38 |

The stand went from the slowest view to among the quickest (23 to 11 ms); playing the laptop is now the slowest (15 ms, of it 8.6 ms "drawing": its own big screen drawn every frame, see below). Built near: 34 to 41 against 48 to 58; draw calls 2,170 to 2,790 against 2,560 to 3,440; the far crowd's triangles as the card drew them 0.9 M to 6.3 M (the renderer's own count, which adds up every slot of the far crowd's MultiMeshes, says 6.6 M to 16.7 M: not what was drawn).

At the user's 3440 by 1440, 400 guests, one round against main (after the last merge, the machine quiet), and 1000 guests from the far crowd's bench (this branch alone):

| View | Guests | Frame, main / F | p95, main / F | The card, main / F |
|---|---|---|---|---|
| The door | 400 | 14.31 / 9.15 ms | 16.40 / 10.75 | 6.14 / 5.53 |
| The floor | 400 | 16.98 / 11.01 | 19.11 / 12.65 | 6.72 / 5.96 |
| The stand | 400 | 22.04 / 11.38 | 24.48 / 14.17 | 7.82 / 6.91 |
| Playing the laptop | 400 | 21.98 / 13.73 | 23.96 / 15.94 | 7.85 / 7.17 |
| The door | 1000 | (8.25 on the card before the far crowd's tricks) / 9.41 | — / 11.34 | 6.62 |
| The floor | 1000 | — / 10.45 | — / 11.85 | 6.61 |
| The stand | 1000 | — / 13.20 | — / 15.56 | 8.29 |

The frames are about what they are at 1280 by 720: the processor's, still.

#### The song, the effects, the dimmer

This branch, 400 guests, the floor unless said, one run each, the machine quiet:

- **The song.** Silent, the floor takes 9.58 ms and the stand 9.69; with the house song 10.84 and 10.59: about a millisecond, of it 0.6 ms the crowd's script (dancing harder than in the silence) and the rest the show coming up with the music and the instruments lighting. The audio engine itself renders on Godot's audio thread, not the main one: the house song at five times real time offline (`tools/render.sh`: 6.3 s for 31 s of it, with the machine at a load of 20), about a fifth of one of the twelve threads.
- **The laptop's effects held** (the glitch, the echo and the crush, on foot, at 3440 by 1440, two rounds each): the frame 10.71 ms against 10.73 without; the card 5.95 against 6.90 (while the crush and the glitch fill the picture the room's own pass costs the card less; nothing of them costs more). Not a cost to plan for today.
- **The dimmer.** The darkest club 10.87 ms (34 near, the far crowd in full within 14 m), the default 10.84 (34 near), the house lights 12.37 (57 near: everybody near the camera, all of the far crowd in full) and 11.60 with 1000. The detail comes back at the house lights, and costs about a millisecond and a half there.

#### Clips

`tools/clip.sh --clean --size 1920x1080 --song res://songs/house.json --arg alien-seed=3`, 15 or 16 s each, main (before) and this branch (after), from the same frames: on the packed dance floor (`rave-place=floor`), on the stand's front looking out (`rave-place=stand`), and the run with a cartridge from the studio's shelf through the crowd up to the keys keyboard (the scripted run in `CLAUDE.md`). In `.shots/clips/` of this worktree: `floor-before.mp4`, `floor-after.mp4`, `stand-before.mp4`, `stand-after.mp4`, `run-before.mp4`, `run-after.mp4`, each with its `.sheet.png`; `floor-compare.png` and `run-compare.png` stack the two sheets. The walk is the same frame for frame (the same shoves, the cartridge in at the same moment). What differs: from the floor and the stand a few guests near the camera look somewhere else at a given moment (`stand-7s-crops.png`: one glances at the camera in main and away here), since with fewer built near the gaze's dice fall differently; nothing of the far crowd's look, and nothing of the instruments (the stand's screens go on counting the bars, `screen-two-moments.png`). Alike by SSIM (1 is the same picture): 0.92 on the floor, 0.95 on the stand, 0.95 along the run, all of it guests' heads and eyes in other places. The clips were recorded before the merge with the level kit, which changed nothing in these views (its own pictures differ from before by at most 84 pixels).

#### Tests

New: `tests/test_stage_rest.gd` (what is behind the camera rests, its slot and its solid table go on, it wakes when turned to; seen from across the hall it is run a frame in three and its slot every frame; an instrument beside the player has its screen drawn a frame in three, every frame once played; seen is a ball in the picture). In `tests/test_the_far_crowd.gd`: the count of the near ones is `wanted()` now (`test_only_the_nearest_are_built`), and new, `test_how_many_are_near_follows_the_dimmer` (the darkest has `NEAR_DARK`, the house lights `NEAR_MOST`; the sixteen nearest the player are built in the dark; more come near as the lights come up), `test_full_detail_reaches_further_as_the_lights_come_up` (`full_within()` from 14 m to the whole hall; the ball the card reads), `test_the_far_crowd_is_told_where_the_moving_spots_land`. Changed: `tests/test_glances.gd` starts its game at the house lights (its shares were set on 48 near: in the dark the near ones are nearly all the player's own ring, who look at each other) and its "the stand most of all" asks more than 12 % where it asked 15 %: on package D's floor of rings that share is 0.15 to 0.19 on main too (eight runs side by side: 0.15, 0.16, 0.16, 0.17, 0.18, 0.19, 0.19, 0.19), right on its line. The headless tests cannot run the card: what the card draws was checked by pictures and by the bench's count of what it drew.

#### Decisions the user might overturn

- **Instruments out of sight do nothing at all** (no lights, no screens), and from across the hall they follow the song twenty times a second, with what fades fading slower. A screen beside the player that nobody plays is drawn twenty times a second too.
- **Fewer built near in the dark**: 32 at the darkest, 34 at the default, 48 at the house lights. Guests 3 to 4 m off are danced by the card then: the same dance, but they do not glance at the player or look where the gaze sends them. Fewer still would save more and might start to show (bodies are lent only to built guests, and the player pushes through about 16 of them).
- **Full detail within 14 m in the darkest club, 16.4 m at the default**, further with the lights, everywhere at the house lights; rough beyond, unless in a moving spot's pool. The rough shapes have a half to a third of the sides.
- **Nothing was taken from the show, the full-screen passes, the eyes or what is worn**: they cost little where the time was, and they are what the dark is for.
- **To tune by feel in desk mode** (`--tune`, `Tunables`): `[NearAndFar] NEAR_DARK` (how many built near in the darkest club), `[FarCrowd] FULL_DARK` (where full detail ends in the darkest club), `[StageRest] FULL_WITHIN`, `SLOW_EVERY`, `SCREEN_EVERY` (how far an instrument is run every frame, and a frame in how many from further off or for a screen nobody plays). Each is read where it is used, every frame or look, so a change shows at once; none needs the crowd made again.

#### What nobody has verified

Nobody has played it. From clips and pictures only: whether an instrument at the edge of the picture, woken as the camera turns, shows its old lights for a frame or two in a way anybody notices; whether the stage from across the hall, lit twenty times a second, looks less alive in motion (the clips show the stage only from the stand and along the run); how it all is with the vsync the user plays with at 100 Hz (the bench runs without vsync, as fast as it goes); and the user's own frame rate with a big party: what made it drop to 20 is not known (how many guests, where, and the agents' work on the machine at the time). The rough shapes were compared by pictures at 3440 by 1440 only from the floor and down the hall; the card's culling was not looked at from every angle (a guest at the picture's edge is inside its ball's margin). On a weaker card nothing was measured: the guesses in the budget are guesses.

#### Edits outside the crowd and the room

`src/main.gd` (makes the stage rest, wakes an instrument as it is focused, hands the rest only the gear a level has), `src/creature/creature_parts.gd` (the rough meshes, and the mesh builders taking how many sides), `tools/bench.sh` (views `star` and `laptop`, `--song`, `--fx`, `--lights`, `--size`, `--gpu`, `--off`, `--each-off`, `--budget`, `--calm`, the far crowd's numbers, the header written again when the columns change), `tools/shot.sh` (`--godot`, a flag for Godot itself), `dev/rave.gd` and the new `dev/rave_bench.gd` (the bench's measuring moved there, and `rave-off`), the tests above, `docs/bench/crowd.tsv`, `CLAUDE.md`, `docs/roadmap.md`. Nothing under `src/gear/`, `src/music/`, `src/studio/` or `audio/` was changed: the instruments are rested from outside, by their process mode.

## Being talked through (not to be built unasked)

- **The groove meter: parked for a session of its own** (2026-11-28). Everything said about it, the sketches, costs and open questions are in `docs/groove-meter.md`. The user: "this is VERY CORE and I prefer to think it deeply and play with the aliens, the wackines, the dancing, and have fun looking at them and working in the fun of just being there, the core meter and other core gameplay mechanics come later". Not part of this iteration.

- **A basic groove meter** (the user, 2026-11-28, deferring the crowd's reactions to the music): "later I want to focus on things like the party groove meter or whatever we call it, where aliens in the party like certain things, and if you do them the meter goes up, so some aliens love 4 on the floor, some just love kick drums so if you make a 16th bar of all kicks they would go crazy, some like syncopated bass lines, whatever, and other things is liked by everybody, like small variation on a lead, fx, section changes, etc. Maybe it's a good idea to build a VERY basic approach to this that we can expand later with a lot of things and right now is good enough to handle basic things, and maybe that would help to this point to make more realistic reaction to the music too, and help with all this points." This is "Reading the room" in `docs/vision.md` (2026-11-26) coming back.
- **More wacky dances** (the user, 2026-11-28): "i like how they dance, but i would love more wacky dances or more variation on the dance moves, i never said i want it like it is forever, i just said it was funny as is for a first iteration." Related: the arms that never go out to the sides (`Dance._learn_sides`, `docs/specs/07-night-work.md`, N2).

## Deferred on the user's word (2026-11-28)

From the lead's list, to come back through the groove meter: a wave from the stage at a change (a section, a cartridge landing, a side switch), a surge when something new comes in, the silent start looking like waiting. Also deferred: drifters (guests leaving their spot and walking about).
