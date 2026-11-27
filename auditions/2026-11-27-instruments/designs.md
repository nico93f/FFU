# Instrument designs, on paper (package N5)

Made by `make.py` from `designs.py`; edit there, not here. The pictures are the `.svg` files beside this one: `<id>.sheet.svg` (the faceplate, every control numbered), `<id>.room.svg` (on the DJ stand) and `<id>.card.svg` (this text). The sounds are rendered from `songs/` into `.shots/auditions/2026-11-27-instruments/` by `make.py --sounds`.

## For all of them

Every one of these is built on the framework the keyboard and the drum machine share: walk up, focus with E, a close view and a view of the room (Tab), the pointer working real parts, the hands flying to whatever is pressed, a screen on the object, the slot with WRITE for cartridges, the red WIPE (twice), LENGTH and BAR where there is a pattern. Everything goes through Music.

The simple ones are simple in the game, not in the engine: the guard rails (chords that only fit, a knob that moves fifteen parameters along a good path, grooves written by hand) are helping wheels, and those belong to the game. The engine stays neutral.

Tracks. The engine has eleven: eight drums and three synth parts. Each design plays one of them, so today a new instrument would take a part from the party's instruments (the Lug plays the bass instead of the bass keyboard). To have them all at once the engine needs more tracks, which iteration 5 already left for the next round. The Grab-Loop needs a new kind of track altogether.

## What the wavetable ones need from N3

What the Tank, the Wobble Stick and the Mouth Choir need from the wavetable engine (package N3), in order:

1. A wavetable oscillator in the synth tracks, chosen per oscillator like today's shapes, so a patch that does not use it sounds as before and a wavetable patch is a synth patch (one kind of cartridge per part).
2. Tables of our own, named, as data the engine is handed. The designs ask for at least: a glassy one, a vowel one (frames that are vowels, OO to EE: the Mouth Choir's VOWEL and the Wobble Stick's VOWEL table), a gritty one, a hollow one, and plain morphs between the basic shapes.
3. POSITION as a parameter that can be turned live and moved by modulation without clicks (morphing smoothly between frames), band-limited so high notes do not alias.
4. The position moved by an envelope and by the LFO, the LFO synced to the song (the Wobble Stick's WOMP is the LFO on the position, as deep as the stick is pushed).
5. Unison: 1 to 7 voices, detune and stereo spread.
6. For the screens: the frames of a table, once (64 frames of 128 points draws well), and each oscillator's position per sounding voice, every frame (the tank draws a line of light per voice; the porthole one). Through get_state() or a call on the binding.

Beyond N3, for the Tank later: a second wavetable oscillator per voice, a sub oscillator, warp modes (bend, sync, mirror), a third envelope and a second LFO, band and high-pass filters with drive, a modulation matrix (six sources to any knob with a depth each: the noodles), and a value per step for any knob. For the Mouth Choir: formants that move apart from the pitch (SIZE), or a formant filter.

## 1. CHORD BAR (simple, plays keys)

Seven fat buttons, each a chord that belongs to the song. Press them in any order: it sounds like a song.

| Control | What it does |
|---|---|
| CHORD BUTTONS 1 to 7 | Each plays the chord built on that note of the song's key, already voiced: its notes move as little as possible from the last chord, with the root low under them. A word says how each feels (HOME, SOFT, DREAMY, HOPEFUL, TENSE, SAD, STRANGE); the chord's name is printed small for those who know it. |
| COLOUR | PLAIN (three notes), WARM (a seventh), LUSH (a ninth), FLOATY (no third: open, unresolved). Pull it while a chord rings and it changes under the hand. |
| RHYTHM | HOLD (a chord a bar), PULSE (every beat), STABS (short, off the beat), LAZY TWO (one, and the and of two), ROLL (strummed slowly). The rhythm is the instrument's: the player only says which chord, and when. |
| STRUM strip | A lit ribbon: swipe it and the chord under the other hand rolls across it, up or down, as fast as the swipe. |
| HIGH / LOW | Where the chords sit, from low and dark to high and airy. The voice leading keeps working at any height. |
| SOUND | FELT, DUSTY, VELVET, PAD: today's Felt keys, Dusty keys, Velvet keys and Warm pad. |
| Screen | The progression as one block a bar, in the buttons' colours, the playing one framed; the rhythm under it as dashes. |
| PLAY, REC, BAR, LENGTH | As on the keyboard. With REC on, a press is written where LANDS ON says. |
| LANDS ON | BAR, HALF, BEAT: where a pressed chord starts. On BAR a press a little early or late still lands on the one. |
| Slot, WRITE, WIPE KEYS | Cartridges in and out; the red button twice starts the part again. |

**Who it is for.** The player who knows no chords and wants a progression in half a minute. Also the producer who does know them: as a sketch pad it is faster than voicing chords on a keyboard, and the voicings are good.

**In the room: walk up, focus, the hands.** A long low bar on two legs at hip height, its buttons the size of a palm. Focused, the view looks down along the row; one hand slaps the buttons with the whole palm, fingers spread, the other rides the COLOUR lever or swipes the strip. A pressed button glows and the chord's notes run along the strip as points of light. From the dance floor its back shows the progression as seven coloured lights.

**Cartridges.** Takes keys cartridges. A found progression poured in shows as blocks on the screen; a chord that is one of the seven lights its button as it plays, any other shows as a white block (FREE) and plays as written. Writing an empty cartridge captures the chords as plain notes, so it also plays on the keys keyboard.

**Beside today's gear.** Plays the keys part, instead of the keys keyboard (or beside it, once the engine has more tracks). The keyboard stays the place for single notes; the Chord Bar writes whole chords.

**The engine already has.** Everything it sounds with: the synth and the four sounds, notes with velocity and length, nudge (the strum). The song's key and its chords (SongKey.chord: triad, seventh, ninth) are already the game's.

**What is missing.** Nothing in the engine. New in the game: choosing each voicing (the one nearest the last chord), the floaty colour (suspended chords: a few lines in SongKey), the rhythms as note patterns, the strum as nudges.

**Its sounds.** Rendered with today's engine. The lo-fi changes (buttons 2, 5, 1, 6) on HOLD, WARM then LUSH; and the same bar in house: 1, 6, 3, 7 as STABS, then LAZY TWO, on the deep stab. A quiet beat under each.

Sounds:
- `chord-bar-lofi.mp3` (chord-bar-lofi.json): Buttons 2, 5, 1, 6 in C major at 78: four bars WARM on HOLD, four bars LUSH, strummed, on Felt keys. A quiet beat under it.
- `chord-bar-house.mp3` (chord-bar-house.json): Buttons 1, 6, 3, 7 in A minor at 122: four bars WARM as STABS, four bars LUSH as LAZY TWO, on the deep stab, over a four-to-the-floor beat.

## 2. LUG (simple, plays bass)

A bass box with one big knob and eight pads that always fit the chord. There is no wrong way to turn it.

| Control | What it does |
|---|---|
| THE KNOB | One knob from SUB through ROUND, PLUCK and RUBBER to GROWL. It turns about fifteen engine knobs at once (the oscillators and their mix, detune, the filter and its envelope, the shape of the note) along a path that sounds good everywhere on it. |
| NOTE PADS 1 to 8 | Notes of the chord that is playing, low to high: the root (HOME, brightest), the chord's other notes, the root an octave up, and two that lead into the next chord. They follow the chords, so a pad always does the same job. Keys A to K. |
| GROOVE | HOLD, BOUNCE, WALK, OFFBEAT: press one and the bar is written for you from the chords: a long root, eighths jumping octaves, quarter notes walking to the next chord, house offbeats. Tap pads over it to change notes. |
| PUMP | Ducks the bass under the kick (the engine's duck): on or off. |
| OCTAVE | Down and up. |
| Strip screen | The bar's bass line as a little line of light, and the chord it follows. |
| PLAY, REC, slot, WIPE BASS | As on every instrument. |

**Who it is for.** Anyone. Someone who has never written a bass line gets a good one from a GROOVE button and the chords; a producer gets a quick bass with a sweet spot everywhere on the knob.

**In the room: walk up, focus, the hands.** A chunky box on a short post with a blue rubber bumper all round. The knob is the size of a dinner plate: focused, one hand closes round it with all five fingers and the noodle arm winds up like a rubber band as it turns, and unwinds; the other taps the pads. The knob's ring of light swells with the bass, and with PUMP on the whole box bounces a little on the kick.

**Cartridges.** Takes bass cartridges. Pouring one sets its notes and its sound; turning the knob trades that sound for a point on the knob's path. Writing stores the knob's sound like any other, so the cartridge plays on the bass keyboard too.

**Beside today's gear.** Plays the bass part: the bass keyboard's job in two moves instead of twenty. With more tracks in the engine both could play.

**The engine already has.** All of it: two oscillators, FM, the filter and its envelope, glide, duck. The knob is the game moving many parameters at once, a helping wheel, which belongs to the game, not the engine.

**What is missing.** Nothing needed. A drive (saturation) on synth tracks would let the GROWL end growl harder; today it is detuned saws and resonance. Which chord is playing is the game's to know: from the song's chords (cartridges carry their changes) or read from the keys part.

**Its sounds.** Rendered with today's engine. One lo-fi line on BOUNCE with the knob at SUB, ROUND, PLUCK, RUBBER and GROWL, two bars each; and a house line, OFFBEAT then WALK, the knob going from ROUND to RUBBER. A beat under both. The knob's path is written in the script.

Sounds:
- `lug-knob.mp3` (lug-knob.json): The same BOUNCE line on the lo-fi changes with the knob at SUB, ROUND, PLUCK, RUBBER and GROWL, two bars each. A beat under it.
- `lug-house.mp3` (lug-house.json): A house line in A minor at 122: OFFBEAT with the knob at ROUND, then WALK with it at RUBBER, four bars each.

## 3. BOP POT (simple, plays drums)

A round pot with four squishy blobs and one dial: how busy. Every beat in it was written by hand, so none of them is bad.

| Control | What it does |
|---|---|
| BLOBS | BOOM (kick), TAK (snare and clap), TSS (hats), SHAKE (percussion). Slap one to bring that sound in or out. Hold one and turn BUSY to change only that sound. |
| BUSY | 1 to 5, a bare beat to a busy one. Each step is a hand-written groove of the chosen style; it changes on the next bar line, never in the middle. |
| Ring of lights | The bar going round like a clock, and inside it four rings: where each blob plays. |
| FEEL | STRAIGHT, BOUNCY, LAZY: straight time, swung, or swung with the snare a hair late. |
| STYLE | LO-FI, HOUSE, BOOM BAP, BREAKS: which book of grooves BUSY turns through. |
| KIT | DUSTY, TAPE, CLUB, DEEP: today's kits. |
| FILL | A mushroom to hold: a fill at the end of the bar (the engine's fill). |
| PLAY and the slot | Drum cartridges, as on the drum machine. |

**Who it is for.** The player who wants a beat now, a guest who wanders up, the DJ who wants something under a jam. Producers start a beat on it and finish it on the drum machine.

**In the room: walk up, focus, the hands.** A pot as wide as an arm span, waist high on a stubby foot, glossy like a sweet. The blobs are jelly domes that squash flat when slapped and wobble back. Focused, the view looks straight down into it: the hands slap with flat palms, fingers splayed, and a fingertip turns BUSY in the middle. The rim's lights chase round with the music, so from the dance floor it reads as a wheel of the beat spinning.

**Cartridges.** Takes drum cartridges, like the drum machine. A found one poured in plays as written; the blobs still bring its sounds in and out, and BUSY shows OWN until it is turned. Writing captures the beat as it is, as a plain drum cartridge.

**Beside today's gear.** The same eight drum tracks as the drum machine, so the two are a pair: whatever the pot makes, the drum machine shows hit by hit, ready to be changed.

**The engine already has.** All of it: eight voices, kits, swing, each voice's lazy-to-rushed offset, mute, the fill, changes on a bar line (the handover).

**What is missing.** Nothing. The grooves are data, five a style, like found cartridges; the game pours them in on the bar line.

**Its sounds.** Rendered with today's engine, the grooves written for this sheet. Lo-fi from BUSY 1 to 5, two bars each, BOUNCY; and house at BUSY 3 with FEEL going STRAIGHT, BOUNCY, LAZY.

Sounds:
- `bop-pot-lofi.mp3` (bop-pot-lofi.json): LO-FI turned from BUSY 1 to 5, two bars each, FEEL on BOUNCY, the Dusty kit.
- `bop-pot-house.mp3` (bop-pot-house.json): HOUSE at BUSY 3 with FEEL going STRAIGHT, BOUNCY, LAZY, four bars each, the Club kit.

## 4. PLONK BARS (simple, plays lead)

Wooden bars that are only the notes of the song's key. Hit anything: it is in tune with the song.

| Control | What it does |
|---|---|
| BARS | Fifteen bars, two octaves and a bit of the song's key, low on the left; the HOME bars (the key's root) are violet. Change the song's key and the bars swap round with a clatter. Keys Z to M and A to K. |
| MALLETS | Two, in a holder: focusing hands them to the player. A click strikes; a drag across the bars is a glissando. |
| SOUND | MARIMBA, KALIMBA, VIBES, BELL. |
| TWO MALLETS | Every strike also plays the bar two below it (a third under, in the key): a single tune becomes a sweet two-voice line. |
| ROLL | Hold a bar and it is rolled, in time (the engine's roll). |
| POND | How much echo and room: from dry to a tune floating on water. |
| MOTOR | The vibraphone's tremolo, slow to fast, on any sound. |
| PLAY, REC, BAR, LENGTH, slot, WIPE LEAD | As on every instrument. |

**Who it is for.** Everyone: there is no wrong note on it. Guests who wander up, and the producer who wants a hook without thinking about the key.

**In the room: walk up, focus, the hands.** A long frame on legs, like a small marimba, with glowing tubes under the bars that light when their bar rings. Focused, the hands each take a mallet from the holder: the noodle arms stretch and the mallets bounce off the bars, which dip and wobble when struck. From the dance floor the tubes are a row of lights going on and off with the tune.

**Cartridges.** Takes lead cartridges. A found melody poured in plays as written; a note outside the key (a blue note) gets a small extra bar at the end, lit while it plays, so nothing is lost. Writing captures what was played.

**Beside today's gear.** Plays the lead part. The lead keyboard can play anything; the bars can only play the key, which is the point.

**The engine already has.** All of it: marimba, kalimba, late vibes and the dub bell are iteration 5's sounds; a roll on a synth track exists (Music.roll_on with a pitch); echo and reverb sends; the tremolo is the LFO on the level.

**What is missing.** Nothing for the sound. A two-mallet roll (two notes alternating) would be a small addition to the engine's roll, which strikes one note.

**Its sounds.** Rendered with today's engine. One little tune played on MARIMBA, KALIMBA, VIBES and BELL in turn, two bars each, with TWO MALLETS on in the second half; soft chords and a quiet beat under it.

Sounds:
- `plonk-bars-flip.mp3` (plonk-bars-flip.json): One tune on MARIMBA, KALIMBA, VIBES and BELL, two bars each; TWO MALLETS on for VIBES and BELL. Soft chords and a quiet beat under it.

## 5. WOBBLE STICK (simple, plays bass)

A joystick that grabs the wave itself. Push it and the sound morphs; let go and it springs back. The easy wavetable.

| Control | What it does |
|---|---|
| THE STICK | Left to right moves through the wavetable, SMOOTH to GNARLY; down to up opens the filter, DARK to BRIGHT. Let go and it springs back to the middle, so it cannot be left somewhere bad. |
| PORTHOLE | A round screen: the wave as it morphs, the frames before and after it ghosted behind. |
| WOMP | Hold it and the stick's position wobbles in time, as far as the stick is pushed. |
| RATE | OFF, 1/4, 1/8, 1/16, 1/8T: how fast WOMP wobbles, always in time with the song. |
| NOTE PADS 1 to 8 | Notes of the chord that is playing, as on the Lug: they always fit. |
| TABLE | Four wavetables picked from N3's set to sound good with this stick (for example a glassy one, a vowel one, a gritty one, a hollow one). |
| PLAY, REC, slot | As on every instrument. |

**Who it is for.** Someone who wants the bass-music sounds (wobbles, growls, talking basses) without a menu; and anyone at the party: grab the stick and the room hears it.

**In the room: walk up, focus, the hands.** A sloped box with an arcade stick as tall as a hand, its ball glowing. Focused, one hand closes round the ball, fingers wrapped and squeezing, and the arm swings with the stick; the other plays pads. The porthole faces the player and a second one on the back faces the crowd, so the dance floor sees the wave squirm.

**Cartridges.** Takes cartridges of the part it plays (bass, or lead). The stick's middle, the table and the rate are part of the sound a cartridge stores.

**Beside today's gear.** Plays the bass part (or the lead). The Tank's little sibling: the same wavetable engine, three things to touch.

**The engine already has.** Notes, pads that follow the chords (the game's), the filter, and an LFO synced to the song (lfo_sync, lfo_filter): a filter wobble works today.

**What is missing.** The wavetable oscillator (N3): a table, a position that morphs smoothly, band-limited. The position as a parameter that can be moved live without clicks, and an LFO on the position, synced. The frame at the current position, reported back, for the porthole.

**Its sounds.** Rendered with N3's wavetable oscillator (by package N6). One riff at 140: WOMP at 1/4, 1/8, 1/16 and 1/8T on the GRITTY table; WOMP at 1/8 on each of four tables, GLASSY, VOWEL, GRITTY and HOLLOW (N3's fold, vowels, growl and comb); and a hand rocking the stick without WOMP, the wave from SMOOTH to GNARLY every two bars and the filter from DARK to BRIGHT every four. The stick's sweeps are written as slow LFOs standing in for a hand.

Sounds:
- `wobble-stick-womp.mp3` (wobble-stick-womp.json): WOMP held at 1/4, 1/8, 1/16 and 1/8T, two bars each, on the GRITTY table: one riff at 140, the wave itself wobbling (no filter), a sine an octave under it. A half-time beat.
- `wobble-stick-tables.mp3` (wobble-stick-tables.json): The same riff with WOMP at 1/8 on each of the four tables, two bars each: GLASSY, VOWEL, GRITTY, HOLLOW.
- `wobble-stick-push.mp3` (wobble-stick-push.json): No WOMP: a hand rocking the stick, the wave from SMOOTH to GNARLY and back every two bars, the filter from DARK to BRIGHT and back every four, on the GRITTY table.

## 6. TANK (deep, plays any synth part)

The deep wavetable synth: a glass tank full of moving waves, two oscillators, three envelopes, two LFOs, and modulation patched with noodles.

| Control | What it does |
|---|---|
| THE TANK | The big screen: the wavetable as a landscape of its waves one behind the other, the one playing lit and moving through the landscape as the position is turned or modulated. The waves dancing. |
| OSC A, OSC B | Each: TABLE < > (which wavetable), POSITION (the big knob), WARP and its mode, UNISON (1 to 7 voices), DETUNE, SPREAD (how wide), OCTAVE, LEVEL. |
| SUB, NOISE | A sine an octave under; noise for breath and hiss. |
| FILTER | CUTOFF, RESO, DRIVE, TYPE (LOW, BAND, HIGH), ENV (how far its envelope moves it), KEY. |
| ENVELOPES | ENV 1 (loudness), ENV 2 and ENV 3 (free for modulation): a button chooses which one the four faders (A, D, S, R) shape; the small screen draws all three. |
| LFOs | LFO 1 and LFO 2: SHAPE, RATE, SYNC to the song. |
| NOODLE JACKS | ENV 2, ENV 3, LFO 1, LFO 2, VELO, STRIP: drag from a jack to any knob and a noodle grows across the faceplate; drag on the knob to set how much. The knob gets a ring in the jack's colour that moves as it is moved. Pull the noodle to unpatch. |
| PADS and STRIP | Four rows of eight in the song's key, laid out like a guitar's neck (a row up is four notes up), HOME lit; Shift for every note. The strip bends or modulates. |
| STEPS | Sixteen step pads, BAR, LENGTH: writing by steps as on the keyboard. Hold a step and turn any knob: that knob is set for that step only. |
| FX | DRIVE, CHORUS, ECHO, REVERB. |
| PLAY, REC, slot, WIPE | As on every instrument. |

**Who it is for.** The deep end: the user, sound designers, producers who know wavetable synths. The booth's mother groovebox has every raw knob; the Tank is a dream desk for making sounds.

**In the room: walk up, focus, the hands.** A wide desk with the tank standing up at its back, glass on both sides, so the crowd sees the waves too, from behind, glowing over the stand like an aquarium. Focused, the view takes in the whole faceplate and the hands fly between knobs. Patching is the hands' best trick: a finger stretches from a jack across the desk to a knob and leaves a noodle behind, which sways as the music moves it. A pile of noodles is a sound with a lot going on.

**Cartridges.** A Tank sound is a synth patch with the wavetable knobs set (if N3 puts the oscillator in the synth tracks, as planned). So a Tank cartridge goes into any keyboard and any synth cartridge goes into the Tank: one kind of cartridge per part, as today.

**Beside today's gear.** Plays any of the three synth parts, like the studio's keyboard. Where the keyboard is for notes, the Tank is for the sound.

**The engine already has.** Notes and steps, a low-pass filter with its envelope, the loudness envelope, one LFO with sync, FM, glide, chorus, echo and reverb sends.

**What is missing.** N3 is adding the heart: a wavetable oscillator on the synth tracks, our own tables, a position that morphs, band-limited, unison with detune and spread, the position moved by an envelope and the LFO, and the frame at the position reported back. Beyond N3 the Tank wants: two wavetable oscillators a voice, a sub oscillator, warp modes, a third envelope and a second LFO, band and high-pass filters with drive, a modulation matrix (six sources to any knob, each with a depth: the noodles), per-step values for any knob (the steps), and for the screen the whole table once (64 frames of 128 points draws well) and each oscillator's position per voice, every frame.

**Its sounds.** Rendered with N3's wavetable oscillator (by package N6), with what today's engine has of the Tank (one table, ENV 2 and LFO 2 on the position, VELO, unison): glassy lo-fi keys on the FOLD table, the POSITION knob turned up after four bars; a house bass on the FM table whose wave moves with every note, then with a random LFO on sixteenths too; a pad sweeping the whole FOLD table down over four bars and back up over four; a wide lead of six detuned pulses whose width moves every half bar.

Sounds:
- `tank-glass-keys.mp3` (tank-glass-keys.json): Glassy lo-fi keys: the FOLD table, ENV 2 and VELO patched to the position, so each chord rings brighter at the strike. Four bars with the big POSITION knob low, four with it turned up to glass. In C major at 78.
- `tank-moving-bass.mp3` (tank-moving-bass.json): A house bass whose wave moves with every note: the FM table, ENV 2 and VELO patched to the position, so every note starts brassy and rounds off, the accents more. Then LFO 2, random on sixteenths, patched in too: each note lands somewhere else. In A minor at 122.
- `tank-table-sweep.mp3` (tank-table-sweep.json): A pad that sweeps the whole FOLD table, from a glassy fold down to a sine over four bars and back up over four: LFO 2 on the position, locked to the song. Three voices a note, wide.
- `tank-unison-lead.mp3` (tank-unison-lead.json): A wide unison lead: six copies of a pulse, detuned and spread across the stereo field, LFO 2 narrowing and widening the pulse every half bar, a short glide. A hook in A minor at 122.

## 7. SQUELCH 16 (deep, plays bass)

A rubber bass sequencer. Sixteen sliders draw a line you can see, five knobs make it squelch. The acid box, done our way.

| Control | What it does |
|---|---|
| STEP SLIDERS 1 to 16 | Each step is a slider: push it up for a higher note, in the song's key, eight notes from HOME to HOME. The row of caps is the melody, drawn. Down at the bottom, the step rests. |
| S  A  U | Under each step: SLIDE into the next note, ACCENT (louder and brighter), UP an octave. Lit when on. |
| THE FIVE | CUTOFF, RESO, ENV, DECAY, ACCENT: where the filter sits, how much it rings, how far each note opens it, how fast it closes, how hard accents hit. |
| WAVE, TUNE | SAW or SQUARE; tune in semitones. |
| DICE | Rolls a new line: in key and groovy by rules (a note on the one, rests in good places, a slide or two, accents that push). Again for another; LOCK keeps the steps you like. |
| SHIFT < > | Slides the whole line a step left or right: the same notes in a new groove. |
| Screen | The line as a graph, slides drawn as ramps, the step playing lit. |
| PLAY, REC, BAR, LENGTH, slot, WIPE BASS | As on every instrument. |

**Who it is for.** House, techno and acid producers, who know the sound; and anyone with the DICE, which always gives something that moves.

**In the room: walk up, focus, the hands.** A slab of orange rubber on a stand, its sixteen sliders standing up in a row like a skyline of lights. Focused, the hands run along the sliders pushing caps up and down, fingers flick the little switches, and a fist twists CUTOFF while the line plays; the line lights step by step and slides glow as ramps. From the crowd the skyline is seen bouncing.

**Cartridges.** Takes bass cartridges. A found line poured in sets the sliders where it can (one note a step, in the key); what they cannot show (two notes on a step, notes outside the key) keeps playing and the screen marks it. A written cartridge is a plain bass cartridge with the sound.

**Beside today's gear.** Plays the bass part. Next to the Lug it is the deep one: every step by hand, every knob of the sound.

**The engine already has.** Nearly everything: a saw or a square, a resonant low-pass filter with its own envelope, velocity on brightness (accent), glide when a note is tied into the next (slide), steps.

**What is missing.** A real accent: on an acid box an accented note also makes the filter's sweep bigger and quicker; today velocity only brightens the note a fixed amount (vel_tone). And a drive on the synth track, which acid wants. Both small. The DICE is the game's.

**Its sounds.** Rendered with today's engine. An acid line at 124 with the cutoff opening over eight bars (a slow LFO standing in for the hand on the knob), and three DICE rolls in a row, each one bar played twice.

Sounds:
- `squelch-16-acid.mp3` (squelch-16-acid.json): A sixteen-step line in A minor at 124 with slides and accents, the cutoff turned up every two bars over eight.
- `squelch-16-dice.mp3` (squelch-16-dice.json): Three rolls of the DICE, each one bar played twice, at 124.

## 8. MOUTH CHOIR (in between, plays keys)

Five alien heads that sing the song's chords. One slider says the vowel: ooo, oh, aah, eh, eee.

| Control | What it does |
|---|---|
| FIVE MOUTHS | Five heads, each singing one note of the chord that is playing. Their mouths open with their voices and take the vowel's shape. |
| VOWEL | OO, OH, AH, EH, EE. Slide it while they sing and they morph. |
| SING pads | HOLD (the chord sung out), STAB (short, off the beat), CHOP (a rhythmic chop: house vocal stabs), OOH-AAH (the vowel swings each beat). |
| MOUTHS | How many sing, 1 to 5. One sings only the top note. |
| SIZE | Tiny to giant: the size of the voices, from squeaky to cathedral. |
| BREATH, WOBBLE, ROOM | Air in the voice, vibrato, reverb. |
| MELODY pads | Eight pads in the key: one mouth sings the tune played, the others hum the chord under it. |
| PLAY, REC, slot, WIPE | As on every instrument. |

**Who it is for.** Anyone: a pad of voices in one press. House producers: vocal stabs and chops without a sample.

**In the room: walk up, focus, the hands.** A long box with five busts on top, alien heads built from the same kit as the guests, mouths big. Focused they turn to the player; otherwise they face the crowd and sing to it, eyes half shut. The hands slide VOWEL and the five mouths change shape together, which is the funny part. The guests nearest look up when the choir sings.

**Cartridges.** Takes keys cartridges (it sings the chords it is given), or lead cartridges in melody mode.

**Beside today's gear.** Plays the keys part (or the lead). Beside the Chord Bar it sings what the Chord Bar plays.

**The engine already has.** Chords and notes, vibrato (the LFO on the pitch), noise for breath, reverb, chorus; Music.level for the mouths.

**What is missing.** A voice. Vowels need formants: either N3's vowel wavetables (a table whose frames are vowels, so VOWEL is the position) or a formant filter (three or four resonant band-passes a voice, moving between vowel shapes). SIZE needs the formants to move apart from the pitch. Neither exists today.

**Its sounds.** None yet: today's engine has no vowels. With N3's vowel tables N6 can render a first version (a chord held with the vowel swept).

## 9. GRAB-LOOP (deep, plays a new sample track)

Grabs the last bar of the party onto tape, cuts it into sixteen pieces and puts them on pads. Resampling as a toy.

| Control | What it does |
|---|---|
| GRAB | The big red button: the last bar (or two, or four) of what is playing goes onto the tape, cut on the bar lines. |
| SOURCE | ALL, DRUMS, BASS, KEYS, LEAD: the whole party, or one part of it. |
| REELS and SCREEN | The reels spin while it plays; between them the grabbed sound as a wave, cut into slices, the playing slice lit. |
| SLICE PADS 1 to 16 | Each plays one slice. Written into the pattern by steps they make a new beat out of the old one. |
| SLICES | 4, 8 or 16 pieces. |
| PITCH, SPEED, REVERSE | For the slice under the finger, or all of them. |
| KNOBS | START (where the cut begins), GATE (how much of each slice), FILTER, CRUNCH (fewer bits), LEVEL. |
| HOLD | Repeats the slice under the finger in time, 1/4 to 1/32. |
| PLAY, REC, BAR, LENGTH, slot, WIPE | As on every instrument. |

**Who it is for.** Beat makers and DJs: cut up what the party played into something new. Anyone: press GRAB, hit pads; it is the song's own sound, so it fits.

**In the room: walk up, focus, the hands.** A heavy tape machine on a table, two big reels on top that spin with the music. Focused, a fist slams GRAB (the machine shudders and the reels jump), then fingers drum on the pads. From the dance floor the reels are seen spinning and stopping.

**Cartridges.** A cartridge would hold the grabbed sound, one to four bars, and the chop pattern: cartridges become more than notes, a change of format (the audio in a file beside the cartridge).

**Beside today's gear.** A new kind of part: a sample track, whose notes are slices instead of pitches.

**The engine already has.** The spin-back keeps the last four seconds of the master in memory, the start of a recorder. The stutter repeats in time. Notes and steps.

**What is missing.** Most of it: a sample voice (play a stretch of a buffer at a rate, forwards or backwards, with a short fade at each end), recording a part or the master into a buffer on the bar line, a kind of track whose notes are slices, the wave reported for the screen, and the audio saved with a cartridge. A big package of its own.

**Its sounds.** None: the engine cannot play recorded sound yet.

## 10. CRANK (in between, plays lead)

A music box with a crank: turn it and it plays the chord as an arpeggio, in time with the song. Stop turning and it stops.

| Control | What it does |
|---|---|
| CRANK | Turn it and the arpeggio plays; stop and it stops on the next step. How fast it is turned does not change the time, which stays on the song's grid: it only has to keep turning. |
| PIN DRUM | Under glass, a drum with pins: the arpeggio's notes as they come round, each pin lighting as it plays. |
| SHAPE | UP, DOWN, UP-DOWN, BOUNCE (low, high, low, higher), DICE (a new order each bar), PINS (your own: set pins on the drum by hand). |
| RATE | 1/4, 1/8, 1/8T, 1/16, 1/16T. |
| RANGE | 1, 2 or 3 octaves. |
| FOLLOW | On, it plays the song's chord of the moment; off, the four CHORD pads choose. |
| GATE, SWING | Short and plucky to long and smooth; straight to swung. |
| SOUND | MUSIC BOX, PLUCK, GLASS, SYNTH. |
| PLAY, REC, slot, WIPE | As on every instrument. |

**Who it is for.** Anyone: turn it. Producers who use arpeggiators: shapes, rates, range and pins of their own.

**In the room: walk up, focus, the hands.** A wooden box with brass corners on legs, a glass top over the pin drum and a crank on its right. Focused, the right hand takes the crank and turns it round and round, the noodle arm going round with it, and the drum turns; the left hand flicks the levers. From the dance floor the drum is seen turning and its pins sparkling.

**Cartridges.** Takes lead or keys cartridges. An arpeggio cartridge (iteration 5 has them, as patterns of notes) poured in sets PINS to its notes.

**Beside today's gear.** Plays the lead (or the keys). It turns the chords of the Chord Bar or a keys cartridge into a moving line.

**The engine already has.** The sounds (kalimba, bright pluck, the dub bell...), notes, echo. It can work today by writing the arpeggio into the pattern as notes, the way a cartridge does.

**What is missing.** An arpeggiator in the engine, exact to the sample, that plays held notes (or the chord the game hands it) in a shape and at a rate while a key is down: the crank is that key. Without it a live arpeggio played by the game is only as exact as an audio block (about 10 ms).

**Its sounds.** Rendered with today's engine, the arpeggio written as notes. The lo-fi 'Two cups' changes cranked through UP 1/8, UP-DOWN 1/16, BOUNCE 1/8T and DICE, two bars each, on a music box sound; and the house changes on GLASS at 1/16 over two octaves.

Sounds:
- `crank-lofi.mp3` (crank-lofi.json): The 'Two cups' changes cranked UP 1/8, UP-DOWN 1/16, BOUNCE 1/8T and DICE 1/16, two bars each, on the music box. Soft chords and a beat under it.
- `crank-house.mp3` (crank-house.json): The house 'Top four' changes on GLASS at 1/16, UP over one octave then two, four bars each.
