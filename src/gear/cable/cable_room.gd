class_name CableRoom
extends RefCounted
## What a cable lies on and is kept out of (iteration 15, package E): the
## floor, and every solid piece of furniture of a room, gathered once as
## boxes and upright cylinders from the static bodies under the nodes it is
## given (the studio: its walls, its instruments, the sofa, the tables, the
## book stand; the library of cartridges). A point of a cable inside one is
## pushed out the shortest way (`push_out`). The player is kept out of by
## the rope itself (`CableRope`): the room is only what never moves.
##
## The pieces are found by a grid over the floor (`CELL` square), so a point
## asks only the few pieces near it. Bodies that move (the door's leaf, an
## `AnimatableBody3D`) and things are not gathered: a cable lies across a
## doorway, and a chair lying on one is not in its way.

## The grid's squares, across the floor (metres).
const CELL: float = 0.5
## A piece is filed in every square it comes this near.
const MARGIN: float = 0.15
## Nothing wholly this high over the floor is filed (the ceiling).
const HIGHEST: float = 3.0
const NONE: PackedInt32Array = []

## The floor's height (`y`) everywhere: a cable never goes under it.
var floor_y: float = 0.0
## How many pieces it knows.
var pieces: int = 0
## Which pieces are in each square of the floor (by their number).
var grid: Dictionary[Vector2i, PackedInt32Array] = {}

## Each piece: from the world into its own space, from its own space into the
## world's (its basis), how far it reaches from its middle (a box's half
## size; a cylinder's radius, half height, radius), and whether it is round.
var _into: Array[Transform3D] = []
var _out: Array[Basis] = []
var _half: PackedVector3Array = PackedVector3Array()
var _round: PackedByteArray = PackedByteArray()
## How low each piece reaches (y, the world's).
var _feet: PackedFloat32Array = PackedFloat32Array()


## Gather the pieces under those nodes (their static bodies' boxes and
## cylinders; any other shape stands in as the box around it).
func gather(roots: Array[Node]) -> void:
	for root: Node in roots:
		if not is_instance_valid(root) or not root.is_inside_tree():
			continue
		for found: Node in root.find_children("*", "CollisionShape3D", true, false):
			_take(found as CollisionShape3D)
	pieces = _into.size()


## A point of a cable `radius` thick, out of every piece it is in, and over
## the floor.
func push_out(point: Vector3, radius: float) -> Vector3:
	var at: Vector3 = point
	if at.y < floor_y + radius:
		at.y = floor_y + radius
	var cell: Vector2i = Vector2i(floori(at.x / CELL), floori(at.z / CELL))
	for index: int in grid.get(cell, NONE):
		var local: Vector3 = _into[index] * at
		var half: Vector3 = _half[index]
		if _round[index] == 1:
			at = _out_of_cylinder(at, local, half, radius, index)
			continue
		var depth: Vector3 = half + Vector3(radius, radius, radius) - local.abs()
		if depth.x <= 0.0 or depth.y <= 0.0 or depth.z <= 0.0:
			continue
		# Out the nearest face: along that axis only. Never down out of what
		# stands on the floor (iteration 18, package B): that is under the
		# floor; out of its side instead.
		var down: bool = local.y < 0.0 and _feet[index] <= floor_y + radius * 2.0
		var shift: Vector3 = Vector3.ZERO
		if depth.x <= depth.z and (depth.x <= depth.y or down):
			shift.x = depth.x * signf(local.x if local.x != 0.0 else 1.0)
		elif depth.y <= depth.z and not down:
			shift.y = depth.y * signf(local.y if local.y != 0.0 else 1.0)
		else:
			shift.z = depth.z * signf(local.z if local.z != 0.0 else 1.0)
		at += _out[index] * shift
	return at


## The pieces that stand on the floor, their foot less than `rise` over it
## (what a cable lying on the floor has to go round; one lifted off the
## floor, as the Mouth Choir's body is, it passes under): each as its place
## in the world, how far it reaches from its middle, and whether it is round
## (iteration 18, package B: `CableWay.from_room`).
func on_the_floor(rise: float) -> Array[Array]:
	var found: Array[Array] = []
	for index: int in _into.size():
		if _feet[index] < floor_y + rise:
			found.append([_into[index].affine_inverse(), _half[index], _round[index] == 1])
	return found


## Whether a point is inside any piece (for the tests: never a cable's).
func inside(point: Vector3, radius: float = 0.0) -> bool:
	var cell: Vector2i = Vector2i(floori(point.x / CELL), floori(point.z / CELL))
	for index: int in grid.get(cell, NONE):
		var local: Vector3 = _into[index] * point
		var half: Vector3 = _half[index]
		if _round[index] == 1:
			var across: float = Vector2(local.x, local.z).length()
			if across < half.x + radius and absf(local.y) < half.y + radius:
				return true
			continue
		var depth: Vector3 = half + Vector3(radius, radius, radius) - local.abs()
		if depth.x > 0.0 and depth.y > 0.0 and depth.z > 0.0:
			return true
	return false


# --- inside ---


func _take(shape: CollisionShape3D) -> void:
	if shape == null or shape.shape == null or shape.disabled:
		return
	var body: Node = shape.get_parent()
	if not body is StaticBody3D or body is AnimatableBody3D:
		return
	var place: Transform3D = shape.global_transform.orthonormalized()
	var size: Vector3
	var round: bool = false
	if shape.shape is BoxShape3D:
		size = (shape.shape as BoxShape3D).size / 2.0
	elif shape.shape is CylinderShape3D:
		var cylinder: CylinderShape3D = shape.shape as CylinderShape3D
		size = Vector3(cylinder.radius, cylinder.height / 2.0, cylinder.radius)
		round = true
	else:
		var debug: ArrayMesh = shape.shape.get_debug_mesh()
		if debug == null:
			return
		var box: AABB = debug.get_aabb()
		place = place * Transform3D(Basis.IDENTITY, box.get_center())
		size = box.size / 2.0
	var reach: AABB = place * AABB(-size, size * 2.0)
	# The floor is the floor (`floor_y`, kept by the rope itself), and nothing
	# of a cable goes up to the ceiling: neither is filed.
	if reach.end.y <= floor_y + 0.02 or reach.position.y >= floor_y + HIGHEST:
		return
	var index: int = _into.size()
	_into.append(place.affine_inverse())
	_out.append(place.basis)
	_half.append(size)
	_round.append(1 if round else 0)
	_feet.append(reach.position.y)
	var low: Vector2i = Vector2i(
		floori((reach.position.x - MARGIN) / CELL), floori((reach.position.z - MARGIN) / CELL)
	)
	var high: Vector2i = Vector2i(
		floori((reach.end.x + MARGIN) / CELL), floori((reach.end.z + MARGIN) / CELL)
	)
	for x: int in range(low.x, high.x + 1):
		for z: int in range(low.y, high.y + 1):
			var cell: Vector2i = Vector2i(x, z)
			# (A packed array is a value: taken out, added to, put back.)
			var filed: PackedInt32Array = grid.get(cell, PackedInt32Array())
			filed.append(index)
			grid[cell] = filed


## Out of an upright cylinder (in its own space, `local`): sideways, or over
## its top or under its foot, whichever is nearer.
func _out_of_cylinder(
	at: Vector3, local: Vector3, half: Vector3, radius: float, index: int
) -> Vector3:
	var across: Vector2 = Vector2(local.x, local.z)
	var side: float = half.x + radius - across.length()
	var up_down: float = half.y + radius - absf(local.y)
	if side <= 0.0 or up_down <= 0.0:
		return at
	var shift: Vector3
	if side < up_down:
		var away: Vector2 = across.normalized() if across.length() > 0.0001 else Vector2(1.0, 0.0)
		shift = Vector3(away.x, 0.0, away.y) * side
	else:
		shift = Vector3(0.0, up_down * signf(local.y if local.y != 0.0 else 1.0), 0.0)
	return at + _out[index] * shift
