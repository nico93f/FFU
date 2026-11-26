class_name LabSlider
extends Control
## A slider drawn for the lab: one handle (a value) or two (a range), what
## the kit's maker usually makes as a band behind it, a mark for the alien's
## own value, and the number written beside it. Press anywhere on it and the
## nearest handle jumps there and follows the pointer.
##
## It does not take the wheel, so the panel it is in scrolls under the
## pointer, and it never takes the keyboard's focus.

## A press has begun (for undo: the value before is the one to keep), the
## value has moved, the press is over.
signal began
signal moved
signal ended

const TRACK: float = 6.0
const HANDLE: float = 7.5
const GAP: float = 10.0

var least: float = 0.0
var most: float = 1.0
## Only whole numbers.
var whole: bool = false
## Two handles, `low` and `high`, instead of one `value`.
var two: bool = false
var value: float = 0.0
var low: float = 0.0
var high: float = 1.0
## Where the kit usually makes it, or `Vector2.INF`.
var band: Vector2 = Vector2.INF
## The alien's own value, marked; NAN for none.
var mark: float = NAN
## Colours along the track (for a hue or a brightness), or empty.
var gradient: PackedColorArray = PackedColorArray()
var unit: String = ""
## Shown and not changed: what a "near" rule works out to.
var still: bool = false
## How wide the number beside it is.
var text_width: float = 66.0

## Which handle is held: 0 the value or the low one, 1 the high one.
var _held: int = -1


func _init() -> void:
	custom_minimum_size = Vector2(140, 26)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


## Show a value without telling anyone.
func show_value(to: float) -> void:
	value = to
	queue_redraw()


func show_range(from: float, to: float) -> void:
	low = from
	high = to
	queue_redraw()


## Where on it, in its own space, `fraction` of the way along the track is:
## for pressing it from a script.
func point_at(fraction: float) -> Vector2:
	var track: Rect2 = _track()
	return Vector2(track.position.x + track.size.x * clampf(fraction, 0.0, 1.0), size.y * 0.5)


func _gui_input(event: InputEvent) -> void:
	if still:
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			began.emit()
			var at: float = _value_at(button.position.x)
			_held = 0
			if two and absf(at - high) < absf(at - low):
				_held = 1
			elif two and is_equal_approx(low, high) and at > high:
				_held = 1
			_put(at)
		elif _held >= 0:
			_held = -1
			ended.emit()
		accept_event()
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and _held >= 0:
		if motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_put(_value_at(motion.position.x))
		else:
			_held = -1
			ended.emit()
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _held >= 0 and not Input.is_mouse_button_pressed(1):
		_held = -1
		ended.emit()


func _put(at: float) -> void:
	if not two:
		value = at
	elif _held == 1:
		high = maxf(at, low)
	else:
		low = minf(at, high)
	queue_redraw()
	moved.emit()


func _value_at(x: float) -> float:
	var track: Rect2 = _track()
	var fraction: float = clampf((x - track.position.x) / maxf(track.size.x, 1.0), 0.0, 1.0)
	var at: float = lerpf(least, most, fraction)
	return roundf(at) if whole else at


func _x_of(at: float) -> float:
	var track: Rect2 = _track()
	var fraction: float = clampf(inverse_lerp(least, most, at), 0.0, 1.0) if most > least else 0.0
	return track.position.x + track.size.x * fraction


func _track() -> Rect2:
	var width: float = maxf(size.x - text_width - GAP - HANDLE * 2.0, 10.0)
	return Rect2(HANDLE, size.y * 0.5 - TRACK * 0.5, width, TRACK)


func _draw() -> void:
	var track: Rect2 = _track()
	var middle: float = track.get_center().y
	if gradient.size() > 1:
		var steps: int = 32
		for step: int in steps:
			var from: float = track.position.x + track.size.x * step / steps
			var colour: Color = _gradient_at((step + 0.5) / steps)
			draw_rect(Rect2(from, track.position.y, track.size.x / steps + 0.5, TRACK), colour)
	else:
		draw_rect(track, LabTheme.LINE)
	if band != Vector2.INF and gradient.is_empty():
		var from_x: float = _x_of(band.x)
		var band_rect: Rect2 = Rect2(
			from_x, track.position.y - 2.0, _x_of(band.y) - from_x, TRACK + 4.0
		)
		draw_rect(band_rect, Color(LabTheme.USUAL, 0.55))
	var fill: Color = LabTheme.FAINT if still else LabTheme.ACCENT
	if two:
		var low_x: float = _x_of(low)
		var span: Rect2 = Rect2(low_x, track.position.y, maxf(_x_of(high) - low_x, 2.0), TRACK)
		draw_rect(span, fill)
	elif gradient.is_empty():
		draw_rect(
			Rect2(track.position.x, track.position.y, _x_of(value) - track.position.x, TRACK), fill
		)
	if not is_nan(mark):
		var mark_x: float = _x_of(mark)
		draw_rect(Rect2(mark_x - 1.5, middle - 11.0, 3.0, 22.0), LabTheme.MARK)
	if not still:
		for at: float in [low, high] if two else [value]:
			var handle: Color = (
				LabTheme.TEXT if gradient.is_empty() else _gradient_at(_fraction(at))
			)
			draw_circle(Vector2(_x_of(at), middle), HANDLE, LabTheme.BACK)
			draw_circle(Vector2(_x_of(at), middle), HANDLE - 1.5, handle)
	var font: Font = get_theme_default_font()
	var text: String = _words(low) + " to " + _words(high) if two else _words(value)
	if not unit.is_empty():
		text += " " + unit
	var colour: Color = LabTheme.MUTED if still else LabTheme.TEXT
	var at: Vector2 = Vector2(size.x - text_width, middle + LabTheme.SMALL * 0.36)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_RIGHT, text_width, LabTheme.SMALL, colour)


func _fraction(at: float) -> float:
	return clampf(inverse_lerp(least, most, at), 0.0, 1.0) if most > least else 0.0


func _gradient_at(fraction: float) -> Color:
	var place: float = fraction * (gradient.size() - 1)
	var index: int = mini(floori(place), gradient.size() - 2)
	return gradient[index].lerp(gradient[index + 1], place - index)


func _words(at: float) -> String:
	if whole:
		return str(roundi(at))
	if absf(most - least) >= 20.0:
		return "%.0f" % at
	return "%.2f" % at
