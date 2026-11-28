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

- [ ] A glance at the player is a quick snap (Big Walk), held about 0.3 to 1 s, then the eyes go elsewhere; a cooldown per alien (tens of seconds) before it may glance again. More likely when the player is in front of it, close, or moving fast; a bump (being pushed aside, a flinch) gives a longer look, 1 to 2 s, then away. The numbers are the agent's first guess, at the top of the class, for the user to tune.
- [ ] Where the eyes are otherwise, chosen on a timer: the stand (for those facing it), the guests beside it (from the crowd's grid: the nearest one to three; after package B these are its ring), now and then the lights overhead. Friends held 2 to 5 s; the creature's own random wander stays on top.
- [ ] The lobby's guests look at the others in their ring, not at the player.
- [ ] Near aliens only; far aliens are unchanged (they never looked at the player).
- [ ] A count: how many heads are on the player at once walking through the packed front, before and after (`rave-trace` or a test), written here.
- [ ] `tests/test_the_aliens.gd`'s looking test changed to the new rule (a glance comes, and ends), and a test that no guest stares: near the player for ten seconds, nobody watches them more than a small share of the time.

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

- [ ] Many more moves for the body, the arms, the head and the accents, from real club dancing (researched) and from what an alien body can do that a person's cannot. Each written in both `Dance` and `far_crowd.glsl`.
- [ ] How good a dancer is, as data in the style: plain dancers repeat one simple move; good dancers have more moves, bigger and tighter on the beat, and switch between them every few bars. The share of each is the agent's first guess, in `DanceRanges`, for the user to tune.
- [ ] The arms go out to their own sides (`Dance._learn_sides`, the slip found in N2), in both copies.
- [ ] Near and far dance the same: checked at the line between them.
- [ ] The fingerprints in `tests/data/kit_seeds.txt` recorded again on purpose (every seed dances differently now), and the lab's `DanceParams` taught every new parameter.
- [ ] The cost of the bigger dance on the card and on the processor, measured.

## Being talked through (not to be built unasked)

- **The groove meter: parked for a session of its own** (2026-11-28). Everything said about it, the sketches, costs and open questions are in `docs/groove-meter.md`. The user: "this is VERY CORE and I prefer to think it deeply and play with the aliens, the wackines, the dancing, and have fun looking at them and working in the fun of just being there, the core meter and other core gameplay mechanics come later". Not part of this iteration.

- **A basic groove meter** (the user, 2026-11-28, deferring the crowd's reactions to the music): "later I want to focus on things like the party groove meter or whatever we call it, where aliens in the party like certain things, and if you do them the meter goes up, so some aliens love 4 on the floor, some just love kick drums so if you make a 16th bar of all kicks they would go crazy, some like syncopated bass lines, whatever, and other things is liked by everybody, like small variation on a lead, fx, section changes, etc. Maybe it's a good idea to build a VERY basic approach to this that we can expand later with a lot of things and right now is good enough to handle basic things, and maybe that would help to this point to make more realistic reaction to the music too, and help with all this points." This is "Reading the room" in `docs/vision.md` (2026-11-26) coming back.
- **More wacky dances** (the user, 2026-11-28): "i like how they dance, but i would love more wacky dances or more variation on the dance moves, i never said i want it like it is forever, i just said it was funny as is for a first iteration." Related: the arms that never go out to the sides (`Dance._learn_sides`, `docs/specs/07-night-work.md`, N2).

## Deferred on the user's word (2026-11-28)

From the lead's list, to come back through the groove meter: a wave from the stage at a change (a section, a cartridge landing, a side switch), a surge when something new comes in, the silent start looking like waiting. Also deferred: drifters (guests leaving their spot and walking about).
