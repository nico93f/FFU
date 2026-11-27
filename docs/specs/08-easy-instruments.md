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

- [ ] THE KNOB (SUB, ROUND, PLUCK, RUBBER, GROWL: about fifteen engine knobs along one path that sounds good everywhere, a helping wheel in the game), the eight note pads (the chord's notes, HOME brightest, and two leading into the next chord), GROOVE (HOLD, BOUNCE, WALK, OFFBEAT), PUMP, OCTAVE, the strip screen, PLAY, REC, the CHORD PROGRESSION part (B).
- [ ] The hand round the dinner-plate knob, the arm winding up like a rubber band.
- [ ] What it writes follows its chords (B).

### G. The Crank

Starts when B is merged. The design: "10. CRANK". It plays the studio's lead. Territory: `src/gear/crank/`, its tests.

- [x] The crank (turn it and the arpeggio plays on the song's grid; stop and it stops on the next step), the pin drum under glass, SHAPE (UP, DOWN, UP-DOWN, BOUNCE, DICE as the design has it (a new order of the notes each bar, not of the chords), PINS), RATE, RANGE, GATE, SWING, SOUND, PLAY, REC, the CHORD PROGRESSION part (B) in place of the design's FOLLOW and CHORD pads.
- [x] How the arpeggio is played (written into the pattern as notes against B's parts, or an arpeggiator in the engine, exact to the sample): your call, measured and reported. The design notes that a live arpeggio played by the game is only as exact as an audio block.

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

## As built by package G

The Crank: a music box with a crank, at `Studio.CRANK_AT`, playing the studio's lead. Turn the crank and the chord of the moment comes out as an arpeggio, on the song's grid; stop and it stops on the next step. How fast it is turned does not change the time.

### How the arpeggio is played: the lead's lane, in the engine

The arpeggio is written by the game, against the chords, as B's parts are: `CrankArp` (SHAPE, RATE, RANGE, GATE, the pins) makes a `ChordPart` of roles (the root, third, fifth and seventh of each octave from the root up), rendered for the chords the Crank's CHORD PROGRESSION part shows (the song's, or the lead's own on OWN). Those notes are played by the engine as **the lead's lane**: a second pattern of the track's own that the engine reads instead of the track's pattern while the lane is held, from the same reading a step ahead, through the same path (swing, the track's offset, nudge, repeats, length). Turning the crank holds the lane; stopping lets go of it.

- **Exact to the sample.** A lane's note lands where the same note in the pattern would: the Rust tests find its onsets on the exact sample, a note nudged 33 hundredths included (`audio/core/tests/lanes.rs`), and the output does not depend on block size (the lane is read where the pattern is). The game only decides, once a frame, whether the lane is held; the engine decides when each note sounds.
- **When it comes in and stops.** The hold is read when the engine reads a step, a step ahead of the music: the arpeggio comes in from the step after the one already read (between one and two steps after the crank gets going; at 100 BPM 150 to 300 ms) and stops on the next step after it slows down (that step was read with the lane, so it plays: "stops on the next step").
- **It plays instead of the lead, not over it.** While the crank turns the lead plays the crank's notes and not its own pattern (a melody written on the keyboard is silent meanwhile, and back when it stops). Nothing is written while it only turns: the lead's notes are never touched.
- **Changes are heard at once**: SHAPE, RATE, RANGE, GATE, pins, a chord changed on the part or the laptop: the lane is rewritten step by step (never empty meanwhile) and heard from the next step the engine reads. Nothing waits for the bar line (which is what the user leans to; see the Bop Pot).
- **Why not notes in the pattern only, or game-timed notes.** Writing the arpeggio into the lead as it turns would replace whatever the lead had, every time anybody turned it; notes played by the game would land within a mix block (about 10 ms) and a frame of the game, unevenly. The lane is exact and leaves the song alone; REC (below) is what writes.
- **What the engine gained**: per track, the lane's notes (64 steps of 6 notes, like the pattern, kept once: not part of a handover), its length (0: the track's own) and a held bit; `Controls::set_lane_notes`, `lane_notes`, `clear_lane`, `set_lane_length`, `lane_length`, `hold_lane`, `is_lane_held`; the binding's `set_lane_notes`, `clear_lane`, `set_lane_length`, `hold_lane`, `is_lane_held`; and `SongPlayer.set_lane(track, notes, steps)`, `hold_lane(track, on)`, `lane_held(track)`. `reset` (loading a song) leaves lanes alone. Seven Rust tests and the allocation test cover it. Nothing about it is the Crank's: any instrument can play a lane.
- **Triplets on a grid of sixteenths.** 1/8T and 1/16T notes are written on the nearest step and nudged off it by the third of a step they are out (+33 or -33 hundredths): 1/8T at steps 0, 1+33, 3-33, 4...; 1/16T two notes on steps 1 and 3 of every beat, one early and one late. A note lands within a hundredth of a step of its triplet place (0.6 ms at 100 BPM). Lengths are whole steps, from the note's own step. The song's swing (and the lead's) moves the odd steps late, triplets on them too, so a triplet rate in a swung song lilts unevenly: left so.
- **A lane is as long as the arpeggio over the chords**, but the engine plays it only as far as the song goes: in a song one bar long (nothing yet follows a four-bar progression) the crank plays the first bar's chord only, as every part's lit block shows. Recording makes the lead as long as the chords, and the song with it.

### REC: keeping what is turned

REC is the studio's song player's record switch (`music.recording`), the same as the keyboard's and the drum machine's. While it is on and the crank turns, every step the crank plays is written into the lead's chord part: what the crank played on that step replaces whatever the part had there, as a tape takes what is played over it (so a bar turned at 1/4 over a bar of 1/16 empties the steps in between). The steps are written a beat at a time (`set_part`, at most every four steps, and when the crank stops or REC goes off), and the step heard first after the crank starts is not written (it was read from the lead's own before the crank came in). The part keeps what it followed (SONG, or OWN and its chords) and takes the crank's register; a lead with notes by hand or none starts a fresh part. After it the lead plays the take by itself, following the chords, crank or not, and the recording can mix shapes bar by bar (turn UP for two bars, BOUNCE for two). The red button (`WIPE LEAD`, twice) takes it away.

### The object

A wooden box with brass corners on four turned legs, a brass nameplate (CRANK, ARP MILL), and on its far half a glass case over the pin drum. On its right, out on a round brass table, the crank: a post with an arm that turns round it and a wooden handle standing up at its end, like a coffee mill's (the design drew a crank on the box's side; one turning flat is round on the screen, so dragging round it is natural, and its sweep is seen from everywhere). A groove in the table shows where the handle goes round.

The drum (`PinDrum`) lies across the box, the lowest note's row at the left: twelve rows (R 3 5 7 in each of three octaves, printed in front of the case, the rows in RANGE polished, the others dull), steps going round it, 48 to a turn. Its top turns away from the player; the pins come over it and pluck a steel comb on the far side, and as each passes the comb it lights in its chord's colour, its tooth flicks and rings, and a star of light flares there. A pin stands for each note, tinted by its bar's chord (`Chord.COLORS`), placed by how far its note is ahead of the comb (the drum is drawn as if the arpeggio went round it again and again, so it never needs rebuilding); pins and teeth are two MultiMeshes. The drum turns with the song while the crank turns (catching up first, as fast as it can, if it stood a while), and settles on a step when it stops. While nobody is at the crank and the lead plays a recording by itself, the drum turns with that and shows its notes; at the crank it shows what turning plays.

On the near half: SHAPE (a brass lever in a slot down the left, a notch a shape), RATE (a lever across the middle), RANGE 1 2 3 and SOUND on the right, the CHORD PROGRESSION part under RATE (in place of the design's FOLLOW and CHORD pads), and along the near edge GATE and SWING (knobs), PLAY and REC, and a cream card in a brass frame that says the sound, the shape, rate and range, a knob's value for a moment, RECORDING or REC: TURN TO RECORD, and the red button's question. The red button is at the far left under the nameplate. No cartridge slot, no LENGTH or BAR (the arpeggio is as long as the chords). The box, its brass and its glass are drawn as one mesh a material.

**The hands.** The right hand takes the handle and goes round with it, the noodle arm stretching out to the table and round (`GearHands` keeps a finger on a held part that moves); let go, the crank runs on a moment and the hand springs home. The left hand flicks the levers, as any finger goes to what is pressed.

### Controls

| Part | Id (`crank/...`) | Key | What it does |
|---|---|---|---|
| Crank | `crank` | hold C | Drag the handle round (the angle follows the pointer round the post, either way), or hold C (about a turn a second), or the wheel over it (each click a push; it runs down by itself). Turned faster than about a quarter turn a second it plays. Turning while the song is stopped starts it. The first turn after a song comes in, on an empty lead with the sound the song came with, puts on the music box. |
| SHAPE | `shape:0` to `shape:5` | Q W | UP, DOWN, UP-DOWN (no note twice at the turns), BOUNCE (the lowest note between every note of the climb: low, high, low, higher), DICE (every note of the range in an order of its own, a new order for every bar of the chords, never the same note twice running; DICE again throws again), PINS. Each bar starts its shape from the beginning, so every chord begins on its root (UP) or its top (DOWN). The wheel over the slot steps it. |
| RATE | `rate:0` to `rate:4` | Z X | 1/4, 1/8, 1/8T, 1/16, 1/16T: 4, 8, 12, 16 or 24 notes a bar. |
| RANGE | `range:1` to `range:3` | 1 2 3 | One, two or three octaves of the chord's root, third, fifth and seventh, from its root (placed from C4 to B4) up. |
| GATE | `gate` | | How long each note is held: from a quarter to twice the time to the next note, in whole steps (at 1/16 one step, or two with GATE high). |
| SWING | `swing` | | The lead's own swing, 0 to 100 % (the engine's 0 to 1, on top of the song's). |
| SOUND | `sound:0` to `sound:3` | [ ] | MUSIC BOX (Music box, Kalimba, ..., the mallets and bells), PLUCK (the plucks), GLASS (Glass bell, Glass pluck, Glass keys, the vibes), SYNTH (the leads). A button gives its first sound, then the next of its own each press (Shift: back); [ ] go through all of them. The button of the family the lead's sound is in is lit. |
| Pins | `drum`, and `pin:ROW:STEP` for the tools | | On PINS (or any shape: a click turns it to PINS), a click on the drum puts a pin in or takes it out: row 0 to the range's last, step 0 to 15 of the bar, played over every chord. PINS starts from the pins of the shape that was playing. The drum shows holes where pins go; it rests on a step so that they line up. |
| PLAY, REC | `play`, `record` | Space, R | The studio's song, and its record switch. |
| WIPE LEAD | `wipe` | 0, twice | Empties the lead, part and notes. |
| CHORD PROGRESSION | `progression:0` to `3`, `progression_source` | | B's part, on the lead: what the crank follows. |
| | | Tab, E or Esc | Look up at the room; leave. |

**To reach it**: `tools/shot.sh --realtime --arg rave-place=2.3,0,22.9,0 --input 20:interact,25:key=C+ res://dev/rave.tscn` stands the player at it, focuses and turns it (`key=C-` lets go); `--arg rave-studio-song=res://.shots/crank/lofi-up-8.json` gives the studio a four-chord song with a recording on the lead (after `res://dev/crank_songs.tscn` has written it). On foot from the door it is round the right of the sofa (x 4), along behind it (z 20.8) and to x 2.3 (`test_the_way_to_the_back_row_on_the_right` in `tests/test_chord_progression.gd` walks it). `res://dev/crank_songs.tscn` writes songs of the Crank's arpeggios (eight takes over lo-fi and house: a bass and held chords following the progression, the shipped songs' drums) to `.shots/crank/` for `tools/render.sh`; `res://dev/chords.tscn` takes `chords-crank=none|turn` for measuring.

### Where it is

| | |
|---|---|
| `src/gear/crank/crank.gd` | `Crank`: the instrument: the crank's turning, the lane, recording, sounds, keys, the card |
| `src/gear/crank/crank_arp.gd` | `CrankArp`: the arpeggio as data, and its `ChordPart` |
| `src/gear/crank/crank_body.gd` | `CrankBody`: the box, the case, the crank, levers, buttons, knobs, the card, the lamp |
| `src/gear/crank/pin_drum.gd` | `PinDrum`: the drum, its pins, the comb's teeth and sparks |
| `src/gear/crank/crank_look.gd`, `shaders/` | wood, brass, steel, glass, card; the drum, pins, teeth and sparks |
| `audio/core/src/controls.rs`, `engine.rs`, `audio/godot/src/lib.rs` | the lane |
| `src/music/music.gd` | `set_lane`, `hold_lane`, `lane_held` |
| `tests/test_crank.gd`, `audio/core/tests/lanes.rs` | 12 tests through the real game, 7 of the engine |

### What it costs

The engine: a held lane is read instead of the pattern, a few atomic loads a step; nothing measurable. In the studio, measured with `dev/chords.tscn` (`chords-view=row`, the bench taken away, 300 frames, hidden window at 1280 by 720) on a machine busy with other agents (load 4 to 21, so whole frames vary by more than the Crank costs):

| | Frame | Draw calls | Nodes | The Crank's script | The drum's |
|---|---|---|---|---|---|
| The studio, the Crank hidden and resting | 5.9 to 13.0 ms | 125 to 128 | 4095 to 4235 | | |
| The Crank at rest | 5.2 to 12.4 ms | 253 | 4170 | 30 to 68 µs | 17 to 30 µs |
| The Crank turning, playing | 5.7 to 10.8 ms | 271 to 287 | 4128 to 4167 | 31 to 64 µs | 22 to 41 µs |

- **About 128 draw calls**, of which about 47 are lettering (a `Label3D` each), 20 the buttons, 16 the CHORD PROGRESSION part; the box, brass and glass are one mesh a material (merged from about 60), pins and teeth one MultiMesh each. Turning adds the pins in sight and the sparks (15 to 35). The frame times are within the noise of the machine. If the back row's five instruments together make the studio slow, the lettering is where to start: printed into one texture instead of a label each.
- Its script: the crank, the drum's place, laying up to a few dozen pins and ringing the teeth, the lights: tens of microseconds a frame. It rests with the studio's other instruments (`Studio._rest_unless_seen`).

### Decisions the user might overturn

- **The lane**: the crank plays instead of the lead's own notes, not over them, and comes in one to two steps after it starts turning (the engine's reading a step ahead). Turning while stopped starts the song.
- **REC as a tape** that writes over the steps turned, with the song player's REC switch shared with the studio's keyboard and drum machine; a beat at a time.
- **The first turn dresses an empty lead in the music box's sound** (only if the lead still has the sound the song came with).
- **The crank turns flat round a post on a table at the right**, a coffee mill's (the nameplate says ARP MILL), not on the box's side as drawn; the drum lies across the box with the comb on the far side, so time goes away from the player; a glass case over it rather than a glass top.
- **Seventh chords**: four notes an octave (R 3 5 7), roots from C4; RANGE adds octaves upwards. No triads, no octave on top.
- **Each bar starts its shape again**, so every chord begins on its root; BOUNCE as a pedal on the lowest note; DICE an order per bar of the chords (with one chord the same order every bar, until thrown again); PINS one bar for every chord.
- **GATE in whole steps**; **SWING** the lead's own (0 to 100 %); triplets swung with the song.
- **The sounds in each SOUND family**, chosen from the game's library by hand (lists at the top of `crank.gd`).
- **No screen**: a card with two lines. WIPE kept (the design has it), out of the way at the far left. No LENGTH or BAR.
- **The drum at the crank shows what turning plays** (and stands still when not turning, even while a recording plays); away from it, what the lead plays.
- **One finger on the handle**, the palm going round with it, rather than a hand gripping it.

### Edits outside the package's territory

- `src/music/music.gd`: `set_lane`, `hold_lane`, `lane_held` (three functions, about forty lines with their comments).
- `src/gear/gear_hands.gd`: a held part that moves keeps its finger and the hand on it (four lines in `_follow`).
- `src/studio/studio.gd`: `crank`, made in `_ready` at `CRANK_AT`, and in the resting list. `src/main.gd`: `studio.crank` in `gear`.
- `dev/chords.gd`: `chords-crank=none|turn`, and the Crank's own costs in its measure. New: `dev/crank_songs.gd` and `.tscn`.
- Docs: this section, a line in the iteration 2 spec's "Binding API", `CLAUDE.md`, `docs/roadmap.md`.

### What nobody has verified

Nobody has heard it: the arpeggios were checked as notes in tests and by spectrograms of the eight takes (each bar climbing from its chord's root, BOUNCE's pedal, the 1/16T's six notes a beat evenly spaced, the lead sitting at about the mix's loudness to the ear). Nobody has turned it with a real mouse: whether dragging round the post feels like cranking, whether a quarter turn a second is the right threshold, whether the arpeggio coming in a step or two late feels like the mechanism engaging or like lag, and whether the hand on the handle is funny or in the way are the user's to say.
