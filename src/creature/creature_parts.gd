class_name CreatureParts
extends RefCounted
## The pieces creatures are built from: blobs, noodles and eyes. Every piece
## of every creature shares one of four meshes and one of three materials,
## and what differs (colour, taper, bend, where an eye looks) is set on the
## piece itself as a shader instance parameter. That is what lets the renderer
## draw a crowd in a handful of batches.

const BLOB_SHADER: Shader = preload("res://src/creature/shaders/creature_blob.gdshader")
const NOODLE_SHADER: Shader = preload("res://src/creature/shaders/creature_noodle.gdshader")
const EYE_SHADER: Shader = preload("res://src/creature/shaders/creature_eye.gdshader")

const TINT: StringName = &"tint"
const TINT_LOW: StringName = &"tint_low"
const SPLIT: StringName = &"split"
const TAPER: StringName = &"taper"
const GLOW: StringName = &"glow"
const SHAPE: StringName = &"shape"
const LOOK: StringName = &"look"
const LID: StringName = &"lid"
const PUPIL: StringName = &"pupil"
const WHITE: StringName = &"white"
const DARK: StringName = &"dark"
const SKIN: StringName = &"skin"
const SHINE: StringName = &"shine"
const FADE: StringName = &"fade"
const FACETS: StringName = &"facets"
## How much a box's edges are picked out, so that it reads as a box where
## nothing lights it but its own glow.
const BOX_FACETS: float = 0.35

## How round things are. A creature is a dozen or so of these, and a crowd is
## hundreds of creatures.
const AROUND: int = 20
const RINGS: int = 10
const NOODLE_AROUND: int = 8
const NOODLE_RINGS: int = 9
## How far a noodle is thinned when it is stretched past its length.
const THINNEST: float = 0.4
## A noodle's mesh is one unit long, but the shader draws it as long as its
## limb: this is the box it is culled by, generous enough for a long arm at
## full stretch.
const NOODLE_BOUNDS: AABB = AABB(Vector3(-1.5, -0.3, -1.5), Vector3(3.0, 3.6, 3.0))

static var _meshes: Dictionary[int, Mesh] = {}
static var _noodle_mesh: Mesh = null
static var _materials: Dictionary[Shader, ShaderMaterial] = {}


## A blob of a given shape, stretched to `size` (width, height, depth), with
## its middle at the node's origin.
static func blob(
	shape: CreatureRecipe.Shape,
	size: Vector3,
	color: Color,
	glow: float,
	taper: float = 0.0,
	low: Color = Color.BLACK,
	split: float = 0.0
) -> MeshInstance3D:
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = _blob_mesh(shape)
	made.material_override = _material(BLOB_SHADER)
	made.scale = size
	made.set_instance_shader_parameter(TINT, color)
	made.set_instance_shader_parameter(GLOW, glow)
	if taper != 0.0:
		made.set_instance_shader_parameter(TAPER, taper)
	if shape == CreatureRecipe.Shape.BOX:
		made.set_instance_shader_parameter(FACETS, BOX_FACETS)
	if split > 0.0:
		made.set_instance_shader_parameter(TINT_LOW, low)
		made.set_instance_shader_parameter(SPLIT, split - 0.5)
	return made


## A noodle, to be laid between two points with `bend` every frame.
static func noodle(color: Color, glow: float) -> MeshInstance3D:
	var made: MeshInstance3D = MeshInstance3D.new()
	if _noodle_mesh == null:
		var tube: CylinderMesh = CylinderMesh.new()
		tube.top_radius = 0.5
		tube.bottom_radius = 0.5
		tube.height = 1.0
		tube.radial_segments = NOODLE_AROUND
		tube.rings = NOODLE_RINGS
		tube.custom_aabb = NOODLE_BOUNDS
		_noodle_mesh = tube
	made.mesh = _noodle_mesh
	made.material_override = _material(NOODLE_SHADER)
	made.set_instance_shader_parameter(TINT, color)
	made.set_instance_shader_parameter(GLOW, glow)
	return made


## Lay a noodle from one point to another, in its parent's space. It is
## `length` long: with its ends nearer than that it bows out towards `toward`,
## with them further apart it stretches and thins. `tip` below 1 tapers it.
## `least_bow` keeps it from ever being quite straight: a noodle, not a stick.
static func bend(
	made: MeshInstance3D,
	from: Vector3,
	to: Vector3,
	toward: Vector3,
	length: float,
	radius: float,
	tip: float = 1.0,
	least_bow: float = 0.0
) -> void:
	var chord: Vector3 = to - from
	var span: float = chord.length()
	if span < 0.001:
		chord = Vector3(0.0, -0.001, 0.0)
		span = 0.001
	var along: Vector3 = chord / span
	var side: Vector3 = toward - along * toward.dot(along)
	if side.length_squared() < 0.0001:
		side = along.cross(Vector3.RIGHT if absf(along.x) < 0.9 else Vector3.UP)
	side = side.normalized()
	var bow: float = 0.0
	if span < length:
		bow = sqrt(length * length - span * span) * 0.45
	else:
		radius *= maxf(sqrt(length / span), THINNEST)
	bow = maxf(bow, least_bow)
	made.transform = Transform3D(Basis(side, along, side.cross(along)), from)
	made.set_instance_shader_parameter(SHAPE, Vector4(bow, span, radius, tip))


## An eye of a given radius, looking along -Z.
static func eye(
	radius: float, white: Color, dark: Color, skin: Color, pupil: float, glow: float
) -> MeshInstance3D:
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = _blob_mesh(CreatureRecipe.Shape.BALL)
	made.material_override = _material(EYE_SHADER)
	made.scale = Vector3.ONE * radius * 2.0
	made.set_instance_shader_parameter(WHITE, white)
	made.set_instance_shader_parameter(DARK, dark)
	made.set_instance_shader_parameter(SKIN, skin)
	made.set_instance_shader_parameter(GLOW, glow)
	# `pupil` is its width against the eye's; the shader wants the cosine of
	# the angle it covers.
	made.set_instance_shader_parameter(PUPIL, cos(asin(clampf(pupil, 0.05, 0.95))))
	return made


static func _blob_mesh(shape: CreatureRecipe.Shape) -> Mesh:
	if _meshes.has(shape):
		return _meshes[shape]
	var mesh: Mesh
	match shape:
		CreatureRecipe.Shape.PILL:
			mesh = _pill_mesh()
		CreatureRecipe.Shape.BOX:
			mesh = BoxMesh.new()
		CreatureRecipe.Shape.DRUM:
			var drum: CylinderMesh = CylinderMesh.new()
			drum.top_radius = 0.5
			drum.bottom_radius = 0.5
			drum.height = 1.0
			drum.radial_segments = AROUND
			mesh = drum
		_:
			var ball: SphereMesh = SphereMesh.new()
			ball.radius = 0.5
			ball.height = 1.0
			ball.radial_segments = AROUND
			ball.rings = RINGS
			mesh = ball
	_meshes[shape] = mesh
	return mesh


## A pill that fills the same unit box as the other shapes: a capsule twice
## as tall as wide, squeezed to half its height. Stretched to a size, its
## rounded ends are each a quarter of the height.
static func _pill_mesh() -> Mesh:
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = 0.5
	capsule.height = 2.0
	capsule.radial_segments = AROUND
	capsule.rings = RINGS / 2
	var arrays: Array = capsule.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for index: int in points.size():
		points[index].y *= 0.5
		normals[index] = (normals[index] * Vector3(1.0, 2.0, 1.0)).normalized()
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _material(shader: Shader) -> ShaderMaterial:
	if not _materials.has(shader):
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = shader
		_materials[shader] = material
	return _materials[shader]
