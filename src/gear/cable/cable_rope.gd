class_name CableRope
extends RefCounted
## A cable as a rope (iteration 15, package E): `COUNT` points from the
## easy machine's jack to the plug, each moved by its own speed and gravity
## (Verlet), then held to its neighbours' distance, out of the room's
## furniture and over the floor (`CableRoom`), and out of the player's body,
## a few rounds a physics frame. Its two ends are held where the cable leaves
## a jack and a plug (`start`, `end`), and the point after each straight out
## of it, so that it leaves a jack as a cable does. On the floor it grips:
## what lies there stays where it was laid, and is dragged, not slid.
##
## It stretches. Its length is never less than `natural`; the plug carried
## further than that pulls more out of it, as far as `most`, and it is a
## little thinner for it (`thickness`). Carried back, it gives the slack back
## by itself, slowly. Past `most` it can give no more: `strain` says by how
## much the ends are too far apart, and the cable pulls (`GearCable`: out of
## the hands, back along the floor).
##
## It sleeps once it lies still, its ends with it: nothing is worked out
## until an end moves, the player comes near it, or it is woken.

## How many points: the shader draws a curve through as many (`cable.gdshader`).
const COUNT: int = 40
## Rounds of the distances (and of the room, every other one) a frame.
const ROUNDS: int = 8
## What the air takes of a point's speed a frame, and the floor's grip: how
## much of its speed across the floor a point lying on it keeps.
const DAMP: float = 0.92
const GRIP: float = 0.35
## The straight piece out of a jack or a plug before the cable bends.
const STUB: float = 0.09
## The player's body, as far as a cable goes: from this high over their feet
## (lower, it passes under their feet: they tread on it), as wide as theirs.
const KNEE: float = 0.28
## Asleep after lying this still (metres a frame) for this many frames; woken
## by an end moving more than `WAKE`.
const STILL: float = 0.001
const STILL_FRAMES: int = 24
const WAKE: float = 0.002
## Slack is given back this fast (metres a second), down to `natural` or to
## a little more than the cable needs to lie as it lies (`SLACK`).
const GIVE_BACK: float = 0.8
const SLACK: float = 1.06

var points: PackedVector3Array = PackedVector3Array()
var before: PackedVector3Array = PackedVector3Array()
## Its length now, the length it has unstretched, and the most it stretches.
var length: float = 8.0
var natural: float = 8.0
var most: float = 16.0
## How thick it is unstretched (its radius).
var radius: float = 0.02
## Where its ends are held, and the way it leaves each (outwards).
var start: Vector3 = Vector3.ZERO
var start_out: Vector3 = Vector3.FORWARD
var end: Vector3 = Vector3.ZERO
var end_out: Vector3 = Vector3.BACK
## By how much its ends are further apart than it can stretch (0: not).
var strain: float = 0.0
var asleep: bool = false
## The box round it as it was last moved.
var box: AABB = AABB()
## The player's feet, for their body (`Vector3.INF`: no player).
var body_at: Vector3 = Vector3.INF
var body_radius: float = 0.32
var body_height: float = 1.5

var _still: int = 0
var _start_was: Vector3 = Vector3.INF
var _end_was: Vector3 = Vector3.INF
var _body_was: Vector3 = Vector3.INF


## Lay it out from `start` to `end` along a path of points (in order), its
## length spread evenly along it: as it is first put down.
func lay(path: PackedVector3Array, along: float) -> void:
	natural = along
	length = along
	points.resize(COUNT)
	var total: float = 0.0
	for index: int in range(1, path.size()):
		total += path[index].distance_to(path[index - 1])
	var walked: float = 0.0
	var leg: int = 1
	for index: int in COUNT:
		var wanted: float = total * index / (COUNT - 1)
		while leg < path.size() - 1 and walked + path[leg].distance_to(path[leg - 1]) < wanted:
			walked += path[leg].distance_to(path[leg - 1])
			leg += 1
		var span: float = path[leg].distance_to(path[leg - 1])
		var share: float = clampf((wanted - walked) / span, 0.0, 1.0) if span > 0.0 else 0.0
		points[index] = path[leg - 1].lerp(path[leg], share)
	before = points.duplicate()
	box = bounds()
	asleep = false
	_still = 0


## How thick it is now: thinner as it stretches.
func thickness() -> float:
	return radius * sqrt(natural / maxf(length, natural))


## Wake it: something will move it.
func wake() -> void:
	asleep = false
	_still = 0


## Move on by one physics frame of `delta` seconds, its ends where they are
## now, in `room`.
func step(delta: float, room: CableRoom) -> void:
	if _start_was.distance_to(start) > WAKE or _end_was.distance_to(end) > WAKE or _near_body():
		wake()
	if asleep:
		return
	_start_was = start
	_end_was = end
	# Everything on local arrays: GDScript is several times faster on them
	# than on a member's.
	var pts: PackedVector3Array = points
	var old: PackedVector3Array = before
	var fall: Vector3 = Vector3(0.0, -9.8 * delta * delta, 0.0)
	var thick: float = thickness()
	var lying: float = room.floor_y + thick + 0.004
	for index: int in range(2, COUNT - 2):
		var at: Vector3 = pts[index]
		var speed: Vector3 = (at - old[index]) * DAMP
		if at.y <= lying:
			speed.x *= GRIP
			speed.z *= GRIP
		old[index] = at
		pts[index] = at + speed + fall
	var seg: float = length / (COUNT - 1)
	var stub: float = minf(STUB, seg)
	pts[0] = start
	pts[1] = start + start_out * stub
	pts[COUNT - 1] = end
	pts[COUNT - 2] = end + end_out * stub
	for index: int in [0, 1, COUNT - 2, COUNT - 1]:
		old[index] = pts[index]
	for round: int in ROUNDS:
		pts = _keep_lengths(pts, seg)
		if round % 2 == 1:
			pts = _keep_out(pts, room, thick)
	points = pts
	before = old
	_stretch(delta, seg)
	_settle()


## The points as they are, for the shader: and a direction square to the
## cable at each, carried along it so that the cable does not twist.
func sides() -> PackedVector3Array:
	var found: PackedVector3Array = PackedVector3Array()
	found.resize(COUNT)
	var ahead: Vector3 = (points[1] - points[0]).normalized()
	var side: Vector3 = ahead.cross(Vector3.UP)
	if side.length() < 0.1:
		side = ahead.cross(Vector3.RIGHT)
	side = side.normalized()
	for index: int in COUNT:
		var next: int = mini(index + 1, COUNT - 1)
		var last: int = maxi(index - 1, 0)
		var along: Vector3 = points[next] - points[last]
		if along.length() > 0.00001:
			along = along.normalized()
			side = (side - along * side.dot(along))
			if side.length() < 0.001:
				side = along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT)
			side = side.normalized()
		found[index] = side
	return found


## The box round it, for drawing.
func bounds() -> AABB:
	var box: AABB = AABB(points[0], Vector3.ZERO)
	for at: Vector3 in points:
		box = box.expand(at)
	return box.grow(radius * 2.0)


## How long it is along its points right now.
func along() -> float:
	var pts: PackedVector3Array = points
	var total: float = 0.0
	for index: int in range(1, COUNT):
		total += pts[index].distance_to(pts[index - 1])
	return total


# --- inside ---


## Each point its neighbour's distance away: the ends and the stubs stay
## (points 0, 1 and the last two). One round.
static func _keep_lengths(pts: PackedVector3Array, seg: float) -> PackedVector3Array:
	# Out of the start's stub: only the free point moves.
	var a: Vector3 = pts[1]
	var b: Vector3 = pts[2]
	var gap: Vector3 = b - a
	var apart: float = gap.length()
	if apart > 0.000001:
		pts[2] = b - gap * ((apart - seg) / apart)
	for index: int in range(2, COUNT - 3):
		a = pts[index]
		b = pts[index + 1]
		gap = b - a
		apart = gap.length()
		if apart > 0.000001:
			var half: Vector3 = gap * (0.5 * (apart - seg) / apart)
			pts[index] = a + half
			pts[index + 1] = b - half
	# Into the end's stub.
	a = pts[COUNT - 3]
	b = pts[COUNT - 2]
	gap = b - a
	apart = gap.length()
	if apart > 0.000001:
		pts[COUNT - 3] = a + gap * ((apart - seg) / apart)
	return pts


## Out of the room's furniture, over its floor, and out of the player. The
## room is asked only where it has a piece.
func _keep_out(pts: PackedVector3Array, room: CableRoom, thick: float) -> PackedVector3Array:
	var body: bool = body_at.is_finite()
	var reach: float = body_radius + thick
	var lowest: float = room.floor_y + thick
	var grid: Dictionary[Vector2i, PackedInt32Array] = room.grid
	var cell: float = CableRoom.CELL
	for index: int in range(2, COUNT - 2):
		var at: Vector3 = pts[index]
		if at.y < lowest:
			at.y = lowest
		if grid.has(Vector2i(floori(at.x / cell), floori(at.z / cell))):
			at = room.push_out(at, thick)
		if body and at.y > body_at.y + KNEE and at.y < body_at.y + body_height:
			var across: Vector2 = Vector2(at.x - body_at.x, at.z - body_at.z)
			if across.length() < reach:
				var away: Vector2 = (
					across.normalized() if across.length() > 0.0001 else Vector2(0, 1)
				)
				at.x = body_at.x + away.x * reach
				at.z = body_at.z + away.y * reach
		pts[index] = at
	return pts


## Pulled further than it is long: more of it comes out, to `most`. Slack:
## some goes back. And how far past `most` its ends are.
func _stretch(delta: float, seg: float) -> void:
	var now: float = along()
	var taut: float = now - length
	if taut > seg * 0.5:
		length = minf(most, now)
	elif length > natural:
		var needed: float = maxf(natural, now * SLACK)
		if needed < length:
			length = maxf(needed, length - GIVE_BACK * delta)
	strain = maxf(0.0, start.distance_to(end) - most * 0.98)


## Asleep once nothing has moved for a while; and the box round it.
func _settle() -> void:
	var pts: PackedVector3Array = points
	var old: PackedVector3Array = before
	var moved: float = 0.0
	var round_it: AABB = AABB(pts[0], Vector3.ZERO)
	for index: int in COUNT:
		var at: Vector3 = pts[index]
		moved = maxf(moved, at.distance_squared_to(old[index]))
		round_it = round_it.expand(at)
	box = round_it.grow(radius * 2.0)
	if moved < STILL * STILL and strain <= 0.0:
		_still += 1
		if _still >= STILL_FRAMES:
			asleep = true
	else:
		_still = 0


## Whether the player's body moved since the last frame and is near enough
## to push it.
func _near_body() -> bool:
	if not body_at.is_finite():
		return false
	var moved: bool = not _body_was.is_finite() or _body_was.distance_to(body_at) > WAKE
	_body_was = body_at
	if not moved:
		return false
	var low: Vector3 = body_at + Vector3(-body_radius, KNEE, -body_radius)
	var size: Vector3 = Vector3(body_radius * 2.0, body_height - KNEE, body_radius * 2.0)
	var room: AABB = AABB(low, size).grow(0.1)
	if not box.intersects(room):
		return false
	for at: Vector3 in points:
		if room.has_point(at):
			return true
	return false
