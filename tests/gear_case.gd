class_name GearCase
extends TestCase
## What the tests of the instruments in the room share: the game itself, and
## a person's hands on the mouse and the keyboard. Parts are found by id
## (`Instrument.point_of`), which says where on the screen a part is through
## the camera, and real events are sent there.
##
## A test sets `_main` to the game and `_gear` to the instrument it is about.

const MAIN: PackedScene = preload("res://src/main.tscn")
const TIMEOUT_SECONDS: float = 5.0

var _main: Node3D
## The instrument whose parts are pressed.
var _gear: Instrument


func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame


func _mouse(id: String, button: MouseButton, pressed: bool, shift: bool = false) -> void:
	var at: Vector2 = _gear.point_of(id)
	check(at != Vector2.INF, "%s is on the instrument and in view" % id)
	if at == Vector2.INF:
		return
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.shift_pressed = shift
	event.position = at
	event.global_position = at
	get_viewport().push_input(event, true)


func _press(id: String, double_click: bool = false) -> void:
	if not double_click:
		_mouse(id, MOUSE_BUTTON_LEFT, true)
		return
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.double_click = true
	event.position = _gear.point_of(id)
	event.global_position = event.position
	get_viewport().push_input(event, true)


func _release(id: String) -> void:
	_mouse(id, MOUSE_BUTTON_LEFT, false)


func _click(id: String) -> void:
	_press(id)
	_release(id)


func _wheel(id: String, notches: int, shift: bool = false) -> void:
	var button: MouseButton = MOUSE_BUTTON_WHEEL_UP if notches > 0 else MOUSE_BUTTON_WHEEL_DOWN
	for notch: int in absi(notches):
		_mouse(id, button, true, shift)
		_mouse(id, button, false, shift)


## Move the pointer onto a part with the button held.
func _move(id: String, relative: Vector2 = Vector2.ZERO, held: bool = true) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = _gear.point_of(id) + relative
	motion.global_position = motion.position
	motion.relative = relative
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	get_viewport().push_input(motion, true)


## Move the pointer onto a part with no button held.
func _hover(id: String) -> void:
	_move(id, Vector2.ZERO, false)


## Press on a knob and drag by `pixels` (down is positive), then let go.
func _turn(id: String, pixels: float) -> void:
	_press(id)
	_move(id, Vector2(0.0, pixels))
	_release(id)


## A key of the computer keyboard: down, up, or (by default) both.
func _key(code: Key, pressed: Variant = null) -> void:
	for down: bool in [true, false] if pressed == null else [pressed]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		get_viewport().push_input(event, true)


func _tap(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


## Whether a point of the world is inside the picture at the size the game
## is played at. (Headless the window has another shape, so the camera is
## asked nothing: the point is put through the lens here.)
func _in_picture(point: Vector3) -> bool:
	var camera: Camera3D = _main.rig.camera
	var width: float = ProjectSettings.get_setting("display/window/size/viewport_width")
	var height: float = ProjectSettings.get_setting("display/window/size/viewport_height")
	var seen: Vector3 = camera.global_transform.affine_inverse() * point
	if seen.z >= 0.0:
		return false
	var reach: float = -seen.z * tan(deg_to_rad(camera.fov) / 2.0)
	return absf(seen.y) < reach * 0.96 and absf(seen.x) < reach * width / height * 0.98


## Where the camera goes in an instrument's close view: square on to its
## face, fitted to the picture (iteration 17's package C: `GearFace`), or
## the view's place.
func _close_place(gear: Instrument) -> Vector3:
	if gear.face != null and gear.close_view == gear.face.view:
		return gear.face.frame(_main.rig.aspect()).origin
	return gear.global_transform * gear.close_view.from


## Whether the pointer's outline is on a part now (`GearPointer.lit`,
## iteration 17's package A): it is worked out once a frame, so a test waits
## for it (`_until(_outlined.bind(part))`).
func _outlined(part: GearPart) -> bool:
	return _main.pointer.lit == part


## What the line naming the part under the pointer says now (`Hud.pointed`),
## written once a frame.
func _pointed_line() -> String:
	return _main.hud.pointed()


## Whether that line says something with `words` in it.
func _pointed_says(words: String) -> bool:
	return _pointed_line().contains(words)


## That no hand, arm or finger is at the instrument: its hands neither drawn
## nor moved (`GearHands.shown` off, iteration 17's package A).
func _no_hands(gear: Instrument) -> bool:
	for node: Node in gear.find_children("*", "GearHands", true, false):
		var pair: GearHands = node
		if pair.visible or pair.is_processing():
			return false
	return true


func _until(condition: Callable) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(TIMEOUT_SECONDS * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if condition.call():
			return true
		await get_tree().process_frame
	return condition.call()
