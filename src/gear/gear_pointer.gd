class_name GearPointer
extends CanvasLayer
## The pointer at the instruments (iteration 17, package A, on the user's
## word: "We should let the players just use their mouse and touch knobs"):
## the player's hands no longer reach for parts (`GearHands`, behind its
## switch); the mouse alone presses, and this makes plain what it is on.
##
## The pointer is the system's own, visible at every piece of gear
## (`Main.focus`). The part under it, or the one it holds, is outlined in
## warm light over the picture: the outline of the part's box as the camera
## sees it, grown a little and rounded, a knob's a ring (`GearKnob`), with a
## faint fill that brightens while it is held; the part's own hover lights it
## from inside as before. A spot of a screen (`ScreenSpot`) is left to its
## screen, which outlines it itself. At the booth the faceplate's control
## under the pointer is outlined the same way (`GrooveboxPanel.hovered`). The
## name and value of the part are on the line under the hint (`Hud`, from
## `Focusable.pointed`).
##
## A screenshot run and a clip have no system pointer to record, so there a
## stand-in arrow is drawn where the last mouse event was (`DevCapture`): the
## pictures show what the player would see.
##
## With the pointer on an instrument's face where there is no part, the
## section of the face under it (`GearFace`, iteration 17's package C) is
## framed in a thinner line of the same light, its name in a tab at its top
## left corner: a click there moves in on it.
##
## The outline follows the HUD (F1 hides it with the hints); the stand-in
## does not, as F1 does not hide the system's pointer.
##
## It also holds the god mode panel's switch for the hands at instruments
## (`GearHands.shown`), off, and, since iteration 17's package D, the one for
## the words of what each control does (`GearWords.shown`), on, and READ,
## which reads them again.

## Over the HUD.
const LAYER: int = 11
const OUTLINE: Color = Color(1.0, 0.92, 0.6)
const SHADOW: Color = Color(0.0, 0.0, 0.0, 0.6)
## How faint the fill is over the part under the pointer, and over the one
## held down.
const FILL: float = 0.1
const FILL_HELD: float = 0.24
## How thick the outline is and how far it stands off the part, in pixels of
## a picture 720 high (more on a bigger one).
const LINE: float = 2.2
const LINE_HELD: float = 3.2
const GROW: float = 4.0
## How many points go round a knob's ring, and how near square a part's
## footprint is for it to be ringed (`_is_round`).
const RING_POINTS: int = 28
const ROUND_WITHIN: float = 0.12
## The picture's height the sizes above are for.
const BASE_HEIGHT: float = 720.0
## The stand-in arrow, its tip at the origin, in pixels of a picture 720
## high, and how much bigger it is drawn.
const ARROW: Array[Vector2] = [
	Vector2(0.0, 0.0),
	Vector2(0.0, 17.0),
	Vector2(4.2, 13.2),
	Vector2(7.2, 19.8),
	Vector2(10.0, 18.6),
	Vector2(7.2, 12.2),
	Vector2(12.4, 12.2),
]
const ARROW_SCALE: float = 1.25
## A section's frame: how strong and how thick its line is, and its name's
## size, in pixels of a picture 720 high.
const SECTION_LINE: float = 1.4
const SECTION_ALPHA: float = 0.7
const SECTION_LETTERS: int = 15

## What the player is focused on (`Main` says, every frame), or null.
var at: Focusable = null
## The part outlined now, or null (the booth's controls are not parts).
var lit: GearPart = null
## The outline drawn now, in the picture's pixels, empty for none.
var outline: PackedVector2Array = PackedVector2Array()
## What working it out and drawing it took last frame, in millionths of a
## second, smoothed.
var spent_usec: float = 0.0
## Where the last mouse event was, in the picture's pixels, or
## `Vector2.INF`: where the stand-in arrow is drawn, and what the line naming
## the part keeps clear of (`Hud.set_pointed`).
var mouse: Vector2 = Vector2.INF
## The frame of the section of a face under the pointer, in the picture's
## pixels (empty for none), and its name.
var section: PackedVector2Array = PackedVector2Array()
var section_name: String = ""

var _hud: Hud
var _canvas: Control
## The room round a face dimmed (`FaceDim`), under the HUD.
var _dim: FaceDim
var _held: bool = false
var _drawn_mouse: Vector2 = Vector2.INF


func _init(hud: Hud) -> void:
	_hud = hud
	layer = LAYER
	add_to_group(GodBook.GROUP)
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_paint)
	add_child(_canvas)
	_dim = FaceDim.new()
	add_child(_dim)


func _input(event: InputEvent) -> void:
	var moved: InputEventMouse = event as InputEventMouse
	if moved != null:
		mouse = moved.position


func _process(delta: float) -> void:
	var started: int = Time.get_ticks_usec()
	_dim.follow(at, delta)
	var shape: PackedVector2Array = PackedVector2Array()
	var framed: PackedVector2Array = PackedVector2Array()
	var named: String = ""
	var held: bool = false
	lit = null
	if at is Instrument and _hud.visible:
		var instrument: Instrument = at
		held = instrument.active != null
		shape = _around_part(instrument)
		if shape.is_empty():
			framed = _around_section(instrument)
			named = (
				instrument.face.sections[instrument.face.under].name
				if not framed.is_empty()
				else ""
			)
	elif at is GrooveboxStation and _hud.visible:
		var panel: GrooveboxPanel = (at as GrooveboxStation).panel
		held = panel.active != null
		shape = _around_control(panel)
	var arrow_at: Vector2 = mouse if _stands_in() else Vector2.INF
	if (
		shape != outline
		or held != _held
		or arrow_at != _drawn_mouse
		or framed != section
		or named != section_name
	):
		outline = shape
		section = framed
		section_name = named
		_held = held
		_drawn_mouse = arrow_at
		_canvas.queue_redraw()
	spent_usec = lerpf(spent_usec, Time.get_ticks_usec() - started, 0.1)


## In the god mode panel (`GodBook`): the hands at instruments, off.
func god_entries(book: GodBook) -> void:
	book.page("MUSIC")
	book.section("At the instruments", true, "How the instruments are worked: the pointer alone.")
	(
		book
		. switch(&"gear.hands", "The hands at instruments", _hands_shown, _show_hands)
		. back_to(false)
		. said(
			(
				"The player's hands reaching for every part pressed, and the feet past ten"
				+ " fingers. Off, the pointer alone presses."
			)
		)
	)
	# What each control does (iteration 17, package D: `GearWords`).
	(
		book
		. switch(&"gear.words", "What each control does", _words_shown, _show_words)
		. back_to(true)
		. said("A line of what the part under the pointer does, beside its name and value.")
	)
	book.button(&"gear.words.read", "Read the words again", _read_words).called("READ").said(
		"After words/instruments.txt is edited: its new words, with no new game."
	)


# --- inside ---


## The outline of the part the pointer is on, or holds, as the camera sees
## it; empty for none, or for a spot of a screen.
func _around_part(instrument: Instrument) -> PackedVector2Array:
	var on: GearPart = instrument.active if instrument.active != null else instrument.hovered
	var camera: Camera3D = get_viewport().get_camera_3d()
	if (
		on == null
		or on is ScreenSpot
		or not instrument.focused
		or instrument.looking_at_room
		or not on.is_visible_in_tree()
		or camera == null
	):
		return PackedVector2Array()
	var corners: Array[Vector3] = _corners(on)
	var seen: PackedVector2Array = PackedVector2Array()
	for corner: Vector3 in corners:
		var world: Vector3 = on.global_transform * corner
		if camera.is_position_behind(world):
			return PackedVector2Array()
		seen.append(camera.unproject_position(world))
	lit = on
	return _grown(seen)


## The points of a part's box, or round a round part a ring, top and foot.
static func _corners(on: GearPart) -> Array[Vector3]:
	var box: AABB = on.hit
	var corners: Array[Vector3] = []
	if _is_round(on):
		var middle: Vector3 = box.get_center()
		var radius: float = minf(box.size.x, box.size.z) / 2.0
		for point: int in RING_POINTS:
			var angle: float = TAU * point / RING_POINTS
			var across: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * radius
			for height: float in [box.position.y, box.end.y]:
				corners.append(Vector3(middle.x, height, middle.z) + across)
		return corners
	for corner: int in 8:
		corners.append(box.get_endpoint(corner))
	return corners


## A knob, and any other part as wide as it is deep that is not a button, a
## key or a pad (the Lug's knob, the Bop Pot's blobs and knob), is ringed
## rather than boxed.
static func _is_round(on: GearPart) -> bool:
	if on is GearKnob:
		return true
	if on is GearButton or on is GearKey or on is GearCell:
		return false
	var wide: float = maxf(on.hit.size.x, on.hit.size.z)
	return wide > 0.0 and absf(on.hit.size.x - on.hit.size.z) <= wide * ROUND_WITHIN


## The frame of the section of the face under the pointer, where there is no
## part (`GearFace.under`), as the camera sees it; empty for none.
func _around_section(instrument: Instrument) -> PackedVector2Array:
	var face: GearFace = instrument.face
	var camera: Camera3D = get_viewport().get_camera_3d()
	if face == null or face.under < 0 or camera == null or not instrument.focused:
		return PackedVector2Array()
	var seen: PackedVector2Array = PackedVector2Array()
	for corner: Vector3 in face.corners(face.under):
		if camera.is_position_behind(corner):
			return PackedVector2Array()
		seen.append(camera.unproject_position(corner))
	return seen


## The faceplate's control under the pointer at the booth, or the one held.
func _around_control(panel: GrooveboxPanel) -> PackedVector2Array:
	var spot: PanelLayout.Spot = panel.active if panel.active != null else panel.hovered
	if spot == null or not panel.is_visible_in_tree():
		return PackedVector2Array()
	var box: Rect2 = Rect2(panel.global_position + spot.rect.position, spot.rect.size)
	var corners: PackedVector2Array = PackedVector2Array()
	corners.append(box.position)
	corners.append(Vector2(box.end.x, box.position.y))
	corners.append(box.end)
	corners.append(Vector2(box.position.x, box.end.y))
	return _grown(corners)


## The outline round some points: their hull, grown and rounded.
func _grown(points: PackedVector2Array) -> PackedVector2Array:
	var hull: PackedVector2Array = Geometry2D.convex_hull(points)
	if hull.size() > 1 and hull[0] == hull[hull.size() - 1]:
		hull.remove_at(hull.size() - 1)
	if hull.size() < 3:
		return PackedVector2Array()
	var grown: Array[PackedVector2Array] = Geometry2D.offset_polygon(
		hull, GROW * _scale(), Geometry2D.JOIN_ROUND
	)
	return grown[0] if not grown.is_empty() else hull


## Whether the stand-in arrow is drawn: in a screenshot run or a clip, at a
## piece of gear, once the mouse has been anywhere.
func _stands_in() -> bool:
	return DevCapture.active and at != null and mouse != Vector2.INF


func _scale() -> float:
	return get_viewport().get_visible_rect().size.y / BASE_HEIGHT


func _paint() -> void:
	var bigger: float = _scale()
	if section.size() >= 3:
		_paint_section(bigger)
	if outline.size() >= 3:
		if not Geometry2D.triangulate_polygon(outline).is_empty():
			_canvas.draw_colored_polygon(outline, Color(OUTLINE, FILL_HELD if _held else FILL))
		var closed: PackedVector2Array = outline.duplicate()
		closed.append(outline[0])
		var width: float = (LINE_HELD if _held else LINE) * bigger
		_canvas.draw_polyline(closed, SHADOW, width + 2.5 * bigger, true)
		_canvas.draw_polyline(closed, OUTLINE, width, true)
	if _drawn_mouse != Vector2.INF:
		var arrow: PackedVector2Array = PackedVector2Array()
		for point: Vector2 in ARROW:
			arrow.append(_drawn_mouse + point * bigger * ARROW_SCALE)
		_canvas.draw_colored_polygon(arrow, Color.WHITE)
		arrow.append(arrow[0])
		_canvas.draw_polyline(arrow, Color.BLACK, 1.4 * bigger, true)


## A section's frame, thin, and its name in a tab inside its top left
## corner.
func _paint_section(bigger: float) -> void:
	var closed: PackedVector2Array = section.duplicate()
	closed.append(section[0])
	var line: float = SECTION_LINE * bigger
	_canvas.draw_polyline(closed, SHADOW, line + 2.0 * bigger, true)
	_canvas.draw_polyline(closed, Color(OUTLINE, SECTION_ALPHA), line, true)
	var font: Font = ThemeDB.fallback_font
	var size: int = roundi(SECTION_LETTERS * bigger)
	var words: Vector2 = font.get_string_size(section_name, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	var corner: Vector2 = section[0]
	for point: Vector2 in section:
		if point.y + point.x < corner.y + corner.x:
			corner = point
	var pad: Vector2 = Vector2(6.0, 3.0) * bigger
	var tab: Rect2 = Rect2(corner, words + pad * 2.0)
	_canvas.draw_rect(tab, Color(0.0, 0.0, 0.0, 0.72))
	_canvas.draw_rect(tab, Color(OUTLINE, SECTION_ALPHA), false, line)
	var baseline: Vector2 = corner + pad + Vector2(0.0, font.get_ascent(size))
	_canvas.draw_string(font, baseline, section_name, HORIZONTAL_ALIGNMENT_LEFT, -1, size, OUTLINE)


func _hands_shown() -> bool:
	return GearHands.shown


func _words_shown() -> bool:
	return GearWords.shown


func _show_words(on: bool) -> void:
	GearWords.shown = on


## The file of words read again as the next line is asked for.
func _read_words() -> void:
	GearWords.forget()


## The hands on or off: at once at the instrument the player is at, if any.
func _show_hands(on: bool) -> void:
	GearHands.shown = on
	var instrument: Instrument = at as Instrument
	if instrument != null and instrument.hands != null:
		instrument.hands.lift_all()
		instrument.hands.appear(instrument.focused)
