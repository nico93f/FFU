# Late train (lo-fi)

**Verdict: waiting for the user** (batch `2026-11-27-factory-lofi-boombap-dub`, item `late-train`).

Four bars of lo-fi in B flat major at 76 BPM, made in the studio by pressing its instruments in the real game (a script pressed them: `session.py`, played by `auditions/2026-11-27-factory-lofi-boombap-dub/play.py lofi/late-train`). `song.json` is what the studio held at the end, as the game saved it.

## The plan (written before pressing)

Package H had already made a lo-fi loop with the easy instruments alone (the pot's Ghost notes on the Vinyl kit, ii V I vi, the Lug's BOUNCE, the Chord Bar held and strummed, a pinned kalimba tune on the Crank). This one takes another road, the producer's: start with the easy instruments, then make each part one's own on the drum machine and the keyboard.

- **Chords**: the royal road, IV V iii vi (the laptop's LATE TRAIN), the progression of city pop and half of lo-fi: it never lands on I, so the loop floats and never ends. In B flat (two KEY - from C): the Lug's roots then sit from Bb1 up (Eb2 F2 D2 G2), a good bass register, and a flute sits well around D5.
- **Tempo**: 76, slower and sleepier than H's 80.
- **Drums**: the Bop Pot's lo-fi at BUSY 2 (Lean back: kick on one, the "a" of two and the and of three), the Tape kit for a brushed snare, LAZY (the snare a tenth of a step late). Then on the drum machine: a ghost snare before four, four bars instead of the pot's two with bar 4 different (a sure ghost pickup and an open hat into the top), the hats swung harder than the kick.
- **Bass**: the Lug's WALK (root, octave, fifth, a half step into the next chord: chromatic approach notes, jazz), knob towards ROUND.
- **Keys**: the Chord Bar, LUSH (ninths), LAZY TWO (a hit on the one and a push on the and of two) with a lazy strum, a piano sound.
- **Melody**: written a step at a time on the studio keyboard, a flute: a two-bar question (bars 1 and 2) and its answer (3 and 4), chord tones on the strong beats, long notes and rests. Bb4 D5 F5 Eb5 D5 | C5 A4 C5 || Bb4 D5 F5 G5 F5 | D5 Bb4 C5.
- **Mix** on the studio keyboard and the drum machine, aiming at the shipped `songs/lofi.json` (kick -35.7, snare -36.0, hat -42.6, bass -35.6, keys -30.7, lead -32.3 dBA).

## What was pressed (the final session)

1. **Bop Pot**: BUSY 2, KIT once (Tape), FEEL LAZY.
2. **Drum machine**: GHOST on; bar 1: a ghost snare on step 11, a notch softer, ghost hats on 7 and 15; bar 2: ghost hats on 7 and 15; GHOST off; LENGTH, bar 4 (four bars). Bar 4: an open hat on 14 (two notches softer), the snare on 15 taken off and put back plain, six notches softer; the ghost hat on 15 taken off. HAT: SWING up 3 notches, sound one back (Soft hat). KICK: sound two back (Dusty kick). SNARE: LEVEL to the top. Next page: HAT's PAN 8 right, PERC's 6 left.
3. **Laptop**: LATE TRAIN (E), KEY - twice (B flat major), the trackpad's wheel 8 down (76).
4. **Lug**: WALK, the knob two notches towards SUB.
5. **Chord Bar**: FELT, LAZY TWO, COLOUR up (LUSH), a slow swipe along the STRUM strip.
6. **Studio keyboard**: BASS: SOUND on eight times (Thumb upright), LEVEL up 4. KEYS: SOUND on once (Felt piano), LEVEL up 5, PAN 4 left. LEAD: SOUND back once (Flute, with breath), LEVEL down 2, PAN 5 right; velocity 80 (C twice) for the two pickups and 100 (V twice) for the rest; the tune by steps.
7. **Laptop**: PLAY.

119 presses and 7 walks; 44 seconds scripted.

## The rounds

Rendered after every round (`tools/render.sh --song ... --bars 8`), read as numbers and spectrograms against the shipped lo-fi song; changes auditioned offline first (`--set`, `--patch` on the saved song), then made by presses.

**Round 1** (the plan as above, the Lug's own sound, the Tape kit as it comes): the flute was the loudest thing in it (-30.9 dBA), the keys 4 dB under the shipped song's (-34.5), the bass 2.6 dB over (-33.0) with only 2 % of it under 60 Hz, the drums 2 to 3.5 dB under (kick -37.9, snare -39.5, hats -45.4) with the Tape kick and hat already at level 1.0. And the hats' own SWING did nothing: the pot's Lean back has every hat on an eighth, and the engine swings only odd sixteenths.

- Kick: the Tape kick at the top is -37.9; Dusty kick at its own 0.85 is -36.2 (fuller, more knock). Swapped on the drum machine ([ twice).
- Hats: Soft hat is 2.2 dB more present than Tape hat at the same place. Swapped ([ once). Ghost hats added on the "a" of two and of four, which do swing (the hat at 0.57 against the kick's 0.45).
- Snare: LEVEL to 1.0 (+2.5 dB): the brushed snare is soft.
- Bass: an octave down (OCTAVE -1) was tried offline and thrown: 62 % under 60 Hz and -42 dBA to the ear, the walk stops being heard as notes. Thumb upright instead of the Lug's round synth: an upright for a walking line, a little more 250 Hz to 1 kHz (4 %) so the line is heard.
- Keys up to 0.4, flute down to 0.075; the two pickups softer (80).

**Round 2**: kick -36.2, snare -37.1, hats -43.0, shaker -49.3, bass -36.2, keys -32.1, flute -34.7, mix -27.9 dBA, peak 0.82. Every part within 2.5 dB of the shipped song, the same order of loudness. Left and right correlated 0.98 (nearly mono): pans added (hats right, shaker left, keys left, flute right).

**Round 3** (final): the pans in; nothing else changed.

## The result

Rendered by the listening page (`tools/audition.sh --render 2026-11-27-factory-lofi-boombap-dub --stats`: eight bars and a 3 s tail), to the ear in dBA:

| | Kick | Snare | Hats | Shaker | Bass | Keys | Lead | Mix (peak) |
|---|---|---|---|---|---|---|---|---|
| Late train | -36.5 | -37.6 | -43.4 | -49.8 | -36.6 | -32.6 | -35.2 | -28.4 (0.82) |
| Shipped lo-fi song (8 bars) | -35.7 | -36.0 | -42.6 | | -35.6 | -30.7 | -32.3 | -27.1 (0.67) |

The same order of loudness as the shipped song, a dB or so quieter overall, the flute a little further back (it is a soft, breathy sound and sits behind the keys on purpose). 89 % of the energy under 250 Hz and under 1 % above 1 kHz: dark, as lo-fi is. Left and right correlate 0.97 (0.92 above 300 Hz). The A take with the shipped lo-fi master (tape, crackle, the 6.5 kHz filter) is -28.2 dBA, peak 0.62: within 0.2 dB, so neither side wins by being louder.

**My verdict before the user's**: the strongest of the three. The walk, the rolled ninths and the flute's question and answer make it sound like a piece of music rather than a loop of parts, and the royal road never resolves, which is right for a loop that plays for ever. Weak points: every bar of the walk and the comping is the same shape (the walls' item 6), and without the master it is too clean to be lo-fi; the A take is the real one.

## For the next agent

- If the user likes it: a second take in minor (Night bus, T) with the Crank instead of the flute, or the same song with Suitcase Rhodes, would test what carries the genre.
- If the walk is too busy: the Lug's BOUNCE or HOLD, same sound.
- If the drums are too plain: the pot's BUSY 3 under the same edits.
