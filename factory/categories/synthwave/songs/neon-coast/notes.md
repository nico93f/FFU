# Neon coast: notes

**Verdict: waiting for the user.** On the listening page as `2026-11-27-factory-synthwave-dnb/neon-coast` (A: the same song with the shipped synthwave song's master, which the studio cannot set).

Outrun synthwave, A minor, 104 BPM, straight, four bars of Am F C G. 215 presses and 6 walks in the studio, about a minute scripted (`session.py`; every press as data in `presses.json`, the `tools/shot.sh` command in `presses.input.txt`; the game's song in `song.json`).

## What was pressed, in short

1. **Laptop**: SCALE (C minor), KEY - three times (A minor), chords typed 1 6 3 7, FASTER four times (104).
2. **Drum machine**: bar 1 by pads (kick 1 and 3, snare and clap 2 and 4, hats on the eighths and GHOST hats between), LENGTH 4 (copied), a crash on bar 1, a kick on the "and" of 3 in bars 2 and 4, toms on the last three sixteenths of bar 4. Then the sounds: the clap made into a gate (TUNE +4, DECAY -16, SHARP -15, REVERB +7; on the AMP page BURSTS +2 and SPREAD to the top), the snare's REVERB +10 and DECAY -6, the kick at full LEVEL with DRIVE +16, DECAY -8 and CLICK +15, the hats LEVEL +4 and PAN +5. PLAY.
3. **Studio keyboard, the bass**: Pluck bass, note LENGTH 2, 32 notes written by steps (the root on the beats, then VELOCITY down three notches and the octave on the "and"s), DUCK +10 (to 0.6, the pump), LEVEL -5, CUTOFF +5 and RESO +8 on the FILTER page.
4. **Chord Bar**: PAD, HOLD, COLOUR down to PLAIN.
5. **Crank**: PLUCK five times (Folded pluck), UP, 1/16, RANGE 1, REC, turned five bars.
6. **Studio keyboard, the pad**: KEYS, SOUND back four (Supersaw chords), LEVEL -5, DUCK +10; F SUSTAIN +15; ATTACK +28, SUSTAIN +25, RELEASE +7 (the stab made into a pad that swells in).

## How it was judged, round by round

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

## What I think of it

The parts are the genre's and sit together: the pump, the big snare on 2 and 4, the running arp, the pad swelling in. It should read as synthwave within a bar. What is weak: every bar is the same but for its chord (and two kicks, the toms, the crash); the tom fill is three hits at one pitch; there is no lead tune (the engine has three synth tracks, and the genre wants four parts: bass, pad, arp, lead); the gate is a stand-in whose texture nobody has heard; the reverb is the empty song's 1.8 s, shorter than the genre likes (A has the shipped song's 2.6 s). The Crank's arp is of sevenths (Am7, Fmaj7, Cmaj7, G7): dreamier than the genre's root-third-fifth-octave.

## For the next agent

- Start from this session: the laptop and drum machine parts work as they are, and the gate settings are measured.
- Try a lead: there is no fourth synth track, but the Crank could play a pinned tune instead of the arp, with the arp on the keys.
- If the tom fill matters, the PERC voice (the snare generator, a body with little noise) could be a second tom at another pitch.
