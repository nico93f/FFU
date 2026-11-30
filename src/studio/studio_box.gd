@tool
class_name StudioBox
extends RefCounted
## The room a studio stands in, as measures (iteration 18, package D): how
## wide it is across, how high, how deep, and where its middle is along the
## hall's wall. Everything is in the studio's own space: the middle of the
## entrance's doorway on the hall's inner face is the origin, +Z into the
## room. The doorway never moves; the room slides sideways round it
## (`middle`), so the door can be anywhere along the front.
##
## The room's front is its -Z face, in the hall's wall (the party's wall,
## `PartyRoom.WALL` thick, its inner face at `Studio.FRONT`, lined with wood
## on the studio's side: `LINING`); its other walls are `Studio.SHELL` thick.
## Its sides, by number: the front, the left (-X), the right (+X), the back
## and the ceiling (`SIDES`). A `Hole` is a doorway or a window in a wall.
##
## Today's room (12 by 3.4 by 10.4 m, its middle on the door) is a new
## one, what a `studio_room` piece starts as.

## The sides of the room, by number, and their names.
const FRONT: int = 0
const LEFT: int = 1
const RIGHT: int = 2
const BACK: int = 3
const CEILING: int = 4
const SIDES: PackedStringArray = ["front", "left", "right", "back", "ceiling"]
## The walls a window can be in (not the ceiling).
const WALLS: PackedInt32Array = [FRONT, LEFT, RIGHT, BACK]
## Today's room inside (across, high, deep), and the least and the most a
## room may be.
const TODAY: Vector3 = Vector3(12.0, 3.4, 10.4)
const LEAST: Vector3 = Vector3(3.0, 2.6, 3.0)
const MOST: Vector3 = Vector3(20.0, 6.0, 20.0)
## The wood lining the front on the studio's side: its face is the front's
## face in the room (what a piece against the front stands on).
const LINING: float = 0.03
## How far the doorway keeps from a corner of the front (its frame and a
## little): the room slides no further than that.
const DOOR_CORNER: float = 0.15

## Across (x), high (y) and deep (z), inside the walls.
var across: float = TODAY.x
var high: float = TODAY.y
var deep: float = TODAY.z
## Where the room's middle is across (x): 0, the door in the middle.
var middle: float = 0.0


## A hole in a wall: a doorway or a window. `side` is the wall it is in;
## `from` and `to` how far along the wall (x for the front and back, z for
## the left and right, in the studio's space), `sill` and `top` how high.
class Hole:
	extends RefCounted
	## The window piece's name ("": the doorway).
	var name: String = ""
	var side: int = FRONT
	var from: float = 0.0
	var to: float = 0.0
	var sill: float = 0.0
	var top: float = 0.0

	## Its span along the wall and up it, as a rectangle (along, height).
	func rect() -> Rect2:
		return Rect2(from, sill, to - from, top - sill)

	## Its middle along the wall.
	func along() -> float:
		return (from + to) / 2.0


## A room of that size (inside: across, high, deep) with its middle there
## (x), each kept to what a room may be (`LEAST`, `MOST`; the doorway inside
## the front).
static func of(size: Vector3, at_x: float) -> StudioBox:
	var box: StudioBox = StudioBox.new()
	var kept: Vector3 = size.clamp(LEAST, MOST)
	# (NaN, from a size scaled through nothing, is today's.)
	box.across = kept.x if is_finite(kept.x) else TODAY.x
	box.high = kept.y if is_finite(kept.y) else TODAY.y
	box.deep = kept.z if is_finite(kept.z) else TODAY.z
	var slide: float = box.slide_most()
	box.middle = clampf(at_x, -slide, slide) if is_finite(at_x) else 0.0
	return box


## How far the room's middle may be from the door, either way, with the
## doorway still inside its front.
func slide_most() -> float:
	return maxf(across / 2.0 - Studio.DOOR_HALF - DOOR_CORNER, 0.0)


## The inner faces' places: the left wall's and the right's (x), the back's
## (z). The front's is `Studio.FRONT` (and its lining's face `face(FRONT)`).
func left() -> float:
	return middle - across / 2.0


func right() -> float:
	return middle + across / 2.0


func back() -> float:
	return Studio.FRONT + deep


## The floor inside the walls (x and z).
func floor_area() -> Rect2:
	return Rect2(left(), Studio.FRONT, across, deep)


## The room's air inside its walls, from the floor to the ceiling.
func air() -> AABB:
	return AABB(Vector3(left(), 0.0, Studio.FRONT), Vector3(across, high, deep))


## The front in the hall's wall, as `Studio.FRONT_WALL` is today's: from its
## left end to its right (x, the side walls' thickness included) and from
## the floor to the top of the roof (y).
func front_wall() -> Rect2:
	return Rect2(left() - Studio.SHELL, 0.0, across + Studio.SHELL * 2.0, high + Studio.SHELL)


## The doorway, a hole in the front: always in the middle of the studio's
## space (the hall's door into it).
func doorway() -> Hole:
	var door: Hole = Hole.new()
	door.side = FRONT
	door.from = -Studio.DOOR_HALF
	door.to = Studio.DOOR_HALF
	door.sill = 0.0
	door.top = Studio.DOOR_TOP
	return door


## How thick a wall is (the front is the party's), and where its middle is
## (x for the left and right, z for the front and back).
func thick(side: int) -> float:
	return PartyRoom.WALL if side == FRONT else Studio.SHELL


func plane(side: int) -> float:
	match side:
		FRONT:
			return Studio.WALL_MIDDLE
		LEFT:
			return left() - Studio.SHELL / 2.0
		RIGHT:
			return right() + Studio.SHELL / 2.0
		BACK:
			return back() + Studio.SHELL / 2.0
	return high + Studio.SHELL / 2.0


## A wall's face in the room, where a piece against it stands (x for the
## left and right, z for the front and back; y for the ceiling).
func face(side: int) -> float:
	match side:
		FRONT:
			return Studio.FRONT + LINING
		LEFT:
			return left()
		RIGHT:
			return right()
		BACK:
			return back()
	return high


## How far along a wall a point is (x for the front and back, z for the
## left and right), and the wall's inside from end to end along it.
static func along(side: int, point: Vector3) -> float:
	return point.x if side == FRONT or side == BACK else point.z


func span(side: int) -> Vector2:
	if side == FRONT or side == BACK:
		return Vector2(left(), right())
	return Vector2(Studio.FRONT, back())


## The turn (degrees) of a piece that stands against that wall facing into
## the room: its +Z into the room.
static func facing(side: int) -> float:
	match side:
		LEFT:
			return 90.0
		RIGHT:
			return -90.0
		BACK:
			return 180.0
	return 0.0


## The place and turn of a piece flush against that wall, at `along` along
## it, on the floor (y kept).
func on_wall(side: int, at_along: float, y: float = 0.0) -> Transform3D:
	var spot: Vector3 = Vector3.ZERO
	if side == FRONT or side == BACK:
		spot = Vector3(at_along, y, face(side))
	else:
		spot = Vector3(face(side), y, at_along)
	return Transform3D(Level.turned(facing(side)), spot)


## The wall whose face a point of the floor is nearest, if it is within
## `within` of it (inside or out) and along the wall's length; -1 if none.
func wall_near(point: Vector3, within: float) -> int:
	var best: int = -1
	var nearest: float = within
	for side: int in WALLS:
		var reach: Vector2 = span(side)
		var at: float = along(side, point)
		if at < reach.x - within or at > reach.y + within:
			continue
		var off: float = absf(_across_wall(side, point) - face(side))
		if off <= nearest:
			nearest = off
			best = side
	return best


## Whether a point (the studio's space) is past a side's inner face, more
## than `by` beyond it (a negative `by`: that near to it on the room's side).
func beyond(side: int, point: Vector3, by: float) -> bool:
	match side:
		FRONT:
			return point.z < Studio.FRONT - by
		LEFT:
			return point.x < left() - by
		RIGHT:
			return point.x > right() + by
		BACK:
			return point.z > back() + by
	return point.y > high + by


## Whether any of a box (the studio's space) reaches past a side's inner
## face by more than `by`.
func reaches_past(side: int, reach: AABB, by: float) -> bool:
	match side:
		FRONT:
			return reach.position.z < Studio.FRONT - by
		LEFT:
			return reach.position.x < left() - by
		RIGHT:
			return reach.end.x > right() + by
		BACK:
			return reach.end.z > back() + by
	return reach.end.y > high + by


## A point's place across a wall (x for the left and right, z for the
## front and back).
static func _across_wall(side: int, point: Vector3) -> float:
	return point.z if side == FRONT or side == BACK else point.x
