class_name GuideMarker
extends Node3D
## A marker bobbing in the air over the instrument to go to: a cone pointing
## down at it with a ring round it, glowing, seen from anywhere in the
## studio. It is in the world, not on the instrument: it follows the place
## of whatever it is aimed at.

## How high over the floor of what it points at, and how far it bobs.
const HEIGHT: float = 2.05
const BOB: float = 0.09
const COLOR: Color = Color(0.3, 1.0, 0.9)
## How fast it comes and goes.
const APPEAR: float = 6.0

var _target: Node3D = null
var _there: float = 0.0
var _clock: float = 0.0
var _look: Node3D


func _init() -> void:
	top_level = true
	_look = Node3D.new()
	add_child(_look)
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = COLOR
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.13
	cone.bottom_radius = 0.0
	cone.height = 0.3
	cone.radial_segments = 20
	_add(cone, paint, Vector3.ZERO)
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.2
	ring.outer_radius = 0.23
	ring.rings = 32
	ring.ring_segments = 8
	_add(ring, paint, Vector3(0.0, 0.17, 0.0))
	visible = false


func _add(mesh: Mesh, paint: Material, at: Vector3) -> void:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = paint
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.position = at
	_look.add_child(part)


func _process(delta: float) -> void:
	var wanted: bool = is_instance_valid(_target)
	_there = move_toward(_there, 1.0 if wanted else 0.0, delta * APPEAR)
	visible = _there > 0.0
	if not visible:
		return
	_clock += delta
	if wanted:
		global_position = _target.global_position + Vector3(0.0, HEIGHT, 0.0)
	_look.position.y = sin(_clock * 3.2) * BOB
	_look.rotation.y = _clock * 1.4
	_look.scale = Vector3.ONE * (0.2 + 0.8 * _there)


## Point at something in the room, or (null) at nothing.
func aim(target: Node3D) -> void:
	_target = target


## What it points at, or null.
func aimed_at() -> Node3D:
	return _target if is_instance_valid(_target) else null
