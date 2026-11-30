@tool
class_name PartyFaderPiece
extends StudioGearPiece
## The fader that lets the party in (iteration 18, package B; the instrument
## is a `PartyFader`): a plate on a wall at hand height, its place on the
## wall's face, facing into the room along its +Z, reached only from in
## front of it. One a studio. Without one the party is heard only through
## the open door.

const KIND: StringName = &"party_fader"


func _stands() -> Vector3:
	return Vector3(-0.05, 0.0, 0.62)


func _high() -> float:
	return 1.6


func _title(_as: StudioFacts.Placed) -> String:
	return "THE PARTY FADER"


func _tint(_as: StudioFacts.Placed) -> Color:
	return Color(1.0, 0.6, 0.85, 0.6)


func _on_a_wall() -> bool:
	return true


func _sketch() -> void:
	super()
	# Its plate on the wall, at hand height.
	ghost_box(Vector3(0.24, 0.62, 0.05), Vector3(0.0, 1.2, 0.03), _tint(null))
