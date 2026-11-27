# Synthwave: how to make it with this game

**Maturity: 1 kept song** (Neon coast, kept by the user 2026-11-27: "All songs great love them"). Last changed 2026-11-28, by iteration 7's package F (both full songs pressed from their loops, waiting for the user: "Pressing a full song" in the structure section); before that F0's section on song structure and the factory's validation run. The user gave no notes yet: what they liked in particular is not known.

Builds on nothing. Close relatives, if they ever get folders: outrun, dreamwave, darksynth, chillwave, italo disco.

## The genre, in our own words

Synthwave is today's music pretending to be the soundtrack of a 1980s film, cop show or arcade game that never existed. It started in the late 2000s (Kavinsky, College, Lazerhawk, Mitch Murder, Miami Nights 1984) and grew branches: **outrun** (driving, bright, sunset over a coast road: The Midnight, FM-84, Timecop1983), **dreamwave** (slower, softer, nostalgic), **darksynth** (horror-film aggression, distorted basses, faster: Carpenter Brut, Perturbator). What they share is the gear of 1982-1988: analogue polysynths, drum machines, gated reverb, chorus, tape.

### Tempo and feel
- 80 to 118 BPM for outrun and dreamwave; darksynth 110 to 130 or a half-time feel. 100 to 110 is the heart of it.
- **Straight.** No swing at all: machines playing to a clock. The groove comes from sidechain pumping and the steady sixteenths, not from timing.
- Four-bar and eight-bar phrases; sections of 16 bars.

### Drums (drum-machine sounds: LinnDrum, DMX, 707, 909)
- **Kick**: either the rock beat (1 and 3, sometimes the "and" of 3 as a push) or four on the floor (the italo and disco side, usually above 110). Short, punchy, not boomy.
- **Snare on 2 and 4, huge**: the signature is the **gated reverb** snare: a burst of big reverb that is cut off hard after 200 to 400 ms, so the snare sounds enormous and yet the beat stays tight. Often a clap layered on it.
- **Hats**: steady sixteenths (or eighths), the offbeats accented, quiet in between. No swing.
- **Toms**: big pitched tom fills (high to low) at the end of a phrase. **Crash** on the downbeat of a new phrase.

### Bass
- **The octave pump**: eighth notes alternating the root and the octave above (root on the beat, octave on the "and"), on a saw or square bass with a short filter envelope. It is the single most recognisable synthwave sound, and it makes the music run.
- Alternatives: straight eighths on the root (the "driving" bass), or sixteenths in darksynth (the gallop).
- **Sidechained** to the kick: the bass and the pads duck on every kick and swell back, the pump.

### Chords
- Minor keys. The progression of the genre is **i - VI - III - VII** (Am F C G): heroic and sad at once. Also i - VI - VII - i, VI - VII - i, i - iv - VI - VII, and i - VII - VI - VII.
- **One chord a bar**, held: a wide pad of detuned saws (Juno, OB) with chorus and a slow attack; or brassy stabs. Plain triads and sus2s more than jazz chords: the colour is in the sound, not the harmony.

### Arpeggio and lead
- **The arpeggio**: sixteenth notes running up the chord's notes (root, third, fifth, octave or seventh), plucky and bright, with a dotted-eighth echo. It is the other half of the genre's motor.
- **The lead**: a saw or square lead with glide, or a sax, playing a simple minor or pentatonic tune over the top, soaked in reverb. Not always there in a loop.

### Production tricks
- Big reverb (hall, plate) on the snare, pads and lead; chorus on everything melodic; a little tape saturation.
- **Sidechain pumping** on bass and pads.
- Bright and wide: pads and arps wide, kick, snare and bass in the middle. It is not a dark genre: there is air on top (hats, arp, the snare's tail), unlike lo-fi.

### The loop formula (four bars)
Bar 1 to 4 one chord each (i VI III VII). Kick and gated snare, sixteenth hats; the octave-pump bass; a held pad; a sixteenth arpeggio up the chord with echo. A crash on bar 1, a tom fill at the end of bar 4 to turn the loop round.

## How to make it in this game

The whole first session is `songs/neon-coast/` (`session.py` is every press of the loop, kept as `loop.json`; `song.json` there is now the full song, pressed by `full_session.py`; `notes.md` has the rounds and numbers of both). Start from it. What it learned, part by part:

| Part | Where | What works (pressed in Neon coast) |
|---|---|---|
| Key, chords, tempo | Studio laptop | SCALE to minor, KEY to the root, type the four chords (1 6 3 7 is i VI III VII), FASTER. Typing makes the progression four bars and gives the empty synth tracks four bars. |
| Drums | Drum machine | Write bar 1 by pads (GHOST on for the soft hats), LENGTH 4 copies it, then the differences per bar (BAR 1 to 4 hold a bar on the pads). The Bop Pot has no style for it. Punchy kit; the kick wants DECAY down (0.5 s), DRIVE up (0.5), LEVEL full. |
| The gated snare | Drum machine, the CLAP voice | The engine has no gate. The stand-in: TUNE +4 (1.5 kHz), DECAY -16 (0.08 s), SHARP -15 (0.15), REVERB +7 (0.24), and on its fourth page BURSTS 6, SPREAD all the way (0.04 s): a 220 ms plateau that stops dead, laid on the snare (REVERB 0.2, DECAY 0.35 s). |
| Octave-pump bass | Studio keyboard, by steps | The Lug cannot. BASS, Pluck bass, note LENGTH 2, the root on the beats and (VELOCITY three notches down) the octave on the "and"s, four bars; DUCK 0.6 for the pump; CUTOFF x2 and RESO 0.4 for bite. Leave step writing (Enter) before turning VELOCITY, or the chosen step's note changes. |
| Pad | Chord Bar, then the keyboard | Chord Bar PAD, HOLD, PLAIN writes the part; then the keyboard's KEYS, SOUND to Supersaw chords, and on its AMP page ATTACK about 0.24 s, SUSTAIN 0.8, RELEASE 0.9 (F SUSTAIN 0.5): a stab made into a pad. LEVEL down to 0.1: everything here comes in hot. |
| Arpeggio | Crank | PLUCK five times (Folded pluck: the brightest by far, and clean), UP, 1/16, RANGE 1, REC and turn for the loop and a bar more. Its own echo (0.3) is the dotted eighth the genre likes. |
| Mix | Keyboard and drum machine | Aim, to the ear: the clap's gate -32, pad, bass and arp -33 to -34, kick -35, hats -40. |

- **Brightness.** The game's sounds are dark; the shipped synthwave song has 0.5 % of its energy from 1 to 4 kHz. Folded pluck, the supersaw and the gated clap brought Neon coast to 1.9 %. More would need brighter pads or a lead.
- **What could not be done**: a real gated reverb, a long master reverb, a tom fill down the toms, a fourth synth part for a lead tune. See `walls.md`.
- **Taste left to the user** (the tutorial's "try this" one day): the clap's spread (how long the gate holds), the pad's attack, FOLDED against SHORT pluck, the Crank's sevenths against pinned octaves.

## Song structure: from a loop to a song

Added by iteration 7's package F0 (2026-11-27), when songs got sections (`docs/specs/11-song-structure.md`). The genre's habits in our own words, then what the game can do of them. The plans are in `songs/*/structure.md`; nobody has heard one made.

### How long, and what form

- **3:30 to 5:00**, outrun around 4:00. At 100 to 118 BPM a bar is 2.0 to 2.4 s: four minutes is 100 to 120 bars.
- Synthwave is **a pop song or a film cue with no singer** (or with one): verses and choruses in 8 and 16 bars, a bridge, the last chorus bigger. Not a DJ's form: intros and outros are 8 bars, not 32.

### The sections

| Section | Bars | What it is |
|---|---|---|
| INTRO | 8 | The pad and the arpeggio alone, a filter opening over them; or a drum fill and a crash straight into the groove. |
| VERSE | 16 (8 the second time) | Half the energy: the kick on one and three (the rock beat) or half the drums, the bass held or pulsing on the root, the pad; the arp in its second half, or the lead's tune. |
| PRE-CHORUS | 4 to 8 | The lift: chords climbing to the VII (iv VI VII), the snare on every beat at its end, toms into the chorus. |
| CHORUS | 16 | Everything: four on the floor or the full beat, the octave pump, the big snare, a crash, the arp, the hook. |
| BRIDGE (or SOLO) | 16 | Drums out and building back, a new progression (VI VII v i, iv VI III VII), the pad and the arp alone; or a sax or guitar solo over the chorus's chords. |
| FINAL CHORUS | 16 to 32 | The chorus again, often twice, sometimes a semitone or a whole tone up. |
| OUTRO | 8 to 16 | The arp and the pad alone, the filter closing, the pad ringing out; or the drums out and the chorus fading. |

### Shapes that work

| Shape | Bars | Length |
|---|---|---|
| Pop form: INTRO 8, VERSE 16, PRE 8, CHORUS 16, VERSE 8, PRE 8, CHORUS 16, BRIDGE 16, CHORUS 16, OUTRO 8 | 120 | 4:37 at 104 |
| Without pre-choruses: INTRO 8, VERSE 16, CHORUS 16, VERSE 16, CHORUS 16, BREAK 16, CHORUS 16, OUTRO 8 | 112 | 4:04 at 110 |
| Mutes and effects only: INTRO 8, VERSE 16, CHORUS 16, BREAK 8, CHORUS 16, OUTRO 8 | 72 | 2:46 at 104 |

### The moves

- **The drums from half to full**: the kick on one and three in a verse, four on the floor in a chorus; the snare on every beat in the last bar of a pre-chorus.
- **The bass from held to pumping**: root notes in the verse, the octave pump in the chorus (the bass making the music run is the chorus's job).
- **Toms into every section** (the last bar of an 8 or a 16), a crash on the first bar of every chorus.
- **The filter opening** over the intro (on the arp or the whole mix), closing over the outro.
- **The last chorus bigger**: twice, or up a key, or with the lead doubled an octave up.

### In the game (iteration 7)

- **Can**: half and full drums as patterns of their own per section; the held bass and the pump per section; a pre-chorus or a bridge on its own chords, which the Chord Bar's pad and the Crank's arp follow at once; the tom fill on its own track, muted but in a section's last bar; a crash on a chorus's first bar only; LOWS or the master FILTER for the intro and the outro.
- **Cannot, or not yet**: the toms falling in pitch (wall 6); a last chorus in a new key (a section's chords are the song's key's); the arp and a tune at once (three synth tracks, wall 4); a gated reverb (wall 1); a sax or a guitar; a bass written by hand following a section's new chords (it is written again for the section).

### Pressing a full song: what worked (package F, 2026-11-28)

Both full songs (`songs/neon-coast/`, `songs/synthwave-full/`) were pressed from their loops in two sittings each (`full_session.py`; the batch is `auditions/2026-11-28-full-synthwave-dnb/`). What it taught:

- **Start with FROM A LOOP, then change it.** Its synthwave shape (intro, verse, chorus, break, chorus, outro) is already the right skeleton: the pre-chorus, a second verse, more choruses and a bigger bridge are COPY, AGAIN and LATER on its blocks, and the break becomes the bridge by a name, a length and new chords.
- **The verse must hold the bass back.** With the loop's pump in the verse as in the chorus, the shipped song ran two and a half minutes at one density (seen in the waveform). Half notes on the roots in the verse (CLEAR the bass in that section, eight notes by steps) make the chorus's pump the lift. Muting the gated clap and the arp in the verse's first half helps too.
- **Make the verse first, then COPY it** for the pre-chorus: the new section brings the verse's held bass to replace, and typing its chords re-voices the Chord Bar's pad and the Crank's arp at once. Bass by hand is written again per section (four roots, eight notes).
- **The pre-chorus climbs**: iv VI VII VII (two bars of the VII hanging over the chorus's i), the snare in eighths in its last bar (GHOST, plain, ACCENT for the rise), HIGHS IN over its last two bars as the riser.
- **A bridge on new chords should be heard clearly.** LOWS held over the pad and the arp alone is a near silence that hides the new harmony (wall 8): leave the first eight bars clear, bring the kick and the hats back on bar 9, everything on bar 13, HIGHS IN over the last two bars, the echo thrown on bar 8's last beat.
- **The last chorus bigger**: a COPY of the chorus with the kick on two and four added (eight taps: four on the floor over the rock beat). The old block taken out with REMOVE (the section stays, it plays elsewhere).
- **The shipped song's break on new chords** needs its keys cleared first (the Chord Bar writes only on empty keys), the lead left full (the Crank keeps the song's sound then), LOOP IT on the break while the Crank is turned with REC, and the bass written again (wall 9).
- **Numbers**: Neon coast full is 120 bars, 4:37, peak 0.93, -27.4 dBA over the whole song (the loop alone -26.3); Synthwave full 112 bars, 4:04, peak 0.83, -28.2 dBA. The quiet sections (intro, bridge, outro) bring the whole song's level down a dB or two against the loop: that is the structure, not a mix change.

### From a loop: the one-press version

For the laptop's FROM A LOOP (mutes and effects only), 72 bars (2:46 at 104):

1. INTRO, 8: the pad and the arp; the hats in bars 5 to 8; LOWS from 0.8 to 0 over the eight bars; the toms only in bar 8, the crash muted.
2. VERSE, 16: everything but the arp in bars 1 to 8, the arp in 9 to 16; the crash muted; the toms only in bar 16.
3. CHORUS, 16: everything; the crash in bars 1 and 9 only, the toms in 8 and 16.
4. BREAK, 8: the drums and the bass muted (the pad and the arp alone); LOWS from 0 to 0.5 and back over the eight bars.
5. CHORUS, 16: as above.
6. OUTRO, 8: the drums muted from bar 3, the bass from bar 5; LOWS from 0 to 0.9 over bars 3 to 8; the pad alone in bar 8.
