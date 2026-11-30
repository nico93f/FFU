@tool
class_name MarkerPiece
extends LevelPiece
## A place with a name, and a way it faces: nothing in the game stands
## there by itself. The tools put the player on one by its name
## (`--arg rave-place=NAME` in `dev/rave.tscn`), and whatever comes later and
## needs a place by name can ask for one (`LevelFacts.markers`).
##
## What it is called is its name without the `place ` in front (a piece
## named `place floor` is the place `floor`), so that a place and a view
## can be called the same.

const KIND: StringName = &"marker"
const PREFIX: String = "place "


## In a club's level and in a studio's (iteration 18, package B).
func belongs() -> int:
	return EITHER


func _tell(facts: LevelFacts) -> void:
	facts.markers[String(name).trim_prefix(PREFIX)] = Vector4(
		position.x, position.y, position.z, Level.turn_of(basis)
	)


func _build() -> void:
	pass


func _sketch() -> void:
	var tint: Color = Color(0.9, 0.9, 0.9, 0.6)
	ghost_box(Vector3(0.2, 1.0, 0.2), Vector3(0.0, 0.5, 0.0), tint)
	ghost_arrow(1.0, tint)
	ghost_words(String(name), Vector3(0.0, 1.3, 0.0))
