class_name GrooveboxPanel
extends Control
## The groovebox as you play it when seated: track tabs, a step grid, knobs,
## transport and the held effect. Drawn entirely in code.
##
## Drum tracks share one grid, a row each. A melodic track gets a note grid:
## one note per step, low notes at the bottom, every row already in key.

enum Drag { NONE, PAINT, KNOB }

const HEIGHT: float = 292.0
const MARGIN: float = 18.0
const PAD: float = 16.0
const TAB_SIZE: Vector2 = Vector2(104.0, 34.0)
const TAB_GAP: float = 8.0
const LABEL_WIDTH: float = 62.0
const SIDE_WIDTH: float = 290.0
const BEAT_GAP: float = 8.0
const CELL_GAP: float = 4.0
const KNOB_RADIUS: float = 28.0
const KNOB_SWEEP_START: float = 0.75 * PI
const KNOB_SWEEP: float = 1.5 * PI
const KNOB_DRAG_SPEED: float = 0.006
## Knob travel per second while a key is held.
const KEY_TURN_SPEED: float = 0.9
const PLATE: Color = Color(0.05, 0.04, 0.09, 0.9)
const CELL_OFF: Color = Color(1.0, 1.0, 1.0, 0.07)
const CELL_DOWNBEAT: Color = Color(1.0, 1.0, 1.0, 0.13)
const ROOT_ROW: Color = Color(1.0, 1.0, 1.0, 0.05)
const PLAYHEAD: Color = Color(1.0, 1.0, 1.0, 0.1)
const TEXT: Color = Color(1.0, 1.0, 1.0, 0.92)
const DIM_TEXT: Color = Color(1.0, 1.0, 1.0, 0.5)
const FX_COLOR: Color = Color(0.3, 1.0, 0.9)
const FONT_SIZE: int = 14


class Knob:
	var label: String
	var read: Callable
	var write: Callable

	func _init(knob_label: String, reader: Callable, writer: Callable) -> void:
		label = knob_label
		read = reader
		write = writer


var _knobs: Array[Knob] = []
var _drag: Drag = Drag.NONE
var _paint_value: int = Track.EMPTY
var _paint_row: int = -1
var _knob: int = -1
var _fx_pressed: bool = false
var _font: Font
var _box: StyleBoxFlat = StyleBoxFlat.new()


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	offset_left = MARGIN
	offset_right = -MARGIN
	offset_bottom = -MARGIN
	offset_top = -MARGIN - HEIGHT
	mouse_filter = Control.MOUSE_FILTER_PASS
	_knobs = [
		Knob.new("FILTER", func() -> float: return Music.cutoff, Music.set_cutoff),
		Knob.new("RESO", func() -> float: return Music.resonance, Music.set_resonance),
		Knob.new("TEMPO", _read_tempo, _write_tempo),
	]


func _ready() -> void:
	_font = get_theme_default_font()
	visibility_changed.connect(_on_visibility_changed)


func _process(delta: float) -> void:
	if not visible:
		return
	# The filter can be played from the keyboard, leaving the mouse free.
	var turn: float = Input.get_axis(Controls.FILTER_DOWN, Controls.FILTER_UP)
	if turn != 0.0:
		Music.set_cutoff(Music.cutoff + turn * KEY_TURN_SPEED * delta)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed(Controls.PLAY_TOGGLE):
		Music.set_playing(not Music.playing)
	elif event.is_action_pressed(Controls.FX_HOLD):
		Music.hold_fx(true)
	elif event.is_action_released(Controls.FX_HOLD):
		Music.hold_fx(false)
	elif event.is_action_pressed(Controls.TRACK_NEXT):
		Music.select(Music.selected + 1)
	elif event.is_action_pressed(Controls.TRACK_PREV):
		Music.select(Music.selected - 1)
	else:
		return
	get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_press(button.position)
		else:
			_release()
		accept_event()
	elif button != null and button.pressed and _is_wheel(button.button_index):
		var knob: int = _knob_at(button.position)
		if knob >= 0:
			var notch: float = 0.04 if button.button_index == MOUSE_BUTTON_WHEEL_UP else -0.04
			_nudge_knob(knob, notch)
			accept_event()
	elif motion != null and _drag != Drag.NONE:
		_drag_to(motion.position, motion.relative)
		accept_event()


func _draw() -> void:
	_fill(Rect2(Vector2.ZERO, size), PLATE, 14)
	_draw_tabs()
	_draw_transport()
	_draw_grid()
	_draw_knobs()
	_draw_fx()


# --- input ---


func _press(at: Vector2) -> void:
	for i: int in Music.song.tracks.size():
		if _tab_rect(i).has_point(at):
			Music.select(i)
			return
	if _play_rect().has_point(at):
		Music.set_playing(not Music.playing)
		return
	if _fx_rect().has_point(at):
		_fx_pressed = true
		Music.hold_fx(true)
		return
	var knob: int = _knob_at(at)
	if knob >= 0:
		_drag = Drag.KNOB
		_knob = knob
		return
	var cell: Vector2i = _cell_at(at)
	if cell.x < 0:
		return
	var track_index: int = _track_for_row(cell.y)
	var track: Track = Music.song.tracks[track_index]
	var value: int = _value_for_row(cell.y)
	Music.select(track_index)
	_paint_value = Track.EMPTY if track.steps[cell.x] == value else value
	_paint_row = cell.y
	_drag = Drag.PAINT
	Music.set_step(track_index, cell.x, _paint_value)


func _drag_to(at: Vector2, relative: Vector2) -> void:
	if _drag == Drag.KNOB:
		_nudge_knob(_knob, -relative.y * KNOB_DRAG_SPEED)
		return
	var cell: Vector2i = _cell_at(at)
	if cell.x < 0:
		return
	var track_index: int = Music.selected
	var track: Track = Music.song.tracks[track_index]
	if track.kind == Track.Kind.DRUM:
		# Painting stays on the row it started on.
		Music.set_step(track_index, cell.x, _paint_value)
	elif _paint_value == Track.EMPTY:
		if track.steps[cell.x] == _value_for_row(cell.y):
			Music.set_step(track_index, cell.x, Track.EMPTY)
	else:
		Music.set_step(track_index, cell.x, _value_for_row(cell.y))


func _release() -> void:
	if _fx_pressed:
		_fx_pressed = false
		Music.hold_fx(false)
	_drag = Drag.NONE
	_knob = -1


func _on_visibility_changed() -> void:
	if not visible:
		_release()
		Music.hold_fx(false)


func _nudge_knob(index: int, amount: float) -> void:
	var knob: Knob = _knobs[index]
	var value: float = knob.read.call()
	knob.write.call(clampf(value + amount, 0.0, 1.0))


func _is_wheel(button_index: MouseButton) -> bool:
	return button_index == MOUSE_BUTTON_WHEEL_UP or button_index == MOUSE_BUTTON_WHEEL_DOWN


func _read_tempo() -> float:
	return inverse_lerp(Song.MIN_TEMPO, Song.MAX_TEMPO, Music.song.tempo)


func _write_tempo(value: float) -> void:
	Music.set_tempo(lerpf(Song.MIN_TEMPO, Song.MAX_TEMPO, value))


# --- layout ---


func _tab_rect(index: int) -> Rect2:
	return Rect2(Vector2(PAD + index * (TAB_SIZE.x + TAB_GAP), PAD), TAB_SIZE)


func _body_top() -> float:
	return PAD + TAB_SIZE.y + 14.0


func _side_rect() -> Rect2:
	var top: float = _body_top()
	return Rect2(size.x - PAD - SIDE_WIDTH, top, SIDE_WIDTH, size.y - PAD - top)


func _play_rect() -> Rect2:
	return Rect2(size.x - PAD - 120.0, PAD, 120.0, TAB_SIZE.y)


func _fx_rect() -> Rect2:
	var side: Rect2 = _side_rect()
	return Rect2(side.position.x, side.end.y - 58.0, side.size.x, 58.0)


func _knob_center(index: int) -> Vector2:
	var side: Rect2 = _side_rect()
	var slot: float = side.size.x / _knobs.size()
	return Vector2(side.position.x + slot * (index + 0.5), side.position.y + KNOB_RADIUS + 10.0)


func _knob_at(at: Vector2) -> int:
	for i: int in _knobs.size():
		if _knob_center(i).distance_to(at) < KNOB_RADIUS + 10.0:
			return i
	return -1


## The area the step cells fill, to the right of the row labels.
func _cells_rect() -> Rect2:
	var top: float = _body_top()
	var left: float = PAD + LABEL_WIDTH
	var right: float = size.x - PAD - SIDE_WIDTH - 18.0
	return Rect2(left, top, right - left, size.y - PAD - top)


func _row_count() -> int:
	if Music.selected_track().kind == Track.Kind.DRUM:
		return _drum_tracks().size()
	return Song.NOTE_ROWS


func _cell_rect(column: int, row: int) -> Rect2:
	var area: Rect2 = _cells_rect()
	var beats: int = Song.STEPS / Music.STEPS_PER_BEAT
	var width: float = (area.size.x - (beats - 1) * BEAT_GAP) / Song.STEPS
	var height: float = area.size.y / _row_count()
	var x: float = column * width + (column / Music.STEPS_PER_BEAT) * BEAT_GAP
	var cell: Rect2 = Rect2(area.position + Vector2(x, row * height), Vector2(width, height))
	return cell.grow(-CELL_GAP / 2.0)


## The cell under a point as (column, row), or (-1, -1).
func _cell_at(at: Vector2) -> Vector2i:
	for row: int in _row_count():
		for column: int in Song.STEPS:
			if _cell_rect(column, row).grow(CELL_GAP / 2.0).has_point(at):
				return Vector2i(column, row)
	return Vector2i(-1, -1)


func _drum_tracks() -> Array[int]:
	var found: Array[int] = []
	for i: int in Music.song.tracks.size():
		if Music.song.tracks[i].kind == Track.Kind.DRUM:
			found.append(i)
	return found


## Which track a grid row edits.
func _track_for_row(row: int) -> int:
	if Music.selected_track().kind == Track.Kind.DRUM:
		return _drum_tracks()[row]
	return Music.selected


## The step value a grid row stands for: a drum hit, or a note row counted
## from the bottom.
func _value_for_row(row: int) -> int:
	if Music.selected_track().kind == Track.Kind.DRUM:
		return 0
	return Song.NOTE_ROWS - 1 - row


# --- drawing ---


func _draw_tabs() -> void:
	for i: int in Music.song.tracks.size():
		var track: Track = Music.song.tracks[i]
		var rect: Rect2 = _tab_rect(i)
		var active: bool = i == Music.selected
		var fill: Color = track.color if active else track.color * Color(1.0, 1.0, 1.0, 0.16)
		_fill(rect, fill, 8)
		var meter: Rect2 = Rect2(rect.position.x, rect.end.y + 3.0, rect.size.x, 3.0)
		meter.size.x *= Music.level(track.id)
		draw_rect(meter, track.color)
		_text(rect, track.title, Color(0.05, 0.04, 0.09) if active else TEXT)


func _draw_transport() -> void:
	var rect: Rect2 = _play_rect()
	var on: Color = Color(0.3, 1.0, 0.5)
	_fill(rect, on if Music.playing else Color(1.0, 1.0, 1.0, 0.14), 8)
	var label: String = "STOP" if Music.playing else "PLAY"
	_text(rect, label + "  space", Color(0.05, 0.04, 0.09) if Music.playing else TEXT)
	var tempo: Rect2 = Rect2(rect.position.x - 130.0, rect.position.y, 120.0, rect.size.y)
	_text(tempo, "%d BPM" % roundi(Music.song.tempo), DIM_TEXT)


func _draw_grid() -> void:
	var area: Rect2 = _cells_rect()
	var drums: bool = Music.selected_track().kind == Track.Kind.DRUM
	for row: int in _row_count():
		var track: Track = Music.song.tracks[_track_for_row(row)]
		var value: int = _value_for_row(row)
		var first: Rect2 = _cell_rect(0, row)
		var label: Rect2 = Rect2(PAD, first.position.y, LABEL_WIDTH - 8.0, first.size.y)
		if drums:
			var current: bool = _track_for_row(row) == Music.selected
			_text(label, track.title, TEXT if current else DIM_TEXT)
		elif value % Song.SCALE.size() == 0:
			# Rows on the scale's root note get a marker: the "home" notes.
			var stripe: Rect2 = Rect2(area.position.x, first.position.y, area.size.x, first.size.y)
			draw_rect(stripe, ROOT_ROW)
			_text(label, "home", DIM_TEXT)
		for column: int in Song.STEPS:
			var cell: Rect2 = _cell_rect(column, row)
			var lit: bool = track.steps[column] == value
			var fill: Color = CELL_DOWNBEAT if column % Music.STEPS_PER_BEAT == 0 else CELL_OFF
			if lit:
				fill = track.color
			if Music.playing and column == Music.step:
				fill = fill.lerp(Color.WHITE, 0.55 if lit else 0.12)
			_fill(cell, fill, 5)
	if Music.playing:
		var head: Rect2 = _cell_rect(Music.step, 0)
		draw_rect(Rect2(head.position.x, area.position.y, head.size.x, area.size.y), PLAYHEAD)


func _draw_knobs() -> void:
	for i: int in _knobs.size():
		var knob: Knob = _knobs[i]
		var center: Vector2 = _knob_center(i)
		var value: float = knob.read.call()
		var end: float = KNOB_SWEEP_START + KNOB_SWEEP * value
		var track: float = KNOB_SWEEP_START + KNOB_SWEEP
		draw_arc(center, KNOB_RADIUS, KNOB_SWEEP_START, track, 40, CELL_DOWNBEAT, 6.0, true)
		draw_arc(center, KNOB_RADIUS, KNOB_SWEEP_START, end, 40, FX_COLOR, 6.0, true)
		var tip: Vector2 = center + Vector2.from_angle(end) * (KNOB_RADIUS - 9.0)
		draw_line(center, tip, TEXT, 3.0, true)
		var label: Rect2 = Rect2(center.x - 50.0, center.y + KNOB_RADIUS + 6.0, 100.0, 20.0)
		var hint: String = "   Z X" if i == 0 else ""
		_text(label, knob.label + hint, TEXT if i == _knob else DIM_TEXT)


func _draw_fx() -> void:
	var rect: Rect2 = _fx_rect()
	var idle: Color = Color(FX_COLOR, 0.16)
	_fill(rect, idle.lerp(FX_COLOR, Music.fx), 10)
	_text(rect, "FX   hold F", TEXT.lerp(Color(0.05, 0.04, 0.09), Music.fx))


func _fill(rect: Rect2, color: Color, radius: int) -> void:
	_box.bg_color = color
	_box.set_corner_radius_all(radius)
	draw_style_box(_box, rect)


func _text(rect: Rect2, text: String, color: Color) -> void:
	var baseline: float = rect.position.y + rect.size.y / 2.0 + FONT_SIZE * 0.36
	var origin: Vector2 = Vector2(rect.position.x, baseline)
	draw_string(_font, origin, text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, FONT_SIZE, color)
