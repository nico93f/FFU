@tool
class_name HallPiece
extends LevelPiece
## The hall: the party's room. A box of a room with a deep solid floor, four
## walls and a ceiling, as big inside as `size` (across, high, along); its
## place is the middle of its floor. Rooms that open onto it (the studio,
## the lobby) stand against its walls from outside, and the hall leaves each
## a hole in its wall.
##
## It is what the low-gravity moment lifts, what the club's dark and haze
## fill, and what the show's beams stay inside. A level has one.

const KIND: StringName = &"hall"
## How near a wall something has to be to be on it, in metres.
const ON_THE_WALL: float = 0.05
## The lowest a ceiling may be: the tallest guests stand over three and a
## half metres, hats not counted.
const LOWEST: float = 4.0

## How big it is inside: across (x), how high its ceiling is, along (z).
@export var size: Vector3 = Vector3(20.0, 6.0, 20.0)
## Thin strips of light along its walls, low and high, that flash with the
## snare.
@export var neon: bool = true
## The colour of its walls.
@export var colour: Color = PartyRoom.WALL_COLOR


## Its walls have holes for the rooms that stand against them.
func built_by_others() -> bool:
	return true


func _tell(facts: LevelFacts) -> void:
	facts.halls += 1
	var half: Vector2 = Vector2(size.x, size.z) * 0.5
	var wall: float = PartyRoom.WALL
	facts.hall = AABB(position - Vector3(half.x, 0.0, half.y), size)
	var low: Vector2 = Vector2(position.x - half.x, position.z - half.y)
	# The walls, as they stand.
	facts.keep_out.append(Rect2(low.x - wall, low.y, wall, size.z))
	facts.keep_out.append(Rect2(low.x + size.x, low.y, wall, size.z))
	facts.keep_out.append(Rect2(low.x, low.y - wall, size.x, wall))
	facts.keep_out.append(Rect2(low.x, low.y + size.z, size.x, wall))


func _check(_facts: LevelFacts) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if Level.turn_of(basis) != 0.0:
		found.append("a hall is not turned: give it another size instead")
	if absf(position.y) > 0.001:
		found.append("the hall's floor is the level's ground: put it at height 0")
	if size.y < LOWEST:
		found.append(
			"its ceiling is lower than %.1f m: the tallest guests will reach through it" % LOWEST
		)
	return found


func _scaled(by: Vector3) -> void:
	size = (size * by).snappedf(0.5)


func _build() -> void:
	_shell(true)


## In the editor it has no ceiling, to be looked into from above.
func _sketch() -> void:
	_shell(false)


func _shell(roofed: bool) -> void:
	var paint: StandardMaterial3D = Shapes.paint(colour, 0.0, 0.85)
	var ground_paint: StandardMaterial3D = Shapes.paint(Color(0.05, 0.05, 0.08), 0.0, 0.35)
	var wall: float = PartyRoom.WALL
	var deep: float = PartyRoom.GROUND_DEPTH
	var width: float = size.x + wall * 2.0
	var depth: float = size.z + wall * 2.0
	var ground: Node3D = add_part(
		Shapes.solid_box(Vector3(width, deep, depth), ground_paint), Vector3(0.0, -deep / 2.0, 0.0)
	)
	# In the editor a click on the floor is not the hall: its walls are.
	ground.set_meta(UNCLICKABLE, true)
	if roofed:
		var ceiling: Node3D = Shapes.solid_box(Vector3(width, wall, depth), paint)
		add_part(ceiling, Vector3(0.0, size.y + wall / 2.0, 0.0))
		if party != null:
			party.ceiling = ceiling
	for side: int in 4:
		_wall(side, paint)
		if neon:
			_strips(side)


## One of the four walls (0 at -X, 1 at +X, 2 at -Z, 3 at +Z), round the
## holes of whatever opens onto it.
func _wall(side: int, paint: StandardMaterial3D) -> void:
	var wall: float = PartyRoom.WALL
	var outer: float = _half_along(side) + wall
	var out: float = _half_out(side) + wall * 0.5
	# Each piece: from, to (along the wall), and from how high up.
	var pieces: Array[Vector3] = []
	var from: float = -outer
	var holes: Array[Vector3] = _holes(side)
	holes.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x < b.x)
	for hole: Vector3 in holes:
		pieces.append(Vector3(from, hole.x, 0.0))
		if size.y - hole.z > 0.001:
			pieces.append(Vector3(hole.x, hole.y, hole.z))
		from = hole.y
	pieces.append(Vector3(from, outer, 0.0))
	for piece: Vector3 in pieces:
		var long: float = piece.y - piece.x
		if long <= 0.001:
			continue
		var high: float = size.y - piece.z
		var middle: float = (piece.x + piece.y) * 0.5
		var box: Vector3 = Vector3(wall, high, long) if side < 2 else Vector3(long, high, wall)
		add_part(Shapes.solid_box(box, paint), _on_wall(side, out, piece.z + high * 0.5, middle))


## The strips of light along one wall: one low, one high, the low one not
## across a doorway, and over a platform that stands against the wall.
func _strips(side: int) -> void:
	var half: float = _half_along(side)
	var out: float = _half_out(side) - 0.04
	for level: int in 2:
		var paint: StandardMaterial3D = PartyRoom.neon_paint(party, level)
		var y: float = 0.12 if level == 0 else size.y - 0.12
		var stretches: Array[Vector2] = [Vector2(-half, half)]
		if level == 0:
			y += _platform_against(side)
			for gap: Vector2 in _doorways(side):
				var cut: Array[Vector2] = []
				for stretch: Vector2 in stretches:
					if gap.y <= stretch.x or gap.x >= stretch.y:
						cut.append(stretch)
						continue
					cut.append(Vector2(stretch.x, gap.x))
					cut.append(Vector2(gap.y, stretch.y))
				stretches = cut
		for stretch: Vector2 in stretches:
			var long: float = stretch.y - stretch.x
			if long <= 0.001:
				continue
			var box: Vector3 = Vector3(0.05, 0.05, long) if side < 2 else Vector3(long, 0.05, 0.05)
			add_part(Shapes.box(box, paint), _on_wall(side, out, y, (stretch.x + stretch.y) * 0.5))


## A point of the hall's own space: `out` from its middle towards a wall,
## `y` up, `along` that wall.
func _on_wall(side: int, out: float, y: float, along: float) -> Vector3:
	var sign: float = -1.0 if side % 2 == 0 else 1.0
	return Vector3(sign * out, y, along) if side < 2 else Vector3(along, y, sign * out)


func _half_along(side: int) -> float:
	return size.z * 0.5 if side < 2 else size.x * 0.5


func _half_out(side: int) -> float:
	return size.x * 0.5 if side < 2 else size.z * 0.5


## Where a point of the level is on a wall: x how far along it, y how far
## off its inner face. INF if it is not this wall's side.
func _along_wall(side: int, point: Vector3) -> Vector2:
	var at: Vector3 = point - position
	var sign: float = -1.0 if side % 2 == 0 else 1.0
	if side < 2:
		return Vector2(at.z, absf(at.x - sign * size.x * 0.5))
	return Vector2(at.x, absf(at.z - sign * size.z * 0.5))


## The holes in a wall: for each, from and to along it (x, y) and how high
## it is (z).
func _holes(side: int) -> Array[Vector3]:
	var found: Array[Vector3] = []
	if facts == null:
		return found
	for opening: LevelOpening in facts.openings:
		var from: Vector2 = _along_wall(side, opening.from)
		var to: Vector2 = _along_wall(side, opening.to)
		if from.y < ON_THE_WALL and to.y < ON_THE_WALL:
			found.append(Vector3(minf(from.x, to.x), maxf(from.x, to.x), opening.top))
	return found


## The doorways in a wall, as stretches along it that the low strip leaves
## free.
func _doorways(side: int) -> Array[Vector2]:
	var found: Array[Vector2] = []
	if facts == null:
		return found
	for index: int in facts.doorways.size():
		var at: Vector2 = _along_wall(side, facts.doorways[index])
		if at.y < ON_THE_WALL:
			var half: float = facts.doorway_halves[index] + 0.08
			found.append(Vector2(at.x - half, at.x + half))
	return found


## How high the highest platform that stands against a wall is, over the
## hall's floor (0 with none).
func _platform_against(side: int) -> float:
	var high: float = 0.0
	if facts == null:
		return high
	for index: int in facts.platforms.size():
		var frame: Transform3D = facts.platforms[index]
		var box: Vector3 = facts.platform_sizes[index]
		var foot: Rect2 = LevelFacts.footprint(
			frame, Rect2(-box.x * 0.5, -box.z * 0.5, box.x, box.z)
		)
		for corner: Vector2 in [foot.position, foot.end]:
			var at: Vector2 = _along_wall(side, Vector3(corner.x, 0.0, corner.y))
			if at.y < ON_THE_WALL:
				high = maxf(high, frame.origin.y + box.y - position.y)
	return high
