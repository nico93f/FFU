# `src/gear/chord_bar/`: the Chord Bar

Loaded when you work under `src/gear/chord_bar/`, after `src/gear/CLAUDE.md`.

## What exists

From iteration 6, easy instruments in the studio (`docs/specs/08-easy-instruments.md`):
Package E built **the Chord Bar** (`src/gear/chord_bar/`, `main.studio.chord_bar`) at its place: seven fat chord buttons that play the studio's keys, slapped with the whole hand; COLOUR, RHYTHM, HIGH / LOW, the STRUM strip, SOUND; REC writes the chords struck into the song's progression (or its own on OWN); its screen shows the chord sounding on a keyboard. See "As built by package E".

## Layout

- `gear/chord_bar/` is the Chord Bar: `ChordBar` (the instrument: chords by hand, REC, the swipe), `ChordBarStyle` (rhythm, colour, height and strum, and the `ChordPart` they make), `ChordBarBody`, `ChordBarPad`, `ChordBarLever`, `ChordBarStrip`, `ChordBarScreen`.

## Commands

  - The Chord Bar is `chord_bar`: in `res://dev/rave.tscn`, `--arg rave-place=-2.3,0,22.9,0 --input 20:interact` stands the player at it and focuses (from the door: `5:look=1122x0,10:move_forward+,95:move_forward-,97:move_right+,134:move_right-,136:move_forward+,196:move_forward-,215:interact`). `tap=chord_bar/chord:1` slaps chord 2 (`chord:0` to `chord:6`, or `key=2`), `tap=chord_bar/record` then chords records the progression, `tap=chord_bar/rhythm:2` (STABS), `tap=chord_bar/colour:2` (LUSH), `wheel=chord_bar/height*1`, `tap=chord_bar/sound:4`, `tap=chord_bar/play`; a swipe is `tap=chord_bar/strum:2+,move=chord_bar/strum:13,tap=chord_bar/strum:13-`. Its ids and keys are in the iteration 6 spec.

## Gotchas

- Each SOUND puts its patch on the keys and then a level of the Chord Bar's own for it (`SOUNDS`' third column, dB under the patch's level: iteration 14, package A), since a patch's level is for a note at a time and the Chord Bar holds four or five: Dusty keys' held chords came in 10 dB over the mix. A test or a tool that reads the keys' level after a SOUND press expects the patch's level times that. The studio's empty song has its keys at DUSTY's level already (`songs/empty.json`). Nothing changes the level as the rhythm changes.
- A part with `palm` set (`GearPart.palm`, the Chord Bar's buttons) brings a hand down flat on it, palm and all; the Chord Bar holds a button's four `spots` down with it, so a slapped button has five fingers on it. The Chord Bar's REC is its own (`chord_bar.recording`), not the song player's `recording`: while that one is on (the studio keyboard's REC) the Chord Bar sounds chords with `preview_note`, never recorded, so its keys stay its part.

## Elsewhere

- The chords, the progression REC writes and parts that follow them: `src/music/CLAUDE.md`.
- The studio's back row it stands in: `src/studio/CLAUDE.md`.
