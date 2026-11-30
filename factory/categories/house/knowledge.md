# House

**Maturity: 1 kept song** (Back room piano, kept by the user 2026-11-27: "All songs great love them"), and two full songs waiting (Back room piano and House, full, 2026-11-28). Last changed 2026-11-28, by iteration 7's package F (Part 3, "Made in the game": the full songs pressed and measured; before that F0's plans and the factory's validation run). The user gave no notes yet: what they liked in particular is not known.

How house is made, in our own words, and how to make it with this game. Part 1 is the genre: tempos, grids, parts and the tricks that make a loop sound like house (patterns only, no melodies taken from records). Part 2 is the game: which instruments, sounds and settings get there, what worked and what did not, from the songs in `songs/`. Part 3 is how a loop becomes a whole track: sections, builds, breakdowns, DJ intros. Read `walls.md` for what the game cannot do yet, and `feedback.md` for what the user said.

# Part 1: the genre

Grids are one bar of sixteenths, `x` a hit, `.` nothing, counted from 0: steps 0, 4, 8 and 12 are the beats ("one", "two"...), 2, 6, 10, 14 the offbeat eighths ("and"), 1, 5, 9, 13 the "e" and 3, 7, 11, 15 the "a".

```
step   0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15
count  1 e & a 2 e & a 3 e &  a  4  e  &  a
```

## What it is

Dance music on a steady four-on-the-floor kick, built for DJs to mix for hours: a groove first, harmony second, melody last. It grew out of disco in Chicago and New York in the 1980s (drum machines playing what the disco drummer played, a bass line and a chord riff under a voice) and splits into strands that differ mostly in tempo, swing, sounds and how much harmony there is:

| Strand | Tempo | Feel | What carries it | References |
|---|---|---|---|---|
| Classic / Chicago, NY and garage house | 120 to 126 | swung, bouncy | piano or organ chords in a syncopated comp, an organ or synth bass that jumps octaves, a vocal | Frankie Knuckles, Marshall Jefferson, Masters at Work, the "M1 organ" records of the early 90s |
| Deep house | 118 to 124 | laid back, swung, soft | lush minor 9th and 11th chords (Rhodes, pads, chord-memory stabs), a round sub bass, congas and shakers | Larry Heard (Mr. Fingers), Kerri Chandler, Moodymann |
| Tech house | 124 to 128 | straighter, tight | a rolling, syncopated bass and the percussion; one stab or none | the club records of the 2010s (a big, dry kick, a "talking" bass) |
| Filter or French house | 120 to 126 | bouncy | a looped disco chord riff under a filter that opens and closes over bars | Daft Punk, Stardust-era records |

## Tempo and swing

- 118 to 128 BPM; 122 to 124 is the middle of the road.
- The sixteenths are swung: every second sixteenth is played late, the shuffle of an MPC at 54 to 62 % (in this engine's terms, `swing` 0.15 to 0.35, where 1 is a full triplet). Deep and classic house swing more; tech house less or not at all. The beats and the offbeat eighths stay on the grid, so the kick, the clap and the open hat stay tight while the hats and shakers between them lilt.

## Drums

| Part | Grid | Notes |
|---|---|---|
| Kick | `x...x...x...x...` | Every beat, all through, the same weight. A ghost kick on step 15 (or 3) now and then pushes into the beat ("the skip"). It drops out for a break and comes back. |
| Clap (or snare, or both layered) | `....x.......x...` | Two and four. A clap with a short room or plate reverb; a softer second clap or a snare ghost on step 7 or 15 makes it talk. |
| Open hat | `..x...x...x...x.` | The house signature: the "tss" on every offbeat eighth, between the kicks. Cut short by the closed hat a sixteenth later (the choke). |
| Closed hat or shaker | `xxxxxxxxxxxxxxxx` | Sixteenths, swung, with accents: the offbeat and "a" strong, the "e" soft. Or only eighths. |
| Percussion | rim `x..x..x...x..x..`, conga `...x......x..x..` | Syncopated hand drums and rims in figures of 3 + 3 + 2 (the clave's offspring). Bongos and congas carry deep house; a tambourine on sixteenths, classic. |
| Ride | `..x...x...x...x.` or `x.x.x.x.x.x.x.x.` | On the offbeats or the eighths, for lift in deep and tech house. |
| Crash | the one of an 8 or 16 bar block | Marks a new section. |
| Fills | the last beat or two of every 4th or 8th bar | A snare or clap roll building in velocity (`x x x x` on 12 to 15, or doubled), a tom run, or simply taking the kick out for a beat. |

The groove lives in the velocities: no two neighbouring hats at the same weight, ghosts at a third to a half of the loudest hits, and the swing on the in-between sixteenths only.

## Bass

- **It sits between the kicks.** The kick owns the beat; the bass plays the offbeats and the sixteenths around them, so the two never hit together and the low end breathes.
- **Offbeat bass**: the root on every "and" (`..x...x...x...x.`), short, pumping. The simplest house bass.
- **Syncopated bass**: a figure of a few notes across the bar with octave jumps (root, octave up, back), a fifth or a seventh for colour, and a pick-up on step 14 or 15 into the next bar's root. Classic house plays it on an organ bass (a bright, short, slightly hollow tone); deep house on a round sine bass; acid house on a squelchy resonant one.
- **It follows the roots of the chords**, one chord per bar or per two bars, and leads into the next root by a half or whole step.
- **Sidechain**: the bass (and the pads and stabs, less) ducks for an instant under every kick and swells back over an eighth: the pump.

## Chords

- **Classic piano house**: a piano playing short chords in a syncopated comp, for example `x..x..x...x.x...` or `x..x..x.x..x..x.`, accents on the off-beat hits, with inversions near middle C so the chords move by a step or two. Colours: minor sevenths and ninths, the dorian move (a minor chord and the major chord a fourth above it: i7 to IV7, "the house change"), or major I, vi, ii, V.
- **Deep house**: lush, rootless minor 9th and 11th chords on a Rhodes or a pad, held or played twice a bar, with the root left to the bass.
- **Stabs**: one short chord (a sixteenth or two), often a single minor 7th, on the offbeats or in a 3-3-2 figure, with a dotted-eighth delay so it echoes into the gaps (the Chicago "chord memory" stab).
- **Organ stabs**: the early 90s sound, bright and short.
- Voicing rule of thumb: the top note moves least; nothing in the low register but the bass; the chord keeps out of the kick's and the bass's way (above about 200 Hz).

## Progressions

- One chord vamped for a long time is normal; harmony is the colour, not the story.
- Two chords: i to iv, i to VII, the dorian i to IV (Am7 to D9), ii to V.
- Four chords, a bar each: minor i, VI, iv, v (or VII); major vi, IV, I, V; I, vi, ii, V for the soulful, gospel-touched end.
- The change usually comes on the bar line; in a classic comp the next chord is often anticipated by a sixteenth (played on step 15 of the bar before).

## Leads and hooks

- House is carried by a voice, and without one by a **hook**: a short riff of two to five notes, repeated, often call and response (a phrase in bars 1 and 3, its answer in bars 2 and 4).
- Piano riffs in octaves, organ riffs, a whistle-like synth, a plucked or bell motif, chopped vocal syllables.
- Sparse: the lead leaves the beat's gaps for the groove.

## Production tricks

- **The pump**: everything but the kick and the hats ducked by the kick.
- **Filter sweeps**: a low-pass on the whole loop (or the chords) opening over 8 or 16 bars into the drop; a high-pass on the build.
- **Delay and reverb**: a dotted-eighth delay on stabs and claps, a short plate on the clap, a longer room on the chords.
- **Swing and velocity** on the hats and percussion, never on the kick.
- **Arrangement**: blocks of 8, 16 and 32 bars; energy from taking parts out and putting them back (the kick out for the break, the bass in on the drop); a fill and a crash at each block.
- **Low end**: one sound per moment under 120 Hz (kick or bass), mono.
- **Repetition with small changes**: the loop stays; what changes is a hat opening, a percussion part coming in, a filter, a chord's colour.

## Checklist for a house loop

1. Four on the floor, clap on two and four, open hat on every offbeat.
2. Swung sixteenths on a shaker or closed hat, with accents.
3. A bass that never lands on the kick, ducked by it.
4. Chords of sevenths and ninths in a syncopated comp, or held and lush.
5. A hook or nothing; no busy melody.
6. Something that varies: a pick-up, a fill at the end of the loop, a percussion part that differs in bar 4.

# Part 2: making it with this game

What the studio can do for house, learnt from the songs made so far. Everything here was pressed in the studio (loops of up to four bars; see `walls.md` for what it cannot do).

## The songs so far

| Song | Strand | How | Verdict |
|---|---|---|---|
| `songs/back-room-piano/` | classic piano house, G dorian, 123 | the pot's skeleton, the drum machine, the keyboard by steps, the laptop | waiting |
| package H's house loop (`auditions/2026-11-27-studio-loops/`, made before the factory, not in this folder) | deep house, A minor, 124 | the easy instruments: the pot's Shuffle, the Lug's OFFBEAT, the Chord Bar's ninths, the Crank's glass arpeggio | waiting |

## Which instrument for which part

| Part | Instrument | Notes |
|---|---|---|
| Key, chords, tempo | laptop | SCALE steps through major, minor, dorian...; KEY - and + move the root a semitone; the chord keys 1 to 7 type a progression bar by bar (the mark moves on); five named house progressions on Y U I O P (Top four, Up all night, Deep end, Hands up, Disco ball: the dorian i i IV IV). Typing chords makes the empty synth tracks as long as the progression. Its chord keys' names are wrong after a key change (a bug, `walls.md`); trust the screen. |
| The skeleton of the beat | Bop Pot | STYLE HOUSE and a BUSY: 1 four on the floor (kick, clap, open hats), 2 Pedal (a closed hat on the beat, a shaker), 3 Shuffle (shaker sixteenths, a ghost clap), 4 Jack, 5 Peak. The first groove into empty drums brings the Club kit, 122 and BOUNCY (swing 0.25). Two bars. |
| The details of the beat | drum machine | Percussion layers, velocities, the fill bar. Writing on top of the pot's groove is fine: the pot then shows OWN. |
| An offbeat bass | Lug | OFFBEAT, PUMP on; the knob between ROUND and PLUCK (H). |
| A syncopated bass (organ, octave jumps) | keyboard, by steps | None of the Lug's grooves keeps off the beat with octave jumps. |
| Held or stabbed chords | Chord Bar | HOLD, PULSE, STABS (the four "and"s: not with the Lug's OFFBEAT, they land on the same steps), LAZY TWO, ROLL; COLOUR LUSH gives rootless ninths over a low root, voiced with the least movement. |
| A syncopated piano comp | keyboard, by steps | Key by key: CHORD stacks root positions only. |
| An arpeggio or a pluck line | Crank | H's: Glass pluck, UP-DOWN, 1/16, RANGE 1, REC and turned through the loop. |
| The mix | keyboard (each track's first page: LEVEL, PAN, DUCK, ECHO, REVERB), drum machine (each voice's LEVEL, the second page for PAN, DUCK, ECHO) | The easy instruments have no levels. |

## Sounds that suited it

| Part | Sound | Setting | To the ear (8 bars) |
|---|---|---|---|
| Kick, clap, hats | the Club kit (from the pot) | kick 118, clap 106, open hat 94 (the pot's), closed hat 84 | -33, -33.5, -47 and -45.6 |
| Shaker | Shaker (the kit's perc) | level 0.4; velocities: the "and" 100, the "a" 76, the beat 60, the "e" 44 | -42 |
| Bongos | Bongo, on the tom track (its SOUND two on) | level 0.22 | -41 |
| Organ bass | Organ bass | level 0.54, duck 0.5 | -36.6 |
| Piano | Piano house | level 0.07: it comes in hot (-30 dBA at its own level) | -35.6 |
| Strings behind | Silk pad | level 0.08, D5 to A5 over the piano; it is -26 dBA at its own level and masks the piano unless far down | -39 |
| Deep house chords (H) | Chord memory, warmer | | -36 |
| Deep house bass (H) | the Lug's knob between ROUND and PLUCK | | -36 |

Swing 0.25 (the pot's BOUNCY) suits classic house: the shaker, the hats on the "a" and the piano hits on the "a" lilt, the beats stay put.

## Levels that balanced

To the ear, eight bars rendered: kick about -33 dBA, clap -33.5 to -34.5, chords -35 to -36, bass -36 to -37, a pad -39, hand drums and shaker -41 to -43, hats -45 to -48; the mix about -28 dBA with peaks at 0.8. The shipped house song (`songs/house.json`) is the same shape.

## Pressing it (for the next agent with a script)

- The machinery of this run, `auditions/2026-11-27-factory-house-techno/`: `studio.py` (a `Session` whose helpers turn "these hats at these velocities", "this chord on this step" into presses), `play.py` (plays a session in a hidden window, in real time, and saves the studio's song), `make.py` (keeps the songs here, writes the presses and the batch). Copy them.
- Write everything while the loop is stopped and press PLAY last: while it plays, the drum machine's and the keyboard's pads follow the bar playing.
- Write bars 1 and 2, then LENGTH 4: new bars that are empty are filled with copies. Then change only the bar that differs (the fill).
- On the drum machine a tap on a hit takes it away; the wheel over a hit changes its velocity, 8 a click; Shift held makes a tap an accent (127). In the CHANCE view a tap steps a hit through 100, 75, 50, 25 %; in the REPEAT view through x1 to x4.
- On the keyboard a step pad chooses a step, a key writes a note there with the sticky VELOCITY, LENGTH and CHANCE (turn them while the chosen step is empty, or they rewrite its notes), the chosen pad again goes back to live. The step pads stand for the bar on show (BAR buttons).
- The keyboard's LENGTH sets all three synth tracks at once, and turns any part that follows the chords (the Lug's, the Chord Bar's) into notes by hand: set it before they write.
- Sounds step one at a time through the whole library (`Patch.library` order: basses, keys, organs, chords, pads, plucks, mallets, leads, common first).

## What to try next

- A hook: a piano riff in octaves, or an organ stab riff over bars 2 and 4 on the lead.
- Tech house: the Warehouse kit, a rolling syncopated bass on the keyboard, one stab with echo, no chords.
- Deep house on the easy instruments is H's; a deep house with the Chord Bar's LUSH chords on HOLD under a keyboard-written bass would join the two ways.

# Part 3: song structure

Added by iteration 7's package F0 (2026-11-27), when songs got sections (`docs/specs/11-song-structure.md`). The genre's habits in our own words, then what the game can do of them. The plans are in `songs/*/structure.md` (and the house loop's in `../studio-loops/songs/house-loop/`); nobody has heard one made.

## How long, and how it is counted

- **A club mix is 5:30 to 7:30**, most 6 to 7 minutes; a radio edit 3 to 4. At 120 to 126 BPM a bar is about 1.9 to 2.0 s: **32 bars is about a minute**, a 6:15 track about 190 bars.
- **Everything is in blocks of 8, 16 and 32 bars.** A change lands on the first bar of a block; a fill, a crash or a drop-out marks the last bar (or beat) of one. A DJ counts in 32s and mixes two records over 16 or 32 bars, so a track that breaks the grid is hard to play.
- Energy comes from **parts going out and coming back**, not from new parts: the kick out for the breakdown, the bass in on the drop.

## The sections

| Section | Bars | What it is |
|---|---|---|
| INTRO (the DJ's) | 16 to 32 | Drums only, built up every 8 bars: the kick and the hats, then the clap and the open hat, then the percussion. Nothing tonal for the first 16 or so, so two records can be mixed without their keys clashing. |
| GROOVE | 16 | The bass in, the chords teased (filtered, or only a hit now and then). |
| MAIN (A) | 16 to 32 | The chords; the hook or the voice in its second half. |
| BREAKDOWN | 16 to 32 | The kick out (often the bass and the clap too): chords, a pad, a piano, a voice; the energy's low point, a third to a half of the way through (2:30 to 3:30). Often a new progression, or the chords held long and drowned in reverb, or the loop under a closing low-pass. |
| BUILD | 4 to 8 | The end of the breakdown: a snare or clap roll getting faster (quarters, eighths, sixteenths, then doubled), a filter opening, a riser, the hats coming back; a beat of silence (or the kick out) right before the one. |
| DROP (MAIN B) | 32 | Everything back on the one with a crash: the peak. |
| DROP DOWN | 8 to 16 | Back to the groove for a while (kick, bass, hats, the percussion): the DJ's favourite stretch, and the room to bring the hook back. |
| OUTRO (the DJ's) | 16 to 32 | The mirror of the intro: the tonal parts out first, then the percussion, down to the kick and the hats. |

## Shapes that work

| Shape | Bars | At 124 BPM |
|---|---|---|
| Classic club mix: INTRO 16, GROOVE 16, PIANO 16, FULL 16, BREAK 16, BUILD 8, DROP 32, DROP DOWN 16, FULL 16, OUTRO 32 | 184 | 5:56 |
| DJ tool, one long breakdown: INTRO 32, MAIN 32, BREAK 16, BUILD 8, DROP 32, DROP DOWN 8, DROP 32, OUTRO 32 | 192 | 6:12 |
| Deep house: INTRO 16, GROOVE 16, CHORDS 16, FULL 16, BREAK 16, BUILD 8, DROP 32, DROP DOWN 8, FULL 8, OUTRO 24 | 160 | 5:10 |
| Radio edit: INTRO 8, MAIN 32, BREAK 16, BUILD 4, DROP 32, OUTRO 8 | 100 | 3:14 |

## The moves

- **Layers**: a part in on the first bar of a block, out on the first bar of another; every 8 bars something changes, every 32 something big.
- **The filter**: a low-pass on the whole mix (or the chords) opening over 8 to 32 bars into a drop, closing in a breakdown; filter house makes the whole track out of it. A high-pass thinning the build's last bars, let go on the one.
- **Fills**: a snare or clap roll over the last beats of the 8th or 16th bar; the kick out for the last beat; a crash on the first bar of each block.
- **The roll that builds**: four bars or eight, quarters, then eighths, then sixteenths, then thirty-seconds, louder all the way.
- **Throws**: a stab or the clap thrown into the echo on the last beat before a breakdown or a drop.
- **The drop**: kick and bass back together on the one, after a beat or a bar without them.

## In the game (iteration 7)

- **Can**: the layers, by mutes per track per bar; the FILTER, LOWS and HIGHS on the laptop swept over 8 to 32 bars; a crash on the first bar of a section (the cymbal track, muted in its other bars); a roll as a new pattern on a drum track that carries nothing else (the snare, when the clap has the backbeat; or the clap when the snare has it); fills moved from every fourth bar to every eighth or sixteenth by muting the fill's track in the other bars; the breakdown's new chords, which the Chord Bar, the Lug and the Crank follow at once; the echo throw (ECHO held over a beat).
- **Cannot, or not yet**: a riser (no noise sweep: HIGHS rising is the stand-in); a voice; a roll that builds over eight bars as one pattern (a section's patterns are four bars: the roll plays in the second four, its track muted in the first); a bar of silence before the drop only by muting every track, and a single beat of it only if a section's changes reach the tracks' levels at a beat; a part written by hand (Back room piano's piano, every shipped song's parts) following a breakdown's new chords: it is written again for that section.

## From a loop: the one-press version

For the laptop's FROM A LOOP (mutes and effects only), about two minutes and a quarter, 72 bars (2:19 at 124):

1. INTRO, 16: bars 1 to 8 the kick and the hats (closed and open); bars 9 to 16 all the drums.
2. BUILD, 8: all the drums, the bass and the chords, the lead muted; the master FILTER from 400 Hz up to its top over the eight bars.
3. DROP, 16: everything.
4. BREAK, 8: the kick, the clap and the bass muted; LOWS from 0 to 0.5 over bars 1 to 6 and back to 0 over 7 and 8.
5. DROP, 16: everything.
6. OUTRO, 8: bars 1 to 4 the drums and the bass; bars 5 to 8 the kick and the hats.


## Made in the game: the full songs (iteration 7, package F)

Back room piano (184 bars, 5:59) and House, full (192 bars, 6:12) were pressed from their loops on the studio laptop's ARRANGE page (2026-11-28; the sessions are `auditions/2026-11-28-full-house-techno/sessions.py`, every press in each song's `presses.json`). Nobody has heard them; they were judged by renders, spectrograms and the loudness of each section (`loudness.py` there).

**Pressing a club mix, in this order** (it is the order that works):

1. Load the loop off the game's list (the key left of 1), walk to the studio's laptop and press PLAY to stop it there (the song becomes the studio's own). A shipped song has no chords in its file: type the loop's chords on the chords page now, so every copy has them.
2. A for ARRANGE, then COPY once for every section the song will have, from the clean loop, so that no mute or lane carries over. Then each block in turn: its name (1 to 8 for INTRO ... OUTRO, T and the letters for GROOVE, PIANO, FULL, DROP DOWN) and its length (the wheel over the length, four bars a click: 32 bars is seven).
3. The new material, section by section (choose the block, walk to the instrument, write, walk back): a track has a row on the grid only once it has notes in the section, so the crash, the roll and a break's parts go in before the mutes.
4. The mutes and the lanes, block by block: a tap on a track's name mutes it all through, a drag along its row a run of bars, a tap a single bar.
5. A section heard twice (FULL, DROP) is made once, then AGAIN (R) and moved with ] to its second place: changing one changes both.
FROM A LOOP was not used: its 72 bars are too short for a club mix, and copying the loop into the sections the plan wants is quicker than reshaping its result. Each song took about 500 presses and half a minute.

**What the measurements taught** (EBU loudness per section, LUFS):

- **The drop sits at about -12.6 LUFS and the intro's drums alone at -14.** These mixes are 55 to 60 % sub and kick and bass, so taking both out drops a section 10 to 14 LU. Back room piano's first break, the piano and the pad held a bar each as the plan wrote, was -26 LUFS: Piano house is an FM piano that dies in a beat, and its level (0.07) and the pad's (0.08) are the song's. Kept rhythmic (the loop's comp on the new chords, the next chord pushed over the bar line), every hit at 108 to 124 (velocity is the only per-section volume), with the clap, the hats, the shaker and the bongos back for the second half, it is -23. House, full's break, stabs over one pluck bass root a bar with the hook on top, is -21: a break with its bass in breathes without dropping out. Aim for breaks 8 to 10 LU under the drop.
- **Builds: the roll in the second four bars and HIGHS coming in over the same four**, -18 to -19 LUFS, then the drop. Do not open a build from LOWS at 0.8 with the kick and the bass out: almost nothing is left, a hole of ten seconds after the break. A V of the FILTER across the break's end and the build's start (CLOSES over the break's last four bars, OPENS over the build's first four) is the smooth way into a build.
- **The drop must differ from the same loop elsewhere**: Back room piano's DROP has a snare under the clap on two and four (its own pattern, 8 hits) and the crash; FULL has only the crash.
- **Throws at block ends** (the last beat of GROOVE, of BREAK, of DROP) mark the joins without new material.
- **A crash or a fill at a block's top or end** is the loop's own hit, muted on its other repeats: the crash on bar 1 of a four-bar pattern needs 5, 9 and 13 muted in 16 bars (and 21, 25, 29 in 32); a roll in bar 4 kept every 8 bars needs 4, 12, 20 and 28. (Since iteration 14's package C: FIRST or LAST OF EVERY N on ARRANGE, said once.)

## Remade with iterations 14 to 16's tools (iteration 14, package F)

Back room piano was made again on 2026-11-30 (`songs/back-room-piano-remade/`, its `structure.md` has every move and number): the same 184 bars, with what the game could not do in 2026-11-28. Nobody has heard it; judged by renders and each section's loudness. What it taught:

- **A break is brought up by its parts' levels, not by more notes**: a LEVEL lane on the piano (0.07 to 0.105) and the strings (0.08 to 0.11) for the section, the piano's REVERB send drawn from 0.3 to 0.55 and the master's REVERB LEVEL from 0.6 to 0.78 and back, lift Back room piano's break from -23.2 to -20.3 LUFS, 7.6 LU under the drop, inside the 8 to 10 the drop wants.
- **A part opens as it comes in**: its CUTOFF drawn from low up to its own over the section's first eight bars, bent to ease in (the organ bass from 420 Hz to 1.4 kHz, the piano from 1.3 to 6 kHz, the piano again over the build and teasing back over DROP DOWN's last four).
- **The drums as a loop of eight bars** (LENGTH 8, the fill taken off bar 4) bring the turnaround every eight bars; the crash said once (FIRST OF EVERY 16).
- **The build is the roll, the riser and a beat of silence**: -14.6 LUFS, 1.9 LU under the drop (HIGHS alone made -18.8); keep HIGHS lower under a riser (0.45).
- **The Tambourine in a shaker's place** needs about LEVEL 0.6 with its NOISE DECAY at 0.2 s and SHAKE 0.07 s for sixteenths (-43 dBA, the shaker's -42.5); **bongos tuned** low, a fourth up and a slap a fifth up ring 2 dB brighter (LEVEL 0.22 to 0.18); **a ride on CYMBAL B** at 0.095 over the drop sits at -44 dBA; **Silk pad as strings**: a stack of three saws and its filter's LFO over 16 bars, 0.4 dB louder.
- **The HOUSE master** moved the loudness by 0.2 LU and the peaks not at all.

