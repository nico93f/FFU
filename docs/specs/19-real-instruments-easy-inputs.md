# Iteration 15: real instruments, easy inputs

Written 2026-11-29 from a long talk with the user, away from the desk (their words in full in `docs/vision.md`, under "Where the easy instruments get their chords", from "The conflict nobody has solved" on; the model in `docs/instruments.md`, which every package reads first). Run unattended, one package at a time, after iteration 14's packages A to C (`docs/specs/18-from-a-loop-to-a-song.md`).

## The goal

The studio's instruments stop fighting. The real instruments (the drum machine and synthesizers, later the Tank) hold the music: the tracks, the notes, the sounds, the cartridges. The easy machines (the Bop Pot, the Lug, the Chord Bar, the Crank) become inputs plugged into them, writing notes over what is there, like a MIDI controller. A loop is made on the instruments like a groovebox; a song is made of sections arranged on the studio's laptop like a DAW. The iteration ends with the game's first tutorial: the simplest effective house song, made through the whole of that loop.

## What the user said

- The conflict: "the instruments as they are pretty much a shit show. The kind of real instrument like the drum machine and the keyboards are great because you can do anything like a real musician. And I still like the idea of having easy instruments, but ... We have the conflict between handmade chords and leads and the ones that follow the progression."
- The model: "the easy machines are just an interface to override whatever is in the synthesizers with notes, so you can make a chord progression, sit at the easy machines and make the bass lines, chords, leads, etc. All that goes to the real synthesizers, and then you can open them and change them, change the chord voicings, for example, or change the drum patterns a bit, add extra kicks, whatever. And then now both machines are out of sync, but that doesn't matter because you can always use the easy machines again and override what the synthesizer is doing ... So those are not longer really instruments, are just MIDI inputs for the real instruments, and real instruments are basically synthesizers and maybe a few more things."
- The real side: "a real producer could use just like the drum machine, one keyboard or multiple keyboards, and maybe one or two more instruments like the wavetable ... and just with that they can make hundreds of songs. If we make those to feel like real instruments, like real keyboards, like synthesizers with a bunch of presets and ways to make sounds, so you can make a bass, you can make keys, you can make trumpets, whatever, like a real producer just using Serum and the Ableton piano roll". "We're not limited by real hardware limitations, so we can make crazy big screens and knobs and pads and everything, and make the dream instruments of every producer."
- The piano roll: "we need a way to input things there, not just playing live or record. We need something like a piano roll ... someone that use Ableton will find very easy to make like a 4-bar loop with a lead or chords or bass ... playing live and recording is also a great feature, don't get me wrong, but that's not how producers usually input what they want from that sound."
- The flow: "using one of the easy machines to make the chord progression into an actual chord progression ... playing the notes at the right time, with the right steps, with the right lengths ... then going to the synthesizer and tweaking, like adding extra notes, adding octaves, and moving lengths ... Try to voice the chords ... just dragging and moving things on the piano roll."
- The composition loop: "you make a loop like a groovebox. And then in your Ableton type DAW, You can make a section with it through arrangement of that loop. So you can leave only the drums for a few bars, then bring the bass, then make some automation ... And then you can create a new section. You can reuse some elements of the previous loop or the previous section or not ... through a few loops and a few arrangement of those loops into sections, you have a song."
- The easy machines' faces: "we need better UX for the Bop Pot to make very easy to understand what's doing, in fact we need a redesign in all easy instrument probably to make them feel more like a midi interface plugged to the real instrument just sending notes to it".
- Reuse between sections: "let's have shared too, feel we need to support both with a really nice UX".
- The end: "a tutorial using all the composition loop building a simple house song. It would be the game kickoff tutorial. The simplest effective house song. Later we can build more complex tutorial for more complex songs."

## Decided with the user (2026-11-29)

1. The real instruments are the drum machine and synthesizers (the Tank later, iteration 16). A synthesizer has no fixed role: its sound makes it a bass, keys or a lead. One synthesizer is one track; the studio can hold several.
2. Notes go into a synthesizer by a piano roll first; playing live and recording stay.
3. An easy machine writes plain notes into the real instrument it is plugged into, over what is there, and owns nothing (no track, no part that stays alive, no cartridge). After a hand edit on the real instrument the two are out of sync, and that is fine.
4. When the song's chords change after an easy machine wrote, its notes stay; the easy machine is used again to write over the new chords.
5. An easy machine sets the synthesizer's sound as well as its notes (the Lug's SUB to GROWL knob turns the synthesizer's knobs). A tweak on the synthesizer afterwards is out of sync, like notes.
6. A real cable goes from an easy machine into the synthesizer (or drum machine) it writes into, and can be plugged into any of them; each starts plugged into its usual one.
7. The Bop Pot writes over what it is pointed at: all eight drums, or one blob's drums while that blob is held. Its face must make that plain.
8. The easy machines are redesigned to look and feel like inputs plugged into a real instrument, sending it notes.
9. The song's chords are what the easy machines write over: typed on the laptop, or played in on the Chord Bar with its REC. OWN (an easy machine's own chords) goes.
10. Loops up to 8 bars, each track its own length.
11. Sections can copy a track's loop or share it, both, with a UX that makes plain which is which.
12. Cartridges go only into the real instruments, never the easy machines: a cartridge holds the notes and every knob (the sound, its preset), plugged in it is exactly what was saved, and an empty one saves anything (all as today). The user: "you can plug one, tweak it, put an empty one and save it and have a new one ... if you save a lead in a chord progression, it will be that chord progression always ... Maybe later we can add something to easily transpose that to a different key. But in the meantime, I think it's a good restriction." Since a synthesizer has no fixed role, any synth cartridge goes into any synthesizer (the lead's decision; the label bass, keys or lead stays for the shelf). A poured cartridge is still moved whole to the song's key, as today (its chords stay its own): the user, "Okay, keep it for now. We will retake this conversation later when the song making process is fun enough."

## Rules

- Physical first: every control a real part pressed with the pointer and the fingers; the cable a real thing.
- The notes in a real instrument are the truth; nothing rewrites them behind the player's back.
- How effects reach the world stays as it is (parked for the FX rework, on the user's word).
- Every package keeps the songs already made playing as they do (the factory's songs, the shipped ones, the user's cartridges): songs whose tracks carry a following part (`"part"` in 25 factory files) play as their notes.
- The guided recipes keep passing, rewritten where a step's instrument changed.
- In-game text is plain; the user writes the voice.
- Every package ends with a clip the user watches on their phone (`tools/clip.sh`), and MP3s where sound changed.

## Packages

In this order, one at a time.

### A. A synthesizer is one track

- [x] The studio's keyboard becomes a synthesizer on one track (no switching between three). The studio holds several (at least a bass, a keys and a lead synthesizer at the start), each its own track, with room for more within the engine's twelve synth tracks. *(SYNTH 1, 2 and 3 along the window on the bass, keys and lead tracks; a fourth is a seam, below.)*
- [x] The red button, LENGTH and REC act on the instrument's own track (iteration 14's package D, folded in). *(The drum machine's on its eight drums; each its own REC.)*
- [x] Loops up to 8 bars, each track its own length (check what the engine and the song format need). *(The engine's pattern made 128 steps; the format needed nothing; every song and cartridge made before renders the same to the bit.)*
- [x] Every real instrument's screen names the section whose loop it writes into.
- [x] Any synth cartridge goes into any synthesizer's slot, in the studio and on the stage (decision 12).

#### As built by package A

**Walking into the studio it is a row of three synthesizers along the window, each lit in its own track's colour with its name on its body; at any one of them everything pressed touches its track alone.** SYNTH 1 plays the studio song's bass track, SYNTH 2 its keys, SYNTH 3 its lead: what they start as (the empty song's sounds, a round bass, keys, a lead), not what they are; a cartridge or a sound stepped on its SOUND buttons makes any of them anything. Each is the old keyboard with one track (`SynthKeyboard.fixed_part`, as the stage's keyboards always were) and a name (`title`): in big letters in its track's colour on the front of its case under the keys and across its back (for whoever comes in at the door), and in the chip at the top left of its screen. Its keys, steps, knobs, red button, LENGTH, REC, MUTE and SOLO, slot and WRITE are its track's.

**Where everything stands** (`Studio`; the studio's own space, the playground's): the three synthesizers along the window, facing the glass as the keyboard did, at x -3.45, -1.72 and +1.72 (z 15.2), in the order of the easy machines behind the sofa that write their tracks (the Lug at -4.5, the Chord Bar at -2.3, the Crank at +2.3), each across the room from its own, for package E's cables; the door swings in between SYNTH 2 and SYNTH 3. The drum machine moved beside the sofa on the right (x 3.1, z 17.5), in front of the Bop Pot that writes into it, its player at z 18.4. The guided recipes' book stand moved to the left of the sofa (x -3.0, z 19.0), its covers to the middle of the room, behind the way from the shelf to the door (so the run the game is about, from z 17.7, is clear), with the floor lamp beside it (from the sofa's left arm, where a book is taken now). The corner at the right of SYNTH 3, by the YOURS bay, is left free: room for a fourth synthesizer. The laptop, the master and its sofa, the easy machines, the crate and the library are where they were. Every way to them is open (`test_from_the_door_to_the_studio_gear_and_the_master` walks from the door to each synthesizer, the drum machine round its table on the sofa's side, and the master).

| Part (`tap=studio_synth_N/ID`, N 1 to 3) | Id | Key | Does |
|---|---|---|---|
| The keys | `key:0` to `key:36` | A to K, W E T Y U O P, Z X octave | Play its track; with a step chosen, write there |
| TRACK | `track:0` | | A light of its track, lit with its level: the row of that name on ARRANGE (Bass, Keys, Lead). Nothing to switch |
| REC | `record` | R | Its own REC: what is played on it is written into its track, and nothing played on another instrument |
| The red button | `wipe` | 0, twice | Every note of its track, and nothing else ("WIPE SYNTH 1?") |
| LENGTH, then a BAR | `length`, `bar:0` to `bar:7` | B, then 1 to 8 | Its track one to eight bars long; new bars repeat what is there |
| BAR | `bar:0` to `bar:7` | | Which bar the step pads stand for: two rows of four right of LENGTH, 1 to 4 up the panel, 5 to 8 nearer the keys |
| Step pads | `step:0` to `step:15` | Enter, Left, Right | Write by steps in the bar on show |
| The slot's WRITE | `write` | | An empty cartridge written as its track's part (SYNTH 1 a bass cartridge); a written one saved |
| MUTE, SOLO | `all_mute`, `all_solo` | | Its track |
| (the drum machine) REC | `studio_drums/record` | R | Its eight drums' own REC |
| (the drum machine) BAR | `studio_drums/bar:0` to `bar:7` | Left, Right; B then 1 to 8 | Eight bar buttons in two rows of four over the grid's first beat |
| (god mode, MUSIC, "The studio's synthesizers") | `studio.synth_1` to `_3`, `studio.bars`, `studio.rec` | | A line each (its track, its sound, its bars); every loop 1 to 8 bars at once (each one's LENGTH); every REC at once |

The tools call them `studio_synth_1` to `studio_synth_3` (`studio_keyboard` is gone), `Studio` and the recipes `synth_1` to `synth_3` (`studio.synths`); `--arg chords-bench=none --arg chords-go=20:synth_1 res://dev/chords.tscn` sits at one. From the door: `5:look=1122x0,10:move_forward+,95:move_forward-` walks in, `105:look=1122x0,165:move_left+,220:move_left-,232:interact` turns to the row and walks along behind it to SYNTH 1.

**The red button, LENGTH and REC: the instrument's own.** The red button and LENGTH already were for a keyboard with one track (iteration 5's package A gave each track its own length). REC was the song player's, one switch for every track: now each real instrument's REC arms its own tracks (`SongPlayer.arm(tracks, on)`, `armed`), and `records(track)` says whether a note played on a track is written, by its own REC or by the song player's `recording`, which stays REC for every track for the flat groovebox at the booth, and for the Lug and the Crank until package B gives them their synthesizer's. Taking a REC off writes what is still held on its tracks; stopping the loop writes everything held. REC is lit, and the screen says RECORDING, only where it is on.

**Eight bars.** The engine's longest pattern is 128 steps (`MAX_STEPS`, 64 before; the song's `length` parameter to 128; a length still fits its byte), and the game's (`Song.MAX_STEPS`, `Song.MAX_BARS` 8). The song file needed nothing: a track's `length` and the song's are numbers, read up to 128 now. A cartridge is up to eight bars (`Cartridge.MAX_BARS`). LENGTH on every keyboard and drum machine, in the studio and on the stage, offers one to eight bars: eight bar buttons, the number keys 1 to 8 (`Controls.BAR_COUNTS`). The screens show a loop of eight: the keyboard's roll is the loop's length wide; the drum machine's picture of the loop is four bars wide, eight for a loop longer than four. A progression is still one to four chords (`Progression.MOST`, its own number now, not the pattern's), going round under a longer loop as a shorter track does: the laptop's chords page, the easy machines' CHORD PROGRESSION parts and `ChordPart` are laid out for four (eight chords would be the laptop's to lay out). The flat groovebox at the booth keeps its four bar buttons and doubles up to four bars (`PanelLayout.BAR_BUTTONS`); it pages a longer loop with the arrow keys.

**The section on every real instrument's screen.** Under a synthesizer's header, in a box: SECTION and the section's name (LOOP for a song of one loop; VERSE, DROP... for a song of sections), then its track (BASS TRACK) and the keys' range; over the drum machine's picture of its loop the same box. It is the section the instrument writes into: the one heard while the song plays, the one chosen on ARRANGE while it is stopped (`BarPager.section()`, `draw_section`; `screen.section_line()` for tests).

**Any synth cartridge into any synthesizer** (`SynthKeyboard.SYNTH_PARTS`): every keyboard's slot, the studio's and the stage's, takes a bass, keys or lead cartridge and pours it into its own track, its notes (moved to the song's key, as before) and every knob. The cartridge keeps its kind, its label and its place on the shelf. The slot is lit in its track's colour (`GearSlot.tint`; before, in the colour of the one kind it took) and says ANY PART. If the notes poured in are off the ends of its keys (a lead into the synthesizer on the bass track), its keys move by octaves to where they are. A keyboard spits out a drum cartridge only.

**Old songs and cartridges play as they did.** Every song file (`songs/`, the factory's 19, `tests/data/`: 31) rendered whole, start to end, by the base commit's renderer and by this one, and the same files and every shipped cartridge (203) poured into the party's song as a slot pours it (the game's own code, before and after: the 203 song files it wrote are the same byte for byte) rendered over eight bars: the same to the bit, 265 files of sound (`.shots/same/render_all.sh` in the worktree).

**Heard and pressed, in the tests through the game** (`tests/test_synthesizers.gd`, real clicks and keys): the three synthesizers, each on its track, named, in the studio, with no buttons to switch; at each, a key held sounds on its track and no other, a note written by steps and a knob turned change its track and no other (every track of the song compared, notes, knobs and length); SYNTH 1's red button asks "WIPE SYNTH 1?" and empties the bass and nothing else; its LENGTH and 8 make the bass eight bars and nothing else, its eighth bar button lit; its REC arms the bass alone, a note played on it is written, at SYNTH 2 REC is dark and a note played there is not written until its own REC is pressed; the drum machine's REC its eight drums, on and off, the synthesizers' left as they were. SYNTH 3 made eight bars, a note written on the first step of its eighth bar: silent on the studio's engine from step 4 to 100 and heard at step 112 and after; saved, read back (eight bars, the note, nothing put right), loaded into the party's engine and heard there on its eighth bar; written to an empty cartridge: eight bars, the note on step 112, and the file the same. A song of sections VERSE and DROP: every synthesizer's and the drum machine's screen says SECTION VERSE, then SECTION DROP once DROP is chosen on ARRANGE, and a note and a hit written then go into DROP and not VERSE. A found bass cartridge into SYNTH 3: poured into the lead track, every note and its sound, the bass track untouched, the cartridge still a bass one, the slot in the lead's colour, SYNTH 3's keys moved to its notes; a found lead cartridge into the stage's bass keyboard: poured into the party's bass track on the bar line, the lead's untouched. The god mode panel's three lines and its two entries. In Rust (`tests/eight_bars.rs`): a track of eight bars with hits on its first bar's second beat and its eighth bar's second, beside a one-bar kick, gives exactly those hits, twice round, each within two samples of its step; the song's step counts to 120 and goes round. The old tests that knew the switching keyboard were made to know the synthesizers (`test_the_studio`, `test_mute_and_solo`, `test_slamming_cartridges`, `test_the_stage`, `test_synth_keyboard`, `test_wipe_and_length`, `test_the_sidekick`, `test_another_place`...). The two guided recipes still play through from their first step to their last with real presses (`test_the_house_guide`, `test_the_sidekick`); none of their steps was at the keyboard, and their SOLO and MUTE things to try are at the three synthesizers now in place of the keyboard.

**What it costs**, in the studio with the full crowd behind the glass (`--arg rave-measure`, `res://dev/rave.tscn`, a seed of 3, 600 frames, hidden window at 1280 by 720; standing at the master's table facing the glass, and near the window facing the back):

| | Before (one keyboard, the drum machine at the window) | Three synthesizers, at first | After |
|---|---|---|---|
| Facing the glass: a frame | 14.09 ms | 17.34 ms | 14.77 ms, and 14.66 again |
| Facing the glass: draw calls | 4355 | 5335 | 4493 (+3 %) |
| Facing the glass: the renderer, on the processor and the card | 3.83 and 4.76 ms | 4.73 and 3.99 ms | 4.08 and 5.20 ms |
| Facing the back: a frame | 5.70 ms | 8.34 ms (the lamps already out) | 6.91 ms |
| Facing the back: draw calls | 1662 | 1991 (the lamps already out) | 1876 |

About 0.6 ms a frame more facing the glass (4 %), 1.2 ms facing the back, where SYNTH 2 and SYNTH 3 and the drum machine are near the camera. Two things paid for the two synthesizers more: for the two synthesizers more: the lamp every instrument hangs five metres up (`GearLook.lamp`, for the hall) is over the studio's roof, which shadows it, so it lit nothing in here and drew its shadows every frame (the picture is the same within 2 % on every pixel without it): the studio puts out every instrument's lamp over its roof; and the screens of the synthesizers and the drum machine that nobody is at are drawn one frame in three, by turns (`GearScreen.every`, `Studio.SCREEN_EVERY`), every frame at the one played.

**For the user's phone.** The clip `.shots/clips/synth-eight-bar-loop.mp4` (33 s): the house loop playing in the studio, the player comes in at the door between SYNTH 2 and SYNTH 3, turns to face the row of synthesizers along the window and walks along behind it to SYNTH 1; its red button twice ("WIPE SYNTH 1?": the house bass gone, the drums, keys and lead playing on), LENGTH and 8, a bass line written by steps over the eight bars (A, A, F, F, C, C, G, G on the offbeats), the loop heard to its end with BAR going to 8/8; then up and back from the row, the three synthesizers in view, each its own. Its presses are `dev/synth_clip.input` (`src/studio/CLAUDE.md` has the command). Stills in the worktree's `.shots/synths/`: the studio from above, the row of synthesizers from the master's table and from the door, SYNTH 1 asking before it wipes, SYNTH 1 with eight bars written, the drum machine with eight, SYNTH 2 naming the INTRO of a song of sections, a lead cartridge in the stage's keys keyboard, the god mode section, the house book taken from the moved stand.

**Decisions the user might overturn.**

- **The names**: SYNTH 1, 2, 3, numbered, not BASS, KEYS, LEAD (a synthesizer has no fixed role), in their starting tracks' colours. The TRACK light and the screen still say the engine's track (BASS TRACK), which is how ARRANGE names its rows; ARRANGE does not say SYNTH 1.
- **The layout**: the row along the window, in the back row's order; the drum machine moved beside the sofa (it did not fit at the window beside SYNTH 3 with the YOURS bay reachable); the book stand left of the sofa, the floor lamp beside it.
- **Three, not more**: a fourth is a seam (below).
- **REC is armed per track** in the song player; the flat groovebox, the Lug and the Crank keep the old REC for every track.
- **Eight bar buttons in two rows of four**, 1 to 4 up the panel, on the keyboards and the drum machines, the stage's too (the stage's keyboards and drum machines are the same classes).
- **The flat groovebox stays at four bars**, and a progression at four chords.
- **Any synth cartridge into any keyboard on the stage too** (the keys keyboard takes a lead cartridge); slots lit in their track's colour, "ANY PART".
- **The keys move to a poured cartridge's notes** when they are off the ends.
- **The studio's lamps over the roof put out**, and **the screens of the instruments nobody is at drawn one frame in three**.
- **The god mode section** "The studio's synthesizers": a line each, every loop's bars at once, every REC at once.

**A fourth synthesizer, and more: the seam.** `Studio.SYNTH_TRACKS`, `SYNTH_TITLES`, `SYNTH_NAMES` and `SYNTHS_AT` are the list: a fourth would be a line in each (`&"keys_3"`, "SYNTH 4", `studio_synth_4`, x 3.45 at the window), and `synth_4` with `GuideStep.GEAR`. The engine and the file allow it: a song saves and reads any track by its id, the renderer plays it, a cartridge pours into it (the stage's second keyboards do, on `keys_3`). But the studio's engine hears only the right side of the stage's sets (`side`): the first and third sets' synth tracks (`bass_3`, `keys_3`, `lead_3`) are heard in the studio, the second and fourth's are not without the studio's engine hearing both sides. And the game's music code beyond the instruments knows only the first set's three: FROM A LOOP (`SongShapes._mute`) shapes only the first set's tracks, so a fourth synthesizer's loop would play through every section of the shape; the studio laptop keeps only the first set's empty synth tracks at the progression's length (`_fit_empty_tracks`); the guided recipes' facts, the flat groovebox and the easy machines read the first set. Those are the laptop's and the easy machines' (outside this package): a fourth is cleanest after package B (the easy machines writing into a synthesizer by its track) and with FROM A LOOP taught every set.

**Edits outside the territory.** `src/main.gd` (the stage's keyboards made without a list of what their slot takes; the studio's gear list from `studio.synths`); `src/core/controls.gd` (`bars_5` to `bars_8` on the number keys); `src/ui/panel_layout.gd`, `groovebox_panel.gd`, `panel_painter.gd` (the flat groovebox kept at four bars); `src/guide/guide_step.gd`, `sidekick_voice.gd` and `guides/house-loop.json` (`synth_1` to `synth_3` in place of `keyboard`: the gear a step can name, where the box sits, the SOLO and MUTE tries); `dev/chords.gd` (comments); `src/music/music.gd` (`arm`, `records`, the takes); `audio/core/src/params.rs`, `controls.rs`, `song.rs`. New: `tests/test_synthesizers.gd`, `audio/core/tests/eight_bars.rs`, `dev/synth_clip.input`.

**What could not be verified.** Nobody has played it by hand: whether three synthesizers along the window read as a producer's room to the user, whether SYNTH 1 to 3 are good names, whether eight small bar buttons in two rows are easy to hit with a real mouse (they are 5.4 by 3.2 cm on the keyboard, 5.2 by 3 on the drum machine), whether the drum machine is easy to find beside the sofa, and how the moved book stand feels when the house recipe is started from its book. The section box was only seen in stills. Nobody has heard the eight-bar loop in the clip but by its numbers.

**What the engine lacked.** Nothing for this package: eight bars was a size.

### B. Easy machines write notes

- [ ] The Lug, the Chord Bar and the Crank write plain notes into their synthesizer, and their sound; the Bop Pot into the drum machine, all eight drums or the held blob's. Over what is there; nothing rewrites itself later. `ChordPart` becomes a way of writing notes, not a part that stays alive. OWN goes.
- [ ] Songs and cartridges made before keep playing as they did.

### C. The piano roll

- [ ] On every synthesizer: the loop's bars on a big screen, the key's notes marked (never hiding the others), notes drawn, moved, lengthened, deleted, velocities, chords stacked, copy and paste of a bar, a four-bar loop made as in Ableton, with the pointer. Research how Ableton's piano roll and the hardware the user knows (Polyend Play+, Roland Fantom) do it first.

### D. The synthesizer as a synth

- [ ] Presets by family (bass, keys, pads, leads, plucks, brass and more), browsed fast, heard as they are browsed; every knob on pages that read like a synthesizer's; big screens and knobs, dream hardware ("we're not limited by real hardware limitations").

### E. The cable

- [ ] A real cable from each easy machine to the real instrument it writes into, carried and plugged into any of them; plugged into its usual one at the start; what an easy machine is plugged into always readable.

### F. The easy machines, redesigned as inputs

- [ ] The Bop Pot, the Lug, the Chord Bar and the Crank look and feel like inputs plugged into a real instrument, sending it notes: what each will write over, and where, plain before it is pressed (the Bop Pot's blobs above all). A design pass first, with pictures for the user on their phone before the build.

### G. Sections: copies and shared loops

- [ ] On ARRANGE, a track of a section can copy another section's loop ("take from") or share it (the same loop, changed in one, changed in both), with a UX that makes plain which tracks share and with what. After iteration 14's packages B and C (ARRANGE's lanes and chores).

### H. The kickoff tutorial: the simplest effective house song

- [ ] A guided recipe (`guides/`, the system of `docs/specs/15-guided-recipes.md`) that builds the simplest effective house song through the whole composition loop: the easy machines plugged into the real instruments, a tweak in a synthesizer's piano roll (a chord voiced), the studio's master, sections on ARRANGE (drums alone, the bass in, a break, the drop), a loop copied and one shared, a knob automated. By the book, then yours. It is the game's first tutorial; more complex ones come later. Plain instruction text: the user writes the voice. Replaces iteration 14's package E.

## For every package

Read the root `CLAUDE.md`, `docs/instruments.md`, this spec, and the `CLAUDE.md` of every area touched (`src/music/`, `src/gear/` and each instrument's directory, `src/gear/laptop/`, `src/studio/`, `src/cartridges/`, `src/guide/`, `audio/` if the engine is touched, `tests/`, `tools/`). Never play sound, never open a visible window or pass `--visible`, never run `tools/play.sh`, leave `.claude/worktrees/` alone (above all `play/`), never write in `my_levels/`, all art is code, no GPL. One plain command per shell call. Tests through the real game; `tools/check.sh` passing; an "As built by package X" section here; gotchas in their area's `CLAUDE.md`; a Status line in `docs/roadmap.md`.

## Status

- 2026-11-29: written from the user's answers; starts after iteration 14's package C.
- 2026-11-29: package A (a synthesizer is one track) done on its branch (`worktree-agent-aad151cff39682ecb`): three synthesizers in the studio, each its own track; its red button, LENGTH and REC its own; loops up to eight bars; the section on every real instrument's screen; any synth cartridge into any synthesizer. See "As built by package A".
