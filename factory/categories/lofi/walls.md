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

## Iteration 7: what the full-song plans need

From planning the full songs (iteration 7's package F0, 2026-11-27: `songs/*/structure.md` here and the studio loops' in `../studio-loops/songs/`), before packages A and B were built. What the plans lean on that iteration 7 may or may not give, most important first; package F can strike out what A and B did give. Walls 2, 3 and 6 above still stand.

1. **The master's tape knobs per section.** The lo-fi plans would move `tape_wow` (the record warping in a break) and `tape_crackle` (the needle drop, the run-out groove) inside sections. Whether a section's changes reach the master is package A's; if not, LOWS stands in and the needle drop is the song's own hiss and crackle. (The studio has no master at all: wall 1.)
2. **No tape stop to end on.** STOP slows the song's own clock to a halt, so a STOP written on a song's last beat may hold the song before its end for ever (and the party would never go on to the next song). The plans wind down with SLOW to the full over the last bar instead. Wanted: an ending the song's time can finish, or a STOP that the arrangement lets go of by the wall clock.
3. **A beat of silence.** The cheapest lo-fi break is the drums out for the last beat before a section; mutes per bar take out a whole bar (3 s at 80). Wanted: mutes at beat positions, or a section's changes reaching a track's level at a beat.
4. **A tune written by hand does not follow a section's chords.** Late train's B section on new chords needs its flute written again (12 notes); the shipped lo-fi song's bridge needs its bass and tune (25 notes), every part of it being by hand.
5. **The shipped lo-fi song has no progression** (it was made in code): its loop's chords have to be typed on the laptop before a section can have others, or the laptop shows one bar of C.
6. **Whether an easy instrument writes into the chosen section only**: the tape take's B section changes the Bop Pot's BUSY there, and the shipped song's bridge takes the Chord Bar's keys; the Chord Bar's sound buttons might change the keys' sound for the whole song (the plans pick the song's own sound so that it does not matter).
7. **No reverse cymbal** to swell into a section.

## Iteration 7, as pressed (package F, 2026-11-28)

From pressing Late train, Lo-fi starter full and the two lo-fi studio loops into full songs on the ARRANGE page (`songs/*/structure.md`, "As pressed"). Of the list above: **5 is answered** (one press of SUNDAY MORNING on the loop, before any section is made, gives the shipped song its chords) and **6 is answered** (the Bop Pot, the Chord Bar and the Lug's and the Crank's red buttons act on the section chosen on the laptop, and on nothing else). 1, 2, 3, 4 and 7 stand. What pressing found, most important first:

1. **The ARRANGE page reaches five lanes, and lo-fi's moves are not among them.** A section can hold any knob (package A), but nothing in the studio writes one but FILTER, LOWS, HIGHS, ECHO and GATE: not the tape's wow (the record warping), its crackle (the needle drop, the run-out groove), the master's reverb, a track's cutoff. With wall 1 (the studio has no master) it means lo-fi's record-like moves are stand-ins: the warp is LOWS dipping, the needle is the song's own hiss at -53 dB. Wanted: a lane, or a sixth "any knob" lane, for the tape.
2. **No tape drag and no wind-down.** SLOW and STOP cannot be a section's change (they hold the song's own clock, `Section.FIXED`), so the break's drag became the echo thrown on its last beat, and every outro winds down with LOWS. Wanted: a drag that dips the pitch for a beat without moving the clock, or SLOW allowed for under a bar and given back by the wall clock.
3. **LOWS and HIGHS have one depth.** Coming in they go to 0.8 and 0.7, held they sit at 0.7 and 0.6: a gentle warp (the plan's 0.4) cannot be drawn, so the break's warp is a deep filter dip, and LOWS opening over eight bars sounds open after the first two (its sweep is even on the knob, not to the ear). Wanted: a depth per stretch (the wheel over it), or a curve.
4. **The studio cannot open a song file, and the list loses the loop.** A song reaches the studio only through the party's list (the key left of 1), which reads a factory folder's `song.json`; once the full song is kept there, its loop (`loop.json`) is off the list and cannot be loaded in the game again. The factory's runner puts the loop back on the list while a session runs. Wanted: LOAD on the studio laptop, or the list showing a song's loop beside its full version.
5. **A typed name has no `+`** and 14 letters: VERSE + TUNE is CHORUS on the page (as FROM A LOOP has it).
