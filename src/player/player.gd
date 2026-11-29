class_name Player
extends CharacterBody3D
## The player: walks around the room, or stays at a piece of gear (seated at
## the booth, standing at an instrument).
##
## Steering is quick and plain: the velocity goes straight to where the keys
## point. What makes it look alive is the body (`PlayerBody`, a `Creature`),
## which works out its steps, its lean and its flailing arms from how this
## node moves.

## How fast the player walks, metres a second: `WALK_PACE`, which is
## `WALK_SPEED` unless it is tuned (`--tune`); the tests are written against
## the constant, so a pace that is liked is baked into `WALK_SPEED`.
const WALK_SPEED: float = 4.2
# gdlint: disable=class-variable-name,class-definitions-order
static var WALK_PACE: float = WALK_SPEED
## How fast the velocity gets to where the keys point, per second: speeding
## up, slowing down (a short slide), and in the air.
static var SPEED_UP: float = 11.0
static var SLOW_DOWN: float = 8.0
static var AIR_CONTROL: float = 3.0
static var TURN_SPEED: float = 11.0
## The world's gravity is the world's (`get_gravity()`, read every physics
## frame, so that it can be turned down for everything at once). This is how
## much harder than real it pulls on the player, to make a jump snappy.
static var GRAVITY_FEEL: float = 2.25
## However little gravity the world has left, the player is pulled down by at
## least this much (m/s2), so that a jump at no gravity at all still ends.
static var LEAST_PULL: float = 1.3
static var JUMP_SPEED: float = 6.5
## Letting go of jump on the way up cuts the jump short.
static var JUMP_CUT: float = 0.45
## A jump pressed this long before landing, or this long after walking off
## an edge, still counts.
static var JUMP_EARLY: float = 0.12
static var JUMP_LATE: float = 0.1
const RADIUS: float = 0.32
const HEIGHT: float = 1.5
## Carrying the heaviest thing there is, the player walks and jumps this
## much of their usual.
static var LADEN_PACE: float = 0.42
static var LADEN_JUMP: float = 0.5
## How hard the player can push a thing they walk into, in newtons, and the
## weight that stands on a thing they stand on, in kilograms.
static var PUSH: float = 280.0
static var WEIGHT: float = 45.0
## How hard a ball underfoot is squeezed out sideways, against that weight.
static var SLIP: float = 0.8
## A thing that flies into the player knocks them along: the lightest blow
## that is felt (kilograms times metres a second: a thrown chair, not a
## beach ball), how much more than the blow alone would (funny first), the
## most it may add to their speed, and how long until the next one counts.
static var BUMP_LEAST: float = 6.0
static var BUMP_BOOST: float = 1.6
static var BUMP_MOST: float = 3.4
static var BUMP_AGAIN: float = 0.3
## While the world is weightless (`Liftoff`): how high the feet float, what
## a press of jump adds and the fastest that gets them going up, and how
## much of the room's slow turn carries them along.
static var FLOAT_AT: float = 1.5
static var SWIM: float = 2.3
static var SWIM_FASTEST: float = 3.6
static var CARRIED: float = 0.6
# gdlint: enable=class-variable-name,class-definitions-order

## Direction the camera looks along, as a yaw. Movement input is relative to it.
var view_yaw: float = 0.0
## At a piece of gear, and not walking. On a seat or standing: see `sit`.
var seated: bool = false
var body: PlayerBody
## The player's hands on the things in the room.
var grabber: Grabber
## The weight of what is carried: 0 none, 1 the heaviest thing there is.
## `Grabber` sets it.
var burden: float = 0.0
## Winding up a throw: the body turns to where the camera looks.
var aiming: bool = false
## Weightless: lifted off the floor with everything else (`Liftoff`).
var afloat: bool = false

var _on_a_seat: bool = false
var _jump_wanted: float = 0.0
var _off_floor: float = 0.0
var _jumping: bool = false
## Standing on a thing, which may roll away at any moment.
var _on_a_thing: bool = false
## Where the player was when the last physics frame ended: somewhere else
## now, they were put there, and nothing known about the floor still holds.
var _left_at: Vector3 = Vector3.INF
## Physics frames left in which the player may not rest (see `_resting`).
var _restless: int = 0
## Physics frames left in which the things do not feel the player.
var _unfelt: int = 0
var _adrift: Adrift = Adrift.new()
var _bumped: float = 0.0


func _init() -> void:
	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = RADIUS
	shape.height = HEIGHT
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = HEIGHT / 2.0
	add_child(collider)
	collision_layer = Layers.PLAYER
	collision_mask = Layers.PLAYER_SEES
	# Only the room carries the player along or throws them off: a thing that
	# rolls under their feet does not.
	platform_floor_layers = Layers.WORLD
	platform_wall_layers = 0
	# As fast up and down a ramp as across the floor.
	floor_constant_speed = true
	body = PlayerBody.new()
	add_child(body)
	grabber = Grabber.new(self)
	add_child(grabber)
	_adrift.amount = 0.0
	body.add_motion(_adrift)
	Gravity.changed.connect(_on_gravity_changed)
	Liftoff.began.connect(_on_liftoff)
	Liftoff.pushed.connect(_on_push)
	Liftoff.ended.connect(_on_landing)


func _physics_process(delta: float) -> void:
	if _unfelt > 0:
		_unfelt -= 1
		if _unfelt == 0:
			collision_layer = Layers.PLAYER
	if seated:
		velocity = Vector3.ZERO
		body.airborne = false
		body.seated = _on_a_seat
		grabber.advance(delta)
		body.advance(delta)
		return

	var input: Vector2 = Input.get_vector(
		Controls.MOVE_LEFT, Controls.MOVE_RIGHT, Controls.MOVE_FORWARD, Controls.MOVE_BACK
	)
	var direction: Vector3 = Basis(Vector3.UP, view_yaw) * Vector3(input.x, 0.0, input.y)
	var target: Vector3 = direction * WALK_PACE * lerpf(1.0, LADEN_PACE, burden)
	var middle: Vector3 = global_position + Vector3(0.0, HEIGHT * 0.5, 0.0)
	# The moment lifts what is in the room's air: through a door out of it
	# the player comes down, and into it they go up.
	if Liftoff.up and afloat != Liftoff.lifts(middle):
		if afloat:
			afloat = false
		else:
			_on_liftoff()
	if afloat:
		# The room's slow turn carries them, unless they swim against it.
		target += Liftoff.turn_at(middle) * CARRIED
	_feel_blows(delta)
	var grounded: bool = is_on_floor()
	var rate: float = SPEED_UP if direction.length_squared() > 0.01 else SLOW_DOWN
	if not grounded:
		rate = AIR_CONTROL
	var blend: float = 1.0 - exp(-rate * delta)
	velocity.x = lerpf(velocity.x, target.x, blend)
	velocity.z = lerpf(velocity.z, target.z, blend)

	_off_floor = 0.0 if grounded else _off_floor + delta
	_jump_wanted -= delta
	if Input.is_action_just_pressed(Controls.JUMP):
		_jump_wanted = JUMP_EARLY
	if afloat:
		# No weight: the air holds them at their height, and jump swims up.
		velocity.y += Liftoff.pull(middle, velocity, FLOAT_AT + HEIGHT * 0.5).y * delta
		if _jump_wanted > 0.0:
			velocity.y = minf(velocity.y + SWIM, SWIM_FASTEST)
			_jump_wanted = 0.0
		_jumping = false
	elif grounded:
		_jumping = false
	else:
		velocity += _pull() * delta
	if afloat:
		pass
	elif _jump_wanted > 0.0 and _off_floor <= JUMP_LATE and not _jumping:
		velocity.y = JUMP_SPEED * lerpf(1.0, LADEN_JUMP, burden)
		_jump_wanted = 0.0
		_jumping = true
	elif _jumping and velocity.y > 0.0 and not Input.is_action_pressed(Controls.JUMP):
		velocity.y *= JUMP_CUT
		_jumping = false
	_restless = maxi(_restless - 1, 0)
	_weigh_down(grounded)
	# Pressed down onto a thing, the player would pin it to the floor.
	floor_snap_length = 0.0 if _on_a_thing else 0.1
	if _resting(direction):
		velocity = Vector3.ZERO
	else:
		var wanted: Vector3 = velocity
		move_and_slide()
		_shove(wanted, delta)

	if aiming or direction.length_squared() > 0.01:
		var facing: float = view_yaw if aiming else atan2(-direction.x, -direction.z)
		body.rotation.y = lerp_angle(body.rotation.y, facing, 1.0 - exp(-TURN_SPEED * delta))
	# A step off a kerb is not a fall: the legs only let go after a moment
	# in the air, or at once on a jump.
	body.airborne = not is_on_floor() and (_jumping or _off_floor > 0.08)
	body.seated = false
	_adrift.amount = move_toward(
		_adrift.amount, 1.0 if afloat and body.airborne else 0.0, delta * 2.0
	)
	grabber.advance(delta)
	body.advance(delta)
	_left_at = global_position


## Standing still on the floor with empty hands, the player's body is left
## exactly where it is. To the physics engine a body that is moved every
## frame, even by nothing, is a moving body, and every thing that touches it
## stays awake.
func _resting(direction: Vector3) -> bool:
	return (
		is_on_floor()
		and not afloat
		and global_position.is_equal_approx(_left_at)
		and not _on_a_thing
		and _unfelt == 0
		and _restless == 0
		and _jump_wanted <= 0.0
		and not aiming
		and not grabber.is_holding()
		and direction.length_squared() < 0.0001
		and velocity.length_squared() < 0.0004
	)


## A body at rest is not told that gravity changed.
func _on_gravity_changed(_level: float) -> void:
	_restless = 3


## The world has lost its weight: off the floor with everything else.
func _on_liftoff() -> void:
	if seated or not Liftoff.lifts(global_position + Vector3(0.0, HEIGHT * 0.5, 0.0)):
		return
	afloat = true
	velocity.y = maxf(velocity.y, lerpf(Liftoff.LIFT.x, Liftoff.LIFT.y, 0.5))


## A kick while up there.
func _on_push(strength: float) -> void:
	if afloat:
		velocity.y += Liftoff.PUSH * strength


func _on_landing() -> void:
	afloat = false


## A thing that flies into the player knocks them along, by its weight and
## how fast it came: a keg shoves them a step, a beach ball does nothing.
## The body does the rest by itself: it leans and flails as it does whenever
## it is moved suddenly.
func _feel_blows(delta: float) -> void:
	_bumped -= delta
	if _bumped > 0.0 or _unfelt > 0:
		return
	var low: Vector3 = global_position + Vector3(0.0, RADIUS, 0.0)
	for thing: Thing in Thing.loose:
		if thing.freeze or thing.sleeping or grabber.lets_through(thing):
			continue
		var coming: Vector3 = thing.linear_velocity - velocity
		if coming.length_squared() < 1.0:
			continue
		var at: Vector3 = thing.center() + coming * (delta * 2.0)
		var spine: Vector3 = (
			low + Vector3(0.0, clampf(at.y - low.y, 0.0, HEIGHT - RADIUS * 2.0), 0.0)
		)
		var from: Vector3 = at - spine
		var size: Vector3 = thing.kind.bounds.size
		var wide: float = minf(maxf(size.x, size.z) * 0.5, thing.kind.radius)
		if from.length() > RADIUS + wide + 0.04 or from.length() < 0.001:
			continue
		var closing: float = -coming.dot(from.normalized())
		var blow: float = thing.mass * closing
		if blow < BUMP_LEAST:
			continue
		var push: Vector3 = -from.normalized() * minf(blow / WEIGHT * BUMP_BOOST, BUMP_MOST)
		push.y = clampf(push.y, 0.0, 1.5) + minf(push.length() * 0.35, 1.2)
		velocity += push
		_bumped = BUMP_AGAIN
		_restless = 3
		return


## What pulls the player down: the world's gravity, made snappy, and never
## quite nothing.
func _pull() -> Vector3:
	var pull: Vector3 = get_gravity() * GRAVITY_FEEL
	if pull.length() < LEAST_PULL:
		return Vector3.DOWN * LEAST_PULL
	return pull


## A thing the player stands on feels their weight where they stand on it:
## a ball rolls out from under them, a chair tips. Not all of it on something
## light, which would be fired out from under them like a pip.
func _weigh_down(grounded: bool) -> void:
	_on_a_thing = false
	if not grounded:
		return
	var under: KinematicCollision3D = move_and_collide(Vector3.DOWN * 0.06, true)
	if under == null:
		return
	var thing: Thing = under.get_collider() as Thing
	if thing == null or thing.held:
		return
	_on_a_thing = true
	thing.sleeping = false
	var weight: float = minf(WEIGHT, thing.mass * 3.0 + 5.0) * get_gravity().length()
	var where: Vector3 = under.get_position() - thing.global_position
	thing.apply_force(Vector3.DOWN * weight, where)
	if thing.kind.round:
		# Nobody stands on a ball: it squirts out one way and they slide off
		# the other.
		var away: Vector3 = Vector3(-where.x, 0.0, -where.z)
		if away.length() < 0.02:
			away = body.global_transform.basis.z
		away = away.normalized()
		thing.apply_central_force(away * weight * SLIP)
		velocity -= away * SLIP * 0.1


## Push the things the player walked into, as hard as a person can and no
## harder: a chair is knocked along at walking speed, a bass bin creeps, and
## either way the player goes no faster than what they push.
func _shove(wanted: Vector3, delta: float) -> void:
	for index: int in get_slide_collision_count():
		var hit: KinematicCollision3D = get_slide_collision(index)
		var thing: Thing = hit.get_collider() as Thing
		if thing == null or thing.held:
			continue
		var into: Vector3 = -hit.get_normal()
		var where: Vector3 = hit.get_position() - thing.global_position
		into.y = 0.0
		if into.length_squared() < 0.01:
			continue
		into = into.normalized()
		var closing: float = wanted.dot(into) - thing.linear_velocity.dot(into)
		if closing <= 0.0:
			continue
		var push: float = minf(thing.mass * closing, PUSH * delta)
		thing.apply_impulse(into * push, where)
		# Held up by what they push: no faster than it now goes.
		var pace: float = thing.linear_velocity.dot(into) + push / thing.mass
		var mine: float = velocity.dot(into)
		velocity += into * (clampf(minf(wanted.dot(into), pace), 0.0, INF) - mine)


## Stop walking and settle at `seat`: a transform at floor level whose -Z is
## where to face. With `on_a_seat` false the player stands there instead of
## sitting, as at an instrument.
func sit(seat: Transform3D, on_a_seat: bool = true) -> void:
	seated = true
	afloat = false
	_on_a_seat = on_a_seat
	_jumping = false
	velocity = Vector3.ZERO
	_jump_to(seat)
	body.rotation.y = 0.0
	body.settle()


## Get up and stand at `spot`, keeping the direction the seat faced.
func stand(spot: Vector3) -> void:
	seated = false
	afloat = Liftoff.up and Liftoff.lifts(spot + Vector3(0.0, HEIGHT * 0.5, 0.0))
	body.rotation.y = global_rotation.y
	_jump_to(Transform3D(Basis.IDENTITY, spot))
	body.settle()


## Be somewhere else at once. To the physics engine a body that moves a
## metre in one frame is a body moving at sixty metres a second, and whatever
## it touched on the way would be hit like that: so for a few frames the
## things do not feel the player at all.
func _jump_to(place: Transform3D) -> void:
	collision_layer = 0
	_unfelt = 3
	global_transform = place
