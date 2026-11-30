@tool
class_name StudioWalk
extends RefCounted
## The walk from a studio's door to where each of its players stands
## (iteration 18, package E1): for Godot's editor, which draws each walk on
## the floor and paints each player's patch green where the walk gets there
## and red, with the reason, where it does not (`StudioScene`), and for
## `tools/level.sh check`.
##
## The room's floor inside its walls is cut into squares of `CELL` (bigger
## on a floor of more than `MOST_SQUARES`). What stands on it is in the way:
## each piece's footprint (`StudioFacts.Placed.body`) grown by the player's
## body, and the walls. One search from just inside the doorway finds every
## square the player can walk to, each square looked at once: it runs in the
## editor a third of a second after a piece moved, and must come back however
## silly the room. A player's spot is reached when a square within `THERE` of
## it is (a master worked from a sofa: a square beside the sofa); the walk
## there is drawn tight through its corners.
##
## Where it is not, the reason, the first that holds: the spot is past a
## wall; it is in another piece; there is no room to stand at it (what is in
## the way); nobody gets in by the door (what stands in the doorway); or it is
## boxed in, behind the first piece the straight line from it to the door
## goes through ("boxed in behind the sofa").

## How big a square is, and the most squares a floor is cut into (a room of
## 20 by 20 m, the most a room may be, at 10 cm).
const CELL: float = 0.1
const MOST_SQUARES: int = 40000
## How far what stands on the floor keeps the player's middle: the player's
## body, less half a square, so that the squares never shut a gap the body
## fits through (one up to a square narrower may read as open).
const BODY: float = Player.RADIUS - CELL / 2.0
## A square this near where a player stands is there.
const THERE: float = 0.25
## What is lower than this is walked over; what stands this high off the
## floor is walked under (the player's height).
const STEP_OVER: float = 0.15
const HEAD: float = Player.HEIGHT
## A walk is drawn tight through its corners, looking this many squares
## ahead at the most (the work stays bounded on any floor).
const LOOK_AHEAD: int = 40
## The steps from a square, straight ones first.
const STEP_X: PackedInt32Array = [1, -1, 0, 0, 1, -1, 1, -1]
const STEP_Y: PackedInt32Array = [0, 0, 1, -1, 1, 1, -1, -1]


## Where one player stands, and whether the walk from the door gets there.
class Reach:
	extends RefCounted
	## Its piece's name in the file, and what the piece is called (SYNTH 2, the
	## sofa).
	var name: String = ""
	## Where its player stands, in the studio's space.
	var spot: Vector3 = Vector3.INF
	var reached: bool = false
	## Why not ("boxed in behind the sofa").
	var why: String = ""
	## The walk from the door, its corners on the floor (reached only).
	var way: PackedVector3Array = PackedVector3Array()

	## What is said of its piece when it is not reached.
	func said() -> String:
		return "its player cannot get to it from the door: %s" % why


## Each player's reach, in the file's order: every instrument built and the
## book stand.
var reaches: Array[Reach] = []
## Where the walks start: just inside the doorway.
var door: Vector3 = Vector3.ZERO
## What stands in the doorway, when nothing gets in ("": the way in is free).
var in_the_door: String = ""
## How many squares the search went over, and how big a square was.
var looked: int = 0
var cell: float = CELL

## The floor searched, its squares across and along, which are free to stand
## on (1) and, for each, the square it was reached from (-1: not reached; a
## square of the doorway: itself).
var _bounds: Rect2 = Rect2()
var _across: int = 0
var _along: int = 0
var _free: PackedByteArray = PackedByteArray()
var _came: PackedInt32Array = PackedInt32Array()
## What stands in the way: each into its own space on the floor (x, z), how
## far it reaches either way there (a round one: its radius), whether it is
## round, its piece's name and what it is called.
var _into: Array[Transform2D] = []
var _halves: PackedVector2Array = PackedVector2Array()
var _round: PackedByteArray = PackedByteArray()
var _names: PackedStringArray = PackedStringArray()
var _called: PackedStringArray = PackedStringArray()


## The walks in a studio as its facts have it (after `finish`).
static func of(studio: StudioFacts) -> StudioWalk:
	var walk: StudioWalk = StudioWalk.new()
	walk._work_out(studio)
	return walk


## A number that changes when anything the walks (or the air round the
## instruments, `StudioAir`) depend on does: the room, and each piece's
## place, footprint, height, player and name. The editor works them out again
## only then (a piece moved), not on every change of the scene.
static func key_of(studio: StudioFacts) -> int:
	var box: StudioBox = studio.box
	var all: Array = [box.across, box.high, box.deep, box.middle]
	for piece: StudioFacts.Placed in studio.placed:
		# A master's player sits at its seat (where its piece says they stand
		# follows the facts before: `MasterPiece._stands`).
		var stands: Vector3 = piece.seat if piece.seated else piece.stands
		var said: Array = [piece.name, piece.kind, piece.title, piece.frame, piece.body]
		said.append_array([piece.round, piece.high, stands, piece.built, piece.dark])
		all.append_array(said)
	return hash(all)


## The reach of the piece of that name, or null.
func reach_of(called: String) -> Reach:
	for reach: Reach in reaches:
		if reach.name == called:
			return reach
	return null


## How many players the walk gets to.
func reached() -> int:
	var count: int = 0
	for reach: Reach in reaches:
		count += 1 if reach.reached else 0
	return count


# --- inside ---


func _work_out(studio: StudioFacts) -> void:
	_bounds = studio.floor_area()
	door = Vector3(0.0, 0.0, Studio.FRONT + BODY)
	_gather(studio)
	_mark()
	_flood()
	for piece: StudioFacts.Placed in studio.placed:
		if not piece.built:
			continue
		var spot: Vector3 = piece.out(piece.stands)
		if piece.kind == StudioFacts.MASTER and piece.seated:
			spot = piece.seat
		elif not piece.stands.is_finite():
			continue
		reaches.append(_reach(studio, piece, spot))


## What stands on the floor in the player's way.
func _gather(studio: StudioFacts) -> void:
	for piece: StudioFacts.Placed in studio.placed:
		if not piece.stands_there() or not piece.body.has_area() or piece.high < STEP_OVER:
			continue
		if not piece.body.is_finite() or not piece.frame.origin.is_finite():
			continue
		if piece.frame.origin.y >= HEAD:
			continue
		var middle: Vector2 = piece.body.get_center()
		var at: Transform3D = (
			piece.frame * Transform3D(Basis.IDENTITY, Vector3(middle.x, 0.0, middle.y))
		)
		var across: Vector2 = Vector2(at.basis.x.x, at.basis.x.z)
		var along: Vector2 = Vector2(at.basis.z.x, at.basis.z.z)
		if across.length() < 0.0001 or along.length() < 0.0001:
			continue
		var out: Transform2D = Transform2D(
			across.normalized(), along.normalized(), Vector2(at.origin.x, at.origin.z)
		)
		_into.append(out.affine_inverse())
		var half: Vector2 = (piece.body.size / 2.0).abs()
		_halves.append(Vector2(half.x, half.x) if piece.round else half)
		_round.append(1 if piece.round else 0)
		_names.append(piece.name)
		_called.append(_called_of(piece))


## What a piece is called in the reasons: its title (SYNTH 2), or its name
## (the sofa).
static func _called_of(piece: StudioFacts.Placed) -> String:
	if not piece.title.is_empty():
		return piece.title
	return "the %s" % piece.name


## Every square marked free (inside the walls, out of everything's way) or
## not, once.
func _mark() -> void:
	if not _bounds.has_area() or not _bounds.is_finite():
		return
	cell = maxf(CELL, sqrt(_bounds.get_area() / MOST_SQUARES))
	_across = ceili(_bounds.size.x / cell)
	_along = ceili(_bounds.size.y / cell)
	_free.resize(_across * _along)
	_free.fill(0)
	var inside: Rect2 = _bounds.grow(-BODY)
	if not inside.has_area():
		return
	var low: Vector2i = _square_at(inside.position)
	var high: Vector2i = _square_at(inside.end)
	for row: int in range(maxi(low.y, 0), mini(high.y + 1, _along)):
		for column: int in range(maxi(low.x, 0), mini(high.x + 1, _across)):
			if inside.has_point(_middle(row * _across + column)):
				_free[row * _across + column] = 1
	for index: int in _into.size():
		_mark_taken(index)


## The squares the piece `index` (grown by the body) stands over are taken.
func _mark_taken(index: int) -> void:
	var grown: Vector2 = _halves[index] + Vector2(BODY, BODY)
	var out: Transform2D = _into[index].affine_inverse()
	var reach: Rect2 = Rect2(out * -grown, Vector2.ZERO)
	for corner: Vector2 in [Vector2(grown.x, -grown.y), grown, Vector2(-grown.x, grown.y)]:
		reach = reach.expand(out * corner)
	if not reach.intersects(_bounds):
		return
	var low: Vector2i = _square_at(reach.position)
	var high: Vector2i = _square_at(reach.end)
	for row: int in range(maxi(low.y, 0), mini(high.y + 1, _along)):
		for column: int in range(maxi(low.x, 0), mini(high.x + 1, _across)):
			var square: int = row * _across + column
			if _free[square] == 1 and _inside(index, _middle(square), BODY):
				_free[square] = 0


## Whether a point of the floor is in the piece `index`, grown by `grow`.
func _inside(index: int, point: Vector2, grow: float) -> bool:
	var own: Vector2 = _into[index] * point
	var half: Vector2 = _halves[index]
	if _round[index] == 1:
		return own.length() < half.x + grow
	return absf(own.x) < half.x + grow and absf(own.y) < half.y + grow


## Every square the player can walk to from the doorway, each once.
func _flood() -> void:
	var squares: int = _across * _along
	_came.resize(squares)
	_came.fill(-1)
	if squares == 0:
		in_the_door = "the room"
		return
	# The row of squares just inside the doorway, as wide as the body goes
	# through it.
	var queue: PackedInt32Array = PackedInt32Array()
	var reach: float = Studio.DOOR_HALF - BODY
	var row: int = clampi(ceili((door.z - _bounds.position.y) / cell - 0.5), 0, _along - 1)
	var low: Vector2i = _square_at(Vector2(-reach, door.z))
	var high: Vector2i = _square_at(Vector2(reach, door.z))
	for column: int in range(maxi(low.x, 0), mini(high.x + 1, _across)):
		var square: int = row * _across + column
		if _free[square] == 1:
			_came[square] = square
			queue.append(square)
	if queue.is_empty():
		in_the_door = _in_the_door(row, maxi(low.x, 0), mini(high.x + 1, _across))
		return
	var head: int = 0
	while head < queue.size():
		var square: int = queue[head]
		head += 1
		var x: int = square % _across
		var y: int = square / _across
		for step: int in 8:
			var next_x: int = x + STEP_X[step]
			var next_y: int = y + STEP_Y[step]
			if next_x < 0 or next_y < 0 or next_x >= _across or next_y >= _along:
				continue
			var next: int = next_y * _across + next_x
			if _came[next] >= 0 or _free[next] == 0:
				continue
			# Across a corner only if neither side of it is in the way.
			if step >= 4 and (_free[y * _across + next_x] == 0 or _free[next_y * _across + x] == 0):
				continue
			_came[next] = square
			queue.append(next)
	looked = head


## What stands in the doorway's row of squares (the first piece over one of
## them), or the wall.
func _in_the_door(row: int, from: int, to: int) -> String:
	for column: int in range(from, to):
		var middle: Vector2 = _middle(row * _across + column)
		for index: int in _into.size():
			if _inside(index, middle, BODY):
				return _called[index]
	return "the wall"


## Whether the walk gets to `piece`'s player at `spot`, and why not.
func _reach(studio: StudioFacts, piece: StudioFacts.Placed, spot: Vector3) -> Reach:
	var reach: Reach = Reach.new()
	reach.name = piece.name
	reach.spot = spot
	var flat: Vector2 = Vector2(spot.x, spot.z)
	if not spot.is_finite():
		reach.why = "where its player stands is nowhere"
		return reach
	for side: int in StudioBox.WALLS:
		if studio.box.beyond(side, spot, 0.0):
			reach.why = "where its player stands is past the %s wall" % StudioBox.SIDES[side]
			return reach
	# A master is worked sitting on its sofa: the walk gets there beside it.
	var seat: int = -1
	for index: int in _into.size():
		if _names[index] == piece.name or not _inside(index, flat, 0.0):
			continue
		if piece.kind == StudioFacts.MASTER and piece.seated and seat < 0:
			seat = index
			continue
		reach.why = "where its player stands is in %s" % _called[index]
		return reach
	if _across == 0:
		reach.why = "the room has no floor"
		return reach
	var best: int = -1
	var room: bool = false
	var nearest: float = INF
	var around: Rect2 = Rect2(flat, Vector2.ZERO).grow(THERE)
	if seat >= 0:
		around = _reach_of(seat, BODY + THERE)
	var low: Vector2i = _square_at(around.position)
	var high: Vector2i = _square_at(around.end)
	for row: int in range(maxi(low.y, 0), mini(high.y + 1, _along)):
		for column: int in range(maxi(low.x, 0), mini(high.x + 1, _across)):
			var square: int = row * _across + column
			var middle: Vector2 = _middle(square)
			var near: bool = (
				_inside(seat, middle, BODY + THERE)
				if seat >= 0
				else middle.distance_to(flat) <= THERE
			)
			if not near or _free[square] == 0:
				continue
			room = true
			if _came[square] >= 0 and middle.distance_to(flat) < nearest:
				nearest = middle.distance_to(flat)
				best = square
	if best >= 0:
		reach.reached = true
		reach.way = _way_to(best)
		if seat < 0:
			reach.way.append(Vector3(spot.x, 0.0, spot.z))
	elif not room:
		reach.why = (
			"no room to stand where its player stands: %s is in the way"
			% _nearest(studio, piece, flat)
		)
	elif not in_the_door.is_empty():
		reach.why = "nobody gets in by the door: %s stands in the doorway" % in_the_door
	else:
		var behind: String = _first_between(piece, flat)
		reach.why = "boxed in behind %s" % behind if not behind.is_empty() else "boxed in"
	return reach


## The floor round the piece `index`, grown by `grow`.
func _reach_of(index: int, grow: float) -> Rect2:
	var grown: Vector2 = _halves[index] + Vector2(grow, grow)
	var out: Transform2D = _into[index].affine_inverse()
	var reach: Rect2 = Rect2(out * -grown, Vector2.ZERO)
	for corner: Vector2 in [Vector2(grown.x, -grown.y), grown, Vector2(-grown.x, grown.y)]:
		reach = reach.expand(out * corner)
	return reach


## What is nearest a spot of the floor: a piece (not `piece` itself), or a
## wall, by name.
func _nearest(studio: StudioFacts, piece: StudioFacts.Placed, flat: Vector2) -> String:
	var best: String = "the wall"
	var nearest: float = INF
	for side: int in StudioBox.WALLS:
		var away: float = absf(
			(
				(flat.y if side == StudioBox.FRONT or side == StudioBox.BACK else flat.x)
				- studio.box.face(side)
			)
		)
		if away < nearest:
			nearest = away
			best = "the %s wall" % StudioBox.SIDES[side]
	for index: int in _into.size():
		if _names[index] == piece.name:
			continue
		var own: Vector2 = _into[index] * flat
		var away: float = (
			maxf(own.length() - _halves[index].x, 0.0)
			if _round[index] == 1
			else (own.abs() - _halves[index]).max(Vector2.ZERO).length()
		)
		if away < nearest:
			nearest = away
			best = _called[index]
	return best


## The first piece (not `piece` itself) the straight line from a spot to the
## door goes through, grown by the body; "" if none.
func _first_between(piece: StudioFacts.Placed, flat: Vector2) -> String:
	var to: Vector2 = Vector2(door.x, door.z)
	var best: String = ""
	var soonest: float = INF
	for index: int in _into.size():
		if _names[index] == piece.name:
			continue
		var enters: float = _enters(index, flat, to)
		if enters < soonest:
			soonest = enters
			best = _called[index]
	return best


## How far along the line from `from` to `to` (0 to 1) it goes into the piece
## `index`, grown by the body; INF if it does not.
func _enters(index: int, from: Vector2, to: Vector2) -> float:
	var a: Vector2 = _into[index] * from
	var b: Vector2 = _into[index] * to
	var half: Vector2 = _halves[index] + Vector2(BODY, BODY)
	if _round[index] == 1:
		return _enters_disc(a, b, half.x)
	var enter: float = 0.0
	var leave: float = 1.0
	var way: Vector2 = b - a
	for axis: int in 2:
		if absf(way[axis]) < 0.000001:
			if absf(a[axis]) >= half[axis]:
				return INF
			continue
		var t1: float = (-half[axis] - a[axis]) / way[axis]
		var t2: float = (half[axis] - a[axis]) / way[axis]
		enter = maxf(enter, minf(t1, t2))
		leave = minf(leave, maxf(t1, t2))
		if enter >= leave:
			return INF
	return enter


## How far along the line from `a` to `b` (0 to 1) it goes into a disc of
## `radius` round the middle; INF if it does not.
static func _enters_disc(a: Vector2, b: Vector2, radius: float) -> float:
	var way: Vector2 = b - a
	var long: float = way.length_squared()
	if long < 0.000001:
		return 0.0 if a.length() < radius else INF
	# Where |a + t way| = radius first.
	var half_b: float = a.dot(way)
	var under: float = half_b * half_b - long * (a.length_squared() - radius * radius)
	if under < 0.0:
		return INF
	var t: float = (-half_b - sqrt(under)) / long
	if t > 1.0 or (-half_b + sqrt(under)) / long < 0.0:
		return INF
	return maxf(t, 0.0)


## The walk from the doorway to a square reached, drawn tight through its
## corners.
func _way_to(last: int) -> PackedVector3Array:
	var squares: PackedInt32Array = PackedInt32Array()
	var at: int = last
	# Never more steps back than there are squares.
	for _step: int in _came.size():
		squares.append(at)
		if _came[at] == at:
			break
		at = _came[at]
	squares.reverse()
	var way: PackedVector3Array = PackedVector3Array([_point(squares[0])])
	var from: int = 0
	while from < squares.size() - 1:
		var next: int = from + 1
		var most: int = mini(from + LOOK_AHEAD, squares.size() - 1)
		while next < most and _seen(squares[from], squares[next + 1]):
			next += 1
		way.append(_point(squares[next]))
		from = next
	return way


## Whether the straight line between two squares' middles goes only over
## squares reached.
func _seen(from: int, to: int) -> bool:
	var a: Vector2 = _middle(from)
	var b: Vector2 = _middle(to)
	var samples: int = ceili(a.distance_to(b) / (cell * 0.5))
	for sample: int in range(1, samples):
		var at: Vector2i = _square_at(a.lerp(b, float(sample) / samples))
		if at.x < 0 or at.y < 0 or at.x >= _across or at.y >= _along:
			return false
		if _came[at.y * _across + at.x] < 0:
			return false
	return true


func _square_at(point: Vector2) -> Vector2i:
	return Vector2i(((point - _bounds.position) / cell).floor())


func _middle(square: int) -> Vector2:
	return _bounds.position + Vector2(square % _across + 0.5, square / _across + 0.5) * cell


func _point(square: int) -> Vector3:
	var middle: Vector2 = _middle(square)
	return Vector3(middle.x, 0.0, middle.y)
