class_name ThingMesh
extends RefCounted
## Puts the look of a kind of thing together out of primitives, as one mesh
## with one surface and one material shared by every thing there is
## (`shaders/thing.gdshader`). What differs between parts is written into the
## mesh: the colour of each corner, and in the colour's alpha how much it
## shines (0 plastic, towards 1 metal, 1 a mirror tile).
##
## So a chair of twelve boxes is one mesh, one node and one draw, and two
## hundred chairs are drawn together.

const SHADER: Shader = preload("res://src/props/shaders/thing.gdshader")
## A part that shines this much or more is drawn as flat mirror tiles.
const MIRROR: float = 1.0

static var _material: ShaderMaterial = null

## The box around everything added so far.
var bounds: AABB = AABB()

var _points: PackedVector3Array = PackedVector3Array()
var _normals: PackedVector3Array = PackedVector3Array()
var _colors: PackedColorArray = PackedColorArray()
var _tiles: PackedVector2Array = PackedVector2Array()


## The one material of every thing.
static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	return _material


## Add a primitive at `at`, in `color`. `paint`, if given, is asked for the
## colour of every triangle by where it is on the primitive (its UV, a
## `Vector2`), which is how a ball gets its stripes with hard edges.
## `tiles` cuts the primitive's UV into that many mirror tiles each way, each
## with a brightness of its own.
func add(
	part: PrimitiveMesh,
	at: Transform3D,
	color: Color,
	shine: float = 0.0,
	paint: Callable = Callable(),
	tiles: Vector2i = Vector2i.ZERO
) -> void:
	var arrays: Array = part.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var turn: Basis = at.basis.inverse().transposed()
	for corner: int in range(0, indices.size(), 3):
		var middle: Vector2 = (
			(uvs[indices[corner]] + uvs[indices[corner + 1]] + uvs[indices[corner + 2]]) / 3.0
		)
		var tint: Color = color
		if paint.is_valid():
			tint = paint.call(middle)
		tint = tint.srgb_to_linear()
		tint.a = shine
		var tile: Vector2 = Vector2.ZERO
		if tiles != Vector2i.ZERO:
			var cell: Vector2i = Vector2i((middle * Vector2(tiles)).floor())
			tile.x = fposmod(sin(cell.x * 12.9898 + cell.y * 78.233) * 43758.5453, 1.0)
		for each: int in 3:
			var index: int = indices[corner + each]
			var point: Vector3 = at * points[index]
			_points.append(point)
			_normals.append((turn * normals[index]).normalized())
			_colors.append(tint)
			_tiles.append(tile)
			bounds = AABB(point, Vector3.ZERO) if _points.size() == 1 else bounds.expand(point)


## The mesh, with everything moved by `shift`.
func build(shift: Vector3 = Vector3.ZERO) -> ArrayMesh:
	var points: PackedVector3Array = _points.duplicate()
	for index: int in points.size():
		points[index] += shift
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _tiles
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material())
	return mesh
