# Iteration 17: instruments anyone can read

Started 2026-11-29 on the user's word, while they are away (their words in full in `docs/vision.md`, "No more hands at the instruments, and instruments anyone can read"). Runs beside iteration 15's F and iteration 16's B; iteration 15's H (the kickoff tutorial) waits for this iteration's design, since it teaches the instruments.

## What the user said

"I love how they look like hardware, but two issues right now. One is the fingers and the hands of the player ... They are already a bit buggy. And also I don't like it. It was funny at first when it was just like stretching their fingers to touch stuff, but now it's just a problem. We should completely disable that. We should let the players just to use their mouse and touch knobs, etc. The other issue is that complex instruments have a lot of knobs and it's not very clear what each of them does. You can even see the label at certain angles. It's just a problem. We need to make the interface of the instruments much easier to see, to understand and to use, even for real pros. Like real producer and real DJs. Or maybe we need like a simplified version and a full version that you can easily toggle or something like that."

## Rules

- The instruments keep looking like hardware ("I love how they look like hardware").
- Every control is reached with the mouse pointer alone; the part under the pointer says so.
- Readable for a beginner and quick for a producer or a DJ, at the user's 3440 by 1440 and at 1280 by 720.

## Packages

### A. The hands off (now)

- [ ] The player's hands, arms and fingers no longer reach for parts at any instrument (the studio's, the stage's, the booth, the laptops, the master, the fader, the easy machines): the pointer alone presses. The part under the pointer lights up and the hint line names it and its value. The code is kept behind one switch (a god mode entry, off), so it can come back; tests that counted fingers test the pointer instead.

### B. A design pass (now, pictures for the user)

- [ ] How the instruments become easy to see, understand and use: research what makes dense hardware and plugins readable (Ableton Push, Elektron boxes, the Polyend Play+, Serum and Vital, and games and VR music apps that use instruments in a 3D world), then pictures of the synthesizer and the drum machine (the densest) and one easy machine, today beside the proposal, covering: how the camera frames an instrument when focused (square on, never at an angle), how labels read (size, facing, contrast), what the pointer shows on a part (its name, its value, one line of what it does), and the user's own idea: a simple face and a full face, toggled. With the choices the user must make, drawn both ways.

#### Design pass (2026-11-29)

Pictures only, waiting for the user's reaction: `auditions/2026-11-29-readable-instruments/` (`01` to `12` PNGs, the words in `designs.md`, drawn by its `make.py`; also on the listening page). Today's pictures are screenshots at 1280 by 720 and 3440 by 1440: the camera looks down at the faces, so their far rows lean away (the drum machine's knob names 6 or 7 pixels tall, the knobs crescents), a neighbour's parts are in the picture and the slots are cut off. The proposal: the camera square to a focused instrument's face, the face filling the screen at any shape, a click on a section's name moving in on it; every group of parts on a plate with its name in its colour, a lit strip over every knob (its name and value), no letter under 10 pixels tall at 1280 by 720, the same things in the same places on every instrument (the info strip along the top, the cartridge top left, the face switch top right, PLAY, REC and LENGTH bottom left, MUTE, SOLO and WIPE bottom right); the part under the pointer lit, and the info strip saying its name, its value, one line of what it does, a picture of its effect and how to work it; a SIMPLE / FULL switch on every real instrument, SIMPLE being the full face's most used real parts, big, in plain words with their real names under them (the synthesizer's six: BRIGHT, FADE IN, TAIL, GRIT, ECHO, SPACE; the drum's four: SOUND, LOUD, PITCH, TAIL); the SHAPE page laid out by the sound's path, two sections open and large; an easy machine one face (the Lug drawn from package F's approved face). Three choices put to the user, each drawn both ways: (A) one switch for the game or one on each instrument (the agent's pick: one on each); (B) the pointer's words on the instrument or on a tag by the pointer (pick: on the instrument); (C) a simple knob one real knob or a macro (pick: one real knob). The build foreseen: C the camera square on (first, alone), D what the pointer shows, E the faces re-laid and F SIMPLE and FULL (together, an instrument at a time), G the SHAPE page by the sound's path (after iteration 16's B). The build waits for the answers.

### C onwards. The build, after the user has seen B

## Status

- 2026-11-29: written; A and B started (one Opus agent each).
