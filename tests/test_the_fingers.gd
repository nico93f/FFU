extends GearCase
## The player's fingers at the instruments: one digit of a hand, or past ten
## of a foot, on every part that is down, however it is held down, and none
## left out when it comes up. Parts are pressed the way a person presses
## them, with real mouse and key events (see `GearCase`); what the hands do
## about it is asked of `GearHands`.
##
## (The file's name sorts it after `test_music.gd`, which must come first.)

const LEFT_HAND: int = GearHands.LEFT_HAND
const RIGHT_HAND: int = GearHands.RIGHT_HAND
const LEFT_FOOT: int = GearHands.LEFT_FOOT
const RIGHT_FOOT: int = GearHands.RIGHT_FOOT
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
## A fingertip this near the point of its part is on it, in metres.
const ON_IT: float = 0.02

var _drums: DrumMachine
var _keyboard: SynthKeyboard
var _hands: GearHands


func test_one_finger_goes_to_one_key_and_home_again() -> void:
	await _start(_keyboard_of)
	eq(_hands.digits(), 0, "nothing is down: no finger is on anything")
	eq(_hands.out(), 0, "and none is out of its hand")
	var id: String = "key:14"
	var key: GearPart = _keyboard.part(id)
	_press(id)
	await _frames(2)
	eq(_keyboard.held_parts(), [key] as Array[GearPart], "the instrument says the key is down")
	eq(_hands.digits(), 1, "one key down, one finger")
	check(_hands.limb_of(key) in [LEFT_HAND, RIGHT_HAND], "of a hand")
	check(await _until(_all_there), "its tip gets to the key")
	check(not _hands.is_up(LEFT_FOOT) and not _hands.is_up(RIGHT_FOOT), "the feet stay down")
	_release(id)
	await _frames(2)
	eq(_hands.digits(), 0, "the key comes up: the finger is off it")
	check(_hands.out() > 0, "though not yet back in the hand")
	check(await _until(func() -> bool: return _hands.out() == 0), "it goes home")

	# The left hand takes what is on the left, the right what is on the right.
	_key(KEY_A, true)
	_press("key:35")
	_key(KEY_Z)
	await _frames(2)
	eq(_keyboard.held_parts().size(), 1, "a change of octave lets the letter go, not the pointer")
	_key(KEY_X)
	_key(KEY_A, false)
	_key(KEY_A, true)
	_press("key:1")
	await _frames(2)
	_key(KEY_L, true)
	await _frames(2)
	eq(_hands.digits(), 3, "three things down, three fingers")
	eq(_hands.limb_of(_keyboard.part("key:1")), LEFT_HAND, "the left hand has the low key")
	var high: GearPart = _keyboard.part(_keyboard.key_id(_keyboard.base + 12 + 14))
	eq(_hands.limb_of(high), RIGHT_HAND, "the right hand the high one")
	_release("key:1")
	_key(KEY_A, false)
	_key(KEY_L, false)
	await _frames(2)
	eq(_hands.digits(), 0, "all let go")


func test_a_chord_is_a_finger_for_every_key_of_it() -> void:
	await _start(_keyboard_of)
	_click("chord:3")
	_key(KEY_A, true)
	await _frames(2)
	eq(_keyboard.held_parts().size(), 3, "a triad is three keys down")
	eq(_hands.digits(), 3, "and three fingers")
	var hand: int = _hands.limb_of(_keyboard.held_parts()[0])
	eq(_hands.digits(hand), 3, "of one hand")
	check(await _until(_all_there), "each on its key")
	_key(KEY_A, false)
	await _frames(2)
	eq(_hands.digits(), 0, "and none when the letter comes up")

	_click("chord:5")
	_key(KEY_A, true)
	await _frames(2)
	eq(_keyboard.held_parts().size(), 5, "a ninth chord is five keys")
	eq(_hands.digits(), 5, "and five fingers")
	eq(_hands.digits(LEFT_HAND) + _hands.digits(RIGHT_HAND), 5, "of the hands")
	check(await _until(_all_there), "each on its key")
	_key(KEY_F, true)
	await _frames(2)
	eq(_keyboard.held_parts().size(), 10, "a second ninth chord: ten keys")
	eq([_hands.digits(LEFT_HAND), _hands.digits(RIGHT_HAND)], [5, 5], "both hands are full")
	eq(_hands.digits(LEFT_FOOT) + _hands.digits(RIGHT_FOOT), 0, "ten fingers are enough")
	check(await _until(_all_there), "every key has its fingertip")

	# A third chord is more than ten fingers can hold.
	_key(KEY_K, true)
	await _frames(2)
	var down: int = _keyboard.held_parts().size()
	check(down > 10, "a third chord: %d keys" % down)
	eq(_hands.digits(), down, "a digit on every one")
	eq(_hands.digits(LEFT_FOOT) + _hands.digits(RIGHT_FOOT), down - 10, "the rest are toes")
	check(await _until(_all_there), "and they reach")
	check(_hands.is_up(LEFT_FOOT) or _hands.is_up(RIGHT_FOOT), "a foot has come up")
	_key(KEY_K, false)
	await _frames(2)
	eq(_hands.digits(), 10, "the third chord let go: ten again")
	eq(_hands.digits(LEFT_FOOT) + _hands.digits(RIGHT_FOOT), 0, "and no toe")
	var feet_down: Callable = func() -> bool:
		return not _hands.is_up(LEFT_FOOT) and not _hands.is_up(RIGHT_FOOT)
	check(await _until(feet_down), "the feet go back under the edge")
	_key(KEY_A, false)
	_key(KEY_F, false)
	await _frames(2)
	eq(_hands.digits(), 0, "everything let go")
	check(await _until(func() -> bool: return _hands.out() == 0), "every finger is home")


func test_many_letters_held_at_once() -> void:
	await _start(_keyboard_of)
	for count: int in [6, 10, 12, 16]:
		for index: int in count:
			_key(LETTERS[index], true)
		await _frames(2)
		eq(_keyboard.held_parts().size(), count, "%d letters are %d keys" % [count, count])
		eq(_hands.digits(), count, "and %d digits" % count)
		var fingers: int = _hands.digits(LEFT_HAND) + _hands.digits(RIGHT_HAND)
		var toes: int = _hands.digits(LEFT_FOOT) + _hands.digits(RIGHT_FOOT)
		eq(fingers, mini(count, 10), "fingers first")
		eq(toes, maxi(count - 10, 0), "toes for what is over ten")
		for limb: int in 4:
			check(_hands.digits(limb) <= GearHands.DIGITS, "no more than five on one")
		for key: GearPart in _keyboard.held_parts():
			check(_hands.limb_of(key) >= 0, "%s has its digit" % key.id)
		check(await _until(_all_there), "every tip is on its key")
	# Fingers do not swap keys when others come and go.
	var kept: GearPart = _keyboard.part(_keyboard.key_id(_keyboard.base + 12))
	var hand: int = _hands.limb_of(kept)
	for index: int in range(1, LETTERS.size()):
		_key(LETTERS[index], false)
	await _frames(2)
	eq(_hands.digits(), 1, "all but one let go")
	eq(_hands.limb_of(kept), hand, "the one that stays is where it was")
	_key(LETTERS[0], false)

	# With a chord on, sixteen letters are more keys than there are digits.
	_click("chord:5")
	for letter: Key in LETTERS:
		_key(letter, true)
	await _frames(2)
	check(_keyboard.held_parts().size() > 20, "more than twenty keys are down")
	eq(_hands.digits(), 20, "twenty digits is all there is")
	await _frames(40)
	print("    hands: %d usec a frame with twenty digits out" % int(_hands.cost_usec))
	_main.leave()
	await _frames(2)
	eq(_keyboard.held_parts().size(), 0, "leaving lets go of everything")
	eq(_hands.digits(), 0, "the hands too")


func test_a_tap_too_short_to_see_still_sends_a_finger() -> void:
	await _start(_keyboard_of)
	_click("play")
	eq(_keyboard.held_parts().size(), 0, "pressed and let go at once: nothing is down")
	await _frames(1)
	eq(_hands.digits(), 0, "no finger is on anything")
	check(_hands.out() == 1, "but one is on its way")
	check(await _until(_tip_near.bind("play")), "to the button")
	check(await _until(func() -> bool: return _hands.out() == 0), "and home again")
	_click("play")
	await _frames(2)
	await _until(func() -> bool: return _hands.out() == 0)

	# A key that stands for a button sends a finger to the button.
	_key(KEY_X)
	await _frames(1)
	eq(_hands.out(), 1, "X: a finger is out")
	check(await _until(_tip_near.bind("octave:1")), "on OCTAVE +")
	_key(KEY_Z)
	check(await _until(_tip_near.bind("octave:-1")), "Z: on OCTAVE -")
	check(await _until(func() -> bool: return _hands.out() == 0), "and home")

	# The wheel over a knob, with nothing held.
	_wheel("knob:3", 1)
	await _frames(1)
	check(_hands.out() == 1 and _hands.digits() == 0, "the wheel: a finger is out")
	check(await _until(_tip_near.bind("knob:3")), "on the knob")
	# A knob that is being turned has a finger on it for as long as it is.
	_press("knob:5")
	_move("knob:5", Vector2(0.0, -30.0))
	await _frames(2)
	eq(_hands.digits(), 1, "a knob held: one finger")
	eq(_hands.limb_of(_keyboard.part("knob:5")) >= 0, true, "on that knob")
	_move("knob:5", Vector2(0.0, -30.0))
	check(await _until(_all_there), "it stays there while the pointer wanders")
	_release("knob:5")
	await _frames(2)
	eq(_hands.digits(), 0, "and lets go with it")


func test_the_drum_machine_voices_the_fill_and_the_held_keys() -> void:
	await _start(_drums_of)
	var voices: Array[Key] = LiveKeys.DRUM_KEYS
	for index: int in 3:
		_key(voices[index], true)
	await _frames(2)
	eq(_drums.held_parts().size(), 3, "three voices held")
	eq(_hands.digits(), 3, "three fingers")
	for index: int in 3:
		check(_drums.body.lives[index].held, "the voice's pad is down")
		check(_hands.limb_of(_drums.body.lives[index]) >= 0, "with a finger on it")
	check(await _until(_all_there), "each on its pad")

	# The fill, a view held like a function button, Shift and Ctrl: each is
	# a button held down.
	_key(KEY_ENTER, true)
	_key(KEY_2, true)
	await _frames(2)
	eq(_hands.digits(), 5, "with the fill and a view held: five")
	check(_drums.part("fill").held and _drums.part("mode:1").held, "FILL and CHANCE are down")
	check(_hands.limb_of(_drums.part("fill")) >= 0, "a finger is on FILL")
	_key(KEY_SHIFT, true)
	await _frames(2)
	eq(_hands.digits(), 6, "and Shift: six")
	check(_hands.limb_of(_drums.part("accent")) >= 0, "a finger is on ACCENT")
	eq(_hands.digits(LEFT_FOOT) + _hands.digits(RIGHT_FOOT), 0, "no toes yet")
	for index: int in range(3, voices.size()):
		_key(voices[index], true)
	_key(KEY_CTRL, true)
	await _frames(2)
	eq(_drums.held_parts().size(), 12, "eight voices and four buttons")
	eq(_hands.digits(), 12, "twelve digits")
	eq(_hands.digits(LEFT_FOOT) + _hands.digits(RIGHT_FOOT), 2, "two of them toes")
	check(await _until(_all_there), "all of them there")

	# A roll is held like any voice.
	_key(KEY_CTRL, false)
	_key(KEY_SHIFT, false)
	_key(KEY_2, false)
	_key(KEY_ENTER, false)
	for key: Key in voices:
		_key(key, false)
	await _frames(2)
	eq(_hands.digits(), 0, "everything let go: no finger on anything")
	check(not Music.fill_held(), "the fill is let go of too")
	_click("roll")
	_key(voices[2], true)
	await _frames(2)
	check(_drums.is_rolling(), "a voice is rolling")
	eq(_hands.digits(), 1, "under one finger")
	_key(voices[2], false)
	_click("roll")
	await _frames(2)
	eq(_hands.digits(), 0, "until it is let go")

	# The pointer on a step pad, held.
	_press("step:5:9")
	await _frames(2)
	eq(_hands.digits(), 1, "a step pad held: one finger")
	check(await _until(_all_there), "on the pad")
	_release("step:5:9")
	await _frames(2)
	eq(_hands.digits(), 0, "and off it")
	check(await _until(func() -> bool: return _hands.out() == 0), "every finger goes home")


# --- helpers ---


## The game with an empty song that is not playing, and the player focused
## on one of the instruments: pass `_keyboard_of` or `_drums_of`.
func _start(which: Callable) -> void:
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
	_hands = _gear.hands
	_main.focus(_gear)
	_main.rig.snap()
	await _frames(3)


func _keyboard_of() -> Instrument:
	return _keyboard


func _drums_of() -> Instrument:
	return _drums


## Whether every part that is down has a fingertip on it.
func _all_there() -> bool:
	for part: GearPart in _gear.held_parts():
		if _hands.tip_on(part).distance_to(part.touch_point()) > ON_IT:
			return false
	return true


## Whether the tip of a hand's finger is at a part.
func _tip_near(id: String) -> bool:
	var at: Vector3 = _gear.part(id).touch_point()
	for hand: int in [LEFT_HAND, RIGHT_HAND]:
		if _hands.fingertip(hand).distance_to(at) < ON_IT * 2.0:
			return true
	return false
