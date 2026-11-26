class_name CameraRig
extends Node3D
## Third-person camera. Orbits the player while walking; while the player is
## at a piece of gear it sits at a fixed spot that the gear chooses (behind
## the booth, over an instrument) and can look around from there.

enum Mode { FOLLOW, SEATED }

const MOUSE_SENSITIVITY: float = 0.0028
const FOLLOW_DISTANCE: float = 4.6
const FOLLOW_HEIGHT: float = 1.55
const FOLLOW_PITCH_MIN: float = -1.2
const FOLLOW_PITCH_MAX: float = 0.35
const SEATED_YAW_LIMIT: float = 2.3
const SEATED_PITCH_LIMIT: float = 0.7
const WALL_MARGIN: float = 0.25
const SMOOTHING: float = 9.0
const BASE_FOV: float = 70.0
const KICK_FOV: float = 0.9
const FX_FOV: float = 7.0

var mode: Mode = Mode.FOLLOW
var target: Player
var camera: Camera3D

## Orbit angles while following. Yaw 0 looks along -Z.
var yaw: float = 0.0
var pitch: float = -0.22

var _seat_view: Transform3D
var _seat_yaw: float = 0.0
var _seat_pitch: float = 0.0
var _snap: bool = true
## The lens the current view asks for, and how steady it is to be held.
var _wanted_fov: float = BASE_FOV
var _wanted_steady: float = 0.0
## The same as they are right now, on their way there.
var _fov: float = BASE_FOV
var _steady: float = 0.0


func _init() -> void:
	camera = Camera3D.new()
	camera.fov = BASE_FOV
	camera.top_level = true
	add_child(camera)


func _unhandled_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion == null:
		return
	var dragging: bool = motion.button_mask & MOUSE_BUTTON_MASK_RIGHT
	# While walking the mouse looks around once it has been taken, and before
	# that with the right button held, as it does at a piece of gear.
	if mode == Mode.FOLLOW and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or dragging):
		yaw -= motion.relative.x * MOUSE_SENSITIVITY
		pitch -= motion.relative.y * MOUSE_SENSITIVITY
		pitch = clampf(pitch, FOLLOW_PITCH_MIN, FOLLOW_PITCH_MAX)
	elif mode == Mode.SEATED and dragging:
		_seat_yaw -= motion.relative.x * MOUSE_SENSITIVITY
		_seat_pitch -= motion.relative.y * MOUSE_SENSITIVITY
		_seat_yaw = clampf(_seat_yaw, -SEATED_YAW_LIMIT, SEATED_YAW_LIMIT)
		_seat_pitch = clampf(_seat_pitch, -SEATED_PITCH_LIMIT, SEATED_PITCH_LIMIT)


func _process(delta: float) -> void:
	if target == null:
		return
	var goal: Transform3D = _seated_goal() if mode == Mode.SEATED else _follow_goal()
	var weight: float = 1.0 if _snap else 1.0 - exp(-SMOOTHING * delta)
	_snap = false
	camera.global_transform = camera.global_transform.interpolate_with(goal, weight)
	_fov = lerpf(_fov, _wanted_fov, weight)
	_steady = lerpf(_steady, _wanted_steady, weight)
	if mode == Mode.FOLLOW:
		target.view_yaw = yaw
	# The lens breathes with the kick and pulls wide while the effect is held,
	# unless the view is to be held steady.
	var breathing: float = Music.level(&"kick") * KICK_FOV + Music.fx * FX_FOV
	camera.fov = _fov + breathing * (1.0 - _steady)
	PostFx.steady = _steady


## Sit the camera at `view`, a transform that looks where it should: out over
## the booth, down on an instrument. `steady`, 0 to 1, holds back the lens
## breathing and the room's full-screen effects, for a view in which things
## are read and clicked.
func enter_seated(view: Transform3D, fov: float = BASE_FOV, steady: float = 0.0) -> void:
	mode = Mode.SEATED
	_seat_view = view
	_seat_yaw = 0.0
	_seat_pitch = 0.0
	_wanted_fov = fov
	_wanted_steady = steady


## Go back to orbiting the player, starting behind the direction `facing_yaw`.
func enter_follow(facing_yaw: float) -> void:
	mode = Mode.FOLLOW
	yaw = facing_yaw
	pitch = -0.22
	_wanted_fov = BASE_FOV
	_wanted_steady = 0.0


## Be where the view wants the camera on the next frame, without gliding
## there.
func snap() -> void:
	_snap = true


func _follow_goal() -> Transform3D:
	var pivot: Vector3 = target.global_position + Vector3(0.0, FOLLOW_HEIGHT, 0.0)
	var orbit: Basis = Basis.from_euler(Vector3(pitch, yaw, 0.0))
	var wanted: Vector3 = pivot + orbit * Vector3(0.0, 0.0, FOLLOW_DISTANCE)

	# Pull the camera in front of anything between it and the player.
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(pivot, wanted)
	query.exclude = [target.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var hit_position: Vector3 = hit["position"]
		var reach: float = maxf(pivot.distance_to(hit_position) - WALL_MARGIN, 0.4)
		wanted = pivot + (wanted - pivot).normalized() * reach
	return Transform3D(orbit, wanted)


func _seated_goal() -> Transform3D:
	var look: Basis = Basis.from_euler(Vector3(_seat_pitch, _seat_yaw, 0.0))
	return Transform3D(_seat_view.basis * look, _seat_view.origin)
