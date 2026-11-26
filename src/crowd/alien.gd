class_name Alien
extends Creature
## A guest: a random `Creature` with a dance of its own, both from one seed,
## and a spot on the floor that is its own.
##
## It dances while the music plays (`Dance`, from its `DanceStyle`), jumps
## and turns when its dance says so, stands about and shuffles when the music
## stops, looks at whoever comes near and steps out of their way, and goes
## back to its spot afterwards.
##
## It does not run itself. Whoever owns it (the `Crowd`) calls `update` as
## often as it deserves: every frame when it is near, less when it is far
## away or out of sight. On its own, in a test or the line-up, call
## `update(delta)` every frame.
##
## It has no physics body: the crowd lends one to the few aliens that are
## near enough to something to need it.

## How close someone has to be for it to look at them, and how far from its
## own edge it likes them to stay.
const LOOKS_WITHIN: float = 3.6
## How high the face of whoever it looks at is.
const EYE_LEVEL: float = 1.15
const SPACE: float = 0.62
## How far it will go out of someone's way, how fast it goes, and how long
## after they have gone, and how fast, it comes back.
const ASIDE_FURTHEST: float = 1.2
const ASIDE_SPEED: float = 3.0
const BACK_AFTER: float = 0.7
const BACK_SPEED: float = 1.1
## With the music stopped: how far it wanders from its spot, how far it
## turns, how fast it goes and how long it stays.
const SHUFFLE_REACH: float = 0.3
const SHUFFLE_TURN: float = 0.7
const SHUFFLE_SPEED: float = 0.5
const SHUFFLE_EVERY: Vector2 = Vector2(2.5, 8.0)
## When the music stops it looks at where it came from (`stage`), after this
## long and for this long.
const WONDER_AFTER: Vector2 = Vector2(0.2, 1.4)
const WONDER_FOR: Vector2 = Vector2(1.5, 3.5)
const TURN_SPEED: float = 9.0
const FADE_SPEED: float = 5.0

var style: DanceStyle
var dance: Dance
## Its spot, and which way it faces there.
var home: Vector3
var home_yaw: float = 0.0
## Where the music comes from, if anywhere: it looks there when it stops.
var stage: Vector3 = Vector3.INF
## How wide and how tall it is, for whatever must not walk or look through
## it.
var radius: float
var tall: float

## For the crowd: how long since it was last updated and how often it is to
## be, whether someone is near enough to be noticed, and the body it has
## been lent.
var waited: float = 0.0
var interval: float = 0.0
var aware: bool = false
var body: PhysicsBody3D = null

var _offset: Vector3
var _rest: Vector3
var _avoid: Vector3
var _crowded: float = 100.0
var _lift: float = 0.0
var _yaw: float = 0.0
var _facing: float = 0.0
var _turned: float = 0.0
var _idle_turn: float = 0.0
var _idle_in: float = 0.0
var _was_playing: bool = true
var _wonder_in: float = -1.0
var _wonder_for: float = -1.0
var _fade: float = 1.0
var _fade_goal: float = 1.0
## Every part of it that is drawn, found the first time it fades.
var _parts: Array[Node] = []


func _init(from_seed: int) -> void:
	super(CreatureMaker.random(from_seed))
	self_driven = false
	style = DanceStyle.random(from_seed)
	dance = Dance.new(style, recipe)
	add_motion(dance)
	var widest: float = 0.0
	for segment: CreatureRecipe.Segment in recipe.segments:
		widest = maxf(widest, maxf(segment.size.x, segment.size.z))
	# It takes the crowd's glow on top of its own: one number for everybody
	# (the shader global `crowd_glow`), which the crowd sets once a frame.
	for part: GeometryInstance3D in _glowing:
		part.set_instance_shader_parameter(CreatureParts.SHINE, 1.0)
	radius = clampf(widest * 0.42, 0.16, 0.42)
	tall = recipe.height()
	_idle_in = _rng.randf_range(SHUFFLE_EVERY.x, SHUFFLE_EVERY.y)


## Put it on its spot, facing `yaw`.
func place(at: Vector3, yaw: float) -> void:
	home = at
	home_yaw = yaw
	_yaw = yaw
	_facing = yaw
	_offset = Vector3.ZERO
	_rest = Vector3.ZERO
	position = at
	rotation.y = yaw
	settle()


## Someone is near, at `who` and moving at `moving`, both in the space the
## alien stands in (its parent's): look at them, and step aside if they are
## too close.
func notice(who: Vector3, moving: Vector3) -> void:
	var to: Vector3 = position - who
	to.y = 0.0
	var gap: float = to.length()
	if gap < LOOKS_WITHIN:
		var face: Vector3 = who + Vector3(0.0, EYE_LEVEL, 0.0)
		var parent: Node3D = get_parent_node_3d()
		watch(parent.to_global(face) if parent != null else face)
		_wonder_for = -1.0
	else:
		look_around()
	var space: float = radius + SPACE
	if gap >= space:
		return
	var away: Vector3 = to / gap if gap > 0.01 else Vector3(sin(_yaw), 0.0, cos(_yaw))
	var pace: float = Vector2(moving.x, moving.z).length()
	if pace > 0.5:
		# Out of their path, not along it ahead of them.
		var heading: Vector3 = Vector3(moving.x, 0.0, moving.z) / pace
		var beside: Vector3 = away - heading * away.dot(heading)
		if beside.length() < 0.15:
			beside = heading.cross(Vector3.UP) * style.way
		away = (away * 0.35 + beside.normalized() * 0.65).normalized()
	_avoid = (_offset + away * (space - gap + 0.25)).limit_length(ASIDE_FURTHEST)
	_crowded = 0.0


## Nobody is near any more.
func forget() -> void:
	look_around()


## How much of it is to be there: the crowd makes it see-through when it
## stands between the camera and the player.
func fade_to(amount: float) -> void:
	_fade_goal = amount


## How much of it is there right now, 0 to 1.
func faded() -> float:
	return _fade


## How far it is from its spot right now, across the floor.
func strayed() -> float:
	return Vector2(_offset.x, _offset.z).length()


## Whether it is off the floor in a jump.
func leaping() -> bool:
	return _lift > 0.0


## Move it on by `delta` seconds: where it stands, its jumps and turns, and
## then the body.
func update(delta: float) -> void:
	delta = minf(delta, 0.25)
	var playing: bool = DanceClock.now().playing
	if playing != _was_playing:
		_was_playing = playing
		_rest = Vector3.ZERO
		_idle_turn = 0.0
		if not playing and stage != Vector3.INF:
			_wonder_in = _rng.randf_range(WONDER_AFTER.x, WONDER_AFTER.y)
	if not playing:
		_idle(delta)

	# Out of the way at once, back in its own time.
	_crowded += delta
	var goal: Vector3 = _avoid if _crowded < BACK_AFTER else _rest
	if _offset != goal:
		var pace: float = SHUFFLE_SPEED
		if _crowded < BACK_AFTER:
			pace = ASIDE_SPEED
		elif playing or _offset.distance_to(goal) > SHUFFLE_REACH * 2.5:
			pace = BACK_SPEED
		_offset = _offset.move_toward(goal, pace * delta)

	# A jump, and whatever turning its dance asks for. A spin in the air is
	# followed exactly; anything else it turns to in its own time.
	var up: float = 0.0
	if dance.leap >= 0.0:
		up = 4.0 * dance.leap * (1.0 - dance.leap) * dance.leap_height
		_turned = dance.turn
	else:
		_turned = wrapf(_turned, -PI, PI)
		_turned = lerpf(_turned, dance.turn, 1.0 - exp(-TURN_SPEED * delta))
	_lift = up
	airborne = up > 0.0
	_yaw = lerp_angle(_yaw, home_yaw + _idle_turn, 1.0 - exp(-TURN_SPEED * 0.5 * delta))
	# Only when they have changed: moving a node tells every part of it.
	var at: Vector3 = home + _offset + Vector3(0.0, up, 0.0)
	if at != position:
		position = at
	var facing: float = _yaw + _turned
	if absf(facing - _facing) > 0.0005:
		_facing = facing
		rotation.y = facing

	if _fade != _fade_goal:
		_fade = move_toward(_fade, _fade_goal, FADE_SPEED * delta)
		# Below 1 the shaders draw it full of holes, and what is behind it
		# shows through.
		if _parts.is_empty():
			_parts = find_children("*", "GeometryInstance3D", true, false)
		for part: GeometryInstance3D in _parts:
			part.set_instance_shader_parameter(CreatureParts.FADE, _fade)
	advance(delta)


## With the music stopped: wonder where it went, then stand about, shift to
## another foot's width of floor now and then, turn a little.
func _idle(delta: float) -> void:
	if _wonder_in >= 0.0:
		_wonder_in -= delta
		if _wonder_in < 0.0:
			watch(stage)
			_wonder_for = _rng.randf_range(WONDER_FOR.x, WONDER_FOR.y)
	elif _wonder_for >= 0.0:
		_wonder_for -= delta
		if _wonder_for < 0.0:
			look_around()
	_idle_in -= delta
	if _idle_in > 0.0:
		return
	_idle_in = _rng.randf_range(SHUFFLE_EVERY.x, SHUFFLE_EVERY.y)
	_rest = Vector3(
		_rng.randf_range(-SHUFFLE_REACH, SHUFFLE_REACH),
		0.0,
		_rng.randf_range(-SHUFFLE_REACH, SHUFFLE_REACH)
	)
	_idle_turn = _rng.randf_range(-SHUFFLE_TURN, SHUFFLE_TURN)
