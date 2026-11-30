class_name GearWords
extends RefCounted
## What every control of every instrument does, in one plain line, and how
## to work it: shown beside its name and value while the pointer is on it
## (iteration 17, package D, on the user's word: "complex instruments have a
## lot of knobs and it's not very clear what each of them does"), on the
## plate at the foot of the picture (`Hud.set_pointed`), on the synthesizer's
## SHAPE page and on ARRANGE's lanes of knobs.
##
## The words are a plain text file the user rewrites in their own voice
## (`FILE`), read once, the first time a line is asked for:
##
##     [synthesizer]
##     play: Starts the loop, or stops it. | Click, or Space.
##
## A heading in brackets, then a line a control: its name, a colon and a
## space, what it does, and after " | " how to work it (which may be left
## out). Lines starting with # are notes for whoever edits it.
##
## A control is found by a key, "heading/name":
## - an engine parameter by the kind of sound it shapes and its name
##   (`param_key`): "synth sound/cutoff", "kick/pitch", the whole song's
##   "whole song/tempo", a strip of the stage's mixer "stage strip/fader". A
##   kind of drum falls back on "every drum", which falls back on "every
##   track" (the level, the pan, the sends), as "synth sound" does; a knob
##   that says nothing of how to work it says `KNOB_HOW`.
## - a part of an instrument by the instrument and the part's id
##   (`part_key`: a knob by what it turns): "synthesizer/play",
##   "drum machine/mode:2"; an id not there falls back on its kind with a
##   star ("party laptop/filter:*" for every strip's filter, where "filter"
##   is an effect's key), then on its kind alone ("drum machine/step" for
##   every step pad), then on "every instrument" (the red button, MUTE and
##   SOLO, WRITE, TAKE BACK).
## - the booth's faceplate by "booth/" and the control's id
##   (`GrooveboxPanel.about`).

## The file of words.
const FILE: String = "res://words/instruments.txt"
## Between what a control does and how to work it, on a line of the file
## (the spaces round it may be left out).
const HOW_SEPARATOR: String = " | "
## Between a control's name and its words.
const NAME_SEPARATOR: String = ": "
## After a kind in a name: any one of that kind ("filter:*" is every
## "filter:3", where "filter" alone is another part).
const ANY: String = ":*"
## The headings that are not an instrument's.
const EVERY_INSTRUMENT: String = "every instrument"
const EVERY_TRACK: String = "every track"
const EVERY_DRUM: String = "every drum"
const SYNTH_SOUND: String = "synth sound"
const WHOLE_SONG: String = "whole song"
const STAGE_STRIP: String = "stage strip"
const HOW: String = "how"
## How to work a knob, where its own line does not say.
const KNOB_HOW: String = "how/knob"
## The booth's faceplate.
const BOOTH: String = "booth"
## The engine's kinds of drum, each a heading of its own that falls back on
## "every drum". A new kind of drum in the engine goes here too.
const DRUMS: Array[String] = ["kick", "snare", "clap", "hat", "open hat", "tom", "perc", "cymbal"]
## Each instrument's heading, by its class. One not here is called by its
## class in words.
const INSTRUMENTS: Dictionary[String, String] = {
	"SynthKeyboard": "synthesizer",
	"DrumMachine": "drum machine",
	"Lug": "lug",
	"ChordBar": "chord bar",
	"Crank": "crank",
	"BopPot": "bop pot",
	"MouthChoir": "mouth choir",
	"StudioLaptop": "studio laptop",
	"Laptop": "party laptop",
	"MasterBox": "master",
	"PartyFader": "fader",
	"Rack": "rack",
	"GrooveboxStation": BOOTH,
}
## What a line of the file may be at most, in letters: what it does, and
## how to work it (`problems`).
const LONGEST: int = 72

## Whether the words are shown at all (the god mode panel's "What each
## control does", on; static: a test that turns it off puts it back).
static var shown: bool = true
## Every line of the file by its key: [what it does, how to work it].
static var _table: Dictionary[String, PackedStringArray] = {}
static var _read: bool = false


## What a control does and how to work it, by its key: two lines, the
## second "" where there is nothing to say; or none, for a key with no line
## (nor any it falls back on), and for every key while the words are not
## `shown`.
static func about(key: String) -> PackedStringArray:
	var line: String = line_of(key)
	if line.is_empty() or not shown:
		return PackedStringArray()
	var found: PackedStringArray = _table[line]
	var how: String = found[1]
	if how.is_empty() and _is_param(key.get_slice("/", 0)):
		how = _table.get(KNOB_HOW, PackedStringArray(["", ""]))[0]
	return PackedStringArray([found[0], how])


## The key of the file's line a key finds (itself, or one it falls back
## on), or "".
static func line_of(key: String) -> String:
	if key.is_empty():
		return ""
	_read_once()
	var heading: String = key.get_slice("/", 0)
	var name: String = key.substr(heading.length() + 1)
	var kind: String = name.get_slice(":", 0)
	var names: PackedStringArray = PackedStringArray([name])
	if name.contains(":"):
		names.append_array(PackedStringArray([kind + ANY, kind]))
	while not heading.is_empty():
		for each: String in names:
			var line: String = "%s/%s" % [heading, each]
			if _table.has(line):
				return line
		heading = _next(heading)
	return ""


## The key of an engine parameter: of the whole song (`SongPlayer.GLOBAL`)
## or of a track, whose kind of sound is its heading. The stage's strips
## ("drums1_fader") are one line each for all sixteen ("stage strip/fader"),
## and the four routes of a synth's matrix one each ("mod1_source" is
## "synth sound/mod_source").
static func param_key(name: String, track: int, music: SongPlayer) -> String:
	if track == SongPlayer.GLOBAL:
		var owner: String = name.get_slice("_", 0)
		if name.contains("_") and owner.right(1).is_valid_int():
			return "%s/%s" % [STAGE_STRIP, name.substr(owner.length() + 1)]
		return "%s/%s" % [WHOLE_SONG, name]
	var kind: String = String(music.song.tracks[track].kind).replace("_", " ")
	var heading: String = kind if kind in DRUMS else SYNTH_SOUND
	if name.length() > 4 and name.begins_with("mod") and name[3].is_valid_int() and name[4] == "_":
		name = "mod" + name.substr(4)
	return "%s/%s" % [heading, name]


## The key of a part of an instrument: a knob by the engine parameter it
## turns, a spot of the synthesizer's SHAPE page by its parameter
## ("param:cutoff", "choose:filter_type:4"), anything else by the
## instrument's heading and the part's id.
static func part_key(gear: Instrument, on: GearPart) -> String:
	var knob: GearKnob = on as GearKnob
	var turns: ParamDial = knob.dial as ParamDial if knob != null else null
	if turns != null:
		return param_key(turns.name, turns.track, turns.music)
	var synth: SynthKeyboard = gear as SynthKeyboard
	if synth != null and on is ScreenSpot and on.kind in [&"param", &"choose"]:
		return param_key(on.id.get_slice(":", 1), synth.track, synth.music)
	return "%s/%s" % [heading_of(gear), on.id]


## An instrument's heading in the file, by its class.
static func heading_of(gear: Node) -> String:
	var called: String = gear.get_script().get_global_name()
	return INSTRUMENTS.get(called, called.to_snake_case().replace("_", " "))


## Every key the file has a line for, for the test that wants each to be a
## control that is there.
static func keys() -> PackedStringArray:
	_read_once()
	return PackedStringArray(_table.keys())


## What is wrong with the file, a line each: a line that is not a name and
## words, a name said twice under one heading, words too long, a line before
## any heading.
static func problems(path: String = FILE) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	_parse(path, found)
	return found


## Read the file again (a test that changed it, or a tool).
static func forget() -> void:
	_table.clear()
	_read = false


# --- inside ---


static func _read_once() -> void:
	if _read:
		return
	_read = true
	_table = _parse(FILE, PackedStringArray())


## The file's lines by key, and what is wrong with it into `wrong`.
static func _parse(path: String, wrong: PackedStringArray) -> Dictionary[String, PackedStringArray]:
	var table: Dictionary[String, PackedStringArray] = {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		wrong.append("%s cannot be read" % path)
		return table
	var heading: String = ""
	var number: int = 0
	while not file.eof_reached():
		var line: String = file.get_line().strip_edges()
		number += 1
		if line.is_empty() or line.begins_with("#"):
			continue
		if line.begins_with("[") and line.ends_with("]"):
			heading = line.substr(1, line.length() - 2).strip_edges().to_lower().replace("_", " ")
			continue
		var cut: int = line.find(NAME_SEPARATOR)
		if heading.is_empty() or cut <= 0:
			wrong.append("line %d is not a name, a colon and words: %s" % [number, line])
			continue
		var key: String = "%s/%s" % [heading, line.substr(0, cut).strip_edges()]
		var words: String = line.substr(cut + NAME_SEPARATOR.length())
		var pieces: PackedStringArray = words.split(HOW_SEPARATOR.strip_edges(), true, 1)
		var does: String = pieces[0].strip_edges()
		var how: String = pieces[1].strip_edges() if pieces.size() > 1 else ""
		if table.has(key):
			wrong.append("line %d says %s a second time" % [number, key])
		for part: String in [does, how]:
			if part.length() > LONGEST:
				wrong.append(
					"line %d, %s: %d letters, over %d" % [number, key, part.length(), LONGEST]
				)
		if does.is_empty():
			wrong.append("line %d, %s: nothing said of what it does" % [number, key])
		table[key] = PackedStringArray([does, how])
	return table


## Where the names of a heading are looked for next: a kind of drum in
## every drum's, every drum's and the synth's in every track's, an
## instrument's in every instrument's; "" after that.
static func _next(heading: String) -> String:
	if heading in DRUMS:
		return EVERY_DRUM
	if heading in [EVERY_DRUM, SYNTH_SOUND]:
		return EVERY_TRACK
	if _is_param(heading) or heading in [EVERY_INSTRUMENT, HOW]:
		return ""
	return EVERY_INSTRUMENT


## Whether a heading's names are engine parameters (turned by knobs).
static func _is_param(heading: String) -> bool:
	return (
		heading in DRUMS
		or heading in [EVERY_DRUM, EVERY_TRACK, SYNTH_SOUND, WHOLE_SONG, STAGE_STRIP]
	)
