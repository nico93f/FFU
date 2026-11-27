# Drum and bass: how to make it with this game

**Maturity: 2 kept songs** (Night bus, 174, Pot jungle, 170, kept by the user 2026-11-27: "All songs great love them"). Last changed 2026-11-28, by iteration 7's package F (three full songs pressed from their loops, waiting for the user: "Pressing a full track" in the structure section); before that F0's section on song structure and the factory's validation run. The user gave no notes yet: what they liked in particular is not known.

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

Two first sessions, two ways in: `songs/night-bus-174/` (liquid, programmed on the drum machine and the keyboard: the better one) and `songs/pot-jungle-170/` (jungle, the easy instruments only: a sketch). `session.py` in each is every press of the loop (kept as `loop.json`; `song.json` is now the full song, pressed by `full_session.py`), `notes.md` the rounds and numbers. Start from Night bus.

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

## Song structure: from a loop to a track

Added by iteration 7's package F0 (2026-11-27), when songs got sections (`docs/specs/11-song-structure.md`). The genre's habits in our own words, then what the game can do of them. The plans are in `songs/*/structure.md`; nobody has heard one made. Of all the genres here, drum and bass needed sections most (wall 1: four bars at 174 come round every 5.5 seconds).

### How long, and how it is counted

- **4:30 to 6:30** for a DJ's version (radio edits 3:00 to 3:30). At 170 to 176 BPM a bar is about 1.4 s: **32 bars is 44 seconds**, 224 bars 5:09, 256 bars 5:53.
- **The 32-bar phrase is the unit**: DJs mix the next track in over a track's last 32 and bring it up over its first 32. Inside a phrase something changes every 8 bars, and the 8th and 16th bars carry a fill or an edit.

### The sections

| Section | Bars | What it is |
|---|---|---|
| INTRO | 32 (16 or 64) | No bass. Atmosphere first (pads, the top line, a voice), then the drums a layer at a time (the hats, a filtered break, the snare), each on an 8. The last 4 to 8 bars build: a snare roll, a riser, the mix thinning; the last bar or beat is silent but for a pad, so the drop lands. |
| DROP | 32 to 64 | Kick, snare and the bass together on the one. Variations every 8: a drum edit, a fill, the top line in and out. |
| SWITCH (the second half of a drop) | 16 to 32 | The same drums with a new bass line (the switch-up), or the drums edited, or a half-time stretch. |
| BREAKDOWN | 16 to 32 | The drums out, or only the hats: pads, chords (often a new progression), the melody, a voice; in liquid a piano or strings. |
| BUILD | 8 | The end of the breakdown: a roll that speeds up (quarters, eighths, sixteenths, thirty-seconds), the filter or a riser rising, the hats back; a silent last beat. A rewind (the record spun back and dropped again) is the genre's own reload. |
| DROP 2 | 32 to 64 | The drop again, or with a switch: a new bass, a half-time section, new drums (the "VIP"). |
| OUTRO | 32 | The mirror of the intro: the bass and the top out, the drums thinning to the hats and a pad, for the next track's intro. |

**Jungle** is cut finer: the break edited every 4 bars (the same hits rearranged, a roll, a kick moved), the sub with the break, a breakdown of pads or strings, the break back with another chop; 4:30 to 6:00.

### Shapes that work

| Shape | Bars | Length |
|---|---|---|
| Liquid roller: INTRO 32, DROP 32, SWITCH 32, BREAK 24, BUILD 8, DROP 32, SWITCH 32, OUTRO 32 | 224 | 5:09 at 174 |
| With half time: INTRO 32, DROP 48, BREAK 24, BUILD 8, DROP 32, HALF TIME 16, DROP 32, OUTRO 32 | 224 | 5:09 at 174 |
| Jungle: INTRO 32, DROP 32, EDIT 16, BREAK 24, BUILD 8, DROP 48, EDIT 16, OUTRO 32 | 208 | 4:54 at 170 |
| Mutes and effects only: INTRO 16, DROP 32, BREAK 16, DROP 32, OUTRO 16 | 112 | 2:34 at 174 |

### The moves

- **The drop is the bass and the kick together on the one**, after a silent bar or beat. Everything in the intro is arranged to make that one land.
- **Layers every 8 bars** in the intro; the top line in and out every 8 or 16 in a drop.
- **The switch-up**: the second 32 of a drop on a new bass line over the same drums.
- **Half time** for 8 or 16 bars: the snare on the third beat only, the bass held, the hats still at full speed.
- **The build's roll** speeding up into the drop, and the filter or HIGHS rising with it.

### In the game (iteration 7)

- **Can**: the bass in on the drop's one (a mute per bar), a silent bar before it (every track muted but the pad's), the intro's layers every 8, HIGHS rising as the riser, LOWS for a muffled intro, a switch-up as a section with a new bass pattern, half time as a section with new drums, another BUSY on the Bop Pot for a jungle edit, the breakdown's new chords (the Chord Bar's pad and the Crank follow at once), a roll as a new pattern on a track that carries no backbeat in that section.
- **Cannot, or not yet**: a break sample, chopping it (wall 2); a roll building in velocity inside one step (REPEAT is flat, wall 3); a riser sound; a silent last beat only (mutes are per bar, unless a section's changes reach the tracks' levels at a beat); a bass written by hand following the breakdown's chords; the rewind as a written move: the laptop's spin-back starts the song from the top when let go (`Deck`), which in a song of sections would jump back to the intro. The plans leave it out.

### Pressing a full track: what worked (package F, 2026-11-28)

All three full songs (`songs/night-bus-174/`, `songs/pot-jungle-170/`, `songs/drum-and-bass-full/`) were pressed from their loops in two sittings each (`full_session.py`; the batch is `auditions/2026-11-28-full-synthwave-dnb/`). What it taught:

- **FROM A LOOP first, then stretch it to the DJ's phrases.** Its drum and bass shape (intro 16, drop 32, break 16, drop, outro 16) becomes the 224-bar track by a tap on the intro's and the outro's length (16 to 32), the break 8 bars longer (24), and new sections made by COPY of the drop (the switch, the build, the half time, the edit), each renamed and given its length with the wheel.
- **Two drops of different lengths are two sections**: COPY the second drop's block and REMOVE the old one (the section stays, it plays at the first drop), then each has its own length and mutes.
- **The intro is mutes and two lanes**: the bass muted all 32 bars; the drums in layers every eight (hats, then the snare, then the kick, dragged along their rows); LOWS going OUT over the first eight or sixteen; HIGHS IN over bars 25 to 31; bar 32 everything muted but the pad (a tap on each row's cell). The drop then lands on the one with the reese.
- **The crash** is one hit on the cymbal in the drop section (and its copies), muted in every bar but the ones that start a phrase (bars 1, 17, 33). With two-bar drums it plays every second bar before the mutes.
- **The build**: a COPY of the drop, 8 bars, the drums made four bars (LENGTH, BAR 4) if they were two, the snare (or, where the snare carries a break, the clap) cleared and the four-bar roll written (GHOST quarters, GHOST eighths, sixteenths, ACCENT sixteenths with x2 in the last half bar); the kick and bass muted, the roll's track muted in bars 1 to 4 so it is heard in 5 to 8, HIGHS IN over 5 to 8.
- **The breakdown's new chords** are four keys on the laptop where the parts follow (Night bus, Pot jungle: the pad, the bells, the sub and the lead all move); a by-hand loop needs its keys cleared and the Chord Bar's HOLD on them, and its bass written again.
- **Half time** is a COPY of the drop with the kick and snare cleared and written again: the kick on the one, the snare on three with ghosts; the hats and the reese unchanged. Fourteen taps.
- **A jungle edit** is the Bop Pot's BUSY 5 into a copy of the drop (it writes into the section chosen), but its STYLE press puts the kit on again for the whole song (wall 9).
- **Numbers**, over the whole song: Night bus full 224 bars, 5:09, peak 0.84, -28.2 dBA; Pot jungle full 208 bars, 4:54, peak 0.86, -27.9 dBA; Drum and bass full 224 bars, 5:09, peak 0.81, -27.6 dBA. The breakdowns are quiet (the pad and the top alone for 16 bars); that is the form. Each sitting of pressing is under a minute of the game (a 32-bar grid's mutes are about 300 presses, mostly slides), so a song is two sittings.

### From a loop: the one-press version

For the laptop's FROM A LOOP (mutes and effects only), 112 bars (2:34 at 174):

1. INTRO, 16: bars 1 to 8 the pad and the top alone; bars 9 to 15 the drums but the kick, HIGHS from 0 to 0.5 over them; bar 16 everything muted but the pad, HIGHS let go.
2. DROP, 32: everything; the top line muted in bars 17 to 24.
3. BREAK, 16: the drums and the bass muted; bars 13 to 16 the hats back, HIGHS from 0 to 0.6 over them.
4. DROP, 32: everything.
5. OUTRO, 16: bars 1 to 8 the drums and the bass; bars 9 to 16 the drums alone.
