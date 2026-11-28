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

A quick pass on 2026-11-28 (club ethnography, crowd and gaze studies, a few games). Sources and the full notes are in the lead's research report; what bears on this iteration:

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

- [ ] The packed front (`plan.floor_area`) faces the stand, most within a small angle; whether its back rows loosen into pairs is the agent's call, to report.
- [ ] The looser hall's dancers stand mostly in groups of 2 to 4 (singles among them), each ring facing its middle, kept clear of the other spots and of everything `keep_clear` keeps. A second array beside `plan.gathered` (which means "a lobby guest" and must keep meaning that).
- [ ] Friends share their groove's timing (its beats and lateness, copied after `DanceStyle.random`, so the style's own dice are unchanged); each keeps its own arms, head and accent.
- [ ] Far aliens face the same way as near ones (the facing is data): checked at the line between them.
- [ ] The lobby is untouched.
- [ ] Every seed's room changes: the scripted run with `alien-seed=3` in CLAUDE.md and `test_the_playground.gd`'s walks are retraced, the layout tests updated.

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

COST_TABLE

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

#### Edits outside package C's files

- `dev/lineup.gd`: `lineup-move` (every alien of the line-up dances chosen moves), for frame sheets of one move.
- `tests/test_alien_kit.gd`: a way to record the dances' fingerprints again (`RECORD_DANCES=1`), the bodies' still checked.
- `tests/test_the_aliens.gd`: the dance tests know the two bags and the figures; `_bouncer` is a good dancer of one move.
- `CLAUDE.md`: the crowd's line, `lineup-move`, and three gotchas (figures and skill, recording the fingerprints, the card's layout and the test of it). `docs/specs/04-characters.md`: "How to add a move" brought up to date, and a pointer here from its dance table. `docs/roadmap.md`: one status line.

## Being talked through (not to be built unasked)

- **The groove meter, what the user has said about it so far** (2026-11-28):
  - It goes down when nothing changes: "Definetely yes, the groove meter should decrease when nothing changes for a while, that's what makes the friction of always having to change what's being played so people is not bored, and you having to do stuff around the party (not in this scope)".
  - What they want to see while playtesting: "a basic UI for me would be enough basically to debug while playtesting plkus a full detailed debug panel i can use to actually debug what's going on besides a few numbers in the UI always visibgle you know?"
  - The lead's first sketch (ears that read the song once a bar, tastes, a mood per taste) was not clear to the user: "i don't even understand the full idea or the core of it or what we would build". Being explained again.

- **A basic groove meter** (the user, 2026-11-28, deferring the crowd's reactions to the music): "later I want to focus on things like the party groove meter or whatever we call it, where aliens in the party like certain things, and if you do them the meter goes up, so some aliens love 4 on the floor, some just love kick drums so if you make a 16th bar of all kicks they would go crazy, some like syncopated bass lines, whatever, and other things is liked by everybody, like small variation on a lead, fx, section changes, etc. Maybe it's a good idea to build a VERY basic approach to this that we can expand later with a lot of things and right now is good enough to handle basic things, and maybe that would help to this point to make more realistic reaction to the music too, and help with all this points." This is "Reading the room" in `docs/vision.md` (2026-11-26) coming back.
- **More wacky dances** (the user, 2026-11-28): "i like how they dance, but i would love more wacky dances or more variation on the dance moves, i never said i want it like it is forever, i just said it was funny as is for a first iteration." Related: the arms that never go out to the sides (`Dance._learn_sides`, `docs/specs/07-night-work.md`, N2).

## Deferred on the user's word (2026-11-28)

From the lead's list, to come back through the groove meter: a wave from the stage at a change (a section, a cartridge landing, a side switch), a surge when something new comes in, the silent start looking like waiting. Also deferred: drifters (guests leaving their spot and walking about).
