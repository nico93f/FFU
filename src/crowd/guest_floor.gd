@tool
class_name GuestFloor
extends RefCounted
## Where a crowd's guests may stand, as the room says it (from the level's
## facts, `LevelFacts.plan_into`; a `@tool`, so that Godot's editor can show
## where they will stand while a level is drawn): the dance floor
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
##
## Since iteration 9 (package B) it also says which way each guest faces
## (`yaws`), like people at a club. Since package D (the user: "in real
## parties you never feel like everybody is giving you their back... people
## is mostly dancing in circles or looking to other places and some are
## looking at the stage"): the first rows of the dance floor face the stand,
## a front row at its rail; behind them the packed floor dances in rings of
## two to four friends facing each other (`friends`), and those on their own
## there face the stage or anywhere; crowds pack round the stars' platforms
## out in the hall (`podiums`), facing them, and whoever else stands near a
## platform faces it too; the rest of the hall dances in rings of friends,
## and a few on their own.

## Of the guests not in the lobby, this share dances on the dance floor (and
## never fewer than `Crowd.FLOOR_HOLDS`, while there are that many), unless
## the room says otherwise (`floor_share`).
const FLOOR_SHARE: float = 0.75
# gdlint: disable=class-variable-name,class-definitions-order
## The dance floor's front rows face the stand: a point `FRONT_FOCUS` metres
## behind the stage they are given, away from the floor, so that the ends of
## the rows turn in less than they would to the stage itself; give or take
## `FRONT_SPREAD` radians in the front row, widening to `BACK_SPREAD` at the
## back of the floor. They are the first `FRONT_ROWS` metres of it.
static var FRONT_FOCUS: float = 8.0
static var FRONT_SPREAD: float = 0.15
static var BACK_SPREAD: float = 0.4
static var FRONT_ROWS: float = 2.8
## Behind the front rows, the packed floor dances in rings of friends, made
## of neighbours as they stand: how likely a ring of one (on its own), two,
## three and four is, as weights; a ring's friends are found within
## `FLOOR_RING_REACH` times the floor's spacing of each other.
static var FLOOR_RING_SIZES: PackedFloat32Array = [0.34, 0.33, 0.2, 0.13]
static var FLOOR_RING_REACH: float = 1.7
## Of those on their own there, this share faces the stage, give or take
## `ALONE_SPREAD`, and this share the nearest star's platform within
## `ALONE_PODIUM_WITHIN` metres; the others any way at all.
static var ALONE_TO_STAGE: float = 0.3
static var ALONE_TO_PODIUM: float = 0.3
static var ALONE_PODIUM_WITHIN: float = 10.0
## Nobody stands nearer a star's platform (`podiums`) than this from its
## edge. Round one whose audience stands all round it (`StarSpot.round`) its
## crowd packs in `AUDIENCE_RINGS` rings, as close as the dance floor's
## dancers stand: the first ring faces it, give or take `AUDIENCE_SPREAD`,
## and so does anybody else whose spot is within `AUDIENCE_REACH` of a
## platform's edge; the rings behind dance as the packed floor does, in
## rings of friends and on their own.
static var PODIUM_GAP: float = 0.8
static var AUDIENCE_RINGS: int = 2
static var AUDIENCE_SPREAD: float = 0.3
static var AUDIENCE_REACH: float = 1.3
## The rest of the hall's dancers stand in rings of friends, each facing the
## middle of its ring (`friends`), or on their own: how likely a ring of one
## (on its own), two, three and four is, as weights.
static var RING_SIZES: PackedFloat32Array = [0.16, 0.36, 0.28, 0.2]
## How far from a ring's middle its friends stand, by how many there are
## (two, three, four), and up to how much further; how far each strays from
## its even share of the ring, and turns from its middle (radians).
static var RING_RADIUS: PackedFloat32Array = [0.0, 0.0, 0.55, 0.62, 0.78]
static var RING_LOOSE: float = 0.15
static var RING_WOBBLE: float = 0.2
static var RING_TURN: float = 0.12
## The middles of two rings (one on its own is a ring of one) are this far
## apart at the least, and a ring's friends keep `Crowd.ELBOW_ROOM` from
## everybody else.
static var RINGS_APART: float = 2.6
## How many rings are tried before the rest are left to dance on their own.
const RING_TRIES: int = 6000
## Someone dancing on their own, off the dance floor, faces the stage, give
## or take this much.
static var ALONE_SPREAD: float = 0.6
## A group in the lobby: how many stand in it, how far from its middle, and
## how far apart the middles of two groups are at the least.
static var GROUP_SIZE: Vector2i = Vector2i(2, 5)
static var GROUP_RADIUS: Vector2 = Vector2(0.55, 0.8)
static var GROUPS_APART: float = 3.2
## Two in the lobby stand at least this far apart (a group drawn tighter,
## or too near another, is drawn again).
static var GROUP_LEAST: float = 0.65
## How far a guest of a packed dance floor may step aside, as a share of how
## far apart they stand there (`elbow`).
static var PACKED_ASIDE: float = 0.3
## A guest who comes in late looks for a spot this far round where it lands
## first (metres).
static var FIND_NEAR: float = 6.0
## How many groups are tried before the lobby is given up as full.
const GATHER_TRIES: int = 6000
## How many spots in a row that do not fit (`fits`) a zone may give before it
## is taken to have no room at all (a platform over the whole of it, a zone
## of no size off the floor): the guests left are then put anywhere in it
## (`crowded`). Without it a level drawn so in Godot's editor hung the editor
## for good. A zone with a hundredth of it free gives this many in a row
## about once in five hundred million tries.
const NO_ROOM_TRIES: int = 2000
## Below this spacing (metres) guests squeezed in stand on top of each other.
const LEAST_GAP: float = 0.01
## The most guests in one ring round a star's platform.
const MOST_ROUND: int = 200
# gdlint: enable=class-variable-name,class-definitions-order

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
## For each spot the last `spots` gave, the middle of the ring of friends it
## dances in (x and z, at y 0: a pair in the dance floor's back rows, or a
## ring of two to four in the hall), or `Vector3.INF` for a guest who dances
## on its own (the front rows among them) or stands in the lobby. Friends
## dance to one time (`keep_time`).
var friends: Array[Vector3] = []
## For each spot the last `spots` gave, which way its guest faces (a yaw).
var yaws: Array[float] = []
## How far apart the dancers on the dance floor stand, as the last `spots`
## spread them: `Crowd.ELBOW_ROOM`, or less when the floor is full.
var packed: float = Crowd.ELBOW_ROOM
## How many guests the last `spots` found no room for and put anywhere in
## their zone, on what is not floor perhaps (`NO_ROOM_TRIES`): a level's
## problem.
var crowded: int = 0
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
## The stars' platforms (iteration 9, package D): what stands on the floor
## where nobody may, which crowds pack round and which guests near them face.
var podiums: Array[StarSpot] = []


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
	if clearance(flat) < keep_off or in_an_aisle(flat) or _off_podiums(flat) < PODIUM_GAP:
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


## A spot for each of `count` guests: first those on the dance floor (the
## crowds packed round the stars' platforms out in the hall, then the packed
## floor before the stand), then those in the rest of the hall, then those
## in the lobby (`counts`), in groups there (`gathered`); and which way each
## faces (`yaws`), the music coming from `stage` (anywhere, if it is not
## given): the floor's front rows turned to it, the packed floor behind them
## in rings of friends (`friends`) and some on their own, the crowds round
## the platforms facing them, the rest of the hall in rings of friends and a
## few on their own.
func spots(count: int, rng: RandomNumberGenerator, stage: Vector3 = Vector3.INF) -> Array[Vector3]:
	var found: Array[Vector3] = []
	var shares: Vector3i = counts(count)
	packed = minf(Crowd.ELBOW_ROOM, sqrt(floor_area.get_area() / maxf(shares.x, 1.0)) * 0.75)
	crowded = 0
	gathered.clear()
	friends.clear()
	yaws.clear()
	var outer: Array[int] = _circle_podiums(found, shares.x, rng)
	var scattered: int = found.size()
	_scatter(found, shares.x - scattered, floor_area, shares.x, rng)
	for index: int in range(scattered, found.size()):
		_note(Vector3.INF, Vector3.INF, 0.0)
	_face_the_floor(found, scattered, outer, stage, rng)
	_ring_up(found, shares.y, stage, rng)
	# The lobby has dice of its own, from the same seed: what changes in the
	# hall does not move it.
	var lobby_dice: RandomNumberGenerator = RandomNumberGenerator.new()
	lobby_dice.seed = rng.seed * 31 + 5
	_gather(found, shares.z, stage, lobby_dice)
	return found


## Which way a guest on `spot` faces if it stands in a group round `middle`:
## at the middle, as a yaw.
static func facing(spot: Vector3, middle: Vector3) -> float:
	var to: Vector3 = middle - spot
	return atan2(-to.x, -to.z)


## Friends in a ring (`friends`) dance to one time: `style` takes its
## friend's groove's beats and lateness (`groove_beats`, `groove_late`), its
## head and arms keeping the pace they had against the groove (`head_beats`,
## `head_late`; `arms_beats`, `arms_late`). Every figure a good dancer goes
## through dances to that time (iteration 9, package C), and a clap is on two
## and four whatever it is (`Dance` sees to that). Its own moves, ear, sizes,
## skill and accent stay its own. After `DanceStyle.random`, so that the
## style's own dice are as they were, and before the graphics card reads the
## dance (`NearAndFar.put_away`).
static func keep_time(style: DanceStyle, friend: DanceStyle) -> void:
	var arms_pace: float = style.arms_beats / style.groove_beats
	style.groove_beats = friend.groove_beats
	style.groove_late = friend.groove_late
	style.head_beats = style.groove_beats
	style.head_late = style.groove_late
	style.arms_beats = style.groove_beats * arms_pace
	style.arms_late = style.groove_late


## Which way a guest dancing on its own on `spot` faces, the music coming
## from `stage`: near a star's platform at the platform, give or take
## `AUDIENCE_SPREAD`; on the dance floor (`floor_area`) like a front row, at
## a point `FRONT_FOCUS` behind the stage, give or take `FRONT_SPREAD` at the
## front to `BACK_SPREAD` at the back; elsewhere at the stage, give or take
## `ALONE_SPREAD`; anywhere if there is no stage.
func face(spot: Vector3, stage: Vector3, rng: RandomNumberGenerator) -> float:
	var podium: StarSpot = _podium_near(spot)
	if podium != null:
		return facing(spot, podium.at) + rng.randf_range(-AUDIENCE_SPREAD, AUDIENCE_SPREAD)
	if stage == Vector3.INF:
		return rng.randf_range(-PI, PI)
	if not floor_area.has_point(Vector2(spot.x, spot.z)):
		return facing(spot, stage) + rng.randf_range(-ALONE_SPREAD, ALONE_SPREAD)
	var away: Vector2 = _away(stage)
	var focus: Vector3 = stage - Vector3(away.x, 0.0, away.y) * FRONT_FOCUS
	var rows: Vector2 = _rows(stage)
	var deep: float = clampf((_along(spot, stage) - rows.x) / maxf(rows.y - rows.x, 0.01), 0.0, 1.0)
	var spread: float = lerpf(FRONT_SPREAD, BACK_SPREAD, deep)
	return facing(spot, focus) + rng.randf_range(-spread, spread)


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
	var flat: Vector2 = Vector2(home.x, home.z)
	var room: float = minf(clearance(flat), _off_podiums(flat)) - radius - 0.05
	if packed < Crowd.ELBOW_ROOM and packed_in(home):
		room = minf(room, packed * PACKED_ASIDE)
	return clampf(room, 0.0, Alien.ASIDE_FURTHEST)


## Whether a spot is where the dancers stand packed: the dance floor's front
## (`floor_area`), or the crowd round a star's platform (its rings, out to
## the floor's spacing past the last).
func packed_in(spot: Vector3) -> bool:
	var round_one: float = PODIUM_GAP + AUDIENCE_RINGS * packed + 0.3
	return (
		floor_area.has_point(Vector2(spot.x, spot.z))
		or _off_podiums(Vector2(spot.x, spot.z)) < round_one
	)


## Add `how_many` spots in `area` to `found`: anywhere in it that fits and is
## not on top of another. As far apart as `Crowd.ELBOW_ROOM`, or as `sharing`
## guests spread over the area would be if that is less, and closer
## together when there is no room left at that distance. If none of the area
## fits (`NO_ROOM_TRIES`), the rest are put anywhere in it (`crowded`).
func _scatter(
	found: Array[Vector3], how_many: int, area: Rect2, sharing: int, rng: RandomNumberGenerator
) -> void:
	var gap: float = minf(Crowd.ELBOW_ROOM, sqrt(area.get_area() / maxf(sharing, 1.0)) * 0.75)
	var wanted: int = found.size() + how_many
	var none: Array[Alien] = []
	var tries: int = 0
	var misses: int = 0
	while found.size() < wanted:
		tries += 1
		if tries > Crowd.SPOT_TRIES:
			gap = gap * 0.9 if gap > LEAST_GAP else 0.0
			tries = 0
		var spot: Vector3 = _somewhere(area, rng)
		if not fits(spot, none, 0.0):
			misses += 1
			if misses > NO_ROOM_TRIES:
				crowded += wanted - found.size()
				while found.size() < wanted:
					found.append(_somewhere(area, rng))
				return
			continue
		misses = 0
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
## that fits. Each spot's group middle goes into `gathered`, and each faces
## it.
func _gather(
	found: Array[Vector3], how_many: int, stage: Vector3, rng: RandomNumberGenerator
) -> void:
	var middles: Array[Vector3] = []
	var apart: float = GROUPS_APART
	var none: Array[Alien] = []
	var first: int = found.size()
	var left: int = how_many
	var tries: int = 0
	var all_tries: int = 0
	while left > 0:
		tries += 1
		all_tries += 1
		if all_tries > GATHER_TRIES:
			# No room for them in there: they dance in the hall instead.
			_alone(found, left, stage, rng)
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
			if (
				not fits(spot, none, 0.0)
				or _near_one(spot, ring, GROUP_LEAST, 0)
				or _near_one(spot, found, GROUP_LEAST, first)
			):
				break
			ring.append(spot)
		if ring.size() < size:
			continue
		middles.append(middle)
		for spot: Vector3 in ring:
			found.append(spot)
			_note(middle, Vector3.INF, facing(spot, middle))
		left -= size
		tries = 0


## Note what the spot just added to `found` is: the middle of its group in
## the lobby, of its ring of friends, and which way it faces.
func _note(group: Vector3, ring: Vector3, yaw: float) -> void:
	gathered.append(group)
	friends.append(ring)
	yaws.append(yaw)


## Add `how_many` spots anywhere in the hall to `found`, each guest dancing
## on its own, with room round it (`_scatter`).
func _alone(
	found: Array[Vector3], how_many: int, stage: Vector3, rng: RandomNumberGenerator
) -> void:
	var before: int = found.size()
	_scatter(found, how_many, hall, found.size() + how_many, rng)
	for index: int in range(before, found.size()):
		_note(Vector3.INF, Vector3.INF, face(found[index], stage, rng))


## The crowds round the stars' platforms: `AUDIENCE_RINGS` rings round each
## whose audience stands all round it (`StarSpot.round`), one round each of
## the others (as far round it as there is floor), the first `PODIUM_GAP`
## and a guest's half width off its edge and the next as far apart as the
## dance floor's dancers (`packed`). The first ring faces it; the others are
## left to dance as the packed floor does: their indices are returned. They
## are counted among the dance floor's (no more than `most`).
func _circle_podiums(found: Array[Vector3], most: int, rng: RandomNumberGenerator) -> Array[int]:
	var none: Array[Alien] = []
	var outer: Array[int] = []
	for podium: StarSpot in podiums:
		var radius: float = podium.radius + PODIUM_GAP + 0.3
		# One at the stand's front has the front rows behind its first ring.
		for ring: int in AUDIENCE_RINGS if podium.round else 1:
			var around: int = mini(floori(TAU * radius / maxf(packed, LEAST_GAP)), MOST_ROUND)
			var turn: float = rng.randf() * TAU
			for index: int in around:
				if found.size() >= most:
					return outer
				var angle: float = turn + (index + rng.randf_range(-0.15, 0.15)) * TAU / around
				var out: float = radius + rng.randf_range(-0.07, 0.07)
				var at: Vector3 = Vector3(
					podium.at.x + cos(angle) * out, 0.0, podium.at.z + sin(angle) * out
				)
				if not fits(at, none, 0.0) or _near_one(at, found, packed * 0.8, 0):
					continue
				if ring > 0:
					outer.append(found.size())
				found.append(at)
				var yaw: float = facing(at, podium.at)
				_note(
					Vector3.INF,
					Vector3.INF,
					yaw + rng.randf_range(-AUDIENCE_SPREAD, AUDIENCE_SPREAD)
				)
			radius += packed
	return outer


## Which way the dance floor's guests from `first` on face: whoever stands
## near a star's platform faces it, the front rows (`FRONT_ROWS`) the stage,
## and the rest of the packed floor stands in rings of friends or on its own
## (`_ring_the_floor`), and so do the outer rings round the platforms
## (`outer`). Without a stage, anywhere.
func _face_the_floor(
	found: Array[Vector3], first: int, outer: Array[int], stage: Vector3, rng: RandomNumberGenerator
) -> void:
	var behind: Array[int] = outer.duplicate()
	var front: float = _rows(stage).x + FRONT_ROWS if stage != Vector3.INF else -INF
	for index: int in range(first, found.size()):
		var spot: Vector3 = found[index]
		if _podium_near(spot) != null or stage == Vector3.INF or _along(spot, stage) < front:
			yaws[index] = face(spot, stage, rng)
		else:
			behind.append(index)
	_ring_the_floor(found, behind, stage, rng)


## The packed floor behind the front rows: each guest, in an order of the
## dice's, gathers a ring of one to four (`FLOOR_RING_SIZES`) from its
## nearest neighbours that are in none yet (within `FLOOR_RING_REACH` of the
## floor's spacing), and the ring faces its middle (`friends`); one left on
## its own faces the stage (`ALONE_TO_STAGE` of them) or anywhere.
func _ring_the_floor(
	found: Array[Vector3], among: Array[int], stage: Vector3, rng: RandomNumberGenerator
) -> void:
	var order: Array[int] = among.duplicate()
	for index: int in range(order.size() - 1, 0, -1):
		var other: int = rng.randi_range(0, index)
		var swap: int = order[index]
		order[index] = order[other]
		order[other] = swap
	var free: Dictionary[int, bool] = {}
	for index: int in among:
		free[index] = true
	var reach: float = packed * FLOOR_RING_REACH
	for index: int in order:
		if not free.has(index):
			continue
		free.erase(index)
		var size: int = rng.rand_weighted(FLOOR_RING_SIZES) + 1
		var ring: Array[int] = [index]
		while ring.size() < size:
			var nearest: int = -1
			var closest: float = reach
			for other: int in free:
				var apart: float = found[index].distance_to(found[other])
				if apart < closest:
					nearest = other
					closest = apart
			if nearest < 0:
				break
			free.erase(nearest)
			ring.append(nearest)
		if ring.size() == 1:
			yaws[index] = _alone_on_the_floor(found[index], stage, rng)
			continue
		var middle: Vector3 = Vector3.ZERO
		for one: int in ring:
			middle += found[one]
		middle /= ring.size()
		for one: int in ring:
			friends[one] = middle
			yaws[one] = facing(found[one], middle) + rng.randf_range(-RING_TURN, RING_TURN)


## Which way one dancing on its own in the packed floor faces: the stage
## (`ALONE_TO_STAGE`), the nearest star's platform (`ALONE_TO_PODIUM`), or
## anywhere.
func _alone_on_the_floor(spot: Vector3, stage: Vector3, rng: RandomNumberGenerator) -> float:
	var dice: float = rng.randf()
	if stage != Vector3.INF and dice < ALONE_TO_STAGE:
		return facing(spot, stage) + rng.randf_range(-ALONE_SPREAD, ALONE_SPREAD)
	if dice < ALONE_TO_STAGE + ALONE_TO_PODIUM:
		var nearest: StarSpot = null
		for podium: StarSpot in podiums:
			var off: float = podium.across(spot)
			if off < ALONE_PODIUM_WITHIN and (nearest == null or off < nearest.across(spot)):
				nearest = podium
		if nearest != null:
			return facing(spot, nearest.at) + rng.randf_range(-ALONE_SPREAD, ALONE_SPREAD)
	return rng.randf_range(-PI, PI)


## The star's platform whose edge `spot` is nearest, if that is within
## `AUDIENCE_REACH`: its audience faces it.
func _podium_near(spot: Vector3) -> StarSpot:
	var best: StarSpot = null
	var closest: float = AUDIENCE_REACH
	for podium: StarSpot in podiums:
		var off: float = podium.across(spot) - podium.radius
		if off < closest:
			closest = off
			best = podium
	return best


## How far a point of the floor is from the edge of the nearest star's
## platform (INF with none).
func _off_podiums(at: Vector2) -> float:
	var nearest: float = INF
	for podium: StarSpot in podiums:
		nearest = minf(nearest, at.distance_to(Vector2(podium.at.x, podium.at.z)) - podium.radius)
	return nearest


## Add `how_many` dancers in the hall to `found`, in rings of friends: each a
## ring of one to four (`RING_SIZES`) round a middle of its own (`friends`),
## its friends facing the middle and one on its own the stage; a ring's spots
## all fit and keep their elbow room from every spot found before, and its
## middle keeps `RINGS_APART` from every other ring's. Where there is no room
## for rings, closer, and in the end the rest dance on their own.
func _ring_up(
	found: Array[Vector3], how_many: int, stage: Vector3, rng: RandomNumberGenerator
) -> void:
	var middles: Array[Vector3] = []
	var apart: float = RINGS_APART
	var gap: float = Crowd.ELBOW_ROOM
	var none: Array[Alien] = []
	var left: int = how_many
	var tries: int = 0
	var all_tries: int = 0
	# The dance floor's spots are only looked at for a ring near it.
	var on_the_floor: int = found.size()
	while left > 0:
		tries += 1
		all_tries += 1
		if all_tries > RING_TRIES:
			_alone(found, left, stage, rng)
			return
		if tries > Crowd.SPOT_TRIES * 4:
			apart *= 0.9
			gap *= 0.9
			tries = 0
		var size: int = mini(rng.rand_weighted(RING_SIZES) + 1, left)
		var middle: Vector3 = _somewhere(hall, rng)
		if _near_one(middle, middles, apart, 0):
			continue
		var ring: Array[Vector3] = _ring(middle, size, rng)
		var room: bool = true
		for spot: Vector3 in ring:
			# Near the dance floor, or near a crowd round a star's platform.
			var flat: Vector2 = Vector2(spot.x, spot.z)
			var near_floor: bool = (
				floor_area.grow(gap).has_point(flat)
				or _off_podiums(flat) < PODIUM_GAP + AUDIENCE_RINGS * packed + gap + 0.5
			)
			if (
				not fits(spot, none, 0.0)
				or _near_one(spot, found, gap, 0 if near_floor else on_the_floor)
			):
				room = false
				break
		if not room:
			continue
		middles.append(middle)
		for spot: Vector3 in ring:
			found.append(spot)
			if size == 1:
				_note(Vector3.INF, Vector3.INF, face(spot, stage, rng))
			else:
				var yaw: float = facing(spot, middle) + rng.randf_range(-RING_TURN, RING_TURN)
				_note(Vector3.INF, middle, yaw)
		left -= size
		tries = 0


## The spots of a ring of `size` friends round `middle`: evenly round it,
## more or less (`RING_RADIUS`, `RING_LOOSE`, `RING_WOBBLE`); one on its own
## stands on the middle.
func _ring(middle: Vector3, size: int, rng: RandomNumberGenerator) -> Array[Vector3]:
	var ring: Array[Vector3] = []
	if size == 1:
		ring.append(middle)
		return ring
	var radius: float = RING_RADIUS[size] + rng.randf_range(0.0, RING_LOOSE)
	var turn: float = rng.randf() * TAU
	for index: int in size:
		var angle: float = turn + index * TAU / size + rng.randf_range(-RING_WOBBLE, RING_WOBBLE)
		ring.append(middle + Vector3(cos(angle), 0.0, sin(angle)) * radius)
	return ring


## Whether any of `spots` from `first` on is nearer to `spot` than `gap`.
static func _near_one(spot: Vector3, spots: Array[Vector3], gap: float, first: int) -> bool:
	for index: int in range(first, spots.size()):
		if spots[index].distance_squared_to(spot) < gap * gap:
			return true
	return false


## The way from the stage out over the dance floor, on x and z.
func _away(stage: Vector3) -> Vector2:
	var away: Vector2 = floor_area.get_center() - Vector2(stage.x, stage.z)
	return away.normalized() if away.length() > 0.001 else Vector2(0.0, 1.0)


## How far out from the stage a point is, along that way.
func _along(spot: Vector3, stage: Vector3) -> float:
	return Vector2(spot.x - stage.x, spot.z - stage.z).dot(_away(stage))


## How far out from the stage the dance floor's front row is (x) and its
## back one (y).
func _rows(stage: Vector3) -> Vector2:
	var rows: Vector2 = Vector2(INF, -INF)
	for corner: Vector2 in [
		floor_area.position,
		floor_area.end,
		Vector2(floor_area.position.x, floor_area.end.y),
		Vector2(floor_area.end.x, floor_area.position.y)
	]:
		var out: float = _along(Vector3(corner.x, 0.0, corner.y), stage)
		rows = Vector2(minf(rows.x, out), maxf(rows.y, out))
	return rows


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
