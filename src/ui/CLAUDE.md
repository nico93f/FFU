# `src/ui/`: the HUD and the core groovebox

Loaded when you work under `src/ui/`, after the root `CLAUDE.md` and `src/CLAUDE.md`.

## Layout

  - `ui/` — `Hud` (with `PointedPlate`, the plate naming the part under the pointer), and the core groovebox as you play it when seated at the booth. Instruments reuse its encoders (`Dial`, `ParamDial`, `NumberDial`, `PickDial`, `DialBank.build`), `LiveKeys` and the flat drawing helpers in `Gear` for their screens. `GrooveboxPanel` is the Control (input, and what each button does). Around it: `PanelLayout` (where everything is; each pressable thing is a `Spot` with an id), `NoteGrid` (what the pads stand for and do), `DialBank` with `Dial`, `ParamDial`, `NumberDial` (the encoders, built from the engine's description), `LiveKeys` (the computer keyboard as a piano), `SongShelf` (load, new, save), `SongPicker` (the list of songs over the game, from anywhere), and the drawing: `PanelPainter`, `DisplayPainter`, `PadMatrix`, `Gear` (the look).

## Gotchas

- The pads of a synth track are not drawn every frame, only when what they show has changed. That is decided by `PadMatrix._state()`: anything new that the pads show has to be added to it, or the pads will lag behind.
- With `KEYS` on (the computer keyboard as a piano) the letters A to K and the row above are notes, and the panel swallows them before anything else sees them. Anything that must work while playing needs a key outside those: that is why the effect is also on B and getting up also on Esc.
- A `RefCounted` object that keeps dials whose functions are its own keeps itself alive for ever, and Godot then reports "resources still in use at exit", which the tools treat as an error. Give such dials static functions (`DrumKnobs`), or keep them on a node.
- The hints are written once a drawn frame, and with a crowd a physics frame can come first: a test that reads them waits for them, as for anything else.
- On foot the hint is one line since iteration 12: what the hands can do and `TAB  god mode` (with "click to look around      WASD  move" in front while the pointer is free). Every other key of the playground is named in the god mode panel, beside its entry (`main.god.says(id)`): `src/god/CLAUDE.md`.
- At a piece of gear a second line (iteration 17, package A: `Hud.set_pointed`, `pointed()`) names what the pointer is on and its value ("CUTOFF  5.00 kHz", `Focusable.pointed()`), in a plate of its own edged in warm light, at the foot of the picture in the middle (an instrument's screen and words are at the top of its view; the sidekick's box is at the top or the side at every instrument), under the hint while the pointer is down at the foot (`set_pointed(text, clear_of)`, `_covers`: the pointer's place is `main.pointer.mouse`), and at the booth, whose faceplate fills the foot, under the hint always (the label is the HUD's child after the faceplate, so that it lies over its top edge). Its place is worked out from the label's size when its text or side changes (`_place_pointed`), not after a layout. Tests read `hud.prompt()` for the keys and `hud.pointed()` for the part: the hint line itself is unchanged. The booth's faceplate keeps the control under the pointer (`GrooveboxPanel.hovered`, from its own mouse motion) and names it (`pointed()`); `GearPointer` outlines it.
- Since iteration 17's package D the plate is `PointedPlate` (drawn by code, its size from the font at once: `needs()`), with what the part does and how to work it at the right of the name, two small lines stacked (`set_pointed(text, clear_of, about)`, the words from `GearWords`: `words/CLAUDE.md`), so that it is no taller than the name alone made it (45 pixels of 720); `hud.pointed_about()` is what it says of it. It measures itself against the viewport's width, which headless is not the game's: a test of its width makes one out of the tree (1,280 pixels, `tests/test_gear_words.gd`). The booth's faceplate says the key of its control with `about()` (an encoder by its parameter, the rest `booth/` and the spot's id).

## Elsewhere

- The sidekick's dialogue box is drawn on the HUD (its first child, under everything else), so F1 hides it with the rest: `src/guide/CLAUDE.md`.
- The god mode panel is the HUD's child too (F1 hides it, and `Hud.god_entries` is F1 as a switch in it); it is drawn with `Gear` in a look of its own (`GodLook`): `src/god/CLAUDE.md`.
- Driving the flat groovebox in a screenshot run (`tap=track:9`, `key=M`, the ids in `PanelLayout`): `tools/CLAUDE.md`; its tests press by id: `tests/CLAUDE.md`.
