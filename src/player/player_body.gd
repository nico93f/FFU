class_name PlayerBody
extends Node3D
## The player's placeholder body: a few primitives, animated in code.
## Origin is at the feet and it faces -Z.

const SKIN: Color = Color(1.0, 0.48, 0.2)
const DARK: Color = Color(0.12, 0.1, 0.16)
const TORSO_HEIGHT: float = 0.78
const HEAD_HEIGHT: float = 1.48
const FOOT_SPREAD: float = 0.17
const HAND_SPREAD: float = 0.42
const SEAT_DROP: float = 0.28

var _torso: MeshInstance3D
var _head: Node3D
var _feet: Array[MeshInstance3D] = []
var _hands: Array[MeshInstance3D] = []
var _stride: float = 0.0
var _sit: float = 0.0


func _init() -> void:
	var skin: StandardMaterial3D = Shapes.paint(SKIN, 0.25, 0.5)
	var dark: StandardMaterial3D = Shapes.paint(DARK)
	_torso = Shapes.capsule(0.3, 1.0, skin)
	add_child(_torso)

	_head = Node3D.new()
	add_child(_head)
	_head.add_child(Shapes.sphere(0.27, skin))
	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = Shapes.sphere(0.075, Shapes.paint(Color.WHITE, 1.2))
		eye.position = Vector3(side * 0.11, 0.05, -0.22)
		_head.add_child(eye)
		var pupil: MeshInstance3D = Shapes.sphere(0.035, dark)
		pupil.position = Vector3(side * 0.11, 0.05, -0.285)
		_head.add_child(pupil)

		var foot: MeshInstance3D = Shapes.sphere(0.13, dark)
		foot.scale = Vector3(1.0, 0.7, 1.5)
		add_child(foot)
		_feet.append(foot)

		var hand: MeshInstance3D = Shapes.sphere(0.1, skin)
		add_child(hand)
		_hands.append(hand)
	animate(0.0, 0.0, false)


## Call every frame. `speed` is horizontal speed in metres per second.
func animate(delta: float, speed: float, seated: bool) -> void:
	_sit = move_toward(_sit, 1.0 if seated else 0.0, delta * 5.0)
	_stride += delta * speed * 2.6
	var walk: float = clampf(speed / 3.0, 0.0, 1.0)
	var groove: float = sin(Music.beat_phase * TAU) * 0.03 if Music.playing else 0.0
	var bob: float = absf(sin(_stride)) * 0.06 * walk + groove
	var drop: float = SEAT_DROP * _sit

	_torso.position = Vector3(0.0, TORSO_HEIGHT + bob - drop, 0.0)
	_head.position = Vector3(0.0, HEAD_HEIGHT + bob * 1.5 - drop, 0.0)
	_head.rotation.x = groove * 4.0

	for i: int in _feet.size():
		var side: float = -1.0 if i == 0 else 1.0
		var swing: float = sin(_stride + (PI if i == 0 else 0.0)) * walk
		var lift: float = maxf(0.0, swing) * 0.12
		var foot_seated: Vector3 = Vector3(side * FOOT_SPREAD, 0.12, -0.3)
		var foot_walking: Vector3 = Vector3(side * FOOT_SPREAD, 0.09 + lift, -swing * 0.28)
		_feet[i].position = foot_walking.lerp(foot_seated, _sit)

		# Seated hands hover over the groovebox and tap on alternate steps.
		var tap: float = 0.0
		if Music.playing and Music.step % 2 == i:
			tap = sin(fposmod(Music.beat_phase * 4.0, 1.0) * PI) * 0.07
		var hand_walking: Vector3 = Vector3(side * HAND_SPREAD, 0.82 + bob, swing * 0.22)
		var hand_seated: Vector3 = Vector3(side * 0.24, 1.0 - tap, -0.48)
		_hands[i].position = hand_walking.lerp(hand_seated, _sit)
