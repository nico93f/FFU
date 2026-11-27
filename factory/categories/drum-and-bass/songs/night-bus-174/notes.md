# Night bus, 174: notes

**Verdict: waiting for the user.** On the listening page as `2026-11-27-factory-synthwave-dnb/night-bus-174`.

A liquid roller, G minor, 174 BPM, straight, four bars of Gm Cm F Bb over two bars of drums. 115 presses and 6 walks, 40 seconds scripted (`session.py`; every press as data in `presses.json`, the `tools/shot.sh` command in `presses.input.txt`; the game's song in `song.json`).

## What was pressed, in short

1. **Laptop**: NIGHT BUS (T), KEY - five times (G minor), the trackpad's wheel 74 notches (174).
2. **Drum machine**: KIT back one (Break). Bar 1: kick on 1 and the "and" of 3; ACCENT, snare on 2 and 4; GHOST, snare on the "a" of 2 and the "e" of 3 and hats on the beats; hats on the "and"s. LENGTH 2. Bar 2: a kick before the second snare, the ghost on the "e" of 3 taken off, a ghost snare and a ghost hat on the last sixteenth, that hat x2 in the REPEAT view. KICK LEVEL to the top, HAT LEVEL +6. PLAY.
3. **Studio keyboard, the bass**: SOUND forward 18 (Rolling reese), note LENGTH 10, the root on step 1 of each bar (G1 C2 F1 Bb1: the bar buttons carry the chosen step from bar to bar, so it is one key a bar); LENGTH 6, the root again on the "and" of 3. The WAVE page's POSITION +25, CUTOFF +5, LEVEL -7.
4. **Chord Bar**: PAD, HOLD, COLOUR up one (LUSH), HIGH / LOW up one (HIGHER).
5. **Crank**: GLASS (Glass bell), UP-DOWN, 1/8, RANGE 1, REC, turned five bars.
6. **Studio keyboard, the mix**: KEYS LEVEL -13, LEAD LEVEL -7.

The drums, as written:

```
          1 e & a 2 e & a 3 e & a 4 e & a | 1 e & a 2 e & a 3 e & a 4 e & a
kick      X . . . . . . . . . X . . . . . | X . . . . . . . . . X X . . . .
snare     . . . . A . . g . g . . A . . . | . . . . A . . g . . . . A . . g
hat       g . X . g . X . g . X . g . X . | g . X . g . X . g . X . g . X g2
```
(X a hit, A an accent, g a ghost note, g2 a ghost hit twice in its step: two thirty-seconds.)

## How it was judged

- **Round 1**: the Glass bell came in **9 dB over everything** (-23.1 dBA; package H found the same of that sound), the pad at -25.1; snare -32.3, kick -37.6, the reese -35.5. The reese was 69 % sine sub and 2 % above 250 Hz: the rolling part did not show.
- **The reese**, soloed on the pressed line: opening the filter (900 Hz to 1.8 kHz) did almost nothing; Deep reese and Reese bass were no richer. Moving the comb table's POSITION from 0.25 to 0.75 did it: 8 % from 250 Hz to 1 kHz, the centre from 71 to 120 Hz, and on the spectrogram the four detuned copies beating against each other, rolling with the filter's LFO every bar.
- **Round 2**: the mix below. The snare is the loudest thing, as in the genre; the reese a decibel under it; pad and bells behind.

| To the ear, dBA | Kick | Snare | Hats | Bass | Pad | Bells | Mix (peak) | Sub / 60-250 / 250-1k |
|---|---|---|---|---|---|---|---|---|
| Night bus, 174 | -36.3 | -32.3 | -39.7 | -33.2 | -35.1 | -34.7 | -27.2 (0.80) | 38 / 53 / 6 % |
| Round 1 | -37.6 | -32.3 | -42.6 | -35.5 | -25.1 | **-23.1** | -21.1 (0.85) | 43 / 36 / 14 % |
| Shipped drum and bass song | -37.5 | -33.6 | -41.5 | -35.3 | **-30.7** | -33.5 | -26.7 (0.71) | 32 / 55 / 11 % |

## What I think of it

The best of the three by the numbers and, I think, by the genre: the two-step is right (a drummer may want more ghosts, or a ride), the reese moves, the snare cracks loudest, the pad and bells sit back. It is a roller: it rolls and does not go anywhere. What is weak: at 174 four bars last 5.5 seconds, so the loop comes round very often and the only change is the chord and the second drum bar; no break under the programmed beat (the engine plays no recorded sound); the pad is the plain Warm pad; the bells are a texture more than a tune. The top end is modest (1.3 % from 1 to 4 kHz, 1.6 % above 4 kHz): real drum and bass has more sizzle (a ride, a shaker, a break's top).

## For the next agent

- The drum machine is where drum and bass drums are made; the bar buttons carrying the chosen step makes a bass of one note a bar quick on the keyboard.
- Glass bell and Warm pad both arrive ten decibels hot: turn them down first.
- Rolling reese needs its POSITION up (0.75) to roll.
