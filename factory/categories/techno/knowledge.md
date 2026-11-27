# Techno

**Maturity: 2 kept songs** (Squelch, Third shift, kept by the user 2026-11-27: "All songs great love them"). Last changed 2026-11-27, by the factory's validation run. The user gave no notes yet: what they liked in particular is not known.

How techno is made, in our own words, and how to make it with this game. Part 1 is the genre: tempos, grids, parts and tricks (patterns only, no riffs taken from records). Part 2 is the game: which instruments, sounds and settings get there, what worked and what did not, from the songs in `songs/`. Techno shares its skeleton with house (`../house/knowledge.md`: the grid notation, four on the floor, the pump); read that first if you have not. Read `walls.md` for what the game cannot do yet, and `feedback.md` for what the user said.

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

