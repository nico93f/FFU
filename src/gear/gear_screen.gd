class_name GearScreen
extends Node3D
## The screen of an instrument: where its text is. A flat picture, drawn by
## any `Control`, shown on a sheet of glass that is a part of the object.
##
## Its origin is the middle of its bottom edge. It lies flat and faces up,
## with the top of the picture towards -Z; tip it up towards the player with
## `rotation.x`.
##
## The picture is drawn at `pixels`. Choose that close to the size the screen
## has in the focused view: much larger and small text shimmers, smaller and
## it is soft.

const GLASS: Color = Color(0.01, 0.012, 0.018)
const BEZEL: float = 0.012
const THICKNESS: float = 0.012

## What draws the picture.
var face: Control


func _init(size: Vector2, pixels: Vector2i, drawn_by: Control) -> void:
	face = drawn_by
	var viewport: SubViewport = SubViewport.new()
	viewport.size = pixels
	viewport.disable_3d = true
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	face.size = Vector2(pixels)
	viewport.add_child(face)
	add_child(viewport)

	var picture: StandardMaterial3D = StandardMaterial3D.new()
	picture.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	picture.albedo_texture = viewport.get_texture()
	picture.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = size
	var sheet: MeshInstance3D = MeshInstance3D.new()
	sheet.mesh = plane
	sheet.material_override = picture
	sheet.position = Vector3(0.0, 0.0, -size.y / 2.0)
	add_child(sheet)

	# The housing: a dark slab the glass is set into.
	var slab: Vector3 = Vector3(size.x + BEZEL * 2.0, THICKNESS, size.y + BEZEL * 2.0)
	var housing: MeshInstance3D = Shapes.box(slab, Shapes.paint(GLASS, 0.0, 0.25))
	housing.position = Vector3(0.0, -THICKNESS / 2.0 - 0.0005, -size.y / 2.0)
	add_child(housing)
