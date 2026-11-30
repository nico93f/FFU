# Techno

**Maturity: 2 kept songs** (Squelch, Third shift, kept by the user 2026-11-27: "All songs great love them"), and three full songs waiting (Third shift, Squelch and Techno, full, 2026-11-28). Last changed 2026-11-28, by iteration 7's package F (Part 3, "Made in the game": the full songs pressed and measured; before that F0's plans and the factory's validation run). The user gave no notes yet: what they liked in particular is not known.

How techno is made, in our own words, and how to make it with this game. Part 1 is the genre: tempos, grids, parts and tricks (patterns only, no riffs taken from records). Part 2 is the game: which instruments, sounds and settings get there, what worked and what did not, from the songs in `songs/`. Part 3 is how a loop becomes a seven-minute track: blocks, sweeps, breaks, DJ intros. Techno shares its skeleton with house (`../house/knowledge.md`: the grid notation, four on the floor, the pump); read that first if you have not. Read `walls.md` for what the game cannot do yet, and `feedback.md` for what the user said.

# Part 1: the genre

Grids are one bar of sixteenths, counted from 0: steps 0, 4, 8, 12 are the beats, 2, 6, 10, 14 the offbeat eighths ("and"), 1, 5, 9, 13 the "e", 3, 7, 11, 15 the "a".

## What it is

Machine music for long DJ sets: a kick on every beat, a loop that repeats for minutes, and the music made of small changes over that repetition (a filter opening, a percussion part coming in, a sound slowly changing shape) rather than of chords and tunes. Detroit gave it its name and its futurism in the mid 80s; Berlin, Frankfurt and the UK gave it its weight and its dub. Its strands differ in tempo, density and how much harmony is left:

| Strand | Tempo | What carries it | References |
|---|---|---|---|
| Detroit | 125 to 132 | minor 7th and 9th chord stabs, string pads, a funky drum machine, a sense of melody | Juan Atkins, Derrick May, Carl Craig, Jeff Mills |
| Dub techno | 118 to 128 | one chord stab drowned in delay and reverb, its filter moving slowly, a deep sub, soft hats | Basic Channel, Deepchord, Rhythm & Sound |
| Minimal | 124 to 130 | very few sounds, clicks and blips, tiny changes, space | Robert Hood, Richie Hawtin, early 2000s Cologne |
| Hypnotic / Berlin | 126 to 134 | a rolling sub "rumble" under the kick, percussion in loops of odd lengths, a short motif that slowly morphs | Ben Klock, Donato Dozzy, Marcel Dettmann |
| Driving / peak time | 130 to 140 | a hard kick, an offbeat bass, rides and claps, a single repeated stab or synth riff, builds and drops | Adam Beyer, Amelie Lens, Charlotte de Witte |
| Acid | 125 to 140 | a resonant squelching bass line (the 303) with slides and accents, its filter turned by hand | Phuture, Hardfloor, Plastikman |

## Tempo and feel

- 125 to 140 BPM; 128 to 134 is the middle. Straight: little or no swing on the sixteenths (a touch on the hats is a Detroit and minimal habit, around 0.05 to 0.15 in this engine's terms).
- Tight, mechanical, but never flat: the life is in velocity accents and in parts that loop at different lengths.

## Drums

| Part | Grid | Notes |
|---|---|---|
| Kick | `x...x...x...x...` | The centre of everything: every beat, the same weight, punchy and often a little driven. Never moves. |
| The rumble (hypnotic) | the sixteenths after each kick | A low, dark tail between the kicks (the kick into a long reverb, filtered low and ducked by the kick), or a sub bass doing the same job. |
| Closed hat | `xxxxxxxxxxxxxxxx` or `..x...x...x...x.` | Sixteenths with accents (offbeats loud, the "e" and "a" soft), or offbeats only. Its decay and tone moved slowly over a track. |
| Open hat | `..x...x...x...x.` | The offbeat "tss" of driving techno, lower than in house, short. |
| Ride | `..x...x...x...x.` or `x.x.x.x.x.x.x.x.` | Very techno: a bright ride on the offbeats or eighths over everything, for drive. |
| Clap or snare | `....x.......x...` | Two and four, often thin, reverbed or missing entirely in hypnotic techno; in driving techno a hard clap. |
| Percussion | `x..x..x..x..x..x` (every 3 steps), `x....x....x....x` (every 5) | Rims, claves, toms and blips in figures whose length does not divide the bar, so they slide against the kick (3 against 4) and the bar sounds different each time round, until the pattern lines up again. With a delay on them. |
| Toms | a few offbeat sixteenths, low | Tribal techno: low toms in syncopated figures, often answering each other between two pitches. |
| Fills | rare | A snare roll before a drop; mostly the loop just carries on, and change comes from taking parts out. |

## Bass

- **Rolling sixteenths**: the bass on the three sixteenths after each kick (`.xxx.xxx.xxx.xxx`), one note, short and ducked by the kick: the kick and the bass become one rolling motion. The hypnotic and modern default.
- **Offbeat bass**: the root on every "and" (`..x...x...x...x.`), longer, pumping: driving techno.
- **One note, or two**: the root, sometimes a fifth or a minor third for a bar. No progression to follow.
- **Acid**: a sixteenth line on a resonant filter with slides (notes tied into each other) and accents, the filter's cutoff and envelope moved by hand all the time. Mostly root, octave, minor third, fifth, flat seventh; rests matter as much as notes.
- **Mono, deep and under 100 Hz**, the kick and bass tuned so they do not mask each other.

## Harmony

- **Minimal**: one chord, often a minor 7th, minor 9th or a sus chord, or none.
- **The stab**: a short chord on an offbeat (step 3, 6, 11...), the same chord each time, given life by a dotted-eighth or eighth delay with high feedback and a filter that opens and closes over 4 to 16 bars (dub techno). The delay's repeats fill the gaps the stab leaves.
- **Detroit**: real changes, but slow (a chord for two bars), minor 9ths and 11ths, string pads.
- **Tension** comes from a single note held against a changing bass or a filter, not from cadences.

## Motifs and leads

- **A short sequence**, three to five notes, repeated for minutes; a length of 3 or 6 sixteenths over the 16 of the bar (polymeter) so its accent walks round the bar.
- **Movement over repetition**: the same notes, but the filter, the decay, the wavetable position or the resonance moving slowly (an LFO over 4 or 8 bars, or a hand on a knob).
- **Space**: a lead plays little, often only every other bar, and the delay answers it.

## Production tricks

- **Modulation is the melody**: slow filter sweeps, LFOs locked to 2, 4 or 8 bars, envelope and decay changes, all on a loop that otherwise never changes.
- **Delay and reverb as instruments**: dotted-eighth echo on stabs and percussion, long dark reverb behind everything, the kick's own reverb filtered into the rumble.
- **Sidechain** on bass, rumble, pads and stabs.
- **Odd loop lengths** for percussion and sequences (3, 5, 6, 7 steps), so a four-bar loop sounds longer than it is.
- **Chance**: hats or percussion that play only sometimes (probability), so the loop is never quite the same twice.
- **Saturation** on the kick and the bass; a mono low end; space between 200 Hz and 2 kHz kept for the stab or the motif.
- **Arrangement**: blocks of 16 and 32 bars, parts added one at a time, a break with no kick, the kick coming back.

## Checklist for a techno loop

1. A kick on every beat, punchy, the loudest thing.
2. A bass that rolls in the sixteenths between the kicks (or on the offbeats), one note, ducked.
3. Sixteenth hats with accents, an offbeat open hat or ride.
4. A percussion figure of an odd length, with echo.
5. One stab or one motif, with delay, its filter moving over the loop.
6. Something that is never quite the same twice: chance on the hats or percussion, an LFO, a polymeter.

# Part 2: making it with this game

What the studio can do for techno, learnt from the songs made so far (loops of up to four bars; see `walls.md` for what it cannot do, above all moving a knob over time). The pressing know-how shared with house (writing while stopped, LENGTH copying bars, the drum machine's views, the keyboard's steps) is in `../house/knowledge.md`, "Pressing it".

## The songs so far

| Song | Strand | How | Verdict |
|---|---|---|---|
| `songs/third-shift/` | hypnotic, with a dub stab; F minor, 130 | drum machine, keyboard by steps, laptop | waiting |
| `songs/squelch/` | acid; E minor, 133 | drum machine, keyboard by steps (the line), the Lug (the sub), laptop | waiting |

## Which instrument for which part

| Part | Instrument | Notes |
|---|---|---|
| Key, tempo | laptop (key), drum machine (TEMPO: a click a beat a minute) | One bar of chord 1 is right for techno: leave the progression alone. |
| The beat | drum machine | The Bop Pot has no techno style. Write bar 1, LENGTH 4 (copies), then what differs per bar. |
| Sixteenth hats with accents | drum machine | A tap and a turn of the wheel per soft hit; the CHANCE view for hits that play only sometimes. Leave the offbeats to the open hat: a closed hat a sixteenth later chokes it short. |
| A percussion figure of 3 steps | drum machine | Written out across the four bars (every third sixteenth from step 3): it slides against the bar and lines up again at the loop. Echo on it (the engine's echo is 3 sixteenths left, 6 right: the repeats land on its grid). |
| Rolling bass | keyboard, by steps | Three sixteenths after each kick, the middle one harder, duck about 0.7. Rolling reese has its own filter LFO a bar long: it swells mid-bar, a built-in movement. |
| Offbeat or held sub | Lug | OFFBEAT for driving techno; HOLD, OCTAVE down, the knob all the way to SUB, PUMP (pressed off and on again, it ducks at 0.6) for a sub under an acid line. |
| Dub stab | keyboard, by steps | Dub chord (its echo send is high already), a minor 9th without its root, one stab a bar on an off-sixteenth and a second in bars 2 and 4; its LFO locked to 4 bars on the filter (LFO SYNC one on, LFO FILTER about +2 octaves, CUTOFF a little down): it opens over two bars and closes over two. |
| Acid line | keyboard, by steps, on the lead (OCTAVE down) or the bass | Acid line: velocity 124 for accents against 84, a note two steps long slides into the next; raise its CUTOFF (about 600 Hz) and its LFO FILTER (2 octaves) or it stays dark. |
| Drone | keyboard, lead | Drift pad, the root and fifth held 64 steps, very low. |
| The mix | keyboard (each track's first page), drum machine (each voice's LEVEL, the second page for PAN, ECHO) | |

## Sounds that suited it

| Part | Sound | Setting | To the ear (8 bars) |
|---|---|---|---|
| Kit | Warehouse (third-shift), Club (squelch) | kick tuned two clicks down (43 Hz, near F1) under an F bass | kick -34 |
| Clap | Big clap / Tight clap | level 0.24 to 0.26 | -35.4 |
| Hats | Warehouse hat, Closed hat | the "a" 100, the beat 68, the "e" 44 at 50 % | -43.5 to -45.3 |
| Open hat | Warehouse open hat | level up to about 0.48 | -44 |
| Ride | House ride, on the cymbal track (its SOUND one on from Crash) | level 0.10; eighths, the beats softer | -43.5 |
| Clave | Clave, on the perc track | level 0.11, echo 0.3, pan 0.32; it comes in 10 dB too loud | -42 |
| Rolling bass | Rolling reese | level 0.59, duck 0.7 | -36.4 |
| Stab | Dub chord | duck 0.4, LFO on the filter as above | -36.1 |
| Drone | Drift pad | level 0.12, duck 0.6 | -38.8 |
| Acid line | Acid line | level 0.20, cutoff about 600 Hz, LFO filter 2 octaves (4 bars) | -33 |
| Sub | the Lug at SUB | level 0.31 (down 15 clicks on the keyboard), duck 0.6 | -50 (felt) |

## Levels that balanced

Kick about -34 dBA on top; clap -35 to -36; bass, stab or acid line -33 to -37; drone -39; clave, ride, hats and open hat -42 to -47; the mix about -28.5 dBA, peaks 0.76 to 0.79. Techno here is darker than house: 69 to 74 % of the energy under 60 Hz.

## What did not work

- Shorter notes on the rolling reese (sustain 0.4, decay 0.15): 5 dB quieter and no more room for the kick; the sustain is the rumble.
- The Acid line sound as it comes: its resonance stays between 200 and 500 Hz; open it up.

## What to try next

- Driving techno: the Lug's OFFBEAT bass with PUMP under a hard kick, a ride, and one stab, at 135.
- Detroit: real chords on the laptop (two bars each), the Chord Bar's LUSH chords held, a string pad.
- Minimal: three sounds and space; percussion with chance only.

# Part 3: song structure

Added by iteration 7's package F0 (2026-11-27), when songs got sections (`docs/specs/11-song-structure.md`). The genre's habits in our own words, then what the game can do of them. House's Part 3 (`../house/knowledge.md`) has the shared ground (blocks of 8, 16 and 32, the DJ's intro and outro); this is where techno differs. The plans are in `songs/*/structure.md`; nobody has heard one made.

## How long, and how it moves

- **6 to 8 minutes**; a track is a tool for a DJ's set, not a song with a story. At 128 to 135 BPM a bar is about 1.8 s: **32 bars is just under a minute**, seven minutes about 230 bars.
- **Blocks of 16 and 32 bars.** Something changes every 8 or 16 (a part in or out, a sweep turning round), something big every 32.
- **The movement is in the sounds, not in new parts**: a stab's filter opening over 32 bars, an acid line's cutoff and resonance never still, the echo's repeats piling up, a hat's decay growing. Over that the parts come and go. Wall 1 (nothing moves over time) was the genre's biggest; sections with changes over time are its answer.

## The sections

| Section | Bars | What it is |
|---|---|---|
| INTRO (the DJ's) | 32 | Kick and hats; percussion at 9 or 17; the clap and the ride by 25. Nothing tonal, so it mixes with anything. |
| GROOVE | 32 | The bass or the rumble in, often with its filter low and opening; the clap; the toms. |
| MAIN | 32 to 64 | The stab or the motif in, its filter opening across the whole section; the drone; the ride for lift. |
| BREAK | 16 to 32 | Around the middle or two thirds in: the kick out (and the bass), the stab and the drone alone with the echo and the reverb turned up; or only a DIP of 4 to 8 bars with the kick out. Hypnotic techno often has none: the kick runs for seven minutes. |
| BUILD | 8 | Peak-time techno only: a snare roll, the filter rising, the highs thinning; the kick back on the one. |
| DROP / PEAK | 32 to 64 | Everything, with the sweeps at their widest; a crash for the drop; a harmonic shift (the drone moving up) for the peak. |
| OUTRO (the DJ's) | 32 | The tonal parts out first, the sweeps closing, down to the kick and the hats. |

## Shapes that work

| Shape | Bars | Tempo, length |
|---|---|---|
| Hypnotic: INTRO 32, GROOVE 32, MAIN 32, BREAK 16, DROP 32, DIP 8, PEAK 32, OUTRO 32 | 216 | 6:39 at 130 |
| Peak time: INTRO 32, GROOVE 32, MAIN 32, BREAK 16, BUILD 8, DROP 32, DIP 8, PEAK 32, OUTRO 32 | 224 | 6:47 at 132 |
| Acid: INTRO 32, LINE 32, ACID 32, BREAK 16, BUILD 8, ACID 2 40, OUTRO 32 | 192 | 5:46 at 133 |

## The moves

- **The sweep**: one knob over 16 or 32 bars (a stab's or a line's cutoff, the resonance, the echo's feedback), turned round at the next block. Two sweeps at once in opposite directions (the cutoff opening, the echo closing) keep it moving without anything new.
- **Acid**: the arrangement is the hand on the line's filter. The cutoff opens over a section and closes over the next; the resonance climbs in the break, where the line plays alone; the accents bite harder at the peak.
- **The kick out**: for a beat (a hiccup), a bar (a breath), 8 bars (a dip) or 16 to 32 (a break). Its return is the drop.
- **Fills every 16 or 32 bars, not every 4**: a loop's snare roll in its fourth bar is too often for a long track; it belongs to the last bar of a block.
- **Percussion layers** every 16 bars; the ride for the peak only.
- **The DJ's 32 bars** at each end, with nothing tonal.

## In the game (iteration 7)

- **Can**: a track's own knobs (cutoff, resonance, echo and reverb sends) and the master's echo feedback and reverb swept over 32 bars, if a section's changes reach them; the laptop's FILTER, LOWS and HIGHS for the whole mix; the kick out for a bar by a mute; a loop's fill moved to every 16th bar (the snare track in these songs carries only the roll, so it is muted in every bar of a section but the last); a new drone note for the peak.
- **Cannot, or not yet**: a hand's drift (the sweeps are written as straight lines, not played; ask package A for curves); a riser; percussion of odd lengths running free across sections (a three-step clave written into four bars lines up again at every section's start, which is fine); an LFO longer than four bars (a sweep stands in); the kick out for a single beat if mutes are per bar.

## From a loop: the one-press version

For the laptop's FROM A LOOP (mutes and effects only), 80 bars (2:28 at 130):

1. INTRO, 16: bars 1 to 8 the kick and the hats; 9 to 16 all the drums (the fill's track muted but in bar 16).
2. GROOVE, 16: + the bass; the stab and the lead muted.
3. MAIN, 16: everything; the master FILTER from 1 kHz up to its top over the sixteen bars.
4. BREAK, 8: the kick and the bass muted; `echo_feedback` up by 0.2 over the eight bars, back on the next one.
5. DROP, 16: everything.
6. OUTRO, 8: the drums alone; bars 5 to 8 the kick and the hats.


## Made in the game: the full songs (iteration 7, package F)

Third shift (216 bars, 6:39), Squelch (192 bars, 5:46) and Techno, full (224 bars, 6:47) were pressed from their loops on the studio laptop's ARRANGE page (2026-11-28; the sessions are `auditions/2026-11-28-full-house-techno/sessions.py`, every press in each song's `presses.json`). The pressing order is house's (`../house/knowledge.md`, "Made in the game"). Nobody has heard them; they were judged by renders, spectrograms and each section's loudness.

**The movement had to come from somewhere else.** The page's lanes move only the whole mix (walls, package F, 1): none of the plans' sweeps of a track's knob could be pressed. What carried the songs instead, and works:

- **The master FILTER where the kick is out.** In a break the stab, the drone or the acid line is nearly all there is, so the whole-mix filter is almost the part's own: Third shift's break closes over 8 bars and opens over 8, Squelch's opens over 12 like a hand on the line's cutoff. With the kick in, the filter takes the kick's click and the hats with it: keep it to four bars at a section's end (Squelch's ACID closing into the break, ACID 2's dip before its second crash).
- **A second voice for "the filter wide open".** Squelch's ACID and ACID 2 have the line twice: the Acid line below, and on the empty keys track Acid in the wave (a wavetable acid, ten presses of SOUND back from Dusty keys, its LEVEL five clicks down to 0.2) an octave up. Measured on 8 bars: the second voice at the same octave and 0.3 adds 2 dB to the mix and thickens 60 to 250 Hz; an octave up at 0.2 adds 1.3 dB and puts its energy at 250 Hz to 4 kHz, where the first voice is dark. A section switches the brightness on and off by having the voice or not.
- **New notes for the peak.** Third shift's drone moving a major third (F4 and C5 down to Db4 and Ab4: F minor turns into D flat over F; the plan called it up) and two stabs a bar instead of one or two: two notes and eight keys, the one harmonic move in seven minutes.
- **The GATE over a peak's last two bars**, the whole room chopped in time, into the outro (Third shift, Techno, full); **the ECHO held over two bars** in a break (Techno, full's chords washed out at bar 7) and **thrown** on the last beat of a block.
- **The hypnotic break keeps its rumble for the second half**: Third shift's reese comes back at bar 9 of the break under the filter opening, without its kick, so the break builds by itself and the kick's return is the drop (-19 LUFS against -26 with the reese out all through). A clap back at 9 is not the same: Techno, full's added 0.4 LU (-23.3); what fills a techno break is something low.

**Levels.** The drops and grooves sit at -12.5 to -13.7 LUFS, the intros' drums alone at -14 to -15.7, a dip of four bars without the kick at -14.5 to -15, the breaks at -19 to -24, the builds at -18. These loops are 62 to 75 % sub; a break without its kick and bass falls 10 to 13 LU unless something low stays.

**Pressing notes.** An empty synth track in a song without chords is one bar long: LENGTH on the keyboard first (it sets all three tracks, and a Lug part becomes one bar of notes by hand: write its note into the new bars). The loop's roll on the snare track and crash on the cymbal track are kept to block ends and tops by muting their other repeats (7 taps for a 32-bar intro).


## Remade with iterations 14 to 16's tools (iteration 14, package F)

Squelch was made again on 2026-11-30 (`songs/squelch-remade/`, its `structure.md` has every move and number): the same 192 bars, with what the game could not do in 2026-11-28. Nobody has heard it; judged by renders, each section's loudness and the acid line's brightness bar by bar. What it taught:

- **The acid is a hand on the cutoff, section by section, with a plan under it.** Each take is a planned arc (closed in the intro, opening over LINE, wide open by bar 15 of ACID and back, talking low then screaming in the break, opening into the build, twice in the peak, closing in the outro) with a slow drift of 2 to 3 % of the knob's travel and a quick twist now and then: alone, the line's energy over 1 kHz goes from 0.2 % closed to 6 to 8 % open, where the old LFO went round 4.9, 4.0, 0.9, 0.7 % every four bars. Turn the line's own LFO down to a breath (FILTER 0.5) or the four-bar cycle shows through the hand; set the resonance by section (0.62 in the intro, 0.82 to 0.9 in the body, 0.93 for the break).
- **The accent at 118 over a line accented at 124 is the 303's bark** (ACCENT 1.0, VEL TO TONE down to 0.25), and a soft drive after the filter (0.3) gives the line its edge without making it louder (alone, -34.3 dBA against -34.2).
- **Toms an octave over the kick's and the sub's register.** The Punchy tom tuned down to the key's E2 sat on the sub; tuned up (E3, G3, A3, B3, C4) at LEVEL 0.14 it is a layer of its own at -40 dBA while it plays.
- **A clave on a loop of six steps** (two hits, loud and soft) at LEVEL 0.1, ECHO 0.3 is the hypnotic three-against-four at -42 dBA; **the ride on CYMBAL B** at 0.085 for the peak only, -43.
- **A riser and a beat of silence make the build** (-15.2 LUFS, 1.3 LU under the peak; HIGHS to 0.35 under it); the break with the line's resonance at 0.93, its echo send at 0.3 and the master's ECHO REPEATS climbing to 0.8 is -20.5, 1.6 LU fuller than with the master filter standing in.
- **The TECHNO master** changed the loudness by nothing and the peaks by 0.3 dB (-1.6 to -1.9 dBTP).
