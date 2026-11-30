@tool
class_name StudioLaptopPiece
extends StudioGearPiece
## The studio's laptop (iteration 18, package B; the instrument is a
## `StudioLaptop`): the song's chords, its key and tempo, and ARRANGE. Its
## player stands at its +Z. A studio with none has no ARRANGE (the Chord
## Bar's REC still writes chords).

const KIND: StringName = &"studio_laptop"


func _body() -> Rect2:
	return Rect2(-0.72, -0.45, 1.44, 0.9)


func _high() -> float:
	return 1.2


func _stands() -> Vector3:
	return Vector3(0.0, 0.0, 0.85)


func _title(_as: StudioFacts.Placed) -> String:
	return "LAPTOP"


func _tint(_as: StudioFacts.Placed) -> Color:
	return Color(0.55, 0.85, 1.0, 0.6)
