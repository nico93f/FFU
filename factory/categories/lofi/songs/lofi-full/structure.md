# Lo-fi starter, full: the full song

**Pressed** (iteration 7, package F, 2026-11-28): the full song is `song.json` beside this file, the session `full_session.py` and its presses `presses.json`; how it came out is under "As pressed" at the end. It extends the shipped `songs/lofi.json` ("Lo-fi starter", made by `tools/make_songs.py`), which stays as it is. The plan below is package F0's, as it was written before anything was pressed. How to read it: `factory/README.md`, "Reading a structure.md"; the genre's shapes: `../../knowledge.md`, "Song structure".

| | |
|---|---|
| The loop | C major, 78 BPM, swing 0.5, four bars (12.3 s): Dm9, G13, Cmaj9, Am9 (ii V I vi). The master has the game's lo-fi sound: tape wow, flutter, drive, hiss and crackle, the low-pass at 6.5 kHz. |
| Target | **56 bars, 2:52** |
| Shape | INTRO, VERSE, VERSE + TUNE, BRIDGE, VERSE + TUNE, BREAK, BRIDGE, OUTRO |
| New material | the BRIDGE: a progression (one press), the keys on the Chord Bar (four presses), a bass of 14 notes and a tune of 11, by hand. Everything else is the loop with mutes and changes. |

## The loop, as the sections find it

Everything in it is **by hand** (it was written in code): nothing follows the chords, and the song file has **no progression** (the laptop shows one bar of chord 1). So, first:

**0. Give the loop its chords.** On the studio's laptop, with the loop's section chosen: SUNDAY MORNING (Q): Dm, G, C, Am, which is what its notes play. Nothing sounds different; the laptop, the screens and anything written later then agree with the notes.

- **Drums**: Dusty kit; the kick on one and around three, a different push each bar; the snare on two and four, a ghost into bar 4's end; soft hats with ghosts; an open hat on the last "and" of bars 2 and 4.
- **Bass**: Round bass, the root held on the one, a short note on the "a" of two, the "and" of three, a pickup in bars 2 and 4.
- **Keys**: Dusty keys, rootless ninths, one long chord a bar and a re-hit in bars 2 and 4.
- **Lead**: Soft lead, a short tune in every bar.

## The arrangement

| # | Section | Bars | Song bars | At | What it is | Material |
|---|---|---|---|---|---|---|
| 1 | INTRO | 4 | 1-4 | 0:00 | the beat alone, muffled; the keys from bar 3 | loop |
| 2 | VERSE | 8 | 5-12 | 0:12 | no tune | loop |
| 3 | VERSE + TUNE | 8 | 13-20 | 0:37 | the loop whole | loop |
| 4 | BRIDGE | 8 | 21-28 | 1:02 | IV iii vi V, a new tune, the hats out for four bars | **new** |
| 5 | VERSE + TUNE | 8 | 29-36 | 1:26 | section 3 again | loop |
| 6 | BREAK | 4 | 37-40 | 1:51 | the keys and the tune alone on a warped record | loop |
| 7 | BRIDGE | 8 | 41-48 | 2:03 | section 4 again | new (as 4) |
| 8 | OUTRO | 8 | 49-56 | 2:28 | a layer out every two bars, the filter closing, the tape winding down | loop |

## The sections

**1. INTRO, 4 bars (loop).** Muted: bass, lead (all four); keys in bars 1 and 2. The drums alone for two bars, the keys joining in bar 3. LOWS from 0.8 to 0 over bars 1 to 4 (the beat from the next room). If the sections reach the master: `tape_crackle` from 0.6 down to the song's 0.3 over the four bars (the dust loudest as the needle lands).

**2. VERSE, 8 (loop).** Muted: lead.

**3. VERSE + TUNE, 8 (loop).** Nothing muted.

**4. BRIDGE, 8 (new).** Chords: TWO CUPS (W) for this section: Fmaj7, Em7, Am7, G7 (IV iii vi V). The keys are written by the Chord Bar for this section (below), so they follow these chords; the bass and the tune are new notes (below). Drums: the loop's, with the hats muted in bars 1 to 4 (kick, snare and the open hat only), all of them in 5 to 8.

**5. VERSE + TUNE, 8 (loop).** Section 3 again.

**6. BREAK, 4 (loop).** Muted: kick, snare, hat, open hat (every drum); bass in bars 1 and 2. The keys and the tune alone, the bass back for bars 3 and 4. If the sections reach the master: `tape_wow` from 0.35 to 0.8 over bars 1 to 3 and back to 0.35 over bar 4 (the record warps); otherwise LOWS from 0 to 0.4 over bars 1 to 3 and back over bar 4. SLOW from 0 to 0.3 over bar 4's last two beats, 0 on the next one.

**7. BRIDGE, 8.** Section 4 again.

**8. OUTRO, 8 (loop).** Bars 1 to 4: everything. Bars 5 and 6 muted: kick, snare, lead. Bars 7 and 8 muted: every drum, bass, lead (the keys alone). LOWS from 0 to 0.9 over bars 5 to 8; SLOW from 0 to 0.6 over bar 8. The song ends on the bar line.

## New material, to press

**a. The bridge's chords.** On the laptop, with section 4 chosen: W (TWO CUPS). Degrees 3 2 5 4 in C major.

**b. The bridge's keys**, on the Chord Bar, with section 4 chosen: DUSTY (its sound is Dusty keys, the song's own, so nothing changes in the sound), COLOUR to LUSH (ninths), HOLD, and a slow swipe along the STRUM strip (about 0.9 s). One chord a bar, rootless over the bass, following the bridge's chords. If the Chord Bar's sound button would change the keys' sound for the whole song rather than the section, it is the same sound: no harm.

**c. The bridge's bass**, on the studio keyboard (BASS, Round bass; its lowest key is C0), in the loop's own rhythm (the root held 6 steps on the one, a short one on the "a" of two, a longer one on the "and" of three):

| Bar (chord) | Notes |
|---|---|
| 1 (Fmaj7) | 0 F2 (6), 7 F2 (2, velocity 76), 10 F2 (4, velocity 96) |
| 2 (Em7) | 0 E2 (6), 7 E2 (2, velocity 76), 10 E2 (3, velocity 96), 14 G2 (2, velocity 84) |
| 3 (Am7) | 0 A2 (6), 7 A2 (2, velocity 76), 10 A2 (4, velocity 96) |
| 4 (G7) | 0 G2 (6), 7 G2 (2, velocity 76), 10 G2 (3, velocity 96), 14 E2 (2, velocity 84) |

The pickups lead by step: G2 up to the A of bar 3; E2 down to the D of the verse that follows.

**d. The bridge's tune**, on the studio keyboard (LEAD, Soft lead), over Fmaj7 | Em7 | Am7 | G7, in the loop tune's range (G4 to E5):

| Bar (chord) | Notes |
|---|---|
| 1 (Fmaj7) | 4 A4 (2), 6 C5 (2), 8 E5 (6) |
| 2 (Em7) | 4 D5 (2), 6 B4 (2), 8 G4 (4) |
| 3 (Am7) | 2 C5 (2), 4 E5 (4), 10 D5 (2), 12 C5 (4) |
| 4 (G7) | 4 B4 (4), 8 D5 (6) |

A climb up the Fmaj7 answered by a fall down the Em7, then the same idea on Am7 and an open end on G7's fifth, which leaves the bridge hanging until the verse's Dm9 resolves it.

## Why this structure

The shipped starter is a fine loop with one weakness for a song: it is ii V I vi round and round, and nothing in it ever leaves. The bridge on IV iii vi V (the "two cups" move) never lands on I and ends on V, so the verse's Dm9 coming back after it feels like coming home; with the hats out for its first half it is a second room of the same flat. Lo-fi's length (just under three minutes) and its moves (a muffled intro, the tape's warp and drag, layers leaving at the end) are the genre's own (`../../knowledge.md`); the tune plays only every other eight bars of the verses.

## What the game lacks for it

- The song has no progression of its own, so its loop's chords have to be typed in before a section can have others (step 0); every part in it is by hand, so the bridge's bass and tune are written again rather than following.
- The tape's knobs (wow, crackle) are the master's: whether a section can move them depends on package A. LOWS stands in.
- Both in `../../walls.md`, under iteration 7.

## As pressed (package F, 2026-11-28)

**56 bars, 2:52**: INTRO 4, VERSE 8, CHORUS 8, BRIDGE 8, CHORUS 8, BREAK 4, BRIDGE 8, OUTRO 8. 236 presses in 38 seconds (`full_session.py`): Lo-fi starter from the song list, PLAY on the laptop (the studio's own, stopped), SUNDAY MORNING (Q) on the loop first (step 0: the loop's own chords, so every copy has them), the six sections as copies of the untouched loop, AGAIN and `]` for the repeats, the mutes and lanes, then the bridge: TWO CUPS (W) on its chords page, the Chord Bar's red button and LUSH, HOLD and a slow swipe (its part follows the bridge's chords), the Lug's and the Crank's red buttons (the bridge's bass and tune, and only the bridge's, go), the bass and the tune on the keyboard, and the bridge's hats muted in its first half.

What changed from the plan, and why:

- **The break's warp is LOWS**, in over three bars and out over the fourth, with the echo thrown on its last beat: neither the tape's wow nor SLOW can be pressed into a section. LOWS goes to 0.8 when it comes in (the page's value), so the warp is a deep dip rather than the plan's 0.4: a filter falling and rising more than a record warping.
- **The outro's wind-down is LOWS coming in** over its last four bars, without SLOW.
- **Velocities** of the bridge's tune are the loop tune's (84 to 92, not the plan's 100), and its bass's downbeats 104 like the loop's, so the bridge sits in the same mix.
- Names: VERSE + TUNE is CHORUS (see Late train).

Rendered whole: to the ear -27.1 dBA, peak 0.76 (the shipped loop -27.1). The sections' means are all within a dB (-16) but the break (-19) and the outro (-17); the bridge is the brightest to the ear (the rolled ninths have five voices and a root). The spectrogram shows the intro opening, the break's V and the outro closing.

**My verdict**: good. The bridge on IV iii vi V with its own tune is what the starter needed, and coming back to Dm9 after G7 feels like home. The Chord Bar's held ninths are a different texture from the loop's hand-played keys, which helps the bridge stand apart; whether the user hears that as a change of colour or as another player is the question.
