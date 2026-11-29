@tool
class_name WallPiece
extends LevelPiece
## A wall, a pillar, a block: a solid box standing in the hall, in the
## walls' colour unless given its own. Its place is the middle of its foot;
## `size` is across, how high and along. Guests keep off it, things bounce
## off it, and the camera stays out of it.

const KIND: StringName = &"wall"

## Across (x), how high, along (z).
@export var size: Vector3 = Vector3(4.0, 3.0, 0.4)
## Its colour.
@export var colour: Color = PartyRoom.WALL_COLOR


func _tell(facts: LevelFacts) -> void:
	facts.keep_out.append(
		LevelFacts.footprint(transform, Rect2(-size.x * 0.5, -size.z * 0.5, size.x, size.z))
	)


func _check(facts: LevelFacts) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if facts.halls > 0 and not facts.hall.grow(0.05).has_point(position):
		found.append("it stands outside the hall")
	return found


func _scaled(by: Vector3) -> void:
	size = (size * by).snappedf(0.1)


func _build() -> void:
	add_part(
		Shapes.solid_box(size, Shapes.paint(colour, 0.0, 0.85)), Vector3(0.0, size.y / 2.0, 0.0)
	)
