class_name Gaze
extends CreatureMotion
## Where a guest's eyes go (iteration 9, package A: glances, not stares).
##
## Nobody stares at the player. Most of the time a guest looks at the stand
## (if it faces it), at the guests beside it (its friends: the nearest few,
## `Neighbours`; in the lobby, the others in its ring), now and then up at
## the lights, or about as it pleases (the creature's own wander). Each for a
## while, chosen on a timer, the eyes drifting a little within it. They snap
## from one to the next and the head follows on its spring: Big Walk's snap,
## not a slow pan. A friend looked at may look back.
##
## The player gets glances: the head snaps to them, holds a moment
## (`GLANCE_FOR`) and snaps away, and does not glance again for a while
## (`GLANCE_AGAIN`). The closer they are, the more in front, the faster they
## move, the likelier. With a glance the head cocks or gives a little nod.
## Pushed aside by them, or hit by something, it looks longer (`BUMP_FOR`),
## mouth open: at the player if they are near, else where the blow came
## from. The lobby's guests never glance; a bump they still look round at.
##
## Since package D a star on a star spot (`StarSpots`) is something to look
## at too: the guests round it look up at it now and then, the nearer and
## the more in front of them the likelier (`STAR_LOOKS`), and as it lands
## those round it turn to it, mouths open (`cheer`). A star itself looks
## out over its audience, at the lights and at the guests below it.
##
## Only near aliens have eyes that go anywhere: `Alien` runs this from its
## update while it is its own to move (`update`), and tells it what happens
## (`saw`, `lost`, `bumped`, `jolted`, `got_up`). Far ones are danced on the
## graphics card, looking about as they please, as before; one that comes
## near starts by looking about (`calm_down`), so nothing snaps at the line.
## Without a crowd round it (the line-up) it only looks about.
##
## It is a `CreatureMotion` as well, for what a look does to the head on top
## of where it points: the cock or the nod, the open mouth, a blink as the
## eyes leave the player. Every number below is a first guess, to be tuned.

enum Target { ABOUT, STAGE, FRIEND, LIGHTS, PLAYER, BLOW, STAR }
enum Gesture { NONE, TILT, NOD, GASP }

# gdlint: disable=class-variable-name
# --- the player ---
## Glances at the player a second, at most: with them right in front of it,
## as close as `GLANCE_CLOSE` (metres, from its middle) or closer, walking
## past at `GLANCE_FAST` (metres a second) or faster.
static var GLANCE_RATE: float = 1.5
static var GLANCE_CLOSE: float = 0.8
static var GLANCE_FAST: float = 3.0
## How much of that is left with the player behind it, at the edge of what it
## notices (`Alien.LOOKS_WITHIN`), and standing still. In between, the
## nearness counts squared: the ones right beside them glance, a few metres
## off hardly.
static var GLANCE_BEHIND: float = 0.08
static var GLANCE_FAR: float = 0.06
static var GLANCE_STILL: float = 0.5
## How long a glance holds, and how long before the next may come, seconds.
static var GLANCE_FOR: Vector2 = Vector2(0.3, 1.0)
static var GLANCE_AGAIN: Vector2 = Vector2(20.0, 45.0)
## Just come near, or put somewhere: no glance for this long.
static var GLANCE_SETTLE: float = 1.0
## What a glance does with the head (the chances of a cock and a nod; the
## rest neither), how far it cocks it, and how far the chin comes up.
static var GESTURES: Vector2 = Vector2(0.35, 0.3)
static var GLANCE_TILT: float = 0.22
static var GLANCE_NOD: float = 0.3
static var NOD_TIME: float = 0.35
## Pushed aside by the player: how likely that it looks at them, for how
## long, and how long before another push counts. How far its mouth drops.
static var BUMP_LOOKS: float = 0.75
static var BUMP_FOR: Vector2 = Vector2(1.0, 2.0)
static var BUMP_AGAIN: float = 6.0
static var BUMP_MOUTH: float = 0.5
## Hit by something with the player near: how likely it blames them (looks at
## them); otherwise it looks where the blow came from, for this long.
static var BLAMES: float = 0.7
static var BLOW_FOR: Vector2 = Vector2(0.6, 1.3)
## How fast a gesture comes and goes (of all of it, a second), how likely a
## blink as the eyes leave the player, and how long one takes.
static var GESTURE_IN: float = 9.0
static var GESTURE_OUT: float = 5.0
static var BLINKS_AWAY: float = 0.5
static var BLINK_TIME: float = 0.14

# --- everything else ---
## What it looks at otherwise, as shares of (the stand, its friends, the
## lights, about as it pleases): for one that faces the stand (within
## `FACES_STAGE` radians), for one turned another way, and for one standing
## in a ring in the lobby (whose "stand" is the middle of its ring).
static var FACES_STAGE: float = 0.9
static var MIX_FACING: Vector4 = Vector4(0.45, 0.25, 0.08, 0.22)
static var MIX_TURNED: Vector4 = Vector4(0.08, 0.45, 0.12, 0.35)
static var MIX_RING: Vector4 = Vector4(0.08, 0.72, 0.0, 0.2)
## For one dancing in a ring of friends in the hall (or a pair in the dance
## floor's back rows), facing the ring's middle.
static var MIX_FRIENDS: Vector4 = Vector4(0.1, 0.55, 0.1, 0.25)
## A star (package D): how likely a look goes to the nearest star within
## `STAR_SEEN` metres, if it is in front of the guest (within `STAR_FRONT`
## radians of where it faces): from `STAR_LOOKS.x` at that distance to
## `STAR_LOOKS.y` right by its platform; and how long such a look holds, and
## one as it lands (`cheer`).
static var STAR_SEEN: float = 11.0
static var STAR_FRONT: float = 1.4
static var STAR_LOOKS: Vector2 = Vector2(0.12, 0.55)
static var STAR_FOR: Vector2 = Vector2(1.5, 4.0)
static var CHEER_FOR: Vector2 = Vector2(1.2, 2.6)
## What a star looks at up there: (out over its audience, the guests below
## it, the lights), as shares.
static var MIX_STAR: Vector3 = Vector3(0.55, 0.25, 0.2)
## How long each holds, seconds; and the first look about of one just come
## near.
static var STAGE_FOR: Vector2 = Vector2(2.5, 7.0)
static var FRIEND_FOR: Vector2 = Vector2(2.0, 5.0)
static var LIGHTS_FOR: Vector2 = Vector2(1.2, 3.0)
static var ABOUT_FOR: Vector2 = Vector2(1.5, 4.0)
static var CALM_FOR: Vector2 = Vector2(0.5, 2.5)
## How likely a friend looked at looks back, and holds it as long.
static var LOOK_BACK: float = 0.5
## Who its friends are: the nearest so many within so many metres of its
## spot, or of its ring (`RING_WITHIN`: a ring of friends in the hall, a
## group in the lobby), and where on them a face is, of their height.
static var FRIENDS: int = 3
static var FRIENDS_WITHIN: float = 2.4
static var RING_WITHIN: float = 4.0
static var FACE: float = 0.85
## Within one thing, the eyes move on every so often (seconds), by up to so
## far: along the stand (metres across, up, deep), over a face, round the
## lights.
static var DRIFT_EVERY: Vector2 = Vector2(0.6, 2.0)
static var STAGE_DRIFT: Vector3 = Vector3(3.0, 0.5, 0.5)
static var RING_DRIFT: Vector3 = Vector3(0.4, 0.2, 0.4)
static var FACE_DRIFT: float = 0.12
static var LIGHTS_DRIFT: float = 1.5
## The lights: this high over its feet and this far ahead, swinging from
## side to side this far (radians) once a bar, with the moving lights.
static var LIGHTS_UP: float = 7.0
static var LIGHTS_AHEAD: float = 3.0
static var LIGHTS_SWEEP: float = 0.8
# gdlint: enable=class-variable-name

## What it is looking at right now.
var target: Target = Target.ABOUT
## Whether its eyes are on the player right now: a glance, or a look after a
## bump.
var on_player: bool:
	get:
		return target == Target.PLAYER

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Seconds left on what it looks at; before it may glance again; before
## another push counts; before it may glance at all.
var _hold: float = 0.0
var _again: float = 0.0
var _bump_again: float = 0.0
var _settle: float = 0.0
## The friend looked at (an `Alien`, or what is left of one that was freed),
## and its friends, found for its spot as it was then; the star looked at.
var _friend: Variant = null
var _star: Variant = null
var _friends: Array = []
var _friends_for: Vector3 = Vector3.INF
## Where the player was last seen and how fast they moved (in the space the
## alien stands in), and whether they are near enough to be noticed.
var _player: Vector3 = Vector3.ZERO
var _player_near: bool = false
## Where on what it looks at, as an offset, and when it moves on.
var _drift: Vector3 = Vector3.ZERO
var _drift_in: float = 0.0
## Where a blow came from, in the space the alien stands in.
var _blow: Vector3 = Vector3.ZERO
## The gesture of this look, how far in it is (0 to 1), which side, and
## seconds since it began; a blink going (0 to 1) or not (below 0).
var _gesture: Gesture = Gesture.NONE
var _gestured: float = 0.0
var _side: float = 1.0
var _since: float = 0.0
var _blink: float = -1.0
var _lights_phase: float = 0.0
## Its crowd (null without one), whether it stands in a ring, and the
## crowd's place in the world: found once after every `calm_down`.
var _crowd: Crowd = null
var _ring: bool = false
var _friended: bool = false
var _world: Transform3D = Transform3D.IDENTITY
var _known: bool = false


func _init(from_seed: int) -> void:
	_rng.seed = from_seed * 6151 + 29
	_lights_phase = _rng.randf_range(0.0, TAU)
	calm_down()


## Just come near, or put somewhere new: it starts by looking about, for a
## moment, and does not glance at once.
func calm_down() -> void:
	target = Target.ABOUT
	_hold = _rng.randf_range(CALM_FOR.x, CALM_FOR.y)
	_settle = GLANCE_SETTLE
	_friend = null
	_star = null
	_friends_for = Vector3.INF
	_gestured = 0.0
	_blink = -1.0
	_known = false


## The player is near: at `who`, moving at `moving` (in the space the alien
## stands in). Perhaps a glance.
func saw(alien: Alien, who: Vector3, moving: Vector3) -> void:
	_player = who
	var to: Vector3 = who - alien.position
	to.y = 0.0
	var gap: float = to.length()
	_player_near = gap < Alien.LOOKS_WITHIN
	if not _player_near:
		if target == Target.PLAYER:
			_look_away()
		return
	if target == Target.PLAYER or _again > 0.0 or _settle > 0.0:
		return
	# Carried, tumbling or getting up it has other things on its mind; in a
	# ring in the lobby it never glances.
	if alien.mode != Alien.Mode.OWN or _in_ring(alien):
		return
	var ahead: Vector3 = Vector3(-sin(alien.rotation.y), 0.0, -cos(alien.rotation.y))
	var front: float = lerpf(
		GLANCE_BEHIND, 1.0, smoothstep(-0.2, 0.8, ahead.dot(to / maxf(gap, 0.01)))
	)
	var near: float = clampf(
		(Alien.LOOKS_WITHIN - gap) / (Alien.LOOKS_WITHIN - GLANCE_CLOSE), 0.0, 1.0
	)
	var close: float = lerpf(GLANCE_FAR, 1.0, near * near)
	var pace: float = Vector2(moving.x, moving.z).length()
	var stir: float = lerpf(GLANCE_STILL, 1.0, clampf(pace / GLANCE_FAST, 0.0, 1.0))
	var rate: float = GLANCE_RATE * front * close * stir
	if _rng.randf() < 1.0 - exp(-rate * alien.waited):
		_look_at_player(_rng.randf_range(GLANCE_FOR.x, GLANCE_FOR.y), false)


## The player is not near any more.
func lost() -> void:
	_player_near = false
	if target == Target.PLAYER:
		_look_away()


## The player has walked into it and pushed it aside: perhaps a long look.
func bumped() -> void:
	if _bump_again > 0.0:
		return
	_bump_again = BUMP_AGAIN
	if _rng.randf() < BUMP_LOOKS:
		_look_at_player(_rng.randf_range(BUMP_FOR.x, BUMP_FOR.y), true)


## Something hit it from `from` (a point in the space it stands in): a look
## at the player if they are near and it blames them, else at where the blow
## came from.
func jolted(from: Vector3) -> void:
	if target == Target.PLAYER or target == Target.BLOW:
		return
	if _player_near and _rng.randf() < BLAMES:
		_look_at_player(_rng.randf_range(BUMP_FOR.x, BUMP_FOR.y), true)
		return
	_begin(Target.BLOW, _rng.randf_range(BLOW_FOR.x, BLOW_FOR.y))
	_blow = from
	_gesture = Gesture.GASP
	_gestured = 0.0
	_since = 0.0
	_side = 1.0 if _rng.randf() < 0.5 else -1.0


## Up on its feet after being knocked over or thrown: if the player is near,
## a long look at them.
func got_up() -> void:
	calm_down()
	_settle = 0.0
	if _player_near:
		_look_at_player(_rng.randf_range(BUMP_FOR.x, BUMP_FOR.y), true)


## The music has stopped: it looks at the stand for `seconds`, wondering
## where it went (unless its eyes are on the player).
func wonder(seconds: float) -> void:
	if target != Target.PLAYER:
		_begin(Target.STAGE, seconds)


## A star has just landed near it: it looks up at it, mouth open, unless its
## eyes are on the player or on a blow.
func cheer(star: Alien) -> void:
	if target == Target.PLAYER or target == Target.BLOW:
		return
	_begin(Target.STAR, _rng.randf_range(CHEER_FOR.x, CHEER_FOR.y))
	_star = star
	_gesture = Gesture.GASP
	_gestured = 0.0
	_since = 0.0
	_side = 1.0 if _rng.randf() < 0.5 else -1.0


## A friend looks at it: it may look back, as long.
func look_back(at: Alien, seconds: float) -> void:
	if target == Target.PLAYER or target == Target.BLOW or _rng.randf() >= LOOK_BACK:
		return
	_begin(Target.FRIEND, seconds * _rng.randf_range(0.8, 1.1))
	_friend = at


## Once an update, while it is its own to move: on with the timers, a new
## thing to look at when the last has had its time, and the head and eyes
## pointed at it.
func update(alien: Alien, delta: float) -> void:
	_again -= delta
	_bump_again -= delta
	_settle -= delta
	_hold -= delta
	_in_ring(alien)
	var crowd: Crowd = _crowd
	if crowd == null:
		if target != Target.ABOUT:
			target = Target.ABOUT
			alien.look_around()
		return
	if _hold <= 0.0:
		if target == Target.PLAYER:
			_look_away()
		else:
			_choose(alien, crowd)
	_drift_in -= delta
	if _drift_in <= 0.0:
		_drift_in = _rng.randf_range(DRIFT_EVERY.x, DRIFT_EVERY.y)
		_drift = Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), 0.0)
		_drift.z = _rng.randf_range(-1.0, 1.0)
	var at: Vector3 = Vector3.INF
	match target:
		Target.STAGE:
			at = alien.stage + _drift * (RING_DRIFT if _ring else STAGE_DRIFT)
		Target.FRIEND:
			if is_instance_valid(_friend):
				var friend: Alien = _friend
				at = (friend.position + Vector3(0.0, friend.tall * FACE, 0.0) + _drift * FACE_DRIFT)
			else:
				_hold = 0.0
		Target.LIGHTS:
			var sweep: float = (
				sin(DanceClock.now().beat * TAU / DanceClock.BEATS_A_BAR + _lights_phase)
				* LIGHTS_SWEEP
			)
			var yaw: float = alien.home_yaw + sweep
			at = (
				alien.position
				+ Vector3(-sin(yaw) * LIGHTS_AHEAD, LIGHTS_UP, -cos(yaw) * LIGHTS_AHEAD)
				+ _drift * LIGHTS_DRIFT
			)
		Target.PLAYER:
			at = _player + Vector3(0.0, Alien.EYE_LEVEL, 0.0)
		Target.BLOW:
			at = _blow
		Target.STAR:
			if is_instance_valid(_star) and (_star as Alien).star != null:
				var star: Alien = _star
				at = star.position + Vector3(0.0, star.tall * FACE, 0.0) + _drift * FACE_DRIFT
			else:
				_hold = 0.0
	if at == Vector3.INF:
		if alien.watching:
			alien.look_around()
		return
	alien.watch(_world * at)


## What a look does to the head on top of where it points.
func apply(pose: CreaturePose, _creature: Creature, delta: float) -> void:
	_since += delta
	var wanted: float = 0.0
	if target == Target.PLAYER or target == Target.BLOW:
		wanted = 1.0
	elif target == Target.STAR and _gesture == Gesture.GASP:
		wanted = 1.0
	if _gestured != wanted:
		_gestured = move_toward(
			_gestured, wanted, delta * (GESTURE_IN if wanted > _gestured else GESTURE_OUT)
		)
	var size: float = _gestured * amount
	if size > 0.0:
		match _gesture:
			Gesture.TILT:
				pose.tilt += _side * GLANCE_TILT * size
			Gesture.NOD:
				pose.nod -= GLANCE_NOD * size * sin(clampf(_since / NOD_TIME, 0.0, 1.0) * PI)
			Gesture.GASP:
				pose.mouth += BUMP_MOUTH * size
				pose.tilt += _side * GLANCE_TILT * 0.5 * size
	if _blink >= 0.0:
		_blink += delta / BLINK_TIME
		pose.lids = maxf(pose.lids, sin(minf(_blink, 1.0) * PI))
		if _blink >= 1.0:
			_blink = -1.0


## Eyes on something new, for `seconds`. (What a look at the player or a
## blow does to the head is said where it is begun: a gesture still going
## from the last look fades out as it was.)
func _begin(what: Target, seconds: float) -> void:
	target = what
	_hold = seconds
	_drift = Vector3.ZERO
	_drift_in = _rng.randf_range(DRIFT_EVERY.x, DRIFT_EVERY.y)


## A snap to the player, held `seconds`; `bump` makes it a long look with the
## mouth open, a glance one with a cock of the head or a nod, perhaps.
func _look_at_player(seconds: float, bump: bool) -> void:
	_begin(Target.PLAYER, seconds)
	_again = _rng.randf_range(GLANCE_AGAIN.x, GLANCE_AGAIN.y)
	_settle = 0.0
	_gesture = Gesture.NONE
	var dice: float = _rng.randf()
	if bump:
		_gesture = Gesture.GASP
	elif dice < GESTURES.x:
		_gesture = Gesture.TILT
	elif dice < GESTURES.x + GESTURES.y:
		_gesture = Gesture.NOD
	_gestured = 0.0
	_since = 0.0
	_side = 1.0 if _rng.randf() < 0.5 else -1.0


## Off the player and onto something else, with a blink, perhaps.
func _look_away() -> void:
	if _rng.randf() < BLINKS_AWAY:
		_blink = 0.0
	_begin(Target.ABOUT, _rng.randf_range(ABOUT_FOR.x, ABOUT_FOR.y) * 0.5)


## Something new to look at, by the mix for where it stands and which way it
## faces; a star up there, or the star in front of it, first.
func _choose(alien: Alien, crowd: Crowd) -> void:
	if alien.star != null:
		_up_there(alien, crowd)
		return
	if _watch_a_star(alien, crowd):
		return
	var ringed: bool = _ring
	var mix: Vector4 = MIX_RING
	if _friended:
		mix = MIX_FRIENDS
	elif not ringed:
		mix = MIX_TURNED
		if alien.stage.is_finite():
			var to: Vector3 = alien.stage - alien.home
			if absf(angle_difference(alien.home_yaw, atan2(-to.x, -to.z))) < FACES_STAGE:
				mix = MIX_FACING
	if not alien.stage.is_finite():
		mix.x = 0.0
	var friends: Array = _friends_of(alien, crowd, ringed or _friended)
	if friends.is_empty():
		mix.y = 0.0
	var dice: float = _rng.randf() * (mix.x + mix.y + mix.z + mix.w)
	if dice < mix.x:
		_begin(Target.STAGE, _rng.randf_range(STAGE_FOR.x, STAGE_FOR.y))
	elif dice < mix.x + mix.y:
		var friend: Alien = friends[_rng.randi() % friends.size()]
		_begin(Target.FRIEND, _rng.randf_range(FRIEND_FOR.x, FRIEND_FOR.y))
		_friend = friend
		# One in a ring of friends looks back only at one of its ring.
		var book: Neighbours = Neighbours.of(crowd)
		var theirs: Vector3 = book.ring_of(friend)
		var same: bool = not theirs.is_finite() or theirs == book.ring_of(alien)
		if friend.built and friend.on_its_feet() and same:
			friend.gaze.look_back(alien, _hold)
	elif dice < mix.x + mix.y + mix.z:
		_begin(Target.LIGHTS, _rng.randf_range(LIGHTS_FOR.x, LIGHTS_FOR.y))
	else:
		_begin(Target.ABOUT, _rng.randf_range(ABOUT_FOR.x, ABOUT_FOR.y))


## A star looks out over its audience, at the guests below it, at the
## lights (`MIX_STAR`).
func _up_there(alien: Alien, crowd: Crowd) -> void:
	var dice: float = _rng.randf() * (MIX_STAR.x + MIX_STAR.y + MIX_STAR.z)
	var below: Array = []
	if dice >= MIX_STAR.x and dice < MIX_STAR.x + MIX_STAR.y:
		below = Neighbours.of(crowd).nearest(alien, FRIENDS * 2, RING_WITHIN)
	if not below.is_empty():
		_begin(Target.FRIEND, _rng.randf_range(FRIEND_FOR.x, FRIEND_FOR.y) * 0.6)
		_friend = below[_rng.randi() % below.size()]
	elif dice >= MIX_STAR.x + MIX_STAR.y:
		_begin(Target.LIGHTS, _rng.randf_range(LIGHTS_FOR.x, LIGHTS_FOR.y))
	else:
		_begin(Target.ABOUT, _rng.randf_range(ABOUT_FOR.x, ABOUT_FOR.y))


## Perhaps a look at the nearest star, if one is in front of it: the likelier
## the nearer. Whether it looks.
func _watch_a_star(alien: Alien, crowd: Crowd) -> bool:
	if crowd.stars == null or crowd.stars.shining() == 0 or _ring:
		return false
	var star: Alien = crowd.stars.nearest_star(alien.position, STAR_SEEN)
	if star == null or star == alien:
		return false
	var to: Vector3 = star.position - alien.position
	if absf(angle_difference(alien.home_yaw, atan2(-to.x, -to.z))) > STAR_FRONT:
		return false
	var near: float = 1.0 - clampf(Vector2(to.x, to.z).length() / STAR_SEEN, 0.0, 1.0)
	if _rng.randf() >= lerpf(STAR_LOOKS.x, STAR_LOOKS.y, near * near):
		return false
	_begin(Target.STAR, _rng.randf_range(STAR_FOR.x, STAR_FOR.y))
	_star = star
	_gesture = Gesture.NONE
	return true


## Whether it stands in a ring with a middle of its own (the lobby's
## groups): its "stand" is not the crowd's. Found with its crowd once after
## every `calm_down`.
func _in_ring(alien: Alien) -> bool:
	if not _known:
		_known = true
		_crowd = alien.get_parent() as Crowd
		_ring = _crowd != null and alien.stage != _crowd.stage
		_friended = _crowd != null and Neighbours.of(_crowd).ring_of(alien).is_finite()
		_world = _crowd.global_transform if _crowd != null else Transform3D.IDENTITY
	return _ring


## Its friends, found again if it has moved to another spot since, or one of
## them has gone.
func _friends_of(alien: Alien, crowd: Crowd, ringed: bool) -> Array:
	var fresh: bool = _friends_for == alien.home
	for friend: Variant in _friends:
		if not is_instance_valid(friend):
			fresh = false
	if not fresh:
		_friends_for = alien.home
		var within: float = RING_WITHIN if ringed else FRIENDS_WITHIN
		_friends = Neighbours.of(crowd).nearest(alien, FRIENDS, within)
	return _friends
