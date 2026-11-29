class_name ClubBeams
extends MultiMeshInstance3D
## The show's beams in the haze, drawn as cones of light (iteration 9,
## package E): one mesh and one draw for all of them, however many, and no
## lamp each (`shaders/beam.gdshader`). `ClubShow` says every frame where
## each is: `begin()`, `add(...)` for each, `end()`.

const SHADER: Shader = preload("res://src/room/shaders/beam.gdshader")
## How narrow a cone is at the lamp, as a share of its far end.
const NARROW: float = 0.07

## How many are drawn now.
var drawn: int = 0

var _next: int = 0


func _init(most: int) -> void:
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = NARROW
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.radial_segments = 20
	cone.rings = 6
	cone.cap_top = false
	cone.cap_bottom = false
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	cone.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = cone
	multimesh.instance_count = maxi(most, 1)
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The cones are all over the hall: never culled as one small thing.
	custom_aabb = AABB(Vector3(-60.0, -5.0, -60.0), Vector3(120.0, 30.0, 120.0))


func begin() -> void:
	_next = 0


## A cone from `from` (in this node's space) along `aim` (a unit vector),
## `length` long and `wide` in radius at its far end, in `colour`, `bright`
## from 0 to 1. `even` 1 is a line of light, as bright at its far end as at
## the lamp (a beam thins out along its length).
func add(
	from: Vector3,
	aim: Vector3,
	length: float,
	wide: float,
	colour: Color,
	bright: float,
	even: float = 0.0
) -> void:
	if _next >= multimesh.instance_count or bright <= 0.002 or length <= 0.05:
		return
	# The mesh's top (y +0.5) is at the lamp: its y axis points back along
	# the beam.
	var back: Vector3 = -aim
	var side: Vector3 = back.cross(Vector3.RIGHT)
	if side.length_squared() < 0.001:
		side = back.cross(Vector3.FORWARD)
	side = side.normalized()
	var other: Vector3 = side.cross(back)
	var shape: Basis = Basis(side * wide, back * length, other * wide)
	multimesh.set_instance_transform(_next, Transform3D(shape, from + aim * length * 0.5))
	colour.a = clampf(bright, 0.0, 1.0)
	multimesh.set_instance_color(_next, colour)
	multimesh.set_instance_custom_data(_next, Color(even, 0.0, 0.0, 0.0))
	_next += 1


func end() -> void:
	drawn = _next
	multimesh.visible_instance_count = _next
