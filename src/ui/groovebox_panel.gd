class_name GrooveboxPanel
extends Control
## The groovebox as you play it when seated: track tabs, a step grid, knobs,
## transport and the held effect. Drawn entirely in code.
##
## Drum tracks share one grid, a row each. A synth track gets a note grid: the
## notes of the song's key, low notes at the bottom, one bar at a time.
##
## This is still the first prototype's panel, kept working on top of the real
## note model until the core groovebox replaces it. It shows only notes that
## are in the key and in the track's home register, and writes only short
## notes at one velocity.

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
const STEPS: int = Song.STEPS_PER_BAR
## Rows of the note grid: this many notes of the key, up from the track's
## home pitch.
const NOTE_ROWS: int = 12
const BAR_WIDTH: float = 100.0
## The engine parameter of the held effect: 0 is off, 1 the stutter.
const FX: String = "fx"


## A knob for one of the engine's song parameters, by name.
class Knob:
	var label: String
	var param: String

	func _init(knob_label: String, param_name: String) -> void:
		label = knob_label
		param = param_name

	func read() -> float:
		return Param.position(Music.param_info(param), Music.get_param(param))

	func write(position: float) -> void:
		Music.set_param(param, Param.value(Music.param_info(param), position))


var _knobs: Array[Knob] = []
var _drag: Drag = Drag.NONE
## The bar of the pattern the grid shows.
var _bar: int = 0
## Whether the stroke being painted places notes or removes them, and the
## drum track it stays on.
var _paint_on: bool = true
var _paint_track: int = 0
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
		Knob.new("FILTER", "cutoff"), Knob.new("RESO", "resonance"), Knob.new("TEMPO", "tempo")
	]


func _ready() -> void:
	_font = get_theme_default_font()
	visibility_changed.connect(_on_visibility_changed)


func _process(delta: float) -> void:
	if not visible:
		return
	_bar = clampi(_bar, 0, Music.song.bars() - 1)
	# The filter can be played from the keyboard, leaving the mouse free.
	var turn: float = Input.get_axis(Controls.FILTER_DOWN, Controls.FILTER_UP)
	if turn != 0.0:
		_nudge_knob(0, turn * KEY_TURN_SPEED * delta)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed(Controls.PLAY_TOGGLE):
		Music.set_playing(not Music.playing)
	elif event.is_action_pressed(Controls.FX_HOLD):
		Music.set_param(FX, 1.0)
	elif event.is_action_released(Controls.FX_HOLD):
		Music.set_param(FX, 0.0)
	elif event.is_action_pressed(Controls.TRACK_NEXT):
		Music.selected += 1
	elif event.is_action_pressed(Controls.TRACK_PREV):
		Music.selected -= 1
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
			Music.selected = i
			return
	if _play_rect().has_point(at):
		Music.set_playing(not Music.playing)
		return
	if _bar_rect().has_point(at):
		_bar = (_bar + 1) % Music.song.bars()
		return
	if _fx_rect().has_point(at):
		_fx_pressed = true
		Music.set_param(FX, 1.0)
		return
	var knob: int = _knob_at(at)
	if knob >= 0:
		_drag = Drag.KNOB
		_knob = knob
		return
	var cell: Vector2i = _cell_at(at)
	if cell.x < 0:
		return
	_paint_track = _track_for_row(cell.y)
	Music.selected = _paint_track
	_paint_on = not _lit(_paint_track, cell)
	_drag = Drag.PAINT
	_paint(cell)


func _drag_to(at: Vector2, relative: Vector2) -> void:
	if _drag == Drag.KNOB:
		_nudge_knob(_knob, -relative.y * KNOB_DRAG_SPEED)
		return
	var cell: Vector2i = _cell_at(at)
	if cell.x >= 0:
		_paint(cell)


## Place or remove the note of one cell, as the stroke in progress does. A
## stroke on a drum stays on the row it started on.
func _paint(cell: Vector2i) -> void:
	if _lit(_paint_track, cell) == _paint_on:
		return
	var step: int = _step_for_column(cell.x)
	var pitch: int = _pitch_for_row(cell.y)
	if not _paint_on:
		Music.remove_note(_paint_track, step, pitch)
	elif Music.put_note(_paint_track, step, pitch) != null and not Music.playing:
		# With the loop stopped the new note is played once, so writing is
		# never silent.
		Music.play_note(_paint_track, pitch)


## Whether a note starts in a cell of the grid, read as a cell of `track`.
func _lit(track: int, cell: Vector2i) -> bool:
	return Music.song.tracks[track].has_note(_step_for_column(cell.x), _pitch_for_row(cell.y))


func _release() -> void:
	if _fx_pressed:
		_fx_pressed = false
		Music.set_param(FX, 0.0)
	_drag = Drag.NONE
	_knob = -1


func _on_visibility_changed() -> void:
	if not visible:
		_release()
		Music.set_param(FX, 0.0)


func _nudge_knob(index: int, amount: float) -> void:
	var knob: Knob = _knobs[index]
	knob.write(clampf(knob.read() + amount, 0.0, 1.0))


func _is_wheel(button_index: MouseButton) -> bool:
	return button_index == MOUSE_BUTTON_WHEEL_UP or button_index == MOUSE_BUTTON_WHEEL_DOWN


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


## The button that steps through the bars of the pattern.
func _bar_rect() -> Rect2:
	var play: Rect2 = _play_rect()
	return Rect2(play.position.x - 140.0 - BAR_WIDTH, play.position.y, BAR_WIDTH, play.size.y)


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


## The track the groovebox is pointed at.
func _track() -> Track:
	return Music.song.tracks[Music.selected]


## The area the step cells fill, to the right of the row labels.
func _cells_rect() -> Rect2:
	var top: float = _body_top()
	var left: float = PAD + LABEL_WIDTH
	var right: float = size.x - PAD - SIDE_WIDTH - 18.0
	return Rect2(left, top, right - left, size.y - PAD - top)


func _row_count() -> int:
	if _track().is_drum():
		return _drum_tracks().size()
	return NOTE_ROWS


func _cell_rect(column: int, row: int) -> Rect2:
	var area: Rect2 = _cells_rect()
	var beats: int = STEPS / Song.STEPS_PER_BEAT
	var width: float = (area.size.x - (beats - 1) * BEAT_GAP) / STEPS
	var height: float = area.size.y / _row_count()
	var x: float = column * width + (column / Song.STEPS_PER_BEAT) * BEAT_GAP
	var cell: Rect2 = Rect2(area.position + Vector2(x, row * height), Vector2(width, height))
	return cell.grow(-CELL_GAP / 2.0)


## The cell under a point as (column, row), or (-1, -1).
func _cell_at(at: Vector2) -> Vector2i:
	for row: int in _row_count():
		for column: int in STEPS:
			if _cell_rect(column, row).grow(CELL_GAP / 2.0).has_point(at):
				return Vector2i(column, row)
	return Vector2i(-1, -1)


func _drum_tracks() -> Array[int]:
	var found: Array[int] = []
	for i: int in Music.song.tracks.size():
		if Music.song.tracks[i].is_drum():
			found.append(i)
	return found


## Which track a grid row edits.
func _track_for_row(row: int) -> int:
	if _track().is_drum():
		return _drum_tracks()[row]
	return Music.selected


## The pitch a grid row stands for. The note grid lists the notes of the key
## upwards from the track's home pitch, highest at the top. A drum row has no
## pitch of its own.
func _pitch_for_row(row: int) -> int:
	var track: Track = _track()
	if track.is_drum():
		return Note.DRUM_PITCH
	var in_key: PackedInt32Array = Music.song.key.pitches(track.home_pitch, Note.MAX_PITCH)
	return in_key[mini(NOTE_ROWS - 1 - row, in_key.size() - 1)]


## The step of the pattern a grid column stands for, in the bar being shown.
func _step_for_column(column: int) -> int:
	return _bar * STEPS + column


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
	var bar: Rect2 = _bar_rect()
	_fill(bar, Color(1.0, 1.0, 1.0, 0.14), 8)
	_text(bar, "BAR %d / %d" % [_bar + 1, Music.song.bars()], TEXT)


func _draw_grid() -> void:
	var area: Rect2 = _cells_rect()
	var drums: bool = _track().is_drum()
	var length: int = Music.song.length
	var head: int = Music.step - _bar * STEPS if Music.playing else -1
	for row: int in _row_count():
		var track: Track = Music.song.tracks[_track_for_row(row)]
		var pitch: int = _pitch_for_row(row)
		var first: Rect2 = _cell_rect(0, row)
		var label: Rect2 = Rect2(PAD, first.position.y, LABEL_WIDTH - 8.0, first.size.y)
		if drums:
			var current: bool = _track_for_row(row) == Music.selected
			_text(label, track.title, TEXT if current else DIM_TEXT)
		else:
			# Rows on the key's root note get a marker: the "home" notes.
			var home: bool = Music.song.key.is_root(pitch)
			if home:
				var stripe: Rect2 = Rect2(
					area.position.x, first.position.y, area.size.x, first.size.y
				)
				draw_rect(stripe, ROOT_ROW)
			_text(label, SongKey.pitch_name(pitch), TEXT if home else DIM_TEXT)
		for column: int in STEPS:
			var step: int = _step_for_column(column)
			var note: Note = track.note_over(step, pitch, length) if step < length else null
			var fill: Color = CELL_DOWNBEAT if column % Song.STEPS_PER_BEAT == 0 else CELL_OFF
			if step >= length:
				fill = Color(fill, fill.a * 0.3)
			elif note != null:
				# A held note shows dimmer after the step it starts on.
				fill = track.color if note.step == step else Color(track.color, 0.45)
			if column == head:
				fill = fill.lerp(Color.WHITE, 0.55 if note != null else 0.12)
			_fill(_cell_rect(column, row), fill, 5)
	if head >= 0 and head < STEPS:
		var top: Rect2 = _cell_rect(head, 0)
		draw_rect(Rect2(top.position.x, area.position.y, top.size.x, area.size.y), PLAYHEAD)


func _draw_knobs() -> void:
	for i: int in _knobs.size():
		var knob: Knob = _knobs[i]
		var center: Vector2 = _knob_center(i)
		var value: float = knob.read()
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
