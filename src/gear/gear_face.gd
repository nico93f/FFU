class_name GearFace
extends RefCounted
## An instrument's face: what the camera looks at square on while the player
## sits at it (iteration 17, package C, on the user's word: "You can even see
## the label at certain angles. It's just a problem").
##
## The face lies on a surface of the instrument (`on`: a node whose +Y comes
## out of the face and whose -Z goes up it, the way every instrument builds
## its panels). The camera looks along that +Y, the face's up the picture's
## up, so that every label on it is as tall at the far row as at the near
## one; with a long lens (`LENS`) from further back, what stands off the face
## (a knob, a screen standing up, the keys below a panel) is drawn nearly as
## it would be flat. `lean` tips the camera from square on towards the
## player's side (+Z), for a face of two planes. It is fitted to the
## picture's shape: the face fills the picture, at 16 by 9 and at 21 by 9,
## less a little room round it (under the line of hints at the top, over the
## line naming the part at the foot), and nothing else is framed.
##
## What the face is, is worked out from what is on it, so that it follows a
## face laid out again: every part shown (`GearPart`, its box), every screen
## (`GearScreen`), the slot's WRITE button (the slot's box too only with
## `slot_whole`), and every label facing the camera, under the nodes the
## instrument names (`holds`; its body). A cable plugged into it, its sign
## and its jack are not of the face.
##
## Sections. A face has named sections (`section`): a group of its parts by
## their ids, and the screens or the slot (`SCREEN`, `SLOT`). A click on the
## face where there is no part moves in on the section under the pointer, as
## close as fits it (`zoomed`), square to its own surface if it has one (a
## screen standing up); Esc, or a right click, back out to the whole face
## (`Instrument`). The section under the pointer is framed by `GearPointer`
## and named on the line under the hint.

## How square to the camera a label has to face to be of the face (the cosine
## of the angle between them): the name on a keyboard's front is not.
const FACING: float = 0.5
## Ids in a section that are not parts: every screen, and the slot.
const SCREEN: String = "@screen"
const SLOT: String = "@slot"
## How far round a section's parts its lettering may be, in metres.
const CAPTIONS: float = 0.05

## The lens of the face's view, in degrees of the picture's height.
# gdlint: disable=class-variable-name
static var LENS: float = 34.0
## Room kept round the face, as shares of the picture: at the top, under the
## line of hints; at the foot, over the line naming the part; at each side.
static var ROOM_TOP: float = 0.085
static var ROOM_FOOT: float = 0.05
static var ROOM_SIDE: float = 0.025
## A section is moved in on no closer than this many times nearer than the
## whole face.
static var MOST_IN: float = 3.2
# gdlint: enable=class-variable-name


## A section: a named group of the face's parts, moved in on (a plate, in
## the design's words: `auditions/2026-11-29-readable-instruments/`).
class Plate:
	var name: String
	## Its parts by id: a whole id (`play`), or a kind and a colon (`step:`),
	## and `SCREEN` and `SLOT`.
	var ids: PackedStringArray
	## The surface it is square to, if not the face's, and its lean.
	var on: Node3D = null
	var lean: float = 0.0
	## Where it is across the face, in metres along the face view's right and
	## up (worked out as the face is framed).
	var rect: Rect2 = Rect2()

	func _init(called: String, parts: PackedStringArray, surface: Node3D, leaning: float) -> void:
		name = called
		ids = parts
		on = surface
		lean = leaning

	## Whether a part of this id is in it.
	func has(id: String) -> bool:
		for wanted: String in ids:
			if id == wanted or (wanted.ends_with(":") and id.begins_with(wanted)):
				return true
		return false


## The instrument it is the face of.
var gear: Instrument
## The surface the face lies on.
var on: Node3D
## The nodes everything of the face is under (the slot comes too).
var holds: Array[Node3D] = []
## What is drawn of the face whole besides its parts and lettering: a plate
## they sit on that reaches past them (its meshes' boxes).
var drawn: Array[Node3D] = []
## Whether the slot's box is of the whole face (its WRITE button is anyway).
## Off: on the synthesizers and the drum machines it stands up behind the
## panel and took a fifth of the picture's height, every label a sixth
## smaller for it; moved in on (`SLOT` in a section) it is whole.
var slot_whole: bool = false
## Boxes of the instrument's own space that are of the face whole: what is
## drawn of it that reaches past its parts and is no node of its own (the
## Bop Pot's rim).
var boxes: Array[AABB] = []
## Radians the camera tips from square on towards the player's side.
var lean: float = 0.0
var sections: Array[Plate] = []
## The section moved in on, or -1 for the whole face.
var zoomed: int = -1
## The section under the pointer where there is no part, or -1.
var under: int = -1
## The view that frames it: the instrument's close view while it shows the
## face (`close_view = face.view`; its place is worked out here, `frame`).
## Its `fov` is the face's own lens, 0 for `LENS` (a wider one brings the
## camera nearer: the fader on the wall, which a synthesizer would stand in
## front of from further back).
var view: Instrument.View
## The corners of what was framed last (the whole face, or the section moved
## in on) as the picture's edges less its room show them, in the world, on
## the plane through its middle square to the view: what is round them is
## dimmed (`FaceDim`).
var framed: PackedVector3Array = PackedVector3Array()

## The middle of the whole face, how far it is from the camera that frames
## it, along its view, and that camera's basis: the plane through it square
## to the view is where the pointer finds a section.
var _middle_point: Vector3 = Vector3.ZERO
var _depth: float = 0.0
var _basis: Basis = Basis.IDENTITY
## What was found on the face as it was last framed (`_gather`): its parts
## and screens shown, its lettering facing the camera, the slot's apart.
var _parts: Array[GearPart] = []
var _screens: Array[Node3D] = []
var _labels: Array[Label3D] = []
var _slot_labels: Array[Label3D] = []


## `surface` is the node the face lies on; `holding` the nodes its parts and
## lettering are under (the surface's, by default).
func _init(instrument: Instrument, surface: Node3D, holding: Array[Node3D] = []) -> void:
	gear = instrument
	on = surface
	holds = holding if not holding.is_empty() else [surface]
	view = Instrument.View.new(Vector3.ZERO, Vector3.FORWARD, 0.0, 1.0)


## The lens it is seen through, in degrees of the picture's height.
func lens() -> float:
	return view.fov if view.fov > 0.0 else LENS


## A section: `called` on the line under the hint, its parts by id, and the
## surface it is square to if not the face's. Returns the face, to add more.
func section(
	called: String, ids: PackedStringArray, surface: Node3D = null, leaning: float = 0.0
) -> GearFace:
	sections.append(Plate.new(called, ids, surface, leaning))
	return self


## Where the camera goes for a picture `aspect` wide for each of its height:
## the whole face, or the section moved in on.
func frame(aspect: float) -> Transform3D:
	_gather()
	var whole: Basis = _face_basis(on, lean)
	var points: PackedVector3Array = _points(null)
	var place: Vector3 = fit(points, whole, lens(), aspect)
	_measure(whole, place, points)
	var chosen: Plate = sections[zoomed] if zoomed >= 0 and zoomed < sections.size() else null
	var mine: PackedVector3Array = _points(chosen) if chosen != null else PackedVector3Array()
	if mine.is_empty():
		_keep_framed(points, Transform3D(whole, place), aspect)
		return Transform3D(whole, place)
	var basis: Basis = _face_basis(chosen.on, chosen.lean) if chosen.on != null else whole
	var near: Vector3 = fit(mine, basis, lens(), aspect)
	# No nearer than MOST_IN times the whole face's distance.
	var middle: Vector3 = _middle(mine)
	var least: float = (_depth / MOST_IN) if _depth > 0.0 else 0.0
	var away: float = (middle - near).dot(-basis.z)
	if away < least:
		near -= -basis.z * (least - away)
	_keep_framed(mine, Transform3D(basis, near), aspect)
	return Transform3D(basis, near)


## Move in on a section (-1: back out to the whole face), the camera easing
## there.
func zoom(index: int) -> void:
	zoomed = index if index < sections.size() else -1
	under = -1
	gear.call("_point_camera")


## The section under a point of the picture, or -1: by where the pointer's
## line through the camera crosses the face.
func section_at(point: Vector2) -> int:
	var camera: Camera3D = gear.get_viewport().get_camera_3d()
	if camera == null or _depth <= 0.0:
		return -1
	var from: Vector3 = camera.project_ray_origin(point)
	var along: Vector3 = camera.project_ray_normal(point)
	var normal: Vector3 = _basis.z
	var middle: Vector3 = _middle_point
	var towards: float = along.dot(normal)
	if absf(towards) < 0.0001:
		return -1
	var hit: Vector3 = from + along * ((middle - from).dot(normal) / towards)
	var across: Vector2 = Vector2(hit.dot(_basis.x), hit.dot(_basis.y))
	var found: int = -1
	for index: int in sections.size():
		var rect: Rect2 = sections[index].rect
		if rect.has_area() and rect.has_point(across):
			if found < 0 or rect.get_area() < sections[found].rect.get_area():
				found = index
	return found


## A point of the picture over a section where there is no part, as the
## camera sees it now, or `Vector2.INF`: for the tools and the tests
## (`Instrument.point_of("section:2")`, `tap=studio_synth_2/section:2`).
func empty_point(index: int) -> Vector2:
	var camera: Camera3D = gear.get_viewport().get_camera_3d()
	var ends: PackedVector3Array = corners(index)
	if camera == null or ends.is_empty():
		return Vector2.INF
	var low: Vector2 = camera.unproject_position(ends[0])
	var high: Vector2 = camera.unproject_position(ends[2])
	# From the middle outwards, so that the point is well inside it.
	var steps: int = 24
	for ring: int in steps / 2:
		for row: int in range(-ring, ring + 1):
			for column: int in range(-ring, ring + 1):
				if maxi(absi(row), absi(column)) != ring:
					continue
				var share: Vector2 = Vector2(0.5, 0.5) + Vector2(column, row) / float(steps)
				var at: Vector2 = low + (high - low) * share
				if gear.part_at(at) == null and section_at(at) == index:
					return at
	return Vector2.INF


## The corners of a section on the face, in the world, for its frame.
func corners(index: int) -> PackedVector3Array:
	var found: PackedVector3Array = PackedVector3Array()
	if index < 0 or index >= sections.size():
		return found
	var rect: Rect2 = sections[index].rect
	var depth: float = _middle_point.dot(_basis.z)
	var ends: Array[Vector2] = [
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y)
	]
	for corner: Vector2 in ends:
		found.append(_basis.x * corner.x + _basis.y * corner.y + _basis.z * depth)
	return found


## What the line under the hint says with the pointer on no part: how to
## move in on the section under it, or back out.
func says() -> String:
	if under >= 0 and under != zoomed:
		return "%s  click to move in" % sections[under].name
	if zoomed >= 0:
		return "%s  Esc or right click  back to the whole face" % sections[zoomed].name
	return ""


## The hint at the top while moved in on a section: Esc moves back out
## before it leaves.
static func hinted(focused: Focusable, hint: String) -> String:
	var instrument: Instrument = focused as Instrument
	if instrument == null or instrument.face == null or instrument.face.zoomed < 0:
		return hint
	if instrument.close_view != instrument.face.view or instrument.looking_at_room:
		return hint
	if hint.contains("Esc  leave"):
		return hint.replace("Esc  leave", "Esc  back out")
	return hint + "      Esc  back out"


## Where a camera looking along `basis` (its -Z into the face, its Y up the
## picture) through a lens of `lens` degrees (of the picture's height) has to
## be for every point to be in a picture `aspect` wide for each of its
## height, less the room round it, as near as it can be. Worked out exactly:
## a point is in the picture while it is inside the four planes of the view,
## which, for a camera at a depth along the view, bounds where it may be
## across and up; the nearest depth at which both are possible is the one.
static func fit(points: PackedVector3Array, basis: Basis, lens: float, aspect: float) -> Vector3:
	var right: Vector3 = basis.x
	var up: Vector3 = basis.y
	var ahead: Vector3 = -basis.z
	var half: float = tan(deg_to_rad(lens) / 2.0)
	var side: float = half * aspect * (1.0 - 2.0 * ROOM_SIDE)
	var top: float = half * (1.0 - 2.0 * ROOM_TOP)
	var foot: float = half * (1.0 - 2.0 * ROOM_FOOT)
	# Across: each point wants the camera within side * its depth of it.
	var low_x: float = INF
	var high_x: float = -INF
	var low_y: float = INF
	var high_y: float = -INF
	for point: Vector3 in points:
		var x: float = point.dot(right)
		var y: float = point.dot(up)
		var z: float = point.dot(ahead)
		low_x = minf(low_x, x + side * z)
		high_x = maxf(high_x, x - side * z)
		low_y = minf(low_y, y + foot * z)
		high_y = maxf(high_y, y - top * z)
	var depth: float = minf((low_x - high_x) / (2.0 * side), (low_y - high_y) / (top + foot))
	# Across and up, in the middle of where it may be at that depth.
	var across: float = (low_x - side * depth + high_x + side * depth) / 2.0
	var lowest: float = high_y + top * depth
	var highest: float = low_y - foot * depth
	var height: float = (lowest + highest) / 2.0
	return right * across + up * height + ahead * depth


## Where points are in a picture `aspect` wide for each of its height, seen
## from `place` through a lens of `lens` degrees: their bounds, from -1 to 1
## across and up (up is up). For the tests: a face that fills the picture
## touches the room round it on one side or the other.
static func seen(
	points: PackedVector3Array, place: Transform3D, lens: float, aspect: float
) -> Rect2:
	var half: float = tan(deg_to_rad(lens) / 2.0)
	var inverse: Transform3D = place.affine_inverse()
	var low: Vector2 = Vector2(INF, INF)
	var high: Vector2 = Vector2(-INF, -INF)
	for point: Vector3 in points:
		var local: Vector3 = inverse * point
		if local.z >= 0.0:
			return Rect2()
		var at: Vector2 = Vector2(local.x / (-local.z * half * aspect), local.y / (-local.z * half))
		low = low.min(at)
		high = high.max(at)
	return Rect2(low, high - low)


## The points of the face (or of a section), in the world.
func points_of(index: int = -1) -> PackedVector3Array:
	_gather()
	return _points(sections[index] if index >= 0 and index < sections.size() else null)


## The camera's basis square on to a surface, tipped by `leaning` towards the
## player's side.
static func _face_basis(surface: Node3D, leaning: float) -> Basis:
	var place: Basis = surface.global_basis.orthonormalized()
	var right: Vector3 = place.x
	var back: Vector3 = (place.y * cos(leaning) + place.z * sin(leaning)).normalized()
	var up: Vector3 = back.cross(right).normalized()
	return Basis(right, up, back)


## Find what is on the face now (its parts, screens and lettering shown),
## once for every framing: the whole face's points and each section's are
## then picked from these.
func _gather() -> void:
	_parts.clear()
	_screens.clear()
	_labels.clear()
	_slot_labels.clear()
	var facing: Vector3 = _face_basis(on, lean).z
	var roots: Array[Node3D] = holds.duplicate()
	if gear.slot != null:
		roots.append(gear.slot)
	for root: Node3D in roots:
		for node: Node in root.find_children("*", "GearPart", true, false):
			if (node as Node3D).is_visible_in_tree():
				_parts.append(node)
		for node: Node in root.find_children("*", "GearScreen", true, false):
			if (node as Node3D).is_visible_in_tree():
				_screens.append(node)
		for node: Node in root.find_children("*", "Label3D", true, false):
			var label: Label3D = node
			if not label.is_visible_in_tree() or label.text.strip_edges().is_empty():
				continue
			if label.global_basis.z.normalized().dot(facing) >= FACING:
				(_slot_labels if root == gear.slot else _labels).append(label)


## Every point of the face, or of a section, in the world, from what was
## found on it last (`_gather`).
func _points(chosen: Plate) -> PackedVector3Array:
	var found: PackedVector3Array = PackedVector3Array()
	for part: GearPart in _parts:
		if chosen == null or chosen.has(part.id):
			_add_box(found, part.global_transform, part.hit)
	if chosen == null or chosen.has(SCREEN):
		for screen: Node3D in _screens:
			_add_meshes(found, screen)
	if gear.slot != null and (slot_whole if chosen == null else chosen.has(SLOT)):
		_add_meshes(found, gear.slot)
	var whole: Basis = _face_basis(on, lean)
	if chosen == null:
		# The slot's lettering is on its box: of the face with the box.
		var lettering: Array = _labels.duplicate()
		if slot_whole:
			lettering.append_array(_slot_labels)
		_add_labels(found, lettering, Rect2(), whole)
		for plate: Node3D in drawn:
			_add_meshes(found, plate)
		for box: AABB in boxes:
			_add_box(found, gear.global_transform, box)
	elif not found.is_empty():
		# Its lettering: what lies round its parts, across the face.
		var around: Rect2 = _across(found, whole).grow(CAPTIONS)
		var lettering: Array = _labels.duplicate()
		lettering.append_array(_slot_labels)
		_add_labels(found, lettering, around, whole)
	return found


## The corners of what is framed from `place`: the bounds of its points in
## the picture, on the plane through their middle square to the view.
func _keep_framed(points: PackedVector3Array, place: Transform3D, aspect: float) -> void:
	var bounds: Rect2 = seen(points, place, lens(), aspect)
	var half: float = tan(deg_to_rad(lens()) / 2.0)
	var depth: float = (_middle(points) - place.origin).dot(-place.basis.z)
	framed.clear()
	var ends: Array[Vector2] = [
		bounds.position,
		Vector2(bounds.end.x, bounds.position.y),
		bounds.end,
		Vector2(bounds.position.x, bounds.end.y)
	]
	for corner: Vector2 in ends:
		var across: Vector3 = place.basis.x * corner.x * half * aspect * depth
		var up: Vector3 = place.basis.y * corner.y * half * depth
		framed.append(place.origin + across + up - place.basis.z * depth)


## Each section's rectangle across the face, and where the face's middle is,
## once the whole face is framed from `place`.
func _measure(whole: Basis, place: Vector3, points: PackedVector3Array) -> void:
	_basis = whole
	_middle_point = _middle(points)
	_depth = (_middle_point - place).dot(-whole.z)
	for each: Plate in sections:
		var mine: PackedVector3Array = _points(each)
		each.rect = _across(mine, whole) if not mine.is_empty() else Rect2()


## The bounds of points across a basis (along its X and Y).
static func _across(points: PackedVector3Array, basis: Basis) -> Rect2:
	var low: Vector2 = Vector2(INF, INF)
	var high: Vector2 = Vector2(-INF, -INF)
	for point: Vector3 in points:
		var at: Vector2 = Vector2(point.dot(basis.x), point.dot(basis.y))
		low = low.min(at)
		high = high.max(at)
	return Rect2(low, high - low)


static func _middle(points: PackedVector3Array) -> Vector3:
	var sum: Vector3 = Vector3.ZERO
	for point: Vector3 in points:
		sum += point
	return sum / maxf(points.size(), 1.0)


static func _add_box(found: PackedVector3Array, place: Transform3D, box: AABB) -> void:
	for corner: int in 8:
		found.append(place * box.get_endpoint(corner))


## The boxes of what is drawn of a node: its meshes'.
static func _add_meshes(found: PackedVector3Array, node: Node3D) -> void:
	if node == null or not node.is_visible_in_tree():
		return
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for each: Node in meshes:
		var mesh: MeshInstance3D = each
		if mesh.is_visible_in_tree() and mesh.mesh != null:
			_add_box(found, mesh.global_transform, mesh.get_aabb())


## Lettering (that faces the camera: `_gather`), all of it, or given a
## rectangle across `basis` what lies in it.
static func _add_labels(
	found: PackedVector3Array, labels: Array, inside: Rect2, basis: Basis
) -> void:
	for each: Variant in labels:
		var label: Label3D = each
		var middle: Vector3 = label.global_position
		if inside.has_area():
			if not inside.has_point(Vector2(middle.dot(basis.x), middle.dot(basis.y))):
				continue
		_add_box(found, label.global_transform, label.get_aabb())
