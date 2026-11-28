class_name Hud
extends CanvasLayer
## Everything drawn over the 3D view: the one-line prompt telling the player
## what the keys do, the box in the corner saying where the party's song is
## (`status`), and the flat groovebox's faceplate, shown while seated at the
## booth.

const TEXT_COLOR: Color = Color(1.0, 1.0, 1.0, 0.92)
const PLATE_COLOR: Color = Color(0.04, 0.03, 0.08, 0.72)
## Above the room's full-screen effects, so the HUD is never distorted.
const LAYER: int = 10
const FONT_SIZE: int = 18

var panel: GrooveboxPanel
var status: SongStatus

var _prompt: Label


func _init() -> void:
	layer = LAYER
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
