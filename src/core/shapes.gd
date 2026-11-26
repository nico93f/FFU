class_name Shapes
extends RefCounted
## Helpers for building the world out of primitive meshes in code.


## A flat-coloured material. `glow` above zero makes it emit its own colour,
## which the environment's glow pass turns into bloom.
static func paint(color: Color, glow: float = 0.0, roughness: float = 0.7) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material


static func box(size: Vector3, material: Material) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	return _instance(mesh, material)


static func sphere(radius: float, material: Material) -> MeshInstance3D:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	return _instance(mesh, material)


static func cylinder(radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 24
	return _instance(mesh, material)


static func capsule(radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh: CapsuleMesh = CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 24
	return _instance(mesh, material)


## A wedge `size.x` wide that rises by `size.y` over `size.z`, highest at
## its far (-Z) end. Its origin is the middle of the box around it.
static func wedge(size: Vector3, material: Material) -> MeshInstance3D:
	var prism: PrismMesh = PrismMesh.new()
	prism.size = Vector3(size.z, size.y, size.x)
	prism.left_to_right = 1.0
	var made: MeshInstance3D = _instance(prism, material)
	made.rotation.y = PI / 2.0
	return made


## A box you can walk into: mesh plus a matching static collider.
static func solid_box(size: Vector3, material: Material) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	body.add_child(box(size, material))
	return body


static func _instance(mesh: Mesh, material: Material) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	return instance
