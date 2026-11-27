# Dub: what the game lacked

For the game's lead. Found making `songs/one-drop/` (2026-11-27), most important first. Dub is the genre that leans on the mixing desk, so most of its walls are about the mix, not the notes.

1. **No echo throws.** Dub is an engineer throwing one rim shot, one skank or one horn note into the tape echo and pulling it back, so the echo comes and goes. Here echo is a send per track, the same on every hit, and nothing moves it while the loop plays: the rim is either always in the echo or never. (The party's laptop has a "throw", but it throws the whole mix and the studio's laptop has none.) Wanted: an echo amount per hit (beside a hit's chance and nudge on the drum machine: "THROW"), or a held THROW button on each studio instrument that sends what it plays while held, and that REC can keep.

2. **The echo and the reverb cannot be set in the studio.** The echo's time (3 steps) and feedback (0.45) and the reverb's time are the master's, on the booth's flat panel only. Dub wants the feedback at 0.55 to 0.75 (repeats that build and wash out), the time chosen (a quarter, a dotted eighth, a triplet), and a spring reverb to splash. The A take borrows the shipped dub song's master (feedback 0.55, a 2.8 s reverb, tape) outside the studio.

3. **Nothing changes over time in a loop.** A dub is made by dropping the drums out for two bars, the bass for one, bringing the skank back, every few bars. A loop of four bars plays the same mix for ever: mutes are not written in time, and there are no sections. Wanted: a mute per bar (a "lane" of mutes, like the drum machine's pads, for each part), or the laptop's arranging of sections (already planned).

4. **The Bop Pot has no reggae.** No one drop, no steppers, no rockers: the riddim's drums were 40 presses on the drum machine. A pot style "ROOTS" (one drop at BUSY 1, steppers at 3, rockers at 5, hats swung, a rim on the drop) would make the riddim a few slaps.

5. **The Lug cannot play a dub bass line.** Dub's bass is the lead: a melodic riff with holes (nothing on some steps, a note across the drop), the minor third, the fourth, the seventh. The Lug's grooves are fixed rhythms of the root, octave and fifth, with no rests. The riff was written by hand, 33 notes in about 70 presses, and it follows no chords. Wanted: a "RIFF" mode on the Lug, its pads recorded with rests kept, or a riff groove per style.

6. **No filter sweeps.** No high-pass or low-pass on a part or on the studio's master to sweep while the riddim plays.

7. **The empty studio song's bass pumps.** It starts ducked under the kick (0.4), which a house bass wants and a dub bass does not: the DUCK knob had to go to zero on the keyboard's first page.

8. **No guitar, no melodica.** The skank is an organ (the Chord Bar's ORGAN: a fine bubble, not a guitar's "chk"); the melodica is Hollow lead. Dub chord, the sound with the right name, is a dark dub-techno stab (450 Hz, its own heavy echo) that read 8 dB quieter than the organ as a skank.

9. **The counting is a workaround.** At 72 BPM a 16-step bar is two reggae bars, which makes the engine's swing and the Chord Bar's STABS right; but then a chord lasts at least two reggae bars and the laptop's "bar 1" is two bars of the riddim. Nothing in the game says to count that way.

10. **Nothing to keep the song** in the studio (package H's first wall); kept here by a dev cue.

## Iteration 7: what the full-song plans need

From planning the full songs (iteration 7's package F0, 2026-11-27: `songs/*/structure.md`), before packages A and B were built. Most important first; package F can strike out what A and B did give. Sections answer wall 3 (drop-outs over time); walls 1 and 2 are the open ones.

1. **A throw of one part.** Dub's first move after the mute is one hit (the rim's last shot, the melodica's last note) sent into the echo and the send pulled back. The laptop's ECHO (`throw`) throws the whole mix; the plans use it, and say where a track's own ECHO send set at a beat and back would be the real thing. Wanted: a section's changes reaching a track's knobs at beat positions (or wall 1's THROW per hit).
2. **The master's echo and reverb per section.** The washes (`echo_feedback` up to 0.75 or 0.8 and back) and the splashes (`reverb_level` thrown up for a beat) are in every dub plan. If sections cannot reach the master, dub loses its desk; this matters more here than anywhere (wall 2).
3. **A drop-out is two riddim bars at least.** A game bar is two riddim bars in this counting, so mutes per bar never take out one riddim bar; mutes at half-bar positions (or a level at beat 3) would.
4. **The echo's time per section, and the spring.** One echo time for the song (3 steps); no spring reverb to kick.
5. **The riff written by hand does not follow a section's chords**: the shipped dub song's chorus on new chords has its riff written again (24 notes), and its phrase (10).
6. **The shipped dub song has no progression** (made in code): its loop's chords have to be typed on the laptop first.
7. **FREEZE written into a section** holds the crowd still as well as the music (the party laptop's effect does): the plans use it for two beats; whether a written freeze should stop the dancers is the user's call.

## Iteration 7, as pressed (package F, 2026-11-28)

From pressing One drop and Dub, full into full songs (`songs/*/structure.md`, "As pressed"). Sections answered wall 3 (drop-outs over time: dub's main instrument, the mute, now works per bar) and the list's 6 (the loop's chords typed first). What stands, most important first:

1. **The desk is half there.** The ARRANGE page writes five lanes; a section could hold the echo's feedback, the reverb's level, a track's echo send (package A's model can), but nothing in the studio writes them. So every wash is the laptop's ECHO held over two bars (the whole mix into the echo), every throw throws the whole mix, and there are no splashes. This is the wall between these songs and real dubs: a lane for the echo's feedback, and a send per part moved at a beat, would do most of it.
2. **No FREEZE in a section**: it is not a lane. The plans' held clouds became throws.
3. **A throw of one part** (wall 1 and the iteration 7 list's 1): still the whole mix.
4. **A drop-out is two riddim bars at least** (a game bar), as the list said.
5. **The steppers kick on a sub bass peaks at 0.94** (One drop's switch; the loop was 0.89): under the page's warning, but nothing on the ARRANGE page lowers a level per section to make room.
