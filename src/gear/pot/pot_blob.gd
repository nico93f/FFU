class_name PotBlob
extends GearPart
## A jelly dome on the Bop Pot: slapped with a flat hand, it squashes flat at
## once and, let go, wobbles back up on a loose spring, past where it rests
## and back, a few times. It jiggles with its own sound too, a little at
## every hit (`bump`). The FILL mushroom is one as well, on a stem, with
## spots.
##
## Its origin is the middle of its foot, on the floor of the pot. It lights
## itself in any colour (`light`); the lettering on it squashes with it.

const JELLY: Shader = preload("res://src/gear/pot/shaders/jelly.gdshader")
## How flat a dome is while it is held down, as a part of its height.
const SQUASHED: float = 0.45
## How fast it goes flat (a snap, no bounce), and the spring it comes back
## up on: how fast, and how little it is damped (it overshoots, wobbles and
## settles in about half a second).
const SQUASH_RATE: float = 60.0
const SPRING_SPEED: float = 30.0
const SPRING_DAMPING: float = 0.16
## How it bulges out as it goes flat: 1 keeps its volume.
const BULGE: float = 0.8
## A spot on a mushroom's cap.
const SPOT: Color = Color(1.0, 0.96, 0.88)

## The dome's radius and height, unsquashed.
var radius: float
var height: float
## Its colour and how brightly it was last asked to glow.
var tint: Color = Color.WHITE
var glow: float = 0.0

var _dome: Node3D
var _material: ShaderMaterial
## How tall it is right now, as a part of `height`, and how fast that is
## changing.
var _squash: float = 1.0
var _speed: float = 0.0
## The colour it shows, grey while it is out.
var _grey: float = 0.0


## `stem` above zero stands the dome on a stem that tall: a mushroom.
## `text` is printed on it: a name, and on a second line the key.
func _init(
	part_id: String, dome_radius: float, dome_height: float, stem: float = 0.0, text: String = ""
) -> void:
	id = part_id
	flat = true
	radius = dome_radius
	height = dome_height
	_material = ShaderMaterial.new()
	_material.shader = JELLY
	if stem > 0.0:
		var foot: MeshInstance3D = Shapes.cylinder(
			radius * 0.42, stem, Shapes.paint(Color(0.96, 0.9, 0.8), 0.15, 0.4)
		)
		foot.position.y = stem / 2.0
		add_child(foot)
	_dome = Node3D.new()
	_dome.position.y = stem
	add_child(_dome)
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius
	mesh.is_hemisphere = true
	mesh.radial_segments = 32
	mesh.rings = 12
	var cap: MeshInstance3D = MeshInstance3D.new()
	cap.mesh = mesh
	cap.material_override = _material
	cap.scale = Vector3(1.0, height / radius, 1.0)
	_dome.add_child(cap)
	if stem > 0.0:
		_spots(cap)
	# Its name across the top, and under it, towards the player, its key.
	var lines: PackedStringArray = text.split("\n")
	for line: int in lines.size():
		if lines[line].is_empty():
			continue
		var tall: float = radius * (0.3 if line == 0 else 0.2)
		var label: Label3D = GearLook.print_on(lines[line], tall, GearLook.DARK_INK)
		var along: float = -radius * 0.08 if line == 0 else radius * 0.4
		label.position = Vector3(0.0, height * (1.0 if line == 0 else 0.93), along)
		label.position.y += GearLook.PRINT_LIFT
		label.outline_size = 6
		label.outline_modulate = Color(1.0, 1.0, 1.0, 0.25)
		_dome.add_child(label)
	var reach: float = radius * 1.05
	hit = AABB(Vector3(-reach, 0.0, -reach), Vector3(reach * 2.0, stem + height * 1.1, reach * 2.0))
	touch = Vector3(0.0, stem + height, 0.0)
	light(tint, 0.0)


func _process(delta: float) -> void:
	if held:
		# Down at once, flat, no bounce.
		_squash = lerpf(_squash, SQUASHED, 1.0 - exp(-SQUASH_RATE * delta))
		_speed = 0.0
	else:
		var left: float = minf(delta, 0.1)
		while left > 0.0:
			var step: float = minf(left, 1.0 / 240.0)
			left -= step
			_speed += (
				(
					(1.0 - _squash) * SPRING_SPEED * SPRING_SPEED
					- _speed * 2.0 * SPRING_DAMPING * SPRING_SPEED
				)
				* step
			)
			_squash += _speed * step
	_squash = clampf(_squash, 0.3, 1.6)
	var wide: float = pow(1.0 / _squash, 0.5 * BULGE)
	_dome.scale = Vector3(wide, _squash, wide)
	touch.y = _dome.position.y + height * _squash


## Light it in `color`. A `brightness` of 0 is dark, 1 clearly lit, 3 and
## more blooms. `greyed` 1 shows it grey: out.
func light(color: Color, brightness: float, greyed: float = 0.0) -> void:
	if color == tint and is_equal_approx(brightness, glow) and is_equal_approx(greyed, _grey):
		return
	tint = color
	glow = brightness
	_grey = greyed
	_material.set_shader_parameter(&"tint", Vector3(color.r, color.g, color.b))
	_material.set_shader_parameter(&"glow", brightness)
	_material.set_shader_parameter(&"grey", greyed)


## A jiggle: its sound was hit, `amount` 0 to 1 hard. A dome that is held
## down stays down.
func bump(amount: float) -> void:
	if not held:
		_speed -= amount * 2.2


## How flat it is right now, 1 at rest: for tests.
func squash() -> float:
	return _squash


func _spots(cap: MeshInstance3D) -> void:
	var paint: StandardMaterial3D = Shapes.paint(SPOT, 0.3, 0.35)
	for index: int in 6:
		var turn: float = index * TAU / 6.0 + 0.3
		var up: float = 0.45 if index % 2 == 0 else 0.75
		var spot: MeshInstance3D = Shapes.sphere(radius * 0.17, paint)
		var out: Vector3 = Vector3(cos(turn) * cos(up), sin(up), sin(turn) * cos(up))
		# Lying on the cap: flat along the way out of it.
		var across: Vector3 = out.cross(Vector3.UP).normalized()
		spot.basis = Basis(across, out * 0.35, across.cross(out))
		spot.position = out * radius * 0.98
		cap.add_child(spot)
	var top: MeshInstance3D = Shapes.sphere(radius * 0.2, paint)
	top.position = Vector3(0.0, radius * 0.99, 0.0)
	top.scale = Vector3(1.0, 0.3, 1.0)
	cap.add_child(top)
