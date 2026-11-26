class_name Rail
extends Node3D
## A railing: posts and a bar along each stretch of it, and a thin solid
## wall from what it stands on up to its top, so that the player and things
## are stopped by it. Lay it out with `run` (each stretch straight, level or
## sloping down a ramp), then call `finish` once.
##
## Posts and bars are each one `MultiMesh`, so a long rail is two draw calls.

const POST_RADIUS: float = 0.028
const BAR: float = 0.045
const THICK: float = 0.06

var height: float
var apart: float
var paint: Material

var _posts: Array[Transform3D] = []
var _bars: Array[Transform3D] = []
var _body: StaticBody3D


func _init(how_high: float, posts_apart: float, material: Material) -> void:
	height = how_high
	apart = posts_apart
	paint = material
	_body = StaticBody3D.new()
	add_child(_body)


## A straight stretch from `from` to `to`, both points on what it stands on.
func run(from: Vector3, to: Vector3) -> void:
	var along: Vector3 = to - from
	var flat: Vector3 = Vector3(along.x, 0.0, along.z)
	var side: Vector3 = flat.normalized().cross(Vector3.UP) * THICK * 0.5
	var up: Vector3 = Vector3.UP * height
	var points: PackedVector3Array = PackedVector3Array()
	for end: Vector3 in [from, to]:
		for out: Vector3 in [side, -side]:
			points.append(end + out)
			points.append(end + out + up)
	var shape: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	shape.points = points
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	_body.add_child(collider)

	var count: int = maxi(ceili(flat.length() / apart), 1)
	for index: int in count + 1:
		var at: Vector3 = from.lerp(to, float(index) / count)
		_posts.append(Transform3D(Basis.from_scale(Vector3(1.0, height, 1.0)), at + up * 0.5))
	var stretched: Basis = (
		Basis.looking_at(along.normalized(), Vector3.UP)
		* Basis.from_scale(Vector3(BAR, BAR, along.length() + BAR))
	)
	_bars.append(Transform3D(stretched, (from + to) * 0.5 + up))


## Make the posts and bars that were laid out.
func finish() -> void:
	var post: CylinderMesh = CylinderMesh.new()
	post.top_radius = POST_RADIUS
	post.bottom_radius = POST_RADIUS
	post.height = 1.0
	post.radial_segments = 8
	post.rings = 1
	add_child(_many(post, _posts))
	var bar: BoxMesh = BoxMesh.new()
	bar.size = Vector3.ONE
	add_child(_many(bar, _bars))


func _many(mesh: Mesh, places: Array[Transform3D]) -> MultiMeshInstance3D:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places.size()
	for index: int in places.size():
		many.set_instance_transform(index, places[index])
	var drawn: MultiMeshInstance3D = MultiMeshInstance3D.new()
	drawn.multimesh = many
	drawn.material_override = paint
	return drawn
