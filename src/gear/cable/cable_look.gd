class_name CableLook
extends RefCounted
## How a cable is drawn (iteration 15, package E): one mesh for every cable,
## rings of vertices that only say how far along the cable they are and
## where round it (`mesh`), put where the rope is by the shader
## (`shaders/cable.gdshader`), which is handed the rope's points each frame
## it moves. A cable is one draw (and its shadow), however it lies.

const SHADER: Shader = preload("res://src/gear/cable/shaders/cable.gdshader")
## Rings between two points of the rope, and vertices round a ring.
const BETWEEN: int = 4
const ROUND: int = 8
## The rubber, and how bright a light running down it is.
const RUBBER: Color = Color(0.045, 0.045, 0.055)

static var _mesh: ArrayMesh = null


## The tube every cable is drawn with.
static func mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var rings: int = (CableRope.COUNT - 1) * BETWEEN + 1
	var at: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var order: PackedInt32Array = PackedInt32Array()
	for ring: int in rings:
		var along: float = float(ring) / BETWEEN
		for corner: int in ROUND:
			at.append(Vector3(along, TAU * corner / ROUND, 0.0))
			normals.append(Vector3.UP)
	for ring: int in rings - 1:
		for corner: int in ROUND:
			var a: int = ring * ROUND + corner
			var b: int = ring * ROUND + (corner + 1) % ROUND
			var c: int = a + ROUND
			var d: int = b + ROUND
			order.append_array(PackedInt32Array([a, c, b, b, c, d]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = order
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _mesh


## A cable's own paint: the shader, with its rope's points to come.
static func paint(radius: float) -> ShaderMaterial:
	var made: ShaderMaterial = ShaderMaterial.new()
	made.shader = SHADER
	made.set_shader_parameter(&"thick", radius)
	made.set_shader_parameter(&"rubber", RUBBER)
	return made


## Hand the shader where the rope is now.
static func show(paint_of: ShaderMaterial, rope: CableRope) -> void:
	paint_of.set_shader_parameter(&"points", rope.points)
	paint_of.set_shader_parameter(&"sides", rope.sides())
	paint_of.set_shader_parameter(&"thick", rope.thickness())
