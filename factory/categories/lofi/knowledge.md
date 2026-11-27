# Lo-fi hip hop: how to make it with this game

**Maturity: 1 kept song** (Late train, kept by the user 2026-11-27: "All songs great love them"; its full version and three more full songs wait for a verdict). Last changed 2026-11-28, by iteration 7's package F (pressing full songs, at the end of the section on song structure); before that F0 (the section on song structure) and the factory's validation run. The user gave no notes yet: what they liked in particular is not known.

Read this first, then `walls.md` (what the game cannot do yet, so you do not lose an hour on it) and the song folders (what was pressed, and what came of it).

## What it is

Slow, swung, dusty instrumental hip hop made for listening while doing something else: a loop of jazzy chords over a beat that leans back, with a short tune and a lot of air. It comes from the beat makers who sampled jazz and soul records on MPCs and SP-404s (J Dilla's loose drums, Nujabes's jazz chords and flutes, Madlib's dust) and became, by the late 2010s, the "beats to study to" streams. Nobody in it is in a hurry. The loop is the song: it can play for an hour and the ear never asks for a chorus.

What makes a listener say "lo-fi" before anything else, in order:

1. **The drums lean back.** A soft kick, a snare or rim that lands a little late, hats swung hard, the whole beat sitting behind the grid. Never a hard, bright crack: that is boom bap.
2. **Jazz chords on a worn piano or Rhodes**: sevenths and ninths, played as one or two hits a bar or rolled, never a pad that stands still.
3. **Everything is darkened and worn**: a low-pass on the whole mix (the top end stops around 6 to 8 kHz), tape wobble, vinyl crackle and hiss under it.
4. **A tune that says one thing**: a few notes on a flute, a vibraphone, a guitar, a kalimba or a voice, with long gaps, answering itself every two bars.
5. **A round bass that stays out of the way**: roots, a walk, the odd slide, warm and with no bite.

## The formula

**Tempo**: 70 to 90 BPM, most around 75 to 85. Slower is sleepier.

**Swing**: heavy, on the sixteenths. On an MPC that is 56 to 62 %; most lo-fi sits at 57 to 60. In this engine a song's `swing` of 1 is a full triplet (the odd sixteenth a third of a step late), so MPC S % is `6 * S / 100 - 3`: 54 % is 0.24, 56 % 0.36, 57 % 0.42, 58 % 0.48, 60 % 0.6, 62 % 0.72. The hats are often swung harder than the kick and snare (Attack Magazine's 90s loop: kick and snare on MPC 8ths 57, hats on 16ths far more); in the engine that is the hat's own `swing` on top of the song's.

**The feel that makes it lo-fi rather than quantised hip hop**: parts that disagree a little about where the beat is. The snare (or rim) late by 5 to 10 hundredths of a step; the kick's pushes early; the hats swung harder than both. Dilla's records are the extreme of this ("drunk" drums); most lo-fi uses a little.

**Drums** (16 steps a bar, one is step 0, two is 4, three is 8, four is 12):

- Kick: on the one, and two or three more hits that talk: the "a" of two (step 7) leaning into three, the "and" of three (10), sometimes a soft one before the one (15) or on the "e" (1 or 3). Never four on the floor. Bar 2 answers bar 1 with a different push.
- Snare or rim: two and four (4 and 12), soft (velocity 85 to 100 here), late. Ghost notes (velocity 25 to 45) around it: before the backbeat (3, 11), after it (7, 15), never many.
- Closed hat: eighths with the offbeats leaning (the "and"s louder than the beats: that is the nod), or sixteenths soft between. An open hat once in two or four bars, on the last "and" (14), shut by the next closed hat.
- Percussion: a shaker on the offbeats or rolling soft sixteenths, a rim click, sometimes nothing.
- A fill is rare: a pickup into the top of the loop at the end of bar 4 (a ghost drag, a tom, a kick doubled) is enough.
- Kits: soft and dark. A kick with round low end and little click, a snare with more body than crack, or a brush. Hats with their top cut.

**Bass**: round, warm, sub-ish (a sine with a little warmth, an upright, a soft electric). Plays the root on the one, holds, and walks or slides into the next chord; quarter-note walking lines under jazz chords are common. Sits under the kick, not with it: the kick is the attack, the bass the body. Register: roots from about E1 to A2 (41 to 110 Hz).

**Chords**: one or two a bar, four-bar loops, in major keys or dorian/minor. Always sevenths or richer (maj7, m7, 9, m9, 13, maj9); the root in the bass and the hands rootless or close voiced around middle C, moving as little as possible. Typical moves:

- ii V I vi (Dm7 G7 Cmaj7 Am7): the jazz turnaround, the safest.
- IV V iii vi (Fmaj7 G7 Em7 Am7): the "royal road" of Japanese pop and city pop, everywhere in lo-fi; it never lands on I, so it floats.
- IV iii vi V, I vi ii V, iii vi ii V (circles of fifths).
- In minor: i iv VII III (Am7 Dm7 G7 Cmaj7), i VI iv v.
- Borrowed and altered chords are the spice (iv minor in a major key, a dominant III7 leading to vi, a tritone sub). This game's progressions cannot hold them yet (see `walls.md`).

**Comping rhythm**: a chord on the one held through the bar, or the one and the "and" of two (a push), or rolled from the bottom up like a lazy pianist. Slightly late, slightly uneven velocities.

**Melody**: one short idea, two bars long, played twice with the end changed (call, then answer). Chord tones on the strong beats, the major pentatonic between, rests of a beat or more. Range about an octave around C5 for a flute or vibes. Long notes and space; never an arpeggio running all through (that is the chords' job).

**Sounds**: Rhodes, felt or upright piano, Wurlitzer; flute, vibraphone, kalimba, nylon guitar, a voice "ooh"; a soft round bass; dusty drums. Nothing bright, nothing wide and shiny.

**Production**: the master low-passed (6 to 8 kHz), tape wobble (wow and flutter), a little drive, vinyl crackle and hiss, a room reverb on the keys and the snare, the bass and the keys ducking a little under the kick (a gentle sidechain pump). Mono-ish low end, the hats and keys panned a little apart.

**Structure**: a four-bar loop (sometimes eight), repeated. A track varies it by taking things out and putting them back (drums out for the first bars, the tune only every other time round); a loop that plays for ever is the loop itself, so it has to have its own small variation inside its four bars (bar 4 different from bar 2).

## Levels that sound right in this engine

From the shipped `songs/lofi.json` rendered for eight bars (`tools/render.sh`): mix -27.1 dBA to the ear, peak 0.67; kick -35.7 dBA, snare -36.0, hat -42.6, bass -35.6, keys -30.7, lead -32.3. Energy: 87 % under 250 Hz, under 1 % above 1 kHz (it is dark, as lo-fi is, but the hats are the only thing up there). Package H's lo-fi loop (`auditions/2026-11-27-studio-loops/`) came out within 1.5 dB of that on every part.

## How to make it with this game

From the first song (`songs/late-train/`: its `notes.md` has every round, its `session.py` every press). Two lo-fi loops exist so far: package H's (`auditions/2026-11-27-studio-loops/`, the easy instruments alone) and Late train (the easy instruments, then the drum machine and the keyboard to make each part one's own).

**The order that works**: the beat first (the pot, then the drum machine), the chords on the laptop, the bass on the Lug, the chords' rhythm on the Chord Bar, the tune and the mix on the studio keyboard, PLAY last. Press everything while the song is stopped: the drum machine's and the keyboard's pads then stay on the bar you hold, and nothing lands mid-bar.

**Chords** (the studio laptop): its five lo-fi presets are the textbook moves (Q Sunday morning ii V I vi, W Two cups IV iii vi V, E Late train IV V iii vi, R Coffee rings I vi ii V, T Night bus i iv VII III). A preset keeps the song's root, so KEY + and - set the key afterwards. Pick the key for the bass: the Lug puts the key's own note between G1 and F#2 and the other roots above it, so in B flat, A, G the roots sit low and warm, and in E, F, F# they sit high (package H had to press OCTAVE down in F). B flat major put the roots at Eb2 F2 D2 G2.

**Drums**: the Bop Pot's LO-FI style gives the Dusty kit, 84 BPM and a 0.45 swing (MPC 57.5 %) with its first groove; BUSY 2 (Lean back) and 3 (Ghost notes) are the lo-fi heads. FEEL LAZY puts the snare a tenth of a step late. Then, on the drum machine:
- LENGTH and bar 4 turns the pot's two bars into four (bars 3 and 4 copied); then change bar 4 alone (a sure ghost snare on its last sixteenth, an open hat on its last "and" with the closed hat after it taken off).
- GHOST (sticky) for soft hits; the wheel over a pad is 8 velocity a notch.
- **The swing only moves odd sixteenths**: a hat's own SWING does nothing to hats on eighths. Put ghost hats on the "a"s (steps 7 and 15) and swing them harder than the song (+0.12 on the hat): that is the lazy shuffle.
- Sounds that sat right: Dusty kick (the Tape kit's kick is too soft at the top of its level), Soft hat, the Tape kit's Brushed snare at level 1.0, the pot's shaker on the offbeats at 0.5.

**Bass** (the Lug): WALK is a jazz walking line (root, octave, fifth, a half step into the next chord) and is right for lo-fi at 70 to 80 BPM; BOUNCE is the other lo-fi choice (H). Put an upright on it from the studio keyboard (BASS, SOUND > eight times from the Lug's own sound: Thumb upright), then LEVEL. Do not take the walk an octave down: below Bb1 the line turns into sub and is no longer heard.

**Chords' rhythm** (the Chord Bar): LUSH (ninths) or WARM (sevenths); LAZY TWO (the one and a push on the and of two) or HOLD; a slow swipe along the STRUM strip rolls each chord (0.9 s gave the widest roll, half a step across). Then the sound on the studio keyboard (KEYS, SOUND >): Felt piano, Suitcase Rhodes, Wurly are the lo-fi keys the Chord Bar's own six sounds lack.

**The tune** (the studio keyboard, LEAD, writing by steps): choose a step pad, play a key. The LEAD's lowest key is C3, so `key:N` is MIDI 48 + N. Traps: the LENGTH and VELOCITY knobs change the notes on the chosen step as well as the next ones, so turn them only with an empty step chosen; a BAR button moves the chosen step to the same step of that bar; tapping the chosen step's pad lets go of it. C and V change the velocity ten at a time. Flute, with breath suits; so would Late vibes, Kalimba or Breathy flute.

**The mix** (the studio keyboard's first page of knobs: LEVEL, PAN, DUCK, VEL>AMP, MUTE, ECHO, REVERB; the drum machine's second page the same): aim at the shipped song's balance (below). A notch of the wheel is 2 % of a knob's travel (0.02 of a level, 0.04 of a pan). Pan the hats and the keys apart: everything starts in the middle.

**What the studio cannot do**: the master (tape, crackle, the low-pass) that makes it sound lo-fi; see `walls.md`. The listening page's A take of each song borrows the shipped lo-fi song's master to show it.

**Checking it without ears**: `tools/render.sh --song SONG --bars 8` and compare each part's "ear dBA" with the shipped song's; audition a change offline first (`--set keys.level=0.4`, `--patch bass=patches/synth/thumb-upright.json`) and only then press it.

## Song structure: from a loop to a song

Added by iteration 7's package F0 (2026-11-27), when songs got sections (`docs/specs/11-song-structure.md`). The genre's habits in our own words, then what the game can do of them. Nobody has heard a full lo-fi song made this way yet: the plans are in `songs/*/structure.md`.

### How long, and how it is cut up

- **1:30 to 3:00**, most beats around 2:00 to 2:30: the playlist is the long form, and the next beat is the change. Past 3:30 is rare. At 70 to 90 BPM a bar is 2.7 to 3.4 s, so a 2:30 beat is 44 to 56 bars.
- The loop is four bars and the sections are eight (an intro, a break or an outro two or four). Everything lands on the bar line of an eight.
- **The energy is nearly flat.** No build, no drop: the music moves by taking things away and putting them back, and the ear notices the drums coming back more than anything coming in. A beat that changes nothing for two minutes is fine; one that changes everything every eight bars is not lo-fi.

### The sections

| Section | Bars | What it is |
|---|---|---|
| INTRO | 2 to 8 | The chords alone (or the sample, a voice, the crackle), muffled as if heard from the next room or thinned like a telephone; the beat drops in on the one as the filter opens. Or the beat alone, muffled, the chords on top. A record's needle drop: hiss and crackle alone for a bar or two. |
| VERSE (A) | 8 | The loop without the tune, or all of it. |
| VERSE with the tune | 8 | The melody's call and answer. The tune plays every other eight bars, so it is waited for. |
| B | 8 | One change of colour: a second progression (to the IV, the ii, or the relative minor; one that lands on I if the loop never does), or the tune on another note or instrument, or the hats turned into a ride. One or two things change, not five. |
| BREAK | 2 to 4 | The drums out (or all but the kick), the chords and the bass alone, the filter dipping; a tape drag (a slowdown and back) into the next one; the beat crashing back on the one. The cheapest break is a beat of silence before the one. |
| OUTRO | 2 to 8 | The drums drop out a layer at a time and the chords ring; or the tape winds down (a slowdown to a stop), or the filter closes; sometimes the loop is just cut on the one. |

### Shapes that work

| Shape | Bars | At 80 BPM |
|---|---|---|
| The loop with drop-outs (mutes and effects only): INTRO 4, VERSE 8, VERSE+TUNE 8, BREAK 4, VERSE+TUNE 8, THIN 8, OUTRO 8 | 48 | 2:24 |
| Two parts: INTRO 4, VERSE 8, VERSE+TUNE 8, B 8, BREAK 4, VERSE+TUNE 8, B 8, OUTRO 4 | 52 | 2:36 |
| With a bridge of its own: INTRO 4, VERSE 8, VERSE+TUNE 8, BRIDGE 8, VERSE+TUNE 8, BREAK 4, BRIDGE 8, OUTRO 8 | 56 | 2:48 |
| A beat-tape sketch: INTRO 2, VERSE+TUNE 8, VERSE 8, OUTRO 2 | 20 | 1:00 |

### What changes between sections, and how

- **Layers**: the bass a few bars after the chords; the drums on the one after the intro; the tune every other eight; the hats out for a B (a ride instead) or a break.
- **The filter**: the whole mix muffled for an intro, a break or an outro and opened on the one, or over the intro's bars. In the game: the laptop's LOWS swept (0 open, 1 down to 180 Hz), or the master FILTER; HIGHS for a thin, telephone intro.
- **The tape**: a drag into a section (the speed eased down and back over the last beat or two: SLOW); the tape winding down at the end (SLOW to the full over the last bar); the record warping in a break (the master's wow up and back); a needle drop (all muted: only the master's hiss and crackle).
- **Fills are rare**: a ghost drag, a kick doubled, an open hat into the one. The drums out for the last beat before a section does more than any fill.
- A **reverse cymbal** swelling into a section is common in the genre; the game has none.

### In the game (iteration 7)

- **Can**: all the layers, by mutes per track per bar; LOWS, HIGHS, FILTER and SLOW swept over bars and beats; the master's tape knobs (wow, crackle) moved per section, if the sections reach the master; each section its own chords, which the Lug, the Chord Bar and the Crank follow at once (one press of a named progression gives a B section everything but what was written by hand).
- **Cannot, or not yet**: chords outside the key for a B (wall 2); a tune or a bass written by hand following a section's new chords (they are written again for it); a beat of silence, if mutes are per bar and the changes cannot reach a track's level at a beat; a reverse cymbal; a voice. A STOP written at the end may hold the song's own clock still for ever (it stops the song's time): the plans end with SLOW instead.
- A section repeats the loop's four bars, so an eight-bar section plays the loop's bar 4 (its pickup, its open hat) at bars 4 and 8, as the loop always did. That suits lo-fi.

### From a loop: the one-press version

For the laptop's FROM A LOOP (mutes and effects only, no new notes), the first shape above, 48 bars (2:24 at 80, 2:32 at 76):

1. INTRO, 4: the keys alone; LOWS from 0.7 to 0 over the four bars.
2. VERSE, 8: everything but the lead.
3. VERSE + TUNE, 8: everything.
4. BREAK, 4: the drums and the bass muted; SLOW from 0 to 0.3 over the last two beats, back to 0 on the next one.
5. VERSE + TUNE, 8: everything.
6. THIN, 8: bars 1 to 4 the kick and the bass muted, HIGHS from 0.4 to 0 over them; bars 5 to 8 everything but the lead.
7. OUTRO, 8: bars 1 to 4 everything; 5 and 6 the drums muted; 7 and 8 the keys alone; LOWS from 0 to 0.9 over bars 5 to 8; SLOW from 0 to 0.6 over bar 8.

The lo-fi loop's plan (`../studio-loops/songs/lofi-loop/structure.md`) is exactly this, to compare the button against.

### Pressing a full song (package F, 2026-11-28)

Four lo-fi full songs were pressed on the ARRANGE page (Late train, Lo-fi starter full, the lo-fi loop and its tape take: `songs/*/structure.md`, "As pressed", and `full_session.py` in each; the runner is `auditions/2026-11-28-full-lofi-boombap-dub/`). What was learned, for any genre:

- **The order that works**: load the loop from the song list (the key left of 1); PLAY on the studio laptop (the shared song becomes the studio's own, and stops: everything after is pressed stopped, so the instruments edit the section chosen); a shipped song's chords first, on the loop (one press of a named progression, or typed), so every section has them; then **every section as COPY after COPY of the untouched loop**, named and sized as it goes (a copy takes its section's mutes and lanes: copy before muting); the repeats by AGAIN and `]` (linked: change one, both change); then each section's mutes and lanes; then the new material, section by section; mutes on a track that had no notes last (a track has a row only once it has notes).
- **New material in one section**: choose its block on the laptop, then the instrument. The Lug's red button takes the bass of that section only, the Crank's the lead, the Chord Bar's the keys: wipe first, then write (a new line on the keyboard) or press (the Chord Bar's colour and rhythm write a part that follows the section's chords). The Bop Pot's BUSY lands in that section only. A section's chords are the chords page, with its block chosen.
- **Lengths**: the wheel over the length readout is four bars a notch; 2 and 1 are 4 halved (`-`). Lo-fi wants 4 and 8 anyway.
- **Stand-ins for what the page cannot do** (`walls.md`, "Iteration 7, as pressed"): the tape drag is the echo thrown on the section's last beat; the wind-down is LOWS coming in over the outro's last bars with the beat gone; the warp is LOWS in over three bars and out over one (a deep dip); the needle drop is a bar with every track muted (the tape's own hiss, if the song has the tape).
- **Levels**: a full song of these lands within a dB of its loop to the ear (-27 to -28.6 dBA); an intro of the keys alone or behind LOWS measures 6 to 10 dB under the verse (as it should), a break 3 dB. A part that replaces another in one section is matched to it by render: the bridge's ride at the kit's 0.13 already sat where the hats sit (a ride is loud in 2 to 3 kHz); turned up as the plan guessed it was 11 dB over.
- **Shapes that came out well**: a bridge on a second named progression (ii V I vi under a loop that never lands home; IV iii vi V under one that does) with a new tune is a real second part for 30 to 40 presses; the beat dropping in on the verse after a muffled intro; a break of two bars of the record alone thrown into the echo. Flat energy, as the genre wants: sections differ by 1 dB except the intro, break and outro.
