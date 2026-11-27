# Back room piano (house)

Classic piano house, the early 90s New York and Chicago kind, in G dorian at 123: four on the floor, an organ bass jumping octaves between the kicks, a piano comping in a syncopated rhythm that pushes each chord a sixteenth early, shakers and bongos swung, a string pad behind. Made by pressing the studio's instruments only; the presses are in `presses.json`, the game's song in `song.json`.

**Verdict: waiting for the user.**

A clearly different take from package H's house loop (`auditions/2026-11-27-studio-loops/`, deep house in A minor on the easy instruments: the pot's shuffle, the Lug's offbeat bass, the Chord Bar's ninths, the Crank's glass arpeggio): a different strand (classic, not deep), key and mode (G dorian, not A minor), harmony (the dorian "house change", i to IV, a bar each), sounds (piano, organ bass, Silk pad, bongos) and instruments (the drum machine and the keyboard, written by hand, on the pot's skeleton).

## The plan (written before pressing)

The formula (`../../knowledge.md`): four on the floor, clap on two and four, the open hat on every offbeat; swung sixteenths on a shaker with accents; a bass that never lands on the kick, ducked; chords of sevenths and ninths in a syncopated comp; something that varies at the end of the loop.

| Piece | Instrument | How |
|---|---|---|
| Skeleton | Bop Pot | HOUSE, BUSY 1 ("Four on the floor": kick, clap on two and four, open hat on the offbeats, two bars). The first groove brings the Club kit, 122 and the BOUNCY feel (swing 0.25). |
| Key, chords, tempo | laptop | SCALE twice (dorian), KEY + seven times (C to G), the chords typed 1 4 1 4 (Gm, C, Gm, C: the dorian i to IV, "the house change"), FASTER once (123). |
| Hats | drum machine | A closed hat on the "a" of every beat, choking the open hat a sixteenth after it opens ("tss-t"). |
| Shaker | drum machine | Sixteenths, swung by the song: the offbeat plain, the "a" softer, the beat softer still, the "e" softest. |
| Bongos | drum machine | The tom's sound changed to Bongo: a syncopated two-bar figure (the "a" of one, the "and" of three, the "and" of four, with ghosts in bar 2). |
| Fill | drum machine | Bar 4: two extra claps on the last two sixteenths and a ghost kick on the last one, pushing into the top. |
| Bars | drum machine | Everything in bars 1 and 2, then LENGTH 4: bars 3 and 4 are copies, then bar 4's fill. |
| Bass | keyboard, bass track | Organ bass. Bar 1 (Gm): G1 on the "and"s with G2 on the "a"s after them (octave jumps), a longer G1, then Bb1 and D2 as a pick-up; bar 2 (C): the same on C2 and C3, then Bb1 and A1 stepping down to the G. Written in bars 1 and 2, copied with LENGTH. Never on a beat. |
| Piano | keyboard, keys track | Piano house. Gm9 as Bb3 D4 F4 A4 and C9 as Bb3 D4 E4 G4: two notes move by a step, two stay. Hits on the "a" of one, the "and" of two, the "and" of three, and the next chord pushed onto the "and" of four, held over the bar line. Bar 2 has a short ghost chord on beat four. Written note by note in bars 1 and 2 (the CHORD button would stack root positions; these voicings need the keys one by one). |
| Pad | keyboard, lead track | Silk pad, quiet, above the piano: D5 F5 A5 over Gm, D5 E5 G5 over C, a bar each. |
| Mix | keyboard, drum machine | Against the shipped house song: kick about -33 dBA, clap -34, bass and piano -35 to -36, pad -38, bongos and shaker -40 to -44. |

## What was pressed

277 presses at four instruments, from the studio's empty song, 45 seconds scripted (`auditions/2026-11-27-factory-house-techno/sessions.py`, `back_room_piano`; every press in `presses.json`).

1. Bop Pot: HOUSE, then BUSY 2 and back to 1: "Four on the floor" (kick, clap on two and four, open hat on every offbeat, two bars). The first groove brings the Club kit, 122 and BOUNCY (swing 0.25).
2. Laptop: SCALE twice (dorian), KEY + seven times (C to G), the chords typed 1 4 1 4 (Gm, C, Gm, C), FASTER once (123).
3. Drum machine, bars 1 and 2 (the pot's two): HAT on the "a" of every beat, two clicks softer (84): it chokes the open hat a sixteenth after it opens. PERC (Shaker) on every sixteenth: the offbeat plain, the "a" three clicks softer (76), the beat five (60), the "e" seven (44).
4. TOM's SOUND two on (Bongo), and the bongos: bar 1 on the "a" of one (84), the "and" of three (plain) and the "and" of four (76); bar 2 the same with two ghosts (68) on the "a" of two and of three.
5. LENGTH, BAR 4: bars 3 and 4 copies of 1 and 2.
6. Bar 4: CLAP on the last two sixteenths (68, 84) and a ghost KICK (60) on the very last: the push into the top.
7. LEVEL knobs: TOM (the bongos) down 9 clicks, PERC (the shaker) down 5.
8. Keyboard: LENGTH, BAR 2 (the laptop had made the synth tracks four bars; two are written, then copied). BASS: SOUND back three times (Organ bass). By steps, bar 1 over Gm: G1 on the "and" of one and of two, G2 on the "a" after each (84), G1 two steps long on the "and" of three, Bb1 (84) on the "e" of four and D2 two steps on its "and". Bar 2 over C: the same on C2 and C3, then Bb1 and A1 stepping down to the G.
9. KEYS: SOUND on three times (Piano house). Gm9 is the keys Bb3 D4 F4 A4, C9 is Bb3 D4 E4 G4. Bar 1: Gm9 on the "a" of one (84, two steps), the "and" of two (100, three steps) and the "and" of three (84, two), and C9 pushed onto the "and" of four (100, four steps, held over the bar line). Bar 2: C9 the same, a short ghost C9 on beat four (68, one step), and Gm9 pushed onto its "and" of four.
10. LEAD: SOUND back 30 times (Silk pad). Step 1 of bar 1: D5 F5 A5, of bar 2: D5 E5 G5, velocity 72, a bar long.
11. LENGTH, BAR 4: bars 3 and 4 copies of 1 and 2.
12. The mix, on each track's first page: BASS LEVEL up 6, DUCK up 5; KEYS LEVEL down 3; LEAD LEVEL down 15.
13. PLAY.

The grid of a bar (bars 1 and 2 differ only where marked; bars 3 and 4 copy them, with bar 4's fill). `x` a hit, `g` a ghost or a soft hit only in bar 2, `-` a note held on, `G` G1, `o` G2 (the octave), `b` Bb1, `D` D2 (bar 2 has C2, C3, Bb1, A1 in those places), `X` the bar's chord, `N` the next bar's chord, pushed early:

```
          1 e & a 2 e & a 3 e & a 4 e & a
kick      x . . . x . . . x . . . x . . .     bar 4: a ghost kick on the last
clap      . . . . x . . . . . . . x . . .     bar 4: two more on the last two
open hat  . . x . . . x . . . x . . . x .
hat       . . . x . . . x . . . x . . . x
shaker    x x x x x x x x x x x x x x x x     the "and" loud, the "a", the beat, the "e" softer
bongo     . . . x . . . g . . x g . . x .
bass      . . G o . . G o . . G - . b D -
piano     . . . X - . X - - . X - g . N -
```

## How it was judged

Rendered eight bars after each round and read against the shipped house song (`songs/house.json`), as numbers and spectrograms; sounds browsed offline first (four basses, five keys, four pads over the same parts).

- **Round 1**: the Silk pad was -34.1 dBA, louder to the ear than the piano (-35.6) and in the spectrogram a steady band from 600 to 900 Hz over the piano's notes; the bongos -36.2, as loud as the bass. The piano alone: the comp reads cleanly, the chord pushed over the bar line carries through the loop's end (eight bars without a seam). Its brightness stops near 3 kHz; opening its filter (a render override) changed nothing (its sound is FM, not filtered), and it is a sound the user kept as it is, so it stays.
- **Round 2**: the pad down 3 more clicks (15 in all), the bongos down 9, the shaker down 5.

| To the ear, dBA (8 bars) | Kick | Clap | Hats, open | Shaker | Bongo | Bass | Piano | Pad | Mix (peak) |
|---|---|---|---|---|---|---|---|---|---|
| Back room piano | -32.9 | -33.5 | -47.1, -45.6 | -42.3 | -41.4 | -36.6 | -35.6 | -39.0 | -28.1 (0.80) |
| Shipped house song | -33.4 | -34.3 | -47.8, -44.7 | | | -35.3 | -34.9 | -34.0 (lead) | -27.6 (0.77) |

Nothing clips; 58 % of the energy under 60 Hz and 38 % from 60 to 250 Hz, as the shipped song (54 and 42).

## Honest view

The one most likely to be kept, if the groove lands: it is the textbook classic house loop and every part keeps out of the others' way (the bass never on a beat, the piano off the beats, the pad above the piano). What could be weak: no hook. Classic house has a voice or a riff on top, and here the piano comp has to carry it; a player might want a lead line over bars 2 and 4. The piano is a soft FM piano rather than the bright, hard "M1" house piano, and the dorian change on one chord a bar may sit still after a minute. Nobody has heard it.
