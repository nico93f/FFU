# `src/gear/rack/`: the rack

Loaded when you work under `src/gear/rack/`, after `src/gear/CLAUDE.md`.

## What exists

From iteration 5, cartridges (`docs/specs/05-cartridges.md`):
Package F added **the rack** (`src/gear/rack/`, `main.rack`): a cabinet against the back wall behind the left-hand ramp's section, a shelf for each of the party's four instruments (drums at the bottom, then bass, keys, lead) and a slot on each for every one of eight sections. Cartridges go in as objects (dropped in front of a section, or with the pointer while working it), and playing, it pours each section into the instruments on its bar line (`hand_over` with `restart`); an empty slot carries on what came before, a STOP silences a part. It lights what plays, with a marquee of the sections on top, is kept in `user://rack.json`, and its song can be written out for `tools/render.sh`. See "As built by package F" in the spec.

## Layout

- `gear/rack/` is the rack: `Rack` (the instrument, the hands on foot, keeping it), `RackSong` (the arrangement: what a row plays in a section, the file, the song of sections), `RackTransport` (playing it by handing sections over on bar lines), `RackSlot` (a `GearSlot` that catches only what the rack sends it), `RackBody` (the cabinet, its lights and buttons as one mesh, one multimesh and one pad field), `RackHold` (the cartridge in the hands while working it).

## Commands

  - The rack is `rack`: `--arg rave-place=rack --input 20:interact` (in `res://dev/rave.tscn`) stands the player in front of its middle, in the stand's back left corner, and works it (without `interact` they stand there on foot; a step of `move_left` or `move_right` first is another section). Its ids: `tap=rack/play`, `rack/loop`, `rack/section:2` (section 3), `rack/bars:2:4` (its length), `rack/stop:1:3` (rows 0 drums, 1 bass, 2 keys, 3 lead), `rack/slot:3:6` (take the cartridge there into the hands; with one in the hands, any slot of section 7 puts it into its own row there), `hover=rack/slot:3:6`; keys `key=Space`, `key=3` (section 3), `key=L`, `key=Tab`. In `res://dev/rave.tscn`, `--arg rave-rack=demo` fills it with a small song of found cartridges, `--arg rave-rack=play` plays it too (`play:3` from section 4: needs `--realtime`), `--arg rave-rack-song=res://.shots/rack/demo.json` writes its song as sections for `tools/render.sh --song`, and `--arg rave-view=rack|rackfloor` looks at it. With `--arg "rave-hand=Night drive Rhodes" --input 3:grab,40:interact` as well the player works it with that cartridge in the hands.

## Gotchas

- The rack's slots (`RackSlot`) catch only what the rack sends them: the slot of the cartridge's own row in the section it is held over when it leaves the hands (`Rack.sending`), or the one clicked while working the rack. A cartridge knocked against the rack does not go in; a test puts one in with `slot.insert(thing)` or drops it with the real `let_go` action in front of a section.
- The rack plays by handing sections over (`hand_over`, one at a time, the next one asked for at the start of a section's last bar) and holds the tracks that change until it lands. An instrument's own slot whose track the rack has on its way now waits for it (`GearSlot._queued`) instead of failing. A test of the rack waits for `rack.transport.moved_on`, never for a time.
- `Rack.save_path` is `user://rack.json` in the game and empty (nothing read or written) in screenshot runs and headless games; a test that checks keeping it sets it to a file under `res://.shots/tests/` and puts it back. H leaves the rack's cartridges where they are (`GearSlot.keeps`).
- Focusing on the rack with a cartridge in the hands brings it along into the rack's hands (`Focusable.takes_from_hands`); anything else is still tossed over the shoulder. `Main` chooses the nearest gear by `Focusable.how_far` (the rack is as near as its front, wherever along it the player stands).
- `Grabber.prefer` may name what F takes instead of the nearest thing in front: the rack uses it for the cartridge the player looks at. Something else that wants it has to share it.
- Working the rack, the number keys go to sections: the laptop's effects are not on them there (they are on foot and at the laptop).

## Elsewhere

- The slot every instrument has (`GearSlot`: WRITE, naming, a stage instrument's slot): `src/gear/CLAUDE.md`; a cartridge caught and poured: `src/cartridges/CLAUDE.md`.
- `Grabber`, whose `prefer` the rack uses: `src/props/CLAUDE.md`.
