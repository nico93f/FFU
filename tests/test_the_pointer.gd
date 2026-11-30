extends GearCase
## The pointer alone at the instruments (iteration 17, package A, on the
## user's word: "We should completely disable that. We should let the players
## just use their mouse and touch knobs"): no hand, arm or finger reaches for
## a part; the part under the pointer, or the one it holds, is outlined
## (`GearPointer`) and named on the line under the hint with its value
## (`Hud.pointed`, from `Instrument.pointed`); a part held down, by the pointer
## or a key, shows it, and the instrument knows (`held_parts`). The hands are
## kept behind the god mode panel's switch, "The hands at instruments", off.
## Parts are pressed with real mouse and key events (see `GearCase`).
##
## (Before package A this file was `test_the_fingers.gd`: a finger on every
## part that was down, toes past ten.)

## The letters of the computer keyboard that are notes, from the lowest.
const LETTERS: Array[Key] = [
	KEY_A,
	KEY_S,
	KEY_D,
	KEY_F,
	KEY_G,
	KEY_H,
	KEY_J,
	KEY_K,
	KEY_W,
	KEY_E,
	KEY_T,
	KEY_Y,
	KEY_U,
	KEY_O,
	KEY_L,
	KEY_P
]
## A point of the picture with no part under it: its top left corner.
const NOWHERE: Vector2 = Vector2(2.0, 2.0)

var _drums: DrumMachine
var _keyboard: SynthKeyboard


func test_a_key_under_the_pointer_is_outlined_named_and_pressed() -> void:
	await _start(_keyboard_of)
	check(_no_hands(_keyboard), "at the keyboard: no hands, drawn or moved")
	eq(_main.pointer.lit, null, "nothing outlined before the pointer moves")
	eq(_pointed_line(), "", "and nothing named")
	var id: String = "key:14"
	var key: GearPart = _keyboard.part(id)
	_hover(id)
	check(await _until(_outlined.bind(key)), "the key under the pointer is outlined")
	check(_main.pointer.outline.size() >= 3, "round it")
	var at: Vector2 = _keyboard.point_of(id)
	check(Geometry2D.is_point_in_polygon(at, _main.pointer.outline), "the outline is round the key")
	var note: String = SongKey.pitch_name(_keyboard.base + 14)
	check(await _until(_pointed_says.bind(note)), "it is named by its note: %s" % _pointed_line())
	check(key.hovered, "and lit by its own hover")
	_press(id)
	await _frames(2)
	eq(_keyboard.held_parts(), [key] as Array[GearPart], "pressed: the instrument says it is down")
	check(key.held, "the key shows it")
	check(_outlined(key), "and stays outlined while held")
	check(_no_hands(_keyboard), "no finger goes to it")
	_release(id)
	await _frames(2)
	eq(_keyboard.held_parts().size(), 0, "let go: nothing is down")
	check(not key.held, "the key is up")
	# Off every part: nothing is outlined or named.
	_move_to(NOWHERE)
	var gone: Callable = func() -> bool:
		return _main.pointer.lit == null and _pointed_line().is_empty()
	check(await _until(gone), "off the parts, nothing is outlined or named")


func test_a_knob_is_named_with_its_value_as_it_turns() -> void:
	await _start(_keyboard_of)
	var knob: GearKnob = _keyboard.part("knob:0")
	_hover("knob:0")
	check(await _until(_outlined.bind(knob)), "the knob under the pointer is outlined")
	var named: String = "%s  %s" % [knob.dial.label.to_upper(), knob.dial.text()]
	check(await _until(_pointed_says.bind(named)), "named with its value: %s" % _pointed_line())
	var before: String = _pointed_line()
	_press("knob:0")
	_move("knob:0", Vector2(0.0, -60.0))
	await _frames(2)
	check(knob.dial.text() != named.get_slice("  ", 1), "dragged up, it turns")
	var moved: Callable = func() -> bool: return _pointed_line() != before
	check(await _until(moved), "and the line follows its value: %s" % _pointed_line())
	check(_pointed_says(knob.dial.text()), "it says the new value")
	# The pointer may wander off a knob being turned: it stays the one lit.
	_move_to(NOWHERE, true)
	await _frames(2)
	check(_outlined(knob), "wandered off while turning, the knob stays outlined")
	check(_pointed_says(knob.dial.label.to_upper()), "and named")
	_release("knob:0")
	check(_no_hands(_keyboard), "no hand turned it")


func test_letters_and_chords_hold_keys_down_with_no_finger() -> void:
	await _start(_keyboard_of)
	_click("chord:3")
	_key(KEY_A, true)
	await _frames(2)
	eq(_keyboard.held_parts().size(), 3, "a triad is three keys down")
	for key: GearPart in _keyboard.held_parts():
		check(key.held, "%s shows it is down" % key.id)
	_key(KEY_A, false)
	await _frames(2)
	eq(_keyboard.held_parts().size(), 0, "and none when the letter comes up")
	_click("chord:3")
	# Sixteen letters at once, more keys than anybody has fingers.
	for count: int in [6, 10, 16]:
		for index: int in count:
			_key(LETTERS[index], true)
		await _frames(2)
		eq(_keyboard.held_parts().size(), count, "%d letters are %d keys down" % [count, count])
		for index: int in count:
			_key(LETTERS[index], false)
		await _frames(1)
	_click("chord:5")
	for letter: Key in LETTERS:
		_key(letter, true)
	await _frames(2)
	check(_keyboard.held_parts().size() > 20, "with a chord, more than twenty keys are down")
	check(_no_hands(_keyboard), "and no hand, no foot")
	_main.leave()
	await _frames(2)
	eq(_keyboard.held_parts().size(), 0, "leaving lets go of everything")
	for letter: Key in LETTERS:
		_key(letter, false)


func test_a_tap_and_a_key_that_stands_for_a_button_show_on_the_part() -> void:
	await _start(_keyboard_of)
	# A key that stands for a button holds nothing, and sends no finger.
	_key(KEY_X)
	await _frames(2)
	check(_no_hands(_keyboard), "X: no finger goes to OCTAVE +")
	# A press and a let go at once: the part was down for that moment.
	_hover("play")
	check(await _until(_outlined.bind(_keyboard.part("play"))), "PLAY outlined under the pointer")
	check(await _until(_pointed_says.bind("PLAY")), "and named: %s" % _pointed_line())
	_click("play")
	await _frames(2)
	check(Music.playing, "a click plays")
	check(await _until(_pointed_says.bind("playing")), "and the line says so: %s" % _pointed_line())
	_click("play")
	await _frames(2)
	check(not Music.playing, "again: stopped")


func test_the_drum_machine_names_the_hit_under_the_pointer() -> void:
	await _start(_drums_of)
	check(_no_hands(_drums), "at the drum machine: no hands")
	_hover("step:1:4")
	check(
		await _until(_outlined.bind(_drums.part("step:1:4"))), "the step pad under it is outlined"
	)
	var named: Callable = func() -> bool:
		return _pointed_line() == _drums.screen.says().strip_edges()
	check(await _until(named), "named as its screen names it: %s" % _pointed_line())
	check(_pointed_says("1.2.1"), "its place: bar 1, beat 2")
	# Voices held by their letters: each pad down, no finger.
	var voices: Array[Key] = LiveKeys.DRUM_KEYS
	for index: int in 3:
		_key(voices[index], true)
	_key(KEY_ENTER, true)
	await _frames(2)
	eq(_drums.held_parts().size(), 4, "three voices and FILL held")
	for index: int in 3:
		check(_drums.body.lives[index].held, "the voice's pad is down")
	check(_drums.part("fill").held, "FILL is down")
	check(_no_hands(_drums), "and no finger on any")
	for index: int in 3:
		_key(voices[index], false)
	_key(KEY_ENTER, false)
	await _frames(2)
	eq(_drums.held_parts().size(), 0, "all let go")
	check(not Music.fill_held(), "the fill too")


func test_the_booth_outlines_and_names_the_control_under_the_pointer() -> void:
	await _start(_keyboard_of)
	_main.leave()
	_main.focus(_main.station)
	await _frames(3)
	var panel: GrooveboxPanel = _main.hud.panel
	check(panel.visible, "at the booth, the flat groovebox")
	var at: Vector2 = panel.center_of("play")
	_move_to(at)
	var lit: Callable = func() -> bool:
		return Geometry2D.is_point_in_polygon(at, _main.pointer.outline)
	check(await _until(lit), "PLAY is outlined under the pointer")
	check(await _until(_pointed_says.bind("PLAY")), "and named: %s" % _pointed_line())
	_main.leave()
	await _frames(2)
	var off: Callable = func() -> bool:
		return _main.pointer.outline.is_empty() and _pointed_line().is_empty()
	check(await _until(off), "on foot, nothing outlined or named")


func test_the_hands_cost_nothing_while_off_and_come_back_with_god_mode() -> void:
	await _start(_keyboard_of)
	# Off: not one pair in the whole game is drawn or moved.
	var pairs: Array[Node] = _main.find_children("*", "GearHands", true, false)
	check(pairs.size() > 20, "every instrument has its hands (%d pairs)" % pairs.size())
	for node: Node in pairs:
		var pair: GearHands = node
		check(not pair.visible and not pair.is_processing(), "%s's off" % pair.get_parent().name)
	eq(_main.god.value(&"gear.hands"), false, "the god mode switch says off")
	await _frames(20)
	print("    the pointer: %d usec a frame" % int(_main.pointer.spent_usec))
	# On, from the god mode panel (on foot, where it opens).
	_main.leave()
	await _frames(2)
	check(_main.god.set_value(&"gear.hands", true), "the switch turns them on")
	check(GearHands.shown, "on")
	_main.focus(_keyboard)
	_main.rig.snap()
	await _frames(3)
	var hands: GearHands = _keyboard.hands
	check(hands.visible and hands.is_processing(), "at the keyboard the hands are back")
	_press("key:14")
	await _frames(2)
	eq(hands.digits(), 1, "a finger on the key pressed")
	_release("key:14")
	_main.leave()
	await _frames(2)
	check(not hands.visible and not hands.is_processing(), "away again on leaving")
	check(_main.god.set_value(&"gear.hands", false), "and the switch turns them off")
	check(not GearHands.shown, "off")
	_main.focus(_keyboard)
	await _frames(2)
	check(_no_hands(_keyboard), "at the keyboard: none")
	GearHands.shown = false


# --- helpers ---


## The game with an empty song that is not playing, and the player focused
## on one of the instruments: pass `_keyboard_of` or `_drums_of`.
func _start(which: Callable) -> void:
	GearHands.shown = false
	var song: Song = Song.new()
	song.name = "Test"
	Music.load_song(song)
	Music.set_playing(false)
	Music.recording = false
	_main = MAIN.instantiate()
	add_child(_main)
	await get_tree().process_frame
	_drums = _main.drums
	_keyboard = _main.keyboard
	_gear = which.call()
	_main.focus(_gear)
	_main.rig.snap()
	await _frames(3)


func _keyboard_of() -> Instrument:
	return _keyboard


func _drums_of() -> Instrument:
	return _drums


## The pointer moved to a point of the picture, the button held or not.
func _move_to(at: Vector2, held: bool = false) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	get_viewport().push_input(motion, true)
