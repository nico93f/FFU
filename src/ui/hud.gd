class_name Hud
extends CanvasLayer
## Everything drawn over the 3D view: the one-line prompt telling the player
## what the keys do, at a piece of gear a plate naming what the pointer is
## on and its value ("CUTOFF  5.00 kHz", `set_pointed`: iteration 17's
## package A) and, beside them, what it does and how to work it (package D:
## `PointedPlate`, the words from `GearWords`), the box in the corner saying
## where the party's song is (`status`), and the flat groovebox's faceplate,
## shown while seated at the booth. F1 (`Controls.HIDE_UI`) hides all of it
## and shows it again.

const TEXT_COLOR: Color = Color(1.0, 1.0, 1.0, 0.92)
const PLATE_COLOR: Color = Color(0.04, 0.03, 0.08, 0.72)
## Above the room's full-screen effects, so the HUD is never distorted.
const LAYER: int = 10
const FONT_SIZE: int = 18
## How often the frame rate is written, in seconds.
const FPS_EVERY: float = 0.25
## The plate naming what the pointer is on (`PointedPlate`: a little bigger
## than the hint, in the colour of the instruments' outlines, edged in it):
## this far over the foot of the picture, or at the booth this far under the
## hint.
const POINTED_GAP: float = 6.0
const FOOT: float = 14.0
const TOP: float = 16.0
## How far over the line the pointer may come before the line goes up under
## the hint, out of its way.
const KEEP_CLEAR: float = 40.0

var panel: GrooveboxPanel
var status: SongStatus

var _prompt: Label
var _pointed: PointedPlate
## Whether the line is up under the hint, out of the pointer's way.
var _pointed_up: bool = false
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
	_prompt.position.y = TOP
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

	# Over the booth's faceplate, whose top it may lie on.
	_pointed = PointedPlate.new()
	_pointed.set_anchors_preset(Control.PRESET_CENTER_TOP)
	add_child(_pointed)
	set_pointed("")


## Show a one-line hint at the top of the screen. Empty hides it.
func set_prompt(text: String) -> void:
	if text == _prompt.text and _prompt.visible != text.is_empty():
		return
	_prompt.text = text
	_prompt.visible = not text.is_empty()
	if _pointed != null:
		_place_pointed()


## The hint that is showing.
func prompt() -> String:
	return _prompt.text


## Show what the pointer is on and its value, at the foot of the picture,
## or under the hint while the pointer (`clear_of`, in the picture's pixels)
## is down where it would cover it; and beside them what it does and how to
## work it (`about`: `GearWords.about`, iteration 17's package D). An empty
## name hides it.
func set_pointed(
	text: String, clear_of: Vector2 = Vector2.INF, about: PackedStringArray = PackedStringArray()
) -> void:
	var up: bool = _covers(clear_of)
	var changed: bool = _pointed.say(text, about if not text.is_empty() else PackedStringArray())
	if not changed and _pointed.visible != text.is_empty() and up == _pointed_up:
		return
	_pointed.visible = not text.is_empty()
	_pointed_up = up
	_place_pointed()


## What the plate naming what the pointer is on says of it: its name and
## value.
func pointed() -> String:
	return _pointed.named if _pointed.visible else ""


## What the plate says the part does, and how to work it (iteration 17,
## package D): two lines, or none.
func pointed_about() -> PackedStringArray:
	return _pointed.about if _pointed.visible else PackedStringArray()


## Along the foot of the picture, in the middle: an instrument's screen and
## its words are at the top of the view, its near edge at the foot. Under the
## hint at the booth, whose faceplate fills the foot, and while the pointer
## is down at the foot, where it would hide what the pointer is on. (Its size
## asked of the plate at once, not after the next layout: it changes as the
## value does.)
func _place_pointed() -> void:
	var needs: Vector2 = _pointed.needs()
	_pointed.offset_left = -needs.x / 2.0
	_pointed.offset_right = needs.x / 2.0
	if _pointed_up or (panel != null and panel.visible):
		var below: float = TOP
		if _prompt.visible:
			below += _prompt.get_combined_minimum_size().y + POINTED_GAP
		_pointed.anchor_top = 0.0
		_pointed.anchor_bottom = 0.0
		_pointed.offset_top = below
		_pointed.offset_bottom = below + needs.y
		return
	_pointed.anchor_top = 1.0
	_pointed.anchor_bottom = 1.0
	_pointed.offset_top = -FOOT - needs.y
	_pointed.offset_bottom = -FOOT


## Whether a point of the picture is down at its foot, where the line would
## be (as wide as the picture: the line's width changes as it speaks).
func _covers(point: Vector2) -> bool:
	if point == Vector2.INF:
		return false
	var height: float = _pointed.get_viewport_rect().size.y
	var tall: float = _pointed.needs().y
	return point.y > height - FOOT - tall - KEEP_CLEAR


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
