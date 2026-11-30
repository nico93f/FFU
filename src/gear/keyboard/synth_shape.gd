class_name SynthShape
extends RefCounted
## A synthesizer's SHAPE page (iteration 15, package D): every knob of its
## sound, grouped as a synthesizer groups them (`SynthSections`), each
## group with a picture of what its knobs do (`SynthPictures`), turned with
## the pointer as the panel's knobs are.
##
## A knob: drag up or down (Shift: fine), the wheel (Shift: fine steps), a
## double click puts it back where the engine has it by default. Up and Down
## turn the knob last touched a step (Shift: fine), Left and Right go to the
## knob before or after it. A click on an oscillator's or an LFO's picture
## gives it the next wave (Shift: the one before), on the wavetable's the
## next table; a drag on the filter's curve moves its cutoff (across) and
## its resonance (up). A button of the row over the filter's curve picks
## its type, of the row over the drive's shape the shape (iteration 16,
## package A: `choose:filter_type:4` is the vowel). The panel's eight knobs
## go to the section last touched, so the small screen shows the same knobs.
##
## The sound's own box: SAVE AS MINE (`SoundSaver`), AS IT WAS (every knob
## back to the sound as it was taken), SOUNDS (the page of sounds).

## Knob travel per pixel of a drag on the game's screen: the whole range in
## 200 pixels, as on the panel (`Instrument.DRAG_TRAVEL`).
const DRAG_TRAVEL: float = Instrument.DRAG_TRAVEL

## Whether the page is up.
var open: bool = false
## The knob last pressed or turned, by its engine name.
var touched: String = ""

var _keyboard: SynthKeyboard
## Each knob's dial, by its engine name: made the first time the page opens.
var _dials: Dictionary[String, ParamDial] = {}
## A drag going on: on which spot, from which height of the pointer, how far
## it has turned so far.
var _dragging: String = ""
var _from_y: float = 0.0
var _turned: float = 0.0


func _init(keyboard: SynthKeyboard) -> void:
	_keyboard = keyboard


func opened() -> void:
	open = true
	if _dials.is_empty():
		var described: Array = _keyboard.music.describe()["tracks"][_keyboard.track]["params"]
		for info: Dictionary in described:
			if not SynthSections.section_of(info["name"]).is_empty():
				_dials[info["name"]] = SynthSections.dial_for(
					info, _keyboard.track, _keyboard.music
				)


func closed() -> void:
	open = false
	_dragging = ""


## A knob's dial by its engine name, or null.
func dial(param: String) -> ParamDial:
	return _dials.get(param)


## The pointer goes down on a spot of the page, the game's screen point
## under it `mouse`, the picture's pixel `at`. Returns whether it did
## something.
func press(id: String, mouse: Vector2, at: Vector2, shift: bool, double: bool) -> bool:
	var spot: PackedStringArray = id.split(":")
	match spot[0]:
		ShapeLayout.PARAM_ID:
			var param: String = spot[1]
			if not _dials.has(param):
				return false
			_touch(param)
			if double:
				_dials[param].reset()
				_dragging = ""
				return true
			_begin(id, mouse.y)
		ShapeLayout.PICTURE_ID:
			if spot[1] == "filter":
				_touch("cutoff")
				_begin(id, mouse.y)
				_drag_curve(at)
				return true
			var stepped: String = SynthSections.section(spot[1])[4]
			if stepped.is_empty() or not _dials.has(stepped):
				return false
			_touch(stepped)
			# Round from the last wave (or table) to the first.
			var info: Dictionary = _keyboard.music.param_info(stepped, _keyboard.track)
			var count: int = int(info["max"]) - int(info["min"]) + 1
			var now: int = (
				int(_keyboard.music.get_param(stepped, _keyboard.track)) - int(info["min"])
			)
			var next: int = posmod(now + (-1 if shift else 1), count) + int(info["min"])
			_keyboard.music.set_param(stepped, next, _keyboard.track)
		ShapeLayout.CHOOSE_ID:
			_choose(spot)
		ShapeLayout.REVERT_ID:
			_revert()
		ShapeLayout.SAVE_ID:
			_keyboard.big.saver.start()
		ShapeLayout.SOUNDS_ID:
			_keyboard.show_page(BigLayout.Page.SOUNDS)
		_:
			return false
	return true


## The pointer moves with the button held: a knob turns by how far it has
## gone up or down since the press; the filter's curve follows it.
func drag(mouse: Vector2, at: Vector2, fine: bool) -> bool:
	if _dragging.is_empty():
		return false
	if _dragging == "%s:filter" % ShapeLayout.PICTURE_ID:
		_drag_curve(at)
		return true
	var param: String = _dragging.get_slice(":", 1)
	var wanted: float = (_from_y - mouse.y) * DRAG_TRAVEL * (Dial.FINE if fine else 1.0)
	if not is_equal_approx(wanted, _turned):
		_dials[param].turn(wanted - _turned)
		_turned = wanted
	return true


func release() -> void:
	_dragging = ""


## The wheel over a knob: a click a notch (Shift: fine).
func wheel(id: String, notches: int, fine: bool) -> bool:
	if not id.begins_with(ShapeLayout.PARAM_ID + ":"):
		return false
	var param: String = id.get_slice(":", 1)
	if not _dials.has(param):
		return false
	_touch(param)
	_dials[param].click(notches, fine)
	return true


## A key while the page is up. Returns whether it was the page's.
func key(event: InputEvent) -> bool:
	var pressed: InputEventKey = event as InputEventKey
	if pressed == null or not pressed.pressed:
		return false
	var ctrl: bool = pressed.ctrl_pressed or pressed.meta_pressed or _keyboard.ctrl
	if ctrl:
		if pressed.physical_keycode == KEY_S and not pressed.echo:
			_keyboard.big.saver.start()
			return true
		return false
	var fine: bool = pressed.shift_pressed or _keyboard.shift
	match pressed.physical_keycode:
		KEY_UP, KEY_DOWN:
			if touched.is_empty():
				_touch("cutoff")
			_dials[touched].click(1 if pressed.physical_keycode == KEY_UP else -1, fine)
		KEY_LEFT, KEY_RIGHT:
			_step_knob(1 if pressed.physical_keycode == KEY_RIGHT else -1)
		_:
			return false
	return true


## What the line over the page says: the knob under the pointer, its value,
## and what can be done with it.
func says(under: GearPart) -> String:
	var id: String = under.id if under != null else ""
	if not _dragging.is_empty():
		id = _dragging
	var spot: PackedStringArray = id.split(":")
	var buttons: Dictionary[String, String] = {
		ShapeLayout.SAVE_ID: "KEEP THIS SOUND AS YOUR OWN, UNDER A NAME: IT GOES INTO MINE",
		ShapeLayout.REVERT_ID: "EVERY KNOB BACK TO THE SOUND AS IT WAS TAKEN",
		ShapeLayout.SOUNDS_ID: "THE SOUNDS, BY FAMILY",
	}
	var words: String = buttons.get(id, "")
	if spot.size() == 2 and spot[0] == ShapeLayout.PARAM_ID and _dials.has(spot[1]):
		var section: Array = SynthSections.section(SynthSections.section_of(spot[1]))
		var named: Array[String] = _words(spot[1])
		words = (
			"%s %s: %s   DRAG UP OR DOWN, WHEEL, SHIFT FOR FINE, DOUBLE CLICK: BACK"
			% [section[1], named[0], named[1]]
		)
		words = _explained(spot[1], words)
	elif spot.size() == 2 and spot[0] == ShapeLayout.PICTURE_ID:
		words = _picture_says(spot[1])
	elif spot.size() == 3 and spot[0] == ShapeLayout.CHOOSE_ID and _dials.has(spot[1]):
		var info: Dictionary = _keyboard.music.param_info(spot[1], _keyboard.track)
		var section_title: String = SynthSections.section(SynthSections.section_of(spot[1]))[1]
		words = (
			"%s %s: %s   CLICK FOR THIS ONE (NOW %s)"
			% [
				section_title,
				_dials[spot[1]].label,
				Param.choice(info, int(spot[2])).to_upper(),
				_text(spot[1]).to_upper()
			]
		)
	if words.is_empty() and not touched.is_empty() and _dials.has(touched):
		var named: Array[String] = _words(touched)
		words = "%s: %s   UP DOWN TURN IT, LEFT RIGHT THE NEXT KNOB" % [named[0], named[1]]
	return words if not words.is_empty() else "DRAG A KNOB UP OR DOWN, OR TURN THE WHEEL OVER IT"


## Whether the filter is the vowel filter now.
func vowel() -> bool:
	var music: SongPlayer = _keyboard.music
	return int(music.get_param("filter_type", _keyboard.track)) == SynthSections.VOWEL_FILTER


## A knob's name and value as the page shows them (the cutoff is the VOWEL
## on the vowel filter).
func _words(param: String) -> Array[String]:
	return SynthSections.words_of(_dials[param], vowel())


## What a knob of the filter or the drive does, said after it where it is
## not plain from its name.
func _explained(param: String, words: String) -> String:
	var more: Dictionary[String, String] = {
		"cutoff": "   ACROSS THE VOWELS, A TO U" if vowel() else "",
		"resonance": "   NARROWER FORMANTS" if vowel() else "",
		"filter_key": "   THE FORMANTS MOVE WITH THE NOTE" if vowel() else "",
		"filter_slope": "   THE VOWEL FILTER HAS NONE" if vowel() else "",
		"drive": "   HOW HARD THE VOICE IS PUSHED INTO THE SHAPE",
		"drive_place": "   BEFORE OR AFTER THE FILTER",
	}
	return words + more.get(param, "")


# --- inside ---


## What a section's picture does when pressed.
func _picture_says(section: String) -> String:
	if section == "filter" and vowel():
		return (
			"VOWEL %s, RESONANCE %s   DRAG: ACROSS THE VOWELS, UP NARROWER"
			% [_words("cutoff")[1], _text("resonance")]
		)
	if section == "filter":
		return (
			"CUTOFF %s, RESONANCE %s   DRAG: ACROSS THE CUTOFF, UP THE RESONANCE"
			% [_text("cutoff"), _text("resonance")]
		)
	var stepped: String = SynthSections.section(section)[4]
	if not _dials.has(stepped):
		return ""
	return (
		"%s: %s   CLICK FOR THE NEXT, SHIFT CLICK THE ONE BEFORE"
		% [_dials[stepped].label, _text(stepped)]
	)


## A chooser's button (`choose:NAME:VALUE`, split): its knob to that value.
func _choose(spot: PackedStringArray) -> void:
	if spot.size() < 3 or not _dials.has(spot[1]):
		return
	_touch(spot[1])
	_keyboard.music.set_param(spot[1], int(spot[2]), _keyboard.track)


func _touch(param: String) -> void:
	touched = param
	# The panel's knobs go to its page.
	var at: Vector2i = _keyboard.pages.find(_keyboard.track, param)
	if at.x >= 0:
		_keyboard.pages.show_page(_keyboard.track, at.x)


func _begin(id: String, y: float) -> void:
	_dragging = id
	_from_y = y
	_turned = 0.0


func _text(param: String) -> String:
	return _dials[param].text() if _dials.has(param) else ""


## The cutoff from across the curve's picture, the resonance from how high.
func _drag_curve(at: Vector2) -> void:
	var shown: Rect2 = ShapeLayout.picture("filter")
	if at == Vector2.INF or not shown.has_area():
		return
	var across: float = clampf((at.x - shown.position.x) / shown.size.x, 0.0, 1.0)
	var up: float = clampf((shown.end.y - at.y) / shown.size.y, 0.0, 1.0)
	var music: SongPlayer = _keyboard.music
	music.set_param("cutoff", SynthPictures.hertz_at(across), _keyboard.track)
	music.set_param("resonance", up, _keyboard.track)


## Left or right: the knob before or after the one last touched, through
## every section in order.
func _step_knob(way: int) -> void:
	var order: Array[String] = []
	for each: Array in SynthSections.SECTIONS:
		for param: String in each[2]:
			if _dials.has(param):
				order.append(param)
	if order.is_empty():
		return
	var at: int = order.find(touched)
	_touch(order[0 if at < 0 else posmod(at + way, order.size())])


## Every knob back to the sound as it was taken (the patch of its name).
func _revert() -> void:
	var sound: Patch = _keyboard.big.sounds.current()
	if sound == null:
		_keyboard.big.say("NO SOUND TO GO BACK TO: IT HAS NO NAME")
		return
	_keyboard.music.apply_patch(_keyboard.track, sound)
	_keyboard.big.say("%s AS IT WAS" % sound.name.to_upper())
