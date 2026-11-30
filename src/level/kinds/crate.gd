@tool
class_name CratePiece
extends StudioGearPiece
## The crate of empty cartridges (iteration 18, package B; it is the
## cartridges' `BlankBox`): what a slot's WRITE fills. It stands on whatever
## is under it: in the editor it goes onto the top of a table it is put on,
## as a piece of gear onto a stage. A studio has one; without it there are no
## empties to write into.

const KIND: StringName = &"crate"


func sits_on_floor() -> bool:
	return true


func _high() -> float:
	return BlankBox.INSIDE.y + BlankBox.WALL


func _title(_as: StudioFacts.Placed) -> String:
	return "CRATE OF EMPTIES"


func _tint(_as: StudioFacts.Placed) -> Color:
	return Color(0.9, 0.9, 0.9, 0.6)


func _sketch() -> void:
	super()
	var size: Vector3 = BlankBox.INSIDE + Vector3.ONE * BlankBox.WALL * 2.0
	ghost_box(size, Vector3(0.0, size.y / 2.0, 0.0), _tint(null))
