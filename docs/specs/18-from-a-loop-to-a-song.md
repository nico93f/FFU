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

- [x] ARRANGE's lanes reach a track's own knobs (at least its level, cutoff, resonance, the echo and reverb sends), and the master's echo and reverb (A's), drawn and changed as the five are. The engine plays such changes already (package A of iteration 7); this is the page. *(A lane under any track's row and under the MASTER row, drawn by height with the pointer, bent with the wheel.)*
- [x] Package A's gotcha: a starting point pressed on the master after a FILTER lane was drawn (the agent decides and reports). *(Closed: the lanes follow the song's knob, below.)*
- Parked, not this package: the world reading only what a hand presses (the user took the split back the same afternoon; see "What the user said"). *(Nothing of it is built; what reads the effects today is listed below, for the FX rework.)*

#### As built by package B

**Any knob of a track, and the master's echo, reverb and volume, is a lane on ARRANGE** (`KnobLanes`, the data; `ArrangeKnobs`, the page's: `studio.laptop.arrange.knobs`). Every track's row in the chosen section's grid has a small knob drawn at the end of its name, and under the tracks a MASTER row has one too. A tap on it opens that track's lane right under its row, the way Ableton shows a track's automation under the track, and puts the track's knobs in place of the tools; a lane shows one knob at a time, and the chooser (or the wheel over the lane's name) changes which. Along the lane the pointer draws: pressed at one bar and one height and let go at another, the knob goes in a straight line from the one value to the other, from the first bar's start to the last bar's end (dragged leftwards, the same line). The height is the knob's travel, its foot the least and its top the most, as a knob turns (a frequency evenly in octaves); the song's own value is a dotted line across, and a height within 5 % of the travel of it is that value, so a line can start or end exactly where the song has the knob. A tap holds the knob at that height over the bar; a tap at the dotted line clears the bar. The wheel over a line bends it: up eases in (slow first, then fast, as a build wants), down eases out, a quarter a notch (Shift: a sixteenth), to 1 either way. While a line is drawn the band of bars it covers is lit and the line along the bottom says it ("BASS CUTOFF:  41.3 Hz  FROM BAR 1  TO  15.7 kHz  BY THE END OF BAR 4"); over a lane it says the value under the pointer and the song's own.

So the bar of the brief, the bass's cutoff over a sixteen-bar build: the BUILD block, the knob by BASS, one drag along the lane from low on bar 1 to high on bar 16; the wheel twice over it to come in late; FROM HERE. Four presses, and the line is on the lane in the bass's colour, filled under, its values at its ends.

| Part | Id (`tap=studio_laptop/ID`) | Key | Does |
|---|---|---|---|
| The knob at a track's name | `open:T` (T the track by its index, `open:-1` the MASTER row's) | | Opens the track's lane under its row, on a knob the section moves or else its CUTOFF (a synth), LEVEL (a drum), ECHO REPEATS (the master), and its knobs in place of the tools. Again: hides the lane (what it does stays) |
| The lane's name | `knob:T` | the wheel | Brings its knobs up in place of the tools, or takes them away; the wheel steps the lane to the next knob |
| A knob in the chooser | `pick:N` | | The lane shows that knob (N in the order below); its own is lit, and a dot marks each the section moves |
| CLEAR | `clear_lane` | | What the lane's knob does in this section goes |
| HIDE | `hide_lane` | | The lane closes, the tools come back; what it does stays |
| DONE | `done` | | The tools come back |
| A lane's cell | `auto:T:B`, at a height `auto:T:B@0.9` (0 the foot, 1 the top) | the wheel | Dragged along, a line from where it was pressed to where it is let go; a tap holds that height over the bar, or at the dotted line clears it; the wheel bends the line over it |

| A lane of | Its knobs, `pick:0` on |
|---|---|
| A synth track (bass, keys, lead) | LEVEL `level`, CUTOFF `cutoff`, RESO `resonance`, ECHO `echo` (its send), REVERB `reverb` (its send), PAN `pan` |
| A drum | LEVEL, DECAY (the kick's, clap's, hats', tom's and cymbal's `decay`, the snare's `noise_decay`, the perc's `body_decay`), TONE (the kick's, clap's and tom's `tone`, the snare's and perc's `noise_high`, the hats' and cymbal's `high_cut`), ECHO, REVERB, PAN |
| The MASTER | ECHO REPEATS `echo_feedback`, REVERB SIZE `reverb_time`, REVERB DARK `reverb_damp`, REVERB LEVEL `reverb_level`, VOLUME `volume` (its filter is the FILTER lane) |

**How a lane is kept.** Nothing is kept but the section's changes over time (`Section.Change`), so a song made here saves, loads and plays like any other, at the party too. A straight line is one sweep, a hold one set, a bent line `KnobLanes.BEND_PIECES` (four) sweeps of one length along its curve (the engine sweeps straight); after a line that ends before the section does, a set puts the knob back where the song has it, unless the next line starts there. Read back (`KnobLanes.read`) every change of a knob is drawn, made here or not: a factory's sweep that ends before its section is drawn as the line and then held where it got to, as it plays; four sweeps that join on one curve are one bent line again. The five effects' lanes (`SectionLanes`) are as they were, under the MASTER row. A section holds 64 changes (the engine's limit); a line that would pass it is refused, and the screen says so.

**The layout.** A lane is two and a half rows tall (22 to 58 pixels of the screen's 470). In a crowded section the rows go down to their least (11 pixels) and the lanes take what is left; when there is not room for another lane the one opened first closes. With all eleven tracks there is room for one lane (31 pixels); a section of seven tracks has room for three. Which lanes are open is the page's, not the song's: they stay open from section to section, and a section that moves a knob of a track with no lane open opens it on that knob when it is chosen.

**Package A's gotcha, closed.** A lane lets go of its knob with a set to the song's value, and the FILTER lane opens to the song's cutoff: written as numbers, they stayed at the value the song had when they were drawn. Now `SongPlayer.set_param`, on the studio's song player (`lanes_follow_knobs`, set by the studio's laptop), takes along every change that was the song's own value of the knob it moves: a set to the old value that follows an earlier change of that knob in its section (a letting go), and either end of a sweep at it. A first change of a knob that happens to be at the song's value is left alone (a factory's hold of its own), and the match is exact, so turning a knob through a line's own value does not catch it. So LO-FI pressed on the master after a FILTER lane was drawn makes the lane open to 6.5 kHz and the page still draw it OPENS, and a bass line that lets go at bar 3 lets go to wherever the bass's cutoff is turned next (both tested through the game). The party's player has it off: the laptop's FILTER there sets the song's cutoff every frame while it closes.

**Found and fixed: ARRANGE's PLAY and FROM HERE while the party plays.** The studio's song plays on the party's clock (iteration 7's package H, `locked_to`), and an engine that follows another is at its leader's steps since its top, wrapped at its own length, and takes no jump. The party always plays (silently, at the start), so a song of sections in the studio started wherever the party's count put it: the first clip of this package pressed FROM HERE on the build and heard it from its fifth bar, and PLAY did not start the song at its top. Now ARRANGE's PLAY (and Space there), FROM HERE, a double click on a block and LOOP IT play the studio's song on its own clock (`SongPlayer.plays_alone`) until it is stopped; PLAY on the chords page and the instruments' keep the party's clock, as before (`tests/test_arranging.gd`, with the party playing). With music at the party the two are then not in step under the headphones.

**The effects and the world: parked.** What reads the laptop's effects and the master filter for a picture, all from what the engine reports as heard (so a section's change of the same parameter, or a song's own master filter, moves them as a hand does), for the FX rework: `PostFx` (blur and darkness from `1 - Music.filter_open`, the glitch and colour split from `Music.fx`), `Atmosphere` (the fog, its colour, the glow and the grading from the same two), `DeckFx` (every effect's picture from `Music.deck`), `CameraRig` (the lens pulled wide by `Music.fx`), `DanceClock` (the crowd held still by `deck(&"freeze")`, danced backwards by `rewind` and `spin`, and `filter_open` and `fx` handed to every dance, near and far); on gear, the party laptop's keys and its DAW's FX pads (`Deck.amount`), its screen's clock (`slow`, `stop`), the booth's FX button (`Music.fx`). None changed. The new lanes are sound only by what they move: no picture reads a track's knob or the master's echo, reverb or volume.

**Heard, in the tests through the game** (`tests/test_knob_lanes_in_the_game.gd`, the sound off the studio's bus): a line drawn by real presses on a bass held over four bars at 240 BPM, from 41 Hz to 15.7 kHz, saved, read back and loaded, makes the bass brighter every bar (the share of sample-to-sample change in it: 0.00029, 0.00059, 0.0021, 0.0079, 27 times by the last bar); a line on the MASTER's REVERB LEVEL from nothing to all over four bars of a short chord a bar makes the room after each chord grow (0.00077, 0.0019, 0.0031, 0.0042: 5.4 times).

**What it costs.** The engine: the house build and drop below rendered three times each (`.shots/knob_lanes/timing.sh`), 964 to 978 ms for its 31 s without a lane, 972 to 981 with the bass's cutoff bent (four sweeps one after another), 972 to 1004 with its resonance moving too: under the noise, about 3 % of a core either way, as package A of iteration 7 found for sweeps. The page (headless, medians of twelve): its still layer takes 1.33 ms to draw with no lane open, 1.38 with the bass's bent line, 1.46 with the master's too (`ArrangeScreen.cost_usec`), and is drawn only when the song or the page changes; a layout 0.14 ms (on a change); reading a lane back 24 µs (for each drawing, and over a lane as the pointer moves, for the line along the bottom); the lanes' look a frame (`ArrangeKnobs.update`) 3 µs. A lane adds one spot a bar (64 at most) and the knob at each name.

**For the user's phone** (`.shots/knob_lanes/mp3/`, made by `.shots/knob_lanes/renders.sh` from what `tools/test.sh --only knob_lanes_in --test renderer` writes through the page; 16 bars and a 3 s tail, 34 s). The shipped house loop as an eight-bar BUILD and an eight-bar DROP:

| File | What the BUILD has |
|---|---|
| `house-build-and-drop-1-without-a-lane.mp3` | nothing: the loop as it is, eight bars, then the drop |
| `house-build-and-drop-2-with-the-bass-cutoff-opening.mp3` | the bass's cutoff drawn from 39 Hz on bar 1 to 7.4 kHz at the end of bar 8, bent to come in late; back to its own (160 Hz, its envelope opening each note) at the drop |
| `house-build-and-drop-3-with-the-bass-cutoff-and-resonance.mp3` | that, and the bass's RESO drawn from 0.15 up to 0.8 over the build: the sweep sings |
| `house-build-and-drop-4-with-the-keys-cutoff-opening.mp3` | the keys' cutoff from 150 Hz to wide open over the build instead |
| `house-build-and-drop-5-the-bass-alone-without-a-lane.mp3`, `-6-the-bass-alone-with-its-cutoff-opening.mp3` | the bass alone, without and with its line, where the sweep is plainest |

Loudness barely moves (-28.0 to -27.7 dBA): what moves is the top of the bass. Its spectrogram alone shows the line as drawn, dark under 100 Hz for four bars, then opening fast to about 10 kHz in the build's last two, and back at the drop; in the mix the house bass is mostly sub, so the plain sweep is faint and the one with resonance is the one to hear (on a phone's speaker, the harmonics are all of the bass there is). The clip is `.shots/clips/arrange-bass-cutoff-lane.mp4` (29 s): sitting at the studio's laptop on ARRANGE with that song stopped, the knob by BASS, its CUTOFF drawn over the eight bars of the build from low to high and bent twice with the wheel, the chooser to RESO and its line drawn, back to CUTOFF, DONE, FROM HERE: the build from its top into the drop, the playhead running along the line; its presses are `dev/knob_lane_clip.input`.

**Decisions the user might overturn.**

- **A lane under its track's row, one knob at a time, opened by a knob drawn at the name**, its knobs chosen in place of the tools: Ableton's arrangement, on a small screen. Not a list of every knob, nor lanes added from a menu.
- **Drawn by height, a straight line from the press to the letting go, over whole bars**; a tap holds; the dotted line is the song's own and clears. Not points to drag (Ableton's breakpoints), not shapes as the five effects' lanes have.
- **Lines bend**, with the wheel, eased in or out (the factory's techno walls asked for curves); written as four straight sweeps, since the engine sweeps straight.
- **The knobs on offer**: six a track (a drum's DECAY and TONE its kind's own knobs), five on the master (not its echo's TIME, a step of a knob, nor the tape). Any other knob a song moves is drawn when it is there, not offered.
- **Lanes stay open across sections, open by themselves for a knob a section moves, and the first opened closes for room.**
- **A lane follows the song's knob** (lets go to it, opens to it) in the studio only.
- **ARRANGE's starts play the studio's song on its own clock** until it is stopped.

**Edits outside the territory.** None in the game's other areas. `tests/test_arranging.gd` (a test of FROM HERE with the party playing), two new test files, `dev/knob_lane_clip.input` (the clip's presses), and the `CLAUDE.md` of `src/gear/laptop/`, `src/music/`, `src/gear/master/` and `src/studio/`.

**What could not be verified.** Nobody has heard it or drawn with a real mouse. A line is drawn by where the pointer meets the glass (the camera's ray onto the screen), tested only with the tools' points at a height (`@`) and real mouse events there. Unknowns: whether a lane of 22 to 40 pixels is tall enough to aim a value at (on the user's 3440 by 1440 a lane is about twice that on the screen); whether the arms that reach in from the screen's sides, which follow the line as it is drawn and swap hands half way, are fun or in the way; whether the bass's cutoff is heard in a house mix whose bass is mostly sub (in the renders it is plain on the bass alone and with its resonance up, faint in the mix: above); whether the two clocks under the headphones, when the party has music and the studio's arrangement plays alone, bother anyone.

**What the engine lacked** (not changed): a change that lets go (back to the knob's own value) without a value written, so that nothing needs following; curves (bent lines cost four changes of 64); a hand on a knob, or a laptop's effect, winning over a section's change of the same parameter (a lane holds the bass's cutoff, and turning it on the keyboard is not heard until the section ends; a FILTER lane makes the laptop's FILTER do nothing over it); an engine that follows another's clock taking a jump, or starting at its own top on a bar line of its leader's.

### C. Arranging without the chores

- [x] "Only the first bar" and "only the last bar" for a track in a section (the crash on a block's top, a fill every 8 or 16 bars) said once, not as mutes on every other repeat. *(A button at the track's name: the first or last bar of the section or of every 4, 8, 16; in every section in one press.)*
- [x] A mute of a beat (the beat of silence before the drop), not only of a bar. *(BARS / BEATS in the grid's corner: a beat of a track, or of the whole song on a bar's number, the room and echo silent too.)*
- [x] A riser (a noise sweep up over the build's last bars), as a lane or a sound of its own. *(Both: a sound of the engine's own, played by a sixth lane, RISER.)*
- [x] FROM A LOOP's song shapes say them: the loop's crash on its sections' tops, its fills every 8 or 16 bars, a riser and a beat of silence before the drops. The songs in the list play as they did, to the sample.

#### As built by package C

**Three things a producer says once, pressed on ARRANGE in a handful of presses, seen on the grid, saved with the song and heard.** The crash on the first bar of every section is two presses and one more (CYMBAL's button, FIRST BAR, IN EVERY SECTION); the fill on the build's last bar two (SNARE's button, LAST BAR); the beat of silence before the drop two (BEATS, the build's last beat on its bar's number); a riser over the build's last four bars one drag along the RISER lane. Nothing in the instruments, the way they write notes or what follows chords was touched; nothing in the world reads any of it.

**Only the first bar, or the last** (`Section.only`, `Music.set_only`, `ArrangeMutes`). Every track's row has a small button at its name, between the name and the knob of its lane: four faint bars while the track plays every bar, lit in its colour with its rule when it has one (1ST, LAST, 1ST/16, LAST/8). A tap brings the chooser up in place of the tools, as a lane's knobs come up: "CYMBAL PLAYS ON" EVERY BAR, FIRST BAR, LAST BAR "OF" THE SECTION, EVERY 4, EVERY 8, EVERY 16, then IN EVERY SECTION and DONE, its rule lit. A rule is said once and kept: the section made longer or shorter, it is worked out again for its new length (a sixteen-bar drop with the crash on the first of every 16 has it on bar 1, made 32 bars on bars 1 and 17). FIRST counts from the section's top; LAST from its end, so the last bar always has it (twelve bars, the last of every 8: bars 4 and 12). The bars it keeps quiet are drawn dark and hatched in the track's colour, apart from the track's own mutes (dark with a dash), and the bars it plays on are outlined in its colour. A rule and the track's own mutes both hold. A tap on a cell, the row's name or a bar's number of a track with a rule makes the rule plain mutes first (the bars it kept quiet muted by hand), then does what it always did: a tap always changes what is seen, and the rule never stands in the way.

**A beat, not only a bar** (`Section.beats`, `Music.set_beat_mute`). In the grid's corner, over the names, a switch: BARS / BEATS (B). Counting beats, every cell shows its four beats faintly, the pointer outlines the beat it is on, and a tap mutes that beat of the track (dragged along the row, every beat passed); a tap on a bar the track is muted on (by a mute or its rule) makes it four muted beats first, and the beat tapped plays. On the bar numbers, a tap makes **the whole song silent on that beat**: every track muted, nothing of theirs starting there, and the master's output after the tape and the filter (the echo and the room included) held at nothing, cut over 4 ms and back over 1 ms on the next beat line, so the drop's downbeat keeps its edge (tested in Rust: as loud as the song's first). A beat of silence is a dark column through the whole grid, edged in white, with a rest on its bar's number, in either mode. A beat muted on a track is its quarter of the cell dark with a dash. Counting bars, a tap that lets a bar play lets its beats play too.

**The riser** (`riser.rs`, the engine's `riser`, the RISER lane). A sound of the engine's own on the master bus, not a track: no track of the song was taken for it, and no instrument's track changed. It is played by one number, 0 (none) to 1, which a section sweeps; the page's sixth lane, RISER, in a colour of its own, draws it: dragged over bars, it RISES from nothing to all of it over them; tapped, it FALLS (the same sweep down, after a drop), then goes. What a house or EDM riser is (white noise swelling under a rising filter, often a pitch rising under it and a tail of reverb) is what it makes: white noise through a band-pass whose middle climbs from 450 Hz to 12 kHz (a dull rush becoming a bright hiss), more resonant and wider (the sides drift apart) as it climbs; three slightly detuned saws gliding up three octaves from A2 to A5, softened, under the noise; louder as it rises (a swell, and the low band made up for, so that it is heard from its first bar); 35 % of it into the song's room, so it leaves a tail. Let go of (its stretch ends, and the lane sets it back to 0), it fades in a few tens of milliseconds where it got to instead of sweeping down. A beat of silence cuts it, and it stays cut until it is let go of, so that it does not burst back on the drop's downbeat. At 0 it makes nothing and costs one comparison a sample. Measured on the house loop's build (`.shots/chores/bars.sh`, the mix's loudness above 1 kHz, where a phone's speaker plays): bars 1 to 4 -31 to -35 dB, bar 5 (the riser's first) -33.4, bar 6 -26.9, bar 7 -21.3, bar 8 -19.7: 15 dB over the loop by its end; the whole mix's loudness barely moves (-12.7 to -12.3 dB RMS), the bass being most of it. Its spectrogram is a wedge of noise rising to the top over the four bars, with the saws' line climbing under it, then the black column of the silent beat.

| Part | Id (`tap=studio_laptop/ID`) | Key | Does |
|---|---|---|---|
| The button at a track's name | `only:T` | | Brings up (or takes away) the chooser of the bars track T plays on |
| EVERY BAR, FIRST BAR, LAST BAR | `where:0`, `where:1`, `where:2` | | The track on every bar again, or only on the first or last (of how often is lit) |
| THE SECTION, EVERY 4, 8, 16 | `every:0`, `every:4`, `every:8`, `every:16` | | Of the section, or the first (last) of every so many bars; with EVERY BAR lit, FIRST of it |
| IN EVERY SECTION | `only_all` | | The track's rule, as this section has it, in every section of the song |
| DONE | `only_done` | | The tools back |
| BARS / BEATS | `beats` | B | Whether a tap mutes a bar or a beat |
| A cell, counting beats | `mute:T:B`, at a beat `mute:T:B@b` (b 0 to 3) | | Track T muted on the beat of bar B under the pointer, or let play; dragged, every beat passed |
| A bar's number, counting beats | `column:B`, `column:B@b` | | The whole song silent on that beat, or not |
| The RISER lane's cells | `fx:5:B` | | Dragged, a riser rising over the bars passed; tapped, it falls, then goes; a tap on an empty bar, a riser over that bar |
| The RISER lane's name | `lane:5` | | Clears it |
| (god mode, MUSIC, "Arranging") | `arrange.riser` | | The riser by hand on the party's song, 0 to 1 |

**In the song file** (format 2, a section's own; `SectionRules` in the game, `song.rs` in the renderer, which read them alike):

```json
"only": {"cymbal": "first 16", "snare": "last 8"},
"beats": {"kick": [63]},
"silent": [31]
```

`only`: "first" or "last", and how often ("first" alone is the section's first bar). `beats`: the beats a track is muted on, from 0 at the section's top (31 is the eighth bar's last). `silent`: the beats the whole song is silent on. `"riser"` is a change like any other: `{"param": "riser", "from": 0, "to": 1, "bar": 4, "bars": 4}`. The engine: a section's beats in four words of 64 a track, and the whole song's after the tracks' (`SILENCE`); `Controls::set_beat_mutes`, `GrooveboxStream.set_beat_mutes(section, track or -1, words)`.

**FROM A LOOP says them** (`SongShapes`). The tracks of the loop that are a crash or a fill are worked out from its notes: the cymbal when it has a hit or two, all in its pattern's first bar; any drum but the kick and the hats whose every hit is in the last bar of a pattern two bars long or more (the shipped house loop: its cymbal and its snare's roll). Every section of every genre then plays the crash on the first of every 16 bars (synthwave 8) and the fills on the last of every 8 (techno 16), on top of its recipe's mutes; synthwave's chorus says its cymbal on 1 and 9 and its tom on 8 and 16 that way instead of four stretches of mutes. And:

| Genre | What its recipe gained |
|---|---|
| House | BUILD: a riser over its last four bars, silent on its last beat. BREAK: the same before the second drop |
| Techno | GROOVE: the kick out for its last beat (a hiccup at the phrase's end). BREAK: a riser over its last four bars and silent on its last beat, in place of the echo thrown there |
| Synthwave | BREAK: a riser over its last four bars, into the chorus |
| Drum and bass | INTRO: a riser over its last four bars. BREAK: a riser over its last four, silent on its last beat |
| Lo-fi, boom bap, dub | The crash and fills only: no riser or silence, which those genres seldom use |

The songs already in the list are files and play as they were: every song file in `songs/`, `factory/` and `tests/data/` rendered by the base commit's renderer and by this one is the same to the bit (`.shots/chores/same.sh`: 31 song files, 0 different). A section with no beat muted or silent is worked out at its bar lines as before (working it out at more instants would move the tick of its sweeps), and the riser and the silence add nothing to a mix they are not in (not even a `0.0` that turns a `-0.0` into a `+0.0`).

**Heard, in the tests through the game** (`tests/test_arrange_chores.gd`, real clicks, each saved, read back, loaded and played; the engine's levels per bar or beat off the studio's song player): the cymbal set to FIRST BAR and the snare to LAST BAR of EVERY 4 in an eight-bar section: the cymbal 0.26 on bar 1 and nothing after it, the snare 0.46 on bars 4 and 8 and nothing on the others; made sixteen bars, the rules hold for them (bars 4, 8, 12, 16). The kick out on beat 7 and the whole song silent on beat 8 of two bars at 120: the kick 0.00 on its beat (0.07 the beat before), the output after the master 0.0105 on the kick's beat (the room ringing) and exactly 0.0 on the silent one. A riser drawn over bars 3 and 4 of an empty section at 240, off the studio's bus: nothing in bars 1 and 2, 0.024 RMS over bar 3, 0.086 over bar 4 (3.5 times), and brighter (0.23 to 1.04, the share of sample-to-sample change). In Rust (`tests/sections.rs`, `riser.rs`, `song.rs`): a muted beat plays nothing that starts on it, to the sample; the silent beat is exact zeros after its first 4 ms, the echo and a 4 s room included, and the next downbeat as loud as the first; a kick out for a beat is back at full on the next (a faint tail does not hold it back, in a section with beats); the riser louder and brighter by quarters, gone after it is let go of, cut by a silence until let go of; block sizes from 1 to 4096 frames change nothing; no allocation on the audio thread.

**What it costs.** The engine (`.shots/chores/timing.sh`, the house build and drop below, 34 s with its tail, three times each): 991 to 995 ms without anything, 998 to 1000 ms (1076 once) with the riser over four bars and the beat of silence: about 10 ms, 1 % of the render, which is the riser while it sounds (about 1.3 ms a second of it, 0.13 % of a core); at rest it is one comparison a sample, and a section without beats is worked out at the same instants as before. The page (headless, medians of twelve, `test_what_the_page_costs`): the still layer of the house build made full takes 1.95 ms to draw with its rules, its silence and its riser, and 1.94 without them (it is drawn only when the song or the page changes); a layout 0.2 ms (on a change); an edit (a tap on a beat: the whole song told to the engine again, every section's mutes, beats and changes) 0.56 ms. (Measured alone; inside a full check, eight tests at once, the same took twice as long.) The new parts are about 15 spots more on the page (a button a track, the switch, the chooser's ten), the beats none (a cell's beat is where the pointer is).

**For the user's phone** (`.shots/chores/mp3/`, made by `.shots/chores/renders.sh` from what `tools/test.sh --only arrange_chores --test renderer` pressed on the page; the shipped house loop as an eight-bar BUILD and an eight-bar DROP at 124, 31 s and a 3 s tail):

| File | What the BUILD has |
|---|---|
| `house-build-and-drop-1-without.mp3` | nothing: the loop eight bars, then the drop |
| `house-build-and-drop-2-with-a-riser.mp3` | a riser over its last four bars (bars 5 to 8), into the drop |
| `house-build-and-drop-3-with-a-riser-and-a-beat-of-silence.mp3` | that, and the whole song silent on its last beat |
| `house-build-and-drop-4-with-the-crash-on-each-top-too.mp3` | that, and the cymbal only on the first bar of each section (the loop has it every four) |
| `house-build-5-the-riser-alone.mp3` | the build with every track muted: the riser alone, the silent beat, and the drop's first hit |

The clip is `.shots/clips/arrange-crash-silence-riser.mp4` (29 s): at the studio's laptop on ARRANGE with that song (the house loop as a build and a drop), stopped: CYMBAL's button, FIRST BAR, IN EVERY SECTION, DONE; a drag along the RISER lane over bars 5 to 8; BEATS, a tap on bar 8's last beat on its number, BARS again; FROM HERE: the build from its top, the riser rising over its last four bars, the beat of silence, the drop. Its spectrogram shows the riser's wedge and the black column before the drop; its presses are `dev/arrange_chores_clip.input`. Stills of the page (FROM A LOOP's house build and drop, the chooser, the riser drawn, beats, techno's groove and break, the god mode panel's slider) are in the worktree's `.shots/chores/shots/`.

**Decisions the user might overturn.**

- **A button at the name and a chooser in place of the tools** for the bars a track plays on, not a cycle on one tap nor something drawn on the cells. FIRST and LAST, of the section or of every 4, 8 and 16 ("every N bars" offered beside first and last: the factory's walls ask for fills every 8 or 16, and the crash on bars 1 and 17 of a 32-bar drop); LAST counted from the section's end. IN EVERY SECTION copies the rule to every section in one press.
- **A rule adds to the track's mutes** (both hold); a tap on its row makes it plain mutes.
- **Beats by a switch in the grid's corner** (B), not by a modifier on the click; the beat by where the pointer is in the cell. A beat is the smallest: no half beats.
- **The whole song's silence is pressed on a bar's number while counting beats**, and is true silence: the echo and the room cut too, the riser cut until let go of. A beat muted on one track leaves its echo and room ringing, as a muted bar does.
- **The riser is a sound of the engine's own**, played by one number from a lane, not a synth track with a noise patch (every track is an instrument's) and not one of the party laptop's effects. Its sound (noise and saws, the band's range, the swell, the tail) is fixed: no knob for its level or its colour; no held riser.
- **FROM A LOOP's new moves** (above), including the beat of silence after the house build's last bar, which silences the snare roll the loop has on that beat; techno's break lost its echo throw to the riser and the silence.
- **The page's layout**: the names column 28 pixels wider for the button, the bar numbers 2 pixels taller for the switch, the grid 3 pixels higher, the gap before the MASTER row 2 pixels thinner (so that a section with all eleven tracks still has room for a lane of knobs).
- **The god mode panel's riser** turns the party's song's, by hand.

**Edits outside the territory.** `audio/godot/src/lib.rs` (the binding: `set_beat_mutes`). `audio/core/src/synth.rs`: its polyBLEP made the crate's to share. `tests/test_arranging.gd` (the house build's sweeps are two now, the riser's and the filter's) and `tests/test_arrange_shapes.gd` (three tests of the rules, the riser lane and the file); `audio/core/tests/sections.rs` and `realtime_safety.rs`. New: `tests/test_arrange_chores.gd`, `dev/arrange_chores_clip.input`. The `CLAUDE.md` of `src/gear/laptop/`, `src/music/`, `audio/`, `src/god/` (the panel's id) and `tools/` (the renderer reads the new fields).

**What could not be verified.** Nobody has heard any of it or pressed it with a real mouse. The riser was made by numbers and pictures (its spectrogram, its loudness by bar above 1 kHz), not by ears: whether its saws sound cheap, whether 15 dB over the loop's top is too much, whether its first bar is too quiet. Whether a beat, a quarter of a cell (7 pixels in a 32-bar section on the laptop's 1080, about twice that on the user's screen), is easy to hit. Whether the master's 1 ms return after a silence clicks on good speakers (it is under the drop's downbeat). Whether the house build's silence over the snare roll is what the user wants.

**What the engine lacked** (not changed, listed for the lead): mutes finer than a beat (the half beat, a sixteenth of a gap); a riser's own knobs (level, colour, length of its tail) and other shapes of it (a downlifter's own sound, a reverse cymbal, a white-noise "impact" on the drop); a track's own echo and room silenced with it on a muted beat.

### D: parked for the FX rework

World lanes (the world's effects automated on their own, apart from the sound's) were written as package D when the user asked for them, and parked the same afternoon when they took the split back: "I feel they are the same thing. They affect the sound and the world at the same time, or they should be doing that. That's part of the conversation about effects that we archive." Both ideas wait for the FX rework's session (`docs/vision.md`, "A global FX rework").

### E: moved to iteration 15

The red button and LENGTH on one track are iteration 15's package A, and the recipe that makes a loop a song became iteration 15's package H, the kickoff tutorial (`docs/specs/19-real-instruments-easy-inputs.md`), once the instruments' model was settled with the user.

### F. Two songs, remade (after iteration 15)

- [x] After iteration 15, so the songs are pressed on the new instruments: the factory remakes two of its full songs with what this iteration added (the studio's master, a track's knobs moving, the first and last bars, a beat of silence, a riser), pressed in the game as before, and puts them on the listening page beside the old ones; the MP3s go to the user's phone. *(Back room piano and Squelch, with iterations 15 and 16's tools too; written by a script from the old songs' files, every change one a press or a take makes, not pressed: below.)*

#### As built by package F

**Two songs, remade beside the old:** *Back room piano, remade* (house, G dorian, 123 BPM, 184 bars, 5:59) and *Squelch, remade* (acid techno, E minor, 133 BPM, 192 bars, 5:46), each in its category's folder (`factory/categories/house/songs/back-room-piano-remade/`, `factory/categories/techno/songs/squelch-remade/`: `song.json`, `about.json` with verdict `waiting`, `structure.md` with the plan, what each tool did and the numbers), so the game's list shows them as NEW and the old ones stay. The same shapes as the full songs of 2026-11-28 (Back room piano: INTRO 16, GROOVE 16, PIANO 16, FULL 16, BREAK 16, BUILD 8, DROP 32, DROP DOWN 16, FULL 16, OUTRO 32; Squelch: INTRO 32, LINE 32, ACID 32, BREAK 16, BUILD 8, ACID 2 40, OUTRO 32), so that the two sides of each on the listening page differ only by what the new tools did. Squelch over Third shift because the brief's list (a hand on the filter, the accent, a riser, tuned toms) is acid's whole wall; Back room piano over House, full because its break fell out of the song (-23 LUFS) for want of exactly the lanes package B gave.

**How they were made: written, not pressed.** `auditions/2026-11-30-remade/make.py` reads each old full song's file (the game's own: every note in it pressed in the studio on 2026-11-28) and changes it only in ways a press or a take in the studio makes; `remake.py` there is a helper a press (a starting point on the master, a knob on a synthesizer's SHAPE page or a drum voice, a sound taken on SOUNDS, TUNE on a hit, a drum's own LENGTH, LENGTH 8, a line on an ARRANGE lane and a bent one, a knob turned with REC on, FIRST or LAST OF EVERY N, a beat muted, a beat of silence, the RISER lane, SHARE). Every old note stays where the presses put it unless a song's `structure.md` says otherwise. Why not pressed in a hidden window as package F of iteration 7 did: the heart of the techno remake is a knob turned by hand while the section loops (iteration 16's package E), which is a drag in real time for as long as its section plays, and the old sessions' tools tap and press, and know the instruments as they were before iterations 15 to 17; teaching them the new ids and drags is a package of its own. A take is written as the game writes one: the hand's path noted four times a step and fitted within 1 % of the knob's travel (`KnobTakes.fitted`), widened by doubling until the section holds it (here 1 or 2 %), each piece a sweep; the path is a planned arc with a slow drift and a quick twist now and then, from a seed. A script also let each song be made, rendered and measured a dozen times. Nobody pressed them.

**What each new tool did** (in full in each `structure.md`):

| Tool | Back room piano, remade | Squelch, remade |
|---|---|---|
| The studio's master (A) | HOUSE | TECHNO |
| A track's knob on a lane (B) | the organ bass's CUTOFF opening as it enters (GROOVE), the piano's as it enters (PIANO), into the drop (BUILD) and teasing back (DROP DOWN), bent to ease in; the break: the piano's LEVEL +3.5 dB and REVERB send 0.3 to 0.55, the strings' LEVEL +2.8 dB, the master's REVERB LEVEL 0.6 to 0.78 and back | the line's ECHO send (ACID, BREAK, BUILD, ACID 2), its RESO held (INTRO, BREAK, ACID 2), LFO 1's depth for ACID 2, the master's ECHO REPEATS 0.62 to 0.8 and back in the break |
| A knob recorded by hand (16E) | | the acid line's CUTOFF through every section and its RESO in LINE and ACID: nine takes, 5 to 28 sweeps each |
| First or last bar (C) | the crash on the first of every 16 (FULL, DROP) | the crash: the section's first bar (INTRO, LINE, OUTRO), the first of every 16 (ACID, ACID 2) |
| A beat muted, a beat of silence, the riser (C) | the riser over the build's last four bars, the song silent on its last beat; the kick out on DROP DOWN's last beat | the same into ACID 2; the kick out on the INTRO's last beat |
| Loops of eight bars (15A) | the kick and the clap: the turnaround every eight bars, not four | |
| Shared loops (15G) | 70 loops shared | 47 loops shared |
| Filters, drive, modulation, oscillators (16A, B, C) | the strings (Silk pad) a stack of three saws, their filter breathing over 16 bars | the 303's accent (at 118 and harder), a soft drive after the filter, LFO 1's four-bar sweep down to a breath |
| Drums (16D) | the bongos tuned (low, a fourth up, a slap a fifth up), the Tambourine in the shaker's place, a ride (CYMBAL B) over the drop | toms tuned to the key's root, third and fifth (ACID, ACID 2), a clave on a loop of six steps running free, a ride (CYMBAL B) for the peak |

**Proved in the game.** `tests/test_old_songs.gd` reads every factory song through the game's reader (every note as the file has it) and writes it back as the game writes songs: both remakes' rewrites render to the same bytes as their files (`cmp` of the WAVs). `tests/test_shared_loops.gd` reads their shared loops as shared (47 and 70, every one kept on writing). Each played at the party for 10 s in a clip with its log (`tools/clip.sh --song res://factory/.../song.json --log`: `.shots/clips/squelch-remade-at-the-party.mp4`, `back-room-piano-remade-at-the-party.mp4`, the kick heard on the beat in `Music`'s log).

**The numbers** (`tools/render.sh` whole; `auditions/2026-11-30-remade/measure.py` per section, EBU loudness and true peak of each stretch and the share of six bands; `bars.py` a solo part bar by bar):

| | Back room piano, old | remade | Squelch, old | remade |
|---|---|---|---|---|
| Whole: LUFS, true peak | -13.2, -1.2 | -13.4, -1.2 | -14.5, -1.6 | -14.5, -1.9 |
| To the ear (renderer), peak | -28.6 dBA, 0.865 | -28.3 dBA, 0.871 | -29.3 dBA, 0.830 | -29.3 dBA, 0.799 |
| Under 60 Hz (renderer) | 58.1 % | 59.0 % | 66.9 % | 69.8 % |
| The drop or peak (LUFS) | DROP -12.6 | -12.7 | ACID 2 -13.8 | -13.9 |
| The break | -23.2 (10.6 under the drop) | -20.3 (7.6 under) | -22.1 | -20.5 |
| The build | -18.8 | -14.6 | -17.9 | -15.2 |
| The intro | -14.3 | -14.5 | -14.9 | -15.0 |

The two sides of each are matched to the ear within 0.3 dB with nothing done (the tape drive of the masters glues the peaks a little lower and the loudness stays). The genre's references (`knowledge.md`): house drops about -12.6 LUFS, breaks 8 to 10 LU under, builds -18 to -19; techno drops -12.5 to -13.7, breaks -19 to -24, builds -18, 69 to 74 % under 60 Hz. The builds are 2.7 and 4.2 LU louder than before, the riser carrying them (it has no level of its own); the breaks 1.6 and 2.9 LU fuller. The acid line, alone, bar by bar (its share of energy over 1 kHz): the old one went round the same four-bar LFO cycle 38 times (4.9, 4.0, 0.9, 0.7 %); the remade one is 0.2 % closed in the intro, rises over LINE to 1.5, opens to 6 % in ACID and closes to 1, talks at 1.3 and screams at 7.7 in the break, 5 to 8 in the build, and closes to 0.2 in the outro. Every part's level to the ear, old and new, is in each `structure.md`.

**For the user's phone** (`tools/audition.sh --render 2026-11-30-remade`, the batch "Song factory: two full songs, remade", each remake with its old full song as A): `.shots/auditions/2026-11-30-remade/back-room-piano-remade.mp3` and `back-room-piano-remade.now.mp3`, `squelch-remade.mp3` and `squelch-remade.now.mp3`.

**The walls met** (each genre's `walls.md`, "Iteration 14, package F", most important first). Techno: a mouse is one hand (a 303 is played with two on four knobs at once; a take is one knob, in real time, for its section's length); a section's 64 changes (ACID 2's 40-bar hand fitted at 2 %; two hands as fine would fill it); no accent sweep; two voices of one line cannot share a hand; the rumble (no filter or ducking on the reverb); one riser sound; a drum's own loop starts again at each section's top. House: no voice and no hook, still (the Mouth Choir is the next to try); a fill on the last of every 16 needs a drum track of its own and the nine are full; the riser has one level and one colour; a beat of silence is the smallest. And for the tools: `tools/render.sh --solo` silences the other tracks by their level, which a section's LEVEL lane brings back, and the riser sounds in every solo (`tools/CLAUDE.md`).

**Decisions the user might overturn.** Written by a script rather than pressed (above). The same shapes and lengths as the old full songs. No hook added to Back room piano (the Mouth Choir reached `main` only as this package ended; nobody could hear whether a hook on SYNTH 4 fits). Squelch's second acid voice kept only for ACID 2's second half (the hand does "wide open" in ACID). The toms an octave over where they were first tuned (on the sub they muddied the low end). The tambourine for the shaker everywhere, not only in the drop. HIGHS kept under the risers, lower than when it stood in for one.

**Edits outside the territory.** `tests/test_shared_loops.gd`: its test that "old song files share nothing" now holds that for every file that does not say it shares, and holds a file that says it to its shared loops (the remakes are the first song files with `"shares"`). `tools/CLAUDE.md` (the `--solo` gotcha) and `auditions/CLAUDE.md` (the batch's command).

**What could not be verified.** Nobody has heard either. Whether the hand on the acid line sounds played or drawn; whether the accent talks in the mix; whether the riser is too loud in both builds (they measure 1.3 and 1.9 LU under the drops); whether the tuned bongos and toms sit in key to an ear; whether the strings' breath shows. The takes were never turned with a real mouse.

### G: moved to iteration 15

The composition loop's gaps (the section named on every instrument, loops up to 8 bars, copied and shared loops between sections) are iteration 15's packages A and G.

## For every package

Read the root `CLAUDE.md`, the `CLAUDE.md` of every area touched (`src/music/`, `src/gear/`, `src/gear/laptop/`, `src/studio/`, `audio/` if the engine is touched, `tests/`, `tools/`), this spec, and "As built by package B" in `docs/specs/11-song-structure.md`. Never play sound, never open a visible window or pass `--visible`, never run `tools/play.sh`, leave `.claude/worktrees/` alone (above all `play/`), never write in `my_levels/`, all art is code, no GPL. One plain command per shell call. Tests through the real game; `tools/check.sh` passing; an "As built by package X" section here; gotchas in their area's `CLAUDE.md`; a Status line in `docs/roadmap.md`.

## Status

- 2026-11-29: written; package A started (unattended, Opus).
- 2026-11-29: package A built on its branch (`worktree-agent-a4553da23fd0561e0`): the studio's master, a box on a table in front of the sofa with eight starting points and thirteen knobs, BYPASS, saved with the song and the same at the party; the Chord Bar's and the Crank's levels brought to the mix; the studio's tempo heard at the silent start. "As built by package A" above.
- 2026-11-29: the user played package A at the sofa: "I did test the master editor at the couch and play with the different buttons. I do hear a very strong difference when you use different presets like house, lo-fi, etc. So it looks good." (The MP3s they had on phone speakers, where little of it shows.)
- 2026-11-29: package B built on its branch (`worktree-agent-a79ced27a69be938f`): lanes of any track's knobs and the master's on ARRANGE, drawn by height and bent with the wheel; the lanes following the song's knob (A's gotcha closed); ARRANGE's starts on the studio's own clock. The effects split parked on the user's word. "As built by package B" above.
- 2026-11-29: package C built on its branch (`worktree-agent-a20004a4cbf9c31c7`): a track only on a section's first or last bar (of every 4, 8, 16; in every section in one press), mutes of a beat and the whole song's beat of silence (the echo and the room silent too), and a riser, a sound of the engine's own on a sixth lane; FROM A LOOP's recipes use them; every song already made renders to the bit as before. "As built by package C" above.
- 2026-11-30: package F built on its branch (`worktree-agent-a71b3051810f80ca7`): Back room piano and Squelch remade with iterations 14 to 16's tools (the masters, lanes, a hand on the acid line's filter in every section, the accent, risers and beats of silence, tuned drums, a tambourine, rides, a clave on its own loop, eight-bar drums, shared loops), written from the old songs' files by `auditions/2026-11-30-remade/make.py`, in the game's list as NEW beside the old, on the listening page with the old as A. "As built by package F" above.
