# `src/gear/drums/`: the drum machine

Loaded when you work under `src/gear/drums/`, after `src/gear/CLAUDE.md`, which tells what the drum machine is, its layout (its classes are listed there, under `gear/`) and how it is driven in a screenshot run (`drums`, `studio_drums`). Its own gotchas moved here from that file, line for line, in iteration 17's package C.

## Commands

  - Its face square on (iteration 17, package C: `DrumMachine._face`): `tap=studio_drums/section:1` moves in on THE SCREEN, square to the screen itself (its sections, from 0: THE CARTRIDGE, THE SCREEN, THE DRUM'S KNOBS, THE WHOLE KIT, THE BEAT, PADS SHOW, PLAYING: the near row), `key=Escape` or `rtap=studio_drums/section:1` back out.

## Gotchas

- Its REC (R) records its voice knobs as well as its hits (iteration 16, package E): a knob of the chosen voice turned while the loop plays is written into the section as that drum's change. The whole machine's knobs (tempo, swing, the roll's rate, the fill's length) are globals outside the master's groups and never recorded.

- A press on one of the drum machine's step pads is decided when it ends: short and still takes the hit away, long chooses it, moved is a drag. A test or a screenshot run that wants to keep a hit must not tap its pad. A hit put or changed there while the loop plays is heard when the playhead gets to it, not as it is put (the user's call); stopped, the pad sounds it at once (`StepHand.hear`).
- Its face (iteration 17, package C) is square to the deck (`body.deck`): every row of pads and knobs at one size. The screen stands 49 degrees up from the deck, so from square on its lettering is two thirds as tall as it is wide: moved in on (THE SCREEN) it is square. The slot and its WRITE button stand over the far row of knobs from square on and hide the start of THE VOICE (as `LabelHeights` finds, the slot's DRUMS lettering seen edge on): for the faces laid out again (the cartridge on the face, top left), not for the camera.
