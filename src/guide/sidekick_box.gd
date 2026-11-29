class_name SidekickBox
extends Control
## The sidekick's dialogue box, drawn over the game: a round avatar (an empty
## circle for now, where a face will go: it breathes, pulses as it speaks and
## shows a mark when a step lands), its name, the step on the table or a line
## about what just happened, typed out like speech, and a row of marks for
## how the recipe stands. It also draws the rings over the parts to press.
##
## It only shows what it is given (`SidekickVoice` gives it); it knows
## nothing of recipes or songs. Where on the screen it sits is a `Place`: at
## the bottom on foot, under the hints at an instrument, at the side where
## an instrument fills the top (see `SidekickVoice.PLACES`).
##
## Everything is drawn in `_draw`, in the game's flat look (`Gear`).

enum Place { BOTTOM, TOP, TOP_RIGHT, LEFT }

## Letters a second as a line is typed out.
const TYPE_SPEED: float = 75.0
## The plate.
const PLATE: Color = Color(0.045, 0.035, 0.085, 0.93)
const RADIUS: int = 16
const PAD: float = 12.0
## How wide the box is: across the top or the bottom, and at the side.
const WIDE: float = 640.0
const NARROW: float = 286.0
## Room kept from the edges of the screen, and under the line of hints.
const MARGIN: float = 10.0
const UNDER_HINTS: float = 62.0
## The avatar: its radius in a wide box and in a narrow one.
const FACE: float = 25.0
const FACE_SMALL: float = 17.0
## In a narrow box, the room under the face for the step's title.
const NARROW_TITLE: float = 24.0
## Sizes of the lettering: the line said, the reason under it, the small print.
const SAY_SIZE: int = 16
const WHY_SIZE: int = 13
const SMALL_SIZE: int = 11
const LINE_GAP: float = 4.0
## A row of the list of things to try: two of them are no higher than a
## step's two rows, so the list covers no more of an instrument than a step.
const LIST_ROW: float = 17.0
## The colours of the lettering.
const SAY_COLOR: Color = Color(1.0, 1.0, 1.0, 0.96)
const WHY_COLOR: Color = Color(0.72, 0.84, 0.9, 0.86)
const DIM: Color = Color(1.0, 1.0, 1.0, 0.45)
## What each mood colours the avatar and the edge of the plate.
const MOODS: Dictionary[StringName, Color] = {
	&"plain": Color(0.3, 1.0, 0.9),
	&"praise": Color(0.35, 1.0, 0.5),
	&"own": Color(0.55, 0.78, 1.0),
	&"drift": Color(1.0, 0.62, 0.38),
	&"hint": Color(1.0, 0.8, 0.3),
	&"bye": Color(1.0, 0.45, 0.78),
}
## The marks: a step done, one put aside, one still open.
const DONE_COLOR: Color = Color(0.35, 1.0, 0.5)
const ASIDE_COLOR: Color = Color(1.0, 0.62, 0.38)
const OPEN_COLOR: Color = Color(1.0, 1.0, 1.0, 0.22)
const MARK: float = 4.0
const MARK_GAP: float = 11.0
## How fast it comes and goes, and how long the burst of a step landing is.
const APPEAR: float = 7.0
const BURST: float = 0.7
## The rings over parts to press.
const RING: float = 15.0

## The name over what it says.
var speaker: String = "SIDEKICK"
var place: Place = Place.BOTTOM:
	set(where):
		if where != place:
			place = where
			_wrap_text()
## How far to the right the screen is the box's to use, on foot: something
## else stands beyond it (the god mode panel, at the right of the screen).
## `INF`: all of it.
var right_edge: float = INF:
	set(edge):
		if edge != right_edge:
			right_edge = edge
			_wrap_text()
			queue_redraw()
## What drawing it took the last time, in millionths of a second, smoothed
## (the script's side of it), and how often it has been drawn: for measuring.
var cost_usec: float = 0.0
var draws: int = 0

## What it says: a few words over it in small print (the step's title), the
## line (bright) and under it the reason (softer), each wrapped into rows.
var _title: String = ""
var _say: String = ""
var _why: String = ""
var _say_rows: PackedStringArray = PackedStringArray()
var _why_rows: PackedStringArray = PackedStringArray()
## What the small print at the bottom right says: the keys.
var _keys: String = ""
var _mood: StringName = &"plain"
## How many letters are out, and how many there are.
var _typed: float = 0.0
var _letters: int = 0
var _marks: PackedInt32Array = PackedInt32Array()
var _current: int = -1
var _progress: float = 0.0
## Shown progress, eased after the real one.
var _bar: float = 0.0
## 0 away to 1 there; and whether it is wanted.
var _there: float = 0.0
var _wanted: bool = false
var _clock: float = 0.0
var _frame: int = 0
## The voice in the avatar: jumps as letters come, falls away after.
var _voice: float = 0.0
## Seconds left of the burst when a step lands, and the mark inside the face.
var _burst: float = 0.0
var _face_mark: StringName = &""
var _rings: PackedVector2Array = PackedVector2Array()
var _numbered: bool = false
## Things to try, listed under the line, and which of them have been done.
var _list: PackedStringArray = PackedStringArray()
var _list_done: PackedByteArray = PackedByteArray()


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _process(delta: float) -> void:
	_clock += delta
	_there = move_toward(_there, 1.0 if _wanted else 0.0, delta * APPEAR)
	visible = _there > 0.0 or not _rings.is_empty()
	if not visible:
		return
	if _typed < _letters:
		var before: int = int(_typed)
		_typed = minf(_typed + delta * TYPE_SPEED, _letters)
		if int(_typed) != before:
			_voice = minf(_voice + 0.35, 1.0)
	_voice = maxf(_voice - delta * 3.2, 0.0)
	_burst = maxf(_burst - delta, 0.0)
	_bar = lerpf(_bar, _progress, 1.0 - exp(-10.0 * delta))
	# At rest it only breathes: drawn every other frame, that is as smooth.
	_frame += 1
	var lively: bool = _typed < _letters or _burst > 0.0 or _voice > 0.02 or _there < 1.0
	if not lively and absf(_bar - _progress) < 0.002 and _frame % 2 == 1:
		return
	queue_redraw()


# --- what it is given ---


func open() -> void:
	_wanted = true


func close() -> void:
	_wanted = false


func is_open() -> bool:
	return _wanted


## A line about what just happened.
func show_line(text: String, mood: StringName) -> void:
	_title = ""
	_say = text
	_why = ""
	_list = PackedStringArray()
	_keys = "F2  next"
	_set_mood(mood)
	_face_mark = mood
	if mood == &"praise":
		_burst = BURST
	_begin()


## The step on the table: its title, what to do, why, and what the small
## print says about the keys.
func show_brief(
	title: String, say: String, why: String, keys: String, mood: StringName = &"plain"
) -> void:
	_title = title
	_say = say
	_why = why
	_list = PackedStringArray()
	_keys = keys
	_set_mood(mood)
	_face_mark = &"" if mood == &"plain" else mood
	if mood == &"praise":
		_burst = BURST
	_begin()


## A list of things to try under a line, each with a mark that fills once it
## has been done (`done`, a 1 for each that has). Given again with the same
## line, only the marks change: the line is not typed out again.
func show_list(
	title: String, say: String, items: PackedStringArray, done: PackedByteArray, keys: String
) -> void:
	var again: bool = say == _say and title == _title and not _list.is_empty()
	_title = title
	_say = say
	_why = ""
	_list = items
	_list_done = done
	_keys = keys
	_set_mood(&"own")
	_face_mark = &""
	if not again:
		_begin()


## Change what the small print says about the keys (or, in their place,
## where to go), without saying the line again.
func set_keys(keys: String) -> void:
	_keys = keys


func set_marks(marks: PackedInt32Array, current: int, progress: float) -> void:
	_marks = marks
	if current != _current:
		_bar = 0.0
	_current = current
	_progress = progress


## The points of the screen to ring: parts to press. Numbered, if they are
## pressed in order.
func set_rings(points: PackedVector2Array, numbered: bool) -> void:
	_rings = points
	_numbered = numbered


## Whether a line is still being typed out.
func is_typing() -> bool:
	return _typed < _letters


func finish_typing() -> void:
	_typed = _letters


## What it says now, all of it (for tests): the title, the line, the reason
## and the small print (the keys, or where to go), a row each.
func says() -> String:
	return "\n".join(PackedStringArray([_title, _say, _why, _keys]))


## The list of things to try as it is shown now (for tests): a row each, a
## done one with "x " in front.
func listed() -> PackedStringArray:
	var rows: PackedStringArray = PackedStringArray()
	for index: int in _list.size():
		var done: bool = index < _list_done.size() and _list_done[index] != 0
		rows.append(("x " if done else "") + _list[index])
	return rows


## The points of the screen that are ringed now.
func rings() -> PackedVector2Array:
	return _rings


## Where the plate is on the screen.
func plate() -> Rect2:
	var narrow: bool = place == Place.LEFT
	var room: float = _room()
	var wide: float = minf(NARROW if narrow else WIDE, room - MARGIN * 2.0)
	var rows: float = _rows_height()
	var high: float = PAD * 2.0 + SMALL_SIZE + 6.0 + rows
	if narrow:
		# The face and the name over a row for the title, and the keys under it all.
		high = PAD * 2.0 + FACE_SMALL * 2.0 + NARROW_TITLE + rows + SMALL_SIZE + 6.0
	high = maxf(high, (FACE_SMALL if narrow else FACE) * 2.0 + PAD * 2.0)
	match place:
		Place.TOP:
			return Rect2((size.x - wide) / 2.0, UNDER_HINTS, wide, high)
		Place.TOP_RIGHT:
			return Rect2(size.x - wide - MARGIN, UNDER_HINTS, wide, high)
		Place.LEFT:
			return Rect2(MARGIN, UNDER_HINTS + 6.0, wide, high)
	return Rect2((room - wide) / 2.0, size.y - high - MARGIN - 6.0, wide, high)


# --- inside ---


## How much of the screen's width is the box's: all of it, or on foot up to
## what stands at the right (`right_edge`).
func _room() -> float:
	return minf(size.x, right_edge) if place == Place.BOTTOM else size.x


func _set_mood(mood: StringName) -> void:
	_mood = mood if MOODS.has(mood) else &"plain"


func _begin() -> void:
	_wrap_text()
	_typed = 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_wrap_text()


## How wide the lettering may be.
func _text_width() -> float:
	if place == Place.LEFT:
		return NARROW - PAD * 2.0
	return minf(WIDE, _room() - MARGIN * 2.0) - PAD * 3.0 - FACE * 2.0


func _wrap_text() -> void:
	_say_rows = _wrap(_say, SAY_SIZE, _text_width())
	_why_rows = _wrap(_why, WHY_SIZE, _text_width())
	_letters = _say.length() + _why.length()


func _rows_height() -> float:
	var high: float = _say_rows.size() * (SAY_SIZE + LINE_GAP)
	if not _why_rows.is_empty():
		high += 2.0 + _why_rows.size() * (WHY_SIZE + LINE_GAP)
	if not _list.is_empty():
		high += 4.0 + ceili(_list.size() / float(_list_columns())) * LIST_ROW
	return high


## The list stands in two columns, or one where the box is narrow.
func _list_columns() -> int:
	return 1 if place == Place.LEFT else 2


## Words put into rows no wider than `wide`, so that a line being typed out
## never jumps from one row to the next.
static func _wrap(text: String, letter_size: int, wide: float) -> PackedStringArray:
	var rows: PackedStringArray = PackedStringArray()
	if text.is_empty():
		return rows
	var font: Font = ThemeDB.fallback_font
	var row: String = ""
	for word: String in text.split(" ", false):
		var longer: String = word if row.is_empty() else "%s %s" % [row, word]
		var fits: bool = (
			font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, letter_size).x <= wide
		)
		if fits or row.is_empty():
			row = longer
		else:
			rows.append(row)
			row = word
	rows.append(row)
	return rows


func _draw() -> void:
	var started: int = Time.get_ticks_usec()
	_draw_rings()
	if _there > 0.0:
		_draw_plate()
	cost_usec = lerpf(cost_usec, Time.get_ticks_usec() - started, 0.05)
	draws += 1


func _draw_plate() -> void:
	var ease_in: float = 1.0 - pow(1.0 - _there, 3.0)
	var box: Rect2 = plate()
	# It rises into place from a little below (or drops from above).
	var from: float = 14.0 if place == Place.BOTTOM else -14.0
	box.position.y += from * (1.0 - ease_in)
	var tint: Color = MOODS[_mood]
	var flash: float = _burst / BURST
	# A soft shadow under it lifts it off the picture.
	var shadow: Rect2 = Rect2(box.position + Vector2(0.0, 4.0), box.size).grow(2.0)
	Gear.fill(self, shadow, Color(0.0, 0.0, 0.0, 0.28 * ease_in), RADIUS + 2)
	Gear.fill(self, box, Color(PLATE, PLATE.a * ease_in), RADIUS)
	Gear.outline(self, box, Color(tint, (0.28 + 0.5 * flash + 0.12 * _voice) * ease_in), RADIUS, 2)
	var narrow: bool = place == Place.LEFT
	var face: float = FACE_SMALL if narrow else FACE
	var middle: Vector2 = box.position + Vector2(PAD + face, PAD + face)
	if not narrow:
		middle.y = box.position.y + box.size.y / 2.0
	_draw_face(middle, face, tint, ease_in)
	var left: float = box.position.x + PAD * 2.0 + face * 2.0
	var top: float = box.position.y + PAD
	var right: float = box.end.x - PAD
	_draw_head(Rect2(left, top, right - left, SMALL_SIZE + 4.0), tint, ease_in)
	if narrow:
		left = box.position.x + PAD
		top = box.position.y + PAD + face * 2.0 + NARROW_TITLE
		_small(_title, Vector2(left, top - 8.0), Color(1.0, 1.0, 1.0, 0.62 * ease_in), right - left)
		_small(_keys, Vector2(left, box.end.y - 9.0), _keys_color(tint, ease_in), right - left)
	else:
		top += SMALL_SIZE + 8.0
	_draw_rows(Vector2(left, top), ease_in)
	if _bar > 0.005 and _current >= 0:
		var bar: float = (box.size.x - RADIUS * 2.0) * clampf(_bar, 0.0, 1.0)
		draw_rect(
			Rect2(box.position.x + RADIUS, box.end.y - 3.0, bar, 2.0),
			Color(DONE_COLOR, 0.85 * ease_in)
		)


## A row of small print, cut off at `room` wide.
func _small(text: String, at: Vector2, color: Color, room: float) -> void:
	if not text.is_empty() and room > 8.0:
		draw_string(
			ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, room, SMALL_SIZE, color
		)


## The keys are dim, but the one that answers the sidekick is in its colour.
func _keys_color(tint: Color, alpha: float) -> Color:
	if not _keys.begins_with("F3"):
		return Color(tint, 0.95 * alpha)
	return Color(DIM, DIM.a * alpha)


## The avatar: an empty circle that is somebody. It breathes, its ring
## swells with each letter it says, waves go out from it while it speaks, a
## ring bursts from it when a step lands, and a small mark sits in it for
## the moment (a tick, a wave for "your way", a question).
func _draw_face(at: Vector2, radius: float, tint: Color, alpha: float) -> void:
	var breath: float = sin(_clock * 1.9) * 0.6
	var swell: float = radius + breath + _voice * 2.6
	draw_circle(at, swell + 3.0, Color(tint, 0.08 * alpha))
	draw_circle(at, swell, Color(0.02, 0.02, 0.05, 0.9 * alpha))
	draw_arc(at, swell, 0.0, TAU, 48, Color(tint, 0.9 * alpha), 2.5, true)
	draw_arc(at, swell - 4.5, 0.0, TAU, 40, Color(tint, 0.18 * alpha), 1.0, true)
	if _voice > 0.02:
		for wave: int in 2:
			var out: float = fposmod(_clock * 1.6 + wave * 0.5, 1.0)
			draw_arc(
				at,
				swell + 3.0 + out * 9.0,
				0.0,
				TAU,
				40,
				Color(tint, (1.0 - out) * 0.35 * _voice * alpha),
				1.5,
				true
			)
	if _burst > 0.0:
		var gone: float = 1.0 - _burst / BURST
		draw_arc(
			at,
			swell + gone * 26.0,
			0.0,
			TAU,
			48,
			Color(tint, (1.0 - gone) * 0.8 * alpha),
			3.0,
			true
		)
	var ink: Color = Color(tint, 0.95 * alpha)
	var unit: float = radius * 0.4
	match _face_mark:
		&"praise":
			var tick: PackedVector2Array = PackedVector2Array(
				[
					at + Vector2(-unit, 0.0),
					at + Vector2(-unit * 0.25, unit * 0.75),
					at + Vector2(unit, -unit * 0.7)
				]
			)
			draw_polyline(tick, ink, 3.0, true)
		&"drift", &"own":
			var wave: PackedVector2Array = PackedVector2Array()
			for point: int in 13:
				var along: float = point / 12.0
				wave.append(
					(
						at
						+ Vector2(
							(along - 0.5) * unit * 2.4, sin(along * TAU + _clock * 3.0) * unit * 0.4
						)
					)
				)
			draw_polyline(wave, ink, 2.5, true)
		&"hint":
			Gear.text(
				self,
				Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0),
				"?",
				20,
				ink
			)
		_:
			# Nobody's face yet: a level line that stirs as it speaks.
			var mouth: float = unit * (0.5 + _voice * 0.5)
			var open: float = _voice * unit * 0.5 * absf(sin(_clock * 19.0))
			draw_line(
				at + Vector2(-mouth, open),
				at + Vector2(mouth, open),
				Color(ink, 0.5 * alpha),
				2.0,
				true
			)
			draw_line(
				at + Vector2(-mouth, -open),
				at + Vector2(mouth, -open),
				Color(ink, 0.5 * alpha),
				2.0,
				true
			)


## The row over the lettering: who speaks, what the step is called, and the
## marks of the recipe at the right.
func _draw_head(row: Rect2, tint: Color, alpha: float) -> void:
	var font: Font = ThemeDB.fallback_font
	var baseline: float = row.position.y + SMALL_SIZE
	draw_string(
		font,
		Vector2(row.position.x, baseline),
		speaker,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		SMALL_SIZE,
		Color(tint, 0.95 * alpha)
	)
	var marks_wide: float = _marks.size() * MARK_GAP
	if place == Place.LEFT:
		# Beside the face: the name, and the marks under it.
		_draw_marks(Vector2(row.position.x + MARK, row.position.y + SMALL_SIZE + 13.0), alpha)
		return
	_draw_marks(Vector2(row.end.x - marks_wide + MARK_GAP / 2.0, row.position.y + 6.0), alpha)
	# From the right: the marks, the keys beside them, and the title in what
	# room is left after the name.
	var keys_wide: float = font.get_string_size(_keys, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL_SIZE).x
	var keys_at: float = row.end.x - marks_wide - 14.0 - keys_wide
	_small(_keys, Vector2(keys_at, baseline), _keys_color(tint, alpha), keys_wide + 2.0)
	var name_wide: float = (
		font.get_string_size(speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL_SIZE).x
	)
	var title_at: float = row.position.x + name_wide + 14.0
	_small(
		_title,
		Vector2(title_at, baseline),
		Color(1.0, 1.0, 1.0, 0.62 * alpha),
		keys_at - title_at - 12.0
	)


## A mark a step: filled when done, a hollow ring when put aside, dim while
## open; the one on the table a ring that fills as the step gets nearer.
func _draw_marks(from: Vector2, alpha: float) -> void:
	for index: int in _marks.size():
		var at: Vector2 = from + Vector2(index * MARK_GAP, 0.0)
		match _marks[index]:
			GuideFollower.Mark.DONE:
				draw_circle(at, MARK, Color(DONE_COLOR, 0.95 * alpha))
			GuideFollower.Mark.ASIDE:
				draw_arc(at, MARK - 0.5, 0.0, TAU, 16, Color(ASIDE_COLOR, 0.9 * alpha), 1.5, true)
			_:
				if index != _current:
					draw_circle(at, MARK - 1.0, Color(OPEN_COLOR, OPEN_COLOR.a * alpha))
					continue
				var beat: float = 0.5 + 0.5 * sin(_clock * 4.0)
				draw_arc(
					at,
					MARK + 1.0,
					0.0,
					TAU,
					20,
					Color(1.0, 1.0, 1.0, (0.55 + 0.4 * beat) * alpha),
					1.5,
					true
				)
				if _bar > 0.01:
					draw_circle(
						at, (MARK - 1.0) * clampf(_bar, 0.25, 1.0), Color(DONE_COLOR, 0.9 * alpha)
					)


## The lettering, as far as it has been typed out.
func _draw_rows(from: Vector2, alpha: float) -> void:
	var font: Font = ThemeDB.fallback_font
	var left: int = int(_typed)
	var y: float = from.y
	for row: String in _say_rows:
		y += SAY_SIZE
		var shown: String = row.substr(0, left)
		left = maxi(left - row.length() - 1, 0)
		draw_string(
			font,
			Vector2(from.x, y),
			shown,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			SAY_SIZE,
			Color(SAY_COLOR, SAY_COLOR.a * alpha)
		)
		y += LINE_GAP
	y += 2.0
	for row: String in _why_rows:
		y += WHY_SIZE
		var shown: String = row.substr(0, left)
		left = maxi(left - row.length() - 1, 0)
		draw_string(
			font,
			Vector2(from.x, y),
			shown,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			WHY_SIZE,
			Color(WHY_COLOR, WHY_COLOR.a * alpha)
		)
		y += LINE_GAP
	if _list.is_empty():
		return
	# The list: a mark and a few words each, done ones green and dimmed.
	y += 4.0
	var columns: int = _list_columns()
	var column: float = _text_width() / columns
	for index: int in _list.size():
		var at: Vector2 = Vector2(
			from.x + (index % columns) * column,
			y + floori(index / float(columns)) * LIST_ROW + WHY_SIZE
		)
		var done: bool = index < _list_done.size() and _list_done[index] != 0
		var dot: Vector2 = at + Vector2(MARK, -MARK - 0.5)
		if done:
			draw_circle(dot, MARK, Color(DONE_COLOR, 0.95 * alpha))
		else:
			draw_arc(dot, MARK - 0.5, 0.0, TAU, 16, Color(1.0, 1.0, 1.0, 0.6 * alpha), 1.5, true)
		var ink: Color = Color(DONE_COLOR, 0.6 * alpha) if done else Color(SAY_COLOR, 0.92 * alpha)
		draw_string(
			font,
			at + Vector2(MARK * 2.0 + 7.0, 0.0),
			_list[index],
			HORIZONTAL_ALIGNMENT_LEFT,
			column - MARK * 2.0 - 12.0,
			WHY_SIZE,
			ink
		)


## A ring that breathes over each part to press, and its number if they go
## in order.
func _draw_rings() -> void:
	if _rings.is_empty():
		return
	var beat: float = 0.5 + 0.5 * sin(_clock * 5.0)
	var tint: Color = MOODS[&"plain"]
	for index: int in _rings.size():
		var at: Vector2 = _rings[index]
		draw_arc(at, RING + beat * 4.0, 0.0, TAU, 32, Color(tint, 0.9 - beat * 0.35), 2.5, true)
		draw_arc(
			at, RING + 7.0 + beat * 7.0, 0.0, TAU, 32, Color(tint, 0.3 * (1.0 - beat)), 1.5, true
		)
		if _numbered and _rings.size() > 1:
			var tag: Rect2 = Rect2(at + Vector2(RING * 0.6, -RING * 1.7), Vector2(18.0, 18.0))
			Gear.fill(self, tag, tint, 9)
			Gear.text(self, tag, str(index + 1), 12, Gear.DARK_TEXT)
