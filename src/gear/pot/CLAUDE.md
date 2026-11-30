# `src/gear/pot/`: the Bop Pot

Loaded when you work under `src/gear/pot/`, after `src/gear/CLAUDE.md`.

## What exists

From iteration 6, easy instruments in the studio (`docs/specs/08-easy-instruments.md`):
Package C built **the Bop Pot** (`src/gear/pot/`, `studio.pot`, `pot` to the tools) at `POT_AT`: four jelly blobs (BOOM, TAK, TSS, SHAKE) slapped in and out with a flat hand, BUSY 1 to 5 for all or one, FEEL, STYLE (lo-fi, house, boom bap, breaks), KIT, the FILL mushroom and rings of lights, playing the studio's eight drum tracks from grooves written by hand (`grooves/`, `tools/make_grooves.py`), every change heard at once where the bar is (NOW) or on the next bar line (BAR, its switch); the studio's drum machine is its pair. See "As built by package C" there.

Since iteration 15's package B (`docs/specs/19-real-instruments-easy-inputs.md`) it is an input plugged into the studio's drum machine (`pot.plug`, `writer.plug`): it writes that drum machine's eight drums (or the held blob's alone, with BUSY) over what is there, as it always did with `put_note`, and reads them back (a blob changed on the drum machine says OWN until the pot writes again). Its tracks are the plug's, each blob's known by `Track.part_id` (`writer.tracks_of`, `drums()`), so package E's cable can plug it into another drum machine. See "As built by package B" there.

Since iteration 15's package F it always shows its aim, as page 01 of `auditions/2026-11-29-easy-inputs/` draws it: the blobs the next turn of BUSY writes are awake (eyes open, painted by `jelly.gdshader`; every blob hands off, the held one alone, ringed in white: `BopPot.aimed`), the others asleep; the lip screen (`PotScreen`) says it (NEXT TURN OF BUSY WRITES ALL 8 DRUMS, TAK: SNARE AND CLAP); the rings are the drum machine's hits, one changed there by hand orange (`rings.gdshader`'s `by_hand`) and the rows of the awake blobs edged with a white dashed line (`aimed`); a blob with a hit by hand is tagged BY HAND; two lamps (AS SENT, CHANGED ON DRUM MACHINE: drums have no chords, `plug.chordless`) and TAKE BACK on a ledge at the far rim (`PlugPanel`); FILL moved to the right of the lip. See "As built by package F" there.

## Layout

- `gear/pot/` is the Bop Pot: `BopPot` (the instrument), `PotWriter` (what it writes into the song, on the bar line, and what it reads back: a blob's BUSY, EMPTY or OWN), `GrooveBook` (a style's grooves), `PotBody`, `PotBlob` (a jelly dome, `GearPart.flat`: slapped with the whole hand; eyes and a BY HAND tag on the four blobs), `PotKnob`, `PotLights`, `PotScreen` (the lip screen, package F); `pot/shaders/`.

## Commands

  - The Bop Pot is `pot`, in the studio's back row: `5:look=1122x0,10:move_forward+,95:move_forward-,97:move_left+,159:move_left-,161:move_forward+,235:move_forward-,250:interact` walks from the door round the sofa and focuses on it (or `--arg rave-place=4.5,0,23.0,0 --input 20:interact` in `res://dev/rave.tscn`). `key=3` is BUSY 3, `key=Space` play, `tap=pot/blob:0` slaps BOOM (`blob:1` TAK, `2` TSS, `3` SHAKE; `+` and `-` hold it), `key=A+,key=5,key=A-` turns BOOM alone to 5, `wheel=pot/blob:2*-2` turns TSS down two, `tap=pot/style:1` house, `tap=pot/feel:2` lazy, `tap=pot/kit`, `key=Enter+` holds the fill. A change is heard at once; `tap=pot/lands:1` or `key=B` switches to BAR, where it lands on the next bar line (`--realtime` to see that). `--arg rave-pot=hidden` does not draw it.

## Gotchas

- The Bop Pot writes its changes at once by default (NOW: `put_note` and `remove_note` step by step, `apply_kit`, `set_param`); on BAR (`pot.writer.at_once` false) it hands all eight drum tracks over at once, and while one of them is in another handover (a cartridge slot on the studio's drum machine) the change waits for that one to land. A test of the pot on BAR waits for `pot.writer.is_waiting()` to be false, never for a time; a slap (a mute) is at once either way.
- The pot keeps no beat of its own: what each blob plays is read back from the song (`PotWriter.heard`: a BUSY, `EMPTY` or `OWN`), so a hit changed anywhere shows on it at once. A groove that differs from the book in one velocity is OWN. (This OWN is a blob's reading, the drum machine's own beat; it is not the CHORD PROGRESSION part's OWN, which went in iteration 15's package B.)
- What the pot writes, and reads, are the drums of the drum machine it is plugged into (`writer.drums()`, `tracks_of(blob)`, by `Track.part_id`), never `song.drum_tracks()`; `GrooveBook.plays` and `level_of` take a blob's track indices. A kit goes on the plug's set (`apply_kit(kit, set)`).
- Every press that writes (BUSY, STYLE, FEEL, KIT, a slap on an empty blob, PLAY on empty drums) opens a press for TAKE BACK first (`PotWriter._begin`, `GearPlug.writing` with the pot's style, feel and BUSYs to give back) and closes it when it is written (`_kept`: NOW at once, BAR when the handover lands): the drums of the blobs it brought notes to are kept as sent (`plug.sent(tracks)`), the others' kept as they were, so a hit by hand on another blob stays orange; a kit or feel alone is `plug.done()`. Something new that writes the drums does the same, or it cannot be taken back and its hits read as by hand. TAKE BACK on BAR with a change still on its way calls the change off (`PotWriter.take_back`).
- The rings' shader has a uniform called `hand` already (the clock's hand): the hits by hand are `by_hand`.
- The drum machine has nine drums since iteration 16's package D (the second cymbal, `cymbal_b`), but the pot's blobs are the eight it had (`GrooveBook.BLOBS`): it writes, reads and slaps none of the second cymbal, which keeps what the drum machine wrote on it (a kit from the pot gives it its sound), and its lip still says ALL 8 DRUMS. A hit the drum machine tunes (TUNE) makes its blob OWN, as any change by hand does.

## Elsewhere

- Its grooves are made by `tools/make_grooves.py` into `grooves/`: `tools/CLAUDE.md`.
- A `flat` part gets a whole hand (`GearHands`) only with the hands on in god mode (off since iteration 17's package A: the pointer alone): `src/gear/CLAUDE.md`.
- The studio's back row it stands in (no way round it, played from in front): `src/studio/CLAUDE.md`.
- Handovers, and the chords the studio's parts follow: `src/music/CLAUDE.md`.
