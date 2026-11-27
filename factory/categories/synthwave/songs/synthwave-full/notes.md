# Synthwave, full: notes

**Verdict: waiting for the user.** On the listening page as `2026-11-28-full-synthwave-dnb/synthwave-full`. The full song of the shipped `songs/synthwave.json`, which stays as it is; this folder's `song.json` is the full song, on the game's list under SYNTHWAVE as "Synthwave, full".

**112 bars, 4:04**: INTRO 8, VERSE 16, CHORUS 16, VERSE 16 (again), CHORUS 16 (again), BREAK 16, CHORUS 16 (again), OUTRO 8. Pressed from the shipped loop in two sittings in the studio (`full_session.py`; every press as data in `presses.json`, the `tools/shot.sh` commands in `presses.input.txt`): 107 presses and 9 walks in the first (44 s, with eleven seconds of turning the Crank), 60 in the second.

## What was pressed

1. The shipped loop from the list of songs. The laptop's chords page: the loop's own chords typed 1 6 3 7 (Dm, Bb, F, C: what its notes play; the shipped song has no progression written). ARRANGE, PLAY to stop, FROM A LOOP (synthwave, guessed from the name).
2. **The verse.** The kick on two and four taken off on the drum machine (eight taps: the rock beat), and the pump taken out of the verse's bass for half notes on the loop's roots (D2, Bb1, F2, C2: eight notes by steps). AGAIN and LATER for the second verse and chorus.
3. **The break**, 16 bars, on chords typed Gm Bb F C. The keys cleared in the break and the Chord Bar's HOLD and PLAIN put on them (its part follows the break's chords, in the song's Warm pad); the bass cleared and half notes written (G1, Bb1, F1, C2); LOOP IT on the break and the Crank turned with REC for five bars (UP, 1/16, RANGE 1), which made the lead's notes in the break its part, the break's chords in sixteenths, in the song's Short pluck. The lead was not cleared first: the Crank puts its own sound on an empty lead (wall 9).
4. **Mutes and lanes** (the second sitting, read off the grid): the intro without the open hat; the break's first 8 bars the pad and the arp alone and the echo thrown on bar 8's last beat, the kick, hats and bass from bar 9, everything from bar 13, HIGHS IN over its last two bars; the outro keeping the hats to bar 4; empty rows tidied. The rest is FROM A LOOP's: the intro under LOWS going out, the verse without the arp for 8 bars, the crash on each chorus's bars 1 and 9, the toms into each half, the outro under LOWS coming in.

## How it was judged

Rendered whole (`tools/render.sh --song`): the sections start where planned (the verse at 0:17.45, the first chorus at 0:52.36, the break at 2:37.09, the last chorus at 3:12.00, the outro at 3:46.91). Peak 0.83, nothing clips, -28.2 dBA over the whole song.

One round changed by ear. The plan kept the loop's pump in the verses (only the kick changed): the first render's waveform ran from 0:17 to 2:37 at one density, verse and chorus alike. The genre's own rule (`../../knowledge.md`: the bass held in the verse, pumping in the chorus) gave the fix: half notes in the verse, eight notes. The second render's waveform breathes: the verses lighter, the choruses full.

## What I think of it

A clean verse-chorus song around a loop that was a chorus already. The break on Gm is the best part: the Chord Bar's pad and the Crank's arp move to the new chords together, and the drums come back in two steps. Weak: no tune (three synth tracks), the choruses are all the same loop, and the shipped loop's pad is the loudest thing to the ear (-30.8 dBA), as it is in the shipped song.
