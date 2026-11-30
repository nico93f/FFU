# `src/gear/crank/`: the Crank

Loaded when you work under `src/gear/crank/`, after `src/gear/CLAUDE.md`.

## What exists

From iteration 6, easy instruments in the studio (`docs/specs/08-easy-instruments.md`):
Package G built **the Crank** (`src/gear/crank/`, `main.studio.crank`): a music box at `CRANK_AT` whose crank, turned, plays the chord of the moment as an arpeggio on the studio's lead, in a shape, rate and range, or from pins set on its drum; it plays through the engine's **lane** (a second pattern a track plays instead of its own while held, exact to the sample: `SongPlayer.set_lane`, `hold_lane`), and REC writes what is turned into the lead's chord part. See "As built by package G" there.

Since iteration 15's package B (`docs/specs/19-real-instruments-easy-inputs.md`) it is an input plugged into SYNTH 3 (`crank.plug`): its REC is SYNTH 3's own (`music.arm`), and what is turned with it is written into SYNTH 3's track as plain notes, a beat at a time, over what was on those steps; a change of the chords afterwards moves nothing (its card says OLD CHORDS: REC AND TURN). OWN is gone. See "As built by package B" there.

Since iteration 15's package F (page 04 of `auditions/2026-11-29-easy-inputs/`) its synthesizer's loop is a paper roll on a board standing over the back of the box (`CrankRoll`): the loop once, the song's chord over each bar, a hole a note (dark: the synthesizer had it; lit in its colour: punched in the last turning with REC, `crank.punched`; orange: changed there by hand), rolling by as the loop plays under the PUNCH, which drops onto the paper while the synthesizer's REC is on; between two wooden rollers; under the paper the lamps and TAKE BACK (`PlugPanel`). The drum in the glass case is captioned PIN DRUM: WHAT TURNING PLAYS. The CHORD PROGRESSION part went. See "As built by package F" there.

## Layout

- `gear/crank/` is the Crank (iteration 6, G): `Crank` (the instrument: turning, the lane, REC), `CrankArp` (the arpeggio as data, written as a `ChordPart`), `CrankBody`, `PinDrum` (the drum, its pins and the comb, as MultiMeshes), `CrankLook`, `CrankRoll` (the paper roll, package F).

## Commands

  - The Crank, in the studio, is `crank`: `--realtime --arg rave-place=2.3,0,22.9,0 --input 20:interact,25:key=C+ res://dev/rave.tscn` stands the player at it, focuses and holds C (turning it; `key=C-` lets go). Its ids: `crank` (the handle: press and `move` round, or `wheel=crank/crank*3`), `shape:0` to `shape:5`, `rate:0` to `rate:4`, `range:1` to `range:3`, `sound:0` to `sound:3`, `gate`, `swing`, `play`, `record`, `wipe`, `progression:N`, and `pin:ROW:STEP` (a place for a pin on the drum, found where that step stands now). `res://dev/crank_songs.tscn` (`--frames 2`) writes songs of its arpeggios to `.shots/crank/` for `tools/render.sh`; `--arg rave-studio-song=res://.shots/crank/lofi-up-8.json` gives the studio one.

## Gotchas

- A sound the Crank puts on the lead (its SOUND buttons, the music box on a new song's first turn) comes with a level of the Crank's own (`LEVELS_DB`, dB from the patch's level, measured with its first arpeggio: iteration 14, package A); the music box came in 5 dB over the mix before. A new sound in `SOUNDS` needs a line there (`tests/test_studio_levels.gd` asks for every one), or it plays at its patch's level.
- The Crank writes its synthesizer only while that one's REC (`music.records(track)`) is on and it turns, through its plug, a beat at a time (`_write_take`: the lane's notes on the steps taken, the rest of the track kept; a track shorter than the lane is made as long first, repeating what it had): a test waits for the steps it needs, never for a time. Its drum shows what turning plays while the player is at it, and the synthesizer's own notes (whoever wrote them) only from elsewhere.
- Dragged, the crank turns by how far the pointer goes round its post, measured where the ray under the pointer meets the arm's plane, from wherever it was pressed; its `angle` counts from where it started. The handle's touch point (`point_of("crank")`) is the top of its knob, which that plane sees about half a radian round the post from the arm: a test that presses there and aims its drag at `angle + step` moves the pointer a sliver a frame (it is the same sliver each time). Press the handle where it meets the arm's plane, which is the crank's own angle, and turn it at a speed by the game's clock (`_grab_handle` and the drag in `tests/test_crank.gd`): the crank's speed is how far it went over the frame's `delta`.

- TAKE BACK: one turning with REC is one press (its beats are sent with the gesture `take:N`, `_take_run`, a new one each time the crank starts turning with REC or REC is pressed); taken back, the synthesizer's notes are as they were before it started.
- The roll's paper is a picture of the loop once, drawn again only when the notes change (`CrankRoll.state`), with repeat on: it rolls by moving where the picture starts (`uv1_offset`), so a frame of rolling draws nothing. The board's parts are found through the camera like any part (TAKE BACK is on it, leaning back 0.95 rad).

## Elsewhere

- A track's lane (`SongPlayer.set_lane`, `hold_lane`), which the Crank plays through: `src/music/CLAUDE.md`.
- The studio's back row it stands in: `src/studio/CLAUDE.md`.
