@tool
class_name PlatformPiece
extends LevelPiece
## A platform: a raised floor, solid all the way down to what it stands on,
## so nothing gets under it and the camera stays out of it. The DJ stand is
## one. Its place is the middle of its foot; `size` is across, how high and
## along.
##
## Guests never stand on it or within a metre of it. Ramps placed against
## its edges lead up to it (`ramp`).

const KIND: StringName = &"platform"
## How near an edge something has to be to be on it, in metres.
const ON_THE_EDGE: float = 0.05

## Across (x), how high its top is over its foot, along (z).
@export var size: Vector3 = Vector3(6.0, 1.0, 4.0)
## A rail along its open edges (those not against a wall of the hall), with
## a gap where a ramp arrives.
@export var rail: bool = true
## Strips of light round its open edges, at its top and its foot, with a gap
## where a ramp arrives.
@export var neon: bool = true
## Its colour.
@export var colour: Color = PartyRoom.STAND_COLOR


## Its strips and its rail leave gaps where ramps arrive.
func built_by_others() -> bool:
	return true


func _tell(facts: LevelFacts) -> void:
	facts.add_box(transform, size)


func _check(facts: LevelFacts) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if facts.halls > 0 and not facts.hall.grow(0.05).has_point(position):
		found.append("it stands outside the hall")
	if size.y > 0.45:
		var climbed: bool = false
		for edge: int in 4:
			climbed = climbed or not _gaps(edge, facts).is_empty()
		if not climbed:
			found.append("no ramp leads up to it: only a jump or a throw gets there")
	return found


func _scaled(by: Vector3) -> void:
	size = (size * by).snappedf(0.1)


func _build() -> void:
	var paint: StandardMaterial3D = Shapes.paint(colour, 0.0, 0.55)
	add_part(Shapes.solid_box(size, paint), Vector3(0.0, size.y / 2.0, 0.0))
	for edge: int in 4:
		if facts == null or _against_a_wall(edge):
			continue
		var stretches: Array[Vector2] = _open(edge, facts)
		if neon:
			_strips(edge, stretches)
		if rail and party != null:
			for stretch: Vector2 in stretches:
				party.rail.run(
					out(_on_edge(edge, stretch.x, size.y)), out(_on_edge(edge, stretch.y, size.y))
				)


## A point on an edge of the top (0 at -X, 1 at +X, 2 at -Z, 3 at +Z),
## `along` it, `y` high, `off` out from it.
func _on_edge(edge: int, along: float, y: float, off: float = 0.0) -> Vector3:
	var sign: float = -1.0 if edge % 2 == 0 else 1.0
	if edge < 2:
		return Vector3(sign * (size.x * 0.5 + off), y, along)
	return Vector3(along, y, sign * (size.z * 0.5 + off))


func _half_along(edge: int) -> float:
	return size.z * 0.5 if edge < 2 else size.x * 0.5


## Whether an edge is against a wall of the hall.
func _against_a_wall(edge: int) -> bool:
	if facts.halls == 0:
		return false
	var past: Vector3 = out(_on_edge(edge, 0.0, 0.5, ON_THE_EDGE * 2.0))
	return not facts.hall.has_point(past)


## Where ramps arrive on an edge: stretches along it.
func _gaps(edge: int, of: LevelFacts) -> Array[Vector2]:
	var found: Array[Vector2] = []
	var back: Transform3D = transform.affine_inverse()
	for index: int in of.ramps.size():
		var top: Vector3 = back * of.ramps[index].origin
		var middle: Vector3 = _on_edge(edge, 0.0, size.y)
		var off: float = absf(top.x - middle.x) if edge < 2 else absf(top.z - middle.z)
		if off > ON_THE_EDGE or absf(top.y - size.y) > ON_THE_EDGE:
			continue
		var along: float = top.z if edge < 2 else top.x
		var half: float = of.ramp_widths[index] * 0.5
		if along + half < -_half_along(edge) or along - half > _half_along(edge):
			continue
		found.append(Vector2(along - half, along + half))
	return found


## An edge without the stretches where ramps arrive.
func _open(edge: int, of: LevelFacts) -> Array[Vector2]:
	var half: float = _half_along(edge)
	var stretches: Array[Vector2] = [Vector2(-half, half)]
	for gap: Vector2 in _gaps(edge, of):
		var cut: Array[Vector2] = []
		for stretch: Vector2 in stretches:
			if gap.y <= stretch.x or gap.x >= stretch.y:
				cut.append(stretch)
				continue
			if gap.x - stretch.x > 0.001:
				cut.append(Vector2(stretch.x, gap.x))
			if stretch.y - gap.y > 0.001:
				cut.append(Vector2(gap.y, stretch.y))
		stretches = cut
	return stretches


## The strips of light along the open stretches of an edge, at its top and
## at its foot: a little thicker than the walls', so that the platform's
## edge reads from the back of the hall.
func _strips(edge: int, stretches: Array[Vector2]) -> void:
	var thick: float = PartyRoom.STAND_STRIP
	for level: int in 2:
		var paint: StandardMaterial3D = PartyRoom.neon_paint(party, level)
		var y: float = size.y - thick * 0.5 if level == 1 else 0.12
		for stretch: Vector2 in stretches:
			var long: float = stretch.y - stretch.x
			var box: Vector3 = (
				Vector3(thick, thick, long) if edge < 2 else Vector3(long, thick, thick)
			)
			add_part(
				Shapes.box(box, paint),
				_on_edge(edge, (stretch.x + stretch.y) * 0.5, y, thick * 0.5)
			)
