"""The words of designs.md that are not on the pictures."""

INTRO = """\
Iteration 15's package F, the design pass: the four easy machines redesigned as inputs plugged into the real instruments, sending them notes. Pictures for you to react to on your phone before anything is built. Look at them in order, 01 to 07. Nothing here is decided.

Your words this answers: "we need better UX for the Bop Pot to make very easy to understand what's doing, in fact we need a redesign in all easy instrument probably to make them feel more like a midi interface plugged to the real instrument just sending notes to it"."""

SHARED = """\
- **What it is plugged into, lit.** A plate says INTO SYNTH 1 (or 2, 3, DRUM MACHINE), in that instrument's colour: SYNTH 1 blue, SYNTH 2 teal, SYNTH 3 violet, the drum machine red. The machine's rim glows the same colour. A SEND light flashes on every write.
- **The jack and the cable** (package E makes the cable real). Light runs down the cable each time the machine writes. At the other end the instrument says FROM LUG.
- **Three lamps.** AS SENT (the instrument plays what was sent), OLD CHORDS (the song's chords changed since: press again to write over them), CHANGED ON SYNTH 1 (you edited it there by hand). The pot has two: drums have no chords.
- **Two marks, the same everywhere.** Orange is a note changed by hand on the instrument (the colour of your hands). A dashed white box is what the next press writes over.
- **Plug it into another instrument** and the machine takes that one's name and colour."""

STUDIO = "The studio from above, the window at the top: the Lug's cable lit, the other three there but quiet. Under it the two ends: the Lug's plate and lamps, and SYNTH 1's input with FROM LUG and the notes it got."

SMALLER = """\
- **The pot aims by holding a blob**, as today, made loud: the held blob wakes up and is ringed in white, the others shut their eyes, the lip screen says what the turn writes. The other way: an AIM switch (ALL, BOOM, TAK, TSS, SHAKE) that stays where you put it.
- **Blobs with eyes.** Awake means "the next turn writes me". A bit of life in the pot.
- **The Chord Bar's buttons become little screens** (dream hardware: a keyboard in every button), so they get taller.
- **The Crank's paper roll** becomes its main window; the pin drum, smaller, still shows what turning plays.
- **The words**: INTO and FROM on the plates; AS SENT, OLD CHORDS, CHANGED ON; NEXT TURN OF BUSY WRITES.
- **The drum machine's colour**: red, like the kick."""

LOOKED_AT = """\
- **Ableton Live 12's MIDI generators** write into the clip's time selection, or the whole loop if there is none, over the notes there. With Auto on they write as you turn; with it off they wait for Generate. Taken: the dashed box (what the next press writes over), and choice B.
- **Novation Launchkey MK4's Chord Map**: press a chord pad and the screen shows the chord's name and its notes on a keyboard. Taken: keys on every chord button, as you asked.
- **Novation Circuit Tracks**: each track has a colour, and the pads, knobs and buttons light in it in every view. Taken: every machine lit in the colour of what it is plugged into.
- **Teenage Engineering OP-1 and OP-XY**: the knob's colour is the colour of what it changes on the screen; an OP-XY track can play an outside synth over MIDI. Taken: colour as the link; an input as a track that sends.
- **Arturia KeyStep, and every MIDI box**: a light that blinks with each note sent. Taken: the SEND light, and light running down the cable.
- **Polyend Play+ and Elektron**: act on the tracks you select; hold a step and turn a knob. Taken: hold a blob and turn BUSY, shown.
- **Player pianos**: the first piano rolls were paper with holes. Taken: the Crank's punch roll."""

MAKE = """\
`make.py` draws every picture (SVG and PNG) and writes this file and `batch.json`; edit `machines.py`, `pictures.py`, `kit.py` and `words.py`, not the outputs. `make.py --today` first crops the screenshots of today's machines into `today/`, from runs of `tools/shot.sh` kept in `.shots/f-design/` (the house loop in the studio, a seed of 3, `--realtime`, frame 200):

- Bop Pot: `--arg rave-place=4.5,0,23.0,0 --input 20:interact,60:key=3,120:tap=pot/blob:2+`
- Lug: `--arg rave-place=-4.5,0,22.8,0 --input 20:interact,60:tap=lug/groove:1`
- Chord Bar: `--arg rave-place=-2.3,0,22.9,0 --input 20:interact,60:tap=chord_bar/rhythm:3`
- Crank: `--arg rave-place=2.3,0,22.9,0 --input 20:interact,60:key=C+`

each with `tools/shot.sh --realtime --out .shots/f-design/NAME --frames 200 --arg alien-seed=3 --arg rave-hud=hidden --arg rave-studio-song=res://factory/categories/studio-loops/songs/house-loop/loop.json ... res://dev/rave.tscn`."""
