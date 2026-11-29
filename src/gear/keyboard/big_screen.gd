class_name BigScreen
extends RefCounted
## What a synthesizer's big screen shows, and what a press on it does
## (iteration 15, package D). The screen (`RollStand`, its picture
## `BigFace`) rises out of the synthesizer on one of three pages, picked by
## the tabs along its top or by a key: NOTES (N), the piano roll
## (`PianoRoll`, package C); SOUNDS (M), its sounds by family, heard as the
## pointer passes and taken with a click (`SoundBrowser`); SHAPE (I), every
## knob of the sound as a synthesizer lays them out, with pictures
## (`SynthShape`). The page's key again, Esc or BACK TO KEYS, and it sinks.
## From either of the last two the sound is saved as the player's own
## (`SoundSaver`).
##
## The piano roll's presses go to `PianoRoll` as they did; this holds the
## others and the row along the top.

var page: int = BigLayout.Page.KEYS
var sounds: SoundBrowser
var shape: SynthShape
var saver: SoundSaver

var _keyboard: SynthKeyboard
## What was just done, said over the page for a moment.
var _said: String = ""
var _said_until: int = 0
## The pages whose spots are on the stand.
var _built: Dictionary[int, bool] = {}


func _init(keyboard: SynthKeyboard) -> void:
	_keyboard = keyboard
	sounds = SoundBrowser.new(keyboard)
	shape = SynthShape.new(keyboard)
	saver = SoundSaver.new(keyboard)


## The row along the top's spots on the stand's surface, and the piano
## roll's on its page's node. SOUNDS' and SHAPE's (a hundred and more) are
## made the first time their page comes up: eleven keyboards stand in the
## game, and one that is never opened costs no more than it did.
func build(stand: RollStand) -> void:
	_place(BigLayout.spots(), stand.surface)
	_place(RollLayout.spots(), stand.page_spots[BigLayout.Page.NOTES])
	_built[BigLayout.Page.NOTES] = true


func _place(spots: Dictionary[String, Rect2], onto: Node3D) -> void:
	var size: Vector2 = RollStand.SIZE
	var pixels: Vector2 = Vector2(BigLayout.PIXELS)
	for id: String in spots:
		var spot: ScreenSpot = ScreenSpot.new(id)
		_keyboard.add_part(spot, onto, Vector3.ZERO)
		spot.place(spots[id], pixels, size)


## A page's spots on the stand, the first time it comes up.
func _build(wanted: int) -> void:
	if _built.has(wanted) or wanted == BigLayout.Page.KEYS:
		return
	_built[wanted] = true
	var onto: Node3D = _keyboard.stand.page_spots[wanted]
	_place(SoundsLayout.spots() if wanted == BigLayout.Page.SOUNDS else ShapeLayout.spots(), onto)


## Up on a page, or down (`Page.KEYS`): what each page does as it comes up
## and goes. The stand and the camera are the synthesizer's (`show_page`).
func show(wanted: int) -> void:
	if wanted == page:
		return
	saver.cancel()
	_build(wanted)
	match page:
		BigLayout.Page.NOTES:
			_keyboard.roll.closed()
		BigLayout.Page.SOUNDS:
			sounds.closed()
		BigLayout.Page.SHAPE:
			shape.closed()
	page = wanted
	match page:
		BigLayout.Page.NOTES:
			_keyboard.roll.opened()
		BigLayout.Page.SOUNDS:
			sounds.opened()
		BigLayout.Page.SHAPE:
			sounds.current()
			shape.opened()
	_keyboard.big_face.show_page(page)
	_keyboard.stand.show_page(page)


## Once a frame while it is up.
func update(delta: float) -> void:
	match page:
		BigLayout.Page.SOUNDS:
			sounds.update(delta, _keyboard.hovered)
		_:
			sounds.phrase.update(delta)


## The pointer goes down on a spot of the screen (not the piano roll's): at
## the picture's pixel `at`, the game's screen point `mouse`.
func press(spot: GearPart, at: Vector2, mouse: Vector2, shift: bool, double: bool) -> void:
	var on: int = _keyboard.stand.page_of(spot)
	if on == BigLayout.Page.KEYS:
		_keyboard.show_page(BigLayout.page_of(spot.id))
		return
	if on == BigLayout.Page.SOUNDS:
		match spot.id:
			SoundsLayout.SHAPE_ID:
				_keyboard.show_page(BigLayout.Page.SHAPE)
			SoundsLayout.SAVE_ID:
				saver.start()
			_:
				sounds.press(spot.id, shift)
	elif on == BigLayout.Page.SHAPE:
		shape.press(spot.id, mouse, at, shift, double)


## The pointer moves with the button held. Returns whether the drag was the
## page's.
func drag(at: Vector2, mouse: Vector2, fine: bool) -> bool:
	return page == BigLayout.Page.SHAPE and shape.drag(mouse, at, fine)


func release() -> void:
	shape.release()


## The wheel over a spot. Returns whether the page used it.
func wheel(spot: GearPart, notches: int, fine: bool) -> bool:
	match _keyboard.stand.page_of(spot):
		BigLayout.Page.SOUNDS:
			return sounds.wheel(spot.id, notches)
		BigLayout.Page.SHAPE:
			return shape.wheel(spot.id, notches, fine)
	return false


## A key while a page other than the piano roll is up. Returns whether it
## was the page's: Esc goes back to the keys; the letters are left to the
## synthesizer, which plays them (the sound is heard as it is shaped).
func key(event: InputEvent) -> bool:
	if page == BigLayout.Page.KEYS or page == BigLayout.Page.NOTES:
		return false
	if event.is_action_pressed(Controls.CANCEL):
		_keyboard.show_page(BigLayout.Page.KEYS)
		return true
	var pressed: InputEventKey = event as InputEventKey
	var ctrl: bool = (
		pressed != null and (pressed.ctrl_pressed or pressed.meta_pressed or _keyboard.ctrl)
	)
	if pressed != null and pressed.pressed and ctrl and pressed.physical_keycode == KEY_S:
		if not pressed.echo:
			saver.start()
		return true
	if page == BigLayout.Page.SOUNDS:
		return sounds.key(event)
	if shape.key(event):
		return true
	# Enter writes by steps on the keys and the piano roll, not here.
	return pressed != null and pressed.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]


## A key while a sound's name is typed: all of them are the name's.
func type_key(event: InputEvent) -> bool:
	return saver.type_key(event)


## The line of hints at the foot of the game's screen while a name is typed,
## the room is looked at or a page is up; "" otherwise (the keys' own).
func hint() -> String:
	if saver.naming:
		return SoundSaver.HINT
	if _keyboard.looking_at_room:
		var backs: Array[String] = ["the keys", "the piano roll", "the sounds", "the knobs"]
		return "A-K  play      Tab  back to %s      right mouse  look      Esc  leave" % backs[page]
	var hints: Dictionary[int, String] = {
		BigLayout.Page.NOTES:
		(
			"click  a note      drag  move      right click  delete      Ctrl Z  undo"
			+ "      A-K  play      Esc  back to the keys"
		),
		BigLayout.Page.SOUNDS:
		(
			"point  hear it      click  take it      Up Down  the sounds      Left Right  the families"
			+ "      Enter  take it      A-K  play      Esc  back to the keys"
		),
		BigLayout.Page.SHAPE:
		(
			"drag a knob  up or down      wheel  a step      Shift  fine      double click  back"
			+ "      A-K  play      Ctrl S  save      Esc  back to the keys"
		),
	}
	return hints.get(page, "")


## Something said over the page for a moment.
func say(words: String) -> void:
	_said = words
	_said_until = Time.get_ticks_msec() + 2500


## What was just said, while it is still said, or "".
func said() -> String:
	return _said if Time.get_ticks_msec() < _said_until else ""


## A sound was saved: every synthesizer's SOUNDS page reads the sounds
## again as it opens; this one now, MINE shown with the new one in it.
func sounds_saved() -> void:
	if sounds.catalog != null:
		sounds.catalog.read()
	sounds.show_current()
