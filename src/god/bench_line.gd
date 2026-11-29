class_name BenchLine
extends Label
## What a frame costs, in a line over the frame rate (a toy of the god mode
## panel, `GodToys`): the frame in milliseconds (the slowest of the last
## half second beside it), what the scripts and the physics took of it, the
## crowd's own share, how many guests dance as themselves and how many on
## the graphics card, the physics bodies lent, and the draw calls. Written
## a few times a second; hidden, it does not process.

const EVERY: float = 0.25
const FONT_SIZE: int = 14

var game: Node

var _wait: float = 0.0
var _worst: float = 0.0
var _crowd_usec: float = 0.0
var _frames: int = 0


func _init(of: Node) -> void:
	game = of
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_theme_font_size_override("font_size", FONT_SIZE)
	add_theme_color_override("font_color", Hud.TEXT_COLOR)
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	plate.bg_color = Hud.PLATE_COLOR
	plate.set_corner_radius_all(8)
	plate.content_margin_left = 12.0
	plate.content_margin_right = 12.0
	plate.content_margin_top = 4.0
	plate.content_margin_bottom = 4.0
	add_theme_stylebox_override("normal", plate)
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	position -= Vector2(110.0, 16.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	text = says()


func _process(delta: float) -> void:
	var real: float = delta / maxf(Engine.time_scale, 0.01)
	_worst = maxf(_worst, real)
	var room: PartyRoom = game.get("room")
	if room != null and room.crowd != null:
		_crowd_usec += room.crowd.spent + room.crowd.spent_on_physics
	_frames += 1
	_wait -= real
	if _wait > 0.0:
		return
	_wait = EVERY
	text = says()
	_worst = 0.0
	_crowd_usec = 0.0
	_frames = 0


## The line as it stands.
func says() -> String:
	var fps: float = maxf(Engine.get_frames_per_second(), 1.0)
	var words: PackedStringArray = PackedStringArray(
		[
			"%.1f ms (worst %.0f)" % [1000.0 / fps, _worst * 1000.0],
			(
				"scripts %.1f  physics %.1f"
				% [
					Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
					Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
				]
			),
		]
	)
	var room: PartyRoom = game.get("room")
	if room != null and room.crowd != null:
		var crowd: Crowd = room.crowd
		var counts: Dictionary = crowd.split.counts()
		words.append("crowd %.1f" % (_crowd_usec / maxi(_frames, 1) / 1000.0))
		words.append("near %d  far %d" % [counts["full"], counts["far"]])
		words.append("bodies %d" % crowd.bodies_lent())
	words.append(
		"draws %d" % int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	)
	return "   ".join(words)
