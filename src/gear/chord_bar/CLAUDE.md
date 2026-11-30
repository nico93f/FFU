# `src/gear/chord_bar/`: the Chord Bar

Loaded when you work under `src/gear/chord_bar/`, after `src/gear/CLAUDE.md`.

## What exists

From iteration 6, easy instruments in the studio (`docs/specs/08-easy-instruments.md`):
Package E built **the Chord Bar** (`src/gear/chord_bar/`, `main.studio.chord_bar`) at its place: seven fat chord buttons that play the studio's keys, slapped with the whole hand; COLOUR, RHYTHM, HIGH / LOW, the STRUM strip, SOUND; REC writes the chords struck into the song's progression (or its own on OWN); its screen shows the chord sounding on a keyboard. See "As built by package E".

Since iteration 15's package B (`docs/specs/19-real-instruments-easy-inputs.md`) it is an input plugged into SYNTH 2 (`chord_bar.plug`): RHYTHM, COLOUR, HIGH / LOW and the strum write SYNTH 2's whole track over in its style, on the song's chords as they are; REC sets that bar of the song's chords and writes that bar of SYNTH 2 in its rhythm (`_write_bar`, the rest kept). OWN is gone. Its style is its own, read back from SYNTH 2's notes when a song is loaded (`ChordBarStyle.heard`: rhythm, colour, strum). See "As built by package B" there.

Since iteration 15's package F it is laid out as page 03 of `auditions/2026-11-29-easy-inputs/` draws it: a deeper top (0.87 m); its big screen (`ChordBarScreen`, 1.1 by 0.3 m, standing on the far edge) is its synthesizer's chord part a bar a column, the song's chord over each, a keyboard with the very notes of that bar lit, the notes spelled, a note added by hand orange (+ D BY HAND), the dashed box A RHYTHM WRITES ALL 4 BARS, or with REC a red one round the bar the next chord goes to; each chord button has a little screen in its cap (`ChordCaps`: the chord's name, its notes on keys as a slap would play them now, spelled, root first: the user's "I would like to see the keyboard notes"), the seven drawn as one picture; COLOUR is four buttons (`colour:0` to `colour:3`; the lever went); the lamps and TAKE BACK (`PlugPanel`) at the top right; the CHORD PROGRESSION part went (the chords are over the screen's columns, and REC sets them). See "As built by package F" there.

## Layout

- `gear/chord_bar/` is the Chord Bar: `ChordBar` (the instrument: chords by hand, REC, the swipe), `ChordBarStyle` (rhythm, colour, height and strum, and the `ChordPart` they make), `ChordBarBody`, `ChordBarPad`, `ChordBarStrip`, `ChordBarScreen`, `ChordCaps` (the caps' screens, one atlas), `ChordKeys` (a keyboard drawn flat with keys lit).

## Commands

  - The Chord Bar is `chord_bar`: in `res://dev/rave.tscn`, `--arg rave-place=-2.3,0,22.9,0 --input 20:interact` stands the player at it and focuses (from the door: `5:look=1122x0,10:move_forward+,95:move_forward-,97:move_right+,134:move_right-,136:move_forward+,196:move_forward-,215:interact`). `tap=chord_bar/chord:1` slaps chord 2 (`chord:0` to `chord:6`, or `key=2`), `tap=chord_bar/record` then chords records the progression, `tap=chord_bar/rhythm:2` (STABS), `tap=chord_bar/colour:2` (LUSH), `wheel=chord_bar/height*1`, `tap=chord_bar/sound:4`, `tap=chord_bar/play`; a swipe is `tap=chord_bar/strum:2+,move=chord_bar/strum:13,tap=chord_bar/strum:13-`. Its ids and keys are in the iteration 6 spec.

## Gotchas

- Each SOUND puts its patch on the keys and then a level of the Chord Bar's own for it (`SOUNDS`' third column, dB under the patch's level: iteration 14, package A), since a patch's level is for a note at a time and the Chord Bar holds four or five: Dusty keys' held chords came in 10 dB over the mix. A test or a tool that reads the keys' level after a SOUND press expects the patch's level times that. The studio's empty song has its keys at DUSTY's level already (`songs/empty.json`). Nothing changes the level as the rhythm changes.
- A part with `palm` set (`GearPart.palm`, the Chord Bar's buttons) brings a hand down flat on it, palm and all, when god mode has the hands on (off since iteration 17's package A: the pointer alone, `src/gear/CLAUDE.md`); the Chord Bar holds a button's four `spots` down with it, so a slapped button is five parts down (`held_parts()`). The Chord Bar's REC is its own (`chord_bar.recording`), not its synthesizer's: while SYNTH 2 records (`music.records(track)`, its own REC) the Chord Bar sounds chords with `preview_note`, never recorded, so that what it writes is written in its rhythm by its own REC.
- What it writes is SYNTH 2's from then on: a note by hand there is kept until the Chord Bar writes again (its screen says CHANGED ON SYNTH 2), a change of the song's chords moves nothing (OLD CHORDS: PRESS A RHYTHM TO WRITE THE NEW, and WRITTEN OVER OLD CHORDS on its CHORD PROGRESSION part). PLAY, and REC switched on, write its style over SYNTH 2 only when SYNTH 2 is empty (`_ensure_notes`). A REC press while stopped goes to the next bar from the first, and the bar written is every bar of SYNTH 2's loop that plays that chord (a loop of eight over four chords: two); a loop shorter than the chords is made as long first, repeating what it had. Each write emits `wrote`, which the studio passes to its laptop (the chords named in the Chord Bar's colour).

- TAKE BACK: RHYTHM, COLOUR and a strum are a press each; HIGH / LOW turned notch by notch is one (gesture `height`); the chords struck while REC is on are one, the song's chords put back with the notes (`_rec_run`); the Chord Bar's style comes back with it (`_memo`). SOUND is not a write.
- The caps' picture (`ChordCaps`) is drawn again only when the key, the colour, the height or a chord's voicing changes (`voicing_of`, led from the chord heard: at most once a bar while the loop plays), and only within 9 m of the camera; the big screen only when what it shows changes (`GearScreen.on_demand`).

## Elsewhere

- The chords, the progression REC writes, and writing notes over a track (`write_notes`): `src/music/CLAUDE.md`. The plug (`GearPlug`): `src/gear/CLAUDE.md`.
- The studio's back row it stands in: `src/studio/CLAUDE.md`.
