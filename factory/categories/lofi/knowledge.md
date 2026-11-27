# Lo-fi hip hop: how to make it with this game

**Maturity: 0 kept songs.** Last changed 2026-11-27, by the genre agent of the factory's validation run (lo-fi, boom bap, dub). One song tried so far, `songs/late-train/`, waiting for the user. Builds on nothing; boom bap (`../boom-bap/`) is its harder, older cousin and shares most of its drums.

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
