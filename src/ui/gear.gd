class_name Gear
extends Object
## The look of the groovebox's faceplate: its colours, and how a plate, a
## button, an encoder and lettering are drawn. Everything is drawn by code on
## whatever CanvasItem is passed in, so any piece of gear can use it.

const CHASSIS: Color = Color(0.07, 0.065, 0.09, 0.97)
const MODULE: Color = Color(0.115, 0.11, 0.145)
const EDGE: Color = Color(1.0, 1.0, 1.0, 0.07)
const BUTTON: Color = Color(0.2, 0.2, 0.26)
const GLASS: Color = Color(0.015, 0.025, 0.035)
const CAP: Color = Color(0.17, 0.17, 0.21)
const RING: Color = Color(1.0, 1.0, 1.0, 0.1)
## Lettering engraved on the plate.
const INK: Color = Color(1.0, 1.0, 1.0, 0.45)
const TEXT: Color = Color(1.0, 1.0, 1.0, 0.92)
const DARK_TEXT: Color = Color(0.05, 0.04, 0.09)
const ACCENT: Color = Color(0.3, 1.0, 0.9)
const GO: Color = Color(0.3, 1.0, 0.5)
const RECORD: Color = Color(1.0, 0.25, 0.3)
const WARN: Color = Color(1.0, 0.7, 0.2)
const SMALL: int = 10
const NORMAL: int = 12
const LARGE: int = 15
## Lettering shrinks to fit its place, but not below this.
const SMALLEST: int = 8
## A button glowing more than this is bright enough for dark lettering.
const LIT_ENOUGH: float = 0.5
## An encoder's travel: from seven o'clock round to five o'clock.
const SWEEP_START: float = 0.75 * PI
const SWEEP: float = 1.5 * PI

## One box to draw each roundness of corner with, so that drawing only ever
## changes a box's colour.
static var _fills: Dictionary[int, StyleBoxFlat] = {}
static var _outlines: Dictionary[int, StyleBoxFlat] = {}


## A filled shape with rounded corners.
static func fill(on: CanvasItem, rect: Rect2, color: Color, radius: int = 4) -> void:
	if not _fills.has(radius):
		var made: StyleBoxFlat = StyleBoxFlat.new()
		made.set_corner_radius_all(radius)
		_fills[radius] = made
	var box: StyleBoxFlat = _fills[radius]
	box.bg_color = color
	on.draw_style_box(box, rect)


## The outline of the same shape.
static func outline(
	on: CanvasItem, rect: Rect2, color: Color, radius: int = 4, width: int = 2
) -> void:
	var shape: int = radius * 16 + width
	if not _outlines.has(shape):
		var made: StyleBoxFlat = StyleBoxFlat.new()
		made.bg_color = Color.TRANSPARENT
		made.draw_center = false
		made.set_border_width_all(width)
		made.set_corner_radius_all(radius)
		_outlines[shape] = made
	var box: StyleBoxFlat = _outlines[shape]
	box.border_color = color
	on.draw_style_box(box, rect)


## A pad of a big matrix: a plain lit rectangle, which is much cheaper to
## draw several hundred of than `fill` is.
static func pad(on: CanvasItem, rect: Rect2, color: Color, selected: bool = false) -> void:
	on.draw_rect(rect, color)
	if selected:
		on.draw_rect(rect.grow(-1.0), Color.WHITE, false, 2.0)


## One line of lettering, centred on the height of `rect`. It is made smaller
## until it fits the width, and cut off if it still does not.
static func text(
	on: CanvasItem,
	rect: Rect2,
	string: String,
	size: int = NORMAL,
	color: Color = TEXT,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
) -> void:
	if string.is_empty():
		return
	var font: Font = ThemeDB.fallback_font
	var fitted: int = size
	while fitted > SMALLEST and _width(font, string, fitted) > rect.size.x:
		fitted -= 1
	var baseline: float = rect.position.y + rect.size.y / 2.0 + fitted * 0.36
	var origin: Vector2 = Vector2(rect.position.x, baseline)
	on.draw_string(font, origin, string, align, rect.size.x, fitted, color)


## A button: dark when off, glowing in `tint` as `glow` goes from 0 to 1.
static func button(
	on: CanvasItem, rect: Rect2, label: String, tint: Color, glow: float, size: int = SMALL + 1
) -> void:
	var lit: float = clampf(glow, 0.0, 1.0)
	fill(on, rect, BUTTON.lerp(tint, lit), 5)
	outline(on, rect, Color(tint, 0.25 + 0.4 * lit), 5, 1)
	var ink: Color = DARK_TEXT if lit > LIT_ENOUGH else TEXT
	text(on, rect.grow_individual(-3.0, 0.0, -3.0, 0.0), label, size, ink)


## A triangle pointing left, right, up or down, for a button that steps.
static func arrow(on: CanvasItem, rect: Rect2, direction: Vector2, color: Color) -> void:
	var center: Vector2 = rect.get_center()
	var reach: float = minf(rect.size.x, rect.size.y) * 0.22
	var side: Vector2 = Vector2(-direction.y, direction.x)
	var points: PackedVector2Array = PackedVector2Array(
		[
			center + direction * reach,
			center - direction * reach + side * reach,
			center - direction * reach - side * reach,
		]
	)
	on.draw_colored_polygon(points, color)


## An encoder seen from above: a cap with a pointer, and a ring of light
## around it that fills with `position`, 0 to 1. A negative position is an
## encoder with nothing to turn: dark, no pointer.
static func encoder(
	on: CanvasItem, center: Vector2, radius: float, position: float, tint: Color, active: bool
) -> void:
	on.draw_circle(center, radius + 5.0, Color(0.0, 0.0, 0.0, 0.4))
	on.draw_arc(center, radius + 1.5, SWEEP_START, SWEEP_START + SWEEP, 40, RING, 3.0, true)
	on.draw_circle(center, radius - 3.0, CAP.lightened(0.12) if active else CAP)
	on.draw_arc(center, radius - 3.0, 0.0, TAU, 40, EDGE, 1.0, true)
	if position < 0.0:
		return
	var angle: float = SWEEP_START + SWEEP * clampf(position, 0.0, 1.0)
	on.draw_arc(center, radius + 1.5, SWEEP_START, angle, 40, tint, 3.0, true)
	var toward: Vector2 = Vector2.from_angle(angle)
	var from: Vector2 = center + toward * (radius * 0.3)
	on.draw_line(from, center + toward * (radius - 6.0), TEXT, 2.5, true)


## An encoder's place on a display: the name of what it turns, its value, and
## a bar that follows it, one under the other from the top of `cell`. A null
## dial leaves the place empty. `tint` colours the name and the bar.
static func dial_cell(
	on: CanvasItem, cell: Rect2, dial: Dial, tint: Color, name_size: int, value_size: int
) -> void:
	if dial == null:
		return
	var inner: Rect2 = cell.grow_individual(-4.0, 0.0, -4.0, 0.0)
	var name_line: Rect2 = Rect2(
		inner.position + Vector2(0.0, 2.0), Vector2(inner.size.x, name_size + 7.0)
	)
	text(on, name_line, dial.label, name_size, tint)
	var value_line: Rect2 = Rect2(
		inner.position + Vector2(0.0, name_size + 11.0), Vector2(inner.size.x, value_size + 9.0)
	)
	text(on, value_line, dial.text(), value_size)
	var track: Rect2 = Rect2(
		inner.position + Vector2(4.0, name_size + value_size + 28.0),
		Vector2(inner.size.x - 8.0, 7.0)
	)
	on.draw_rect(track, RING)
	var filled: float = track.size.x * clampf(dial.position(), 0.0, 1.0)
	on.draw_rect(Rect2(track.position, Vector2(filled, track.size.y)), tint)


## A colour for a group of parameters, the same every time for the same name,
## so a new group in the engine gets one without anyone choosing it.
static func group_tint(group: String) -> Color:
	return Color.from_hsv((hash(group) % 360) / 360.0, 0.45, 1.0)


static func _width(font: Font, string: String, size: int) -> float:
	return font.get_string_size(string, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
