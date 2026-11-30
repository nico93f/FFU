class_name GearMix
extends Node
## The MUTE and SOLO pair every instrument has (iteration 11, package B, on
## the user's word): two small buttons beside its red button, the same on
## each, lit while on. They are for the whole instrument: the part or parts
## it plays (the tracks its red button empties, `Instrument.wipes`), the
## drum machine's eight drums as one. A drum machine's own M and S for one
## voice are another thing.
##
## What they drive is what was there: in the studio the song's own mute and
## solo (`SongPlayer.set_mute`, `set_solo`), on the stage the instrument's
## strip (`Music.set_stage_mute`, `set_stage_solo`), so the laptop's DAW and
## the buttons show the same.
##
## `Instrument` makes one when its red button is put on (`add_part`), and
## hands it the presses (`press`). Where the pair goes beside the red button
## is a line a kind of instrument in `PLACES`.

const MUTE_ID: String = "all_mute"
const SOLO_ID: String = "all_solo"
const SIZE: Vector3 = Vector3(0.058, 0.012, 0.03)
const LETTERS: float = 0.0125
const MUTE_COLOR: Color = Color(1.0, 0.38, 0.2)
const SOLO_COLOR: Color = Color(1.0, 0.86, 0.25)
## How brightly each glows off and on: on is lit, not blooming, so that its
## lettering (dark on a lit cap) stays readable.
const IDLE: float = 0.12
const LIT: float = 0.95
## From the red button's middle to the pair's, across, and from the pair's
## middle to each of the two, up and down the instrument.
const BESIDE: float = 0.078
const STACK: float = 0.018

var mute: GearButton
var solo: GearButton

var _instrument: Instrument
## Its strip as last found, and in which stage of how many entries.
var _strip_id: StringName = &""
var _strip_of: Stage = null
var _strip_count: int = -1


## Put the pair on an instrument, beside its red button. Null for one that
## plays no part of its own (the studio's laptop).
static func attach(instrument: Instrument, wipe: WipeButton, onto: Node3D) -> GearMix:
	if instrument is StudioLaptop:
		return null
	var made: GearMix = GearMix.new()
	made._instrument = instrument
	var places: Array[Vector3] = places_for(instrument)
	made.mute = GearButton.new(MUTE_ID, SIZE, "MUTE", LETTERS)
	made.solo = GearButton.new(SOLO_ID, SIZE, "SOLO", LETTERS)
	instrument.add_part(made.mute, onto, wipe.position + places[0])
	instrument.add_part(made.solo, onto, wipe.position + places[1])
	instrument.add_child(made)
	return made


## Where MUTE and SOLO go, from the red button: one over the other at its
## right, unless that is taken on this kind of instrument (chosen from
## pictures of each; rough).
static func places_for(instrument: Instrument) -> Array[Vector3]:
	if instrument is BopPot:
		# Side by side over it: its wing is narrow, and its captions are beside it.
		return [Vector3(-0.031, 0.0, -0.06), Vector3(0.031, 0.0, -0.06)]
	var across: float = BESIDE
	if instrument is Crank or instrument is ChordBar:
		across = -BESIDE
	elif instrument is Lug:
		across = -0.069
	elif instrument is SynthKeyboard:
		# Past the knobs' pager, which stands right beside the red button.
		across = 0.245
	return [Vector3(across, 0.0, -STACK), Vector3(across, 0.0, STACK)]


func _process(_delta: float) -> void:
	mute.light(MUTE_COLOR, LIT if is_muted() else IDLE)
	solo.light(SOLO_COLOR, LIT if is_soloed() else IDLE)


## A press on the instrument: true if it was one of the pair, which then
## did its work.
func press(pressed: GearPart) -> bool:
	if pressed == mute:
		set_muted(not is_muted())
	elif pressed == solo:
		set_soloed(not is_soloed())
	else:
		return false
	return true


func is_muted() -> bool:
	var strip: StringName = _strip()
	if strip != &"":
		return Music.stage_muted(strip)
	var tracks: Array[int] = _tracks()
	return not tracks.is_empty() and tracks.all(_instrument.music.is_muted)


func is_soloed() -> bool:
	var strip: StringName = _strip()
	if strip != &"":
		return Music.stage_soloed(strip)
	var tracks: Array[int] = _tracks()
	return not tracks.is_empty() and tracks.all(_instrument.music.is_solo)


func set_muted(on: bool) -> void:
	var strip: StringName = _strip()
	if strip != &"":
		Music.set_stage_mute(strip, on)
		return
	for track: int in _tracks():
		_instrument.music.set_mute(track, on)


func set_soloed(on: bool) -> void:
	var strip: StringName = _strip()
	if strip != &"":
		Music.set_stage_solo(strip, on)
		return
	for track: int in _tracks():
		_instrument.music.set_solo(track, on)


## The tracks the pair is for: the part the instrument plays (a keyboard
## that plays any of three: the one it is on), a drum machine's eight drums.
func _tracks() -> Array[int]:
	var keyboard: SynthKeyboard = _instrument as SynthKeyboard
	if keyboard != null:
		var one: Array[int] = [keyboard.track]
		return one
	return _instrument.wipes()


## The stage's strip of the instrument, if it is one of the stage's: looked
## for once the stage has its entries (it is asked twice a frame).
func _strip() -> StringName:
	if _instrument.music != Music or Music.stage == null:
		return &""
	if _strip_of == Music.stage and _strip_count == Music.stage.entries.size():
		return _strip_id
	for entry: Stage.Entry in Music.stage.entries:
		if entry.gear == _instrument:
			# Found: kept while the stage stays the same.
			_strip_of = Music.stage
			_strip_count = Music.stage.entries.size()
			_strip_id = entry.id
			return _strip_id
	return &""
