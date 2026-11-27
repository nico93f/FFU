# Boom bap: how to make it with this game

**Maturity: 1 kept song** (Crate dust, kept by the user 2026-11-27: "All songs great love them"; its full version and Boom bap, full wait for a verdict). Last changed 2026-11-28, by iteration 7's package F (pressing full songs, at the end); before that F0 (a section on song structure) and the factory's validation run. The user gave no notes yet: what they liked in particular is not known.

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

## Song structure: from a loop to a song

Added by iteration 7's package F0 (2026-11-27), when songs got sections (`docs/specs/11-song-structure.md`). The genre's habits in our own words, then what the game can do of them. The plans are in `songs/*/structure.md`; nobody has heard one made.

### How long, and what it is built for

- **A rap song is 3:00 to 4:00; an instrumental beat 2:00 to 3:00**; a beat on a beat tape a minute or two. At 85 to 95 BPM a bar is 2.5 to 2.8 s: sixteen bars is about 42 s.
- The beat is built for a voice, so its units are the rapper's: **the 16-bar verse** (the four-bar loop four times round) and **the 8-bar hook**. Intros are 4 or 8 bars, outros 4 to 8.
- The beat barely changes inside a verse; that is the point (the voice is the change). What it does is **drop out**.

### The sections

| Section | Bars | What it is |
|---|---|---|
| INTRO | 4 or 8 | The loop alone before the drums, thinned (its low end taken out, as if the record were played through a small speaker) or muffled; or the drums alone and the loop on top; the full beat drops on the one. |
| VERSE | 16 | The beat itself, with room in the middle. The drop-outs mark its phrases: the drums cut for the last bar of the verse (the record alone), or the kick out for the eighth bar, or everything but the loop out for a beat. |
| HOOK | 8 | Something added or swapped: a second sample (a horn stab, a vibraphone or vocal phrase, a scratch), the kick pattern flipped, another bar of the record (new chords), the bass changing or dropping out. |
| BREAK / BRIDGE | 4 to 8 | Rare: the drums alone for a few bars (the break the beat was built on), or the record alone, or a third loop for a bridge. |
| OUTRO | 4 to 8 | The loop runs on with the drums gone, or thins as it fades, or the beat is cut on the one. |

### Shapes that work

| Shape | Bars | At 90 BPM |
|---|---|---|
| A song for a rapper: INTRO 8, VERSE 16, HOOK 8, VERSE 16, HOOK 8, VERSE 16, HOOK 8, OUTRO 8 | 88 | 3:55 |
| An instrumental: INTRO 4, VERSE 16, HOOK 8, VERSE 16, HOOK 8, BREAK 8, HOOK 8, OUTRO 8 | 76 | 3:23 |
| With a bridge: INTRO 8, VERSE 16, HOOK 8, VERSE 16, HOOK 8, BRIDGE 8, HOOK 8, OUTRO 8 | 80 | 3:33 |
| A short beat: INTRO 4, VERSE 16, HOOK 8, VERSE 8, HOOK 8, OUTRO 4 | 48 | 2:08 |

### The moves

- **Drop-outs are the genre's move**: at the end of eight or sixteen bars the drums cut for a bar, or all but the loop for a beat, and the beat crashes back on the one. No builds, no risers, almost no crashes.
- **The filtered sample**: thin or muffled in the intro, full when the drums come in, thinning again in the outro.
- **The hook's flip**: the kick turns over, the hats open on every bar instead of every other, a second sample answers; or the record moves to its other bar (the VI and the v under a minor loop is the classic one).
- **Scratches** are the hook's other sound, and the game has none.

### In the game (iteration 7)

- **Can**: drop-outs by mutes per bar; a thin intro (HIGHS on the laptop for the whole mix, or the keys' own CUTOFF for the "sample" alone, if a section's changes reach a track's knobs); the hook's chords (the Chord Bar follows them at once); the hook's drums (a new pattern on the drum machine, or another BUSY on the pot); the second sample on the lead.
- **Cannot, or not yet**: scratches, a vocal hook, chopping the record (walls 1 and 8); a bass written by hand following a hook's new chords (wall 3: it is written again for the hook); the drums out for a single beat, if mutes are per bar.

### From a loop: the one-press version

For the laptop's FROM A LOOP (mutes and effects only), the short beat, 48 bars (2:08 at 90):

1. INTRO, 4: the keys alone, HIGHS at 0.6 all through, let go on the verse's one.
2. VERSE, 16: everything but the lead; bar 16 the drums and the bass muted (the record alone).
3. HOOK, 8: everything.
4. VERSE, 8: everything but the lead; bar 8 the drums and the bass muted.
5. HOOK, 8: everything.
6. OUTRO, 4: bars 1 and 2 everything, bars 3 and 4 the drums muted; HIGHS from 0 to 0.7 over the four bars.

### Pressing a full song (package F, 2026-11-28)

Crate dust and Boom bap, full were pressed on the ARRANGE page (`songs/*/structure.md`, "As pressed"); the order that works for any genre is in `../lofi/knowledge.md`, "Pressing a full song". For boom bap:

- **The verse is the loop four times round with two drop-outs**, and they are the genre: the kick and the bass out on bar 8, the record alone on bar 16 (a tap on bar 16's number mutes every track, a tap on the keys' cell lets the record play). They show in the spectrogram as the only gaps and read right.
- **The hook is one press of chords and the instruments that follow**: the Chord Bar's stabs follow the hook's chords by themselves; the vibes or a phrase on the lead are the "second sample"; the hat opening every bar (an open hat added in bars 1 and 3) lifts it. The bass is the cost: the Lug's red button and the hook's bass written on the kicks again (`walls.md`, as pressed 1).
- **The thin intro is the keys alone with HIGHS held ON** (dragged over the bars, tapped twice); the drop of the full beat after it is about 11 dB to the measure, and the biggest moment of the song. The outro thins the same way, HIGHS coming IN.
- **A bridge** (the record's other side: III ii v under a dorian vamp) with the Chord Bar's LAZY TWO, WARM and a new bass is the strongest new section a shipped boom bap loop can get for about 60 presses.
- Levels: the full songs land within half a dB of their loops (-27.5 dBA); the hook is the loudest section by a dB.
