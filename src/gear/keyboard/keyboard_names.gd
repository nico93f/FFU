class_name KeyboardNames
extends RefCounted
## What the line under the hint says of a synthesizer's part while the
## pointer is on it (iteration 17, package A: `Instrument.pointed`): a key
## by its note, a step pad by its place, a button by what it is and how it
## stands, the row along the top of the big screen and the small screen's
## ways to its pages. (The big screen's pages say what is under the pointer
## on a line of their own, `PianoRoll.says`, `SoundBrowser.says`,
## `SynthShape.says`: `SynthKeyboard._names` says nothing for them.) Empty
## for a part it has nothing of its own for: the knobs, MUTE and SOLO, the
## red button and the rest are named as every instrument names them.

## The row along the top of the big screen, and the small screen's ways to
## its pages.
const SPOTS: Dictionary[String, String] = {
	"tab:notes": "NOTES  the piano roll, N",
	"tab:sounds": "SOUNDS  the sounds by family, M",
	"tab:shape": "SHAPE  every knob of the sound, I",
	"tab:keys": "BACK TO THE KEYS  Esc",
	SynthKeyboard.SCREEN_ID: "THE SCREEN  click: the piano roll, N",
	SynthKeyboard.SCREEN_SOUNDS_ID: "THE SOUND'S NAME  click: the sounds, M",
	SynthKeyboard.SCREEN_SHAPE_ID: "THE KNOBS  click: every knob of the sound, I",
}


static func of(synth: SynthKeyboard, on: GearPart) -> String:
	if SPOTS.has(on.id):
		return SPOTS[on.id]
	if on.kind in [SynthKeyboard.KEY, SynthKeyboard.STEP]:
		return _part(synth, on)
	return _button(synth, on)


## A key by its note (and the letter that plays it), a step pad by its place.
static func _part(synth: SynthKeyboard, on: GearPart) -> String:
	if on.kind == SynthKeyboard.STEP:
		var step: int = synth.writer.bar() * Song.STEPS_PER_BAR + on.index
		return "STEP %s  click: write on it by steps" % _place(step)
	var letter: String = synth.letter_for(on.index)
	var words: String = SongKey.pitch_name(synth.base + on.index)
	return words if letter.is_empty() else "%s  the %s key" % [words, letter]


## A button by what it is and how it stands now.
static func _button(synth: SynthKeyboard, on: GearPart) -> String:
	var track: Track = synth.music.song.tracks[synth.track]
	var words: String = ""
	match on.kind:
		SynthKeyboard.BAR:
			words = "BAR %d  the step pads on it" % (on.index + 1)
			if synth.writer.pager.sets_length:
				words = "BAR %d  the loop %s long" % [on.index + 1, _bars(on.index + 1)]
		SynthKeyboard.LENGTH:
			words = "LENGTH  %s" % _bars(synth.writer.pager.bars())
		SynthKeyboard.TRACK:
			words = "%s TRACK" % track.title.to_upper()
		SynthKeyboard.SOUND:
			var sound: String = track.patch if not track.patch.is_empty() else "no name"
			words = "%s  now %s" % [on.says(), sound]
		SynthKeyboard.OCTAVE:
			var top: int = synth.base + KeyboardBody.KEY_COUNT - 1
			var keys: String = (
				"%s to %s" % [SongKey.pitch_name(synth.base), SongKey.pitch_name(top)]
			)
			words = "%s  the keys %s" % [on.says(), keys]
		SynthKeyboard.PAGE:
			var page: DialBank.Page = synth.pages.page(synth.track)
			words = "KNOBS %s  now %s" % ["back" if on.index < 0 else "on", page.title]
		SynthKeyboard.PLAY:
			words = "PLAY  %s" % ("playing" if synth.music.playing else "stopped")
		SynthKeyboard.RECORD:
			words = "REC  %s" % ("on" if synth.is_recording() else "off")
		SynthKeyboard.CLEAR:
			words = "CLEAR  press %s" % ("again" if synth.is_armed() else "twice")
		SynthKeyboard.CHORD:
			words = "%s  %s" % [on.says(), "on" if synth.chord == on.index else "off"]
	return words


## "1.2.3": the bar, the beat in it and the step in the beat.
static func _place(step: int) -> String:
	return (
		"%d.%d.%d"
		% [
			step / Song.STEPS_PER_BAR + 1,
			(step % Song.STEPS_PER_BAR) / Song.STEPS_PER_BEAT + 1,
			step % Song.STEPS_PER_BEAT + 1
		]
	)


static func _bars(count: int) -> String:
	return "%d %s" % [count, "bar" if count == 1 else "bars"]
