# Iteration 7: song structure, and full songs

Started 2026-11-27 on the user's word, while they do their first deep playtest of the game.

## What the user said

> "Make the song structure build setup, where you can arrange, tracks and build full complex songs, either from simple rearrange of existing patterns into a song of 2 mins by muting and adding effects every few bars or by actually making 4 or 5 distinctive song sections with different chord progressions, leads, build up, etc."

> "Then extend each song in the list using the factory project, in my next playthrough all songs should be 2 min up to 6 or 8 minutes as a real song with real song structure"

> "That's insanely powerful already with the patterns we can build, just this tiny addition makes actual songs possible and not just 4 bar loops, this will feel like a party for real"

Before this, on where arranging lives: "Making songs just with instruments and arranging in the laptop feels way more fun and natural in this stage" (`docs/vision.md`). Every genre agent of the song factory hit the same wall: "nothing changes over time in a loop, four bars at most and no sections" (`factory/categories/*/walls.md`).

## The goal, and the test

In the user's next playthrough every song in the list (but Empty and Starter) is a real song of 2 to 8 minutes with a real structure, and they can make one themselves: by rearranging a loop's patterns into a two-minute song with mutes and effects every few bars, or by making four or five distinct sections with their own chords, leads and build-ups.

## Decisions (the user may overturn any)

1. **A song is sections played in order.** A section has a name (INTRO, VERSE, BUILD, DROP, BREAK, OUTRO, or the player's), a length in bars (its patterns, up to four bars, repeat over it), its own patterns for every track, its own chord progression, mutes per track per bar, and changes over time: the laptop's effects and any knob, set or swept at bar and beat positions (a filter opening over eight bars, an echo throw on the last beat, the kick out for a bar). An arrangement can repeat a section.
2. **Two ways to make one, both on the studio's laptop** (an ARRANGE page beside the progression): **from a loop**, one press turns the loop into a full song in a genre's structure made of mutes and effects only (intro with the drums alone, a build that filters up, the drop, a break, the drop again, an outro), which the player then changes; and **by hand**: new sections (a copy of one, or empty), their order, lengths, mutes and effects, each section's chords on the progression page.
3. **The instruments edit the section they are on**: the one playing, or the one chosen on the laptop while stopped. What is changed is kept in that section.
4. **At the party, a song plays through its structure.** The party's laptop shows where the song is (the section, the bar of how many) and can jump to a section (performing). When a song ends the party goes on to the next song of the list, like a DJ set; in the studio a song goes round from the top.
5. **Old songs still load**, as one section that goes round.
6. **Every song in the picker but Empty and Starter becomes a full song**, made by the song factory by pressing the instruments and the laptop, with the structure its category's knowledge says. The loop versions are kept in the songs' folders.
7. **Cartridges are the core mechanic** (the user's playtest the same day, `docs/vision.md`): a cartridge plugged into an instrument while a full song plays takes that instrument's tracks over and keeps them across section changes, the arrangement playing underneath and the cartridge riding on top, until it is pulled out or another goes in; then the track goes back to the arrangement. The rack stays set aside. The rack's sections and the renderer's songs of sections (`tests/data/sections.json`) are prior art to reuse, not to extend.

## For every package

- Read `CLAUDE.md`, `docs/vision.md`, this file, and the "As built" sections it names. The studio's instruments are in `docs/specs/08-easy-instruments.md`; the song list and sharing between rooms in its "As built by package I"; the factory in `docs/song-factory.md`.
- Standing rules: never play sound; never open a visible window or pass `--visible`; never run `tools/play.sh`, `tools/lab.sh` or `tools/launch.py` (only `--print` and `--self-test`); leave `.claude/worktrees/` alone apart from your own; all art is code; no GPL code; never write into `~/.local/share/godot/app_userdata/f-project/`; do not touch the party room's look or lighting.
- **The user is playtesting on this machine**: keep the load modest. One hidden game at a time; the full check at the end as `TEST_JOBS=4 tools/check.sh`. Wait for a background check by running it in the background, never with a `pgrep -f` loop (see the gotcha).
- Physical first; funny and alive beats correct; look at your own screenshots critically; render what you make and read the pictures (you cannot hear).
- **Done means**: tests through the real game; the check passing (paste its tail); screenshots in the scratchpad folder named in your brief; this file's boxes ticked and an "As built by package X" section; `CLAUDE.md` updated in small edits; one Status entry in `docs/roadmap.md`; committed on your branch.
- **Report back**: how it works and its controls; every decision the user might overturn; each edit outside your territory; what you could not verify; screenshot paths; the tail of the check.

## Packages

Order: A and F0 start at once. B starts when A is merged; C when A and iteration 8's L1 are merged. F starts when B is merged.

### A. Songs of sections: the model and the engine

Territory: `src/music/` (the song as sections, `Music`'s interface), the engine under `audio/` if playback needs it, the song file format, `tools/render.sh` for whole songs, tests.

- [ ] The song as sections and an arrangement (decision 1), saved in the song file and read back; old songs load as one section.
- [ ] Playing it: each section's patterns, progression and mutes from its first bar, exact to the sample at every boundary, and the changes over time (effects, knobs, mutes per bar) where they are written, in the engine wherever exactness matters. The arrangement goes round or ends (decision 4) as `Music` is told. Decide between handing sections over (as the rack does) and patterns switched inside the engine; measure, and report why.
- [ ] `Music` publishes where the song is (the section, its name and index, the bar in the section and in the song, the song's length in bars and time) and can jump to a section on the next bar line, or at once.
- [ ] Editing: the instruments' edits go to the section they are on (decision 3) through `Music`, with nothing lost when a section ends.
- [ ] `tools/render.sh` renders a whole song, start to end, and prints its sections with their times.
- [ ] Both rooms keep working (package I's sharing: a shared song plays in both; the studio going its own way).

### B. Arranging on the studio's laptop

Starts when A is merged. Territory: the studio laptop (`src/gear/laptop/studio_laptop*.gd` and what it needs), its tests.

- [ ] An ARRANGE page on the studio's laptop: the sections as blocks along the song (name, length, colour by name), the one playing lit, the one chosen for editing marked; add (a copy or empty), remove, move, lengthen, rename from a short list or typed, repeat.
- [ ] For the chosen section: mutes per track per bar (a grid to tap), and changes over time: a laptop effect or a knob set or swept over bars (a short list of the useful ones first: the filter, the echo throw, the gate, a riser), drawn on the same grid.
- [ ] **From a loop**: a button that turns the song's loop into a full song in a structure for its genre (decision 2), made of mutes and effects only, about two minutes, then changed by hand.
- [ ] The progression page edits the chosen section's chords.

### C. The stage: a mixer with two racks, and eight instruments (replaces "full songs at the party")

Rewritten 2026-11-27 from the user's playtest and answers (`docs/vision.md`, the entries under "Cartridges carried and plugged in live are the core mechanic"). Starts when A is merged and iteration 8's L1 (the playground's layout, with the stand's places for the mixer and eight instruments) is merged. Territory: the mixer (a new piece of gear on the stand, its own folder in `src/gear/`), the party's instruments losing their cartridge slots and gaining their track, four new party instruments, `Deck` and the party's laptop where they meet the racks, the engine's tracks if that is the way, tests.

The user's words: "I feel the instruments in the scenario should not have cartridge input at all, cartridges are only for taking stuff from the studio to the scenario, and you need to plug them somehwere the sound and control it's volume, effects etc, like global track stuff, and the instruments in the scenario are only for live playing stuff on top." "the instruments in the stage should always be playing what the song is playing, and you can add as many tracks of an instrument as instruments you have in the scenario and they relate 1:1 , so you are limited by your mixer and you can always on top change the lines, etc." "For our playground we can a start with a 2 drum machine tracks, 2 bass, 2 lead, 2 keys so we can overlap if we want but not necessarily." "For building the next section maybe we can 2 tracks and changing sections is just changing from rack 1 to 2 and viceversa, so part of the gameplay is build the current section and the next one." Live playing on the stage's instruments is not recorded ("live only for sure").

- [ ] **The mixer**, the destination of the run from the studio (at the stand's place L1 keeps for it): eight tracks, each tied one to one to an instrument on the stand (drums A and B, bass A and B, keys A and B, lead A and B). A cartridge slams into a track's mouth (thrown or dropped as today, or with the pointer while working the mixer; one of the wrong kind is spat out) and plays from the next bar line; pulled out, its track goes quiet. Each track has a fader, mute and a few effects (a filter, an echo send, your choice of one or two more); the whole-song effects stay global (the laptop's).
- [ ] **Two racks**: rack 1 plays while rack 2 is built, and the other way round. A rack is the eight tracks' cartridges and settings: the section. Switching racks changes section on the next phrase line (8 bars by default; or at once, with a NOW / PHRASE switch as on the Bop Pot), seamless. It is clear at a glance which rack plays, which is being built and when the switch lands.
- [ ] **The stage's instruments** lose their cartridge slots; each plays and shows what its track plays (pads, keys, lights), and the player can change the line on it live (not recorded into the cartridge on the shelf). Four new instruments for the B tracks (a second drum machine and a second bass, keys and lead keyboard: the existing classes on new tracks), at L1's places.
- [ ] **A loaded song fills the racks** (the lead's proposal, taken as the user's yes): loading a song from the list puts its current section in one rack and its next in the other; when it moves on, the following section loads into the freed rack by itself, so a full song plays through like an autopilot DJ; the player takes over any time by swapping a cartridge into the playing rack or rebuilding the next one, and from then on that rack is theirs. A song built from scratch is the player filling both racks, back and forth. When the arrangement ends, the party goes on to the next song of the list.
- [ ] **Sound**: eight tracks of two kinds each mean more than the engine's eight drums and three synths today: more tracks in the engine (a line each in `params.rs`) or a small engine per track following the party's clock (as the cartridge preview does). Choose, measure (a core's share with both racks' worth), and report why.
- [ ] The studio keeps its cartridge slots and WRITE, where cartridges are made; the shelf, the crate and the C key work as before.

### F0. The factory plans the full songs

Starts at once: research and writing only, no game code, no hidden games. Territory: `factory/categories/*/knowledge.md` (a section on structure) and a plan per song.

- [x] For each category, how songs in it are structured: the sections, their lengths, what changes between them (which parts drop out or come in, where the build-ups and drops are, how long an intro and an outro last, typical song lengths), in our own words, added to its `knowledge.md`.
- [x] For every song in the picker but Empty and Starter (the factory's eleven and the shipped genre songs), a plan in its folder (`structure.md`): the sections, in order, with lengths, what each changes, and the target length (2 to 8 minutes, as the genre wants). For the shipped songs, a folder in their category.

#### As built by package F0

Research and writing only: nothing in the game changed, no game was run, nothing was rendered or heard. Everything is under `factory/` (and this section, and a line in `docs/roadmap.md`).

**Where it is.**

- **Each category's `knowledge.md` has a section on song structure** (house and techno a Part 3): how long songs in the genre are and how they are counted, the usual sections with their lengths in bars and what each is, shapes that work (in bars and minutes at the genre's tempo), the moves between sections (layers in and out, filters, fills, builds, drops, breakdowns, switch-ups, the DJ's intros and outros in the club genres, throws and washes in dub), what the game can and cannot do of it after iteration 7, and **a FROM A LOOP version**: an exact recipe of mutes and effects only, in bars, for package B's one-press button (lo-fi 48 bars, boom bap 48, dub 40, house 72, techno 80, synthwave 72, drum and bass 112: two to two and a half minutes). The maturity lines say they changed. `studio-loops/` gained a short `knowledge.md` saying it builds on house and lo-fi.
- **Every song in the picker but Empty and Starter has a `structure.md`** in its folder: the factory's nine, the three studio loops, and a new folder for each of the seven shipped genre songs, `factory/categories/<category>/songs/<name>-full/` (`lofi-full`, `boom-bap-full`, `dub-full`, `house-full`, `techno-full`, `synthwave-full`, `drum-and-bass-full`), each with an `about.json` (`"title": "<Name>, full"`, `"verdict": "waiting"`, `"extends": "songs/<name>.json"`) and no `song.json`, so the game's list skips the folder until F writes the song. Each plan gives the loop as the sections find it (which tracks follow the chords and which are by hand), the arrangement as a table (each section's name, bars, where it starts in bars and time, what it is, *loop* or *new*), every section's mutes per track per bar and changes over time, the new material written out to press (progressions as laptop key presses, lines and basses as notes with steps and lengths, drum patterns as hits), why the structure suits the song, and what the game may lack for it.
- **How to read a plan** is in `factory/README.md` ("Full songs", "Reading a structure.md"), once for all of them.
- **What the plans need that iteration 7 may not give** is in each category's `walls.md`, under "Iteration 7", most important first, for package F to strike out what A and B did give.

**The songs, their targets, and how much is new.** New material counts notes and hits pressed into the song; "typed" is a progression typed or one named progression pressed on the laptop.

| Song | Category | Tempo | Target | Shape (sections) | New material |
|---|---|---|---|---|---|
| Late train | lofi | 76 | 52 bars, 2:44 | 8 | a B on SUNDAY MORNING (one press), a flute line (12), a ride (8) |
| Lo-fi starter, full | lofi | 78 | 56 bars, 2:52 | 8 | a bridge: TWO CUPS (one press), the Chord Bar, bass (14), tune (11) |
| Lo-fi loop | studio-loops | 80 | 48 bars, 2:24 | 7 | **none**: lo-fi's FROM A LOOP exactly |
| Lo-fi loop, with tape | studio-loops | 80 | 56 bars, 2:48 | 9 | a B on COFFEE RINGS (one press) and the pot's BUSY 2 (one press) |
| Crate dust | boom-bap | 90 | 76 bars, 3:23 | 8 | a hook: chords typed, bass (18), open hats (2) |
| Boom bap, full | boom-bap | 90 | 80 bars, 3:33 | 8 | a hook phrase (19), open hats (2); a bridge: chords typed, the Chord Bar, bass (14) |
| One drop | dub | 72 | 68 bars, 3:47 | 9 | the steppers' kick (8 a bar) |
| Dub, full | dub | 70 | 68 bars, 3:53 | 9 | a vocal line (18); a chorus: chords typed, the Chord Bar's skank, bass (24), phrase (10) |
| Back room piano | house | 123 | 184 bars, 5:59 | 10 | a breakdown: chords typed, piano and pad held (28); a roll (44); a crash |
| House, full | house | 124 | 192 bars, 6:12 | 8 | a breakdown: chords typed, stabs (32 presses), bass (4); a roll (44) |
| House loop | studio-loops | 124 | 160 bars, 5:10 | 10 | a breakdown on UP ALL NIGHT (one press); a roll (44); a crash |
| Third shift | techno | 130 | 216 bars, 6:39 | 8 | the peak's drone (2 notes); the rest is sweeps |
| Squelch | techno | 133 | 192 bars, 5:46 | 7 | a roll (44); a second acid line (25) |
| Techno, full | techno | 132 | 224 bars, 6:47 | 9 | the break's stabs on Eb and F (15 presses); a roll (44) |
| Neon coast | synthwave | 104 | 120 bars, 4:37 | 10 | a verse bass (8); a pre-chorus: chords typed, bass (8), snare climb (8); a bridge: chords typed, bass (8) |
| Synthwave, full | synthwave | 110 | 112 bars, 4:04 | 8 | a rock-beat verse (8 taps); a break: chords typed, the Chord Bar's pad, the Crank's arp, bass (8) |
| Night bus, 174 | drum-and-bass | 174 | 224 bars, 5:09 | 8 | a switch-up bass (16); a breakdown: chords typed; a roll (44); a crash |
| Pot jungle, 170 | drum-and-bass | 170 | 208 bars, 4:54 | 8 | an edit: the pot's BUSY 5 (one press); a breakdown: chords typed; a roll on the clap (44) |
| Drum and bass, full | drum-and-bass | 174 | 224 bars, 5:09 | 8 | a breakdown: chords typed, the Chord Bar's pad, bass (4); a roll (44); half time (14) |

**The most new material**: Dub, full (a vocal line and a whole chorus on new chords: about 50 notes and the Chord Bar), Back room piano and House, full (their breakdowns by hand, piano and pad or stabs and bass, and a roll each), Neon coast (three new sections: a verse, a pre-chorus and a bridge, each with its bass) and Boom bap, full (a hook phrase and a bridge). **The least**: the lo-fi loop (none), One drop (one kick pattern), Third shift (two drone notes), the tape take (two presses). Songs made on the easy instruments (the studio loops, Pot jungle, half of Late train, Night bus and Neon coast) get new chords for a section in one press, because their parts follow; every shipped song's parts are by hand and have **no progression in the file**, so each shipped plan starts by typing its loop's chords on the laptop (step 0).

**Decisions the user might overturn.**

- **The lengths**: lo-fi 2:24 to 2:52, boom bap 3:23 to 3:33, dub 3:47 to 3:53, synthwave 4:04 to 4:37, drum and bass 4:54 to 5:09, house 5:10 to 6:12, techno 5:46 to 6:47. The club genres keep the DJ's 32 bars at each end (house's classic and deep shapes come in over 16 and go out over 24 or 32); nothing is 8 minutes.
- **One plan is mutes and effects only on purpose** (the lo-fi loop: the user's first way, and the button's), and every other has a section or more of new material (the second way), most of them one or two new sections rather than four or five; Neon coast is the one in full pop form.
- **The shipped songs' full versions are new factory folders called "<Name>, full"** beside the shipped loops, which stay; whether the full one replaces the loop in `songs/` is package F's and the lead's call.
- **No STOP at the end of a song** (it would hold the song's own time still): the lo-fi endings wind down with SLOW. **No rewind written** (the spin-back starts a song from the top).
- **Fills and crashes are moved to the ends and tops of blocks** by muting their tracks in the other bars, where they have a track of their own; Back room piano keeps its turnaround every four bars.
- **Where a plan needs a section to reach a track's knob or the master** (the keys' cutoff, a track's echo send at a beat, `echo_feedback`, the tape's wow), it gives the laptop-effect stand-in beside it.

**Not verified.** Nothing has been pressed, rendered or heard; the notes were checked against the chords on paper only; the sweeps' values (LOWS 0.7, HIGHS 0.5) are guesses to be judged by render. Every plan assumes package A's sections as the spec describes them (patterns of up to four bars repeated, mutes per track per bar, changes at bar and beat positions, a progression per section, instruments writing the section they are on) and none of A's details.

### F. The factory makes them full

Starts when B is merged (it presses the ARRANGE page). Territory: the factory's folders, its listening batches, the shipped genre songs if they become full songs.

- [ ] Every song in the picker but Empty and Starter made into a full song by pressing the instruments and the laptop, from its plan: new sections with their own patterns and chords where the plan says, mutes and effects for the rest. The loop version kept.
- [ ] Rendered whole and on the listening page; each song's walls added to its category.
- [ ] In the game's list, each song plays as the full song.
