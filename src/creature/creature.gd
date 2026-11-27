class_name Creature
extends Node3D
## A creature built from a `CreatureRecipe` out of blobs, noodles and eyes,
## and animated in code. The player and every alien are one of these.
##
## It stands on its origin and faces -Z. Move and turn the node however you
## like (a `CharacterBody3D` parent, a tween, by hand) and the creature works
## out the rest from how its origin moved: the feet plant on the floor and
## step to keep up, the body leans into speeding up, braking and turning, the
## arms swing and trail behind, everything squashes, bounces and settles. It
## is never still: it breathes, shifts, looks around and blinks.
##
## What its owner may tell it:
## - `airborne`: it is off the floor (a jump, a fall, floating);
## - `seated` and `seat_height`: it is sitting on something;
## - `treadmill`: walk on the spot, as if moving at this velocity;
## - `watch(point)`: look at something; `look_around()` to stop;
## - `reach(hand, point)`: send a hand to a point in the world, the arm
##   stretching as far as it must; `release(hand)` lets it swing again;
##   `hold(hand, point)` puts it there at once, for a hand that carries;
## - `add_motion(motion)`: layer a `CreatureMotion` (a dance) on top.
##
## It animates itself every frame. Something that moves it in physics frames
## (the player) sets `self_driven` to false and calls `advance` itself, so
## that the body and what moves it stay in step.

## Longer frames than this are animated as if they were this long: the
## springs below fall over on a long step.
const MAX_DELTA: float = 1.0 / 30.0
## A creature that is not `fine` is far away and run less often: it may take
## steps this long. Its springs are sloppier for it, which nobody can see
## from there, and the fastest of them (a reaching hand) is slowed to bear
## it.
const MAX_DELTA_COARSE: float = 1.0 / 15.0
## Moved further than this in one frame, it was put somewhere, not walked.
const TELEPORT: float = 2.0

# --- walking ---
## The speed at which `walk` reaches 1.
const WALK_FULL: float = 3.0
## Moving or turning faster than this, the legs keep stepping.
const MOVING: float = 0.3
const TURNING: float = 1.4
## Steps a leg takes in a second, standing and at `CADENCE_SPEED`, for a leg
## half a metre long. Shorter legs go faster.
const CADENCE_SLOW: float = 1.5
const CADENCE_FAST: float = 2.7
const CADENCE_SPEED: float = 4.5
## The part of its cycle a foot spends in the air.
const SWING_PART: float = 0.46
## A foot standing this far from where it belongs is moved back once the
## creature stands still, and after standing this long.
const SETTLE_OFF: float = 0.07
const SETTLE_TURN: float = 0.3
const SETTLE_AFTER: float = 0.1
const SETTLE_TIME: float = 0.17
const LAND_TIME: float = 0.07
## How fast a foot that is not on the floor follows the body.
const FREE_FOLLOW: float = 16.0

# --- the body ---
## How much it leans per m/s2 of speeding up and per m/s of speed.
const LEAN_ACCEL: float = 0.017
const LEAN_SPEED: float = 0.022
const LEAN_TURN: float = 0.016
const LEAN_MOST: float = 0.6
## Springs: how fast they go (rad/s) and how soon they stop ringing (1 does
## not ring at all).
const HIPS_FAST: float = 17.0
const HIPS_RING: float = 0.42
const LEAN_FAST: float = 13.0
const LEAN_RING: float = 0.38
const TOP_FAST: float = 10.0
const TOP_RING: float = 0.34
const SQUASH_FAST: float = 21.0
const SQUASH_RING: float = 0.36
const HEAD_FAST: float = 15.0
const HEAD_RING: float = 0.5
const HAND_FAST: float = 13.0
const HAND_RING: float = 0.4
const REACH_FAST: float = 40.0
const REACH_RING: float = 1.0
const WOBBLE_FAST: float = 11.0
const WOBBLE_RING: float = 0.16
## What a footfall, a landing and a take-off do to the hips and the squash.
const FOOTFALL: float = 0.9
const LAND_DIP: float = 0.3
const LAND_SQUASH: float = 0.5
const JUMP_STRETCH: float = 0.4
## How far the hips move over the standing foot, and how far they roll.
const WADDLE: float = 0.25
const WADDLE_ROLL: float = 0.3
## How far an arm that is not reaching for something may be pulled out.
const ARM_STRETCH: float = 1.7
## How hard a hand that is let go flies up and out before it settles.
const RECOIL: float = 4.5
## How far the head and the eyes turn to look.
const HEAD_TURN: float = 0.9
const HEAD_NOD: float = 0.45
const EYE_TURN: float = 0.6
const BLINK_TIME: float = 0.16

var recipe: CreatureRecipe
## What the motions asked for this frame. Read it, do not keep it.
var pose: CreaturePose = CreaturePose.new()
## Animates itself every frame. Turn off to call `advance` yourself.
var self_driven: bool = true:
	set(value):
		self_driven = value
		set_process(value)
## Animates only every so many frames, with the time between added up: 2
## halves what a creature that nobody is close to costs. More than 2 at 60
## frames a second and it starts to move in slow motion (see `MAX_DELTA`).
var update_every: int = 1
## False leaves out what cannot be seen from far away: the eyes do not look
## about or blink, and antennae, tails and the like hold still. About a
## sixth cheaper, and it may then be run as seldom as fifteen times a second
## without falling behind.
var fine: bool = true
## Off the floor: the legs dangle and kick, and landing squashes.
var airborne: bool = false
## Sitting: the hips rest `seat_height` above the floor and the legs dangle.
var seated: bool = false
var seat_height: float = 0.5
## Walks on the spot as if moving at this velocity, in its own space.
var treadmill: Vector3 = Vector3.ZERO

## How much of it is there, 0 to 1: below 1 its shaders leave out a pattern
## of pixels, and what is behind it shows through.
var fade: float = 1.0:
	set = _set_fade

## False takes every part of it away, nodes and all, so that it costs
## nothing but its numbers: for a crowd that has it drawn some other way
## while it is far off (`FarCrowd`). It is not animated meanwhile. True
## builds it again from its recipe, standing at rest where it is.
var built: bool = true:
	set = _set_built

## Whether it is looking at something it was told to (`watch`), and not
## about as it pleases. For reading.
var watching: bool = false

## How it is moving, for motions to read. Velocities are metres a second in
## the world; `walk` is 0 standing to 1 at full walking speed; `turn_rate`
## is radians a second, to its left.
var velocity: Vector3 = Vector3.ZERO
var speed: float = 0.0
var walk: float = 0.0
var turn_rate: float = 0.0

var _legs: Array[CreatureBuild.Leg] = []
var _arms: Array[CreatureBuild.Arm] = []
var _wobblers: Array[CreatureBuild.Wobbler] = []
var _eyes: Array[MeshInstance3D] = []
var _eye_sides: Array[float] = []
var _mouth: MeshInstance3D = null
var _mouth_size: Vector3
var _body: Node3D
## The node of each segment, turning about its bottom; how far up the one
## under it each begins; and where each is in the creature's space now.
var _pivots: Array[Node3D] = []
var _joints: Array[float] = []
var _frames: Array[Transform3D] = []
var _glowing: Array[GeometryInstance3D] = []
## Every part of it that is drawn, found the first time it fades.
var _drawn: Array[Node] = []
var _motions: Array[CreatureMotion] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _time: float = 0.0
var _waited: float = 0.0
var _frames_waited: int = 0
var _placed: bool = false
var _last_origin: Vector3
var _last_yaw: float = 0.0
var _body_velocity: Vector3
var _accel: Vector3
var _local_velocity: Vector3
var _local_accel: Vector3
var _was_airborne: bool = false
var _fall_speed: float = 0.0
var _air_time: float = 0.0
var _air_pedal: float = 0.0
var _seat: float = 0.0

var _gait: float = 0.0
var _lead: int = 0
var _was_moving: bool = false
var _still: float = 0.0
## Every foot is planted and none wants to step, and where it stood then.
var _feet_rest: bool = false
var _rest_here: Transform3D
var _support: Vector3

var _hips: Vector3
var _hips_speed: Vector3
var _lean: Vector2
var _lean_speed: Vector2
var _top: Vector2
var _top_speed: Vector2
var _twist: float = 0.0
var _squash: float = 1.0
var _squash_speed: float = 0.0
var _wobble: Vector2
var _wobble_speed: Vector2

var _watch_point: Vector3
var _wander: Vector2
var _wander_in: float = 0.0
var _head: Vector3
var _head_speed: Vector3
var _look: Vector2 = Vector2.INF
var _blink_in: float = 1.0
var _blink: float = -1.0
var _lid: float = -1.0


func _init(from: CreatureRecipe) -> void:
	recipe = from
	_rng.seed = from.seed * 7919 + 17
	_blink_in = _rng.randf_range(0.5, 4.0)
	_wander_in = _rng.randf_range(0.3, 2.5)
	_time = _rng.randf_range(0.0, 20.0)
	_build()
	advance(0.001)


func _build() -> void:
	var made: CreatureBuild = CreatureBuild.new(recipe, self)
	_body = made.body
	_pivots = made.pivots
	_joints = made.joints
	_legs = made.legs
	_arms = made.arms
	_wobblers = made.wobblers
	_eyes = made.eyes
	_eye_sides = made.eye_sides
	_mouth = made.mouth
	_mouth_size = made.mouth_size
	_glowing = made.glowing
	_frames.resize(_pivots.size())
	_frames.fill(Transform3D.IDENTITY)
	_hips = Vector3(0.0, recipe.hip_height(), 0.0)


func _set_built(on: bool) -> void:
	if on == built:
		return
	built = on
	if not on:
		for leg: CreatureBuild.Leg in _legs:
			leg.noodle.free()
			leg.foot.free()
		for arm: CreatureBuild.Arm in _arms:
			arm.noodle.free()
			arm.hand.free()
		_body.free()
		_body = null
		_pivots.clear()
		_joints.clear()
		_frames.clear()
		_legs.clear()
		_arms.clear()
		_wobblers.clear()
		_eyes.clear()
		_eye_sides.clear()
		_mouth = null
		_glowing.clear()
		_drawn.clear()
		return
	_build()
	_head = Vector3.ZERO
	_head_speed = Vector3.ZERO
	_look = Vector2.INF
	_lid = -1.0
	_placed = false
	_dress()
	if fade < 1.0:
		_set_fade(fade)
	# Posed in full once, as when it was first made: the eyes, the antennae
	# and the like are only posed when it is `fine`, and would otherwise
	# wait inside its head for that.
	var was_fine: bool = fine
	fine = true
	advance(0.001)
	fine = was_fine


## What an owner puts on its parts each time they are built: Alien's glow.
func _dress() -> void:
	pass


func _ready() -> void:
	# A node with a `_process` is switched on when it enters the tree,
	# whatever was said before.
	set_process(self_driven)


func _process(delta: float) -> void:
	_waited += delta
	_frames_waited += 1
	if _frames_waited >= update_every:
		advance(_waited)
		_waited = 0.0
		_frames_waited = 0


# --- what its owner may ask of it ---


## Layer a motion on top of what the creature does by itself.
func add_motion(motion: CreatureMotion) -> void:
	if not _motions.has(motion):
		_motions.append(motion)


func remove_motion(motion: CreatureMotion) -> void:
	_motions.erase(motion)


## Look at a point in the world, with the head and the eyes, until told
## otherwise.
func watch(point: Vector3) -> void:
	watching = true
	_watch_point = point


## Stop watching: look around as it pleases.
func look_around() -> void:
	watching = false


## Send a hand to a point in the world and keep it there, the arm stretching
## as far as it must. It snaps there in about a tenth of a second and does
## not overshoot. Call it again whenever the point moves. The rest of the
## body carries on.
func reach(hand: int, point: Vector3) -> void:
	if hand >= 0 and hand < _arms.size():
		_arms[hand].reaching = true
		_arms[hand].reach_at = point


## Put a hand at a point in the world this instant and keep it there, with
## no spring: for a hand locked to something it carries. Call it every frame
## before `advance`. `release` lets it go, as after `reach`.
func hold(hand: int, point: Vector3) -> void:
	if hand >= 0 and hand < _arms.size():
		_arms[hand].reaching = true
		_arms[hand].reach_at = point
		_arms[hand].at = point
		_arms[hand].speed = Vector3.ZERO


## Let a hand go back to swinging; with no hand named, all of them. It
## recoils: flies up and out, then settles.
func release(hand: int = -1) -> void:
	var up_and_out: Basis = _here().basis
	for index: int in _arms.size():
		var arm: CreatureBuild.Arm = _arms[index]
		if (hand < 0 or hand == index) and arm.reaching:
			arm.reaching = false
			arm.speed += up_and_out * Vector3(arm.side * 0.5, 1.0, 0.0) * RECOIL


func is_reaching(hand: int) -> bool:
	return hand >= 0 and hand < _arms.size() and _arms[hand].reaching


func arm_count() -> int:
	return _arms.size()


func leg_count() -> int:
	return _legs.size()


## Where a hand is, in the world.
func hand_position(hand: int) -> Vector3:
	return _arms[hand].at


## Where a foot is, in the world, and whether it is in the air.
func foot_position(leg: int) -> Vector3:
	return _legs[leg].at


func foot_lifted(leg: int) -> bool:
	return _legs[leg].swing >= 0.0 or _legs[leg].free


## Where a shoulder is right now, in the creature's own space: for a motion
## that wants to put a hand somewhere relative to it.
func shoulder(hand: int) -> Vector3:
	var arm: CreatureBuild.Arm = _arms[hand]
	return _frames[arm.segment] * arm.shoulder


## Where the top of the head is right now, in the creature's own space.
func crown() -> Vector3:
	return _frames[-1] * Vector3(0.0, recipe.segments[-1].size.y, 0.0)


## -1 for a left arm or leg, 1 for a right one, 0 for a leg in the middle.
func arm_side(hand: int) -> float:
	return _arms[hand].side


func leg_side(leg: int) -> float:
	return _legs[leg].side


## How brightly it shines by itself. The recipe's own glow is where it starts.
func set_glow(glow: float) -> void:
	for part: GeometryInstance3D in _glowing:
		part.set_instance_shader_parameter(CreatureParts.GLOW, glow)


## Forget all motion and stand at rest where it is now: after being put
## somewhere, so that nothing is left behind to catch up.
func settle() -> void:
	var here: Transform3D = _here()
	_placed = true
	_feet_rest = false
	_last_origin = here.origin
	_last_yaw = here.basis.get_euler().y
	_body_velocity = Vector3.ZERO
	velocity = Vector3.ZERO
	_accel = Vector3.ZERO
	_hips_speed = Vector3.ZERO
	_lean = Vector2.ZERO
	_lean_speed = Vector2.ZERO
	_top = Vector2.ZERO
	_top_speed = Vector2.ZERO
	_squash = 1.0
	_squash_speed = 0.0
	_wobble = Vector2.ZERO
	_wobble_speed = Vector2.ZERO
	for leg: CreatureBuild.Leg in _legs:
		leg.planted = here * leg.home
		leg.at = leg.planted
		leg.yaw = _last_yaw
		leg.swing = -1.0
		leg.free = false
	for arm: CreatureBuild.Arm in _arms:
		arm.at = here * (_frames[arm.segment] * arm.shoulder + arm.hang)
		arm.speed = Vector3.ZERO


func _set_fade(amount: float) -> void:
	fade = amount
	if _drawn.is_empty():
		_drawn = find_children("*", "GeometryInstance3D", true, false)
	for part: GeometryInstance3D in _drawn:
		part.set_instance_shader_parameter(CreatureParts.FADE, amount)


## Move everything on by `delta` seconds.
func advance(delta: float) -> void:
	delta = minf(delta, MAX_DELTA if fine else MAX_DELTA_COARSE)
	if delta <= 0.0 or not built:
		return
	_time += delta
	if not _placed:
		_frame_body()
		settle()
	var here: Transform3D = _here()
	if here.origin.distance_to(_last_origin) > TELEPORT:
		settle()
	var back: Transform3D = here.affine_inverse()
	_sense(here, back, delta)
	pose.clear(_arms.size(), _legs.size())
	for motion: CreatureMotion in _motions:
		motion.apply(pose, self, delta)
	_step_legs(here, back, delta)
	_move_body(delta)
	_move_head(back, delta)
	_place_legs(back)
	_move_arms(here, back, delta)
	if fine:
		_move_extras(delta)


# --- the animation ---


func _here() -> Transform3D:
	return global_transform if is_inside_tree() else transform


## How the creature's origin moved since the last frame.
func _sense(here: Transform3D, back: Transform3D, delta: float) -> void:
	_body_velocity = (here.origin - _last_origin) / delta
	_last_origin = here.origin
	var yaw: float = here.basis.get_euler().y
	turn_rate = angle_difference(_last_yaw, yaw) / delta
	_last_yaw = yaw

	var now: Vector3 = _body_velocity + here.basis * treadmill
	_accel = _accel.lerp((now - velocity) / delta, 1.0 - exp(-10.0 * delta))
	velocity = now
	_local_velocity = back.basis * velocity
	_local_accel = back.basis * _accel
	speed = Vector2(velocity.x, velocity.z).length()
	walk = lerpf(walk, clampf(speed / WALK_FULL, 0.0, 1.0), 1.0 - exp(-12.0 * delta))
	_seat = move_toward(_seat, 1.0 if seated else 0.0, delta * 4.5)

	if airborne:
		_air_time += delta
		# The legs run on nothing slower and slower the longer it is up.
		var rate: float = lerpf(2.6, 0.8, clampf((_air_time - 0.45) / 2.0, 0.0, 1.0))
		_air_pedal += rate * recipe.pace * delta
		if not _was_airborne and _body_velocity.y > 0.5:
			_squash_speed += minf(_body_velocity.y, 8.0) * JUMP_STRETCH * recipe.bounce
	elif _was_airborne:
		# Landed: the faster it came down, the flatter it goes.
		var impact: float = clampf(-_fall_speed, 0.0, 12.0)
		_squash_speed -= impact * LAND_SQUASH * recipe.bounce
		_hips_speed.y -= impact * LAND_DIP
		_air_time = 0.0
		_air_pedal = 0.0
	_was_airborne = airborne
	_fall_speed = _body_velocity.y


func _cadence() -> float:
	var fast: float = clampf(speed / CADENCE_SPEED, 0.0, 1.4)
	var legs: float = clampf(sqrt(0.5 / maxf(recipe.leg_length, 0.05)), 0.75, 1.9)
	return lerpf(CADENCE_SLOW, CADENCE_FAST, fast) * legs * recipe.pace


## Where each foot is in the world: standing where it was planted, stepping
## to where it will be needed next, or hanging under the body.
func _step_legs(here: Transform3D, back: Transform3D, delta: float) -> void:
	if _legs.is_empty():
		_support = Vector3.ZERO
		return
	var free: bool = airborne or _seat > 0.5
	var moving: bool = speed > MOVING or absf(turn_rate) > TURNING
	# Standing where it stood, on feet that have settled: nothing has
	# changed, and most of a crowd is doing just that.
	if _feet_rest and not moving and not free and here == _rest_here and treadmill == Vector3.ZERO:
		_still += delta
		return
	_feet_rest = false
	var cadence: float = _cadence()
	if moving and not _was_moving:
		# Set off at once, with the other foot from last time.
		_lead = (_lead + 1) % _legs.size()
		_gait = 1.0 - _legs[_lead].offset - 0.0001
	_was_moving = moving
	_still = 0.0 if moving else _still + delta
	var before: float = _gait
	if moving and not free:
		_gait += cadence * delta

	var swing_time: float = SWING_PART / cadence
	var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var lead: Vector3 = (flat * ((1.0 - SWING_PART) / cadence * 0.5)).limit_length(
		recipe.leg_length * 1.3 + 0.1
	)
	var slide: Vector3 = here.basis * treadmill * delta
	var floor_y: float = here.origin.y
	var yaw: float = _last_yaw
	var too_far: float = recipe.leg_length * 1.7 + 0.25
	var stepping: int = 0
	for leg: CreatureBuild.Leg in _legs:
		if leg.swing >= 0.0:
			stepping += 1

	var standing: int = 0
	_support = Vector3.ZERO
	for index: int in _legs.size():
		var leg: CreatureBuild.Leg = _legs[index]
		var home: Vector3 = here * leg.home
		if free:
			leg.swing = -1.0
			leg.free = true
			var hang: Vector3 = here * _free_foot(leg, index)
			leg.at += _body_velocity * delta * 0.8
			leg.at = leg.at.lerp(hang, 1.0 - exp(-FREE_FOLLOW * delta))
			leg.yaw = yaw
			continue
		if leg.free:
			# Back on the floor: get the foot under the body at once.
			leg.free = false
			leg.from = leg.at
			leg.swing = 0.0
			leg.time = LAND_TIME
		if leg.swing < 0.0:
			leg.planted -= slide
			var off: Vector3 = leg.planted - home
			off.y = 0.0
			var due: bool = moving and floorf(before + leg.offset) != floorf(_gait + leg.offset)
			var turned: bool = absf(angle_difference(leg.yaw, yaw)) > SETTLE_TURN
			var settle_now: bool = (
				not moving
				and _still > SETTLE_AFTER
				and stepping == 0
				and (off.length() > SETTLE_OFF or turned)
			)
			if due or settle_now or off.length() > too_far:
				leg.from = leg.planted
				leg.swing = 0.0
				leg.time = swing_time if moving else SETTLE_TIME
				stepping += 1
			else:
				leg.at = leg.planted
				leg.at.y = floor_y
				standing += 1
				_support += back * leg.planted
		if leg.swing >= 0.0:
			leg.swing += delta / leg.time
			var part: float = minf(leg.swing, 1.0)
			var target: Vector3 = home
			if moving:
				target += lead + _body_velocity * ((1.0 - part) * leg.time)
			target.y = floor_y
			var stride: float = leg.from.distance_to(target)
			var lift: float = clampf(0.05 + stride * 0.28, 0.05, recipe.leg_length * 0.6 + 0.04)
			leg.at = leg.from.lerp(target, part * part * (3.0 - 2.0 * part))
			leg.at.y = floor_y + sin(part * PI) * lift
			leg.yaw = lerp_angle(leg.yaw, yaw, part)
			if leg.swing >= 1.0:
				leg.planted = target
				leg.swing = -1.0
				_footfall()
	if standing > 0:
		_support /= standing
		_support.y = 0.0
	if standing == _legs.size() and stepping == 0 and not moving and _still > SETTLE_AFTER:
		_feet_rest = true
		_rest_here = here


## A foot comes down: the hips dip, and the hands jump.
func _footfall() -> void:
	var weight: float = (0.35 + walk * 0.65) * recipe.bounce
	_hips_speed.y -= FOOTFALL * weight
	_squash_speed -= 0.5 * weight
	for arm: CreatureBuild.Arm in _arms:
		if not arm.reaching:
			arm.speed.y += 0.9 * weight * recipe.floppy


## Where a foot hangs when it is not on the floor, in the creature's space.
func _free_foot(leg: CreatureBuild.Leg, index: int) -> Vector3:
	var hip: Vector3 = _frames[0] * leg.hip
	var length: float = recipe.leg_length
	if _seat > 0.5:
		# Over the edge of the seat: on the floor in front if the legs are
		# long enough, swinging if they are not.
		var drop: float = hip.y
		var forward: float = minf(length * 0.55, 0.32)
		if length * 0.9 > drop:
			forward += sqrt(length * length * 0.81 - drop * drop) * 0.5
			return Vector3(leg.home.x, 0.0, hip.z - forward)
		var kick: float = sin(_time * 2.3 + index * PI) * 0.07
		return Vector3(leg.home.x, drop - length * 0.86 + absf(kick) * 0.3, hip.z - forward + kick)
	# In the air the legs tuck up under the body, knees out; if it stays up
	# (a long fall, low gravity) they start to run on nothing, slower and
	# slower. They trail behind the body's rise and fall.
	var trail: float = clampf(_body_velocity.y * 0.035, -0.3, 0.3) * length
	var out: float = leg.side if leg.side != 0.0 else 0.0
	var tuck: Vector3 = Vector3(
		leg.home.x + out * length * 0.3, hip.y - length * 0.42 - trail, leg.home.z - length * 0.12
	)
	var running: float = smoothstep(0.45, 1.0, _air_time)
	if running <= 0.0:
		return tuck
	var pedal: float = (_air_pedal + leg.offset) * TAU
	var kick: Vector3 = Vector3(
		leg.home.x * 1.25,
		hip.y - length * (0.72 - 0.2 * sin(pedal)) - trail,
		leg.home.z + cos(pedal) * length * 0.45
	)
	return tuck.lerp(kick, running)


## The hips, the lean, the squash, and with them every segment of the body.
func _move_body(delta: float) -> void:
	var idle: float = 1.0 - walk
	var hip_y: float = lerpf(recipe.hip_height(), seat_height, _seat)
	var shift: Vector3 = _support * WADDLE * minf(recipe.swagger, 1.5) * (1.0 - _seat)
	var goal: Vector3 = Vector3(shift.x, hip_y, shift.z * 0.4) + pose.hips
	# Standing, it shifts its weight about.
	goal.x += sin(_time * 0.7) * 0.012 * idle * recipe.swagger
	_hips_speed += (
		((goal - _hips) * HIPS_FAST * HIPS_FAST - _hips_speed * 2.0 * HIPS_RING * HIPS_FAST) * delta
	)
	_hips += _hips_speed * delta
	# The bottom of the body never goes through the floor.
	_hips.y = maxf(_hips.y, 0.02)

	var lean_goal: Vector2 = Vector2(
		-_local_accel.z * LEAN_ACCEL - _local_velocity.z * LEAN_SPEED,
		(
			_local_accel.x * LEAN_ACCEL
			+ _local_velocity.x * LEAN_SPEED
			- turn_rate * minf(speed, 5.0) * LEAN_TURN
		)
	)
	if airborne:
		lean_goal *= 0.4
	lean_goal = lean_goal.limit_length(LEAN_MOST)
	var half: float = maxf(recipe.segments[0].size.x * 0.5, 0.05)
	lean_goal.y += clampf(_support.x / half, -1.0, 1.0) * WADDLE_ROLL * 0.2 * recipe.swagger
	lean_goal += Vector2(pose.pitch, pose.roll)
	_lean_speed += (
		((lean_goal - _lean) * LEAN_FAST * LEAN_FAST - _lean_speed * 2.0 * LEAN_RING * LEAN_FAST)
		* delta
	)
	_lean += _lean_speed * delta
	# The top of the body follows the bottom late, and rings for longer.
	var loose: float = TOP_FAST / sqrt(recipe.floppy)
	_top_speed += ((_lean - _top) * loose * loose - _top_speed * 2.0 * TOP_RING * loose) * delta
	_top += _top_speed * delta
	_twist = lerpf(_twist, clampf(-turn_rate * 0.035, -0.5, 0.5), 1.0 - exp(-10.0 * delta))

	# Speeding up stretches it and braking squashes it; it breathes.
	var surge: float = clampf(-_local_accel.z * 0.004, -0.12, 0.12)
	var breath: float = sin(_time * 1.9) * 0.012 * idle
	var squash_goal: float = pose.squash + surge + breath
	if airborne:
		# Long and thin while it flies up or drops, round at the top.
		squash_goal += clampf(absf(_body_velocity.y) * 0.025, 0.0, 0.2)
	var quick: float = SQUASH_FAST
	_squash_speed += (
		((squash_goal - _squash) * quick * quick - _squash_speed * 2.0 * SQUASH_RING * quick)
		* delta
	)
	_squash = clampf(_squash + _squash_speed * delta, 0.45, 1.7)
	_frame_body()


## Put the segments where the hips, the lean and the squash say.
func _frame_body() -> void:
	var count: int = _pivots.size()
	var wide: float = 1.0 / sqrt(_squash)
	var whip: Vector2 = _top - _lean
	var low: Vector2 = _lean * 0.7
	var turn: float = _twist + pose.twist
	if count == 1:
		low += whip + Vector2(-_head.x, 0.0) * 0.3
		turn += _head.y * 0.3
	var basis: Basis = Basis.from_euler(Vector3(-low.x, turn, -low.y))
	var frame: Transform3D = Transform3D(basis.scaled(Vector3(wide, _squash, wide)), _hips)
	_body.transform = frame
	_frames[0] = frame
	if count == 1:
		return
	var each: Vector2 = (_lean * 0.3 + whip * 1.4) / (count - 1)
	for index: int in range(1, count):
		var rotation_here: Vector3 = Vector3(-each.x, 0.0, -each.y)
		if index == count - 1:
			rotation_here += Vector3(_head.x, _head.y, -_head.z)
		var joint: Transform3D = Transform3D(
			Basis.from_euler(rotation_here), Vector3(0.0, _joints[index], 0.0)
		)
		_pivots[index].transform = joint
		frame = frame * joint
		_frames[index] = frame


## Where it looks: the head turns part of the way and the eyes do the rest.
func _move_head(back: Transform3D, delta: float) -> void:
	var yaw: float = 0.0
	var pitch: float = 0.0
	if watching:
		var to: Vector3 = back * _watch_point - _frames[-1].origin
		to.y -= recipe.segments[-1].size.y * 0.5
		yaw = atan2(-to.x, -to.z)
		pitch = atan2(to.y, maxf(Vector2(to.x, to.z).length(), 0.01))
		# Behind it: look over the nearer shoulder, not through its own head.
		yaw = clampf(yaw, -HEAD_TURN - EYE_TURN, HEAD_TURN + EYE_TURN)
	else:
		_wander_in -= delta * recipe.twitchy
		if _wander_in <= 0.0:
			_wander_in = _rng.randf_range(0.5, 3.2)
			# Mostly ahead, now and then well off to a side.
			var far: float = 1.1 if _rng.randf() < 0.35 else 0.35
			_wander = Vector2(_rng.randf_range(-far, far), _rng.randf_range(-0.25, 0.3))
			if _rng.randf() < 0.5 and _blink < 0.0:
				_blink = 0.0
		# Walking, it looks where it is going, and into its turns.
		yaw = lerpf(_wander.x, 0.0, walk * 0.8) + clampf(turn_rate * 0.09, -0.7, 0.7)
		pitch = lerpf(_wander.y, 0.0, walk * 0.8)
	var head_goal: Vector3 = Vector3(
		clampf(pitch * 0.6, -HEAD_NOD, HEAD_NOD) - pose.nod,
		clampf(yaw * 0.6, -HEAD_TURN, HEAD_TURN) + pose.turn,
		pose.tilt + sin(_time * 0.9 + 1.0) * 0.03 * (1.0 - walk)
	)
	_head_speed += (
		((head_goal - _head) * HEAD_FAST * HEAD_FAST - _head_speed * 2.0 * HEAD_RING * HEAD_FAST)
		* delta
	)
	_head += _head_speed * delta
	if not fine:
		return

	# The eyes get there first.
	var look: Vector2 = Vector2(
		clampf(yaw - _head.y, -EYE_TURN, EYE_TURN), clampf(pitch - _head.x, -0.45, 0.45)
	)
	if _look == Vector2.INF or look.distance_squared_to(_look) > 0.0004:
		_look = look
		for index: int in _eyes.size():
			var turn: float = look.x - _eye_sides[index] * recipe.derp
			var gaze: Vector3 = Vector3(
				-sin(turn) * cos(look.y), sin(look.y), -cos(turn) * cos(look.y)
			)
			_eyes[index].set_instance_shader_parameter(CreatureParts.LOOK, gaze)

	_blink_in -= delta
	if _blink_in <= 0.0 and _blink < 0.0:
		_blink = 0.0
		# Now and then twice in a row.
		_blink_in = 0.25 if _rng.randf() < 0.15 else _rng.randf_range(1.2, 5.0)
	var shut: float = 0.0
	if _blink >= 0.0:
		_blink += delta / BLINK_TIME
		shut = sin(minf(_blink, 1.0) * PI)
		if _blink >= 1.0:
			_blink = -1.0
	var lid: float = maxf(maxf(recipe.lid, shut), pose.lids)
	if absf(lid - _lid) > 0.01:
		_lid = lid
		for eye: MeshInstance3D in _eyes:
			eye.set_instance_shader_parameter(CreatureParts.LID, lid)
	if _mouth != null:
		_mouth.scale = _mouth_size * Vector3(1.0, 1.0 + pose.mouth * 2.5, 1.0)


func _place_legs(back: Transform3D) -> void:
	var yaw: float = _last_yaw
	var knee: Vector3 = Vector3(0.0, 0.0, -1.0).lerp(Vector3(1.0, 0.0, -0.15), recipe.knees)
	for index: int in _legs.size():
		var leg: CreatureBuild.Leg = _legs[index]
		var at: Vector3 = back * leg.at + pose.feet[index]
		var hip: Vector3 = _frames[0] * leg.hip
		# Toes down as the foot comes off the floor, up as it comes down.
		var tip: float = 0.0
		if leg.swing >= 0.0:
			tip = -sin(leg.swing * TAU) * 0.55 * (0.3 + walk * 0.7)
		elif leg.free:
			tip = -0.5
		var basis: Basis = Basis.from_euler(Vector3(tip, angle_difference(yaw, leg.yaw), 0.0))
		var middle: Vector3 = at + basis * Vector3(0.0, recipe.foot.y * 0.5, -recipe.foot.z * 0.22)
		leg.foot.transform = Transform3D(basis * Basis.from_scale(recipe.foot), middle)
		var ankle: Vector3 = at + Vector3(0.0, recipe.foot.y * 0.6, 0.0)
		var out: float = leg.side if leg.side != 0.0 else 1.0
		CreatureParts.bend(
			leg.noodle,
			hip,
			ankle,
			Vector3(knee.x * out, 0.0, knee.z),
			recipe.leg_length,
			recipe.leg_radius
		)


## The hands follow where they should be on springs of their own, in the
## world: so they are left behind when the body sets off, fly on when it
## stops, and trail above it when it falls.
func _move_arms(here: Transform3D, back: Transform3D, delta: float) -> void:
	var loose: float = HAND_FAST / sqrt(recipe.floppy)
	var air: float = 1.0 if airborne else 0.0
	var afloat: float = smoothstep(0.45, 1.2, _air_time) if airborne else 0.0
	for index: int in _arms.size():
		var arm: CreatureBuild.Arm = _arms[index]
		var from: Vector3 = _frames[arm.segment] * arm.shoulder
		var goal: Vector3
		var fast: float = loose
		var ring: float = HAND_RING
		if arm.reaching:
			goal = arm.reach_at
			fast = REACH_FAST if fine else minf(REACH_FAST, 1.3 / delta)
			ring = REACH_RING
		else:
			var length: float = recipe.arm_length
			var swing: float = cos((_gait + arm.offset) * TAU) * walk
			var local: Vector3 = from + arm.hang
			# Running, the arms stream out behind and flap; in the air they
			# go up and out.
			local += Vector3(
				arm.side * (walk * 0.22 + air * 0.3) * length,
				(absf(swing) * 0.14 + walk * 0.36 + air * 0.45) * length,
				(walk * 0.3 - swing * 0.5) * length
			)
			# Hanging, they are never quite still.
			local += (
				Vector3(sin(_time * 1.3 + index * 2.0), 0.0, cos(_time * 0.9 + index))
				* (0.025 * length * (1.0 - walk))
			)
			if afloat > 0.0:
				# Up for a while: arms out wide, paddling.
				var wave: float = sin(_time * 2.2 + index * PI)
				var wide: Vector3 = Vector3(
					arm.side * 0.8 * length, (0.12 + 0.25 * wave) * length, 0.12 * wave * length
				)
				local = local.lerp(from + wide, afloat)
			local += pose.hands[index]
			if not airborne:
				local.y = maxf(local.y, recipe.hand_radius)
			if pose.hand_pulls[index] > 0.0:
				local = local.lerp(pose.hand_goals[index], pose.hand_pulls[index])
			goal = here * local
		arm.speed += ((goal - arm.at) * fast * fast - arm.speed * 2.0 * ring * fast) * delta
		arm.at += arm.speed * delta

		var hand: Vector3 = back * arm.at
		if not arm.reaching:
			# A hand may be pulled out a long way, but not for ever, and it
			# drags on the floor rather than going through it.
			var pull: Vector3 = hand - from
			var most: float = recipe.arm_length * ARM_STRETCH
			if pull.length() > most:
				hand = from + pull.normalized() * most
			if not airborne and hand.y < recipe.hand_radius:
				hand.y = recipe.hand_radius
				arm.speed.y = maxf(arm.speed.y, 0.0)
			arm.at = here * hand
		arm.hand.position = hand
		# The middle of the arm trails behind the way the hand is going.
		var drag: Vector3 = back.basis * arm.speed * -0.12
		CreatureParts.bend(
			arm.noodle,
			from,
			hand,
			Vector3(arm.side, -0.25, 0.6) + drag,
			recipe.arm_length,
			recipe.arm_radius,
			1.0,
			recipe.arm_length * 0.07
		)


## Antennae, tails and the like swing against whatever the body does.
func _move_extras(delta: float) -> void:
	if _wobblers.is_empty():
		return
	var loose: float = WOBBLE_FAST / sqrt(recipe.floppy)
	var push: Vector2 = Vector2(_local_accel.x, _local_accel.z) * -0.6 - _lean_speed * 6.0
	push.y += _hips_speed.y * 4.0
	_wobble_speed += (
		(push - _wobble * loose * loose - _wobble_speed * 2.0 * WOBBLE_RING * loose) * delta
	)
	_wobble = (_wobble + _wobble_speed * delta).limit_length(0.9)
	for wobbler: CreatureBuild.Wobbler in _wobblers:
		var wag: float = sin(_time * 3.1 + wobbler.phase) * wobbler.wag
		var give: Vector3 = (
			Vector3(_wobble.x + wag, 0.0, _wobble.y) * wobbler.sway
			+ Vector3(0.0, sin(_time * 1.7 + wobbler.phase) * 0.04, 0.0)
		)
		var reach: Vector3 = (wobbler.out + give).normalized() * wobbler.length * 0.95
		var tip: Vector3 = wobbler.base + reach
		CreatureParts.bend(
			wobbler.noodle,
			wobbler.base,
			tip,
			give + Vector3(0.001, 0.0, 0.0),
			wobbler.length,
			wobbler.radius,
			wobbler.taper
		)
		if wobbler.end != null:
			wobbler.end.position = tip + wobbler.end_offset
		for index: int in wobbler.riders.size():
			wobbler.riders[index].position = tip + wobbler.rider_offsets[index]
