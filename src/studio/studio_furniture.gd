@tool
class_name StudioFurniture
extends RefCounted
## The furniture a studio's room gained in iteration 18's package D (the
## `furniture` piece builds it): a bed, a desk, a lamp hanging from the
## ceiling, and cloth panels on a wall, each in the studio's warm look
## (`StudioLook`), made of plain shapes. Each is built in its own space: its
## origin on the floor in its middle (a cloth panel's on the wall's face),
## facing +Z.

## The least a bed and a desk are (across, high, deep).
const BED_LEAST: Vector3 = Vector3(0.7, 0.35, 1.2)
const DESK_LEAST: Vector3 = Vector3(0.5, 0.5, 0.35)
## A bed's base, its headboard, and its linen; the duvet's share of its length.
const BED_BASE: float = 0.3
const HEADBOARD: Vector2 = Vector2(1.0, 0.08)
const LINEN: Color = Color(0.86, 0.82, 0.74)
const PILLOW: Color = Color(0.93, 0.9, 0.84)
const DUVET_SHARE: float = 0.68
## A desk's top, its sides, its drawers.
const DESK_TOP: float = 0.04
const DRAWERS_WIDE: float = 0.42
const DRAWER_COUNT: int = 3
## The cloth panels: each about this big, this far apart.
const PANEL: Vector2 = Vector2(1.0, 0.9)
const PANEL_GAP: Vector2 = Vector2(0.2, 0.15)
## A ceiling lamp: as bright and wide as the room's own over its middle, with
## no shadows (the room's one with shadows is its own).
const CEILING_LAMP: Array = [Vector3.ZERO, 1.8, 58.0, false, Vector3.DOWN]


## A bed's or a desk's size as it is built (no smaller than it can be).
static func kept(what: String, size: Vector3) -> Vector3:
	match what:
		"bed":
			return size.max(BED_LEAST)
		"desk":
			return size.max(DESK_LEAST)
	return size


## A bed, its head at -Z: a base of dark wood, a headboard, a mattress, a
## duvet over most of it (in `colour`, or mustard cloth), two pillows. Solid
## all through, to its top.
static func bed(size: Vector3, colour: Color) -> StaticBody3D:
	var body: StaticBody3D = _solid(size)
	var wood: Material = StudioLook.dark_wood()
	var long: float = size.z - HEADBOARD.y
	var foot_z: float = HEADBOARD.y / 2.0
	_part(body, Vector3(size.x, BED_BASE, long), Vector3(0.0, BED_BASE / 2.0, foot_z), wood)
	_part(
		body,
		Vector3(size.x + 0.04, HEADBOARD.x, HEADBOARD.y),
		Vector3(0.0, HEADBOARD.x / 2.0, -size.z / 2.0 + HEADBOARD.y / 2.0),
		wood
	)
	var mattress: float = size.y - BED_BASE
	_part(
		body,
		Vector3(size.x - 0.06, mattress, long - 0.06),
		Vector3(0.0, BED_BASE + mattress / 2.0, foot_z),
		StudioLook.tinted(LINEN, 0.95)
	)
	var cover: Material = (
		StudioLook.cloth(1) if colour.a <= 0.0 else StudioLook.tinted(Color(colour, 1.0), 1.0)
	)
	var duvet_long: float = long * DUVET_SHARE
	_part(
		body,
		Vector3(size.x + 0.04, mattress + 0.06, duvet_long),
		Vector3(0.0, BED_BASE + (mattress + 0.06) / 2.0, size.z / 2.0 - duvet_long / 2.0),
		cover
	)
	for side: float in [-1.0, 1.0]:
		var pillow: MeshInstance3D = Shapes.sphere(1.0, StudioLook.tinted(PILLOW, 1.0))
		pillow.scale = Vector3(size.x / 4.0 - 0.04, 0.07, 0.17)
		pillow.position = Vector3(
			side * size.x / 4.0, size.y + 0.03, -size.z / 2.0 + HEADBOARD.y + 0.24
		)
		body.add_child(pillow)
	return body


## A desk, its back at -Z: a top, two sides, a back panel, drawers at its
## right as one sits at it (+Z), with brass knobs. Solid to its top.
static func desk(size: Vector3, top: Material) -> StaticBody3D:
	var body: StaticBody3D = _solid(size)
	var wood: Material = StudioLook.dark_wood()
	var legs: float = size.y - DESK_TOP
	_part(body, Vector3(size.x, DESK_TOP, size.z), Vector3(0.0, size.y - DESK_TOP / 2.0, 0.0), top)
	for side: float in [-1.0, 1.0]:
		_part(
			body,
			Vector3(0.04, legs, size.z - 0.04),
			Vector3(side * (size.x / 2.0 - 0.02), legs / 2.0, 0.0),
			wood
		)
	_part(
		body,
		Vector3(size.x - 0.08, 0.35, 0.02),
		Vector3(0.0, legs - 0.18, -size.z / 2.0 + 0.03),
		wood
	)
	var wide: float = minf(DRAWERS_WIDE, size.x * 0.4)
	var drawers_x: float = size.x / 2.0 - 0.04 - wide / 2.0
	_part(body, Vector3(wide, legs, size.z - 0.06), Vector3(drawers_x, legs / 2.0, 0.0), top)
	var brass: StandardMaterial3D = Shapes.paint(Color(0.7, 0.52, 0.26), 0.0, 0.35)
	brass.metallic = 0.8
	var each: float = legs / DRAWER_COUNT
	for drawer: int in DRAWER_COUNT:
		var y: float = each * (drawer + 0.5)
		_part(
			body,
			Vector3(wide - 0.04, each - 0.03, 0.01),
			Vector3(drawers_x, y, size.z / 2.0 - 0.025),
			wood
		)
		_part(body, Vector3(0.08, 0.02, 0.02), Vector3(drawers_x, y, size.z / 2.0 - 0.01), brass)
	return body


## A lamp hanging from a ceiling `high` over the floor, with a small rose
## where its cord meets the ceiling.
static func ceiling_lamp(high: float) -> Node3D:
	var lamp: Node3D = Node3D.new()
	StudioShell.hang_lamp(lamp, Vector3.ZERO, high, CEILING_LAMP)
	var rose: MeshInstance3D = Shapes.cylinder(0.06, 0.03, StudioLook.dark_wood())
	rose.position = Vector3(0.0, high - 0.015, 0.0)
	lamp.add_child(rose)
	return lamp


## Cloth panels on a wall: as many of about `PANEL` as fill `size` (across,
## high; its z how thick), a gap between them, from `from` up, each in a
## cloth of the room's (by its row and column, the columns counted from its
## +X end: today's back wall), or all in `colour`.
static func cloth_panels(size: Vector3, colour: Color, from: float) -> Node3D:
	var panels: Node3D = Node3D.new()
	var across: float = maxf(size.x, 0.1)
	var high: float = maxf(size.y, 0.1)
	var thick: float = clampf(size.z, 0.02, 0.3)
	var columns: int = maxi(roundi((across + PANEL_GAP.x) / (PANEL.x + PANEL_GAP.x)), 1)
	var rows: int = maxi(roundi((high + PANEL_GAP.y) / (PANEL.y + PANEL_GAP.y)), 1)
	# (No more than a wall's worth, however it is scaled.)
	columns = mini(columns, 40)
	rows = mini(rows, 12)
	var wide: float = maxf((across - PANEL_GAP.x * (columns - 1)) / columns, 0.05)
	var tall: float = maxf((high - PANEL_GAP.y * (rows - 1)) / rows, 0.05)
	for row: int in rows:
		for column: int in columns:
			var cloth: Material = (
				StudioLook.cloth(columns - 1 - column + row * 2)
				if colour.a <= 0.0
				else StudioLook.tinted(Color(colour, 1.0), 1.0)
			)
			var panel: MeshInstance3D = Shapes.box(Vector3(wide, tall, thick), cloth)
			panel.position = Vector3(
				-across / 2.0 + wide / 2.0 + column * (wide + PANEL_GAP.x),
				from + tall / 2.0 + row * (tall + PANEL_GAP.y),
				thick / 2.0
			)
			panels.add_child(panel)
	return panels


## A body solid from the floor to `size.y`, `size` across and deep.
static func _solid(size: Vector3) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0.0, size.y / 2.0, 0.0)
	body.add_child(collider)
	return body


static func _part(into: Node3D, size: Vector3, at: Vector3, material: Material) -> void:
	var part: MeshInstance3D = Shapes.box(size, material)
	part.position = at
	into.add_child(part)
