# The groove meter: being thought through

**Status (2026-11-28): parked, on the user's word. Not to be built until they say.** The user: "let's save all this conversation, ideas, research etc into a separate file so I can spawn a new agent later and work in this, this is VERY CORE and I prefer to think it deeply and play with the aliens, the wackines, the dancing, and have fun looking at them and working in the fun of just being there, the core meter and other core gameplay mechanics come later".

This file is the starting point for that later session: what the user has said (quoted, dated), how the conversation of 2026-11-28 went, where the design was left, what it would cost and where it would sit in the code, the crowd's reactions that wait for it, and the open questions. The research behind it is in `docs/reference/club-crowds.md`. "Groove meter" is a working name ("the party groove meter or whatever we call it").

## What the user has said

- **2026-11-26, "Reading the room"** (in full in `docs/vision.md`, under "The world and its characters"): the game cannot judge taste, but it can tell whether something is music at all, and who in the crowd it suits. A narrow, obvious floor for "is this music" (a pulse, bars that echo each other, a consistent set of pitches, no absurd extremes); only clear noise makes aliens bored or disgusted. "Booing something creative is far worse than cheering something mediocre." Above the floor, preferences, not quality: each alien has tastes (heavy kick, sparse and slow, busy hats, weird stuff); the venue decides the mix. The crowd also reacts to moves (drops, builds, the kick coming back). You learn to recognise what certain aliens want; some levels have several floors and aliens drift to the one playing their style. How to build it: "force certain aliens to have taste and see how the meter goes depending on the crowd and the music, try to break it, try to make something awful and get a false positive... actual manual testing and a lot of automated tests... fast unit tests, recipes of songs and cool sounding stuff and meter value checking."
- **2026-11-27**, on what happens along the run and the party meter: "This would be a separate session with a lot of design and brainstorm it's a extremely core feature that requires iteration and taste play testing". And, in the simple core loop, under "not now": the crowd reacting to it ("the whole crow go crazy with your new bass ... that's not part of the scope now of course").
- **2026-11-28**, deferring the crowd's reactions to the music (a wave from the stage, a surge when something comes in, the silent start looking like waiting) to the meter: "later I want to focus on things like the party groove meter or whatever we call it, where aliens in the party like certain things, and if you do them the meter goes up, so some aliens love 4 on the floor, some just love kick drums so if you make a 16th bar of all kicks they would go crazy, some like syncopated bass lines, whatever, and other things is liked by everybody, like small variation on a lead, fx, section changes, etc. Maybe it's a good idea to build a VERY basic approach to this that we can expand later with a lot of things and right now is good enough to handle basic things, and maybe that would help to this point to make more realistic reaction to the music too, and help with all this points."
- **2026-11-28**, on boredom: "Definetely yes, the groove meter should decrease when nothing changes for a while, that's what makes the friction of always having to change what's being played so people is not bored, and you having to do stuff around the party (not in this scope)".
- **2026-11-28**, on what they want to see: "a basic UI for me would be enough basically to debug while playtesting plkus a full detailed debug panel i can use to actually debug what's going on besides a few numbers in the UI always visibgle you know?"
- **2026-11-28**, on growing it: "how easy/hard and how expensive/non-expensive it is to expand it, start with some simple alien preferences: 4 on the floor, busy hats, whatever and eventually while the game grows have hundreds of different preferences on the aprty".
- **2026-11-28**, on the first version: "i want to keep it very simple for this iteration, easy to implement and test, easy to see if it's working as expected, and easy to grow later to more complex stuff".
- **2026-11-28**, the worry that shaped the last sketch: "hmm but I don't want that just because we have a few tastes, we can't make music of different genres or experiment without the party becoming stale and the crowd bored.. how are we solving that exactly?"

- **2026-11-28, later, on what the meter is for** (thinking aloud about running the party as the loop: music, star spots, lights, confetti, later the bar and the bathroom; in full in `docs/vision.md`, "Running the party as the loop"): "Agree, music has to be the core, all other accessories, and it should give you time to breathe in between, after you make a sick loop, you can chill in the stage, in the VIP, go to the floor and dance with the aliens, they love you if you are doing a good job, dance around you, they cheer, if the meter is low then not. But you can't chill forever, because things needs to be done all around the place. Then other game modes would let you just make music and have fun only with that, other only composing, other a full madness of a place, maybe even co-op etc". So a high meter is also how the guests treat the player (they dance round them, cheer), and its slow fall is what ends the breathing time.

## How the conversation went (2026-11-28)

1. The lead brought easy wins for a livelier crowd. Three of them were the crowd reacting to the music: a wave from the stage at a change, a surge when something new comes in, the silent start looking like waiting. The user deferred all three to a meter, quoted above.
2. The lead's first sketch (ears that read the song once a bar, tastes, a mood per taste, the crowd dancing by its mood) was not clear: "not sure aboiut the meter sketch yuo propose i don't even understand the full idea or the core of it or what we would build".
3. Explained again from the core (below, "The core in one line"), with a story of two minutes of play.
4. The user asked how it grows to hundreds of preferences, and at what cost: answered with the two layers, facts and tastes (below).
5. The user asked for the simplest clean first version: the lead proposed five facts, four tastes and a mood of liking plus freshness ("A first version, superseded", below).
6. The user saw the problem with it: a few tastes would punish genres. The lead redesigned it: most of the mood blind to genre, and tastes in opposite pairs ("Where the design was left", below).
7. The user parked it for a session of its own.

## The core in one line

The crowd has a mood: you raise it by playing what they like and by changing things, and it sinks when you leave the music alone. The meter is that mood as a number, and the aliens show it by how hard they dance.

Three rules make it move: everybody likes change (a section starting, an effect, a part coming in, a small variation on the lead); some like particular things (their taste); sameness sinks it (nothing changed for a while, the mood slowly drains).

Two minutes of play, as told to the user: silent start, the meter low, the crowd waiting. Plug in a four-on-the-floor kick: something new came in, everyone gets a bump, the fans of a straight beat go for it. Add an off-beat bass: another bump, the bass fans join in. Leave it two minutes: it sinks bit by bit, the dancing gets lazier. Switch sides with a glitch into it: a big bump, everyone back up. Sixteen kicks in a bar: the kick fans go wild, the rest don't care either way.

The game knows this by reading the song's notes (where the kicks fall, where the bass notes sit, what changed since the last bar), not by listening to the sound.

## Where the design was left (the last sketch, not agreed)

**The mood of each alien is three parts, 0 to 100:**

- **Freshness, half of it.** A change pushes it up (a small change a little, a big one a lot); it drains over about a minute when nothing changes. Blind to genre.
- **There is a groove, a quarter.** Something with a steady pulse is playing, in any genre.
- **Its taste, a quarter.** The only part that depends on what kind of music it is.

So a song nobody's taste matches but which keeps changing sits around 75; a perfect match for everyone that never changes sinks to about 50. The friction comes from sameness, never from the genre. Silence is 0. The meter is the crowd's average mood.

**Tastes come in opposite pairs**, so that whatever is played, one side of each pair likes it. The first version would have two pairs:

| Pair | One side | The other side |
|---|---|---|
| How busy | busy fans: lots of hits | chill fans: space, few hits |
| How straight | straight fans: on the beat, four on the floor | off-beat fans: swing, syncopation, lazy |

Roughly: techno pleases busy and straight; house busy-ish and straight; drum and bass busy and off-beat; lo-fi, boom bap and dub chill and off-beat. Every genre pleases a different half, so the average stays about the same and the meter cannot rank genres. Switching genre is a big change: everyone gets a bump and the half really dancing swaps over. The all-kicks bar still works: the busy fans go crazy, the chill fans shrug.

**The ears: four facts, once a bar,** from the notes of what is heard (the side that plays, mutes left out): how busy the bar is; how straight it is; whether a groove is playing at all; what changed (each change small, such as one track's notes changing, a variation on the lead; or big: a section starting, a side switch, an effect, a part coming in or dropping out).

**What the user sees:** always on screen, a small box with the meter as a number and a bar, and the last thing that moved it ("+ bass came in", "draining: nothing new for 40 s"). On a key, the full debug panel: every fact heard this bar, each taste's parts and mood with a graph of the last few minutes, a log of every reason the meter moved, how many aliens of each taste.

**Testing:** the heart of it is plain arithmetic, facts in and moods out, so tests feed it a minute of bars in a blink without playing anything ("four on the floor, then nothing new for 32 bars: the mood drains to half"). The ears are tested on songs built in code (sixteen kicks gives the busiest bar; an empty song gives zeros). The user's November plan of song recipes with expected meter values fits here.

**The order proposed:** D1, the meter and its two screens, changing nothing on the floor (the user watches the numbers react as they play and checks they move as expected); D2, after the dances (iteration 9's package C) land, the crowd shows it: each alien dances as hard as its taste's mood says, then the wave from the stage, the surge and the waiting.

**How it grows without breaking this:** more pairs, always as opposites (heavy low end against light, fast against slow, dark against bright, simple against wild); venues choosing their mix (a lo-fi café mostly chill fans, a warehouse mostly busy ones: there genre matters, on purpose and per place); more things everybody likes (a variation on a lead, an effect, a section change), into freshness first; real dislikes last and with care, by the user's rule from November.

## A first version, superseded

Kept because the reason it was replaced matters. Five facts (four on the floor, how many kicks, busy hats, off-beat bass, what changed) and four tastes (four-on-the-floor lover, kick head, hat lover, bass groover), each alien one taste; mood = liking (how much of its thing the music has) plus freshness, half each. The user's objection: with tastes like those, a lo-fi or dub song leaves three of the four cold, so the meter quietly says "make house", and experimenting with genres makes the party stale. Hence the genre-blind half and the opposite pairs.

## Growing to hundreds of preferences, and what it costs

Answered for the user, 2026-11-28. The design that keeps growth cheap has two layers:

1. **Facts, what the ears hear:** small functions that read the song's notes and knobs once a bar and answer one question each (four on the floor? how busy are the hats? is the bass off the beat? did the lead change since the last bar? is the bass filter squelchy?). A new fact is one function and a test.
2. **Tastes, what an alien likes:** a line of data, not code, weighing facts ("loves four on the floor, likes busy hats a bit, gets bored fast"). A new taste is a line in a file, the way cosmetics items and dance ranges are made.

A few dozen facts combine into hundreds of tastes. Costs:

- Facts are worked out once a bar (every two seconds at 120 BPM) for the whole song, not per alien: reading the notes is tiny work; a hundred facts is nothing.
- Moods are worked out once a bar too: even a thousand aliens each with its own mix of thirty facts is about 30,000 multiplications every two seconds, a millisecond or two, which can be spread over frames if it shows.
- The far crowd on the graphics card: each alien carries the number of its taste (the far aliens' data has free room: `FarAlien` rows 26 and 27); the moods go to the card once a bar as a short list (a small buffer, since the per-frame push constant has only six free floats), and each alien looks up its own.

So a thousand aliens with hundreds of tastes costs about what six would. Nothing is done per alien per frame that is not done today. What is hard is not the machine: ears for subtle things ("loves a good chord change", "loves tension before a drop") are harder to read from notes than "four on the floor" but doable; tuning hundreds of tastes needs the debug panel and the song-recipe tests; and tastes mean nothing if the player cannot tell who likes what (how aliens show their taste is design work of its own; the November note: "you learn to recognise what certain aliens want").

## Where it would sit in the code (as of 2026-11-28; iteration 9 is changing the crowd)

- Read in the code on 2026-11-28: nothing in `src/crowd/` or `src/room/` listens to a `Music` signal. The dancing follows `DanceClock.energy` (`src/crowd/dance_clock.gd`): each ear (kick, snare, hat, bass, keys, lead) counts its hits over about four beats, weighted kick 0.35, snare 0.2, hat 0.2, bass 0.25, keys 0.1, lead 0.1; the square root of the sum, settled over 0.8 s, then eased at 2.2 a second up and 1.6 down; 0 when stopped. Every dance, near and far, scales by it.
- `DanceClock` keeps `_quiet[ear]`: crossing from six beats or more back to 0 is "a part came in", a detector half built.
- Signals and values in `Music` the crowd does not use: `section_started`, `side_switched`, `handed_over`, `stage_changed`, `song_loaded`, `song_changed`, `chords_changed`, `part_changed`, `step_started`, `song_ended`; `step`, `bar`, `bar_count`, `beat_phase`, `entry`, `section_bar`, `song_bar`, `section_name()`, `section_bars()`, `song_seconds()`, `fill_held()`, `chord()`, `voices()`, `track_level`, `track_loudness` (the unheard side), `stage_meter`, `side_heard()`, `switch_waiting()`, and the laptop's effects through `deck()` (`DanceClock` reads only the freeze, the rewind and the spin).
- The far crowd: per frame a push constant of 32 floats, six free (v[11], v[27..31]); per alien 28 rows of static data (rows 26 and 27 free) and three of dynamic (`mood.w`, `lift.y`, `lift.z` free). A change to how aliens dance is made in both `Dance` and `shaders/far_crowd.glsl`.
- The world reads `Music` and never changes it: the meter reads the song, it never touches music making (`src/music/`, `src/gear/`, `src/studio/`, `audio/`).
- The silent start: the empty song counts as playing (`Music.playing` true, energy 0), so the floor stands still until the first cartridge (`Alien._idle` never runs).

## What the crowd could do with it (deferred, 2026-11-28)

From the lead's list of easy wins, deferred by the user to come back through the meter:

- **A wave from the stage**: on a section start, a side switch or a cartridge landing, heads turn to the stand and hands go up in a wave rolling back from the stand at about 12 m a second (the speed of a stadium wave); the front bounces together for a bar or two, then everyone drifts back into their own timing (after a drop people bounce more and in better sync, then drift apart). Both copies of the dance; three numbers a frame for the whole crowd.
- **A surge when something new comes in**: the floor dances harder for a few bars, then settles. `DanceClock` only; the far crowd gets it free. (Care: energy above 1 makes the dance's shortest move faster than intended and opens jumps.)
- **Waiting for the music**: before the first cartridge, guests shift their weight, look around, turn to friends; after a long silence a few nod off and jolt awake when the music starts (Big Walk's sleeping). Not the lobby's chatting (L3, deferred).
- **Drifters** (deferred on their own): a few guests at a time leave their spot, walk somewhere and come back or settle elsewhere; with a meter, more leave when the music is thin or stale and the front fills when it is strong ("fullness as the verdict", from DJs reading their floors). Only built aliens can walk today.
- The packed front going hardest, kick fans going crazy on an all-kicks bar, the crowd singing along: the crowd as the score made visible (Rock Band), but never booing what is creative.

## Open questions

- What counts as a change, small or big, and how much each pushes; how fast freshness drains; whether a change undone (a cartridge out and back in) counts.
- The "is this music at all" floor from November: in the first version, or later?
- Dislikes: when, and how gently.
- Per taste or per alien: one mood per taste (simple) or each alien its own mix (later, still cheap).
- How the crowd shows the meter first: dancing harder and softer only, or the moments (wave, surge, waiting) too.
- Who sees the meter: only the user while playtesting (the box and the panel), or players one day, and how.
- How tastes become readable on an alien; venues and their mixes; several floors with aliens drifting to the one playing their style.
- How it meets what happens along the run, and the rest of the core gameplay, which come later.
