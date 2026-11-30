class_name PointedPlate
extends Control
## The plate naming what the pointer is on at a piece of gear (`Hud`,
## iteration 17's package A): its name and value in the outlines' warm light
## ("CUTOFF  520 Hz"), and since package D, at their right in smaller
## letters, one plain line of what it does and under it, in green, how to
## work it (`GearWords`). The two small lines stand beside the name rather
## than under it, so that the plate is no taller than the name alone made
## it: it covers no more of the instrument's near edge than it did, only
## more of its width. Too wide for the picture, the small lines shrink, then
## the name; a line still too wide is cut short.
##
## Drawn by code; its size is worked out from the font at once (`needs`),
## not after a layout, as its words change with the value.

const NAME_SIZE: int = 21
const DOES_SIZE: int = 15
const HOW_SIZE: int = 14
## Nothing is made smaller than this to fit.
const SMALLEST: int = 11
const NAME_COLOR: Color = Color(1.0, 0.93, 0.72)
const DOES_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)
const HOW_COLOR: Color = Color(0.55, 0.95, 0.62)
const BACK: Color = Color(0.04, 0.03, 0.08, 0.72)
const EDGE: Color = Color(1.0, 0.93, 0.72, 0.55)
## Inside the plate's edge, and between the name and the lines.
const MARGIN: Vector2 = Vector2(18.0, 5.0)
const GAP: float = 20.0
## A line's height as a share of its letters' size.
const LEADING: float = 1.22
## The name's row, as tall as the label it replaced (its letters, and the
## label's margins less this plate's).
const NAME_ROW: float = 35.0
## How much room is kept either side of the plate in the picture.
const SIDE: float = 16.0

## What it says now: the name and value, and what it does and how.
var named: String = ""
var about: PackedStringArray = PackedStringArray()

var _box: StyleBoxFlat
var _name_size: int = NAME_SIZE
var _does_size: int = DOES_SIZE
var _how_size: int = HOW_SIZE


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box = StyleBoxFlat.new()
	_box.bg_color = BACK
	_box.border_color = EDGE
	_box.set_border_width_all(2)
	_box.set_corner_radius_all(10)


## Say this; returns whether anything changed.
func say(name_and_value: String, lines: PackedStringArray) -> bool:
	if name_and_value == named and lines == about:
		return false
	named = name_and_value
	about = lines
	_fit()
	queue_redraw()
	return true


## How big it is with what it says now.
func needs() -> Vector2:
	var font: Font = get_theme_default_font()
	var width: float = _width(font, named, _name_size)
	var tall: float = NAME_ROW
	if _does() != "":
		width += GAP + maxf(_width(font, _does(), _does_size), _width(font, _how(), _how_size))
		tall = maxf(tall, _block_height())
	return Vector2(ceilf(width + MARGIN.x * 2.0), ceilf(tall + MARGIN.y * 2.0))


func _draw() -> void:
	if named.is_empty():
		return
	var font: Font = get_theme_default_font()
	var whole: Vector2 = needs()
	draw_style_box(_box, Rect2(Vector2.ZERO, whole))
	var room: float = _room()
	var middle: float = whole.y / 2.0
	var at: float = MARGIN.x
	var name_width: float = minf(_width(font, named, _name_size), room)
	_line(font, named, Vector2(at, middle), _name_size, NAME_COLOR, name_width)
	if _does() == "":
		return
	at += name_width + GAP
	var left: float = whole.x - MARGIN.x - at
	if _how() == "":
		_line(font, _does(), Vector2(at, middle), _does_size, DOES_COLOR, left)
		return
	var top: float = middle - _block_height() / 2.0
	var does_row: float = _does_size * LEADING
	_line(font, _does(), Vector2(at, top + does_row / 2.0), _does_size, DOES_COLOR, left)
	var how_middle: float = top + does_row + _how_size * LEADING / 2.0
	_line(font, _how(), Vector2(at, how_middle), _how_size, HOW_COLOR, left)


# --- inside ---


func _does() -> String:
	return about[0] if about.size() > 0 else ""


func _how() -> String:
	return about[1] if about.size() > 1 else ""


## The two small lines' height together.
func _block_height() -> float:
	if _how() == "":
		return _does_size * LEADING
	return (_does_size + _how_size) * LEADING


## The widest it may be: the picture's width less a little either side.
func _room() -> float:
	var picture: float = get_viewport_rect().size.x if is_inside_tree() else 1280.0
	return maxf(picture - SIDE * 2.0 - MARGIN.x * 2.0, 100.0)


## Make the small lines smaller, then the name, until it fits the picture.
func _fit() -> void:
	_name_size = NAME_SIZE
	_does_size = DOES_SIZE
	_how_size = HOW_SIZE
	var room: float = _room() + MARGIN.x * 2.0
	while needs().x > room and (_does_size > SMALLEST or _name_size > SMALLEST + 4):
		if _does_size > SMALLEST:
			_does_size -= 1
			_how_size = maxi(_how_size - 1, SMALLEST)
		else:
			_name_size -= 1


## One line of letters, its middle at `at.y`, cut off at `room` wide.
func _line(font: Font, words: String, at: Vector2, size: int, color: Color, room: float) -> void:
	var baseline: float = at.y + (font.get_ascent(size) - font.get_descent(size)) / 2.0
	var origin: Vector2 = Vector2(at.x, baseline)
	draw_string(font, origin, words, HORIZONTAL_ALIGNMENT_LEFT, maxf(room, 1.0), size, color)


static func _width(font: Font, words: String, size: int) -> float:
	if words.is_empty():
		return 0.0
	return font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
