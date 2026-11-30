@tool
class_name StudioAir
extends RefCounted
## The air each of a studio's instruments needs round it (iteration 18,
## package E1): for Godot's editor, which draws it faint, and red with what
## is in it (`StudioScene`), and for `tools/level.sh check`.
##
## - **A synthesizer's piano roll**, the big screen that rises behind it
##   (`RollStand`: where it stands up, how big it is, how far it leans).
## - **A drum machine's slot**, with a cartridge standing in it and as much
##   again over it for the hand that puts it in (`DrumBody.SLOT_AT`, the drum
##   cartridge's size, `GearSlot`'s mouth). A synthesizer's slot stands under
##   its piano roll.
## - **The close view's camera**: where it looks down at the instrument from,
##   worked out as the game frames a face (`GearFace.fit`, its lens and the
##   room it keeps round the face, at 16 by 9) over the instrument's top as
##   its stand-in has it, square on from above: the column from its top up to
##   the camera.
##
## Each is a box in its instrument's own space. In it may be a wall or the
## ceiling (past its face by more than `StudioWalls.REACHES`: the game puts a
## wall out of the camera's sight only past that), or another piece standing
## there (its footprint from its foot up to its height). The close view minds
## only the pieces: a wall or the ceiling between its camera and the face
## steps out of the camera's way while the player sits there
## (`StudioWalls`), as the ceiling does at today's Bop Pot.

## The kinds of air, and how each is said ("the sofa is in the air over its
## slot").
const ROLL: String = "piano roll"
const SLOT: String = "slot"
const VIEW: String = "close view"
const SAID: Dictionary[String, String] = {
	ROLL: "its piano roll rises into",
	SLOT: "over its slot",
	VIEW: "its close view is seen through",
}
## The picture the close view is worked out for (wide by high).
const PICTURE: float = 16.0 / 9.0
## Two boxes overlapping by less than this do not count (as two pieces
## standing in each other, `StudioFacts.OVERLAP`).
const TOUCHING: float = StudioFacts.OVERLAP


## One instrument's air of one kind.
class Air:
	extends RefCounted
	## Its instrument's piece, and which air it is (`ROLL`, `SLOT`, `VIEW`).
	var name: String = ""
	var what: String = ""
	## Where the instrument stands, and the air in its own space.
	var frame: Transform3D = Transform3D.IDENTITY
	var box: AABB = AABB()
	## What is in it ("": nothing): "the left wall", "the ceiling", "the sofa".
	var in_it: String = ""

	## What is said of its piece when something is in it.
	func said() -> String:
		return "%s is in the air %s" % [in_it, SAID.get(what, what)]


## Every instrument's air, in the file's order (the instruments built).
static func of(studio: StudioFacts) -> Array[Air]:
	var found: Array[Air] = []
	for piece: StudioFacts.Placed in studio.placed:
		if not piece.built or not piece.frame.origin.is_finite():
			continue
		if piece.kind == StudioFacts.SYNTH:
			found.append(_air(piece, ROLL, roll()))
		elif piece.kind == StudioFacts.DRUMS:
			found.append(_air(piece, SLOT, drum_slot()))
		if piece.kind in StudioFacts.INSTRUMENTS and piece.body.has_area():
			var view: AABB = close_view(piece.body, piece.high)
			if view.has_volume():
				found.append(_air(piece, VIEW, view))
	for air: Air in found:
		air.in_it = _in(studio, air)
	return found


## How many airs have something in them.
static func blocked(airs: Array[Air]) -> int:
	var count: int = 0
	for air: Air in airs:
		count += 0 if air.in_it.is_empty() else 1
	return count


## The air a synthesizer's piano roll takes up while it is up, in the
## synthesizer's space: the screen with its bezel and its back.
static func roll() -> AABB:
	var bottom: Vector3 = RollStand.UP_AT
	var top: Vector3 = bottom + (RollStand.middle() - bottom) * 2.0
	var back: Vector3 = -RollStand.facing() * (GearScreen.THICKNESS + RollStand.BACK_DEPTH)
	var half: float = RollStand.SIZE.x / 2.0 + GearScreen.BEZEL
	var box: AABB = AABB(bottom, Vector3.ZERO)
	for edge: Vector3 in [bottom, top]:
		for side: float in [-half, half]:
			for depth: Vector3 in [Vector3.ZERO, back]:
				box = box.expand(edge + Vector3(side, 0.0, 0.0) + depth)
	return box


## The air over a drum machine's slot, in its space: a drum cartridge
## standing in the mouth, and as much again over it for the hand.
static func drum_slot() -> AABB:
	var cartridge: Vector3 = CartridgeKinds.DRUM_SIZE
	var round_it: float = GearSlot.PLAY + GearSlot.WALL
	var half: Vector2 = Vector2(cartridge.x, cartridge.z) / 2.0 + Vector2(round_it, round_it)
	var high: float = cartridge.y - GearSlot.SINK + cartridge.y
	return AABB(
		DrumBody.SLOT_AT - Vector3(half.x, 0.0, half.y), Vector3(half.x * 2.0, high, half.y * 2.0)
	)


## Where the close view looks down at an instrument from, in its space: the
## column from its top (its footprint `body`, `high` up) to the camera that
## frames that top square on from above (nothing if that cannot be worked
## out).
static func close_view(body: Rect2, high: float) -> AABB:
	var lens: float = _lens()
	if lens <= 0.0 or not body.has_area() or not body.is_finite():
		return AABB()
	var top: PackedVector3Array = PackedVector3Array()
	for corner: Vector2 in [body.position, Vector2(body.end.x, body.position.y), body.end]:
		top.append(Vector3(corner.x, high, corner.y))
	top.append(Vector3(body.position.x, high, body.end.y))
	# Square on from above: the picture's right is the instrument's, its up
	# the instrument's far side (-Z), the camera's back straight up.
	var looking_down: Basis = Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
	var camera: Vector3 = GearFace.fit(top, looking_down, lens, PICTURE)
	if not camera.is_finite() or camera.y <= high:
		return AABB()
	var column: AABB = AABB(top[0], Vector3.ZERO)
	for point: Vector3 in top:
		column = column.expand(point)
	return column.expand(Vector3(body.get_center().x, camera.y, body.get_center().y))


# --- inside ---


## The close view's lens, `GearFace.LENS`: a tunable number, a static
## variable, which Godot's editor leaves unset in a game's script (it runs
## none of their starts). There it is read from the number the script starts
## it at; and the room `GearFace.fit` keeps round a face is none, so the
## column drawn in the editor is a little lower than the game's.
static func _lens() -> float:
	if GearFace.LENS > 0.0:
		return GearFace.LENS
	var script: GDScript = GearFace
	var starts: RegExMatch = (
		RegEx
		. create_from_string("(?m)^static var LENS: float = ([0-9.]+)")
		. search(script.source_code)
	)
	return starts.get_string(1).to_float() if starts != null else 0.0


static func _air(piece: StudioFacts.Placed, what: String, box: AABB) -> Air:
	var air: Air = Air.new()
	air.name = piece.name
	air.what = what
	air.frame = piece.frame
	air.box = box
	return air


## What is in an air: a wall, the ceiling (not for the close view), or
## another piece; "" if nothing.
static func _in(studio: StudioFacts, air: Air) -> String:
	if air.what != VIEW:
		var corners: PackedVector3Array = _corners(air.frame, air.box)
		for side: int in StudioBox.WALLS + PackedInt32Array([StudioBox.CEILING]):
			for corner: Vector3 in corners:
				if studio.box.beyond(side, corner, StudioWalls.REACHES):
					if side == StudioBox.CEILING:
						return "the ceiling"
					return "the %s wall" % StudioBox.SIDES[side]
	for piece: StudioFacts.Placed in studio.placed:
		if piece.name == air.name or not piece.stands_there() or not piece.body.has_area():
			continue
		if not piece.body.is_finite() or not piece.frame.origin.is_finite():
			continue
		var low: float = piece.frame.origin.y
		var floor_y: float = air.frame.origin.y
		var overlap_y: float = (
			minf(low + piece.high, floor_y + air.box.end.y)
			- maxf(low, floor_y + air.box.position.y)
		)
		if overlap_y <= TOUCHING:
			continue
		var theirs: Rect2 = piece.body
		if piece.round:
			theirs = Rect2(theirs.position, Vector2(theirs.size.x, theirs.size.x))
		var mine: Rect2 = Rect2(
			air.box.position.x, air.box.position.z, air.box.size.x, air.box.size.z
		)
		if _overlap(air.frame, mine, piece.frame, theirs) > TOUCHING:
			return piece.title if not piece.title.is_empty() else "the %s" % piece.name
	return ""


## The eight corners of a box in a frame, in the studio's space.
static func _corners(frame: Transform3D, box: AABB) -> PackedVector3Array:
	var found: PackedVector3Array = PackedVector3Array()
	for corner: int in 8:
		found.append(frame * box.get_endpoint(corner))
	return found


## How far two footprints (each a rectangle of its own space on the floor,
## in its frame) stand in each other, seen from above (0: not at all).
static func _overlap(a_frame: Transform3D, a: Rect2, b_frame: Transform3D, b: Rect2) -> float:
	var corners_a: PackedVector2Array = _flat_corners(a_frame, a)
	var corners_b: PackedVector2Array = _flat_corners(b_frame, b)
	var least: float = INF
	for axis: Vector2 in _axes(a_frame) + _axes(b_frame):
		var span_a: Vector2 = _span(corners_a, axis)
		var span_b: Vector2 = _span(corners_b, axis)
		var deep: float = minf(span_a.y, span_b.y) - maxf(span_a.x, span_b.x)
		if deep <= 0.0:
			return 0.0
		least = minf(least, deep)
	return least


static func _flat_corners(frame: Transform3D, area: Rect2) -> PackedVector2Array:
	var found: PackedVector2Array = PackedVector2Array()
	for corner: Vector2 in [
		area.position,
		Vector2(area.end.x, area.position.y),
		area.end,
		Vector2(area.position.x, area.end.y)
	]:
		var at: Vector3 = frame * Vector3(corner.x, 0.0, corner.y)
		found.append(Vector2(at.x, at.z))
	return found


static func _axes(frame: Transform3D) -> Array[Vector2]:
	return [
		Vector2(frame.basis.x.x, frame.basis.x.z).normalized(),
		Vector2(frame.basis.z.x, frame.basis.z.z).normalized(),
	]


static func _span(corners: PackedVector2Array, axis: Vector2) -> Vector2:
	var low: float = INF
	var high: float = -INF
	for corner: Vector2 in corners:
		var along: float = corner.dot(axis)
		low = minf(low, along)
		high = maxf(high, along)
	return Vector2(low, high)
