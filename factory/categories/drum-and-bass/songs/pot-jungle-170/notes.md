# Pot jungle, 170: notes

## The full song (iteration 7, package F, 2026-11-28)

**Verdict: waiting for the user.** On the listening page as `2026-11-28-full-synthwave-dnb/pot-jungle-170`. `song.json` is now the full song; the loop is `loop.json`.

**208 bars, 4:54**: INTRO 32, DROP 32, EDIT 16, BREAK 24, BUILD 8, DROP 2 48, EDIT 16 (again), OUTRO 32. Pressed from the loop in two sittings (`full_session.py`; every press as data in `presses.json`, the commands in `presses.input.txt`): 117 presses and 6 walks in the first (29 s), 310 in the second. Still the easy instruments' song: nothing tonal is written by hand.

**What was pressed.**

1. The loop from the list of songs; ARRANGE, PLAY to stop, FROM A LOOP (drum and bass, guessed from "jungle" in its name).
2. **New material.** The edit: COPY of the drop, named EDIT, 16 bars, and on the Bop Pot STYLE BREAKS, FEEL STRAIGHT and BUSY 5 (Funky drummer) into the edit only; the style put the Break kit on again, so the hat's level was raised again on the drum machine as in the loop's session (wall 9). The breakdown 8 bars longer on chords typed Fmaj7 G Em7 Am: the Lug's sub, the Chord Bar's pad and the Crank's lead all follow. The build: COPY of the drop, 8 bars, the Amen made four bars, the clap cleared and the four-bar roll written on it (the snare carries the Amen). The second drop: a COPY made 48 bars, the old block removed.
3. **The order and the ends**: EDIT again after the second drop, the intro and the outro at 32.
4. **Mutes and lanes**: the intro's pad alone under LOWS going OUT, the break under HIGHS held ON for bars 9 to 16 (a small speaker), full from 17, the lead from 25, bar 32 the pad alone; the lead out in the first drop's bars 17 to 24 (FROM A LOOP's), the edit's first 8 and the second drop's last 16; the breakdown's pad and lead alone for 16 bars, then the sub and the hats; the build's roll under HIGHS IN; the outro down to the pad under LOWS.

**Judged by render**: the sections start where planned (the drop at 0:45.18, the edit at 1:30.35, the breakdown at 1:52.94, the build at 2:26.82, the second drop at 2:38.12, the outro at 4:08.47). The spectrogram shows the small-speaker break (only highs) before the full break, the silent bar, the sub arriving on the drop, the breakdown's sub coming back for its last 8 bars, and the build's riser. Peak 0.86, -27.9 dBA over the whole song. The Lug's sub is the biggest thing in the waveform (-14 dB RMS) but low to the ear (-38 dBA), as a sub is.

**What I think of it.** The best of the three for change over time: the two breaks (the Amen and Funky drummer) give it the jungle habit of switching the beat, and the breakdown's chords move everything at once. The sub coming back in the breakdown's last eight bars and then leaving for the build is the plan's and is musical, but it makes the build a little lighter than the bars before it; the riser and the drop on the one carry it.

## The loop (the validation run, 2026-11-27)

**Verdict: kept** ("All songs great love them"). On the listening page as `2026-11-27-factory-synthwave-dnb/pot-jungle-170`.

Atmospheric jungle, A minor, 170 BPM, straight, four bars of Am Dm Am F over the Bop Pot's two-bar Amen. 33 presses and 7 walks, 27 seconds scripted (`session.py`; `loop-presses.json`, `loop-presses.input.txt`; the loop's song in `loop.json`). Made with the easy instruments only, apart from three turns of the mix on the keyboard and the drum machine.

### What was pressed, in short

1. **Bop Pot**: STYLE BREAKS, BUSY 4 (the Amen: it brings the Break kit and 100 BPM), FEEL STRAIGHT, PLAY.
2. **Laptop**: DEEP END (I), KEY - three times (A minor), BARS + twice (Am Dm Am Dm), bar 4 clicked and 6 typed (F), the trackpad's wheel 70 notches (170).
3. **Lug**: HOLD, the knob twelve notches back (SUB).
4. **Chord Bar**: PAD, HOLD, COLOUR up two (FLOATY).
5. **Crank**: SYNTH (it went to Hollow lead: the lead's Soft lead was already of that family), UP, 1/4, RANGE 2, REC, five bars.
6. **Mix**: the keyboard's KEYS LEVEL -13 and LEAD LEVEL -2; the drum machine's HAT LEVEL +9.

### How it was judged

- **Round 1**: the song came out swung (0.18): choosing BREAKS kept the feel the pot had (BOUNCY, LO-FI's), though the BREAKS book is written straight. FEEL STRAIGHT pressed. The pot's hats were quiet at this speed (-42.8 dBA): raised 4 dB on the drum machine. The lead a little loud.
- **Round 2**: below. The sub is a pure sine: biggest in RMS (-12.9 dB, against the kick's -15.3) and low to the ear (A-weighting hardly hears 55 Hz). It holds fifteen steps of every bar (the Lug's HOLD) and breathes out for the sixteenth: a short dark gap before each bar line on the spectrogram.

| To the ear, dBA | Kick | Snare / clap | Hats | Conga | Sub | Pad | Lead | Mix (peak) | 1-4 kHz |
|---|---|---|---|---|---|---|---|---|---|
| Pot jungle, 170 | -34.4 | -32.0 / -37.4 | -38.7 | -40.5 | -36.4 | -36.6 | -34.7 | -27.2 (0.84) | 0.4 % |

### What I think of it

The weaker of the two drum and bass songs, and the more telling: in 33 presses the easy instruments give something that is recognisably jungle (a hand-played Amen at 170 over a sub), which is a real result. But the pot's Amen is the same two bars for ever with no edits, the sub is one long note a bar, the pad is a wash and the lead is four notes climbing each chord: nothing answers anything. The mix is the darkest of the batch (0.4 % from 1 to 4 kHz): a jungle break wants its ride and the top of its snare. It is a sketch the user can judge the pot's Amen by.

### For the next agent

- Press FEEL after STYLE on the pot: a style keeps the feel the pot had.
- The pot's Amen wants editing on the drum machine (a snare roll into the top, a kick moved): the pot then shows those blobs as OWN, and keeps them.
- The Lug's HOLD leaves a sixteenth's gap before each bar: the keyboard could write a sixteen-step root instead (but then the bass no longer follows the chords).
