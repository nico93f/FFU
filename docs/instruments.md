# Real instruments, easy inputs

How the instruments work together, the model talked through with the user on 2026-11-29 (their words are in `docs/vision.md`, under "Where the easy instruments get their chords", from "The conflict nobody has solved" on). It becomes iteration 15 once the open questions at the end are answered. The lead's first version ("one machine, two faces": every part with an easy face and a real face kept in agreement, a light FOLLOWS or BY HAND on every face) was replaced the same day by the user's simpler one, below.

## The idea

The real instruments hold the music: the tracks, the notes, the sounds, the cartridges. The easy machines are not instruments any more: they are ways to put notes into the real ones, like a MIDI controller or a MIDI generator in Ableton. Sit at an easy machine and it writes into a real instrument, over what was there. Open the real instrument and change anything. The two are then out of sync, and that does not matter: the easy machine can write over it again whenever you want.

The user: "the easy machines are just an interface to override whatever is in the synthesizers with notes ... All that goes to the real synthesizers, and then you can open them and change them ... And then now both machines are out of sync, but that doesn't matter because you can always use the easy machines again and override what the synthesizer is doing. It's just like a input interface ... So those are not longer really instruments, are just MIDI inputs for the real instruments, and real instruments are basically synthesizers and maybe a few more things."

## Agreed with the user (2026-11-29)

- The real instruments are the drum machine and synthesizers ("and maybe a few more things": the Tank). Several synthesizers; browsing presets and making sounds on them; dream hardware with big screens, knobs and pads ("we're not limited by real hardware limitations").
- Notes go into a synthesizer by a piano roll first, as in Ableton; playing live and recording stay.
- The easy machines (the Bop Pot, the Lug, the Chord Bar, the Crank; since iteration 16's package G the Mouth Choir) write notes into the real instruments and own nothing. Out of sync after a hand edit is fine; using the easy machine again writes over.
- The flow the user pictures: "using one of the easy machines to make the chord progression into an actual chord progression ... playing the notes at the right time, with the right steps, with the right lengths ... then going to the synthesizer and tweaking, like adding extra notes, adding octaves, and moving lengths ... Try to voice the chords ... just dragging and moving things on the piano roll."

## The real instruments

- **The drum machine.** Eight drums, steps, velocities, the kit and every voice's knobs. "Something that any player can pick up."
- **The synthesizer** (today's keyboard, grown). No fixed role: its sound makes it a bass, keys, a pad, a lead, a trumpet. Presets by family, quick to browse; every knob, on pages that read like a synth (since iteration 15's package D: the SOUNDS and SHAPE pages of the same big screen, a sound heard as the pointer passes over it and taken with a click, pictures that follow the knobs, a sound saved as the player's own); a piano roll (since iteration 15's package C: a touchscreen that rises out of it, worked as Ableton's is); the keys and step pads. One synthesizer is one track; as many as the studio holds.
- **The Tank** (designed on paper, `auditions/2026-11-27-instruments/`): the deep synth where a sound is made. Serum, beside the synthesizer's piano roll.

"Just with that they can make hundreds of songs."

## The easy inputs

| Easy machine | Writes into | What you play |
|---|---|---|
| Bop Pot | the drum machine | the blobs, BUSY, FEEL, STYLE, KIT |
| Lug | a synthesizer (a bass) | GROOVE, the SUB to GROWL knob, the pads |
| Chord Bar | a synthesizer (keys); and the song's chords | the chord buttons, COLOUR, RHYTHM, HIGH/LOW, the strum |
| Crank | a synthesizer (a lead or arp) | turning, SHAPE, RATE, RANGE |
| Mouth Choir | a synthesizer (a choir; SYNTH 4 at the start) | SING (HOLD, PULSE, STABS, CHOP), VOWEL, MOUTHS, SIZE, the chord buttons to try a chord |

The song's chords are what the easy machines write over: typed on the laptop, or played in on the Chord Bar with its REC (which since iteration 15's package B also writes that bar of SYNTH 2 in its rhythm: the progression played in as an actual chord part). OWN, an easy machine's chords of its own, went in package B.

**The fifth, the Mouth Choir** (iteration 16, package G, from the design the user loved: `auditions/2026-11-27-instruments/`): five alien heads that sing the song's chords into a synthesizer, five voices a chord (the root low, the chord as a seventh over it), in the choir's own sound (three, on the synthesizer's vowel filter: CHOIR, YA, GIANT). It writes as the others do (a SING pad, MOUTHS and SIZE write the whole track over; TAKE BACK), and it adds two things the others have not: VOWEL, a slider that is the synthesizer's cutoff on the vowel filter, turned as a hand turns that knob (so the synthesizer's REC records it); and chord buttons that only sing (to try a chord, nothing written), as the Chord Bar's do without REC. It sings what the synthesizer plays: notes voiced by hand there are what the heads sing. Its cable starts in SYNTH 4, the synthesizer the other four leave free.

## What changes from today, and what stays

- **Stays:** cartridges hold plain notes and the sound, and belong to the real instruments (in the studio only the synthesizers and the drum machine have a slot: that is right in this model). The stage has only keyboards and drum machines (right too).
- **Changes:** the easy machines stop owning a track or a part (`ChordPart` becomes a way of writing notes, not a part that stays alive): done in iteration 15's package B. Each has a plug (`GearPlug`) naming the real instrument it writes into, at the start its usual one (the Lug SYNTH 1, the Chord Bar SYNTH 2, the Crank SYNTH 3, the Bop Pot the drum machine), and since iteration 15's package E it is a real cable on the floor from a sign on the machine (INTO SYNTH 1) to a plug in a jack on the instrument (FROM LUG): grabbed out, carried and plugged into any synthesizer's jack (the Bop Pot's only the drum machine's), the machine writes there; out of every jack it writes nowhere and says so; a light runs down the cable each time it writes; every press that changes what it plays writes plain notes over that instrument's track at once, the Chord Bar's REC a bar of it, the Crank's REC (its synthesizer's own) a beat at a time; the Lug's pads record with the synthesizer's REC. OWN is gone; the CHORD PROGRESSION part shows the song's chords. A song file's old `"part"` is read as the notes it wrote. The studio's keyboard, which switched between three tracks, is three synthesizers on a track each since iteration 15's package A, and their red button, LENGTH and REC act on that track alone. More synthesizers are more tracks: the studio's engine has twelve synth tracks, of which it hears six as it is (the first and third sets', the right side of the stage's). Since iteration 15's package D2 the studio has four, SYNTH 4 on `keys_3` (the track the stage's second keyboard of the side heard plays), and the laptop, FROM A LOOP, the guided recipes and the god mode panel take a song's tracks from one list (`SongTracks`), so a fifth or a sixth (`bass_3`, `lead_3`) is a line in the studio's line-up (`StudioSynths.lineup`); any easy machine can be plugged into any of them.
- **Lost, knowingly (since package B):** a chord changed on the laptop no longer moves the bass, the keys and the arp: their notes stay, and the face of the easy machine that wrote them says it wrote over old chords (OLD CHORDS, and WRITTEN OVER OLD CHORDS on its CHORD PROGRESSION part) until it is used again.

## Everyday moments

1. **The user's flow.** The Chord Bar writes the progression as a real chord part into a synthesizer. At its piano roll: a ninth added, the top note doubled an octave up, the last chord held longer, voicings dragged. The Lug's bass written into a second synthesizer, two notes moved by hand. All of it the synthesizers' notes, as in Ableton.
2. **Zero theory.** The Bop Pot on HOUSE, BUSY 2, into the drum machine; four chords on the Chord Bar; the Lug on OFFBEAT; the Crank turned with REC. A loop without opening a synthesizer.
3. **Writing over.** Bored of the bass edited by hand: the Lug on WALK, and the synthesizer's bass is the Lug's again.
4. **A producer.** The drum machine and three synthesizers (a reese, a Rhodes, a brass stab), everything in the piano roll, no easy machine touched.
5. **A drummer.** The Bop Pot on BREAKS, BUSY 3, then ghost snares added on the drum machine.
6. **The run.** A synthesizer's part written to a cartridge, carried to the stage, slammed in.
7. **A breakdown.** On ARRANGE a BREAK with new chords: sit at the easy machines again for that section, or rewrite it in the piano roll.

## The composition loop: loops on the instruments, sections on the laptop

The user (2026-11-29, thinking aloud): "the instruments are like a groovebox. So you have up to 4 bars, for example, or maybe more, maybe 8 ... you make 1 bar of drums or 2 bar of drums and then 4 bars of chords and then leads and so on. So basically you make a loop like a groovebox. And then in your Ableton type DAW, You can make a section with it through arrangement of that loop. So you can leave only the drums for a few bars, then bring the bass, then make some automation to make effects or knobs move ... And then you can create a new section. You can reuse some elements of the previous loop or the previous section or not ... through a few loops and a few arrangement of those loops into sections, you have a song. And that's basically the composition loop."

**Grounded: the song is already built this way.** Iteration 7 made a song a list of sections, and a section is exactly "a loop and how it plays out": a pattern per track (its loop, each track with its own length), its chords, mutes per track per bar (the drums alone, then the bass comes in), and changes over time (automation). The ARRANGE page on the studio's laptop makes sections (NEW for an empty one, COPY to reuse the last), plays one again (AGAIN), lengthens, names and orders them; FROM A LOOP makes a whole song from one loop. So the composition loop needs no new foundation. What stands between it and the feel the user describes:

- **Only five effects can be automated, all on the whole mix.** Iteration 14's package B (any knob as a lane) is the answer.
- **A pattern was 1 to 4 bars.** Up to 8 since iteration 15's package A, each track its own (a bar of drums, eight of chords); the engine needed only its pattern made longer. A progression is still up to four chords, going round under a longer loop.
- **Which loop am I editing?** At an instrument nothing said which section's loop the presses go into (while stopped, the instruments edit the section chosen on ARRANGE; while playing, the one heard). Since package A every real instrument's screen names the section it writes into.
- **Reuse is all or nothing.** COPY takes every track of the last section; there is no "the verse's drums, new chords". Proposed: a per-track "take from" on ARRANGE (this track's loop copied from another section).
- **The user has never used ARRANGE** on a loop of their own: the first real test is theirs.

**Push back: copies or shared loops.** Grooveboxes share patterns (change the drums once and every section that uses them changes); Ableton's arrangement copies clips (change one, the others stay). Today's sections are copies. The lead's view: keep copies, the simpler rule, with "take from" for reuse; shared patterns are powerful but a beginner changes the chorus and wonders why the verse moved. Question 5.

**Where the stage fits.** The stage's two sides (one heard, the other built, switched on a bar line) are the same loop played live instead of written: a cartridge is one instrument's loop, slammed into a side. The studio's DAW writes a song; the stage performs one. Nothing in this changes the stage.

## Open questions for the user

**Answered on 2026-11-29**, the user taking the lead's picks for 1, 2, 3 and 6 ("yes" to each): (1) the notes stay when the chords change, and the easy machine is pressed again; (2) an easy machine sets the synthesizer's sound as well as its notes, and a tweak on the synthesizer afterwards is out of sync like the notes; (3) a real cable, plugged from the easy machine into any synthesizer, each easy machine plugged into its usual one at the start; (6) loops up to 8 bars, each track its own length. On 4 the user pushed back ("feel it breaks the general rule of use it as midi input to override everything and then tweak it in the real instrument, why you think this should be different?"); the lead's answer, that the pot writes over what it is pointed at (every drum, or the held blob's), as the Lug writes the bass and leaves the keys, was taken with a condition: "we need better UX for the Bop Pot to make very easy to understand what's doing, in fact we need a redesign in all easy instrument probably to make them feel more like a midi interface plugged to the real instrument just sending notes to it". On 5, both: "let's have shared too, feel we need to support both with a really nice UX". The plan that came of it, with a kickoff tutorial at the end, is `docs/specs/19-real-instruments-easy-inputs.md`.

1. **When the chords change after an easy machine wrote:** do its notes stay (you press it again), or rewrite themselves as long as nobody has edited them in the synthesizer?
2. **Sound:** does an easy machine also set the synthesizer's sound (the Lug's SUB to GROWL knob turning its knobs, the Chord Bar's six sounds), or only send notes?
3. **Which synthesizer it writes into:** fixed pairs (the Lug always into the bass), or chosen, maybe by a real cable plugged from the easy machine into any synthesizer, like a MIDI cable?
4. **Drums:** does the Bop Pot write over one drum at a time (BUSY on the snare blob rewrites the snare, extra kicks stay), or all eight?
5. **Copies or shared loops:** when the chorus's drums change, do the verse's change too (shared, as on a groovebox) or stay (copies, as in Ableton's arrangement, and as today)? The lead's recommendation: copies, with a per-track "take from".
6. **Loop length:** up to 8 bars, each track its own (the lead's proposal), or more?

## How it could be built (a sketch for iteration 15)

Small packages, one after another; each ends with something to try.

1. **Easy machines write notes.** The Bop Pot, the Lug, the Chord Bar and the Crank write plain notes into their real instrument, over what is there (per the answers to 1, 2 and 4); OWN goes; the red button, LENGTH and REC on one track.
2. **The piano roll.** The synthesizer's bars on a big screen: notes drawn, moved, lengthened, velocities, chords stacked; a four-bar loop made as in Ableton.
3. **The synthesizer.** Presets by family and quick to browse, knob pages that read like a synth, one synthesizer a track and more of them in the studio.
4. **The cable,** if question 3 says so: an easy machine plugged into the synthesizer it writes into. (Built: iteration 15's package E.)
5. **A recipe** that uses the easy machines first and the piano roll after.

Then the sound itself (the engine's filters, LFOs and drive, and the Tank) as iteration 16.

## Facts it stands on (2026-11-29)

From a read of the code: the studio's seven instruments and the tracks they write (`src/studio/studio.gd`), `ChordPart` (`src/music/chord_part.gd`: roles of the chord, per section; what turns it plain in `src/music/music.gd`), cartridges (`src/music/cartridge.gd`, `src/music/cartridge_slot.gd`, the part rule in `src/gear/gear_slot.gd`), the stage's twelve instruments (`src/main.gd`). The engine has four sets of eleven tracks (eight drums and three synths each): the studio's song uses the first.
