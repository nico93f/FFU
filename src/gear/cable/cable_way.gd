@tool
class_name CableWay
extends RefCounted
## The way a cable lies along a studio's floor (iteration 18, package B),
## from below an easy machine's sign to below the jack it is plugged into,
## round whatever stands on the floor between: the game lays a cable through
## the corners it finds (`GearCable.relay`), and Godot's editor draws them
## on a studio's floor while it is drawn (`StudioScene`).
##
## What stands on the floor is given as boxes turned about the vertical and
## upright discs, grown by the cable's own thickness (`add_box`, `add_disc`):
## in the game, the furniture the cables already lie round (`CableRoom`,
## `from_room`); in the editor, the pieces' footprints (`StudioFacts`). The
## floor searched is `bounds` (the room inside its walls).
##
## The straight line is tried first, exactly: a way that is clear stays
## straight, so a cable that lay straight before lies as it did. Otherwise
## the floor is cut into squares of `CELL` (bigger on a floor bigger than
## `MOST_SQUARES` of them), what is in the way is marked once, the shortest
## way is searched over the squares (each looked at once: it runs in the
## editor a third of a second after every change, and must come back
## whatever is drawn), and drawn tight again through its corners.

## How big a square of the search is, and the most squares a floor has.
const CELL: float = 0.1
const MOST_SQUARES: int = 40000
## How far from where a cable starts or ends the search looks for free floor
## when that point is in something (a jack over its instrument's own foot).
const LOOK_ROUND: int = 6
## The steps from a square, straight ones first.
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

## The floor searched (x and z).
var bounds: Rect2 = Rect2()
## How far a way that has to go round things keeps off them, more than what
## it is given (a cable lies on the floor with its slack in waves from side
## to side, `GearCable.WAVE`: a way drawn tight past a corner would put them
## into it). A straight way that is clear is never pushed off by it.
var keep_off: float = 0.0
## How many squares the last search looked at (for the tests' bounds).
var looked: int = 0

## Each box: into its own space on the floor (x, z), and how far it reaches
## either way there; each disc: its middle (x, z) and its radius.
var _into: Array[Transform2D] = []
var _halves: PackedVector2Array = PackedVector2Array()
var _discs: PackedVector3Array = PackedVector3Array()
## The squares: how many across and along, how big, and which are taken.
var _cell: float = CELL
var _across: int = 0
var _along: int = 0
var _taken: PackedByteArray = PackedByteArray()
var _marked: bool = false


## A way over the floor `bounds` (x and z).
func _init(floor_area: Rect2 = Rect2()) -> void:
	bounds = floor_area


## Something standing on the floor: a box in `frame` (its own x and z on the
## floor; only how it is turned about the vertical counts), reaching `half`
## either way along them, grown by `grow`.
func add_box(frame: Transform3D, half: Vector2, grow: float = 0.0) -> void:
	var across: Vector3 = frame.basis.x
	var along: Vector3 = frame.basis.z
	var flat_x: Vector2 = Vector2(across.x, across.z)
	var flat_z: Vector2 = Vector2(along.x, along.z)
	if flat_x.length() < 0.0001 or flat_z.length() < 0.0001:
		return
	var out: Transform2D = Transform2D(
		flat_x.normalized(), flat_z.normalized(), Vector2(frame.origin.x, frame.origin.z)
	)
	_into.append(out.affine_inverse())
	_halves.append(Vector2(half.x * flat_x.length() + grow, half.y * flat_z.length() + grow).abs())
	_marked = false


## Something round standing on the floor: its middle and its radius, grown.
func add_disc(middle: Vector3, radius: float, grow: float = 0.0) -> void:
	_discs.append(Vector3(middle.x, middle.z, absf(radius) + grow))
	_marked = false


## How many things stand in the way.
func pieces() -> int:
	return _into.size() + _discs.size()


## What the cables lie round in the game, as such a floor: every piece of
## `room` that stands on the floor (its foot lower than `rise` over it), in
## the space `own` takes the world into (the studio's), grown by `grow`.
static func from_room(
	room: CableRoom, own: Transform3D, floor_area: Rect2, grow: float, rise: float = 0.06
) -> CableWay:
	var way: CableWay = CableWay.new(floor_area)
	for piece: Array in room.on_the_floor(rise):
		var place: Transform3D = own * (piece[0] as Transform3D)
		var half: Vector3 = piece[1]
		if piece[2]:
			way.add_disc(place.origin, half.x, grow)
		elif absf(place.basis.y.normalized().dot(Vector3.UP)) > 0.99:
			way.add_box(place, Vector2(half.x, half.z), grow)
		else:
			# Tipped over: the box round it, square to the floor.
			var round_it: AABB = place * AABB(-half, half * 2.0)
			var middle: Vector3 = round_it.get_center()
			way.add_box(
				Transform3D(Basis.IDENTITY, middle),
				Vector2(round_it.size.x, round_it.size.z) / 2.0,
				grow
			)
	return way


## Whether the straight line from `from` to `to` is clear (what either end
## is in does not count: a jack stands over its own instrument's foot).
func clear(from: Vector3, to: Vector3) -> bool:
	return _clear(Vector2(from.x, from.z), Vector2(to.x, to.z))


## The way from `from` to `to` along the floor (at `from`'s height): its
## corners, both ends among them; the two ends alone if the straight line is
## clear; nothing if there is no way.
func between(from: Vector3, to: Vector3) -> PackedVector3Array:
	var start: Vector2 = Vector2(from.x, from.z)
	var goal: Vector2 = Vector2(to.x, to.z)
	looked = 0
	if _clear(start, goal):
		return PackedVector3Array([from, to])
	_mark()
	if _across == 0:
		return PackedVector3Array()
	var first: int = _free_near(start)
	var last: int = _free_near(goal)
	if first < 0 or last < 0:
		return PackedVector3Array()
	var squares: PackedInt32Array = _search(first, last)
	if squares.is_empty():
		return PackedVector3Array()
	# Drawn tight: from each corner, as far along as can be seen.
	var points: PackedVector2Array = PackedVector2Array([start])
	for square: int in squares:
		points.append(_middle(square))
	points.append(goal)
	var corners: PackedVector2Array = PackedVector2Array([start])
	var at: int = 0
	while at < points.size() - 1:
		var next: int = at + 1
		for further: int in range(points.size() - 1, at + 1, -1):
			if _clear(points[at], points[further], keep_off):
				next = further
				break
		corners.append(points[next])
		at = next
	var way: PackedVector3Array = PackedVector3Array()
	for corner: Vector2 in corners:
		way.append(Vector3(corner.x, from.y, corner.y))
	way[0] = from
	way[way.size() - 1] = Vector3(to.x, from.y, to.z)
	return way


## How long a way is, in metres.
static func length(way: PackedVector3Array) -> float:
	var long: float = 0.0
	for index: int in range(1, way.size()):
		long += way[index].distance_to(way[index - 1])
	return long


# --- inside ---


## Whether a straight line on the floor meets nothing (but what its ends
## are in), keeping `off` more off everything (but off what an end is
## already that near).
func _clear(from: Vector2, to: Vector2, off: float = 0.0) -> bool:
	var more: Vector2 = Vector2(off, off)
	for index: int in _into.size():
		var a: Vector2 = _into[index] * from
		var b: Vector2 = _into[index] * to
		var tight: Vector2 = _halves[index]
		if _in_box(a, tight) or _in_box(b, tight):
			continue
		var half: Vector2 = tight + more
		if _in_box(a, half) or _in_box(b, half):
			half = tight
		if _crosses_box(a, b, half):
			return false
	for disc: Vector3 in _discs:
		var middle: Vector2 = Vector2(disc.x, disc.y)
		var radius: float = disc.z
		if from.distance_to(middle) < radius or to.distance_to(middle) < radius:
			continue
		if from.distance_to(middle) >= radius + off and to.distance_to(middle) >= radius + off:
			radius += off
		if _distance_to_line(middle, from, to) < radius:
			return false
	return true


static func _in_box(point: Vector2, half: Vector2) -> bool:
	return absf(point.x) < half.x and absf(point.y) < half.y


## Whether the line from `a` to `b` (in a box's own space) goes into it: the
## line cut to the box's sides, one axis at a time.
static func _crosses_box(a: Vector2, b: Vector2, half: Vector2) -> bool:
	var enter: float = 0.0
	var leave: float = 1.0
	var way: Vector2 = b - a
	for axis: int in 2:
		var low: float = -half[axis]
		var high: float = half[axis]
		if absf(way[axis]) < 0.000001:
			if a[axis] <= low or a[axis] >= high:
				return false
			continue
		var t1: float = (low - a[axis]) / way[axis]
		var t2: float = (high - a[axis]) / way[axis]
		enter = maxf(enter, minf(t1, t2))
		leave = minf(leave, maxf(t1, t2))
		if enter >= leave:
			return false
	return true


static func _distance_to_line(point: Vector2, from: Vector2, to: Vector2) -> float:
	var along: Vector2 = to - from
	var long: float = along.length_squared()
	if long < 0.000001:
		return point.distance_to(from)
	var share: float = clampf((point - from).dot(along) / long, 0.0, 1.0)
	return point.distance_to(from + along * share)


## Every square marked free or taken, once.
func _mark() -> void:
	if _marked:
		return
	_marked = true
	_across = 0
	_along = 0
	if not bounds.has_area() or not bounds.is_finite():
		return
	_cell = maxf(CELL, sqrt(bounds.get_area() / MOST_SQUARES))
	_across = ceili(bounds.size.x / _cell)
	_along = ceili(bounds.size.y / _cell)
	_taken.resize(_across * _along)
	_taken.fill(0)
	for index: int in _into.size():
		var out: Transform2D = _into[index].affine_inverse()
		var half: Vector2 = _halves[index] + Vector2(keep_off, keep_off)
		var reach: Rect2 = Rect2(out * -half, Vector2.ZERO)
		for corner: Vector2 in [Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)]:
			reach = reach.expand(out * corner)
		_mark_in(reach, func(point: Vector2) -> bool: return _in_box(_into[index] * point, half))
	for disc: Vector3 in _discs:
		var middle: Vector2 = Vector2(disc.x, disc.y)
		var radius: float = disc.z + keep_off
		var reach: Rect2 = Rect2(middle - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
		_mark_in(reach, func(point: Vector2) -> bool: return point.distance_to(middle) < radius)


## The squares of `reach` whose middle `inside` says is in something are
## taken.
func _mark_in(reach: Rect2, inside: Callable) -> void:
	var low: Vector2i = _square_of(reach.position).clamp(
		Vector2i.ZERO, Vector2i(_across - 1, _along - 1)
	)
	var high: Vector2i = _square_of(reach.end).clamp(
		Vector2i.ZERO, Vector2i(_across - 1, _along - 1)
	)
	if not reach.intersects(bounds.grow(_cell)):
		return
	for row: int in range(low.y, high.y + 1):
		for column: int in range(low.x, high.x + 1):
			var square: int = row * _across + column
			if _taken[square] == 0 and inside.call(_middle(square)):
				_taken[square] = 1


func _square_of(point: Vector2) -> Vector2i:
	return Vector2i(((point - bounds.position) / _cell).floor())


func _middle(square: int) -> Vector2:
	var at: Vector2i = Vector2i(square % _across, square / _across)
	return bounds.position + (Vector2(at) + Vector2(0.5, 0.5)) * _cell


func _inside(at: Vector2i) -> bool:
	return at.x >= 0 and at.y >= 0 and at.x < _across and at.y < _along


## The free square nearest a point, looked for in rings round it, or -1.
func _free_near(point: Vector2) -> int:
	var at: Vector2i = _square_of(point)
	for ring: int in LOOK_ROUND + 1:
		var best: int = -1
		var nearest: float = INF
		for row: int in range(at.y - ring, at.y + ring + 1):
			for column: int in range(at.x - ring, at.x + ring + 1):
				if maxi(absi(row - at.y), absi(column - at.x)) != ring:
					continue
				if not _inside(Vector2i(column, row)):
					continue
				var square: int = row * _across + column
				if _taken[square] == 0 and _middle(square).distance_to(point) < nearest:
					nearest = _middle(square).distance_to(point)
					best = square
		if best >= 0:
			return best
	return -1


## The shortest way over free squares from `first` to `last` (both among
## them), or nothing: each square is taken off the heap once at the most.
func _search(first: int, last: int) -> PackedInt32Array:
	var squares: int = _across * _along
	var spent: PackedFloat32Array = PackedFloat32Array()
	spent.resize(squares)
	spent.fill(INF)
	var came: PackedInt32Array = PackedInt32Array()
	came.resize(squares)
	came.fill(-1)
	var done: PackedByteArray = PackedByteArray()
	done.resize(squares)
	var heap: CableHeap = CableHeap.new()
	var goal: Vector2 = _middle(last)
	spent[first] = 0.0
	came[first] = first
	heap.push(first, _middle(first).distance_to(goal))
	var found: bool = false
	while not heap.is_empty():
		var square: int = heap.pop()
		if done[square] == 1:
			continue
		done[square] = 1
		looked += 1
		if square == last:
			found = true
			break
		var here: Vector2i = Vector2i(square % _across, square / _across)
		for step: Vector2i in STEPS:
			var next: Vector2i = here + step
			if not _inside(next):
				continue
			var index: int = next.y * _across + next.x
			if done[index] == 1 or _taken[index] == 1:
				continue
			# Across a corner only if neither side of it is taken.
			if step.x != 0 and step.y != 0:
				if _taken[here.y * _across + next.x] == 1 or _taken[next.y * _across + here.x] == 1:
					continue
			var cost: float = spent[square] + (1.4142 if step.x != 0 and step.y != 0 else 1.0)
			if cost < spent[index]:
				spent[index] = cost
				came[index] = square
				heap.push(index, cost * _cell + _middle(index).distance_to(goal))
	if not found:
		return PackedInt32Array()
	var way: PackedInt32Array = PackedInt32Array()
	var at: int = last
	for _square: int in squares:
		way.append(at)
		if at == first:
			way.reverse()
			return way
		at = came[at]
	return PackedInt32Array()
