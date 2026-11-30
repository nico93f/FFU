# `src/gear/lug/`: the Lug

Loaded when you work under `src/gear/lug/`, after `src/gear/CLAUDE.md`.

## What exists

From iteration 6, easy instruments in the studio (`docs/specs/08-easy-instruments.md`):
Package F built **the Lug** (`src/gear/lug/`, `studio.lug`, at `LUG_AT`): the studio's bass, one dinner-plate knob along a path through the synth's knobs (`LugPath`: SUB, ROUND, PLUCK, RUBBER, GROWL), four grooves written over the chords, eight pads that are the chord's notes and record over a groove, PUMP, OCTAVE, a hand that closes round the knob as its arm winds up. See "As built by package F" there.

Since iteration 15's package B (`docs/specs/19-real-instruments-easy-inputs.md`) it is an input plugged into SYNTH 1 (`lug.plug`): a GROOVE (or OCTAVE) writes plain notes over SYNTH 1's track, the pads with SYNTH 1's REC write over a step of it, and nothing here keeps them (`groove()` is read from the notes, `LugGrooves.heard`); its screen says OLD CHORDS: PRESS A GROOVE or CHANGED ON SYNTH 1 (`screen.status()`). Its knob no longer sets the level (below). See "As built by package B" there.

## Layout

- `gear/lug/` is the Lug (iteration 6, F): `Lug` (what its parts do), `LugBody`, `LugKnob` (the big knob, a `GearPart` the Lug turns itself), `LugPath` (the knob's path through the synth's knobs: a helping wheel), `LugGrooves` (the grooves and the pads as roles of the chord, the key's register, recording into a part), `LugHands` (a `GearHands` whose hand closes round the knob and whose arm winds up; off with every instrument's hands since iteration 17's package A, the pointer alone turning the knob: `src/gear/CLAUDE.md`), `LugScreen`.

## Commands

  - The Lug is `lug`: in `res://dev/rave.tscn`, `--arg rave-place=-4.5,0,22.8,0 --input 20:interact` stands the player at it and focuses on it. `tap=lug/groove:1` (BOUNCE; 0 to 3 are HOLD, BOUNCE, WALK, OFFBEAT), `tap=lug/play`, `tap=lug/pad:2` (pads 0 to 7, the chord's notes; `key=J`...), `tap=lug/record`, `tap=lug/pump`, `tap=lug/octave:1`, `tap=lug/progression:0`; the knob: `tap=lug/knob+,wheel=lug/knob*8,...,tap=lug/knob-` (a hand round it, the arm winding up) or `key=BracketRight` (`move=` cannot drag it: it sends no distance). In `res://dev/chords.tscn`, `--arg chords-lug=play --arg chords-view=lug|lug_back` is it playing, seen from beside its player or from the sofa's side.

## Gotchas

- The Lug's knob sets its synthesizer's whole sound but its `level`, as a patch called "Lug, <word>" (only the knobs that changed are sent). Since iteration 15's package B every point of the path is as loud through the two oscillators' levels (`LugPath.loudness`, from SUB, the loudest), not the track's level: so the level is the synthesizer's (the mix's), and a turn leaves it as it is. The Lug's sound going onto a synthesizer that had another sound (or a Lug sound saved before package B, `LugPath.is_old`) brings the Lug's level with it (`LugPath.level()`, SUB's old level), as a sound chosen there would: at it every point sounds as it did when the path set the level. A test reads the level after a turn expecting that, not the point's old `LEVEL_DB`.
- `LugPath.FIXED` sets every synth knob the path does not move, so that a sound chosen before (a wavetable, a vowel filter, a drive) does not linger under the Lug's: a new synth knob in the engine goes into it at its default (iteration 16's package A put the filter's type and slope and the drive's three there; package B its 38: no route, no delay or hold, LFO 1 free at no phase, no accent; package C its eleven: OSC 1 at the note, no stack on OSC 2, no sub, the track's table, no key tracking or snap). `wave_unison` 1 in it matters more since package C: it stacks a plain saw now.
- It reads its place back from the synthesizer's sound when a song is loaded (`LugPath.nearest`, the oscillators compared as a pair whatever they are scaled by together, `osc_scale`, so a sound saved before package B is still its point); a sound chosen elsewhere dims its ring until it is turned. A change to `LugPath` changes the sound of every song made with it: render points along the path again and compare (the numbers are in the spec).
- The Lug writes its synthesizer's notes (`plug.send`, `put_note` for a pad) and keeps nothing: a GROOVE writes the whole track over, its sound too if it had none of the knob's; OCTAVE writes the groove again an octave away (the one the notes are, or the last pressed: `chosen`); the pads, with the synthesizer's REC (`music.arm`), write over every note on their step, hand notes too, as long and as hard as the first was. `groove()` is which groove the notes are over the chords as they are (`LugGrooves.heard`), or, while the plug says `OLD_CHORDS`, the one it wrote. The register comes from the key (`LugGrooves.low_for`) and moves for the next write when the key changes; nothing already written moves.

## Elsewhere

- Writing notes over a track (`write_notes`), and why nothing follows the chords: `src/music/CLAUDE.md`. The plug (`GearPlug`): `src/gear/CLAUDE.md`.
- The studio's back row it stands in: `src/studio/CLAUDE.md`.
