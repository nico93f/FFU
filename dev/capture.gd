extends Node
## Dev-only autoload that lets an agent see and drive the game.
##
## Inert unless the game is started with `-- --shot-dir=<absolute dir>`. Then it
## saves the root viewport as `frame_NNNN.png` at each frame listed in
## `--shot-frames=10,30,60` (default: 30) and quits after the last one.
##
## `--shot-input=10:interact,60:move_forward+,120:move_forward-` presses input
## actions at given frames: a bare action is a one-frame tap, `+` holds it and
## `-` releases it. Use through `tools/shot.sh`.

const DEFAULT_FRAME: int = 30

## True while a capture run is in progress. Game code can check it to avoid
## things that only make sense with a person at the keyboard, like grabbing
## the mouse.
var active: bool = false

var _dir: String = ""
var _frames: Array[int] = []
var _frame: int = 0
var _inputs: Dictionary[int, Array] = {}
var _taps: Array[StringName] = []
var _done: bool = false


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shot-dir="):
			_dir = arg.trim_prefix("--shot-dir=")
		elif arg.begins_with("--shot-frames="):
			for part: String in arg.trim_prefix("--shot-frames=").split(",", false):
				_frames.append(part.to_int())
		elif arg.begins_with("--shot-input="):
			_parse_inputs(arg.trim_prefix("--shot-input="))
	if _dir.is_empty():
		set_process(false)
		return
	active = true
	if _frames.is_empty():
		_frames.append(DEFAULT_FRAME)
	_frames.sort()
	_pin_render_size()
	RenderingServer.frame_post_draw.connect(_on_frame_post_draw)


func _process(_delta: float) -> void:
	for action: StringName in _taps:
		_send(action, false)
	_taps.clear()
	for entry: String in _inputs.get(_frame, []):
		if entry.ends_with("+"):
			_send(StringName(entry.trim_suffix("+")), true)
		elif entry.ends_with("-"):
			_send(StringName(entry.trim_suffix("-")), false)
		else:
			_send(StringName(entry), true)
			_taps.append(StringName(entry))


func _parse_inputs(spec: String) -> void:
	for part: String in spec.split(",", false):
		var pieces: PackedStringArray = part.split(":")
		if pieces.size() != 2:
			push_error("bad --shot-input entry: %s" % part)
			continue
		var frame: int = pieces[0].to_int()
		if not _inputs.has(frame):
			_inputs[frame] = []
		_inputs[frame].append(pieces[1])


func _send(action: StringName, pressed: bool) -> void:
	if not InputMap.has_action(action):
		push_error("--shot-input names an unknown action: %s" % action)
		return
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


## Renders at the project's base resolution whatever size the window ends up.
## A tiling window manager resizes the window on open, and without this every
## screenshot would have the size of whichever tile it landed in.
func _pin_render_size() -> void:
	var window: Window = get_window()
	var width: int = ProjectSettings.get_setting("display/window/size/viewport_width")
	var height: int = ProjectSettings.get_setting("display/window/size/viewport_height")
	window.content_scale_size = Vector2i(width, height)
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
	if _frame >= _frames[-1] and not _done:
		_done = true
		_finish()


func _finish() -> void:
	await Music.shut_down()
	get_tree().quit()
