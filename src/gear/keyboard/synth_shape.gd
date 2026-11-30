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
##
## Iteration 16, package B: a tab (`show:env2`) shows that section in its
## box (the knob touched shows its own); a jack of the matrix (`jack:2`,
## LFO 2) dragged onto a knob makes a route from it to what the knob is
## (`SynthSections.drop_target`) in the first free row of the four, or
## finds the one there is; a route's FROM and TO step with a click (Shift:
## back) or the wheel, its AMOUNT is dragged up or right like a knob; its
## OFF (`unroute:0`) takes it away.

## Knob travel per pixel of a drag on the game's screen: the whole range in
## 200 pixels, as on the panel (`Instrument.DRAG_TRAVEL`).
const DRAG_TRAVEL: float = Instrument.DRAG_TRAVEL
## A route made by a jack starts this far (of its target's span: a quarter,
## two octaves of the cutoff), the way the knob would be turned to make it
## more (`ShapeRoutes`).
const NEW_ROUTE_AMOUNT: float = 0.25

## Whether the page is up.
var open: bool = false
## The knob last pressed or turned, by its engine name.
var touched: String = ""

var _keyboard: SynthKeyboard
## Each knob's dial, by its engine name: made the first time the page opens.
var _dials: Dictionary[String, ParamDial] = {}
## A drag going on: on which spot, from where the pointer was, how far it
## has turned so far.
var _dragging: String = ""
var _from_y: float = 0.0
var _from_x: float = 0.0
var _turned: float = 0.0
## A jack being dragged: where on the picture it is now (`Vector2.INF` for
## not yet moved).
var _jack_at: Vector2 = Vector2.INF
## The section each tabbed box shows, by the box's id.
var _tabs: Dictionary[String, String] = {}


func _init(keyboard: SynthKeyboard) -> void:
	_keyboard = keyboard
	for box: String in SynthSections.TABS:
		_tabs[box] = SynthSections.TABS[box][0]


func opened() -> void:
	open = true
	if _dials.is_empty():
		var described: Array = _keyboard.music.describe()["tracks"][_keyboard.track]["params"]
		for info: Dictionary in described:
			if not SynthSections.section_of(info["name"]).is_empty():
				_dials[info["name"]] = SynthSections.dial_for(
					info, _keyboard.track, _keyboard.music
				)
	_show_tabs()


func closed() -> void:
	open = false
	_grab(_dragging, false)
	_dragging = ""
	_jack_at = Vector2.INF


## A knob's dial by its engine name, or null.
func dial(param: String) -> ParamDial:
	return _dials.get(param)


## The section a box shows: a tabbed box's tab, or the box's own.
func shown(box: String) -> String:
	return _tabs.get(box, box)


## Shows a section in its tabbed box (or does nothing for one that is not):
## its spots there pressable, its siblings' not.
func show_tab(section: String) -> void:
	var box: String = SynthSections.box_of(section)
	if not _tabs.has(box) or _tabs[box] == section:
		return
	_tabs[box] = section
	_show_tabs()


## A jack being dragged onto a knob: [the source, where on the picture], or
## [] while none is.
func jack_drag() -> Array:
	if not _dragging.begins_with(ShapeRoutes.JACK_ID + ":") or _jack_at == Vector2.INF:
		return []
	return [_dragging.get_slice(":", 1).to_int(), _jack_at]


## The pointer goes down on a spot of the page, the game's screen point
## under it `mouse`, the picture's pixel `at`. Returns whether it did
## something.
func press(id: String, mouse: Vector2, at: Vector2, shift: bool, double: bool) -> bool:
	var spot: PackedStringArray = id.split(":")
	match spot[0]:
		ShapeLayout.PARAM_ID:
			return _press_knob(id, spot[1], mouse, shift, double)
		ShapeLayout.TAB_ID:
			show_tab(spot[1])
		ShapeRoutes.JACK_ID:
			_begin(id, mouse)
			_jack_at = Vector2.INF
		ShapeRoutes.UNROUTE_ID:
			_unroute(spot[1].to_int())
		ShapeLayout.PICTURE_ID:
			return _press_picture(id, spot[1], mouse, at, shift)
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
	if _dragging.begins_with(ShapeRoutes.JACK_ID + ":"):
		_jack_at = at
		return true
	var param: String = _dragging.get_slice(":", 1)
	var pixels: float = _from_y - mouse.y
	if ShapeRoutes.slot_of(param) >= 0:
		# A route's amount is a bar across: right turns it up as well.
		pixels += mouse.x - _from_x
	var wanted: float = pixels * DRAG_TRAVEL * (Dial.FINE if fine else 1.0)
	if not is_equal_approx(wanted, _turned):
		_dials[param].turn(wanted - _turned)
		_turned = wanted
	return true


func release() -> void:
	if _dragging.begins_with(ShapeRoutes.JACK_ID + ":") and _jack_at != Vector2.INF:
		_drop_jack(_dragging.get_slice(":", 1).to_int(), _jack_at)
	_grab(_dragging, false)
	_dragging = ""
	_jack_at = Vector2.INF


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
	if spot.size() == 2 and spot[0] in [ShapeRoutes.JACK_ID, ShapeRoutes.UNROUTE_ID]:
		words = _route_says(spot)
	elif spot.size() == 2 and spot[0] == ShapeLayout.TAB_ID:
		words = "%s   CLICK TO SHOW IT HERE" % SynthSections.section(spot[1])[1]
	elif spot.size() == 2 and spot[0] == ShapeLayout.PARAM_ID and ShapeRoutes.slot_of(spot[1]) >= 0:
		words = _route_says(spot)
	elif spot.size() == 2 and spot[0] == ShapeLayout.PARAM_ID and _dials.has(spot[1]):
		var section: Array = SynthSections.section(SynthSections.section_of(spot[1]))
		var named: Array[String] = _words(spot[1])
		# Moving by itself, or recorded (iteration 16, package E).
		var moving: int = _dials[spot[1]].moving()
		var state: String = ["", ", MOVES BY ITSELF", ", RECORDING"][clampi(moving, 0, 2)]
		words = (
			"%s %s: %s%s   DRAG UP OR DOWN, WHEEL, SHIFT FOR FINE, DOUBLE CLICK: BACK"
			% [section[1], named[0], named[1], state]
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
		"accent": "   A NOTE AS HARD AS ACCENT AT: THE FILTER FURTHER AND SHORTER",
		"accent_from": "   HOW HARD A NOTE IS TO BE ACCENTED",
		"filter_vel": "   SOFTER NOTES, LESS ENVELOPE",
		"lfo_trigger": "   EACH NOTE: IT STARTS AGAIN WITH EVERY NOTE",
		"lfo2_trigger": "   EACH NOTE: IT STARTS AGAIN WITH EVERY NOTE",
		"lfo_phase": "   WHERE IN ITS WAVE IT STARTS",
		"lfo2_phase": "   WHERE IN ITS WAVE IT STARTS",
		"lfo_delay": "   HOW LONG AFTER THE NOTE IT WAITS",
		"lfo2_delay": "   HOW LONG AFTER THE NOTE IT WAITS",
		"lfo_fade": "   HOW LONG IT THEN TAKES TO COME IN",
		"lfo2_fade": "   HOW LONG IT THEN TAKES TO COME IN",
		"osc1_semi": "   OSC 1 ALONE, IN SEMITONES FROM THE NOTE",
		"osc1_detune": "   OSC 1 ALONE, IN CENTS",
		"osc2_detune": "   IN CENTS",
		"wave_unison": "   COPIES OF THE WAVE, DETUNED APART: A SUPERSAW FROM A SAW",
		"osc2_unison": "   COPIES OF THE WAVE, DETUNED APART",
		"wave_detune": "   HOW FAR APART THE COPIES ARE",
		"osc2_unison_detune": "   HOW FAR APART THE COPIES ARE",
		"wave_width": "   HOW WIDE THE COPIES SPREAD, LEFT TO RIGHT",
		"osc2_unison_width": "   HOW WIDE THE COPIES SPREAD, LEFT TO RIGHT",
		"osc2_table": "   ON WAVETABLE: SAME IS THE TABLE OF THE WAVETABLE BOX",
		"sub_level": "   A WAVE UNDER THE NOTE, WITHOUT SPENDING OSC 2",
		"sub_octave": "   ONE OR TWO OCTAVES UNDER THE NOTE",
		"sub_shape": "   A SINE, OR A SQUARE FOR MORE GROWL",
		"wave_key": "   HIGHER NOTES READ FURTHER IN, OR BACK BELOW 0",
		"wave_snap": "   ON: IT JUMPS FROM FRAME TO FRAME, NO BLENDS BETWEEN",
	}
	return words + more.get(param, "")


## What a jack, a route's cell or its OFF does (`spot`, split).
func _route_says(spot: PackedStringArray) -> String:
	var music: SongPlayer = _keyboard.music
	var track: int = _keyboard.track
	if spot[0] == ShapeRoutes.JACK_ID:
		var source: int = spot[1].to_int()
		return (
			"%s   DRAG IT ONTO A KNOB: IT MOVES THAT KNOB"
			% SynthSections.SOURCE_WORDS[clampi(source, 0, SynthSections.SOURCE_WORDS.size() - 1)]
		)
	var slot: int = (
		spot[1].to_int() if spot[0] == ShapeRoutes.UNROUTE_ID else ShapeRoutes.slot_of(spot[1])
	)
	var source_now: int = int(music.get_param(SynthSections.route_param(slot, "source"), track))
	var target: int = int(music.get_param(SynthSections.route_param(slot, "target"), track))
	var amount: float = music.get_param(SynthSections.route_param(slot, "amount"), track)
	var route: String = (
		"ROUTE %d: %s TO %s %s"
		% [
			slot + 1,
			SynthSections.SOURCE_WORDS[clampi(
				source_now, 0, SynthSections.SOURCE_WORDS.size() - 1
			)],
			SynthSections.TARGET_WORDS[clampi(target, 0, SynthSections.TARGET_WORDS.size() - 1)],
			SynthSections.amount_words(music, target, amount),
		]
	)
	if spot[0] == ShapeRoutes.UNROUTE_ID:
		return route + "   CLICK: TAKE IT AWAY"
	if spot[1].ends_with("_amount"):
		return route + "   DRAG UP OR RIGHT: MORE, DOUBLE CLICK: NONE"
	return route + "   CLICK FOR THE NEXT, SHIFT CLICK THE ONE BEFORE"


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
	# Its section shown in its box, and the panel's knobs on its page.
	show_tab(SynthSections.section_of(param))
	var at: Vector2i = _keyboard.pages.find(_keyboard.track, param)
	if at.x >= 0:
		_keyboard.pages.show_page(_keyboard.track, at.x)


## A knob pressed: back to where it starts on a double click, stepped (a
## route's FROM or TO, a cell), or a drag begun.
func _press_knob(id: String, param: String, mouse: Vector2, shift: bool, double: bool) -> bool:
	if not _dials.has(param):
		return false
	_touch(param)
	if double:
		_dials[param].reset()
		_dragging = ""
	elif _steps_by_click(param):
		# The next one (Shift: the one before).
		_dials[param].click(-1 if shift else 1)
	else:
		_begin(id, mouse)
	return true


## A picture pressed: the filter's curve dragged, or the next wave (or
## table) of the knob it steps.
func _press_picture(id: String, section: String, mouse: Vector2, at: Vector2, shift: bool) -> bool:
	if section == "filter":
		_touch("cutoff")
		_begin(id, mouse)
		_drag_curve(at)
		return true
	var stepped: String = SynthSections.section(section)[4]
	if stepped.is_empty() or not _dials.has(stepped):
		return false
	_touch(stepped)
	# Round from the last wave (or table) to the first.
	var info: Dictionary = _keyboard.music.param_info(stepped, _keyboard.track)
	var count: int = int(info["max"]) - int(info["min"]) + 1
	var now: int = int(_keyboard.music.get_param(stepped, _keyboard.track)) - int(info["min"])
	var next: int = posmod(now + (-1 if shift else 1), count) + int(info["min"])
	_keyboard.music.set_param(stepped, next, _keyboard.track)
	return true


func _begin(id: String, mouse: Vector2) -> void:
	_grab(_dragging, false)
	_dragging = id
	_from_y = mouse.y
	_from_x = mouse.x
	_turned = 0.0
	_grab(id, true)


## A drag on a knob (or the filter's curve: the cutoff and the resonance)
## holds it in the hand until it ends (iteration 16, package E: with REC on
## what it does is recorded, and written as it ends).
func _grab(id: String, on: bool) -> void:
	var held: Array[String] = []
	if id == "%s:filter" % ShapeLayout.PICTURE_ID:
		held.assign(["cutoff", "resonance"])
	elif id.begins_with(ShapeLayout.PARAM_ID + ":"):
		held.append(id.get_slice(":", 1))
	for param: String in held:
		if _dials.has(param):
			_dials[param].grab(on)


## Whether a click on a knob steps it rather than starting a drag: a
## route's FROM and TO, which are cells, not knobs.
func _steps_by_click(param: String) -> bool:
	return ShapeRoutes.slot_of(param) >= 0 and not param.ends_with("_amount")


## Only the shown tabs' spots can be pressed: each tabbed box's sections'
## knobs, pictures and choosers are hidden but for the one shown.
func _show_tabs() -> void:
	for box: String in SynthSections.TABS:
		for section: String in SynthSections.TABS[box]:
			var visible: bool = _tabs[box] == section
			for id: String in ShapeLayout.spots():
				if ShapeLayout.section_of_spot(id) != section:
					continue
				if id.begins_with(ShapeLayout.TAB_ID + ":"):
					continue
				var part: GearPart = _keyboard.part(id)
				if part != null:
					part.visible = visible


## A jack let go of over the page: a route from its source to what is
## under it, in the row there is for the two or the first free one.
func _drop_jack(source: int, at: Vector2) -> void:
	var ids: Array[String] = []
	for id: String in ShapeLayout.spots():
		var part: GearPart = _keyboard.part(id)
		if part != null and part.is_visible_in_tree() and SynthSections.drop_target(id) >= 0:
			ids.append(id)
	var target: int = SynthSections.drop_target(ShapeLayout.spot_at(at, ids))
	if target < 0:
		_keyboard.big.say("DROP A JACK ON A KNOB IT CAN MOVE: CUTOFF, RESONANCE, VOLUME ...")
		return
	var music: SongPlayer = _keyboard.music
	var track: int = _keyboard.track
	var free: int = -1
	for slot: int in ShapeRoutes.SLOTS:
		var has: int = int(music.get_param(SynthSections.route_param(slot, "source"), track))
		var to: int = int(music.get_param(SynthSections.route_param(slot, "target"), track))
		if has == source and to == target:
			_touch(SynthSections.route_param(slot, "amount"))
			_keyboard.big.say("ROUTE %d IS THAT ONE: DRAG ITS AMOUNT" % (slot + 1))
			return
		if has == 0 and free < 0:
			free = slot
	if free < 0:
		_keyboard.big.say("ALL FOUR ROUTES ARE TAKEN: OFF ON ONE FIRST")
		return
	music.set_param(SynthSections.route_param(free, "target"), target, track)
	music.set_param(SynthSections.route_param(free, "amount"), NEW_ROUTE_AMOUNT, track)
	music.set_param(SynthSections.route_param(free, "source"), source, track)
	_touch(SynthSections.route_param(free, "amount"))
	_keyboard.big.say(
		(
			"ROUTE %d: %s TO %s"
			% [free + 1, SynthSections.SOURCE_WORDS[source], SynthSections.TARGET_WORDS[target]]
		)
	)


## A route taken away: no source, no amount.
func _unroute(slot: int) -> void:
	var music: SongPlayer = _keyboard.music
	music.set_param(SynthSections.route_param(slot, "source"), 0, _keyboard.track)
	music.set_param(SynthSections.route_param(slot, "amount"), 0.0, _keyboard.track)
	_keyboard.big.say("ROUTE %d TAKEN AWAY" % (slot + 1))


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
	music.turn_knob("cutoff", SynthPictures.hertz_at(across), _keyboard.track)
	music.turn_knob("resonance", up, _keyboard.track)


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
