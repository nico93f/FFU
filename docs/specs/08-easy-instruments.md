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

- [ ] The song's progression as data: a chord per bar (a degree of the song's key; colour or extensions, if any, as you see fit), saved in the song file and read back, set and read through the song player (`Music`'s interface style: a setter that tells the world, a signal when it changes). Changing the song's key moves the chords with it.
- [ ] The chords' colours, one per degree, in one place every piece of gear reads. Chord names for those who want them (with the right letters for the key: Dm7, not "ii7"), the notes of each chord, and good voicings (the notes move as little as possible from the last chord, the root low under them).
- [ ] Parts written against a progression: what an easy instrument plays stored as roles of the chord (the root, the third, the fifth, an octave up, a note leading into the next chord...), turned into the track's real notes for the chords it follows, and written again when those chords change. Saved with the song. When a track is edited by hand (the keyboard, the drum machine, the booth), it becomes plain notes, and whoever shows the part says so. Decide where this lives and how an instrument uses it; the Chord Bar, the Lug and the Crank (D, E, F) all will.
- [ ] The CHORD PROGRESSION part (a `GearPart` or a few, like `GearSlot`): a block per bar in the chords' colours with the playing one lit, the SONG / OWN switch, tapping a block to step through the chords, the chord's name small on its block. Ids for `tools/shot.sh` under the instrument's name (`lug/progression:2`...). It must read well in the focused view and from across the studio.
- [ ] The studio's layout for what is coming: places for the laptop and the four instruments, each with room for the player to stand at it and for the camera. The studio may grow (it sits behind the party's +Z wall); the window onto the party, the door, the sofa and what is already in there keep working. Package C builds the Bop Pot at a place of its own choosing; move it to yours when you merge, or tell the lead where it goes.
- [ ] A test instrument or a dev scene is enough to show the part working; the real instruments come in D to G.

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

- [ ] The crank (turn it and the arpeggio plays on the song's grid; stop and it stops on the next step), the pin drum under glass, SHAPE (UP, DOWN, UP-DOWN, BOUNCE, DICE as the design has it (a new order of the notes each bar, not of the chords), PINS), RATE, RANGE, GATE, SWING, SOUND, PLAY, REC, the CHORD PROGRESSION part (B) in place of the design's FOLLOW and CHORD pads.
- [ ] How the arpeggio is played (written into the pattern as notes against B's parts, or an arpeggiator in the engine, exact to the sample): your call, measured and reported. The design notes that a live arpeggio played by the game is only as exact as an audio block.

### H. The proof: two loops made in the studio

Last, when everything above is merged. Territory: a new batch in `auditions/`, a script, its screenshots.

- [ ] Make a house loop and a lo-fi loop in the studio with nothing but the instruments' controls (scripted with `tools/shot.sh --input`, or a test that presses real parts): the progression on the laptop or the Chord Bar, a beat on the Bop Pot, a bass on the Lug, an arpeggio on the Crank, a sound or two from A. Render them and put them on the listening page with a short note of what was pressed, so the user hears what the instruments make before playing them.
- [ ] Write down every place where making them was awkward, slow or impossible: that list is for the user and the next iteration.
