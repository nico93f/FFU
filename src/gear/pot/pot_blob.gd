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
##
## Since iteration 15's package F a blob has eyes (`eyes`), painted on its
## dome by its shader: open while it is `awake` (the next turn of BUSY writes
## its drums), shut asleep, eased between; and a tag BY HAND under its words
## (`by_hand`), orange, while a hit of its drums was changed by hand on the
## drum machine.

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

## The dome's radius and height, unsquashed.
var radius: float
var height: float
## Its colour and how brightly it was last asked to glow.
var tint: Color = Color.WHITE
var glow: float = 0.0
## Whether it has eyes, whether they are open (the next turn of BUSY writes
## it), and whether a hit of its drums was changed by hand.
var eyes: bool = false
var awake: bool = true
var by_hand: bool = false:
	set(on):
		by_hand = on
		if _tag != null:
			_tag.visible = on
## Ringed in white: held, the next turn of BUSY writes it alone. Its edge
## glows white all round, as it is seen.
var ringed: bool = false:
	set(on):
		if on != ringed:
			ringed = on
			_material.set_shader_parameter(&"ringed", 1.0 if on else 0.0)

var _dome: Node3D
var _tag: Label3D = null
## How open its eyes are, 0 to 1, as they ease.
var _open: float = 1.0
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
	_material.set_shader_parameter(&"spots", 1.0 if stem > 0.0 else 0.0)
	# Its name across the top, and under it, towards the player, the drums it
	# plays and its key (three lines: the eyes are over the name).
	var lines: PackedStringArray = text.split("\n")
	var tall_of: Array[float] = [0.3, 0.17, 0.17]
	var along_of: Array[float] = [0.08, 0.42, 0.68]
	var up_of: Array[float] = [1.01, 0.94, 0.77]
	if lines.size() < 3:
		along_of = [-0.08, 0.4, 0.4]
		up_of = [1.0, 0.93, 0.93]
		tall_of = [0.3, 0.2, 0.2]
	for line: int in mini(lines.size(), 3):
		if lines[line].is_empty():
			continue
		var tall: float = radius * tall_of[line]
		var label: Label3D = GearLook.print_on(lines[line], tall, GearLook.DARK_INK)
		label.position = Vector3(0.0, height * up_of[line], radius * along_of[line])
		label.position.y += GearLook.PRINT_LIFT
		label.rotation.x = -PI / 2.0 + (0.0 if line == 0 else 0.5)
		label.outline_size = 6
		label.outline_modulate = Color(1.0, 1.0, 1.0, 0.25)
		_dome.add_child(label)
	if lines.size() >= 3:
		eyes = true
		_material.set_shader_parameter(&"eyes", 1.0)
		_tag = GearLook.print_on("BY HAND", radius * 0.2, Color(0.12, 0.05, 0.0))
		_tag.outline_size = 10
		_tag.outline_modulate = PlugLook.BY_HAND
		_tag.position = Vector3(0.0, height * 0.55 + GearLook.PRINT_LIFT, radius * 0.86)
		_tag.rotation.x = -PI / 2.0 + 0.9
		_tag.visible = false
		_dome.add_child(_tag)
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
	if eyes:
		var open: float = move_toward(_open, 1.0 if awake else 0.0, delta * 6.0)
		if open != _open:
			_open = open
			_material.set_shader_parameter(&"awake", open)


## How open its eyes are now, 0 (asleep) to 1: for tests.
func eyes_open() -> float:
	return _open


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
