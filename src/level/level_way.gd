@tool
class_name LevelWay
extends RefCounted
## The way on foot between two points of a level, over its floors: for the
## editor, which draws the run from where the player comes in to the laptop
## and says so when there is none (a stand with no ramp).
##
## The hall's floor is cut into squares; a step goes from a square to one
## beside it if both are floor (in the hall, off its walls and whatever
## stands in the way) and the floor does not rise or fall more than a step
## between them. A ramp is many small steps; the edge of a platform is one
## too big.

## How big a square is, and how much higher or lower the next may be.
const CELL: float = 0.5
const STEP: float = 0.32
## How far from a wall the player's middle stays.
const BODY: float = 0.35
## The steps from a square: straight ones first, so that a way is straight
## where it can be.
const STEPS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
	Vector2i(1, 1),
	Vector2i(-1, 1),
	Vector2i(1, -1),
	Vector2i(-1, -1),
]


## The way from `from` to `to` as points on the floor (each at the height of
## the floor there), or nothing if there is none.
static func between(facts: LevelFacts, from: Vector3, to: Vector3) -> PackedVector3Array:
	var way: PackedVector3Array = PackedVector3Array()
	var hall: AABB = facts.hall
	var across: int = ceili(hall.size.x / CELL)
	var along: int = ceili(hall.size.z / CELL)
	if across <= 0 or along <= 0 or across * along > 200000:
		return way
	var blocked: Array[Rect2] = []
	for area: Rect2 in facts.keep_out:
		blocked.append(area.grow(BODY))
	var start: Vector2i = _cell(hall, from)
	var goal: Vector2i = _cell(hall, to)
	if not _inside(start, across, along) or not _inside(goal, across, along):
		return way
	# Breadth first, from the goal back, so that the way is read forwards.
	var came_from: PackedInt32Array = PackedInt32Array()
	came_from.resize(across * along)
	came_from.fill(-1)
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(across * along)
	heights.fill(NAN)
	var queue: PackedInt32Array = PackedInt32Array([goal.y * across + goal.x])
	came_from[queue[0]] = queue[0]
	var head: int = 0
	var found: bool = false
	while head < queue.size():
		var cell: int = queue[head]
		head += 1
		if cell == start.y * across + start.x:
			found = true
			break
		var here: Vector2i = Vector2i(cell % across, cell / across)
		var high: float = _height(facts, hall, here, heights, across)
		for step: Vector2i in STEPS:
			var next: Vector2i = here + step
			if not _inside(next, across, along):
				continue
			var index: int = next.y * across + next.x
			if came_from[index] >= 0 or _blocked(hall, next, blocked):
				continue
			if absf(_height(facts, hall, next, heights, across) - high) > STEP:
				continue
			# A step across a corner only if neither side of it is in the way.
			if step.x != 0 and step.y != 0:
				var beside: Vector2i = Vector2i(here.x + step.x, here.y)
				var other: Vector2i = Vector2i(here.x, here.y + step.y)
				if (
					_blocked(hall, beside, blocked)
					or _blocked(hall, other, blocked)
					or absf(_height(facts, hall, beside, heights, across) - high) > STEP
					or absf(_height(facts, hall, other, heights, across) - high) > STEP
				):
					continue
			came_from[index] = cell
			queue.append(index)
	if not found:
		return way
	var at: int = start.y * across + start.x
	while true:
		var here: Vector2i = Vector2i(at % across, at / across)
		var point: Vector3 = _middle(hall, here)
		point.y = facts.ground(point.x, point.z)
		way.append(point)
		if came_from[at] == at:
			break
		at = came_from[at]
	return way


## How long a way is, in metres.
static func length(way: PackedVector3Array) -> float:
	var long: float = 0.0
	for index: int in range(1, way.size()):
		long += way[index].distance_to(way[index - 1])
	return long


static func _cell(hall: AABB, point: Vector3) -> Vector2i:
	return Vector2i(
		floori((point.x - hall.position.x) / CELL), floori((point.z - hall.position.z) / CELL)
	)


static func _inside(cell: Vector2i, across: int, along: int) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < across and cell.y < along


static func _middle(hall: AABB, cell: Vector2i) -> Vector3:
	return Vector3(
		hall.position.x + (cell.x + 0.5) * CELL, 0.0, hall.position.z + (cell.y + 0.5) * CELL
	)


static func _height(
	facts: LevelFacts, hall: AABB, cell: Vector2i, known: PackedFloat32Array, across: int
) -> float:
	var index: int = cell.y * across + cell.x
	if is_nan(known[index]):
		var at: Vector3 = _middle(hall, cell)
		known[index] = facts.ground(at.x, at.z)
	return known[index]


static func _blocked(hall: AABB, cell: Vector2i, blocked: Array[Rect2]) -> bool:
	var at: Vector3 = _middle(hall, cell)
	var flat: Vector2 = Vector2(at.x, at.z)
	for area: Rect2 in blocked:
		if area.has_point(flat):
			return true
	return false
