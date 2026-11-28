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

- [ ] Many more moves for the body, the arms, the head and the accents, from real club dancing (researched) and from what an alien body can do that a person's cannot. Each written in both `Dance` and `far_crowd.glsl`.
- [ ] How good a dancer is, as data in the style: plain dancers repeat one simple move; good dancers have more moves, bigger and tighter on the beat, and switch between them every few bars. The share of each is the agent's first guess, in `DanceRanges`, for the user to tune.
- [ ] The arms go out to their own sides (`Dance._learn_sides`, the slip found in N2), in both copies.
- [ ] Near and far dance the same: checked at the line between them.
- [ ] The fingerprints in `tests/data/kit_seeds.txt` recorded again on purpose (every seed dances differently now), and the lab's `DanceParams` taught every new parameter.
- [ ] The cost of the bigger dance on the card and on the processor, measured.

## Being talked through (not to be built unasked)

- **The groove meter, what the user has said about it so far** (2026-11-28):
  - It goes down when nothing changes: "Definetely yes, the groove meter should decrease when nothing changes for a while, that's what makes the friction of always having to change what's being played so people is not bored, and you having to do stuff around the party (not in this scope)".
  - What they want to see while playtesting: "a basic UI for me would be enough basically to debug while playtesting plkus a full detailed debug panel i can use to actually debug what's going on besides a few numbers in the UI always visibgle you know?"
  - The lead's first sketch (ears that read the song once a bar, tastes, a mood per taste) was not clear to the user: "i don't even understand the full idea or the core of it or what we would build". Being explained again.

- **A basic groove meter** (the user, 2026-11-28, deferring the crowd's reactions to the music): "later I want to focus on things like the party groove meter or whatever we call it, where aliens in the party like certain things, and if you do them the meter goes up, so some aliens love 4 on the floor, some just love kick drums so if you make a 16th bar of all kicks they would go crazy, some like syncopated bass lines, whatever, and other things is liked by everybody, like small variation on a lead, fx, section changes, etc. Maybe it's a good idea to build a VERY basic approach to this that we can expand later with a lot of things and right now is good enough to handle basic things, and maybe that would help to this point to make more realistic reaction to the music too, and help with all this points." This is "Reading the room" in `docs/vision.md` (2026-11-26) coming back.
- **More wacky dances** (the user, 2026-11-28): "i like how they dance, but i would love more wacky dances or more variation on the dance moves, i never said i want it like it is forever, i just said it was funny as is for a first iteration." Related: the arms that never go out to the sides (`Dance._learn_sides`, `docs/specs/07-night-work.md`, N2).

## Deferred on the user's word (2026-11-28)

From the lead's list, to come back through the groove meter: a wave from the stage at a change (a section, a cartridge landing, a side switch), a surge when something new comes in, the silent start looking like waiting. Also deferred: drifters (guests leaving their spot and walking about).
