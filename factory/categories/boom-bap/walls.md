# Boom bap: what the game lacked

For the game's lead. Found making `songs/crate-dust/` (2026-11-27), most important first.

1. **No sampler.** Boom bap is a chopped record: a bar of a jazz or soul loop, pitched down, cut so its pieces hit with the drums, its low end filtered away, its dust kept. The game plays synth chords only. The Chord Bar's LAZY TWO (a stab on the one and on the and of two, where the kick is) stands in for a chop, and Dusty keys for the record; it sounds like a keyboard player, not a sample. Wanted, one day: loops or one-shots from the game's own renders that can be chopped, or at least a "chop" rhythm on the Chord Bar that cuts the chord short where the drums hit.

2. **No grit.** No bit crush or drive on a track, no drive, filter or compressor on the studio's master. The SP-1200 and MPC sound (12-bit crunch, a dull top, drums squashed hard and loud) is half the genre. The laptop's crusher is the party's and acts on everything. The A take borrows the shipped boom bap song's master (tape drive, a 9 kHz filter) and adds crackle, outside the studio. Wanted: drive and crush per track (the drum machine's first page has room), and the studio's master.

3. **The Lug cannot lock to the kick.** A boom bap bass hits where the kick hits. The Lug's four grooves are fixed rhythms (HOLD, BOUNCE, WALK, OFFBEAT) and none follows the drums, so the bass was written by hand on the studio keyboard: 18 notes, about 55 presses, and then it follows no chords (change the progression and the bass stays in A minor). Wanted: a Lug groove "ON THE KICK" (the root on every kick hit, from the drums' own notes) that still follows the chords.

4. **No eighth-note swing.** Boom bap swings the kick and snare by the eighth (MPC "8ths 57") and the hats by the sixteenth; the engine swings only odd sixteenths, so a kick on the and of two (step 6) cannot lean late except by a nudge per hit.

5. **The kits' sounds needed fixing for the genre.** The Break kit's kick is short (0.3 s) and reads -36 dBA at level 1.0, under the snare: swapped for Dusty kick, which knocks (four presses of ]). The Closed hat has 82 % of its energy above 8 kHz, modern and bright; dulled with its HIGH CUT (on the fourth page of the hat's knobs, found only by paging). A "BOOM BAP" kit (a knocking kick, a break snare with a clap under it, dull hats) would save all of it.

6. **The drum machine's knob pages are a trap between voices.** Whether the first page shows is shared by all voices, but past it each voice remembers its own page: after setting the hat's HIGH CUT on its TONE page, choosing the open hat lands on its MIX/SEND page, where the same knob is PAN. Nothing in the hand's view says which page a voice is on until the screen is read.

7. **A layer is two parts.** The clap under the snare is eight more hits on its own row, and moving the snare later does not move the clap. Wanted: a voice that layers another (the snare's "with clap").

8. **No scratch, no vocal chop, no horns.** The hook of a boom bap track is often a scratched or chopped voice or a horn stab. The vibraphone (Motor vibes) stands in for the second sample.

9. **The keys' register follows HIGH / LOW only.** One step lower put the keys' low root at D2 and E2, on the bass. A sampled loop has its low end filtered; the Chord Bar has no "no root" outside STABS.

10. **Nothing to keep the song** in the studio (package H's first wall); kept here by a dev cue.

## Iteration 7: what the full-song plans need

From planning the full songs (iteration 7's package F0, 2026-11-27: `songs/*/structure.md`), before packages A and B were built. Most important first; package F can strike out what A and B did give. Walls 1, 3 and 8 above still stand.

1. **The bass written by hand does not follow the hook's chords.** Every section on new chords has its bass written again on the kicks: Crate dust's hook 18 notes, the shipped boom bap song's bridge 14. Wall 3's "ON THE KICK" groove on the Lug (the root on every kick hit, following the chords) would make each one a press.
2. **Drop-outs of a beat.** The genre's move is everything but the record out for the last beat of a phrase; mutes per bar cut a whole bar (2.7 s), which is the plans' stand-in. Wanted: mutes at beat positions, or a section's changes reaching a track's level at a beat.
3. **The filtered "sample" alone.** An intro or outro thins the record, not the drums: the keys' own CUTOFF swept in a section's changes. If the changes reach only the laptop's effects, HIGHS on the whole mix stands in (the plans use it).
4. **The shipped boom bap song has no progression** (it was made in code): its loop's chords have to be typed on the laptop first.
5. **No scratch and no vocal for a hook** (walls 1 and 8): the hooks are a phrase on the lead.

## Iteration 7, as pressed (package F, 2026-11-28)

From pressing Crate dust and Boom bap, full into full songs (`songs/*/structure.md`, "As pressed"). Of the list above: **4 is answered** (1 4 1 4 typed on the loop's chords page before any section is made); 1, 2, 3 and 5 stand. Most important first:

1. **Every new section's bass is written again, by hand.** Wall 3 is the one pressing felt most: the hook of Crate dust and the bridge of Boom bap, full each took the Lug's red button (which, usefully, takes the bass of the section chosen only) and 14 to 18 notes on the keyboard, about 50 presses each, and the notes follow nothing after. A Lug groove ON THE KICK that follows the section's chords would make each one a press.
2. **Drop-outs are a bar long.** The genre's beat of silence before the hook is a whole bar here (2.7 s at 90): the record alone for bar 16 of the verse is the stand-in, and it works, but a beat would hit harder. Wanted: mutes at beat positions.
3. **The "sample" cannot be filtered alone.** The keys' own cutoff is not a lane, so the thin intro and outro are HIGHS on the whole mix (held ON with the keys alone, IN over the outro's last bars). It works because the drums are muted there.
4. **The shipped song's balance is the song's**: the keys are louder than the kick (-29.6 against -38.4 dBA over the full song), and nothing on the ARRANGE page changes a level per section, so a hook cannot bring the drums forward.
