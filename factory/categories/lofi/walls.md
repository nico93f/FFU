# Lo-fi: what the game lacked

For the game's lead. Found making `songs/late-train/` (2026-11-27), most important first. Package H's list (`docs/specs/08-easy-instruments.md`, "As built by package H") was the starting point; what it already said is marked "(H)" and kept only where lo-fi feels it hardest.

1. **The studio has no master, so the studio cannot sound lo-fi** (H). Tape wow and flutter, hiss, vinyl crackle, drive and the master low-pass (the top stopping at 6 to 8 kHz) are what tell a listener "lo-fi" before the chords do, and they are set only on the booth's flat panel, for the party's song. The batch's A take borrows the shipped lo-fi song's master to show what is missing. Wanted: a TAPE and a FILTER the studio can reach (on the studio laptop, which already holds the song's key and tempo).

2. **The progression holds only the key's own seven chords.** Lo-fi's colour is in the chords that are not: the minor iv in a major key (Ebmaj7 to Ebm6 in B flat), a dominant on iii leading to vi (D7 to Gm), a tritone sub, a chord that slides down a half step. None can go on the laptop, so none can be followed by the Lug or the Chord Bar; the only way is writing every note on the studio keyboard, which then follows nothing. Late train is the royal road (IV V iii vi) because it needs nothing outside the key.

3. **Writing a tune is fifty presses with two traps.** Sixteen flute notes on the studio keyboard's step writing took 54 presses: a step pad, a key, and the LENGTH knob for each new length. Two traps cost a round each: the LENGTH (and VELOCITY) knob also changes the notes on the chosen step, so it can only be turned after choosing an empty step; and tapping the chosen step's pad again lets go of it, so after a BAR button has moved the choice there, the pad must not be tapped. Velocity is set ten at a time (C and V) before each note. A melody wants a piano roll, or REC with the notes landing where they were played (REC rounds to the nearest step, which flattens a lazy phrase).

4. **Swing moves only the odd sixteenths.** The engine has no eighth-note swing (an MPC's "8ths" setting, which moves the "and"), and a track's own SWING knob does nothing to hits on eighths. The Bop Pot's lo-fi grooves at BUSY 1 and 2 have every hat on an eighth, so turning the hat's swing up did nothing until ghost hats were added on the odd sixteenths. Nothing on the drum machine says so.

5. **No sounds of the genre's own on the easy instruments.** An upright or a soft electric bass for the walk, Felt piano or a Rhodes for the chords: the Lug only has its own path of synth basses, the Chord Bar its six sounds (H). Getting Thumb upright onto the Lug's walk took eight presses of the keyboard's SOUND >, because the Lug's sound is not in the library and SOUND starts from the top.

6. **Every bar of a part is the same but its chord** (H). The Lug walks the same shape on every chord, the Chord Bar plays LAZY TWO identically four times, all at fixed velocities. A pianist's comping changes every bar; nothing here varies a part by itself (no humanise, no "every other bar", no chance on a chord).

7. **Levels hit the top.** The Tape kit's kick and hat come in at level 1.0 and are still under the shipped song's (-37.9 dBA against -35.7), so the beat can only be brought forward by turning everything else down; the studio has no master volume. The fix found: swap the kick (Dusty kick, 1.7 dB fuller) and the hat (Soft hat, 2 dB) on the drum machine.

8. **The strum is set by the speed of a swipe**, and a slow swipe (0.9 s) gave the widest roll (0, 13, 25, 38 and 50 hundredths across the chord). There is no way to ask for a little.

9. **Nothing to keep the song** (H): the studio has no save and no name for its song; the song here was kept by a dev cue (`chords-save`), and its file is still called "Empty" (the factory's `about.json` carries the title).

10. **No texture tracks**: no rain, no room noise, no vinyl as a part of its own (only the master's crackle, which the studio cannot reach).

11. **Small: the key is spelled with a sharp.** The laptop's and the studio keyboard's screens say "A# MAJOR" while the same screens spell its chords with flats (Ebmaj9, Bb D F G). B flat major has two flats; the chords' spelling (`SongKey.spelled`) is right and the key's name is not.
