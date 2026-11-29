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
##
## It runs in Godot's editor a third of a second after every change, so it
## must never take long, whatever the level is like: each square is looked
## at once (whether it is in the way, how high its floor is), every loop is
## bounded, and a hall bigger than `MOST_SQUARES` is not searched at all
## (`too_big`).

## How big a square is, and how much higher or lower the next may be.
const CELL: float = 0.5
const STEP: float = 0.32
## How far from a wall the player's middle stays.
const BODY: float = 0.35
## The most squares searched: a hall of 100 by 100 metres.
const MOST_SQUARES: int = 40000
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
## What a square is known to be (`_open`).
const UNKNOWN: int = 0
const FREE: int = 1
const IN_THE_WAY: int = 2

var _facts: LevelFacts = null
var _hall: AABB = AABB()
var _across: int = 0
var _along: int = 0
var _blocked: Array[Rect2] = []
## For each square, what it is (`UNKNOWN`, `FREE`, `IN_THE_WAY`), and how high
## its floor is (NAN until looked at).
var _known: PackedByteArray = PackedByteArray()
var _heights: PackedFloat32Array = PackedFloat32Array()


## Whether a level's hall is too big to be searched (or no hall at all).
static func too_big(facts: LevelFacts) -> bool:
	var squares: Vector2 = (Vector2(facts.hall.size.x, facts.hall.size.z) / CELL).ceil()
	if not squares.is_finite() or squares.x <= 0.0 or squares.y <= 0.0:
		return true
	return squares.x * squares.y > MOST_SQUARES


## The way from `from` to `to` as points on the floor (each at the height of
## the floor there), or nothing if there is none.
static func between(facts: LevelFacts, from: Vector3, to: Vector3) -> PackedVector3Array:
	if too_big(facts) or not from.is_finite() or not to.is_finite():
		return PackedVector3Array()
	var search: LevelWay = LevelWay.new()
	return search._search(facts, from, to)


## How long a way is, in metres.
static func length(way: PackedVector3Array) -> float:
	var long: float = 0.0
	for index: int in range(1, way.size()):
		long += way[index].distance_to(way[index - 1])
	return long


func _search(facts: LevelFacts, from: Vector3, to: Vector3) -> PackedVector3Array:
	var way: PackedVector3Array = PackedVector3Array()
	_facts = facts
	_hall = facts.hall
	_across = ceili(_hall.size.x / CELL)
	_along = ceili(_hall.size.z / CELL)
	for area: Rect2 in facts.keep_out:
		_blocked.append(area.grow(BODY))
	var start: Vector2i = _cell(from)
	var goal: Vector2i = _cell(to)
	if not _inside(start) or not _inside(goal):
		return way
	var squares: int = _across * _along
	_known.resize(squares)
	_known.fill(UNKNOWN)
	_heights.resize(squares)
	_heights.fill(NAN)
	# Breadth first, from the goal back, so that the way is read forwards.
	var came_from: PackedInt32Array = PackedInt32Array()
	came_from.resize(squares)
	came_from.fill(-1)
	var queue: PackedInt32Array = PackedInt32Array([goal.y * _across + goal.x])
	came_from[queue[0]] = queue[0]
	var head: int = 0
	var found: bool = false
	var target: int = start.y * _across + start.x
	# Each square goes into the queue once at the most.
	while head < queue.size() and head < squares:
		var cell: int = queue[head]
		head += 1
		if cell == target:
			found = true
			break
		var here: Vector2i = Vector2i(cell % _across, cell / _across)
		var high: float = _height(here)
		for step: Vector2i in STEPS:
			var next: Vector2i = here + step
			if not _inside(next):
				continue
			var index: int = next.y * _across + next.x
			if came_from[index] >= 0 or not _can_step(next, high):
				continue
			# A step across a corner only if neither side of it is in the way.
			if step.x != 0 and step.y != 0:
				if (
					not _can_step(Vector2i(here.x + step.x, here.y), high)
					or not _can_step(Vector2i(here.x, here.y + step.y), high)
				):
					continue
			came_from[index] = cell
			queue.append(index)
	if not found:
		return way
	# Back along the way: never more squares than there are.
	var at: int = target
	for _square: int in squares:
		var point: Vector3 = _middle(Vector2i(at % _across, at / _across))
		point.y = _facts.ground(point.x, point.z)
		way.append(point)
		if came_from[at] == at:
			return way
		at = came_from[at]
	return PackedVector3Array()


## Whether the player can step onto `next` from a square beside it whose
## floor is `high`.
func _can_step(next: Vector2i, high: float) -> bool:
	return _open(next) and absf(_height(next) - high) <= STEP


func _cell(point: Vector3) -> Vector2i:
	return Vector2i(
		floori((point.x - _hall.position.x) / CELL), floori((point.z - _hall.position.z) / CELL)
	)


func _inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < _across and cell.y < _along


func _middle(cell: Vector2i) -> Vector3:
	return Vector3(
		_hall.position.x + (cell.x + 0.5) * CELL, 0.0, _hall.position.z + (cell.y + 0.5) * CELL
	)


func _height(cell: Vector2i) -> float:
	var index: int = cell.y * _across + cell.x
	if is_nan(_heights[index]):
		var at: Vector3 = _middle(cell)
		_heights[index] = _facts.ground(at.x, at.z)
	return _heights[index]


## Whether a square is free to stand on: worked out once.
func _open(cell: Vector2i) -> bool:
	var index: int = cell.y * _across + cell.x
	if _known[index] == UNKNOWN:
		_known[index] = FREE
		var at: Vector3 = _middle(cell)
		var flat: Vector2 = Vector2(at.x, at.z)
		for area: Rect2 in _blocked:
			if area.has_point(flat):
				_known[index] = IN_THE_WAY
				break
	return _known[index] == FREE
