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
- What changes for near aliens and not far ones must not show at the line between them. A change to how aliens dance or look is made in both `Dance` and `shaders/far_crowd.glsl` (see CLAUDE.md); a change to where they stand or face is data and costs nothing on the card.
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

## Being talked through (not to be built unasked)

- **The groove meter: parked for a session of its own** (2026-11-28). Everything said about it, the sketches, costs and open questions are in `docs/groove-meter.md`. The user: "this is VERY CORE and I prefer to think it deeply and play with the aliens, the wackines, the dancing, and have fun looking at them and working in the fun of just being there, the core meter and other core gameplay mechanics come later". Not part of this iteration.

- **A basic groove meter** (the user, 2026-11-28, deferring the crowd's reactions to the music): "later I want to focus on things like the party groove meter or whatever we call it, where aliens in the party like certain things, and if you do them the meter goes up, so some aliens love 4 on the floor, some just love kick drums so if you make a 16th bar of all kicks they would go crazy, some like syncopated bass lines, whatever, and other things is liked by everybody, like small variation on a lead, fx, section changes, etc. Maybe it's a good idea to build a VERY basic approach to this that we can expand later with a lot of things and right now is good enough to handle basic things, and maybe that would help to this point to make more realistic reaction to the music too, and help with all this points." This is "Reading the room" in `docs/vision.md` (2026-11-26) coming back.
- **More wacky dances** (the user, 2026-11-28): "i like how they dance, but i would love more wacky dances or more variation on the dance moves, i never said i want it like it is forever, i just said it was funny as is for a first iteration." Related: the arms that never go out to the sides (`Dance._learn_sides`, `docs/specs/07-night-work.md`, N2).

## Deferred on the user's word (2026-11-28)

From the lead's list, to come back through the groove meter: a wave from the stage at a change (a section, a cartridge landing, a side switch), a surge when something new comes in, the silent start looking like waiting. Also deferred: drifters (guests leaving their spot and walking about).
