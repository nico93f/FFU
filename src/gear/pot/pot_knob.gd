class_name PotKnob
extends GearKnob
## The Bop Pot's BUSY knob in the middle of the pot: a big cream sweet of a
## knob with a fat pointer, turned by a fingertip. It is a `GearKnob`, so the
## instrument turns it (a drag, the wheel) and its ring of light shows where
## it stands; it only looks different.

const CREAM: Color = Color(0.96, 0.91, 0.82)
const CREAM_HOVER: Color = Color(1.0, 0.96, 0.9)
const CREAM_HELD: Color = Color(0.85, 0.8, 0.72)
const POINTER: Color = Color(0.25, 0.12, 0.2)


func _init(part_id: String, knob_radius: float, knob_height: float) -> void:
	super(part_id, knob_radius, knob_height)
	_body.roughness = 0.18
	var top: SphereMesh = SphereMesh.new()
	top.radius = knob_radius
	top.height = knob_radius
	top.is_hemisphere = true
	var dome: MeshInstance3D = MeshInstance3D.new()
	dome.mesh = top
	dome.material_override = _body
	dome.position.y = knob_height
	dome.scale = Vector3(1.0, 0.35, 1.0)
	_cap.add_child(dome)
	_pointer.material_override = Shapes.paint(POINTER, 0.0, 0.4)
	_pointer.scale = Vector3(1.6, 1.0, 1.1)
	_pointer.position.y = knob_height + knob_radius * 0.3
	hit.size.y = knob_height + knob_radius * 0.35
	touch.y = hit.size.y


func _process(delta: float) -> void:
	super(delta)
	_body.albedo_color = CREAM_HELD if held else (CREAM_HOVER if hovered else CREAM)
