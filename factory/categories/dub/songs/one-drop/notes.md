# One drop (dub)

**Verdict: waiting for the user** (batch `2026-11-27-factory-lofi-boombap-dub`, item `one-drop`).

A dub riddim in G minor at 72 BPM, Gm and F, four bars (eight bars of reggae), made in the studio by pressing its instruments in the real game (a script pressed them: `session.py`, played by `auditions/2026-11-27-factory-lofi-boombap-dub/play.py dub/one-drop`). `song.json` is what the studio held at the end, as the game saved it.

## The plan (written before pressing)

- **Counting**: 72 BPM with a 16-step bar as two reggae bars (a step is the riddim's eighth). Then the engine's swing, which moves odd sixteenths, swings the riddim's eighths as reggae does, and the Chord Bar's STABS (the four "and"s) are the skank exactly. The shipped `songs/dub.json` counts the same way.
- **Chords**: i and VII (Gm, F), a bar each (two reggae bars each), typed 1 7 on the laptop: the most hypnotic of dub's two-chord riddims.
- **Drums**, by hand on the drum machine (the Bop Pot has no reggae): the one drop, kick and rim (cross-stick) together on steps 4 and 12, nothing on the one; hats on every step but a few, loud on the "and"s and ghosted between; a ghost rim, a conga answering and an open hat in every second bar; a tom pickup into the top of bar 4. The Dusty kit, the snare made a Rim, the percussion a Warm conga; the rim and the conga sent to the echo; swing 0.36.
- **Bass**: the riff, written a step at a time on the studio keyboard (the Lug plays no riffs and no rests): over Gm G1 G1 Bb1 D2 F2 D2 C2 Bb1, over F the same shape a step down, on steps 0 3 4 6 8 10 11 12, leaving holes at 1-2, 7, 13-15 so the drop is heard; Bb1 on the last "and" of bar 4 to lead back. Sub bass.
- **Skank**: the Chord Bar's STABS (a short chord on every "and", no root), PLAIN (triads), on its ORGAN, into the echo.
- **Melody**: a melodica stand-in (Hollow lead), two short phrases in bars 2 and 4 (C5 D5 C5 A4; F5 D5 C5), half of each in the echo.
- **Mix**, aiming at the shipped dub (bass -33.1 dBA the loudest of the rhythm, kick -37.0, rim -40.4, keys -29.9, lead -33.7).

## What was pressed (the final session)

1. **Laptop**: SCALE (minor), KEY - five times (G minor), chords typed 1 7, the trackpad's wheel 28 down (72).
2. **Drum machine**: KIT ten back (Dusty), SWING up 18 (0.36). SNARE: sound five on (Rim), LEVEL up 22. KICK: LEVEL up 8. PERC: sound three on (Warm conga). Next page (MIX/SEND): PERC's ECHO up 15, PAN 8 left; SNARE's ECHO up 15; HAT's PAN 8 right. Back to the first page. Bar 1: KICK and SNARE on 4 and 12; GHOST on, hats on 0 3 4 7 8 11 12; GHOST off, hats on 2 6 10 14. LENGTH, bar 2. Bar 2: a ghost rim on 7; the conga on 9 (four softer) and 11 (two softer); the open hat on 14 (two softer), the closed hat there off. LENGTH, bar 4. Bar 4: the conga on 14 (four softer), the tom on 14 (three softer) and 15.
3. **Studio keyboard**, BASS: SOUND on twice (Sub bass), LEVEL up 12, DUCK down to nothing; the riff by steps over bars 1 and 2; Enter; LENGTH, bar 4 (bars 3 and 4 copied); bar 4: Bb1 on 14.
4. **Chord Bar**: ORGAN, STABS, COLOUR down (PLAIN).
5. **Studio keyboard**: KEYS: LEVEL up 1, ECHO up 8, PAN 4 left. LEAD: SOUND on once (Hollow lead), LEVEL up 5, ECHO up 10, PAN 5 right; the two phrases by steps.
6. **Laptop**: PLAY.

148 presses and 6 walks; 48 seconds scripted.

## The rounds

**The sketch** (before pressing, offline only: the riddim built in the scratchpad with `tools/make_songs.py`'s helpers to choose kit and sounds): the Hand percussion kit's kick is 67 % sub and reads -41.7 dBA, too soft for the drop, and its hats are a shaker: the Dusty kit with a Rim instead. Dub chord, the sound with the right name, read -38.5 dBA as a one-step skank (a dark dub-techno stab, its own echo at 0.65); Deep stab -36.0, House organ -33.2, Dusty keys -28.9 (it rings on). The organ is a skank's bubble, short and clear: chosen. The first bass riffs filled 15 of 16 steps (legato, a wall of sub in the spectrogram): rewritten with holes.

**Round 1** (pressed): kick -38.0, rim -38.7, hats -43.3, conga -46.2, bass -36.2 (49 % under 60 Hz), organ -29.4, melodica -32.9, mix -27.0 dBA, peak 0.85. The bass 3 dB under the shipped dub's, and ducking under the kick on every drop (the empty studio song's bass is ducked 0.4). Offline: the bass at 0.7 with no duck reads -33.2, the organ down a little -30.5, peak 0.89.

**Round 2** (final): bass LEVEL up 12 and DUCK to zero, the organ's LEVEL up 1 instead of 4.

## The result

Rendered by the listening page (eight bars and a 5 s tail, for the echoes), to the ear in dBA:

| | Kick | Rim | Hats | Conga | Bass | Skank | Melodica | Mix (peak) |
|---|---|---|---|---|---|---|---|---|
| One drop | -38.1 | -38.9 | -43.4 | -46.3 | -34.0 | -31.2 | -33.0 | -27.6 (0.89) |
| Shipped dub song (8 bars) | -37.0 | -40.4 | -42.9 | -46.1 | -33.1 | -29.9 | -33.7 | -27.5 (0.63) |

Within 1.5 dB of the shipped dub on every part. The bass is the loudest of the rhythm section, half of it under 60 Hz, and the riff's holes show as gaps in the spectrogram's sub; 95 % of the energy is under 250 Hz. The peak (0.89) is the highest of the three, from the sub; nothing near the ceiling. The A take (the shipped dub master: echo feedback 0.55, a 2.8 s reverb, tape) is -27.5 dBA, peak 0.64.

**My verdict before the user's**: the riddim is right (a one drop, a skank, a riff with holes, echoes on the rim and the conga) and it is the most "of its genre" in the numbers, but it is a riddim, not a dub: dub happens on the desk, throwing hits into the echo and pulling parts out, and a loop here cannot change over time (walls 1 and 3). The A take, with the echo feeding back harder, is closer.

## For the next agent

- The counting (72 BPM, a 16-step bar as two reggae bars) works: keep it; the Chord Bar's STABS are then the skank.
- If the riff is too busy for the user: drop the one-step notes on 6 and 10 (a dub bass can be four notes a riddim bar).
- Steppers instead of a one drop: add the kick on 0 and 8 of every bar (four kicks a 16-step bar).
- When the game gets throws or mutes per bar, this riddim is ready to be dubbed: the rim, the skank and the melodica are already on their own tracks with echo sends.
