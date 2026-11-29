# Iteration 15: real instruments, easy inputs

Written 2026-11-29 from a long talk with the user, away from the desk (their words in full in `docs/vision.md`, under "Where the easy instruments get their chords", from "The conflict nobody has solved" on; the model in `docs/instruments.md`, which every package reads first). Run unattended, one package at a time, after iteration 14's packages A to C (`docs/specs/18-from-a-loop-to-a-song.md`).

## The goal

The studio's instruments stop fighting. The real instruments (the drum machine and synthesizers, later the Tank) hold the music: the tracks, the notes, the sounds, the cartridges. The easy machines (the Bop Pot, the Lug, the Chord Bar, the Crank) become inputs plugged into them, writing notes over what is there, like a MIDI controller. A loop is made on the instruments like a groovebox; a song is made of sections arranged on the studio's laptop like a DAW. The iteration ends with the game's first tutorial: the simplest effective house song, made through the whole of that loop.

## What the user said

- The conflict: "the instruments as they are pretty much a shit show. The kind of real instrument like the drum machine and the keyboards are great because you can do anything like a real musician. And I still like the idea of having easy instruments, but ... We have the conflict between handmade chords and leads and the ones that follow the progression."
- The model: "the easy machines are just an interface to override whatever is in the synthesizers with notes, so you can make a chord progression, sit at the easy machines and make the bass lines, chords, leads, etc. All that goes to the real synthesizers, and then you can open them and change them, change the chord voicings, for example, or change the drum patterns a bit, add extra kicks, whatever. And then now both machines are out of sync, but that doesn't matter because you can always use the easy machines again and override what the synthesizer is doing ... So those are not longer really instruments, are just MIDI inputs for the real instruments, and real instruments are basically synthesizers and maybe a few more things."
- The real side: "a real producer could use just like the drum machine, one keyboard or multiple keyboards, and maybe one or two more instruments like the wavetable ... and just with that they can make hundreds of songs. If we make those to feel like real instruments, like real keyboards, like synthesizers with a bunch of presets and ways to make sounds, so you can make a bass, you can make keys, you can make trumpets, whatever, like a real producer just using Serum and the Ableton piano roll". "We're not limited by real hardware limitations, so we can make crazy big screens and knobs and pads and everything, and make the dream instruments of every producer."
- The piano roll: "we need a way to input things there, not just playing live or record. We need something like a piano roll ... someone that use Ableton will find very easy to make like a 4-bar loop with a lead or chords or bass ... playing live and recording is also a great feature, don't get me wrong, but that's not how producers usually input what they want from that sound."
- The flow: "using one of the easy machines to make the chord progression into an actual chord progression ... playing the notes at the right time, with the right steps, with the right lengths ... then going to the synthesizer and tweaking, like adding extra notes, adding octaves, and moving lengths ... Try to voice the chords ... just dragging and moving things on the piano roll."
- The composition loop: "you make a loop like a groovebox. And then in your Ableton type DAW, You can make a section with it through arrangement of that loop. So you can leave only the drums for a few bars, then bring the bass, then make some automation ... And then you can create a new section. You can reuse some elements of the previous loop or the previous section or not ... through a few loops and a few arrangement of those loops into sections, you have a song."
- The easy machines' faces: "we need better UX for the Bop Pot to make very easy to understand what's doing, in fact we need a redesign in all easy instrument probably to make them feel more like a midi interface plugged to the real instrument just sending notes to it".
- Reuse between sections: "let's have shared too, feel we need to support both with a really nice UX".
- The end: "a tutorial using all the composition loop building a simple house song. It would be the game kickoff tutorial. The simplest effective house song. Later we can build more complex tutorial for more complex songs."

## Decided with the user (2026-11-29)

1. The real instruments are the drum machine and synthesizers (the Tank later, iteration 16). A synthesizer has no fixed role: its sound makes it a bass, keys or a lead. One synthesizer is one track; the studio can hold several.
2. Notes go into a synthesizer by a piano roll first; playing live and recording stay.
3. An easy machine writes plain notes into the real instrument it is plugged into, over what is there, and owns nothing (no track, no part that stays alive, no cartridge). After a hand edit on the real instrument the two are out of sync, and that is fine.
4. When the song's chords change after an easy machine wrote, its notes stay; the easy machine is used again to write over the new chords.
5. An easy machine sets the synthesizer's sound as well as its notes (the Lug's SUB to GROWL knob turns the synthesizer's knobs). A tweak on the synthesizer afterwards is out of sync, like notes.
6. A real cable goes from an easy machine into the synthesizer (or drum machine) it writes into, and can be plugged into any of them; each starts plugged into its usual one.
7. The Bop Pot writes over what it is pointed at: all eight drums, or one blob's drums while that blob is held. Its face must make that plain.
8. The easy machines are redesigned to look and feel like inputs plugged into a real instrument, sending it notes.
9. The song's chords are what the easy machines write over: typed on the laptop, or played in on the Chord Bar with its REC. OWN (an easy machine's own chords) goes.
10. Loops up to 8 bars, each track its own length.
11. Sections can copy a track's loop or share it, both, with a UX that makes plain which is which.
12. Cartridges go only into the real instruments, never the easy machines: a cartridge holds the notes and every knob (the sound, its preset), plugged in it is exactly what was saved, and an empty one saves anything (all as today). The user: "you can plug one, tweak it, put an empty one and save it and have a new one ... if you save a lead in a chord progression, it will be that chord progression always ... Maybe later we can add something to easily transpose that to a different key. But in the meantime, I think it's a good restriction." Since a synthesizer has no fixed role, any synth cartridge goes into any synthesizer (the lead's decision; the label bass, keys or lead stays for the shelf). A poured cartridge is still moved whole to the song's key, as today (its chords stay its own): the user, "Okay, keep it for now. We will retake this conversation later when the song making process is fun enough."

## Rules

- Physical first: every control a real part pressed with the pointer and the fingers; the cable a real thing.
- The notes in a real instrument are the truth; nothing rewrites them behind the player's back.
- A song's automation is sound only; the world reacts to effects pressed live (iteration 14's rule).
- Every package keeps the songs already made playing as they do (the factory's songs, the shipped ones, the user's cartridges): songs whose tracks carry a following part (`"part"` in 25 factory files) play as their notes.
- The guided recipes keep passing, rewritten where a step's instrument changed.
- In-game text is plain; the user writes the voice.
- Every package ends with a clip the user watches on their phone (`tools/clip.sh`), and MP3s where sound changed.

## Packages

In this order, one at a time.

### A. A synthesizer is one track

- [ ] The studio's keyboard becomes a synthesizer on one track (no switching between three). The studio holds several (at least a bass, a keys and a lead synthesizer at the start), each its own track, with room for more within the engine's twelve synth tracks.
- [ ] The red button, LENGTH and REC act on the instrument's own track (iteration 14's package D, folded in).
- [ ] Loops up to 8 bars, each track its own length (check what the engine and the song format need).
- [ ] Every real instrument's screen names the section whose loop it writes into.
- [ ] Any synth cartridge goes into any synthesizer's slot, in the studio and on the stage (decision 12).

### B. Easy machines write notes

- [ ] The Lug, the Chord Bar and the Crank write plain notes into their synthesizer, and their sound; the Bop Pot into the drum machine, all eight drums or the held blob's. Over what is there; nothing rewrites itself later. `ChordPart` becomes a way of writing notes, not a part that stays alive. OWN goes.
- [ ] Songs and cartridges made before keep playing as they did.

### C. The piano roll

- [ ] On every synthesizer: the loop's bars on a big screen, the key's notes marked (never hiding the others), notes drawn, moved, lengthened, deleted, velocities, chords stacked, copy and paste of a bar, a four-bar loop made as in Ableton, with the pointer. Research how Ableton's piano roll and the hardware the user knows (Polyend Play+, Roland Fantom) do it first.

### D. The synthesizer as a synth

- [ ] Presets by family (bass, keys, pads, leads, plucks, brass and more), browsed fast, heard as they are browsed; every knob on pages that read like a synthesizer's; big screens and knobs, dream hardware ("we're not limited by real hardware limitations").

### E. The cable

- [ ] A real cable from each easy machine to the real instrument it writes into, carried and plugged into any of them; plugged into its usual one at the start; what an easy machine is plugged into always readable.

### F. The easy machines, redesigned as inputs

- [ ] The Bop Pot, the Lug, the Chord Bar and the Crank look and feel like inputs plugged into a real instrument, sending it notes: what each will write over, and where, plain before it is pressed (the Bop Pot's blobs above all). A design pass first, with pictures for the user on their phone before the build.

### G. Sections: copies and shared loops

- [ ] On ARRANGE, a track of a section can copy another section's loop ("take from") or share it (the same loop, changed in one, changed in both), with a UX that makes plain which tracks share and with what. After iteration 14's packages B and C (ARRANGE's lanes and chores).

### H. The kickoff tutorial: the simplest effective house song

- [ ] A guided recipe (`guides/`, the system of `docs/specs/15-guided-recipes.md`) that builds the simplest effective house song through the whole composition loop: the easy machines plugged into the real instruments, a tweak in a synthesizer's piano roll (a chord voiced), the studio's master, sections on ARRANGE (drums alone, the bass in, a break, the drop), a loop copied and one shared, a knob automated. By the book, then yours. It is the game's first tutorial; more complex ones come later. Plain instruction text: the user writes the voice. Replaces iteration 14's package E.

## For every package

Read the root `CLAUDE.md`, `docs/instruments.md`, this spec, and the `CLAUDE.md` of every area touched (`src/music/`, `src/gear/` and each instrument's directory, `src/gear/laptop/`, `src/studio/`, `src/cartridges/`, `src/guide/`, `audio/` if the engine is touched, `tests/`, `tools/`). Never play sound, never open a visible window or pass `--visible`, never run `tools/play.sh`, leave `.claude/worktrees/` alone (above all `play/`), never write in `my_levels/`, all art is code, no GPL. One plain command per shell call. Tests through the real game; `tools/check.sh` passing; an "As built by package X" section here; gotchas in their area's `CLAUDE.md`; a Status line in `docs/roadmap.md`.

## Status

- 2026-11-29: written from the user's answers; starts after iteration 14's package C.
