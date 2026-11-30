@tool
class_name WindowPiece
extends StudioGearPiece
## A window in a wall of a studio's room (iteration 18, package D): its
## place on the wall's face, facing into the room along its +Z, `width`
## metres along the wall, from `sill` to `top` over the floor. In the front
## (the hall's wall) it is glass onto the party; in any other wall, glass
## onto the night (nothing is built outside the room). The room cuts its hole
## in the wall (`StudioFacts` works out where: the wall nearest, flush to it,
## cut to fit); the window is its glass, its frame and its sill.
##
## Today's room has two, either side of the door. A window in the doorway,
## in another window or away from any wall is said so and not built.

const KIND: StringName = &"window"
## The frame's wood: how wide round the glass, how deep into the room; the
## sill.
const FRAME: float = 0.07
const FRAME_DEEP: float = 0.1
const SILL: Vector2 = Vector2(0.05, 0.26)

## How wide along the wall, and from how high to how high.
@export_range(0.2, 20.0, 0.05, "or_greater") var width: float = 1.5
@export_range(0.0, 6.0, 0.05) var sill: float = 0.7
@export_range(0.2, 6.0, 0.05) var top: float = 2.2

## Where its parts go: where the studio's facts have it, on its wall.
var _here: Node3D = null


func _on_a_wall() -> bool:
	return true


## The wall its hole is in (the facts say), or -1 (not built).
func side_of_room() -> int:
	var hole: StudioBox.Hole = _hole()
	return hole.side if hole != null else -1


func _scaled(by: Vector3) -> void:
	width = maxf(width * by.x, 0.2)
	top = sill + maxf((top - sill) * by.y, 0.2)


func _title(placed: StudioFacts.Placed) -> String:
	var hole: StudioBox.Hole = _hole()
	if hole == null:
		return "WINDOW" if placed == null else "WINDOW, NOT BUILT"
	return "WINDOW ONTO THE PARTY" if hole.side == StudioBox.FRONT else "WINDOW ONTO THE NIGHT"


func _tint(_as: StudioFacts.Placed) -> Color:
	return Color(0.6, 0.85, 1.0, 0.5)


func _build() -> void:
	# (What it was built with before is gone with its parts.)
	_here = null
	var hole: StudioBox.Hole = _hole()
	if hole == null:
		return
	var box: StudioBox = facts.studio.box
	_here = Node3D.new()
	_here.name = "OnItsWall"
	add_part(_here)
	var placed: StudioFacts.Placed = facts.studio.named(String(name))
	_here.transform = transform.affine_inverse() * placed.frame
	var wide: float = hole.to - hole.from
	var high: float = hole.top - hole.sill
	var middle: float = (hole.sill + hole.top) / 2.0
	# The glass in the middle of the wall, its face to the room at +Z.
	var deep: float = box.thick(hole.side)
	var face_in: float = Studio.FRONT + StudioBox.LINING - Studio.WALL_MIDDLE
	var glass_at: float = -face_in if hole.side == StudioBox.FRONT else -deep / 2.0
	if hole.side != StudioBox.FRONT:
		# Nothing is built out there: the night, behind the glass.
		var night: MeshInstance3D = MeshInstance3D.new()
		var quad: QuadMesh = QuadMesh.new()
		quad.size = Vector2(wide, high)
		night.mesh = quad
		night.material_override = StudioLook.night(Vector2(wide, high))
		night.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_here.add_child(night)
		night.position = Vector3(0.0, middle, -deep + 0.02)
	var pane: StaticBody3D = Shapes.solid_box(Vector3(wide, high, 0.03), StudioLook.glass())
	(pane.get_child(1) as MeshInstance3D).cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	pane.collision_layer |= CameraRig.BLOCKS_VIEW
	_here.add_child(pane)
	pane.position = Vector3(0.0, middle, glass_at)
	# Its frame and sill of dark wood, on the room's side.
	var wood: Material = StudioLook.dark_wood()
	var lip: float = StudioBox.LINING if hole.side == StudioBox.FRONT else 0.0
	_wood(Vector3(wide + 0.1, SILL.x, SILL.y), Vector3(0.0, hole.sill - 0.01, 0.06 - lip), wood)
	for y: float in [hole.sill, hole.top]:
		_wood(Vector3(wide, FRAME, FRAME_DEEP), Vector3(0.0, y, 0.03 - lip), wood)
	for x: float in [-wide / 2.0, wide / 2.0]:
		_wood(Vector3(FRAME, high, FRAME_DEEP), Vector3(x, middle, 0.03 - lip), wood)


func _sketch() -> void:
	_build()
	var hole: StudioBox.Hole = _hole()
	var placed: StudioFacts.Placed = _told()
	var high: float = hole.top + 0.35 if hole != null else 2.5
	var words: Label3D = ghost_words(_title(placed), Vector3(0.0, high, 0.2), Color(0.7, 0.9, 1.0))
	if _here != null:
		words.reparent(_here, false)
	if hole == null:
		# Not built: where it is, grey.
		ghost_box(
			Vector3(width, maxf(top - sill, 0.2), 0.1),
			Vector3(0.0, (sill + top) / 2.0, 0.0),
			NOT_BUILT
		)


## The hole the studio's facts give it, or null (not built, or on its own).
func _hole() -> StudioBox.Hole:
	if facts == null or facts.studio == null:
		return null
	return facts.studio.hole_named(String(name))


func _wood(size: Vector3, at: Vector3, wood: Material) -> void:
	var part: MeshInstance3D = Shapes.box(size, wood)
	_here.add_child(part)
	part.position = at
