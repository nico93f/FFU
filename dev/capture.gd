extends Node
## Dev-only autoload that lets an agent see and drive the game.
##
## Inert unless the game is started with `-- --shot-dir=<absolute dir>`. Then it
## saves the root viewport as `frame_NNNN.png` at each frame listed in
## `--shot-frames=10,30,60` (default: 30) and quits after the last one.
##
## `--shot-input=10:interact,60:move_forward+,120:move_forward-` presses input
## actions at given frames: a bare action is a one-frame tap, `+` holds it and
## `-` releases it. Two more kinds of entry drive things that have no action:
##
## - `40:key=M` taps a key of the keyboard, by its name (`key=A+` and `key=A-`
##   hold and release it).
## - `50:tap=play` clicks something by its id (`tap=pad:3:0+` and `tap=pad:3:0-`
##   hold the mouse button down on it and let go).
## - `52:move=pad:7:0` moves the pointer onto something with the button held,
##   between a `tap=...+` and a `tap=...-`: a drag.
## - `60:wheel=dial:2*-3` turns the mouse wheel over something, that many
##   clicks; down if negative.
## - `70:hover=play` moves the pointer onto something with no button held.
## - `80:look=300x-40` drags with the right mouse button by that many pixels
##   across and down: looking around, on foot or at a piece of gear.
## - `90:rtap=studio_synth_2/cell:0:60` clicks something with the right
##   button (`rtap=...+` and `rtap=...-` hold it and let go): a note deleted
##   on a synthesizer's piano roll.
##
## The ids belong to whatever node is in the group `capture_targets` and has
## a `capture_point(id) -> Vector2` that says where on the screen that thing
## is. The flat groovebox at the booth answers to plain ids (`play`,
## `pad:3:0`: see `PanelLayout`). An instrument in the room answers, while
## the player is focused on it, to its name, a slash and the id of one of
## its parts: `tap=keyboard/step:3`, `wheel=keyboard/knob:0*2` (see
## `Instrument`, and `KeyboardBody` for the keyboard's parts).
##
## For a clip (`tools/clip.sh`, Godot's Movie Maker mode) three more:
##
## - `--shot-end=N` quits after frame N without saving it (`--shot-frames`
##   may then be left out: nothing is saved).
## - `--shot-log=PATH` writes a line a frame to PATH: the frame, then what
##   `Music` publishes that frame (step, beat phase, the kick's level, the
##   frames the engine had rendered when its report was read). What the world
##   showed against what was heard, for checking a clip's sync by numbers.
## - `--shot-size=WxH` renders at that size instead of the project's, so a
##   clip can be upright (720x1280) without a crop of a wide picture. Movie
##   Maker takes the movie's size from the project's settings as it starts,
##   after the autoloads are made and before they are ready: `_init` sets
##   them.
##
## `--shot-labels` writes a line for every picture saved to `labels.txt`
## beside them: how tall the lettering on the instrument focused on is in it
## (`LabelHeights`, iteration 17's package C).
##
## Use through `tools/shot.sh` and `tools/clip.sh`.

const DEFAULT_FRAME: int = 30
const TARGET_GROUP: StringName = &"capture_targets"
const KEY_PREFIX: String = "key="
const TAP_PREFIX: String = "tap="
const MOVE_PREFIX: String = "move="
const WHEEL_PREFIX: String = "wheel="
const HOVER_PREFIX: String = "hover="
const LOOK_PREFIX: String = "look="
const RIGHT_TAP_PREFIX: String = "rtap="

## True while a capture run is in progress. Game code can check it to avoid
## things that only make sense with a person at the keyboard, like grabbing
## the mouse.
var active: bool = false

var _dir: String = ""
var _frames: Array[int] = []
var _frame: int = 0
var _inputs: Dictionary[int, Array] = {}
## Entries pressed last frame that are to be let go this frame.
var _taps: Array[String] = []
var _done: bool = false
## The last frame, for a run that saves no picture of it (`--shot-end`).
var _end: int = 0
var _size: Vector2i = Vector2i.ZERO
var _log: FileAccess = null
## Whether the lettering's heights are written with each picture.
var _labels: bool = false


func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shot-size="):
			var size: PackedStringArray = arg.trim_prefix("--shot-size=").split("x")
			if size.size() == 2:
				_size = Vector2i(size[0].to_int(), size[1].to_int())
	if _size != Vector2i.ZERO:
		# Read by Movie Maker for the movie's size (the stretch mode is not
		# `viewport`, so the overrides count), and by nothing else by now.
		ProjectSettings.set_setting("display/window/size/window_width_override", _size.x)
		ProjectSettings.set_setting("display/window/size/window_height_override", _size.y)


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shot-dir="):
			_dir = arg.trim_prefix("--shot-dir=")
		elif arg.begins_with("--shot-frames="):
			for part: String in arg.trim_prefix("--shot-frames=").split(",", false):
				_frames.append(part.to_int())
		elif arg.begins_with("--shot-input="):
			_parse_inputs(arg.trim_prefix("--shot-input="))
		elif arg.begins_with("--shot-end="):
			_end = arg.trim_prefix("--shot-end=").to_int()
		elif arg.begins_with("--shot-log="):
			_log = FileAccess.open(arg.trim_prefix("--shot-log="), FileAccess.WRITE)
			_log.store_line("frame step beat_phase kick frames_heard")
		elif arg == "--shot-labels":
			_labels = true
	if _dir.is_empty():
		set_process(false)
		return
	active = true
	if _frames.is_empty() and _end == 0:
		_frames.append(DEFAULT_FRAME)
	_frames.sort()
	_pin_render_size()
	RenderingServer.frame_post_draw.connect(_on_frame_post_draw)


func _process(_delta: float) -> void:
	if _log != null:
		_log_frame()
	for entry: String in _taps:
		_send(entry, false)
	_taps.clear()
	for entry: String in _inputs.get(_frame, []):
		if entry.begins_with(MOVE_PREFIX):
			_send_move(entry.trim_prefix(MOVE_PREFIX))
		elif entry.begins_with(HOVER_PREFIX):
			_send_move(entry.trim_prefix(HOVER_PREFIX), false)
		elif entry.begins_with(LOOK_PREFIX):
			_send_look(entry.trim_prefix(LOOK_PREFIX))
		elif entry.begins_with(WHEEL_PREFIX):
			_send_wheel(entry.trim_prefix(WHEEL_PREFIX))
		elif entry.ends_with("+"):
			_send(entry.trim_suffix("+"), true)
		elif entry.ends_with("-"):
			_send(entry.trim_suffix("-"), false)
		else:
			_send(entry, true)
			_taps.append(entry)


## A line of `--shot-log`. `Music` runs before this autoload, so these are
## what the world reads this frame, the one about to be drawn.
func _log_frame() -> void:
	var values: Array = [_frame + 1, Music.step, Music.beat_phase, Music.level(&"kick")]
	values.append(Music.frames_heard)
	_log.store_line("%d %d %.4f %.4f %d" % values)


func _parse_inputs(spec: String) -> void:
	for part: String in spec.split(",", false):
		# Only the first colon divides: an id such as `pad:3:0` has its own.
		var pieces: PackedStringArray = part.split(":", true, 1)
		if pieces.size() != 2:
			push_error("bad --shot-input entry: %s" % part)
			continue
		var frame: int = pieces[0].to_int()
		if not _inputs.has(frame):
			_inputs[frame] = []
		_inputs[frame].append(pieces[1])


## Press or release what an entry names: a key, something to click, or an
## input action.
func _send(entry: String, pressed: bool) -> void:
	if entry.begins_with(KEY_PREFIX):
		_send_key(entry.trim_prefix(KEY_PREFIX), pressed)
	elif entry.begins_with(TAP_PREFIX):
		_send_click(entry.trim_prefix(TAP_PREFIX), pressed)
	elif entry.begins_with(RIGHT_TAP_PREFIX):
		_send_click(entry.trim_prefix(RIGHT_TAP_PREFIX), pressed, MOUSE_BUTTON_RIGHT)
	elif not InputMap.has_action(entry):
		push_error("--shot-input names an unknown action: %s" % entry)
	else:
		var event: InputEventAction = InputEventAction.new()
		event.action = entry
		event.pressed = pressed
		Input.parse_input_event(event)


func _send_key(key_name: String, pressed: bool) -> void:
	var code: Key = OS.find_keycode_from_string(key_name)
	if code == KEY_NONE:
		push_error("--shot-input names an unknown key: %s" % key_name)
		return
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _send_click(id: String, pressed: bool, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var at: Vector2 = _point(id)
	if at == Vector2.INF:
		return
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.position = at
	event.global_position = at
	# In the viewport's own coordinates, whatever size the window has.
	get_viewport().push_input(event, true)


func _send_move(id: String, held: bool = true) -> void:
	var at: Vector2 = _point(id)
	if at == Vector2.INF:
		return
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	get_viewport().push_input(event, true)


## `ACROSSxDOWN`: a drag with the right button from the middle of the screen,
## in pixels.
func _send_look(spec: String) -> void:
	var pieces: PackedStringArray = spec.split("x")
	if pieces.size() != 2:
		push_error("bad --shot-input look entry: %s" % spec)
		return
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = get_viewport().get_visible_rect().size / 2.0
	event.global_position = event.position
	event.relative = Vector2(pieces[0].to_float(), pieces[1].to_float())
	event.button_mask = MOUSE_BUTTON_MASK_RIGHT
	get_viewport().push_input(event, true)


## `id*clicks`: the wheel over something, up for a positive number of clicks.
func _send_wheel(spec: String) -> void:
	var pieces: PackedStringArray = spec.split("*")
	var clicks: int = pieces[1].to_int() if pieces.size() == 2 else 1
	var button: MouseButton = MOUSE_BUTTON_WHEEL_UP if clicks > 0 else MOUSE_BUTTON_WHEEL_DOWN
	for click: int in absi(clicks):
		_send_click(pieces[0], true, button)
		_send_click(pieces[0], false, button)


## Where on the screen the thing with that id is, or `Vector2.INF`.
func _point(id: String) -> Vector2:
	for target: Node in get_tree().get_nodes_in_group(TARGET_GROUP):
		if target.has_method("capture_point"):
			var at: Vector2 = target.call("capture_point", id)
			if at != Vector2.INF:
				return at
	push_error("--shot-input: nothing on screen is called %s" % id)
	return Vector2.INF


## Renders at the project's base resolution whatever size the window ends up.
## A tiling window manager resizes the window on open, and without this every
## screenshot would have the size of whichever tile it landed in.
func _pin_render_size() -> void:
	var window: Window = get_window()
	var width: int = ProjectSettings.get_setting("display/window/size/viewport_width")
	var height: int = ProjectSettings.get_setting("display/window/size/viewport_height")
	window.content_scale_size = _size if _size != Vector2i.ZERO else Vector2i(width, height)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP


func _on_frame_post_draw() -> void:
	_frame += 1
	if _frame in _frames:
		var path: String = _dir.path_join("frame_%04d.png" % _frame)
		var image: Image = get_viewport().get_texture().get_image()
		var err: Error = image.save_png(path)
		if err == OK:
			print("shot: ", path)
		else:
			push_error("shot failed (%s): %s" % [error_string(err), path])
		if _labels:
			_write_labels(path.get_file())
	var last: int = maxi(_end, _frames[-1] if not _frames.is_empty() else 0)
	if _frame >= last and not _done:
		_done = true
		_finish()


## A line of `labels.txt`: the picture, the instrument focused on and how
## tall its lettering is in the picture.
func _write_labels(picture: String) -> void:
	var path: String = _dir.path_join("labels.txt")
	var file: FileAccess = FileAccess.open(path, FileAccess.READ_WRITE)
	if file == null:
		file = FileAccess.open(path, FileAccess.WRITE)
	file.seek_end()
	var camera: Camera3D = get_viewport().get_camera_3d()
	var size: Vector2 = get_viewport().get_visible_rect().size
	var said: String = "nothing focused"
	for target: Node in get_tree().get_nodes_in_group(TARGET_GROUP):
		var gear: Instrument = target as Instrument
		if gear != null and gear.focused and camera != null:
			var heights: String = LabelHeights.line(gear, camera, size)
			said = "%s %dx%d %s" % [gear.gear_name, size.x, size.y, heights]
	file.store_line("%s %s" % [picture, said])
	file.close()


func _finish() -> void:
	if _log != null:
		_log.close()
		_log = null
	await Music.shut_down()
	get_tree().quit()
