class_name Instrument
extends Focusable
## A piece of gear standing in the room: an object the player walks up to,
## focuses on and works with their hands. Everything instruments have in
## common is here; one instrument is a subclass that builds its parts and
## says what they do. See "How to build an instrument" in
## docs/specs/03-gear-in-the-world.md.
##
## The object. Its origin is on the floor, in the middle of it. The player
## stands on its +Z side and faces -Z. Its pads, keys, buttons and knobs are
## `GearPart`s, added with `add_part`.
##
## Focus. `enter` stands the player at `stand_at` and moves the camera to the
## close view (the body is not drawn meanwhile; nor, since iteration 17's
## package A, the hands, unless god mode brings them back:
## `GearHands.shown`). Since iteration 17's package C the close view of an
## instrument that has a `face` (`GearFace`) is square on to it, the face
## filling the picture whatever its shape; a click where there is no part
## moves in on the section of the face under the pointer, and Esc or a right
## click back out. Without one, the close view is a place for the camera
## that looks down on the instrument. A second view from the same spot looks
## up over it at the room (`show_room`, the Tab key). Holding the right mouse
## button looks around in either.
##
## The pointer. While focused the mouse works the parts where they are in the
## world: `part_at` finds the part under a point of the screen. A press calls
## `_press`, letting go `_release`. A knob is turned here, by dragging up and
## down, by the wheel, and put back by a double click. Any other part can
## take a drag for itself (`_drag`), or let the pointer slide on to the next
## part (`_slides`). The part under the pointer (`hovered`), or the one it
## holds (`active`), lights up and is outlined (`GearPointer`), and the line
## under the hint names it and its value (`pointed`, from `_names`: "CUTOFF
## 5.00 kHz"), iteration 17's package A; and since package D says what it
## does, from the table of words (`about`, from `_words_key`: `GearWords`).
##
## What is down. Whatever presses a part says so with `hold`, under a name of
## its own (the pointer, a key of the computer keyboard), and `let_go` when
## it comes up. That is the one place that knows what is down right now
## (`held_parts`): a part shows it (`GearPart.held`), and the player's hands,
## when god mode has them on, put a finger on each (`GearHands`). The
## pointer's hold is seen to here; an instrument adds the ones its keys make.
##
## The red button. An instrument that has a `WipeButton` on it gets the
## whole of that here: a press or its key arms it and a second one takes
## every note of the instrument's own tracks away (`wipes`), and any other
## press, any other key, or leaving stands it down.
##
## The slot. An instrument that has a `GearSlot` (`add_slot`) gets a WRITE
## button beside it: with an empty cartridge in the slot, WRITE captures what
## the instrument plays into it, and then the computer keyboard types its
## name, shown on the screen and on the cartridge as it is typed, until Enter
## (or Esc, which then does not leave): every key goes to the slot first
## while it is being named (`GearSlot.type_key`). With a written one in it,
## WRITE saves what the instrument plays now onto it (the player's own) or
## as the player's copy (a found one). What the slot does with what is
## slammed into it, and the naming, are the slot's.
##
## The chords. An instrument with a CHORD PROGRESSION part
## (`GearProgression.attach`) has it in `progressions`: a press or a turn of
## the wheel on one of its parts goes to it, not to `_press` or `_wheel`.
##
## The song. An instrument plays and writes the song of the place it stands
## in: `music`, the song player it was made with (`Music`, the party's, unless
## another is handed to `new`, as the studio does). Everything it and its
## parts read, light themselves by, play and change is that player's.
##
## Tests and screenshot runs. `point_of("step:3")` is where a part is on the
## screen, to send a real mouse event to. `tools/shot.sh --input` reaches it
## as `tap=keyboard/step:3`: the instrument's `gear_name`, a slash, the part.
## `section:2` is a point over the face's third section where there is no
## part: a click there moves in on it.

## The screenshot tool presses things on nodes in this group by id.
const CAPTURE_GROUP: StringName = &"capture_targets"
## Knob travel per pixel of drag: the whole range in 200 pixels.
const DRAG_TRAVEL: float = 0.005
## The name of the pointer's touch, for the hands.
const POINTER: StringName = &"pointer"
## The WRITE button beside a slot.
const WRITE_SIZE: Vector3 = Vector3(0.12, 0.012, 0.055)
## A point of the picture over a section of the face where there is no part,
## for the tools and tests: `section:2`, the third (`GearFace.empty_point`).
const SECTION_POINT: String = "section:"


## A place for the camera, in the instrument's space.
class View:
	var from: Vector3
	var at: Vector3
	var fov: float
	## How much of the lens breathing and of the room's full-screen effects
	## is held back, 0 to 1, so that what is in view can be read and clicked.
	var steady: float

	func _init(camera_at: Vector3, looks_at: Vector3, lens: float, held_steady: float) -> void:
		from = camera_at
		at = looks_at
		fov = lens
		steady = held_steady


## The song player it plays: `Music`, or the one it was made with. It does
## not change afterwards.
var music: SongPlayer
## What tests and screenshot runs call this instrument: `keyboard`.
var gear_name: String = ""
var focused: bool = false
## Whether the camera is looking up at the room instead of down at the
## instrument.
var looking_at_room: bool = false
## The part the pointer is holding down, or null.
var active: GearPart = null
## The part the pointer is over, or null.
var hovered: GearPart = null
## Whether Shift and Ctrl are down, for parts that do something else with
## one of them held.
var shift: bool = false
var ctrl: bool = false
## The player's hands at it, hidden and still unless god mode has them on
## (`GearHands.shown`).
var hands: GearHands
## The red button that empties the instrument, if one was put on it.
var wipe: WipeButton = null
## The slot a cartridge goes in, if it has one (`add_slot`), and its WRITE
## button.
var slot: GearSlot = null
var write_button: GearButton = null
## Its CHORD PROGRESSION parts, if it has any (`GearProgression.attach`).
var progressions: Array[GearProgression] = []
## Its MUTE and SOLO pair, beside the red button (`GearMix`), if it has one.
var mix: GearMix = null
## Where the player stands while focused, and where they are put on leaving,
## in the instrument's space.
var stand_at: Vector3 = Vector3(0.0, 0.0, 0.8)
var exit_at: Vector3 = Vector3(0.0, 0.0, 1.3)
## The two views. An instrument with a face shows it in the close view
## (`close_view = face.view`).
var close_view: View = View.new(Vector3(0.0, 2.0, 0.7), Vector3(0.0, 1.0, 0.0), 50.0, 1.0)
var room_view: View = View.new(Vector3(0.0, 1.8, 0.8), Vector3(0.0, 1.3, -2.5), 70.0, 0.0)
## Its face, which the close view frames square on, and its sections
## (iteration 17, package C), or null.
var face: GearFace = null
## Whether it refuses an input event now, and says why itself: a function of
## the event, true to swallow it (iteration 15, package E: an easy machine
## whose cable is plugged into nothing, `GearPlug.refuses`). Not valid, it
## takes everything.
var refuses: Callable = Callable()
## Goes with the music cheaply instead of mirroring every note (iteration
## 17, package F): its pads and keys show what is written, not the step
## that plays; its glow and its buttons still follow its track's level and
## the beat, and its screen changes on the bar. The stage's instruments the
## player is not at or near, while god mode's "Only the near instruments
## mirror every note" is on (`StageRest`). What shows it is the body's.
var calm: bool = false

var _parts: Dictionary[String, GearPart] = {}
## The parts that are down, by the name of what holds them down.
var _holds: Dictionary[Variant, Array] = {}
var _rig: CameraRig = null
## Shift and Ctrl as their own key events last left them.
var _shift_key: bool = false
var _ctrl_key: bool = false
## The dial of the knob the pointer holds down, let go of as it comes up.
var _grabbed: ParamDial = null
## Where the right button went down, for a right click that backs out of a
## section (a drag with it looks around instead).
var _right_from: Vector2 = Vector2.INF


func _init(plays: SongPlayer = null) -> void:
	music = plays if plays != null else Music
	add_to_group(CAPTURE_GROUP)


func _unhandled_input(event: InputEvent) -> void:
	if not focused:
		return
	_read_modifiers(event)
	if refuses.is_valid() and refuses.call(event):
		get_viewport().set_input_as_handled()
		return
	var handled: bool = false
	var button: InputEventMouseButton = event as InputEventMouseButton
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if button != null:
		handled = _mouse_button(button)
	elif motion != null:
		handled = _mouse_motion(motion)
	elif event is InputEventKey or event is InputEventAction:
		# A name being typed takes every key; then the red button's key, which
		# no instrument uses; then the instrument, which may use the key for
		# something of its own.
		handled = _name_key(event) or _wipe_key(event) or _key(event)
		if not handled and event.is_action_pressed(Controls.CANCEL) and _framed():
			# Moved in on a section: Esc backs out to the whole face first.
			handled = face.zoomed >= 0
			if handled:
				face.zoom(-1)
		if not handled and event.is_action_pressed(Controls.GEAR_VIEW):
			show_room(not looking_at_room)
			handled = true
	if handled:
		get_viewport().set_input_as_handled()


# --- building ---


## Put a part on the instrument: at `at` in the space of `onto`, which is the
## instrument or something on it.
func add_part(part: GearPart, onto: Node3D, at: Vector3) -> GearPart:
	part.position = at
	onto.add_child(part)
	_parts[part.id] = part
	if part is WipeButton:
		wipe = part
		# A song that came from anywhere else leaves nothing to ask about.
		music.song_loaded.connect(wipe.disarm)
		# Every instrument with a red button has MUTE and SOLO beside it.
		mix = GearMix.attach(self, wipe, onto)
	return part


## Put a slot for cartridges on the instrument: at `at` in the space of
## `onto`, leaning towards the player by `lean` (radians), with a WRITE
## button beside its mouth. The slot pours into and writes from the
## instrument's song player, and when something slams into it the
## instrument's `jumps` node jumps with it.
func add_slot(
	made: GearSlot, onto: Node3D, at: Vector3, jumps: Node3D = null, lean: float = 0.0
) -> GearSlot:
	made.position = at
	made.rotation.x = lean
	made.music = music
	made.host = jumps
	onto.add_child(made)
	slot = made
	write_button = GearButton.new(GearSlot.WRITE_ID, WRITE_SIZE, "WRITE", 0.0135)
	add_part(write_button, made, made.write_place())
	made.write_button = write_button
	made.went_in.connect(_cartridge_in)
	return made


## The part with that id, or null.
func part(id: String) -> GearPart:
	return _parts.get(id)


## Whether the red button is armed: its next press empties the instrument.
func is_wiping() -> bool:
	return wipe != null and wipe.is_armed()


## The tracks this instrument writes, as indices into the song's tracks: the
## ones its red button empties.
func wipes() -> Array[int]:
	return []


## What the screen asks while the red button is armed. It has to say what
## will really go.
func wipe_question() -> String:
	var titles: PackedStringArray = PackedStringArray()
	for track: int in wipes():
		titles.append(music.song.tracks[track].title.to_upper())
	if titles.size() < 2:
		return "WIPE %s?" % " ".join(titles)
	var last: String = titles[titles.size() - 1]
	titles.remove_at(titles.size() - 1)
	return "WIPE %s AND %s?" % [", ".join(titles), last]


# --- the pointer ---


## The part under a point of the screen, or null.
func part_at(screen: Vector2) -> GearPart:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return null
	var from: Vector3 = camera.project_ray_origin(screen)
	var direction: Vector3 = camera.project_ray_normal(screen)
	var nearest: GearPart = null
	var nearest_distance: float = INF
	for candidate: GearPart in _parts.values():
		if not candidate.is_visible_in_tree():
			continue
		var distance: float = candidate.ray_distance(from, direction)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest


## Where on the screen a part is, by its id: the spot a finger lands on. Or
## `Vector2.INF` if there is no such part or it is behind the camera.
func point_of(id: String) -> Vector2:
	if id.begins_with(SECTION_POINT):
		# A point over a section of the face with no part (iteration 17, C).
		var index: int = id.trim_prefix(SECTION_POINT).to_int()
		return face.empty_point(index) if face != null else Vector2.INF
	var camera: Camera3D = get_viewport().get_camera_3d()
	var found: GearPart = part(id)
	if camera == null or found == null or camera.is_position_behind(found.touch_point()):
		return Vector2.INF
	return camera.unproject_position(found.touch_point())


## The same for the screenshot tool, which calls a part `keyboard/step:3`.
## Only a focused instrument answers.
func capture_point(id: String) -> Vector2:
	var prefix: String = gear_name + "/"
	if not focused or not id.begins_with(prefix):
		return Vector2.INF
	return point_of(id.trim_prefix(prefix))


## What the line under the hint says while focused: the part the pointer is
## on, or holds, by name, and its value ("CUTOFF  5.00 kHz"), or "" with the
## pointer on nothing (iteration 17, package A). Each instrument names its
## own parts in `_names`.
func pointed() -> String:
	var on: GearPart = active if active != null else hovered
	if not focused or looking_at_room:
		return ""
	if on == null:
		# On the face but no part: how to move in on the section there, or out
		# (iteration 17, package C).
		return face.says() if _framed() else ""
	return _names(on).strip_edges()


# --- what is down ---


## Something goes down on one part or several (a chord) and stays until
## `let_go` is called with the same name. `what` is whatever the caller
## likes: the pointer, a key of the computer keyboard. Holding again under
## the same name moves the hold. The parts show that they are down (and a
## finger goes to each, when god mode has the hands on).
func hold(what: Variant, parts: Array[GearPart]) -> void:
	var before: Array = _holds.get(what, [])
	_holds[what] = parts.filter(func(part: GearPart) -> bool: return part != null)
	for part: GearPart in _holds[what]:
		part.held = true
		if hands != null:
			hands.touched(part)
	for part: GearPart in before:
		part.held = _is_held(part)


## It comes back up.
func let_go(what: Variant) -> void:
	var before: Array = _holds.get(what, [])
	_holds.erase(what)
	for part: GearPart in before:
		part.held = _is_held(part)


## Everything comes up, except what the pointer is still down on.
func let_go_of_everything() -> void:
	for what: Variant in _holds.keys():
		if active == null or not is_same(what, POINTER):
			let_go(what)


## Every part that is down right now, whatever holds it down, each once.
func held_parts() -> Array[GearPart]:
	var down: Array[GearPart] = []
	for parts: Array in _holds.values():
		for part: GearPart in parts:
			if not down.has(part):
				down.append(part)
	return down


## A part is worked for a moment with nothing held down: the wheel over a
## knob, a key that stands for a button. A finger is seen going to it, when
## god mode has the hands on.
func poke(poked: GearPart) -> void:
	if poked != null and hands != null and focused and not looking_at_room:
		hands.touched(poked)


## The pointer, or anything standing in for it, goes down on a part.
func press(pressed: GearPart, double_click: bool = false) -> void:
	release()
	active = pressed
	hold(POINTER, [pressed])
	var knob: GearKnob = pressed as GearKnob
	if wipe != null and pressed != wipe:
		wipe.disarm()
	if pressed == wipe:
		_push_wipe()
	if slot != null and slot.naming and pressed != write_button:
		slot.finish_naming()
	if pressed != null and pressed == write_button:
		_push_write()
	if knob == null:
		var on_strip: Callable = func(strip: GearProgression) -> bool:
			return strip.press(pressed, shift)
		var on_mix: bool = mix != null and mix.press(pressed)
		if not on_mix and not progressions.any(on_strip):
			_press(pressed)
		return
	# Held while the pointer is down: a hand on it until it comes up
	# (iteration 16, package E: what it records is written then).
	if knob.dial is ParamDial:
		_grabbed = knob.dial
		_grabbed.grab(true)
	if double_click and knob.dial != null:
		knob.dial.reset()


## It comes back up.
func release() -> void:
	if active == null:
		return
	var up: GearPart = active
	active = null
	let_go(POINTER)
	if not up is GearKnob:
		_release(up)
	elif _grabbed != null:
		_grabbed.grab(false)
		_grabbed = null


# --- focus ---


func enter(player: Player, rig: CameraRig) -> void:
	focused = true
	looking_at_room = false
	_rig = rig
	var stand: Vector3 = global_transform * stand_at
	player.sit(Transform3D(global_transform.basis.orthonormalized(), stand), false)
	# The view is the player's own from here on: the body is not seen, nor the
	# hands unless god mode has them on.
	player.body.visible = false
	hands.appear(true)
	_point_camera()
	_focus_changed()


func leave(player: Player, rig: CameraRig) -> void:
	if slot != null:
		slot.finish_naming()
	release()
	if wipe != null:
		wipe.disarm()
	_hover(null)
	let_go_of_everything()
	hands.lift_all()
	hands.appear(false)
	focused = false
	_shift_key = false
	_ctrl_key = false
	shift = false
	ctrl = false
	_rig = null
	_right_from = Vector2.INF
	if face != null:
		face.zoomed = -1
		face.under = -1
	var facing: float = player.global_rotation.y
	player.stand(global_transform * exit_at)
	player.body.visible = true
	rig.enter_follow(facing)
	_focus_changed()


## Look up over the instrument at the room, or back down at it.
func show_room(on: bool) -> void:
	looking_at_room = on
	_point_camera()


# --- for the instrument itself ---


## The pointer went down on a part that is not a knob.
func _press(_pressed: GearPart) -> void:
	pass


## The pointer came up from it.
func _release(_released: GearPart) -> void:
	pass


## What a part is called, and its value, for the line under the hint while
## the pointer is on it (`pointed`): the red button, MUTE and SOLO here, the
## rest as the part says itself (`GearPart.says`: a knob its dial, a button
## its lettering). An instrument says more of its own parts, and hands the
## others on to this.
func _names(on: GearPart) -> String:
	if on == wipe and wipe != null:
		return "%s  %s" % [wipe_question(), wipe.how()] if wipe.is_armed() else on.says()
	if mix != null and on == mix.mute:
		return "MUTE  %s" % ("on" if mix.is_muted() else "off")
	if mix != null and on == mix.solo:
		return "SOLO  %s" % ("on" if mix.is_soloed() else "off")
	if on == write_button and slot != null:
		return "WRITE  %s" % ("done" if slot.naming else "into the cartridge in the slot")
	for strip: GearProgression in progressions:
		for block: int in strip.blocks.size():
			if strip.blocks[block] == on:
				return "BAR %d  %s" % [block + 1, strip.says(block)]
	return on.says()


## The key of what the part the pointer is on (or holds) does, in the table
## of words (`GearWords.part_key`: a knob by what it turns, the rest by the
## instrument and the part's id), for the line under its name (iteration
## 17, package D). "" with the pointer on no part.
func _words_key() -> String:
	var on: GearPart = active if active != null else hovered
	if not focused or looking_at_room or on == null:
		return ""
	return GearWords.part_key(self, on)


## Whether dragging the pointer from one held part onto another lets go of
## the first and presses the second, the way a finger slides along piano
## keys.
func _slides(_from: GearPart, _onto: GearPart) -> bool:
	return false


## The pointer moved by `by` pixels while holding a part that is not a knob.
## Return true to keep the drag for that part: the pointer may then wander
## off it, as it may off a knob, and nothing slides. `fine` is with Shift
## held.
func _drag(_held: GearPart, _by: Vector2, _fine: bool) -> bool:
	return false


## The wheel was turned over a part, `notches` clicks up. `fine` is with
## Shift held.
func _wheel(over: GearPart, notches: int, fine: bool) -> void:
	var knob: GearKnob = over as GearKnob
	if knob != null and knob.dial != null:
		knob.dial.click(notches, fine)


## A key of the computer keyboard or an input action, while focused. Return
## true if the instrument used it; nothing else sees it then.
func _key(_event: InputEvent) -> bool:
	return false


## Focus was just gained or lost (see `focused`).
func _focus_changed() -> void:
	pass


## The red button did its work: the notes of `wipes()` are gone. For an
## instrument that has something to let go of then.
func _wiped() -> void:
	pass


## A cartridge went into the slot (before it pours, on the next bar line).
## For an instrument that has to change something for it: the studio's
## keyboard turns to the cartridge's part.
func _cartridge_in(_thing: CartridgeThing) -> void:
	pass


## WRITE: write the empty cartridge in the slot, and start typing its name.
## Again while naming: done. With a written one in the slot, it is saved
## with what the instrument holds now (`GearSlot.write`), and keeps its name.
func _push_write() -> void:
	if slot.naming:
		slot.finish_naming()
		return
	var blank: bool = slot.docked != null and slot.docked.is_blank()
	if slot.write() != null and blank:
		let_go_of_everything()
		slot.start_naming()


## While the cartridge in the slot is being named, every key goes to it.
func _name_key(event: InputEvent) -> bool:
	return slot != null and slot.type_key(event)


## The key that presses the red button. Any other key stands the button
## down, and is left for whoever uses it. The key does nothing in the view
## of the room: neither the button nor the screen's question is seen there.
func _wipe_key(event: InputEvent) -> bool:
	if wipe == null:
		return false
	if event.is_action_pressed(Controls.WIPE) and not looking_at_room:
		_push_wipe()
		poke(wipe)
		return true
	if event.is_pressed() and not event.is_echo():
		wipe.disarm()
	return false


## A press of the red button, by the pointer or its key: the second one
## takes every note of the instrument's tracks away, and nothing else.
func _push_wipe() -> void:
	if wipe.push():
		music.clear_tracks(wipes())
		_wiped()


func _is_held(part: GearPart) -> bool:
	for parts: Array in _holds.values():
		if parts.has(part):
			return true
	return false


func _mouse_button(button: InputEventMouseButton) -> bool:
	if button.button_index == MOUSE_BUTTON_LEFT:
		if not button.pressed:
			var held: bool = active != null
			release()
			return held
		var under: GearPart = part_at(button.position)
		if under != null:
			press(under, button.double_click)
			return true
		return _move_in(button.position)
	if button.button_index == MOUSE_BUTTON_RIGHT:
		return _right_click(button)
	var notches: int = 0
	if button.button_index == MOUSE_BUTTON_WHEEL_UP:
		notches = 1
	elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		notches = -1
	if notches == 0 or not button.pressed:
		return false
	var over: GearPart = part_at(button.position)
	if over != null:
		var on_strip: Callable = func(strip: GearProgression) -> bool:
			return strip.wheel(over, notches)
		if not progressions.any(on_strip):
			_wheel(over, notches, button.shift_pressed)
		poke(over)
	return over != null


func _mouse_motion(motion: InputEventMouseMotion) -> bool:
	var knob: GearKnob = active as GearKnob
	var dragging: bool = active != null and motion.button_mask & MOUSE_BUTTON_MASK_LEFT
	if dragging and knob != null:
		# The pointer may wander off a knob while it is being turned.
		if knob.dial != null:
			var travel: float = -motion.relative.y * DRAG_TRAVEL
			knob.dial.turn(travel * (Dial.FINE if motion.shift_pressed else 1.0))
		return true
	if dragging and _drag(active, motion.relative, motion.shift_pressed):
		return true
	var over: GearPart = part_at(motion.position)
	_hover(over)
	if face != null:
		face.under = face.section_at(motion.position) if over == null and _framed() else -1
	if not dragging:
		return false
	if over != null and over != active and _slides(active, over):
		press(over)
	return true


## Shift and Ctrl, from their own key events and from what a mouse event
## says was held with it.
func _read_modifiers(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.physical_keycode == KEY_SHIFT:
		_shift_key = key.pressed
	elif key != null and key.physical_keycode == KEY_CTRL:
		_ctrl_key = key.pressed
	var with: InputEventWithModifiers = event as InputEventWithModifiers
	shift = _shift_key or (key == null and with != null and with.shift_pressed)
	ctrl = _ctrl_key or (key == null and with != null and with.ctrl_pressed)


func _hover(over: GearPart) -> void:
	if over == hovered:
		return
	if hovered != null:
		hovered.hovered = false
	hovered = over
	if hovered != null:
		hovered.hovered = true


## Whether the camera shows the face square on (the close view of an
## instrument with a face, not the room).
func _framed() -> bool:
	return face != null and focused and not looking_at_room and close_view == face.view


## A click on the face where there is no part: in on the section under the
## pointer, if it is not the one moved in on already. Returns whether it did.
func _move_in(at: Vector2) -> bool:
	if not _framed():
		return false
	var section: int = face.section_at(at)
	if section < 0 or section == face.zoomed:
		return false
	release()
	face.zoom(section)
	return true


## A right click (down and up without a drag, which looks around) backs out
## of a section to the whole face.
func _right_click(button: InputEventMouseButton) -> bool:
	if button.pressed:
		_right_from = button.position
		return false
	var clicked: bool = _right_from.distance_to(button.position) < 6.0
	_right_from = Vector2.INF
	if not clicked or not _framed() or face.zoomed < 0:
		return false
	face.zoom(-1)
	return true


func _point_camera() -> void:
	if _rig == null:
		return
	var view: View = room_view if looking_at_room else close_view
	if face != null and view == face.view:
		# Square on to the face, fitted to the picture's shape, and fitted again
		# whenever that changes (iteration 17, package C).
		var framing: Callable = face.frame
		_rig.enter_seated(framing.call(_rig.aspect()), face.lens(), view.steady, framing)
		return
	var from: Vector3 = global_transform * view.from
	var looking: Transform3D = Transform3D(Basis.IDENTITY, from).looking_at(
		global_transform * view.at
	)
	_rig.enter_seated(looking, view.fov, view.steady)
