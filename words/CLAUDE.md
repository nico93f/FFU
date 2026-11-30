# `words/`: what every control does, in plain words

Loaded when you read or edit a file under `words/`, after the root `CLAUDE.md`. The code that reads it is `GearWords` (`src/gear/gear_words.gd`); the plate that shows it is `PointedPlate` (`src/ui/`).

## What exists

Iteration 17's package D (`docs/specs/21-instruments-anyone-can-read.md`, "As built by package D"): `instruments.txt`, one plain line for every control of every instrument and every knob of the engine, what it does and (after ` | `) how to work it, shown beside the name and value on the plate at the foot of the picture while the pointer is on the control, and on the synthesizer's SHAPE page in the page's own line (the knobs). The words are placeholders, plain on purpose: the user rewrites them in their own voice (memory: plain text, the user writes the voice). The game reads the file itself, once, the first time a line is asked for: edit, save, start the game (or, in a running game, the god mode panel's MUSIC, "At the instruments", READ: `gear.words.read`); nothing else to run. The same section's "What each control does" (`gear.words`, on) takes the words away.

## The format

- `[heading]` then `name: what it does | how to work it`; `#` starts a note; blank lines are free. A heading is an instrument (`synthesizer`, `drum machine`, `lug`, `chord bar`, `crank`, `bop pot`, `studio laptop`, `party laptop`, `master`, `fader`, `rack`, `booth`: `GearWords.INSTRUMENTS`, by class) or a kind of sound whose names are the engine's parameters (`whole song`, `stage strip`, `every track`, `every drum`, `kick` ... `cymbal`, `synth sound`), or `every instrument` (the red button, MUTE, SOLO, WRITE, TAKE BACK) and `how` (`knob`: how to work any knob whose line does not say).
- A name is a part's id or an engine parameter's name. `step` stands for every `step:N` (and `step:N:M`), `mode:2` for that one, `filter:*` for every `filter:N` where `filter` alone is another part (the party laptop's FILTER key and its strips' filters). A name not under its heading is looked for under the next: a kind of drum, then `every drum`, then `every track`; `synth sound`, then `every track`; an instrument, then `every instrument` (`GearWords.line_of`).
- An engine parameter's key is its kind of sound and its name (`GearWords.param_key`): a knob on any instrument, the booth's encoders, SHAPE's knobs, the master's. The stage's 80 strip knobs are five lines (`drums1_fader` is `stage strip/fader`), the matrix's four routes three (`mod1_source` is `synth sound/mod_source`).

## Commands

- `tools/test.sh --only gear_words`: the file reads clean (every line a name and words, no name twice under a heading, each part at most `GearWords.LONGEST`, 72 letters), every engine parameter has a line, every part of every instrument in the game (every big screen's pages up) and every control of the booth has one, every line is a control that is there, the plate shows it beside the name and fits the picture.

## Gotchas

- A new part, a new instrument or a new engine parameter needs a line here, or `tests/test_gear_words.gd` fails naming it (`synthesizer step:3 (synthesizer/step:3)`); a part taken away leaves its line unread, which fails it too. The spots of a touchscreen page that says what is under the pointer itself (the synthesizer's NOTES, SOUNDS and SHAPE, the studio laptop's ARRANGE: their instrument's `_names` says "" of them) need none, but SHAPE's knobs, which are engine parameters, have theirs.
- A new kind of drum in the engine is a heading of its own here and a word in `GearWords.DRUMS` (so that it falls back on `every drum`); a new instrument class a line in `GearWords.INSTRUMENTS`, or its heading is its class in words.
- A line is read once a game (`GearWords` keeps the table in a static): a test or a tool that writes the file calls `GearWords.forget()`. An exported game will have to include `words/*.txt` (as `*.json` for the songs), or it shows no words.
- A colon followed by a space ends the name: the words may hold colons, the name may not hold ": ". `|` divides what it does from how; there is only one.
