class_name StarSpots
extends Node
## The crowd's stars (iteration 9, package D, the user's idea: "If i take an
## alien from the party, grab him and put it in that specific part of the
## stage, then it will dance harder, so if you find some funny looking guy or
## some great dancer you put it there and make your own favorite characters
## and dancer stars and you can look at them").
##
## The room gives it its star spots (`spots`, `PartyRoom.star_spots`: the
## tops of platforms). A guest the player lets go of (dropped, put down or
## thrown) is watched for a moment (`WATCH_FOR`); if it comes down onto a
## spot it is that spot's star. A throw or a drop that would come down near
## a spot is aimed at its middle as it leaves the hands (`ASSIST_REACH`), and
## over a spot it is drawn to the middle (`PULL`), so a near miss still lands.
## Only what has just left the player's hands is caught, as a slot catches
## only a cartridge that has.
##
## A star stays on its spot: the spot is its home for as long as it is a
## star, so whatever knocks it about, it gets up there and walks back to the
## middle. It faces its audience (out over the dance floor from a spot at the
## stand; at whoever put it there, and then round its crowd a quarter turn
## every `TURN_BARS` bars, from a platform out in the hall). It dances as a
## star (`Alien.star`): its own first figure and three show-off ones, bigger
## and crisper than anybody (`DanceStyle.showing_off`), or now and then
## (`CALM_CHANCE`) it takes it easy up there (`DanceStyle.taking_it_easy`).
## It is never calm, so it is never danced by the graphics card. Guests
## round it look at it as it lands (`Gaze.cheer`), and now and then after.
##
## It stops being a star when it comes off its spot: grabbed and let go of
## somewhere else, knocked off, or bumped off by a new star put on its spot
## (flung off, `BUMP`). Then its own spot is its home again and it walks back
## to it. Putting everything back (H) leaves the stars where they are; the
## low-gravity moment floats them and brings them down on their spots, as it
## does everybody on theirs.
##
## Everything here is in the crowd's space.

## A star has come to a spot, and has left one.
signal crowned(alien: Alien, spot: int)
signal dethroned(alien: Alien, spot: int)

# gdlint: disable=class-variable-name
## A guest the player has let go of is watched for this long (seconds) for
## a spot to come down on.
static var WATCH_FOR: float = 3.0
## As it leaves the hands: a path that would come down within this many
## metres of a spot's top's edge is aimed at its middle instead, if that asks
## no more than `ASSIST_SPEED` metres a second of change of it.
static var ASSIST_REACH: float = 1.6
static var ASSIST_SPEED: float = 4.0
## How high over the top its middle clears the edge, on a path made to land.
static var ASSIST_CLEARS: float = 0.3
## In the air over a spot (within `PULL_REACH` of its top's edge, its middle
## above the top), it is drawn to the middle: this much a second squared for
## every metre off, damped by this much, never more than `PULL_MOST`.
static var PULL_REACH: float = 0.6
static var PULL: float = 14.0
static var PULL_DAMP: float = 3.0
static var PULL_MOST: float = 16.0
## Over a spot's top, coming down, with its middle no higher than this over
## it: caught.
static var CATCH_ABOVE: float = 2.6
## A star whose body is further than this off its spot's top (past its edge
## across, or below it) is no longer one.
static var FALLEN_OFF: float = 0.35
## How likely a new star takes it easy up there instead of showing off.
static var CALM_CHANCE: float = 0.0
## How far a star steps aside on its spot.
static var STAR_ELBOW: float = 0.2
## Bumped off by a new star: how fast it leaves (across, away from the
## middle; and up), how fast it spins, how long it lies there (0 to 1).
static var BUMP: Vector2 = Vector2(3.4, 4.4)
static var BUMP_SPIN: float = 8.0
static var BUMP_DAZE: float = 0.8
## How far (radians, either way) the way it is flung strays from straight
## out into its audience.
static var BUMP_WIDE: float = 0.6
## A star out in the hall turns to the next side of its crowd, a quarter
## turn, every this many bars.
static var TURN_BARS: int = 2
## The guests this near a star as it lands look at it, this many of them in
## ten.
static var CHEER_WITHIN: float = 7.0
static var CHEERS: float = 0.75
# gdlint: enable=class-variable-name

## The spots, as the room gives them.
var spots: Array[StarSpot] = []:
	set = _set_spots
## The crowd whose guests these are.
var crowd: Crowd

## The star on each spot (an `Alien`, or what is left of one that was freed,
## or null).
var _stars: Array = []
## Each star's own spot and the way it faced there (x, y, z, yaw), and its
## elbow room, by its instance id.
var _homes: Dictionary[int, Vector4] = {}
var _elbows: Dictionary[int, float] = {}
## Which way each spot's star faced when it came, and how many turns of the
## song's (`TURN_BARS`) had gone by then.
var _faced: PackedFloat32Array = PackedFloat32Array()
var _turns_from: PackedInt32Array = PackedInt32Array()
## Guests just let go of by the player (each an `Alien`, or what is left of
## one that was sent away meanwhile), and for how much longer each is
## watched.
var _flying: Array = []
var _flying_for: PackedFloat32Array = PackedFloat32Array()
var _hands: Grabber = null
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
var _ranges: DanceRanges = DanceRanges.new()


func _init(of: Crowd) -> void:
	crowd = of
	_dice.randomize()


## The star on spot `index`, or null.
func star_on(index: int) -> Alien:
	if index < 0 or index >= _stars.size() or not is_instance_valid(_stars[index]):
		return null
	return _stars[index]


## Which spot this guest is the star of, or -1.
func spot_of(alien: Alien) -> int:
	for index: int in _stars.size():
		if is_instance_valid(_stars[index]) and _stars[index] == alien:
			return index
	return -1


## How many spots have a star.
func shining() -> int:
	var count: int = 0
	for index: int in _stars.size():
		count += 1 if star_on(index) != null else 0
	return count


## The star nearest `point` (its spot), if one is within `within` metres
## across; null if none.
func nearest_star(point: Vector3, within: float) -> Alien:
	var best: Alien = null
	var closest: float = within
	for index: int in spots.size():
		var star: Alien = star_on(index)
		if star == null:
			continue
		var off: float = spots[index].across(point)
		if off < closest:
			closest = off
			best = star
	return best


## Make `alien` the star of spot `index` at once, standing on its middle and
## facing its audience, as if it had landed there (for the dev tools and the
## tests). `calm` true or false says whether it takes it easy; otherwise the
## dice do.
func put(alien: Alien, index: int, calm: Variant = null) -> void:
	if index < 0 or index >= spots.size():
		return
	var spot: StarSpot = spots[index]
	_crown(alien, index, spot.facing, calm)
	crowd.move(alien, spot.at, spot.facing)
	alien.elbow = STAR_ELBOW


## No stars: everybody that was one goes back to its own spot (the crowd is
## made again, or it is told so).
func clear() -> void:
	for index: int in _stars.size():
		var star: Alien = star_on(index)
		if star != null:
			_dethrone(star, index)
		_stars[index] = null
	_homes.clear()
	_elbows.clear()
	_flying.clear()
	_flying_for.clear()


func _set_spots(given: Array[StarSpot]) -> void:
	spots = given
	_stars.resize(spots.size())
	_stars.fill(null)
	_faced.resize(spots.size())
	_faced.fill(0.0)
	_turns_from.resize(spots.size())
	_turns_from.fill(0)


func _physics_process(delta: float) -> void:
	_meet_the_hands()
	_watch_the_flying(delta)
	_keep_the_stars()


func _process(_delta: float) -> void:
	# Out in the hall a star works the room: a quarter turn every few bars,
	# on the bar line.
	var turns: int = _turns()
	for index: int in spots.size():
		var star: Alien = star_on(index)
		if star == null or not spots[index].round or star.mode != Alien.Mode.OWN:
			continue
		var turned: int = turns - _turns_from[index]
		var yaw: float = wrapf(_faced[index] + turned * PI * 0.5 * star.style.way, -PI, PI)
		if absf(angle_difference(star.home_yaw, yaw)) > 0.001:
			star.home_yaw = yaw


## How many turns of `TURN_BARS` the song has gone through.
static func _turns() -> int:
	return floori(DanceClock.now().beat / (TURN_BARS * DanceClock.BEATS_A_BAR))


## The player's hands: whatever they let go of is seen here.
func _meet_the_hands() -> void:
	if is_instance_valid(_hands):
		return
	_hands = null
	var person: Player = crowd.player as Player if is_instance_valid(crowd.player) else null
	if person == null or person.grabber == null:
		return
	_hands = person.grabber
	if not _hands.released.is_connected(_on_released):
		_hands.released.connect(_on_released)


func _on_released(thing: Thing, _way: Grabber.Way) -> void:
	var body: AlienBody = thing as AlienBody
	if body == null or body.alien == null or body.get_parent() != crowd:
		return
	# (The crowd may hear of it after this: it is loose, or about to be.)
	var alien: Alien = body.alien
	if Liftoff.up:
		return
	if not _flying.has(alien):
		_flying.append(alien)
		_flying_for.append(WATCH_FOR)
	else:
		_flying_for[_flying.find(alien)] = WATCH_FOR
	_onto_the_edge(alien, body)
	_aim(alien, body)


## Let go of against the side of a platform whose top is higher than its
## feet (one out in the hall is higher than the hands hold a guest), it
## would start inside it: it is put up on the edge of the top instead, as if
## the hands had tossed it up there, and goes on from there.
func _onto_the_edge(alien: Alien, body: AlienBody) -> void:
	var feet: Vector3 = crowd.to_local(body.global_position)
	for spot: StarSpot in spots:
		var low: bool = feet.y < spot.at.y and feet.y + alien.tall > spot.foot
		if not low or spot.across(feet) >= spot.radius + alien.radius:
			continue
		body.global_position = crowd.to_global(Vector3(feet.x, spot.at.y + 0.02, feet.z))
		return


## As it leaves the hands: if its path would come down near a spot, it is
## sent onto the spot's middle instead (the nearest miss of them), unless
## that asks too much more of the throw.
func _aim(alien: Alien, body: AlienBody) -> void:
	var usual: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	var fall: float = usual * Gravity.level * body.gravity_scale
	if fall < 0.5:
		return
	var back: Basis = crowd.global_basis.inverse()
	var from: Vector3 = crowd.to_local(body.global_transform * Vector3(0.0, alien.tall * 0.5, 0.0))
	var speed: Vector3 = back * body.linear_velocity
	var best: Vector3 = Vector3.INF
	var best_miss: float = INF
	for spot: StarSpot in spots:
		# Only a spot it goes towards (or is over already): a star thrown off
		# its own is not sent back.
		var toward: Vector2 = Vector2(spot.at.x - from.x, spot.at.z - from.z)
		if toward.length() > spot.radius and Vector2(speed.x, speed.z).dot(toward) <= 0.0:
			continue
		var goal: Vector3 = spot.at + Vector3(0.0, alien.tall * 0.5 + 0.05, 0.0)
		var rise: float = goal.y - from.y
		# Where its path comes down to the height it would stand at, or, if
		# it never gets that high, where it is at its highest.
		var room: float = speed.y * speed.y - 2.0 * fall * rise
		var flight: float = maxf(speed.y / fall, 0.0)
		if room >= 0.0:
			flight = (speed.y + sqrt(room)) / fall
		var lands: Vector3 = from + speed * flight
		var miss: float = spot.across(lands)
		if miss > spot.radius + ASSIST_REACH or miss >= best_miss:
			continue
		# A path that lands on its middle: up over the edge, and down.
		var up: float = speed.y
		var over: float = spot.at.y + ASSIST_CLEARS + alien.tall * 0.5 - from.y
		if over > 0.0:
			up = maxf(up, sqrt(2.0 * fall * over))
		var down: float = up * up - 2.0 * fall * rise
		var time: float = (up + sqrt(maxf(down, 0.0))) / fall
		# The air takes a little of it on the way (`AlienBody.DRAG`).
		var across: Vector3 = (goal - from) / maxf(time * (1.0 - AlienBody.DRAG * time * 0.5), 0.05)
		var wanted: Vector3 = Vector3(across.x, up, across.z)
		if (wanted - speed).length() > ASSIST_SPEED:
			continue
		best = wanted
		best_miss = miss
	if best != Vector3.INF:
		body.linear_velocity = crowd.global_basis * best


## Those just let go of: drawn to a spot's middle over it, and caught as they
## come down onto it.
func _watch_the_flying(delta: float) -> void:
	for at: int in range(_flying.size() - 1, -1, -1):
		_flying_for[at] -= delta
		if not is_instance_valid(_flying[at]):
			_flying.remove_at(at)
			_flying_for.remove_at(at)
			continue
		var alien: Alien = _flying[at]
		if (
			alien.mode != Alien.Mode.LOOSE
			or alien.floating
			or alien.body == null
			or _flying_for[at] <= 0.0
		):
			_flying.remove_at(at)
			_flying_for.remove_at(at)
			continue
		var body: AlienBody = alien.body
		var middle: Vector3 = crowd.to_local(
			body.global_transform * Vector3(0.0, alien.tall * 0.5, 0.0)
		)
		var speed: Vector3 = crowd.global_basis.inverse() * body.linear_velocity
		for index: int in spots.size():
			var spot: StarSpot = spots[index]
			var off: float = spot.across(middle)
			var above: float = middle.y - spot.at.y
			if off > spot.radius + PULL_REACH or above < -0.1 or above > CATCH_ABOVE + 1.5:
				continue
			if star_on(index) == alien:
				# Its own spot keeps it (`_keep_the_stars`).
				break
			_pull(body, middle, speed, spot)
			if off < spot.radius - 0.1 and above < CATCH_ABOVE and speed.y < 0.5:
				_crown(alien, index, _facing_for(spot, middle, speed))
			break


## The stars: one knocked off its spot, or let go of somewhere else, is one
## no longer; one tumbling on it is kept on it.
func _keep_the_stars() -> void:
	for index: int in _stars.size():
		var star: Alien = star_on(index)
		if star == null:
			_stars[index] = null
			continue
		if star.mode != Alien.Mode.LOOSE or star.floating or star.landing or star.body == null:
			continue
		var spot: StarSpot = spots[index]
		var body: AlienBody = star.body
		var middle: Vector3 = crowd.to_local(
			body.global_transform * Vector3(0.0, star.tall * 0.5, 0.0)
		)
		if spot.across(middle) > spot.radius + FALLEN_OFF or middle.y < spot.at.y - FALLEN_OFF:
			_dethrone(star, index)
			continue
		_pull(body, middle, crowd.global_basis.inverse() * body.linear_velocity, spot)


## Draw a body over a spot towards its middle, across.
func _pull(body: AlienBody, middle: Vector3, speed: Vector3, spot: StarSpot) -> void:
	var to: Vector3 = Vector3(spot.at.x - middle.x, 0.0, spot.at.z - middle.z)
	var pull: Vector3 = to * PULL - Vector3(speed.x, 0.0, speed.z) * PULL_DAMP
	body.apply_central_force(crowd.global_basis * pull.limit_length(PULL_MOST) * body.mass)


## Which way a new star faces: out over the dance floor from a spot at the
## stand; from a platform out in the hall, back the way it came, at whoever
## put it there.
func _facing_for(spot: StarSpot, middle: Vector3, speed: Vector3) -> float:
	if not spot.round:
		return spot.facing
	var player: Node3D = crowd.player
	if is_instance_valid(player):
		return GuestFloor.facing(spot.at, crowd.to_local(player.global_position))
	if Vector2(speed.x, speed.z).length() > 0.3:
		return GuestFloor.facing(spot.at, middle - speed)
	return spot.facing


## `alien` is the star of spot `index` from now on, facing `yaw`: its home
## is the spot, it dances as a star, and whoever was the star there is
## bumped off.
func _crown(alien: Alien, index: int, yaw: float, calm: Variant = null) -> void:
	var old: Alien = star_on(index)
	if old == alien:
		# Put up there again: it may dance another way.
		alien.star = _style_for(alien, calm)
		return
	if old != null:
		_bump(old, index, alien)
	var id: int = alien.get_instance_id()
	var was: int = spot_of(alien)
	if was >= 0:
		_stars[was] = null
	else:
		_homes[id] = Vector4(alien.home.x, alien.home.y, alien.home.z, alien.home_yaw)
		_elbows[id] = alien.elbow
	var spot: StarSpot = spots[index]
	_stars[index] = alien
	_faced[index] = yaw
	_turns_from[index] = _turns()
	alien.home = spot.at
	alien.home_yaw = yaw
	alien.elbow = STAR_ELBOW
	alien.star = _style_for(alien, calm)
	crowd.split.near(alien)
	crowned.emit(alien, index)
	_cheer(alien, spot)


## How a new star dances: showing off, or (as the dice say, unless `calm`
## says) taking it easy.
func _style_for(alien: Alien, calm: Variant) -> DanceStyle:
	var easy: bool = _dice.randf() < CALM_CHANCE if calm == null else bool(calm)
	if easy:
		return DanceStyle.taking_it_easy(alien.style, _ranges)
	return DanceStyle.showing_off(alien.style, _ranges)


## `alien` is no star any more: its own spot is its home again, and its own
## dance its dance.
func _dethrone(alien: Alien, index: int) -> void:
	var id: int = alien.get_instance_id()
	if index >= 0 and index < _stars.size():
		_stars[index] = null
	alien.star = null
	if _homes.has(id):
		var own: Vector4 = _homes[id]
		alien.home = Vector3(own.x, own.y, own.z)
		alien.home_yaw = own.w
		alien.elbow = _elbows.get(id, crowd.plan.elbow(alien.home, alien.radius))
		_homes.erase(id)
		_elbows.erase(id)
	# Where the graphics card would draw it, if it went far: its own spot.
	crowd.far.home(alien)
	dethroned.emit(alien, index)


## A new star has come to spot `index`: the one there is flung off it into
## its audience (out over the dance floor from a spot at the stand, away
## from the newcomer from one in the hall), and walks home from wherever it
## lands.
func _bump(old: Alien, index: int, newcomer: Alien) -> void:
	var spot: StarSpot = spots[index]
	var standing: Vector3 = old.position
	# Into its audience: out over the dance floor from a spot at the stand
	# (a stage dive); from one in the hall, away from the newcomer.
	var away: Vector3 = Vector3(-sin(spot.facing), 0.0, -cos(spot.facing))
	var from: Vector3 = newcomer.position - spot.at
	from.y = 0.0
	if spot.round and from.length() > 0.1:
		away = -from
	away = away.normalized().rotated(Vector3.UP, _dice.randf_range(-BUMP_WIDE, BUMP_WIDE))
	_dethrone(old, index)
	var flung: Vector3 = away * BUMP.x + Vector3.UP * BUMP.y
	var spin: Vector3 = Vector3.UP.cross(away) * BUMP_SPIN
	if not crowd.knock(old, flung, spin, BUMP_DAZE):
		# No body to fling: it drops down and walks home.
		old.place(old.home, old.home_yaw, standing)


## The guests round a star that has just landed look at it.
func _cheer(star: Alien, spot: StarSpot) -> void:
	for guest: Alien in crowd.split.running:
		if guest == star or guest.star != null or not guest.on_its_feet():
			continue
		if spot.across(guest.position) > CHEER_WITHIN or _dice.randf() > CHEERS:
			continue
		guest.gaze.cheer(star)
