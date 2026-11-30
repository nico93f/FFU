class_name GearLight
extends MeshInstance3D
## A small light on an instrument that shows something and cannot be
## pressed: a round lens lying on the surface.

## How brightly it was last asked to glow.
var glow: float = 0.0

var _material: StandardMaterial3D
## The colour it was last lit in, or none yet: lit again only when asked
## for something else (iteration 17, package F).
var _color: Color = Color.BLACK
var _lit: bool = false


func _init(radius: float = 0.008) -> void:
	_material = GearLook.plastic(GearLook.CAP, 0.3)
	var lens: CylinderMesh = CylinderMesh.new()
	lens.top_radius = radius * 0.8
	lens.bottom_radius = radius
	lens.height = radius * 0.6
	lens.radial_segments = 16
	mesh = lens
	material_override = _material
	light(Color.BLACK, 0.0)


## Light it in `color`. A `brightness` of 0 is off, 1 clearly lit, 3 and
## more blooms.
func light(color: Color, brightness: float) -> void:
	if _lit and brightness == glow and color == _color:
		return
	_lit = true
	_color = color
	glow = brightness
	_material.albedo_color = GearLook.CAP.lerp(color, clampf(brightness, 0.0, 1.0))
	GearLook.light(_material, color, brightness)
