# Drum and bass: how to make it with this game

**Maturity: 2 kept songs** (Night bus, 174, Pot jungle, 170, kept by the user 2026-11-27: "All songs great love them"). Last changed 2026-11-27, by the factory's validation run. The user gave no notes yet: what they liked in particular is not known.

Builds on nothing. Branches that may want folders of their own one day: jungle, liquid, neurofunk, rollers, jump-up, atmospheric (intelligent) drum and bass.

## The genre, in our own words

Drum and bass grew out of UK jungle in the early 1990s: breakbeats from old funk records (the Amen, Think, Funky Drummer) sped up to 160-plus and chopped, under reggae-weight sub bass. By the late 90s it settled at 170 to 175 BPM and split: **jungle** (chopped breaks, ragga, 160-170), **atmospheric / liquid** (jazzy chords, pads, soul: LTJ Bukem, Calibre, High Contrast, London Elektricity, Netsky), **techstep and neurofunk** (dark, mechanical, reese basses: Ed Rush and Optical, Noisia, Phace), **rollers** (minimal, the bass and the groove rolling for minutes: Dillinja, Alix Perez), **jump-up** (bouncy, wobbly basses). Goldie, Roni Size and Andy C are the touchstones.

### Tempo and feel
- **170 to 176 BPM** today (174 is the default), jungle 160 to 170.
- It is **two speeds at once**: the hats and ghost notes run at the full tempo while the kick and snare feel half as fast (a backbeat at 87). The bass and chords live at the slow speed.
- Mostly straight; a little sixteenth swing in some liquid and jungle.
- Phrases of 8 and 16 bars; the drop usually comes after a 16 or 32 bar intro.

### Drums
- **The two-step**, in sixteenths: kick on 1 (step 0) and on the "and" of 3 (step 10), snare on 2 and 4 (steps 4 and 12): `K . . . S . . . . . K . S . . .`. Everything else decorates it.
- **Ghost snares** (soft, about a third as loud) around the backbeat: the "a" of 2 (step 7), the "e" of 3 (step 9), the "a" of 4 (step 15). They make it roll.
- **Hats**: eighths, often the offbeats (2, 6, 10, 14) loudest; or sixteenths with a shaker; a ride on top. Thirty-second rolls and flams (a hit repeated inside a step) into the next bar.
- **Breaks**: a sampled break (the Amen above all) layered under the programmed kick and snare, filtered, chopped and rearranged every few bars. In jungle the break is the whole beat.
- The **snare is the loudest thing** in the mix, a crack with weight (body round 200 Hz, snap at 4 to 8 kHz); the kick is short and tight so it leaves the sub room.

### Bass
- **Sub**: a sine round 40 to 60 Hz, long notes, locked to the kick (a note on beat 1 and one again on step 10). In liquid it is most of the bass.
- **Reese**: two or more saws detuned against each other, so the sound slowly phases and swirls; filtered, often distorted. The sound of techstep and neuro, and of "rolling" basses. Layered over the sub.
- The bass moves slowly (a note a bar or two) while the drums race: that contrast is the genre.

### Chords and top
- Liquid: jazzy minor sevenths and ninths, major sevenths, Rhodes and string pads, often a falling circle (i - iv - VII - III: Gm Cm F Bb) or i - VI - VII. Neuro: almost no harmony, a note or two.
- On top: vocal chops, a bell or pluck motif, an arpeggio, atmospheres, all with long reverb.

### Production tricks
- The drums are loud and compressed; pads and chords duck under the kick and snare.
- Sub in mono and clean; the reese wide above it.
- Every 4 or 8 bars something changes: a drum edit, a fill, a reverse, a bass variation. A loop that never changes tires faster at 174 than at 100.

### The loop formula (four bars)
Two-step with ghost snares and eighth hats, a roll into bar 3 or bar 1; a bass on beat 1 and the "and" of 3 following the chords, sub plus a little reese; a held pad of minor ninths or a Rhodes; a sparse bell or pluck on top. At 174 four bars last 5.5 seconds.

## How to make it in this game

Two first sessions, two ways in: `songs/night-bus-174/` (liquid, programmed on the drum machine and the keyboard: the better one) and `songs/pot-jungle-170/` (jungle, the easy instruments only: a sketch). `session.py` in each is every press, `notes.md` the rounds and numbers. Start from Night bus.

| Part | Where | What works |
|---|---|---|
| Key, chords, tempo | Studio laptop | A named progression (NIGHT BUS is i iv VII III, the liquid circle) or chords typed, KEY to the root, then the wheel over the trackpad: a beat a minute a notch, 74 notches from 100 to 174. With the Bop Pot, press the pot first: its first groove sets the tempo to its style's (100) while the song has only drums. |
| The two-step | Drum machine | KIT back one (Break). Bar 1: kick on 1 and the "and" of 3, ACCENT snares on 2 and 4, GHOST snares on the "a" of 2 and the "e" of 3, ghost hats on the beats, hats on the "and"s. LENGTH 2, then make bar 2 differ (a kick before the second snare, the ghosts moved, a ghost hat at x2 in the REPEAT view for a thirty-second). Kick LEVEL full. The grid in `songs/night-bus-174/notes.md`. |
| A break | Bop Pot | BREAKS, BUSY 4 is a hand-written Amen; at 170 it is jungle. Press FEEL STRAIGHT after the style (it keeps the pot's last feel), and raise the hats on the drum machine. It cannot be chopped. |
| Reese bass | Studio keyboard, by steps | BASS, SOUND forward 18 from the empty song's Round bass (Rolling reese), note LENGTH 10 for the root on 1, LENGTH 6 for the root on the "and" of 3, in each bar (G1 C2 F1 Bb1 in G minor). Choose the step in bar 1 and then press only BAR 2, 3, 4 and the key: the bar buttons carry the chosen step. Then the WAVE page's POSITION to 0.75, or it does not roll. |
| Sub | Lug | HOLD with the knob at SUB is a pure sine on each chord, following them (and breathing out for the last sixteenth of each bar). |
| Pad | Chord Bar | PAD, HOLD, LUSH (rootless ninths) and HIGHER, then its LEVEL down 13 notches on the keyboard (Warm pad arrives 10 dB hot). FLOATY for open, spacey chords. |
| Top | Crank | GLASS (Glass bell), UP-DOWN, 1/8: a rolling bell figure; its LEVEL down 7. At 174 five bars of REC are only 7 seconds of turning. |
| Mix | Keyboard and drum machine | Aim, to the ear: snare -32 (the loudest), reese -33, pad and top -35, kick -36 (a short kick reads low), hats -40. |

- **The engine is exact at these speeds**: ghosts, thirty-seconds and the Crank's lane all land where they are written. What breaks is the form: four bars at 174 are 5.5 seconds and nothing arranges them (`walls.md`).
- **The top end is thin**: the kits have no ride and no shaker on the Break kit, so these mixes have 0.4 to 1.3 % of their energy from 1 to 4 kHz. A next try could put a ride or a shaker on the cymbal and percussion voices with the drum machine's SOUND knob (not tried).
- **Taste left to the user**: BOUNCY against STRAIGHT on the pot at 170, the reese's table POSITION, the bells against no top line, LUSH against FLOATY.
