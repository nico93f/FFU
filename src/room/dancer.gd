class_name Dancer
extends StaticBody3D
## A party guest made of primitives. Hops on the beat, jumps on the kick, and
## stands around looking bored when the music stops.

const RADIUS: float = 0.3

var _figure: Node3D
var _head: Node3D
var _height: float
var _phase: float
var _sway: float
var _energy: float = 0.0


func _init(color: Color, height: float, phase: float) -> void:
	_height = height
	_phase = phase
	_sway = 0.5 + fposmod(phase * 7.3, 1.0)

	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = RADIUS
	shape.height = height
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = height / 2.0
	add_child(collider)

	_figure = Node3D.new()
	add_child(_figure)
	var skin: StandardMaterial3D = Shapes.paint(color, 0.35, 0.5)
	var torso: MeshInstance3D = Shapes.capsule(RADIUS, height * 0.75, skin)
	torso.position.y = height * 0.4
	_figure.add_child(torso)

	_head = Node3D.new()
	_head.position.y = height * 0.88
	_figure.add_child(_head)
	_head.add_child(Shapes.sphere(RADIUS * 0.85, skin))
	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = Shapes.sphere(0.07, Shapes.paint(Color.WHITE, 1.2))
		eye.position = Vector3(side * 0.1, 0.04, -RADIUS * 0.72)
		_head.add_child(eye)


func _process(delta: float) -> void:
	_energy = move_toward(_energy, 1.0 if Music.playing else 0.0, delta * 1.5)
	var beat: float = fposmod(Music.beat_phase + _phase * 0.15, 1.0)
	var hop: float = absf(sin(beat * PI)) * 0.16 * _energy
	var jump: float = Music.level(&"kick") * 0.1 * _energy
	_figure.position.y = hop + jump
	_figure.rotation.z = sin(Music.bar_phase * TAU * 2.0 + _phase * TAU) * 0.14 * _sway * _energy
	_figure.scale.y = 1.0 - Music.level(&"kick") * 0.06 * _energy
	_head.rotation.x = sin(beat * TAU) * 0.25 * _energy
