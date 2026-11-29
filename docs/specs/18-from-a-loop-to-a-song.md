# Iteration 14: from a loop to a song

Started 2026-11-29, the first iteration of the music focus (`docs/vision.md`, "Making music is the one focus"). Run unattended: the user is away from the desk and follows on their phone (clips, audio files).

## The goal

Make a loop in the studio and turn it, on the studio's laptop, into a song of about three minutes that builds, breaks and drops, and sounds finished. The tools for songs mostly exist (songs of sections, the ARRANGE page, FROM A LOOP: `docs/specs/11-song-structure.md`), and what the factory met pressing whole songs is written down genre by genre (`factory/categories/*/walls.md`, the "Iteration 7, package F" part of each). This iteration takes the walls that every genre hit and that do not touch how the instruments write notes: the studio has no master, nothing but five effects on the whole mix can move over a section, and arranging costs dozens of taps for things a producer says once.

## What the user said

The focus (2026-11-29): "I want to make better sounds, better instruments, and while doing that, we can make better tutorials ... so I can listen to the better songs, but also I can create them, not like now that it's just loops, but also like full songs with arrangements and all."

On the effects, the same day: "I'm not really sure if I like how the sound effects in the song, the automated ones, also make visual effects in the room. I'm thinking on completely splitting that, so if you have automation or effects or anything in the song and it's just playing, nothing in the world should really change. But if you go to the laptop and press a button and run any of the effects, then the world changes. You know what I mean? So we should take that into account." Then, refined ("I want to able to automate sound effects, and I want to able to automate like world effects separately"), and then taken back, the same afternoon: "Actually, I'm not sure I'm sure about what I'm saying in neither of both things. It's also cool to the world to get affected by the sound effect at the same time. I don't know. Also, I feel they are the same thing. They affect the sound and the world at the same time, or they should be doing that. That's part of the conversation about effects that we archive." So how effects reach the world is left as it is, and parked for the FX rework.

On the instruments, the same day (being talked through, iteration 15): "the instruments as they are pretty much a shit show. The kind of real instrument like the drum machine and the keyboards are great because you can do anything like a real musician. And I still like the idea of having easy instruments, but ... We have the conflict between handmade chords and leads and the ones that follow the progression." And: "Some of the songs in the current list are awesome ... making music with cartridge, it's also fun. And I haven't really tested much of the making music with real instruments besides the drum machine. So that loop's still open to really important changes."

## Rules

- **Nothing here changes how an instrument writes notes, which track it writes, or how parts follow chords.** That is iteration 15.
- **How effects reach the world stays as it is.** Whether a song's effects show in the world, and how, is the FX rework's (a session of its own, on the user's word); new lanes add no readers in the world.
- Physical first: a control is a real part of an instrument, pressed or turned with the pointer and the fingers, like every other part.
- Helping wheels belong to the game, never the engine (the root `CLAUDE.md`).
- Every package ends with something the user can hear on their phone: a clip (`tools/clip.sh`) and MP3s of renders (`tools/render.sh`) of before and after, named plainly, with the paths in the report.

## Packages

In this order, one at a time: A, B, C here, then iteration 15, then F. (D, world lanes, was parked the afternoon it was written.)

### A. A master for the studio, and its levels

- [x] The studio's song gets a master the player reaches in the studio: at least the filter, the echo (time, repeats, level), the reverb (size, darkness, level), tape or character where the engine has it, and the volume. Where it lives (a page of the studio's laptop beside CHORDS and ARRANGE, or real knobs on the laptop's body, or a small box of its own) is the agent's call, physical first; report it. *(A box of its own, worked from the sofa. The echo has no level: the engine has none for its return, below.)*
- [x] A starting point per genre in one press (the masters the factory used for its labelled takes: lo-fi, house, dub, techno...), then the knobs. Saved with the song, and loaded with it.
- [x] Held chords on the studio's keys sit about 10 dB over the mix, and the Crank's lead about 5 dB hot (found while building the first recipe, `docs/specs/15-guided-recipes.md`): bring them to the mix, measured.
- [x] The studio's own tempo is heard at the silent start: while the party is silent the studio plays its own tempo, as it does while a recipe is followed (`Guides._keep_time`), made the game's rule. The lead's decision, for the user to overturn.

#### As built by package A

**The master is a box of its own, on a low table in front of the studio's sofa, worked sitting on the sofa** (`MasterBox`, `src/gear/master/`, `main.studio.master`, the tools' `master`). The sofa is the room's sweet spot, between the two monitors by the door, facing the glass: E in front of the table sits the player there, the camera over their head looks down at the box, and Tab looks up over it through the glass at the party (what sitting on the sofa did before; the sofa is furniture now, and the master does the sitting). Every knob is the engine's own master parameter of the studio's song (`tools/render.sh --describe`: groups master, echo, reverb, tape), turned through `SongPlayer.set_param`, so it is saved with the song, loaded with it, and is the same master wherever the song plays. It is sound only: nothing in the studio's picture follows it.

On the box, from the back: a bridge leaning towards the player with the **readout** (what the master is: PLAIN, LO-FI... or "LO-FI, MADE YOURS" once a knob is turned, or YOUR OWN; and under it what is being turned, "TAPE HISS  42%", or what the pointer is on) and a **VU meter** whose needle follows the studio's output (`SongPlayer.output_peak`, new) with slow ballistics; **thirteen knobs** in captioned groups, each ring in its group's colour; a row of **buttons**: PLAY, the eight **STARTING POINTS** in their colours (the master's lit, the one a turned master came from half lit), and **BYPASS**. "MASTER" and a strip of warm light on the bridge's back say what it is from the door.

| Part | Id (`tap=master/ID`) | Key | Does |
|---|---|---|---|
| CUTOFF, RESO | `cutoff`, `resonance` | | The master filter (60 Hz to 18 kHz, its resonance) |
| TIME, REPEATS | `echo_time`, `echo_feedback` | | The echo: its time in steps (said as a musician says it: "3 STEPS, A DOTTED EIGHTH") and how much it repeats |
| SIZE, DARK, LEVEL | `reverb_time`, `reverb_damp`, `reverb_level` | | The reverb: its length (0.2 to 12 s), how dark, how loud its return |
| WOW, FLUTTER, DRIVE, HISS, CRACKLE | `tape_wow`, `tape_flutter`, `tape_drive`, `tape_hiss`, `tape_crackle` | | The tape |
| VOLUME | `volume` | | The master volume (into the engine's soft ceiling); no starting point touches it |
| A knob | | | A drag up and down, the wheel (Shift: finely), a double click back to the engine's own |
| PLAY | `play` | Space | Plays the studio's song, or stops it |
| PLAIN ... DRUM AND BASS | `start:0` to `start:7` | 1 to 8 | A starting point: every knob but the volume |
| BYPASS | `bypass` (held) | B (held) | The song heard through a plain master while held, to compare; the song keeps its own |
| | | Tab, E, Esc | Look out through the glass; get up (in front of the table) |

**The starting points** (`MasterBook`) are the masters the song factory put on its labelled takes: the game's own song of each genre, its master as `songs/<genre>.json` has it but the volume (`tools/make_songs.py`), plus what the factory added (a little crackle on boom bap; techno's "dub master" from Third shift: the echo repeating 0.62, a 3.2 s dark room). A starting point sets all twelve knobs but the volume; what it does not name goes to the engine's default (PLAIN is all defaults, what a new song has). A test holds every value against its song file.

| Button | Filter | Echo repeats | Reverb (size, dark, level) | Tape | Where from |
|---|---|---|---|---|---|
| PLAIN | open | 0.45 | 1.8 s, 0.5, 0.7 | none | the engine's own |
| LO-FI | 6.5 kHz, reso 0.1 | 0.35 | 1.6 s, 0.6, 0.7 | wow 0.35, flutter 0.2, drive 0.3, hiss 0.3, crackle 0.3 | `lofi.json` |
| BOOM BAP | 9 kHz | 0.3 | 1.2 s, 0.6, 0.6 | drive 0.25, crackle 0.2 | `boom-bap.json`, the factory's crackle |
| DUB | 8 kHz | 0.55 | 2.8 s, 0.6, 0.7 | wow 0.2, drive 0.3, hiss 0.15, crackle 0.1 | `dub.json` |
| HOUSE | open | 0.4 | 1.4 s, 0.5, 0.6 | drive 0.2 | `house.json`, the game's drive |
| TECHNO | open | 0.62 | 3.2 s, 0.7, 0.8 | drive 0.3 | `techno.json`, the factory's dub master, the game's level and drive |
| SYNTHWAVE | open | 0.4 | 2.6 s, 0.4, 0.85 | wow 0.08, flutter 0.12, drive 0.12 | `synthwave.json`, the game's level and warble |
| DRUM AND BASS | open | 0.45 | 2.4 s, 0.5, 0.6 | drive 0.25 | `drum-and-bass.json`, the game's drive |

The echo's time is a dotted eighth (3 steps) in every one. **The game's additions** (`MasterBook.ADDED`): house's, techno's, synthwave's and drum and bass's songs have a master that is only a room, and a loop made in the studio barely hears a room (its tracks send little to it): rendered, those four left the house loop's loudness and its peak exactly as PLAIN did (-12.5 LUFS, -1.7 dBFS each). So each got the tape's drive, which `tape.rs` uses as glue (loud peaks rounded off, quiet ones brought up, the level kept), and techno's and synthwave's rooms more of their level, synthwave a cassette's warble. Now each moves the peak at the same loudness (below).

**Saved with the song and loaded with it.** The master is the song's own parameters (`song.params`): written to the file, read back, and pushed to whichever engine plays it. A studio song saved (`SongPlayer.save_song`, into the player's own songs) with a starting point and knobs turned is in the list of songs, and played at the party from the list it has the same master on the party's engine, knob for knob (tested, and the party's engine heard playing lo-fi's filter). The two engines' paths are the same (`SongPlayer`, -6 dB, the party's bus at 0 dB in the party as the studio's is in the studio), so it sounds the same. Nothing else is saved: which starting point it came from is worked out (the one it is exactly, `MasterBook.find`, or the nearest within reach, `nearest`), so a song saved with a turned lo-fi master comes back as "LO-FI, MADE YOURS". A new song (the laptop's red button) is PLAIN.

**BYPASS** has the engine play the plain master's twelve knobs for as long as it is held, without the song taking them (`SongPlayer.hear_param`, new: a global set on the engine only); letting go gives the song's own back. The pointer, B, and the god mode panel's switch hold it; leaving the master lets go.

**The levels.** Measured with `tools/render.sh --stats` (to the ear, dBA) on the loop the house recipe makes, as the studio's instruments write it by default: four on the floor and a clap (kick -33.9, clap -34.1, open hat -40.4), the Lug's OFFBEAT (-38.4), the Chord Bar's HOLD and the Crank's first arpeggio, TOP FOUR in C minor at 124 (`tests/test_studio_levels.gd` writes it, `.shots/tests/levels/before.json` and `after.json`). Each sound's level in a patch is for a note at a time; the Chord Bar plays four or five at once and the Crank a note every step or two.

| | Before | After |
|---|---|---|
| The Chord Bar's held chords (HOLD, Dusty keys, the studio's first sound) | -28.1 dBA (LAZY TWO -26.4) | -36.0 dBA (LAZY TWO -34.4) |
| The Crank's lead (its music box) | -28.6 dBA | -33.1 dBA |
| The whole loop | -11.9 LUFS, peak -1.8 dBFS | -12.6 LUFS, peak -2.5 dBFS |

- The Chord Bar gives each of its six sounds a level of its own when its SOUND button puts it on (`ChordBar.SOUNDS`, a third column: how many dB under the sound's own; measured for each between HOLD and LAZY TWO to land at about -35 dBA, where the kick and the clap are): FELT -4.5, DUSTY -8, VELVET -6.5, PAD -8, STAB +2.5, ORGAN -4.5. Measured before: FELT -30.3, DUSTY -27.3, VELVET -28.4, PAD -27.2, STAB -37.6, ORGAN -30.5 (the mean of the two rhythms).
- The studio's empty song has its keys at the Chord Bar's level for Dusty keys (0.12 for 0.3; `tools/make_songs.py`, `songs/empty.json`, nothing else in `songs/` changed): the keys are in the mix whatever plays them first, the Chord Bar or held chords on the studio's keyboard.
- The Crank gives each of its 30 sounds a level of its own when it puts one on (its SOUND buttons, and the music box on a new song's first turn: `Crank.LEVELS_DB`), measured with its first arpeggio to land at about -33 dBA, a little over the kick and the clap: from -8 dB (the glass bell, the dub bell) to +2.5 (the folded pluck); the music box -4.5. Measured before, from -24.9 dBA (the glass bell) to -35.5 (the folded pluck).
- Not touched: how either writes notes (velocities included), a level a player turned since, songs and cartridges made before. The Lug's bass is the quietest part of that loop (-38.4 dBA): not in this package's list, left as it is.

**The studio's tempo at the silent start is the game's rule** (`Studio._keep_time`, moved from `Guides`): a party with nothing in it (one loop, every track empty) takes the studio's tempo whenever the studio's tempo changes (set on the laptop, or another song opened in the studio). A party with music in it keeps its own. Only a change is given, never a tempo that stands: a tempo set at the silent party (the booth, a stage drum machine) stands until the studio's next change, and a game leaving (still there for a frame in the tests, or as the god mode loads a level) changes nothing in the next one's party. Both recipes pass as before.

**In the god mode panel**, MUSIC page, a folded section "The studio's master": `master.start` (the starting point, a choice: PLAIN to DRUM AND BASS, or the master's name when it is none), `master.bypass` (a switch), and a slider for each knob (`master.cutoff` ... `master.volume`, along the knob's travel, shown as the box says it). They are the studio song's: "all as it was" leaves them (`apart`), "back to default" turns a knob to the engine's own.

**What it costs.** The engine: the house loop rendered offline, one engine, three times each, 2161 ms for 62 s of audio with PLAIN and 2242 to 2266 ms with any starting point (2375 once): the master's tape and drive add about 4 % to the engine, which plays that loop on 3.5 % of a core (3.6 % with a master). The box: its lights, needle and readout take about 0.02 ms a frame (`MasterBody.cost_usec`, 19 µs at the master with a loop playing, `dev/chords.gd`'s `chords-measure`); it rests with the studio's instruments while unseen. Drawn, it is about 125 draw calls more (1090 against 965, the studio from its door, a hidden window: its knobs, buttons and lettering); the frame went from 6.2 to 6.7 ms in that run, on a machine at load 1.5 (one run each: noise of that size is usual).

**For the user's phone** (`.shots/master/renders.sh` makes them from what `tools/test.sh --only the_master` and `--only studio_levels` write; all in `.shots/master/mp3/`, 8 bars and a 3 s tail, 16 bars for drum and bass):

| File | Loudness, peak |
|---|---|
| `lofi-late-train-1-plain.mp3`, `-2-with-the-lofi-master.mp3` | -14.6 / -14.5 LUFS; -1.8 / -4.1 dBFS |
| `boom-bap-crate-dust-1-plain.mp3`, `-2-with-the-boom-bap-master.mp3` | -12.8 / -13.0; -1.5 / -3.5 |
| `dub-one-drop-1-plain.mp3`, `-2-with-the-dub-master.mp3` | -11.7 / -11.7; -1.1 / -3.8 |
| `house-house-loop-1-plain.mp3`, `-2-with-the-house-master.mp3` | -12.5 / -12.5; -1.7 / -2.9 |
| `techno-third-shift-1-plain.mp3`, `-2-with-the-techno-master.mp3` | -13.4 / -13.4; -2.0 / -4.2 |
| `synthwave-neon-coast-1-plain.mp3`, `-2-with-the-synthwave-master.mp3` | -13.4 / -13.4; -2.1 / -2.7 |
| `drum-and-bass-night-bus-1-plain.mp3`, `-2-with-the-drum-and-bass-master.mp3` | -14.1 / -14.1; -1.9 / -3.5 |
| `house-loop-through-each-master-1-plain.mp3` ... `-8-drum-and-bass.mp3` (the studio's house loop through all eight) | -12.5 to -12.6; -1.7 (PLAIN) to -4.1 (LO-FI, DUB, TECHNO) |
| `levels-chord-bar-and-crank-1-before.mp3`, `-2-after.mp3` | -11.9 / -12.6; -1.8 / -2.5 |

The loops are the factory's studio loops as they were made in the studio (the listening page's copies, before the factory made them whole songs), so with no master of their own. The loudness stays within 0.2 LU with every starting point (none sets the volume): what changes is the top (the filters), the tape, the room and the peaks. The clip is `.shots/clips/studio-master.mp4` (22 s): walking in to the table with the lo-fi loop Late train playing dry, sitting, LO-FI pressed (the top rolls off, the hiss comes in), the CUTOFF turned down to 1.65 kHz, BYPASS held for two seconds (the top back), let go, and Tab out through the glass; its spectrogram shows each.

**Decisions the user might overturn.**

- **A box of its own, worked from the sofa**, not a page of the laptop or knobs on its body: real knobs, in the sweet spot between the monitors, the party through the glass beyond it. The sofa no longer sits on its own: E in front of the table sits the player at the master, and Tab is the old view out.
- **The eight starting points and their values**: the factory's masters as they are, and the game's additions to the four that were only a room (the drive, techno's and synthwave's room level, synthwave's warble). No starting point sets the volume.
- **BYPASS** is held, not latched, and plays a plain master (not "no master": the engine always has its room and echo).
- **The readout's words**, the knobs' names (DARK for the reverb's damping, SIZE for its time), the echo's time said in note values.
- **The levels**: the keys at about -35 dBA and the lead at about -33, set when a sound is put on (and the empty song's keys), never as the rhythm changes.
- **The tempo rule** gives the silent party the studio's tempo only when the studio's changes.

**Edits outside the territory.** `src/main.gd`: the studio's master in the list of gear, in the sofa's place. `dev/chords.gd`: the master's cost in `chords-measure`, `master` in `chords-go`'s list. `tools/make_songs.py` and `songs/empty.json`: the empty song's keys level. `tests/test_the_studio.gd` (the sofa's walk is the master's now) and `tests/test_the_sidekick.gd` (the tempo rule, recipe or not). `src/guide/`: the master in `GuideStep.GEAR`, its place for the sidekick's box (TOP: it covers nothing there, looked at) and its name. The `CLAUDE.md` of `src/gear/master/` (new), `src/studio/`, `src/guide/`, `src/gear/`, `src/gear/chord_bar/`, `src/gear/crank/`, `src/music/`, and the root's index.

**What could not be verified.** Nobody has heard any of it: the starting points were chosen by what the factory used and by numbers (loudness, peaks, spectrograms), not by ears; whether the game's drive is glue or grit, whether techno's room is too much, whether the levels sit right to a person (-35 and -33 dBA are a guess at "in the mix"). Nobody has sat at the box with a real mouse: whether the knobs are big enough to hit, whether the hands get in the way of the readout. The VU meter's range (-36 to +3 dB of peak) was set by eye on one loop. A master pressed after ARRANGE's FILTER lane was drawn leaves the lane's stretches opening to the old cutoff (a gotcha in `src/gear/master/CLAUDE.md`); and at the party a song with a master filter darkens the hall a little through `Music.filter_open`, as the shipped lo-fi song always has (package B's to cut).

**What the engine lacked for a master** (not changed: listed for the lead): a return level for the echo (it is a constant, `ECHO_LEVEL`; the master's echo is TIME and REPEATS); a bus compressor or limiter (only the `tanh` soft ceiling: the tape's drive stands in as glue); an EQ on the master (a high-pass to clean the low end, shelves; the master filter is a low-pass only); stereo width; the reverb's own filter and ducking (techno's "rumble", its walls). And sends cannot come from the master: a room or an echo is heard only as much as each track sends to it, so a studio loop whose sounds send little hears the master's room little.

### B. Any knob into the arrangement

- [ ] ARRANGE's lanes reach a track's own knobs (at least its level, cutoff, resonance, the echo and reverb sends), and the master's echo and reverb (A's), drawn and changed as the five are. The engine plays such changes already (package A of iteration 7); this is the page.
- [ ] Package A's gotcha: a starting point pressed on the master after a FILTER lane was drawn (the agent decides and reports).
- Parked, not this package: the world reading only what a hand presses (the user took the split back the same afternoon; see "What the user said").

### C. Arranging without the chores

- [ ] "Only the first bar" and "only the last bar" for a track in a section (the crash on a block's top, a fill every 8 or 16 bars) said once, not as mutes on every other repeat.
- [ ] A mute of a beat (the beat of silence before the drop), not only of a bar.
- [ ] A riser (a noise sweep up over the build's last bars), as a lane or a sound of its own.

### D: parked for the FX rework

World lanes (the world's effects automated on their own, apart from the sound's) were written as package D when the user asked for them, and parked the same afternoon when they took the split back: "I feel they are the same thing. They affect the sound and the world at the same time, or they should be doing that. That's part of the conversation about effects that we archive." Both ideas wait for the FX rework's session (`docs/vision.md`, "A global FX rework").

### E: moved to iteration 15

The red button and LENGTH on one track are iteration 15's package A, and the recipe that makes a loop a song became iteration 15's package H, the kickoff tutorial (`docs/specs/19-real-instruments-easy-inputs.md`), once the instruments' model was settled with the user.

### F. Two songs, remade (after iteration 15)

- [ ] After iteration 15, so the songs are pressed on the new instruments: the factory remakes two of its full songs with what this iteration added (the studio's master, a track's knobs moving, the first and last bars, a beat of silence, a riser), pressed in the game as before, and puts them on the listening page beside the old ones; the MP3s go to the user's phone.

### G: moved to iteration 15

The composition loop's gaps (the section named on every instrument, loops up to 8 bars, copied and shared loops between sections) are iteration 15's packages A and G.

## For every package

Read the root `CLAUDE.md`, the `CLAUDE.md` of every area touched (`src/music/`, `src/gear/`, `src/gear/laptop/`, `src/studio/`, `audio/` if the engine is touched, `tests/`, `tools/`), this spec, and "As built by package B" in `docs/specs/11-song-structure.md`. Never play sound, never open a visible window or pass `--visible`, never run `tools/play.sh`, leave `.claude/worktrees/` alone (above all `play/`), never write in `my_levels/`, all art is code, no GPL. One plain command per shell call. Tests through the real game; `tools/check.sh` passing; an "As built by package X" section here; gotchas in their area's `CLAUDE.md`; a Status line in `docs/roadmap.md`.

## Status

- 2026-11-29: written; package A started (unattended, Opus).
- 2026-11-29: package A built on its branch (`worktree-agent-a4553da23fd0561e0`): the studio's master, a box on a table in front of the sofa with eight starting points and thirteen knobs, BYPASS, saved with the song and the same at the party; the Chord Bar's and the Crank's levels brought to the mix; the studio's tempo heard at the silent start. "As built by package A" above.
