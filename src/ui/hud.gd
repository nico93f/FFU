class_name Hud
extends CanvasLayer
## Everything drawn over the 3D view: the one-line prompt telling the player
## what the keys do, the box in the corner saying where the party's song is
## (`status`), and the flat groovebox's faceplate, shown while seated at the
## booth. F1 (`Controls.HIDE_UI`) hides all of it and shows it again.

const TEXT_COLOR: Color = Color(1.0, 1.0, 1.0, 0.92)
const PLATE_COLOR: Color = Color(0.04, 0.03, 0.08, 0.72)
## Above the room's full-screen effects, so the HUD is never distorted.
const LAYER: int = 10
const FONT_SIZE: int = 18
## How often the frame rate is written, in seconds.
const FPS_EVERY: float = 0.25

var panel: GrooveboxPanel
var status: SongStatus

var _prompt: Label
## Frames a second, in the bottom right corner, written a few times a second.
var _fps: Label
var _fps_wait: float = 0.0


func _process(delta: float) -> void:
	_fps_wait -= delta
	if _fps_wait > 0.0:
		return
	_fps_wait = FPS_EVERY
	_fps.text = "%d FPS" % roundi(Engine.get_frames_per_second())


## F1 hides everything drawn over the picture, and shows it again: the party
## as a film. In `_input`, so that it works whatever is focused on.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed(Controls.HIDE_UI):
		visible = not visible
		get_viewport().set_input_as_handled()


func _init() -> void:
	layer = LAYER
	add_to_group(GodBook.GROUP)
	_prompt = Label.new()
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", FONT_SIZE)
	_prompt.add_theme_color_override("font_color", TEXT_COLOR)
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	plate.bg_color = PLATE_COLOR
	plate.set_corner_radius_all(10)
	plate.content_margin_left = 18.0
	plate.content_margin_right = 18.0
	plate.content_margin_top = 8.0
	plate.content_margin_bottom = 8.0
	_prompt.add_theme_stylebox_override("normal", plate)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.position.y = 16.0
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_prompt)
	set_prompt("")

	_fps = Label.new()
	_fps.text = "0 FPS"
	_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fps.add_theme_font_size_override("font_size", FONT_SIZE)
	_fps.add_theme_color_override("font_color", TEXT_COLOR)
	_fps.add_theme_stylebox_override("normal", plate)
	_fps.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_fps.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_fps.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_fps.position -= Vector2(16.0, 16.0)
	_fps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fps)

	status = SongStatus.new()
	add_child(status)

	panel = GrooveboxPanel.new()
	panel.visible = false
	add_child(panel)


## Show a one-line hint at the top of the screen. Empty hides it.
func set_prompt(text: String) -> void:
	_prompt.text = text
	_prompt.visible = not text.is_empty()


## The hint that is showing.
func prompt() -> String:
	return _prompt.text


## In the god mode panel (`GodBook`): what F1 does. Switched on from the
## panel it hides the panel too; F1 brings everything back.
func god_entries(book: GodBook) -> void:
	book.page("WORLD")
	book.section("The screen")
	(
		book
		. switch(&"hide_ui", "Hide everything over the picture", _is_hidden, _hide)
		. on_action(Controls.HIDE_UI)
		. back_to(false)
		. said("The party as a film: no hints, no boxes, and no panel. F1 brings them back.")
	)


func _is_hidden() -> bool:
	return not visible


func _hide(on: bool) -> void:
	visible = not on
