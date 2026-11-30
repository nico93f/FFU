# `src/gear/pot/`: the Bop Pot

Loaded when you work under `src/gear/pot/`, after `src/gear/CLAUDE.md`.

## What exists

From iteration 6, easy instruments in the studio (`docs/specs/08-easy-instruments.md`):
Package C built **the Bop Pot** (`src/gear/pot/`, `studio.pot`, `pot` to the tools) at `POT_AT`: four jelly blobs (BOOM, TAK, TSS, SHAKE) slapped in and out with a flat hand, BUSY 1 to 5 for all or one, FEEL, STYLE (lo-fi, house, boom bap, breaks), KIT, the FILL mushroom and rings of lights, playing the studio's eight drum tracks from grooves written by hand (`grooves/`, `tools/make_grooves.py`), every change heard at once where the bar is (NOW) or on the next bar line (BAR, its switch); the studio's drum machine is its pair. See "As built by package C" there.

Since iteration 15's package B (`docs/specs/19-real-instruments-easy-inputs.md`) it is an input plugged into the studio's drum machine (`pot.plug`, `writer.plug`): it writes that drum machine's eight drums (or the held blob's alone, with BUSY) over what is there, as it always did with `put_note`, and reads them back (a blob changed on the drum machine says OWN until the pot writes again). Its tracks are the plug's, each blob's known by `Track.part_id` (`writer.tracks_of`, `drums()`), so package E's cable can plug it into another drum machine. See "As built by package B" there.

## Layout

- `gear/pot/` is the Bop Pot: `BopPot` (the instrument), `PotWriter` (what it writes into the song, on the bar line, and what it reads back: a blob's BUSY, EMPTY or OWN), `GrooveBook` (a style's grooves), `PotBody`, `PotBlob` (a jelly dome, `GearPart.flat`: slapped with the whole hand), `PotKnob`, `PotLights`; `pot/shaders/`.

## Commands

  - The Bop Pot is `pot`, in the studio's back row: `5:look=1122x0,10:move_forward+,95:move_forward-,97:move_left+,159:move_left-,161:move_forward+,235:move_forward-,250:interact` walks from the door round the sofa and focuses on it (or `--arg rave-place=4.5,0,23.0,0 --input 20:interact` in `res://dev/rave.tscn`). `key=3` is BUSY 3, `key=Space` play, `tap=pot/blob:0` slaps BOOM (`blob:1` TAK, `2` TSS, `3` SHAKE; `+` and `-` hold it), `key=A+,key=5,key=A-` turns BOOM alone to 5, `wheel=pot/blob:2*-2` turns TSS down two, `tap=pot/style:1` house, `tap=pot/feel:2` lazy, `tap=pot/kit`, `key=Enter+` holds the fill. A change is heard at once; `tap=pot/lands:1` or `key=B` switches to BAR, where it lands on the next bar line (`--realtime` to see that). `--arg rave-pot=hidden` does not draw it.

## Gotchas

- The Bop Pot writes its changes at once by default (NOW: `put_note` and `remove_note` step by step, `apply_kit`, `set_param`); on BAR (`pot.writer.at_once` false) it hands all eight drum tracks over at once, and while one of them is in another handover (a cartridge slot on the studio's drum machine) the change waits for that one to land. A test of the pot on BAR waits for `pot.writer.is_waiting()` to be false, never for a time; a slap (a mute) is at once either way.
- The pot keeps no beat of its own: what each blob plays is read back from the song (`PotWriter.heard`: a BUSY, `EMPTY` or `OWN`), so a hit changed anywhere shows on it at once. A groove that differs from the book in one velocity is OWN. (This OWN is a blob's reading, the drum machine's own beat; it is not the CHORD PROGRESSION part's OWN, which went in iteration 15's package B.)
- What the pot writes, and reads, are the drums of the drum machine it is plugged into (`writer.drums()`, `tracks_of(blob)`, by `Track.part_id`), never `song.drum_tracks()`; `GrooveBook.plays` and `level_of` take a blob's track indices. A kit goes on the plug's set (`apply_kit(kit, set)`).

## Elsewhere

- Its grooves are made by `tools/make_grooves.py` into `grooves/`: `tools/CLAUDE.md`.
- A `flat` part gets a whole hand (`GearHands`) only with the hands on in god mode (off since iteration 17's package A: the pointer alone): `src/gear/CLAUDE.md`.
- The studio's back row it stands in (no way round it, played from in front): `src/studio/CLAUDE.md`.
- Handovers, and the chords the studio's parts follow: `src/music/CLAUDE.md`.
