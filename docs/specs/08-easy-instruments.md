# Iteration 6: easy instruments and the song's chords, in the studio

Started 2026-11-27, on the user's word, after they rated every proposal on the listening page (84 keep, 4 improve; `auditions/feedback.json`).

## What the user said

> "I feel we should start a new iteration to make the chord progression changes we discussed and build the easy instruments: Chord bar, Lug, Bop Pot and Crank."

> "At the end of this iteration I should be able to ignore the party, go to my composition room, and use this instruments to make a cool house or lofi song. We might need to include the laptop in there for chord progressions?"

> "In a next iteration we'll see how to transfer that from the composition room to the actual party, I don't care about that now, I want to be able to chill in the room and make music with all my instruments"

On the sounds: "I love all the sounds, some of them sound very similar, but that's okay, that's the same experience while a listen presets of ableton, that's good, we will hand a lot of presets to the user, some will be very uniq and rare, other common, it's part of the progression."

On the Chord Bar's design (rated "improve"): "I absolutely love, basically perfect, i would like to see the keyboard notes so even for someone with deep music theory knowledge using it having fun can say, oh yea that's the chord that's exactly what it's sounding".

How we got to the chords, in the user's words (the whole thread is in `docs/vision.md`, "Where the easy instruments get their chords"):
- "maybe the chord progression is something you can always easily define or inject into this easy instruments, so you can quickly say, use this progression or use the song progression, or use this random progression I want to make right now"
- "a similar button and UX in all this instruments that says: Chord Progession."
- "if the chord progression is of the SONG, maybe it should not be in the keys instrument, the more global thing is the laptop I belive, feels it should be there."
- "I don't like the DICE" (rolling a random progression).

And from earlier the same morning: cartridges and the rack are set aside for now. "Making songs just with instruments and arranging in the laptop feels way more fun and natural in this stage."

## The goal, and the test

The user walks into the studio and stays there. Using only the instruments in it, they make a loop that sounds like a real house or lo-fi track: drums, a bass line, chords and a melody or arpeggio, over a chord progression they chose. The party is ignored: nothing in this iteration needs to reach it.

They judge it by playing. We judge it before handing over by making a house loop and a lo-fi loop in the studio ourselves, with nothing but the instruments' controls, and putting them on the listening page (package H).

## Decisions taken for this iteration (the user may overturn any)

1. **The song has a chord progression, and it lives on a laptop in the studio.** A progression is one chord per bar, as long as the song's loop (one to four bars). The chords are those of the song's key (the seven built on its notes); playing anything else stays possible on the keyboard. It is saved with the song.
2. **Every chord has one colour, the same everywhere.** Chord 1 is the same colour on the laptop, on every instrument's strip, on the Chord Bar's button and on any screen. Players can read and remember a progression without names; names are printed small for those who want them.
3. **Every easy instrument that plays notes has the same part, labelled CHORD PROGRESSION.** It is the same part on each (built once, like the cartridge slot): a block per bar in the chords' colours, the playing one lit, and one switch, **SONG** (the default: the laptop's progression) or **OWN** (chords of its own). Tapping a block steps it through the chords; on SONG that changes the song's progression, the same as doing it at the laptop. The player can always see which chords an instrument is following. The Bop Pot plays drums and has no chords, so it does not carry it.
4. **What an easy instrument writes follows its chords.** The Lug remembers "the root of the chord on beat one", not "the note A"; when the progression it follows changes, what it plays changes with it. That is the point of the progression being on the laptop: change bar 2 from F to Dm there and the bass, the chords and the arpeggio all go with it. This is saved with the song. When the keyboard or the drum machine edits such a track by hand, the notes are kept as plain notes and the instrument shows that it no longer follows; nothing is ever lost without the player doing it.
5. **No dice for chords.** Progressions are chosen by hand. The laptop offers a handful of named starting progressions per style (lo-fi, house), as presets to pick from, like the sounds.
6. **Tracks.** The engine has eleven tracks and this iteration adds none. In the studio the Chord Bar plays the keys, the Lug the bass, the Crank the lead, and the Bop Pot the drums, beside the studio's keyboard (all three synth parts) and drum machine, which play the same tracks. The pairs are meant: start a beat on the pot and change a hit on the drum machine; write a bass on the Lug and bend a note on the keyboard.
7. **Cartridges are left out.** The new instruments have no cartridge slot. The shelf, the crate and the old instruments' slots stay as they are.
8. **Arranging is not in this iteration.** The result is a loop of up to four bars. Arranging loops into a song with sections on the laptop is the natural next step, after the user has made loops with these.

## For every package

- Read `CLAUDE.md`, `docs/vision.md`, this file, and the "As built" sections named in your package. The instrument designs are in `auditions/2026-11-27-instruments/` (`designs.md`, the `*.sheet.svg` faceplates, the phrase songs under `songs/`): they are the starting point, and the user loved them. Where this file and a design disagree, this file wins (no slots, SONG and OWN instead of a design's own FOLLOW, no dice).
- Standing rules: never play sound; never open a visible window or pass `--visible`; never run `tools/play.sh` or `tools/lab.sh` (the user works on this machine); leave `.claude/worktrees/` alone apart from your own; all art is code; no GPL code; nothing taken from other products but ideas; never write into the user's save folder (`~/.local/share/godot/app_userdata/f-project/`).
- Physical first: real parts you press, turn and slap, the hands going to them, as on the keyboard and the drum machine. For how anything moves or feels, ask how Big Walk would do it (`docs/reference/big-walk.md` if it exists). Funny and alive beats correct.
- Everything that plays or edits goes through the studio's song player (`instrument.music`), never `Music` by name.
- The party room and its lighting are not touched.
- Look at your own screenshots critically and iterate several rounds. Render what your instrument makes (`tools/render.sh`) and read the pictures: nobody can hear it but the user, so the numbers and spectrograms are how you check it sounds right.
- Measure what your instrument costs with the camera in the studio, and write the numbers in your "As built" section.
- **Done means:** tests through the real game; `tools/check.sh` passing (paste its tail); your best ten screenshots copied to the scratchpad folder named in your brief; this file's boxes ticked and an "As built by package X" section (how it works, its ids for `tools/shot.sh`, its keys); `CLAUDE.md` updated (commands, layout, gotchas) in small edits; one Status entry in `docs/roadmap.md`. Commit on your branch when the checks pass.
- **Report back:** how it works and its controls; every decision the user might overturn; each edit outside your territory; what you could not verify; screenshot paths; the tail of `tools/check.sh`.

## Packages

Order: A, B and C start at once. D, E, F and G start when B is merged. H comes last.

### A. The sounds go into the game

The user kept 84 of 88 proposals and wants presets, many of them. Territory: `patches/`, `kits/`, `auditions/`, `tools/make_songs.py` and `tools/make_cartridges.py` if they need it, the tests of patches and kits.

- [x] Every kept sound and kit from `auditions/2026-11-27-sounds/` and `auditions/2026-11-27-wavetables/` becomes a game patch or kit, named as on the page, so the keyboards' SOUND buttons and the drum machine's kit knob offer them in both rooms. Where a proposal replaces a game sound ("replaces" in its batch), the user's "keep" means take it, but keep the old one under another name unless it is the same sound.
- [x] Fix the ride: the user's note on `brush-kit` ("sound pretty awful specially the ride") and `lofi-ride` ("same as brushes, i think it's the ride sounds awful"). Make a ride that sounds like a real brushed or lo-fi ride, show it on the listening page beside the old one (a small new batch, `.now.mp3` against the old), and use it in the game.
- [x] `hum-pad` ("sounds pretty much the same as drift pad"): the user said similar is fine; move it a little further from `drift-pad` so both are worth having.
- [x] Order the lists so that browsing them is pleasant: by kind of sound (basses together, pads together), common ones first. Patches may carry a word for how rare they are if that is cheap; nothing uses it yet.
- [x] The shipped songs and cartridges sound as they did unless a sound they use was meant to change.

#### As built by package A

**What went in.** Every proposal the user kept is a game patch or kit now, and so is everything sent back to be improved, made again: 98 new patches (69 synth sounds, 36 from the first batch and 33 wavetable ones; 29 drum sounds, from the kept kits and the new rides batch) and six new kits. The game has 149 patches (90 synth, 59 drums) and 12 kits; the keyboards' SOUND buttons, the drum machine's SOUND and KIT knobs and the flat groovebox offer them all, in both rooms, as they read the folders.

- **Names are the page's** (the name in each proposal's patch file): "Thumb upright", "Kalimba, again", "Chord memory, warmer", "Deep kick, lighter", "Chip lead, duty flip". Nothing that was in the game was renamed, so every song and cartridge still finds the sound it names.
- **A proposal that replaces a game sound** comes in beside it under its own name, and the old one stays under its own (the "other name" of the spec). Where two kept proposals replace the same sound (Mellow bass by Thumb upright and Warm wave bass; Sub bass, Deep stab, House organ, Warm pad, Short pluck and Dub bell likewise) both are in. The new one is *used* where a kit names the old: the **Deep** kit has Deep kick, lighter and House ride (the first batch's "Deep, lighter" kit is that, so it is not a kit of its own) and the old Deep kit is kept as **Deep, heavy**; **Dusty** and **Tape** ride the new Lo-fi ride instead of Dusty ride. Songs and cartridges carry their own values, so a replaced synth sound is not swapped in them (see below).
- **New kits**: Vinyl (with the new Lo-fi ride instead of the first try), Brushes (made again, below), Warehouse, Hand percussion (as heard: Deep kick and Ride), Chip, and Deep, heavy.
- The first batch's synth patches were made before the wavetable: in the game they list its fifteen `wave_*` knobs at their defaults (the same sound), as every synth patch must. The old batch scripts accept their own names being the game's now (`ADOPTED` in their `make.py`).

**The rides.** The cymbal the engine had could not make a ride: six square waves through one band with one decay. Read as numbers, the first tries were a buzz that never changed while it faded: the same partials standing 25 to 40 dB over their neighbourhood at 30 ms and at 600 ms, the spectrum's centre at 4 to 4.5 kHz from the strike to the end, every band falling 20 dB in the same 0.75 to 0.95 s, and no attack at all (as loud in the first millisecond as 50 ms later). A real ride has a stick's tick, a ping of partials that ring, a wash that loses its highs first and a centre that falls. So **the cymbal track has six more knobs** (`drums::Cymbal`, `CymbalParam`); at their rest values it is the old cymbal to the bit (a Rust test compares the two sample for sample, and every shipped song and the old cymbals rendered byte for byte as before):

| Knob | Range (rest) | What it does |
|---|---|---|
| `ping` | 0 to 1 (0) | The ring of the struck metal: eighteen partials that do not line up (two quiet ones low for the hum, a dense cluster round the ping), each beating a few hertz against a twin, the higher ones dying sooner. Struck at once; a hit while they ring adds to them. |
| `ping_pitch` | 300 to 8000 Hz (3000) | Where the cluster sits: a bell low, a ride's ping high. |
| `ping_decay` | 0.1 to 10 s (3) | How long the main partial rings, to fall 60 dB. |
| `tick` | 0 to 1 (0) | The stick: a few milliseconds of noise round 4 kHz on the front. |
| `swell` | 0 to 0.25 s (0) | The wash blooms over this long after the strike (from where it was, so a hit while it rings never dips), and the tick is spread over as long: a brush. |
| `darken` | 0 to 1 (0) | The wash loses its highs as it fades: its cut falls with its level, an octave by -20 dB at full. |

The two rides (patches in `auditions/2026-11-27-rides/`, copied into `patches/cymbal/`):

- **Lo-fi ride**: a ride off an old record, under the lo-fi master's 6.5 kHz. A ping round 2.8 kHz, the stick's tick (the first millisecond 8 dB over what follows), a short wash that darkens (above 10 kHz it falls 40 dB in 1.1 s, 600 Hz to 1.5 kHz in 1.6 s), its centre falling from 4.5 to 3.1 kHz. In the Dusty, Tape and Vinyl kits.
- **Jazz ride**: struck with a brush, for the Brushes kit. Darker and washier, a softer, lower ping (2.6 kHz), a soft strike that blooms (from -35 dB in the first millisecond to -32 at 60 ms, with a dip of 5 dB between), three seconds of wash.

Each was rendered and read over five rounds (a hit alone, through a script of each band's decay, the spectral peaks and how far they stand out, and the spectrum's centre over time, kept in the session's scratchpad, not the repository; and the batch's phrases, as numbers and spectrograms): the first ping had a handful of partials whose two lowest rang on at 1.1 and 1.7 kHz as a bell for four seconds (moved down to a quiet hum at 0.17 and 0.29 of the ping, the cluster made denser), the darkening was too strong (the centre ended at 1.3 kHz), the tick too weak to see, the swell left a dip after it on a stick, and the new rides were 6 to 10 dB louder to the ear than the old (now within 1 dB of what they are heard against).

**The brushes**, around the new ride: the first try's bass drum was the loudest thing in the kit, nearly all of it under 250 Hz (now about half as loud, a little higher, with less click: felt more than heard); the swish is softer and darker and runs on into the next one, so swishes on the eighths blur into a sweep (the snare generator has no slow attack, so it cannot sweep in); the slap is brighter, three bursts; the hat's foot can be heard. The kit and its first try are within 0.4 dB to the ear.

**Hum pad.** Both pads were wide, soft, three detuned copies, as bright, moving slowly with the song. The drift pad stays so; the hum pad is now one voice humming close up: one copy (two beat against each other like a tremolo), a touch of chorus, nearly in the middle (left and right correlate 0.89 above 300 Hz, against the drift pad's 0.55), darker (8 % of its energy over 1 kHz against 19 %), a singer's vibrato (0.13 semitone at 5.2 Hz), the vowel opening and closing every bar instead of every two, less reverb. Same table, same level to the ear as its first try.

**The batch** `auditions/2026-11-27-rides/` ("Made again: the rides, the brushes, the hum pad"), made by its `make.py` in the first batch's way (`tools/audition.sh --render 2026-11-27-rides`): Lo-fi ride (A: Dusty ride, the game's until now, and the first try), Jazz ride with brushes (A: the first try's ride over the same new brushes), Brushes (A: the first try's kit), Hum pad (A: its first try, then Drift pad). The ride phrases play the ride alone for two bars first.

**How the lists are ordered.** Every shipped patch and kit file says what sort of sound it is and how rare (`"group"`, `"rarity"`: common, uncommon, rare). `Patch.library` and `Kit.library` list the shipped ones by group, in the order of `Patch.GROUPS` (bass, keys, organ, chords, pad, pluck, mallet, lead, then the drums' sorts: kick, snare, rim, brush, clap, hat, open hat, shaker, tom, hand drum, wood, ride, crash) and `Kit.GROUPS` (lofi, house, beats, chip), the common ones first in each, then by name; the player's own come after, by name, as before. Common is an everyday sound, uncommon one with character, rare a wild one (the wobbles, the chip sounds, the hoover, the theremin, the alien pad and choir); a replacing sound is as common as what it replaces. Nothing else reads the rarity yet. Synth sounds: 27 basses, 10 keys, 5 organs, 6 chords, 9 pads, 9 plucks, 11 mallets and bells, 13 leads.

**Songs and cartridges.** `tools/make_songs.py` and `tools/make_cartridges.py` were run again. Songs: every synth track lists the fifteen `wave_*` knobs at their defaults and every cymbal track the six new knobs at rest, and the lo-fi and dub songs' cymbal (which plays nothing) is the Lo-fi ride, as the Dusty kit's is; all nine render byte for byte as before (eight bars and the tail), except the lo-fi song's held fill, which lands on the new ride. Cartridges: the ten drum cartridges list the six cymbal knobs; the four from the Deep kit have the lighter kick and House ride (Ride the night plays the ride), the five lo-fi ones the Lo-fi ride (Coffee shop ride plays it). Those changes are meant: the user kept the lighter low end and House ride, and called the lo-fi ride awful. Synth cartridges are unchanged.

**What it costs.** The ping is 36 resonators on one voice, worked out only while it rings, and the darkening a filter worked out again every 32 samples. Eight bars of the lo-fi ride's phrase and its tail (24.6 s, the ride ringing all through) rendered in 458 ms against 405 ms on Dusty ride, best of five, alternating, on a busy machine (load 6 to 9): about 2 ms a second of sound, 0.2 % of a core, what one synth voice costs. A cymbal patch with the new knobs at rest costs what it did. The 98 new patch files are 98 KB.

**Edits outside the territory.** The engine: `audio/core/src/params.rs` (`CymbalParam`, the cymbal kind's table), `drums.rs` (`Cymbal` and two unit tests), `engine.rs` (the cymbal track plays a `Cymbal`), `lib.rs` (the export), `audio/core/tests/drums.rs` (three tests of the ride). The game: `src/music/patch.gd` and `src/music/kit.gd` (group and rarity read, written and shelved), `tests/test_music_drums.gd` (the brush kit loads, pings and is heard), `tests/test_song.gd` (the lists are shelved, the kept sounds are there). `songs/` and `cartridges/` made again. In the old batches only the name check of their `make.py`. Docs: this section, a line in the iteration 2 spec, `CLAUDE.md`, `docs/roadmap.md`.

**Decisions the user might overturn.** Changing the engine for the ride (the brief kept it to patches; with the old cymbal a ride could not be made, see above); the six knobs and their names; the partials, made up, not measured from a cymbal; that the cymbal alone gets them, not the hats. Names as on the page, ", again" and all, and nothing renamed. Old sounds kept beside the ones that replace them, both "common"; both replacements kept where two replace one sound. Replacing sounds used in the kits but not swapped into songs or synth cartridges. The Deep kit taking House ride as well as the lighter kick, and the old Deep kit kept as "Deep, heavy"; Hand percussion kept as heard. The groups, their order, and every rarity. The brush kit's other four sounds made again though only the ride was named. The hum pad as one voice. The batch dated 2026-11-27 like the others (it is listed third), its ride phrases with the ride alone first, and A going through three takes on two of them.

**What nobody has verified.** Nobody has heard any of it: whether the new rides sound like rides (a stick and a brush on metal), whether the ping's beating reads as shimmer or as a wobble, whether the brushes sound like brushes, whether the hum pad now stands apart from the drift pad. The page with the new batch was checked with `--check`, not opened.

### B. The song's chords, and the CHORD PROGRESSION part

The foundation the other packages build on. Territory: `src/music/` (the song's progression, the chords, what an instrument writes against them), a new reusable part in `src/gear/`, the studio's layout in `src/studio/studio.gd`, tests.

- [x] The song's progression as data: a chord per bar (a degree of the song's key; colour or extensions, if any, as you see fit), saved in the song file and read back, set and read through the song player (`Music`'s interface style: a setter that tells the world, a signal when it changes). Changing the song's key moves the chords with it.
- [x] The chords' colours, one per degree, in one place every piece of gear reads. Chord names for those who want them (with the right letters for the key: Dm7, not "ii7"), the notes of each chord, and good voicings (the notes move as little as possible from the last chord, the root low under them).
- [x] Parts written against a progression: what an easy instrument plays stored as roles of the chord (the root, the third, the fifth, an octave up, a note leading into the next chord...), turned into the track's real notes for the chords it follows, and written again when those chords change. Saved with the song. When a track is edited by hand (the keyboard, the drum machine, the booth), it becomes plain notes, and whoever shows the part says so. Decide where this lives and how an instrument uses it; the Chord Bar, the Lug and the Crank (D, E, F) all will.
- [x] The CHORD PROGRESSION part (a `GearPart` or a few, like `GearSlot`): a block per bar in the chords' colours with the playing one lit, the SONG / OWN switch, tapping a block to step through the chords, the chord's name small on its block. Ids for `tools/shot.sh` under the instrument's name (`lug/progression:2`...). It must read well in the focused view and from across the studio.
- [x] The studio's layout for what is coming: places for the laptop and the four instruments, each with room for the player to stand at it and for the camera. The studio may grow (it sits behind the party's +Z wall); the window onto the party, the door, the sofa and what is already in there keep working. Package C builds the Bop Pot at a place of its own choosing; move it to yours when you merge, or tell the lead where it goes.
- [x] A test instrument or a dev scene is enough to show the part working; the real instruments come in D to G.

### C. The Bop Pot

The design: `auditions/2026-11-27-instruments/designs.md`, "3. BOP POT". It plays the studio's eight drum tracks and needs nothing from B. Territory: `src/gear/pot/` (or a name you choose), its tests, its grooves as data (written by a script in `tools/`, like the found cartridges), one constant in `src/studio/studio.gd` for where it stands.

- [ ] The pot, the four blobs (BOOM, TAK, TSS, SHAKE: slapped in and out, squashing and wobbling back), BUSY 1 to 5, FEEL, STYLE (LO-FI and HOUSE first; BOOM BAP and BREAKS if they come out as good), KIT, the FILL mushroom, the ring of lights showing the bar and where each blob plays, PLAY.
- [ ] Every groove written by hand, five per style, each one something a drummer would play (the user is a drummer). A change lands on the next bar line, never in the middle.
- [ ] It and the studio's drum machine are a pair: whatever the pot makes, the drum machine shows hit by hit, and a hit changed there is kept (the pot then shows that the beat is its own).
- [ ] No cartridge slot.

### D. The studio's laptop: the song's progression

Starts when B is merged. Territory: the laptop in the studio (in `src/gear/laptop/` beside the party's, sharing its look), its tests.

- [ ] A laptop in the studio that plays the studio's song (it is not the party's effects desk; whether it also has effects is your call, and not needed). On its screen, big: the song's progression in the chords' colours, the playing bar lit, the chord names, and the notes of each chord on a small keyboard.
- [ ] Making and changing the progression there, by hand: tapping or typing a bar's chord, the progression's length (one to four bars, with the song's loop), and a handful of named starting progressions for lo-fi and for house, chosen by hand (the N5 phrases have some: "Two cups", "Top four").
- [ ] Whatever the studio lacks today to start and shape a song from there: its key, its tempo, starting again empty, play and stop. Check what the studio's instruments already offer before adding.
- [ ] Changing the progression on the laptop moves everything that follows it (B's parts), on the next bar line or at once, as sounds best; say which.

### E. The Chord Bar

Starts when B is merged. The design: "1. CHORD BAR". It plays the studio's keys. Territory: `src/gear/chord_bar/`, its tests.

- [ ] Seven fat chord buttons in the chords' colours (each with its word for how it feels, its name small), COLOUR, RHYTHM, the STRUM strip, HIGH / LOW, PLAY, REC, the CHORD PROGRESSION part (B).
- [ ] The user's note: show the notes of the chord playing on a small keyboard, "so even for someone with deep music theory knowledge... can say, oh yea that's the chord".
- [ ] Pressing a button plays that chord. With REC on, on SONG, what is pressed in a bar becomes that bar's chord in the song's progression (so the Chord Bar is the friendly way to write it, and the laptop shows the same); on OWN, it becomes the Chord Bar's own.
- [ ] Its rhythms written as notes against B's parts, so they follow the chords.

### F. The Lug

Starts when B is merged. The design: "2. LUG". It plays the studio's bass. Territory: `src/gear/lug/`, its tests.

- [x] THE KNOB (SUB, ROUND, PLUCK, RUBBER, GROWL: about fifteen engine knobs along one path that sounds good everywhere, a helping wheel in the game), the eight note pads (the chord's notes, HOME brightest, and two leading into the next chord), GROOVE (HOLD, BOUNCE, WALK, OFFBEAT), PUMP, OCTAVE, the strip screen, PLAY, REC, the CHORD PROGRESSION part (B).
- [x] The hand round the dinner-plate knob, the arm winding up like a rubber band.
- [x] What it writes follows its chords (B).

### G. The Crank

Starts when B is merged. The design: "10. CRANK". It plays the studio's lead. Territory: `src/gear/crank/`, its tests.

- [ ] The crank (turn it and the arpeggio plays on the song's grid; stop and it stops on the next step), the pin drum under glass, SHAPE (UP, DOWN, UP-DOWN, BOUNCE, DICE as the design has it (a new order of the notes each bar, not of the chords), PINS), RATE, RANGE, GATE, SWING, SOUND, PLAY, REC, the CHORD PROGRESSION part (B) in place of the design's FOLLOW and CHORD pads.
- [ ] How the arpeggio is played (written into the pattern as notes against B's parts, or an arpeggiator in the engine, exact to the sample): your call, measured and reported. The design notes that a live arpeggio played by the game is only as exact as an audio block.

### H. The proof: two loops made in the studio

Last, when everything above is merged. Territory: a new batch in `auditions/`, a script, its screenshots.

- [ ] Make a house loop and a lo-fi loop in the studio with nothing but the instruments' controls (scripted with `tools/shot.sh --input`, or a test that presses real parts): the progression on the laptop or the Chord Bar, a beat on the Bop Pot, a bass on the Lug, an arpeggio on the Crank, a sound or two from A. Render them and put them on the listening page with a short note of what was pressed, so the user hears what the instruments make before playing them.
- [ ] Write down every place where making them was awkward, slow or impossible: that list is for the user and the next iteration.

## As built by package B

The song's chords, the parts written against them, the CHORD PROGRESSION part, and room in the studio for what comes next. Everything here plays through the song player it is given (`instrument.music`), never `Music` by name.

### In short, for D to G

```gdscript
# The song's progression: a chord a bar, as degrees of the key (0 is chord 1).
music.set_progression(Progression.new([1, 4, 0, 5]))   # ii V I vi: Dm G C Am in C major
music.set_chord(2, 3)                                  # bar 3 becomes chord 4
music.chord(-1, Chord.WARM).name()                     # the chord heard now: "G7"
music.chords_changed                                    # the progression or the key changed

# The Lug: the root on beat one, the fifth on the and of two, over the song's chords.
var part := ChordPart.new()            # SONG: follows the song's progression
part.low = 36                          # its roots sit from C2 up to B2
part.add(0, ChordPart.ROOT, 110, 3)    # step 0: the root, velocity 110, three steps long
part.add(6, ChordPart.FIFTH, 96, 2)    # step 6 (the and of two): the fifth
music.set_part(music.song.track_index(&"bass"), part)
# The bass now plays D2 A2 | G2 D3 | C2 G2 | A2 E3, and whatever the chords become.

# The CHORD PROGRESSION part on the instrument: blocks, SONG/OWN, found by id.
var strip := GearProgression.new(track)
strip.attach(self, deck, Vector3(0.0, 0.0, -0.2), 0.25)   # tools: tap=lug/progression:2
```

### Where it is

| | |
|---|---|
| `src/music/progression.gd` | `Progression`: a chord a bar, one to four bars, as degrees of the key |
| `src/music/chord.gd` | `Chord`: one of the key's seven chords in a colour: its name, notes, colour on the gear, and voicing |
| `src/music/chord_part.gd` | `ChordPart`: what an easy instrument plays, as roles of the chords |
| `src/music/song_key.gd` | gained `harmony_intervals`, `spelled`, `spell`: the key's letters |
| `src/music/song.gd`, `track.gd` | `Song.progression`, `Track.chord_part`, both in the song file |
| `src/music/music.gd` | `SongPlayer`: `set_progression`, `set_chord`, `chord_bar`, `chord`, `set_part`, `chord_part`, `follows`, `nearest_step`, the signals `chords_changed` and `part_changed` |
| `src/gear/gear_progression.gd` | `GearProgression`: the CHORD PROGRESSION part |
| `src/gear/instrument.gd` | `progressions`, and presses and the wheel handed to them first |
| `src/studio/studio.gd` | the room 3.4 m deeper, and the places of iteration 6's gear |
| `dev/chord_bench.gd`, `dev/chords.gd`, `dev/chords.tscn` | a test bench with two parts on it, standing in the studio |
| `tests/test_chords.gd`, `test_music_chords.gd`, `test_chord_progression.gd` | the data, through `Music`, and the part pressed with real mouse events in the game |

### The song's progression

`Song.progression` is a `Progression`: `chords`, one degree a bar (0 to 6; the player sees chord 1 to chord 7), one to four bars. It loops from the top of the song like a track: the chord on a bar of the song is `progression.at(bar)`. A song without one (every song file before this) has one bar of chord 1, which is not written to the file; otherwise the file has `"progression": [1, 4, 0, 5]` at its top. The Rust reader ignores it.

Degrees, not chords: change the key and every chord moves with it (chord 2 is Dm in C major and Bdim in A minor). A pentatonic key takes its chords from the scale it is cut from (major or minor), so every key has seven. The chords are the key's own, as decided; anything else stays possible on the keyboard.

- `music.set_progression(chords: Progression)`: the whole of it. `music.set_chord(bar, degree)`: one bar; a bar past the end makes it longer, repeating it (`Progression.with_chord`).
- `music.chord_bar()`: which bar of the progression is heard now (the song's bar round its length). `music.chord(at_bar = -1, colour = Chord.PLAIN) -> Chord`: a chord of it, by default the one heard.
- `music.set_key` changes the chords too (they are degrees), and says so.
- Signal `chords_changed`: the progression or the key changed, or a new song was loaded. Every part that follows has been written again by then.
- `Progression`: `size()`, `at(bar)`, `with_chord(bar, degree)`, `resized(bars)`, `copy()`, `same_as()`, `is_plain()`, `to_array()`, `Progression.read(json_value)`.

The length of the progression and the song's loop are separate: a part that follows the progression is written as long as the longer of the two (below), so the song grows with it. D decides what its length control does to the song.

### Chords: names, notes, colours, voicings

`Chord.new(key, degree, colour)`. A colour is how full the chord is, the Chord Bar's COLOUR: `Chord.PLAIN` (three notes), `WARM` (a seventh), `LUSH` (a ninth, with no root in the hands: the bass has it), `FLOATY` (no third: sus2, or sus4 where the second would grind, or stacked fourths on chord 7). `LUSH` leaves out a ninth that would be a half step over the root (chords 3 and 7 of a major key are Em7 and Bm7b5, as the Chord Bar's design has them).

- `name()`: "Dm7", "Bbmaj9", "F#m7b5", "B7sus4", "Am(maj7)", "Caug", "E#dim" (F sharp major has an E sharp). The letters are the key's own: `SongKey.spelled()` spells the key with one letter a degree and its key signature's sharps or flats (D flat major, not C sharp; E flat minor, not D sharp; F sharp major, not G flat), `SongKey.spell(pitch)` any note in it. Also `suffix()`, `root_name()`.
- `number()` 1 to 7, `color()`, `Chord.color_of(degree)`, `mood()` (the Chord Bar's words by degree: HOME, SOFT, DREAMY, HOPEFUL, TENSE, SAD, STRANGE; they fit a major key, E chooses for minor).
- Notes: `note_names()` (["D", "F", "A", "C"]), `tones()` (pitch classes), `intervals()` (semitones over the root), `pitches(low)` (for a small keyboard), `root_pitch(low)`, `step(n)` (semitones to the key's note n steps over the root), `upper()` (what the hands play over the bass).
- `voiced(previous, low, high) -> PackedInt32Array`: the chord's upper notes voiced the way a keyboard player leads them, within `low` to `high`: every inversion as a close stack, and for four notes the drop-2 spread too. The one chosen moves its notes the least from `previous` (each voice to where it has least to go, the top voice counted twice because it is the one heard), keeps away from seconds below the low limits keyboard players keep to (a half step under G3, a whole step under E3), and does not wander off the middle. With nothing before it, the one nearest the middle. `Chord.movement(from, to)` is that measure. Tested: ii V I vi in C with sevenths moves 2 to 4 semitones a change; falling fifths drift a close voicing down, so once a loop it climbs back (about 8); round the loop twice it plays the same voicings.

**The colours** (`Chord.COLORS`, the one place every piece of gear reads): 1 gold, 2 aqua, 3 lavender, 4 green, 5 orange-red, 6 blue, 7 magenta. Bright chords warm, soft ones cool; every pair at least 39 degrees apart in hue (a test holds them over 30), so that they are told apart lit on dark gear, under the studio's warm lamps and from a step away. They are the Chord Bar design's colours, which the user loved, with two changes: chord 2 is aqua instead of the design's peach, and chord 1 is a little yellower and chord 5 a little redder, because peach, gold and orange were three warm colours within 30 degrees of each other and ran together under warm light.

The flat drawing every screen can share: `GearProgression.draw_blocks(canvas, rect, progression, key, playing_bar, colour, bars, followed)` (the blocks as on the part, the bar heard framed) and `GearProgression.draw_keys(canvas, rect, pitches, tint, low, high)` (a small keyboard with the chord's notes lit: the user's wish for the Chord Bar). The dev bench's screen uses both.

### Parts written against the chords: `ChordPart`

What an easy instrument writes is a `ChordPart`: hits as roles of the chord instead of pitches. A synth track carries one (`Track.chord_part`); while it follows, the track's notes are written from it for the chords it follows, and written again whenever they change.

- **What it follows**: `source` is `ChordPart.SONG` (the song's progression, the default) or `OWN` (`own`, a `Progression` of its own). `part.go_own(song.progression)` switches to OWN starting from the song's chords, so nothing is heard to change until a chord is.
- **Its pattern**: `bars` (1 to 4) and `hits`, each a step of the pattern, a role, and the rest of a note: velocity, length, chance, nudge, repeats. `add(step, role, velocity, length, chance, nudge, repeat)` (replaces the same role on the same step), `remove(step, role)`, `hits_at(step)`, `clear()`.
- **Roles**: a number of scale steps over the chord's root: `ROOT` 0, `SECOND` 1, `THIRD` 2, `FOURTH` 3, `FIFTH` 4, `SIXTH` 5, `SEVENTH` 6, `OCTAVE` 7, `NINTH` 8, and on up (`FIFTH + OCTAVE`) or down (`ROOT - OCTAVE`), three octaves either way. The root is placed at `low` or the first pitch above it, so roots stay in a register an octave wide wherever the chords go. `BELOW_NEXT`: a half step under the next bar's root (or, where that half step is where the bass already is, the key's note over it). `ABOVE_NEXT`: the key's note over the next root. `ChordPart.voice(k)`: the k-th note from the bottom of the chord voiced in the part's `colour` within `voicing` (a `Vector2i` of pitches), each bar led from the bar before and the first from the last, round the loop; a voice the chord does not have plays nothing.
- **What it writes**: `render(song) -> Array[Note]`; `bars_over(chords)`: the track is as long as the longer of the pattern and the chords (a one-bar groove over four chords is four bars, a bar on each chord), at most four bars. Each bar's hits are played over that bar's chord; the last bar's next chord is the first's.
- **Through the song player**: `music.set_part(track, part, follow = true)` keeps a copy and writes the notes at once (and the track's length); without `follow` it is kept and nothing is written. `music.chord_part(track)` (the song's own: read it, change a `copy()` and give it back), `music.follows(track)`, signal `part_changed(track)`. Drums cannot follow chords.
- **When a rewrite is heard: at once.** The notes are rewritten the moment the chords change, each step handed to the engine by itself (there is no moment when the track is empty). A bar further on is heard changed when it comes round; the bar that is playing changes for the rest of the bar, while notes it already started ring on to their end. Why at once and not on the bar line: tapping a block should be heard now, like every other edit in this game (a hit on the drum machine, a step on the keyboard), and the bar line would take a handover per part, which the rack and the slots also use (one at a time per track). An instrument that wants a change to land on the bar line (D, for the laptop) can call `set_progression` just before it: at `step_started` of the bar's last step is about right (the engine reads a step ahead).
- **A hand edit makes it plain**: `put_note`, `remove_note`, a length set by hand (`set_length`, `set_track_length`, `set_param("length")`), and recording and rolls (which go through `put_note`) on a following track leave its notes as they are and set `following` false (`part_changed`). The chords changing then leaves the track alone, and the part is kept, so the instrument can show what it was and write it again if the player asks: `music.set_part(track, music.chord_part(track))`. Sound, mute and solo are not notes and change nothing. The red button (`clear_tracks`) takes the part away with the notes, and so does a cartridge poured in (the track is the cartridge's): `Track.clear()` drops it, `Track.take()` copies it.
- **So an easy instrument writes only through `set_part`**, never `put_note`, or its own writing makes it plain. To record hits in time (the Lug's pads with REC), `music.nearest_step(track)` is the step a note played now belongs on (as recording rounds it, swing allowed for; -1 while stopped). Write it into the part once that step has been heard (`step_started`), or the pattern plays it again on top of the hand, and sound the hand's note meanwhile with `preview_note`, which is never recorded.
- **Saved with the song**: a track entry has `"part": {...}` (`to_data()`: source, colour, low, voicing, bars, own, the hits as `[step, role, velocity, length, chance, nudge, repeat]`, and `"following": false` once plain). Its notes are written as well, so the Rust renderer, a song opened somewhere that knows nothing of parts, and every old instrument play them as they are. Loading does not write them again: the file's notes are what plays until the chords next change.
- **Into a cartridge, one day** (the user may want slots on the easy instruments after all): a `ChordPart` holds no pitch and no key, only roles, degrees and a register, so it is data a cartridge can carry and pour anywhere, where it follows that song's chords. How: `Cartridge.Part` gains a `chord_part` dictionary (`ChordPart.to_data()`), written by `CartridgeSlot.capture` when the track follows; `CartridgeSlot._stage` and `pour` put it on the track (`ChordPart.from_data`) and write its notes against the song it is poured into (`render(source)`) instead of fitting the cartridge's notes to the key; the captured plain notes stay in the cartridge too, for instruments and songs that know nothing of parts. An OWN part brings its own chords, as degrees, so they fit the new key as well. None of this is built.

More examples, for the instruments to come:

```gdscript
# The Chord Bar, WARM on LAZY TWO with a strum: the root low under the voices.
var chords := ChordPart.new()
chords.colour = Chord.WARM
chords.low = 40                         # the bass root from E2
chords.voicing = Vector2i(52, 76)       # the hands from E3 to E5 (HIGH / LOW moves this)
for at in [0, 6]:
	chords.add(at, ChordPart.ROOT, 84, 3)
	for k in ChordPart.VOICES:          # a voice the chord lacks plays nothing
		chords.add(at, ChordPart.voice(k), 78 - 2 * k, 3, 100, 6 * k)   # nudged: the strum

# The Crank, UP 1/8 over two octaves of a seventh chord.
var arp := ChordPart.new()
arp.low = 64
var up := [ChordPart.ROOT, ChordPart.THIRD, ChordPart.FIFTH, ChordPart.SEVENTH]
for i in 8:
	arp.add(i * 2, up[i % 4] + ChordPart.OCTAVE * (i / 4), 90 if i % 4 == 0 else 74, 2)

# A bar that walks into the next chord (the Lug's WALK).
walk.add(0, ChordPart.ROOT, 110, 3); walk.add(4, ChordPart.OCTAVE, 90, 3)
walk.add(8, ChordPart.FIFTH, 96, 3); walk.add(12, ChordPart.BELOW_NEXT, 92, 3)
```

Rendered through the dev bench (ii V I vi in C, then i VI iv v in A minor), the parts came out as meant: the bass D A D F# | G D G B | C G C G# | A E A C# (the half steps leading into each next root; in A minor the G# into the A), the sevenths F A C D, F G B D, G B C E, G A C E (one or two notes moving a change), and the arpeggio climbing from each chord's root. `tools/render.sh` of it showed each bar's arpeggio starting from a new root and the loop coming round after four bars.

### The CHORD PROGRESSION part: `GearProgression`

The same part on every easy instrument that plays notes, built once like the slot. On a dark plinth under the caption CHORD PROGRESSION: four blocks, a bar each, each in its chord's colour with the chord's number big and its name small (white letters edged in dark, readable on every colour). The block of the bar heard stands up a few millimetres in full colour, framed in white and pulsing with the beat; the others are a deep shade of their colour. A block past the progression's end is grey with a plus. Beside them the switch, a rocker reading SONG over OWN, tipped down on the one chosen, which is lit (SONG warm white, OWN in the track's colour), with CHORDS FROM over it.

- **A tap on a block** steps that bar to the next chord (1, 2 ... 7, 1); with Shift, back; the wheel either way. On SONG that is `set_progression` (the song's chords, and everything that follows them); on OWN, the part's own chords. A tap on a block with a plus makes the progression that long, repeating it, and changes no chord. While the loop is stopped the new chord is heard on the track for a moment (its root on the bass, voiced on the others), as the drum machine lets a hit be heard.
- **The switch** flips SONG and OWN. OWN starts from the song's chords.
- **Not following** (the notes were written by hand, or the track has notes and no part): the blocks go grey and the caption says NOTES BY HAND, in amber. If the part is there, CHORDS FROM becomes FOLLOW and the switch blinks: pressing it writes the part again over the chords, dropping the hand's changes (the player's choice). On a track with notes by hand and no part, the switch makes a part that holds SONG or OWN and leaves the notes alone.
- **Ids**: `progression:0` to `progression:3` and `progression_source`, under the instrument's name for the tools (`tap=lug/progression:2`, `wheel=lug/progression:0*2`, `tap=lug/progression_source`). `GearProgression.new(track, prefix)` gives an instrument with two of them other ids.
- **On an instrument**: `GearProgression.new(track)` (or -1: the song's progression only, no switch, for the laptop), then `strip.attach(instrument, onto, at, lean)`. It takes the instrument's song player, its parts become the instrument's (`part(id)`, `point_of(id)`), and the instrument hands it every press and turn of the wheel on them before its own `_press` and `_wheel` (`Instrument.progressions`). `show_track(index)` for an instrument that switches tracks; `colour` (`Chord.WARM`...) for how the names are written (the Chord Bar sets its COLOUR here). `size()` is 0.49 × 0.13 m with the switch (0.37 m across without); for a bigger instrument scale the node (`strip.scale = Vector3.ONE * 1.3`). It reads everything from the song player and keeps nothing of its own.
- **For tests**: `says(index)` ("2 Dm7", "+"), `caption()`, `glow(index)`, `playing_bar()` (-1 stopped), `source()`, `chords()`, `following()`, `press(part, backwards)`, `step_block(bar, by)`, `flip()`.
- **Readable**: in the focused view the numbers and names read at a glance; from a neighbour's place (2.5 m) the colours and the bar heard read, the names do not. The parts face their players, so from the sofa and the door they are seen from behind: what reads from across the room is each instrument's own business (the Chord Bar's design has its progression as lights on its back).

### The studio's places

The studio is 3.4 m deeper (`Studio.DEPTH` 10.4: the back wall at z 23.8), and behind the sofa there is a row of five places, all facing the glass like the keyboard and the drum machine, so whoever plays them looks out over the room at the party. A place is where the instrument's origin goes (on the floor, in its middle); it may take `Studio.PLACE` (1.7 m across, 1.0 m deep) round it, and its player stands within `Studio.STAND` (1 m) of its near edge, with the camera above and behind them before the back wall (0.5 m spare behind the player's place).

| | Constant | Origin | Tools' name |
|---|---|---|---|
| The Lug | `Studio.LUG_AT` | (-4.5, 0, 21.8) | `lug` |
| The Chord Bar | `Studio.CHORD_BAR_AT` | (-2.3, 0, 21.8) | `chord_bar` |
| The laptop | `Studio.LAPTOP_AT` | (0, 0, 21.8) | `studio_laptop` |
| The Crank | `Studio.CRANK_AT` | (2.3, 0, 21.8) | `crank` |
| The Bop Pot | `Studio.POT_AT` | (4.5, 0, 21.8) | `pot` |

All are turned by `Studio.BACK_ROW_TURN` (0); the tools' names are constants too (`Studio.LUG_NAME`...). The keys' and the bass's instruments are on the left, the keyboard's side; the pot is on the right, behind the drum machine, its pair; the laptop that holds the chords is in the middle. Package C's pot goes to `POT_AT` at merge. An instrument put at a place should rest with the studio's others while nobody looks at the studio (`Studio._rest_unless_seen` lists the keyboard, the drum machine and the monitors today), its CHORD PROGRESSION part with it. Nothing else moved: the front row, the shelf, the sofa (and the sofa's scripted walk), the tables and the crate; the beams, the cloth on the +X wall and the room's air reach the new back wall. From the door the way is round either side of the sofa (x -2.5 or 4.0) and along behind it (z 20.8); the crate's table stands in that walkway behind the sofa's right end, with a metre to spare. Tested: nothing solid on any place or where its player stands, room for the camera, and the way walked from the door to every player's place on both sides.

### The dev bench

`res://dev/chords.tscn`: the game with a bench at the laptop's place (`dev/chord_bench.gd`, called `bench` by the tools): the song's progression as the laptop will have it (`bench/song:0` to `song:3`, a part with no track), the part as an easy instrument has it for the track chosen with BASS, KEYS and LEAD (`bench/progression:N`, `bench/progression_source`), PARTS (a part on each synth track: the Lug's example with an octave and a lead-in, held voiced sevenths with a strum, an arpeggio up two octaves; and a quiet beat), KEY (the next of six keys), PLAY, and a screen drawing the progression flat with the chord heard and its notes on a small keyboard. Its arguments are at the top of `dev/chords.gd`: `chords-progression=1,4,0,5`, `chords-key=9,minor`, `chords-parts`, `chords-play`, `chords-focus=FRAME`, `chords-track=keys`, `chords-hand=FRAME`, `chords-view=plan|row|across|sofa|beside`, `chords-places`, `chords-strips=N`, `chords-bench=none`, `chords-save=FRAME:PATH`, `chords-measure=FROM:FRAMES`.

```
tools/shot.sh --realtime --frames 240 --arg chords-progression=1,4,0,5 --arg chords-parts \
  --arg chords-play --arg chords-focus=20 --input 120:tap=bench/progression:1 res://dev/chords.tscn
```

### What it costs

Measured in the studio with `dev/chords.tscn` (hidden window, 1280 by 720, the camera in front of the sofa looking at the back row, `chords-view=row`, the studio's song playing three parts and a beat), alternating, three rounds, on a machine busy with other agents' checks (load 7 to 20, so whole frames vary by more than the part costs):

| | Frame (best round) | Draw calls | Nodes |
|---|---|---|---|
| The studio, no bench | 4.6 ms | 125 | 4114 |
| With the bench (two parts, a screen, a table, a shadowed lamp) | 6.0 ms | 226 | 4071 |
| The bench and 4 more parts (as on the four easy instruments) | 6.2 ms | 323 | 4182 |
| The bench and 24 more parts | 8.5 ms | 611 | 4822 |

- **A part costs 16 draw calls and 32 nodes**, and its script about 7 µs a frame (timed alone, `chords-time`: it lights four blocks and sets a material only when what it shows changed, the bar heard and the beat's pulse on that one block; its lettering is written only when the chords, the key or the part change). From the frames, at most about 0.07 ms a part; four of them are within the noise. Most of the bench's own cost is its shadowed lamp and its screen, not its parts.
- **Writing parts again** when the chords change: 1.7 ms for three parts of four bars (a keys part of four voices twice a bar, an arpeggio of eight notes a bar, a bass), on a tap, never every frame.
- Nothing in the engine changed: what follows chords is plain notes there.

### Decisions the user might overturn

- **Degrees of the key only**, as decided: no borrowed chords and no secondary dominants (the N5 "Two cups" changes, with their E7 and C13, cannot be written as a progression; they still can on the keyboard).
- **Chord colours**: the design's, with chord 2 aqua instead of peach, and gold and orange pushed apart.
- **Rewrites are heard at once**, not on the bar line.
- **Any hand edit makes the whole part plain**, a length set on the keyboard included (the studio keyboard's LENGTH sets all three synth tracks). The way back is the switch's FOLLOW, which drops the hand's changes.
- **The red button and a cartridge take the part away**; sound, mute and solo keep it.
- **A part is as long as the longer of its pattern and its chords**, so a one-bar groove over four chords makes the song four bars long.
- **Roots sit in a fixed octave** from the part's `low` (a bass from A1 plays D2 G2 C2 A1 over ii V I vi), not led like the voices.
- **A block past the end lengthens the progression**, repeating it; nothing on the part shortens it (the laptop's job).
- **Tapping steps through the chords** (seven taps round); Shift steps back.
- **A chord is heard when its block is tapped only while the loop is stopped.**
- **The back row**: five places behind the sofa, facing the glass, the room 3.4 m deeper. The other way round (the instruments in front of the sofa, the sofa at the back, as in a control room) would let the sofa see their faces, but it moves the sofa and its walk, crowds the shelf and splits the five with the aisle to the sofa.

### Edits outside package B's territory

- `src/gear/instrument.gd`: a variable `progressions`, a few lines in `press()` and `_mouse_button()` that hand a press or the wheel to a CHORD PROGRESSION part first, and four lines of its doc comment. No new function (it has the linter's 20).

### The limits

- One progression for the whole song (one per rack section is still open).
- A role is always a note of the key, but for the half step under the next root: no blue notes.
- Voicing is a search over close and drop-2 stacks: no wider open voicings, no shells, no doubled notes.
- Roots do not lead: a bass whose `low` is near a chord's root jumps an octave between neighbouring chords.
- `nearest_step` gives the step; holding a recorded hit until its step has been heard is the instrument's to do.
- A handed-over track keeps the part it came with, its notes as handed over until the chords next change.

### What nobody has verified

Nobody has heard any of it: the bass lines, voicings and arpeggios were checked as notes, by reasoning and by a spectrogram. Whether the colours are the right ones for the user, whether stepping through seven chords by tapping is pleasant or tedious, whether a change heard at once in the middle of a bar sounds like a mistake, and whether the back row is a good place to compose in are the user's to say.

## As built by package F

The Lug, at `Studio.LUG_AT` (the back row's left end, facing the glass), plays the studio's bass. Everything it writes is a `ChordPart` given through `set_part`, so it follows the chords: the song's (the laptop's) or its own, on its CHORD PROGRESSION part. It has no cartridge slot.

### In short

| Control | Part id | Key | What it does |
|---|---|---|---|
| THE KNOB | `knob` | drag, wheel, `[` `]` | From SUB through ROUND, PLUCK and RUBBER to GROWL: 56 of the engine's knobs set, 17 of them moving, along one path (`LugPath`, below). Dragged up or to the right is towards GROWL, 250 pixels the whole way (Shift fine); a notch of the wheel a fortieth, `[` `]` a twentieth. Heard at once. The track's sound is then called "Lug, pluck" (the nearest word). |
| GROOVE | `groove:0` to `groove:3` | `1` to `4` | HOLD, BOUNCE, WALK, OFFBEAT: a bar written over the chords, played on each chord of the loop (`LugGrooves`). Pressing one writes it at once, follows the chords from then on, and drops the pads' changes and any hand edits (the player's choice). A bass without a sound of the knob's gets the knob's. |
| Note pads | `pad:0` to `pad:7` | `A` `S` `D` `F` `G` `H` `J` `K` | The chord's notes, low to high: the root (HOME, brightest), third, fifth, seventh, the root an octave up (HOME), the third over it, and in amber two that lead into the next chord (a half step under its root, the key's note over it). Each says its note (D, F, F#...) for the chord heard now. A tap sounds the note over the chord of the step it falls on (`preview_note`: never recorded by the song player). |
| REC | `record` | `R` | The studio's record (`music.recording`, as on every instrument). With it on and the loop running, a tapped pad is written into the bass on the nearest step, in place of what was there (its length and weight kept; a tap of two steps on an empty step), in that bar only, once that step has been heard. The groove then shows YOUR OWN; it still follows the chords. Over notes written by hand the pads write nothing. |
| PUMP | `pump` | `P` | The bass ducks under the kick: the engine's `duck` at 0.6, or 0. The KICK light beside it shows the kick; with PUMP on the whole box dips and springs back on every kick. |
| OCTAVE | `octave:-1`, `octave:1` | `Z` `X` | The bass's register an octave down or up (-1 to 1), written again at once. |
| PLAY | `play` | `Space` | The studio's song. |
| The red button | `wipe` | `0`, twice | The bass goes, and its part with it. |
| CHORD PROGRESSION | `progression:0` to `progression:3`, `progression_source` | | B's part (blocks, SONG / OWN). |

Reaching it: in `res://dev/rave.tscn`, `--arg rave-place=-4.5,0,22.8,0 --input 20:interact` stands the player at it and focuses on it; then `tap=lug/groove:1`, `tap=lug/play`, `tap=lug/knob+` and `wheel=lug/knob*8` (a hand round the knob, the arm winding as it turns) and `tap=lug/knob-`, `key=J`, `key=BracketRight`. A drag of the knob needs a mouse movement with a distance, which `move=` does not send: in screenshot runs turn it with the wheel or `[` `]`. Walking: from behind the sofa, round the side of the Lug nearer the middle of the room (x about -3.3), to z 22.6, then left; `E` focuses. In `res://dev/chords.tscn`, `--arg chords-lug=play` has it playing BOUNCE with PUMP from the start, `--arg chords-view=lug` (beside its player) and `lug_back` (from the sofa's side) look at it, `--arg chords-lug=none` takes it out (for measuring).

Everything on the Lug is heard at once: a groove, the knob, the octave, PUMP and the chord blocks change what plays now, not on the next bar line (the user's leaning, after the Bop Pot). The one wait is a recorded pad, which is written once its own step has been heard, so that the pattern does not play it again on top of the hand.

### The grooves

- **HOLD**: the root, fifteen steps long.
- **BOUNCE**: the root, the octave on the "a" of one, the root, the fifth on three, the octave, the root, and a half step under the next chord's root on the last eighth (the line N5's render was heard with, and kept).
- **WALK**: quarter notes, root, octave, fifth, and a half step under the next root.
- **OFFBEAT**: the root on every "and", between the kicks.

Each is one bar (`ChordPart.bars` 1), so over four chords the track is four bars, a bar on each. A groove is recognised by its hits (`LugGrooves.which`): the screen says which, or YOUR OWN once a pad has changed it, or NO GROOVE.

### Where the bass sits

The key puts it: the roots go from the key's own note (its tonic) placed between G1 and F#2, up an octave (`LugGrooves.low_for`): C2 to B2 in C major, A1 to G#2 in A minor, G1 to F#2 in G major, so the home chord always has the lowest root, and the others climb from it. OCTAVE moves that by an octave. When the key changes the part's register moves with it (`chords_changed`). N5's phrases put their roots the same way.

### The knob's path

`LugPath`: the five sounds are anchors at 0, 0.25, 0.5, 0.75 and 1; between two, each moving knob goes straight, the exponential ones (cutoff, the envelope times) on their curve; the level is set per anchor in decibels, also straight between. The one choice that changes on the way (the second oscillator, a sine and then a saw) changes at RUBBER, where the second oscillator is silent and does nothing to the first (no FM there), so it is never heard. N5's path, as heard on the page, had three such changes in the middle of sounds (a sine becoming a saw at 0.125, the second oscillator dropping an octave at 0.375, a sine becoming a square at 0.625), each a jump in brightness or loudness between two neighbouring points, and its loudness drifted 5 dB (PLUCK -36.5, GROWL -31.3 dBA): this one keeps N5's five sounds as near as one smooth path allows.

| Knob | SUB | ROUND | PLUCK | RUBBER | GROWL |
|---|---|---|---|---|---|
| `osc1_level` (a saw throughout) | 0.25 | 0.8 | 1.0 | 1.0 | 0.62 |
| `osc2_level` (a sine to RUBBER, then a saw) | 1.0 | 0.55 | 0.6 | 0 | 0.62 |
| `osc2_detune` | 0 | 0 | 0 | 0 | 24 ct |
| `fm` | 0 | 0 | 0 | 0 | 0.7 |
| `cutoff` | 240 | 480 | 170 | 380 | 520 Hz |
| `resonance` | 0.05 | 0.08 | 0.25 | 0.6 | 0.4 |
| `filter_env` | 0.4 | 1.2 | 3.6 | 3.2 | 1.4 oct |
| `filter_decay` | 0.25 | 0.4 | 0.4 | 0.22 | 0.35 s |
| `filter_sustain` | 0 | 0 | 0 | 0 | 0.4 |
| `filter_release` | 0.1 | 0.2 | 0.3 | 0.15 | 0.2 s |
| `attack` | 0.004 | 0.005 | 0.002 | 0.003 | 0.005 s |
| `decay` | 0.4 | 0.8 | 0.55 | 0.35 | 0.5 s |
| `sustain` | 0.9 | 0.75 | 0.15 | 0.35 | 0.9 |
| `release` | 0.1 | 0.15 | 0.15 | 0.1 | 0.12 s |
| `vel_tone` | 0.2 | 0.3 | 0.5 | 0.5 | 0.3 |
| `lfo_filter` (sine, on the eighths) | 0 | 0 | 0 | 0 | 0.45 oct |
| `glide` | 0 | 0 | 0 | 0.05 | 0.03 s |
| level | -4.3 | -7.4 | -4.6 | -6.1 | -10.9 dB |

Every other synth knob is fixed (`LugPath.FIXED`: no wavetable, no noise or tine, no sends, the LFO on the eighths), so a sound chosen before on the keyboard does not linger. `pan`, `duck` (PUMP's), `mute`, `swing` and `offset` are left alone.

Checked by rendering (`tools/render.sh`) a bass line alone at 21 points along the path (BOUNCE over ii V I vi in C at 82, as the game writes it), each from a song file, and reading the numbers and spectrograms; in four rounds:

- **First draft**, N5's anchors on a path with no jumps: smooth, but from -38.8 dBA at SUB to -31.1 at GROWL to the ear. The game's own basses in the same phrase (Sub bass, Round bass, Pluck bass, Reese bass) all measure -34 dBA, so that is the level they are set to.
- **Levels per anchor**, and SUB a little brighter (more saw, cutoff 240) so that it needs less gain to be heard, PLUCK a little longer: every one of the 21 points within 1.7 dB to the ear (-32.5 to -34.2 dBA), the brightness (the spectrum's centre) rising from 95 Hz at SUB through 112 (ROUND) and 122 (PLUCK) to 181 at RUBBER and 186 at GROWL, sub energy (under 60 Hz) falling from 13 % to 8 %. No two neighbouring points more than 0.5 dB or 25 Hz of centre apart. PLUCK is the quietest by average (it dies away), with the highest peaks.
- **In the house phrase** (OFFBEAT in A minor at 122, roots from A1): -35.3 to -38.5 dBA along the path, lower because the roots are, smooth.
- **In context**: N5's two phrases with their beat and keys, the Lug's bass put in. Lo-fi (BOUNCE at the five points, two bars each, roots from C2 as the game puts them): the bass -33.0 dBA against -32.3 for N5's path, as much under 60 Hz (9 % against 8 %), a little less from 250 Hz up (3 % against 8 %: ROUND and PLUCK have the sine at the note itself, not an octave up). House (OFFBEAT at 0.3, WALK at 0.7, PUMP on, roots from A1): -38.2 against -36.4, with more sub (39 % against 12 %) ducking under the kick. Within two decibels of what the user heard and kept.

The path in the game was compared with the bench's: the song a test saved with the knob at 0.62 has all 56 knobs as the bench computes them.

The knob reads its place back from the track's sound when a song is loaded (`LugPath.nearest`, the nearest of a hundred points by the moving knobs), if the sound is called "Lug, ..." and is within 0.02 of the path; another sound (chosen on the keyboard) leaves the ring dim until the knob is turned.

### The hands, and the look

- **A hand round the knob** (`LugHands`, a `GearHands` that knows the knob): the knob is not poked by one finger. While it is held, or for 0.45 s after the wheel or a key turned it, the left hand (the right if the left is busy on pads) comes down over the dish, the palm on top, its five fingers on five points round the rim that turn with the knob, the thumb round the near side. Its noodle arm winds up as the knob turns since it took it: the arm's middle coils round where it would be, 4.5 coils a turn, standing out up to 3.4 cm and bunching thicker. Let go, the arm unwinds on a spring (past straight and back, damped 0.22) and the hand spins with it on its way home; the fingers let go and wobble as everywhere else. The other hand taps the pads.
- **The ring of light** round the knob (the game's knob ring, five times bigger) is lit from SUB to where the knob stands, in the bass's colour, and swells (7 %) and brightens with the bass.
- **The box**: a chunky slab 1.06 by 0.76 m, 0.34 thick, tilted 0.3 rad to the player, its faceplate's middle at 0.98 m, on a fat short post with a round foot; a fat blue rubber bumper round its middle and a thinner lip round the faceplate. The bumper glows in its own blue with every bass note, and LUG glows on the back of the box: from the sofa and the door the Lug pulses with the bass. With PUMP on the box dips 1.6 cm on each kick at its loudest and springs back (a little squash), past where it rests and back.
- **The strip screen** (440 by 110 pixels): the chord heard, big, in its colour, the groove and the octave; the bar of the bass being heard as dashes of light, as high as the notes and as long, joined by a thin line, the one sounding lit, the playhead running; the knob's word big for a moment while it is turned; NOTES BY HAND, or PRESS A GROOVE; the red button's question.
- **The lamp** over it casts shadows (of the hands, the knob, the box); nothing lying flat on the faceplate does (`LugBody.flat_shadows`).

### Where it is

| | |
|---|---|
| `src/gear/lug/lug.gd` | `Lug`: what every part does, the keys, recording pads, the knob's sound, reading a song back |
| `src/gear/lug/lug_body.gd` | `LugBody`: the object, where each part is, its lights, the bounce |
| `src/gear/lug/lug_knob.gd` | `LugKnob`: the knob as a part, its ring, its grip points |
| `src/gear/lug/lug_path.gd` | `LugPath`: the knob's path through the engine's knobs |
| `src/gear/lug/lug_grooves.gd` | `LugGrooves`: the four grooves, the pads' roles, the register, recording into a part |
| `src/gear/lug/lug_hands.gd` | `LugHands`: the grip and the arm winding up |
| `src/gear/lug/lug_screen.gd` | `LugScreen`: the strip screen |
| `tests/test_lug.gd` | 14 tests through the real game |

### What it costs

Measured in the studio with `dev/chords.tscn` (hidden window, 1280 by 720, `chords-view=row`: the back row from the front of the room), the studio's song playing the Lug's BOUNCE in both (with `chords-lug=play`, and with the Lug taken out, `chords-lug=none`), three rounds alternating, the machine busy with other agents (load about 3.7):

| | Frame (mean of three, best) | Draw calls | Nodes |
|---|---|---|---|
| The studio without the Lug | 5.6 ms (5.0) | 125 | about 4000 |
| With the Lug | 5.9 ms (5.2) | 185 | about 4170 |

About 60 draw calls and 170 nodes, and about 0.3 ms a frame within the noise. Two rounds of trimming got there: its first build cost 125 draw calls (24 ridges on the knob each a mesh, now one multimesh; and everything on the faceplate drawn again for the lamp's shadow, now only the knob, the box, the bumper, the post and the hands are). What it does every frame is cheap: whether the sound is the knob's and which groove plays are worked out only when the song changes, the pads' names only when the bar, the chords, the key or the register do. Writing the part again (a groove, a pad recorded, a chord block) is B's `set_part` (B measured 1.7 ms for three parts), on a press, never every frame. It rests with the studio's other instruments while nobody looks at the studio.

### Decisions the user might overturn

- **The path** (the table above): its five sounds, the level of each by the A-weighted measure the game's basses use, the second oscillator a sine at the note (not an octave up as in N5's ROUND, so the Lug has more weight under 60 Hz), the reese and the wobble only in the last quarter, the LFO on the eighths. The knob also sets the track's level, so a level set on the keyboard is lost when it is turned.
- **The drag**: up or right towards GROWL, 250 pixels the whole way, not round and round the knob.
- **BOUNCE, WALK and OFFBEAT as N5 wrote them**; HOLD a root of fifteen steps. Grooves are one bar, played on each chord.
- **The pads**: root, third, fifth, seventh, octave, tenth, and the two into the next chord; a seventh on a pad even though the chords are triads; the third over the octave as the sixth pad.
- **Recording replaces** what is on the step and keeps its length and weight (the rhythm from the groove, the notes from the pads), in that bar only; on an empty step it writes a short tap. Pads do not record over notes written by hand. REC is the studio's own (shared with the keyboard and the drum machine).
- **A tap sounds two steps** (an eighth): pads are struck, not held, so a long press does not hold the note.
- **The register from the key** (the tonic between G1 and F#2), moving when the key changes; OCTAVE -1 to 1.
- **PUMP** is a duck of 0.6; the empty studio song starts with the bass ducked (0.4), so PUMP is lit from the start.
- **A groove press makes the bass follow again**, dropping hand edits and the pads' changes, at once.
- **The grip**: the left hand, palm on top; the arm coils rather than twisting (a twist on a plain tube cannot be seen).
- **The bumper glows with the bass** and LUG is on the back; the box is chunkier than the design's picture, on a short fat post.
- **No keys for the knob on the design**: `[` `]` added (the keyboard's SOUND keys).

### Edits outside package F's territory

- `src/studio/studio.gd`: `var lug`, five lines in `_ready` that make it at `LUG_AT`, and the Lug in `_rest_unless_seen`'s list.
- `src/main.gd`: `studio.lug` in the list of gear.
- `tests/test_chord_progression.gd` (B's): a place whose instrument has been built is not checked for an empty floor, and the walk to each player's place goes round the side of the place nearer the middle of the room and then along behind the row, instead of straight through the place. Every package that puts an instrument at its place needs this.
- `dev/chords.gd` (B's): `chords-lug=play|none|noshadow`, and the views `lug` and `lug_back`.
- Nothing in `Instrument`, `GearHands`, `GearProgression` or `src/music/`: B's interface had everything the Lug needed.

### What nobody has verified

Nobody has heard it: the path was checked by numbers and spectrograms only, so whether every point of it sounds good, whether RUBBER squelches and GROWL growls, and whether the Lug sits right under the user's own drums and chords are theirs to say. Nobody has turned the knob with a real mouse: whether 250 pixels is the right travel, whether up-and-right reads as clockwise, and whether a hand that closes round the knob and an arm that winds up are funny or in the way. Whether recording pads over a groove feels like playing, and whether replacing a note in one bar only is what a player expects, are untested by hand.
