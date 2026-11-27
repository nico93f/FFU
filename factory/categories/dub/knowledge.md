# Dub: how to make it with this game

**Maturity: 1 kept song** (One drop, kept by the user 2026-11-27: "All songs great love them"; its full version and Dub, full wait for a verdict). Last changed 2026-11-28, by iteration 7's package F (pressing full songs, at the end); before that F0 (a section on song structure) and the factory's validation run. The user gave no notes yet: what they liked in particular is not known.

Read this first, then `walls.md` and the song folders.

## What it is

Jamaican studio music of the late 60s and the 70s: a reggae rhythm track (the riddim: drums and bass) remixed live on the mixing desk by an engineer who drops instruments in and out, throws a snare or a chord into a tape echo and lets it feed back, sweeps filters and drowns things in spring reverb. King Tubby, Lee "Scratch" Perry, Scientist, Augustus Pablo's melodica, later Mad Professor, and the UK sound systems (Jah Shaka). The bass is the lead instrument and is felt more than heard; the drums are sparse; everything else comes and goes in echoes. Dub is the parent of a lot: dub techno, dubstep, trip hop, drum and bass's basslines.

What makes a listener say "dub" before anything else, in order:

1. **Echo**: tape delays on the snare (or rim), the skank and the melody, repeating and feeding back until they wash out.
2. **A huge, round bass line** with gaps: melodic, low, the riff of the song.
3. **The one drop**: nothing on the one; kick and rim together on the drop.
4. **Space and drop-outs**: instruments missing for bars, then crashing back in; spring reverb splashes.
5. **The skank**: a short chord on the offbeat, the "chk" that tells you it is reggae.

## The formula

**Tempo and counting.** Roots reggae and dub run from about 60 to 90 BPM counted with the drop on three, or twice that (120 to 180) counted with the drop on two and four. The two are the same music. In this engine, a sixteenth step works best as the riddim's eighth: **set 65 to 78 BPM and count the 16-step bar as two reggae bars**. Then the engine's swing (which delays odd sixteenths) swings the riddim's eighths, as reggae swings them, and the Chord Bar's STABS (the four "and"s) are the skank exactly. The shipped `songs/dub.json` counts this way at 70.

In that counting (16 steps a bar):

- **The drop**: kick and rim (cross-stick) together on steps 4 and 12, nothing on step 0. That is the one drop.
- Steppers: the kick on every beat of the riddim (steps 0, 4, 8, 12, or every 2 steps for a driving one) under the same rim; rockers: the kick on the riddim's eighths.
- **Hats**: a steady timeline on every step or every other step, swung (song swing 0.2 to 0.4), the riddim's offbeats leaning; a ghost "chick-a" on some odd steps; an open hat now and then on the last "and". Delay on the hats makes them busier for free.
- Percussion: a shaker against the hats; hand drums (conga, bongo, akete) answering, often with echo; a crash only at a big moment.
- Fills: a rim or tom turnaround at the end of the 4th or 8th riddim bar, sparingly.

**The skank**: a short chord (a sixteenth or less) on every riddim offbeat (steps 2, 6, 10, 14), guitar and keys together; minor triads, no root (the bass has it), in the middle register; the second of each pair a little softer. With an echo of about a dotted eighth it becomes "chk-a". The organ "bubble" fills the sixteenths around the offbeats, softly.

**Chords**: minor, one or two chords: i alone, i to iv, i to VII (Am G), i iv v; a chord for one or two riddim bars. Major ones exist (I IV V) but dub leans minor.

**Bass**: the song. Low (E1 to E2, 40 to 80 Hz), round, nearly a sine with the treble rolled off. A riff of one or two riddim bars that outlines the chord (root, minor third, fourth, fifth, the fifth under the root, the seventh), lands on the strong beats with a note or two on the syncopated sixteenths around them, and **leaves holes** (often nothing on the one, a held note across the drop). Repeats until it hypnotises; changes only with the chord.

**Melody**: melodica, a horn section, a bell, an organ line; a short phrase now and then, mostly as a splash of echo. Pentatonic minor.

**Production (the dub itself)**:

- Tape echo (a quarter, a dotted eighth, or an eighth triplet) with heavy feedback (0.55 to 0.75), its repeats darkening; thrown on single hits of the rim, the skank, a horn, by turning a send up for one hit.
- Spring reverb, splashed on the snare and on the whole mix when the desk is kicked.
- High-pass and low-pass sweeps on the whole mix or a part.
- **Mutes**: the mix is made by taking parts out and putting them back, live, every few bars.
- Tape saturation and hiss.
- The bass loud and mono; the drums a little quieter than in hip hop; echoes panned and wide.

**Structure**: the riddim loops for ever; the dub is in how the mix changes over it. Within a loop that plays for ever, the movement has to come from echoes that do not line up with the bar (a dotted-eighth echo comes round differently every beat) and from sparse parts that play only every other bar.

## Levels that sound right in this engine

From the shipped `songs/dub.json` rendered for eight bars: mix -27.5 dBA, peak 0.63; kick -37.0 dBA, rim (snare track) -40.4, hat -42.9, bass -33.1 (the loudest part, 21 % of it under 60 Hz), keys -29.9, lead -33.7; 93 % of the energy under 250 Hz. Dub is the bass's music: the bass should be at or above the kick to the ear.

## How to make it with this game

From the first song (`songs/one-drop/`: its `notes.md` has every round, its `session.py` every press). Read `../lofi/knowledge.md` too for the drum machine's and the studio keyboard's traps.

**The order that works**: the laptop first (key, chords, tempo), then the drums on the drum machine, the bass on the studio keyboard, the skank on the Chord Bar, the mix and the melody on the keyboard, PLAY last; everything while stopped.

**Song**: the laptop: SCALE (minor), KEY to the key, the chords typed (1 7 is i VII, two bars; 1 1 4 4 is i i iv iv), the trackpad's wheel down to 68 to 76 BPM (a notch a beat a minute). Count a 16-step bar as two reggae bars (see the formula above).

**Drums**: by hand (the Bop Pot has no reggae). On the drum machine: KIT to Dusty (the wheel, ten back from the empty song's Punchy), SWING to about 0.36. The snare made a Rim (its sound five on with ]; LEVEL up to about 0.9, the rim is quiet), the percussion a Warm conga (three on). Sends on the next page of knobs (MIX/SEND): the rim's and the conga's ECHO at 0.3. Bar 1: kick and rim on 4 and 12; with GHOST, hats on 0 3 4 7 8 11 12; without, hats on 2 6 10 14. LENGTH, bar 2: a ghost rim on 7, the conga answering (9, 11), the open hat on 14 with the closed hat there taken off. LENGTH, bar 4: a tom pickup on 14 and 15. Dusty kick at 1.0 is enough for the drop; the Hand percussion kit's kick is too much sub.

**Bass**: written by hand on the studio keyboard (BASS; `key:N` is MIDI 12 + N). Sub bass, LEVEL up to about 0.7 and **DUCK to zero** (the empty studio song's bass pumps under the kick). A riff of one 16-step bar per chord with holes; write the first two bars, then the keyboard's LENGTH and bar 4 to copy them (do this before the Chord Bar writes the keys, or the keys' part becomes plain), then change bar 4's end.

**Skank**: the Chord Bar on ORGAN (House organ), STABS, PLAIN: a short triad on every "and". Then on the studio keyboard KEYS's ECHO up to about 0.3. "Dub chord" is a dark dub-techno stab, not a skank.

**Melody**: a few notes on Hollow lead (a melodica stand-in), ECHO 0.5, in every second bar.

**The balance that sounded right** (to the ear, dBA): bass -34 (the loudest of the rhythm, half of it under 60 Hz), skank -31, melodica -33, kick -38, rim -39, hats -43, conga -46.

**What the studio cannot do**: echo throws, the echo's feedback and time, the reverb, drop-outs over time, filter sweeps; see `walls.md`. The A take borrows the shipped dub song's master (feedback 0.55, a 2.8 s reverb, tape).

## Song structure: from a riddim to a version

Added by iteration 7's package F0 (2026-11-27), when songs got sections (`docs/specs/11-song-structure.md`). The genre's habits in our own words, then what the game can do of them. The plans are in `songs/*/structure.md`; nobody has heard one made. Of all the genres here, dub gains the most from sections: it was always made by changing the mix over time, which a loop could not do (walls 1 and 3).

### How long, and what the unit is

- **A dub "version" is 3:00 to 4:30** (the B-side of a vocal single); a **discomix**, the vocal song running straight into its dub, 6 to 8 minutes; a modern sound-system dub 5 to 7.
- Counted the way this game counts dub (a 16-step bar is two riddim bars, at 65 to 78 BPM), a game bar is 3.1 to 3.7 s: **four minutes is about 70 game bars**.
- The unit is the riddim's phrase of 4 or 8 riddim bars, which is **2 or 4 game bars**. The mix changes every 2 to 4 game bars; a section is 8 game bars (16 riddim bars) or 4.

### The sections

Dub has sections less than it has one riddim mixed many ways in a row:

| Section | Game bars | What it is |
|---|---|---|
| INTRO | 2 to 4 | A drum roll or the drums alone, or the bass alone in the echo, or a horn phrase; the riddim crashes in on the one. |
| RIDDIM | 4 to 8 | Drum and bass and the skank: the rhythm track as it is. |
| MELODY (where the voice was) | 8 | The melodica, the horns or the lead playing the tune, each phrase's last note thrown into the echo. In a discomix, the song itself: a VOCAL (verse) and a CHORUS, often on a second progression. |
| DUB | 8 | The desk takes over: parts out every 2 to 4 riddim bars (the bass alone; the drums alone; the skank alone in the echo), a throw on the last beat of a phrase, the echo's feedback turned up until it washes and pulled back, a reverb splash, a high-pass taking the bass away and **the bass dropping back in on the one**, which is the dub's "drop". |
| STEPPERS (a switch) | 8 | In UK sound-system dub, the kick on every riddim beat for drive, the rest the same; the one drop comes back after. |
| OUTRO | 4 to 8 | The riddim drops out a part at a time, and the last throw rings out in the echo with nothing under it; or a fade with the echo feeding back. |

### Shapes that work

| Shape | Game bars | At 72 BPM |
|---|---|---|
| A version (mutes and effects only): INTRO 4, RIDDIM 8, MELODY 8, DUB 8, MELODY 8, OUTRO 4 | 40 | 2:13 |
| A version with a switch: INTRO 4, RIDDIM 8, MELODY 8, DUB 8, STEPPERS 8, STEPPERS DUB 8, MELODY 8, DUB 8, OUTRO 8 | 68 | 3:47 |
| A discomix, shortened: INTRO 4, RIDDIM 8, VOCAL 8, CHORUS 8, VERSION 8, VERSION DEEP 8, VOCAL 8, CHORUS 8, DUB OUT 8 | 68 | 3:47 |

### The moves

- **The mute is the main instrument**, the echo throw the second, the bass drop the third: the bass out for 2 to 4 riddim bars and back on the one.
- **Echo throws**: one hit (a rim, a skank chord, the melodica's last note) sent into the echo and the send pulled back, so its repeats ring on alone; or the whole mix thrown for a beat.
- **The echo's feedback** pushed past 0.7 for a bar or two, into a wash that builds on itself, and pulled back before it runs away.
- **The splash**: the reverb's level thrown up for a beat (the spring kicked), and back.
- **Filters**: a high-pass sweeping the bass and the kick away over a few bars and let go on the one; the whole mix underwater (a low-pass) for a phrase.

### In the game (iteration 7)

- **Can**: mutes per bar (a game bar is two riddim bars: a drop-out is two riddim bars at least); the laptop's ECHO (`throw`) held over a beat, for a throw of the whole mix; a track's own echo send turned up for a beat and back, for a throw of one part, if a section's changes reach a track's knobs at beat positions; the master's `echo_feedback` and `reverb_level` swept; HIGHS swept up to take the bass away and let go on the one; LOWS for underwater; FREEZE held over two beats for a held cloud.
- **Cannot, or not yet**: a drop-out of one riddim bar (half a game bar) unless the changes reach a track's level or mute at a beat; the spring's own boing; a tape echo's pitch smear; the echo's time per section (if the master's time is one for the song). A bass riff written by hand does not follow a section's new chords: a chorus on new chords has its riff written again.

### From a loop: the one-press version

For the laptop's FROM A LOOP (mutes and effects only), the version, 40 game bars (2:13 at 72):

1. INTRO, 4: bars 1 and 2 the drums alone, bars 3 and 4 the drums and the skank; ECHO held over the last beat of bar 4.
2. RIDDIM, 8: everything but the lead.
3. MELODY, 8: everything; ECHO held over the last beat of bar 8.
4. DUB, 8: bars 1 and 2 the drums and the bass; bars 3 and 4 the bass alone with the rim; bars 5 and 6 everything but the bass; bars 7 and 8 everything. `echo_feedback` from the song's own up to 0.75 over bars 3 to 6, back on bar 7's one; ECHO held over the last beat of bar 6.
5. MELODY, 8: everything.
6. OUTRO, 4: bars 1 and 2 the drums and the bass; bars 3 and 4 everything muted, ECHO held from the last beat of bar 2 to the end, `echo_feedback` at 0.75: the tails ring out alone.

### Pressing a full song (package F, 2026-11-28)

One drop and Dub, full were pressed on the ARRANGE page (`songs/*/structure.md`, "As pressed"); the order that works for any genre is in `../lofi/knowledge.md`, "Pressing a full song". For dub:

- **The mute works now, per game bar** (two riddim bars): the dub sections are the loop with parts taken out in pairs of bars (drum and bass; the bass alone with the rim; everything but the bass; the bass dropping back in on the one), and that alone makes a riddim into a version.
- **The desk is the laptop's ECHO lane** until the echo's feedback and the sends are reachable (`walls.md`, as pressed 1): a tap on a bar throws its last beat (the whole mix), a drag over two bars holds the mix in the echo, which washes (best over a bar or two where little plays: the bass alone with the rim); an echo thrown on a bar's last beat and held ON over the muted bars after it ends a song in its tails. LOWS IN and held ON is underwater; HIGHS IN over four bars sweeps the bass and the kick away before the drums play alone.
- **A section that is another's patterns on the desk** (STEPPERS DUB from STEPPERS) is a COPY made after the patterns are written, not before.
- **A steppers switch is one pattern**: the kick on every second step (every riddim beat), the drop's two hits as they were, the six new ones three notches softer. After sixteen bars of it, the one drop's return is the song's drop. It pushes the peak to 0.94 over a sub bass.
- **A discomix** (the vocal song, then its dub) suits a shipped riddim with a lead that plays where a singer would: a vocal line on the lead and a chorus on VI VII i (its skank from the Chord Bar's STABS, PLAIN; a new riff and phrase) make the song half, the loop on the desk the dub half.
- Levels: within half a dB of the loops (-27.5 to -28.1 dBA); the intro of the drums alone 6 to 7 dB under the riddim.
