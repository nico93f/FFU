# Boom bap: how to make it with this game

**Maturity: 0 kept songs.** Last changed 2026-11-27, by the genre agent of the factory's validation run (lo-fi, boom bap, dub). One song tried so far, `songs/crate-dust/`, waiting for the user. Lo-fi (`../lofi/`) is its softer, younger cousin: read that folder too, the drums and swing work the same way.

Read this first, then `walls.md` and the song folders.

## What it is

East coast hip hop of the late 80s and the 90s, made on samplers (the E-mu SP-1200, the Akai MPC 60 and 3000) out of chopped jazz, soul and funk records and hard sampled drums. Named after its two sounds: the **boom** of the kick and the **bap** of the snare. DJ Premier, Pete Rock, RZA, Large Professor, Buckwild; later Madlib and J Dilla took it looser and jazzier (that road leads to lo-fi). The beat is built to be rapped over: the drums are the loudest thing and the loop leaves room in the middle.

What makes a listener say "boom bap" before anything else, in order:

1. **A hard kick and a snare that cracks**, louder than everything else, mid-tempo, swung.
2. **A loop**: one or two bars of a record (piano, Rhodes, horns, strings, a vibraphone), minor or dorian, jazzy, repeated, chopped so it hits with the drums.
3. **Grit**: the sampler's 12-bit crunch, a dusty low end, the sample filtered so the bass can sit under it.
4. **A bass that hits with the kick**: short, deep notes on the kick's hits, the root of the loop.
5. Head-nod tempo and swing that pulls the hats.

## The formula

**Tempo**: 85 to 98 BPM; the heart of it 88 to 93.

**Swing**: on the sixteenths, MPC 54 to 58 % (in this engine `6 * S / 100 - 3`: 54 % is 0.24, 56 % 0.36, 57 % 0.42, 58 % 0.48). Kick and snare swung a little (Attack Magazine's 90s loop: MPC 3000 eighths at 57 %), the hats harder (sixteenths, far more). A snare (and a clap layered under it) a few milliseconds late.

**Drums** (16 steps a bar):

- Kick: the one; then "boom boom" around three: three and its "and" (8 and 10), or the "and" of two (6) leading in ("ba-BOOM"), or the "a" of three (11). Two bars that differ: bar 2 doubles or skips. Loud, punchy, a short low thump with a click, often two kicks layered.
- Snare: two and four (4 and 12), the loudest hit of the bar, a crack with body (often a snare and a clap layered, the clap a hair late). Ghost notes (velocity 30 to 50) before or after a backbeat (7, 9, 15), sparingly.
- Hats: eighths swung, the offbeats leaning or the downbeats leaning, or sixteenths with the "e" and "a" soft; an open hat on the "and" of four (14) at the end of every two or four bars. Often the hats are a sampled loop of a break, quieter than kick and snare.
- Percussion: a tambourine, a shaker, a bongo answering, a cowbell on the one of bar 2; little.
- Breaks underneath: the drums are often chopped from funk breaks, so they have the funk's ghost notes and the room's sound.
- Fills: rare; a drop-out (everything but the loop stops for a beat or a bar) is the move.

**The loop (the sample)**: one or two chords, a bar or two each, repeated: minor i7 to iv7, dorian i7 to IV7 (the dominant IV that makes dorian sound "soulful"), a minor ii V, a descending line, a chromatic or dissonant stab. Played by a jazz pianist or a soul band on the record, so the voicings are rich (minor ninths, elevenths, thirteenths) and in the middle register. The producer's chops hit **with** the drums: a stab on the one, another just before or after three, a phrase that ends before four. The low end of the sample is filtered away so the bass has room; its top is often dulled too.

**Bass**: either the sample's own low end, or a deep sine or upright playing the loop's root on the kick's hits, short (a sixteenth to an eighth), with a note or two moving to the next chord. It locks to the kick: where the kick hits, the bass hits.

**A second sample**: a horn stab, a vibraphone phrase, a vocal snippet, a scratch in the hook; once or twice in four bars, answering.

**Sounds**: kicks with knock and a short tail, snares with crack and a room, a clap layer; dusty Rhodes, piano, vibraphone, upright bass, muted horns, strings. No pads, nothing clean or wide.

**Production**: everything through the sampler's grit (12-bit, low sample rate, so the top is rolled off around 10 to 12 kHz and the lows are a little crunchy), the drums compressed hard and loud, the loop sidechained under the kick, tape or vinyl noise from the record, little reverb (a small room on the snare). Mono-ish: kick, snare and bass in the middle, the hats a little to one side.

**Structure**: a 4-bar loop under the verse (16 bars, four times round), the hook changes something (the drums drop, a second sample comes in, a scratch). A loop that plays for ever needs its own small change: bar 4 of the drums different (a kick doubled, an open hat, a ghost pickup).

## Levels that sound right in this engine

From the shipped `songs/boom-bap.json` rendered for eight bars: mix -27.8 dBA to the ear, peak 0.67; kick -37.9 dBA, snare -36.3, hat -45.3, bass -36.3, keys -30.5, lead -34.2. In boom bap the kick and snare should be **louder** than that against the keys: the drums lead (see the song's notes for what was aimed at).

## How to make it with this game

From the first song (`songs/crate-dust/`: its `notes.md` has every round, its `session.py` every press). Read `../lofi/knowledge.md` too: the drum machine, the studio keyboard's step writing and the mix work the same way, and its traps are listed there.

**The order that works**: the beat (the pot, then the drum machine), the chords on the laptop, the Chord Bar, then the bass and the second sample written on the studio keyboard, the mix, PLAY last; everything while stopped.

**Drums**: the Bop Pot's BOOM BAP style brings 90 BPM, a 0.32 swing and the Punchy kit; its BUSY 1 (boom, bap, boom-boom, bap), 2 (Neck snap) and 3 (Ghost in the crate) are the genre's heads. KIT one back with the wheel is the Break kit. FEEL LAZY puts the snare 0.07 of a step late. Then on the drum machine:
- SWING (the song's, top right) up 5 notches: 0.42, MPC 57 %.
- The kick that works is **Dusty kick at level 1.0** (it knocks: -32.6 dBA alone, its energy at 94 Hz); the Break kick is too short to be heard over the snare, and lengthening it only adds sub. The Break snare at 0.8 cracks. A clap under it at 0.16, on its own row (8 hits for four bars).
- Hats: the Closed hat is bright (82 % above 8 kHz). Its HIGH CUT at about 8 kHz (the fourth page of the hat's knobs, TONE; 18 notches down from the top) gives the sampler's dull top; then its LEVEL to the top.
- LENGTH and bar 4, then make bar 4 different (the kick moved to the "a" of three; a sure ghost snare pickup).
- **Trap**: whether the first page of knobs shows is shared by every voice, but past it each voice keeps its own page. Check the page title on the screen before turning a knob on another voice.

**Chords**: the laptop: SCALE (minor or dorian), KEY, then type the chords (1 1 4 5 is Am7 Am7 Dm7 Em7 in A minor). Two-chord vamps are the genre's own: i i iv iv, or dorian i i IV IV (the laptop's DISCO BALL preset is exactly that, though it is filed under house).

**The "sample"**: the Chord Bar on DUSTY (Dusty keys), WARM, LAZY TWO: a stab on the one and on the and of two, where the pot's boom bap kick is, and a gap at the end of the bar like a chopped loop. Keep HIGH / LOW in the middle: one lower puts the keys' root on the bass. Keys at about the snare's level to the ear, not over it.

**Bass**: written by hand on the studio keyboard (BASS; its lowest key is C0, so `key:N` is MIDI 12 + N), a note on every kick, short (2 steps; 4 or 5 on the one), the root and a neighbour or two. Round bass is the one whose notes are heard (others are mostly sub). It follows no chords once written.

**Second sample**: a few vibraphone notes (Motor vibes) answering in bars 2 and 4, on the LEAD.

**The balance that sounded right** (to the ear, dBA): kick -33, snare -34, keys -34, bass -36, vibes -36, hats -44, clap -42 (a layer).

**What the studio cannot do**: the sampler and its grit; see `walls.md`.
