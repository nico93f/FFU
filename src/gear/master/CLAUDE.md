# `src/gear/master/`: the studio's master

Loaded when you work under `src/gear/master/`, after `src/gear/CLAUDE.md`.

## What exists

From iteration 14, from a loop to a song (`docs/specs/18-from-a-loop-to-a-song.md`):
Package A put **a master for the studio's song** in the studio (`MasterBox`, `main.studio.master`): a long box on a low table in front of the sofa (`Studio.MASTER_AT`), worked sitting on the sofa, in the sweet spot between the two monitors. Thirteen knobs (FILTER: CUTOFF, RESO; ECHO: TIME, REPEATS; REVERB: SIZE, DARK, LEVEL; TAPE: WOW, FLUTTER, DRIVE, HISS, CRACKLE; VOLUME), each the engine's own master parameter of the studio's song, saved with it; eight STARTING POINTS in one press (PLAIN and a genre's master each: lo-fi, boom bap, dub, house, techno, synthwave, drum and bass, `MasterBook`), which set every knob but the volume; BYPASS held to hear the song through a plain master; PLAY; a readout and a VU meter. Sound only: nothing in the world follows it. See "As built by package A" in the spec, with every id and key.

## Layout

- `gear/master/` — `MasterBox` (the instrument: the starting points, the knobs' dials, BYPASS, the readout's words, its god mode entries), `MasterBody` (the table, the box, its parts, the bridge with the readout and the VU meter, the lights), `MasterBook` (the starting points as data: each genre's song's master, what the factory added, what the game added; `values_of`, `find`, `nearest`).

## Commands

  - The master is `master`: `--arg chords-bench=none --arg chords-go=20:master res://dev/chords.tscn` sits the player at it, `--arg rave-place=0,0,17.0,180 --input 20:interact res://dev/rave.tscn` from in front of its table, and from the door `5:look=1122x0,10:move_forward+,100:move_forward-,115:interact`. With a loop to master: `--arg rave-studio-song=res://auditions/2026-11-27-factory-lofi-boombap-dub/songs/late-train.json` (the factory's lo-fi loop as made in the studio, playing). The clip `.shots/clips/studio-master.mp4` is `tools/clip.sh --name studio-master --seconds 22 --from 0.25 --clean --arg alien-seed=3 --arg rave-studio-song=res://auditions/2026-11-27-factory-lofi-boombap-dub/songs/late-train.json --arg rave-place=0,0,15.4,180 --input 5:move_forward+,50:move_forward-,70:interact,340:key=2,640:wheel=master/cutoff*-3,670:wheel=master/cutoff*-3,700:wheel=master/cutoff*-3,730:wheel=master/cutoff*-3,880:key=B+,1000:key=B-,1100:key=Tab res://dev/rave.tscn`. `tap=master/start:1` is LO-FI (`start:0` PLAIN to `start:7` DRUM AND BASS, or `key=1` to `key=8`), `wheel=master/reverb_time*3` turns a knob (its id is the engine's name: `cutoff`, `resonance`, `echo_time`, `echo_feedback`, `reverb_time`, `reverb_damp`, `reverb_level`, `tape_wow`, `tape_flutter`, `tape_drive`, `tape_hiss`, `tape_crackle`, `volume`; a drag is `tap=master/cutoff+,move=...,tap=master/cutoff-`), `tap=master/bypass+` and `-` hold BYPASS (`key=B+`, `key=B-`), `tap=master/play` (`key=Space`) plays. `key=Tab` looks out through the glass; `key=E` or Escape gets up.
  - Its face square on (iteration 17, package C), leaning 0.3 rad towards the readout that stands up behind the knobs: `tap=master/section:0` moves in on THE KNOBS, `section:1` on STARTING POINTS (with PLAY, REC and BYPASS); `key=Escape` backs out (a second Escape gets up).
  - The god mode panel's MUSIC page has a folded section, "The studio's master": `master.start` (a choice, 0 PLAIN to 7), `master.bypass`, `master.rec` (iteration 16, package E: its REC), and a slider for every knob, `master.cutoff` ... `master.volume`, from 0 to 1 along the knob's travel.
  - Its REC (iteration 16, package E: `tap=master/record`, or `key=R`), half of PLAY's place at the left of the starting points: the master's knobs turned while the song plays are recorded into the section (it arms the song's own knobs, `SongPlayer.arm([-1], on)`); `master.is_recording()`.
  - `tools/test.sh --only the_master` writes the factory's studio loops dry and through their genre's master, and the house loop through every starting point, to `.shots/tests/master/` for `tools/render.sh`.

## Gotchas

- A starting point is "lit" only while the song's master is it exactly (`MasterBook.find`, worked out when the song's `revision` moves); a knob turned since, and the one it came from is half lit and the readout says "HOUSE, MADE YOURS". A song loaded is said to come from the nearest starting point if it is near enough (`MasterBook.nearest`, `NEAR`). Nothing about it is saved: the song holds only the knobs.
- BYPASS plays the plain master on the engine (`SongPlayer.hear_param`) without the song taking it: `get_param` and the file still say the song's own, and letting go gives it back. A knob turned while BYPASS is held is heard at once (its `set_param` reaches the engine), the rest stay plain until it is let go. Leaving the master lets go of it.
- The god mode sliders and a starting point set the master's knobs with `set_param`: never recorded, whatever REC says; only a knob turned at the box is (its `ParamDial`, iteration 16's package E). The master's CUTOFF recorded is the master filter's change, which ARRANGE draws on its FILTER lane as stretches that open and close (`SectionLanes`), not as a knob's line: a stretch drawn there over it writes the lane's own shapes in its place.
- A starting point never sets the volume (the factory left it out of its takes too). The engine has no return level for the echo: the master's echo is TIME and REPEATS; how much goes into it is each track's send.
- A section's FILTER lane (`SectionLanes`) opens to the song's cutoff, and every lane lets go of its knob where the song has it: a starting point pressed later, or a knob turned, takes them along (`SongPlayer.lanes_follow_knobs`, on for the studio's song since iteration 14's package B). The lanes of the master's knobs (`KnobLanes`, the MASTER row on ARRANGE) are the song's changes like any other, and BYPASS (`hear_param`) is heard under them: a section that holds the reverb's level holds it through BYPASS too.
- At the party a song with a master filter makes `Music.filter_open` less than 1, and the hall's fog and darkness follow it (`src/room/`): a studio song saved with the lo-fi master and played from the list darkens the hall a little, as the shipped lo-fi song always has. Parked with the FX rework (the user, 2026-11-29: the sound's effects and the world's may be one thing); not changed.

## Elsewhere

- The sofa it is worked from and the studio's places: `src/studio/CLAUDE.md`.
- The engine's master parameters (`tools/render.sh --describe`, group master, echo, reverb, tape): `audio/CLAUDE.md`; the tape's drive (`tape.rs`).
- The booth's flat panel has the party song's master (`MASTER`): `src/ui/CLAUDE.md`.
