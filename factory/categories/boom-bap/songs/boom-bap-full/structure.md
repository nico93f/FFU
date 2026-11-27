# Boom bap, full: the full song

**Pressed** (iteration 7, package F, 2026-11-28): the full song is `song.json` beside this file, the session `full_session.py` and its presses `presses.json`; how it came out is under "As pressed" at the end. It extends the shipped `songs/boom-bap.json` (made by `tools/make_songs.py`), which stays as it is. The plan below is package F0's. How to read it: `factory/README.md`, "Reading a structure.md"; the genre: `../../knowledge.md`, "Song structure".

| | |
|---|---|
| The loop | C dorian, 90 BPM, swing 0.4, four bars (10.7 s): Cm9, F13, Cm9, F13 (the dorian i IV vamp). The master: a 9 kHz low-pass, tape drive 0.25. |
| Target | **80 bars, 3:33**: a verse-and-hook instrumental with a bridge |
| Shape | INTRO, VERSE, HOOK, VERSE, HOOK, BRIDGE, HOOK, OUTRO |
| New material | the HOOK's phrase on the lead (19 notes) and two open hats; the BRIDGE's chords (typed), its keys (the Chord Bar) and its bass (14 notes). The rest is the loop with mutes and changes. |

## The loop, as the sections find it

Everything is **by hand** (written in code), and the song file has **no progression**. First:

**0. Give the loop its chords.** On the studio's laptop, with the loop's section chosen: SCALE to dorian and KEY to C if the laptop does not show them, then type 1 4 1 4 (Cm, F, Cm, F), which is what its notes play.

- **Drums**: the Break kit; the kick ba-booms on the "and" of two and three; the snare a little late with ghosts and a drag into bar 4's end; swung hats with ghosts; an open hat on the "and" of three in bars 2 and 4.
- **Bass**: Round bass, the root, a short push, the third or the fifth, a pickup in bars 2 and 4.
- **Keys**: Dusty keys, Cm9 and F13 as Eb3 G3 Bb3 D4 and Eb3 G3 A3 D4 (one note moves), a hit on the one and a softer one later.
- **Lead**: Soft lead, short answers in bars 2 and 4 (G4 Bb4 G4; Eb5 D5 C5 Bb4).

## The arrangement

| # | Section | Bars | Song bars | At | What it is | Material |
|---|---|---|---|---|---|---|
| 1 | INTRO | 8 | 1-8 | 0:00 | the record alone, thin; then the kick and the snare | loop |
| 2 | VERSE | 16 | 9-24 | 0:21 | the beat; the answers only in its second half; drop-outs at 8 and 16 | loop |
| 3 | HOOK | 8 | 25-32 | 1:04 | a hook phrase in every bar, the hat opening every bar | **new** |
| 4 | VERSE | 16 | 33-48 | 1:25 | section 2 again | loop |
| 5 | HOOK | 8 | 49-56 | 2:08 | section 3 again | new (as 3) |
| 6 | BRIDGE | 8 | 57-64 | 2:29 | the record's other side: Ebmaj7, Dm7, Gm7; no hats | **new** |
| 7 | HOOK | 8 | 65-72 | 2:51 | section 3 again | new (as 3) |
| 8 | OUTRO | 8 | 73-80 | 3:12 | the drums leave, the record thins out | loop |

## The sections

**1. INTRO, 8 bars (loop).** Bars 1 to 4 muted: every drum, bass, lead (the keys alone), HIGHS at 0.5 held over bars 1 to 4, let go on bar 5's one. Bars 5 to 8 muted: hat, open hat, bass, lead (the kick and the snare under the record).

**2. VERSE, 16 (loop).** Muted: lead in bars 1 to 8 (the voice's room); its answers in 9 to 16. Bar 8 muted: kick, bass. Bar 16 muted: every drum (the record and the bass alone into the hook).

**3. HOOK, 8 (new).** The lead plays the hook phrase (below) instead of the loop's answers. Drums: the loop's, with the open hat added on step 10 of bars 1 and 3 (it then opens every bar, as it did only every other bar). Bass and keys as the loop's.

**4. VERSE, 16.** Section 2 again.

**5. HOOK, 8.** Section 3 again.

**6. BRIDGE, 8 (new).** Chords: Ebmaj7, Ebmaj7, Dm7, Gm7 (III III ii v, typed below). The keys are the Chord Bar's for this section (below), the bass new notes (below). Drums: hat and open hat muted (the kick and the snare alone, which makes the bridge feel half as busy). Lead: muted in bars 1 to 4; in bars 5 to 8 the loop's answers play, and fit (G4 Bb4 G4 over Ebmaj7 is its third and fifth; Eb5 D5 C5 Bb4 over Gm7 lands on its fifth and third).

**7. HOOK, 8.** Section 3 again.

**8. OUTRO, 8 (loop).** Bars 1 to 4: everything. Bars 5 and 6 muted: every drum. Bars 7 and 8 muted: every drum, bass. HIGHS from 0 to 0.6 over bars 5 to 8. The song ends on the bar line.

## New material, to press

**a. The hook phrase**, on the studio keyboard (LEAD, Soft lead), over Cm9 | F13 | Cm9 | F13, in C dorian, call in bars 1 and 2, the same call in 3 and an answer that falls home in 4:

| Bar (chord) | Notes |
|---|---|
| 1 (Cm9) | 0 G4 (2), 3 Bb4 (1, velocity 84), 4 C5 (4), 10 Bb4 (2), 12 G4 (4) |
| 2 (F13) | 0 A4 (3), 4 C5 (2), 6 D5 (4), 12 C5 (2), 14 A4 (2) |
| 3 (Cm9) | as bar 1 |
| 4 (F13) | 0 Eb5 (2), 2 D5 (2), 4 C5 (2), 6 Bb4 (2), 8 G4 (6) |

Bar 2 leans on the A, the note that makes F13 (and the mode) dorian; bar 4 walks down the F13's seventh, thirteenth and fifth to the G.

**b. The hook's open hats**, on the drum machine: OPEN HAT on step 10 of bars 1 and 3, at the loop's open hat's velocity.

**c. The bridge's chords.** On the laptop, with section 6 chosen: type 3 3 2 5 (Ebmaj7, Ebmaj7, Dm7, Gm7: degrees 2 2 1 4 in C dorian). Gm7, the v, leads back into the hook's Cm9.

**d. The bridge's keys**, on the Chord Bar, with section 6 chosen: DUSTY (its sound is Dusty keys, the song's own), COLOUR to WARM (sevenths), LAZY TWO (a stab on the one and on the "and" of two, close to the loop's two hits a bar). HIGH / LOW in the middle.

**e. The bridge's bass**, on the studio keyboard (BASS, Round bass), in the loop's rhythm:

| Bar (chord) | Notes |
|---|---|
| 1 (Ebmaj7) | 0 Eb2 (5), 6 Eb2 (2, velocity 80), 10 G2 (4, velocity 96) |
| 2 (Ebmaj7) | 0 Eb2 (6), 7 Eb2 (1, velocity 76), 8 Eb2 (4), 14 D2 (2, velocity 84) |
| 3 (Dm7) | 0 D2 (5), 6 D2 (2, velocity 80), 10 F2 (4, velocity 96) |
| 4 (Gm7) | 0 G1 (6), 7 G1 (1, velocity 76), 8 G1 (4), 14 Bb1 (2, velocity 88) |

Bb1 at the end climbs into the hook's C.

## Why this structure

The shipped beat is a two-chord vamp with answers, which is a verse; it has no hook. So the hook is a phrase of its own on the lead in every bar (the "second sample" boom bap's hooks are made of) with the hat opening every bar, and the verses keep the answers for their second halves only, so the hook is the busiest moment. The bridge flips the record over: the III, ii and v of C dorian, the hats out, the answers coming back over new chords. Verse 16, hook 8, drop-outs on the eighth and sixteenth bars: the rapper's grid (`../../knowledge.md`).

## What the game lacks for it

- The song has no progression of its own, so its loop's chords are typed in first (step 0); every part is by hand, so the bridge's bass is written again rather than following.
- No scratch for the hook, no chopped sample for the bridge (walls 1 and 8).
- In `../../walls.md`, under iteration 7.

## As pressed (package F, 2026-11-28)

**80 bars, 3:33**, as planned: INTRO 8, VERSE 16, HOOK 8, VERSE 16, HOOK 8, BRIDGE 8, HOOK 8, OUTRO 8. 292 presses in 46 seconds (`full_session.py`): Boom bap from the song list, PLAY on the laptop, 1 4 1 4 on the loop's chords page (step 0), the five sections as copies of the untouched loop (HOOK typed), the repeats, the mutes and HIGHS; then the hook chosen: the Crank's red button (its answers go), the open hat on the and of three in bars 1 and 3, the hook phrase on the keyboard's LEAD; then the bridge: 3 3 2 5 on its chords page, the Chord Bar's red button and WARM, LAZY TWO (its stabs follow Ebmaj7 Dm7 Gm7), the Lug's red button and the bridge's bass on the keyboard, its hats muted and its answers out for its first half.

What changed from the plan: the hook phrase's velocities are the loop's answers' (84 to 92), not 100, so it sits where the answers sat. Nothing else.

Rendered whole: -27.5 dBA, peak 0.81 (the shipped loop -27.8). By section: the intro -19 dB, the verses -16, the hooks and the bridge -15.6 to -15.9, the outro -17; the hook is the loudest to the ear by a dB. The spectrogram shows the intro's first four bars without their low end (HIGHS), the drop-outs on bars 8 and 16, the hook phrase as a line over 450 Hz, the bridge without the hats.

**My verdict**: solid. The hook phrase makes the shipped beat a song with a chorus, and the bridge's other side of the record (Ebmaj7 to Gm7, the stabs, a walking bass) is the strongest new section in the batch. The shipped song's keys are loud against its drums (its own balance, kept); a boom bap purist would want the kick and snare a few dB up.
