class_name LugKnob
extends GearPart
## THE KNOB of the Lug: a cream dish the size of a dinner plate on a dark
## bezel, with a ring of light round it from SUB at seven o'clock to GROWL at
## five, lit as far as the knob is turned, that swells with the bass. Its
## origin is the middle of its foot, on the surface it stands on.
##
## It is not a `GearKnob`: the Lug turns it itself, from a drag, the wheel
## and keys (`Lug.turn_knob`), and sets `value`. Round its rim are five grip
## points that turn with it (`grips`): parts no pointer finds, for the
## fingers of the hand that closes round it (`LugHands`).

const RING_SHADER: Shader = preload("res://src/gear/shaders/ring.gdshader")
## How far the knob turns, from SUB to GROWL: as every knob in the game.
const SWEEP: float = 1.5 * PI
const RADIUS: float = 0.125
const HEIGHT: float = 0.05
## The ring's plane, half its width: the lit band is from 0.68 to 0.92 of it.
const RING_HALF: float = 0.19
## Ridges round its rim.
const RIDGES: int = 24
const CREAM: Color = Color(0.93, 0.88, 0.76)
const CREAM_HELD: Color = Color(1.0, 0.95, 0.84)
const RIM: Color = Color(0.62, 0.57, 0.48)
## How bright the ring is at rest, and how much more with the bass at its
## loudest; and how much it swells then.
const GLOW: float = 0.75
const BASS_GLOW: float = 1.1
const SWELL: float = 0.07
## Where the fingers go, as angles round the rim from the far side,
## clockwise seen from above: four over the far side and the thumb round
## the near one.
const GRIP_ANGLES: Array[float] = [-1.15, -0.45, 0.25, 0.95, 2.6]

## How far it is turned, 0 (SUB) to 1 (GROWL).
var value: float = 0.0:
	set(to):
		value = clampf(to, 0.0, 1.0)
		_cap.rotation.y = -(value - 0.5) * SWEEP
		_ring.set_shader_parameter(&"value", value)
## The ring's colour: the bass's.
var tint: Color = Color(0.3, 0.6, 1.0):
	set(to):
		tint = to
		_ring.set_shader_parameter(&"tint", Vector3(to.r, to.g, to.b))
## How loud the bass is now, 0 to 1: the ring swells and brightens with it.
var swell: float = 0.0
## Whether the track's sound is the knob's: if not (a sound chosen on the
## keyboard), the ring is dim and only shows where the knob was left.
var owned: bool = true
## The five points the fingers of a gripping hand go to, turning with it.
var grips: Array[GearPart] = []

var _cap: Node3D
var _dish: StandardMaterial3D
var _ring: ShaderMaterial
var _ring_node: MeshInstance3D
var _shown_glow: float = -1.0


func _init(part_id: String) -> void:
	id = part_id
	var bezel: MeshInstance3D = Shapes.cylinder(
		RADIUS + 0.014, 0.012, Shapes.paint(GearLook.CHASSIS, 0.0, 0.4)
	)
	bezel.position.y = 0.006
	add_child(bezel)

	_ring = ShaderMaterial.new()
	_ring.shader = RING_SHADER
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * RING_HALF * 2.0
	_ring_node = MeshInstance3D.new()
	_ring_node.mesh = plane
	_ring_node.material_override = _ring
	_ring_node.position.y = 0.0015
	add_child(_ring_node)

	_cap = Node3D.new()
	_cap.position.y = 0.012
	add_child(_cap)
	var rim: MeshInstance3D = Shapes.cylinder(RADIUS, HEIGHT * 0.7, Shapes.paint(RIM, 0.0, 0.55))
	rim.position.y = HEIGHT * 0.35
	_cap.add_child(rim)
	_dish = GearLook.plastic(CREAM, 0.42)
	var dish: MeshInstance3D = Shapes.cylinder(RADIUS * 0.93, HEIGHT * 0.3, _dish)
	(dish.mesh as CylinderMesh).bottom_radius = RADIUS
	(dish.mesh as CylinderMesh).radial_segments = 48
	dish.position.y = HEIGHT * 0.85
	_cap.add_child(dish)
	# A dimple in the middle, and the pointer: a dark groove to the rim.
	var dimple: MeshInstance3D = Shapes.cylinder(
		RADIUS * 0.22, 0.004, Shapes.paint(CREAM.darkened(0.18), 0.0, 0.6)
	)
	dimple.position.y = HEIGHT + 0.001
	_cap.add_child(dimple)
	var pointer: MeshInstance3D = Shapes.box(
		Vector3(0.012, 0.004, RADIUS * 0.62), Shapes.paint(Color(0.08, 0.08, 0.1), 0.0, 0.5)
	)
	pointer.position = Vector3(0.0, HEIGHT + 0.001, -RADIUS * 0.6)
	_cap.add_child(pointer)
	# Ridges round the rim, to grip by: one mesh drawn many times.
	var bump: BoxMesh = BoxMesh.new()
	bump.size = Vector3(0.012, HEIGHT * 0.6, 0.008)
	var ridges: MultiMesh = MultiMesh.new()
	ridges.transform_format = MultiMesh.TRANSFORM_3D
	ridges.mesh = bump
	ridges.instance_count = RIDGES
	for ridge: int in RIDGES:
		var turn: float = ridge * TAU / RIDGES
		var place: Vector3 = Vector3(sin(turn) * RADIUS, HEIGHT * 0.35, -cos(turn) * RADIUS)
		ridges.set_instance_transform(ridge, Transform3D(Basis(Vector3.UP, -turn), place))
	var ridged: MultiMeshInstance3D = MultiMeshInstance3D.new()
	ridged.multimesh = ridges
	ridged.material_override = Shapes.paint(RIM.darkened(0.25), 0.0, 0.6)
	_cap.add_child(ridged)

	for angle: float in GRIP_ANGLES:
		var grip: GearPart = GearPart.new()
		grip.id = "grip"
		grip.position = Vector3(sin(angle), 0.0, -cos(angle)) * RADIUS * 0.96
		grip.touch = Vector3(0.0, HEIGHT * 0.75, 0.0)
		_cap.add_child(grip)
		grips.append(grip)

	var reach: float = RING_HALF * 0.9
	hit = AABB(Vector3(-reach, 0.0, -reach), Vector3(reach * 2.0, HEIGHT + 0.02, reach * 2.0))
	touch = Vector3(0.0, HEIGHT + 0.012, 0.0)
	value = LugPath.HOME
	tint = tint


func _process(_delta: float) -> void:
	_dish.albedo_color = CREAM_HELD if held or hovered else CREAM
	var glow: float = (GLOW + swell * BASS_GLOW) if owned else 0.35
	if absf(glow - _shown_glow) > 0.01:
		_shown_glow = glow
		_ring.set_shader_parameter(&"glow", glow)
	var size: float = 1.0 + (swell * SWELL if owned else 0.0)
	_ring_node.scale = Vector3(size, 1.0, size)


## How far the cap is turned now, in radians, clockwise seen from above.
func angle() -> float:
	return -_cap.rotation.y
