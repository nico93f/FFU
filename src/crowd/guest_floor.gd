class_name GuestFloor
extends RefCounted
## Where a crowd's guests may stand, as the room says it: the dance floor
## and the rest of the hall, what is not floor to stand on (walls, a stand,
## ramps), ways across that stay free, spots to keep clear, and how high the
## floor is where it is not flat. The `Crowd` asks it for spots
## (`spots`, `free_spot`) and for how far a guest may step aside (`elbow`).
##
## Everything is on the floor's x and z, in the crowd's space.

## Where they stand: the first `Crowd.FLOOR_HOLDS` on the dance floor, any
## more anywhere in the hall.
var floor_area: Rect2 = Rect2(-4.0, -4.0, 8.0, 8.0)
var hall: Rect2 = Rect2(-8.0, -8.0, 16.0, 16.0)
## What is not floor to stand on. No spot is nearer to any of it than
## `keep_off`, and nobody steps aside into it.
var keep_out: Array[Rect2] = []
var keep_off: float = 1.0
## Ways across the floor that stay free: each a line of points, with
## `aisle_width` either side of it.
var aisles: Array[PackedVector2Array] = []
var aisle_width: float = 1.1
## Spots to keep clear: x and z, with the radius in y.
var keep_clear: Array[Vector3] = []
## How high the floor is at a point: a function of x and z that returns the
## height. Not valid: flat, at 0. An alien that gets up somewhere raised
## (knocked onto a stand) walks home over it and drops off its edge.
var ground: Callable = Callable()


## How far a point of the floor is from the nearest of what is not floor.
func clearance(at: Vector2) -> float:
	var nearest: float = INF
	for area: Rect2 in keep_out:
		var off: Vector2 = Vector2(
			maxf(maxf(area.position.x - at.x, at.x - area.end.x), 0.0),
			maxf(maxf(area.position.y - at.y, at.y - area.end.y), 0.0)
		)
		nearest = minf(nearest, off.length())
	return nearest


## Whether a point of the floor is in one of the aisles.
func in_an_aisle(at: Vector2) -> bool:
	for way: PackedVector2Array in aisles:
		for index: int in way.size() - 1:
			var start: Vector2 = way[index]
			var along: Vector2 = way[index + 1] - start
			var part: float = clampf(
				(at - start).dot(along) / maxf(along.length_squared(), 0.0001), 0.0, 1.0
			)
			if at.distance_to(start + along * part) < aisle_width:
				return true
	return false


## How high the floor is under a point.
func height(at: Vector3) -> float:
	return ground.call(at.x, at.z) if ground.is_valid() else 0.0


## Whether a spot is one a guest may have: off what is not floor, out of the
## aisles and the spots to keep clear, and at least `gap` from the spot of
## any of `others`.
func fits(spot: Vector3, others: Array[Alien], gap: float) -> bool:
	var flat: Vector2 = Vector2(spot.x, spot.z)
	if clearance(flat) < keep_off or in_an_aisle(flat):
		return false
	for clear: Vector3 in keep_clear:
		if Vector2(spot.x - clear.x, spot.z - clear.z).length() < clear.y:
			return false
	for other: Alien in others:
		if other.home.distance_squared_to(spot) < gap * gap:
			return false
	return true


## A spot for each of `count` guests: the first `Crowd.FLOOR_HOLDS` on the
## dance floor, the rest in the hall.
func spots(count: int, rng: RandomNumberGenerator) -> Array[Vector3]:
	var found: Array[Vector3] = []
	var on_the_floor: int = mini(count, Crowd.FLOOR_HOLDS)
	_scatter(found, on_the_floor, floor_area, on_the_floor, rng)
	_scatter(found, count - on_the_floor, hall, count, rng)
	return found


## A free spot for a guest who comes in late, among `others`: on the dance
## floor, the nearest such to `near`; or in the hall if the floor has no
## room; or, failing everything, anywhere off what is not floor.
func free_spot(near: Vector3, others: Array[Alien], rng: RandomNumberGenerator) -> Vector3:
	for area: Rect2 in [floor_area, hall]:
		var best: Vector3 = Vector3.INF
		for attempt: int in 160:
			var spot: Vector3 = _somewhere(area, rng)
			if not fits(spot, others, Crowd.ELBOW_ROOM):
				continue
			if (
				best == Vector3.INF
				or spot.distance_squared_to(near) < best.distance_squared_to(near)
			):
				best = spot
		if best != Vector3.INF:
			return best
	for gap: float in [Crowd.ELBOW_ROOM * 0.7, Crowd.ELBOW_ROOM * 0.4, 0.0]:
		for attempt: int in 160:
			var spot: Vector3 = _somewhere(hall, rng)
			if fits(spot, others, gap):
				return spot
	return Vector3(floor_area.get_center().x, 0.0, floor_area.get_center().y)


## How far a guest on `home`, `radius` wide, may step from it without any of
## it going into what is not floor.
func elbow(home: Vector3, radius: float) -> float:
	var room: float = clearance(Vector2(home.x, home.z)) - radius - 0.05
	return clampf(room, 0.0, Alien.ASIDE_FURTHEST)


## Add `how_many` spots in `area` to `found`: anywhere in it that fits and is
## not on top of another. As far apart as `Crowd.ELBOW_ROOM`, or as `sharing`
## guests spread over the area would be if that is less, and closer
## together when there is no room left at that distance.
func _scatter(
	found: Array[Vector3], how_many: int, area: Rect2, sharing: int, rng: RandomNumberGenerator
) -> void:
	var gap: float = minf(Crowd.ELBOW_ROOM, sqrt(area.get_area() / maxf(sharing, 1.0)) * 0.75)
	var wanted: int = found.size() + how_many
	var none: Array[Alien] = []
	var tries: int = 0
	while found.size() < wanted:
		tries += 1
		if tries > Crowd.SPOT_TRIES:
			gap *= 0.9
			tries = 0
		var spot: Vector3 = _somewhere(area, rng)
		if not fits(spot, none, 0.0):
			continue
		var taken: bool = false
		for other: Vector3 in found:
			if other.distance_squared_to(spot) < gap * gap:
				taken = true
				break
		if taken:
			continue
		found.append(spot)
		tries = 0


func _somewhere(area: Rect2, rng: RandomNumberGenerator) -> Vector3:
	return Vector3(
		rng.randf_range(area.position.x, area.end.x),
		0.0,
		rng.randf_range(area.position.y, area.end.y)
	)
