class_name Speaker
extends Node3D
## A speaker stack whose cones punch outwards with the kick drum.
## Origin at floor level, cones face +Z.

const CABINET: Vector3 = Vector3(1.3, 2.6, 1.0)
const CONE_HEIGHTS: Array[float] = [0.75, 1.85]
const CONE_RADIUS: float = 0.42

var _cones: Array[MeshInstance3D] = []
var _rims: Array[StandardMaterial3D] = []
var _cabinet: Node3D


func _init(tint: Color) -> void:
	_cabinet = Shapes.solid_box(CABINET, Shapes.paint(Color(0.06, 0.06, 0.08), 0.0, 0.9))
	_cabinet.position.y = CABINET.y / 2.0
	add_child(_cabinet)
	for height: float in CONE_HEIGHTS:
		var rim: StandardMaterial3D = Shapes.paint(tint, 1.5, 0.3)
		var ring: MeshInstance3D = Shapes.cylinder(CONE_RADIUS + 0.06, 0.04, rim)
		ring.rotation.x = PI / 2.0
		ring.position = Vector3(0.0, height, CABINET.z / 2.0 + 0.01)
		add_child(ring)
		_rims.append(rim)

		var cone: MeshInstance3D = Shapes.cylinder(
			CONE_RADIUS, 0.08, Shapes.paint(Color(0.13, 0.13, 0.16))
		)
		cone.rotation.x = PI / 2.0
		cone.position = Vector3(0.0, height, CABINET.z / 2.0 + 0.04)
		add_child(cone)
		_cones.append(cone)


func _process(_delta: float) -> void:
	var kick: float = Music.level(&"kick")
	var punch: float = kick * kick
	for i: int in _cones.size():
		_cones[i].position.z = CABINET.z / 2.0 + 0.04 + punch * 0.16
		_cones[i].scale = Vector3.ONE * (1.0 + punch * 0.12)
		_rims[i].emission_energy_multiplier = 1.0 + kick * 7.0
	_cabinet.scale = Vector3.ONE * (1.0 + punch * 0.025)
