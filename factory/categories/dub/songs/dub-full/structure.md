# Dub, full: the full song

**Pressed** (iteration 7, package F, 2026-11-28): the full song is `song.json` beside this file, the session `full_session.py` and its presses `presses.json`; how it came out is under "As pressed" at the end. It extends the shipped `songs/dub.json` (made by `tools/make_songs.py`), which stays as it is. The plan below is package F0's. How to read it: `factory/README.md`, "Reading a structure.md"; the genre: `../../knowledge.md`, "Song structure". A game bar of 16 steps is two riddim bars.

| | |
|---|---|
| The loop | B minor, 70 BPM, swing 0.3, four game bars (13.7 s): Bm, Bm, Em, Em. The master: echo feedback 0.55, a 2.8 s reverb, tape wow and drive, a little hiss and crackle, an 8 kHz low-pass. |
| Target | **68 game bars, 3:53** |
| Shape | a discomix, shortened: the song (INTRO, RIDDIM, VOCAL, CHORUS), its dub (VERSION, VERSION DEEP), the song again (VOCAL, CHORUS), DUB OUT |
| New material | the VOCAL line on the lead (18 notes); the CHORUS on new chords (typed), its skank (the Chord Bar), its bass (24 notes) and a phrase on the lead (10 notes). The dub sections are the loop on the desk. |

## The loop, as the sections find it

Everything is **by hand** (written in code), and the song file has **no progression**. First:

**0. Give the loop its chords.** On the studio's laptop, with the loop's section chosen: SCALE to minor and KEY to B, then type 1 1 4 4 (Bm, Bm, Em, Em), which is what its notes play.

- **Drums**: the one drop (kick and rim on steps 4 and 12), a ghost rim in bars 2 and 4, hats swung on every step but a few, an open hat in bars 1 and 3, a conga answering in bars 2 and 4 (into the echo), a tom pickup at the end of bar 4.
- **Bass**: Sub bass, a riff with holes, B1 D2 F#2 E2 D2 over Bm, the same shape on E over Em.
- **Keys**: Dusty keys as the skank: a short triad on every "and" (B3 D4 F#4, then B3 E4 G4), into the echo a little.
- **Lead**: Soft lead, two short phrases in bars 2 and 4 (D5 C#5 B4; G4 F#4 E4), half in the echo.

## The arrangement

| # | Section | Bars | Song bars | At | What it is | Material |
|---|---|---|---|---|---|---|
| 1 | INTRO | 4 | 1-4 | 0:00 | the drums, the skank, a throw | loop |
| 2 | RIDDIM | 8 | 5-12 | 0:14 | the bass drops in; no lead | loop |
| 3 | VOCAL | 8 | 13-20 | 0:41 | where the singer was: a whole line on the lead | **new** |
| 4 | CHORUS | 8 | 21-28 | 1:09 | G, A, Bm, Bm: the riddim lifts | **new** |
| 5 | VERSION | 8 | 29-36 | 1:36 | the dub: parts out, the echo washing, the bass dropping back in | loop |
| 6 | VERSION DEEP | 8 | 37-44 | 2:03 | underwater, a splash and a freeze | loop |
| 7 | VOCAL | 8 | 45-52 | 2:31 | section 3 again | new (as 3) |
| 8 | CHORUS | 8 | 53-60 | 2:58 | section 4 again | new (as 4) |
| 9 | DUB OUT | 8 | 61-68 | 3:26 | the riddim leaves, the echo rings out alone | loop |

## The sections

**1. INTRO, 4 game bars (loop).** Muted: bass, lead (all four); keys in bars 1 and 2. The drums alone, the skank in bars 3 and 4, the tom pickup into the riddim. ECHO held over the last beat of bar 4.

**2. RIDDIM, 8 (loop).** Muted: lead. The bass drops in on the one.

**3. VOCAL, 8 (new).** The lead plays the vocal line (below) instead of the loop's phrases. Everything else is the loop's. ECHO held over the last beat of bar 8.

**4. CHORUS, 8 (new).** Chords: G, A, Bm, Bm (VI VII i i, typed below). The skank is the Chord Bar's for this section, the bass and the lead's phrase new notes (below). Drums: the loop's.

**5. VERSION, 8 (loop).** The loop's patterns on the desk. Bars 1 and 2 muted: keys, lead (drum and bass). Bars 3 and 4 muted: kick, hat, open hat, tom, perc, keys, lead (the bass alone with the rim). Bars 5 and 6 muted: bass, lead (the drums and the skank, the bass held back). Bars 7 and 8 muted: lead: the bass drops back in on bar 7's one. `echo_feedback` from the song's 0.55 to 0.8 over bars 3 and 4, back to 0.55 on bar 5's one. ECHO held over the last beat of bar 6.

**6. VERSION DEEP, 8 (loop).** Bars 1 to 4 muted: lead; LOWS from 0 to 0.7 over bars 1 to 4 (the riddim going underwater). Bars 5 and 6 muted: kick, hat, open hat, tom, perc, bass, lead (the rim and the skank alone, ringing); `reverb_level` from 0.7 to 1 over bar 5 and back over bar 6 (a splash), if the master is reached; FREEZE held over the last two beats of bar 6. Bars 7 and 8 muted: lead; LOWS let go on bar 7's one: everything back, the bass first.

**7. VOCAL, 8.** Section 3 again.

**8. CHORUS, 8.** Section 4 again.

**9. DUB OUT, 8 (loop).** Bars 1 to 4 muted: keys, lead (drum and bass). Bars 5 and 6 muted: kick, tom, perc, keys, lead (the rim, the hats and the bass). Bars 7 and 8 muted: every track. `echo_feedback` at 0.8 from bar 5; ECHO held from bar 6, beat 4, to the end: the tails ring out with nothing under them.

## New material, to press

**a. The vocal line**, on the studio keyboard (LEAD, Soft lead; the lead's lowest key is C3), over Bm | Bm | Em | Em, in B minor, a phrase every two riddim bars, each ending on a long note for the echo to catch. Bars 2 and 4 grow out of the loop's own two phrases:

| Game bar (chord) | Notes |
|---|---|
| 1 (Bm) | 2 F#4 (2), 4 A4 (2), 6 B4 (4), 12 A4 (2), 14 F#4 (2) |
| 2 (Bm) | 0 D5 (4), 6 C#5 (2, velocity 84), 8 B4 (6) |
| 3 (Em) | 2 G4 (2), 4 B4 (2), 6 D5 (4), 12 B4 (2), 14 A4 (2) |
| 4 (Em) | 0 G4 (4), 6 F#4 (2, velocity 84), 8 E4 (6) |

**b. The chorus's chords.** On the laptop, with section 4 chosen: type 6 7 1 1 (G, A, Bm, Bm: degrees 5 6 0 0 in B minor): the VI and the VII climbing to i, the lift of a reggae chorus.

**c. The chorus's skank**, on the Chord Bar, with section 4 chosen: DUSTY (Dusty keys, the song's own sound), STABS (a short chord on every "and": the skank exactly, in this counting), COLOUR to PLAIN (triads). Then on the studio keyboard KEYS's ECHO as the loop's (0.15), if the Chord Bar changed it. If its voicing sits lower than the loop's (B3 D4 F#4), HIGH / LOW one up.

**d. The chorus's bass**, on the studio keyboard (BASS, Sub bass), in the loop's riff's shape, with its holes:

| Game bar (chord) | Notes |
|---|---|
| 1 (G) | 0 G1 (3), 3 G1 (1, velocity 80), 6 B1 (2), 8 D2 (3), 12 B1 (2), 14 A1 (2) |
| 2 (A) | 0 A1 (3), 3 A1 (1, velocity 80), 6 C#2 (2), 8 E2 (3), 12 C#2 (2), 14 A1 (2) |
| 3 (Bm) | 0 B1 (3), 3 B1 (1, velocity 80), 6 D2 (2), 8 F#2 (3), 12 E2 (2), 14 D2 (2) |
| 4 (Bm) | 0 B1 (4), 6 A1 (2), 8 B1 (6) |

Bars 3 and 4 are the loop's own riff over Bm.

**e. The chorus's phrase**, on the lead (Soft lead), long notes for the echo:

| Game bar (chord) | Notes |
|---|---|
| 1 (G) | 0 B4 (6), 8 D5 (6) |
| 2 (A) | 0 C#5 (6), 8 E5 (4), 12 C#5 (2) |
| 3 (Bm) | 0 D5 (8), 8 B4 (2), 10 A4 (2), 12 F#4 (4) |
| 4 (Bm) | 0 B4 (12) |

## Why this structure

A discomix is the vocal song followed by its dub, which suits a loop that is all riddim and has two short phrases where a singer would be. The first half makes it a song: the lead sings a whole line, and a chorus on the VI and the VII lifts the riddim the way a reggae chorus does. The second half takes the song apart on the desk (the genre's real work, `../../knowledge.md`), and the song comes back once before the last dub sends it out in the echo.

## What the game lacks for it

- The song has no progression of its own, so the loop's chords are typed in first (step 0); the riff is by hand, so the chorus's riff is written again.
- A throw of one part (the vocal line's last note) needs the lead's echo send moved at a beat; the laptop's ECHO throws everything.
- In `../../walls.md`, under iteration 7.

## As pressed (package F, 2026-11-28)

**68 game bars, 3:53**, as planned: INTRO 4, RIDDIM 8, VOCAL 8, CHORUS 8, VERSION 8, VERSION DEEP 8, VOCAL 8, CHORUS 8, DUB OUT 8. 388 presses in 57 seconds (`full_session.py`), the most of the batch: Dub from the song list, PLAY on the laptop, 1 1 4 4 on the loop's chords page (step 0), seven sections as copies of the untouched loop (five names typed), the vocal and the chorus again by AGAIN and `]`, the mutes, throws and lanes; the vocal chosen: the Crank's red button and the vocal line on the keyboard's LEAD; the chorus chosen: 6 7 1 1 on its chords page, the Chord Bar's red button and PLAIN, STABS (the skank on every and, following G A Bm), the Lug's and the Crank's red buttons, the chorus's riff on BASS and its phrase on LEAD.

What changed from the plan, and why (dub's desk, as for One drop):

- **The version's wash is the ECHO held** over its bars 3 and 4 (the bass alone with the rim), not `echo_feedback` swept to 0.8.
- **Version deep**: LOWS comes IN over bars 1 to 4 and is held ON over 5 and 6 (where the rim and the skank ring alone), let go on bar 7, as planned; the reverb splash and the FREEZE are not lanes, so the last beat of bar 6 is thrown instead.
- **The dub out** throws bar 6's last beat and holds the echo ON over the two muted bars after it: the tails ring out with nothing under them.
- Velocities of the vocal line and the phrase are the loop lead's (84 to 92).

Rendered whole: -27.5 dBA, peak 0.86 (the shipped loop -27.5). By section: the intro -19 dB, the song's sections -13.4 to -13.6, the version -14.2, version deep -13.7, the dub out -15.4. The spectrogram shows the chorus's skank higher than the loop's, the version's wash, version deep going underwater (the top of the spectrum closing over four bars and staying shut for two) and coming back on bar 7.

**My verdict**: the fullest song of the batch: a vocal line, a chorus that lifts, and a dub half. The Chord Bar's skank in the chorus is brighter and a little louder than the loop's hand-written one; to the ear it may jump out. The dub half has the same wall as One drop.
