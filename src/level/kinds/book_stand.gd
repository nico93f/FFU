@tool
class_name BookStandPiece
extends StudioGearPiece
## The stand with the books of the guided recipes (iteration 18, package B;
## it is the guides' `BookStand`, a book on it for every recipe): its covers
## face its -Z, where the player taking one stands. One is used; without it
## the recipes have no books here (`--guide=` still starts one).

const KIND: StringName = &"book_stand"


func _body() -> Rect2:
	return Rect2(
		-BookStand.SIZE.x / 2.0, -BookStand.SIZE.z / 2.0, BookStand.SIZE.x, BookStand.SIZE.z
	)


func _high() -> float:
	return BookStand.SIZE.y


func _stands() -> Vector3:
	return Vector3(0.0, 0.0, -1.0)


func _title(_as: StudioFacts.Placed) -> String:
	return "BOOKS"


func _tint(_as: StudioFacts.Placed) -> Color:
	return Color(0.75, 0.55, 0.35, 0.6)
