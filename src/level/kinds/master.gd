@tool
class_name MasterPiece
extends StudioGearPiece
## The studio song's master (iteration 18, package B; the instrument is a
## `MasterBox` on its low table): worked from a seat, the sofa its `seat`
## names, or (empty) the nearest sofa whose seat is in front of it within
## 2.5 m; `none`, or no sofa near, it is worked standing in front of it.

const KIND: StringName = &"master"
## Where its player stands when it has no seat (`MasterBox`'s own).
const STANDING: Vector3 = Vector3(0.0, 0.0, 1.15)

## The sofa it is worked from (a piece's name; empty: the nearest; `none`).
@export var seat: String = ""


func _body() -> Rect2:
	return Rect2(-0.67, -0.28, 1.34, 0.56)


func _foot() -> Rect2:
	return Rect2(-0.62, -0.23, 1.24, 0.46)


func _high() -> float:
	return 0.42


func _stands() -> Vector3:
	var placed: StudioFacts.Placed = _told()
	if placed != null and placed.seated:
		return placed.frame.affine_inverse() * placed.seat
	return STANDING


func _title(placed: StudioFacts.Placed) -> String:
	var called: String = (
		placed.title if placed != null and not placed.title.is_empty() else "MASTER"
	)
	if placed != null and placed.seated:
		return "%s, FROM THE SOFA" % called
	return called


func _tint(_as: StudioFacts.Placed) -> Color:
	return Color(1.0, 0.75, 0.4, 0.6)
