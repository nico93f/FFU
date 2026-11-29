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
const FINISH: StringName = &"finish"
const SPIN: StringName = &"spin"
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

## A ring (a hoop, a halo) fills the same unit box across as a ball, and is
## this thick: as thin as a hoop earring, stretched up and down to be
## thicker.
const RING_TUBE: float = 0.07
const RING_AROUND: int = 36
const RING_TUBE_AROUND: int = 10
## The rough copies the graphics card draws far aliens with from across the
## hall in the dark (iteration 9, package F: `FarCrowd`): the same shapes
## in the same unit box, with fewer sides. A ball 12 sides round is a circle
## to within half a pixel at the size it is drawn there.
const ROUGH_AROUND: int = 12
const ROUGH_RINGS: int = 6
const ROUGH_NOODLE_AROUND: int = 6
const ROUGH_NOODLE_RINGS: int = 5
const ROUGH_RING_AROUND: int = 16
const ROUGH_RING_TUBE_AROUND: int = 6

static var _meshes: Dictionary[int, Mesh] = {}
static var _noodle_mesh: Mesh = null
static var _ring_mesh: Mesh = null
static var _rough: Dictionary[int, Mesh] = {}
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


## A part of something worn (`ItemFit`): a blob of a shape, or with `ring`
## a ring lying flat (its hole up), painted in an item's colours and finish.
## `second` paints it in the item's second colour (a pompom, a band) and
## swaps the two for a pattern. It turns `spin` whirls about its own up axis
## with the music (`wear_clock`), on the graphics card.
static func worn(
	shape: CreatureRecipe.Shape,
	size: Vector3,
	item: Item,
	glow: float,
	second: bool = false,
	taper: float = 0.0,
	spin: float = 0.0,
	ring: bool = false
) -> MeshInstance3D:
	var made: MeshInstance3D = blob(
		shape, size, item.second if second else item.colour, glow, taper
	)
	if ring:
		made.mesh = ring_mesh()
	made.set_instance_shader_parameter(TINT_LOW, item.colour if second else item.second)
	made.set_instance_shader_parameter(FINISH, look(item))
	if spin != 0.0:
		made.set_instance_shader_parameter(SPIN, spin)
	return made


## A noodle that is part of something worn, in the item's colour and finish.
static func worn_noodle(item: Item, glow: float) -> MeshInstance3D:
	var made: MeshInstance3D = noodle(item.colour, glow)
	made.set_instance_shader_parameter(FINISH, look(item))
	return made


## An item's finish and pattern as the shaders take them
## (`shaders/item_finish.gdshaderinc`): the finish plus one, plus eight
## times the pattern for a pattern finish. 0 is a part of the body.
static func look(item: Item) -> float:
	var pattern: int = item.pattern if item.finish == Item.Finish.PATTERN else 0
	return float(item.finish + 1 + 8 * pattern)


## A noodle, to be laid between two points with `bend` every frame.
static func noodle(color: Color, glow: float) -> MeshInstance3D:
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = noodle_mesh()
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


## The ring's mesh: a thin torus lying flat, as wide as the unit box.
static func ring_mesh() -> Mesh:
	if _ring_mesh == null:
		_ring_mesh = _torus(RING_AROUND, RING_TUBE_AROUND)
	return _ring_mesh


## The noodle's mesh: a tube one unit long, which the shader bends.
static func noodle_mesh() -> Mesh:
	if _noodle_mesh == null:
		_noodle_mesh = _tube(NOODLE_AROUND, NOODLE_RINGS)
	return _noodle_mesh


## The rough copies of a blob's, the noodle's and the ring's meshes (the
## graphics card draws far aliens across the hall with them in the dark:
## `FarCrowd`): the same shapes in the same unit box, with fewer sides. A box
## is a box.
static func rough_blob(shape: CreatureRecipe.Shape) -> Mesh:
	if not _rough.has(shape):
		match shape:
			CreatureRecipe.Shape.PILL:
				_rough[shape] = _pill_mesh(ROUGH_AROUND, ROUGH_RINGS / 2)
			CreatureRecipe.Shape.BOX:
				_rough[shape] = _blob_mesh(shape)
			CreatureRecipe.Shape.DRUM:
				_rough[shape] = _drum(ROUGH_AROUND)
			_:
				_rough[shape] = _sphere(ROUGH_AROUND, ROUGH_RINGS)
	return _rough[shape]


static func rough_noodle() -> Mesh:
	if not _rough.has(-1):
		_rough[-1] = _tube(ROUGH_NOODLE_AROUND, ROUGH_NOODLE_RINGS)
	return _rough[-1]


static func rough_ring() -> Mesh:
	if not _rough.has(-2):
		_rough[-2] = _torus(ROUGH_RING_AROUND, ROUGH_RING_TUBE_AROUND)
	return _rough[-2]


static func _torus(around_steps: int, tube_steps: int) -> Mesh:
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var indices: PackedInt32Array = PackedInt32Array()
	var middle: float = 0.5 - RING_TUBE
	for step: int in around_steps + 1:
		var around: float = TAU * step / around_steps
		var out: Vector3 = Vector3(cos(around), 0.0, sin(around))
		for tube_step: int in tube_steps + 1:
			var turn: float = TAU * tube_step / tube_steps
			var normal: Vector3 = out * cos(turn) + Vector3.UP * sin(turn)
			points.append(out * middle + normal * RING_TUBE)
			normals.append(normal)
	var across: int = tube_steps + 1
	for step: int in around_steps:
		for tube_step: int in tube_steps:
			var a: int = step * across + tube_step
			var b: int = a + across
			indices.append_array([a, a + 1, b, b, a + 1, b + 1])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _tube(around: int, rings: int) -> Mesh:
	var tube: CylinderMesh = CylinderMesh.new()
	tube.top_radius = 0.5
	tube.bottom_radius = 0.5
	tube.height = 1.0
	tube.radial_segments = around
	tube.rings = rings
	tube.custom_aabb = NOODLE_BOUNDS
	return tube


static func _sphere(around: int, rings: int) -> Mesh:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = around
	ball.rings = rings
	return ball


static func _drum(around: int) -> Mesh:
	var drum: CylinderMesh = CylinderMesh.new()
	drum.top_radius = 0.5
	drum.bottom_radius = 0.5
	drum.height = 1.0
	drum.radial_segments = around
	return drum


static func _blob_mesh(shape: CreatureRecipe.Shape) -> Mesh:
	if _meshes.has(shape):
		return _meshes[shape]
	var mesh: Mesh
	match shape:
		CreatureRecipe.Shape.PILL:
			mesh = _pill_mesh(AROUND, RINGS / 2)
		CreatureRecipe.Shape.BOX:
			mesh = BoxMesh.new()
		CreatureRecipe.Shape.DRUM:
			mesh = _drum(AROUND)
		_:
			mesh = _sphere(AROUND, RINGS)
	_meshes[shape] = mesh
	return mesh


## A pill that fills the same unit box as the other shapes: a capsule twice
## as tall as wide, squeezed to half its height. Stretched to a size, its
## rounded ends are each a quarter of the height.
static func _pill_mesh(around: int, rings: int) -> Mesh:
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = 0.5
	capsule.height = 2.0
	capsule.radial_segments = around
	capsule.rings = rings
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
