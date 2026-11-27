class_name CrowdGrid
extends RefCounted
## The floor cut into squares `CELL` wide, and which of a crowd's aliens are
## filed under each: to find the aliens near a point (a thrown chair, say)
## without looking at all of them. The `Crowd` files each alien by its own
## spot, apart from those who are not near theirs, whom it files where they
## are.

const CELL: float = 2.0

## What `find_near` found last. Read it, do not keep it.
var found: Array[Alien] = []

var _cells: Dictionary[Vector2i, Array] = {}


func clear() -> void:
	_cells.clear()
	found.clear()


## File an alien under the square that `at` is in, and take it out of the
## one it was in.
func file(alien: Alien, at: Vector3) -> void:
	var square: Vector2i = _square(at)
	if alien.filed and alien.square == square:
		return
	unfile(alien)
	if not _cells.has(square):
		_cells[square] = []
	_cells[square].append(alien)
	alien.square = square
	alien.filed = true


func unfile(alien: Alien) -> void:
	if alien.filed:
		_cells[alien.square].erase(alien)
		alien.filed = false


## The aliens filed within `reach` of a point on the floor, more or less
## (and a step further, `Alien.ASIDE_FURTHEST`: an alien may be out of
## somebody's way), into `found`.
func find_near(at: Vector3, reach: float) -> Array[Alien]:
	found.clear()
	var wide: float = reach + Alien.ASIDE_FURTHEST
	var low: Vector2i = _square(at - Vector3(wide, 0.0, wide))
	var high: Vector2i = _square(at + Vector3(wide, 0.0, wide))
	for column: int in range(low.x, high.x + 1):
		for row: int in range(low.y, high.y + 1):
			var here: Array = _cells.get(Vector2i(column, row), [])
			if not here.is_empty():
				found.append_array(here)
	return found


static func _square(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x / CELL), floori(at.z / CELL))
