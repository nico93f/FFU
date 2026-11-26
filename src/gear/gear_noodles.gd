class_name GearNoodles
extends Node3D
## Bendy tubes and balls, drawn afresh every frame: what the arms, legs,
## fingers and toes of `GearHands` are made of.
##
## A noodle is a curve through three points (where it starts, a point it
## bends towards, where it ends) drawn as a row of short cylinders with a
## ball at every joint, so it reads as one soft tube however it is bent or
## stretched. All the cylinders are one mesh drawn many times and all the
## balls another (`MultiMesh`), so twenty fingers cost two draw calls.
##
## Call `begin`, then `tube` and `ball` for everything there is this frame,
## then `finish`. Points are in this node's own space.

## How many cylinders and how many balls there can be in one frame. Twenty
## digits and four limbs at their longest need about 250 of each.
const TUBES: int = 320
const BALLS: int = 400
## Everything drawn is somewhere in this box, so it is never culled.
const REACH: AABB = AABB(Vector3(-4.0, -2.0, -4.0), Vector3(8.0, 6.0, 8.0))
const SIDES: int = 10

var _tubes: MultiMesh = MultiMesh.new()
var _balls: MultiMesh = MultiMesh.new()
var _tube_count: int = 0
var _ball_count: int = 0


func _init(material: Material) -> void:
	var cylinder: CylinderMesh = CylinderMesh.new()
	cylinder.top_radius = 1.0
	cylinder.bottom_radius = 1.0
	cylinder.height = 1.0
	cylinder.radial_segments = SIDES
	cylinder.rings = 0
	cylinder.cap_top = false
	cylinder.cap_bottom = false
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = SIDES + 2
	sphere.rings = 6
	_add(_tubes, cylinder, TUBES, material)
	_add(_balls, sphere, BALLS, material)


func begin() -> void:
	_tube_count = 0
	_ball_count = 0


func finish() -> void:
	_tubes.visible_instance_count = _tube_count
	_balls.visible_instance_count = _ball_count


## A ball of that radius.
func ball(at: Vector3, radius: float) -> void:
	if _ball_count < BALLS:
		_balls.set_instance_transform(
			_ball_count, Transform3D(Basis.from_scale(Vector3.ONE * radius), at)
		)
		_ball_count += 1


## A noodle from `from` to `to` that bends towards `bend`, as thick as
## `radius` where it starts and `end_radius` where it ends, in `segments`
## pieces. The more it bends, the more pieces it wants.
func tube(
	from: Vector3, bend: Vector3, to: Vector3, radius: float, end_radius: float, segments: int
) -> void:
	var last: Vector3 = from
	ball(from, radius)
	for index: int in range(1, segments + 1):
		var along: float = index / float(segments)
		var point: Vector3 = from.lerp(bend, along).lerp(bend.lerp(to, along), along)
		var thick: float = lerpf(radius, end_radius, along)
		_stick(last, point, thick)
		ball(point, thick)
		last = point


## One straight piece.
func _stick(from: Vector3, to: Vector3, radius: float) -> void:
	var along: Vector3 = to - from
	var length: float = along.length()
	if length < 0.0001 or _tube_count >= TUBES:
		return
	var up: Vector3 = along / length
	var across: Vector3 = up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK).normalized()
	var basis: Basis = Basis(across * radius, along, across.cross(up) * radius)
	_tubes.set_instance_transform(_tube_count, Transform3D(basis, (from + to) / 2.0))
	_tube_count += 1


func _add(many: MultiMesh, mesh: Mesh, count: int, material: Material) -> void:
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = count
	many.visible_instance_count = 0
	many.custom_aabb = REACH
	var shown: MultiMeshInstance3D = MultiMeshInstance3D.new()
	shown.multimesh = many
	shown.material_override = material
	add_child(shown)
