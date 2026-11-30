class_name CameraRig
extends Node3D
## Third-person camera. Orbits the player while walking; while the player is
## at a piece of gear it sits at a fixed spot that the gear chooses (behind
## the booth, over an instrument) and can look around from there.
##
## On foot it turns with the mouse at once, and follows the player a little
## late: they pull ahead when they set off and it catches up when they stop.
## It hardly rises with a jump, so that the jump is seen, and dips when they
## land. Moving fast opens the lens a touch.

enum Mode { FOLLOW, SEATED }

# gdlint: disable=class-variable-name,class-definitions-order
static var MOUSE_SENSITIVITY: float = 0.0028
static var FOLLOW_DISTANCE: float = 3.0
static var FOLLOW_HEIGHT: float = 1.25
static var FOLLOW_PITCH: float = -0.2
static var FOLLOW_PITCH_MIN: float = -1.2
static var FOLLOW_PITCH_MAX: float = 0.35
## How fast the camera catches up with the player, per second: across the
## floor, up and down while they are in the air (slowly, so a jump is seen),
## and up and down while their feet are on something (a ramp, a stand: it
## keeps up, so they never walk out of the picture).
static var FOLLOW_CATCH_UP: float = 9.0
static var FOLLOW_CATCH_UP_HEIGHT: float = 2.6
static var FOLLOW_CATCH_UP_CLIMB: float = 9.0
## It never falls further behind than this, however they got away.
static var FOLLOW_SLACK: float = 1.1
## How fast it comes back out after a wall pushed it in, metres a second.
static var REACH_BACK: float = 5.0
static var SEATED_YAW_LIMIT: float = 2.3
static var SEATED_PITCH_LIMIT: float = 0.7
static var WALL_MARGIN: float = 0.25
## The physics layer of what the camera may not go behind: the room's walls,
## not the people and the things in it.
const BLOCKS_VIEW: int = 1 << 4
## How fast the camera glides to a new view (sitting down, getting up), and
## how tightly it holds the view while following, per second.
static var SMOOTHING: float = 9.0
static var FOLLOW_HOLD: float = 38.0
const BASE_FOV: float = 70.0
static var KICK_FOV: float = 0.9
static var FX_FOV: float = 7.0
## Degrees the lens opens at full walking speed.
static var SPEED_FOV: float = 3.0
## How far it dips for each m/s of a landing, and the spring it comes back
## on.
static var LAND_DIP: float = 0.022
static var DIP_FAST: float = 15.0
static var DIP_RING: float = 0.45
## A wall behind the player pushes the camera in on them. Nearer their head
## than the second of these they start to turn see-through, and at the first
## this much of them is left: the camera looks through them, not into them.
static var TOO_CLOSE: Vector2 = Vector2(0.5, 1.25)
static var SEEN_THROUGH: float = 0.16
# gdlint: enable=class-variable-name,class-definitions-order

var mode: Mode = Mode.FOLLOW
var target: Player
var camera: Camera3D

## Orbit angles while following. Yaw 0 looks along -Z.
var yaw: float = 0.0
var pitch: float = FOLLOW_PITCH

var _seat_view: Transform3D
var _seat_yaw: float = 0.0
var _seat_pitch: float = 0.0
## For a seated view that fits something in the picture (an instrument's
## face, iteration 17's package C): the function of the picture's shape that
## gives it, asked again whenever the shape changes, and the shape it was
## last asked for.
var _framing: Callable = Callable()
var _framed_for: float = 0.0
var _snap: bool = true
## The lens the current view asks for, and how steady it is to be held.
var _wanted_fov: float = BASE_FOV
var _wanted_steady: float = 0.0
## The same as they are right now, on their way there.
var _fov: float = BASE_FOV
var _steady: float = 0.0
## The point the camera orbits while following: the player, a little late.
var _pivot: Vector3
var _pivot_set: bool = false
## How far out it is, after walls.
var _reach: float = FOLLOW_DISTANCE
## How tightly it holds its view right now, per second.
var _hold: float = SMOOTHING
var _speed_fov: float = 0.0
var _dip: float = 0.0
var _dip_speed: float = 0.0
var _fall: float = 0.0
var _was_on_floor: bool = true
var _shown: float = 1.0


func _init() -> void:
	camera = Camera3D.new()
	camera.fov = BASE_FOV
	# A studio's wall in the way of a close view is put out of its sight
	# (iteration 18, package D: `StudioWalls`).
	camera.cull_mask &= ~Layers.OUT_OF_SIGHT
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
	if mode == Mode.SEATED and _framing.is_valid() and absf(aspect() - _framed_for) > 0.001:
		_framed_for = aspect()
		_seat_view = _framing.call(_framed_for)
	_follow_pivot(delta)
	var goal: Transform3D = _seated_goal() if mode == Mode.SEATED else _follow_goal(delta)
	# Gliding to a new view is slow; once there, following holds it tight.
	_hold = move_toward(_hold, FOLLOW_HOLD if mode == Mode.FOLLOW else SMOOTHING, delta * 45.0)
	var weight: float = 1.0 if _snap else 1.0 - exp(-_hold * delta)
	var slow: float = 1.0 if _snap else 1.0 - exp(-SMOOTHING * delta)
	_snap = false
	camera.global_transform = camera.global_transform.interpolate_with(goal, weight)
	_fov = lerpf(_fov, _wanted_fov, slow)
	_steady = lerpf(_steady, _wanted_steady, slow)
	if mode == Mode.FOLLOW:
		target.view_yaw = yaw
	_see_through_the_player()
	# The lens breathes with the kick and pulls wide while the effect is held,
	# unless the view is to be held steady, or the camera is away from the
	# party (`PostFx.away`, in the studio).
	var party: float = 1.0 - PostFx.away
	var music: float = (Music.level(&"kick") * KICK_FOV + Music.fx * FX_FOV) * party
	var breathing: float = music + _speed_fov
	camera.fov = _fov + breathing * (1.0 - _steady)
	PostFx.steady = _steady


## With the camera right behind their head (backed into a wall) the player
## turns see-through, as a guest between camera and player does.
func _see_through_the_player() -> void:
	var shown: float = 1.0
	if mode == Mode.FOLLOW and target.body.visible:
		var head: Vector3 = target.global_position + Vector3(0.0, FOLLOW_HEIGHT - 0.2, 0.0)
		var near: float = camera.global_position.distance_to(head)
		shown = lerpf(SEEN_THROUGH, 1.0, smoothstep(TOO_CLOSE.x, TOO_CLOSE.y, near))
	if absf(shown - _shown) > 0.01 or (shown == 1.0 and _shown != 1.0):
		_shown = shown
		target.body.fade = shown


## Keep the orbit point near the player, catching up late; feel a landing.
func _follow_pivot(delta: float) -> void:
	var at: Vector3 = target.global_position + Vector3(0.0, FOLLOW_HEIGHT, 0.0)
	if not _pivot_set or mode == Mode.SEATED:
		_pivot = at
		_pivot_set = true
	var flat: float = 1.0 - exp(-FOLLOW_CATCH_UP * delta)
	_pivot.x = lerpf(_pivot.x, at.x, flat)
	_pivot.z = lerpf(_pivot.z, at.z, flat)
	var climb: float = FOLLOW_CATCH_UP_CLIMB if target.is_on_floor() else FOLLOW_CATCH_UP_HEIGHT
	_pivot.y = lerpf(_pivot.y, at.y, 1.0 - exp(-climb * delta))
	var behind: Vector3 = _pivot - at
	if behind.length() > FOLLOW_SLACK:
		_pivot = at + behind.normalized() * FOLLOW_SLACK

	var on_floor: bool = target.is_on_floor() or target.seated
	if on_floor and not _was_on_floor:
		_dip_speed -= clampf(-_fall, 0.0, 14.0) * LAND_DIP * DIP_FAST
	_was_on_floor = on_floor
	_fall = target.velocity.y
	_dip_speed += (-_dip * DIP_FAST * DIP_FAST - _dip_speed * 2.0 * DIP_RING * DIP_FAST) * delta
	_dip += _dip_speed * delta
	var pace: float = Vector2(target.velocity.x, target.velocity.z).length() / Player.WALK_PACE
	var wide: float = clampf(pace, 0.0, 1.2) * SPEED_FOV if mode == Mode.FOLLOW else 0.0
	_speed_fov = lerpf(_speed_fov, wide, 1.0 - exp(-3.0 * delta))


## Sit the camera at `view`, a transform that looks where it should: out over
## the booth, down on an instrument. `steady`, 0 to 1, holds back the lens
## breathing and the room's full-screen effects, for a view in which things
## are read and clicked. `framing`, if given, is the function of the
## picture's shape (`aspect`) that `view` came from: it is asked again when
## the picture changes shape (an instrument's face, square on and filling it).
func enter_seated(
	view: Transform3D, fov: float = BASE_FOV, steady: float = 0.0, framing: Callable = Callable()
) -> void:
	mode = Mode.SEATED
	_seat_view = view
	_seat_yaw = 0.0
	_seat_pitch = 0.0
	_wanted_fov = fov
	_wanted_steady = steady
	_framing = framing
	_framed_for = aspect()


## The picture's shape: its width over its height.
func aspect() -> float:
	var size: Vector2 = get_viewport().get_visible_rect().size
	return size.x / maxf(size.y, 1.0)


## Go back to orbiting the player, starting behind the direction `facing_yaw`.
func enter_follow(facing_yaw: float) -> void:
	mode = Mode.FOLLOW
	_framing = Callable()
	yaw = facing_yaw
	pitch = FOLLOW_PITCH
	_wanted_fov = BASE_FOV
	_wanted_steady = 0.0
	_hold = SMOOTHING
	_pivot_set = false


## Be where the view wants the camera on the next frame, without gliding
## there.
func snap() -> void:
	_snap = true


func _follow_goal(delta: float) -> Transform3D:
	var pivot: Vector3 = _pivot + Vector3(0.0, _dip, 0.0)
	var orbit: Basis = Basis.from_euler(Vector3(pitch, yaw, 0.0))
	var out: Vector3 = orbit * Vector3(0.0, 0.0, 1.0)

	# Pull the camera in front of anything between it and the player: in at
	# once, back out gently.
	var reach: float = FOLLOW_DISTANCE
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		pivot, pivot + out * FOLLOW_DISTANCE
	)
	query.collision_mask = BLOCKS_VIEW
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var hit_position: Vector3 = hit["position"]
		reach = maxf(pivot.distance_to(hit_position) - WALL_MARGIN, 0.4)
	_reach = minf(reach, _reach + REACH_BACK * delta)
	return Transform3D(orbit, pivot + out * _reach)


func _seated_goal() -> Transform3D:
	var look: Basis = Basis.from_euler(Vector3(_seat_pitch, _seat_yaw, 0.0))
	return Transform3D(_seat_view.basis * look, _seat_view.origin)
