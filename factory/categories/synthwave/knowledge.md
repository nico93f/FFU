# Synthwave: how to make it with this game

**Maturity: 1 kept song** (Neon coast, kept by the user 2026-11-27: "All songs great love them"). Last changed 2026-11-27, by the factory's validation run. The user gave no notes yet: what they liked in particular is not known.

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

The whole first session is `songs/neon-coast/` (`session.py` is every press, `notes.md` the rounds and numbers). Start from it. What it learned, part by part:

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
