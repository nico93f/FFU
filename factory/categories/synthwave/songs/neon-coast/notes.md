# Neon coast: notes

## The full song (iteration 7, package F, 2026-11-28)

**Verdict: waiting for the user.** On the listening page as `2026-11-28-full-synthwave-dnb/neon-coast`. `song.json` is now the full song (the game boots into it); the loop is `loop.json`.

**120 bars, 4:37**, ten blocks on eight sections: INTRO 8, VERSE 16, PRE 8, CHORUS 16, VERSE 2 8, PRE 8 (again), CHORUS 16 (again), BRIDGE 16, CHORUS 2 16, OUTRO 8. Pressed from the loop in two sittings in the studio (`full_session.py`; every press as data in `presses.json`, the `tools/shot.sh` commands in `presses.input.txt`): 152 presses and 10 walks in the first (42 s), 93 in the second (15 s).

**What was pressed.**

1. The loop from the list of songs; the laptop's ARRANGE page, PLAY to stop, FROM A LOOP (synthwave, guessed from the tempo): the skeleton INTRO, VERSE, CHORUS, BREAK, CHORUS, OUTRO with its mutes and LOWS sweeps.
2. **New material.** The verse's bass in half notes (the pump cleared from the verse only, eight notes by steps: A1 F1 C2 G1 on the one, softer on three). A pre-chorus: COPY of the verse, named PRE, 8 bars, chords typed Dm F G G (the pad and the arp follow), its own half-note bass (D2 F1 G1 G1), and the snare in eighths in its last bar (GHOST, plain, ACCENT: a climb). The bridge: the BREAK block named BRIDGE, 16 bars, chords typed F G Em Am, its bass (F1 G1 E2 A1). The last chorus: COPY of the chorus with the kick on two and four (four on the floor), the old block removed.
3. **The order**: VERSE 2 (a copy of the verse, 8 bars) after the first chorus, PRE again and CHORUS again with AGAIN and LATER.
4. **Mutes and lanes** (the second sitting, read off the grid): the verse without the arp and the gated clap for 8 bars; the pre-chorus with HIGHS IN over its last two bars; verse 2 with them from bar 5; the bridge's first 8 bars the pad and the arp alone on the new chords and the echo thrown on bar 8's last beat, the kick and hats from bar 9, everything from bar 13 and HIGHS IN over bars 15 and 16; empty rows tidied.

**Judged by render** (`tools/render.sh --song`, the whole song): the sections start where planned (the verse at 0:18.46, the first chorus at 1:13.85, the bridge at 3:04.62, the last chorus at 3:41.54, the outro at 4:18.46). The spectrogram shows the intro opening as a wedge, the verse's low end sparser than the chorus's pump, the bridge without drums, and the outro closing. Peak 0.93 (nothing clips), -27.4 dBA over the whole song against -26.3 for the loop alone: the quiet intro, verses, bridge and outro bring the average down, the choruses are the loop. One round changed by ear: the bridge's first eight bars were first under LOWS held (the plan's muffled pad), which the render showed as a near silence that hid the new chords; they are clear now and the bridge ends on a riser instead.

**What I think of it.** It is a song now, not a loop: the verse breathes, the pre-chorus climbs into the chorus, the bridge goes somewhere new and the last chorus kicks harder. What is still weak: no tune (three synth tracks: the arp is the only line), the arp drops out when the beat comes in (the intro has it, the verse's first half does not), and every chorus is the same loop. The last chorus is bigger only by its kick.

## The loop (the validation run, 2026-11-27)

**Verdict: kept** ("All songs great love them"). On the listening page as `2026-11-27-factory-synthwave-dnb/neon-coast` (A: the same song with the shipped synthwave song's master, which the studio cannot set).

Outrun synthwave, A minor, 104 BPM, straight, four bars of Am F C G. 215 presses and 6 walks in the studio, about a minute scripted (`session.py`; every press as data in `loop-presses.json`, the `tools/shot.sh` command in `loop-presses.input.txt`; the loop's song in `loop.json`).

### What was pressed, in short

1. **Laptop**: SCALE (C minor), KEY - three times (A minor), chords typed 1 6 3 7, FASTER four times (104).
2. **Drum machine**: bar 1 by pads (kick 1 and 3, snare and clap 2 and 4, hats on the eighths and GHOST hats between), LENGTH 4 (copied), a crash on bar 1, a kick on the "and" of 3 in bars 2 and 4, toms on the last three sixteenths of bar 4. Then the sounds: the clap made into a gate (TUNE +4, DECAY -16, SHARP -15, REVERB +7; on the AMP page BURSTS +2 and SPREAD to the top), the snare's REVERB +10 and DECAY -6, the kick at full LEVEL with DRIVE +16, DECAY -8 and CLICK +15, the hats LEVEL +4 and PAN +5. PLAY.
3. **Studio keyboard, the bass**: Pluck bass, note LENGTH 2, 32 notes written by steps (the root on the beats, then VELOCITY down three notches and the octave on the "and"s), DUCK +10 (to 0.6, the pump), LEVEL -5, CUTOFF +5 and RESO +8 on the FILTER page.
4. **Chord Bar**: PAD, HOLD, COLOUR down to PLAIN.
5. **Crank**: PLUCK five times (Folded pluck), UP, 1/16, RANGE 1, REC, turned five bars.
6. **Studio keyboard, the pad**: KEYS, SOUND back four (Supersaw chords), LEVEL -5, DUCK +10; F SUSTAIN +15; ATTACK +28, SUSTAIN +25, RELEASE +7 (the stab made into a pad that swells in).

### How it was judged, round by round

Rendered after every round (`tools/render.sh`, 8 bars) and read as numbers and spectrograms against the shipped synthwave song; candidates for a change were tried on the pressed song with `--set` and `--patch` first, and then pressed.

- **Round 1** (the plan as written: Warm pad, Short pluck, Pluck bass, the snare's reverb up): the pad was **7 to 11 dB louder to the ear than everything else** (-26.9 dBA against -34 to -38): the Chord Bar's PAD comes in hot. The arp was dark (71 % of it 250 Hz to 1 kHz) and the mix had 1.1 % of its energy from 1 to 4 kHz. The snare fell 15 dB a tenth of a second, a long soft tail: the opposite of a gate.
- **The gate.** The engine has no gate. The clap's bursts are the only thing that can hold a level: each burst falls 12 dB before the next, so six bursts 40 ms apart (the most there are, as far apart as they go) and a 0.08 s tail make **a plateau near -20 dB for 220 ms and then a cliff of 25 dB in 50 ms**, measured from the render in 25 ms windows. The reverb send on the clap blurs the bursts; the tail after the cliff stays 40 to 45 dB down, with the master reverb at 1.8 s or 2.6 s. It is a stand-in: its texture is a 25 Hz flutter of noise, not a room.
- **Pads tried** soloed on the pressed chords: Warm pad, Supersaw chords, Silk pad, Dusk pad, Pulse pad, Jet pad. All dark (centre 290 to 510 Hz). Supersaw chords is the brightest and widest, but a stab (sustain 0.3): its attack, sustain and release were turned on the keyboard's AMP page into a pad.
- **Arps tried**: Short pluck (with its filter opened), Bright pluck, Folded pluck, Glass pluck, Supersaw lead. Folded pluck is the brightest by far (66 % from 1 to 4 kHz, centre 1.65 kHz) and wide; its frames are clean on the spectrogram (no aliasing).
- **Basses tried**: Pluck bass, Pluck bass with its filter opened, Acid line, Velvet FM bass, Round bass. The opened Pluck bass keeps its sub and gains a little bite.
- **Round 2**: balanced. **Round 3**: the kick, the one part still low (-36.8), at full level with more drive: +1.8 dB to the ear.

| To the ear, dBA | Kick | Snare / clap | Hats | Toms | Bass | Pad | Arp | Mix (peak) | 1-4 kHz | Centre |
|---|---|---|---|---|---|---|---|---|---|---|
| Neon coast | -35.0 | -37.9 / -31.7 | -39.9 | -44.0 | -33.7 | -33.7 | -33.4 | -26.3 (0.78) | 1.9 % | 232 Hz |
| Round 1 | -37.7 | -36.0 / -35.2 | -41.9 | -44.0 | -34.2 | **-26.9** | -33.9 | -25.1 (0.79) | 1.1 % | 200 Hz |
| Shipped synthwave song | -35.8 | -36.6 / -40.1 | -43.2 | -44.7 | -35.4 | -31.1 | -34.8 | -27.5 (0.82) | 0.5 % | 160 Hz |

Nothing clips. It is brighter than the shipped song (four times its energy from 1 to 4 kHz), but still a dark mix by the genre's standard: kick and bass carry 92 % of the energy.

### What I think of it

The parts are the genre's and sit together: the pump, the big snare on 2 and 4, the running arp, the pad swelling in. It should read as synthwave within a bar. What is weak: every bar is the same but for its chord (and two kicks, the toms, the crash); the tom fill is three hits at one pitch; there is no lead tune (the engine has three synth tracks, and the genre wants four parts: bass, pad, arp, lead); the gate is a stand-in whose texture nobody has heard; the reverb is the empty song's 1.8 s, shorter than the genre likes (A has the shipped song's 2.6 s). The Crank's arp is of sevenths (Am7, Fmaj7, Cmaj7, G7): dreamier than the genre's root-third-fifth-octave.

### For the next agent

- Start from this session: the laptop and drum machine parts work as they are, and the gate settings are measured.
- Try a lead: there is no fourth synth track, but the Crank could play a pinned tune instead of the arp, with the arp on the keys.
- If the tom fill matters, the PERC voice (the snare generator, a body with little noise) could be a second tom at another pitch.
