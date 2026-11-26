class_name Player
extends CharacterBody3D
## The player: walks around the room, or stays at a piece of gear (seated at
## the booth, standing at an instrument).

const WALK_SPEED: float = 4.5
const ACCELERATION: float = 16.0
const TURN_SPEED: float = 12.0
const GRAVITY: float = 22.0
const JUMP_SPEED: float = 6.5
const RADIUS: float = 0.32
const HEIGHT: float = 1.7

## Direction the camera looks along, as a yaw. Movement input is relative to it.
var view_yaw: float = 0.0
## At a piece of gear, and not walking. On a seat or standing: see `sit`.
var seated: bool = false
var body: PlayerBody

var _on_a_seat: bool = false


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
		body.animate(delta, 0.0, _on_a_seat)
		return

	var input: Vector2 = Input.get_vector(
		Controls.MOVE_LEFT, Controls.MOVE_RIGHT, Controls.MOVE_FORWARD, Controls.MOVE_BACK
	)
	var direction: Vector3 = Basis(Vector3.UP, view_yaw) * Vector3(input.x, 0.0, input.y)
	var target: Vector3 = direction * WALK_SPEED
	var blend: float = 1.0 - exp(-ACCELERATION * delta)
	velocity.x = lerpf(velocity.x, target.x, blend)
	velocity.z = lerpf(velocity.z, target.z, blend)

	if is_on_floor():
		if Input.is_action_just_pressed(Controls.JUMP):
			velocity.y = JUMP_SPEED
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()

	var speed: float = Vector2(velocity.x, velocity.z).length()
	if direction.length_squared() > 0.01:
		var facing: float = atan2(-direction.x, -direction.z)
		body.rotation.y = lerp_angle(body.rotation.y, facing, 1.0 - exp(-TURN_SPEED * delta))
	body.animate(delta, speed, false)


## Stop walking and settle at `seat`: a transform at floor level whose -Z is
## where to face. With `on_a_seat` false the player stands there instead of
## sitting, as at an instrument.
func sit(seat: Transform3D, on_a_seat: bool = true) -> void:
	seated = true
	_on_a_seat = on_a_seat
	velocity = Vector3.ZERO
	global_transform = seat
	body.rotation.y = 0.0


## Get up and stand at `spot`, keeping the direction the seat faced.
func stand(spot: Vector3) -> void:
	seated = false
	body.rotation.y = global_rotation.y
	global_transform = Transform3D(Basis.IDENTITY, spot)
