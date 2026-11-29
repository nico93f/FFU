# `src/gear/lug/`: the Lug

Loaded when you work under `src/gear/lug/`, after `src/gear/CLAUDE.md`.

## What exists

From iteration 6, easy instruments in the studio (`docs/specs/08-easy-instruments.md`):
Package F built **the Lug** (`src/gear/lug/`, `studio.lug`, at `LUG_AT`): the studio's bass, one dinner-plate knob along a path through the synth's knobs (`LugPath`: SUB, ROUND, PLUCK, RUBBER, GROWL), four grooves written over the chords, eight pads that are the chord's notes and record over a groove, PUMP, OCTAVE, a hand that closes round the knob as its arm winds up. See "As built by package F" there.

## Layout

- `gear/lug/` is the Lug (iteration 6, F): `Lug` (what its parts do), `LugBody`, `LugKnob` (the big knob, a `GearPart` the Lug turns itself), `LugPath` (the knob's path through the synth's knobs: a helping wheel), `LugGrooves` (the grooves and the pads as roles of the chord, the key's register, recording into a part), `LugHands` (a `GearHands` whose hand closes round the knob and whose arm winds up), `LugScreen`.

## Commands

  - The Lug is `lug`: in `res://dev/rave.tscn`, `--arg rave-place=-4.5,0,22.8,0 --input 20:interact` stands the player at it and focuses on it. `tap=lug/groove:1` (BOUNCE; 0 to 3 are HOLD, BOUNCE, WALK, OFFBEAT), `tap=lug/play`, `tap=lug/pad:2` (pads 0 to 7, the chord's notes; `key=J`...), `tap=lug/record`, `tap=lug/pump`, `tap=lug/octave:1`, `tap=lug/progression:0`; the knob: `tap=lug/knob+,wheel=lug/knob*8,...,tap=lug/knob-` (a hand round it, the arm winding up) or `key=BracketRight` (`move=` cannot drag it: it sends no distance). In `res://dev/chords.tscn`, `--arg chords-lug=play --arg chords-view=lug|lug_back` is it playing, seen from beside its player or from the sofa's side.

## Gotchas

- The Lug's knob sets the bass's whole sound, its `level` included, as a patch called "Lug, <word>" (only the knobs that changed are sent). It reads its place back from the bass's sound when a song is loaded (`LugPath.nearest`); a sound chosen elsewhere dims its ring until it is turned. A change to `LugPath` changes the sound of every song made with it: render points along the path again and compare (the numbers are in the spec).
- The Lug writes only through `set_part`. Its pads record (with the studio's REC) by changing the bass's part, made as long as the track first, so that one bar changes; they write nothing over notes written by hand, and a GROOVE press writes over them (the player's choice). The bass's register comes from the key (`LugGrooves.low_for`) and moves when the key changes.

## Elsewhere

- A track that follows chords, and `set_part`: `src/music/CLAUDE.md`.
- The studio's back row it stands in: `src/studio/CLAUDE.md`.
