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

- [ ] Every kept sound and kit from `auditions/2026-11-27-sounds/` and `auditions/2026-11-27-wavetables/` becomes a game patch or kit, named as on the page, so the keyboards' SOUND buttons and the drum machine's kit knob offer them in both rooms. Where a proposal replaces a game sound ("replaces" in its batch), the user's "keep" means take it, but keep the old one under another name unless it is the same sound.
- [ ] Fix the ride: the user's note on `brush-kit` ("sound pretty awful specially the ride") and `lofi-ride` ("same as brushes, i think it's the ride sounds awful"). Make a ride that sounds like a real brushed or lo-fi ride, show it on the listening page beside the old one (a small new batch, `.now.mp3` against the old), and use it in the game.
- [ ] `hum-pad` ("sounds pretty much the same as drift pad"): the user said similar is fine; move it a little further from `drift-pad` so both are worth having.
- [ ] Order the lists so that browsing them is pleasant: by kind of sound (basses together, pads together), common ones first. Patches may carry a word for how rare they are if that is cheap; nothing uses it yet.
- [ ] The shipped songs and cartridges sound as they did unless a sound they use was meant to change.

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
