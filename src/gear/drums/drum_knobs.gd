class_name DrumKnobs
extends RefCounted
## What the drum machine's eight voice knobs turn. The first page is the few
## things a beat maker reaches for on any drum: its sound, level, tune, decay
## and one knob of character, its reverb, and its feel (its own swing, and
## lazy to rushed). The pages after it are every parameter the engine has for
## the voice, as on the keyboard (`KnobPages`).
##
## Which page is showing is shared by all voices as far as "the first page or
## not" goes: choosing another voice while on the first page stays on it.

const SLOTS: int = KnobPages.SLOTS
const FIRST_PAGE: String = "VOICE"
## The parameter behind a knob of the first page is the first of these that
## the voice has: a kick is tuned by its pitch, a hat by its tone.
const TUNE: Array[String] = ["pitch", "tone"]
const DECAY: Array[String] = ["decay", "noise_decay"]
const CHARACTER: Array[String] = ["drive", "noise", "sharp", "metal"]

## The sounds there are for each kind of drum. Reading them is reading
## files, so it is done once and again when `refresh` is called. (Shared, and
## reached through functions that belong to no one: a dial that held on to
## the object that holds it would keep both alive for ever.)
static var _sounds: Dictionary[StringName, Array] = {}

## Whether the first page is showing.
var first: bool = true
## The song player whose drums the knobs turn.
var music: SongPlayer

var _engine: KnobPages
## The first page of each track, by track index.
var _firsts: Dictionary[int, Array] = {}


func _init(plays: SongPlayer) -> void:
	music = plays
	_engine = KnobPages.new(plays)


## How many pages a track has, and which one is showing.
func count(track: int) -> int:
	return _engine.pages(track).size() + 1


func index(track: int) -> int:
	return 0 if first else _engine.index(track) + 1


func title(track: int) -> String:
	return FIRST_PAGE if first else _engine.page(track).title


## To the next page, or the previous one: round the ends.
func turn(track: int, by: int) -> void:
	show_page(track, posmod(index(track) + by, count(track)))


func show_page(track: int, wanted: int) -> void:
	first = wanted <= 0
	if not first:
		_engine.show_page(track, wanted - 1)


## What the knob in a slot turns, or null if the page leaves that one free.
func dial(track: int, slot: int) -> Dial:
	if not first:
		return _engine.dial(track, slot)
	if not _firsts.has(track):
		_firsts[track] = _build_first(track)
	var dials: Array = _firsts[track]
	return dials[slot] if slot >= 0 and slot < dials.size() else null


## The slot of a parameter on the first page of a track, or -1.
func slot_of(track: int, param: String) -> int:
	for slot: int in SLOTS:
		var found: ParamDial = dial(track, slot) as ParamDial
		if first and found != null and found.name == param:
			return slot
	return -1


## Look again for the sounds there are: the player may have saved one.
func refresh() -> void:
	_sounds.clear()


## Give a track the previous or next sound that fits it.
func step_sound(track: int, by: int) -> void:
	var names: PackedStringArray = _sound_names(track, music)
	if not names.is_empty():
		_choose_sound(posmod(maxi(_sound(track, music), 0) + by, names.size()), track, music)


func _build_first(track: int) -> Array[Dial]:
	var dials: Array[Dial] = [
		PickDial.new(
			"Sound",
			_sound_names.bind(track, music),
			_sound.bind(track, music),
			_choose_sound.bind(track, music)
		),
		_param(track, ["level"], "Level"),
		_param(track, TUNE, "Tune"),
		_param(track, DECAY, "Decay"),
		_param(track, CHARACTER, ""),
		_param(track, ["reverb"], "Reverb"),
		_param(track, ["swing"], "Swing"),
		_param(track, ["offset"], "Feel"),
	]
	dials[0].group = "sound"
	return dials


## A dial on the first of `names` that the track has, or null.
func _param(track: int, names: Array[String], label: String) -> Dial:
	for name: String in names:
		var info: Dictionary = music.param_info(name, track)
		if info.is_empty():
			continue
		var dial: ParamDial = (
			FeelDial.new(info, track, music)
			if name == "offset"
			else ParamDial.new(info, track, music)
		)
		if not label.is_empty():
			dial.label = label
		return dial
	return null


static func _library(track: int, plays: SongPlayer) -> Array:
	var kind: StringName = plays.song.tracks[track].kind
	if not _sounds.has(kind):
		_sounds[kind] = Patch.library(kind)
	return _sounds[kind]


static func _sound_names(track: int, plays: SongPlayer) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for patch: Patch in _library(track, plays):
		names.append(patch.name)
	return names


static func _sound(track: int, plays: SongPlayer) -> int:
	return _sound_names(track, plays).find(plays.song.tracks[track].patch)


## Put a sound on the track, and play it if the loop is not there to show it
## off.
static func _choose_sound(picked: int, track: int, plays: SongPlayer) -> void:
	var library: Array = _library(track, plays)
	if picked < 0 or picked >= library.size():
		return
	plays.apply_patch(track, library[picked])
	if not plays.playing:
		plays.preview_note(track, Note.DRUM_PITCH, Note.DEFAULT_VELOCITY)
