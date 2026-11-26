class_name Player
extends CharacterBody3D
## The player: walks around the room, or stays at a piece of gear (seated at
## the booth, standing at an instrument).
##
## Steering is quick and plain: the velocity goes straight to where the keys
## point. What makes it look alive is the body (`PlayerBody`, a `Creature`),
## which works out its steps, its lean and its flailing arms from how this
## node moves.

const WALK_SPEED: float = 4.2
## How fast the velocity gets to where the keys point, per second: speeding
## up, slowing down (a short slide), and in the air.
const SPEED_UP: float = 11.0
const SLOW_DOWN: float = 8.0
const AIR_CONTROL: float = 3.0
const TURN_SPEED: float = 11.0
## The world's gravity is the world's (`get_gravity()`, read every physics
## frame, so that it can be turned down for everything at once). This is how
## much harder than real it pulls on the player, to make a jump snappy.
const GRAVITY_FEEL: float = 2.25
const JUMP_SPEED: float = 6.5
## Letting go of jump on the way up cuts the jump short.
const JUMP_CUT: float = 0.45
## A jump pressed this long before landing, or this long after walking off
## an edge, still counts.
const JUMP_EARLY: float = 0.12
const JUMP_LATE: float = 0.1
const RADIUS: float = 0.32
const HEIGHT: float = 1.5

## Direction the camera looks along, as a yaw. Movement input is relative to it.
var view_yaw: float = 0.0
## At a piece of gear, and not walking. On a seat or standing: see `sit`.
var seated: bool = false
var body: PlayerBody

var _on_a_seat: bool = false
var _jump_wanted: float = 0.0
var _off_floor: float = 0.0
var _jumping: bool = false


func _init() -> void:
	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = RADIUS
	shape.height = HEIGHT
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = HEIGHT / 2.0
	add_child(collider)
	body = PlayerBody.new()
	add_child(body)


func _physics_process(delta: float) -> void:
	if seated:
		velocity = Vector3.ZERO
		body.airborne = false
		body.seated = _on_a_seat
		body.advance(delta)
		return

	var input: Vector2 = Input.get_vector(
		Controls.MOVE_LEFT, Controls.MOVE_RIGHT, Controls.MOVE_FORWARD, Controls.MOVE_BACK
	)
	var direction: Vector3 = Basis(Vector3.UP, view_yaw) * Vector3(input.x, 0.0, input.y)
	var target: Vector3 = direction * WALK_SPEED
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
	if grounded:
		_jumping = false
	else:
		velocity += get_gravity() * GRAVITY_FEEL * delta
	if _jump_wanted > 0.0 and _off_floor <= JUMP_LATE and not _jumping:
		velocity.y = JUMP_SPEED
		_jump_wanted = 0.0
		_jumping = true
	elif _jumping and velocity.y > 0.0 and not Input.is_action_pressed(Controls.JUMP):
		velocity.y *= JUMP_CUT
		_jumping = false
	move_and_slide()

	if direction.length_squared() > 0.01:
		var facing: float = atan2(-direction.x, -direction.z)
		body.rotation.y = lerp_angle(body.rotation.y, facing, 1.0 - exp(-TURN_SPEED * delta))
	# A step off a kerb is not a fall: the legs only let go after a moment
	# in the air, or at once on a jump.
	body.airborne = not is_on_floor() and (_jumping or _off_floor > 0.08)
	body.seated = false
	body.advance(delta)


## Stop walking and settle at `seat`: a transform at floor level whose -Z is
## where to face. With `on_a_seat` false the player stands there instead of
## sitting, as at an instrument.
func sit(seat: Transform3D, on_a_seat: bool = true) -> void:
	seated = true
	_on_a_seat = on_a_seat
	_jumping = false
	velocity = Vector3.ZERO
	global_transform = seat
	body.rotation.y = 0.0
	body.settle()


## Get up and stand at `spot`, keeping the direction the seat faced.
func stand(spot: Vector3) -> void:
	seated = false
	body.rotation.y = global_rotation.y
	global_transform = Transform3D(Basis.IDENTITY, spot)
	body.settle()
