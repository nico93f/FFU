class_name GuestFloor
extends RefCounted
## Where a crowd's guests may stand, as the room says it: the dance floor
## and the rest of the hall, what is not floor to stand on (walls, a stand,
## ramps), ways across that stay free, spots to keep clear, and how high the
## floor is where it is not flat. The `Crowd` asks it for spots
## (`spots`, `free_spot`) and for how far a guest may step aside (`elbow`).
##
## Everything is on the floor's x and z, in the crowd's space.
##
## Since iteration 8 (package L1) a room may have a lobby as well (`lobby`):
## a share of the guests (`lobby_share`) stands about there in small groups,
## each facing the middle of its group (`gathered`), not dancing.

## Of the guests not in the lobby, this share dances on the dance floor (and
## never fewer than `Crowd.FLOOR_HOLDS`, while there are that many), unless
## the room says otherwise (`floor_share`).
const FLOOR_SHARE: float = 0.75
## A group in the lobby: how many stand in it, how far from its middle, and
## how far apart the middles of two groups are at the least.
const GROUP_SIZE: Vector2i = Vector2i(2, 5)
const GROUP_RADIUS: Vector2 = Vector2(0.55, 0.8)
const GROUPS_APART: float = 3.2
## How far a guest of a packed dance floor may step aside, as a share of how
## far apart they stand there (`elbow`).
const PACKED_ASIDE: float = 0.3
## A guest who comes in late looks for a spot this far round where it lands
## first (metres).
const FIND_NEAR: float = 6.0
## How many groups are tried before the lobby is given up as full.
const GATHER_TRIES: int = 6000

## Where they stand: most on the dance floor, the rest anywhere in the hall
## (`counts`); and, if there is one, some in the lobby.
var floor_area: Rect2 = Rect2(-4.0, -4.0, 8.0, 8.0)
var hall: Rect2 = Rect2(-8.0, -8.0, 16.0, 16.0)
var lobby: Rect2 = Rect2()
## What share of a crowd stands in the lobby, and the most that do.
var lobby_share: float = 0.0
var lobby_most: int = 0
## Of the guests not in the lobby, the share that dances on the dance floor.
var floor_share: float = FLOOR_SHARE
## For each spot the last `spots` gave, the middle of the group in the lobby
## it stands in (x and z, at y 0), or `Vector3.INF` for a guest who dances.
var gathered: Array[Vector3] = []
## How far apart the dancers on the dance floor stand, as the last `spots`
## spread them: `Crowd.ELBOW_ROOM`, or less when the floor is full.
var packed: float = Crowd.ELBOW_ROOM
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


## How many of `count` guests stand where: on the dance floor (x), anywhere
## else in the hall (y) and in the lobby (z).
func counts(count: int) -> Vector3i:
	var standing: int = 0
	if lobby.has_area():
		standing = mini(floori(count * lobby_share), lobby_most)
	var dancing: int = count - standing
	var on_the_floor: int = mini(dancing, maxi(Crowd.FLOOR_HOLDS, roundi(dancing * floor_share)))
	return Vector3i(on_the_floor, dancing - on_the_floor, standing)


## A spot for each of `count` guests: first those on the dance floor, then
## those in the rest of the hall, then those in the lobby (`counts`), in
## groups there (`gathered`).
func spots(count: int, rng: RandomNumberGenerator) -> Array[Vector3]:
	var found: Array[Vector3] = []
	var shares: Vector3i = counts(count)
	packed = minf(Crowd.ELBOW_ROOM, sqrt(floor_area.get_area() / maxf(shares.x, 1.0)) * 0.75)
	_scatter(found, shares.x, floor_area, shares.x, rng)
	_scatter(found, shares.y, hall, shares.x + shares.y, rng)
	gathered.clear()
	gathered.resize(found.size())
	gathered.fill(Vector3.INF)
	_gather(found, shares.z, rng)
	return found


## Which way a guest on `spot` faces if it stands in a group round `middle`:
## at the middle, as a yaw.
static func facing(spot: Vector3, middle: Vector3) -> float:
	var to: Vector3 = middle - spot
	return atan2(-to.x, -to.z)


## A free spot for a guest who comes in late, among `others`: on the dance
## floor, the nearest such to `near`, as close to the others as the dancers
## there stand (`packed`); or in the hall if the floor has no room, with
## elbow room; or, failing everything, anywhere off what is not floor. Spots
## within `FIND_NEAR` of `near` come first, so that a guest dropped in walks a
## few steps, not across the hall. `taken` are more circles to keep out of,
## for this guest only (x and z, the radius in y): where the player stands
## and where things lie, as they are now. A guest whose spot the player
## stands next to steps aside from them for as long as they stay, and one
## whose spot a thing lies on is bothered off it again and again: either
## would never be at home.
func free_spot(
	near: Vector3, others: Array[Alien], rng: RandomNumberGenerator, taken: Array[Vector3] = []
) -> Vector3:
	var flat: Vector3 = Vector3(near.x, 0.0, near.z)
	for reach: float in [FIND_NEAR, INF]:
		for area: Rect2 in [floor_area, hall]:
			var gap: float = packed if area == floor_area else Crowd.ELBOW_ROOM
			var best: Vector3 = Vector3.INF
			for attempt: int in 160:
				var spot: Vector3 = (
					_round(flat, area, rng) if reach < INF else _somewhere(area, rng)
				)
				if spot.distance_to(flat) > reach or _in_one(spot, taken):
					continue
				if not fits(spot, others, gap):
					continue
				if (
					best == Vector3.INF
					or spot.distance_squared_to(flat) < best.distance_squared_to(flat)
				):
					best = spot
			if best != Vector3.INF:
				return best
	for gap: float in [Crowd.ELBOW_ROOM * 0.7, Crowd.ELBOW_ROOM * 0.4, 0.0]:
		for attempt: int in 160:
			var spot: Vector3 = _somewhere(hall, rng)
			if not _in_one(spot, taken) and fits(spot, others, gap):
				return spot
	return Vector3(floor_area.get_center().x, 0.0, floor_area.get_center().y)


## Where a guest asked in now must not make its spot (`free_spot`'s
## `taken`): round the player (at `who`, or nowhere if INF), and round every
## thing lying about (`Thing.loose`), in the crowd's space (`back` takes the
## world to it).
static func taken(who: Vector3, back: Transform3D) -> Array[Vector3]:
	var circles: Array[Vector3] = []
	if who != Vector3.INF:
		circles.append(Vector3(who.x, Alien.SPACE + 1.0, who.z))
	for thing: Thing in Thing.loose:
		if thing.freeze or thing is AlienBody:
			continue
		var at: Vector3 = back * thing.center()
		circles.append(Vector3(at.x, thing.kind.radius + 0.6, at.z))
	return circles


## Whether a point of the floor is inside one of `circles` (x and z, the
## radius in y).
static func _in_one(spot: Vector3, circles: Array[Vector3]) -> bool:
	for circle: Vector3 in circles:
		if Vector2(spot.x - circle.x, spot.z - circle.z).length() < circle.y:
			return true
	return false


## How far a guest on `home`, `radius` wide, may step from it without any of
## it going into what is not floor; in the packed crowd of the dance floor
## (`floor_area`, when its guests are closer than elbow room), no further
## than `PACKED_ASIDE` of the way to its neighbours: a packed crowd shifts,
## it does not part, and whoever goes through it pushes and squeezes.
func elbow(home: Vector3, radius: float) -> float:
	var room: float = clearance(Vector2(home.x, home.z)) - radius - 0.05
	if packed < Crowd.ELBOW_ROOM and floor_area.has_point(Vector2(home.x, home.z)):
		room = minf(room, packed * PACKED_ASIDE)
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


## Add `how_many` spots in the lobby to `found`, in small groups: each group
## a ring round a middle of its own, the middles well apart, every spot one
## that fits. Each spot's group middle goes into `gathered`.
func _gather(found: Array[Vector3], how_many: int, rng: RandomNumberGenerator) -> void:
	var middles: Array[Vector3] = []
	var apart: float = GROUPS_APART
	var none: Array[Alien] = []
	var left: int = how_many
	var tries: int = 0
	var all_tries: int = 0
	while left > 0:
		tries += 1
		all_tries += 1
		if all_tries > GATHER_TRIES:
			# No room for them in there: they dance in the hall instead.
			var before: int = found.size()
			_scatter(found, left, hall, found.size() + left, rng)
			for index: int in found.size() - before:
				gathered.append(Vector3.INF)
			return
		if tries > Crowd.SPOT_TRIES * 4:
			apart *= 0.9
			tries = 0
		var size: int = mini(rng.randi_range(GROUP_SIZE.x, GROUP_SIZE.y), left)
		# Never one left over on its own when it could join the last group.
		if left - size == 1:
			size += 1 if size < GROUP_SIZE.y else -1
		var middle: Vector3 = _somewhere(lobby, rng)
		var crowded: bool = false
		for other: Vector3 in middles:
			if other.distance_squared_to(middle) < apart * apart:
				crowded = true
				break
		if crowded:
			continue
		var radius: float = rng.randf_range(GROUP_RADIUS.x, GROUP_RADIUS.y) + 0.06 * size
		var turn: float = rng.randf() * TAU
		var ring: Array[Vector3] = []
		for index: int in size:
			var angle: float = turn + index * TAU / size + rng.randf_range(-0.3, 0.3)
			var spot: Vector3 = middle + Vector3(cos(angle), 0.0, sin(angle)) * radius
			if not fits(spot, none, 0.0):
				break
			ring.append(spot)
		if ring.size() < size:
			continue
		middles.append(middle)
		for spot: Vector3 in ring:
			found.append(spot)
			gathered.append(middle)
		left -= size
		tries = 0


## A point of `area` within `FIND_NEAR` of `near`.
func _round(near: Vector3, area: Rect2, rng: RandomNumberGenerator) -> Vector3:
	var angle: float = rng.randf() * TAU
	var out: float = sqrt(rng.randf()) * FIND_NEAR
	return Vector3(
		clampf(near.x + cos(angle) * out, area.position.x, area.end.x),
		0.0,
		clampf(near.z + sin(angle) * out, area.position.y, area.end.y)
	)


func _somewhere(area: Rect2, rng: RandomNumberGenerator) -> Vector3:
	return Vector3(
		rng.randf_range(area.position.x, area.end.x),
		0.0,
		rng.randf_range(area.position.y, area.end.y)
	)
