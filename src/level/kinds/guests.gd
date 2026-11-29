@tool
class_name GuestsPiece
extends LevelPiece
## A zone where guests dance: a rectangle of the hall's floor. Its place is
## its middle; `size` is across (x) and along (z).
##
## - `packed`: the thick of the crowd, in front of the stage. Most of the
##   hall's dancers are here (`share` of them), as close together as it
##   takes; its first rows face the stage, and whoever goes through pushes.
## - `loose`: where the others dance, in rings of friends with room between
##   them. A level without one has them anywhere in the hall.
##
## Nobody stands on a platform or a ramp, within a metre of a wall, in a
## circle kept clear, or on a star's platform, whatever the zone says. For
## now the game takes the first packed zone and the first loose one.

const KIND: StringName = &"guests"

## Across (x) and along (z), in metres.
@export var size: Vector2 = Vector2(10.0, 6.0)
## How they stand: packed or loose.
@export_enum("packed", "loose") var how: String = "packed"
## Of the hall's dancers, the share that dances in a packed zone.
@export_range(0.0, 1.0) var share: float = PartyRoom.FLOOR_SHARE


func _tell(facts: LevelFacts) -> void:
	var area: Rect2 = LevelFacts.footprint(
		transform, Rect2(-size.x * 0.5, -size.y * 0.5, size.x, size.y)
	)
	if how == "packed":
		facts.packed_zones += 1
		if facts.packed_zones == 1:
			facts.packed = area
			facts.packed_share = share
	elif not facts.loose.has_area():
		facts.loose = area


func _check(facts: LevelFacts) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if facts.halls == 0:
		return found
	var half: Vector3 = Vector3(size.x, 0.0, size.y) * 0.5
	for corner: Vector3 in [half, -half]:
		if not facts.hall.grow(0.05).has_point(out(corner + Vector3(0.0, 0.2, 0.0))):
			found.append("it reaches outside the hall: there is no floor under part of it")
			break
	return found


func _scaled(by: Vector3) -> void:
	size = (size * Vector2(by.x, by.z)).snappedf(0.5)


func _build() -> void:
	pass


func _sketch() -> void:
	var packed: bool = how == "packed"
	var tint: Color = Color(1.0, 0.35, 0.8, 0.16) if packed else Color(0.3, 0.8, 1.0, 0.12)
	ghost_box(Vector3(size.x, 0.05, size.y), Vector3(0.0, 0.08, 0.0), tint)
	ghost_words(
		"GUESTS, %s" % how.to_upper(), Vector3(0.0, 2.4, 0.0), Color(tint.r, tint.g, tint.b, 1.0)
	)
